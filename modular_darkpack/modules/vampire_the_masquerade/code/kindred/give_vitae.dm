/datum/action/cooldown/mob_cooldown/give_vitae
	name = "Дать витэ"
	desc = "Напоить кого-нибудь своей витэ и связать узами крови."
	button_icon_state = "vitae"
	check_flags = AB_CHECK_HANDS_BLOCKED | AB_CHECK_CONSCIOUS | AB_CHECK_INCAPACITATED
	button_icon = 'modular_darkpack/modules/vampire_the_masquerade/icons/vitae.dmi'
	button_icon_state = "vitae"
	background_icon = 'modular_darkpack/master_files/icons/mob/actions/backgrounds.dmi'
	background_icon_state = "bg_discipline"
	ranged_mousepointer = 'modular_darkpack/modules/deprecated/icons/effects/mouse_pointers/discipline.dmi'
	cooldown_time = 10 SECONDS
	vampiric = TRUE

	// How long do we take giving blood?
	var/charge_duration = 10 SECONDS

/datum/action/cooldown/mob_cooldown/give_vitae/Activate(mob/living/carbon/human/target)
	if(!IN_GIVEN_RANGE(owner, target, 1))
		owner.balloon_alert(owner, "слишком далеко!")
		return FALSE
	if(!target.reagents)
		return FALSE
	if(target == owner)
		return FALSE

	var/list/options = list("Напоить кровью")
	if(CONFIG_GET(number/discipline_teaching) != DISCIPLINE_TEACHING_DISABLED)
		options += "Обучить Дисциплине"
	options += "Отмена"

	var/choice = tgui_alert(owner, "", "Дать витэ", options)
	if(QDELETED(owner) || QDELETED(target))
		return FALSE
	if(!choice || choice == "Отмена")
		return FALSE
	if(!IN_GIVEN_RANGE(owner, target, 1))
		owner.balloon_alert(owner, "слишком далеко!")
		return FALSE

	if(choice == "Обучить Дисциплине")
		return teach_discipline(target)

	var/shared_feeding = ishuman(target) && get_kindred_splat(owner) && target.can_receive_shared_vitae()
	if(!shared_feeding && !claim_vitae_target(target, charge_duration)) // CORVAX EDIT ADD - VITAE_FEEDING_LOCK
		return FALSE
	StartCooldown()
	unset_click_ability(owner, refund_cooldown = FALSE)
	owner.visible_message(
		span_danger("[capitalize(owner.declent_ru(NOMINATIVE))] начинает [ismob(target) ? "поить [target.declent_ru(ACCUSATIVE)] своей кровью" : "сцеживать кровь в [target.declent_ru(ACCUSATIVE)]"]!"),
		span_info("Вы начинаете [ismob(target) ? "поить [target.declent_ru(ACCUSATIVE)] своей кровью" : "сцеживать кровь в [target.declent_ru(ACCUSATIVE)]"]."))
	var/fed = do_after(owner, delay = charge_duration, target = target, cog_icon = 'modular_darkpack/modules/vampire_the_masquerade/icons/vitae.dmi', cog_iconstate = "vitae")
	if(!shared_feeding)
		release_vitae_target(target)
	if(!fed || QDELETED(owner) || QDELETED(target) || !target.reagents)
		return FALSE

	var/mob/living/carbon/human/vamp = owner
	if((vamp.bloodpool <= 1 && !has_inexhaustible_bloodpool(vamp.get_generation())) || vamp.get_spendable_blood_pool() < 1)
		to_chat(vamp, span_danger("Вам не хватает витэ!"))
		return FALSE

	if(shared_feeding && !target.receive_shared_vitae(vamp))
		return FALSE

	owner.visible_message(
		span_danger("[capitalize(owner.declent_ru(NOMINATIVE))] заканчивает [ismob(target) ? "поить [target.declent_ru(ACCUSATIVE)] своей кровью" : "сцеживать кровь в [target.declent_ru(ACCUSATIVE)]"]!"),
		span_info("[ismob(target) ? "Вы напоили [target.declent_ru(ACCUSATIVE)] своей кровью" : "Вы сцедили кровь в [target.declent_ru(ACCUSATIVE)]"]."))
	owner.log_message("poured their vitae into [key_name(target)].", LOG_GAME)
	message_admins("[ADMIN_LOOKUPFLW(vamp)] poured their vitae into [ADMIN_LOOKUPFLW(target)].")
	if(!shared_feeding)
		vamp.adjust_blood_pool(-1)
		target.reagents.add_reagent(/datum/reagent/blood/vitae, 100, list("donor" = WEAKREF(owner)))
		target.reagents.expose(target, INGEST, 1, FALSE)
	return TRUE

/datum/action/cooldown/mob_cooldown/give_vitae/proc/teach_discipline(mob/living/carbon/human/student)
	var/datum/splat/vampire/sire = get_splat_with_discipline(owner)
	if(!sire)
		return FALSE

	if(CONFIG_GET(number/discipline_teaching) == DISCIPLINE_TEACHING_DISABLED)
		owner.balloon_alert(owner, "обучение Дисциплинам отключено!")
		return FALSE

	var/list/discipline_entries = list()
	var/list/disc_type = list()
	var/list/seen_types = list()
	for(var/datum/action/discipline/action as anything in sire.powers)
		var/datum/discipline/disc = action.discipline
		if(!disc?.selectable)
			continue
		if(ispath(disc.type, /datum/discipline/path))
			continue
		if(disc.type in seen_types)
			continue
		if(!can_teach_discipline(owner, student, disc.type))
			continue
		seen_types += disc.type // prevent duplicates
		discipline_entries += "[disc.name]"
		disc_type["[disc.name]"] = disc.type

	if(!length(discipline_entries))
		return FALSE

	if(!student || IS_UNCONSCIOUS_OR_CRIT(student))
		owner.balloon_alert(owner,"ученик должен быть в сознании!")
		return FALSE

	var/chosen = tgui_input_list(owner, "Какой Дисциплине обучить [student.declent_ru(ACCUSATIVE)]?", "Обучение Дисциплине", discipline_entries)
	if(!chosen || QDELETED(owner) || QDELETED(student))
		return FALSE

	var/discipline_type = disc_type[chosen]
	if(!check_discipline_lesson(student, discipline_type))
		return FALSE

	if(!IN_GIVEN_RANGE(owner, student, 1)) // they moved away
		owner.balloon_alert(owner,"слишком далеко!")
		return FALSE

	if(!claim_vitae_target(student, 1 MINUTES)) // CORVAX EDIT ADD - VITAE_FEEDING_LOCK
		return FALSE
	StartCooldown()
	unset_click_ability(owner, refund_cooldown = FALSE)
	owner.visible_message(
		span_danger("[capitalize(owner.declent_ru(NOMINATIVE))] начинает поить [student.declent_ru(ACCUSATIVE)] своей кровью!"),
		span_info("Вы начинаете поить [student.declent_ru(ACCUSATIVE)] своей кровью."))
	// CORVAX EDIT CHANGE START - VITAE_FEEDING_LOCK. ORIGINAL: if(!do_after(owner, delay = 1 MINUTES, ...)) return FALSE
	var/fed = do_after(owner, delay = 1 MINUTES, target = student, cog_icon = 'modular_darkpack/modules/vampire_the_masquerade/icons/vitae.dmi', cog_iconstate = "vitae")
	release_vitae_target(student)
	if(!fed || QDELETED(owner) || QDELETED(student) || !student.reagents)
		return FALSE
	// CORVAX EDIT CHANGE END

	return finish_discipline_lesson(student, discipline_type)

/// Check again after the delay, before spending vitae. The teacher's powers and the student's limits can change.
/datum/action/cooldown/mob_cooldown/give_vitae/proc/check_discipline_lesson(mob/living/carbon/human/student, discipline_type)
	var/datum/discipline/known = get_splat_with_discipline(owner)?.get_discipline(discipline_type)
	if(!known?.selectable || ispath(discipline_type, /datum/discipline/path) || IS_UNCONSCIOUS_OR_CRIT(student))
		return FALSE
	if(!can_teach_discipline(owner, student, discipline_type))
		return FALSE

	var/list/validation = validate_mob_sheet(student, discipline_type, owner)
	if(validation && !validation["valid"])
		owner.balloon_alert(owner, "ничему научить не выйдет!")
		for(var/violation in validation["violations"])
			to_chat(owner, span_warning("[violation]"))
		return FALSE
	return TRUE

/datum/action/cooldown/mob_cooldown/give_vitae/proc/finish_discipline_lesson(mob/living/carbon/human/student, datum/discipline/discipline_type)
	if(!check_discipline_lesson(student, discipline_type))
		return FALSE

	var/mob/living/carbon/vamp = owner
	if((vamp.bloodpool <= 1 && !has_inexhaustible_bloodpool(vamp.get_generation())) || vamp.get_spendable_blood_pool() < 1)
		to_chat(vamp, span_danger("Вам не хватает витэ!"))
		return FALSE
	vamp.adjust_blood_pool(-1)
	student.reagents.add_reagent(/datum/reagent/blood/vitae, 100, list("donor" = WEAKREF(owner)))
	student.reagents.expose(student, INGEST, 1, FALSE)
	var/datum/splat/vampire/student_splat = get_splat_with_discipline(student)
	if(student_splat && !student_splat.get_power(discipline_type))
		student.give_st_power(discipline_type, 1)

	var/fail_to_save_reason = student.cant_save_midround_reason()
	if(student.client?.prefs && !fail_to_save_reason)
		student.client.prefs.record_learned_discipline("[discipline_type]", 1)
		student.client.prefs.save_character()

	var/chosen = initial(discipline_type.name)
	owner.log_message("taught [chosen] to [key_name(student)]. Pref save info: [fail_to_save_reason || "can save"]", LOG_STATS)
	message_admins("[ADMIN_LOOKUPFLW(owner)] taught [chosen] to [ADMIN_LOOKUPFLW(student)]. Pref save info: [fail_to_save_reason || "can save"]")
	return TRUE

/// Rare Disciplines can only be taught by Kindred of their native Clan.
/proc/is_native_discipline_lesson(mob/living/teacher, mob/living/student, discipline_type)
	if(!teacher || !student || teacher == student || !get_kindred_splat(teacher) || !get_kindred_splat(student))
		return FALSE
	return discipline_type in teacher.get_clan()?.clan_disciplines

/proc/can_teach_discipline(mob/living/teacher, mob/living/student, discipline_type, teaching_mode = CONFIG_GET(number/discipline_teaching))
	if(ispath(discipline_type, /datum/discipline/path_of_earth) || ispath(discipline_type, /datum/discipline/path_of_flames))
		var/datum/subsplat/vampire_clan/student_clan = student?.get_clan()
		if(!student_clan || (student_clan.id != VAMPIRE_CLAN_TZIMISCE && student_clan.id != VAMPIRE_CLAN_OLD_CLAN_TZIMISCE))
			return FALSE
	if((discipline_type in GLOB.rare_discipline_types) && !is_native_discipline_lesson(teacher, student, discipline_type))
		return FALSE
	switch(teaching_mode)
		if(DISCIPLINE_TEACHING_FULL, DISCIPLINE_TEACHING_RARES_DISABLED)
			return TRUE
		if(DISCIPLINE_TEACHING_IN_CLANS_ONLY)
			var/datum/subsplat/vampire_clan/clan = teacher.get_clan()
			return clan && (discipline_type in clan.clan_disciplines)
		if(DISCIPLINE_TEACHING_DISABLED)
			return FALSE
	return FALSE

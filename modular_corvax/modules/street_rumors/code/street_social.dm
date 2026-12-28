#define STREET_ASK "Расспросить"
#define STREET_SOCIAL_COOLDOWN (1 MINUTES)
#define STREET_DONOR_MINIMUM 7
#define STREET_DONOR_RESERVE 5
#define STREET_BLOOD_VOLUME_PER_POINT 50

/mob/living/carbon/human
	/// Social rolls have their own cooldown. Ordinary questions remain available.
	COOLDOWN_DECLARE(street_social_cooldown)

/mob/living/carbon/human/npc
	/// Null means undecided. Roll once, on the first conversation.
	var/street_sociable
	/// Mind weakrefs persist across reconnects without keeping old characters alive.
	var/list/refused_characters
	var/list/persuaded_by
	var/street_money_taken = FALSE

/mob/living/carbon/human/npc/hobo
	street_sociable = FALSE

/mob/living/carbon/human/npc/proc/street_social_actions()
	var/static/list/actions = subtypesof(/datum/storyteller_roll/street_social)
	return actions

/mob/living/carbon/human/npc/bandit/street_social_actions()
	var/static/list/actions = list(/datum/storyteller_roll/street_social/intimidation)
	return actions

/mob/living/carbon/human/npc/proc/refuses_street_talk(mob/living/carbon/human/asker)
	return asker.mind && LAZYACCESS(refused_characters, WEAKREF(asker.mind))

/mob/living/carbon/human/npc/proc/open_street_dialogue(mob/living/carbon/human/asker, datum/street_conversation/talk)
	if(!talk.active())
		return
	if(isnull(street_sociable))
		street_sociable = prob(50)

	var/static/image/question_icon = image(icon = 'icons/effects/random_spawners.dmi', icon_state = "questionmark")
	var/list/choices = list(STREET_ASK = question_icon)
	var/list/offers = list()
	if(street_sociable && asker.mind)
		for(var/action_type in street_social_actions())
			var/datum/storyteller_roll/street_social/action = new action_type()
			if(!action.can_offer(asker, src))
				qdel(action)
				continue
			choices[action.bumper_text] = image(icon = action.menu_icon, icon_state = action.menu_state)
			offers[action.bumper_text] = action

	var/choice = show_radial_menu(asker, src, choices, radius = 40, require_near = TRUE, tooltips = TRUE,
		autopick_single_option = FALSE, custom_check = CALLBACK(talk, TYPE_PROC_REF(/datum/street_conversation, active)))
	if(choice && !QDELETED(talk) && talk.active())
		if(choice == STREET_ASK)
			open_street_questions(asker, talk)
		else
			var/datum/storyteller_roll/street_social/selected = offers[choice]
			selected?.attempt(asker, src, talk)
	QDEL_LIST_ASSOC_VAL(offers)

/// Only an offered action may roll. Its first stat is the attribute, the second
/// is the trained ability. These entry requirements are independent of difficulty.
/datum/storyteller_roll/street_social
	roll_output_type = ROLL_FLAG_ROLLER
	var/menu_icon
	var/menu_state
	var/failure_line

/datum/storyteller_roll/street_social/proc/can_offer(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	if(!host.street_sociable || !asker.mind || !asker.can_speak())
		return FALSE
	return asker.st_get_stat(applicable_stats[1]) >= 2 && asker.st_get_stat(applicable_stats[2]) >= 1

/datum/storyteller_roll/street_social/proc/attempt(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host, datum/street_conversation/talk)
	if(!talk.active())
		return
	if(!can_offer(asker, host))
		to_chat(asker, span_notice("Этот вариант разговора уже недоступен."))
		return
	if(!COOLDOWN_FINISHED(asker, street_social_cooldown) || !COOLDOWN_FINISHED(host, street_social_cooldown))
		to_chat(asker, span_notice("Стоит немного подождать, прежде чем пробовать снова."))
		return
	if(!ready_to_roll(asker, host))
		return

	var/result = st_roll(asker, host)
	// Dice signals can interrupt a conversation or change either participant.
	if(result == ROLL_COOLDOWN || QDELETED(talk) || !talk.active() || !can_offer(asker, host))
		return
	COOLDOWN_START(asker, street_social_cooldown, STREET_SOCIAL_COOLDOWN)
	COOLDOWN_START(host, street_social_cooldown, STREET_SOCIAL_COOLDOWN)
	switch(result)
		if(ROLL_SUCCESS)
			on_success(asker, host)
		if(ROLL_FAILURE)
			to_chat(asker, span_notice("[capitalize(host.declent_ru(NOMINATIVE))] отвечает «[failure_line]»"))
		if(ROLL_BOTCH)
			on_botch(asker, host)

/datum/storyteller_roll/street_social/proc/ready_to_roll(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	return TRUE

/datum/storyteller_roll/street_social/proc/on_success(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	return

/datum/storyteller_roll/street_social/proc/on_botch(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	LAZYSET(host.refused_characters, WEAKREF(asker.mind), TRUE)
	to_chat(asker, span_warning("[capitalize(host.declent_ru(NOMINATIVE))] отшатывается. «Больше ко мне не подходи!»"))

/datum/storyteller_roll/street_social/seduction
	bumper_text = "Соблазнение"
	applicable_stats = list(STAT_APPEARANCE, STAT_SUBTERFUGE)
	difficulty = 5
	menu_icon = 'icons/obj/toys/stickers.dmi'
	menu_state = "heart"
	failure_line = "Нет, вы не в моём вкусе."

/datum/storyteller_roll/street_social/seduction/can_offer(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	if(!..() || !ismundane(host) || !CAN_HAVE_BLOOD(host) || HAS_TRAIT(host, TRAIT_VAMPBITE_BLOCKED))
		return FALSE
	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(asker)
	if(!kindred || has_inexhaustible_bloodpool(kindred.generation) || HAS_TRAIT(asker, TRAIT_THIRST_OF_AGES))
		return FALSE
	if(asker.is_mouth_covered() || HAS_TRAIT(asker, TRAIT_DULLFANGS) || !COOLDOWN_FINISHED(asker, drinkblood_use_cd))
		return FALSE
	if(HAS_TRAIT(asker, TRAIT_FEEDING_RESTRICTION) && host.bloodquality < BLOOD_QUALITY_NORMAL)
		return FALSE
	var/datum/quirk/darkpack/prey_exclusion/exclusion = asker.get_quirk(/datum/quirk/darkpack/prey_exclusion)
	if(exclusion?.prey_exclusion && istype(host, exclusion.prey_exclusion))
		return FALSE
	var/datum/quirk/darkpack/territorial/territory = asker.get_quirk(/datum/quirk/darkpack/territorial)
	return !territory?.territory || istype(get_area(host), territory.territory)

/datum/storyteller_roll/street_social/seduction/proc/transfer_limit(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(asker)
	if(!kindred || host.bloodpool < STREET_DONOR_MINIMUM)
		return 0
	var/donatable = min(3, floor(host.bloodpool - STREET_DONOR_RESERVE), floor((host.blood_volume - BLOOD_VOLUME_BAD) / STREET_BLOOD_VOLUME_PER_POINT))
	if(!has_unbounded_bloodpool(kindred.generation))
		donatable = min(donatable, floor(asker.maxbloodpool - asker.bloodpool))
	return max(0, donatable)

/datum/storyteller_roll/street_social/seduction/ready_to_roll(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	if(transfer_limit(asker, host) > 0)
		return TRUE
	if(host.bloodpool < STREET_DONOR_MINIMUM || host.blood_volume < BLOOD_VOLUME_BAD + STREET_BLOOD_VOLUME_PER_POINT)
		to_chat(asker, span_warning("[capitalize(host.declent_ru(NOMINATIVE))] качает головой. «Мне что-то уже нехорошо…»"))
	else
		to_chat(asker, span_notice("Ваш запас крови полон."))
	return FALSE

/datum/storyteller_roll/street_social/seduction/on_success(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	var/datum/street_conversation/talk = host.street_talk
	if(!asker.passes_feeding_doubt(host) || QDELETED(talk) || !talk.active() || !can_offer(asker, host))
		return
	var/amount = min(rand(1, 3), transfer_limit(asker, host))
	if(amount <= 0)
		return
	// A willing donor gives points directly. The ordinary bite would emit a
	// public breach and multiply the reward for higher quality blood.
	var/before = asker.bloodpool
	asker.adjust_blood_pool(amount)
	var/gained = clamp(asker.bloodpool - before, 0, amount)
	if(gained <= 0)
		return
	COOLDOWN_START(asker, drinkblood_use_cd, 3 SECONDS)
	var/donor_before = host.bloodpool
	host.adjust_blood_pool(-gained)
	host.blood_volume -= gained * STREET_BLOOD_VOLUME_PER_POINT
	if(host.reagents?.total_volume)
		asker.absorb_blood_reagents(host.reagents, host.reagents.total_volume * gained / donor_before, host)
	to_chat(asker, span_notice("[capitalize(host.declent_ru(NOMINATIVE))] позволяет вам выпить немного крови. Вы получаете [gained] [declension_ru(gained, "пункт", "пункта", "пунктов")] крови."))

/datum/storyteller_roll/street_social/seduction/on_botch(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	..()
	if(check_zone_masquerade(asker))
		SEND_SIGNAL(host, COMSIG_SEEN_MASQUERADE_VIOLATION, asker)

/datum/storyteller_roll/street_social/persuasion
	bumper_text = "Убеждение"
	applicable_stats = list(STAT_CHARISMA, STAT_EXPRESSION)
	difficulty = 5
	menu_icon = 'modular_darkpack/modules/deprecated/icons/items.dmi'
	menu_state = "money3"
	failure_line = "Звучит неубедительно. С деньгами не помогу."

/datum/storyteller_roll/street_social/persuasion/can_offer(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	return ..() && !host.street_money_taken \
		&& !LAZYACCESS(host.persuaded_by, WEAKREF(asker.mind)) && host.available_bank_money() >= 50

/datum/storyteller_roll/street_social/persuasion/on_success(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	var/amount = rand(50, min(200, host.available_bank_money()))
	if(host.spend_bank_money(amount, asker))
		LAZYSET(host.persuaded_by, WEAKREF(asker.mind), TRUE)
		to_chat(asker, span_notice("[capitalize(host.declent_ru(NOMINATIVE))] протягивает вам [amount] [MONEY_NAME_AUTOPURAL(amount)]. «Держите, на первое время хватит.»"))

/datum/storyteller_roll/street_social/intimidation
	bumper_text = "Устрашение"
	applicable_stats = list(STAT_MANIPULATION, STAT_INTIMIDATION)
	difficulty = 9
	menu_icon = 'modular_darkpack/modules/masquerade/icons/blood_hunt_skull.dmi'
	menu_state = "skull"
	failure_line = "Думаешь, я тебя боюсь?"

/datum/storyteller_roll/street_social/intimidation/can_offer(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	if(!..() || host.street_money_taken)
		return FALSE
	var/cash = host.available_bank_money()
	return cash >= 100 && cash <= 500

/datum/storyteller_roll/street_social/intimidation/on_success(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	var/amount = host.available_bank_money()
	if(host.spend_bank_money(amount, asker))
		host.street_money_taken = TRUE
		to_chat(asker, span_notice("[capitalize(host.declent_ru(NOMINATIVE))] отдаёт вам все деньги. Вы получаете [amount] [MONEY_NAME_AUTOPURAL(amount)]."))

/datum/storyteller_roll/street_social/intimidation/on_botch(mob/living/carbon/human/asker, mob/living/carbon/human/npc/host)
	to_chat(asker, span_warning("[capitalize(host.declent_ru(NOMINATIVE))] резко отступает. «Отвали!»"))
	host.Aggro(asker, provoked = TRUE)

#undef STREET_ASK
#undef STREET_SOCIAL_COOLDOWN
#undef STREET_DONOR_MINIMUM
#undef STREET_DONOR_RESERVE
#undef STREET_BLOOD_VOLUME_PER_POINT

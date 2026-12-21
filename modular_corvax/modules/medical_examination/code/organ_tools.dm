/// Health ratio at or above which an organ shows no pathology
#define ORGAN_PATHOLOGY_HEALTHY 0.9
/// Health ratio at or above which an organ shows non-critical pathology
#define ORGAN_PATHOLOGY_MODERATE 0.5

/**
 * Pathology summary for one organ, shared by stethoscope, head mirror and reflex hammer
 *
 * * organ - organ datum, or null when missing
 * * organ_name - lowercase Russian organ name
 * * patient - owner being examined
 */
/proc/organ_pathology_line(obj/item/organ/organ, organ_name, mob/living/carbon/patient)
	if(isnull(organ))
		return span_danger("Орган отсутствует: [organ_name].")
	// A stopped heart is reported on its own line above its condition, not instead of it
	var/heartbeat_note = ""
	if(organ.slot == ORGAN_SLOT_HEART && !patient.heart_is_beating())
		heartbeat_note = "[span_danger("Сердцебиение не прослушивается.")]<br>"
	var/health_ratio = (organ.organ_flags & ORGAN_FAILING) ? 0 : clamp(1 - (organ.damage / organ.maxHealth), 0, 1)
	if(health_ratio >= ORGAN_PATHOLOGY_HEALTHY)
		return "[heartbeat_note][span_notice("Патологии не замечены: [organ_name].")]"
	if(health_ratio >= ORGAN_PATHOLOGY_MODERATE)
		return "[heartbeat_note][span_warning("Замечены патологии: [organ_name].")]"
	return "[heartbeat_note][span_danger("Замечены опасные патологии: [organ_name].")]"

/obj/item/clothing/neck/stethoscope/attack(mob/living/target, mob/living/user)
	if(!ishuman(target) || !isliving(user) || user.combat_mode || user.st_get_stat(STAT_MEDICINE) < MEDICAL_EXAM_AUTO_SUCCESS_LEVEL)
		return ..()

	if(HAS_TRAIT(user, TRAIT_DEAF))
		to_chat(user, span_warning("Вы прикладываете [declent_ru(ACCUSATIVE)] к [target.declent_ru(DATIVE)], но ничего не слышите."))
		return

	var/static/list/organ_slots = list(
		"Сердце" = ORGAN_SLOT_HEART,
		"Лёгкие" = ORGAN_SLOT_LUNGS,
		"Печень" = ORGAN_SLOT_LIVER,
		"Желудок" = ORGAN_SLOT_STOMACH,
		"Аппендикс" = ORGAN_SLOT_APPENDIX,
	)
	var/static/list/organ_choices
	if(!organ_choices)
		organ_choices = list(
			"Сердце" = image(/obj/item/organ/heart),
			"Лёгкие" = image(/obj/item/organ/lungs),
			"Печень" = image(/obj/item/organ/liver),
			"Желудок" = image(/obj/item/organ/stomach),
			"Аппендикс" = image(/obj/item/organ/appendix),
		)

	var/chosen = show_radial_menu(user, target, organ_choices, require_near = TRUE, tooltips = TRUE)
	if(!chosen || QDELETED(target) || QDELETED(user) || user.incapacitated || !user.Adjacent(target) || loc != user)
		return

	if(user == target)
		user.visible_message(
			span_notice("[capitalize(user.declent_ru(NOMINATIVE))] осматривает себя с помощью стетоскопа."),
			span_notice("Вы прикладываете стетоскоп к себе."),
		)
	else
		user.visible_message(
			span_notice("[capitalize(user.declent_ru(NOMINATIVE))] осматривает [target.declent_ru(ACCUSATIVE)] с помощью стетоскопа."),
			span_notice("Вы прикладываете стетоскоп к [target.declent_ru(DATIVE)]."),
			ignored_mobs = target,
		)
		to_chat(target, span_notice("[capitalize(user.declent_ru(NOMINATIVE))] прикладывает к вам стетоскоп."))

	if(!do_after(user, 2 SECONDS, target, interaction_key = REF(src)))
		return
	if(QDELETED(target) || QDELETED(user) || user.incapacitated || !user.Adjacent(target) || loc != user)
		return

	var/mob/living/carbon/human/patient = target
	var/obj/item/organ/organ = patient.get_organ_slot(organ_slots[chosen])
	var/report = "[span_info("Осмотр стетоскопом (<b>[patient.declent_ru(GENITIVE)]</b>):")]<br>"
	report += "<div class='ml-1'>[organ_pathology_line(organ, LOWER_TEXT(chosen), patient)]</div>"
	to_chat(user, custom_boxed_message("blue_box", report), type = MESSAGE_TYPE_INFO, trailing_newline = FALSE)

/datum/element/kneejerk/on_item_attack(datum/source, mob/living/target, mob/living/user, list/modifiers)
	if(!LAZYACCESS(modifiers, RIGHT_CLICK))
		return NONE
	if(!ishuman(target))
		to_chat(user, span_warning("На [target.declent_ru(PREPOSITIONAL)] нельзя проверить коленный рефлекс."))
		return COMPONENT_SKIP_ATTACK
	if(!target.buckled && target.body_position != LYING_DOWN)
		to_chat(user, span_warning("Пациент должен сидеть или лежать, чтобы проверить коленный рефлекс."))
		return COMPONENT_SKIP_ATTACK
	var/mob/living/carbon/human/patient = target
	if(!patient.get_bodypart(BODY_ZONE_L_LEG) && !patient.get_bodypart(BODY_ZONE_R_LEG))
		to_chat(user, span_warning("У [patient.declent_ru(GENITIVE)] нет ног, чтобы проверить коленный рефлекс."))
		return COMPONENT_SKIP_ATTACK
	tap_knee(source, target, user)
	return COMPONENT_SKIP_ATTACK

/datum/element/kneejerk/tap_knee(obj/item/item, mob/living/target, mob/living/user)
	if(ishuman(target))
		var/mob/living/carbon/human/patient = target
		var/saved_zone = user.zone_selected
		if((saved_zone == BODY_ZONE_R_LEG && !patient.get_bodypart(BODY_ZONE_R_LEG)) || (saved_zone == BODY_ZONE_L_LEG && !patient.get_bodypart(BODY_ZONE_L_LEG)))
			user.zone_selected = BODY_ZONE_CHEST
		. = ..()
		user.zone_selected = saved_zone
	else
		. = ..()
	if(!ishuman(target) || !isliving(user))
		return
	var/medicine = user.st_get_stat(STAT_MEDICINE)
	if(medicine < MEDICAL_EXAM_TIER_SYSTEMIC)
		return
	if(target.stat == DEAD)
		to_chat(user, span_danger("Рефлексы отсутствуют."))
		return
	var/obj/item/organ/brain/brain = target.get_organ_slot(ORGAN_SLOT_BRAIN)
	var/list/lines = list("[span_info("Проверка рефлексов <b>[target.declent_ru(GENITIVE)]</b>:")]<br>")
	lines += "<span class='ml-1'>[organ_pathology_line(brain, "мозг", target)]</span><br>"
	if(brain)
		lines += brain_trauma_lines(brain, medicine)
	to_chat(user, custom_boxed_message("blue_box", jointext(lines, "")), type = MESSAGE_TYPE_INFO, trailing_newline = FALSE)

/**
 * Brain trauma report lines for a reflex hammer tap: presence, then severity, then what each trauma is
 *
 * * brain - patient's brain
 * * medicine - doctor's Medicine dots
 */
/proc/brain_trauma_lines(obj/item/organ/brain/brain, medicine)
	if(!length(brain.traumas))
		return list("<span class='notice ml-1'>Признаков травмы мозга не замечено.</span><br>")
	if(medicine < MEDICAL_EXAM_AUTO_SUCCESS_LEVEL)
		return list("<span class='warning ml-1'>Замечены признаки травмы мозга.</span><br>")
	var/list/lines = list("<span class='warning ml-1'>Травмы мозга:</span><br>")
	for(var/datum/brain_trauma/trauma as anything in brain.traumas)
		var/severity = brain_trauma_severity(trauma.resilience)
		var/finding = medicine >= MEDICAL_EXAM_TIER_INTERNAL ? "[capitalize(trauma.scan_desc)]: [severity]" : capitalize(severity)
		lines += "<span class='warning ml-2'>[finding].</span><br>"
	return lines

/// How hard a brain trauma is to cure, in the words a doctor would use
/proc/brain_trauma_severity(resilience)
	switch(resilience)
		if(TRAUMA_RESILIENCE_BASIC)
			return "лёгкая, лечится лекарствами или операцией на мозге"
		if(TRAUMA_RESILIENCE_SURGERY)
			return "тяжёлая, лечится операцией на мозге"
		if(TRAUMA_RESILIENCE_LOBOTOMY)
			return "глубокая, поможет только лоботомия"
		if(TRAUMA_RESILIENCE_WOUND)
			return "от раны головы, пройдёт, когда рана заживёт"
		if(TRAUMA_RESILIENCE_MAGIC)
			return "стойкая, обычными средствами не лечится"
	return "неизлечимая"

/obj/item/clothing/head/utility/head_mirror/equipped(mob/living/user, slot)
	. = ..()
	// Head mirror examination is run through the medical examination link instead of double-click examine
	UnregisterSignal(user, COMSIG_MOB_EXAMINING_MORE)

/// Preconditions for examining a patient with a head mirror
/datum/medical_examination/proc/can_use_head_mirror(mob/living/carbon/doctor, mob/living/patient)
	if(!ishuman(patient) || doctor == patient || doctor.is_blind())
		return FALSE
	var/mob/living/carbon/human/human_patient = patient
	if(!human_patient.get_bodypart(BODY_ZONE_HEAD))
		to_chat(doctor, span_warning("У [patient.declent_ru(GENITIVE)] отсутствует голова."))
		return FALSE
	if(!doctor.has_light_nearby())
		to_chat(doctor, span_warning("Слишком темно, чтобы воспользоваться лобным зеркалом."))
		return FALSE
	if(human_patient.body_position != LYING_DOWN && !(get_dir(human_patient, doctor) & human_patient.dir))
		to_chat(doctor, span_warning("Пациент должен лежать или стоять лицом к вам, чтобы воспользоваться лобным зеркалом."))
		return FALSE
	return TRUE

/// Eyes, ears and mouth/tongue report via head mirror
/datum/medical_examination/proc/show_mirror_report(mob/living/carbon/doctor, mob/living/carbon/human/patient, level)
	if(!can_use_head_mirror(doctor, patient))
		return
	var/detailed = level >= MEDICAL_EXAM_AUTO_SUCCESS_LEVEL
	var/list/lines = list(report_header(patient, "Осмотр лобным зеркалом"))

	if(patient.is_mouth_covered())
		lines += "<span class='notice ml-1'>Рот закрыт.</span><br>"
	else
		var/obj/item/organ/tongue/tongue = patient.get_organ_slot(ORGAN_SLOT_TONGUE)
		var/pill_count = 0
		for(var/datum/action/item_action/activate_pill/pill in patient.actions)
			pill_count++
		if(pill_count >= 1)
			lines += "<span class='warning ml-1'>Во рту заметно [pill_count] [declension_ru(pill_count, "таблетка", "таблетки", "таблеток")].</span><br>"
		if(detailed)
			lines += "<span class='ml-1'>[organ_pathology_line(tongue, "язык", patient)]</span><br>"
		else if(tongue)
			lines += "<span class='notice ml-1'>Язык на месте.</span><br>"
		else
			lines += "<span class='danger ml-1'>Язык отсутствует.</span><br>"

	if(patient.is_ears_covered())
		lines += "<span class='notice ml-1'>Уши закрыты.</span><br>"
	else
		var/obj/item/organ/ears/ears = patient.get_organ_slot(ORGAN_SLOT_EARS)
		if(detailed)
			lines += "<span class='ml-1'>[organ_pathology_line(ears, "уши", patient)]</span><br>"
			if(ears?.temporary_deafness)
				lines += "<span class='warning ml-1'>Барабанные перепонки повреждены.</span><br>"
		else if(ears)
			lines += "<span class='notice ml-1'>[ears.temporary_deafness ? "Барабанные перепонки повреждены." : "Уши [ears.damage ? "повреждены" : "выглядят здоровыми"]."]</span><br>"
		else
			lines += "<span class='danger ml-1'>Ушные каналы пусты.</span><br>"

	if(patient.is_eyes_covered())
		lines += "<span class='notice ml-1'>Глаза закрыты.</span><br>"
	else
		var/obj/item/organ/eyes/eyes = patient.get_organ_slot(ORGAN_SLOT_EYES)
		if(detailed)
			lines += "<span class='ml-1'>[organ_pathology_line(eyes, "глаза", patient)]</span><br>"
		else if(eyes)
			lines += "<span class='notice ml-1'>Глаза [eyes.damage ? "повреждены" : "выглядят здоровыми"].</span><br>"
		else
			lines += "<span class='danger ml-1'>Глазницы пусты.</span><br>"

	send_report(doctor, lines)

#undef ORGAN_PATHOLOGY_HEALTHY
#undef ORGAN_PATHOLOGY_MODERATE

// Suit storage has no worn sprite for the hammer, so BYOND fell back to the magenta placeholder state of belt_mirror.dmi
/obj/item/reflexhammer
	worn_icon = 'icons/blanks/32x32.dmi'
	worn_icon_state = "nothing"

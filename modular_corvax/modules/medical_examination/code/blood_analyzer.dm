/// Spin time for a blood sample analysis
#define BLOOD_ANALYZER_SPIN_TIME (3 SECONDS)
/// Volume below which a reagent is reported as trace amounts
#define BLOOD_ANALYZER_TRACE_LIMIT 5
/// Volume below which a reagent is reported as moderate amounts
#define BLOOD_ANALYZER_MODERATE_LIMIT 15

/// Laboratory blood analyzer that identifies blood type and approximate reagent levels in a sample
/obj/machinery/blood_analyzer
	name = "анализатор крови"
	desc = "Лабораторный анализатор крови. Определяет группу крови и примерное содержание веществ в образце."
	icon = 'icons/obj/medical/chemical.dmi'
	icon_state = "pandemic0"
	base_icon_state = "pandemic"
	density = TRUE
	use_power = IDLE_POWER_USE
	idle_power_usage = BASE_MACHINE_IDLE_CONSUMPTION * 0.5
	skill_required_for_use = STAT_MEDICINE
	skill_dots_minimum = 1
	/// Inserted container (test tube, beaker, syringe or blood pack)
	var/obj/item/reagent_containers/sample
	/// Whether an analysis cycle is currently running
	var/analyzing = FALSE

/obj/machinery/blood_analyzer/Initialize(mapload)
	. = ..()
	register_context()

/obj/machinery/blood_analyzer/Destroy()
	QDEL_NULL(sample)
	return ..()

/obj/machinery/blood_analyzer/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == sample)
		sample = null
		update_appearance()

/obj/machinery/blood_analyzer/update_icon_state()
	var/loaded = sample ? "1" : "0"
	var/power_suffix = (machine_stat & NOPOWER) ? "_nopower" : ""
	icon_state = "[base_icon_state][loaded][power_suffix]"
	return ..()

/obj/machinery/blood_analyzer/add_context(atom/source, list/context, obj/item/held_item, mob/user)
	if(!isnull(held_item))
		if(is_valid_sample(held_item))
			context[SCREENTIP_CONTEXT_LMB] = sample ? "Заменить образец" : "Вставить образец"
			return CONTEXTUAL_SCREENTIP_SET
		return NONE
	if(sample)
		context[SCREENTIP_CONTEXT_LMB] = "Провести анализ"
		context[SCREENTIP_CONTEXT_RMB] = "Извлечь образец"
		return CONTEXTUAL_SCREENTIP_SET
	return NONE

/obj/machinery/blood_analyzer/examine(mob/user)
	. = ..()
	if(sample)
		. += span_notice("Внутри установлен образец: [sample.declent_ru(NOMINATIVE)].")
		. += span_notice("[EXAMINE_HINT("ЛКМ")] запускает анализ, [EXAMINE_HINT("ПКМ")] извлекает образец.")
	else
		. += span_notice("Сюда можно [EXAMINE_HINT("вставить")] шприц, пробирку, мензурку или пакет с кровью.")

/obj/machinery/blood_analyzer/proc/is_valid_sample(obj/item/item)
	return istype(item, /obj/item/reagent_containers/cup) \
		|| istype(item, /obj/item/reagent_containers/syringe) \
		|| istype(item, /obj/item/reagent_containers/blood)

/obj/machinery/blood_analyzer/item_interaction(mob/living/user, obj/item/held_item, list/modifiers)
	if(!is_valid_sample(held_item))
		return NONE
	if(analyzing)
		balloon_alert(user, "идёт анализ")
		return ITEM_INTERACT_BLOCKING
	if(!user.transferItemToLoc(held_item, src))
		return ITEM_INTERACT_BLOCKING
	if(sample)
		eject_sample(user)
	sample = held_item
	update_appearance()
	balloon_alert(user, "образец загружен")
	return ITEM_INTERACT_SUCCESS

/obj/machinery/blood_analyzer/attack_hand(mob/user, list/modifiers)
	if(isliving(user))
		var/mob/living/living_user = user
		if(living_user.st_get_stat(skill_required_for_use) < skill_dots_minimum)
			to_chat(user, span_warning("Вы не разбираетесь в показаниях анализатора крови."))
			return
	. = ..()
	if(.)
		return
	if(machine_stat & (NOPOWER|BROKEN))
		balloon_alert(user, "нет питания")
		return
	if(!sample)
		balloon_alert(user, "нет образца")
		return
	if(analyzing)
		balloon_alert(user, "идёт анализ")
		return
	INVOKE_ASYNC(src, PROC_REF(run_analysis), user)

/obj/machinery/blood_analyzer/attack_hand_secondary(mob/user, list/modifiers)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
		return
	if(!user.can_perform_action(src, FORBID_TELEKINESIS_REACH))
		return
	if(analyzing)
		balloon_alert(user, "идёт анализ")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	if(!sample)
		balloon_alert(user, "нет образца")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	eject_sample(user)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/machinery/blood_analyzer/proc/eject_sample(mob/user)
	if(!sample)
		return
	var/obj/item/ejected = sample
	sample = null
	if(user && user.Adjacent(src))
		user.put_in_hands(ejected)
	else
		ejected.forceMove(drop_location())
	update_appearance()

/obj/machinery/blood_analyzer/proc/run_analysis(mob/user)
	analyzing = TRUE
	playsound(src, 'sound/machines/blender.ogg', 30, TRUE)
	visible_message(span_notice("Анализатор крови начинает обработку образца."))
	if(!do_after(user, BLOOD_ANALYZER_SPIN_TIME, src, interaction_key = REF(src)))
		analyzing = FALSE
		return
	analyzing = FALSE
	if(QDELETED(src) || QDELETED(user) || !sample)
		return
	if(machine_stat & (NOPOWER|BROKEN))
		balloon_alert(user, "нет питания")
		return
	playsound(src, 'sound/machines/ping.ogg', 40, FALSE)
	var/show_units = FALSE
	if(isliving(user))
		var/mob/living/living_user = user
		show_units = living_user.st_get_stat(STAT_MEDICINE) >= MEDICAL_EXAM_TIER_EXPERT
	to_chat(user, custom_boxed_message("blue_box", build_analysis_report(show_units)), type = MESSAGE_TYPE_INFO, trailing_newline = FALSE)

/// Qualitative concentration label for a detected reagent
/obj/machinery/blood_analyzer/proc/concentration_text(volume, datum/reagent/proto)
	if(proto.overdose_threshold > 0 && volume >= proto.overdose_threshold)
		return span_bolddanger("передозировка")
	if(volume < BLOOD_ANALYZER_TRACE_LIMIT)
		return "следы"
	if(volume < BLOOD_ANALYZER_MODERATE_LIMIT)
		return "умеренно"
	return "много"

/// Builds a report of blood type and approximate reagent levels in the loaded sample
/obj/machinery/blood_analyzer/proc/build_analysis_report(show_units = FALSE)
	var/list/lines = list("[span_info("Результаты анализа крови:")]<br>")
	if(!sample?.reagents || !length(sample.reagents.reagent_list))
		lines += "<span class='warning ml-1'>Образец пуст.</span><br>"
		return jointext(lines, "")

	var/list/blood_types = list()
	// reagent_path -> highest detected volume
	var/list/detected_volumes = list()
	var/found_blood = FALSE

	for(var/datum/reagent/reagent as anything in sample.reagents.reagent_list)
		if(istype(reagent, /datum/reagent/blood))
			found_blood = TRUE
			var/datum/blood_type/blood_type = reagent.data?[BLOOD_DATA_TYPE]
			if(istype(blood_type))
				blood_types |= (blood_type.get_type() || blood_type.name)
			// Drawn blood stores a snapshot of the donor's bloodstream in data["trace_chem"]
			var/trace_raw = reagent.data?["trace_chem"]
			if(trace_raw)
				var/list/trace_map = params2list(trace_raw)
				for(var/path_text in trace_map)
					var/reagent_path = text2path(path_text)
					if(!ispath(reagent_path, /datum/reagent) || ispath(reagent_path, /datum/reagent/blood))
						continue
					var/datum/reagent/proto = GLOB.chemical_reagents_list[reagent_path]
					if(!proto || (proto.chemical_flags & REAGENT_INVISIBLE))
						continue
					var/vol = text2num(trace_map[path_text])
					if(vol <= 0)
						continue
					detected_volumes[reagent_path] = max(detected_volumes[reagent_path], vol)
			continue

		if(reagent.chemical_flags & REAGENT_INVISIBLE)
			continue
		detected_volumes[reagent.type] = max(detected_volumes[reagent.type], reagent.volume)

	if(!found_blood)
		lines += "<span class='warning ml-1'>Кровь в образце не обнаружена.</span><br>"
	else if(length(blood_types))
		lines += "<span class='info ml-1'>Группа крови: <b>[jointext(blood_types, ", ")]</b></span><br>"
	else
		lines += "<span class='warning ml-1'>Группа крови не определена.</span><br>"

	if(length(detected_volumes))
		var/list/entries = list()
		for(var/reagent_path in detected_volumes)
			var/datum/reagent/proto = GLOB.chemical_reagents_list[reagent_path]
			if(!proto)
				continue
			var/vol = detected_volumes[reagent_path]
			var/level_text = concentration_text(vol, proto)
			if(show_units)
				entries += "[proto.declent_ru(NOMINATIVE)] (~[max(1, round(vol, 1))] ед., [level_text])"
			else
				entries += "[proto.declent_ru(NOMINATIVE)] ([level_text])"
		lines += "<span class='notice ml-1'>Обнаружены вещества: [jointext(entries, ", ")].</span><br>"
	else
		lines += "<span class='notice ml-1'>Посторонних веществ в образце не обнаружено.</span><br>"

	return jointext(lines, "")

#undef BLOOD_ANALYZER_SPIN_TIME
#undef BLOOD_ANALYZER_TRACE_LIMIT
#undef BLOOD_ANALYZER_MODERATE_LIMIT

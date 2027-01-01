/datum/job/vampire/regent/after_spawn(mob/living/carbon/human/H, mob/M, latejoin = FALSE)
	. = ..()
	if(!istype(H))
		return

	H.apply_status_effect(/datum/status_effect/blood_bond, "Лорд Тремер Пирамиды")
	to_chat(H, span_phobia("Вы чувствуете узы крови, связывающие вас с Пирамидой клана Тремер."))
	H.log_message("spawned as Regent and was blood-bonded to the Pyramid", LOG_GAME)

	for(var/mob/living/carbon/human/possible in GLOB.player_list)
		if(possible == H || !possible.mind)
			continue

		if(HAS_TRAIT(possible, TRAIT_BETRAYERS_MARK))
			continue

		var/possible_job = possible.job || possible.mind?.assigned_role
		if(possible_job != JOB_CHANTRY_ARCHIVIST && possible_job != JOB_CHANTRY_GARGOYLE && !possible.is_clan(/datum/subsplat/vampire_clan/tremere))
			continue

		var/datum/status_effect/blood_bond/bond = possible.has_status_effect(/datum/status_effect/blood_bond)
		if(bond && !istype(bond.regnant_name, /mob/living))
			possible.remove_status_effect(/datum/status_effect/blood_bond)
			possible.apply_status_effect(/datum/status_effect/blood_bond, H)
			to_chat(possible, span_phobia("Вы чувствуете, как узы крови усиливаются, ваш Регнант в городе."))
			possible.log_message("blood bond updated to new Regent [key_name(H)]", LOG_GAME)

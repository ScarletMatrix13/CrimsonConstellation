/datum/job/vampire/archivist/after_spawn(mob/living/carbon/human/H, mob/M, latejoin = FALSE)
	. = ..()
	if(!istype(H))
		return

	var/mob/living/carbon/human/regent_mob
	for(var/mob/living/carbon/human/possible in GLOB.player_list)
		if(possible == H)
			continue

		var/possible_job = possible.job || possible.mind?.assigned_role
		if(possible_job == JOB_CHANTRY_REGENT)
			regent_mob = possible
			break

	if(regent_mob)
		H.apply_status_effect(/datum/status_effect/blood_bond, regent_mob)
		to_chat(H, span_phobia("Вы чувствуете узы крови, связывающие вас с Регентом капеллы."))
		log_game("[key_name(H)] spawned as Archivist and was blood-bonded to Regent [key_name(regent_mob)].")
	else
		H.apply_status_effect(/datum/status_effect/blood_bond, "Регент Капеллы")
		to_chat(H, span_phobia("Вы чувствуете узы крови, связывающие вас с Регентом капеллы."))
		log_game("[key_name(H)] spawned as Archivist and was blood-bonded to the Pyramid (no Regent found).")

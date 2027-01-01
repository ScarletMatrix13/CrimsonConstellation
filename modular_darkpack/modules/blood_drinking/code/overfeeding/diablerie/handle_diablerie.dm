/mob/living/carbon/human/proc/handle_diablerie(mob/living/victim)

	var/diablerie_prompt = tgui_alert(src, "Попытаться совершить диаблери? Жертва: [victim.declent_ru(NOMINATIVE)].", "Диаблери", list("Да", "Нет"), "Нет")
	switch(diablerie_prompt)
		if("Да")
			var/datum/splat/vampire/kindred/kindred = get_kindred_splat(src)
			var/generation = get_generation()
			var/victim_generation = victim.get_generation()

			if(kindred)
				SEND_SIGNAL(victim, COMSIG_PATH_HIT, -1, 0, FALSE)
			if(victim_generation >= generation)
				message_admins("[ADMIN_LOOKUPFLW(src)] successfully Diablerized [ADMIN_LOOKUPFLW(victim)]")
				log_combat(src, victim, "successfully diablerized") // CORVAX EDIT CHANGE
			else
				var/start_prob = 10
				if(HAS_TRAIT(src, TRAIT_DIABLERIE))
					start_prob = 30
				if(prob(min(99, start_prob+((generation-victim_generation)*10))))
					to_chat(src, span_userdanger(span_bold("Душа [victim.declent_ru(GENITIVE)] оказывается сильнее вашей и завладевает вашим телом!")))
					message_admins("[ADMIN_LOOKUPFLW(src)] tried to Diablerize [ADMIN_LOOKUPFLW(victim)] and was overtaken.")
					log_combat(src, victim, "tried to diablerize", addition = "and was overtaken (body taken by the victim)") // CORVAX EDIT CHANGE
					kindred.set_generation(victim_generation)
					if(victim.mind)
						victim.mind.transfer_to(src, TRUE)
					else
						death()
					return
				message_admins("[ADMIN_LOOKUPFLW(src)] successfully Diablerized [ADMIN_LOOKUPFLW(victim)]")
				log_combat(src, victim, "successfully diablerized") // CORVAX EDIT CHANGE

			bind_diablerie_victim(victim)
			make_diablerist()
			adjust_brute_loss(-50, TRUE)
			adjust_fire_loss(-50, TRUE)
			victim.death()
		if("Нет")	//Defaults to this if no if option not chosen to avoid issue.
			return FALSE

/mob/living/carbon/human/proc/bind_diablerie_victim(mob/living/victim)
	if(!victim.client)
		return
	var/datum/brain_trauma/special/imaginary_friend/diablerie/trauma = has_trauma_type(/datum/brain_trauma/special/imaginary_friend/diablerie)
	if(!trauma)
		trauma = gain_trauma(/datum/brain_trauma/special/imaginary_friend/diablerie)
	trauma?.add_victim(victim)

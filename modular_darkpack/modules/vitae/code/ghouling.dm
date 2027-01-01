/mob/living/carbon/human/proc/can_receive_shared_vitae()
	return stat != DEAD && (ismundane(src) || get_ghoul_splat(src))

/// Applies the new dose with its own donor, even when it merges with earlier vitae in the body.
/mob/living/carbon/human/proc/receive_shared_vitae(mob/living/carbon/human/donor)
	if(QDELETED(donor) || (donor.bloodpool <= 1 && !has_inexhaustible_bloodpool(donor.get_generation())) || donor.get_spendable_blood_pool() < 1 || !get_kindred_splat(donor) || !can_receive_shared_vitae())
		return FALSE

	var/datum/weakref/donor_ref = WEAKREF(donor)
	var/amount = reagents?.add_reagent(/datum/reagent/blood/vitae, 100, list("donor" = donor_ref))
	if(!amount)
		return FALSE

	donor.adjust_blood_pool(-1)
	var/datum/reagents/dose = new(amount, NO_REACT)
	dose.add_reagent(/datum/reagent/blood/vitae, amount, list("donor" = donor_ref, "shared_feeding" = TRUE))
	dose.expose(src, INGEST, show_message = FALSE)
	qdel(dose)
	return TRUE

/mob/living/carbon/human/proc/prompt_permanent_ghouling()
	var/response = tgui_alert(src, "Оставить персонажа гулем в этом слоте сохранения? Это навсегда, отменить выбор будет нельзя!", "Превращение в гуля", list("Да", "Нет"))
	if(response == "Да")
		write_preference_midround(/datum/preference/choiced/splats, SPLAT_GHOUL)
		to_chat(src, span_danger("Вы решили остаться гулем навсегда!"))


/mob/living/carbon/human/proc/ghoulificate(mob/living/carbon/human/owner)
	// CORVAX EDIT START
	if(HAS_TRAIT(src, TRAIT_TRUE_FAITH))
		if(owner)
			to_chat(owner, span_warning(genderize_decode(src, "Витэ не действует, вера [src.declent_ru(GENITIVE)] не позволяет обратить %(его,её,его,их)% в гуля.")))
			owner.visible_message(span_warning("Витэ стекает с губ [src.declent_ru(GENITIVE)], так и не подействовав."))
		to_chat(src, span_userdanger("Ваша вера отвергает витэ, вы не можете стать гулем."))
		message_admins("[ADMIN_LOOKUPFLW(owner)] attempted to ghoul [ADMIN_LOOKUPFLW(src)] (TRUE_FAITH).")
		log_message("resisted ghouling by [key_name(owner)] (TRUE_FAITH).", LOG_GAME) // CORVAX EDIT CHANGE
		return
	// CORVAX EDIT END
	make_ghoul(owner)
	SEND_SIGNAL(src, COMSIG_ALL_MASQUERADE_REINFORCE)
	if(!mind)
		return
	send_ghoul_vitae_consumption_message(owner)

/mob/living/carbon/human/proc/attempt_fera_ghoul(mob/living/carbon/human/owner, reac_volume)
	var/datum/splat/werewolf/shifter/shifter_splat = get_shifter_splat(src) //here be Abominations
	var/datum/storyteller_roll/abomination_attempt/roll_datum = new()
	var/roll_result = roll_datum.st_roll(owner, src, shifter_splat.gnosis)
	switch(roll_result)
		if(ROLL_BOTCH)
			to_chat(owner, span_danger("Something terrible is happening."))
			to_chat(src, span_userdanger("Gaia has forsaken you."))
			message_admins("[ADMIN_LOOKUPFLW(owner)] has turned [ADMIN_LOOKUPFLW(src)] into an Abomination ghoul.")
			log_message("was turned into an Abomination ghoul by [key_name(owner)].", LOG_GAME) // CORVAX EDIT CHANGE
			ghoulificate(owner)
			ADD_TRAIT(src, TRAIT_WYRMTAINTED_SPRITE, TRAIT_WYRMTAINTED_SPRITE)
			notify_ghosts(
				"[src.real_name] has been turned into an abomination!",
				source = src,
				header = "Abomination!",
				notify_flags = NOTIFY_CATEGORY_NOFLASH,
				)
			return
		if(ROLL_FAILURE)
			to_chat(src, span_warning("You feel your throat start to itch."))	//Fera are allergic to vitae.
			add_mood_event("allergic_food", /datum/mood_event/allergic_food)
			reagents.add_reagent(/datum/reagent/toxin/histamine, reac_volume)
			return
		if(ROLL_SUCCESS)
			to_chat(src, span_warning("You feel your throat start to itch."))	//Fera are allergic to vitae.
			add_mood_event("allergic_food", /datum/mood_event/allergic_food)
			reagents.add_reagent(/datum/reagent/toxin/histamine, reac_volume * 0.5)
			return

/mob/living/carbon/human/proc/send_ghoul_vitae_consumption_message(mob/living/carbon/human/owner)
	if(HAS_TRAIT(src, TRAIT_UNBONDABLE) || !owner || HAS_TRAIT(src, TRAIT_TRUE_FAITH) || HAS_TRAIT(src, TRAIT_MERIT_UNTAMABLE))	// CORVAX EDIT
		to_chat(src, span_phobia("Драгоценная витэ касается языка - наркотик, от которого не отвыкнуть. Но преданности тому, кто её дал, вы не чувствуете: вам нужна только она сама."))
		return TRUE
	if(!mind) // CORVAX EDIT ADD - VITAE_FEEDING_LOCK
		return FALSE
	var/mob/living/master = mind.enslaved_to?.resolve()
	if(master != owner)
		mind.enslave_mind_to_creator(owner)
		apply_status_effect(/datum/status_effect/blood_bond, owner)
		to_chat(src, span_phobia("С первым глотком в первую ночь вы станете боготворить или ненавидеть того, чьей крови испили. Со вторым глотком во вторую ночь начнёте ловить каждое его слово и искать его расположения. На третью ночь, с третьим глотком, вы принадлежите ему без остатка. Воспротивиться ещё можно, но такие порывы мимолётны."))
		return TRUE



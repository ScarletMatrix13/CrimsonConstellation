/mob/living/proc/is_mortal_for_kiss()
	if(get_kindred_splat(src))
		return FALSE

	if(get_garou_splat(src) || get_corax_splat(src))
		return FALSE

	if(get_full_splat() && !get_ghoul_splat(src))
		return FALSE

	return TRUE

/// A willing donor does not bypass the Victim of the Masquerade flaw.
/mob/living/carbon/human/proc/passes_feeding_doubt(mob/living/drunk_from)
	if(!HAS_TRAIT(src, TRAIT_VICTIM_OF_THE_MASQUERADE))
		return TRUE
	var/datum/quirk/darkpack/victim_of_the_masquerade/votm = get_quirk(/datum/quirk/darkpack/victim_of_the_masquerade)
	if(!votm)
		return TRUE
	if(!votm.victim_of_the_masquerade_roll)
		votm.victim_of_the_masquerade_roll = new()
	if(votm.victim_of_the_masquerade_roll.st_roll(src, drunk_from) == ROLL_SUCCESS)
		return TRUE
	to_chat(src, span_warning("Нет... это не по-настоящему. Я не могу этого делать!.."))
	SEND_SOUND(src, sound('modular_darkpack/modules/blood_drinking/sounds/need_blood.ogg', volume = 75))
	Unconscious(5 SECONDS)
	SEND_SIGNAL(src, COMSIG_PATH_HIT, -1, 0, FALSE)
	return FALSE

/mob/living/carbon/human/proc/drinksomeblood(mob/living/drunk_from, first_drink = FALSE)
	COOLDOWN_START(src, drinkblood_use_cd, 3 SECONDS)
	update_drinking_overlay(drunk_from)
	if(!HAS_TRAIT(src, TRAIT_PAINFUL_VAMPIRE_KISS))
		drunk_from.apply_status_effect(/datum/status_effect/kissed)

	if(!passes_feeding_doubt(drunk_from))
		remove_drinking_overlay(drunk_from)
		return

	if(HAS_TRAIT(src, TRAIT_BLOODY_SUCKER))
		src.emote("moan")
		Immobilize(30, TRUE)

	if(isnpc(drunk_from))
		var/mob/living/carbon/human/npc/NPC = drunk_from
		NPC.clear_npc_threat()
		// drunk_from.Stun(40) //NPCs don't get to resist // CORVAX EDIT

	if(drunk_from.blood_volume <= BLOOD_VOLUME_BAD)
		to_chat(src, span_warning("Сердце жертвы едва бьётся. Смерть уже рядом."))

	//Check if we can drink this person to death
	if(drunk_from.bloodpool <= 0 && !check_can_drink_dry(drunk_from))
		remove_drinking_overlay(drunk_from)
		return


	if(drunk_from.bloodpool <= 1 && drunk_from.maxbloodpool > 1)
		to_chat(src, span_warning("Вы чувствуете: <b>КРОВИ</b> в жертве почти не осталось."))

	if(first_drink && !HAS_TRAIT(src, TRAIT_BLOODY_LOVER) && has_conscious_witness()) // CORVAX EDIT +first_drink +has_conscious_witness
		SEND_SIGNAL(src, COMSIG_MASQUERADE_VIOLATION, "пьёт чужую кровь") // CORVAX EDIT CHANGE - Player Masquerade Witness - Original: SEND_SIGNAL(src, COMSIG_MASQUERADE_VIOLATION)

	if(!do_after(src, 3 SECONDS, target = drunk_from, timed_action_flags = NONE, show_progress = FALSE))
		remove_drinking_overlay(drunk_from)
		// CORVAX EDIT ADD START
		if(!HAS_TRAIT(src, TRAIT_PAINFUL_VAMPIRE_KISS) \
			&& drunk_from.is_mortal_for_kiss() \
			&& !(SEND_SIGNAL(drunk_from, COMSIG_MOB_VAMPIRE_SUCKED, drunk_from) & COMPONENT_RESIST_VAMPIRE_KISS))
			drunk_from.apply_status_effect(/datum/status_effect/kissed)
		// CORVAX EDIT ADD END
		return

	var/bloodpool_before_sip = drunk_from.bloodpool // CORVAX EDIT ADD - Kindred Metabolism
	// CORVAX EDIT ADD START - INQUISITION_QUIRKS
	var/tainted_sip = is_tainted_sip(drunk_from)
	// Another vampire may have taken the last point during the sip.
	if(tainted_sip && bloodpool_before_sip <= 0)
		remove_drinking_overlay()
		return
	// CORVAX EDIT ADD END
	drunk_from.adjust_blood_pool(-1)
	SEND_SIGNAL(src, COMSIG_MASQUERADE_VIOLATION)
	suckbar.icon_state = "[round(14 * drunk_from.get_bloodpool_fraction())]"

	if(ishuman(drunk_from))
		var/mob/living/carbon/human/H = drunk_from
		if(!get_kindred_splat(drunk_from))
			H.blood_volume = max(H.blood_volume-50, 150)

		// CORVAX EDIT CHANGE START - Kindred Metabolism - reagents leave the victim in proportion to the drunk blood. ORIGINAL: 50% chance to transfer min(10, total_volume) via INGEST
		if(!tainted_sip && H.reagents?.total_volume) // CORVAX EDIT CHANGE - INQUISITION_QUIRKS. ORIGINAL: if(H.reagents?.total_volume)
			absorb_blood_reagents(H.reagents, H.reagents.total_volume / max(bloodpool_before_sip, 1), drunk_from)
		// CORVAX EDIT CHANGE END - Kindred Metabolism

	if(HAS_TRAIT(src, TRAIT_PAINFUL_VAMPIRE_KISS))
		drunk_from.adjust_brute_loss(20, TRUE)
		drunk_from.emote("scream") // CORVAX EDIT ADD

	// CORVAX EDIT START
	if(HAS_TRAIT(src, TRAIT_VITAE_ADDICTION) && get_kindred_splat(drunk_from))
		var/datum/splat/vampire/kindred/drinker_kindred = get_kindred_splat(src)
		if(drinker_kindred && (drinker_kindred.clan?.id == VAMPIRE_CLAN_BANU_HAQIM))
			adjust_agg_loss(45, TRUE)
			to_chat(src, span_userdanger("Проклятие Тремер обжигает вашу кровь!"))
			playsound(src, /datum/sound_effect/sear, 50, TRUE)
	// CORVAX EDIT END

	//Ventrue can suck on normal people, but not homeless people and animals.
	//BLOOD_QUALITY_LOV - 1, BLOOD_QUALITY_NORMAL - 2, BLOOD_QUALITY_HIGH - 3. Blue blood gives +1 to suction
	// CORVAX EDIT CHANGE START - INQUISITION_QUIRKS. Both rejections use the same vomiting and cleanup.
	if(tainted_sip || (HAS_TRAIT(src, TRAIT_FEEDING_RESTRICTION) && drunk_from.bloodquality < BLOOD_QUALITY_NORMAL))
		if(tainted_sip)
			suffer_tainted_blood(drunk_from)
		else
			to_chat(src, span_warning("Такая дрянная <b>КРОВЬ</b> не для вас. Найдите что-нибудь поприличнее."))
		// CORVAX EDIT CHANGE END
		visible_message(span_danger("[capitalize(declent_ru(ACCUSATIVE))] рвёт!"), span_userdanger("Вас рвёт!"))
		playsound(get_turf(src), 'modular_darkpack/modules/deprecated/sounds/vomit.ogg', 75, TRUE)
		if(isturf(loc))
			add_splatter_floor(loc)
		remove_drinking_overlay(drunk_from)
		return

	if(get_kindred_splat(drunk_from))
		to_chat(src, span_userdanger("Кровь [drunk_from.declent_ru(GENITIVE)] на вкус БОЖЕСТВЕННА..."))
		adjust_brute_loss(-25, TRUE)
		adjust_fire_loss(-25, TRUE)
	else
		to_chat(src, span_warning("Вы делаете глоток <b>КРОВИ</b> жертвы. Какое блаженство."))

	var/drink_mod = calculate_drink_modifier(drunk_from)

	if(drink_mod)
		adjust_blood_pool(drink_mod*max(1, drunk_from.bloodquality-1))
		adjust_brute_loss(-10, TRUE)
		adjust_fire_loss(-10, TRUE)
		update_damage_overlays()
		update_health_hud()
		add_mood_event("did kissing", /datum/mood_event/did_kiss) // CRIMSON EDIT ADD - vamp bite mood
	if(drunk_from.bloodpool <= 0)
		handle_drink_dry(drunk_from)
		remove_drinking_overlay(drunk_from)
		return

	// GRAB_PASSIVE is also the default when no one is held. Never continue sipping a released target.
	if(pulling != drunk_from || grab_state <= GRAB_PASSIVE)
		remove_drinking_overlay()
		return
	stop_sound_channel(CHANNEL_BLOOD)
	drinksomeblood(drunk_from)

// CORVAX EDIT START
/mob/living/carbon/human/proc/has_conscious_witness()
	for(var/mob/living/viewer in oviewers(DEFAULT_SIGHT_DISTANCE, src))
		if(viewer == src)
			continue

		if(viewer.is_blind() || IS_UNCONSCIOUS(viewer))
			continue

		if(viewer.has_status_effect(/datum/status_effect/incapacitating/sleeping))
			continue
		if(viewer.has_status_effect(/datum/status_effect/incapacitating/paralyzed))
			continue
		if(viewer.has_status_effect(/datum/status_effect/incapacitating/stun))
			continue
		if(viewer.has_status_effect(/datum/status_effect/incapacitating/knockdown))
			continue

		if(!istype(viewer, /mob/living/carbon) && !viewer.client)
			continue

		return TRUE
	return FALSE
// CORVAX EDIT END
// CRIMSON EDIT ADD START - vamp bite mood
/datum/mood_event/did_kiss
	description = "Выпивая кровь из тела, я испытываю эйфорию."
	mood_change = 50
	timeout = 5 MINUTES
// CRIMSON EDIT ADD END - vamp bite mood

/mob/living/carbon/proc/processes_reagents_liverless()
	if(!HAS_TRAIT(src, TRAIT_FED_CHEM_PROCESSING))
		return FALSE
	return !!reagents?.has_reagent(/datum/reagent/blood)

// CORVAX EDIT ADD START - Kindred Metabolism
/// Takes a share of the victim's reagents along with their blood.
/mob/living/proc/absorb_blood_reagents(datum/reagents/source, amount, mob/transferred_by, show_message = TRUE)
	ADD_TRAIT(src, TRAIT_ABSORBING_BLOOD, REF(source))
	// Kindred absorb reagents from a bite directly into their body.
	. = source.trans_to(src, amount, transferred_by = transferred_by, methods = INGEST, show_message = show_message, ignore_stomach = !!get_kindred_splat(src))
	REMOVE_TRAIT(src, TRAIT_ABSORBING_BLOOD, REF(source))
// CORVAX EDIT ADD END - Kindred Metabolism

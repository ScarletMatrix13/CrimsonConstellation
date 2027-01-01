/atom/movable
	var/violation_observer = FALSE
	COOLDOWN_DECLARE(masquerade_violation_cooldown)

/atom/movable/proc/toggle_masquerade_sensitivity(new_listening_state)
	// don't proceed if we're toggling to TRUE on something already listening
	if(!isnull(new_listening_state) && new_listening_state == violation_observer)
		return

	// if we don't pass an arg just flip the switch
	if(isnull(new_listening_state))
		violation_observer = !violation_observer
	else
		violation_observer = new_listening_state

	if(violation_observer)
		RegisterSignal(src, COMSIG_SEEN_MASQUERADE_VIOLATION, PROC_REF(on_observed_violation))
		// CORVAX EDIT REMOVAL - MASQUERADE_BREACHES. ORIGINAL: RegisterSignal(src, COMSIG_MASQUERADE_REINFORCE, PROC_REF(on_masquerade_violation_reinforced)) ...
	else
		UnregisterSignal(src, COMSIG_SEEN_MASQUERADE_VIOLATION) // CORVAX EDIT CHANGE - MASQUERADE_BREACHES. ORIGINAL: UnregisterSignal(src, list(COMSIG_SEEN_MASQUERADE_VIOLATION, COMSIG_MASQUERADE_REINFORCE, COMSIG_LIVING_DEATH, COMSIG_ALL_MASQUERADE_REINFORCE))

/atom/movable/proc/on_masquerade_violation(datum/source, violation_reason) // CORVAX EDIT CHANGE - Player Masquerade Witness - Original: /atom/movable/proc/on_masquerade_violation()
	if(!COOLDOWN_FINISHED(src, masquerade_violation_cooldown))
		return FALSE
	if(HAS_TRAIT(src, TRAIT_OBFUSCATED))
		return FALSE
	var/area/vtm/breacher_area = get_area(src)
	if(!istype(breacher_area, /area/vtm))
		return FALSE
	if(breacher_area.zone_type != ZONE_MASQUERADE)
		return FALSE
	for(var/atom/movable/moving_atom in view(DEFAULT_SIGHT_DISTANCE, loc)) // no, don't change this to viewers to try to be clever and skip some of the extra checks in `on_observed_violation`, otherwise you break any non-mobs using `toggle_masquerade_sensitivity`
		if(!moving_atom.violation_observer)
			continue
		if(isliving(moving_atom))
			var/mob/living/living_breach_witness = moving_atom
			if(living_breach_witness.has_status_effect(/datum/status_effect/kissed) || living_breach_witness.has_status_effect(/datum/status_effect/delirium))
				continue
		SEND_SIGNAL(moving_atom, COMSIG_SEEN_MASQUERADE_VIOLATION, src)
	// CORVAX EDIT ADD START - Player Masquerade Witness
	if(isliving(src) && !ismundane(src))
		for(var/mob/living/carbon/human/witness in viewers(7, src))
			witness.notice_masquerade_violation(src, violation_reason)
			SEND_SIGNAL(witness, COMSIG_HUMAN_SAW_MASQUERADE_VIOLATION, src, violation_reason) // CORVAX EDIT ADD - MASQUERADE_BREACHES
	// CORVAX EDIT ADD END - Player Masquerade Witness
	COOLDOWN_START(src, masquerade_violation_cooldown, 1 TURNS)
	return TRUE

/atom/movable/proc/on_observed_violation(atom/source, atom/movable/player_breacher)
	SIGNAL_HANDLER

	if(!source || !player_breacher || ismundane(player_breacher)) //Humans cant break the masquerade. Because reasons.
		return FALSE
	if(HAS_TRAIT(player_breacher, TRAIT_OBFUSCATED))
		return FALSE
	if(SSmasquerade.has_open_breach(player_breacher, source))
		return FALSE

	if(isnpc(source))
		var/mob/living/carbon/human/npc/npc_source = source
		if(npc_source.client)
			return FALSE
		if(!ismundane(npc_source))
			return FALSE
		if(player_breacher.in_contents_of(/obj/structure/closet))
			return FALSE
		if(npc_source.stat == HARD_CRIT || IS_UNCONSCIOUS_AND_ALIVE(npc_source))
			return FALSE
		if(npc_source.is_blind())
			return FALSE
		// byond can be jank and have one-way vision at corners for some reason????? so uh. let's try to prevennt that.
		if(!is_in_sight(npc_source, player_breacher) || !(player_breacher in view(DEFAULT_SIGHT_DISTANCE, npc_source)))
			return FALSE

	if(isliving(source))
		var/mob/living/mob_parent = source
		if(mob_parent.stat == DEAD)
			return FALSE
		if(mob_parent.has_status_effect(/datum/status_effect/quelled))
			return FALSE
		if(!INCAPACITATED_IGNORING(mob_parent, INCAPABLE_RESTRAINTS))
			mob_parent.face_atom(player_breacher)
	// CORVAX EDIT ADD START - MASQUERADE_BREACHES: no breach recorded, nothing to show
	if(!SSmasquerade.masquerade_breach(source, player_breacher, (isliving(source) ? MASQUERADE_REASON_NPC : MASQUERADE_REASON_OBJECT)))
		return
	// CORVAX EDIT ADD END
	source.observe_masquerade_violation(player_breacher)

	if(isnpc(source) && isliving(player_breacher))
		var/mob/living/carbon/human/npc/npc_witness = source
		npc_witness.react_to_masquerade_violation(player_breacher)

	var/mutable_appearance/alert = mutable_appearance('icons/obj/storage/closet.dmi', "cardboard_special")
	SET_PLANE_EXPLICIT(alert, ABOVE_LIGHTING_PLANE, source)
	var/atom/movable/flick_visual/exclamation = source.flick_overlay_view(alert, 1 SECONDS)
	exclamation.alpha = 0
	exclamation.pixel_x = -source.pixel_x
	animate(exclamation, pixel_z = 32, alpha = 255, time = 0.5 SECONDS, easing = ELASTIC_EASING)

	source.AddComponent(/datum/component/masquerade_hud, player_breacher)
	// CORVAX EDIT REMOVAL - MASQUERADE_BREACHES. ORIGINAL: SSmasquerade.masquerade_breach(source, player_breacher, ...) / RegisterSignal(player_breacher, COMSIG_LIVING_DEATH, PROC_REF(on_breacher_death), override = TRUE)

	return TRUE

// CORVAX EDIT REMOVAL - MASQUERADE_BREACHES. ORIGINAL: on_masquerade_violation_reinforced(), on_masquerade_witness_death(), on_breacher_death()

/atom/proc/observe_masquerade_violation(player_breacher)
	do_alert_animation()
	if(get_werewolf_splat(player_breacher))
		to_chat(player_breacher, span_userdanger(span_bold("НАРУШЕНИЕ ВУАЛИ")))
		playsound(player_breacher, 'modular_darkpack/modules/masquerade/sound/veil_violation.ogg', 50, FALSE, -5)
		return
	playsound(player_breacher, 'modular_darkpack/modules/masquerade/sound/masquerade_violation.ogg', 50, FALSE, -5)
	to_chat(player_breacher, span_userdanger(span_bold("НАРУШЕНИЕ МАСКАРАДА")))

/atom/proc/observe_masquerade_reinforce(player_breacher)
	if(get_werewolf_splat(player_breacher))
		to_chat(player_breacher, span_big(span_boldnicegreen("ВУАЛЬ ВОССТАНОВЛЕНА")))
		playsound(player_breacher, 'modular_darkpack/modules/masquerade/sound/humanity_gain.ogg', 50, FALSE, -5)
		return
	to_chat(player_breacher, span_big(span_boldnicegreen("МАСКАРАД ВОССТАНОВЛЕН")))
	playsound(player_breacher, 'modular_darkpack/modules/masquerade/sound/masquerade_reinforce.ogg', 50, FALSE, -5)

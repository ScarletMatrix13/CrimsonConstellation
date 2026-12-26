/mob/living/carbon/human/npc
	var/aggressive = FALSE
	/// Speech cooldown and combat timeout are independent.
	var/last_antagonised = 0
	var/last_threat_time = 0
	var/flee_distance = 10
	var/next_flee_step = 0
	var/mob/living/danger_source
	/// Witness to avoid after a failed deal, independent of the current attacker.
	var/mob/living/fleeing_from
	var/mob/living/last_attacker
	var/last_health = 100
	var/mob/living/last_damager

/// Check self-defence before Aggro() changes combat state. Only the victim reacts to a shove.
/mob/living/carbon/human/npc/proc/handle_attacked(datum/source, atom/attacker, attack_flags)
	var/alert_witnesses = !(attack_flags & (ATTACKER_STAMINA_ATTACK | ATTACKER_SHOVING))
	var/self_defence = alert_witnesses && is_attacker_defending(attacker)
	Aggro(attacker, TRUE)
	if(!alert_witnesses || QDELETED(src))
		return
	if(!self_defence && !QDELETED(attacker))
		for(var/mob/living/carbon/human/npc/witness in oviewers(DEFAULT_SIGHT_DISTANCE, src))
			witness.Aggro(attacker)
	SEND_SIGNAL(SSdcs, COMSIG_GLOB_REPORT_CRIME, CRIME_FIREFIGHT, get_turf(src))

/// Theft and grabbing are direct threats with their own dialogue, not damaging hits.
/// Only an actual attack can set the attacker used by record_civilian_kill().
/mob/living/carbon/human/npc/proc/Aggro(mob/living/threat, attacked = FALSE, provoked = FALSE)
	if(stat == DEAD || QDELETED(src) || QDELETED(threat) || threat == src || HAS_TRAIT(threat, TRAIT_DEATHCOMA))
		return
	if(isnpc(threat) && !threat.client && !threat.mind)
		return

	// A new attack or theft supersedes a pending one-off response to a pull.
	if(grab_response?.counter_target)
		clear_grab_response()
	var/new_threat = danger_source != threat
	if(new_threat && !danger_source && is_talking)
		cancel_talking()
	// Record the hit even when stunned, restrained, or already calling for help.
	danger_source = threat
	last_threat_time = world.time
	if(new_threat)
		flee_distance = 10
	if(attacked)
		last_attacker = threat
		if(health != last_health)
			last_health = health
			last_damager = threat
		// A distant direct hit still warrants a step away. Do not keep
		// extending the destination just because the shooter backs away.
		flee_distance = max(10, get_dist(src, threat) + 1)
	if(new_threat)
		remember_combatant(threat)
	if(mind || client)
		return
	if(!combat_mode)
		set_combat_mode(TRUE)
	if(move_intent == MOVE_INTENT_WALK)
		toggle_move_intent()
	if(danger_source != threat || QDELETED(src) || QDELETED(threat))
		return
	if(new_threat)
		stop_npc_movement()
		SShumannpcpool.wake(src)
	if(!has_weapon && !aggressive && !pulledby)
		SSnpcreactions.request(src, attacked || provoked)

	if(!provoked)
		call_for_help()
	return TRUE

/mob/living/carbon/human/npc/proc/react_to_theft(mob/living/thief)
	if(mind || client || IS_UNCONSCIOUS_OR_CRIT(src))
		return
	if(Aggro(thief, provoked = TRUE))
		say_urgent("ВОР!")

/mob/living/carbon/human/npc/proc/call_for_help()
	if(!can_npc_move() || (last_antagonised + 5 SECONDS) >= world.time)
		return
	last_antagonised = world.time

	if(prob(50))
		if(!my_weapon && prob(50))
			emote("scream")
		else if(length(socialrole?.help_phrases))
			realistic_say(pick(socialrole.help_phrases))

/// Called on the ordinary AI schedule. Extra hits cannot grant extra attacks.
/mob/living/carbon/human/npc/proc/respond_to_danger(mob/living/target)
	if(target == src || QDELETED(target))
		end_combat()
		return
	if(!has_weapon && !aggressive)
		start_fleeing(target)
	else if(!attack_and_pursue(target))
		return

	if(danger_source != target || QDELETED(target))
		return
	if((isliving(target) && IS_UNCONSCIOUS_OR_CRIT(target)) || last_threat_time + 30 SECONDS <= world.time)
		end_combat()

/// Drawing, hitting and turning can each trigger signals that change the target.
/// Only pursue if this is still the same fight after all three.
/mob/living/carbon/human/npc/proc/attack_and_pursue(mob/living/target)
	if(pulledby && !can_fight_held(target))
		return FALSE
	if(!spawned_weapon && has_weapon)
		npc_draw_weapon()
	if(spawned_weapon && get_active_held_item() != my_weapon)
		has_weapon = FALSE
	if(danger_source != target || QDELETED(target))
		return FALSE

	ClickOn(target)
	if(QDELETED(src) || QDELETED(target))
		return FALSE
	mark_attacking(target)
	if(danger_source != target)
		return FALSE

	face_atom(target)
	if(danger_source != target || QDELETED(target))
		return FALSE
	if(!pulledby)
		start_routine_walk(/datum/move_loop/has_target/dist_bound/move_to/npc_chase, target, 1)
	return TRUE

/mob/living/carbon/human/npc/proc/end_combat()
	if(grab_response?.counter_target)
		clear_grab_response()
	SSnpcreactions.cancel(src)
	stop_npc_movement()
	danger_source = null
	if(has_weapon && spawned_weapon)
		finish_weapon_use()
	walktarget = ChoosePath()

	set_combat_mode(FALSE)
	if(move_intent == MOVE_INTENT_RUN)
		toggle_move_intent()

/mob/living/carbon/human/npc
	var/aggressive = FALSE
	/// Speech cooldown and combat timeout are independent.
	var/last_antagonised = 0
	/// Weak references to attackers already reported for assaulting this victim.
	var/list/reported_assailants
	/// Failed theft warnings must not suppress cries from a newly injured fleeing victim.
	var/next_victim_plea = 0
	var/last_threat_time = 0
	var/flee_distance = 10
	var/next_flee_step = 0
	var/mob/living/danger_source
	/// Witness to avoid after a failed deal, independent of the current attacker.
	var/mob/living/fleeing_from
	var/mob/living/last_attacker
	var/last_health = 100
	var/mob/living/last_damager
	var/list/delayed_theft_reports

/// Check self-defence before Aggro() changes combat state. Only the victim reacts to a shove.
/mob/living/carbon/human/npc/proc/handle_attacked(datum/source, atom/attacker, attack_flags)
	// The relay sees a right click before the block roll. Only DISARM_HIT counts.
	if(attack_flags & ATTACKER_SHOVING)
		return
	var/alert_witnesses = !(attack_flags & ATTACKER_STAMINA_ATTACK)
	var/self_defence = alert_witnesses && is_attacker_defending(attacker)
	Aggro(attacker, TRUE)
	if(!alert_witnesses || QDELETED(src))
		return
	if(!self_defence && !QDELETED(attacker))
		for(var/mob/living/carbon/human/npc/witness in oviewers(DEFAULT_SIGHT_DISTANCE, src))
			witness.Aggro(attacker)
	SEND_SIGNAL(SSdcs, COMSIG_GLOB_REPORT_CRIME, CRIME_FIREFIGHT, get_turf(src))
	if(!self_defence && isliving(attacker))
		record_witnessed_crime(attacker, "нападение", CRIME_FIREFIGHT)

/// Theft and grabbing are direct threats with their own dialogue, not damaging hits.
/// Only an actual attack can set the attacker used by record_civilian_kill().
/mob/living
	var/last_warrant_crime_name

/mob/living/carbon/human/npc/proc/Aggro(mob/living/threat, attacked = FALSE, provoked = FALSE)
	if(stat == DEAD || QDELETED(src) || QDELETED(threat) || threat == src || HAS_TRAIT(threat, TRAIT_DEATHCOMA))
		return
	if(isnpc(threat) && !threat.client && !threat.mind)
		return
	if(is_player_law_enforcement(threat))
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
		forget_pursuit()
	if(new_threat || attacked)
		door_suspect = null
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
		if(threat.ckey && (attacked || istype(src, /mob/living/carbon/human/npc/police)))
			log_combat(src, threat, "turned hostile toward", addition = attacked ? "(was attacked)" : "(warrant)")
		stop_npc_movement()
		reset_patrol()
		SShumannpcpool.wake(src)
		if(attacked && is_npc_security() && see_suspect(threat))
			record_sighting(threat)
	if(!has_weapon && !aggressive && !pulledby)
		SSnpcreactions.request(src, attacked || provoked)

	if(!provoked)
		call_for_help(attacked && !has_weapon && !aggressive)
	return TRUE

/mob/living/carbon/human/npc/proc/react_to_masquerade_violation(mob/living/breacher)
	if(!breacher || QDELETED(breacher) || breacher == src || mind || client || stat == DEAD)
		return
	if(!issupernatural(breacher))
		return
	if(isnpc(breacher) && !breacher.client && !breacher.mind)
		return
	if(has_weapon || aggressive)
		Aggro(breacher, attacked = TRUE, provoked = TRUE)
		return
	var/static/list/panic_phrases = list(
		"Что это за хрень?!",
		"О Господи!",
		"Это не человек!",
		"Уберите это чудовище!",
	)
	say_urgent(pick(panic_phrases))
	fleeing_from = breacher
	remember_combatant(breacher)
	SShumannpcpool.wake(src)

/mob/living/carbon/human/npc/proc/react_to_theft(mob/living/thief)
	if(mind || client || !thief || (!thief.mind && !thief.client))
		return
	if(stat == DEAD)
		return

	// One removal can be reported immediately by witnesses or later by the victim.
	if(!report_theft_to_police(thief) && is_incapacitated_for_theft())
		schedule_delayed_theft_report(thief)

/mob/living/carbon/human/npc/proc/can_be_stolen_from(mob/living/thief, obj/item/stolen_item)
	if(!thief || (!thief.mind && !thief.client) || stat == DEAD)
		return TRUE

	if(is_incapacitated_for_theft())
		return TRUE

	if(stolen_item?.is_npc_theft_high_alert_item())
		respond_to_failed_theft(thief)
		return FALSE

	if(roll_for_npc_theft(thief) == ROLL_SUCCESS)
		return TRUE

	respond_to_failed_theft(thief)
	return FALSE

/mob/living/carbon/human/npc/proc/respond_to_failed_theft(mob/living/thief)
	Aggro(thief, provoked = TRUE)
	var/noticed = danger_source == thief
	if(noticed)
		say_urgent(pick(socialrole?.theft_phrases))
	if(!report_theft_to_police(thief) && noticed)
		thief.issue_theft_warrant()

/mob/living/carbon/human/npc/proc/is_incapacitated_for_theft()
	return IS_UNCONSCIOUS_OR_CRIT(src) || IsSleeping() || (handcuffed && !(mobility_flags & MOBILITY_MOVE))

/mob/living/carbon/human/npc/proc/roll_for_npc_theft(mob/living/thief)
	var/datum/storyteller_roll/npc_theft/theft_roll = new()
	. = theft_roll.st_roll(thief, src)
	qdel(theft_roll)

/mob/living/proc/issue_theft_warrant(crime_name = "кража")
	if(ignores_warrant)
		return FALSE
	return add_warrant_point(crime_name)

/mob/living/proc/add_warrant_point(crime_name)
	if(ignores_warrant || QDELETED(src))
		return FALSE
	warrant_points++
	warrant = TRUE
	last_warrant_crime_name = crime_name
	SEND_SOUND(src, sound('modular_darkpack/modules/deprecated/sounds/sus.ogg', volume = 75))
	to_chat(src, span_userdanger("<b>ПОДОЗРИТЕЛЬНОЕ ДЕЙСТВИЕ ([crime_name])</b>"))
	return TRUE

/mob/living/carbon/human/npc/proc/report_theft_to_police(mob/living/thief)
	if(!thief || (!thief.mind && !thief.client))
		return

	var/list/witnesses = get_crime_witnesses(thief)
	if(length(witnesses) <= 2)
		return

	thief.add_warrant_point("кража")
	SEND_SIGNAL(SSdcs, COMSIG_GLOB_REPORT_CRIME, CRIME_THEFT, get_turf(src))
	for(var/mob/living/carbon/human/npc/police/witness in witnesses)
		witness.Aggro(thief, provoked = TRUE)
	return TRUE

/mob/living/carbon/human/npc/proc/get_crime_witnesses(mob/living/suspect)
	. = list()
	for(var/mob/living/carbon/human/npc/witness in oviewers(DEFAULT_SIGHT_DISTANCE, src))
		if(QDELETED(witness) || IS_UNCONSCIOUS_OR_CRIT(witness) || witness.IsSleeping() || witness.is_blind())
			continue
		if(suspect.invisibility > witness.see_invisible)
			continue
		. += witness

/mob/living/carbon/human/npc/proc/record_witnessed_crime(mob/living/offender, crime_name, crime_type)
	if(QDELETED(offender) || (!offender.mind && !offender.client))
		return
	var/datum/weakref/offender_ref
	if(crime_type == CRIME_FIREFIGHT)
		offender_ref = WEAKREF(offender)
		for(var/datum/weakref/reported as anything in reported_assailants)
			if(!reported.resolve())
				reported_assailants -= reported
		if(LAZYFIND(reported_assailants, offender_ref))
			return
	if(length(get_crime_witnesses(offender)) <= 2)
		return

	if(!offender.add_warrant_point(crime_name))
		return
	if(offender_ref)
		LAZYADD(reported_assailants, offender_ref)
	SEND_SIGNAL(SSdcs, COMSIG_GLOB_REPORT_CRIME, crime_type, get_turf(src))

/mob/living/carbon/human/npc/proc/schedule_delayed_theft_report(mob/living/thief)
	if(!thief || QDELETED(thief))
		return
	var/thief_ref = REF(thief)
	if(LAZYACCESS(delayed_theft_reports, thief_ref))
		return
	LAZYSET(delayed_theft_reports, thief_ref, "waiting")
	addtimer(CALLBACK(src, PROC_REF(finish_delayed_theft_report), thief), 10 SECONDS)

/mob/living/carbon/human/npc/proc/finish_delayed_theft_report(mob/living/thief)
	var/thief_ref = thief ? REF(thief) : null
	if(!thief || QDELETED(thief))
		delayed_theft_reports -= thief_ref
		return
	if(stat == DEAD)
		delayed_theft_reports -= thief_ref
		return
	if(is_incapacitated_for_theft())
		LAZYSET(delayed_theft_reports, thief_ref, "waiting")
		addtimer(CALLBACK(src, PROC_REF(finish_delayed_theft_report), thief), 10 SECONDS)
		return

	if(LAZYACCESS(delayed_theft_reports, thief_ref) == "waiting")
		LAZYSET(delayed_theft_reports, thief_ref, "recovered")
		addtimer(CALLBACK(src, PROC_REF(finish_delayed_theft_report), thief), rand(5 MINUTES, 10 MINUTES))
		return

	delayed_theft_reports -= thief_ref
	thief.issue_theft_warrant()

/mob/living/carbon/human/npc/proc/check_for_criminals()
	if(mind || client || is_blind())
		return
	for(var/mob/living/carbon/human/criminal in oview(4, src))
		if(!criminal.warrant || criminal.handcuffed || criminal.stat == DEAD || HAS_TRAIT(criminal, TRAIT_OBFUSCATED))
			continue
		if(criminal.invisibility > see_invisible)
			continue

		Aggro(criminal, FALSE)

/mob/living/carbon/human/npc/proc/call_for_help(fleeing_victim = FALSE)
	if(fleeing_victim)
		if(next_victim_plea > world.time || !can_npc_speak())
			return
		next_victim_plea = world.time + 5 SECONDS
		say_urgent(pick(socialrole?.victim_help_phrases))
		return

	if((last_antagonised && (last_antagonised + 5 SECONDS) >= world.time) || !can_npc_move())
		return
	last_antagonised = world.time
	if(prob(50))
		if(!my_weapon && prob(50))
			emote("scream")
		else if(length(socialrole?.help_phrases))
			realistic_say(pick(socialrole.help_phrases))

/// Called on the ordinary AI schedule. Extra hits cannot grant extra attacks.
/mob/living/carbon/human/npc/proc/respond_to_danger(mob/living/target)
	if(target == src || QDELETED(target) || (isliving(target) && target.stat == DEAD))
		end_combat()
		return
	if(is_private_guard() && ishuman(target))
		var/mob/living/carbon/human/human_target = target
		if(human_target.handcuffed)
			end_combat()
			return
		var/downed = IS_UNCONSCIOUS_OR_CRIT(human_target) || HAS_TRAIT(human_target, TRAIT_TORPOR) \
			|| human_target.has_status_effect(/datum/status_effect/incapacitating/stamcrit) \
			|| human_target.get_stamina_loss() >= human_target.max_stamina
		if(downed)
			if(human_target.z == z && !Adjacent(human_target))
				face_atom(human_target)
				start_routine_walk(/datum/move_loop/has_target/dist_bound/move_to/npc_chase, human_target, 1)
				return
			if(human_target.z == z && Adjacent(human_target) && restraining_guard_target != human_target)
				var/obj/item/restraints/handcuffs/cuffs = get_npc_restraints()
				if(cuffs)
					var/charge = door_suspect?.resolve() == human_target ? "выбивание двери" : "нападение"
					restraining_guard_target = human_target
					end_combat()
					stop_npc_movement()
					INVOKE_ASYNC(src, PROC_REF(attempt_guard_restraint), human_target, cuffs, charge)
					return
	if(!has_weapon && !aggressive)
		start_fleeing(target)
	else if(!attack_and_pursue(target))
		return

	if(danger_source != target || QDELETED(target))
		return
	// A downed suspect on another floor is out of reach of the chase loop.
	// In that case the usual loss-of-contact timeout must still run.
	if(isliving(target) && target.z == z && (IS_UNCONSCIOUS_OR_CRIT(target) || HAS_TRAIT(target, TRAIT_TORPOR)))
		if(!has_weapon && !aggressive)
			end_combat()
		return
	if(last_threat_time + 30 SECONDS <= world.time)
		end_combat()

/// Drawing, hitting and turning can each trigger signals that change the target.
/// Only pursue if this is still the same fight after all three.
/mob/living/carbon/human/npc/proc/attack_and_pursue(mob/living/target)
	if(pulledby && !can_fight_held(target))
		return FALSE
	// Most officers have already checked the target this decision. Also
	// protect the immediate attack hooks and armed NPCs without a search.
	if(!pursuit && (has_weapon || aggressive) && (!see_suspect(target) || shot_barrier(target)))
		end_combat()
		return FALSE
	var/ready_to_attack = prepare_npc_attack()
	if(QDELETED(src) || danger_source != target || QDELETED(target))
		return FALSE

	// Reloading consumes no extra attacks. Keep pursuit and the fight timeout
	// running, unless this civilian just lost the last usable weapon.
	if(!has_weapon && !aggressive)
		if(!pulledby)
			start_fleeing(target)
		return TRUE
	if(ready_to_attack)
		var/attack_params = istype(get_active_held_item(), /obj/item/melee/baton/vamp) ? "right=1" : null
		ClickOn(target, attack_params)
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

/// Losing sight through a power and losing the attacker to deletion must
/// both release the chase and combat stance before the return walk.
/mob/living/carbon/human/npc/proc/clear_npc_threat()
	if(inspection_site && pursuit)
		reset_patrol()
	if(!danger_source)
		return
	if(QDELETED(src) || stat == DEAD || mind || client)
		danger_source = null
		return
	end_combat()

/mob/living/carbon/human/npc/proc/end_combat()
	door_suspect = null
	forget_pursuit()
	if(grab_response?.counter_target)
		clear_grab_response()
	SSnpcreactions.cancel(src)
	stop_npc_movement()
	danger_source = null
	if(has_weapon && spawned_weapon)
		finish_weapon_use()
	reset_patrol()
	SShumannpcpool.wake(src)

	set_combat_mode(FALSE)
	if(move_intent == MOVE_INTENT_RUN)
		toggle_move_intent()

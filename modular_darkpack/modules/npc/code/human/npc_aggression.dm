/mob/living/carbon/human/npc/proc/Aggro(mob/living/victim, attacked = FALSE)
	if(stat == DEAD || QDELETED(src) || QDELETED(victim) || victim == src || isnpc(victim) || HAS_TRAIT(victim, TRAIT_DEATHCOMA))
		return

	var/new_threat = danger_source != victim
	if(new_threat && !danger_source && is_talking)
		cancel_talking()
	// Record the hit even when stunned, restrained, or already calling for help.
	danger_source = victim
	last_threat_time = world.time
	if(new_threat)
		flee_distance = 10
	if(attacked)
		last_attacker = victim
		if(health != last_health)
			last_health = health
			last_damager = victim
		// A distant direct hit still warrants a step away. Do not keep
		// extending the destination just because the shooter backs away.
		flee_distance = max(10, get_dist(src, victim) + 1)
	if(new_threat)
		remember_combatant(victim)
	if(mind || client)
		return
	if(!combat_mode)
		set_combat_mode(TRUE)
	if(move_intent == MOVE_INTENT_WALK)
		toggle_move_intent()
	if(danger_source != victim || QDELETED(src) || QDELETED(victim))
		return
	if(new_threat)
		stop_npc_movement()
		SShumannpcpool.wake(src)
	if(!has_weapon && !aggressive)
		SSnpcreactions.request(src, attacked)

	if(!can_npc_move() || (last_antagonised + 5 SECONDS) >= world.time)
		return
	last_antagonised = world.time

	if(prob(50))
		if(!my_weapon && prob(50))
			emote("scream")
		else if(length(socialrole?.help_phrases))
			realistic_say(pick(socialrole.help_phrases))

/// Tag voluntary movement. An interrupted NPC must never cancel an unrelated
/// movement loop installed by a power, a vehicle or another player.
/datum/move_loop/has_target/dist_bound/move_to/npc_chase

/datum/move_loop/has_target/dist_bound/move_away/npc_avoid

/mob/living/carbon/human/npc/proc/owns_routine_loop(datum/move_loop/loop)
	return istype(loop, /datum/move_loop/has_target/dist_bound/move_to/npc) \
		|| istype(loop, /datum/move_loop/has_target/dist_bound/move_to/npc_chase) \
		|| istype(loop, /datum/move_loop/has_target/dist_bound/move_away/npc_avoid)

/// The movement manager replaces equal-priority loops on the same subsystem.
/// A routine patrol, pursuit or hazard must never replace a discipline's move.
/mob/living/carbon/human/npc/proc/start_routine_walk(datum/move_loop/kind, atom/goal, distance)
	if(mind || client || stat == DEAD)
		return
	var/datum/move_loop/old = move_packet?.existing_loops[SSmovement]
	if(old && !owns_routine_loop(old))
		return
	return GLOB.move_manager.add_to_loop(src, SSmovement, kind, MOVEMENT_DEFAULT_PRIORITY - 1,
		NONE, null, cached_multiplicative_slowdown, INFINITY, goal, distance)

/mob/living/carbon/human/npc/proc/stop_npc_movement()
	GLOB.move_manager.stop_looping(src, SSnpcreactions)
	var/datum/move_loop/old = move_packet?.existing_loops[SSmovement]
	if(old && owns_routine_loop(old))
		qdel(old)

/mob/living/carbon/human/npc/proc/on_player_takeover()
	SIGNAL_HANDLER
	SSnpcreactions.cancel(src)
	stop_npc_movement()

/mob/living/carbon/human/npc/proc/avoid_hazard(atom/target)
	start_routine_walk(/datum/move_loop/has_target/dist_bound/move_away/npc_avoid, target, 10)

/// The urgent queue only starts civilian movement. Weapon use and resistance
/// rolls belong to the regular AI cadence, never to an extra fast update.
/mob/living/carbon/human/npc/proc/start_fleeing(mob/living/target)
	if(reaction_slot)
		return // Only the queued response may start this escape.
	var/datum/move_loop/has_target/dist_bound/move_away/npc/escape = move_packet?.existing_loops[SSnpcreactions]
	if(istype(escape) && escape.target == target)
		escape.distance = flee_distance
		escape.set_delay(cached_multiplicative_slowdown)
		return
	// Yield to external movement (including powers) but keep our timer.
	return GLOB.move_manager.add_to_loop(src, SSnpcreactions, /datum/move_loop/has_target/dist_bound/move_away/npc,
		MOVEMENT_DEFAULT_PRIORITY - 1, MOVEMENT_LOOP_START_INSTANT, null,
		cached_multiplicative_slowdown, INFINITY, target, flee_distance)

/// Retargeting must not grant an extra step within the previous movement delay.
/datum/move_loop/has_target/dist_bound/move_away/npc/loop_started()
	. = ..()
	var/mob/living/carbon/human/npc/runner = moving
	if(runner)
		timer = max(timer, runner.next_flee_step)

/datum/move_loop/has_target/dist_bound/move_away/npc/move()
	var/mob/living/carbon/human/npc/runner = moving
	var/mob/living/threat = runner.danger_source
	if(threat != target || QDELETED(threat) || (isliving(threat) && IS_UNCONSCIOUS_OR_CRIT(threat)) \
		|| runner.last_threat_time + 30 SECONDS <= world.time || runner.has_weapon || runner.aggressive \
		|| !isturf(runner.loc) || !runner.can_npc_move(attempt_resist = FALSE))
		qdel(src)
		return MOVELOOP_FAILURE
	if(!check_dist())
		return MOVELOOP_FAILURE
	runner.next_flee_step = world.time + delay
	// The native two-argument call stops returning a tile beyond six tiles
	// on BYOND 516. Use the same distance here as in the loop's range check.
	var/atom/old_loc = runner.loc
	var/turf/next = get_step_away(runner, target, distance)
	runner.Move(next, get_dir(runner, next), FALSE, !(flags & MOVEMENT_LOOP_NO_DIR_UPDATE))
	return old_loc != runner?.loc ? MOVELOOP_SUCCESS : MOVELOOP_FAILURE

/// A hit can synchronously delete the target or cause a different attack.
/mob/living/carbon/human/npc/proc/respond_to_danger(mob/living/target)
	if(target == src || QDELETED(target))
		end_combat()
		return
	if(!has_weapon && !aggressive)
		start_fleeing(target)
	else
		if(!spawned_weapon && has_weapon)
			npc_draw_weapon()
		if(spawned_weapon && get_active_held_item() != my_weapon)
			has_weapon = FALSE
		if(danger_source != target || QDELETED(target))
			return
		ClickOn(target)
		if(QDELETED(src) || QDELETED(target))
			return
		mark_attacking(target)
		if(danger_source != target)
			return
		face_atom(target)
		if(danger_source != target || QDELETED(target))
			return
		start_routine_walk(/datum/move_loop/has_target/dist_bound/move_to/npc_chase, target, 1)

	if(danger_source != target || QDELETED(target))
		return
	if((isliving(target) && IS_UNCONSCIOUS_OR_CRIT(target)) || last_threat_time + 30 SECONDS <= world.time)
		end_combat()

/mob/living/carbon/human/npc/proc/end_combat()
	SSnpcreactions.cancel(src)
	stop_npc_movement()
	danger_source = null
	if (has_weapon)
		if (get_active_held_item() == my_weapon)
			npc_stow_weapon()
		else
			has_weapon = FALSE
	walktarget = ChoosePath()

	set_combat_mode(FALSE)
	if (move_intent == MOVE_INTENT_RUN)
		toggle_move_intent()

/mob/living/carbon/human/npc/proc/handle_gun(obj/item/gun/ballistic/weapon, mob/living/user, atom/target, params, zone_override)
	SIGNAL_HANDLER

	if(weapon.loc != src)
		UnregisterSignal(weapon, COMSIG_GUN_FIRED)
		UnregisterSignal(weapon, COMSIG_GUN_EMPTY)
		return

	if(!istype(weapon, /obj/item/gun/ballistic))
		return

	if(istype(weapon.magazine, /obj/item/ammo_box/magazine/internal))
		var/obj/item/ammo_box/magazine/internal_mag = weapon.magazine
		if(extra_loaded_rounds)
			internal_mag.give_round(new internal_mag.ammo_type())
			extra_loaded_rounds--
		addtimer(CALLBACK(src, PROC_REF(rack_held_gun), weapon), weapon.rack_delay)
		return

	if(!weapon.magazine.ammo_count() && extra_mags)
		extra_mags--
		weapon.eject_magazine_npc(src, new weapon.spawn_magazine_type(src))
		weapon.rack(src)
		if(!weapon.chambered)
			weapon.chamber_round()

/mob/living/carbon/human/npc/proc/rack_held_gun(obj/item/gun/ballistic/weapon)
	if(weapon.bolt_locked)
		weapon.drop_bolt()
	weapon.rack(src)

/mob/living/carbon/human/npc/proc/handle_empty_gun()
	SIGNAL_HANDLER

	UnregisterSignal(my_weapon, COMSIG_GUN_FIRED)
	UnregisterSignal(my_weapon, COMSIG_GUN_EMPTY)
	npc_stow_weapon()

	if (!my_backup_weapon || spawned_backup_weapon)
		return
	npc_draw_backup_weapon()
	my_weapon = my_backup_weapon
	spawned_backup_weapon = TRUE

/mob/living/carbon/human/npc/proc/npc_stow_weapon()
	if (!my_weapon)
		return

	REMOVE_TRAIT(my_weapon, TRAIT_NODROP, NPC_ITEM_TRAIT)
	temporarilyRemoveItemFromInventory(my_weapon, TRUE)
	equip_to_appropriate_slot(my_weapon)
	ADD_TRAIT(my_weapon, TRAIT_NODROP, NPC_ITEM_TRAIT)
	spawned_weapon = FALSE

/mob/living/carbon/human/npc/proc/npc_draw_weapon()
	if (!my_weapon)
		return

	REMOVE_TRAIT(my_weapon, TRAIT_NODROP, NPC_ITEM_TRAIT)
	temporarilyRemoveItemFromInventory(my_weapon, TRUE)
	put_in_active_hand(my_weapon)
	ADD_TRAIT(my_weapon, TRAIT_NODROP, NPC_ITEM_TRAIT)
	spawned_weapon = TRUE

/mob/living/carbon/human/npc/proc/npc_draw_backup_weapon()
	if (!my_backup_weapon)
		return

	REMOVE_TRAIT(my_backup_weapon, TRAIT_NODROP, NPC_ITEM_TRAIT)
	temporarilyRemoveItemFromInventory(my_backup_weapon, TRUE)
	put_in_active_hand(my_backup_weapon)
	ADD_TRAIT(my_backup_weapon, TRAIT_NODROP, NPC_ITEM_TRAIT)
	spawned_weapon = TRUE

/obj/item/gun/ballistic/proc/eject_magazine_npc(mob/user, obj/item/ammo_box/magazine/tac_load = null)
	if(bolt_type == BOLT_TYPE_OPEN)
		chambered = null
	if (magazine.ammo_count())
		playsound(src, load_sound, load_sound_volume, load_sound_vary)
	else
		playsound(src, load_empty_sound, load_sound_volume, load_sound_vary)
	magazine.forceMove(drop_location())
	var/obj/item/ammo_box/magazine/old_mag = magazine

	if (tac_load)
		tac_load.forceMove(src)
		if (bolt_type == BOLT_TYPE_OPEN && !bolt_locked)
			chamber_round(TRUE)
		magazine = tac_load
	else
		magazine = null

	old_mag.forceMove(get_turf(user))
	old_mag.update_icon()
	update_icon()

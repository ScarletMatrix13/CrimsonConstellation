/mob/living/carbon/human/npc
	/// Stationary NPCs still react to threats.
	var/staying = FALSE
	/// Use street beacons instead of activity landmarks.
	var/old_movement = FALSE
	var/turf/walktarget
	/// Life counts consecutive updates on the same tile to detect a blocked patrol.
	var/tupik_steps = 0
	var/tupik_loc
	COOLDOWN_DECLARE(car_dodge)
	COOLDOWN_DECLARE(choose_path_cooldown)

/// One regular decision. Combat wins over routing, even if the threat arrived during speech.
/mob/living/carbon/human/npc/proc/handle_automated_movement()
	if(grab_response)
		if(pulledby)
			handle_grab()
		else
			handle_counter(grab_response)
		return
	if(!can_npc_move())
		if(inspection_site)
			reset_patrol()
		return
	if(danger_source)
		if((pursuit || is_npc_security()) && !maintain_door_contact())
			return
		if(isturf(loc))
			respond_to_danger(danger_source)
		return

	if(!isturf(loc))
		return
	var/asleep = FALSE
	if(pursuit)
		if(inspection_site && check_pursuit())
			return
	else
		asleep = npc_is_dormant()
	// Visible fire takes priority over avoiding a witness or following the patrol.
	var/obj/effect/abstract/turf_fire/fire = length(SSturf_fire.processing) ? find_visible_fire() : null
	if(fire)
		avoid_hazard(fire)
		if(prob(25))
			emote("scream")
	else if(fleeing_from)
		var/mob/living/witness = fleeing_from
		avoid_hazard(witness)
		if(fleeing_from == witness && (QDELETED(witness) || IS_UNCONSCIOUS_OR_CRIT(witness) || !(witness in view(DEFAULT_SIGHT_DISTANCE, src))))
			fleeing_from = null
	else
		resume_patrol(asleep)

	if(!QDELETED(src) && !danger_source && has_weapon && spawned_weapon)
		finish_weapon_use()

/// A quiet resident periodically checks for damage even while asleep.
/mob/living/carbon/human/npc/proc/needs_route()
	return !walktarget && !street_talk && (!staying || home_post || inspection_site || npc_open_water(loc))

/// Only the decision queue picks a route. The movement loop follows it, or
/// Life takes infrequent real steps when the player grid puts the NPC to sleep.
/mob/living/carbon/human/npc/proc/resume_patrol(asleep)
	var/datum/move_loop/old = move_packet?.existing_loops[SSmovement]
	if(old && !owns_routine_loop(old))
		return
	if(old && !istype(old, /datum/move_loop/has_target/dist_bound/move_to/npc))
		qdel(old)
	if(street_talk)
		return
	if(walktarget && (loc == walktarget || loc != patrol_anchor))
		if(loc == walktarget)
			finish_patrol()
			if(danger_source || QDELETED(src))
				return
		else
			reset_patrol()
	if(needs_route())
		select_patrol_target()
	if(!asleep && walktarget && !danger_source && !fleeing_from && can_npc_move())
		npc_walk_to(walktarget)

/// A pure query. Forced steps and calls for help cannot grant extra resist rolls.
/mob/living/carbon/human/npc/proc/can_npc_move()
	if(stat >= HARD_CRIT || (is_talking && !danger_source) || mind || client)
		return FALSE
	if(pulledby || (last_grab + 1.5 SECONDS) > world.time)
		return FALSE
	if(HAS_TRAIT(src, TRAIT_RESTRAINED) || HAS_TRAIT(src, TRAIT_IMMOBILIZED))
		return FALSE
	// Knockdown can block an NPC without either trait. Scan only after cheap checks pass.
	if(status_effects && IsIncapacitated())
		return FALSE
	return TRUE

/mob/living/proc/IsIncapacitated()
	return locate(/datum/status_effect/incapacitating) in status_effects || null

/// SSmovement already owns the next step. Do not select the same walk
/// again unless its target, speed or one of the competing actions changed.
/mob/living/carbon/human/npc/proc/patrol_is_current()
	if(!walktarget || danger_source || pulledby || fleeing_from || spawned_weapon || grab_response || street_talk || pursuit)
		return FALSE
	var/datum/move_loop/has_target/dist_bound/move_to/npc/patrol = move_packet?.running_loop
	if(!istype(patrol) || patrol != move_packet.existing_loops[SSmovement] || patrol.target != walktarget)
		return FALSE
	return patrol.delay == max(cached_multiplicative_slowdown, world.tick_lag) && (!length(SSturf_fire.processing) || !fire_may_be_near())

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
	if(kind == /datum/move_loop/has_target/dist_bound/move_to/npc_chase && last_door_sighting && goal == danger_source)
		goal = last_door_sighting
	return GLOB.move_manager.add_to_loop(src, SSmovement, kind, MOVEMENT_DEFAULT_PRIORITY - 1,
		NONE, null, cached_multiplicative_slowdown, INFINITY, goal, distance)

/mob/living/carbon/human/npc/proc/stop_npc_movement()
	GLOB.move_manager.stop_looping(src, SSnpcreactions)
	var/datum/move_loop/old = move_packet?.existing_loops[SSmovement]
	if(old && owns_routine_loop(old))
		qdel(old)

/mob/living/carbon/human/npc/proc/avoid_hazard(atom/target)
	if(walktarget || patrol_search || inspection_site)
		reset_patrol()
	start_routine_walk(/datum/move_loop/has_target/dist_bound/move_away/npc_avoid, target, 10)

/mob/living/carbon/human/npc/proc/on_patrol_speed_change()
	SIGNAL_HANDLER
	var/datum/move_loop/has_target/dist_bound/move_to/npc/patrol = move_packet?.running_loop
	if(istype(patrol) && patrol.delay != max(cached_multiplicative_slowdown, world.tick_lag))
		SShumannpcpool.wake(src)

/mob/living/carbon/human/npc/Move(NewLoc, direct)
	if(!can_npc_move())
		stop_npc_movement()

	. = ..()

/// A new fire wakes the affected patrols on the next decision pass. Also
/// cover crossing into an already affected cell, including forced moves.
/mob/living/carbon/human/npc/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(!decision_batch || QDELETED(src))
		return
	// A shove off a post or into the sea must not inherit the retry delay
	// of a blocked door. Never intercept the actual displacement.
	var/entered_water = npc_open_water(loc) && !npc_open_water(old_loc)
	if(entered_water)
		COOLDOWN_RESET(src, dormancy_check_cooldown)
	if(entered_water || (home_post && !walktarget && !danger_source))
		COOLDOWN_RESET(src, choose_path_cooldown)
		SShumannpcpool.wake(src)
	else if(length(SSturf_fire.processing) && fire_may_be_near())
		SShumannpcpool.wake(src)

/mob/living/carbon/human/npc/proc/fire_may_be_near()
	if(SSturf_fire.indexed_npc_fires != length(SSturf_fire.processing))
		return TRUE
	var/datum/spatial_grid_cell/cell = SSspatial_grid.get_cell_of(src)
	return !cell || cell.nearby_turf_fires

/// Never cache the result of view(). Doors and line of sight can change
/// between two decisions even when the fires themselves do not move.
/mob/living/carbon/human/npc/proc/find_visible_fire()
	if(fire_may_be_near())
		return locate(/obj/effect/abstract/turf_fire) in view(DEFAULT_SIGHT_DISTANCE, src)

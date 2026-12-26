/obj/effect/landmark/npc_spawn_point
	icon = 'modular_darkpack/modules/deprecated/icons/effects/landmarks_static.dmi'
	icon_state = "spawn"

/obj/effect/landmark/npc_spawn_point/Initialize(mapload)
	. = ..()

	GLOB.npc_spawn_points += src

/obj/effect/landmark/npc_spawn_point/Destroy()
	GLOB.npc_spawn_points -= src

	. = ..()

/obj/effect/landmark/npcbeacon
	name = "NPC beacon"
	var/directionwalk

/obj/effect/landmark/npcbeacon/directed
	name = "NPC traffic"
	icon = 'modular_darkpack/modules/deprecated/icons/effects/landmarks_static.dmi'
	icon_state = "npc"

/obj/effect/landmark/npcbeacon/directed/Initialize(mapload)
	. = ..()

	directionwalk = dir

/obj/effect/landmark/npcwall
	name = "NPC Wall"
	icon_state = "x"

/obj/effect/landmark/npcactivity
	name = "NPC Activity"
	icon = 'modular_darkpack/modules/deprecated/icons/effects/landmarks_static.dmi'
	icon_state = "bullets"

/obj/effect/landmark/npcability
	name = "NPC Ability"
	icon = 'modular_darkpack/modules/deprecated/icons/effects/landmarks_static.dmi'
	icon_state = "ability"

/// One ordered shortlist per visited origin, shared by every walker on it.
/// Only landmark membership and position are static for the lifetime of a row.
GLOBAL_LIST_EMPTY(npc_activity_routes)

/obj/effect/landmark/npcactivity/Initialize(mapload)
	. = ..()

	GLOB.npc_activities += src
	GLOB.npc_activity_routes.Cut()

/obj/effect/landmark/npcactivity/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	GLOB.npc_activity_routes.Cut()
	return ..()

/obj/effect/landmark/npcactivity/Destroy()
	GLOB.npc_activities -= src
	GLOB.npc_activity_routes.Cut()
	return ..()

/mob/living/carbon/human/npc/death()
	GLOB.move_manager.stop_looping(src)

	if (!last_attacker || (get_dist(src, last_attacker) >= 10) || key || hostile)
		return ..()

	if (istype(last_attacker, /mob/living/simple_animal/hostile))
		var/mob/living/simple_animal/hostile/HS = last_attacker
		if(HS.my_creator)
			SEND_SIGNAL(HS.my_creator, COMSIG_PATH_HIT, -1, 0, FALSE, 8)
			HS.my_creator.killed_count += 1
			if(!HS.my_creator.warrant && !HS.my_creator.ignores_warrant)
				if(HS.my_creator.killed_count >= 5)
					HS.my_creator.warrant = TRUE
					SEND_SOUND(HS.my_creator, sound('modular_darkpack/modules/deprecated/sounds/suspect.ogg', volume = 75))
					to_chat(HS.my_creator, span_userdanger("<b>ИДЁТ ПОЛИЦЕЙСКИЙ ШТУРМ</b>"))
				else
					SEND_SOUND(HS.my_creator, sound('modular_darkpack/modules/deprecated/sounds/sus.ogg', volume = 75))
					to_chat(HS.my_creator, span_userdanger("<b>ПОДОЗРИТЕЛЬНОЕ ДЕЙСТВИЕ (убийство)</b>"))
	else if (ishuman(last_attacker))
		var/mob/living/carbon/human/HM = last_attacker
		SEND_SIGNAL(HM, COMSIG_PATH_HIT, -1, 0, FALSE, 8)
		HM.killed_count += 1
		if(!HM.warrant && !HM.ignores_warrant)
			if(HM.killed_count >= 5)
				HM.warrant = TRUE
				SEND_SOUND(HM, sound('modular_darkpack/modules/deprecated/sounds/suspect.ogg', volume = 75))
				to_chat(HM, span_userdanger("<b>ИДЁТ ПОЛИЦЕЙСКИЙ ШТУРМ</b>"))
			else
				SEND_SOUND(HM, sound('modular_darkpack/modules/deprecated/sounds/sus.ogg', volume = 75))
				to_chat(HM, span_userdanger("<b>ПОДОЗРИТЕЛЬНОЕ ДЕЙСТВИЕ (убийство)</b>"))

	. = ..()

#define DORMANT_NPC_LIFE_STRIDE 5

/mob/living/carbon/human/npc/Life(seconds_per_tick = SSMOBS_DT)
	if (stat == DEAD)
		return

	// Only physiology waits. Behaviour below still runs once per live NPC tick.
	if(skipped_life_ticks < DORMANT_NPC_LIFE_STRIDE - 1 && life_can_wait())
		skipped_life_ticks++
	else
		var/elapsed = seconds_per_tick * (skipped_life_ticks + 1)
		skipped_life_ticks = 0
		. = ..(elapsed)

	if (pulledby && (prob(25) || aggressive))
		INVOKE_ASYNC(src, PROC_REF(Aggro), pulledby, TRUE)

	if (!can_npc_move())
		return
	nutrition = 400
	if (danger_source && get_dist(danger_source, src) < 7)
		last_threat_time = world.time
	if (fire_stacks >= 1)
		INVOKE_ASYNC(src, PROC_REF(execute_resist))

	// No patrol routes, unsticking steps or off-screen teleports during combat.
	if(danger_source)
		tupik_steps = 0
		return
	if (staying)
		return
	if (!walktarget && COOLDOWN_FINISHED(src, choose_path_cooldown))
		walktarget = ChoosePath()
		if(!walktarget)
			COOLDOWN_START(src, choose_path_cooldown, 2 SECONDS)
	if(walktarget)
		EVLOG_PATH(src, EVLOG_CATEGORY_MOVELOOPS, "Set walktarget: [walktarget]", list(loc, get_turf(walktarget)))
	if (loc == tupik_loc)
		tupik_steps += 1
	else
		tupik_loc = loc
		tupik_steps = 0

	if (tupik_steps <= 3)
		return
	// A forced walk may keep a civilian in the same place. Do not unstick
	// or teleport the target away from the effect that controls it.
	var/datum/move_loop/walk = move_packet?.running_loop
	if(walk && !owns_routine_loop(walk))
		return
	var/direction = pick(NORTH, SOUTH, WEST, EAST)
	var/turf/T = get_step(src, direction)
	face_atom(T)
	if(!skip_blocked_step(T, direction))
		step_to(src, T, 0)

	if (!walktarget || old_movement)
		return
	if (observed_by_player())
		return
	var/turf/old_loc = loc
	var/turf/new_loc = get_turf(walktarget)
	forceMove(new_loc)
	EVLOG_PATH(src, EVLOG_CATEGORY_MOVELOOPS, "Teleported using evil russian shitcode", list(old_loc, new_loc))

#undef DORMANT_NPC_LIFE_STRIDE

/// A dense, tile-sized walker cannot path to distance zero inside a solid adjacent tile.
/// Recheck after face_atom signals. Passing a blocked tile to step() instead would cause Bump.
/mob/living/carbon/human/npc/proc/skip_blocked_step(turf/target, direction)
	if(!density || !target || !isturf(loc) || get_step(src, direction) != target)
		return FALSE
	if(!occupies_whole_tile(src))
		return FALSE
	if(target.density)
		return TRUE
	for(var/atom/movable/blocker as anything in target.contents)
		if(blocker.density && blocker.loc == target && occupies_whole_tile(blocker))
			return TRUE
	return FALSE

/mob/living/carbon/human/npc/proc/occupies_whole_tile(atom/movable/body)
	return !body.step_x && !body.step_y && !body.bound_x && !body.bound_y && body.bound_width == ICON_SIZE_X && body.bound_height == ICON_SIZE_Y

/mob/living/carbon/human/npc/proc/CreateWay(direction)
	var/turf/location = get_turf(src)
	for(var/distance = 1 to 50)
		var/turf/next_location = get_step(location, direction)
		if(!next_location)
			return location
		location = next_location
		if(iswallturf(location))
			return location
		// DARKPACK TODO - reimplement decor
		/*
		if(A.density && !istype(A, /obj/structure/lamppost))
			return location
		*/
		if(GLOB.npc_wall_turfs[location]) // CORVAX EDIT CHANGE - SENDMAPS_LOAD, NPC landmarks leave only their turf. ORIGINAL: if(locate(/obj/effect/landmark/npcwall) in location)
			return get_step_towards(location, get_turf(src))
		if(GLOB.npc_beacon_turfs[location] && prob(50)) // CORVAX EDIT CHANGE - SENDMAPS_LOAD. ORIGINAL: if((locate(/obj/effect/landmark/npcbeacon) in location) && prob(50))
			stopturf = 1
			return get_step(location, direction)
	return location

/mob/living/carbon/human/npc/proc/ChoosePath()
	if(old_movement)
		return choose_street_direction()

	var/list/row = isturf(loc) ? GLOB.npc_activity_routes[loc] : null
	if(!row)
		row = find_route_candidates()
		if(isturf(loc))
			// Don't let a long round turn every visited turf into permanent state.
			if(length(GLOB.npc_activity_routes) >= 4096)
				GLOB.npc_activity_routes.Cut()
			GLOB.npc_activity_routes[loc] = row

	var/list/choices
	for(var/i in 2 to length(row))
		var/obj/effect/landmark/npcactivity/point = row[i]
		// Live approach markers may change. On a coincident point turn(0, 180)
		// can consume randomness, so never memoize this part of the choice.
		var/turf/approach = get_step(point, turn(get_dir(src, point), 180))
		if(!approach || !GLOB.npc_ability_turfs[approach])
			continue
		if(!choices)
			choices = list()
		choices += point
		if(abs(point.x - x) < 3 && abs(point.y - y) < 3)
			choices += point
	if(choices)
		return pick(choices)
	if(row[1])
		return row[1]
	if(length(GLOB.npc_activities))
		return pick(GLOB.npc_activities)

/// Slot 1 is the fallback. Slots 2..N are potential turns, in map order.
/mob/living/carbon/human/npc/proc/find_route_candidates()
	var/list/row = list(null)
	var/origin_x = x
	var/origin_y = y
	var/obj/effect/landmark/npcactivity/fallback
	var/best_distance
	for(var/obj/effect/landmark/npcactivity/point in GLOB.npc_activities)
		var/distance = get_dist(src, point)
		// The first landmark seeds the fallback even when adjacent. Ties keep the earlier one.
		if(!fallback || (distance > 1 && distance < best_distance))
			fallback = point
			best_distance = distance
		if(distance < 64 && (abs(point.x - origin_x) < 3 || abs(point.y - origin_y) < 3))
			row += point
	row[1] = fallback
	return row

/// CreateWay may consume randomness. Always scan in the original N, S, W, E order.
/mob/living/carbon/human/npc/proc/choose_street_direction()
	var/turf/north_steps = CreateWay(NORTH)
	var/turf/south_steps = CreateWay(SOUTH)
	var/turf/west_steps = CreateWay(WEST)
	var/turf/east_steps = CreateWay(EAST)
	var/turf/first
	var/turf/second
	var/turf/behind
	switch(dir)
		if(NORTH, SOUTH)
			first = west_steps
			second = east_steps
			behind = (dir == NORTH) ? south_steps : north_steps
		if(WEST, EAST)
			first = north_steps
			second = south_steps
			behind = (dir == WEST) ? east_steps : west_steps
	if(dir == NORTH || dir == SOUTH || dir == WEST || dir == EAST)
		var/first_distance = get_dist(src, first)
		var/second_distance = get_dist(src, second)
		if(first_distance >= 7 && second_distance >= 7)
			return pick(first, second)
		if(first_distance == second_distance)
			return pick(first, second, behind)
		if(prob(75))
			return (first_distance > second_distance) ? first : second

	var/list/far_ways = list()
	for(var/turf/way in list(north_steps, south_steps, west_steps, east_steps))
		if(get_dist(src, way) > 3)
			far_ways += way
	if(length(far_ways))
		return pick(far_ways)

/mob/living/carbon/human/npc/proc/can_npc_move(attempt_resist = TRUE)
	if(stat >= HARD_CRIT || (is_talking && !danger_source) || mind || client)
		return FALSE
	if((last_grab + 1.5 SECONDS) > world.time)
		return FALSE
	if(HAS_TRAIT(src, TRAIT_RESTRAINED) || HAS_TRAIT(src, TRAIT_IMMOBILIZED))
		return FALSE
	// Knockdown can block an NPC without either trait. Scan only after cheap checks pass.
	if(status_effects && IsIncapacitated())
		return FALSE

	// Resist is an action, not a pure check. Keep its roll last.
	if(!pulledby)
		return TRUE
	if(attempt_resist && !HAS_TRAIT(pulledby, TRAIT_CHARMER) && prob(10))
		execute_resist()
	return FALSE

/mob/living/proc/IsIncapacitated() //If we're incapacitated in any way
	return locate(/datum/status_effect/incapacitating) in status_effects || null

/mob/living/carbon/human/npc/proc/observed_by_player()
	// A spatial cell alone cannot tell us whether a client sees the NPC.
	// Only skip viewers() when all possible observers are trivially out of
	// range. Keep the engine query for remote eyes, containers and large games.
	if(length(GLOB.clients) <= 16)
		var/candidate = FALSE
		for(var/client/player)
			if(!player.mob || player.eye != player.mob || !isturf(player.mob.loc) || get_dist(player.mob, src) <= DEFAULT_SIGHT_DISTANCE)
				candidate = TRUE
				break
		if(!candidate)
			return FALSE
	for (var/mob/observing_mob in viewers(DEFAULT_SIGHT_DISTANCE, src))
		if (!observing_mob.client)
			continue
		return TRUE

	return FALSE

/mob/living/carbon/human/npc/proc/handle_automated_movement()
	if (!can_npc_move())
		return
	if(danger_source)
		if(isturf(loc))
			respond_to_danger(danger_source)
		return

	if(!walktarget && !staying && COOLDOWN_FINISHED(src, choose_path_cooldown))
		stopturf = rand(1, 2)
		walktarget = ChoosePath()
		if(!walktarget)
			COOLDOWN_START(src, choose_path_cooldown, 2 SECONDS)
		face_atom(walktarget)

	// Can't do anything if in a container
	if (!isturf(loc))
		return
	if(npc_is_dormant())
		return

	var/obj/effect/abstract/turf_fire/afraid_of_fire
	if(length(SSturf_fire.processing))
		afraid_of_fire = find_visible_fire()

	if(afraid_of_fire)
		avoid_hazard(afraid_of_fire)
		if(prob(25))
			emote("scream")
	else if(fleeing_from)
		var/mob/living/witness = fleeing_from
		avoid_hazard(witness)
		if(fleeing_from == witness && (QDELETED(witness) || IS_UNCONSCIOUS_OR_CRIT(witness) || !(witness in view(DEFAULT_SIGHT_DISTANCE, src))))
			fleeing_from = null
	else if(walktarget && !staying)
		npc_walk_to(walktarget)

	if(QDELETED(src) || !has_weapon || danger_source || !spawned_weapon)
		return
	if(get_active_held_item() == my_weapon)
		npc_stow_weapon()
	else
		has_weapon = FALSE

/// A new fire wakes the affected patrols on the next decision pass. Also
/// cover crossing into an already affected cell, including forced moves.
/mob/living/carbon/human/npc/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(length(SSturf_fire.processing) && decision_batch && !dormant && fire_may_be_near())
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

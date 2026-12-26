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

/// Life and the decision queue share the same retry interval if no route exists.
/mob/living/carbon/human/npc/proc/select_patrol_target()
	walktarget = ChoosePath()
	if(!walktarget)
		COOLDOWN_START(src, choose_path_cooldown, 2 SECONDS)

/mob/living/carbon/human/npc/proc/CreateWay(direction)
	var/turf/location = get_turf(src)
	for(var/distance = 1 to 50)
		var/turf/next_location = get_step(location, direction)
		if(!next_location)
			return location
		location = next_location
		if(iswallturf(location))
			return location
		if(GLOB.npc_wall_turfs[location])
			return get_step_towards(location, get_turf(src))
		if(GLOB.npc_beacon_turfs[location] && prob(50))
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

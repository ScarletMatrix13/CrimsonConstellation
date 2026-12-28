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

/mob/living/carbon/human/npc
	/// Per-walker memory. The shared graph never stores a walker's preferences.
	var/list/recent_stops
	var/last_patrol_dir
	var/turf/previous_patrol_tile
	var/patrol_reversals = 0

/// Count only consecutive reversals. A detour may legitimately start with one.
/mob/living/carbon/human/npc/proc/repeated_patrol_turn(turf/departure)
	patrol_reversals = loc == previous_patrol_tile ? patrol_reversals + 1 : 0
	previous_patrol_tile = departure
	if(patrol_reversals < 3)
		return FALSE
	patrol_reversals = 0
	return TRUE

/// A row connects nearby blocks and longer, almost straight street segments.
/// Cache geometry only. Windows, traffic, approach markers and water can change.
/mob/living/carbon/human/npc/proc/find_route_candidates()
	var/list/row = list(null)
	var/best_distance = INFINITY
	for(var/obj/effect/landmark/npcactivity/point in GLOB.npc_activities)
		if(point.z != z)
			continue
		var/distance = get_dist(src, point)
		if(!distance || distance >= 64)
			continue
		if(!row[1] || (distance > 1 && distance < best_distance))
			row[1] = point
			best_distance = distance
		if(distance <= 16 || abs(point.x - x) < 3 || abs(point.y - y) < 3)
			row += point
	return row

/mob/living/carbon/human/npc/proc/street_weight(turf/goal)
	var/distance = get_dist(src, goal)
	var/weight = distance < 4 ? 4 : 16
	if(recent_stops && (goal in recent_stops))
		weight = 2
	if(last_patrol_dir && (get_dir(src, goal) & REVERSE_DIR(last_patrol_dir)))
		weight = max(1, round(weight / 4))
	return weight

/// Prefer marked approaches. After joining the network, let an occasional
/// unmarked turn compete too. Dead ends can always send a walker back.
/mob/living/carbon/human/npc/proc/ChoosePath(list/rejected)
	if(old_movement)
		return choose_street_direction()
	var/list/row = GLOB.npc_activity_routes[loc]
	if(!row)
		row = find_route_candidates()
		if(length(GLOB.npc_activity_routes) >= 4096)
			GLOB.npc_activity_routes.Cut()
		GLOB.npc_activity_routes[loc] = row

	var/list/choices = list()
	for(var/i in 2 to length(row))
		var/obj/effect/landmark/npcactivity/point = row[i]
		if(rejected && rejected[point])
			continue
		var/turf/destination = get_turf(point)
		var/turf/approach = get_step(destination, REVERSE_DIR(get_dir(src, destination)))
		var/marked = GLOB.npc_ability_turfs[approach]
		if(!marked && !recent_stops && !rejected)
			continue
		choices[point] = street_weight(destination) * (marked ? 4 : 1)
	if(length(choices))
		return pick_weight(choices)
	if(!rejected)
		return row[1]

/// Street walkers also use this as a local fallback on levels with no markers.
/mob/living/carbon/human/npc/proc/CreateWay(direction, datum/can_pass_info/access_info)
	var/turf/here = get_turf(src)
	if(!access_info)
		access_info = new(src, no_id = TRUE)
	for(var/distance in 1 to 50)
		var/turf/next = get_step(here, direction)
		if(next == patrol_blocker || !npc_walkable_link(here, next, access_info))
			break
		here = next
		if(GLOB.npc_beacon_turfs[here] && prob(50))
			break
	return here

/mob/living/carbon/human/npc/proc/choose_street_direction()
	var/list/choices = list()
	for(var/direction in GLOB.cardinals)
		var/turf/goal = CreateWay(direction, patrol_access)
		if(goal != loc)
			choices[goal] = street_weight(goal)
	return pick_weight(choices)

/// Follow the long axis first, with room to shift lanes when it is blocked.
/// Each accepted step reduces Manhattan distance, so a segment cannot loop.
/mob/living/carbon/human/npc/proc/street_segment(turf/goal)
	if(!goal || goal == loc || goal.z != z || !npc_safe_ground(goal))
		return
	var/list/steps = list()
	var/turf/here = loc
	while(here != goal)
		var/direction = get_dir(here, goal)
		var/primary = abs(here.x - goal.x) > abs(here.y - goal.y) ? (direction & (EAST|WEST)) : (direction & (NORTH|SOUTH))
		var/turf/next = get_step(here, primary)
		if(next == patrol_blocker || !npc_walkable_link(here, next, patrol_access))
			if(primary == direction)
				return
			next = get_step(here, direction & ~primary)
			if(next == patrol_blocker || !npc_walkable_link(here, next, patrol_access))
				return
		steps += next
		here = next
	return reverse_range(steps)

/mob/living/carbon/human/npc/proc/plan_street_walk()
	patrol_access = new(src, no_id = TRUE)
	if(!old_movement)
		var/list/rejected
		for(var/attempt in 1 to 4)
			var/atom/point = ChoosePath(rejected)
			if(!point)
				break
			var/list/steps = street_segment(get_turf(point))
			if(length(steps))
				return steps
			LAZYSET(rejected, point, TRUE)
	return street_segment(choose_street_direction())

/// Only voluntary patrols use these rules. Never veto Move() for a push, a fall,
/// a power, or the combat AI.
/proc/npc_open_water(turf/tile)
	return iswaterturf(tile) && !HAS_TRAIT(tile, TRAIT_IMMERSE_STOPPED)

/proc/npc_safe_ground(turf/open/tile, swimming = FALSE)
	if(!isopenturf(tile) || tile.density || tile.turf_fire || tile.active_hotspot)
		return FALSE
	if(!isgroundlessturf(tile))
		return TRUE
	if(iswaterturf(tile))
		return !npc_open_water(tile) || (swimming && !istype(tile, /turf/open/water/acid))
	if(istype(tile, /turf/open/chasm))
		return HAS_TRAIT(tile, TRAIT_CHASM_STOPPED)
	if(istype(tile, /turf/open/lava))
		return HAS_TRAIT(tile, TRAIT_LAVA_STOPPED)
	return isopenspaceturf(tile) && !tile.zPassOut(DOWN)

/proc/npc_public_route(turf/tile)
	var/area/room = tile.loc
	return room.outdoors || room.type == /area/vtm/interior/sewer

/// All paths consist of cardinal edges. A diagonal BYOND Move may take either
/// intermediate tile, including the wet one. Check windows from the actual edge.
/mob/living/carbon/human/npc/proc/npc_walkable_link(turf/from, turf/destination, datum/can_pass_info/access_info, leaving_water = FALSE)
	if(!destination || from == destination || (!leaving_water && GLOB.npc_wall_turfs[destination]))
		return FALSE
	if(!npc_safe_ground(destination, leaving_water && npc_open_water(from)))
		return FALSE
	var/obj/structure/vampdoor/door = locate() in destination
	var/allowed_entry = pursuit && inspection_site && (destination == pursuit.threshold || (from == pursuit.threshold && destination == pursuit.waypoint))
	if(!leaving_water)
		// Once inside, never shortcut across the street or through a new breach.
		if(home_building && !allowed_entry && GLOB.npc_buildings[from] == home_building && GLOB.npc_buildings[destination] != home_building)
			return FALSE
		if(npc_public_route(from) && !npc_public_route(destination) && !(home_building && GLOB.npc_buildings[destination] == home_building))
			// A local search may cross only the specific observed entrance.
			if(!allowed_entry && (!door || !can_escort_through(door)))
				return FALSE
			allowed_entry = TRUE

	var/obj/structure/stairs/exit_stair = locate() in from
	if(exit_stair && exit_stair.dir == get_dir(from, destination) && exit_stair.isTerminator())
		return FALSE
	var/obj/structure/stairs/entry_stair = locate() in destination
	if(entry_stair && entry_stair.dir == get_dir(destination, from) && entry_stair.isTerminator())
		return FALSE
	if(door?.density)
		if((!home_post && !allowed_entry && npc_public_route(from)) || !door.closed || door.door_broken)
			return FALSE
		if(door.locked)
			var/datum/can_pass_info/npc_route/route = access_info
			if(!istype(route) || leaving_water || !can_unlock_on_route(door))
				return FALSE
			route.permitted_door = door
			var/clear = !from.LinkBlockedWithAccess(destination, route)
			route.permitted_door = null
			return clear
	return !from.LinkBlockedWithAccess(destination, access_info)

#define NPC_SEARCH_SLICE 64
#define NPC_SEARCH_LIMIT 4096

/// Rare searches for displaced residents and pedestrians pushed indoors or
/// into water. The ordered parent table doubles as a FIFO. Each decision
/// handles a bounded slice, even if a large building has a locked entrance.
/datum/npc_route_search
	var/turf/origin
	var/turf/preferred
	/// Distinguishes arrival at the origin (no steps) from no route.
	var/turf/reached
	var/turf/alternative
	var/turf/avoid
	var/leaving_water
	var/list/parents = list()
	var/cursor = 1
	var/finished = FALSE
	var/datum/can_pass_info/access_info

/datum/npc_route_search/New(mob/living/carbon/human/npc/walker, turf/blocked)
	origin = walker.loc
	parents[origin] = origin
	avoid = blocked
	leaving_water = npc_open_water(origin)
	if(!leaving_water && !walker.inspection_site && walker.home_post && walker.npc_safe_post(walker.home_post))
		preferred = walker.home_post
	access_info = new /datum/can_pass_info/npc_route(walker, no_id = TRUE)

/// The first reachable intact room is the nearest by walking distance. Prefer
/// the original post if intact, even when another wing was reached earlier.
/datum/npc_route_search/proc/advance(mob/living/carbon/human/npc/walker)
	// A noise warrants a short local check, never a search across the city.
	var/limit = walker.inspection_site ? 3 * NPC_SEARCH_SLICE : NPC_SEARCH_LIMIT
	var/end = min(cursor + NPC_SEARCH_SLICE, limit + 1)
	while(cursor <= length(parents) && cursor < end)
		var/turf/here = parents[cursor++]
		if(leaving_water)
			if(npc_safe_ground(here))
				return finish(here)
		else if(walker.inspection_site)
			if(walker.at_inspection_point(here))
				return finish(here)
		else if(!walker.home_post)
			if(npc_public_route(here))
				return finish(here)
		else if(here == preferred)
			return finish(here)
		else if(!alternative && walker.npc_safe_post(here))
			alternative = here
			if(!preferred)
				return finish(here)

		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(here, direction)
			if(!next || parents[next] || next == avoid)
				continue
			if(walker.npc_walkable_link(here, next, access_info, leaving_water))
				parents[next] = here
		if(walker.home_building && !walker.inspection_site && !leaving_water)
			for(var/turf/landing as anything in walker.home_building.stair_links[here])
				if(!parents[landing] && landing != avoid && walker.npc_stair_step(here, landing))
					parents[landing] = here

	if(cursor > length(parents) || cursor > limit)
		return finish(alternative)

/datum/npc_route_search/proc/finish(turf/end)
	finished = TRUE
	reached = end
	if(!end || end == origin)
		return
	return npc_path_backwards(parents, end, origin)

/// A* for known same-floor destinations only. The other searches above need
/// the closest safe room, shore or sound, so retain their breadth-first order.
/datum/npc_route_search/directed
	var/list/destinations
	var/list/cost = list()
	var/list/frontier = list()
	var/lowest_score

/datum/npc_route_search/directed/New(mob/living/carbon/human/npc/walker, turf/blocked, list/goals)
	..(walker, blocked)
	destinations = goals
	cost[origin] = 0
	lowest_score = remaining_steps(origin)
	frontier["[lowest_score]"] = list(origin)

/// Each legal edge costs one cardinal step. Distance to the nearest goal is
/// a lower bound and changes by at most one, even when the nearest door changes.
/datum/npc_route_search/directed/proc/remaining_steps(turf/tile)
	. = INFINITY
	for(var/turf/goal as anything in destinations)
		. = min(., abs(tile.x - goal.x) + abs(tile.y - goal.y))

/datum/npc_route_search/directed/advance(mob/living/carbon/human/npc/walker)
	var/end = min(cursor + NPC_SEARCH_SLICE, NPC_SEARCH_LIMIT + 1)
	while(length(frontier) && cursor < end)
		// Scores never decrease. Neighbours can only enter the current
		// bucket or the next two. Pop from the tail to favour deeper ties.
		var/key = "[lowest_score]"
		var/list/bucket = frontier[key]
		if(!length(bucket))
			lowest_score++
			continue
		var/turf/here = bucket[length(bucket)]
		--bucket.len
		if(!length(bucket))
			frontier -= key
		cursor++
		if(cost[here] + remaining_steps(here) != lowest_score)
			continue // A shorter route replaced this queued entry.
		if(here in destinations)
			return finish(here)

		var/steps = cost[here] + 1
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(here, direction)
			if(!next || next == avoid || (!isnull(cost[next]) && cost[next] <= steps))
				continue
			if(!walker.npc_walkable_link(here, next, access_info))
				continue
			parents[next] = here
			cost[next] = steps
			var/score = steps + remaining_steps(next)
			LAZYADDASSOCLIST(frontier, "[score]", next)

	if(!length(frontier) || cursor > NPC_SEARCH_LIMIT)
		return finish(null)

#undef NPC_SEARCH_SLICE
#undef NPC_SEARCH_LIMIT

/// Pop from the tail. No shifting the rest of the route on each step.
/proc/npc_path_backwards(list/parents, turf/end, turf/origin)
	var/list/path = list()
	while(end != origin)
		path += end
		end = parents[end]
	return path

/// A temporary obstruction gets two normal movement attempts. Then splice a
/// short complete detour into the remaining route, never just one sideways step.
/mob/living/carbon/human/npc/proc/bypass_patrol_obstacle(turf/blocked)
	var/count = length(patrol_steps)
	if(count < 2)
		return FALSE
	var/list/rejoin = list()
	for(var/i in max(1, count - 6) to count - 1)
		var/turf/goal = patrol_steps[i]
		if(goal.z == z)
			rejoin[goal] = i
	var/list/parents = list()
	parents[loc] = loc
	var/cursor = 1
	while(cursor <= length(parents) && cursor <= 48)
		var/turf/here = parents[cursor++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(here, direction)
			if(!next || parents[next] || next == blocked || !npc_walkable_link(here, next, patrol_access))
				continue
			if((here == loc && skip_blocked_step(next, direction)) || (locate(/mob/living) in next))
				continue
			parents[next] = here
			if(rejoin[next])
				patrol_steps.Cut(rejoin[next])
				patrol_steps += npc_path_backwards(parents, next, loc)
				return TRUE
	return FALSE

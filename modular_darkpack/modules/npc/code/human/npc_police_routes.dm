/// A dispatch and a convoy use the same sliced search and the normal movement
/// loop. Only a convoy can cross a station entrance. No master key is granted.
/mob/living/carbon/human/npc/proc/can_escort_through(obj/structure/vampdoor/door)
	return FALSE

/mob/living/carbon/human/npc/police/can_escort_through(obj/structure/vampdoor/door)
	if(QDELETED(arrested_criminal) || arrested_criminal.stat == DEAD || !arrested_criminal.handcuffed || pulling != arrested_criminal || mind || client)
		return FALSE
	var/area/room = get_area(door)
	return room?.type == /area/vtm/interior/police && door.lock_id == LOCKACCESS_POLICE && !door.locked && !door.door_broken

/// Only check occupancy at the intended stop. A person walking across a
/// distant route should not make the entire street impassable to A*.
/proc/npc_destination_occupied(turf/tile, mob/living/walker, mob/living/companion)
	for(var/mob/living/occupant in tile)
		if(occupant.density && occupant != walker && occupant != companion)
			return TRUE
	return FALSE

/// A pulled person follows one step behind. Plan an extra step after the
/// entrance, turning into the lobby if somebody is standing straight ahead.
/mob/living/carbon/human/npc/police/proc/escort_clearance(turf/entry, inward, datum/can_pass_info/access)
	for(var/direction in list(inward, turn(inward, 90), turn(inward, -90)))
		var/turf/tile = get_step(entry, direction)
		if(tile == patrol_blocker || get_area(tile) != get_area(entry) || (locate(/obj/structure/vampdoor) in tile))
			continue
		if(!npc_destination_occupied(tile, src, arrested_criminal) && npc_walkable_link(entry, tile, access))
			return tile

/// Map each reachable entrance to its own final step. Planning straight to
/// that step could take the neighbouring door and leave the prisoner on it.
/mob/living/carbon/human/npc/police/proc/station_approaches()
	var/list/inside = list()
	var/list/outside = list()
	var/datum/can_pass_info/access = new(src, no_id = TRUE)
	for(var/turf/threshold as anything in get_area_turfs(/area/vtm/interior/police, z))
		var/obj/structure/vampdoor/door = locate() in threshold
		if(door?.lock_id != LOCKACCESS_POLICE)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/street = get_step(threshold, direction)
			if(!npc_safe_ground(street) || !npc_public_route(street))
				continue
			if(!npc_destination_occupied(street, src, arrested_criminal))
				outside += street
			if(!can_escort_through(door))
				continue
			var/inward = turn(direction, 180)
			var/turf/entry = get_step(threshold, inward)
			if(get_area(entry) != get_area(threshold) || !npc_safe_ground(entry) || (locate(/obj/structure/vampdoor) in entry))
				continue
			if(npc_destination_occupied(entry, src, arrested_criminal))
				continue
			var/turf/clearance = escort_clearance(entry, inward, access)
			if(clearance)
				inside[entry] = clearance
	var/area/room = get_area(src)
	if(length(inside) || room?.type == /area/vtm/interior/police)
		return inside
	return outside

/mob/living/carbon/human/npc/police/proc/at_station()
	if(!arrested_criminal?.handcuffed || !Adjacent(arrested_criminal))
		return FALSE
	var/area/room = get_area(src)
	return room?.type == /area/vtm/interior/police && room == get_area(arrested_criminal) \
		&& !(locate(/obj/structure/vampdoor) in loc) && !(locate(/obj/structure/vampdoor) in arrested_criminal.loc)

/mob/living/carbon/human/npc/police/proc/escort_arrested_criminal()
	if(pulling != arrested_criminal)
		start_pulling(arrested_criminal, state = GRAB_AGGRESSIVE)
	if(!walktarget && !patrol_search && at_station())
		staying = TRUE
		arrest_destination = loc

/mob/living/carbon/human/npc/police/needs_route()
	if(npc_open_water(loc))
		return ..()
	if(arresting_criminal)
		return FALSE
	if(arrested_criminal)
		return !walktarget && arrested_criminal.handcuffed && !at_station()
	if(door_call)
		return !walktarget
	return ..()

/// A responding street patrol must be able to cross empty blocks between
/// players. Only the assigned officer stays awake until arrival or cancellation.
/mob/living/carbon/human/npc/police/npc_is_dormant()
	if(door_call || (arrested_criminal && !at_station() && COOLDOWN_FINISHED(src, choose_path_cooldown)))
		COOLDOWN_START(src, dormancy_check_cooldown, 2 SECONDS)
		dormant = FALSE
		return FALSE
	return ..()

/mob/living/carbon/human/npc/police/select_patrol_target()
	if(npc_open_water(loc) || (!arrested_criminal && !door_call))
		return ..()
	if(walktarget || !COOLDOWN_FINISHED(src, choose_path_cooldown))
		return
	if(arrested_criminal && (!arrested_criminal.handcuffed || pulling != arrested_criminal))
		return
	if(patrol_search && (patrol_search.origin != loc || !istype(patrol_search, /datum/npc_route_search/directed)))
		reset_patrol()
		return
	if(!patrol_search)
		var/list/goals = arrested_criminal ? station_approaches() : door_call.inspection_tiles()
		if(!length(goals))
			// A temporary crowd is not a permanent route failure.
			patrol_blocker = null
			COOLDOWN_START(src, choose_path_cooldown, arrested_criminal ? 10 SECONDS : 2 SECONDS)
			return
		patrol_search = new /datum/npc_route_search/directed(src, patrol_blocker, goals)
		patrol_blocker = null
	var/datum/npc_route_search/directed/search = patrol_search
	var/list/steps = search.advance(src)
	if(patrol_search != search || !search.finished)
		return
	patrol_search = null
	door_call?.trace("search checked=[search.cursor-1] steps=[length(steps)] reached=[!!search.reached]")
	if(!search.reached)
		route_unavailable()
		return
	if(arrested_criminal)
		var/turf/clearance = search.destinations[search.reached]
		if(clearance)
			// Patrol paths are stored in reverse order, with the last step first.
			LAZYINSERT(steps, 1, clearance)
		arrest_destination = clearance || search.reached
	if(!length(steps))
		finish_patrol()
		return
	patrol_access = search.access_info
	patrol_steps = steps
	begin_patrol()

/mob/living/carbon/human/npc/police/proc/route_unavailable()
	if(door_call)
		LAZYADD(door_call.unreachable, WEAKREF(src))
		door_call.release("no path", retry = TRUE)
		return
	// The next attempt rechecks the doors. Never restart a failed search every tick.
	COOLDOWN_START(src, choose_path_cooldown, 10 SECONDS)

/// Someone may have stepped onto the chosen tile while the patrol was
/// walking. A clear view from one step away is enough to inspect an entrance.
/mob/living/carbon/human/npc/police/patrol_blocked(turf/blocked)
	if(door_call && blocked == walktarget && !is_blind() && door_call.site.z == z && (door_call.door in view(2, src)))
		finish_patrol()
		return
	return ..()

/mob/living/carbon/human/npc/police/finish_patrol()
	if(door_call)
		var/turf/site = door_call.site
		door_call.close("inspected")
		face_atom(site)
		COOLDOWN_START(src, choose_path_cooldown, 2 SECONDS)
		return
	if(arrested_criminal && !swimming_to_shore)
		reset_patrol()
		if(at_station())
			staying = TRUE
		else
			COOLDOWN_START(src, choose_path_cooldown, 10 SECONDS)
		return
	return ..()

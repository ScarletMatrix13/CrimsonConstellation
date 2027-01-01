/// A noise needs only a view of the entrance. A pursuit has an exact side
/// to approach, then up to two nearby places to check. All legs use the same
/// 64-node slices and local search budget as a noise investigation.
/mob/living/carbon/human/npc/proc/at_inspection_point(turf/here)
	if(pursuit?.waypoint)
		return here == pursuit.waypoint
	return here.z == inspection_site.z && get_dist(here, inspection_site) <= 1

/mob/living/carbon/human/npc/proc/next_inspection_leg(turf/goal)
	var/datum/npc_pursuit/trail = pursuit
	var/turf/site = inspection_site
	reset_patrol()
	pursuit = trail
	inspection_site = site
	trail.waypoint = goal
	SShumannpcpool.wake(src)
	return TRUE

/mob/living/carbon/human/npc/proc/advance_investigation()
	if(check_pursuit())
		return TRUE
	var/datum/npc_pursuit/trail = pursuit
	if(trail.entrance)
		var/obj/structure/vampdoor/door = trail.entrance.resolve()
		if(!door || door.loc != trail.threshold || !Adjacent(door) || is_blind() || !(door in view(1, src)))
			return FALSE
		face_atom(door)
		var/turf/inside = get_step(door, trail.direction)
		if(!npc_safe_ground(inside) || !npc_safe_ground(door.loc))
			return FALSE
		if(door.closed)
			// A visible person on the other side of a locked glass door
			// cannot bait security into unlocking it without a crossing.
			if(door.locked && (!trail.observed_crossing || !service_key_for(door)))
				return try_other_entrance(door)
			if(!open_for_passage(door, allow_key = TRUE) || pursuit != trail)
				return FALSE
		trail.entrance = null
		return next_inspection_leg(inside)

	// Look around corners without selecting a room based on a hidden target.
	if(!trail.checks_left)
		return FALSE
	trail.checks_left--
	var/heading = trail.direction || npc_heading(src, inspection_site) || dir
	var/datum/can_pass_info/access = new(src, no_id = TRUE)
	for(var/turn_angle in list(0, 90, -90))
		var/direction = turn(heading, turn_angle)
		var/turf/next = get_step(src, direction)
		if(!next || get_dist(next, inspection_site) > 3 || next == trail.threshold || (locate(/obj/structure/vampdoor) in next))
			continue
		if(!npc_walkable_link(loc, next, access) || npc_destination_occupied(next, src))
			continue
		trail.direction = direction
		face_atom(next)
		return next_inspection_leg(next)
	return FALSE

/// Only consider a visible alternative along the same facade. This is a
/// bounded local check, never a scan of all doors in a building or on a Z.
/mob/living/carbon/human/npc/proc/try_other_entrance(obj/structure/vampdoor/door)
	if(pursuit.tried_alternative)
		return FALSE
	pursuit.tried_alternative = TRUE
	var/direction = pursuit.direction
	var/turf/beyond = get_step(door, direction)
	for(var/obj/structure/vampdoor/other in view(3, src))
		if(other == door || other.door_broken || other.locked || other.GetComponent(/datum/component/door_ownership))
			continue
		var/turf/approach = get_step(other, REVERSE_DIR(direction))
		var/turf/inside = get_step(other, direction)
		if(!npc_safe_ground(approach) || !npc_safe_ground(inside) || !npc_safe_ground(other.loc))
			continue
		if(get_area(approach) != get_area(src) || get_area(inside) != get_area(beyond) || GLOB.npc_buildings[inside] != GLOB.npc_buildings[beyond])
			continue
		if((direction & (NORTH|SOUTH)) ? door.y != other.y : door.x != other.x)
			continue
		pursuit.observed_crossing = FALSE
		pursuit.threshold = other.loc
		pursuit.entrance = WEAKREF(other)
		return next_inspection_leg(approach)
	return try_forced_entry(door)

/mob/living/carbon/human/npc/proc/try_forced_entry(obj/structure/vampdoor/door)
	return FALSE

/// A hit on a door, a warrant and a radio report are never grounds for
/// breaking in. Only the officer attacked with lethal force has this option.
/mob/living/carbon/human/npc/police/try_forced_entry(obj/structure/vampdoor/door)
	if(!pursuit.observed_crossing || pursuit.door_charge || !can_finish_breach(pursuit, door))
		return FALSE
	var/datum/npc_police_attack/record = LAZYACCESS(police_attack_records, pursuit.suspect)
	if(!record?.last_lethal_attack || record.last_lethal_attack + 5 SECONDS < world.time)
		return FALSE
	pursuit.breaching = TRUE
	var/datum/npc_pursuit/trail = pursuit
	next_inspection_leg(loc)
	INVOKE_ASYNC(src, PROC_REF(attempt_forced_entry), trail, door)
	return TRUE

/mob/living/carbon/human/npc/police/proc/can_finish_breach(datum/npc_pursuit/trail, obj/structure/vampdoor/door)
	if(QDELETED(src) || QDELETED(door) || pursuit != trail || !inspection_site || !can_npc_move() || pulling || pulledby || !Adjacent(door) || is_blind())
		return FALSE
	var/mob/living/target = trail.suspect.resolve()
	if(!target || target.stat == DEAD || target.z != z || danger_source || arresting_criminal || arrested_criminal || world.time >= trail.expires)
		return FALSE
	if(door.loc != trail.threshold || door.door_broken || !door.closed || !door.locked || service_key_for(door))
		return FALSE
	switch(door.lock_id)
		if(LOCKACCESS_POLICE, LOCKACCESS_POLICE_SECURE, LOCKACCESS_POLICE_CAPTAIN, LOCKACCESS_FEDERAL, LOCKACCESS_DISPATCH)
			return FALSE
	return !istype(get_area(door), /area/vtm/interior/police) && !(home_building && GLOB.npc_buildings[door.loc] == home_building)

/mob/living/carbon/human/npc/police/proc/attempt_forced_entry(datum/npc_pursuit/trail, obj/structure/vampdoor/door)
	if(!can_finish_breach(trail, door))
		if(pursuit == trail)
			reset_patrol()
		return
	door.bash_door(src, CALLBACK(src, PROC_REF(can_finish_breach), trail, door))
	if(QDELETED(src) || pursuit != trail)
		return
	trail.breaching = FALSE
	// If somebody unlocked the door during the wind-up, keep the same
	// investigation and use the normal entrance on the next decision.
	if(QDELETED(door) || (door.closed && door.locked && !door.door_broken && !service_key_for(door)))
		reset_patrol()
	SShumannpcpool.wake(src)

/// Only ordinary street entrances. An internal police lock never qualifies.
/obj/structure/vampdoor/proc/is_station_entrance()
	var/area/room = get_area(src)
	return lock_id == LOCKACCESS_POLICE && room?.type == /area/vtm/interior/police && borders_street()

/obj/structure/vampdoor/proc/borders_street()
	for(var/direction in GLOB.cardinals)
		var/turf/outside = get_step(src, direction)
		if(isopenturf(outside) && npc_public_route(outside))
			return TRUE
	return FALSE

/// Only public-facing business doors. Apartments, faction rooms and higher
/// clearance locks in the same footprint are not staff entrances.
/obj/structure/vampdoor/proc/is_staff_entrance()
	if(!lock_id || !borders_street() || GetComponent(/datum/component/door_ownership))
		return FALSE
	if(istype(get_area(src), /area/vtm/interior/shop) && findtext(lock_id, "npc") == 1)
		return TRUE
	switch(lock_id)
		if(LOCKACCESS_BANK, LOCKACCESS_CLINIC, LOCKACCESS_JAZZ_CLUB, LOCKACCESS_THEATRE, LOCKACCESS_PENTEX, LOCKACCESS_SUPPLY, LOCKACCESS_STRIP)
			return TRUE
	return FALSE

/datum/npc_building
	/// Weak door -> original lock. A new door or lock must not inherit access.
	var/list/staff_entrances

/// Once per guarded building, after the map's access helpers have run.
/datum/npc_building/proc/index_staff_entrances()
	if(!isnull(staff_entrances))
		return
	staff_entrances = list()
	for(var/turf/tile as anything in original_floors)
		var/obj/structure/vampdoor/door = locate() in tile
		if(door?.is_staff_entrance())
			staff_entrances[WEAKREF(door)] = door.lock_id

/// Access belongs to the AI and its post. There is no item to loot, copy or
/// transfer with a wallet, and a player controlling this body gets no access.
/mob/living/carbon/human/npc/proc/has_service_access(obj/structure/vampdoor/door)
	if(client || mind || IS_UNCONSCIOUS_OR_CRIT(src) || QDELETED(door) || !isturf(door.loc) || door.door_broken || !door.lock_id)
		return FALSE
	if(door.GetComponent(/datum/component/door_ownership))
		return FALSE
	if(istype(src, /mob/living/carbon/human/npc/police))
		return door.is_station_entrance()
	if(!home_building || !home_building.original_floors[door.loc] || !is_private_guard())
		return FALSE
	return home_building.staff_entrances?[WEAKREF(door)] == door.lock_id

/// Both route planning and the actual opening must agree on the task.
/// A report, a noise and a glimpse through glass are not witnessed crossings.
/mob/living/carbon/human/npc/proc/can_unlock_on_route(obj/structure/vampdoor/door)
	if(inspection_site)
		return pursuit?.observed_crossing && pursuit.threshold == door.loc && pursuit.entrance?.resolve() == door \
			&& world.time < pursuit.expires && has_service_access(door)
	return home_post && home_building && home_building.original_floors[door.loc] && has_service_access(door)

/mob/living/carbon/human/npc/police/can_unlock_on_route(obj/structure/vampdoor/door)
	if(door_call)
		return FALSE
	if(arrested_criminal)
		return can_escort_through(door)
	return ..()

/// LinkBlockedWithAccess still checks the windows, furniture and any second
/// door on this edge. Never give other pathfinders the service exception.
/datum/can_pass_info/npc_route
	var/obj/structure/vampdoor/permitted_door

/// A passage belongs to a single opening, never to the next use of the door.
/datum/npc_door_passage
	var/datum/weakref/opener
	var/datum/weakref/companion
	var/turf/threshold
	var/old_lock_id
	var/relock
	var/deadline

/obj/structure/vampdoor
	var/datum/npc_door_passage/npc_passage

/// One local subscription for the lifetime of this opening. Replacing the
/// door state invalidates any queued close, even if it is opened again.
/obj/structure/vampdoor/proc/set_npc_passage(datum/npc_door_passage/passage)
	if(npc_passage)
		UnregisterSignal(npc_passage.threshold, COMSIG_ATOM_EXITED)
	npc_passage = passage
	if(passage)
		passage.threshold = loc
		RegisterSignal(loc, COMSIG_ATOM_EXITED, PROC_REF(on_passage_exit))

/obj/structure/vampdoor/proc/on_passage_exit(turf/source, atom/movable/departed)
	SIGNAL_HANDLER
	if(isliving(departed))
		// Let Move() finish moving the person being pulled, too.
		addtimer(CALLBACK(src, PROC_REF(finish_npc_passage), npc_passage), 1 TICKS, TIMER_UNIQUE)

/mob/living/carbon/human/npc/proc/open_for_passage(obj/structure/vampdoor/door)
	if(QDELETED(door) || !door.closed || door.door_broken || !Adjacent(door) || !can_npc_move())
		return FALSE
	if(door.locked && !can_unlock_on_route(door))
		return FALSE
	var/datum/npc_door_passage/passage = new
	passage.opener = WEAKREF(src)
	passage.old_lock_id = door.lock_id
	passage.relock = door.locked
	passage.deadline = world.time + 5 SECONDS
	if(isliving(pulling))
		passage.companion = WEAKREF(pulling)
	if(door.locked && (!door.toggle_lock(src) || door.locked))
		return FALSE
	door.open_door(src, passage)
	if(QDELETED(door) || door.npc_passage != passage)
		return FALSE
	// A look through an entrance or an aborted approach may have no exit.
	addtimer(CALLBACK(door, TYPE_PROC_REF(/obj/structure/vampdoor, finish_npc_passage), passage), 1.5 SECONDS)
	return TRUE

/// Never operate a door from across the map. A cuffed person takes one more
/// step to clear the threshold. Give bystanders time to move, without forcing.
/obj/structure/vampdoor/proc/finish_npc_passage(datum/npc_door_passage/passage)
	if(!passage || npc_passage != passage)
		return
	if((locate(/mob/living) in loc) && world.time < passage.deadline)
		// No polling. The last person leaving triggers the next check.
		addtimer(CALLBACK(src, PROC_REF(finish_npc_passage), passage), passage.deadline - world.time, TIMER_UNIQUE)
		return
	set_npc_passage(null)
	var/mob/living/carbon/human/npc/officer = passage.opener.resolve()
	if(loc != passage.threshold || closed || locked || door_broken || lock_id != passage.old_lock_id || (locate(/mob/living) in loc))
		return
	if(!officer?.can_npc_move() || officer.z != z || !isturf(officer.loc))
		return
	var/mob/living/companion = passage.companion?.resolve()
	if(get_dist(src, officer) > (companion ? 2 : 1))
		return
	if(companion && (officer.pulling != companion || companion.z != z || !officer.Adjacent(companion) || get_area(companion) != get_area(officer)))
		return
	close_door(officer)
	if(passage.relock && closed && !locked && lock_id == passage.old_lock_id && officer.has_service_access(src))
		toggle_lock(officer)

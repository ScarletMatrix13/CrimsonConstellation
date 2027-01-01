/// A service key is a real item. Stealing the wallet also removes access.
/// Keep the ordinary list empty so copying the tag cannot open other locks.
/obj/item/vamp/keys/npc_service
	name = "служебные ключи"
	accesslocks = list()
	var/station = FALSE
	/// Weak door -> original lock. Rebuilding or rekeying an entrance revokes it.
	var/list/entrances

/obj/item/vamp/keys/npc_service/fits_door(obj/structure/vampdoor/door)
	if(!door.lock_id || door.door_broken || door.GetComponent(/datum/component/door_ownership))
		return FALSE
	if(station)
		return door.is_station_entrance()
	return LAZYACCESS(entrances, WEAKREF(door)) == door.lock_id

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
/// clearance locks in the same footprint must never end up on a guard's ring.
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
	var/list/staff_entrances

/// Once per guarded building, after the map's access helpers have run.
/datum/npc_building/proc/get_staff_entrances()
	if(isnull(staff_entrances))
		staff_entrances = list()
		for(var/turf/tile as anything in original_floors)
			var/obj/structure/vampdoor/door = locate() in tile
			if(door?.is_staff_entrance())
				staff_entrances[WEAKREF(door)] = door.lock_id
	return staff_entrances

/mob/living/carbon/human/npc/proc/issue_service_key()
	if(!home_building || !is_private_guard())
		return
	var/list/entrances = home_building.get_staff_entrances()
	if(!length(entrances))
		return
	var/obj/item/vamp/keys/npc_service/key = new(src)
	key.entrances = entrances
	return key

/mob/living/carbon/human/npc/police/issue_service_key()
	var/obj/item/vamp/keys/npc_service/key = new(src)
	key.station = TRUE
	return key

/// A guard or station officer can get back to their own post after a chase.
/// Planning and taking the step independently recheck the key. An inspection
/// never uses this exception, even when it happens to be next to that post.
/mob/living/carbon/human/npc/proc/can_unlock_on_route(obj/structure/vampdoor/door)
	return !inspection_site && home_building && GLOB.npc_buildings[door.loc] == home_building && is_npc_security() && service_key_for(door)

/mob/living/carbon/human/npc/police/can_unlock_on_route(obj/structure/vampdoor/door)
	if(arrested_criminal)
		return can_escort_through(door)
	return !door_call && ..()

/mob/living/carbon/human/npc/proc/service_key_for(obj/structure/vampdoor/door)
	if(QDELETED(npc_wallet) || get(npc_wallet, /mob) != src || mind || client)
		return
	for(var/obj/item/vamp/keys/npc_service/key in npc_wallet)
		if(!QDELETED(key) && key.fits_door(door))
			return key

/// LinkBlockedWithAccess still checks the windows, furniture and any second
/// door on this edge. Never give other pathfinders the service exception.
/datum/can_pass_info/npc_route
	var/obj/structure/vampdoor/keyed_door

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

/mob/living/carbon/human/npc/proc/open_for_passage(obj/structure/vampdoor/door, allow_key = FALSE)
	if(QDELETED(door) || !door.closed || door.door_broken || !Adjacent(door) || !can_npc_move())
		return FALSE
	var/datum/npc_door_passage/passage = new
	passage.opener = WEAKREF(src)
	passage.old_lock_id = door.lock_id
	passage.relock = door.locked
	passage.deadline = world.time + 5 SECONDS
	if(isliving(pulling))
		passage.companion = WEAKREF(pulling)
	if(door.locked)
		if(!allow_key)
			return FALSE
		var/obj/item/vamp/keys/npc_service/key = service_key_for(door)
		if(!key || !door.try_keys(src, key) || door.locked)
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
	if(passage.relock && closed && !locked && !door_broken && lock_id == passage.old_lock_id)
		var/obj/item/vamp/keys/npc_service/key = officer.service_key_for(src)
		if(key)
			try_keys(officer, key)

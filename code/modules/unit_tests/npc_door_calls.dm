/// Use the real view/hearers checks, not a mock of the reaction.
/datum/unit_test/npc_door_perception/Run()
	var/turf/site = get_step(get_step(run_loc_floor_bottom_left, EAST), NORTH)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, site)
	var/mob/living/carbon/human/npc/guard/guard = allocate(/mob/living/carbon/human/npc/guard, get_step(site, WEST))
	guard.home_post = guard.loc
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police, get_step(site, SOUTH))
	var/mob/living/carbon/human/npc/police/deaf = allocate(/mob/living/carbon/human/npc/police, get_step(site, NORTH))
	ADD_TRAIT(deaf, TRAIT_DEAF, TRAIT_SOURCE_UNIT_TESTS)
	var/mob/living/carbon/human/hidden = allocate(/mob/living/carbon/human/consistent, get_step(site, EAST))
	hidden.invisibility = INVISIBILITY_ABSTRACT
	door.alert_npc_security(hidden)
	TEST_ASSERT_EQUAL(guard.inspection_site, site, "The guard did not inspect the noise")
	TEST_ASSERT_EQUAL(cop.inspection_site, site, "The officer did not inspect the noise")
	TEST_ASSERT_NULL(guard.danger_source, "Hearing gave a guard a combat target")
	TEST_ASSERT_NULL(guard.door_suspect, "A sound identified a suspect")
	TEST_ASSERT(!cop.is_arrest_target(hidden), "Hearing marked a hidden person for arrest")
	TEST_ASSERT_NULL(deaf.inspection_site, "A deaf officer heard an invisible attacker")
	TEST_ASSERT(!deaf.is_arrest_target(hidden), "A deaf officer identified an invisible attacker")
	TEST_ASSERT_EQUAL(hidden.warrant_points, 0, "Noise added warrant points")

	// A different player on the near side of the same door is visible.
	var/mob/living/carbon/human/seen = allocate(/mob/living/carbon/human/consistent, get_step(guard, NORTH))
	door.alert_npc_security(seen)
	TEST_ASSERT_EQUAL(guard.danger_source, seen, "A visible hit should still provoke the guard")
	TEST_ASSERT_EQUAL(guard.door_suspect?.resolve(), seen, "The guard recorded the wrong suspect")
	TEST_ASSERT(deaf.is_arrest_target(seen), "Deafness must not block sight")
	TEST_ASSERT_NULL(guard.inspection_site, "Inspection survived the start of combat")
	guard.end_combat()
	TEST_ASSERT_NULL(guard.door_suspect, "A future arrest could inherit the last person's charge")
	// A, B, A on one tick. The last callback belongs to the first hit.
	hidden.invisibility = 0
	hidden.forceMove(seen.loc)
	door.alert_npc_security(hidden)
	TEST_ASSERT_NULL(guard.danger_source, "The intervening hit defeated deduplication")

/datum/unit_test/npc_door_contact/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police)
	var/turf/last_seen = get_step(get_step(cop, EAST), EAST)
	var/mob/living/carbon/human/suspect = allocate(/mob/living/carbon/human/consistent, last_seen)
	TEST_ASSERT(cop.intervene_at_door(suspect), "A visible hit did not start an intervention")
	TEST_ASSERT(cop.is_arrest_target(suspect), "Missing local arrest target")
	var/datum/move_loop/has_target/chase = cop.move_packet?.existing_loops[SSmovement]
	TEST_ASSERT_EQUAL(chase?.target, last_seen, "The path followed a live person instead of a sighting")
	suspect.invisibility = INVISIBILITY_ABSTRACT
	suspect.forceMove(get_step(last_seen, NORTH))
	cop.handle_automated_movement()
	TEST_ASSERT_NULL(cop.danger_source, "Officer followed an invisible suspect")
	TEST_ASSERT(!cop.is_arrest_target(suspect), "Loss of contact left a permanent door-only mark")
	TEST_ASSERT_EQUAL(cop.inspection_site, last_seen, "The officer learned the hidden destination")
	suspect.invisibility = 0
	cop.mark_arrest_target(suspect)
	cop.intervene_at_door(suspect)
	suspect.invisibility = INVISIBILITY_ABSTRACT
	cop.handle_automated_movement()
	TEST_ASSERT(cop.is_arrest_target(suspect), "Losing a witness erased independent grounds for arrest")

/datum/unit_test/npc_door_evidence/Run()
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor)
	var/datum/npc_door_call/incident = new(door)
	door.door_call = incident
	var/mob/living/carbon/human/npc/first = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/npc/second = allocate(/mob/living/carbon/human/npc)
	incident.observe(first, 1, null)
	incident.observe(first, 1, first.loc)
	incident.observe(second, 1, second.loc)
	TEST_ASSERT_EQUAL(length(incident.observations), 2, "A repeat report invented another witness")
	var/datum/npc_door_observation/heard = incident.observations[WEAKREF(first)]
	TEST_ASSERT_NULL(heard.last_seen, "A repeated report promoted sound to sight")
	incident.observe(second, 2, null)
	incident.withdraw(second, 1)
	TEST_ASSERT_EQUAL(length(incident.observations), 2, "Stale withdrawal removed a new fact")
	var/datum/npc_door_observation/next = incident.observations[WEAKREF(second)]
	TEST_ASSERT_NULL(next.last_seen, "Another person's noise inherited the previous person's position")
	incident.withdraw(first, 1)
	TEST_ASSERT_EQUAL(length(incident.observations), 1, "Withdrawal affected an independent source")
	incident.withdraw(second, 2)
	TEST_ASSERT_NULL(door.door_call, "Removing the final statement left an open call")

/// The CI room is not a San Francisco street. Supply a known test entrance
/// while keeping the real patrol index, selection, ownership and cancellation.
/datum/npc_door_call/test_room/approaches()
	return list(get_step(site, WEST))

/datum/npc_door_call/test_room/public_approach(turf/tile)
	return get_area(tile) == get_area(site) && npc_safe_ground(tile)

/datum/unit_test/npc_door_crowd/Run()
	var/turf/street = get_step(get_step(run_loc_floor_bottom_left, NORTH), EAST)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(street, EAST))
	var/datum/npc_door_call/test_room/incident = new(door)
	door.door_call = incident
	var/list/original = incident.inspection_tiles()
	TEST_ASSERT_EQUAL(original[1], street, "The empty approach should be preferred")
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human/consistent, street)
	var/list/alternate = incident.inspection_tiles()
	TEST_ASSERT(length(alternate) && !(street in alternate), "The patrol chose the bystander as its destination")
	for(var/turf/tile as anything in alternate)
		TEST_ASSERT_EQUAL(get_dist(tile, door), 1, "The patrol left the entrance")
		TEST_ASSERT_EQUAL(tile.x, street.x, "The patrol crossed the door")
	// Someone stepped in after the route was planned.
	var/mob/living/carbon/human/npc/police/officer = allocate(/mob/living/carbon/human/npc/police, get_step(street, WEST))
	incident.responder = officer
	officer.door_call = incident
	officer.walktarget = street
	officer.patrol_blocked(street)
	TEST_ASSERT_NULL(officer.door_call, "An occupied stop restarted a call within sight of the door")
	TEST_ASSERT_NULL(door.door_call, "The patrol reserved a second response")
	TEST_ASSERT_EQUAL(bystander.loc, street, "A bystander was pushed out of the way")
	TEST_ASSERT(!officer.is_arrest_target(bystander), "The bystander was blamed for blocking the approach")

/datum/unit_test/npc_door_dispatch/Run()
	var/area/room = get_area(run_loc_floor_bottom_left)
	var/was_outdoors = room.outdoors
	var/enabled = CONFIG_GET(flag/npc_door_dispatch)
	var/exception/failure
	try
		room.outdoors = TRUE
		CONFIG_SET(flag/npc_door_dispatch, TRUE)
		check_dispatch()
	catch(var/exception/error)
		failure = error
	room.outdoors = was_outdoors
	CONFIG_SET(flag/npc_door_dispatch, enabled)
	if(failure)
		throw failure

/datum/unit_test/npc_door_dispatch/proc/check_dispatch()
	var/turf/entrance = get_step(get_step(run_loc_floor_bottom_left, EAST), EAST)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, entrance)
	var/datum/npc_door_call/test_room/incident = new(door)
	door.door_call = incident
	for(var/i in 1 to 3)
		incident.observe(allocate(/mob/living/carbon/human/npc), 1, null)
	var/mob/living/carbon/human/npc/police/post = allocate(/mob/living/carbon/human/npc/police/static, get_step(entrance, WEST))
	var/mob/living/carbon/human/npc/police/escort = allocate(/mob/living/carbon/human/npc/police, get_step(entrance, NORTH))
	var/mob/living/carbon/human/suspect = allocate(/mob/living/carbon/human/consistent)
	escort.arrested_criminal = suspect
	var/mob/living/carbon/human/npc/police/free = allocate(/mob/living/carbon/human/npc/police)
	var/mob/living/carbon/human/npc/police/backup = allocate(/mob/living/carbon/human/npc/police, get_step(run_loc_floor_bottom_left, NORTH))
	backup.arresting_criminal = suspect
	incident.dispatch(0)
	TEST_ASSERT_EQUAL(incident.responder, free, "A post or a busy officer displaced the free patrol")
	TEST_ASSERT_NULL(post.door_call, "A stationary officer left the post")
	TEST_ASSERT_NULL(escort.door_call, "An officer abandoned a prisoner")
	TEST_ASSERT_EQUAL(escort.arrested_criminal, suspect, "Dispatch changed an existing convoy")
	backup.arresting_criminal = null
	var/old_version = incident.version
	incident.dispatch(old_version)
	TEST_ASSERT_NULL(backup.door_call, "Repeated dispatch assigned a second officer")
	free.select_patrol_target()
	TEST_ASSERT(free.walktarget && get_dist(free.walktarget, entrance) == 1, "The response must aim for the approach")
	TEST_ASSERT(free.walktarget != post.loc, "The patrol tried to stand on the guard")
	free.arresting_criminal = suspect
	free.reset_patrol()
	TEST_ASSERT_NULL(free.door_call, "Arrest did not release the old call")
	free.walktarget = entrance
	incident.dispatch(old_version)
	TEST_ASSERT_NULL(incident.responder, "An obsolete dispatch timer was accepted")
	incident.dispatch(incident.version)
	TEST_ASSERT_EQUAL(incident.responder, backup, "The next officer could not take over")
	backup.on_player_takeover()
	TEST_ASSERT_NULL(incident.responder, "Taking control of an NPC did not free the call")
	TEST_ASSERT_NULL(backup.door_call, "A player inherited patrol orders")
	// The simulated takeover ended. A new assignment must also end on death.
	incident.dispatch(incident.version)
	TEST_ASSERT_EQUAL(incident.responder, backup, "An available officer could not return to duty")
	backup.set_stat(DEAD)
	TEST_ASSERT_NULL(incident.responder, "A dead responder kept the call")
	var/mob/living/carbon/human/npc/police/replacement = allocate(/mob/living/carbon/human/npc/police, get_step(entrance, EAST))
	incident.dispatch(incident.version)
	TEST_ASSERT_EQUAL(incident.responder, replacement, "The dispatcher picked a dead or busy officer")
	qdel(door)
	TEST_ASSERT_NULL(replacement.door_call, "Deleting the source did not release its patrol")
	TEST_ASSERT_EQUAL(free.walktarget, entrance, "An obsolete call cleared another route")
	TEST_ASSERT_EQUAL(free.arresting_criminal, suspect, "An obsolete call interrupted arrest")

	// A queue retry and the expiry timer can run in either order at 90 seconds.
	// Keep an eligible officer on a different route when the retry runs first.
	var/obj/structure/vampdoor/late_door = allocate(/obj/structure/vampdoor, entrance)
	var/datum/npc_door_call/test_room/expired = new(late_door)
	late_door.door_call = expired
	expired.observe(allocate(/mob/living/carbon/human/npc), 2, null)
	expired.created_at = world.time - 90 SECONDS
	replacement.walktarget = run_loc_floor_bottom_left
	TEST_ASSERT_NULL(replacement.door_call_blocker(), "The deadline test requires a free patrol")
	expired.dispatch(expired.version)
	TEST_ASSERT_NULL(replacement.door_call, "A retry reserved a patrol at the exact expiry time")
	TEST_ASSERT_EQUAL(replacement.walktarget, run_loc_floor_bottom_left, "An expired call erased a normal patrol route")
	TEST_ASSERT_NULL(late_door.door_call, "The deadline left the door reserved")

/datum/unit_test/npc_door_radio/Run()
	var/obj/machinery/radio_tranceiver/police/station = allocate(/obj/machinery/radio_tranceiver/police)
	var/obj/item/radio/transmitter = station.radio
	transmitter.set_on(FALSE)
	transmitter.set_on(TRUE)
	TEST_ASSERT_EQUAL(get_turf(transmitter), get_turf(station), "The police transmitter has no physical location")
	TEST_ASSERT(!transmitter.get_listening(), "The internal transmitter started listening to its own calls")
	TEST_ASSERT(transmitter.get_broadcasting(), "The transmitter did not recover after power cycling")
	TEST_ASSERT_EQUAL(transmitter.get_frequency(), FREQ_POLICE, "The transmitter lost its police channel")

/datum/unit_test/npc_police_route/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police)
	var/turf/blocked = get_step(cop, EAST)
	var/turf/doorway = get_step(blocked, EAST)
	var/turf/alternate = get_step(get_step(cop, NORTH), NORTH)
	var/datum/npc_route_search/directed/search = new(cop, blocked, list(doorway, alternate))
	var/list/route = search.advance(cop)
	TEST_ASSERT_EQUAL(search.reached, alternate, "The officer did not select the shorter reachable entrance")
	TEST_ASSERT_EQUAL(length(route), 2, "The officer took an unnecessary detour")
	search = new(cop, blocked, list(doorway))
	route = search.advance(cop)
	TEST_ASSERT_EQUAL(length(route), 4, "A blocked edge should require two extra cardinal steps")
	TEST_ASSERT(!(blocked in route), "The path crossed its blocker")
	TEST_ASSERT_EQUAL(route[1], doorway, "Route must end at the chosen door")
	search = new(cop, null, list(cop.loc))
	route = search.advance(cop)
	TEST_ASSERT(!length(route) && search.reached == cop.loc, "Standing at the entrance was treated as a failed search")

/datum/unit_test/npc_escort_clearance/Run()
	var/turf/entry = get_step(get_step(run_loc_floor_bottom_left, EAST), NORTH)
	var/turf/ahead = get_step(entry, NORTH)
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police, entry)
	var/datum/can_pass_info/access = new(cop, no_id = TRUE)
	TEST_ASSERT_EQUAL(cop.escort_clearance(entry, NORTH, access), ahead, "An empty hallway should be used directly")
	var/mob/living/carbon/human/npc/guard/guard = allocate(/mob/living/carbon/human/npc/guard, ahead)
	var/turf/alternate = cop.escort_clearance(entry, NORTH, access)
	TEST_ASSERT(alternate && alternate.y == entry.y && get_dist(alternate, entry) == 1, "A guard stranded the prisoner on the threshold")
	TEST_ASSERT_EQUAL(guard.loc, ahead, "Planning moved the guard")
	allocate(/mob/living/carbon/human/consistent, get_step(entry, WEST))
	allocate(/mob/living/carbon/human/consistent, get_step(entry, EAST))
	TEST_ASSERT_NULL(cop.escort_clearance(entry, NORTH, access), "A full lobby must not send the escort back onto the doorway")

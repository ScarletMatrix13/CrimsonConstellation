/// Supply the street and post geometry absent from the CI room. Keep real
/// door objects, access checks, passage events and inventory operations.
/obj/structure/vampdoor/npc_test_entrance/borders_street()
	return TRUE

/obj/structure/vampdoor/npc_test_entrance/is_station_entrance()
	return lock_id == LOCKACCESS_POLICE

/datum/npc_building/test_post/New(turf/origin)
	original_floors[origin] = origin.type
	index_staff_entrances()

/datum/unit_test/npc_service_access/Run()
	var/mob/living/carbon/human/npc/guard/guard = allocate(/mob/living/carbon/human/npc/guard)
	var/obj/structure/vampdoor/own = allocate(/obj/structure/vampdoor/npc_test_entrance, get_step(guard, EAST))
	var/obj/structure/vampdoor/other = allocate(/obj/structure/vampdoor/npc_test_entrance, get_step(guard, NORTH))
	own.lock_id = LOCKACCESS_BANK
	other.lock_id = LOCKACCESS_BANK
	own.locked = TRUE
	other.locked = TRUE
	guard.home_post = own.loc
	guard.home_building = new /datum/npc_building/test_post(own.loc)
	TEST_ASSERT(guard.can_unlock_on_route(own), "The guard cannot plan a return to the post")
	TEST_ASSERT(!guard.open_for_passage(other), "A shared lock name granted entry next door")
	TEST_ASSERT_NOTNULL(guard.npc_wallet, "The guard should still have a normal wallet")
	TEST_ASSERT(!(locate(/obj/item/vamp/keys) in guard.get_all_contents()), "A guard carried a lootable service key")
	var/mob/living/carbon/human/npc/thief = allocate(/mob/living/carbon/human/npc)
	thief.home_post = guard.home_post
	thief.home_building = guard.home_building
	guard.npc_wallet.forceMove(thief)
	TEST_ASSERT(!thief.open_for_passage(own), "Taking a wallet gave a civilian the guard's access")
	TEST_ASSERT(guard.open_for_passage(own), "Losing the wallet disabled the guard's access")
	own.finish_npc_passage(own.npc_passage)
	TEST_ASSERT(own.closed && own.locked, "Guard did not restore the lock without a wallet")
	own.lock_id = LOCKACCESS_POLICE_SECURE
	TEST_ASSERT(!guard.open_for_passage(own), "A replaced lock inherited access from the old one")
	own.lock_id = LOCKACCESS_BANK
	own.AddComponent(/datum/component/door_ownership)
	TEST_ASSERT(!guard.open_for_passage(own), "A newly private entrance inherited staff access")
	TEST_ASSERT(own.closed && own.locked && other.closed && other.locked, "A failed attempt altered a door")

/datum/unit_test/npc_door_passage/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(cop, EAST))
	TEST_ASSERT(!(locate(/obj/item/vamp/keys) in cop.get_all_contents()), "A police officer carried a lootable station key")
	door.lock_id = LOCKACCESS_POLICE_SECURE
	TEST_ASSERT(!cop.has_service_access(door), "Station access includes high-clearance rooms")
	door.lock_id = LOCKACCESS_POLICE
	TEST_ASSERT(!cop.has_service_access(door), "A police lock outside the station granted access")
	door.lock_id = LOCKACCESS_BANK
	var/obj/item/vamp/keys/ordinary = allocate(/obj/item/vamp/keys)
	ordinary.accesslocks = list(door.lock_id)
	TEST_ASSERT(door.try_keys(cop, ordinary) && door.locked, "A regular character's key stopped working")
	TEST_ASSERT(door.try_keys(cop, ordinary) && !door.locked, "A regular key did not unlock the door")

	TEST_ASSERT(cop.open_for_passage(door), "Officer could not open an unlocked door")
	var/datum/npc_door_passage/stale = door.npc_passage
	door.close_door(cop)
	door.open_door(cop)
	stale.deadline = 0
	door.finish_npc_passage(stale)
	TEST_ASSERT(!door.closed && !door.locked, "A delayed action changed a door reopened by somebody else")
	TEST_ASSERT(!cop.open_for_passage(door), "The officer claimed an already open door")
	door.close_door(cop)
	cop.open_for_passage(door)
	var/datum/npc_door_passage/passage = door.npc_passage
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/consistent, door.loc)
	passage.deadline = world.time + 1 SECONDS
	door.finish_npc_passage(passage)
	TEST_ASSERT(!door.closed && door.npc_passage == passage, "Officer closed the door on a person")
	person.forceMove(get_step(cop, NORTH))
	door.finish_npc_passage(passage)
	TEST_ASSERT(door.closed && !door.locked, "Officer must restore the original unlocked state")

/datum/unit_test/npc_noise_entry/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(cop, EAST))
	var/mob/living/carbon/human/hidden = allocate(/mob/living/carbon/human/consistent, get_step(door, EAST))
	hidden.invisibility = INVISIBILITY_ABSTRACT
	door.alert_npc_security(hidden)
	TEST_ASSERT_EQUAL(cop.inspection_site, door.loc, "Hearing missed the site")
	cop.finish_patrol()
	TEST_ASSERT(!door.closed, "An officer did not inspect a safe door")
	TEST_ASSERT_NULL(cop.danger_source, "Noise was converted into a target")
	TEST_ASSERT(!cop.is_arrest_target(hidden), "Opening a door identified the attacker")
	door.close_door(cop)
	COOLDOWN_RESET(cop, door_noise_cooldown)
	cop.inspect_door(door.loc, door)
	door.locked = TRUE
	cop.finish_patrol()
	TEST_ASSERT(door.locked && door.closed, "A lock set after the report was ignored")
	door.locked = FALSE
	COOLDOWN_RESET(cop, door_noise_cooldown)
	cop.inspect_door(door.loc, door)
	// Gunfire also cancels a safe peek when the hit is deduplicated.
	door.alert_npc_security(hidden, gunshot = TRUE)
	cop.finish_patrol()
	TEST_ASSERT(door.closed, "Officer opened a door against incoming fire")
	TEST_ASSERT_NULL(cop.danger_source, "A shot through a wall identified the shooter")

/// A convoy also crosses ordinary doors on the way OUT of a building.
/// The officer is two squares past the door when the prisoner clears it.
/datum/unit_test/npc_convoy_exit/Run()
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police, get_step(person, EAST))
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(cop, EAST))
	cop.start_pulling(person, state = GRAB_AGGRESSIVE)
	TEST_ASSERT_EQUAL(cop.pulling, person, "The escort fixture did not establish the grab")
	TEST_ASSERT(cop.open_for_passage(door), "Officer did not open an ordinary exit")
	TEST_ASSERT_EQUAL(door.npc_passage.companion?.resolve(), person, "Only station doors accounted for the prisoner")
	cop.Move(door.loc, EAST)
	cop.Move(get_step(door, EAST), EAST)
	sleep(2 TICKS)
	TEST_ASSERT_EQUAL(person.loc, door.loc, "The trailing person did not reach the threshold")
	TEST_ASSERT(!door.closed, "Door closed on the trailing person")
	cop.Move(get_step(cop, EAST), EAST)
	sleep(2 TICKS)
	TEST_ASSERT(door.closed && !door.locked, "Leaving the building did not close the door behind the whole convoy")
	TEST_ASSERT_EQUAL(cop.pulling, person, "Closing the door separated the convoy")
	TEST_ASSERT_NULL(door.npc_passage, "The cleared passage still monitored the entrance")
	cop.stop_pulling()

/// A guard must not unlock an intact glass entrance for an attacker
/// standing outside. Access during a search requires an observed crossing.
/datum/unit_test/npc_glass_bait/Run()
	var/mob/living/carbon/human/npc/guard/guard = allocate(/mob/living/carbon/human/npc/guard)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor/npc_test_entrance, get_step(guard, EAST))
	var/mob/living/carbon/human/suspect = allocate(/mob/living/carbon/human/consistent, get_step(door, EAST))
	door.set_opacity(FALSE)
	door.lock_id = LOCKACCESS_BANK
	door.locked = TRUE
	guard.home_post = door.loc
	guard.home_building = new /datum/npc_building/test_post(door.loc)
	TEST_ASSERT(guard.has_service_access(door), "The guard has no access to the bait entrance")
	guard.intervene_at_door(suspect)
	guard.handle_automated_movement()
	guard.finish_patrol()
	TEST_ASSERT(door.closed && door.locked, "A visible attacker baited the guard into unlocking the entrance")
	TEST_ASSERT_NULL(guard.danger_source, "Guard fired blindly at a secured entrance")

/// A street patrol has no regular reason to unlock a station. A post,
/// an active escort and a witnessed crossing are distinct permissions.
/datum/unit_test/npc_officer_return/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police/static)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor/npc_test_entrance, get_step(cop, EAST))
	door.lock_id = LOCKACCESS_POLICE
	door.locked = TRUE
	var/datum/npc_door_call/incident = allocate(/datum/npc_door_call, door)
	var/datum/can_pass_info/npc_route/access = new(cop, no_id = TRUE)
	cop.home_building = null
	TEST_ASSERT(!cop.open_for_passage(door), "An officer opened a station without an assignment")
	cop.home_post = door.loc
	cop.home_building = new /datum/npc_building/test_post(door.loc)
	TEST_ASSERT(cop.npc_walkable_link(cop.loc, door.loc, access), "Officer could not plan a return through the station entrance")
	TEST_ASSERT_NULL(access.permitted_door, "Access leaked to the next route edge")
	TEST_ASSERT(door.closed && door.locked, "Planning changed the real door")
	cop.door_call = incident
	TEST_ASSERT(!cop.open_for_passage(door), "A radio dispatch opened the station")
	cop.door_call = null
	cop.inspection_site = door.loc
	TEST_ASSERT(!cop.npc_walkable_link(cop.loc, door.loc, access), "A sound allowed planning through a locked entrance")
	TEST_ASSERT(!cop.open_for_passage(door), "A sound allowed unlocking the station")
	cop.inspection_site = null
	TEST_ASSERT(cop.open_for_passage(door), "Officer could not return without a prisoner")
	door.finish_npc_passage(door.npc_passage)
	TEST_ASSERT(door.closed && door.locked, "Returning officer left the station unlocked")
	cop.mind = new /datum/mind(null)
	TEST_ASSERT(!cop.has_service_access(door) && !cop.open_for_passage(door), "A player-controlled body kept service access")

/datum/unit_test/npc_escort_access/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor/npc_test_entrance, get_step(cop, EAST))
	var/mob/living/carbon/human/prisoner = allocate(/mob/living/carbon/human/consistent, get_step(cop, NORTH))
	door.lock_id = LOCKACCESS_POLICE
	door.locked = TRUE
	cop.npc_wallet.forceMove(prisoner)
	cop.start_pulling(prisoner, state = GRAB_AGGRESSIVE)
	cop.arrested_criminal = prisoner
	TEST_ASSERT(!cop.open_for_passage(door), "Pulling an uncuffed person opened the station")
	prisoner.handcuffed = allocate(/obj/item/restraints/handcuffs, prisoner)
	TEST_ASSERT(cop.can_escort_through(door), "A valid escort lost station access with the wallet")
	cop.stop_pulling()
	TEST_ASSERT(!cop.open_for_passage(door), "An interrupted escort retained station access")
	TEST_ASSERT(door.closed && door.locked, "Rejected escorts altered the door")

/datum/unit_test/npc_pursuit_access/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor/npc_test_entrance, get_step(cop, EAST))
	var/obj/structure/vampdoor/other = allocate(/obj/structure/vampdoor/npc_test_entrance, get_step(cop, NORTH))
	door.lock_id = LOCKACCESS_POLICE
	other.lock_id = LOCKACCESS_POLICE
	door.locked = TRUE
	other.locked = TRUE
	cop.inspection_site = door.loc
	var/datum/npc_pursuit/trail = new
	cop.pursuit = trail
	trail.suspect = WEAKREF(allocate(/mob/living/carbon/human/consistent, get_step(door, EAST)))
	trail.entrance = WEAKREF(door)
	trail.threshold = door.loc
	trail.expires = world.time + 12 SECONDS
	TEST_ASSERT(!cop.open_for_passage(door), "A guess opened a locked door")
	trail.observed_crossing = TRUE
	TEST_ASSERT(!cop.open_for_passage(other), "An observation granted access to a different entrance")
	trail.expires = world.time
	TEST_ASSERT(!cop.open_for_passage(door), "An expired pursuit opened a locked door")
	trail.expires = world.time + 12 SECONDS
	TEST_ASSERT(cop.open_for_passage(door), "A witnessed crossing did not permit opening the correct entrance")
	cop.reset_patrol()
	door.finish_npc_passage(door.npc_passage)
	TEST_ASSERT(door.closed && door.locked, "Ending the pursuit interrupted restoration of the lock")

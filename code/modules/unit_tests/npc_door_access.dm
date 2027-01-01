/// A real wallet, two indistinguishable locks, a stolen key and a stolen
/// wallet. A private guard's key can open only the original entrance.
/datum/unit_test/npc_service_key/Run()
	var/mob/living/carbon/human/npc/guard/guard = allocate(/mob/living/carbon/human/npc/guard)
	var/obj/structure/vampdoor/own = allocate(/obj/structure/vampdoor, get_step(guard, EAST))
	var/obj/structure/vampdoor/other = allocate(/obj/structure/vampdoor, get_step(guard, NORTH))
	own.lock_id = LOCKACCESS_BANK
	other.lock_id = LOCKACCESS_BANK
	own.locked = TRUE
	other.locked = TRUE
	var/obj/item/vamp/keys/npc_service/key = allocate(/obj/item/vamp/keys/npc_service)
	key.entrances = list()
	key.entrances[WEAKREF(own)] = own.lock_id
	TEST_ASSERT_NOTNULL(guard.npc_wallet, "The guard has nowhere to keep a key")
	TEST_ASSERT(guard.npc_wallet.atom_storage.attempt_insert(key, guard, override = TRUE, messages = FALSE), "Key did not fit in the wallet")
	TEST_ASSERT_EQUAL(guard.service_key_for(own), key, "The guard cannot find the correct key")
	TEST_ASSERT_NULL(guard.service_key_for(other), "A shared lock name granted entry next door")
	TEST_ASSERT(!guard.open_for_passage(other, TRUE), "The guard opened somebody else's door")
	TEST_ASSERT(!guard.open_for_passage(own), "A noise allowed the use of a key")
	own.lock_id = LOCKACCESS_POLICE_SECURE
	TEST_ASSERT_NULL(guard.service_key_for(own), "A key still worked after changing the lock")
	own.lock_id = LOCKACCESS_BANK
	key.forceMove(guard.loc)
	TEST_ASSERT_NULL(guard.service_key_for(own), "A key on the floor still worked")
	TEST_ASSERT(guard.npc_wallet.atom_storage.attempt_insert(key, guard, override = TRUE, messages = FALSE), "Failed to return the key")
	guard.npc_wallet.forceMove(guard.loc)
	TEST_ASSERT_NULL(guard.service_key_for(own), "A stolen wallet still granted access")
	TEST_ASSERT(!guard.open_for_passage(own, TRUE), "Lost the key between planning and opening")
	TEST_ASSERT(own.closed && own.locked && other.closed && other.locked, "A failed attempt altered a door")

/datum/unit_test/npc_door_passage/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(cop, EAST))
	var/obj/item/vamp/keys/npc_service/issued = locate() in cop.npc_wallet
	TEST_ASSERT(issued?.station, "An officer did not receive a station key")
	door.lock_id = LOCKACCESS_POLICE_SECURE
	TEST_ASSERT(!issued.fits_door(door), "Station access includes high-clearance rooms")
	door.lock_id = LOCKACCESS_POLICE
	TEST_ASSERT(!issued.fits_door(door), "A police lock outside the station granted access")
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
/// standing outside. Even a usable key requires an observed crossing.
/datum/unit_test/npc_glass_bait/Run()
	var/mob/living/carbon/human/npc/guard/guard = allocate(/mob/living/carbon/human/npc/guard)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(guard, EAST))
	var/mob/living/carbon/human/suspect = allocate(/mob/living/carbon/human/consistent, get_step(door, EAST))
	door.set_opacity(FALSE)
	door.lock_id = LOCKACCESS_BANK
	door.locked = TRUE
	var/obj/item/vamp/keys/npc_service/key = allocate(/obj/item/vamp/keys/npc_service)
	key.entrances = list()
	key.entrances[WEAKREF(door)] = door.lock_id
	guard.npc_wallet.atom_storage.attempt_insert(key, guard, override = TRUE, messages = FALSE)
	TEST_ASSERT(guard.service_key_for(door), "The guard has no key for the bait test")
	guard.intervene_at_door(suspect)
	guard.handle_automated_movement()
	guard.finish_patrol()
	TEST_ASSERT(door.closed && door.locked, "A visible attacker baited the guard into unlocking the entrance")
	TEST_ASSERT_NULL(guard.danger_source, "Guard fired blindly at a secured entrance")

/// A station officer can get back inside without a prisoner. Use an ordinary
/// test-room lock bound to this one key so this works on maps without a station.
/datum/unit_test/npc_officer_return/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police/static)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(cop, EAST))
	var/obj/item/vamp/keys/npc_service/key = locate() in cop.npc_wallet
	TEST_ASSERT_NOTNULL(key, "A stationary officer did not receive a key")
	door.lock_id = LOCKACCESS_BANK
	door.locked = TRUE
	key.station = FALSE
	key.entrances = list()
	key.entrances[WEAKREF(door)] = door.lock_id
	var/datum/npc_door_call/incident = allocate(/datum/npc_door_call, door)
	var/datum/can_pass_info/npc_route/access = new(cop, no_id = TRUE)
	var/foreign = cop.can_unlock_on_route(door)

	// Keep the fixture local. No sleeps, movement or assertions while the
	// test building is installed. Restore the map before evaluating results.
	var/list/original = GLOB.npc_buildings
	GLOB.npc_buildings = list()
	cop.home_building = new(door.loc)
	var/returning = cop.npc_walkable_link(cop.loc, door.loc, access)
	cop.door_call = incident
	var/assigned = cop.npc_walkable_link(cop.loc, door.loc, access)
	cop.door_call = null
	cop.inspection_site = door.loc
	var/inspecting = cop.npc_walkable_link(cop.loc, door.loc, access)
	cop.inspection_site = null
	GLOB.npc_buildings = original

	TEST_ASSERT(!foreign, "A police officer used the post exception at another building")
	TEST_ASSERT(returning, "An officer returning without a prisoner could not plan a route through their own entrance")
	TEST_ASSERT(!assigned && !inspecting, "A call or sound turned a return key into a search warrant")
	TEST_ASSERT_NULL(access.keyed_door, "The access exception leaked to the next route edge")
	TEST_ASSERT(door.closed && door.locked, "Planning changed the real door")

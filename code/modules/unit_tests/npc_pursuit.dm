/// A complete doorway crossing between two decisions, followed by a
/// bystander and fresh visual contact. No sleep or global scheduling needed.
/datum/unit_test/npc_pursuit_crossing/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police)
	var/turf/approach = get_step(get_step(cop, EAST), EAST)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(approach, EAST))
	var/mob/living/carbon/human/suspect = allocate(/mob/living/carbon/human/consistent, approach)
	var/mob/living/carbon/human/bystander = allocate(/mob/living/carbon/human/consistent, get_step(approach, NORTH))
	door.open_door(suspect)
	TEST_ASSERT(cop.intervene_at_door(suspect), "Missing initial contact")
	suspect.forceMove(door.loc)
	TEST_ASSERT_EQUAL(cop.last_door_sighting, door.loc, "Missed a visible crossing between decisions")
	suspect.forceMove(get_step(door, EAST))
	door.close_door(suspect)
	cop.handle_automated_movement()
	TEST_ASSERT_NULL(cop.danger_source, "Pursued a live target through a closed door")
	TEST_ASSERT(!cop.is_arrest_target(suspect), "Door-only arrest survived contact loss")
	TEST_ASSERT_EQUAL(cop.pursuit?.waypoint, approach, "Search started on the hidden side of the door")
	TEST_ASSERT_EQUAL(cop.pursuit?.direction, EAST, "Witness lost the observed direction")
	TEST_ASSERT_EQUAL(cop.inspection_site, door.loc, "Search took the hidden position from the actor")

	suspect.invisibility = INVISIBILITY_ABSTRACT
	suspect.forceMove(get_step(suspect, NORTH))
	cop.forceMove(approach)
	cop.finish_patrol()
	TEST_ASSERT(!door.closed, "Officer walked up to an unlocked entrance and gave up")
	TEST_ASSERT_EQUAL(cop.pursuit?.waypoint, get_step(door, EAST), "Officer did not plan to cross the threshold")
	TEST_ASSERT_NULL(cop.danger_source, "Officer targeted a bystander")
	TEST_ASSERT(!cop.is_arrest_target(bystander), "Evidence was transferred to a bystander")
	suspect.invisibility = 0
	cop.handle_automated_movement()
	TEST_ASSERT_EQUAL(cop.danger_source, suspect, "Officer did not recognise the visible suspect")
	TEST_ASSERT(cop.is_arrest_target(suspect), "Restored sight of the suspect lost the original grounds")
	TEST_ASSERT_NULL(cop.inspection_site, "Search continued after contact")
	door.close_door(suspect)
	cop.handle_automated_movement()
	TEST_ASSERT_NULL(cop.danger_source, "A second closure left a live target through the wall")
	TEST_ASSERT_EQUAL(cop.pursuit?.threshold, door.loc, "Forgot the same passage before taking the first step")
	TEST_ASSERT(!cop.pursuit?.observed_crossing, "Reopening an entrance authorised another breach")
	cop.finish_patrol()
	TEST_ASSERT(!door.closed, "Failed to reopen the unlocked door while standing in front of it")
	cop.handle_automated_movement()
	TEST_ASSERT_EQUAL(cop.danger_source, suspect, "Lost the second confirmed sighting")
	TEST_ASSERT_NULL(cop.pursuit?.entrance, "Reopening alone allowed unlimited retries")
	cop.end_combat()
	TEST_ASSERT_NULL(cop.pursuit, "The pursuit outlived combat")
	suspect.forceMove(door.loc)
	TEST_ASSERT_NULL(cop.last_door_sighting, "A stale movement callback tracked the former target")

/datum/unit_test/npc_pursuit_stop/Run()
	var/mob/living/carbon/human/npc/guard/guard = allocate(/mob/living/carbon/human/npc/guard)
	var/turf/site = get_step(get_step(guard, EAST), EAST)
	var/mob/living/carbon/human/suspect = allocate(/mob/living/carbon/human/consistent, site)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(site, EAST))
	door.open_door(suspect)
	guard.intervene_at_door(suspect)
	suspect.invisibility = INVISIBILITY_ABSTRACT
	suspect.forceMove(door.loc)
	TEST_ASSERT_EQUAL(guard.last_door_sighting, site, "An invisible crossing was recorded")
	guard.handle_automated_movement()
	TEST_ASSERT_NULL(guard.pursuit?.entrance, "Officer inferred an unseen escape route")
	TEST_ASSERT_EQUAL(guard.inspection_site, site, "Lost the last real sighting")
	guard.pursuit.expires = world.time - 1
	guard.handle_automated_movement()
	TEST_ASSERT_NULL(guard.inspection_site, "Search did not expire")
	TEST_ASSERT_NULL(guard.pursuit, "The expired investigation still had a target")
	suspect.invisibility = 0
	guard.intervene_at_door(suspect)
	guard.on_player_takeover()
	TEST_ASSERT_NULL(guard.pursuit, "A player inherited an NPC's surveillance")
	TEST_ASSERT_NULL(guard.danger_source, "Combat survived transfer to a player")

/datum/unit_test/npc_fire_line/Run()
	var/mob/living/carbon/human/npc/guard/guard = allocate(/mob/living/carbon/human/npc/guard)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(guard, EAST))
	var/mob/living/carbon/human/suspect = allocate(/mob/living/carbon/human/consistent, get_step(door, EAST))
	door.set_opacity(FALSE)
	TEST_ASSERT(guard.see_suspect(suspect), "The glass-door fixture is opaque")
	TEST_ASSERT_EQUAL(guard.shot_barrier(suspect), door, "Guard would shoot through a closed glass door")
	guard.Aggro(suspect, attacked = TRUE, provoked = TRUE)
	guard.handle_automated_movement()
	TEST_ASSERT_NULL(guard.danger_source, "Guard kept firing through a closed door")
	TEST_ASSERT(!guard.pursuit?.observed_crossing, "Seeing through glass counted as a witnessed crossing")
	door.open_door(suspect)
	TEST_ASSERT_NULL(guard.shot_barrier(suspect), "An open door blocked fire")
	guard.handle_automated_movement()
	TEST_ASSERT_EQUAL(guard.danger_source, suspect, "Guard did not resume after the obstruction was gone")

/datum/unit_test/npc_pursuit_locked/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police)
	var/turf/approach = get_step(get_step(cop, EAST), EAST)
	var/obj/structure/vampdoor/main = allocate(/obj/structure/vampdoor, get_step(approach, EAST))
	var/obj/structure/vampdoor/other = allocate(/obj/structure/vampdoor, get_step(main, NORTH))
	var/mob/living/carbon/human/suspect = allocate(/mob/living/carbon/human/consistent, approach)
	main.open_door(suspect)
	cop.intervene_at_door(suspect)
	suspect.forceMove(main.loc)
	suspect.forceMove(get_step(main, EAST))
	main.close_door(suspect)
	main.locked = TRUE
	cop.handle_automated_movement()
	cop.forceMove(approach)
	cop.finish_patrol()
	TEST_ASSERT(main.locked && main.closed && !main.door_broken, "The officer broke down a locked door without cause")
	TEST_ASSERT_EQUAL(cop.pursuit?.threshold, other.loc, "Officer missed the visible alternative entrance")
	TEST_ASSERT(!cop.pursuit?.observed_crossing, "A side entrance inherited authority for a forced entry")
	TEST_ASSERT(!cop.try_forced_entry(other), "Officer tried to bash a side door")
	cop.reset_patrol()
	TEST_ASSERT_NULL(cop.pursuit, "An interrupted search still retained the suspect")

/// A single, interruptible roll belongs to the witnessed entrance. Neither
/// an old attack record nor a simultaneous dispatch extends that permission.
/datum/unit_test/npc_breach_limits/Run()
	var/mob/living/carbon/human/npc/police/cop = allocate(/mob/living/carbon/human/npc/police)
	var/obj/structure/vampdoor/door = allocate(/obj/structure/vampdoor, get_step(cop, EAST))
	var/mob/living/carbon/human/suspect = allocate(/mob/living/carbon/human/consistent, get_step(door, EAST))
	door.locked = TRUE
	var/datum/npc_pursuit/trail = new
	trail.suspect = WEAKREF(suspect)
	trail.entrance = WEAKREF(door)
	trail.observed_crossing = TRUE
	trail.threshold = door.loc
	trail.expires = world.time + 12 SECONDS
	cop.inspection_site = door.loc
	cop.pursuit = trail
	TEST_ASSERT(cop.can_finish_breach(trail, door), "The test entrance is inaccessible")
	cop.mark_arrest_target(suspect)
	TEST_ASSERT(!cop.try_forced_entry(door), "A warrant permitted a forced entry")
	cop.record_police_attack(suspect, TRUE)
	var/datum/npc_police_attack/record = cop.get_police_attack_record(suspect)
	record.last_lethal_attack = world.time - 6 SECONDS
	TEST_ASSERT(!cop.try_forced_entry(door), "A stale attack permitted a forced entry")
	record.last_lethal_attack = world.time
	trail.observed_crossing = FALSE
	TEST_ASSERT(!cop.try_forced_entry(door), "An officer bashed a door on a guess")
	trail.observed_crossing = TRUE
	door.lock_id = LOCKACCESS_POLICE_SECURE
	TEST_ASSERT(!cop.try_forced_entry(door), "A lethal attack allowed a breach into a secured station")
	door.lock_id = LOCKACCESS_BANK
	door.locked = FALSE
	TEST_ASSERT(!cop.can_finish_breach(trail, door), "A pending breach still targeted an unlocked door")
	door.locked = TRUE
	cop.reset_patrol()
	TEST_ASSERT(!cop.can_finish_breach(trail, door), "A cancelled investigation still authorised a breach")
	TEST_ASSERT(door.closed && door.locked && !door.door_broken && !door.bash_roll, "An excluded case still rolled")

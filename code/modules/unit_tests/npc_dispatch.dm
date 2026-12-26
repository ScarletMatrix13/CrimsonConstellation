/// Observe the dispatcher without actually moving or attacking in this fixture.
/mob/living/carbon/human/npc/dispatch_probe
	var/visits = 0
	var/mob/living/carbon/human/npc/remove_during_turn

/mob/living/carbon/human/npc/dispatch_probe/handle_automated_movement()
	visits++
	if(remove_during_turn)
		qdel(remove_during_turn)
		remove_during_turn = null

/mob/living/carbon/human/npc/dispatch_probe/player_nearby()
	return FALSE

/datum/unit_test/npc_dispatch/Run()
	var/mob/living/carbon/human/npc/dispatch_probe/probe = allocate(/mob/living/carbon/human/npc/dispatch_probe)
	var/mob/living/carbon/human/npc/dispatch_probe/next = allocate(probe.type)
	var/list/saved_spawns = GLOB.npc_spawn_points
	var/list/saved = SShumannpcpool.currentrun
	var/list/saved_ready = SShumannpcpool.ready
	var/list/saved_pending = SShumannpcpool.pending_batches
	var/list/saved_deferred = SShumannpcpool.deferred
	var/saved_fire = SShumannpcpool.fire_dirty
	var/saved_state = SShumannpcpool.state
	var/exception/failure
	probe.cancel_decision()
	next.cancel_decision()
	try
		// Keep normal map population out of the temporary decision queues.
		GLOB.npc_spawn_points = list()
		// SS_IDLE makes MC_TICK_CHECK return after one entry, as on a spent tick.
		SShumannpcpool.state = SS_IDLE
		SShumannpcpool.ready = list()
		SShumannpcpool.pending_batches = list()
		SShumannpcpool.deferred = list()
		check_queue(probe, next)
	catch(var/exception/error)
		failure = error
	probe.cancel_decision()
	if(!QDELETED(next))
		next.cancel_decision()
	GLOB.npc_spawn_points = saved_spawns
	SShumannpcpool.currentrun = saved
	SShumannpcpool.ready = saved_ready
	SShumannpcpool.pending_batches = saved_pending
	SShumannpcpool.deferred = saved_deferred
	SShumannpcpool.fire_dirty = saved_fire
	SShumannpcpool.state = saved_state
	TEST_ASSERT_NULL(failure, "Dispatcher raised [failure]")

/datum/unit_test/npc_dispatch/proc/check_queue(mob/living/carbon/human/npc/dispatch_probe/probe, mob/living/carbon/human/npc/dispatch_probe/next)
	probe.staying = TRUE
	probe.dormant = TRUE
	COOLDOWN_START(probe, dormancy_check_cooldown, 30 SECONDS)
	SShumannpcpool.wake(probe)
	SShumannpcpool.wake(next)
	SShumannpcpool.wake(next)
	TEST_ASSERT_EQUAL(length(SShumannpcpool.ready), 2, "Wake events must coalesce")
	SShumannpcpool.fire(FALSE)
	TEST_ASSERT_EQUAL(next.visits, 1, "The snapshot must be consumed back to front")
	TEST_ASSERT_EQUAL(length(SShumannpcpool.currentrun), 1, "Dispatcher ignored a pause")
	probe.danger_source = next
	SShumannpcpool.fire(TRUE)
	TEST_ASSERT_EQUAL(probe.visits, 1, "Danger arriving during a pause should wake a sleeping guard")
	probe.danger_source = null
	probe.set_pulledby(next)
	SShumannpcpool.fire(FALSE)
	TEST_ASSERT_EQUAL(probe.visits, 2, "A sleeping NPC may still resist a grab")
	probe.set_pulledby(null)
	SShumannpcpool.fire(TRUE)
	probe.staying = FALSE
	COOLDOWN_START(probe, choose_path_cooldown, 0)
	probe.remove_during_turn = next
	// Process the probe first. The deleted next NPC leaves a cheap empty slot.
	next.cancel_decision()
	probe.cancel_decision()
	SShumannpcpool.wake(next)
	SShumannpcpool.wake(probe)
	SShumannpcpool.fire(FALSE)
	TEST_ASSERT_EQUAL(probe.visits, 3, "Route due on the boundary was skipped")
	TEST_ASSERT(QDELETED(next), "Death fixture did not delete the next entry")
	TEST_ASSERT_NULL(SShumannpcpool.currentrun[length(SShumannpcpool.currentrun)], "Stale reference after deletion")
	SShumannpcpool.fire(TRUE)
	TEST_ASSERT_EQUAL(length(SShumannpcpool.currentrun), 2, "Skipped entries still need a budget check")
	SShumannpcpool.fire(TRUE)
	SShumannpcpool.fire(TRUE)
	probe.walktarget = run_loc_floor_bottom_left
	COOLDOWN_START(probe, dormancy_check_cooldown, 0)
	SShumannpcpool.fire(FALSE)
	TEST_ASSERT_EQUAL(probe.visits, 4, "Dormancy recheck on the boundary was skipped")

	COOLDOWN_START(probe, dormancy_check_cooldown, 30 SECONDS)
	SShumannpcpool.fire(FALSE)
	TEST_ASSERT_EQUAL(probe.visits, 4, "Quiet NPC with a route should not enter movement")
	TEST_ASSERT(probe.decision_batch && probe.decision_batch != SShumannpcpool.ready, "Sleeper not deferred")
	var/list/old_batch = probe.decision_batch
	SShumannpcpool.wake(probe)
	TEST_ASSERT_NULL(old_batch[1], "Waking left a duplicate in the deferred queue")
	TEST_ASSERT_EQUAL(probe.decision_batch, SShumannpcpool.ready, "Wake did not reach the next pass")

	probe.dormant = FALSE
	probe.last_grab = world.time - 10 SECONDS
	probe.walktarget = run_loc_floor_top_right
	probe.npc_walk_to(probe.walktarget)
	TEST_ASSERT(probe.patrol_is_current(), "Expected an ordinary active patrol")
	SShumannpcpool.fire(FALSE)
	TEST_ASSERT_EQUAL(probe.visits, 4, "An unchanged running walk was selected again")
	probe.spawned_weapon = TRUE
	TEST_ASSERT(!probe.patrol_is_current(), "A drawn weapon still needs a decision")
	probe.spawned_weapon = FALSE
	probe.walktarget = run_loc_floor_bottom_left
	SShumannpcpool.wake(probe)
	SShumannpcpool.fire(FALSE)
	TEST_ASSERT_EQUAL(probe.visits, 5, "A new patrol target was ignored")
	probe.walktarget = run_loc_floor_top_right
	COOLDOWN_START(probe, dormancy_check_cooldown, 0)
	SShumannpcpool.wake(probe)
	SShumannpcpool.fire(FALSE)
	TEST_ASSERT(probe.dormant, "A steady patrol failed to check for observers")
	TEST_ASSERT_NULL(probe.move_packet?.running_loop, "The unseen patrol kept moving")

/datum/unit_test/npc_population/Run()
	var/mob/living/carbon/human/npc/probe = allocate(/mob/living/carbon/human/npc)
	TEST_ASSERT(probe in GLOB.alive_npc_list, "New NPC missing from population")
	probe.death()
	TEST_ASSERT_EQUAL(probe.stat, DEAD, "Expected real death")
	TEST_ASSERT(!(probe in GLOB.alive_npc_list), "Death did not update population")
	TEST_ASSERT(probe in GLOB.npc_list, "Dead NPC must remain in the full registry")
	probe.revive(HEAL_ALL)
	TEST_ASSERT(probe.stat != DEAD, "Revival fixture failed")
	TEST_ASSERT(probe in GLOB.alive_npc_list, "Revived NPC did not return to population")
	probe.set_stat(HARD_CRIT)
	probe.set_stat(STABLE)
	var/seen = 0
	for(var/mob/living/carbon/human/npc/entry as anything in GLOB.alive_npc_list)
		if(entry == probe)
			seen++
	TEST_ASSERT_EQUAL(seen, 1, "Nonlethal transitions must not duplicate an NPC")
	probe.set_stat(DEAD)
	TEST_ASSERT(!(probe in GLOB.alive_npc_list), "Direct state change left a dead NPC in population")

/mob/living/carbon/human/npc/retarget_probe
	var/mob/living/replacement

/mob/living/carbon/human/npc/retarget_probe/ClickOn(atom/target, params)
	if(!replacement)
		qdel(target)
		return
	Aggro(replacement, TRUE)

/datum/unit_test/npc_retarget/Run()
	var/mob/living/carbon/human/npc/retarget_probe/attacker = allocate(/mob/living/carbon/human/npc/retarget_probe)
	var/mob/living/first = allocate(/mob/living/carbon/human/consistent)
	attacker.replacement = allocate(/mob/living/carbon/human/consistent)
	attacker.last_grab = world.time - 10 SECONDS
	attacker.staying = TRUE
	attacker.aggressive = TRUE
	attacker.last_antagonised = world.time
	attacker.Aggro(first, TRUE)
	attacker.handle_automated_movement()
	TEST_ASSERT_EQUAL(attacker.danger_source, attacker.replacement, "A new target was lost")
	TEST_ASSERT(attacker.is_attacker_defending(first), "Only the actual target was attacked")
	TEST_ASSERT(!attacker.is_attacker_defending(attacker.replacement), "Replacement was incorrectly marked as attacked")
	qdel(first)
	TEST_ASSERT_EQUAL(attacker.danger_source, attacker.replacement, "Removing a former target ended the new fight")
	TEST_ASSERT(attacker.combat_mode && attacker.move_intent == MOVE_INTENT_RUN, "NPC stopped fighting the replacement")

/datum/unit_test/npc_target_deleted/Run()
	var/mob/living/carbon/human/npc/retarget_probe/attacker = allocate(/mob/living/carbon/human/npc/retarget_probe)
	var/mob/living/victim = allocate(/mob/living/carbon/human/consistent)
	attacker.last_grab = world.time - 10 SECONDS
	attacker.staying = TRUE
	attacker.aggressive = TRUE
	attacker.last_antagonised = world.time
	attacker.Aggro(victim, TRUE)
	TEST_ASSERT(attacker.combat_mode && attacker.move_intent == MOVE_INTENT_RUN, "NPC did not enter combat")
	attacker.handle_automated_movement()
	TEST_ASSERT(QDELETED(victim), "Test hit must delete the target")
	TEST_ASSERT_NULL(attacker.danger_source, "Deleted combatant was retained")
	TEST_ASSERT_NULL(attacker.attacking_target_ref, "Stale target was marked after removal")
	TEST_ASSERT(!attacker.combat_mode, "NPC kept fighting after its last target was deleted")
	TEST_ASSERT_EQUAL(attacker.move_intent, MOVE_INTENT_WALK, "NPC kept running after combat")

/datum/unit_test/npc_witness/Run()
	var/mob/living/carbon/human/npc/probe = allocate(/mob/living/carbon/human/npc)
	var/mob/living/witness = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/previous = allocate(/mob/living/carbon/human/consistent)
	probe.fleeing_from = previous
	probe.remember_combatant(previous)
	probe.fleeing_from = witness
	probe.remember_combatant(witness)
	qdel(previous)
	TEST_ASSERT_EQUAL(probe.fleeing_from, witness, "Deleting an old witness removed the new one")
	qdel(witness)
	TEST_ASSERT_NULL(probe.fleeing_from, "A sleeping NPC retained a deleted witness")

/datum/unit_test/npc_landmarks/Run()
	var/mob/living/carbon/human/npc/probe = allocate(/mob/living/carbon/human/npc)
	var/turf/near = get_step(probe, EAST)
	var/turf/middle = get_step(near, EAST)
	var/turf/far = get_step(middle, EAST)
	var/obj/effect/landmark/npcactivity/adjacent = allocate(/obj/effect/landmark/npcactivity, near)
	var/obj/effect/landmark/npcactivity/second = allocate(adjacent.type, middle)
	var/obj/effect/landmark/npcactivity/first = allocate(adjacent.type, far)
	var/list/saved = GLOB.npc_activities
	var/list/saved_abilities = GLOB.npc_ability_turfs
	var/list/saved_walls = GLOB.npc_wall_turfs
	var/list/saved_beacons = GLOB.npc_beacon_turfs
	var/exception/failure
	try
		GLOB.npc_ability_turfs = list()
		GLOB.npc_wall_turfs = list()
		GLOB.npc_beacon_turfs = list()
		check_routes(probe, adjacent, second, first)
	catch(var/exception/error)
		failure = error
	GLOB.npc_activities = saved
	GLOB.npc_activity_routes.Cut()
	GLOB.npc_ability_turfs = saved_abilities
	GLOB.npc_wall_turfs = saved_walls
	GLOB.npc_beacon_turfs = saved_beacons
	TEST_ASSERT_NULL(failure, "Path selection raised [failure]")

/datum/unit_test/npc_landmarks/proc/check_routes(mob/living/carbon/human/npc/probe, atom/adjacent, atom/second, atom/first)
	GLOB.npc_activities = list()
	GLOB.npc_activity_routes.Cut()
	TEST_ASSERT_NULL(probe.ChoosePath(), "Empty marker list should have no route")
	GLOB.npc_activities = list(adjacent, second, first)
	GLOB.npc_activity_routes.Cut()
	TEST_ASSERT_EQUAL(probe.ChoosePath(), adjacent, "An adjacent first marker must stay the fallback")
	GLOB.npc_activities = list(first, second, adjacent)
	GLOB.npc_activity_routes.Cut()
	TEST_ASSERT_EQUAL(probe.ChoosePath(), second, "The nearest eligible marker was skipped")

	// Actual map landmarks disappear on creation. Routing must still see their turf.
	var/turf/approach = get_turf(second)
	var/obj/effect/landmark/npcability/ability = new(approach)
	TEST_ASSERT(QDELETED(ability), "The approach marker must already be gone")
	TEST_ASSERT_EQUAL(probe.ChoosePath(), first, "A valid approach should beat the nearer fallback")
	GLOB.npc_ability_turfs -= approach
	TEST_ASSERT_EQUAL(probe.ChoosePath(), second, "Removing an approach should restore the fallback immediately")
	var/obj/effect/landmark/npcactivity/moved_marker = second
	moved_marker.forceMove(get_turf(adjacent))
	TEST_ASSERT_EQUAL(probe.ChoosePath(), first, "A moved landmark left a stale route")
	moved_marker.forceMove(approach)
	TEST_ASSERT_EQUAL(probe.ChoosePath(), second, "A returning landmark was not indexed")
	var/obj/effect/landmark/npcwall/wall = new(approach)
	TEST_ASSERT(QDELETED(wall), "The wall marker must already be gone")
	TEST_ASSERT_EQUAL(probe.CreateWay(EAST), get_turf(adjacent), "Street scan crossed a marked NPC wall")

/// A ranged attack has two independent properties. The old expression made
/// every projectile a stamina hit, including a damaging firearm.
/datum/unit_test/npc_ranged_flags
	var/seen_flags

/datum/unit_test/npc_ranged_flags/proc/observe(atom/source, atom/attacker, attack_flags)
	SIGNAL_HANDLER
	seen_flags = attack_flags

/datum/unit_test/npc_ranged_flags/Run()
	var/obj/item/target = allocate(/obj/item)
	target.AddElement(/datum/element/relay_attackers)
	RegisterSignal(target, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(observe))
	var/mob/living/carbon/human/thrower = allocate(/mob/living/carbon/human/consistent)
	var/obj/projectile/shot = allocate(/obj/projectile)
	shot.firer = thrower
	shot.damage = 10
	var/obj/item/rock = allocate(/obj/item)
	rock.throwforce = 10
	var/datum/thrownthing/flight = allocate(/datum/thrownthing, rock, target, NORTH, 3, 1, thrower)
	for(var/damage_type in list(BRUTE, STAMINA))
		var/expected = ATTACK_RANGED | (damage_type == STAMINA ? ATTACKER_STAMINA_ATTACK : ATTACKER_DAMAGING_ATTACK)
		shot.damage_type = damage_type
		seen_flags = null
		SEND_SIGNAL(target, COMSIG_PROJECTILE_PREHIT, shot)
		TEST_ASSERT_EQUAL(seen_flags, expected, "Wrong projectile flags for [damage_type]")
		rock.damtype = damage_type
		seen_flags = null
		SEND_SIGNAL(target, COMSIG_ATOM_PREHITBY, rock, flight)
		TEST_ASSERT_EQUAL(seen_flags, expected, "Wrong throw flags for [damage_type]")
	UnregisterSignal(target, COMSIG_ATOM_WAS_ATTACKED)

/datum/unit_test/npc_flee
	var/attempts = 0

/datum/unit_test/npc_flee/proc/count_attempt()
	SIGNAL_HANDLER
	attempts++

/datum/unit_test/npc_flee/Run()
	// Other cases can leave cancelled slots in the shared queues. SS_IDLE
	// processes a single slot per fire, even when that slot is empty.
	var/datum/npc_reaction_queue/saved_victims = SSnpcreactions.victims
	var/datum/npc_reaction_queue/saved_witnesses = SSnpcreactions.witnesses
	var/saved_priority = SSnpcreactions.priority
	var/saved_can_fire = SSnpcreactions.can_fire
	var/exception/failure
	SSnpcreactions.victims = new(TRUE)
	SSnpcreactions.witnesses = new(FALSE)
	SSnpcreactions.priority = initial(SSnpcreactions.priority)
	try
		check_escape()
	catch(var/exception/error)
		failure = error
	SSnpcreactions.victims = saved_victims
	SSnpcreactions.witnesses = saved_witnesses
	SSnpcreactions.priority = saved_priority
	SSnpcreactions.can_fire = saved_can_fire
	TEST_ASSERT_NULL(failure, "Escape raised [failure]")

/datum/unit_test/npc_flee/proc/check_escape()
	var/mob/living/carbon/human/npc/civilian = allocate(/mob/living/carbon/human/npc)
	civilian.socialrole = new /datum/socialrole
	RegisterSignal(civilian, COMSIG_MOVABLE_MOVED_FROM_LOOP, PROC_REF(count_attempt))
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human/consistent, get_step(civilian, EAST))
	civilian.last_grab = world.time - 10 SECONDS
	civilian.last_antagonised = world.time
	civilian.realistic_say("Wait")
	var/timer = civilian.talk_finish_timer
	TEST_ASSERT(timer && timer != TIMER_ID_NULL, "Speech must be cancellable while typing")
	civilian.Aggro(attacker)
	TEST_ASSERT(!civilian.is_talking && !timeleft(timer), "Combat did not interrupt the conversation")
	TEST_ASSERT(civilian.reaction_slot < 0, "A witness should queue for the next reaction tick")
	civilian.Aggro(attacker, TRUE)
	var/victim_plea_was_used = FALSE
	for(var/phrase in civilian.socialrole.victim_help_phrases)
		if(LAZYACCESS(civilian.urgent_speech_deadlines, phrase) > world.time)
			victim_plea_was_used = TRUE
			break
	TEST_ASSERT(victim_plea_was_used, "A fleeing civilian should call for help immediately after being hit")
	var/slot = civilian.reaction_slot
	TEST_ASSERT(slot > 0, "Direct damage must promote a witness")
	TEST_ASSERT(SSnpcreactions.priority > initial(SSnpcreactions.priority), "The first step was not prioritised")
	for(var/pellet in 1 to 12)
		civilian.Aggro(attacker, TRUE)
	TEST_ASSERT_EQUAL(civilian.reaction_slot, slot, "A burst duplicated the reaction")
	TEST_ASSERT_EQUAL(attempts, 0, "A pre-hit signal moved the victim during damage resolution")
	SSnpcreactions.fire(FALSE)
	var/datum/move_loop/has_target/dist_bound/move_away/npc/escape = GLOB.move_manager.processing_on(civilian, SSnpcreactions)
	TEST_ASSERT(istype(escape), "Civilian did not receive an escape loop")
	TEST_ASSERT_EQUAL(escape.target, attacker, "Wrong threat")
	var/start = escape.timer
	TEST_ASSERT_EQUAL(attempts, 1, "The victim did not get exactly one initial attempt")
	TEST_ASSERT_EQUAL(SSnpcreactions.priority, initial(SSnpcreactions.priority), "A routine step kept the victim boost")
	TEST_ASSERT(start > world.time && start == civilian.next_flee_step, "The first step ignored the movement delay")
	civilian.Aggro(attacker, TRUE)
	// Force one extra dispatch in the same tick, even with no MC in this fixture.
	SSnpcreactions.victims.last_intake = -1
	SSnpcreactions.fire(TRUE)
	TEST_ASSERT_EQUAL(attempts, 1, "A repeated hit granted an extra step")
	TEST_ASSERT_EQUAL(escape.timer, start, "A repeated hit restarted the step timer")
	civilian.realistic_say("Help")
	civilian.Annoy(attacker)
	TEST_ASSERT(civilian.is_talking && civilian.can_npc_move(), "A cry for help stopped the runner")
	civilian.handle_automated_movement()
	TEST_ASSERT_EQUAL(GLOB.move_manager.processing_on(civilian, SSnpcreactions), escape, "Routine AI replaced the urgent loop")
	TEST_ASSERT_EQUAL(escape.timer, start, "Restarting a timer delays the first step")
	ADD_TRAIT(civilian, TRAIT_IMMOBILIZED, TRAIT_SOURCE_UNIT_TESTS)
	var/atom/origin = civilian.loc
	escape.move()
	TEST_ASSERT_EQUAL(civilian.loc, origin, "Immobilization did not block the step")
	TEST_ASSERT(QDELETED(escape), "The blocked loop was not stopped")
	REMOVE_TRAIT(civilian, TRAIT_IMMOBILIZED, TRAIT_SOURCE_UNIT_TESTS)
	civilian.last_antagonised = world.time - 40 SECONDS
	civilian.handle_automated_movement()
	TEST_ASSERT_EQUAL(civilian.danger_source, attacker, "The speech timestamp ended fresh combat")
	qdel(attacker)
	TEST_ASSERT_NULL(civilian.danger_source, "Deleted attacker was retained")
	TEST_ASSERT_NULL(GLOB.move_manager.processing_on(civilian, SSnpcreactions), "Escape loop outlived its target")

	// A fresh witness need not wait for an old movement bucket. Drain the
	// cancelled witness slot left by the promotion above, even if MC yields.
	var/mob/living/carbon/human/witness_threat = allocate(/mob/living/carbon/human/consistent, get_step(civilian, EAST))
	civilian.last_antagonised = world.time
	civilian.next_flee_step = 0
	civilian.Aggro(witness_threat)
	var/attempts_before = attempts
	SSnpcreactions.witnesses.last_intake = -1
	SSnpcreactions.fire(FALSE)
	if(civilian.reaction_slot)
		SSnpcreactions.fire(TRUE)
	TEST_ASSERT_EQUAL(attempts, attempts_before + 1, "A new witness had to wait for the repeat queue")
	var/due = civilian.next_flee_step
	TEST_ASSERT(due > world.time, "A witness step did not start the normal delay")
	civilian.Aggro(witness_threat, TRUE)
	SSnpcreactions.victims.last_intake = -1
	SSnpcreactions.fire(TRUE)
	TEST_ASSERT_EQUAL(attempts, attempts_before + 1, "Promotion gave a moving witness an extra step")
	TEST_ASSERT_EQUAL(civilian.next_flee_step, due, "Promotion changed the witness step deadline")

/datum/unit_test/npc_flee_cancel/Run()
	var/mob/living/carbon/human/npc/civilian = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human/consistent)
	civilian.socialrole = new /datum/socialrole
	civilian.last_grab = world.time - 10 SECONDS
	civilian.last_antagonised = world.time
	civilian.Aggro(attacker, TRUE)
	civilian.set_stat(DEAD)
	TEST_ASSERT(!civilian.decision_batch && !civilian.reaction_slot, "Dead NPC stayed scheduled")
	civilian.set_stat(STABLE)
	TEST_ASSERT(civilian.decision_batch == SShumannpcpool.ready, "Revival must rejoin ordinary scheduling")
	var/previous_victim_plea_deadline = civilian.next_victim_plea
	civilian.aggressive = TRUE
	civilian.Aggro(attacker, TRUE)
	TEST_ASSERT(!civilian.reaction_slot, "Armed or aggressive actors may not get extra attack turns")
	TEST_ASSERT_EQUAL(civilian.next_victim_plea, previous_victim_plea_deadline, "Aggressive NPCs should not use the fleeing-victim cries")

/datum/unit_test/npc_movement_owner/Run()
	var/mob/living/carbon/human/npc/civilian = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human/consistent, get_step(civilian, EAST))
	civilian.last_grab = world.time - 10 SECONDS
	civilian.last_antagonised = world.time
	// Same forced movement as Dread Gaze, including the default priority.
	var/datum/move_loop/gaze = GLOB.move_manager.move_away(civilian, attacker, 10, civilian.cached_multiplicative_slowdown, 6 SECONDS)
	TEST_ASSERT(gaze, "Missing Dread Gaze movement")
	civilian.hold_for_talk(attacker)
	TEST_ASSERT_EQUAL(GLOB.move_manager.processing_on(civilian, SSmovement), gaze, "Street dialogue cancelled a discipline")
	civilian.release_from_talk()
	civilian.npc_walk_to(attacker)
	civilian.avoid_hazard(attacker)
	TEST_ASSERT_EQUAL(GLOB.move_manager.processing_on(civilian, SSmovement), gaze, "A routine action replaced a discipline")
	civilian.tupik_loc = civilian.loc
	civilian.tupik_steps = 3
	civilian.walktarget = get_turf(attacker)
	civilian.dormant = TRUE
	COOLDOWN_START(civilian, dormancy_check_cooldown, 30 SECONDS)
	civilian.Life(SSMOBS_DT)
	TEST_ASSERT_EQUAL(civilian.loc, civilian.tupik_loc, "Unsticking overrode forced movement")
	qdel(gaze)
	civilian.avoid_hazard(attacker)
	TEST_ASSERT(GLOB.move_manager.processing_on(civilian, SSmovement), "No previous movement to interrupt")
	civilian.Aggro(attacker, TRUE)
	TEST_ASSERT_NULL(GLOB.move_manager.processing_on(civilian, SSmovement), "Old witness movement retained priority")
	var/datum/move_loop/external = GLOB.move_manager.move_to(civilian, attacker, 1, 2)
	SSnpcreactions.cancel(civilian)
	var/datum/move_loop/suspended = civilian.start_fleeing(attacker)
	TEST_ASSERT(suspended && !(suspended.status & MOVELOOP_STATUS_QUEUED), "A suspended escape entered the movement queue")
	TEST_ASSERT_EQUAL(GLOB.move_manager.processing_on(civilian, SSmovement), external, "Flight preempted external movement")
	civilian.on_player_takeover()
	TEST_ASSERT(!civilian.reaction_slot && !civilian.reaction_batch, "Controlled civilian kept a pending reaction")
	TEST_ASSERT_NULL(civilian.move_packet.existing_loops[SSnpcreactions], "A suspended escape survived takeover")
	TEST_ASSERT_EQUAL(GLOB.move_manager.processing_on(civilian, SSmovement), external, "Takeover cancelled external movement")

/datum/unit_test/npc_crowd_cross
	var/passes = 0

/datum/unit_test/npc_crowd_cross/proc/pass(datum/source)
	SIGNAL_HANDLER
	passes++
	return COMPONENT_LIVING_PASSABLE

/datum/unit_test/npc_crowd_cross/Run()
	var/mob/living/carbon/human/npc/blocker = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/npc/mover = allocate(blocker.type, get_step(blocker, EAST))
	TEST_ASSERT(!blocker.Cross(mover), "Standing pedestrians must collide")
	RegisterSignal(blocker, COMSIG_LIVING_CAN_ALLOW_THROUGH, PROC_REF(pass))
	TEST_ASSERT(blocker.Cross(mover) && passes == 1, "A custom pass rule was skipped or duplicated")
	UnregisterSignal(blocker, COMSIG_LIVING_CAN_ALLOW_THROUGH)
	mover.movement_type |= PHASING
	TEST_ASSERT(blocker.Cross(mover), "Phasing must bypass a standing pedestrian")
	mover.movement_type &= ~PHASING
	mover.set_density(FALSE)
	TEST_ASSERT(blocker.Cross(mover), "Non-solid mover was blocked")
	mover.set_density(TRUE)
	TEST_ASSERT(!blocker.Cross(mover), "Collision result was stale after a density change")

/// One lethal ranged hit wakes witnesses. Nonlethal and self-defence hits
/// still register with the actual victim without involving bystanders.
/datum/unit_test/npc_ranged_witness/Run()
	var/mob/living/carbon/human/npc/victim = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/npc/bystander = allocate(victim.type, get_step(victim, EAST))
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human/consistent, get_step(victim, NORTH))
	var/obj/projectile/shot = allocate(/obj/projectile)
	shot.firer = attacker
	shot.damage = 10
	bystander.last_antagonised = world.time
	victim.last_antagonised = world.time
	shot.damage_type = STAMINA
	SEND_SIGNAL(victim, COMSIG_PROJECTILE_PREHIT, shot)
	TEST_ASSERT_EQUAL(victim.danger_source, attacker, "Victim ignored a nonlethal shot")
	TEST_ASSERT_NULL(bystander.danger_source, "Nonlethal shot alarmed a witness")
	shot.damage_type = BRUTE
	victim.mark_attacking(attacker)
	SEND_SIGNAL(victim, COMSIG_PROJECTILE_PREHIT, shot)
	TEST_ASSERT_NULL(bystander.danger_source, "A self-defence hit alarmed a witness")
	victim.attacking_target_ref = null
	SEND_SIGNAL(victim, COMSIG_PROJECTILE_PREHIT, shot)
	TEST_ASSERT_EQUAL(bystander.danger_source, attacker, "A visible damaging shot was ignored")
	TEST_ASSERT(victim.reaction_slot > 0 && bystander.reaction_slot < 0, "Ranged reaction priority was lost")

/datum/unit_test/npc_fire_cells/Run()
	var/mob/living/carbon/human/npc/civilian = allocate(/mob/living/carbon/human/npc)
	var/turf/site = get_turf(civilian)
	var/datum/spatial_grid_cell/cell = SSspatial_grid.get_cell_of(site)
	var/nearby = cell.nearby_turf_fires
	var/total = SSturf_fire.indexed_npc_fires
	var/obj/effect/abstract/turf_fire/first = allocate(/obj/effect/abstract/turf_fire/magical, get_step(site, NORTH))
	var/obj/effect/abstract/turf_fire/second = allocate(first.type, get_step(site, EAST))
	TEST_ASSERT_EQUAL(SSturf_fire.indexed_npc_fires, total + 2, "Unindexed fire")
	TEST_ASSERT_EQUAL(cell.nearby_turf_fires, nearby + 2, "Overlap dropped one fire")
	TEST_ASSERT(civilian.fire_may_be_near(), "Fire next to walker was filtered")
	var/obj/effect/abstract/turf_fire/visible = locate(/obj/effect/abstract/turf_fire) in view(DEFAULT_SIGHT_DISTANCE, civilian)
	TEST_ASSERT_EQUAL(civilian.find_visible_fire(), visible, "The index changed BYOND's choice of fire")
	qdel(first)
	TEST_ASSERT_EQUAL(cell.nearby_turf_fires, nearby + 1, "Removing a fire removed its neighbour")
	qdel(second)
	TEST_ASSERT_EQUAL(cell.nearby_turf_fires, nearby, "Stale fire coverage after removal")
	TEST_ASSERT_EQUAL(SSturf_fire.indexed_npc_fires, total, "Fire deletion leaked an index entry")

/// A cancelled slot must neither skip the next victim nor admit new arrivals in the same tick.
/datum/unit_test/npc_reaction_queue/Run()
	var/datum/npc_reaction_queue/queue = allocate(/datum/npc_reaction_queue, TRUE)
	var/mob/living/carbon/human/npc/first = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/npc/second = allocate(first.type)
	queue.enqueue(first)
	queue.enqueue(second)
	TEST_ASSERT(queue.prepare_batch(), "Missing first reaction batch")
	SSnpcreactions.cancel(first)
	queue.enqueue(first)

	TEST_ASSERT_NULL(queue.take_next(), "A cancelled slot was reused")
	TEST_ASSERT(queue.prepare_batch(), "A pause lost the rest of the batch")
	TEST_ASSERT_EQUAL(queue.take_next(), second, "The waiting victim jumped the queue")
	TEST_ASSERT(!second.reaction_slot && !second.reaction_batch, "A served victim kept a queue reference")
	TEST_ASSERT(!queue.prepare_batch() && queue.has_work(), "New arrivals need a new tick")
	queue.last_intake = -1
	TEST_ASSERT(queue.prepare_batch(), "Next tick lost an arrival")
	TEST_ASSERT_EQUAL(queue.take_next(), first, "A cancelled and requeued victim disappeared")
	TEST_ASSERT(!queue.has_work(), "Empty reaction queue still active")

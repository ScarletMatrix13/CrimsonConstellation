SUBSYSTEM_DEF(humannpcpool)
	name = "Human NPC Pool"
#ifndef UNIT_TESTS
	ss_flags = SS_POST_FIRE_TIMING | SS_BACKGROUND
#else
	ss_flags = SS_NO_INIT | SS_NO_FIRE
#endif
	priority = FIRE_PRIORITY_NPC
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	wait = 0.3 SECONDS

	dependencies = list(
		/datum/controller/subsystem/mapping,
		/datum/controller/subsystem/atoms,
	)

	/// One membership per living NPC. Each ordinary pass consumes detached
	/// buckets, so a signal can safely remove, add or reschedule another NPC.
	var/list/ready = list()
	var/list/currentrun = list()
	var/list/pending_batches = list()
	var/list/deferred = list()
	/// A previously safe cell could now contain a visible fire.
	var/fire_dirty = FALSE

/datum/controller/subsystem/humannpcpool/Initialize()
	try_repopulate()
	return SS_INIT_SUCCESS

/datum/controller/subsystem/humannpcpool/stat_entry(msg)
	var/list/activelist = GLOB.npc_list
	var/list/living_list = GLOB.alive_npc_list
	msg = "NPCS:[length(activelist)] Living: [length(living_list)]"
	return ..()

/mob/living/carbon/human/npc
	/// Index in a shared batch. Leave a hole on cancellation instead of shifting the crowd.
	var/list/decision_batch
	var/decision_slot

/mob/living/carbon/human/npc/proc/cancel_decision()
	if(decision_batch)
		decision_batch[decision_slot] = null
		decision_batch = null
		decision_slot = null

/datum/controller/subsystem/humannpcpool/proc/wake(mob/living/carbon/human/npc/npc)
	if(npc.stat == DEAD || QDELETED(npc) || npc.decision_batch == ready || npc.decision_batch == currentrun)
		return
	npc.cancel_decision()
	ready += npc
	npc.decision_batch = ready
	npc.decision_slot = length(ready)

/// SSmovement already owns the next step. Do not select the same walk
/// again unless its target, speed or one of the competing actions changed.
/mob/living/carbon/human/npc/proc/patrol_is_current()
	if(!walktarget || danger_source || pulledby || fleeing_from || spawned_weapon)
		return FALSE
	var/datum/move_loop/has_target/dist_bound/move_to/npc/patrol = move_packet?.running_loop
	if(!istype(patrol) || patrol != move_packet.existing_loops[SSmovement] || patrol.target != walktarget)
		return FALSE
	return patrol.delay == max(cached_multiplicative_slowdown, world.tick_lag) && (!length(SSturf_fire.processing) || !fire_may_be_near())

/// Recheck visibility on the same deadline even if movement is overloaded.
/// A stopped or displaced loop may requeue us from inside npc_is_dormant().
/datum/controller/subsystem/humannpcpool/proc/dispatch(mob/living/carbon/human/npc/npc)
	var/continuing = !npc.dormant && npc.patrol_is_current()
	if(continuing)
		if(COOLDOWN_FINISHED(npc, dormancy_check_cooldown) && isturf(npc.loc) && npc.can_npc_move(attempt_resist = FALSE))
			npc.npc_is_dormant()
	else if(!npc.dormant || npc.danger_source || npc.pulledby || COOLDOWN_FINISHED(npc, dormancy_check_cooldown) \
		|| (!npc.staying && !npc.walktarget && COOLDOWN_FINISHED(npc, choose_path_cooldown)))
		npc.handle_automated_movement()

	if(QDELETED(npc) || npc.stat == DEAD || npc.decision_batch)
		return
	var/due = min(npc.dormancy_check_cooldown, world.time + 2 SECONDS)
	var/list/destination = ready
	if(due > world.time + wait && !npc.danger_source && !npc.pulledby && !npc.fleeing_from)
		var/defer = FALSE
		if(npc.dormant)
			if(!npc.staying && !npc.walktarget)
				due = min(due, npc.choose_path_cooldown)
			defer = due > world.time + wait
		else
			defer = continuing || npc.patrol_is_current()
		if(defer)
			var/key = num2text(due, 16)
			destination = deferred[key]
			if(!destination)
				destination = list()
				deferred[key] = destination
	destination += npc
	npc.decision_batch = destination
	npc.decision_slot = length(destination)

/datum/controller/subsystem/humannpcpool/fire(resumed = FALSE)
	if(!resumed)
		currentrun = ready
		ready = list()
		var/flush_walkers = fire_dirty
		fire_dirty = FALSE
		for(var/key in deferred)
			if(flush_walkers || text2num(key) <= world.time)
				pending_batches += list(deferred[key])
				deferred -= key

		if(length(GLOB.npc_spawn_points) && length(GLOB.alive_npc_list) < SSmapping.current_map.max_npcs)
			spawn_random_npc()

	while(length(currentrun) || length(pending_batches))
		if(!length(currentrun))
			currentrun = pending_batches[length(pending_batches)]
			--pending_batches.len
			continue
		var/mob/living/carbon/human/npc/npc = currentrun[length(currentrun)]
		--currentrun.len
		if(npc)
			npc.decision_batch = null
			npc.decision_slot = null
			if(npc.stat != DEAD && !QDELETED(npc))
				dispatch(npc)
		if(MC_TICK_CHECK)
			return

/datum/controller/subsystem/humannpcpool/Recover()
	for(var/mob/living/carbon/human/npc/npc as anything in GLOB.alive_npc_list)
		npc.cancel_decision()
		wake(npc)

/datum/controller/subsystem/humannpcpool/proc/spawn_random_npc()
	var/atom/chosen_spawn_point = pick(GLOB.npc_spawn_points)
	var/creating_npc = pick(
		/mob/living/carbon/human/npc/police, \
		/mob/living/carbon/human/npc/bandit, \
		/mob/living/carbon/human/npc/hobo, \
		/mob/living/carbon/human/npc/walkby, \
		/mob/living/carbon/human/npc/business \
	)
	new creating_npc(get_turf(chosen_spawn_point))

/datum/controller/subsystem/humannpcpool/proc/try_repopulate()
#ifndef UNIT_TESTS
	if (!length(GLOB.npc_spawn_points))
		return

	while (length(GLOB.alive_npc_list) < SSmapping.current_map.max_npcs)
		spawn_random_npc()
#endif

/// Escape loops use independent movement buckets. A paused SSmovement can
/// be seconds behind dense patrol traffic even while the world runs at 20 TPS.
/// A positive slot is a victim, a negative slot is a bystander.
MOVEMENT_SUBSYSTEM_DEF(npcreactions)
	name = "NPC Reactions"
#ifndef UNIT_TESTS
	ss_flags = SS_NO_INIT | SS_TICKER
#else
	ss_flags = SS_NO_INIT | SS_NO_FIRE
#endif
	priority = FIRE_PRIORITY_MOBS
	wait = 1
	can_fire = FALSE
	var/list/victims = list()
	var/list/witnesses = list()
	var/list/current_victims
	var/list/current_witnesses
	var/victim_head = 1
	var/witness_head = 1
	/// Limit each kind of intake to one finite batch per tick, including resumes.
	var/last_victim_intake = -1
	var/last_witness_intake = -1

/mob/living/carbon/human/npc
	var/reaction_slot = 0
	var/list/reaction_batch

/datum/controller/subsystem/movement/npcreactions/proc/cancel(mob/living/carbon/human/npc/npc)
	if(!npc.reaction_slot)
		return
	npc.reaction_batch[abs(npc.reaction_slot)] = null
	npc.reaction_batch = null
	npc.reaction_slot = 0

/datum/controller/subsystem/movement/npcreactions/proc/request(mob/living/carbon/human/npc/npc, direct)
	if(npc.reaction_slot)
		if(!direct || npc.reaction_slot > 0)
			return
		cancel(npc)
	var/list/queue = direct ? victims : witnesses
	queue += npc
	npc.reaction_batch = queue
	npc.reaction_slot = direct ? length(queue) : -length(queue)
	if(direct)
		// Boost only pending victims. The MC snapshots this when enqueuing,
		// so it never changes the budget of a slice already in progress.
		priority = FIRE_PRIORITY_TIMED_ACTIONS
	can_fire = TRUE

/datum/controller/subsystem/movement/npcreactions/fire(resumed)
	if(!resumed)
		canonical_time = world.time
	// Reserve time for repeat steps only if they are actually due. A timer
	// just created by first_step() is not a reason to idle half a tick slice.
	var/repeats_due = length(sorted_buckets) && sorted_buckets[1][MOVEMENT_BUCKET_TIME] <= canonical_time
	var/intake_limit = (TICK_USAGE + Master.current_ticklimit) * 0.5
	while(TRUE)
		// A paused batch can finish partway through a new tick. Take that
		// tick's waiting victims immediately, at most once per queue.
		if(victim_head > length(current_victims))
			current_victims = null
			if(last_victim_intake != world.time && length(victims))
				last_victim_intake = world.time
				current_victims = victims
				victims = list()
				victim_head = 1
		var/mob/living/carbon/human/npc/npc
		var/direct = !!current_victims
		if(direct)
			npc = current_victims[victim_head]
			current_victims[victim_head++] = null
		else
			if(witness_head > length(current_witnesses))
				current_witnesses = null
				if(last_witness_intake == world.time || !length(witnesses))
					break
				last_witness_intake = world.time
				current_witnesses = witnesses
				witnesses = list()
				witness_head = 1
			npc = current_witnesses[witness_head]
			current_witnesses[witness_head++] = null
		if(npc)
			npc.reaction_batch = null
			npc.reaction_slot = 0
			var/mob/living/target = npc.danger_source
			if(!QDELETED(target) && !npc.has_weapon && !npc.aggressive && isturf(npc.loc) && npc.can_npc_move(attempt_resist = FALSE))
				var/datum/move_loop/new_escape = npc.start_fleeing(target)
				// Victims are drained first. A new witness also gets its first
				// step here, ahead of the backlog of already running escapes.
				if(!QDELETED(new_escape) && npc.next_flee_step <= world.time)
					first_step(new_escape)
		if(direct && victim_head > length(current_victims) && !length(victims))
			priority = initial(priority)
		if(MC_TICK_CHECK)
			return
		if(repeats_due && TICK_USAGE >= intake_limit)
			break
	if(victim_head > length(current_victims))
		current_victims = null
	if(witness_head > length(current_witnesses))
		current_witnesses = null
	..()
	can_fire = length(current_victims) || length(current_witnesses) || length(victims) || length(witnesses) || length(sorted_buckets)

/// Run a brand new escape's first step inside the MC budget, after attack
/// resolution, before repeat steps. process() keeps all movement signals,
/// collision behaviour and glide. A suspended or replaced loop must not run.
/datum/controller/subsystem/movement/npcreactions/proc/first_step(datum/move_loop/escape)
	if(!(escape.status & MOVELOOP_STATUS_QUEUED) || escape.timer > max(NEXT_VISUAL_TICK, world.time))
		return
	dequeue_loop(escape)
	escape.process()
	if(QDELETED(escape) || !(escape.status & MOVELOOP_STATUS_RUNNING) || (escape.status & (MOVELOOP_STATUS_PAUSED | MOVELOOP_STATUS_QUEUED)))
		return
	escape.timer = world.time + escape.delay
	queue_loop(escape)

/// A suspended loop can be resumed later by the movement manager.
/datum/controller/subsystem/movement/npcreactions/queue_loop(datum/move_loop/loop)
	can_fire = TRUE
	return ..()

/datum/controller/subsystem/movement/npcreactions/Recover()
	..()
	can_fire = !!length(sorted_buckets)
	for(var/mob/living/carbon/human/npc/npc as anything in GLOB.alive_npc_list)
		var/slot = npc.reaction_slot
		if(slot)
			npc.reaction_batch = null
			npc.reaction_slot = 0
			request(npc, slot > 0)

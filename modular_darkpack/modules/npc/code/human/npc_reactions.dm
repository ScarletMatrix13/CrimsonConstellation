/// Escape loops use independent movement buckets. A paused SSmovement can
/// be seconds behind dense patrol traffic even while the world runs at 20 TPS.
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
	var/datum/npc_reaction_queue/victims = new(TRUE)
	var/datum/npc_reaction_queue/witnesses = new(FALSE)

/mob/living/carbon/human/npc
	/// Zero means unscheduled. The sign stores priority (+ victim, - witness),
	/// the magnitude indexes reaction_batch, even across a pause or subsystem recovery.
	var/reaction_slot = 0
	var/list/reaction_batch

/// Victims and witnesses use the same FIFO rules, with independent intake times.
/// One queue per priority for the entire server.
/datum/npc_reaction_queue
	var/list/waiting = list()
	var/list/current
	var/head = 1
	var/last_intake = -1
	var/direct

/datum/npc_reaction_queue/New(direct_hit)
	. = ..()
	direct = direct_hit

/datum/npc_reaction_queue/proc/enqueue(mob/living/carbon/human/npc/npc)
	waiting += npc
	npc.reaction_batch = waiting
	npc.reaction_slot = direct ? length(waiting) : -length(waiting)

/// Snapshot once per tick, including resumes. A signal may append during a step.
/datum/npc_reaction_queue/proc/prepare_batch()
	if(current)
		return TRUE
	if(last_intake == world.time || !length(waiting))
		return FALSE
	last_intake = world.time
	current = waiting
	waiting = list()
	head = 1
	return TRUE

/// Take exactly one slot. A cancelled slot returns null and still costs tick budget.
/datum/npc_reaction_queue/proc/take_next()
	var/mob/living/carbon/human/npc/npc = current[head]
	current[head++] = null
	if(head > length(current))
		current = null
	if(npc)
		npc.reaction_batch = null
		npc.reaction_slot = 0
	return npc

/datum/npc_reaction_queue/proc/has_work()
	return length(current) || length(waiting)

/datum/controller/subsystem/movement/npcreactions/proc/cancel(mob/living/carbon/human/npc/npc)
	if(!npc.reaction_slot)
		return
	npc.reaction_batch[abs(npc.reaction_slot)] = null
	npc.reaction_batch = null
	npc.reaction_slot = 0

/datum/controller/subsystem/movement/npcreactions/proc/request(mob/living/carbon/human/npc/npc, direct)
	// Only a direct hit may promote an already queued witness.
	if(npc.reaction_slot)
		if(!direct || npc.reaction_slot > 0)
			return
		cancel(npc)
	if(direct)
		victims.enqueue(npc)
		// Boost only pending victims. The MC snapshots this when enqueuing,
		// so it never changes the budget of a slice already in progress.
		priority = FIRE_PRIORITY_TIMED_ACTIONS
	else
		witnesses.enqueue(npc)
	can_fire = TRUE

/datum/controller/subsystem/movement/npcreactions/fire(resumed)
	if(!resumed)
		canonical_time = world.time
	// Reserve time for repeat steps only if they are actually due. A timer
	// just created by first_step() is not a reason to idle half a tick slice.
	var/repeats_due = length(sorted_buckets) && sorted_buckets[1][MOVEMENT_BUCKET_TIME] <= canonical_time
	var/intake_limit = (TICK_USAGE + Master.current_ticklimit) * 0.5
	while(TRUE)
		// Check victims again after every step. Movement can trigger another attack.
		var/datum/npc_reaction_queue/queue
		if(victims.prepare_batch())
			queue = victims
		else if(witnesses.prepare_batch())
			queue = witnesses
		else
			break

		var/mob/living/carbon/human/npc/npc = queue.take_next()
		if(npc)
			begin_escape(npc)
		if(queue == victims && !victims.has_work())
			priority = initial(priority)
		if(MC_TICK_CHECK)
			return
		if(repeats_due && TICK_USAGE >= intake_limit)
			break

	// The parent processes subsequent steps using the normal movement timers.
	..()
	can_fire = victims.has_work() || witnesses.has_work() || length(sorted_buckets)

/// Revalidate after damage resolution. The victim may now be restrained or armed.
/datum/controller/subsystem/movement/npcreactions/proc/begin_escape(mob/living/carbon/human/npc/npc)
	var/mob/living/target = npc.danger_source
	if(QDELETED(target) || npc.has_weapon || npc.aggressive || !isturf(npc.loc))
		return
	if(!npc.can_npc_move(attempt_resist = FALSE))
		return
	var/datum/move_loop/new_escape = npc.start_fleeing(target)
	if(!QDELETED(new_escape) && npc.next_flee_step <= world.time)
		first_step(new_escape)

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

/// The urgent queue only starts civilian movement. Weapon use and resistance
/// rolls belong to the regular AI cadence, never to an extra fast update.
/mob/living/carbon/human/npc/proc/start_fleeing(mob/living/target)
	if(reaction_slot)
		return // Only the queued response may start this escape.
	var/datum/move_loop/has_target/dist_bound/move_away/npc/escape = move_packet?.existing_loops[SSnpcreactions]
	if(istype(escape) && escape.target == target)
		escape.distance = flee_distance
		escape.set_delay(cached_multiplicative_slowdown)
		return
	// Yield to external movement (including powers) but keep our timer.
	return GLOB.move_manager.add_to_loop(src, SSnpcreactions, /datum/move_loop/has_target/dist_bound/move_away/npc,
		MOVEMENT_DEFAULT_PRIORITY - 1, MOVEMENT_LOOP_START_INSTANT, null,
		cached_multiplicative_slowdown, INFINITY, target, flee_distance)

/// Retargeting must not grant an extra step within the previous movement delay.
/datum/move_loop/has_target/dist_bound/move_away/npc/loop_started()
	. = ..()
	var/mob/living/carbon/human/npc/runner = moving
	if(runner)
		timer = max(timer, runner.next_flee_step)

/datum/move_loop/has_target/dist_bound/move_away/npc/move()
	var/mob/living/carbon/human/npc/runner = moving
	var/mob/living/threat = runner.danger_source
	if(threat != target || QDELETED(threat) || (isliving(threat) && IS_UNCONSCIOUS_OR_CRIT(threat)) \
		|| runner.last_threat_time + 30 SECONDS <= world.time || runner.has_weapon || runner.aggressive \
		|| !isturf(runner.loc) || !runner.can_npc_move(attempt_resist = FALSE))
		qdel(src)
		return MOVELOOP_FAILURE
	if(!check_dist())
		return MOVELOOP_FAILURE
	runner.next_flee_step = world.time + delay
	// The native two-argument call stops returning a tile beyond six tiles
	// on BYOND 516. Use the same distance here as in the loop's range check.
	var/atom/old_loc = runner.loc
	var/turf/next = get_step_away(runner, target, distance)
	runner.Move(next, get_dir(runner, next), FALSE, !(flags & MOVEMENT_LOOP_NO_DIR_UPDATE))
	return old_loc != runner?.loc ? MOVELOOP_SUCCESS : MOVELOOP_FAILURE

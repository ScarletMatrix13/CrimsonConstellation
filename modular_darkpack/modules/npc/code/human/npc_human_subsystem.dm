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

	/// Next pass. Signals append here even while fire() is paused.
	var/list/ready = list()
	/// Detached work for this pass. Resume from the tail after a tick-budget pause.
	var/list/currentrun = list()
	/// Additional batches already due in this pass.
	var/list/pending_batches = list()
	/// Future checks, keyed by their world.time deadline.
	var/list/deferred = list()
	/// A previously safe cell could now contain a visible fire.
	var/fire_dirty = FALSE

/datum/controller/subsystem/humannpcpool/Initialize()
	try_repopulate()
	return SS_INIT_SUCCESS

/datum/controller/subsystem/humannpcpool/stat_entry(msg)
	msg = "NPCS:[length(GLOB.npc_list)] Living: [length(GLOB.alive_npc_list)]"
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
	npc.queue_decision(ready)

/// The caller must release the old slot first. Each NPC belongs to at most one batch.
/mob/living/carbon/human/npc/proc/queue_decision(list/batch)
	batch += src
	decision_batch = batch
	decision_slot = length(batch)

/// Start a fresh pass exactly once. Work created by a spawn goes to the next pass.
/datum/controller/subsystem/humannpcpool/proc/begin_pass()
	currentrun = ready
	ready = list()
	var/flush_walkers = fire_dirty
	fire_dirty = FALSE
	for(var/key in deferred)
		if(flush_walkers || text2num(key) <= world.time)
			pending_batches += list(deferred[key])
			deferred -= key

	if(length(GLOB.npc_spawn_points) && length(GLOB.alive_npc_list) < SSmapping.current_map.max_npcs)
		spawn_random_npc(off_screen = TRUE)

/datum/controller/subsystem/humannpcpool/fire(resumed = FALSE)
	if(!resumed)
		begin_pass()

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
		// Cancelled slots consume budget too.
		if(MC_TICK_CHECK)
			return

/// Recheck visibility on the same deadline even if movement is overloaded.
/// A stopped or displaced loop may requeue us from inside npc_is_dormant().
/datum/controller/subsystem/humannpcpool/proc/dispatch(mob/living/carbon/human/npc/npc)
	var/continuing = !npc.dormant && npc.patrol_is_current()
	if(continuing)
		if(COOLDOWN_FINISHED(npc, dormancy_check_cooldown) && isturf(npc.loc) && npc.can_npc_move())
			npc.npc_is_dormant()
	else if(!npc.dormant || npc.danger_source || npc.pulledby || npc.fleeing_from || npc.patrol_search \
		|| COOLDOWN_FINISHED(npc, dormancy_check_cooldown) || (npc.needs_route() && COOLDOWN_FINISHED(npc, choose_path_cooldown)))
		npc.handle_automated_movement()

	// A signal raised by the decision may already have scheduled the next one.
	if(QDELETED(npc) || npc.stat == DEAD || npc.decision_batch)
		return
	npc.queue_decision(next_batch(npc, continuing))

/// Active behaviour runs next pass. Only sleep and an unchanged patrol may wait.
/datum/controller/subsystem/humannpcpool/proc/next_batch(mob/living/carbon/human/npc/npc, continuing)
	var/due = min(npc.dormancy_check_cooldown, world.time + 2 SECONDS)
	if(due <= world.time + wait || npc.danger_source || npc.pulledby || npc.fleeing_from || npc.patrol_search)
		return ready

	if(npc.dormant)
		if(npc.needs_route())
			due = min(due, npc.choose_path_cooldown)
			if(due <= world.time + wait)
				return ready
	else if(!continuing && !npc.patrol_is_current())
		return ready

	var/key = num2text(due, 16)
	if(!deferred[key])
		deferred[key] = list()
	return deferred[key]

/datum/controller/subsystem/humannpcpool/Recover()
	for(var/mob/living/carbon/human/npc/npc as anything in GLOB.alive_npc_list)
		npc.cancel_decision()
		wake(npc)

/datum/controller/subsystem/humannpcpool/proc/spawn_random_npc(off_screen = FALSE)
	var/atom/chosen_spawn_point = pick(GLOB.npc_spawn_points)
	// CORVAX EDIT ADD START
	if(off_screen && is_on_player_screen(get_turf(chosen_spawn_point)))
		return
	// CORVAX EDIT ADD END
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
	if(!length(GLOB.npc_spawn_points))
		return

	while(length(GLOB.alive_npc_list) < SSmapping.current_map.max_npcs)
		spawn_random_npc()
#endif

#define DORMANT_NPC_LIFE_STRIDE 5
#define NPC_STUCK_TICKS 4

/// The mob subsystem calls Life even when the decision queue defers a patrol.
/mob/living/carbon/human/npc/Life(seconds_per_tick = SSMOBS_DT)
	if(stat == DEAD)
		return

	// Batch only the parent's physiology. Waking up flushes a partial interval.
	if(skipped_life_ticks < DORMANT_NPC_LIFE_STRIDE - 1 && life_can_wait())
		skipped_life_ticks++
	else
		var/elapsed = seconds_per_tick * (skipped_life_ticks + 1)
		skipped_life_ticks = 0
		. = ..(elapsed)

	if(pulledby && (prob(25) || aggressive))
		INVOKE_ASYNC(src, PROC_REF(Aggro), pulledby, TRUE)
	if(!can_npc_move())
		return

	nutrition = 400
	if(danger_source && get_dist(danger_source, src) < 7)
		last_threat_time = world.time
	if(fire_stacks >= 1)
		INVOKE_ASYNC(src, PROC_REF(execute_resist))

	// A stationary combatant must never be treated as a blocked patrol.
	if(danger_source)
		tupik_steps = 0
		return
	if(staying)
		return

	if(!walktarget && COOLDOWN_FINISHED(src, choose_path_cooldown))
		select_patrol_target()
	if(walktarget)
		EVLOG_PATH(src, EVLOG_CATEGORY_MOVELOOPS, "Set walktarget: [walktarget]", list(loc, get_turf(walktarget)))

	if(loc != tupik_loc)
		tupik_loc = loc
		tupik_steps = 0
		return
	tupik_steps++
	if(tupik_steps >= NPC_STUCK_TICKS)
		recover_stuck_patrol()

#undef NPC_STUCK_TICKS
#undef DORMANT_NPC_LIFE_STRIDE

/// Try an adjacent tile first. Only an unseen NPC on an activity route can jump to its target.
/mob/living/carbon/human/npc/proc/recover_stuck_patrol()
	var/datum/move_loop/walk = move_packet?.running_loop
	if(walk && !owns_routine_loop(walk))
		return

	var/direction = pick(NORTH, SOUTH, WEST, EAST)
	var/turf/adjacent = get_step(src, direction)
	face_atom(adjacent)
	if(!skip_blocked_step(adjacent, direction))
		step_to(src, adjacent, 0)

	// A step can change the target or bring a player into view.
	if(!walktarget || old_movement || observed_by_player())
		return
	var/turf/old_loc = loc
	var/turf/new_loc = get_turf(walktarget)
	forceMove(new_loc)
	EVLOG_PATH(src, EVLOG_CATEGORY_MOVELOOPS, "Moved unseen stuck NPC to patrol target", list(old_loc, new_loc))

/// Recheck after face_atom signals. A dense tile-sized walker cannot path to
/// distance zero inside a solid adjacent tile. Calling step() would cause Bump.
/mob/living/carbon/human/npc/proc/skip_blocked_step(turf/target, direction)
	if(!density || !target || !isturf(loc) || get_step(src, direction) != target)
		return FALSE
	if(!occupies_whole_tile(src))
		return FALSE
	if(target.density)
		return TRUE
	for(var/atom/movable/blocker as anything in target.contents)
		if(blocker.density && blocker.loc == target && occupies_whole_tile(blocker))
			return TRUE
	return FALSE

/mob/living/carbon/human/npc/proc/occupies_whole_tile(atom/movable/body)
	return !body.step_x && !body.step_y && !body.bound_x && !body.bound_y && body.bound_width == ICON_SIZE_X && body.bound_height == ICON_SIZE_Y

/// For small groups, skip viewers() only when every client is definitely out of range.
/mob/living/carbon/human/npc/proc/observed_by_player()
	if(length(GLOB.clients) <= 16)
		var/possible_observer = FALSE
		for(var/client/player)
			if(!player.mob || player.eye != player.mob || !isturf(player.mob.loc) || get_dist(player.mob, src) <= DEFAULT_SIGHT_DISTANCE)
				possible_observer = TRUE
				break
		if(!possible_observer)
			return FALSE

	for(var/mob/observer in viewers(DEFAULT_SIGHT_DISTANCE, src))
		if(observer.client)
			return TRUE
	return FALSE

/// Resolve blame before parent death signals, release equipment after them.
/mob/living/carbon/human/npc/death(gibbed)
	GLOB.move_manager.stop_looping(src)
	record_civilian_kill()
	. = ..()
	drop_sticky_items_on_death()

/mob/living/carbon/human/npc/proc/record_civilian_kill()
	if(!last_attacker || get_dist(src, last_attacker) >= 10 || key || hostile)
		return

	// Distance is measured to the attacker even when its creator takes the penalty.
	var/mob/living/carbon/human/killer
	if(istype(last_attacker, /mob/living/simple_animal/hostile))
		var/mob/living/simple_animal/hostile/minion = last_attacker
		killer = minion.my_creator
	else if(ishuman(last_attacker))
		killer = last_attacker
	if(!killer)
		return

	SEND_SIGNAL(killer, COMSIG_PATH_HIT, -1, 0, FALSE, 8)
	killer.killed_count++
	if(killer.warrant || killer.ignores_warrant)
		return

	if(killer.killed_count >= 5)
		killer.warrant = TRUE
		SEND_SOUND(killer, sound('modular_darkpack/modules/deprecated/sounds/suspect.ogg', volume = 75))
		to_chat(killer, span_userdanger("<b>ИДЁТ ПОЛИЦЕЙСКИЙ ШТУРМ</b>"))
	else
		SEND_SOUND(killer, sound('modular_darkpack/modules/deprecated/sounds/sus.ogg', volume = 75))
		to_chat(killer, span_userdanger("<b>ПОДОЗРИТЕЛЬНОЕ ДЕЙСТВИЕ (убийство)</b>"))

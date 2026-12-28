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

	if(!can_npc_move())
		return

	nutrition = 400
	if(danger_source && danger_source.z == z && get_dist(danger_source, src) < 7)
		last_threat_time = world.time
	if(fire_stacks >= 1)
		INVOKE_ASYNC(src, PROC_REF(execute_resist))

	// Life never moves a fighting NPC or an NPC held by another movement loop.
	if(danger_source || fleeing_from || grab_response || street_talk || !isturf(loc))
		tupik_steps = 0
		return
	if(staying && !walktarget)
		return

	if(loc != tupik_loc)
		tupik_loc = loc
		tupik_steps = 0
	else
		tupik_steps++
	if(!walktarget || move_packet?.running_loop || move_packet?.existing_loops[SSmovement])
		return
	if(dormant)
		// Residents return on each Life. Street walkers rest one Life
		// after moving, without jumping across unseen walls or water.
		if(home_post || npc_open_water(loc) || tupik_steps)
			tupik_steps = 0
			advance_patrol()
	else if(tupik_steps >= NPC_STUCK_TICKS)
		tupik_steps = 0
		SShumannpcpool.wake(src)

#undef NPC_STUCK_TICKS
#undef DORMANT_NPC_LIFE_STRIDE

/// Do not start a detour with a guaranteed collision on the adjacent tile.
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

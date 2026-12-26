/mob/living/carbon/human/npc/proc/npc_walk_to(atom/target)
	var/datum/move_loop/has_target/dist_bound/move_to/npc/current_loop = GLOB.move_manager.processing_on(src, SSmovement)
	if(istype(current_loop) && current_loop.target == target && current_loop.delay == max(cached_multiplicative_slowdown, world.tick_lag))
		return
	start_routine_walk(/datum/move_loop/has_target/dist_bound/move_to/npc, target, 0)

/// The full path search runs only when a straight step is blocked, it costs far more than the step itself
/datum/move_loop/has_target/dist_bound/move_to/npc

/datum/move_loop/has_target/dist_bound/move_to/npc/loop_stopped()
	. = ..()
	if(!QDELETED(moving))
		SShumannpcpool.wake(moving)

/datum/move_loop/has_target/dist_bound/move_to/npc/move()
	if(!check_dist())
		return MOVELOOP_FAILURE
	var/atom/old_loc = moving.loc
	var/update_dir = !(flags & MOVEMENT_LOOP_NO_DIR_UPDATE)
	var/turf/next = get_step_towards(moving, target)
	if(next && !next.is_blocked_turf(exclude_mobs = TRUE, source_atom = moving))
		moving.Move(next, get_dir(moving, next), FALSE, update_dir)
	if(QDELETED(moving))
		return MOVELOOP_FAILURE
	if(moving.loc == old_loc)
		next = get_step_to(moving, target)
		moving.Move(next, get_dir(moving, next), FALSE, update_dir)
	return old_loc != moving?.loc ? MOVELOOP_SUCCESS : MOVELOOP_FAILURE

/// A normal standing civilian blocks another solid walker. This is the
/// common negative result of Cross -> CanPass -> living.CanAllowThrough.
/// Leave the actual Bump, swap, push and their order to turf.Enter().
/mob/living/carbon/human/npc/Cross(atom/movable/mover)
	if(isnpc(mover) && density && mover.density && body_position == STANDING_UP \
		&& mover.generic_canpass && !mover.throwing && !(mover.movement_type & PHASING) \
		&& !(mover.pass_flags & pass_flags_self) && !buckled && !length(buckled_mobs) \
		&& !_listen_lookup?[COMSIG_MOVABLE_CROSS] && !mover._listen_lookup?[COMSIG_MOVABLE_CROSS_OVER] \
		&& !_listen_lookup?[COMSIG_ATOM_TRIED_PASS] && !_listen_lookup?[COMSIG_LIVING_CAN_ALLOW_THROUGH])
		return FALSE
	return ..()

#define NPC_WAKE_RANGE 12
#define NPC_WAKE_LEVELS_ABOVE 2

/mob/living/carbon/human/npc
	var/dormant = FALSE
	var/skipped_life_ticks = 0
	COOLDOWN_DECLARE(dormancy_check_cooldown)

/// Temperature math breaks on steps longer than one tick, which dormant NPCs pass into Life
/datum/species/handle_body_temperature(mob/living/carbon/human/humi, seconds_per_tick)
	return ..(humi, min(seconds_per_tick, SSMOBS_DT))

/mob/living/carbon/human/npc/proc/life_can_wait()
	return !client && !danger_source && !on_fire && npc_is_dormant()

/// Nobody can see a wandering NPC this far from every player, so it skips the steps and lets the stuck teleport carry it instead
/mob/living/carbon/human/npc/proc/npc_is_dormant()
	if(!COOLDOWN_FINISHED(src, dormancy_check_cooldown))
		return dormant
	COOLDOWN_START(src, dormancy_check_cooldown, 2 SECONDS)
	var/now_dormant = !player_nearby()
	if(now_dormant && !dormant)
		stop_npc_movement()
	dormant = now_dormant
	return dormant

/mob/living/carbon/human/npc/proc/player_nearby()
	return SSspatial_grid.has_clients_in_cells(get_turf(src), NPC_WAKE_RANGE, NPC_WAKE_LEVELS_ABOVE)

#undef NPC_WAKE_RANGE
#undef NPC_WAKE_LEVELS_ABOVE

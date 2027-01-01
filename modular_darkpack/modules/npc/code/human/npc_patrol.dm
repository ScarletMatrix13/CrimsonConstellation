/mob/living/carbon/human/npc
	/// The next step is at the tail. Only consume it after the mob actually arrives.
	var/list/patrol_steps
	var/turf/patrol_anchor
	var/datum/can_pass_info/patrol_access
	var/datum/npc_route_search/patrol_search
	var/patrol_failures = 0
	var/turf/patrol_blocker
	var/returning_to_post = FALSE
	var/swimming_to_shore = FALSE

/// A patrol can be interrupted from a movement signal. Never cancel a replacement
/// combat loop, a discipline or a vehicle when releasing the old route.
/mob/living/carbon/human/npc/proc/reset_patrol()
	walktarget = null
	if(inspection_site && pursuit)
		forget_pursuit()
	inspection_site = null
	heard_door = null
	patrol_steps = null
	patrol_anchor = null
	patrol_search = null
	patrol_access = null
	patrol_blocker = null
	patrol_failures = 0
	returning_to_post = FALSE
	swimming_to_shore = FALSE
	tupik_steps = 0
	COOLDOWN_RESET(src, choose_path_cooldown)
	var/datum/move_loop/has_target/dist_bound/move_to/npc/patrol = move_packet?.existing_loops[SSmovement]
	if(istype(patrol))
		qdel(patrol)

/mob/living/carbon/human/npc/proc/remember_stop(turf/stop)
	LAZYADD(recent_stops, stop)
	if(length(recent_stops) > 4)
		recent_stops.Cut(1, 2)

/mob/living/carbon/human/npc/proc/finish_patrol()
	if(inspection_site)
		var/turf/site = inspection_site
		if(pursuit && advance_investigation())
			return
		if(heard_door)
			check_heard_door()
		reset_patrol()
		COOLDOWN_START(src, choose_path_cooldown, 2 SECONDS)
		face_atom(site)
		return
	var/alternate_post = FALSE
	if(returning_to_post && npc_safe_post(loc))
		duty_post = loc
		alternate_post = duty_post != home_post
	else if(!home_post)
		remember_stop(loc)
	reset_patrol()
	if(alternate_post)
		COOLDOWN_START(src, choose_path_cooldown, 30 SECONDS)

/// At most one slice of search per decision. Life never runs a second search.
/mob/living/carbon/human/npc/proc/select_patrol_target()
	var/in_water = npc_open_water(loc)
	if((inspection_site && (in_water || inspection_site.z != z)) || (patrol_search && (patrol_search.origin != loc || patrol_search.leaving_water != in_water)))
		reset_patrol()
	if(!COOLDOWN_FINISHED(src, choose_path_cooldown))
		return
	if(!inspection_site && home_post && !in_water && loc == home_post && npc_safe_post(home_post))
		duty_post = home_post
		patrol_search = null
		COOLDOWN_START(src, choose_path_cooldown, 2 SECONDS)
		return

	if(!inspection_site && home_post && !in_water && !patrol_search)
		// An outdoor post has no alternate rooms to search.
		if(!home_building && !npc_safe_post(home_post))
			COOLDOWN_START(src, choose_path_cooldown, 15 SECONDS)
			return
		if(home_building && !home_building.intact_room(home_post) && !home_building.has_shelter())
			duty_post = null
			COOLDOWN_START(src, choose_path_cooldown, 30 SECONDS)
			return

	if(inspection_site || home_post || in_water || !npc_public_route(loc))
		if(!patrol_search)
			patrol_search = new(src, patrol_blocker)
			patrol_blocker = null
		var/datum/npc_route_search/search = patrol_search
		var/list/steps = search.advance(src)
		if(patrol_search != search || !search.finished)
			return
		patrol_search = null
		if(!length(steps))
			if(inspection_site)
				if(search.reached)
					finish_patrol()
				else
					reset_patrol()
					COOLDOWN_START(src, choose_path_cooldown, 2 SECONDS)
				return
			// A locked entrance or a destroyed wing is not a reason to roam.
			if(search.alternative == loc)
				duty_post = loc
			COOLDOWN_START(src, choose_path_cooldown, in_water ? 2 SECONDS : 15 SECONDS)
			return
		patrol_access = search.access_info
		patrol_steps = steps
		swimming_to_shore = search.leaving_water
		returning_to_post = home_post && !swimming_to_shore && !inspection_site
	else
		patrol_steps = plan_street_walk()
		patrol_blocker = null
		if(!length(patrol_steps))
			patrol_access = null
			COOLDOWN_START(src, choose_path_cooldown, 2 SECONDS)
			return
	begin_patrol()

/mob/living/carbon/human/npc/proc/begin_patrol()
	patrol_anchor = loc
	walktarget = patrol_steps[1]
	face_atom(patrol_steps[length(patrol_steps)])

/mob/living/carbon/human/npc/proc/patrol_blocked(turf/blocked)
	patrol_failures++
	if(patrol_failures < 2)
		return
	patrol_failures = 0
	if(!npc_open_water(loc) && bypass_patrol_obstacle(blocked))
		return
	if(!home_post)
		remember_stop(walktarget)
	reset_patrol()
	patrol_blocker = blocked
	COOLDOWN_START(src, choose_path_cooldown, rand(4, 10))

/// Both the normal move loop and a sleeping walker come through this gate.
/// A different Z requires a planned stair edge, never a distance comparison.
/mob/living/carbon/human/npc/proc/advance_patrol(update_dir = TRUE)
	if(!walktarget || danger_source || fleeing_from || grab_response || street_talk)
		return FALSE
	if(loc == walktarget)
		finish_patrol()
		return FALSE
	if(loc != patrol_anchor || !length(patrol_steps) || swimming_to_shore != npc_open_water(loc))
		reset_patrol()
		return FALSE
	if(returning_to_post ? !npc_safe_post(walktarget) : !npc_safe_ground(walktarget))
		reset_patrol()
		return FALSE

	var/turf/next = patrol_steps[length(patrol_steps)]
	var/turf/step_to_take = next
	var/turf/from = loc
	if(from.z != next.z)
		step_to_take = npc_stair_step(from, next)
		if(!step_to_take)
			reset_patrol()
			return FALSE
	else
		if(abs(from.x - next.x) + abs(from.y - next.y) != 1)
			reset_patrol()
			return FALSE
		if(!npc_walkable_link(from, next, patrol_access, swimming_to_shore))
			patrol_blocked(next)
			return FALSE
		var/obj/structure/vampdoor/door = locate() in next
		if(door?.density && door.closed && !door.door_broken && Adjacent(door))
			if(door.locked || is_npc_security())
				if(!open_for_passage(door, door.locked && can_unlock_on_route(door)))
					patrol_blocked(next)
					return FALSE
			else
				door.attack_hand(src)

	// Doors and Z checks can emit signals. Combat and involuntary movement win.
	if(QDELETED(src) || !walktarget || loc != from || danger_source || fleeing_from || grab_response || street_talk || !can_npc_move())
		return FALSE
	var/direction = get_dir(from, step_to_take)
	Move(step_to_take, direction, FALSE, update_dir)
	if(QDELETED(src) || !walktarget)
		return FALSE
	if(loc == from)
		patrol_blocked(next)
		return FALSE
	if(loc != next)
		reset_patrol()
		return FALSE

	patrol_anchor = loc
	patrol_failures = 0
	--patrol_steps.len
	if(!inspection_site && !home_post && !swimming_to_shore && npc_public_route(from))
		last_patrol_dir = direction
		if(repeated_patrol_turn(from))
			// A-B-A-B-A despite successful moves. Leave the opposite edge
			// out of one decision. A genuine dead end can then reopen it.
			remember_stop(walktarget)
			reset_patrol()
			patrol_blocker = from
			COOLDOWN_START(src, choose_path_cooldown, 1 SECONDS)
			return TRUE
	if(loc == walktarget)
		finish_patrol()
	return TRUE

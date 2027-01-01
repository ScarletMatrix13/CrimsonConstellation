/// A pursuit has two mutually exclusive phases. During contact a movement
/// signal records *visible* crossings. During a search only snapshots remain.
/// The weak suspect is used to recognise the same person on a fresh sighting.
/datum/npc_pursuit
	var/datum/weakref/suspect
	var/datum/weakref/entrance
	var/turf/threshold
	var/direction
	var/observed_crossing = FALSE
	var/door_charge = FALSE
	var/turf/waypoint
	var/expires
	var/checks_left = 2
	var/tried_alternative = FALSE
	var/breaching = FALSE

/mob/living/carbon/human/npc
	var/datum/npc_pursuit/pursuit

/mob/living/carbon/human/npc/proc/see_suspect(mob/living/target)
	if(!can_see_door_suspect(target))
		return FALSE
	var/distance = get_dist(src, target)
	return distance <= DEFAULT_SIGHT_DISTANCE && (target in view(distance, src))

/// get_cardinal_dir randomly chooses an axis. Use the longer one here so
/// that two guards who saw the same move agree on which side to approach.
/proc/npc_heading(atom/start, atom/end)
	return get_dir(start, end) & (abs(start.x - end.x) > abs(start.y - end.y) ? EAST|WEST : NORTH|SOUTH)

/// Glass doors can be transparent and still stop bullets. Test only a short,
/// visible line during combat. A sound never supplies a line to the shooter.
/mob/living/carbon/human/npc/proc/shot_barrier(mob/living/target)
	for(var/turf/tile as anything in get_line(src, target))
		if(tile == loc)
			continue
		if(tile.density)
			return tile
		for(var/obj/structure/object in tile)
			if(!object.density)
				continue
			if(istype(object, /obj/structure/vampdoor))
				return object
			var/obj/structure/window/pane = object
			if(istype(pane) && (pane.fulltile || pane.dir == get_dir(tile, src) || pane.dir == get_dir(tile, target)))
				return pane

/mob/living/carbon/human/npc/proc/forget_pursuit()
	if(pursuit && !pursuit.expires)
		var/mob/living/target = pursuit.suspect.resolve()
		if(target)
			UnregisterSignal(target, COMSIG_MOVABLE_MOVED)
	pursuit = null
	last_door_sighting = null

/mob/living/carbon/human/npc/proc/record_sighting(mob/living/target)
	if(!pursuit)
		pursuit = new
		pursuit.suspect = WEAKREF(target)
		RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(witness_crossing))
	var/turf/site = target.loc
	if(pursuit.threshold && (site.z != pursuit.threshold.z || get_dist(site, pursuit.threshold) > 3))
		pursuit.threshold = null
		pursuit.entrance = null
		pursuit.observed_crossing = FALSE
	if(!pursuit.entrance && last_door_sighting && last_door_sighting != site)
		pursuit.direction = npc_heading(last_door_sighting, site)
	last_door_sighting = site

/// A runner can cross the entire threshold between two scheduled decisions.
/// Ignore all other steps without a view() scan. Never sample a hidden exit.
/mob/living/carbon/human/npc/proc/witness_crossing(mob/living/target, atom/old_loc)
	SIGNAL_HANDLER
	if(!pursuit || target != danger_source || !isturf(old_loc) || !isturf(target.loc) || old_loc.z != z || target.z != z || get_dist(old_loc, target) != 1)
		return
	var/obj/structure/vampdoor/door = locate() in target.loc
	if(!door || door.closed || door.door_broken || client || mind || IS_UNCONSCIOUS_OR_CRIT(src) || !see_suspect(target))
		return
	pursuit.entrance = WEAKREF(door)
	pursuit.threshold = door.loc
	pursuit.direction = npc_heading(src, door)
	if(old_loc == last_door_sighting || (old_loc in view(DEFAULT_SIGHT_DISTANCE, src)))
		pursuit.direction = npc_heading(old_loc, door)
	pursuit.observed_crossing = TRUE
	last_door_sighting = door.loc

/// Existing patrol movement always receives a tile, never a hidden actor.
/mob/living/carbon/human/npc/proc/maintain_door_contact()
	var/mob/living/target = danger_source
	if(see_suspect(target))
		if(!pursuit || last_door_sighting != target.loc)
			record_sighting(target)
		var/atom/barrier = shot_barrier(target)
		if(!barrier)
			return TRUE
		if(istype(barrier, /obj/structure/vampdoor) && barrier.loc != pursuit.threshold)
			pursuit.threshold = barrier.loc
			pursuit.entrance = WEAKREF(barrier)
			pursuit.direction = npc_heading(src, barrier)
			pursuit.observed_crossing = FALSE
	var/datum/npc_pursuit/trail = pursuit
	var/turf/last_seen = last_door_sighting
	if(trail)
		trail.door_charge = !!door_suspect
	end_combat()
	if(!trail || !last_seen || last_seen.z != z || QDELETED(target) || target.stat == DEAD || !can_npc_move() || pulling || danger_source)
		return FALSE
	trail.expires = world.time + 12 SECONDS
	if(trail.threshold && trail.direction && trail.threshold != loc)
		var/turf/near_side = get_step(trail.threshold, REVERSE_DIR(trail.direction))
		var/turf/far_side = get_step(trail.threshold, trail.direction)
		if(near_side && far_side && !(get_dir(trail.threshold, src) & trail.direction))
			trail.waypoint = near_side
		else
			trail.entrance = null
	else
		trail.entrance = null
	pursuit = trail
	inspection_site = last_seen
	dormant = FALSE
	SShumannpcpool.wake(src)
	return FALSE

/// Only called during the short search. A dispatch or a noise has no suspect.
/mob/living/carbon/human/npc/proc/check_pursuit()
	var/mob/living/target = pursuit.suspect.resolve()
	if(world.time >= pursuit.expires || !target || target.stat == DEAD || inspection_site.z != z || pulling || pulledby || !can_npc_move())
		reset_patrol()
		return TRUE
	if(!see_suspect(target) || shot_barrier(target))
		return pursuit.breaching
	var/datum/npc_pursuit/trail = pursuit
	reset_patrol()
	if(trail.door_charge)
		intervene_at_door(target)
	else if(Aggro(target, provoked = TRUE))
		record_sighting(target)
		respond_to_danger(target)
	// Contact often resumes one step before crossing the threshold. If the
	// door slams shut, remember the passage we just opened for one retry.
	// This is not a second sighting of a crossing: no key or breach authority.
	if(danger_source == target && pursuit && trail.observed_crossing && trail.threshold && get_dist(src, trail.threshold) == 1)
		var/obj/structure/vampdoor/door = locate() in trail.threshold
		if(door?.npc_passage?.opener?.resolve() == src && (get_dir(door, target) & trail.direction))
			pursuit.entrance = WEAKREF(door)
			pursuit.threshold = trail.threshold
			pursuit.direction = trail.direction
	return TRUE

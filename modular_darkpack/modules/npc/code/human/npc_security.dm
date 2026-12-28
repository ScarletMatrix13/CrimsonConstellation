/// A single door action may pass through multiple attack hooks. Only merge
/// reports from the same actor. Another player may be visible on the other side.
/obj/structure/vampdoor
	var/datum/weakref/last_door_attacker
	var/last_door_alert

/obj/structure/vampdoor/proc/alert_npc_security(mob/living/culprit)
	if(!isturf(loc) || QDELETED(culprit) || (isnpc(culprit) && !culprit.client && !culprit.mind))
		return
	if(last_door_attacker?.resolve() == culprit && world.time < last_door_alert + 0.3 SECONDS)
		return
	last_door_attacker = WEAKREF(culprit)
	last_door_alert = world.time

	var/turf/site = loc
	var/list/listeners
	for(var/mob/living/carbon/human/npc/officer in range(DEFAULT_SIGHT_DISTANCE, site))
		if(officer.z != site.z || !isturf(officer.loc) || officer.client || officer.mind || IS_UNCONSCIOUS_OR_CRIT(officer))
			continue
		if(officer.danger_source || officer.fleeing_from || officer.grab_response || !officer.guards_door(site))
			continue
		// A closed door can hide the culprit while the blow is still audible.
		// Never pass a hidden attacker's identity to the investigation.
		if(culprit.z == site.z && isturf(culprit.loc) && !officer.is_blind() && !HAS_TRAIT(culprit, TRAIT_OBFUSCATED) && !HAS_TRAIT(culprit, TRAIT_DEATHCOMA))
			var/list/visible = view(DEFAULT_SIGHT_DISTANCE, officer)
			if((src in visible) && (culprit in visible) && culprit.invisibility <= officer.see_invisible)
				officer.Aggro(culprit, provoked = TRUE)
				continue
		if(HAS_TRAIT(officer, TRAIT_DEAF))
			continue
		if(!listeners)
			listeners = hearers(DEFAULT_SIGHT_DISTANCE, site)
		if(officer in listeners)
			officer.inspect_door(site)

/// Police cover their surroundings unless they are guarding a detainee.
/mob/living/carbon/human/npc/police/guards_door(turf/site)
	return !arresting_criminal && !arrested_criminal

/// Private guards only protect their own building, including an entrance
/// mapped on the outside threshold.
/mob/living/carbon/human/npc/proc/guards_door(turf/site)
	var/static/list/guard_roles = typecacheof(list(
		/mob/living/carbon/human/npc/guard,
		/mob/living/carbon/human/npc/bouncer,
		/mob/living/carbon/human/npc/endronsecurity,
		/mob/living/carbon/human/npc/endronlabsecurity,
		/mob/living/carbon/human/npc/endronexecsecurity,
	))
	if(!guard_roles[type] || !home_post)
		return FALSE
	if(!home_building)
		return home_post.z == site.z && get_dist(home_post, site) <= 1
	if(GLOB.npc_buildings[site])
		return GLOB.npc_buildings[site] == home_building
	for(var/direction in GLOB.cardinals)
		var/turf/inside = get_step(site, direction)
		if(inside && GLOB.npc_buildings[inside] == home_building)
			return TRUE
	return FALSE

/mob/living/carbon/human/npc
	/// Short, same-floor walk toward a sound. Never a combat target.
	var/turf/inspection_site
	COOLDOWN_DECLARE(door_noise_cooldown)

/mob/living/carbon/human/npc/proc/inspect_door(turf/site)
	if(inspection_site || street_talk || !can_npc_move() || npc_open_water(loc) || !COOLDOWN_FINISHED(src, door_noise_cooldown))
		return
	COOLDOWN_START(src, door_noise_cooldown, 10 SECONDS)
	reset_patrol()
	inspection_site = site
	COOLDOWN_RESET(src, dormancy_check_cooldown)
	SShumannpcpool.wake(src)

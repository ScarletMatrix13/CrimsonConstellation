/// A door can be hit through several hooks in the same action. Keep this
/// short-lived identity check at the source, never in a report about a sound.
/obj/structure/vampdoor
	var/list/recent_door_hits
	var/datum/npc_door_call/door_call
	COOLDOWN_DECLARE(door_report_cooldown)

/obj/structure/vampdoor/Destroy()
	set_npc_passage(null)
	door_call?.close("door removed")
	return ..()

/obj/structure/vampdoor/proc/alert_npc_security(mob/living/culprit, gunshot = FALSE)
	if(gunshot)
		COOLDOWN_START(src, npc_gunfire, 10 SECONDS)
	if(!isturf(loc) || QDELETED(culprit) || (isnpc(culprit) && !culprit.client && !culprit.mind) || is_player_law_enforcement(culprit))
		return
	var/datum/weakref/attacker = WEAKREF(culprit)
	if(LAZYACCESS(recent_door_hits, attacker) > world.time)
		return
	for(var/datum/weakref/previous as anything in recent_door_hits)
		if(recent_door_hits[previous] <= world.time)
			recent_door_hits -= previous
	LAZYSET(recent_door_hits, attacker, world.time + 0.3 SECONDS)

	var/turf/site = loc
	var/list/listeners
	var/obj/machinery/radio_tranceiver/police/channel
	var/police_here = FALSE
	var/allow_report = COOLDOWN_FINISHED(src, door_report_cooldown) && (CONFIG_GET(flag/npc_door_dispatch) || CONFIG_GET(flag/npc_door_diagnostics))
	var/static/next_action = 0
	var/action_id = ++next_action
	for(var/mob/living/carbon/human/npc/officer in range(DEFAULT_SIGHT_DISTANCE, site))
		if(officer.z != site.z || !isturf(officer.loc) || officer.client || officer.mind || IS_UNCONSCIOUS_OR_CRIT(officer) || officer.IsSleeping())
			continue
		if(officer.danger_source || officer.fleeing_from || officer.pulledby || officer.pulling || officer.grab_response || officer.restraining_guard_target || !officer.guards_door(site))
			continue

		var/seen = officer.saw_door_hit(src, culprit)
		if(!seen)
			if(HAS_TRAIT(officer, TRAIT_DEAF))
				continue
			if(!listeners)
				listeners = hearers(DEFAULT_SIGHT_DISTANCE, site)
			if(!(officer in listeners))
				continue

		// A local response needs no radio. Only a witness can act on a person.
		var/responded = seen ? officer.intervene_at_door(culprit) : officer.inspect_door(site, src)
		if(istype(officer, /mob/living/carbon/human/npc/police))
			police_here ||= responded
		else if(allow_report && officer.can_npc_speak() && !is_within_radio_jammer_range(officer))
			// Every new statement needs a working channel, including updates
			// to a call that was already received before the outage.
			if(!channel)
				channel = npc_police_transceiver()
				if(!channel)
					allow_report = FALSE
					continue
			if(!door_call)
				door_call = new(src)
			door_call.observe(officer, action_id, seen ? get_turf(culprit) : null)
	// Aggregate every witness before reserving anyone, regardless of range order.
	if(police_here)
		door_call?.close("local police")
	else if(channel)
		door_call?.submit(channel)

/mob/living/carbon/human/npc/proc/saw_door_hit(obj/structure/vampdoor/door, mob/living/culprit)
	if(!can_see_door_suspect(culprit))
		return FALSE
	var/list/visible = view(DEFAULT_SIGHT_DISTANCE, src)
	return (door in visible) && (culprit in visible)

/mob/living/carbon/human/npc/proc/can_see_door_suspect(mob/living/culprit)
	return !QDELETED(culprit) && isturf(loc) && isturf(culprit.loc) && culprit.z == z && !is_blind() && culprit.invisibility <= see_invisible \
		&& !HAS_TRAIT(culprit, TRAIT_OBFUSCATED) && !HAS_TRAIT(culprit, TRAIT_DEATHCOMA)

/mob/living/carbon/human/npc/proc/intervene_at_door(mob/living/culprit)
	if(!Aggro(culprit, provoked = TRUE))
		return FALSE
	door_suspect = WEAKREF(culprit)
	record_sighting(culprit)
	return TRUE

/mob/living/carbon/human/npc/police/intervene_at_door(mob/living/culprit)
	if(!..())
		return FALSE
	respond_to_danger(culprit)
	return TRUE

/// A local noise must not interrupt an arrest or another call.
/mob/living/carbon/human/npc/police/guards_door(turf/site)
	return !arresting_criminal && !arrested_criminal

/mob/living/carbon/human/npc/police/inspect_door(turf/site, obj/structure/vampdoor/source)
	if(door_call)
		// The responder is still on the way, not another police witness.
		return FALSE
	if(staying && !home_post && get_dist(src, site) > 1)
		face_atom(site)
		return FALSE
	return ..()

/// Private guards only protect their own building, including an entrance
/// mapped on the outside threshold.
/mob/living/carbon/human/npc/proc/guards_door(turf/site)
	if(!is_private_guard() || !home_post)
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

/mob/living/carbon/human/npc/proc/is_npc_security()
	return istype(src, /mob/living/carbon/human/npc/police) || is_private_guard()

/mob/living/carbon/human/npc/proc/is_private_guard()
	var/static/list/guard_roles = typecacheof(list(
		/mob/living/carbon/human/npc/guard,
		/mob/living/carbon/human/npc/bouncer,
		/mob/living/carbon/human/npc/endronsecurity,
		/mob/living/carbon/human/npc/endronlabsecurity,
		/mob/living/carbon/human/npc/endronexecsecurity,
	))
	return !!guard_roles[type]

/mob/living/carbon/human/npc/proc/get_npc_restraints()
	if(istype(l_store, /obj/item/restraints/handcuffs))
		return l_store
	if(istype(r_store, /obj/item/restraints/handcuffs))
		return r_store

/mob/living/carbon/human/npc/proc/attempt_guard_restraint(mob/living/carbon/human/target, obj/item/restraints/handcuffs/cuffs, crime_name)
	if(QDELETED(src) || restraining_guard_target != target)
		return
	if(QDELETED(target) || QDELETED(cuffs) || target.stat == DEAD)
		restraining_guard_target = null
		return
	if(!IS_UNCONSCIOUS_OR_CRIT(target) && !HAS_TRAIT(target, TRAIT_TORPOR) \
		&& !target.has_status_effect(/datum/status_effect/incapacitating/stamcrit) \
		&& target.get_stamina_loss() < target.max_stamina)
		restraining_guard_target = null
		return

	cuffs.attempt_to_cuff(target, src)
	restraining_guard_target = null
	if(QDELETED(src) || QDELETED(target) || !target.handcuffed)
		return
	end_combat()
	start_pulling(target, state = GRAB_AGGRESSIVE)
	report_guard_arrest(target, crime_name || "нападение")

/mob/living/carbon/human/npc/proc/report_guard_arrest(mob/living/carbon/human/target, crime_name)
	if(QDELETED(target) || !is_private_guard() || !can_npc_speak() || is_within_radio_jammer_range(src))
		return
	var/obj/machinery/radio_tranceiver/police/transceiver = npc_police_transceiver()
	transceiver?.report_guard_detainment(src, target, crime_name)

/mob/living/carbon/human/npc
	/// Short, same-floor walk toward a sound. Never a combat target.
	var/turf/inspection_site
	var/datum/weakref/heard_door
	COOLDOWN_DECLARE(door_noise_cooldown)

/mob/living/carbon/human/npc/proc/inspect_door(turf/site, obj/structure/vampdoor/source)
	if(inspection_site)
		return inspection_site == site
	if(street_talk || !can_npc_move() || npc_open_water(loc) || !COOLDOWN_FINISHED(src, door_noise_cooldown))
		return
	COOLDOWN_START(src, door_noise_cooldown, 10 SECONDS)
	reset_patrol()
	inspection_site = site
	if(source && !source.locked && source.closed && source.opacity)
		heard_door = WEAKREF(source)
	COOLDOWN_RESET(src, dormancy_check_cooldown)
	SShumannpcpool.wake(src)
	return TRUE

/obj/structure/vampdoor
	COOLDOWN_DECLARE(npc_gunfire)

/// A local witness can look through a safe, unprotected entrance. A noise
/// never warrants turning a key, confronting a bystander or entering a room.
/mob/living/carbon/human/npc/proc/check_heard_door()
	var/obj/structure/vampdoor/door = heard_door?.resolve()
	if(!door || door.loc != inspection_site || !door.closed || door.locked || !door.opacity || !COOLDOWN_FINISHED(door, npc_gunfire))
		return
	if(door.GetComponent(/datum/component/door_ownership) || (door.lock_id && door.lock_id != LOCKACCESS_ALL && !door.is_staff_entrance()))
		return
	if(!guards_door(inspection_site) || is_blind() || !Adjacent(door) || !(door in view(1, src)) || !npc_safe_ground(inspection_site))
		return
	open_for_passage(door)

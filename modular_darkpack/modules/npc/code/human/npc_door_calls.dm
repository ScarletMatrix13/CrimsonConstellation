/// Without dispatch, diagnostics records the choice without waking a patrol.
/datum/config_entry/flag/npc_door_dispatch
/datum/config_entry/flag/npc_door_diagnostics

#define NPC_DOOR_CALL_LIFETIME (90 SECONDS)

/// A statement contains no live target. Sight adds only a snapshot of the
/// person's position at this hit. It never authorizes the patrol to arrest.
/datum/npc_door_observation
	var/action_id
	var/observed_at
	var/turf/last_seen

/// One short-lived incident per physical door. Separate witnesses can retract
/// their latest statement without removing anyone else's evidence.
/datum/npc_door_call
	var/obj/structure/vampdoor/door
	var/turf/site
	var/created_at
	var/list/observations = list()
	var/submitted = FALSE
	var/mob/living/carbon/human/npc/police/responder
	var/version = 0
	var/list/unreachable

/datum/npc_door_call/New(obj/structure/vampdoor/source)
	. = ..()
	door = source
	site = get_turf(source)
	created_at = world.time
	addtimer(CALLBACK(src, PROC_REF(close), "expired"), NPC_DOOR_CALL_LIFETIME)

/datum/npc_door_call/proc/trace(message)
	if(CONFIG_GET(flag/npc_door_diagnostics))
		log_game("NPC_DOOR [REF(src)] site=[site.x],[site.y],[site.z] age_ds=[world.time - created_at] version=[version] [message]")

/datum/npc_door_call/proc/observe(mob/living/carbon/human/npc/witness, action_id, turf/last_seen)
	var/datum/weakref/source = WEAKREF(witness)
	var/datum/npc_door_observation/report = observations[source]
	if(!report)
		report = new
		observations[source] = report
	else if(report.action_id == action_id)
		return
	report.action_id = action_id
	report.observed_at = world.time
	report.last_seen = last_seen
	trace("action=[action_id] source=[REF(witness)] sense=[last_seen ? "sight" : "sound"]")

/datum/npc_door_call/proc/withdraw(mob/living/carbon/human/npc/witness, action_id)
	var/datum/weakref/source = WEAKREF(witness)
	var/datum/npc_door_observation/report = observations[source]
	if(!report || report.action_id != action_id)
		return
	observations -= source
	trace("withdraw action=[action_id] remaining=[length(observations)]")
	if(!length(observations))
		close("withdrawn")

/// A public address stays the same when a pedestrian steps onto it. Only the
/// responding officer's stopping place has to change.
/datum/npc_door_call/proc/public_approach(turf/tile)
	var/area/vtm/district = get_area(tile)
	if(!istype(district) || !district.outdoors || district.zone_type != ZONE_MASQUERADE)
		return FALSE
	return npc_safe_ground(tile) && !GLOB.npc_wall_turfs[tile] && !(locate(/obj/structure/vampdoor) in tile)

/datum/npc_door_call/proc/approaches()
	var/list/streets = list()
	for(var/direction in GLOB.cardinals)
		var/turf/tile = get_step(site, direction)
		if(public_approach(tile))
			streets += tile
	return streets

/// If someone stays in front of the door, inspect it from the same side of
/// the street. Never use a person as a destination or enter the building.
/datum/npc_door_call/proc/inspection_tiles()
	var/list/streets = approaches()
	var/list/free = list()
	for(var/turf/tile as anything in streets)
		if(!npc_destination_occupied(tile, responder))
			free += tile
	if(length(free))
		return free
	for(var/turf/tile as anything in streets)
		var/outward = get_dir(site, tile)
		for(var/side in list(turn(outward, 90), turn(outward, -90)))
			var/turf/alternate = get_step(tile, side)
			if(public_approach(alternate) && !npc_destination_occupied(alternate, responder))
				free |= alternate
	return free

/datum/npc_door_call/proc/submit(obj/machinery/radio_tranceiver/police/transceiver)
	if(submitted || !length(observations))
		return
	if(QDELETED(transceiver))
		close("no radio")
		return
	var/list/streets = approaches()
	if(!length(streets))
		close("no public approach")
		return
	submitted = TRUE
	trace("submitted witnesses=[length(observations)]")
	if(CONFIG_GET(flag/npc_door_dispatch))
		transceiver.report_door_disturbance(streets[1])
	dispatch(version)

/// The expiry timer owns the deadline itself. Never queue another search for it.
/datum/npc_door_call/proc/retry_dispatch(delay)
	if(world.time + delay < created_at + NPC_DOOR_CALL_LIFETIME)
		addtimer(CALLBACK(src, PROC_REF(dispatch), version), delay)

/datum/npc_door_call/proc/dispatch(expected_version)
	if(QDELETED(src) || version != expected_version || responder)
		return
	// A delayed retry can run before close() in the same tick.
	if(world.time >= created_at + NPC_DOOR_CALL_LIFETIME)
		close("expired")
		return
	if(QDELETED(door) || door.loc != site || !length(observations))
		close("invalid address")
		return
	var/list/streets = approaches()
	if(!length(streets))
		close("approach lost")
		return
	var/mob/living/carbon/human/npc/police/choice = find_patrol(get_area(streets[1]))
	if(!CONFIG_GET(flag/npc_door_dispatch))
		trace("shadow choice=[choice ? REF(choice) : "none"]")
		close("shadow")
		return
	if(!choice)
		trace("waiting for patrol")
		retry_dispatch(10 SECONDS)
		return

	choice.reset_patrol()
	responder = choice
	choice.door_call = src
	version++
	trace("assigned officer=[REF(choice)] distance=[get_dist(site, choice)]")
	COOLDOWN_RESET(choice, dormancy_check_cooldown)
	SShumannpcpool.wake(choice)

/datum/npc_door_call/proc/find_patrol(area/nearest_district)
	var/list/districts = GLOB.npc_patrols.by_floor["[site.z]"]
	var/mob/living/carbon/human/npc/police/choice = nearest_available(districts?[nearest_district])
	if(choice)
		return choice
	for(var/area/district as anything in districts)
		if(district != nearest_district)
			choice = nearest_available(districts[district], choice)
	return choice

/datum/npc_door_call/proc/nearest_available(list/patrols, mob/living/carbon/human/npc/police/best)
	var/distance = best ? get_dist(site, best) : INFINITY
	for(var/mob/living/carbon/human/npc/police/officer as anything in patrols)
		if(officer.z != site.z || get_dist(site, officer) >= distance || (WEAKREF(officer) in unreachable))
			continue
		var/reason = officer.door_call_blocker()
		if(reason)
			trace("unavailable officer=[REF(officer)] reason=[reason]")
			continue
		distance = get_dist(site, officer)
		best = officer
	return best

/// Invalidate queued work before cancelling movement. A completed old search
/// must never reset the next assignment, a chase, or a prisoner's route.
/datum/npc_door_call/proc/release(reason, retry = FALSE, reset_route = TRUE)
	var/mob/living/carbon/human/npc/police/officer = responder
	version++
	responder = null
	if(officer?.door_call == src)
		officer.door_call = null
		if(reset_route)
			officer.reset_patrol()
	trace("released reason=[reason]")
	if(retry)
		retry_dispatch(2 SECONDS)

/datum/npc_door_call/proc/close(reason)
	if(QDELETED(src))
		return
	trace("closed reason=[reason]")
	qdel(src)

/datum/npc_door_call/Destroy()
	if(responder)
		release("closed")
	if(door?.door_call == src)
		door.door_call = null
		if(submitted)
			COOLDOWN_START(door, door_report_cooldown, 10 SECONDS)
	door = null
	site = null
	observations = null
	unreachable = null
	return ..()

#undef NPC_DOOR_CALL_LIFETIME

/// Index only mobile police, once on spawn and when crossing a district or Z.
/// Check transient state at selection time, not by updating an index every Life.
GLOBAL_DATUM_INIT(npc_patrols, /datum/npc_patrol_registry, new)

/mob/living/carbon/human/npc/police
	var/datum/npc_door_call/door_call
	var/area/patrol_district
	var/patrol_floor

/datum/npc_patrol_registry
	var/list/by_floor = list()

/// The registry listens separately from the living mob's own area HUD.
/datum/npc_patrol_registry/proc/track(mob/living/carbon/human/npc/police/officer)
	if(officer.home_post || officer.staying)
		return
	officer.become_area_sensitive("npc_patrol")
	RegisterSignals(officer, list(COMSIG_ENTER_AREA, COMSIG_MOVABLE_Z_CHANGED), PROC_REF(update_district))
	update_district(officer)

/datum/npc_patrol_registry/proc/update_district(mob/living/carbon/human/npc/police/officer)
	SIGNAL_HANDLER
	if(officer.door_call && officer.door_call.site.z != officer.z)
		officer.door_call.release("floor changed", retry = TRUE)
	remove(officer)
	var/area/district = get_area(officer)
	if(!district || !officer.z || QDELETED(officer))
		return
	officer.patrol_district = district
	officer.patrol_floor = "[officer.z]"
	var/list/districts = by_floor[officer.patrol_floor]
	if(!districts)
		districts = list()
		by_floor[officer.patrol_floor] = districts
	LAZYORASSOCLIST(districts, district, officer)

/datum/npc_patrol_registry/proc/remove(mob/living/carbon/human/npc/police/officer)
	if(!officer.patrol_floor)
		return
	var/list/districts = by_floor[officer.patrol_floor]
	districts[officer.patrol_district] -= officer
	ASSOC_UNSETEMPTY(districts, officer.patrol_district)
	ASSOC_UNSETEMPTY(by_floor, officer.patrol_floor)
	officer.patrol_floor = null
	officer.patrol_district = null

/mob/living/carbon/human/npc/police/Destroy()
	GLOB.npc_patrols.remove(src)
	lose_area_sensitivity("npc_patrol")
	return ..()

/// Return the reason for diagnostics. Use the same checks when taking a call
/// and when resuming a paused search. A patrol's own assignment is allowed.
/mob/living/carbon/human/npc/police/proc/door_call_blocker(datum/npc_door_call/current)
	if(QDELETED(src) || mind || client || !isturf(loc) || IS_UNCONSCIOUS_OR_CRIT(src))
		return "not on duty"
	if(door_call != current || inspection_site)
		return "other call"
	if(arresting_criminal || arrested_criminal || restraining_guard_target)
		return "arrest or escort"
	if(home_post || staying)
		return "post"
	if(danger_source || fleeing_from || grab_response || pulling || pulledby)
		return "threat or grab"
	if(street_talk || !can_npc_move() || !npc_public_route(loc) || npc_open_water(loc))
		return "cannot leave"
	var/datum/move_loop/loop = move_packet?.existing_loops[SSmovement]
	if(loop && !istype(loop, /datum/move_loop/has_target/dist_bound/move_to/npc))
		return "other movement"
	if(length(SSturf_fire.processing) && find_visible_fire())
		return "fire"

/mob/living/carbon/human/npc/police/handle_automated_movement()
	if(door_call)
		var/reason = door_call_blocker(door_call)
		if(reason)
			door_call.release(reason, retry = TRUE)
	return ..()

/// Death, player control, grabs and combat already reset voluntary movement.
/mob/living/carbon/human/npc/police/reset_patrol()
	door_call?.release("interrupted", retry = TRUE, reset_route = FALSE)
	return ..()

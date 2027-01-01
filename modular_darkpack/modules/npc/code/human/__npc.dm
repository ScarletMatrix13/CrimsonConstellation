/// Human NPC lifecycle and event registration. See ../../readme.md for entry points.
/mob/living/carbon/human/npc
	name = "NPC"
	move_intent = MOVE_INTENT_WALK
	violation_aoe = TRUE
	var/datum/socialrole/socialrole
	var/hostile = FALSE
	var/is_criminal = FALSE
	var/list/spotted_bodies = list()
	var/mob/living/carbon/human/restraining_guard_target
	/// Only a guard who saw this particular person hit a door can report it.
	var/datum/weakref/door_suspect
	var/turf/last_door_sighting

/mob/living/carbon/human/npc/Initialize(mapload)
	. = ..()

	GLOB.npc_list += src
	if(stat != DEAD)
		GLOB.alive_npc_list += src
		SShumannpcpool.wake(src)
	RegisterSignal(src, COMSIG_MOB_MOVESPEED_UPDATED, PROC_REF(on_patrol_speed_change))
	RegisterSignals(src, list(COMSIG_MOB_LOGIN, COMSIG_MOB_MIND_TRANSFERRED_INTO, COMSIG_MOB_MIND_INITIALIZED), PROC_REF(on_player_takeover))

	AddElement(/datum/element/relay_attackers)
	RegisterSignal(src, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(handle_attacked))
	RegisterSignal(src, COMSIG_LIVING_DISARM_HIT, PROC_REF(on_npc_shove))
	RegisterSignal(src, COMSIG_LIVING_MOB_BUMPED, PROC_REF(handle_bumped))
	RegisterSignal(src, COMSIG_CARBON_HELP_ACT, PROC_REF(handle_helped))
	toggle_masquerade_sensitivity(TRUE)
	assign_npc_origin()
	return INITIALIZE_HINT_LATELOAD

/mob/living/carbon/human/npc/proc/assign_npc_origin()
	var/datum/preference/preference = GLOB.preference_entries[/datum/preference/choiced/country_of_origin]
	preference.apply_to_human(src, preference.create_informed_default_value())
	switch(dna.country_of_origin)
		if("United States")
			preference = GLOB.preference_entries[/datum/preference/choiced/state_of_origin]
		if("Canada")
			preference = GLOB.preference_entries[/datum/preference/choiced/province_of_origin]
		if("United Kingdom")
			preference = GLOB.preference_entries[/datum/preference/choiced/nation_of_origin]
		else
			return
	preference.apply_to_human(src, preference.create_informed_default_value())

/// Actual stat changes also cover revivals and direct administrative state changes.
/mob/living/carbon/human/npc/set_stat(new_stat)
	var/was_dead = (stat == DEAD)
	. = ..()
	if(was_dead == (stat == DEAD) || QDELETED(src) || !(src in GLOB.npc_list))
		return
	if(stat == DEAD)
		forget_pursuit()
		door_suspect = null
		danger_source = null
		shove_series = null
		cancel_talking()
		clear_grab_response()
		cancel_decision()
		SSnpcreactions.cancel(src)
		stop_npc_movement()
		reset_patrol()
		GLOB.alive_npc_list -= src
	else
		GLOB.alive_npc_list |= src
		SShumannpcpool.wake(src)

/mob/living/carbon/human/npc/proc/on_player_takeover()
	SIGNAL_HANDLER
	forget_pursuit()
	door_suspect = null
	danger_source = null
	shove_series = null
	cancel_talking()
	clear_grab_response()
	SSnpcreactions.cancel(src)
	stop_npc_movement()
	reset_patrol()

/mob/living/carbon/human/npc/Destroy()
	forget_pursuit()
	cancel_talking()
	clear_grab_response()
	cancel_decision()
	SSnpcreactions.cancel(src)
	UnregisterSignal(src, list(COMSIG_ATOM_WAS_ATTACKED, COMSIG_LIVING_DISARM_HIT, COMSIG_LIVING_MOB_BUMPED, COMSIG_CARBON_HELP_ACT))
	unregister_weapon_impacts()
	shove_series = null
	danger_source = null
	fleeing_from = null
	last_attacker = null
	last_damager = null
	reset_patrol()
	recent_stops = null
	home_building = null
	home_post = null
	duty_post = null
	npc_wallet = null
	bank_cash = null
	tupik_loc = null
	my_weapon_type = null
	my_weapon = null
	my_backup_weapon_type = null
	my_backup_weapon = null
	spotted_bodies = null
	restraining_guard_target = null
	drop_on_death_list = null
	GLOB.npc_list -= src
	GLOB.alive_npc_list -= src
	return ..()

/mob/living/carbon/human/npc/ghoulificate(mob/owner)
	deadchat_broadcast(" превращает [declent_ru(ACCUSATIVE)] в гуля.", owner, src)

	AddComponent(\
		/datum/component/ghost_direct_control,\
		ban_type = ROLE_GHOUL,\
		poll_candidates = TRUE,\
		role_name = "гуля, которого создаёт [owner.declent_ru(NOMINATIVE)]",\
		poll_length = 30 SECONDS,\
		poll_question = "Хотите сыграть за гуля, которого создаёт [owner.declent_ru(NOMINATIVE)]?",\
		assumed_control_message = "Теперь вы гуль, а ваш домитор - [owner.declent_ru(NOMINATIVE)]!",\
		after_assumed_control = CALLBACK(src, PROC_REF(ghoul_player_controlled), owner)\
	)

	. = ..()
	return TRUE

/mob/living/carbon/human/npc/proc/ghoul_player_controlled(mob/owner)
	message_admins("[key_name_admin(src)] has became a ghoul by [key_name_admin(owner)].")
	log_message("took control of a ghoul NPC made by [key_name(owner)]", LOG_GAME) // CORVAX EDIT ADD

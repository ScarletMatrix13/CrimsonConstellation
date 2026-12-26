#define BANDIT_TYPE_NPC /mob/living/carbon/human/npc/bandit
#define POLICE_TYPE_NPC /mob/living/carbon/human/npc/police

/mob/living/carbon/human/npc
	name = "NPC"

	// NPCs normally walk around slowly
	move_intent = MOVE_INTENT_WALK

	// NPC humans get the area of effect, player humans dont.
	violation_aoe = TRUE

	/// Until we do a full NPC refactor (see: rewriting every single bit of code)
	/// use this to determine NPC weapons and their chances to spawn with them -- assuming you want the NPC to do that
	/// Otherwise just set it under the NPC's type as
	/// my_weapon = type_path
	/// my_backup_weapon = type_path
	/// This only determines my_weapon, you set my_backup_weapon yourself
	/// The last entry in the list for a type of NPC should always have 100 as the index
	var/static/list/role_weapons_chances = list(
		BANDIT_TYPE_NPC = list(
			/obj/item/gun/ballistic/automatic/pistol/darkpack/deagle = 33,
			/obj/item/gun/ballistic/revolver/darkpack/snub = 33,
			/obj/item/melee/baseball_bat/vamp = 100,
		),
		POLICE_TYPE_NPC = list(
			/obj/item/gun/ballistic/revolver/darkpack/magnum = 66,
			/obj/item/gun/ballistic/automatic/darkpack/ar15 = 100,
		)
	)
	var/datum/socialrole/socialrole

	var/is_talking = FALSE
	// CRIMSON EDIT ADDITION START - drug dealing
	var/talk_start_timer
	var/talk_finish_timer
	COOLDOWN_DECLARE(drug_line_cooldown)
	COOLDOWN_DECLARE(drug_purchase_reset)
	// CRIMSON EDIT ADDITION END - drug dealing
	COOLDOWN_DECLARE(annoyed_cooldown)
	COOLDOWN_DECLARE(car_dodge)
	COOLDOWN_DECLARE(choose_path_cooldown)
	var/hostile = FALSE
	var/aggressive = FALSE
	/// Dialogue throttle. Blocking speech must never prevent combat memory from refreshing.
	var/last_antagonised = 0
	var/last_threat_time = 0
	var/flee_distance = 10
	var/next_flee_step = 0
	var/mob/living/danger_source
	var/mob/living/fleeing_from // CRIMSON EDIT ADDITION - drug dealing
	var/mob/living/last_attacker
	var/last_health = 100
	var/mob/living/last_damager

	var/turf/walktarget	//dlya movementa

	var/last_grab = 0

	var/tupik_steps = 0
	var/tupik_loc

	var/stopturf = 1

	var/extra_mags = 2
	var/extra_loaded_rounds = 10

	var/has_weapon = FALSE

	var/my_weapon_type = null
	var/obj/item/my_weapon = null

	var/my_backup_weapon_type = null
	var/obj/item/my_backup_weapon = null

	var/spawned_weapon = FALSE

	var/spawned_backup_weapon = FALSE

	var/staying = FALSE
	var/old_movement = FALSE

	var/list/spotted_bodies = list()

	var/is_criminal = FALSE

	var/list/drop_on_death_list = null

	// CRIMSON EDIT ADDITION START - drug dealing
	var/drug_price = 0
	var/drug_purchase_limit = 3 // so you can't just keep an NPC next to a weed farm
	var/drug_purchases = 0
	var/drug_purchase_reset_time = 10 MINUTES // how long until the purchase limit resets
	var/datum/storyteller_roll/npc_drug_sale/drug_sell_roll
	var/static/list/npc_buyable_categories = list(
		"weed",
//		"meth",  Uncomment when these are actually craftable drugs, accidentally left from first PR.
//		"cocaine", ^^^^^
	)
	// CRIMSON EDIT ADDITION END - drug dealing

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

	// Annoy the NPC when pushed around
	RegisterSignal(src, COMSIG_LIVING_MOB_BUMPED, PROC_REF(handle_bumped))
	// Be annoyed if helped
	RegisterSignal(src, COMSIG_CARBON_HELP_ACT, PROC_REF(handle_helped))
	// all npcs are masquerade violators by default so flip it to true
	toggle_masquerade_sensitivity(TRUE)

	var/datum/preference/preference = GLOB.preference_entries[/datum/preference/choiced/country_of_origin]
	preference.apply_to_human(src, preference.create_informed_default_value())
	switch(dna.country_of_origin)
		if("United States")
			preference = GLOB.preference_entries[/datum/preference/choiced/state_of_origin]
			preference.apply_to_human(src, preference.create_informed_default_value())
		if("Canada")
			preference = GLOB.preference_entries[/datum/preference/choiced/province_of_origin]
			preference.apply_to_human(src, preference.create_informed_default_value())
		if("United Kingdom")
			preference = GLOB.preference_entries[/datum/preference/choiced/nation_of_origin]
			preference.apply_to_human(src, preference.create_informed_default_value())

	return INITIALIZE_HINT_LATELOAD

/// Actual stat changes also cover revivals and direct administrative state changes.
/mob/living/carbon/human/npc/set_stat(new_stat)
	var/was_dead = (stat == DEAD)
	. = ..()
	if(was_dead == (stat == DEAD) || QDELETED(src) || !(src in GLOB.npc_list))
		return
	if(stat == DEAD)
		cancel_decision()
		SSnpcreactions.cancel(src)
		stop_npc_movement()
		GLOB.alive_npc_list -= src
	else
		GLOB.alive_npc_list |= src
		SShumannpcpool.wake(src)

/mob/living/carbon/human/npc/set_pulledby(new_pulledby)
	. = ..()
	if(decision_batch || danger_source)
		SShumannpcpool.wake(src)

/mob/living/carbon/human/npc/proc/on_patrol_speed_change()
	SIGNAL_HANDLER
	var/datum/move_loop/has_target/dist_bound/move_to/npc/patrol = move_packet?.running_loop
	if(istype(patrol) && patrol.delay != max(cached_multiplicative_slowdown, world.tick_lag))
		SShumannpcpool.wake(src)

/mob/living/carbon/human/npc/LateInitialize()
	if (role_weapons_chances.Find(type))
		for(var/weapon in role_weapons_chances[type])
			if(prob(role_weapons_chances[type][weapon]))
				my_weapon = new weapon(src)
				break

	if (!my_weapon && my_weapon_type)
		my_weapon = new my_weapon_type(src)

	if (my_weapon)
		has_weapon = TRUE
		equip_to_appropriate_slot(my_weapon)
		if(istype(my_weapon, /obj/item/gun/ballistic))
			RegisterSignal(my_weapon, COMSIG_GUN_FIRED, PROC_REF(handle_gun))
			RegisterSignal(my_weapon, COMSIG_GUN_EMPTY, PROC_REF(handle_empty_gun))
		register_sticky_item(my_weapon)

	if (my_backup_weapon_type)
		my_backup_weapon = new my_backup_weapon_type(src)
		equip_to_appropriate_slot(my_backup_weapon)
		register_sticky_item(my_backup_weapon)

/mob/living/carbon/human/npc/Destroy()
	cancel_decision()
	SSnpcreactions.cancel(src)
	UnregisterSignal(src, list(COMSIG_ATOM_WAS_ATTACKED, COMSIG_LIVING_MOB_BUMPED, COMSIG_CARBON_HELP_ACT))
	danger_source = null
	fleeing_from = null
	last_attacker = null
	last_damager = null
	walktarget = null
	tupik_loc = null
	my_weapon_type = null
	my_weapon = null
	my_backup_weapon_type = null
	my_backup_weapon = null
	spotted_bodies = null
	drop_on_death_list = null
	GLOB.npc_list -= src
	GLOB.alive_npc_list -= src
	return ..()

//====================Sticky Item Handling====================
/mob/living/carbon/human/npc/proc/register_sticky_item(obj/item/my_item)
	ADD_TRAIT(my_item, TRAIT_NODROP, NPC_ITEM_TRAIT)
	if(!drop_on_death_list?.len)
		drop_on_death_list = list()
	drop_on_death_list += my_item
	RegisterSignal(my_item, COMSIG_QDELETING, PROC_REF(forget_sticky_item)) // CORVAX EDIT ADD

/mob/living/carbon/human/npc/death(gibbed)
	. = ..()

	if (!LAZYLEN(drop_on_death_list))
		return

	for (var/obj/item/dropping_item in drop_on_death_list)
		LAZYREMOVE(drop_on_death_list, dropping_item)
		REMOVE_TRAIT(dropping_item, TRAIT_NODROP, NPC_ITEM_TRAIT)
		dropItemToGround(dropping_item, TRUE)

//============================================================

/mob/living/carbon/human/npc/proc/realistic_say(message)
	if (!message)
		return
	if (stat >= HARD_CRIT)
		return
	if (is_talking)
		return
	if(!danger_source)
		stop_npc_movement()
	is_talking = TRUE

	// CRIMSON EDIT CHANGE START - drug dealing
	talk_start_timer = addtimer(CALLBACK(src, PROC_REF(start_talking), message), 1 SECONDS, TIMER_STOPPABLE)
	// CRIMSON EDIT CHANGE END - drug dealing

/mob/living/carbon/human/npc/proc/start_talking(message)
	talk_start_timer = null
	if(!is_talking)
		return
	ADD_TRAIT(src, TRAIT_THINKING_IN_CHARACTER, CURRENTLY_TYPING_TRAIT)
	create_typing_indicator()
	var/typing_delay = round(length_char(message) * 0.5)
	// CRIMSON EDIT CHANGE START - drug dealing
	talk_finish_timer = addtimer(CALLBACK(src, PROC_REF(finish_talking), message), max(3 SECONDS, typing_delay), TIMER_STOPPABLE)
	// CRIMSON EDIT CHANGE END - drug dealing

/mob/living/carbon/human/npc/proc/finish_talking(message)
	// CRIMSON EDIT CHANGE START - drug dealing
	talk_start_timer = null
	talk_finish_timer = null
	// CRIMSON EDIT CHANGE END - drug dealing
	remove_typing_indicator()
	REMOVE_TRAIT(src, TRAIT_THINKING_IN_CHARACTER, CURRENTLY_TYPING_TRAIT)
	say(message)
	is_talking = FALSE

/mob/living/carbon/human/npc/proc/Annoy(atom/source)
	if (danger_source || !can_npc_move())
		return

	if (!COOLDOWN_FINISHED(src, annoyed_cooldown))
		return
	COOLDOWN_START(src, annoyed_cooldown, 5 SECONDS)

	if(source)
		addtimer(CALLBACK(src, PROC_REF(face_annoyance), source), rand(0.3 SECONDS, 0.7 SECONDS))

	var/phrase = "Ого."
	if (prob(50))
		phrase = pick(socialrole?.neutral_phrases)
	else
		if (gender == MALE)
			phrase = pick(socialrole?.male_phrases)
		else
			phrase = pick(socialrole?.female_phrases)
	realistic_say(phrase)

/mob/living/carbon/human/npc/proc/face_annoyance(atom/source)
	if(!danger_source && !QDELETED(source) && !client && !mind && stat < HARD_CRIT)
		face_atom(source)

/mob/living/carbon/human/npc/proc/handle_attacked(datum/source, atom/attacker, attack_flags)
	var/alert_witnesses = !(attack_flags & (ATTACKER_STAMINA_ATTACK|ATTACKER_SHOVING))
	var/self_defence = alert_witnesses && is_attacker_defending(attacker)
	Aggro(attacker, TRUE)
	// Only aggro nearby npcs if its lethal.
	if(alert_witnesses && !QDELETED(src))
		if(!self_defence && !QDELETED(attacker)) // CORVAX EDIT ADD - bystanders don't gang up on someone hitting back
			for(var/mob/living/carbon/human/npc/nearby_npcs in oviewers(DEFAULT_SIGHT_DISTANCE, src))
				nearby_npcs.Aggro(attacker)
		SEND_SIGNAL(SSdcs, COMSIG_GLOB_REPORT_CRIME, CRIME_FIREFIGHT, get_turf(src))

/mob/living/carbon/human/npc/proc/handle_bumped(mob/living/carbon/human/npc/source, mob/living/bumping)
	SIGNAL_HANDLER

	if (bumping.can_mobswap_with(source) && prob(25))
		return

	source.Annoy(bumping)

/mob/living/carbon/human/npc/proc/handle_helped(mob/living/carbon/human/npc/source, mob/living/helper)
	SIGNAL_HANDLER

	source.Annoy(helper)

/mob/living/carbon/human/npc/Move(NewLoc, direct)
	if (!can_npc_move())
		stop_npc_movement()

	// A patrol landmark is not a stopping point for fleeing or pursuing an attacker.
	if (!danger_source && walktarget && get_dist(src, walktarget) <= (old_movement ? stopturf + 1 : 2))
		stop_npc_movement()
		walktarget = null
		SShumannpcpool.wake(src)

	. = ..()

/mob/living/carbon/human/npc/grabbedby(mob/living/carbon/user, supress_message = FALSE)
	. = ..()

	last_grab = world.time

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

	//poll_ignore_key = POLL_IGNORE_GHOUL,

	. = ..()
	return TRUE

/mob/living/carbon/human/npc/proc/ghoul_player_controlled(mob/owner)
	message_admins("[key_name_admin(src)] has became a ghoul by [key_name_admin(owner)].")

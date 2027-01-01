//beastmaster commands list. some are from the parent, some are custom and from beastmaster_commands.dm
#define BEASTMASTER_COMMANDS list(\
	/datum/pet_command/idle,\
	/datum/pet_command/follow/start_active,\
	/datum/pet_command/attack/beastmaster,\
	/datum/pet_command/protect_owner,\
	/datum/pet_command/free/beastmaster,\
	/datum/pet_command/befriend_target,\
)

/mob/living/carbon/human/proc/add_beastmaster_minion(mob/living/minion_or_type, turf/spawn_location)
	if(!can_tame_beastmaster_minion(minion_or_type, TRUE))
		return FALSE

	if(istype(minion_or_type))
		minion_or_type.wipe_old_beastmasters()

	//does the mob exist? if not, spawn it. if its already spawned in, just reference them
	var/mob/living/minion
	if(ispath(minion_or_type))
		minion = new minion_or_type(spawn_location || get_turf(src))
	else if(istype(minion_or_type))
		minion = minion_or_type
	else
		return FALSE

	//all mobs that we want to control need an ai_controller. if they don't have it - they just cant be controlled.
	if(!minion.ai_controller)
		to_chat(src, span_warning("[capitalize(minion.declent_ru(NOMINATIVE))] не подчиняется командам!"))
		if(ispath(minion_or_type))
			qdel(minion)
		return FALSE

	//check if there was already a component for this
	var/datum/component/obeys_commands/old_component = minion.GetComponent(/datum/component/obeys_commands)
	if(old_component)
		qdel(old_component)

	//now we add the obeys commands component and befriend the beastmaster
	var/list/commands = BEASTMASTER_COMMANDS
	if(istype(minion, /mob/living/basic/beastmaster/giovanni_zombie))
		var/mob/living/basic/beastmaster/giovanni_zombie/undead = minion
		undead.stop_feral_hunt()
		commands += /datum/pet_command/attack_all_undead
	var/datum/component/obeys_commands/new_component = minion.AddComponent(/datum/component/obeys_commands, commands)
	minion_command_components[minion] = new_component
	minion.befriend(src)

	// befriend all existing minions and share their friends
	for(var/mob/living/other_minion in beastmaster_minions)
		minion.befriend(other_minion)
		other_minion.befriend(minion)

		// share all friends from existing minions to new minion
		var/list/other_friends = other_minion.ai_controller?.blackboard[BB_FRIENDS_LIST]
		if(other_friends)
			for(var/mob/living/shared_friend in other_friends)
				if(shared_friend == minion || shared_friend == other_minion || shared_friend == src)
					continue
				minion.befriend(shared_friend)

	//if we didnt have beastmaster minions before, then register beastmaster signals.
	var/had_minions = length(beastmaster_minions)
	beastmaster_minions += minion
	RegisterSignals(minion, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_WIPE_BEASTMASTER), PROC_REF(on_wipe_beastmaster))
	RegisterSignal(minion, COMSIG_ATOM_EXAMINE, PROC_REF(on_minion_examine))

	if(!had_minions)
		register_beastmaster_signals()
	if(istype(minion, /mob/living/basic/beastmaster/giovanni_zombie))
		update_necromancy_commands()

	to_chat(src, span_notice("Вы подчиняете [minion.declent_ru(ACCUSATIVE)] своей воле!"))
	return TRUE

//when the minion dies we need to remove them from beastmaster_minions, and if there are no more minions, remove the signals from the master.
/mob/living/carbon/human/proc/on_wipe_beastmaster(mob/living/minion)
	SIGNAL_HANDLER

	remove_beastmaster_minion(minion)

/mob/living/carbon/human/proc/remove_beastmaster_minion(mob/living/minion)
	if(!minion)
		return

	//unfriend from all other minions and the owner
	for(var/mob/living/other_minion in beastmaster_minions)
		if(other_minion == minion)
			continue
		minion.unfriend(other_minion)
		other_minion.unfriend(minion)

	minion.unfriend(src)

	// Clear the old order before a transfer or an autonomous hunt.
	if(istype(minion, /mob/living/basic/beastmaster/giovanni_zombie) && !QDELETED(minion) && minion.ai_controller)
		var/datum/pet_command/current = minion.ai_controller.blackboard[BB_ACTIVE_PET_COMMAND]
		current?.command_ended(minion.ai_controller)
		minion.ai_controller.clear_blackboard_key(BB_ACTIVE_PET_COMMAND)
		minion.ai_controller.clear_blackboard_key(BB_CURRENT_PET_TARGET)

	//delete the obeys commands component
	var/datum/component/obeys_commands/component = minion_command_components[minion]
	if(component)
		qdel(component)

	//remove them from the owner's minion's list and unregister signals if the list is now empty
	beastmaster_minions -= minion
	minion_command_components -= minion
	UnregisterSignal(minion, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING, COMSIG_MOB_WIPE_BEASTMASTER, COMSIG_ATOM_EXAMINE))

	if(!length(beastmaster_minions))
		unregister_beastmaster_signals()
	else if(istype(minion, /mob/living/basic/beastmaster/giovanni_zombie))
		update_necromancy_commands()

/// Only a broken bond releases the whole horde. Losing one minion or transferring it does not.
/mob/living/carbon/human/proc/unbind_necromancy_horde()
	if(!length(beastmaster_minions))
		return
	var/horde_id = GUID()
	for(var/mob/living/basic/beastmaster/giovanni_zombie/servant in beastmaster_minions.Copy())
		remove_beastmaster_minion(servant)
		if(!QDELETED(servant) && servant.stat != DEAD && servant.ai_controller)
			servant.start_feral_hunt(horde_id)

/// The current horde capacity, expressed in undead-sized slots.
/mob/living/carbon/human/proc/undead_slot_capacity()
	return min(30, 2 * (1 + st_get_stat(STAT_LEADERSHIP) + necromancy_summon_slots_bought_this_round))

/// Count in half slots so mixed groups have the same limit in either summon order.
/mob/living/carbon/human/proc/free_undead_slots()
	var/remaining = undead_slot_capacity()
	for(var/mob/living/minion in beastmaster_minions)
		remaining -= istype(minion, /mob/living/basic/beastmaster/giovanni_zombie) ? 1 : 2
	return max(0, remaining)

/mob/living/carbon/human/proc/on_minion_examine(mob/living/minion, mob/user, list/examine_list)
	SIGNAL_HANDLER

	//if the one examining is not the owner
	if(user != src)
		return

	examine_list += span_notice("<a href='byond://?src=[REF(src)];rename_minion=[REF(minion)]'>Rename this [minion.name]</a>")

/mob/living/carbon/human/proc/rename_beastmaster_minion(mob/living/minion)
	if(!minion)
		return
	var/new_name = tgui_input_text(src, "What will you call [minion]?", "Rename", minion.name, MAX_NAME_LEN)
	if(!new_name)
		return
	new_name = sanitize_name(new_name, allow_numbers = TRUE)
	if(!new_name || QDELETED(minion) || !(minion in beastmaster_minions))
		return
	minion.fully_replace_character_name(minion.real_name, new_name)

/mob/living/carbon/human/proc/can_tame_beastmaster_minion(mob/living/living_minion, feedback)
	if(istype(living_minion))
		if(living_minion in beastmaster_minions)
			if(feedback)
				to_chat(src, span_warning("[capitalize(living_minion.declent_ru(NOMINATIVE))] и так слушается ваших команд."))
			return FALSE

	var/is_undead = ispath(living_minion, /mob/living/basic/beastmaster/giovanni_zombie) || istype(living_minion, /mob/living/basic/beastmaster/giovanni_zombie)
	if(free_undead_slots() < (is_undead ? 1 : 2))
		if(feedback)
			to_chat(src, span_warning("Вашего Лидерства не хватает, чтобы подчинить ещё одного слугу."))
		return FALSE

	return TRUE

/mob/proc/wipe_old_beastmasters()
	SEND_SIGNAL(src, COMSIG_MOB_WIPE_BEASTMASTER)

#undef BEASTMASTER_COMMANDS

/datum/pet_command/attack/beastmaster
	targeting_strategy_key = BB_PET_TARGETING_STRATEGY
	/// Only the summoner's explicit single-target order can temporarily override friendship.
	var/datum/weakref/ordered_friend

/datum/pet_command/attack/beastmaster/proc/forget_enemy(datum/ai_controller/controller, mob/living/enemy)
	var/list/enemies = controller.blackboard[BB_BEASTMASTER_ENEMIES_LIST]
	if(enemies)
		enemies -= enemy
	UnregisterSignal(enemy, list(COMSIG_LIVING_DEATH, COMSIG_QDELETING))
	if(ordered_friend?.resolve() == enemy)
		ordered_friend = null

/datum/pet_command/attack/beastmaster/proc/clear_orders(datum/ai_controller/controller)
	var/list/enemies = controller.blackboard[BB_BEASTMASTER_ENEMIES_LIST]
	for(var/mob/living/enemy in enemies?.Copy())
		forget_enemy(controller, enemy)
	ordered_friend = null
	controller.clear_blackboard_key(BB_PET_ATTACK_HIDING_LOCATION)

/datum/pet_command/attack/beastmaster/command_ended(datum/ai_controller/controller)
	if(istype(controller.pawn, /mob/living/basic/beastmaster/giovanni_zombie))
		clear_orders(controller)
	return ..()

/datum/pet_command/attack/beastmaster/on_target_set(mob/living/friend, atom/potential_target, direct_order = FALSE)
	var/mob/living/parent = weak_parent.resolve()
	if(!parent)
		return FALSE

	// dont attack random atoms like sand
	if(!isliving(potential_target))
		restore_owner_command(parent)	// CORVAX EDIT
		return FALSE

	var/mob/living/living_target = potential_target

	// an ai controller is necessary
	if(!parent.ai_controller)
		return FALSE

	var/is_undead = istype(parent, /mob/living/basic/beastmaster/giovanni_zombie)
	var/is_friend = (living_target in parent.ai_controller.blackboard[BB_FRIENDS_LIST])
	var/override_friend = direct_order && is_undead && (parent in friend.beastmaster_minions) && !(living_target in friend.beastmaster_minions)
	if(is_friend && !override_friend)
		to_chat(friend, span_warning("[capitalize(parent.declent_ru(NOMINATIVE))] отказывается нападать на [living_target.declent_ru(ACCUSATIVE)]!"))
		restore_owner_command(parent)	// CORVAX EDIT
		return FALSE

	// don't attack the summoner
	if(living_target == friend)
		to_chat(friend, span_warning("[capitalize(parent.declent_ru(NOMINATIVE))] отказывается нападать на вас!"))
		restore_owner_command(parent)	// CORVAX EDIT
		return FALSE

	// don't attack dead things
	if(living_target.stat == DEAD)
		restore_owner_command(parent)	// CORVAX EDIT
		return FALSE

	if(parent.ai_controller.blackboard[BB_ACTIVE_PET_COMMAND] != src)
		set_command_active(parent, friend)
	if(is_undead)
		clear_orders(parent.ai_controller)
		if(is_friend)
			ordered_friend = WEAKREF(living_target)

	// add to enemies list for persistent targeting
	var/list/enemies = parent.ai_controller.blackboard[BB_BEASTMASTER_ENEMIES_LIST]
	if(!islist(enemies))
		enemies = list()
		parent.ai_controller.blackboard[BB_BEASTMASTER_ENEMIES_LIST] = enemies

	if(!(living_target in enemies))
		enemies += living_target
		RegisterSignal(living_target, COMSIG_LIVING_DEATH, PROC_REF(on_enemy_death), override = TRUE)
		if(is_undead)
			RegisterSignal(living_target, COMSIG_QDELETING, PROC_REF(on_enemy_death), override = TRUE)

	parent.ai_controller.set_blackboard_key(BB_CURRENT_PET_TARGET, living_target)
	parent.ai_controller.set_blackboard_key(BB_ACTIVE_PET_COMMAND, src)
	parent.visible_message(span_warning("[capitalize(parent.declent_ru(NOMINATIVE))], повинуясь жесту [friend.declent_ru(GENITIVE)], бросается на [living_target.declent_ru(ACCUSATIVE)]!"))
	return TRUE

/datum/pet_command/attack/beastmaster/execute_action(datum/ai_controller/controller)
	. = ..()
	var/mob/living/target = controller.blackboard[BB_CURRENT_PET_TARGET]

	// if current target is invalid, find a new one from enemies list
	if(!target || target.stat == DEAD)
		var/list/enemies = controller.blackboard[BB_BEASTMASTER_ENEMIES_LIST]
		if(enemies && length(enemies))
			for(var/mob/living/enemy in enemies)
				if(!QDELETED(enemy) && enemy.stat != DEAD)
					target = enemy
					controller.set_blackboard_key(BB_CURRENT_PET_TARGET, target)
					break

/datum/pet_command/attack/beastmaster/proc/on_enemy_death(mob/living/dead_enemy)
	SIGNAL_HANDLER
	var/mob/living/parent = weak_parent.resolve()
	if(!parent?.ai_controller)
		return

	forget_enemy(parent.ai_controller, dead_enemy)
	var/list/enemies = parent.ai_controller.blackboard[BB_BEASTMASTER_ENEMIES_LIST]

	// if this was our current target, find next target, if there is one
	if(parent.ai_controller.blackboard[BB_CURRENT_PET_TARGET] == dead_enemy)
		var/mob/living/new_target = null

		// find the next enemy
		if(enemies && length(enemies))
			for(var/mob/living/enemy in enemies)
				if(!QDELETED(enemy) && enemy.stat != DEAD)
					new_target = enemy
					break

		if(new_target)
			// theres a new target so plan your attack
			parent.ai_controller.set_blackboard_key(BB_CURRENT_PET_TARGET, new_target)
			parent.ai_controller.cancel_current_plan()

		else
			// no more enemies, clear and return to previous behavior
			parent.ai_controller.clear_blackboard_key(BB_CURRENT_PET_TARGET)
			restore_owner_command(parent)	// CORVAX EDIT

/datum/pet_command/free/beastmaster

/datum/pet_command/free/beastmaster/execute_action(datum/ai_controller/controller)
	// clear all commands
	controller.clear_blackboard_key(BB_ACTIVE_PET_COMMAND)
	controller.clear_blackboard_key(BB_CURRENT_PET_TARGET)
	controller.clear_blackboard_key(BB_CURRENT_TARGET_HIDING_LOCATION)

	// clear enemies list and unregister signals
	var/list/enemies = controller.blackboard[BB_BEASTMASTER_ENEMIES_LIST]
	if(enemies)
		for(var/mob/living/enemy in enemies)
			UnregisterSignal(enemy, COMSIG_LIVING_DEATH)
		enemies.Cut()

	controller.cancel_current_plan()
	return

/datum/pet_command/befriend_target
	command_name = "Подружить"
	command_desc = "Прикажите питомцу подружиться с тем, на кого вы укажете щелчком."
	radial_icon = 'modular_darkpack/modules/beastmaster/icons/radial_beastmaster.dmi'
	radial_icon_state = "friend"
	speech_commands = list("подружись", "это друг", "не трогай")
	command_feedback = "виляет хвостом"

/datum/pet_command/befriend_target/set_command_active(mob/living/parent, mob/living/commander, radial_command = FALSE)
	if(!pet_able_to_respond())
		return FALSE

	if(command_feedback)
		parent.balloon_alert_to_viewers("[command_feedback]")

	if(!radial_command)
		return TRUE

	RegisterSignal(commander, COMSIG_MOB_CLICKON, PROC_REF(click_on_target))
	commander.client?.mouse_override_icon = 'icons/effects/mouse_pointers/pet_paw.dmi'
	commander.update_mouse_pointer()
	return TRUE

/datum/pet_command/befriend_target/on_target_set(mob/living/friend, atom/potential_target)
	var/mob/living/parent = weak_parent.resolve()
	if(!parent)
		return FALSE

	if(!isliving(potential_target))
		return FALSE

	var/mob/living/living_target = potential_target

	parent.befriend_minion_target(living_target)
	// Preserve the radial command's existing group behaviour.
	if(ishuman(friend))
		for(var/mob/living/other_minion in friend.beastmaster_minions)
			if(other_minion != parent && !QDELETED(other_minion))
				other_minion.befriend_minion_target(living_target)

	parent.visible_message(span_notice("[capitalize(parent.declent_ru(NOMINATIVE))], повинуясь жесту [friend.declent_ru(GENITIVE)], признаёт [living_target.declent_ru(ACCUSATIVE)] другом!"))
	return TRUE

/datum/pet_command/befriend_target/retrieve_command_text(atom/living_pet, atom/target)
	return isnull(target) ? null : "жестом велит [living_pet.declent_ru(DATIVE)] подружиться с [target.declent_ru(INSTRUMENTAL)]!"

/datum/pet_command/befriend_target/execute_action(datum/ai_controller/controller)
	controller.clear_blackboard_key(BB_ACTIVE_PET_COMMAND)

/// Being friendly also cancels a previous explicit order, even if the target is already a friend.
/mob/living/proc/befriend_minion_target(mob/living/target)
	if(!ai_controller || target == src)
		return
	var/datum/component/obeys_commands/obeys = GetComponent(/datum/component/obeys_commands)
	var/datum/pet_command/attack/beastmaster/attack = obeys?.available_commands["Attack"]
	var/stop_attack = attack && ai_controller.blackboard[BB_ACTIVE_PET_COMMAND] == attack && ai_controller.blackboard[BB_CURRENT_PET_TARGET] == target
	attack?.forget_enemy(ai_controller, target)
	befriend(target)
	if(stop_attack)
		attack.restore_owner_command(src)

/// The normal hostile subtree finds a new visible target after each kill, until another order replaces it.
/datum/pet_command/attack_all_undead
	command_name = "Attack all"
	hidden = TRUE

/datum/pet_command/attack_all_undead/execute_action(datum/ai_controller/controller)
	controller.set_behavior_tree_override(SUBPLAN_ID_PET_COMMAND, /datum/bt_node/subtree/simple_hostile_combat)

/datum/pet_command/attack_all_undead/command_ended(datum/ai_controller/controller)
	controller.clear_blackboard_key(BB_CURRENT_TARGET)
	controller.clear_blackboard_key(BB_CURRENT_TARGET_HIDING_LOCATION)
	return ..()

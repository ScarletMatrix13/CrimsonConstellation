/// One click handler per commander, independent of how many minions are in the group.
/datum/action/beastmaster_command/targeted
	abstract_type = /datum/action/beastmaster_command/targeted
	var/targeting = FALSE
	var/prompt

/datum/action/beastmaster_command/targeted/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return FALSE
	if(targeting)
		cancel_targeting()
		return TRUE
	targeting = TRUE
	RegisterSignal(owner, COMSIG_MOB_CLICKON, PROC_REF(on_click))
	if(owner.client)
		owner.client.mouse_override_icon = 'icons/effects/mouse_pointers/pet_paw.dmi'
		owner.update_mouse_pointer()
	to_chat(owner, span_notice(prompt))

/datum/action/beastmaster_command/targeted/Remove(mob/remove_from)
	cancel_targeting()
	return ..()

/datum/action/beastmaster_command/targeted/proc/cancel_targeting()
	if(!targeting || !owner)
		return
	targeting = FALSE
	UnregisterSignal(owner, COMSIG_MOB_CLICKON)
	if(owner.client?.mouse_override_icon == 'icons/effects/mouse_pointers/pet_paw.dmi')
		owner.client.mouse_override_icon = owner.client::mouse_override_icon
		owner.update_mouse_pointer()

/datum/action/beastmaster_command/targeted/proc/on_click(mob/living/carbon/human/master, atom/target, list/modifiers)
	SIGNAL_HANDLER
	cancel_targeting()
	if(master == owner && IsAvailable() && isliving(target) && IN_GIVEN_RANGE(master, target, 9) && can_see(master, target, 9))
		issue_order(master, target)
	return COMSIG_MOB_CANCEL_CLICKON

/datum/action/beastmaster_command/targeted/proc/issue_order(mob/living/carbon/human/master, mob/living/target)
	return

/datum/action/beastmaster_command/targeted/sic_em
	name = "Команда: фас"
	desc = "Приказывает всем слугам атаковать одну цель. Зомби и духи выполнят этот приказ даже против друга."
	button_icon_state = "attack"
	prompt = "Укажите цель для атаки."

/datum/action/beastmaster_command/targeted/sic_em/issue_order(mob/living/carbon/human/master, mob/living/target)
	if(target == master || target.stat == DEAD || (target in master.beastmaster_minions))
		return
	for(var/mob/living/minion in master.beastmaster_minions)
		var/datum/component/obeys_commands/obeys = master.minion_command_components[minion]
		var/datum/pet_command/attack/beastmaster/attack = obeys?.available_commands["Attack"]
		if(attack?.try_activate_command(master, radial_command = FALSE))
			attack.on_target_set(master, target, direct_order = TRUE)

/datum/action/beastmaster_command/targeted/add_friend
	name = "Добавить в друзья"
	desc = "Укажите того, кого зомби и духи должны щадить. Повторное нажатие отменяет выбор."
	button_icon = 'modular_darkpack/modules/beastmaster/icons/radial_beastmaster.dmi'
	button_icon_state = "friend"
	prompt = "Укажите друга для всей орды."

/datum/action/beastmaster_command/targeted/add_friend/issue_order(mob/living/carbon/human/master, mob/living/target)
	if(target == master || target.stat == DEAD || (target in master.beastmaster_minions))
		return
	for(var/mob/living/basic/beastmaster/giovanni_zombie/minion in master.beastmaster_minions)
		minion.befriend_minion_target(target)
	to_chat(master, span_notice("Орда признаёт [target.declent_ru(ACCUSATIVE)] другом."))

/datum/pet_command/attack/beastmaster/proc/restore_owner_command(mob/living/parent)
	if(!parent?.ai_controller)
		return

	var/mob/living/carbon/human/owner
	for(var/mob/living/carbon/human/possible_owner in parent.ai_controller.blackboard[BB_FRIENDS_LIST])
		if(parent in possible_owner.beastmaster_minions)
			owner = possible_owner
			break
	if(!owner)
		return
	var/datum/action/beastmaster_command/toggle_follow/toggle = locate() in owner.actions
	var/datum/component/obeys_commands/obeys = owner.minion_command_components[parent]
	if(toggle && obeys)
		if(toggle.is_following)
			var/datum/pet_command/follow/follow_cmd = obeys.available_commands["Follow"]
			follow_cmd?.set_command_active(parent, owner)
		else
			var/datum/pet_command/idle/stay_cmd = obeys.available_commands["Stay"]
			stay_cmd?.set_command_active(parent, owner)

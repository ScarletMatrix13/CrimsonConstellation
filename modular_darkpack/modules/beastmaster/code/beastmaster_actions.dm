/datum/action/beastmaster_command
	abstract_type = /datum/action/beastmaster_command
	button_icon = 'icons/hud/radial_pets.dmi'
	check_flags = AB_CHECK_HANDS_BLOCKED|AB_CHECK_IMMOBILE|AB_CHECK_LYING|AB_CHECK_CONSCIOUS

/// Only one hotbar order may consume the next click.
/datum/action/beastmaster_command/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!. || !ishuman(owner))
		return FALSE
	for(var/datum/action/beastmaster_command/targeted/pending in owner.actions)
		if(pending != src)
			pending.cancel_targeting()

//action buttons
/datum/action/beastmaster_command/toggle_follow
	name = "Команда: стоять"
	desc = "Переключает всех слуг между следованием за вами и ожиданием на месте."
	button_icon_state = "halt"
	var/is_following = TRUE  // Track current state

/datum/action/beastmaster_command/toggle_follow/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return

	if(!ishuman(owner))
		return

	var/mob/living/carbon/human/H = owner

	// Toggle the state
	is_following = !is_following

	// Update button appearance
	if(is_following)
		name = "Команда: стоять"
		button_icon_state = "halt"
	else
		name = "Команда: за мной"
		button_icon_state = "follow"

	build_all_button_icons(UPDATE_BUTTON_NAME | UPDATE_BUTTON_ICON)

	// Apply command to all minions
	for(var/mob/living/minion in H.beastmaster_minions)
		if(QDELETED(minion))
			continue

		var/datum/component/obeys_commands/obeys = H.minion_command_components[minion]
		if(!obeys)
			continue

		if(is_following)
			// Teleport if on different z-level
			if(minion.z != owner.z && get_dist(minion, owner) < 12)
				minion.forceMove(owner.loc)

			var/datum/pet_command/follow/follow_cmd = obeys.available_commands["Follow"]
			if(follow_cmd)
				follow_cmd.try_activate_command(H, radial_command = FALSE)
		else
			var/datum/pet_command/idle/stay_cmd = obeys.available_commands["Stay"]
			if(stay_cmd)
				stay_cmd.try_activate_command(H, radial_command = FALSE)

/datum/action/beastmaster_command/end_aggression
	name = "Команда: прекратить атаку"
	desc = "Приказывает всем слугам прекратить нападение."
	button_icon_state = "free"

/datum/action/beastmaster_command/end_aggression/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return

	if(!ishuman(owner))
		return

	var/mob/living/carbon/human/H = owner

	for(var/mob/living/minion in H.beastmaster_minions)
		if(QDELETED(minion))
			continue

		var/datum/ai_controller/controller = minion.ai_controller
		if(istype(minion, /mob/living/basic/beastmaster/giovanni_zombie))
			var/datum/component/obeys_commands/obeys = H.minion_command_components[minion]
			var/datum/pet_command/attack/beastmaster/attack = obeys?.available_commands["Attack"]
			attack?.restore_owner_command(minion)
			continue
		if(controller)
			controller.cancel_current_plan()
			controller.clear_blackboard_key(BB_CURRENT_TARGET_HIDING_LOCATION)
			controller.clear_blackboard_key(BB_CURRENT_PET_TARGET)

			var/list/enemies = controller.blackboard[BB_BEASTMASTER_ENEMIES_LIST]
			if(enemies)
				for(var/mob/living/enemy in enemies)
					UnregisterSignal(enemy, COMSIG_LIVING_DEATH)
				enemies.Cut()

/datum/action/beastmaster_command/attack_all
	name = "Атаковать всех"
	desc = "Зомби и духи сами выбирают цели поблизости. Они щадят вас, ваших слуг и друзей. Чтобы отозвать орду, прикажите прекратить атаку."
	button_icon = 'modular_darkpack/modules/powers/icons/actions.dmi'
	button_icon_state = "necromancy"

/datum/action/beastmaster_command/attack_all/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return FALSE
	var/mob/living/carbon/human/master = owner
	for(var/mob/living/basic/beastmaster/giovanni_zombie/minion in master.beastmaster_minions)
		var/datum/component/obeys_commands/obeys = master.minion_command_components[minion]
		var/datum/pet_command/order = obeys?.available_commands["Attack all"]
		order?.try_activate_command(master, radial_command = FALSE)
	to_chat(master, span_notice("Вы приказываете орде атаковать всех, кроме друзей."))

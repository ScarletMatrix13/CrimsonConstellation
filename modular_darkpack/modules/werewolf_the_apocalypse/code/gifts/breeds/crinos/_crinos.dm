/**
 * The Garou knows the trick of shedding and growing fur at an alarming rate.
 * This Gift makes the Garou especially difficult to grapple successfully; opponents find themselves
 * holding tufts of fur instead of their target. The Garou can also slide through tight spaces
 * using his shedding fur as natural lubrication. A lizard-spirit or snake-spirit teaches this Gift.
 *
 * The Garou may use his slick outer coating to avoid being grappled.
 * With a successful Dexterity + Primal-Urge roll (difficulty 7), he can free himself
 * from any successful grappling attack. The fur also reduces by two the werewolf’s difficulty
 * whenever he squeezes through tight spaces or slips restraints, such as handcuffs.
 *
 */
/datum/action/cooldown/power/gift/shed
	name = "Линька"
	desc = "Гару стремительно сбрасывает шерсть, чтобы вырваться из захвата."
	button_icon_state = "shed"
	rank = 1
	cooldown_time = 1 TURNS
	var/datum/storyteller_roll/gift/shed/roll

/datum/action/cooldown/power/gift/shed/New()
	. = ..()
	roll = new()

/datum/action/cooldown/power/gift/shed/Destroy()
	QDEL_NULL(roll)
	return ..()

/datum/action/cooldown/power/gift/shed/Activate(atom/target)
	var/mob/living/carbon/carbon_owner = astype(owner)
	if(!carbon_owner)
		return FALSE // eh

	if(!carbon_owner.pulledby && !carbon_owner.handcuffed && !carbon_owner.legcuffed)
		to_chat(carbon_owner, span_warning("Вас никто не удерживает и не связывает: применять этот Дар незачем."))
		return FALSE

	. = ..()

	var/roll_result = roll.st_roll(carbon_owner, bonus_added = PRIMAL_URGE_PLACEHOLDER)
	if(roll_result != ROLL_SUCCESS)
		return TRUE

	carbon_owner.apply_status_effect(/datum/status_effect/shed)
	return TRUE


/datum/status_effect/shed
	id = "shed"
	duration = 1 SCENES // duration higher than gift CD. we just refresh

	status_type = STATUS_EFFECT_REPLACE

	alert_type = /atom/movable/screen/alert/status_effect/gift/shed

/datum/status_effect/shed/on_apply()
	var/mob/living/carbon/carbon_owner = astype(owner)
	if(!carbon_owner)
		return FALSE // eh

	. = ..()

	if(carbon_owner.pulledby)
		to_chat(carbon_owner, span_notice("Вы сбрасываете шерсть, и [carbon_owner.pulledby] теряет хватку!"))
		carbon_owner.pulledby.stop_pulling()
	if(carbon_owner.handcuffed || carbon_owner.legcuffed)
		to_chat(carbon_owner, span_notice("Вы сбрасываете шерсть и выскальзываете."))
		carbon_owner.uncuff()

/atom/movable/screen/alert/status_effect/gift/shed
	name = /datum/action/cooldown/power/gift/shed::name
	desc = "Сброшенная шерсть снижает сложность освобождения на два."
	overlay_state = /datum/action/cooldown/power/gift/shed::button_icon_state


/datum/storyteller_roll/gift/shed
	bumper_text = "линька"
	difficulty = 7
	applicable_stats = list(STAT_DEXTERITY)

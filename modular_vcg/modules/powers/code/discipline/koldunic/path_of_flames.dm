/datum/discipline/path_of_flames
	name = "Путь пламени"
	desc = {"Власть над пламенем позволяет обрушить огненную смерть на врагов.
	● Возгорание: Манипуляция + Оккультизм
	●● Всплеск магмы: Манипуляция + Оккультизм
	●●● Стена магмы: Манипуляция + Оккультизм
	●●●● Волна жара: Манипуляция + Оккультизм
	●●●●● Вулканический взрыв: Манипуляция + Оккультизм"}
	icon = 'modular_vcg/modules/powers/icons/koldun_icon2.dmi'
	icon_state = "koldun_fire"
	clan_restricted = TRUE
	power_type = /datum/discipline_power/path_of_flames
	signature_clan = VAMPIRE_CLAN_OLD_CLAN_TZIMISCE

/datum/discipline_power/path_of_flames
	name = "Сила Пути пламени"
	desc = "Колдовская власть над пламенем."

	activate_sound = 'modular_darkpack/modules/powers/sounds/visceratika.ogg'//placeholder sound ignore



/datum/discipline_power/path_of_flames/combust
	name = "Возгорание"
	desc = "Охватите цель сверхъестественным пламенем."

	level = 1
	check_flags = DISC_CHECK_CAPABLE | DISC_CHECK_SEE
	target_type = TARGET_LIVING
	range = 3
	vitae_cost = 1

	aggravating = FALSE
	hostile = TRUE
	violates_masquerade = TRUE
	multi_activate = TRUE
	cooldown_length = 10 SECONDS

/datum/discipline_power/path_of_flames/combust/activate(mob/living/target)
	. = ..()
	if(!.)
		return
	owner.visible_message(span_warning("[owner] сосредотачивает взгляд на [target.declent_ru(PREPOSITIONAL)], призывая сверхъестественное пламя!"),span_notice("Вы сосредотачиваетесь на [target.declent_ru(PREPOSITIONAL)] и призываете сверхъестественное пламя."))
	var/successes = SSroll.storyteller_roll_datum(owner,target,	difficulty = 7,applic_stats = list(STAT_MANIPULATION, STAT_OCCULT),	numerical = TRUE)

	if(successes <= 0)
		to_chat(owner, span_warning("Вам не удаётся разжечь пламя."))
		return

	target.adjust_fire_stacks(successes*1.5)
	target.ignite_mob()
	to_chat(target, span_userdanger("Вас охватывает сверхъестественное пламя!"))

//datum/discipline_power/path_of_flames/magma_surge
//	name = "Magma surge"
//	desc = "Cause the hot magma to erupt at a location"
//	level = 2
//	check_flags = DISC_CHECK_CONSCIOUS
//	vitae_cost = 2
//	cooldown_length = 40 SECONDS
//	target_type = TARGET_TURF
//	range = 5

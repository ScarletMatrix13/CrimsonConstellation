/datum/discipline/path_of_flames
	name = "Путь пламени"
	desc = {"Даёт власть над пламенем, позволяя обрушить огненную смерть на врагов
	● Воспламенение: Манипуляция + Оккультизм
	●● Огненная храбрость: Манипуляция + Оккультизм
	●●● Всплеск магмы: Манипуляция + Оккультизм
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

	activate_sound = 'sound/effects/magic/fireball.ogg'//also placeholder but uh the sound works ima be real



/datum/discipline_power/path_of_flames/combust
	name = "Воспламенение"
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
	owner.visible_message(span_warning("[owner] сосредотачивает взгляд на [target], призывая сверхъестественное пламя!"),span_notice("Вы сосредотачиваетесь на [target] и призываете сверхъестественное пламя."))
	var/successes = SSroll.storyteller_roll_datum(owner,target,	difficulty = 7,applic_stats = list(STAT_MANIPULATION, STAT_OCCULT),	numerical = TRUE)

	if(successes <= 0)
		to_chat(owner, span_warning("Вашему пламени не удаётся разгореться."))
		return

	target.adjust_fire_stacks(successes*1.5)
	target.ignite_mob()
	to_chat(target, span_userdanger("Сверхъестественное пламя охватывает вас!"))

/datum/status_effect/firey_courage
	id = "firey_courage"
	duration = STATUS_EFFECT_PERMANENT
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = null

/datum/discipline_power/path_of_flames/firey_courage
	name = "Огненная храбрость"
	desc = "Закалите себя против страха перед огнём."

	level = 2
	check_flags = DISC_CHECK_CONSCIOUS
	vitae_cost = 0
	cooldown_length = 0
	toggled = TRUE

/datum/discipline_power/path_of_flames/firey_courage/activate()
	. = ..()
	if(!.)
		return

	owner.apply_status_effect(/datum/status_effect/firey_courage)

/datum/discipline_power/path_of_flames/firey_courage/deactivate()
	. = ..()
	owner.remove_status_effect(/datum/status_effect/firey_courage)

/datum/status_effect/firey_courage
	id = "firey_courage"
	duration = STATUS_EFFECT_PERMANENT
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = null

/datum/discipline_power/path_of_flames/magma_surge
	name = "Всплеск магмы"
	desc = "Заставьте магму извергнуться в указанном месте."
	level = 3
	check_flags = DISC_CHECK_CONSCIOUS
	vitae_cost = 1
	multi_activate = TRUE
	cooldown_length = 40 SECONDS
	violates_masquerade = TRUE
	target_type = TARGET_TURF
	range = 5

/datum/discipline_power/path_of_flames/magma_surge/activate(target)
	var/turf/target_turf1 = get_turf(target)
	if(!target_turf1)
		return FALSE

	. = ..()
	if(!.)
		return
	owner.visible_message(span_warning("[owner] сосредотачивает взгляд на [target], готовя выброс магмы"),span_notice("Вы сосредотачиваетесь на [target] и призываете выброс магмы."))
	var/successes = SSroll.storyteller_roll_datum(owner,target,	difficulty = 8,applic_stats = list(STAT_MANIPULATION, STAT_OCCULT),	numerical = TRUE)

	if(successes <= 0)
		to_chat(owner, span_warning("Вам не удаётся призвать магму."))
		return

	var/original_turf_type = target_turf1.type
	var/list/original_baseturfs1 = list()
	if(islist(target_turf1.baseturfs))
		original_baseturfs1 = target_turf1.baseturfs.Copy()
	else if(target_turf1.baseturfs)
		original_baseturfs1 += target_turf1.baseturfs

	target_turf1.Shake(pixelshiftx = 0.3, pixelshifty = 0.3, duration = 2.5 SECONDS)

	var/rumble_sound = pick('sound/ambience/earth_rumble/earth_rumble_distant1.ogg', 'sound/ambience/earth_rumble/earth_rumble_distant2.ogg', 'sound/ambience/earth_rumble/earth_rumble_distant3.ogg', 'sound/ambience/earth_rumble/earth_rumble_distant4.ogg')
	for(var/mob/viewer in viewers(7, target_turf1))
		shake_camera(viewer, 2.5 SECONDS, 1)
		viewer.playsound_local(viewer, rumble_sound, 75)

	var/obj/effect/temp_visual/lavastaff/magma_surge/warning = new(target_turf1)
	warning.alpha = 0
	animate(warning, alpha = 255, time = 2.5 SECONDS)

	target_turf1.visible_message(span_warning("Земля светится и грохочет, пока под ней поднимается магма!"))

	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(magma_surge_erupt), target_turf1.x, target_turf1.y, target_turf1.z, original_turf_type, original_baseturfs1), 2.5 SECONDS)

/obj/effect/temp_visual/lavastaff/magma_surge
	duration = 2.5 SECONDS

/proc/magma_surge_erupt(turf_x, turf_y, turf_z, original_turf_type, list/original_baseturfs1)
	var/turf/target_turf1 = locate(turf_x, turf_y, turf_z)
	if(!target_turf1 || target_turf1.type != original_turf_type)
		return

	var/turf/lava_turf1 = target_turf1.ChangeTurf(/turf/open/lava/smooth/weak, null, CHANGETURF_INHERIT_AIR)
	if(!lava_turf1)
		return

	lava_turf1.visible_message(span_userdanger("Магма прорывается сквозь пол!"))
	playsound(lava_turf1, 'sound/effects/magic/fireball.ogg', 200, TRUE)

	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(magma_surge_restore), turf_x, turf_y, turf_z, original_turf_type, original_baseturfs1), 2.5 MINUTES)

/proc/magma_surge_restore(turf_x, turf_y, turf_z, original_turf_type, list/original_baseturfs1)
	var/turf/current_turf = locate(turf_x, turf_y, turf_z)
	if(!current_turf || current_turf.type != /turf/open/lava/smooth/weak)
		return

	current_turf.ChangeTurf(original_turf_type, original_baseturfs1, CHANGETURF_INHERIT_AIR)

/datum/discipline_power/path_of_flames/heat_wave
	name = "Волна жара"
	desc = "Призовите волну жара, чтобы обжечь цель"

	level = 4
	check_flags = DISC_CHECK_CAPABLE | DISC_CHECK_SEE
	target_type = TARGET_LIVING
	range = 8
	vitae_cost = 2

	aggravating = FALSE
	hostile = TRUE
	violates_masquerade = FALSE//Heat bursts are invisibile they are a actual weather phenomena and are terrifying
	multi_activate = TRUE
	cooldown_length = 25 SECONDS//Quite strong instant damage

/datum/discipline_power/path_of_flames/heat_wave/activate(mob/living/target)
	. = ..()
	if(!.)
		return
	owner.visible_message(span_warning("[owner] сосредотачивает взгляд на [target], формируя выброс жара"),span_notice("Вы сосредотачиваетесь на [target] и призываете выброс жара."))
	var/successes = SSroll.storyteller_roll_datum(owner,target,	difficulty = 8,applic_stats = list(STAT_MANIPULATION, STAT_OCCULT),	numerical = TRUE)

	if(successes <= 0)
		to_chat(owner, span_warning("Вам не удаётся призвать жар."))
		return
	playsound(target, 'sound/effects/magic/fireball.ogg', 200, TRUE)
	target.take_overall_damage(BURN,70)
	to_chat(target, span_userdanger("Вас поражает внезапный выброс жара, сильно обжигая!"))



/datum/discipline_power/path_of_flames/volcanic_blast
	name = "Вулканический взрыв"
	desc = "После грохочущей подготовки извергает магму на область 3×3 и обжигает всех поблизости. Обязательно отойдите с пути."
	level = 5
	check_flags = DISC_CHECK_CONSCIOUS
	vitae_cost = 4//You are hitting a full ass volcano this is gonna cost abit more than normal
	multi_activate = TRUE
	cooldown_length = 240 SECONDS
	target_type = TARGET_TURF
	range = 15

/datum/discipline_power/path_of_flames/volcanic_blast/activate(target)
	var/turf/target_turf = get_turf(target)
	if(!target_turf)
		return FALSE

	. = ..()
	if(!.)
		return
	owner.visible_message(span_warning("[owner] сосредотачивается на [target], готовя вулканический взрыв"),span_notice("Вы сосредотачиваетесь на [target] и призываете вулканический взрыв."))
	var/successes = SSroll.storyteller_roll_datum(owner,target,	difficulty = 8,applic_stats = list(STAT_MANIPULATION, STAT_OCCULT),	numerical = TRUE)

	if(successes <= 0)
		to_chat(owner, span_warning("Вам не удаётся призвать вулканическую силу."))//originally would spawn it on your feet but uh thats insane
		return

	// Warn and shake all nine tiles during the five-second windup.
	for(var/turf/area_turf as anything in RANGE_TURFS(1, target_turf))
		area_turf.Shake(pixelshiftx = 0.3, pixelshifty = 0.3, duration = 2.5 SECONDS)

		var/obj/effect/temp_visual/lavastaff/volcanic_blast/warning = new(area_turf)
		warning.alpha = 0
		animate(warning, alpha = 255, time = 2.5 SECONDS)

	target_turf.visible_message(
		span_warning("Земля светится и грохочет, пока под ней поднимается магма!")
	)

	for(var/mob/viewer in viewers(13, target_turf))
		shake_camera(viewer, 2.5 SECONDS, 1)
		viewer.playsound_local(
			viewer,
			pick(
				'sound/ambience/earth_rumble/earth_rumble_distant1.ogg',
				'sound/ambience/earth_rumble/earth_rumble_distant2.ogg',
				'sound/ambience/earth_rumble/earth_rumble_distant3.ogg',
				'sound/ambience/earth_rumble/earth_rumble_distant4.ogg',
			),
			75,
		)

	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(volcanic_blast_erupt_area), target_turf.x, target_turf.y, target_turf.z), 2.5 SECONDS)//This has taken so god damn long to fix please god whoever looks at this if it breaks im sorry I dont know why it hates certain tiles sometimes

/obj/effect/temp_visual/lavastaff/volcanic_blast
	duration = 5 SECONDS

/proc/volcanic_blast_erupt_area(center_x, center_y, center_z)
	var/turf/center_turf = locate(center_x, center_y, center_z)
	if(!center_turf)
		return

	for(var/turf/area_turf as anything in RANGE_TURFS(1, center_turf))
		var/turf_x = area_turf.x
		var/turf_y = area_turf.y
		var/turf_z = area_turf.z
		var/original_turf_type = area_turf.type

		// Preserve the turf's original baseturfs for restoration.
		var/list/original_baseturfs = list()
		if(islist(area_turf.baseturfs))
			original_baseturfs = area_turf.baseturfs.Copy()
		else if(area_turf.baseturfs)
			original_baseturfs += area_turf.baseturfs

		var/turf/lava_turf = area_turf.ChangeTurf(
			/turf/open/lava/smooth/weak,
			null,
			CHANGETURF_INHERIT_AIR
		)
		if(!lava_turf)
			continue

		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(volcanic_blast_restore_tile), turf_x, turf_y, turf_z, original_turf_type, original_baseturfs), 1.5 MINUTES)

	center_turf.visible_message(
		span_userdanger("Земля извергается, и магма прорывается по всей области!")
	)
	playsound(center_turf, 'sound/effects/magic/fireball.ogg', 200, TRUE)

	// Apply damage once per mob, after converting the tiles.
	for(var/mob/living/victim in range(5, center_turf))
		victim.apply_damage(100, BURN)
		victim.adjust_fire_stacks(2)
		victim.ignite_mob()//Considering the table top version is worded as and I quote almost instant death yea its gonna hurt afterburn is just to make it a bit more flashy but shouldnt be tooo much

/proc/volcanic_blast_restore_tile(turf_x, turf_y, turf_z, original_turf_type, list/original_baseturfs)
	var/turf/current_turf = locate(turf_x, turf_y, turf_z)
	if(!current_turf || current_turf.type != /turf/open/lava/smooth/weak)
		return

	current_turf.ChangeTurf(
		original_turf_type,
		original_baseturfs,
		CHANGETURF_INHERIT_AIR
	)













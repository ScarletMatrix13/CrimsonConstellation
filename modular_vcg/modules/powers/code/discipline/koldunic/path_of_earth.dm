/datum/discipline/path_of_earth
	name = "Путь земли"
	desc = {"Власть над землёй позволяет сковывать врагов и повелевать камнем.
	● Хватка земли: Выносливость + Оккультизм
	●● Стойкость камня: Выносливость + Оккультизм
	●●● Алчущая земля: Выносливость + Оккультизм
	●●●● Объятия земли: Выносливость + Оккультизм
	●●●●● Ярость Купалы: Выносливость + Оккультизм"}
	icon = 'modular_vcg/modules/powers/icons/koldun_icon2.dmi'
	icon_state = "koldun_earth"
	clan_restricted = TRUE
	power_type = /datum/discipline_power/path_of_earth
	signature_clan = VAMPIRE_CLAN_OLD_CLAN_TZIMISCE

/datum/discipline_power/path_of_earth
	name = "Сила Пути земли"
	desc = "Колдовская власть над землёй."

	activate_sound = 'modular_darkpack/modules/powers/sounds/visceratika.ogg'//placeholder sound ignore


/datum/discipline_power/path_of_earth/grasp_of_earth
	name = "Хватка земли"
	desc = "Земля ненадолго сковывает противника."

	level = 1
	check_flags = DISC_CHECK_CAPABLE | DISC_CHECK_SEE
	target_type = TARGET_LIVING
	range = 12
	vitae_cost = 1

	aggravating = FALSE
	hostile = TRUE
	multi_activate = TRUE
	duration_length = 4 SECONDS
	cooldown_length = 10 SECONDS

/datum/discipline_power/path_of_earth/grasp_of_earth/proc/immobilize_target(mob/living/target, duration = 4 SECONDS)
	ADD_TRAIT(target, TRAIT_IMMOBILIZED, DISCIPLINE_TRAIT(type))

/datum/discipline_power/path_of_earth/grasp_of_earth/proc/release_target(mob/living/target)
	to_chat(target, span_danger("Земля отпускает вас, и вы снова можете двигаться."))
	REMOVE_TRAIT(target, TRAIT_IMMOBILIZED, DISCIPLINE_TRAIT(type))

/datum/discipline_power/path_of_earth/grasp_of_earth/activate(mob/living/target)
	. = ..()
	target.visible_message(span_danger("<b>Земля сковывает [target.declent_ru(ACCUSATIVE)], лишая возможности двигаться!</b>"), span_warning("<b>Земля сковывает вас, лишая возможности двигаться!</b>"))
	immobilize_target(target)
//		var/mob/living/carbon/human/H = target
//		H.remove_overlay(POWERS_LAYER)
//		var/mutable_appearance/serpentis_overlay = mutable_appearance('modular_darkpack/modules/powers/icons/serpentis.dmi', "serpentis", -POWERS_LAYER)
//		H.overlays_standing[POWERS_LAYER] = serpentis_overlay           //overlay stuff please ignore remove once finished
//		H.apply_overlay(POWERS_LAYER)
	immobilize_target(target)

/datum/discipline_power/path_of_earth/grasp_of_earth/deactivate(mob/living/target)
	. = ..()
	release_target(target)


/datum/discipline_power/path_of_earth/endurance_of_stone
	name = "Стойкость камня"
	desc = "Укрепите своё тело, сделав его твёрдым, словно камень."

	level = 2
	var/activating = FALSE
	var/active_armor = FALSE
	check_flags = DISC_CHECK_CONSCIOUS
	vitae_cost = 1
	toggled = TRUE
	duration_length = 20 TURNS

/datum/discipline_power/path_of_earth/endurance_of_stone/pre_activation_checks()
	. = ..()
	if(activating) // Prevent multi-activation while the do_after is ongoing
		to_chat(owner, span_warning("Ваша кожа уже становится твёрже."))
		return FALSE

	activating = TRUE
	to_chat(owner, span_warning("Ваше тело начинает твердеть."))
	if(do_after(owner, 1 TURNS, timed_action_flags = (IGNORE_USER_LOC_CHANGE | IGNORE_TARGET_LOC_CHANGE | IGNORE_HELD_ITEM)))
		return TRUE

/datum/discipline_power/path_of_earth/endurance_of_stone/activate()
	. = ..()
	activating = FALSE
	var/roll = SSroll.storyteller_roll_datum(owner, difficulty = 7, applic_stats = list(STAT_STAMINA, STAT_OCCULT))
	switch(roll)
		if(ROLL_SUCCESS)
			active_armor = TRUE
			owner.damage_resistance += 20
			to_chat(owner, span_green("Вы призываете силу земли и покрываете себя бронёй."))
		if(ROLL_FAILURE)
			to_chat(owner, span_warning("Вам не удаётся подчинить себе силу земли."))
			deactivate()
		if(ROLL_BOTCH)
			owner.apply_damage(20, BRUTE)
			to_chat(owner, span_danger("Земля противится вашей воле и ранит вас!"))
			deactivate()

/datum/discipline_power/path_of_earth/endurance_of_stone/deactivate()
	. = ..()
	if(!active_armor)
		return
	to_chat(owner, span_notice("Земляная броня осыпается с вашего тела."))
	owner.damage_resistance -= 20


/datum/discipline_power/path_of_earth/hungry_earth
	name = "Алчущая земля"
	desc = "Заставьте землю подняться и окружить выбранное место."
	level = 3
	check_flags = DISC_CHECK_CONSCIOUS
	vitae_cost = 1
	cooldown_length = 40 SECONDS
	target_type = TARGET_TURF
	range = 12
/datum/discipline_power/path_of_earth/hungry_earth/activate(target)
	. = ..()

	var/turf/target_turf = get_turf(target)
	if(!target_turf)
		return
	var/roll = SSroll.storyteller_roll_datum(owner, difficulty = 7, applic_stats = list(STAT_STAMINA, STAT_OCCULT))
	switch(roll)
		if(ROLL_SUCCESS)
			to_chat(owner, span_green("Вы велите земле окружить выбранное место."))
		if(ROLL_FAILURE)
			to_chat(owner, span_warning("Вам не удаётся заставить землю окружить цель."))
			return
		if(ROLL_BOTCH)
			owner.apply_damage(20, BRUTE)
			to_chat(owner, span_danger("Земля противится вашей воле и ранит вас!"))
			return
	// Earthquake shake
	target_turf.Shake(pixelshiftx = 0.1, pixelshifty = 0.1, duration = 1 SECONDS)

	for(var/mob/viewer in viewers(7, target_turf))
		shake_camera(viewer, 1 SECONDS, 1)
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

	to_chat(owner, span_notice("Земля вокруг [target_turf.declent_ru(GENITIVE)] начинает грохотать."))
	target_turf.visible_message(span_warning("С оглушительным грохотом земля вздымается вверх!"))
	addtimer(CALLBACK(src, PROC_REF(raise_earth_walls), target_turf.x, target_turf.y, target_turf.z), 1 SECONDS)

/datum/discipline_power/path_of_earth/hungry_earth/proc/raise_earth_walls(x, y, z)
	var/turf/target_turf = locate(x, y, z)
	if(!target_turf)
		return

	var/list/temporary_walls = list()

	for(var/turf/open/nearby_turf in range(1, target_turf))
		// Skip the target and diagonal tiles; keep only north, south, east, and west.
		if(nearby_turf == target_turf)
			continue
		if(nearby_turf.x != target_turf.x && nearby_turf.y != target_turf.y)
			continue

		var/list/old_baseturfs = islist(nearby_turf.baseturfs) \
			? nearby_turf.baseturfs.Copy() \
			: nearby_turf.baseturfs

		temporary_walls += list(list(
			nearby_turf.x,
			nearby_turf.y,
			nearby_turf.z,
			nearby_turf.type,
			old_baseturfs
		))

		var/turf/closed/wall/vampwall/rock/earth_wall = nearby_turf.ChangeTurf(/turf/closed/wall/vampwall/rock)
		if(!earth_wall)
			continue

		earth_wall.name = "\improper земляная стена"
		earth_wall.hardness = 60
		earth_wall.sheet_amount = 0
		earth_wall.girder_type = null

	if(length(temporary_walls))
		addtimer(CALLBACK(src, PROC_REF(remove_earth_walls), temporary_walls), 1 MINUTES)

/datum/discipline_power/path_of_earth/hungry_earth/proc/remove_earth_walls(list/saved_tiles)
	for(var/list/saved_tile as anything in saved_tiles)
		var/turf/current_turf = locate(saved_tile[1], saved_tile[2], saved_tile[3])
		if(!istype(current_turf, /turf/closed/wall))
			continue

		current_turf.ChangeTurf(saved_tile[4], saved_tile[5])



/datum/discipline_power/path_of_earth/earths_embrace
	name = "Объятия земли"
	desc = "Земля окружает вас и постепенно залечивает ваши раны."

	level = 4
	check_flags = DISC_CHECK_CONSCIOUS
	vitae_cost = 2
	duration_length = 45 SECONDS
	cooldown_length = 240 SECONDS
	cancelable = TRUE

	var/list/encased_tile_data = list()
	var/heal_timer
	var/encasement_active = FALSE

/datum/discipline_power/path_of_earth/earths_embrace/activate()
	. = ..()

	var/turf/center_turf = get_turf(owner)
	if(!center_turf)
		return

	encasement_active = TRUE

	// Save and replace the eight open tiles surrounding the caster.
	for(var/turf/open/nearby_turf in range(1, center_turf))
		if(nearby_turf == center_turf)
			continue

		var/list/old_baseturfs = islist(nearby_turf.baseturfs) \
			? nearby_turf.baseturfs.Copy() \
			: nearby_turf.baseturfs

		encased_tile_data += list(list(
			nearby_turf.x,
			nearby_turf.y,
			nearby_turf.z,
			nearby_turf.type,
			old_baseturfs
		))//same behavior as previous ability but this one can heal and locks you in place
		owner.visible_message(span_warning("С оглушительным грохотом земля вздымается вверх!"))

		var/turf/closed/wall/vampwall/rock/earth_wall = nearby_turf.ChangeTurf(/turf/closed/wall/vampwall/rock)
		if(!earth_wall)
			continue

		earth_wall.name = "\improper земляная стена"
		earth_wall.hardness = 60
		earth_wall.sheet_amount = 0
		earth_wall.girder_type = null

	ADD_TRAIT(owner, TRAIT_IMMOBILIZED, DISCIPLINE_TRAIT(type))
	to_chat(owner, span_notice("Земля смыкается вокруг вас, укрывая и исцеляя ваше тело."))

	heal_timer = addtimer(CALLBACK(src, PROC_REF(heal_encased_caster)), 1 SECONDS)

/datum/discipline_power/path_of_earth/earths_embrace/proc/heal_encased_caster()
	heal_timer = null

	if(!encasement_active || !owner || owner.stat == DEAD)
		return

	// Heal one point from each supported damage category.
	for(var/damage_type in list(BRUTE, BURN, AGGRAVATED, TOX, OXY, STAMINA))
		owner.heal_ordered_damage(1, list(damage_type))

	heal_timer = addtimer(CALLBACK(src, PROC_REF(heal_encased_caster)), 1 SECONDS)

/datum/discipline_power/path_of_earth/earths_embrace/deactivate()
	. = ..()

	encasement_active = FALSE
	REMOVE_TRAIT(owner, TRAIT_IMMOBILIZED, DISCIPLINE_TRAIT(type))

	if(heal_timer)
		deltimer(heal_timer)
		heal_timer = null

	// Restore the floor tiles that the power changed.
	for(var/list/saved_tile as anything in encased_tile_data)
		var/turf/current_turf = locate(saved_tile[1], saved_tile[2], saved_tile[3])
		if(!istype(current_turf, /turf/closed/wall))
			continue

		current_turf.ChangeTurf(saved_tile[4], saved_tile[5])

	encased_tile_data.Cut()

/datum/discipline_power/path_of_earth/kupalas_fury
	name = "Ярость Купалы"
	desc = "Заставьте землю содрогнуться по вашей воле."
	level = 5
	check_flags = DISC_CHECK_CONSCIOUS
	vitae_cost = 3
	cooldown_length = 120 SECONDS
	target_type = TARGET_TURF
	range = 15
/datum/discipline_power/path_of_earth/kupalas_fury/activate(target)
	. = ..()


	var/turf/target_turf = get_turf(target)
	if(!target_turf)
		return
	var/roll = SSroll.storyteller_roll_datum(owner, difficulty = 8, applic_stats = list(STAT_STAMINA, STAT_OCCULT))
	switch(roll)
		if(ROLL_SUCCESS)
			to_chat(owner, span_green("По вашей воле земля начинает содрогаться."))
		if(ROLL_FAILURE)
			to_chat(owner, span_warning("Земля противится вашей воле и сотрясает вас до костей!"))
			owner.apply_damage(20, BRUTE)
			return
	for(var/turf/shaking_turf in range(3, target_turf))
		shaking_turf.Shake(pixelshiftx = 0.1, pixelshifty = 0.1, duration = 2.5 SECONDS)

	for(var/mob/viewer in viewers(7, target_turf))
		shake_camera(viewer, 3 SECONDS, 1)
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
	addtimer(CALLBACK(src, PROC_REF(kupala_impact), target_turf.x, target_turf.y, target_turf.z), 2.5 SECONDS)
	to_chat(owner, span_notice("Земля возле [target_turf.declent_ru(GENITIVE)] дрожит: похоже, надвигается землетрясение."))

/datum/discipline_power/path_of_earth/kupalas_fury/proc/kupala_impact(x, y, z)
	var/turf/impact_center = locate(x, y, z)
	if(!impact_center)
		return

	impact_center.visible_message(span_userdanger("Земля сотрясается от мощного подземного толчка!"))

	for(var/mob/living/victim in range(3, impact_center))
		log_combat(owner || impact_center, victim, "hit with Kupala's Fury", addition = "(160 brute to legs, knockdown)") // CORVAX EDIT ADD
		victim.apply_damage(80, BRUTE,BODY_ZONE_L_LEG)
		victim.apply_damage(80, BRUTE,BODY_ZONE_R_LEG)
		victim.Knockdown(45 SECONDS)

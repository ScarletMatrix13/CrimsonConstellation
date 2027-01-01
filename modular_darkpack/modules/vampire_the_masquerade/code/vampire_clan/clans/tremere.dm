/datum/subsplat/vampire_clan/tremere
	name = "Tremere"
	ru_name = "Тремер"
	id = VAMPIRE_CLAN_TREMERE
	desc = "Загадочный клан Тремер когда-то был домом смертных магов, которые искали бессмертия, а нашли лишь не-жизнь. Став вампирами, они в совершенстве научились подчинять собственную кровь своей воле и чарами опутывают и мир смертных, и мир вампиров. Сила делает их ценными, но мало кто из вампиров доверяет этим интриганам. Тремеры - скрытные собиратели оккультных знаний и чародеи крови. Их прочно держит Пирамида - система уз, которая привязывает каждого члена клана к Внутреннему Кругу и его воле. От тремера ждут, что интересы клана он поставит выше своих, хотя кое-кому удаётся уйти в Дом Карны, податься в инферналисты ради запретной силы, обрести независимость или даже примкнуть к Шабашу. Из-за кланового изъяна узы крови действуют на них гораздо сильнее, чем на прочих Сородичей."
	icon = "tremere"
	curse = "Узы крови действуют на тремеров гораздо сильнее."
	roleplay_level = "Высокий"
	sense_the_sin_text = "требует безупречности от каждого своего поступка."
	clan_disciplines = list(
		/datum/discipline/auspex,
		/datum/discipline/dominate,
		/datum/discipline/thaumaturgy
	)
	male_clothes = /obj/item/clothing/under/vampire/tremere
	female_clothes = /obj/item/clothing/under/vampire/tremere/female

/datum/subsplat/vampire_clan/tremere/psychomania_effect(mob/living/target, mob/living/owner)
	to_chat(target, span_cult("Кровь хлещет из моего тела и складывается в гротескную фигуру"))
	new /obj/effect/client_image_holder/baali_demon/tremere(get_turf(target), list(target))

/datum/subsplat/vampire_clan/tremere/on_gain(mob/living/carbon/human/gaining_mob, datum/splat/gaining_splat, joining_round)
	. = ..()
	if(isdummy(gaining_mob))
		return

	addtimer(CALLBACK(src, PROC_REF(apply_pyramid_blood_bond), gaining_mob), 0)

/datum/subsplat/vampire_clan/tremere/proc/apply_pyramid_blood_bond(mob/living/carbon/human/H)
	if(QDELETED(H) || !istype(H))
		return

	if(HAS_TRAIT(H, TRAIT_BETRAYERS_MARK))
		return

	if(H.job == JOB_CHANTRY_REGENT || H.mind?.assigned_role == JOB_CHANTRY_REGENT)
		return

	if(H.has_status_effect(/datum/status_effect/blood_bond))
		return

	var/mob/living/carbon/human/regent_mob
	for(var/mob/living/carbon/human/possible in GLOB.player_list)
		if(possible == H)
			continue

		var/possible_job = possible.job || possible.mind?.assigned_role
		if(possible_job == JOB_CHANTRY_REGENT)
			regent_mob = possible
			break

	if(regent_mob)
		H.apply_status_effect(/datum/status_effect/blood_bond, regent_mob)
		to_chat(H, span_phobia("Вы чувствуете узы крови, связывающие вас с Регентом капеллы."))
		H.log_message("spawned as Tremere and was blood-bonded to Regent [key_name(regent_mob)]", LOG_GAME)
	else
		H.apply_status_effect(/datum/status_effect/blood_bond, "Регент Капеллы")
		to_chat(H, span_phobia("Вы чувствуете узы крови, связывающие вас с Регентом капеллы."))
		H.log_message("spawned as Tremere and was blood-bonded to the Pyramid (no Regent found)", LOG_GAME)

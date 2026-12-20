/datum/job/vampire/sabbatinquisitor_knights
	title = JOB_SABBAT_INQUISITOR_KNIGHTS
	faction = FACTION_SABBAT
	total_positions = 1
	spawn_positions = 1
	supervisors = "Инквизицией Шабаша"
	config_tag = "SABBAT_INQUISITOR_KNIGHTS"
	outfit = /datum/outfit/job/vampire/sabbatinquisitor_knights
	allowed_splats = list(SPLAT_KINDRED)
	job_flags = CITY_JOB_FLAGS
	departments_list = list(
		/datum/job_department/sabbat,
	)

	tgui_icon = FA_ICON_CROSS
	description = "Вы Рыцарь Инквизитор Шабаша. Ваша обязанность негласно следить за всем, что происходит в этой епархии. Вас направили сюда из Мехико по личному приказу Великого Инквизитора, поручившего вам тотальный надзор за соблюдением законов секты. Однако ваша главная цель скрыта глубже: вы должны выследить и истребить местных инферналистов. Ваши действия обязаны быть точными и безошибочными. Вы ни при каких обстоятельствах не должны выдать свой статус Инквизитора даже если ради прикрытия придётся делить с подозреваемыми чашу Ваульдери."
	minimum_masquerade = 0
	desensitized_base = DESENSITIZED_THRESHOLD // CRIMSON EDIT ADDITION - JOB MOOD
	display_order = JOB_DISPLAY_ORDER_SABBAT_INQUISITOR_KNIGHTS
	whitelisted = TRUE

	allowed_clans = list(VAMPIRE_CLAN_VENTRUE_ANTITRIBU)

	known_contacts = list(
		JOB_SABBAT_DUCTUS,
		JOB_SABBAT_PACK,
		JOB_SABBAT_PRIEST
	)

/datum/outfit/job/vampire/sabbatinquisitor_knights
	name = JOB_SABBAT_INQUISITOR_KNIGHTS
	jobtype = /datum/job/vampire/sabbatinquisitor_knights
	l_pocket = /obj/item/smartphone/sabbat_pack
	r_pocket = /obj/item/vamp/keys/sabbat
	uses_default_clan_clothes = TRUE
	backpack_contents = list(/obj/item/card/credit=1)

/datum/outfit/job/vampire/sabbatinquisitor_knights/pre_equip(mob/living/carbon/human/H)
	. = ..()
	if(H.mind)
		H.mind.add_antag_datum(/datum/antagonist/sabbatist)

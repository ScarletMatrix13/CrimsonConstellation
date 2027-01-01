/datum/job/vampire/employee
	title = JOB_PENTEX_EMPLOYEE
	description = "Вы рядовой сотрудник филиала \"Эндрон Интернейшнл\" в Сан-Франциско. Начальство у вас со странностями. В ночную смену слушайтесь службу безопасности и руководителей и постарайтесь не попадаться под горячую руку главе филиала и отделу внутренних расследований."
	auto_deadmin_role_flags = DEADMIN_POSITION_HEAD
	faction = FACTION_PENTEX
	total_positions = 5
	spawn_positions = 5
	supervisors = "советом директоров и главой филиала"
	req_admin_notify = 1
	minimal_player_age = 25
	exp_required_type_department = EXP_TYPE_SPIRAL
	config_tag = "PENTEX_EMPLOYEE"
	job_flags = CITY_JOB_FLAGS
	outfit = /datum/outfit/job/vampire/employee

	alt_titles = list(
		JOB_PENTEX_EMPLOYEE,
		"Endron Janitor",
		"Endron Secretary",
		"Endron Researcher",
		"Endron Labourer",
	)

	allowed_tribes = list(TRIBE_BLACK_SPIRAL_DANCERS, TRIBE_RONIN)
	minimum_masquerade = 3
	minimal_renown_rank = 3

	display_order = JOB_DISPLAY_ORDER_EMPLOYEE
	departments_list = list(
		/datum/job_department/pentex,
	)

	tgui_icon = FA_ICON_BUSINESS_TIME

	known_contacts = list(
		JOB_PENTEX_EXEC,
		JOB_PENTEX_SEC,
		JOB_PENTEX_EMPLOYEE
	)

	paycheck = PAYCHECK_CREW
	paycheck_department = ACCOUNT_SEC

	liver_traits = list(TRAIT_LAW_ENFORCEMENT_METABOLISM)

	// CORVAX EDIT START
	allowed_splats = list(SPLAT_GAROU, SPLAT_KINDRED)
	allowed_clans = list(
		VAMPIRE_CLAN_LASOMBRA,
		VAMPIRE_CLAN_SETITE,
		VAMPIRE_CLAN_TZIMISCE,
	)
	// CORVAX EDIT END

/datum/outfit/job/vampire/employee
	name = JOB_PENTEX_EMPLOYEE
	jobtype = /datum/job/vampire/employee

	ears = /obj/item/radio/headset/darkpack
	id = /obj/item/card/pentex
	uniform = /obj/item/clothing/under/vampire/pentex_longleeve
	gloves = /obj/item/clothing/gloves/vampire/work
	shoes = /obj/item/clothing/shoes/vampire
	r_pocket = /obj/item/vamp/keys/pentex
	l_pocket = /obj/item/smartphone/endron_employee
	backpack_contents = list(/obj/item/card/credit = 1)

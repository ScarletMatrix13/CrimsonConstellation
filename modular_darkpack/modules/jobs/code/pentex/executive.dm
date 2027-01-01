/datum/job/vampire/executive
	title = JOB_PENTEX_EXEC
	description = "Вы один из руководителей филиала \"Эндрон Интернейшнл\" в Сан-Франциско. Последнее слово остаётся за главой филиала (возможно, вы и сами метите на это место), а ваша задача - наращивать производство и расширять дело."
	auto_deadmin_role_flags = DEADMIN_POSITION_HEAD
	faction = FACTION_PENTEX
	total_positions = 1
	spawn_positions = 1
	supervisors = "советом директоров и главой филиала"
	req_admin_notify = 1
	minimal_player_age = 25
	exp_requirements = EXP_REQ_HEAD
	exp_required_type_department = EXP_TYPE_SPIRAL
	config_tag = "PENTEX_EXECUTIVE"
	job_flags = CITY_JOB_FLAGS
	outfit = /datum/outfit/job/vampire/executive

	alt_titles = list(
		JOB_PENTEX_EXEC,
		"Endron Regional Manager",
		"Endron Manager",
		"Endron Marketing Director",
		"Endron Public Relations Manager",
		"Endron Deputy Branch Director",
		"Endron Chief Innovation Officer",
		"Endron Chief Science Officer",
		"Endron Chief Financial Officer"
	)
	minimal_renown_rank = 3
	allowed_splats = list(SPLAT_GAROU, SPLAT_KINDRED)
	allowed_clans = list(
		VAMPIRE_CLAN_LASOMBRA,
		VAMPIRE_CLAN_VENTRUE,
		VAMPIRE_CLAN_GIOVANNI,
		VAMPIRE_CLAN_SETITE,
		VAMPIRE_CLAN_DOMINATE_MALKAVIAN,
	)
	minimum_masquerade = 4
	allowed_tribes = list(TRIBE_BLACK_SPIRAL_DANCERS, TRIBE_RONIN)

	display_order = JOB_DISPLAY_ORDER_EXECUTIVE
	departments_list = list(
		/datum/job_department/pentex,
	)

	tgui_icon = FA_ICON_VIRUSES

	paycheck = PAYCHECK_COMMAND
	paycheck_department = ACCOUNT_SEC

	liver_traits = list(TRAIT_ROYAL_METABOLISM)

	// CORVAX EDIT START
	allowed_splats = list(SPLAT_GAROU, SPLAT_KINDRED)
	allowed_clans = list(
		VAMPIRE_CLAN_LASOMBRA,
		VAMPIRE_CLAN_GIOVANNI,
		VAMPIRE_CLAN_TZIMISCE,
	)
	// CORVAX EDIT END

/datum/outfit/job/vampire/executive
	name = JOB_PENTEX_EXEC
	jobtype = /datum/job/vampire/executive

	ears = /obj/item/radio/headset/darkpack
	id = /obj/item/card/pentex/executive
	uniform =  /obj/item/clothing/under/vampire/pentex_executive_suit
	shoes = /obj/item/clothing/shoes/vampire/businessblack
	l_pocket = /obj/item/smartphone/endron_exec
	r_pocket = /obj/item/vamp/keys/pentex
	backpack_contents = list(/obj/item/phone_book=1, /obj/item/card/credit/seneschal=1)

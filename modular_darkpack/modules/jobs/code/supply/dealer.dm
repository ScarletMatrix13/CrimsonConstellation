/datum/job/vampire/dealer
	title = "Dealer"
	faction = FACTION_CITY
	total_positions = 1
	spawn_positions = 1
	supervisors = "собой и больше ни перед кем"
	config_tag = "DEALER"
	job_flags = CITY_JOB_FLAGS
	outfit = /datum/outfit/job/vampire/dealer

	display_order = JOB_DISPLAY_ORDER_DEALER
	departments_list = list(
		/datum/job_department/supply,
	)

	tgui_icon = FA_ICON_SACK_DOLLAR

	exp_requirements = EXP_REQ_MINOR
	exp_required_type_department = EXP_TYPE_WAREHOUSE
	allowed_splats = list(SPLAT_KINDRED, SPLAT_GHOUL, SPLAT_GAROU, SPLAT_NONE)
	description = "Вы снабжаете товаром, законным и не очень, тех, у кого по ночам хватает дел. Вы сами себе хозяин, но знаете, что на вас точат зуб. Пора пристегнуться..."
	minimum_masquerade = 0

/datum/outfit/job/vampire/dealer
	name = JOB_DEALER
	jobtype = /datum/job/vampire/dealer
	uniform = /obj/item/clothing/under/vampire/suit
	shoes = /obj/item/clothing/shoes/vampire/jackboots
	id = /obj/item/card/dealer
	l_pocket = /obj/item/smartphone/dealer
	r_pocket = /obj/item/vamp/keys/supply
	backpack_contents = list(/obj/item/card/credit/rich=1, /obj/item/hatchet)

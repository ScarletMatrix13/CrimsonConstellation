/datum/job/vampire/dealer
	title = "Dealer"
	faction = FACTION_CITY
	total_positions = 2
	spawn_positions = 2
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

	known_contacts = list(
		JOB_PRINCE,
		JOB_SENESCHAL,
		JOB_SHERIFF,
		JOB_BARON,
		JOB_SUPPLY_TECH,
		JOB_HARPY,
		JOB_EMISSARY,
		JOB_HOS_COORDINATOR, // Crimson Grid Addition: Helios Overnight Services
		JOB_HOS_EXECUTIVE, // Crimson Grid Addition: Helios Overnight Services
		JOB_CITY_MAILMAN, // Crimson Grid Addition - Mail Office
	)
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

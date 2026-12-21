/datum/job/vampire/deputy_mountain_master
	title = JOB_DEPUTY_MOUNTAIN_MASTER
	faction = FACTION_CITY
	total_positions = 1
	spawn_positions = 1
	supervisors = "Хозяином Горы"
	config_tag = "DEPUTY_MOUNTAIN_MASTER"
	job_flags = CITY_JOB_FLAGS
	outfit = /datum/outfit/job/vampire/deputy_mountain_master

	display_order = JOB_DISPLAY_ORDER_DEPUTY_MOUNTAIN_MASTER
	exp_required_type_department = EXP_TYPE_TRIAD
	departments_list = list(
		/datum/job_department/triad,
	)

	allowed_splats = list(SPLAT_NONE, SPLAT_GAROU) // CORVAX EDIT CHANGE - GAROU_JOBS. ORIGINAL: allowed_splats = list(SPLAT_NONE)
	allowed_tribes = list(TRIBE_STARGAZERS) // CORVAX EDIT ADD - GAROU_JOBS
	splat_slots = list(SPLAT_GAROU = 1) // CORVAX EDIT ADD - GAROU_JOBS
	description = "Вы второй человек в Триаде, тайной преступной организации. Вы помогаете Хозяину Горы и следите, чтобы дела шли гладко."
	minimum_masquerade = 3

/datum/outfit/job/vampire/deputy_mountain_master
	name = JOB_DEPUTY_MOUNTAIN_MASTER
	jobtype = /datum/job/vampire/deputy_mountain_master
	uniform = /obj/item/clothing/under/vampire/suit
	shoes = /obj/item/clothing/shoes/vampire/jackboots
	l_pocket = /obj/item/smartphone/deputy_mountain_master
	r_pocket = /obj/item/vamp/keys/triads
	backpack_contents = list(/obj/item/card/credit/rich=1, /obj/item/knife/vamp)

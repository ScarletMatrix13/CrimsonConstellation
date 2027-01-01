/datum/job/vampire/clinic_guard
	title = JOB_CLINIC_GUARD
	faction = FACTION_CITY
	total_positions = 3
	spawn_positions = 3
	supervisors = SUPERVISOR_CLINIC_DIRECTOR
	config_tag = "CLINIC_GUARD"
	outfit = /datum/outfit/job/vampire/clinic_guard
	job_flags = CITY_JOB_FLAGS
	display_order = JOB_DISPLAY_ORDER_CLINIC_GUARD
	departments_list = list(
		/datum/job_department/clinic,
	)

	alt_titles = list(
		JOB_CLINIC_GUARD,
		"Clinic Orderly",
		"Hospise Orderly",
	)

	allowed_splats = list(SPLAT_GHOUL, SPLAT_KINFOLK, SPLAT_NONE, SPLAT_GAROU, SPLAT_KINDRED)
	splat_slots = list(SPLAT_GHOUL = 2, SPLAT_KINFOLK = 2, SPLAT_GAROU = 2, SPLAT_KINDRED = 2)
	allowed_clans = list(VAMPIRE_CLAN_BANU_HAQIM, VAMPIRE_CLAN_BANU_HAQIM_VIZIER, VAMPIRE_CLAN_WARRIOR_SALUBRI, VAMPIRE_CLAN_HEALER_SALUBRI)
	description = "Вы санитар клиники. Ваша главная забота - безопасность врачей, пациентов и оборудования."
	minimum_masquerade = 0
	//	maximal_generation = 10	// CORVAX EDIT REMOVE
	maximum_immortal_age = 100

	tgui_icon = FA_ICON_HELMET_UN

/datum/outfit/job/vampire/clinic_guard
	name = JOB_CLINIC_GUARD
	jobtype = /datum/job/vampire/clinic_guard

	ears = /obj/item/radio/headset/darkpack
	uniform = /obj/item/clothing/under/vampire/guard
	shoes = /obj/item/clothing/shoes/vampire/jackboots
	belt = /obj/item/storage/belt/security/police
	id = /obj/item/card/clinic
	l_pocket = /obj/item/smartphone/clinic_officer
	r_pocket = /obj/item/vamp/keys/clinic_guard
	backpack_contents = list(/obj/item/card/credit=1, /obj/item/ammo_box/darkpack/c9mm = 1, /obj/item/ammo_box/magazine/glock9mm = 2)

/obj/item/vamp/keys/clinic_guard
	name = "clinic guard keys"
	accesslocks = list(
		LOCKACCESS_CLINIC,
		LOCKACCESS_DIRECTOR,
		LOCKACCESS_CLINMALK, // shared access between clinic and malkavians - CG edit
	)

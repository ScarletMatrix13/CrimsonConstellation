/datum/job/vampire/zadruga
	title = JOB_ZADRUGA
	faction = FACTION_OLD_TZIMISCE // CORVAX EDIT : FACTION_SABBAT>FACTION_OLD_TZIMISCE
	total_positions = 5 // Crimson Grid Addition: #PR 663 - Bolstering Oldest House with more Zadrugas
	spawn_positions = 5
	supervisors = " законами гостеприимства"
	config_tag = "ZADRUGA"
	outfit = /datum/outfit/job/vampire/zadruga
	job_flags = CITY_JOB_FLAGS
	exp_required_type_department = EXP_TYPE_MANOR
	departments_list = list(
		/datum/job_department/manor,
	)
	display_order = JOB_DISPLAY_ORDER_ZADRUGA

	allowed_splats = list(SPLAT_GHOUL)
	description = "Вы от рождения служите хозяину поместья: ваш отец служил Воеводе, а до него - его отец. Теперь их кровь течёт в вас, а с ней к вам перешёл и их долг."
	minimum_masquerade = 2

/datum/outfit/job/vampire/zadruga
	name = JOB_ZADRUGA
	jobtype = /datum/job/vampire/zadruga
	id = /obj/item/card/bogatyr
	glasses = /obj/item/clothing/glasses/vampire/yellow
	uniform = /obj/item/clothing/under/vampire/bogatyr
	suit = /obj/item/clothing/suit/vampire/jacket/punk
	shoes = /obj/item/clothing/shoes/vampire/jackboots
	l_pocket = /obj/item/smartphone/zadruga
	backpack_contents = list(/obj/item/vamp/keys/old_clan_tzimisce=1, /obj/item/card/credit = 1)

/datum/job/vampire/gargoyle
	title = JOB_CHANTRY_GARGOYLE
	faction = FACTION_TREMERE // CORVAX EDIT : FACTION_CAMARILLA>FACTION_TREMERE
	total_positions = 5
	spawn_positions = 5
	supervisors = SUPERVISOR_REGENT
	config_tag = "CHANTRY_GARGOYLE"
	outfit = /datum/outfit/job/vampire/gargoyle
	job_flags = CITY_JOB_FLAGS
	departments_list = list(
		/datum/job_department/chantry,
	)
	display_order = JOB_DISPLAY_ORDER_GARGOYLE

	tgui_icon = FA_ICON_HILL_ROCKSLIDE

	description = "Вы служите местной капелле сторожевым псом, карателем или разведчиком: вы ударная сила магов клана Тремер. Большинство ваших собратьев давно обрели свободу, но вы по-прежнему служите тремерам: из чувства долга, из-за порабощённого разума или потому, что больше некуда идти. Среди Хозяев вы существо второго сорта, и всё же вы остаётесь. Охраняйте капеллу и Хозяев, как всегда делал ваш род."
	maximal_generation = 8 // Crimson Grid Edit - Lock Adjustments - Was 9
	maximum_immortal_age = 842 // Crimson Grid Edit - Lock Adjustments - Gargoyles were first made in 1167 after all - Was 200
	minimum_masquerade = 3
	allowed_splats = list(SPLAT_KINDRED)
	allowed_clans = list(VAMPIRE_CLAN_GARGOYLE)

/datum/outfit/job/vampire/gargoyle
	name = JOB_CHANTRY_GARGOYLE
	jobtype = /datum/job/vampire/gargoyle
	id = /obj/item/card/archive
	glasses = /obj/item/clothing/glasses/vampire/red
	shoes = /obj/item/clothing/shoes/vampire
	gloves = /obj/item/clothing/gloves/vampire/work
	uniform = /obj/item/clothing/under/vampire/turtleneck_black
	suit = /obj/item/clothing/suit/hooded/robes/tremere
	mask = /obj/item/clothing/mask/vampire/venetian_mask
	belt = /obj/item/scythe/vamp
	r_pocket = /obj/item/vamp/keys/archive
	l_pocket = /obj/item/smartphone/gargoyle
	accessory = /obj/item/clothing/accessory/pocketprotector/full
	backpack_contents = list(
		/obj/item/ritual_tome/arcane = 1,
		/obj/item/card/credit = 1,
	)

/datum/storyteller_roll/loot_search
	bumper_text = "обыск"
	applicable_stats = list(STAT_WITS, STAT_AWARENESS)
	difficulty = 7
	numerical = TRUE
	roll_output_type = ROLL_FLAG_ROLLER
	spammy_roll = FALSE

/obj/structure/barrels/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/lootable, list(
		make_loot_tier(1, 3, list(
			/obj/effect/spawner/random/trash/garbage,
		)),
		make_loot_tier(4, 6, list(
			/obj/effect/spawner/random/trash/deluxe_garbage,
			/obj/effect/spawner/random/maintenance,
		)),
		make_loot_tier(7, null, list(
			/obj/effect/spawner/random/occult/artifact,
		)),
	))

/obj/structure/dumpster
	name = "dumpster"
	desc = "Мусорный бак. Внутри ровно то, что в нём и должно быть."
	icon = 'modular_darkpack/master_files/icons/obj/storage/crates32x32.dmi'
	icon_state = "garbage"
	base_icon_state = "garbage"
	density = TRUE
	anchored = TRUE

/obj/structure/dumpster/Initialize(mapload)
	. = ..()
	if(prob(25))
		icon_state = "garbageopen"
	if(check_holidays(FESTIVE_SEASON))
		var/area/my_area = get_area(src)
		if(istype(my_area) && my_area.outdoors)
			icon_state = "[base_icon_state]-snow"
	AddComponent(/datum/component/lootable, list(
		make_loot_tier(1, 3, list(
			/obj/effect/spawner/random/trash/garbage,
		)),
		make_loot_tier(4, 6, list(
			/obj/effect/spawner/random/trash/deluxe_garbage,
			/obj/effect/spawner/random/maintenance,
		)),
		make_loot_tier(7, null, list(
			/obj/effect/spawner/random/occult/artifact,
		)),
	))

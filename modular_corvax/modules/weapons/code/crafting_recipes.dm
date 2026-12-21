/datum/crafting_recipe/wooden_bolts
	name = "деревянные болты"
	time = 50
	reqs = list(/obj/item/stack/sheet/mineral/wood = 15, /obj/item/stack/sheet/cardboard = 1)
	result = /obj/item/ammo_box/darkpack/arrows/wooden
	category = CAT_WEAPON_AMMO
	crafting_flags = CRAFT_CHECK_DENSITY | CRAFT_CHECK_TRUE_FAITH | CRAFT_SKIP_MATERIALS_PARITY

/datum/outfit/job/vampire/ert/national_guard
	no_wallet = TRUE

/datum/outfit/job/vampire/ert/national_guard/sergeant
	name = "National Guard Sergeant"
	ears = /obj/item/radio/headset/darkpack/military
	glasses = /obj/item/clothing/glasses/night	// CORVAX EDIT
	uniform = /obj/item/clothing/under/vampire/military_fatigues
	mask = /obj/item/clothing/mask/gas/darkpack/military	// CORVAX EDIT
	gloves = /obj/item/clothing/gloves/vampire/work
	r_pocket = /obj/item/flashlight/seclite
	l_pocket = /obj/item/vamp/keys/police/federal
	shoes = /obj/item/clothing/shoes/vampire/jackboots
	suit = /obj/item/clothing/suit/vampire/vest/army	// CORVAX EDIT
	head = /obj/item/clothing/head/beret/swat	// CORVAX EDIT
	id = /obj/item/card/lieutenant
	suit_store = /obj/item/gun/ballistic/automatic/darkpack/autoshotgun	// CORVAX EDIT
	backpack_contents = list(
		/obj/item/ammo_box/magazine/darkpackautoshot = 4,	// CORVAX EDIT
		/obj/item/ammo_box/darkpack/c12g/buck = 1,
		/obj/item/knife/vamp = 1,
		/obj/item/storage/medkit/darkpack/ifak = 1,
		/obj/item/megaphone = 1,
	)

/datum/outfit/job/vampire/ert/national_guard/medic
	name = "National Guard Medic"
	ears = /obj/item/radio/headset/darkpack/military
	glasses = /obj/item/clothing/glasses/night	// CORVAX EDIT
	uniform = /obj/item/clothing/under/vampire/military_fatigues
	mask = /obj/item/clothing/mask/gas/darkpack/military	// CORVAX EDIT
	gloves = /obj/item/clothing/gloves/vampire/latex
	r_pocket = /obj/item/flashlight/seclite
	l_pocket = /obj/item/vamp/keys/police/federal
	shoes = /obj/item/clothing/shoes/vampire/jackboots
	belt = /obj/item/defibrillator/compact/loaded
	suit = /obj/item/clothing/suit/vampire/vest/army
	head = /obj/item/clothing/head/beret/swat	// CORVAX EDIT
	id = /obj/item/card/first_aid
	suit_store = /obj/item/gun/ballistic/automatic/darkpack/mp5	// CORVAX EDIT
	backpack_contents = list(
		/obj/item/ammo_box/magazine/darkpack9mp5 = 4,	// CORVAX EDIT
		/obj/item/storage/medkit/darkpack/doctor = 1,
		/obj/item/storage/medkit/darkpack/combat = 1,
		/obj/item/storage/medkit/darkpack/burn = 1,
		/obj/item/storage/medkit/darkpack/brute = 1,
	)

/datum/outfit/job/vampire/ert/national_guard/rifleman
	name = "National Guard Rifleman"
	ears = /obj/item/radio/headset/darkpack/military
	glasses = /obj/item/clothing/glasses/night	// CORVAX EDIT
	uniform = /obj/item/clothing/under/vampire/military_fatigues
	mask = /obj/item/clothing/mask/gas/darkpack/military	// CORVAX EDIT
	gloves = /obj/item/clothing/gloves/vampire/work
	r_pocket = /obj/item/flashlight/seclite
	l_pocket = /obj/item/vamp/keys/police/federal	// CORVAX EDIT
	shoes = /obj/item/clothing/shoes/vampire/jackboots
	belt = /obj/item/gun/ballistic/automatic/darkpack/aug
	suit = /obj/item/clothing/suit/vampire/vest/army
	head = /obj/item/clothing/head/vampire/army
	id = /obj/item/card/swat
	suit_store = /obj/item/gun/ballistic/automatic/darkpack/mp5	// CORVAX EDIT
	backpack_contents = list(
		/obj/item/ammo_box/magazine/darkpackaug = 4,	// CORVAX EDIT
		/obj/item/grenade/frag = 1,
		/obj/item/grenade/flashbang = 1,
		/obj/item/grenade/chem_grenade/teargas = 1,
		/obj/item/storage/medkit/darkpack/ifak = 1,
	)

/datum/outfit/job/vampire/ert/national_guard/explosives
	name = "National Guard Explosives Expert"
	ears = /obj/item/radio/headset/darkpack/military
	glasses = /obj/item/clothing/glasses/night	// CORVAX EDIT
	uniform = /obj/item/clothing/under/vampire/military_fatigues
	gloves = /obj/item/clothing/gloves/vampire/work
	r_pocket = /obj/item/lighter
	l_pocket = /obj/item/vamp/keys/police/federal	// CORVAX EDIT
	shoes = /obj/item/clothing/shoes/vampire/jackboots
	suit = /obj/item/clothing/suit/vampire/eod
	head = /obj/item/clothing/head/vampire/eod
	mask = /obj/item/clothing/mask/gas/darkpack/military
	id = /obj/item/card/swat
	backpack_contents = list(
		/obj/item/storage/box/syndie_kit/frag_grenades = 1,
		/obj/item/grenade/flashbang = 1,
		/obj/item/grenade/chem_grenade/teargas = 1,
		/obj/item/molotov = 1,
		/obj/item/gun/ballistic/automatic/darkpack/uzi = 1,
		/obj/item/liquid_flamethrower = 1,
	)
	r_hand = /obj/item/gun/ballistic/revolver/grenadelauncher

/datum/outfit/job/vampire/ert/national_guard/marksman
	name = "National Guard Marksman"
	ears = /obj/item/radio/headset/darkpack/military
	glasses = /obj/item/clothing/glasses/night	// CORVAX EDIT
	uniform = /obj/item/clothing/under/vampire/military_fatigues
	gloves = /obj/item/clothing/gloves/vampire/work
	r_pocket = /obj/item/flashlight/seclite
	l_pocket = /obj/item/vamp/keys/police/federal	// CORVAX EDIT
	r_hand = /obj/item/gun/ballistic/automatic/darkpack/autosniper
	shoes = /obj/item/clothing/shoes/vampire/jackboots
	suit = /obj/item/clothing/suit/vampire/vest/army
	mask = /obj/item/clothing/mask/gas/darkpack/military
	head = /obj/item/clothing/head/beret/swat	// CORVAX EDIT
	id = /obj/item/card/swat
	backpack_contents = list(
		/obj/item/ammo_box/magazine/vamp762x51PSG1 = 4,	// CORVAX EDIT
		/obj/item/ammo_box/darkpack/c762x51mm = 1,
		/obj/item/ammo_box/magazine/m9mm = 2,	// CORVAX EDIT
		/obj/item/storage/medkit/darkpack/ifak = 1,
		/obj/item/binoculars = 1,
		/obj/item/gun/ballistic/automatic/pistol/darkpack/beretta = 1,
	)


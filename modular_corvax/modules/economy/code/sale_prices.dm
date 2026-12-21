/**
 * Every sale price lives here. The cost an item passes to AddComponent(/datum/component/selling)
 * upstream is replaced by this table and is not used.
 */
GLOBAL_LIST_INIT(sale_price_overrides, build_sale_price_overrides())

/**
 * Items made sellable by this module: type = list(category, illegal, component type).
 * Their cost comes from sale_price_overrides.
 */
GLOBAL_LIST_INIT(added_sellables, build_added_sellables())

/proc/build_sale_price_overrides()
	// A type here covers all of its subtypes
	var/list/subtrees = list(
		/obj/item/documents = 2000,
		/obj/item/food/grown/cannabis = 200,
		/obj/item/occult_artifact = 400,
		/obj/item/statuebust = 500,
		/obj/item/melee/vamp = 75,
		// 50 planks come in a 200 crate
		/obj/item/stack/sheet/mineral/wood = 3,
		/obj/item/stack/sheet/mineral/gold = 100,
		// The named diamonds below override this
		/obj/item/stack/sheet/mineral/diamond = 1000,
		/obj/item/clothing/glasses/vampire = 10,
		/obj/item/clothing/shoes/vampire = 5,
		/obj/item/clothing/gloves/vampire = 4,
		/obj/item/clothing/head/vampire = 5,
		/obj/item/clothing/mask/vampire = 15,
		/obj/item/clothing/neck/vampire = 5,
		/obj/item/clothing/suit/vampire = 10,
		/obj/item/clothing/under/vampire = 10,
		// One price for every organ, so selling only hearts drains demand like selling whole bodies.
		// About 400 for the first body of 9 organs at full demand; demand then drops it towards the floor
		/obj/item/organ/appendix = 75,
		/obj/item/organ/ears = 75,
		/obj/item/organ/eyes = 75,
		/obj/item/organ/heart = 75,
		/obj/item/organ/liver = 75,
		/obj/item/organ/lungs = 75,
		/obj/item/organ/stomach = 75,
		/obj/item/organ/tongue = 75,
		/obj/item/organ/vocal_cords = 75,
	)
	// Exact types only, applied after the subtrees
	var/list/exact = list(
		// Shop goods: half the lowest price they are sold for
		/obj/item/melee/sabre/vamp = 700,
		/obj/item/melee/sabre/rapier = 600,
		/obj/item/claymore/longsword = 800,
		/obj/item/darkpack/spear = 600,
		/obj/item/katana/vamp = 650,
		/obj/item/claymore/machete = 250,
		/obj/item/melee/baseball_bat/vamp = 25,
		/obj/item/clothing/watch = 10,
		/obj/item/clothing/mask/vampire/balaclava = 5,
		/obj/item/melee/vamp/tire = 25,
		/obj/item/gun/ballistic/revolver/darkpack/magnum = 100,
		/obj/item/gun/ballistic/automatic/pistol/darkpack/m1911 = 50,
		/obj/item/gun/ballistic/automatic/pistol/darkpack/beretta = 250,
		/obj/item/gun/ballistic/automatic/pistol/darkpack/deagle = 300,
		/obj/item/gun/ballistic/rifle/darkpack/lever = 800,
		/obj/item/gun/ballistic/automatic/darkpack/huntrifle = 1000,
		/obj/item/gun/ballistic/shotgun/vampire = 100,
		/obj/item/gun/ballistic/shotgun/vampire/doublebarrel = 550,
		/obj/item/gun/ballistic/revolver/darkpack/snub = 50,
		/obj/item/gun/ballistic/automatic/darkpack/mac10 = 1900,
		/obj/item/gun/ballistic/shotgun/vamp_remington/sawnoff = 800,
		/obj/item/gun/ballistic/automatic/pistol/darkpack/glock19 = 25,
		/obj/item/gun/ballistic/automatic/darkpack/mp5 = 100,
		/obj/item/gun/ballistic/automatic/darkpack/mp7 = 100,
		/obj/item/gun/ballistic/automatic/darkpack/ar15 = 100,
		/obj/item/gun/ballistic/automatic/darkpack/autoshotgun = 100,
		/obj/item/gun/ballistic/automatic/darkpack/autosniper = 100,
		/obj/item/gun/ballistic/automatic/darkpack/sniper = 100,
		// Loot and catch: nothing to buy them back from, priced against the capped payout
		/obj/item/documents/photocopy = 1,
		// Two lie in the tower and the jazz club: worth stealing, not worth a roundstart rush
		/obj/item/clothing/head/costume/crown/fancy = 1250,
		/obj/item/reagent_containers/cup/glass/trophy/gold_cup = 600,
		/obj/item/reagent_containers/cup/glass/baggie/meth = 200,
		/obj/item/reagent_containers/cup/glass/baggie/meth/cocaine = 200,
		/obj/item/coin/iron/obolus = 1400,
		/obj/item/path_spellbook = 200,
		/obj/item/occult_book = 200,
		/obj/item/clothing/suit/vampire/darkpack_ert = 400,
		/obj/item/clothing/under/vampire/darkpack_ert = 200,
		/obj/item/gun/ballistic/automatic/darkpack/px66f = 700,
		/obj/item/veil_contract = 50,
		/obj/item/instrument/violin/golden = 400,
		/obj/item/fish/darkpack/shark = 300,
		/obj/item/fish/darkpack/tuna = 500,
		/obj/item/fish/darkpack/catfish = 150,
		/obj/item/fish/darkpack/crab = 130,
		/obj/item/fish/darkpack/stickleback = 10,
		/obj/item/fish/darkpack/anchovy = 20,
		/obj/item/fish/darkpack/crappie = 130,
		/obj/item/fish/darkpack/trout = 100,
		/obj/item/fish/darkpack/eagle_ray = 400,
		/obj/item/fish/darkpack/salmon = 140,
		/obj/item/food/darkpack/leech = 2,
		/obj/item/food/darkpack/horn_snail = 10,
		/obj/item/canvas = 200,
		/obj/item/canvas/nineteen_nineteen = 200,
		/obj/item/canvas/twentythree_nineteen = 200,
		/obj/item/canvas/twentythree_twentythree = 200,
		/obj/item/canvas/twentyfour_twentyfour = 200,
		/obj/item/canvas/thirtysix_twentyfour = 200,
		/obj/item/canvas/fortyfive_twentyseven = 200,
		// Fishing coins are rare catches; doubloons are capped by the antique shop
		/obj/item/coin/gold = 80,
		/obj/item/coin/silver = 40,
		/obj/item/coin/iron = 10,
		/obj/item/coin/gold/doubloon = 50,
		/obj/item/coin/silver/doubloon = 25,
		// The music store sells these for 200
		/obj/item/instrument/accordion = 100,
		/obj/item/instrument/banjo = 100,
		/obj/item/instrument/eguitar = 100,
		/obj/item/instrument/eguitar/vamp = 100,
		/obj/item/instrument/glockenspiel = 100,
		/obj/item/instrument/guitar = 100,
		/obj/item/instrument/harmonica = 100,
		/obj/item/instrument/piano_synth = 100,
		/obj/item/instrument/recorder = 100,
		/obj/item/instrument/saxophone = 100,
		/obj/item/instrument/trombone = 100,
		/obj/item/instrument/trumpet = 100,
		// Crafted from planks, and planks come free from felled trees
		/obj/item/instrument/violin = 15,
		// The art supply crate (90) has one
		/obj/item/camera = 40,
		// The police store sells these cheap
		/obj/item/camera/detective = 5,
		/obj/item/binoculars = 10,
		/obj/item/modular_computer/laptop = 300,
		/obj/item/broadcast_camera = 300,
		/obj/item/clothing/head/vampire/skull = 100,
		/obj/item/vampirebook/noddist = 150,
		/obj/item/vampirebook/lilith = 150,
		// The two named diamonds are one of a kind, like the fancy crown
		/obj/item/stack/sheet/mineral/diamond/crown = 1500,
		/obj/item/stack/sheet/mineral/diamond/heart = 1500,
		/obj/item/melee/sabre/vamp/training = 3,
		// Felled trees: not sold anywhere, a tree of 6 to 10 logs is worth about 80 to the pawnbroker
		/obj/item/grown/log/tree = 15,
	)
	. = list()
	for(var/path in subtrees)
		for(var/subtype in typesof(path))
			.[subtype] = subtrees[path]
	for(var/path in exact)
		.[path] = exact[path]

/proc/build_added_sellables()
	var/list/guns = list(
		/obj/item/gun/ballistic/revolver/darkpack/magnum,
		/obj/item/gun/ballistic/automatic/pistol/darkpack/m1911,
		/obj/item/gun/ballistic/automatic/pistol/darkpack/beretta,
		/obj/item/gun/ballistic/automatic/pistol/darkpack/deagle,
		/obj/item/gun/ballistic/rifle/darkpack/lever,
		/obj/item/gun/ballistic/automatic/darkpack/huntrifle,
		/obj/item/gun/ballistic/shotgun/vampire,
		/obj/item/gun/ballistic/shotgun/vampire/doublebarrel,
		/obj/item/gun/ballistic/revolver/darkpack/snub,
		/obj/item/gun/ballistic/automatic/darkpack/mac10,
		/obj/item/gun/ballistic/shotgun/vamp_remington/sawnoff,
		/obj/item/gun/ballistic/automatic/pistol/darkpack/glock19,
		/obj/item/gun/ballistic/automatic/darkpack/mp5,
		/obj/item/gun/ballistic/automatic/darkpack/mp7,
		/obj/item/gun/ballistic/automatic/darkpack/ar15,
		/obj/item/gun/ballistic/automatic/darkpack/autoshotgun,
		/obj/item/gun/ballistic/automatic/darkpack/autosniper,
		/obj/item/gun/ballistic/automatic/darkpack/sniper,
	)
	. = list()
	for(var/path in guns)
		.[path] = list("gun", TRUE, /datum/component/selling)
	for(var/path in typesof(/obj/item/statuebust))
		.[path] = list("art", FALSE, /datum/component/selling)
	.[/obj/item/instrument/violin/golden] = list("art", FALSE, /datum/component/selling)
	for(var/path in list(
		/obj/item/canvas,
		/obj/item/canvas/nineteen_nineteen,
		/obj/item/canvas/twentythree_nineteen,
		/obj/item/canvas/twentythree_twentythree,
		/obj/item/canvas/twentyfour_twentyfour,
		/obj/item/canvas/thirtysix_twentyfour,
		/obj/item/canvas/fortyfive_twentyseven,
	))
		.[path] = list("art", FALSE, /datum/component/selling/painting)
	for(var/path in list(
		/obj/item/coin/gold,
		/obj/item/coin/silver,
		/obj/item/coin/iron,
		/obj/item/coin/gold/doubloon,
		/obj/item/coin/silver/doubloon,
	))
		.[path] = list("coin", FALSE, /datum/component/selling)
	for(var/path in list(
		/obj/item/instrument/accordion,
		/obj/item/instrument/banjo,
		/obj/item/instrument/eguitar,
		/obj/item/instrument/eguitar/vamp,
		/obj/item/instrument/glockenspiel,
		/obj/item/instrument/guitar,
		/obj/item/instrument/harmonica,
		/obj/item/instrument/piano_synth,
		/obj/item/instrument/recorder,
		/obj/item/instrument/saxophone,
		/obj/item/instrument/trombone,
		/obj/item/instrument/trumpet,
		/obj/item/instrument/violin,
	))
		.[path] = list("instrument", FALSE, /datum/component/selling)
	for(var/path in list(
		/obj/item/camera,
		/obj/item/camera/detective,
		/obj/item/binoculars,
		/obj/item/modular_computer/laptop,
		/obj/item/broadcast_camera,
	))
		.[path] = list("electronics", FALSE, /datum/component/selling)
	.[/obj/item/vampirebook/noddist] = list("books", FALSE, /datum/component/selling)
	.[/obj/item/vampirebook/lilith] = list("books", FALSE, /datum/component/selling)
	.[/obj/item/grown/log/tree] = list("timber", FALSE, /datum/component/selling)

/// Gives this item a selling component when the economy module lists its type
/obj/item/proc/add_listed_sale_component()
	var/list/entry = GLOB.added_sellables[type]
	if(entry)
		AddComponent(entry[3], GLOB.sale_price_overrides[type], entry[1], entry[2])

/// Applies the module's price for the parent's type
/datum/component/selling/proc/apply_price_override()
	var/override = GLOB.sale_price_overrides[parent.type]
	if(!isnull(override))
		cost = override

/obj/item/Initialize(mapload)
	. = ..()
	add_listed_sale_component()

/// Only paintings that hung in a frame since an earlier round sell: blank canvases are cheap in the art store
/datum/component/selling/painting

/datum/component/selling/painting/can_sell()
	var/obj/item/canvas/canvas = parent
	return canvas.painting_metadata?.loaded_from_json

/datum/component/selling/painting/sale_fail_message()
	return span_notice("Такую картину здесь не купят.")

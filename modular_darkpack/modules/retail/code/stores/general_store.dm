/obj/structure/retail/general
	desc = "Хозяйственный магазин: всего понемногу на все случаи жизни."
	products_list = list(
		new /datum/data/vending_product("Влажная тряпка", /obj/item/rag),
		new /datum/data/vending_product("Резиновая уточка", /obj/item/bikehorn/rubberducky, 10),
		new /datum/data/vending_product("Мыло", /obj/item/soap, 20),
		new /datum/data/vending_product("Люксовое мыло", /obj/item/soap/deluxe, 60),
		new /datum/data/vending_product("Аудиокассеты", /obj/item/tape),
		new /datum/data/vending_product("Фонарик", /obj/item/flashlight),
		new /datum/data/vending_product("Мощный фонарик", /obj/item/flashlight/seclite, 50),
		new /datum/data/vending_product("Фонарь", /obj/item/flashlight/lantern, 50),
		new /datum/data/vending_product("Швабра", /obj/item/mop),
		new /datum/data/vending_product("Чистящий спрей", /obj/item/reagent_containers/spray/cleaner, 20),
		new /datum/data/vending_product("Химический распылитель", /obj/item/reagent_containers/spray/chemsprayer, 50),
		new /datum/data/vending_product("Пластиковое ведро", /obj/item/reagent_containers/cup/bucket),
		new /datum/data/vending_product("Щётка для пола", /obj/item/pushbroom),
		new /datum/data/vending_product("Мусорные пакеты", /obj/item/storage/bag/trash),
		new /datum/data/vending_product("Заменитель лампочек", /obj/item/lightreplacer, 20),
		new /datum/data/vending_product("Улучшенный заменитель лампочек", /obj/item/lightreplacer/advanced, 50),
		new /datum/data/vending_product("Галоши", /obj/item/clothing/shoes/galoshes, 30),
		new /datum/data/vending_product("Пояс уборщика", /obj/item/storage/belt/janitor, 20),
		new /datum/data/vending_product("Картридж с тонером", /obj/item/toner/large),
		new /datum/data/vending_product("Строительная каска", /obj/item/clothing/head/vampire/hardhat),
		new /datum/data/vending_product("Бритва", /obj/item/razor),
		new /datum/data/vending_product("Диктофон", /obj/item/taperecorder),
		new /datum/data/vending_product("Бейсбольная бита", /obj/item/melee/baseball_bat/vamp),
		new /datum/data/vending_product("Мобильник с предоплатой", /obj/item/smartphone),
		new /datum/data/vending_product("Коробка лампочек", /obj/item/storage/box/lights/mixed, 100), // price is different between hardware and general store
// CRIMSON EDIT ADD START - Shop Inventories Additions
		new /datum/data/vending_product("Набор от ушибов", /obj/item/stack/medical/bruise_pack),
		new /datum/data/vending_product("Уголь", /obj/item/stack/sheet/mineral/coal, 10),
		new /datum/data/vending_product("Ткань", /obj/item/stack/sheet/cloth, 5),
		new /datum/data/vending_product("Набор для ремонта двери", /obj/item/door_repair_kit, 300),
		new /datum/data/vending_product("Петарда", /obj/item/grenade/firecracker, 50),
		new /datum/data/vending_product("Доска", /obj/item/stack/sheet/mineral/wood, 10),
		new /datum/data/vending_product("Связка досок", /obj/item/stack/sheet/mineral/wood/fifty, 450), // CRIMSON EDIT ADD
		new /datum/data/vending_product("Лист железа", /obj/item/stack/sheet/iron, 10),
		new /datum/data/vending_product("Связка железных листов", /obj/item/stack/sheet/iron/fifty, 450), // CRIMSON EDIT ADD
		new /datum/data/vending_product("Лист стекла", /obj/item/stack/sheet/glass, 10),
		new /datum/data/vending_product("Связка стеклянных листов", /obj/item/stack/sheet/glass/fifty, 450), // CRIMSON EDIT ADD
		new /datum/data/vending_product("Лист пластика", /obj/item/stack/sheet/plastic, 10),
		new /datum/data/vending_product("Лист картона", /obj/item/stack/sheet/cardboard, 10),
		new /datum/data/vending_product("Железные прутья", /obj/item/stack/rods/ten, 30),
		new /datum/data/vending_product("Моток кабеля", /obj/item/stack/cable_coil/thirty, 30),
		new /datum/data/vending_product("Городская рация", /obj/item/radio, 25),
		// new /datum/data/vending_product("sledgehammer", /obj/item/sledgehammer/vamp),
// CRIMSON EDIT ADD END - Shop Inventories Additions
		new /datum/data/vending_product("package wrap", /obj/item/stack/package_wrap, 10),
		new /datum/data/vending_product("pillow", /obj/item/pillow, 10),
		new /datum/data/vending_product("flyswatter", /obj/item/melee/flyswatter, 10)
	)

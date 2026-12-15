/obj/structure/retail/techshop
	desc = "Магазин компьютерной техники и аксессуаров."
	owner_needed = FALSE
	products_list = list(
		new /datum/data/vending_product("Мобильный телефон с предоплатой", /obj/item/smartphone),
		new /datum/data/vending_product("Домашний компьютер", /obj/machinery/computer/pc/unanchored, 1000),
		new /datum/data/vending_product("Принтер", /obj/machinery/pc_printer, 500),
		new /datum/data/vending_product("Домашний сервер", /obj/item/flatpack/pc_server, 2000),
		new /datum/data/vending_product("Мультитул", /obj/item/multitool, 200),
		new /datum/data/vending_product("Ноутбук", /obj/item/laptop, 1500),
		new /datum/data/vending_product("Компакт-диск", /obj/item/pc_cd, 100),
		new /datum/data/vending_product("Дискета «Ночная биржа»", /obj/item/pc_floppy/stock_market, 100),
		new /datum/data/vending_product("Дискета «Товарная биржа»", /obj/item/pc_floppy/commodities, 100),
		new /datum/data/vending_product("Дискета «Права доступа»", /obj/item/pc_floppy/permissions, 100),
		new /datum/data/vending_product("Дискета «Камеры»", /obj/item/pc_floppy/security, 100),
		new /datum/data/vending_product("Дискета «Монитор операций»", /obj/item/pc_floppy/medical, 100),
	)

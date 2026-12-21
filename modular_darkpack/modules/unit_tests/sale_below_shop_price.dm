/// Nothing bought for cash in a shop may sell for more than it cost, contents included (a sabre in its sheath)
/datum/unit_test/sale_below_shop_price

/datum/unit_test/sale_below_shop_price/Run()
	var/list/lowest_price = list()
	var/list/sold_where = list()
	for(var/shop_type in valid_subtypesof(/obj/structure/retail))
		// The Tremere and Baali archives sell for research points and favor, not cash
		if(ispath(shop_type, /obj/structure/retail/occult))
			continue
		var/obj/structure/retail/shop = allocate(shop_type)
		for(var/datum/data/vending_product/product as anything in shop.products_list)
			var/path = product.product_path
			if(isnull(lowest_price[path]) || product.price < lowest_price[path])
				lowest_price[path] = product.price
				sold_where[path] = shop_type

	for(var/path in lowest_price)
		var/obj/item/bought
		if(ispath(path, /obj/item/food/grown))
			var/obj/item/food/grown/grown_path = path
			// Produce without a seed type cannot be created at all
			if(!initial(grown_path.seed))
				continue
			bought = allocate(path, run_loc_floor_bottom_left, allocate(initial(grown_path.seed)))
		else
			bought = allocate(path)
		var/best_payout = 0
		for(var/obj/item/part in bought.get_all_contents())
			var/datum/component/selling/selling_comp = part.GetComponent(/datum/component/selling)
			if(selling_comp?.can_sell())
				best_payout += selling_comp.cost * SALE_MULT_MAX * sale_units(part)
		if(best_payout > lowest_price[path])
			TEST_FAIL("[path] costs [lowest_price[path]] at [sold_where[path]] but sells for up to [best_payout]")

/// Cargo is not guaranteed to sell for more than its ordering cost
/datum/unit_test/sale_below_cargo_price

/datum/unit_test/sale_below_cargo_price/Run()
	for(var/pack_id in SSshuttle.supply_packs)
		var/datum/supply_pack/pack = SSshuttle.supply_packs[pack_id]
		// Random contents are judged by their average, not by one draw
		if(pack.test_ignored || (pack.order_flags & ORDER_INVISIBLE))
			continue
		var/obj/crate = pack.generate(run_loc_floor_bottom_left)
		if(!crate)
			continue
		var/best_payout = 0
		for(var/atom/movable/thing as anything in crate.get_all_contents())
			if(isliving(thing))
				best_payout += GLOB.carcass_prices[thing.type] || 0
				continue
			var/datum/component/selling/selling_comp = thing.GetComponent(/datum/component/selling)
			if(selling_comp?.can_sell())
				best_payout += selling_comp.cost * sale_multiplier(4) * sale_units(thing)
		if(best_payout > pack.get_cost())
			TEST_FAIL("[pack.type] costs [pack.get_cost()] but its contents sell for up to [best_payout]")
		for(var/atom/movable/thing as anything in crate.get_all_contents())
			qdel(thing)

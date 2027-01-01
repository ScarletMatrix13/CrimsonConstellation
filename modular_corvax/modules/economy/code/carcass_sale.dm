/// What the black market pays for a whole carcass, by animal type
GLOBAL_LIST_INIT(carcass_prices, list(
	/mob/living/basic/deer = 150,
	/mob/living/basic/goose = 40,
	/mob/living/basic/rabbit = 30,
))

/// Sells a carcass dragged onto the counter. TRUE when `sold` is game, whether or not the sale went through
/obj/lombard/proc/try_sell_carcass(atom/sold, mob/living/user)
	var/cost = GLOB.carcass_prices[sold.type]
	var/mob/living/carcass = sold
	// An animal a ghost was put into is a player's body, not game
	if(isnull(cost) || carcass.mind)
		return FALSE
	if(!black_market)
		to_chat(user, span_warning("Туши здесь не берут."))
		return TRUE
	if(carcass.stat != DEAD)
		to_chat(user, span_warning("Сначала добычу нужно убить."))
		return TRUE
	if(!IsReachableBy(user) || !carcass.IsReachableBy(user))
		to_chat(user, span_warning("Слишком далеко."))
		return TRUE
	var/price = negotiate_price(cost, "game", 1, user)
	spawn_money(price, loc)
	playsound(loc, 'modular_darkpack/modules/deprecated/sounds/sell.ogg', 50, TRUE)
	to_chat(user, span_notice("Вы сбыли тушу."))
	user.log_message("sold the carcass of [carcass] at [src] for $[price]", LOG_GAME)
	qdel(carcass)
	return TRUE

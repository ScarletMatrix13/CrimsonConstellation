
/**
 * Handles simple payment operations where the cost of the object in question doesn't change.
 *
 * What this is useful for:
 * Basic forms of vending.
 * Objects that can drain the owner's money linearly.
 * What this is not useful for:
 * Things where the seller may want to fluxuate the price of the object.
 * Improving standardizing every form of payment handing, as some custom handling is specific to that object.
 **/
/datum/component/payment
	dupe_mode = COMPONENT_DUPE_UNIQUE ///NO OVERRIDING TO CHEESE BOUNTIES
	///Standardized of operation.
	var/cost = 10
	///Flavor style for handling cash (Friendly? Hostile? etc.)
	var/transaction_style = "Clinical"
	///Who's getting paid?
	var/datum/bank_account/target_acc
	///Does this payment component respect same-department-discount?
	var/department_discount = FALSE

/datum/component/payment/Initialize(_cost, _target, _style)
	target_acc = _target
	if(!target_acc)
		target_acc = SSeconomy.get_dep_account(ACCOUNT_CIV)
	cost = _cost
	transaction_style = _style

/datum/component/payment/RegisterWithParent()
	RegisterSignal(parent, COMSIG_OBJ_ATTEMPT_CHARGE, PROC_REF(attempt_charge))
	RegisterSignal(parent, COMSIG_OBJ_ATTEMPT_CHARGE_CHANGE, PROC_REF(change_cost))

/datum/component/payment/UnregisterFromParent()
	UnregisterSignal(parent, list(COMSIG_OBJ_ATTEMPT_CHARGE, COMSIG_OBJ_ATTEMPT_CHARGE_CHANGE))

/datum/component/payment/proc/attempt_charge(datum/source, atom/movable/target, extra_fees = 0)
	SIGNAL_HANDLER
	if(!cost && !extra_fees) //In case a free variant of anything is made it'll skip charging anyone.
		return
	var/total_cost = cost + extra_fees
	if(!ismob(target))
		return COMPONENT_OBJ_CANCEL_CHARGE
	var/mob/living/user = target
	if(HAS_SILICON_ACCESS(user) || isdrone(user)) //They have evolved beyond the need for mere credits
		return
	// DARKPACK EDIT CHANGE START - ECONOMY
	var/obj/item/card/credit/card
	if(istype(user))
		card = user.get_creditcard(TRUE)
	if(!card && is_creditcard(user.pulling))
		card = user.pulling
	// DARKPACK EDIT CHANGE START - ECONOMY
	if(handle_card(user, card, total_cost))
		return //Only breaks here if the card can handle the cost of purchasing with someone's ID.
	if(handle_cardless(user, total_cost)) //Here we attempt to handle the purchase physically, with held money first. Otherwise we default to below.
		return
	return COMPONENT_OBJ_CANCEL_CHARGE

/**
 * Proc that changes the base cost of the interaction.
 *
 * * source: Datum source of the thing changing the cost.
 * * new_cost: the int value of the attempted new_cost to replace the cost value.
 */
/datum/component/payment/proc/change_cost(datum/source, new_cost)
	SIGNAL_HANDLER

	if(!isnum(new_cost))
		CRASH("change_cost called with variable new_cost as not a number.")
	cost = new_cost

/**
 * Attempts to charge the mob, user, an integer number of credits, total_cost, without the use of an Credit Card to directly draw upon.
 */
/datum/component/payment/proc/handle_cardless(mob/living/user, total_cost)
	//Here is all the possible non-ID payment methods.
	var/list/counted_money = list()
	var/physical_cash_total = 0
	for(var/obj/item/credit in typecache_filter_list(user.get_all_contents(), GLOB.allowed_money)) //Coins, cash, and credits.
		if(physical_cash_total > total_cost)
			break
		physical_cash_total += credit.get_item_credit_value()
		counted_money += credit

	if(is_type_in_typecache(user.pulling, GLOB.allowed_money) && (physical_cash_total < total_cost)) //Coins(Pulled).
		var/obj/item/counted_credit = user.pulling
		physical_cash_total += counted_credit.get_item_credit_value()
		counted_money += counted_credit

	if(physical_cash_total < total_cost)
		var/armless //Suggestions for those with no arms/simple animals.
		if(!ishuman(user) && !isslime(user))
			armless = TRUE
		else
			var/mob/living/carbon/human/harmless_armless = user
			if(!harmless_armless.get_bodypart(BODY_ZONE_L_ARM) && !harmless_armless.get_bodypart(BODY_ZONE_R_ARM))
				armless = TRUE

		if(armless)
			// DARKPACK EDIT CHANGE START - ECONOMY
			if(!user.pulling || !iscash(user.pulling) && !istype(user.pulling, /obj/item/card/credit))
				to_chat(user, span_notice("Попробуйте тащить за собой кредитку или наличные, когда пользуетесь [parent.declent_ru(INSTRUMENTAL)]!"))
				return FALSE
			// DARKPACK EDIT CHANGE END - ECONOMY
		return FALSE

	if(physical_cash_total < total_cost)
		to_chat(user, span_warning("Недостаточно средств. Отмена."))
		return FALSE
	for(var/obj/cash_object in counted_money)
		qdel(cash_object)
	physical_cash_total -= total_cost

	// DARKPACK EDIT CHANGE START - ECONOMY
	if(physical_cash_total > 0)
		var/obj/item/stack/dollar/dollars_left = new /obj/item/stack/dollar(user.loc, physical_cash_total) //Change is made in dollars exclusively.
		if(ishuman(user))
			var/mob/living/carbon/human/paying_customer = user
			var/successfully_put_in_hands
			ASYNC //Put_in_hands can sleep, we don't want that to block this proc.
				successfully_put_in_hands = paying_customer.put_in_hands(dollars_left)
			if(!successfully_put_in_hands)
				user.pulling = dollars_left
		else
			user.pulling = dollars_left
	user.log_message("spent [total_cost] [MONEY_NAME] in cash on [parent]", LOG_ECON) // CORVAX EDIT CHANGE - LOGGING. ORIGINAL: log_econ("[total_cost] [MONEY_NAME] were spent on [parent] by [user].")
	to_chat(user, span_notice("Покупка оплачена наличными."))
	// DARKPACK EDIT CHANGE END - ECONOMY
	playsound(user, 'sound/effects/cashregister.ogg', 20, TRUE)
	return TRUE

// DARKPACK EDIT CHANGE START - ECONOMY
/**
 * Attempts to charge a mob, user, an integer number of credits, total_cost, directly from an Credit Card/bank account.
 */
/datum/component/payment/proc/handle_card(mob/living/user, obj/item/card/credit/credit_card, total_cost)
	var/atom/movable/atom_parent = parent

	if(!credit_card)
		if(transaction_style == PAYMENT_VENDING)
			to_chat(user, span_warning("Карта не найдена."))
		return FALSE
	if(!credit_card?.registered_account)
		switch(transaction_style)
			if(PAYMENT_FRIENDLY)
				to_chat(user, span_warning("К вашей карте не привязан счёт. Вот так загадка!"))
			if(PAYMENT_ANGRY)
				to_chat(user, span_warning("ВЫ ИЗДЕВАЕТЕСЬ? У ВАШЕЙ КАРТЫ НЕТ БАНКОВСКОГО СЧЁТА, БОЛВАН."))
			if(PAYMENT_CLINICAL)
				to_chat(user, span_warning("К кредитной карте не привязан банковский счёт. Продолжаем."))
			if(PAYMENT_VENDING)
				to_chat(user, span_warning("Счёт не найден."))

		return FALSE

	// I really want to put a pin check here but you cant sleep in signals...
	if(!credit_card.registered_account.check_pin_async(user, total_cost, credit_card))
		return FALSE

	/*
	if(!credit_card.can_be_used_in_payment(user))
		atom_parent.say("Departmental accounts have been blacklisted from personal expenses due to embezzlement.")
		return FALSE
	*/

	if(!(credit_card.registered_account.has_money(total_cost)))
		switch(transaction_style)
			if(PAYMENT_FRIENDLY)
				to_chat(user, span_warning("Мне так жаль... Похоже, вам не хватает денег."))
			if(PAYMENT_ANGRY)
				to_chat(user, span_warning("ТУПИЦА. КЛОУН НЕДОДЕЛАННЫЙ. ЧУЧЕЛО НЕСНОСНОЕ. У ВАС НЕТ ДЕНЕГ, НИЩЕБРОД."))
			if(PAYMENT_CLINICAL)
				to_chat(user, span_warning("На кредитной карте недостаточно средств. Отмена."))
			if(PAYMENT_VENDING)
				to_chat(user, span_warning("У вас недостаточно средств для этой покупки."))
		atom_parent.balloon_alert(user, "нужно [total_cost] [MONEY_NAME_AUTOPURAL(total_cost)]!")
		return FALSE
	target_acc.transfer_money(credit_card.registered_account, total_cost, "Nanotrasen: Usage of Corporate Machinery")
	user.log_message("spent [total_cost] [MONEY_NAME] on [parent] via [credit_card.registered_account.account_holder]'s card", LOG_ECON) // CORVAX EDIT CHANGE - LOGGING. ORIGINAL: log_econ("[total_cost] [MONEY_NAME] were spent on [parent] by [user] via [credit_card.registered_account.account_holder]'s card.")
	credit_card.registered_account.bank_card_talk("С вашего счёта списано [total_cost] [MONEY_NAME_AUTOPURAL(total_cost)].")
	playsound(src, 'sound/effects/cashregister.ogg', 20, TRUE)
	SSeconomy.add_audit_entry(credit_card.registered_account, total_cost, parent)
	credit_card.registered_account.sms_purchase(total_cost, null, parent) // CORVAX EDIT ADD - BANK_SMS
	return TRUE
// DARKPACK EDIT CHANGE END - ECONOMY

/**
 * Attempts to remove the payment component, currently when the crew wins a revolution.
 * * datum/source: source of the signal.
 */
/datum/component/payment/proc/clean_up(datum/source)
	SIGNAL_HANDLER
	target_acc = null
	qdel(src)

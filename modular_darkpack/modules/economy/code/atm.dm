/obj/machinery/atm
	name = "\improper ATM machine"
	desc = "Проверьте баланс или проведите операцию."
	icon = 'modular_darkpack/modules/economy/icons/atm.dmi'
	icon_state = "atm"
	anchored = TRUE

	max_integrity = 250
	damage_deflection = 50 // CRIMSON EDIT CHANGE - ORIGINAL: damage_deflection = 20

	armor_type = /datum/armor/atm_armor	// CRIMSON EDIT ADDITION - ATM ARMOR

	light_color = COLOR_GREEN
	light_range = 2

	circuit = /obj/item/circuitboard/machine/atm

	var/logged_in = FALSE
	var/total_stored_cash = 0
	var/inserted_cash = 0
	// Just because there is account selected does not nesicarrly indicate logged_in is true. (you still have to enter your pin)
	var/datum/bank_account/logged_account
	// CORVAX EDIT ADD START - ATM_PIN
	/// Wrong PIN entries since the current card was read
	var/failed_pin_attempts = 0
	/// Wrong PIN entries after which the card is pushed back out
	var/max_pin_attempts = 3
	// CORVAX EDIT ADD END

// CRIMSON EDIT ADDITION START - ATM ARMOR
/datum/armor/atm_armor
		melee = 50
		bullet = 80
		laser = 50
		energy = 50
		bomb = 25
		fire = 50
		acid = 50
		wound = 50
// CRIMSON EDIT ADDITION END

/obj/machinery/atm/Initialize(mapload)
	. = ..()
	if(mapload)
		total_stored_cash = rand(1000, 10000)

/obj/machinery/atm/on_deconstruction(disassembled)
	dump_cash()
	SEND_SIGNAL(SSdcs, COMSIG_GLOB_REPORT_CRIME, CRIME_ATM_TAMPERING, get_turf(src))

/obj/machinery/atm/examine(mob/user)
	. = ..()
	if(logged_account)
		. += span_notice("Экран светится: кто-то вошёл в свой счёт.")

	//CRIMSON GRID EDIT - PC
	if(locked)
		. += span_warning("It is locked out by the network.")
	//CRIMSON GRID EDIT END - PC

/obj/machinery/atm/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	//CRIMSON GRID EDIT - PC
	if(locked && (is_creditcard(tool) || iscash(tool)))
		to_chat(user, span_warning("[src] is locked out by the network."))
		return ITEM_INTERACT_BLOCKING
	//CRIMSON GRID EDIT END - PC
	if(is_creditcard(tool))
		var/obj/item/card/credit/card = tool
		if(logged_in)
			to_chat(user, span_notice("В банкомат уже кто-то вошёл."))
			return ITEM_INTERACT_BLOCKING
		logged_account = card.registered_account
		to_chat(user, span_notice("Карта считана."))
		SEND_SIGNAL(src, COMSIG_ATM_CARD_SWIPED) //CRIMSON GRID EDIT - PC
		return ITEM_INTERACT_SUCCESS
	else if(iscash(tool))
		if(!logged_in)
			to_chat(user, span_notice("Сначала войдите в свой счёт."))
			return ITEM_INTERACT_BLOCKING
		var/value = tool.get_item_credit_value()
		inserted_cash += value
		to_chat(user, span_notice("Вы вставляете в [declent_ru(ACCUSATIVE)] [value] [MONEY_NAME_AUTOPURAL(value)]. Всего в купюроприёмнике: [inserted_cash] [MONEY_NAME_AUTOPURAL(inserted_cash)]."))
		qdel(tool)
		return ITEM_INTERACT_SUCCESS

/obj/machinery/atm/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Atm", capitalize(declent_ru(NOMINATIVE)))
		ui.open()

/obj/machinery/atm/ui_data(mob/user)
	var/list/data = list()
	data["logged_in"] = logged_in
	data["card"] = logged_account ? TRUE : FALSE
	data["inserted_cash"] = inserted_cash
	// CORVAX EDIT CHANGE START - ATM_PIN. ORIGINAL: if(logged_account) sent balance, holder, account_id and bank_pin before login
	if(logged_in)
		data["account_balance"] = logged_account.account_balance
		data["account_holder"] = logged_account.account_holder == "Unassigned" ? "Владелец не указан" : logged_account.account_holder
	else
		data["account_balance"] = null
		data["account_holder"] = null
	// CORVAX EDIT CHANGE END

	return data

/obj/machinery/atm/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	//CRIMSON GRID EDIT - PC
	if(locked)
		return FALSE
	//CRIMSON GRID EDIT END - PC
	if(!logged_account)
		to_chat(usr, span_notice("Сначала проведите картой по считывателю [declent_ru(GENITIVE)]."))
		return FALSE
	switch(action)
		if("login")
			// CORVAX EDIT CHANGE START - ATM_PIN. ORIGINAL: if(params["bank_pin"] == logged_account.bank_pin) logged_in = TRUE
			if(logged_in)
				return FALSE
			if(params["bank_pin"] == logged_account.bank_pin)
				logged_in = TRUE
				failed_pin_attempts = 0
				usr.log_message("logged into the bank account of [logged_account.account_holder] (#[logged_account.account_id]) at [src]", LOG_ECON) // CORVAX EDIT ADD
				SEND_SIGNAL(src, COMSIG_ATM_LOGIN) //CRIMSON GRID EDIT - PC
				return TRUE
			failed_pin_attempts++
			if(failed_pin_attempts >= max_pin_attempts)
				usr.log_message("entered a wrong PIN [max_pin_attempts] times for the bank account of [logged_account.account_holder] (#[logged_account.account_id]) at [src]", LOG_ECON) // CORVAX EDIT ADD
				logged_account = null
				failed_pin_attempts = 0
				to_chat(usr, span_warning("Неверный ПИН-код. [capitalize(declent_ru(NOMINATIVE))] возвращает карту."))
			else
				SEND_SIGNAL(src, COMSIG_ATM_LOGIN_FAILED) //CRIMSON GRID EDIT - PC
				return FALSE
		if("logout")
			logged_in = FALSE
			logged_account = null
			return TRUE
	// CORVAX EDIT ADD START - ATM_PIN
	if(!logged_in)
		to_chat(usr, span_notice("Сначала введите ПИН-код."))
		return FALSE
	// CORVAX EDIT ADD END
	switch(action) // CORVAX EDIT ADD - ATM_PIN
		if("withdraw")
			var/amount = round(text2num(params["withdraw_amount"]))
			dispense_cash(amount, usr)
			return TRUE
		if("change_pin")
			var/new_pin = params["new_pin"]
			// CORVAX EDIT ADD START - ATM_PIN
			if(!istext(new_pin) || !findtext(new_pin, regex(@"^[0-9]{4}$")))
				to_chat(usr, span_warning("ПИН-код должен состоять из четырёх цифр."))
				return FALSE
			// CORVAX EDIT ADD END
			logged_account.bank_pin = new_pin
			usr.log_message("changed the PIN of the bank account of [logged_account.account_holder] (#[logged_account.account_id]) at [src]", LOG_ECON) // CORVAX EDIT ADD
			to_chat(usr, span_notice("ПИН-код изменён.")) // CORVAX EDIT ADD - ATM_PIN
			return TRUE
		if("deposit")
			if(inserted_cash > 0)
				var/deposited = inserted_cash //CRIMSON GRID EDIT - PC
				logged_account.adjust_money(inserted_cash, "Банкомат: внесение наличных")
				to_chat(usr, span_notice("Вы зачисляете на карту [inserted_cash] [MONEY_NAME_AUTOPURAL(inserted_cash)]. Теперь на счёте [logged_account.account_balance] [MONEY_NAME_AUTOPURAL(logged_account.account_balance)]."))
				total_stored_cash += inserted_cash
				inserted_cash = 0
				SEND_SIGNAL(src, COMSIG_ATM_DEPOSIT, deposited) //CRIMSON GRID EDIT - PC
				usr.log_message("deposited $[deposited] to the bank account of [logged_account.account_holder] (#[logged_account.account_id]) at [src]", LOG_ECON) // CORVAX EDIT ADD
				logged_account.sms_deposit(deposited, src) // CORVAX EDIT ADD - BANK_SMS
				return TRUE
			else
				to_chat(usr, span_notice("В купюроприёмнике пусто, вносить нечего."))
				return TRUE

/obj/machinery/atm/proc/dispense_cash(amount, mob/user)
	if(logged_account.account_balance < amount)
		to_chat(usr, span_notice("Недостаточно средств."))
		return
	var/amount_drawn = 0
	while(amount > 0)
		var/drop_amount = min(amount, 1000)
		if(drop_amount > total_stored_cash)
			to_chat(user, span_notice("В [declent_ru(PREPOSITIONAL)] закончились наличные."))
			break
		var/obj/item/stack/dollar/cash = new(loc, drop_amount)
		to_chat(user, span_notice("Вы снимаете [drop_amount] [MONEY_NAME_AUTOPURAL(drop_amount)]."))
		try_put_in_hand(cash, user)
		amount -= drop_amount
		total_stored_cash -= drop_amount
		amount_drawn += drop_amount
	logged_account.adjust_money(-amount_drawn, "Банкомат: снятие наличных")
	//CRIMSON GRID EDIT - PC
	if(amount_drawn)
		SEND_SIGNAL(src, COMSIG_ATM_WITHDRAW, amount_drawn)
		user?.log_message("withdrew $[amount_drawn] from the bank account of [logged_account.account_holder] (#[logged_account.account_id]) at [src]", LOG_ECON) // CORVAX EDIT ADD
		logged_account.sms_withdrawal(amount_drawn, src) // CORVAX EDIT ADD - BANK_SMS
	//CRIMSON GRID EDIT END - PC

/obj/machinery/atm/proc/dump_cash()	// CORVAX EDITED
	var/drop_total = round(total_stored_cash * 0.1)
	total_stored_cash = 0

	while(drop_total > 0)
		var/drop_amount = min(drop_total, 1000)
		new /obj/item/stack/dollar(loc, drop_amount)
		drop_total -= drop_amount

/obj/item/circuitboard/machine/atm
	name = "\improper ATM Machine"
	greyscale_colors = CIRCUIT_COLOR_GENERIC
	build_path = /obj/machinery/atm
	req_components = list(
		/obj/item/stack/sheet/glass = 1,
		/datum/stock_part/servo = 2,
	)


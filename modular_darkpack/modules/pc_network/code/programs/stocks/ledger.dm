/datum/pc_program/ledger
	name = "Финансы сети"
	icon_state = "landmark"
	tgui_id = "PcLedger"

/datum/pc_program/ledger/proc/can_manage(mob/user, datum/pc_network/net)
	if(!user || !net)
		return FALSE
	return net.has_access(user.real_name, PC_NETWORK_USER)

/datum/pc_program/ledger/ui_data(mob/user)
	var/list/data = list()
	var/datum/bank_account/acc = computer.get_logged_account()
	if(!acc)
		data["error"] = "Нет активного счёта."
		return data

	var/datum/pc_network/net = computer.current_network
	var/datum/pc_treasury/T = net?.treasury
	data["holder"] = acc.account_holder
	data["network_name"] = net?.name || "Нет сети"
	data["available"] = !!T
	if(!T)
		return data

	data["can_manage"] = can_manage(user, net)
	data["treasury_balance"] = T.account?.account_balance || 0
	data["owed"] = T.owed
	data["network_rate"] = LENDING_NETWORK_RATE
	data["interest_minutes"] = LENDING_INTEREST_FIRES
	data["min_rate"] = LENDING_MIN_RATE
	data["max_rate"] = LENDING_MAX_RATE

	var/list/w = T.wealth()
	data["wealth"] = w
	data["credit_limit"] = max(0, round(w["total"] - T.owed))
	data["last_scan_ago"] = w["last_scan"] ? round((world.time - w["last_scan"]) / 10) : null

	var/list/atms_out = list()
	for(var/obj/machinery/atm/A as anything in T.get_atms())
		var/area/atm_area = get_area(A)
		atms_out += list(list("ref" = REF(A), "name" = A.name, "area" = atm_area ? atm_area.name : "Неизвестно", "cash" = A.total_stored_cash))
	data["atms"] = atms_out

	data["pending"] = T.get_pending()

	var/list/loans_out = list()
	for(var/datum/pc_loan/L as anything in T.loans)
		loans_out += list(list(
			"account_id" = L.borrower_id,
			"holder" = L.holder,
			"principal" = L.principal,
			"owed" = L.owed,
			"rate" = L.rate,
			"age" = round((world.time - L.issued_at) / 10),
			"card_published" = T.card_valid(L.borrower_id),
		))
	data["loans"] = loans_out
	return data

/datum/pc_program/ledger/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	var/datum/bank_account/acc = computer.get_logged_account()
	if(!acc)
		return FALSE
	var/datum/pc_network/net = computer.current_network
	var/datum/pc_treasury/T = net?.treasury
	var/mob/user = ui?.user
	if(!T)
		return FALSE
	if(!can_manage(user, net))
		if(user)
			to_chat(user, span_warning("У вас нет прав на распоряжение средствами сети."))
		return FALSE

	var/amount = round(text2num(params["amount"]))

	switch(action)
		if("scan")
			var/count = T.rescan_all()
			if(user)
				var/text = count ? "Обновлено сканеров — [count]." : "К сети не подключены сканеры помещений."
				to_chat(user, span_notice(text))
			return TRUE

		if("borrow")
			var/ok = T.borrow(amount)
			if(ok) // CORVAX EDIT ADD
				user?.log_message("borrowed $[amount] into the treasury of [net.name]", LOG_ECON) // CORVAX EDIT ADD
			if(!ok && user)
				to_chat(user, span_warning("Превышен лимит кредитной линии."))
			return ok

		if("repay")
			var/paid = T.repay(amount)
			if(!paid && user)
				to_chat(user, span_warning("Казна пуста или долг уже погашен."))
			return !!paid

		if("fill_atm", "drain_atm")
			var/atom/A = net.resolve_device(params["ref"])
			if(!istype(A, /obj/machinery/atm))
				return FALSE
			var/obj/machinery/atm/atm = A
			var/moved = action == "fill_atm" ? T.fill_atm(atm, amount) : T.drain_atm(atm, amount)
			if(moved) // CORVAX EDIT ADD
				user?.log_message("[action == "fill_atm" ? "sent" : "collected"] $[moved] [action == "fill_atm" ? "to" : "from"] [atm] [loc_name(atm)] via the treasury of [net.name]", LOG_ECON) // CORVAX EDIT ADD
			if(user)
				if(moved)
					to_chat(user, span_notice("[action == "fill_atm" ? "Внесено" : "Получено"] [moved] [MONEY_NAME] [action == "fill_atm" ? "в" : "из"] [atm.name]."))
				else
					to_chat(user, span_warning("Не удалось выполнить перевод."))
			return !!moved

		if("issue_loan")
			var/error = T.issue_loan(params["account_id"], amount, text2num(params["rate"]))
			if(!error) // CORVAX EDIT ADD
				user?.log_message("issued a $[amount] loan to account #[params["account_id"]] from the treasury of [net.name]", LOG_ECON) // CORVAX EDIT ADD
			if(user)
				if(error)
					to_chat(user, span_warning(error))
				else
					to_chat(user, span_notice("Заём выдан."))
			return !error

		if("collect")
			var/got = T.collect(params["account_id"], amount)
			if(got) // CORVAX EDIT ADD
				user?.log_message("collected $[got] of loan from account #[params["account_id"]] into the treasury of [net.name]", LOG_ECON) // CORVAX EDIT ADD
			if(user)
				if(got)
					to_chat(user, span_notice("Взыскано [got] [MONEY_NAME]."))
				else
					to_chat(user, span_warning("Ничего не взыскано. Проверьте регистрацию карты, наличие долга и баланс счёта."))
			return !!got

		if("forgive")
			var/datum/pc_loan/L = T.get_loan_for(params["account_id"])
			if(!L)
				return FALSE
			T.close_loan(L)
			user?.log_message("forgave the loan of account #[params["account_id"]] in the treasury of [net.name]", LOG_ECON) // CORVAX EDIT ADD
			return TRUE
	return FALSE

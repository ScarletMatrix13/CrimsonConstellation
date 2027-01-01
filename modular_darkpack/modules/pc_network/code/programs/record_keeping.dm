/datum/pc_program/records
	name = "Записи"
	icon_state = "folder"
	tgui_id = "PcRecords"

/datum/pc_program/records/ui_data(mob/user)
	var/list/data = list()
	var/datum/pc_network/net = computer.current_network
	var/login = computer.login_name || "anonymous"

	data["records"] = list()
	var/role = net ? net.get_user_role(login) : PC_NETWORK_USER
	data["current_role"] = role
	data["role_hierarchy"] = net ? net.role_hierarchy : list(PC_NETWORK_MASTER, PC_NETWORK_ADMIN, PC_NETWORK_USER, PC_NETWORK_GUEST)
	data["can_admin"] = net ? net.has_access(login, PC_NETWORK_ADMIN) : TRUE

	if(net)
		for(var/id in net.records)
			var/datum/pc_record/R = net.records[id]
			data["records"] += list(list(
				"id" = R.id,
				"title" = R.title,
				"author" = R.author,
				"body" = R.body,
				"access" = R.access_level,
				"time" = R.timestamp
			))
	return data

/datum/pc_program/records/ui_act(action, list/params, datum/tgui/ui)
	. = ..()
	var/datum/pc_network/net = computer.current_network
	if(!net)
		return FALSE

	var/login = computer.login_name || "anonymous"

	switch(action)
		if("create")
			if(!net.has_access(login, "User"))
				to_chat(usr, span_warning("У вас нет прав на создание записей."))
				return FALSE

			var/datum/pc_record/R = new
			R.id = "[world.time]-[rand(1000,9999)]"
			R.title = params["title"]
			R.body = params["body"]
			R.author = login
			R.timestamp = time_to_twelve_hour()
			R.access_level = params["access"] || PC_NETWORK_USER
			net.records[R.id] = R
			usr.log_message("created network record '[R.title]' on [net.name] as [login]: [R.body]", LOG_GAME) // CORVAX EDIT ADD
			return TRUE

		if("delete")
			if(!net.has_access(login, PC_NETWORK_ADMIN))
				to_chat(usr, span_warning("Удалять записи может только администратор сети."))
				return FALSE

			var/datum/pc_record/deleted_record = net.records[params["id"]] // CORVAX EDIT ADD
			usr.log_message("deleted network record '[deleted_record?.title]' on [net.name] as [login]", LOG_GAME) // CORVAX EDIT ADD
			net.records -= params["id"]
			return TRUE

	return FALSE

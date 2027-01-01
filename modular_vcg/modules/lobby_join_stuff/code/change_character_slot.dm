/datum/preferences/proc/GetHighestJobPreference()
	for(var/job in job_preferences)
		if(job_preferences[job] == JP_HIGH)
			return job

GAME_VERB_DESC(/client, change_character_slot, "Сменить слот персонажа", "Меняет активный слот персонажа. То же самое, что выбрать нужный слот в меню настройки персонажа.", "OOC")
	var/list/characters = prefs.create_character_profiles()
	var/list/options = list()
	var/current_slot

	for(var/i = 1 to length(characters))
		var/name = characters[i]
		if (isnull(name))
			continue

		if(prefs.default_slot == i)
			current_slot = name

		options[name] = i

	if(!length(options))
		to_chat(src, span_warning("У вас нет персонажей."))
		return

	var/choice = tgui_input_list(src, "Выберите слот персонажа", "Смена слота персонажа", options, current_slot)

	if(!choice)
		return

	var/slot = options[choice]
	// CORVAX EDIT ADD START - The active character can change while the list is open.
	if(!prefs.can_change_character_slot(mob) || !prefs.has_character_in_slot(slot))
		return
	// CORVAX EDIT ADD END
	prefs.save_character()
	prefs.switch_to_slot(slot)
	prefs.update_static_data(mob, always_instant = TRUE) // CORVAX EDIT ADD - Preferences do not auto-update.
	to_chat(src, span_notice("Выбран персонаж '[choice]'"))

/datum/latejoin_menu/ui_data(mob/user)
	. = ..()
	.["selected_character"] = user.client?.prefs?.read_preference(/datum/preference/name/real_name)

/datum/latejoin_menu/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return TRUE
	switch(action)
		if("change_slot")
			ui.user.client.change_character_slot()
			return TRUE

/mob/dead/get_status_tab_items()
	. = ..()
	if(client?.prefs)
		. += "Выбранный персонаж: [client.prefs.read_preference(/datum/preference/name/real_name)]"
		. += ""

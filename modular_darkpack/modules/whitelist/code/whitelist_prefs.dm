/datum/preferences
	var/list/player_whitelists

/// Assoc list of id by whitelist state.
/datum/preferences/proc/get_player_whitelists()
	RETURN_TYPE(/alist)
	if(isnull(player_whitelists))
		player_whitelists = get_default_player_whitelists().Copy()
	return player_whitelists


/// returns a flat list of true entires.
/datum/preferences/proc/get_all_whitelisted_entries()
	RETURN_TYPE(/list)
	var/list/flat_list = list()
	var/list/alist/pref_whitelist = get_player_whitelists()
	for(var/key, bool in pref_whitelist)
		if(bool)
			flat_list += key
	return flat_list

/datum/preferences/proc/has_whitelist(whitelist_id)
	return get_player_whitelists()[whitelist_id]

/datum/preferences/proc/grant_whitelist(whitelist_id)
	var/list/wl = get_player_whitelists()
	if(wl[whitelist_id])
		return
	wl[whitelist_id] = TRUE
	SStgui.update_uis(src)

/datum/preferences/proc/revoke_whitelist(whitelist_id)
	if(whitelist_id == SPLAT_NONE) // as funny as it would be, this should probably be protected
		return
	var/list/wl = get_player_whitelists()
	if(!wl[whitelist_id])
		return
	wl[whitelist_id] = FALSE
	if(whitelist_id == WHITELIST_TRUSTED)
		// Trusted belongs to the account. Other slots must use their own clan, age and generation.
		for(var/slot in 1 to max_save_slots)
			var/list/saved = savefile.get_entry("character[slot]")
			if(islist(saved))
				saved["restore_discipline_limits"] = TRUE
		restore_discipline_limits()
	// Preferences have autoupdate disabled. Send the final sheet after trimming it.
	SStgui.update_uis(src)

/datum/preferences/proc/restore_discipline_limits()
	var/list/saved = savefile.get_entry("character[default_slot]")
	var/splat = read_preference(/datum/preference/choiced/splats)
	// A failed playtime lookup must not leave the current character with Trusted powers.
	// Defer destructive edits only when the provisional values conflict with a saved sheet.
	if(ispath(splat, /datum/splat/vampire/kindred) && CONFIG_GET(flag/use_exp_tracking) && !(EXP_TYPE_KINDRED in exp))
		var/saved_generation = saved?["generation"]
		var/saved_age = saved?["immortal_age"]
		if(!isnull(saved_generation) && text2num("[saved_generation]") != read_preference(/datum/preference/numeric/generation))
			return
		if(!isnull(saved_age) && text2num("[saved_age]") != read_preference(/datum/preference/numeric/immortal_age))
			return
	if(islist(saved))
		saved -= "restore_discipline_limits"
	if(!ispath(splat, /datum/splat/vampire) || has_whitelist(WHITELIST_TRUSTED))
		return
	var/list/previous = active_disciplines.Copy()
	reconcile_disciplines_for_generation(read_preference(/datum/preference/numeric/generation), TRUE)
	var/datum/preference_middleware/disciplines/editor = locate() in middleware
	editor.on_disciplines_changed()
	save_character()

	// Only touch this character's powers. Other bodies and round-only powers are unrelated.
	var/mob/living/carbon/human/character = parent?.mob
	if(!istype(character) || character.mind?.original_character_slot_index != default_slot || character.mind.original_character?.resolve() != character)
		return
	for(var/key in previous)
		if(!(key in active_disciplines))
			character.remove_st_power(text2path(key))
		else
			character.change_st_power_level(text2path(key), get_known_discipline_level(key))
	character.reconcile_discipline_powers()

/datum/preference_middleware/disciplines/get_ui_data(mob/user)
	var/list/data = ..()
	var/datum/preferences/prefs = user?.client?.prefs
	var/list/player_wl
	if(prefs)
		player_wl = prefs.get_all_whitelisted_entries()
	data["player_whitelists"] = player_wl ? player_wl.Copy() : list()
	return data

/datum/admin_preference_editor/proc/get_whitelist_definitions()
	var/alist/defaults = get_default_player_whitelists()
	var/list/defs = list()

	defs[SPLAT_NONE] = list(
		"name" = "Human",
		"description" = "Access to play as a human.",
		"category" = "splat",
		"is_default" = defaults[SPLAT_NONE],
	)
	for(var/splat_id in get_selectable_splats())
		var/splat_type = GLOB.splat_list[splat_id]
		var/datum/splat/splat = GLOB.splat_prototypes[splat_type]

		defs[splat_id] = list(
			"name" = splat.name,
			"description" = "Access to play as a [splat.name].",
			"category" = "splat",
			"is_default" = defaults[splat_id],
		)

	defs[WHITELIST_TRUSTED] = list(
		"name" = "Trusted",
		"description" = "Bypasses discipline sheet limits, and allows them to be a lower generation kindred.",
		"category" = "access",
		"is_default" = defaults[WHITELIST_TRUSTED],
	)
	defs[WHITELIST_TIMELIMITS] = list(
		"name" = "Bypass Time Requirements",
		"description" = "Bypasses time requierments for jobs.",
		"category" = "access",
		"is_default" = defaults[WHITELIST_TIMELIMITS],
	)


	for(var/clan_name in GLOB.vampire_clan_list)
		var/datum/subsplat/vampire_clan/clan = get_vampire_clan(clan_name)
		if(!clan)
			continue
		defs[clan.id] = list(
			"name" = clan.name,
			"description" = "Access to play [clan.name] without requiring trusted whitelist",
			"category" = "clan",
			"is_default" = defaults[clan.id]
		)

	return defs

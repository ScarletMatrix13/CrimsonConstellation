/datum/admin_preference_editor
	var/target_ckey = ""
	var/selected_slot = 0
	var/datum/preferences/target_prefs = null
	var/loaded_offline = FALSE
	var/not_found = FALSE
	var/static/list/discipline_cache = null

/datum/admin_preference_editor/Destroy()
	if(loaded_offline)
		QDEL_NULL(target_prefs)
	target_prefs = null
	return ..()

/datum/admin_preference_editor/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AdminPreferenceEditor")
		ui.open()

/datum/admin_preference_editor/ui_state(mob/user)
	return ADMIN_STATE(R_ADMIN)

/datum/admin_preference_editor/ui_data(mob/user)
	var/list/data = list()
	data["target_ckey"] = target_ckey
	data["selected_slot"] = selected_slot
	data["not_found"] = not_found
	data["is_trusted"] = target_prefs?.has_whitelist(WHITELIST_TRUSTED) || FALSE
	data["discipline_unlimited"] = FALSE
	data["character_slots"] = list()
	data["discipline_levels"] = list()
	data["learned_disciplines"] = list()
	data["active_disciplines"] = list()
	data["clan_disciplines"] = list()
	data["disciplines"] = build_discipline_cache()
	data["discipline_validation"] = null
	data["character_name"] = null
	data["character_age"] = null
	data["immortal_age"] = null
	data["max_immortal_age"] = null // CORVAX EDIT ADD
	data["clan_name"] = null
	data["splat_name"] = null
	data["generation"] = null
	data["generation_info"] = null
	data["admin_generation_floor"] = target_prefs?.admin_generation_floor // CORVAX EDIT ADD
	data["player_min_generation"] = target_prefs ? get_player_min_generation(target_prefs) : null // CORVAX EDIT ADD
	data["lowest_generation_limit"] = LOWEST_GENERATION_LIMIT // CORVAX EDIT ADD
	data["highest_generation_limit"] = HIGHEST_GENERATION_LIMIT // CORVAX EDIT ADD
	data["flavor_text"] = null
	data["headshot"] = null
	// CORVAX EDIT ADD START
	data["max_immortal_age"] = null // CORVAX EDIT ADD
	data["admin_generation_floor"] = target_prefs?.admin_generation_floor // CORVAX EDIT ADD
	data["player_min_generation"] = target_prefs ? get_player_min_generation(target_prefs) : null // CORVAX EDIT ADD
	data["lowest_generation_limit"] = LOWEST_GENERATION_LIMIT // CORVAX EDIT ADD
	data["highest_generation_limit"] = HIGHEST_GENERATION_LIMIT // CORVAX EDIT ADD
	data["generation_locked"] = target_prefs?.is_generation_locked() || FALSE
	data["diablerist_locked"] = target_prefs?.is_diablerist_locked() || FALSE
	data["admin_generation_lock_round"] = !isnull(target_prefs?.admin_generation_lock_round)
	data["admin_generation_lock_forever"] = target_prefs?.read_preference(/datum/preference/toggle/admin_generation_lock_forever) || FALSE
	data["diablerie_generation_locked"] = target_prefs?.read_preference(/datum/preference/toggle/diablerie_generation_locked) || FALSE
	data["diablerie_locked"] = target_prefs?.read_preference(/datum/preference/toggle/diablerie_locked) || FALSE
	// CORVAX EDIT END

	var/list/connected = list()
	var/list/invalid_ckeys = list()
	var/list/trusted_ckeys = list()
	for(var/ckey in GLOB.directory)
		var/client/C = GLOB.directory[ckey]
		if(!C || !C.mob)
			continue
		connected += ckey
		if(C.prefs?.has_whitelist(WHITELIST_TRUSTED))
			trusted_ckeys += ckey
		if(ishuman(C.mob))
			var/list/validation = validate_mob_sheet(C.mob)
			if(validation && !validation["valid"])
				invalid_ckeys += ckey
	data["connected_ckeys"] = connected
	data["invalid_ckeys"] = invalid_ckeys
	data["trusted_ckeys"] = trusted_ckeys

	if(target_prefs)
		var/list/profiles = target_prefs.create_character_profiles()
		for(var/i in 1 to target_prefs.max_save_slots)
			if(profiles[i])
				data["character_slots"] += list(list("slot" = i, "name" = profiles[i]))

		if(selected_slot > 0)
			data["character_name"] = target_prefs.read_preference(/datum/preference/name/real_name)
			data["character_age"] = target_prefs.read_preference(/datum/preference/numeric/age)
			data["flavor_text"] = target_prefs.read_preference(/datum/preference/text/flavor_text)
			var/headshot = target_prefs.read_preference(/datum/preference/text/headshot) // CORVAX EDIT CHANGE - SAFE_IMAGE_URLS. ORIGINAL: data["headshot"] = target_prefs.read_preference(/datum/preference/text/headshot)
			data["headshot"] = is_safe_image_url(headshot) ? headshot : null // CORVAX EDIT ADD - SAFE_IMAGE_URLS

			var/splat_path = target_prefs.read_preference(/datum/preference/choiced/splats)
			data["discipline_unlimited"] = target_prefs.has_unlimited_disciplines(splat_path)
			if(ispath(splat_path, /datum/splat))
				var/datum/splat/splat_proto = GLOB.splat_prototypes[splat_path]
				data["splat_name"] = splat_proto?.name
			else
				data["splat_name"] = "Human"

			var/list/clan_discs = list()
			for(var/disc_path in target_prefs.discipline_levels)
				data["discipline_levels"]["[disc_path]"] = target_prefs.discipline_levels[disc_path]
			data["learned_disciplines"] = target_prefs.learned_disciplines.Copy()
			data["active_disciplines"] = target_prefs.active_disciplines.Copy()

			var/gen_value = target_prefs.read_preference(/datum/preference/numeric/generation)
			var/is_ghoul = ispath(splat_path, /datum/splat/vampire/ghoul)
			var/list/validation_levels = target_prefs.get_known_discipline_levels()
			var/clan_value = target_prefs.read_preference(/datum/preference/choiced/subsplat/vampire_clan)
			if(target_prefs.is_thin_blood_character())
				clan_value = /datum/subsplat/vampire_clan/caitiff
			if(clan_value)
				var/datum/subsplat/vampire_clan/clan_datum = get_vampire_clan(clan_value)
				if(clan_datum)
					data["clan_name"] = clan_datum.name
					for(var/disc_type in clan_datum.clan_disciplines)
						if(ispath(disc_type, /datum/discipline))
							var/disc_str = "[disc_type]"
							data["clan_disciplines"] += disc_str
							clan_discs += disc_str

			data["discipline_validation"] = validate_discipline_sheet(
				validation_levels,
				clan_discs,
				target_prefs.has_unlimited_disciplines(splat_path),
				FALSE,
				is_ghoul ? 3 : get_max_discipline_count(gen_value)
			)
			// CORVAX EDIT START
			// A ghoul may have a saved Kindred generation. Never use it to describe the ghoul.
			if(is_ghoul)
				data["generation_info"] = list("title" = "Гуль", "discipline_cap" = 1, "discipline_count_cap" = 3)
			else if(ispath(splat_path, /datum/splat/vampire/kindred) && isnum(gen_value))
				data["generation"] = gen_value
				data["generation_info"] = get_generation_info(gen_value)
				data["immortal_age"] = target_prefs.read_preference(/datum/preference/numeric/immortal_age)
				data["max_immortal_age"] = get_max_immortal_age_for_generation(gen_value)
			// CORVAX EDIT END

	var/splat_path = target_prefs?.read_preference(/datum/preference/choiced/splats)
	if(!ispath(splat_path, /datum/splat/vampire))
		data["clan_name"] = null
		data["clan_disciplines"] = list()

	var/client/target_client = GLOB.directory[target_ckey]
	// if they have a value for screen_maps, they are in the character creator.
	// an admin shouldnt be editing the same slot at the same time or it will risk wiping the slot
	data["is_editing_character"] = target_client && length(target_client.screen_maps) > 0
	var/list/target_wl
	if(target_prefs)
		target_wl = target_prefs.get_all_whitelisted_entries()

	data["player_whitelists"] = target_wl || list()
	data["whitelist_definitions"] = get_whitelist_definitions()

	return data

/datum/admin_preference_editor/proc/build_discipline_cache()
	if(discipline_cache)
		return discipline_cache

	discipline_cache = list()
	for(var/discipline_type in subtypesof(/datum/discipline))
		var/max_level = get_selectable_discipline_level(discipline_type)
		if(!max_level)
			continue
		var/datum/discipline/discipline = new discipline_type
		var/list/disc_data = list()
		disc_data["name"] = discipline.name
		disc_data["desc"] = discipline.desc
		disc_data["max_level"] = max_level
		disc_data["rarity"] = (discipline_type in GLOB.rare_discipline_types) ? "rare" : "common"
		disc_data["icon"] = initial(discipline.icon)
		disc_data["icon_state"] = discipline.icon_state
		discipline_cache["[discipline_type]"] = disc_data
		qdel(discipline)

	return discipline_cache

/// Admin-assigned dots use the same editable allocation as ordinary starting dots.
/datum/preferences/proc/set_admin_discipline(disc_path, new_level)
	var/splat = read_preference(/datum/preference/choiced/splats)
	if(!ispath(splat, /datum/splat/vampire) || !istext(disc_path) || !isnum(new_level) || new_level < 0 || new_level != round(new_level))
		return FALSE
	var/intrinsic = get_selectable_discipline_level(text2path(disc_path))
	if(!intrinsic || new_level > intrinsic)
		return FALSE
	if(new_level)
		if(!has_unlimited_disciplines(splat))
			var/is_ghoul = ispath(splat, /datum/splat/vampire/ghoul)
			var/generation = read_preference(/datum/preference/numeric/generation)
			if(new_level > (is_ghoul ? 1 : get_max_discipline_level(generation)) || !has_discipline_slot(disc_path, is_ghoul ? 3 : get_max_discipline_count(generation)))
				return FALSE
		clear_trusted_discipline_archive(disc_path)
		// Mark admin-granted Disciplines as stored knowledge at every generation,
		// without replacing any level the character has actually learned.
		if(isnull(learned_disciplines[disc_path]))
			learned_disciplines[disc_path] = 0
	else
		clear_trusted_discipline_archive(disc_path)
		learned_disciplines -= disc_path
	if(new_level)
		discipline_levels[disc_path] = new_level
		active_disciplines[disc_path] = TRUE
	else
		discipline_levels -= disc_path
		active_disciplines -= disc_path
	generation_disabled_disciplines -= disc_path
	discipline_state_initialized = TRUE
	return TRUE

/datum/admin_preference_editor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/can_edit_generation = target_prefs && selected_slot && selected_slot == target_prefs.default_slot && ispath(target_prefs.read_preference(/datum/preference/choiced/splats), /datum/splat/vampire/kindred)
	switch(action)
		if("search_ckey")
			var/search = params["ckey"]
			if(!search)
				return FALSE
			search = ckey(search)
			not_found = !load_target(search)
			log_admin_private("[key_name_admin(ui.user)] searched for [search] in the discipline UI.")
			return TRUE

		if("select_slot")
			if(!target_prefs)
				return FALSE
			var/slot = round(text2num(params["slot"]))
			if(!slot)
				return FALSE
			slot = clamp(slot, 1, target_prefs.max_save_slots)
			target_prefs.load_character(slot)
			target_prefs.default_slot = slot
			selected_slot = slot
			return TRUE

		if("set_discipline_level")
			if(!target_prefs || !selected_slot || selected_slot != target_prefs.default_slot)
				return FALSE
			var/disc_path = params["discipline"]
			var/new_level = text2num(params["level"])
			if(!disc_path || isnull(new_level))
				return FALSE
			new_level = round(new_level)
			if(new_level < 0 || new_level > 10)
				return FALSE
			if(!target_prefs.set_admin_discipline(disc_path, new_level))
				to_chat(ui.user, span_warning("Проверьте доступность дисциплины, её уровень и свободное место в хранилище."))
				return FALSE
			var/client/target_client = GLOB.directory[target_ckey]
			if(ishuman(target_client?.mob) && target_client.mob.mind?.original_character_slot_index == selected_slot && target_client.mob.mind.original_character?.resolve() == target_client.mob)
				var/mob/living/carbon/human/target_mob = target_client.mob
				var/discipline_path = text2path(disc_path)
				if(new_level == 0)
					target_mob.remove_st_power(discipline_path) // admins can explicitly remove startup and learned knowledge
				else if(!target_mob.change_st_power_level(discipline_path, new_level))
					target_mob.give_st_power(discipline_path, new_level) // and add them immediately, too
			var/character_name = target_prefs.read_preference(/datum/preference/name/real_name)
			target_prefs.save_character()
			message_admins("[key_name_admin(ui.user)] set [html_encode(disc_path)] to level [new_level] for [ADMIN_LOOKUPFLW(target_ckey)]'s character [character_name]).")
			log_admin("[key_name_admin(ui.user)] set [disc_path] to level [new_level] for [ADMIN_LOOKUPFLW(target_ckey)]'s character [character_name]).")
			return TRUE

		if("set_generation")
			if(!can_edit_generation)
				return FALSE
			var/new_gen = round(text2num(params["generation"]))
			if(!isnum(new_gen))
				return FALSE
			new_gen = clamp(new_gen, LOWEST_GENERATION_LIMIT, HIGHEST_GENERATION_LIMIT)
			var/save_data = target_prefs.get_save_data_for_savefile_identifier(PREFERENCE_CHARACTER)
			if(save_data)
				save_data["generation"] = new_gen
			target_prefs.value_cache[/datum/preference/numeric/generation] = new_gen
			target_prefs.update_generation_discipline_side_effects(new_gen)
			// CORVAX EDIT START
			target_prefs.admin_generation_floor = new_gen
			target_prefs.clamp_immortal_age_to_generation(new_gen)
			// CORVAX EDIT END
			var/client/target_client = GLOB.directory[target_ckey]
			if(target_client?.mob && ishuman(target_client.mob))
				var/mob/living/carbon/human/target_mob = target_client.mob
				get_kindred_splat(target_mob)?.set_generation(new_gen)
				target_mob.set_clan(target_prefs.read_preference(/datum/preference/choiced/subsplat/vampire_clan))
			var/character_name = target_prefs.read_preference(/datum/preference/name/real_name)
			target_prefs.save_character()
			message_admins("[key_name_admin(ui.user)] set [ADMIN_LOOKUPFLW(target_ckey)]'s character [character_name] to generation [new_gen]).")
			log_admin("[key_name_admin(ui.user)] set [ADMIN_LOOKUPFLW(target_ckey)]'s character [character_name] to generation [new_gen]).")
			return TRUE

		// CORVAX EDIT START
		if("set_generation_floor")
			if(!can_edit_generation)
				return FALSE
			var/new_floor = round(text2num(params["floor"]))
			if(!isnum(new_floor))
				return FALSE
			new_floor = clamp(new_floor, LOWEST_GENERATION_LIMIT, HIGHEST_GENERATION_LIMIT)
			target_prefs.admin_generation_floor = new_floor
			target_prefs.clamp_immortal_age_to_generation(new_floor)
			target_prefs.save_character()
			message_admins("[key_name_admin(ui.user)] set generation floor [new_floor] for [ADMIN_LOOKUPFLW(target_ckey)] (this round only).")
			log_admin("[key_name_admin(ui.user)] set generation floor [new_floor] for [ADMIN_LOOKUPFLW(target_ckey)] (this round only).")
			return TRUE

		if("clear_generation_floor")
			if(!can_edit_generation)
				return FALSE
			target_prefs.admin_generation_floor = null
			target_prefs.save_character()
			message_admins("[key_name_admin(ui.user)] cleared generation floor for [ADMIN_LOOKUPFLW(target_ckey)].")
			log_admin("[key_name_admin(ui.user)] cleared generation floor for [ADMIN_LOOKUPFLW(target_ckey)].")
			return TRUE

		if("lock_generation_round")
			if(!can_edit_generation)
				return FALSE
			target_prefs.admin_generation_lock_round = SSticker.round_start_time
			message_admins("[key_name_admin(ui.user)] locked generation for [ADMIN_LOOKUPFLW(target_ckey)] (this round only).")
			log_admin("[key_name_admin(ui.user)] locked generation for [ADMIN_LOOKUPFLW(target_ckey)] (this round only).")
			return TRUE

		if("unlock_generation_round")
			if(!can_edit_generation)
				return FALSE
			target_prefs.admin_generation_lock_round = null
			message_admins("[key_name_admin(ui.user)] unlocked round generation lock for [ADMIN_LOOKUPFLW(target_ckey)].")
			log_admin("[key_name_admin(ui.user)] unlocked round generation lock for [ADMIN_LOOKUPFLW(target_ckey)].")
			return TRUE

		if("lock_generation_forever")
			if(!can_edit_generation)
				return FALSE
			target_prefs.write_preference(GLOB.preference_entries[/datum/preference/toggle/admin_generation_lock_forever], TRUE)
			target_prefs.save_character()
			message_admins("[key_name_admin(ui.user)] PERMANENTLY locked generation for [ADMIN_LOOKUPFLW(target_ckey)].")
			log_admin("[key_name_admin(ui.user)] PERMANENTLY locked generation for [ADMIN_LOOKUPFLW(target_ckey)].")
			return TRUE

		if("unlock_generation_forever")
			if(!can_edit_generation)
				return FALSE
			target_prefs.write_preference(GLOB.preference_entries[/datum/preference/toggle/admin_generation_lock_forever], FALSE)
			target_prefs.save_character()
			message_admins("[key_name_admin(ui.user)] removed permanent generation lock for [ADMIN_LOOKUPFLW(target_ckey)].")
			log_admin("[key_name_admin(ui.user)] removed permanent generation lock for [ADMIN_LOOKUPFLW(target_ckey)].")
			return TRUE

		if("unlock_diablerie_generation")
			if(!can_edit_generation)
				return FALSE
			target_prefs.write_preference(GLOB.preference_entries[/datum/preference/toggle/diablerie_generation_locked], FALSE)
			target_prefs.save_character()
			message_admins("[key_name_admin(ui.user)] removed diablerie generation lock for [ADMIN_LOOKUPFLW(target_ckey)].")
			return TRUE

		if("unlock_diablerie_toggle")
			if(!can_edit_generation)
				return FALSE
			target_prefs.write_preference(GLOB.preference_entries[/datum/preference/toggle/diablerie_locked], FALSE)
			target_prefs.save_character()
			message_admins("[key_name_admin(ui.user)] removed diablerie toggle lock for [ADMIN_LOOKUPFLW(target_ckey)].")
			return TRUE
		// CORVAX EDIT END

		if("set_whitelist")
			if(!target_prefs)
				return FALSE
			var/whitelist_id = params["id"]
			if(!istext(whitelist_id) || !length(whitelist_id))
				return FALSE
			var/should_grant = text2num(params["grant"])
			if(should_grant)
				target_prefs.grant_whitelist(whitelist_id)
			else
				target_prefs.revoke_whitelist(whitelist_id)
			target_prefs.save_preferences()
			var/granted_revoked = should_grant ? "granted" : "revoked"
			message_admins("[key_name_admin(ui.user)] [granted_revoked] whitelist '[html_encode(whitelist_id)]' for [ADMIN_LOOKUPFLW(target_ckey)].")
			log_admin("[key_name_admin(ui.user)] [granted_revoked] whitelist '[whitelist_id]' for [ADMIN_LOOKUPFLW(target_ckey)].")
			// SSoverwatch.record_action(null, "[key_name_admin(ui.user)] [granted_revoked] whitelist '[whitelist_id]' for [ADMIN_LOOKUPFLW(target_ckey)].")
			return TRUE


// CORVAX EDIT ADD START
/datum/admin_preference_editor/proc/store_discipline_level(disc_path, new_level)
	var/list/disc_data = build_discipline_cache()[disc_path]
	if(!disc_data || new_level < 0 || new_level > disc_data["max_level"])
		return FALSE
	// The player can only put dots into listed disciplines, so a clan discipline stays listed at 0.
	if(new_level == 0 && !is_clan_discipline(disc_path))
		target_prefs.discipline_levels -= disc_path
	else
		target_prefs.discipline_levels[disc_path] = new_level
	return TRUE

/datum/admin_preference_editor/proc/is_clan_discipline(disc_path)
	var/clan_value = target_prefs.read_preference(/datum/preference/choiced/subsplat/vampire_clan)
	var/datum/subsplat/vampire_clan/clan_datum = clan_value ? get_vampire_clan(clan_value) : null
	return clan_datum && (text2path(disc_path) in clan_datum.clan_disciplines)
// CORVAX EDIT ADD END

/datum/admin_preference_editor/proc/load_target(search_ckey)
	if(loaded_offline && target_prefs)
		qdel(target_prefs)
		target_prefs = null
		loaded_offline = FALSE

	target_ckey = search_ckey
	selected_slot = 0

	var/client/found_client = GLOB.directory[search_ckey]
	if(found_client?.prefs)
		target_prefs = found_client.prefs
		loaded_offline = FALSE
		selected_slot = target_prefs.default_slot
		return TRUE
	var/prefs_path = "data/player_saves/[search_ckey[1]]/[search_ckey]/preferences.json"
	if(!fexists(prefs_path))
		return FALSE
	var/datum/client_interface/mock = new
	mock.ckey = search_ckey
	mock.key = search_ckey
	var/datum/preferences/offline_prefs = new(mock)
	offline_prefs.load_character(1)
	offline_prefs.default_slot = 1
	target_prefs = offline_prefs
	loaded_offline = TRUE
	selected_slot = 1
	return TRUE

ADMIN_VERB(admin_preference_editor, R_ADMIN, "Discipline/Preference Editor", "Edit and view a player's disciplines and preferences.", ADMIN_CATEGORY_SECOND_CITY)
	var/datum/admin_preference_editor/editor = new
	editor.ui_interact(user.mob)
	BLACKBOX_LOG_ADMIN_VERB("Discipline/Preference Editor")

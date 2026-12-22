/datum/preference/numeric/generation
	category = PREFERENCE_CATEGORY_SECONDARY_FEATURES
	savefile_key = "generation"
	savefile_identifier = PREFERENCE_CHARACTER
	priority = PREFERENCE_PRIORITY_WORLD_OF_DARKNESS
	relevant_inherent_trait = TRAIT_DRINKS_BLOOD
	minimum = LOWEST_GENERATION_LIMIT
	maximum = HIGHEST_GENERATION_LIMIT

/datum/preference/numeric/generation/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	get_kindred_splat(target)?.set_generation(value)

/proc/get_player_playtime_hours(datum/preferences/prefs)
	if(!prefs?.exp)
		return 0
	return (prefs.exp[EXP_TYPE_KINDRED] || 0) / 60

/proc/get_min_generation_from_playtime(datum/preferences/prefs)
	if(!CONFIG_GET(flag/use_exp_tracking))
		return MAX_PUBLIC_GENERATION
	return get_min_generation_for_playtime(get_player_playtime_hours(prefs))

/proc/get_min_generation_for_playtime(hours)
	if(hours >= 200) return 3
	if(hours >= 100) return 4
	if(hours >= 75) return 5
	if(hours >= 50) return 6
	if(hours >= 40) return 7
	if(hours >= 30) return 8
	if(hours >= 20) return 9
	if(hours >= 15) return 10
	if(hours >= 10) return 11
	if(hours >= 8) return 12
	if(hours >= 5) return 13
	if(hours >= 2) return 14
	return 15

/proc/get_player_min_generation(datum/preferences/prefs)
	if(!prefs)
		return HIGHEST_GENERATION_LIMIT
	var/playtime_min = get_min_generation_from_playtime(prefs)
	var/wl_min = prefs.has_whitelist(WHITELIST_TRUSTED) ? MAX_TRUSTED_GENERATION : MAX_PUBLIC_GENERATION
	var/min_gen = max(playtime_min, wl_min)
	if(!isnull(prefs.admin_generation_floor))
		min_gen = min(min_gen, prefs.admin_generation_floor)
	return min_gen

/proc/get_max_immortal_age_for_generation(gen)
	switch(gen)
		if(-INFINITY to 1)	return 15000
		if(2)				return 12000
		if(3)				return 9999
		if(4)				return 5999
		if(5)				return 4999
		if(6)				return 2999
		if(7)				return 1999
		if(8)				return 999
		if(9)				return 499
		if(10)				return 299
		if(11)				return 199
		if(12)				return 149
		if(13)				return 99
		if(14)				return 49
		if(15)				return 25
	return 10


/datum/preference/numeric/generation/create_informed_default_value(datum/preferences/preferences)
	return rand(get_player_min_generation(preferences), HIGHEST_GENERATION_LIMIT)

/datum/preference/numeric/generation/is_valid(value, datum/preferences/preferences)
	if(!isnum(value))
		return FALSE
	if(preferences?.generation_write_bypass)
		return TRUE
	if(preferences?.is_generation_locked())
		return FALSE

	if(value == get_stored_preference(preferences, type))
		return TRUE

	if(!isnull(preferences?.admin_generation_floor) && value >= preferences.admin_generation_floor)
		return TRUE

	var/min = get_player_min_generation(preferences)
	return value >= min && value <= HIGHEST_GENERATION_LIMIT

/// Cached or saved value without creating a default: read_preference on an empty slot writes a default, which calls is_valid again
/proc/get_stored_preference(datum/preferences/preferences, preference_type)
	if(isnull(preferences))
		return null
	if(preference_type in preferences.value_cache)
		return preferences.value_cache[preference_type]
	var/datum/preference/preference = GLOB.preference_entries[preference_type]
	return preference.read(preferences.get_save_data_for_savefile_identifier(preference.savefile_identifier), preferences)

/datum/preference/numeric/generation/deserialize(input, datum/preferences/preferences)
	if(istext(input))
		input = text2num(input)
	if(!isnum(input))
		input = HIGHEST_GENERATION_LIMIT
	if(preferences?.generation_write_bypass)
		return clamp(round(input), LOWEST_GENERATION_LIMIT, HIGHEST_GENERATION_LIMIT)
	if(preferences?.is_generation_locked())
		return clamp(round(input), LOWEST_GENERATION_LIMIT, HIGHEST_GENERATION_LIMIT)
	var/min = get_player_min_generation(preferences)
	return clamp(round(input), min, HIGHEST_GENERATION_LIMIT)

/datum/preference/numeric/generation/post_write(value, datum/preferences/preferences)
	. = ..()
	preferences?.clamp_immortal_age_to_generation(value)
	preferences?.update_generation_discipline_side_effects(value)
	preferences?.reconcile_freebie_points(null, value)

/datum/preferences/proc/is_thin_blood_character()
	return ispath(read_preference(/datum/preference/choiced/splats), /datum/splat/vampire/kindred) && read_preference(/datum/preference/numeric/generation) >= 15

/datum/preferences/proc/update_generation_discipline_side_effects(generation)
	if(!ispath(read_preference(/datum/preference/choiced/splats), /datum/splat/vampire/kindred))
		return
	if(generation >= 15)
		var/list/previous_active = active_disciplines.Copy()
		var/list/previous_generation_disabled = generation_disabled_disciplines.Copy()
		var/clan_preference = /datum/preference/choiced/subsplat/vampire_clan
		value_cache[clan_preference] = get_caitiff_clan_choice()
		recently_updated_keys |= clan_preference
		// A stored discipline with no taught dots is an editable admin unlock.
		var/level_cap = has_whitelist(WHITELIST_TRUSTED) ? INFINITY : get_max_discipline_level(generation)
		for(var/discipline in discipline_levels.Copy())
			var/base_level = learned_disciplines[discipline]
			if(isnull(base_level) || discipline_levels[discipline] <= base_level || discipline_levels[discipline] > level_cap)
				discipline_levels -= discipline
		active_disciplines = list()
		generation_disabled_disciplines = list()
		for(var/learned_discipline in learned_disciplines)
			if(!get_known_discipline_level(learned_discipline))
				continue
			if(learned_discipline in previous_active)
				active_disciplines[learned_discipline] = TRUE
			else if(learned_discipline in previous_generation_disabled)
				generation_disabled_disciplines[learned_discipline] = TRUE
		discipline_state_initialized = TRUE
	reconcile_disciplines_for_generation(generation)

/datum/preferences
	var/clamping_immortal_age = FALSE

/datum/preferences/proc/clamp_immortal_age_to_generation(generation = null)
	if(clamping_immortal_age)
		return
	var/datum/preference/numeric/immortal_age/age_preference = GLOB.preference_entries[/datum/preference/numeric/immortal_age]
	if(!istype(age_preference))
		return
	if(!isnum(generation))
		generation = read_preference(/datum/preference/numeric/generation)
	var/max_age = min(age_preference.maximum, get_max_immortal_age_for_generation(isnum(generation) ? generation : HIGHEST_GENERATION_LIMIT))
	clamping_immortal_age = TRUE
	var/current_age = read_preference(age_preference.type)
	clamping_immortal_age = FALSE
	if(!isnum(current_age) || current_age <= max_age)
		return
	value_cache[age_preference.type] = max_age
	recently_updated_keys |= age_preference.type

/**
 * Reconcile the freebie pool with the character's current immortal-age budget.
 * This applies only the difference between the current and previous budgets,
 * so repeated writes cannot repeatedly grant or remove the same points.
 */
/datum/preferences/proc/reconcile_freebie_points(immortal_age = null, generation = null, refresh = FALSE)
	if(!length(preference_storyteller_stats))
		return

	var/datum/st_stat/freebie/freebie_stat = preference_storyteller_stats[STAT_FREEBIE_POINTS]
	if(!freebie_stat)
		return

	var/is_kindred = ispath(read_preference(/datum/preference/choiced/splats), /datum/splat/vampire/kindred)
	if(!isnum(immortal_age))
		immortal_age = read_preference(/datum/preference/numeric/immortal_age)
	if(!isnum(generation))
		generation = read_preference(/datum/preference/numeric/generation)

	var/target_budget = is_kindred ? get_freebie_point_budget(immortal_age, generation) : 15
	if(!isnum(target_budget))
		target_budget = 15

	var/quirk_balance = 0
	for(var/quirk_name in all_quirks)
		var/datum/quirk/quirk_type = SSquirks.quirks[quirk_name]
		if(!isnull(quirk_type))
			quirk_balance -= initial(quirk_type.value)

	if(refresh || isnull(freebie_point_budget_cached))
		freebie_stat.set_points(target_budget - freebie_stat.freebie_cost_spent + quirk_balance)
	else if(target_budget == INFINITY)
		freebie_stat.set_points(INFINITY)
	else if(freebie_point_budget_cached == INFINITY)
		freebie_stat.set_points(target_budget - freebie_stat.freebie_cost_spent + quirk_balance)
	else
		freebie_stat.set_points(freebie_stat.get_points() + (target_budget - freebie_point_budget_cached))

	freebie_point_budget_cached = target_budget

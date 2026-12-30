/datum/preference_middleware/stats
	action_delegations = list(
		"increase_stat" = PROC_REF(increase_stat),
		"decrease_stat" = PROC_REF(decrease_stat),
		"increase_stat_full" = PROC_REF(increase_stat_full),
		"decrease_stat_full" = PROC_REF(decrease_stat_full),
		"reset_stats" = PROC_REF(reset_stats)
	)

/datum/preferences/proc/reconcile_immortal_age_stat_caps(immortal_age = null)
	if(!length(preference_storyteller_stats))
		return TRUE
	if(!isnum(immortal_age))
		immortal_age = read_preference(/datum/preference/numeric/immortal_age)

	var/score_cap = immortal_age >= 500 ? 10 : 5
	var/datum/st_stat/freebie/freebie_stat = preference_storyteller_stats[STAT_FREEBIE_POINTS]
	var/required_freebie_refund = 0
	for(var/stat_typepath in preference_storyteller_stats)
		var/datum/st_stat/stat = preference_storyteller_stats[stat_typepath]
		if(!stat.editable || stat.abstract_type == stat.type || initial(stat.max_score) != 5)
			continue
		for(var/spend_source in stat.score_purchase_sources)
			if(!isnum(spend_source) || spend_source < -1)
				stack_trace("Cannot reconcile elder stat cap for [stat.type]: invalid point-spend history.")
				return FALSE
		var/excess_score = max(stat.get_pure_score() - score_cap, 0)
		if(excess_score > LAZYLEN(stat.score_purchase_sources))
			stack_trace("Cannot reconcile elder stat cap for [stat.type]: missing point-spend history.")
			return FALSE
		for(var/i in 1 to excess_score)
			var/source_index = length(stat.score_purchase_sources) - i + 1
			var/spend_source = stat.score_purchase_sources[source_index]
			if(spend_source >= 0)
				required_freebie_refund += spend_source

	if(required_freebie_refund && (!freebie_stat || !freebie_stat.can_increase_freebie_points(required_freebie_refund)))
		stack_trace("Cannot reconcile elder stat cap: freebie spend history does not match the spent pool.")
		return FALSE

	var/changed_stats = FALSE
	for(var/stat_typepath in preference_storyteller_stats)
		var/datum/st_stat/stat = preference_storyteller_stats[stat_typepath]
		if(!stat.editable || stat.abstract_type == stat.type || initial(stat.max_score) != 5)
			continue
		while(stat.get_pure_score() > score_cap)
			var/source_index = length(stat.score_purchase_sources)
			var/spend_source = stat.score_purchase_sources[source_index]
			stat.score_purchase_sources.len--
			if(spend_source >= 0)
				freebie_stat.increase_freebie_points(spend_source)
			else
				var/datum/st_stat/abstract_stat = preference_storyteller_stats[stat.abstract_type]
				abstract_stat.increase_points(1)
			stat.decrease_score(1)
			changed_stats = TRUE
		if(stat.max_score != score_cap)
			stat.max_score = score_cap
			changed_stats = TRUE
	if(changed_stats)
		update_middleware_stats(preference_storyteller_stats)
	return TRUE

/datum/preference_middleware/stats/get_ui_data(mob/user)
	if(preferences.current_window != PREFERENCE_TAB_CHARACTER_PREFERENCES)
		return list()
	preferences.reconcile_immortal_age_stat_caps()
	var/list/data = list()
	data["stats"] = list()
	for(var/typepath in preferences.preference_storyteller_stats)
		var/datum/st_stat/stat = preferences.preference_storyteller_stats[typepath]
		var/list/stat_data = list()
		stat_data["name"] = stat.name
		stat_data["desc"] = stat.description
		stat_data["editable"] = stat.editable
		stat_data["category"] = stat.category
		stat_data["subcategory"] = stat.subcategory
		stat_data["max_score"] = stat.max_score
		stat_data["points"] = stat.get_points()
		stat_data["score"] = stat.get_pure_score()
		stat_data["bonus_score"] = max(stat.get_bonus_score(), 0) // Dont go below 0 as this is to display bonuses and doesnt have handling for negative bonus score atm
		stat_data["abstract_type"] = "[stat.abstract_type]"
		data["stats"]["[stat.type]"] = stat_data
	return data

/datum/preference_middleware/stats/proc/increase_stat(list/params, mob/user)
	SHOULD_NOT_SLEEP(TRUE)

	preferences.reconcile_immortal_age_stat_caps()

	var/datum/st_stat/stat_path = preferences.preference_storyteller_stats[text2path(params["stat"])]
	var/datum/st_stat/abstract_stat = preferences.preference_storyteller_stats[stat_path.abstract_type]
	var/datum/st_stat/freebie_point_stat = preferences.preference_storyteller_stats[STAT_FREEBIE_POINTS]
	var/old_value = stat_path.get_pure_score()
	var/spend_source

	if(!stat_path.can_increase_score(1)) // Have we reached the max_score of the stat?
		return FALSE // If we have, then return early.

	if((stat_path.get_pure_score() + 1) > stat_path.starting_score)
		if(abstract_stat.can_decrease_points(1)) // Can we spend points on this stat?
			abstract_stat.decrease_points(1) // Spend a point.
			spend_source = -1
		else
			if(freebie_point_stat.can_decrease_freebie_points(stat_path.freebie_point_cost)) // Can we spend freebie points instead?
				freebie_point_stat.decrease_freebie_points(stat_path.freebie_point_cost) // If we can spend freebie points, decrease them.
				spend_source = stat_path.freebie_point_cost
			else
				return FALSE // If we can't spend freebie points, then return early.

	stat_path.increase_score(1) // By this point we know we have spend either a point, or the appropriate freebie cost for this stat, and it is not max_score. So increase it by one.
	if(!isnull(spend_source))
		LAZYADD(stat_path.score_purchase_sources, spend_source)

	if(stat_path.stat_flags & AFFECTS_STATS)
		update_middleware_stats(preferences.preference_storyteller_stats)


	var/new_value = stat_path.get_pure_score()
	var/real_name = user.client.prefs.read_preference(/datum/preference/name/real_name)
	user.log_message("increased stat '[stat_path.name]' from [old_value] to [new_value] on [real_name]", LOG_STATS)
	return TRUE

/datum/preference_middleware/stats/proc/increase_stat_full(list/params, mob/user)
	SHOULD_NOT_SLEEP(TRUE)
	var/changed = FALSE
	while(increase_stat(params, user))
		changed = TRUE
	return changed

/datum/preference_middleware/stats/proc/decrease_stat_full(list/params, mob/user)
	SHOULD_NOT_SLEEP(TRUE)
	var/changed = FALSE
	while(decrease_stat(params, user))
		changed = TRUE
	return changed

/datum/preference_middleware/stats/proc/decrease_stat(list/params, mob/user)
	SHOULD_NOT_SLEEP(TRUE)

	preferences.reconcile_immortal_age_stat_caps()

	var/datum/st_stat/stat_path = preferences.preference_storyteller_stats[text2path(params["stat"])]
	var/datum/st_stat/abstract_stat = preferences.preference_storyteller_stats[stat_path.abstract_type]
	var/datum/st_stat/freebie_point_stat = preferences.preference_storyteller_stats[STAT_FREEBIE_POINTS]
	var/old_value = stat_path.get_pure_score()

	if(!stat_path.can_decrease_score(1))
		return FALSE

	if((stat_path.get_pure_score() - 1) >= stat_path.starting_score)
		if(LAZYLEN(stat_path.score_purchase_sources))
			var/source_index = length(stat_path.score_purchase_sources)
			var/spend_source = stat_path.score_purchase_sources[source_index]
			if(spend_source >= 0)
				if(!freebie_point_stat.can_increase_freebie_points(spend_source))
					return FALSE
				freebie_point_stat.increase_freebie_points(spend_source)
			else
				abstract_stat.increase_points(1)
			stat_path.score_purchase_sources.len--
		else if(freebie_point_stat.can_increase_freebie_points(stat_path.freebie_point_cost)) // Can we regain freebie points?
			freebie_point_stat.increase_freebie_points(stat_path.freebie_point_cost) // Regain freebie points.
		else
			abstract_stat.increase_points(1) // Regain a score point.

	stat_path.decrease_score(1) // By this point we know we have regained either a point, or the appropriate freebie cost for this stat, and it is not min_score. So decrease it by one.

	if(stat_path.stat_flags & AFFECTS_STATS)
		update_middleware_stats(preferences.preference_storyteller_stats)

	var/new_value = stat_path.get_pure_score()
	var/real_name = user.client.prefs.read_preference(/datum/preference/name/real_name)
	user.log_message("decreased stat '[stat_path.name]' from [old_value] to [new_value] on '[real_name]'", LOG_STATS)
	return TRUE

/datum/preference_middleware/stats/proc/reset_stats(list/params, mob/user)
	SHOULD_NOT_SLEEP(TRUE)

	var/real_name = user.client.prefs.read_preference(/datum/preference/name/real_name)
	user.log_message("reset all stats to default values on '[real_name]'", LOG_STATS)

	preferences.preference_storyteller_stats = list()
	preferences.preference_storyteller_stats = create_new_stat_prefs(preferences.preference_storyteller_stats)
	preferences.reconcile_immortal_age_stat_caps()

	var/datum/st_stat/freebie/freebie_stat = preferences.preference_storyteller_stats[STAT_FREEBIE_POINTS]
	if(freebie_stat)
		preferences.reconcile_freebie_points(refresh = TRUE)

	return TRUE

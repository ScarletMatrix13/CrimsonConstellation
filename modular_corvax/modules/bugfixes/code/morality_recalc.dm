/datum/preferences/proc/update_derived_stats()
	var/datum/st_stat/morality_path/morality/stat_morality = preference_storyteller_stats[STAT_MORALITY]
	if(!stat_morality)
		return
	var/datum/morality/path_type = read_preference(/datum/preference/choiced/vtm_morality)
	stat_morality.morality_path = GLOB.morality_paths[path_type::name]
	update_middleware_stats(preference_storyteller_stats)

/datum/preferences/load_character(slot)
	. = ..()
	update_derived_stats()

/datum/preference_middleware/morality_recalc

/datum/preference_middleware/morality_recalc/post_set_preference(mob/user, preference, value)
	if(preference == /datum/preference/choiced/vtm_morality::savefile_key)
		preferences.update_derived_stats()

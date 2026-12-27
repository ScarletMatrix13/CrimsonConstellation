/datum/preference/numeric/immortal_age
	category = PREFERENCE_CATEGORY_NON_CONTEXTUAL
	savefile_key = "immortal_age"
	savefile_identifier = PREFERENCE_CHARACTER
	priority = PREFERENCE_PRIORITY_IMMORTAL_AGE
	relevant_inherent_trait = TRAIT_UNAGING
	must_have_relevant_trait = TRUE

	minimum = 0
	maximum = 15000

/datum/preference/numeric/immortal_age/apply_to_human(mob/living/carbon/human/target, value, datum/preferences/preferences)
	target.chronological_age += value

/datum/preference/numeric/immortal_age/post_write(value, datum/preferences/preferences)
	. = ..()
	preferences?.reconcile_immortal_age_stat_caps(value)
	preferences?.reconcile_freebie_points(value)

/datum/preference/numeric/immortal_age/create_informed_default_value(datum/preferences/preferences)
	var/gen = preferences?.read_preference(/datum/preference/numeric/generation)
	var/max_age = min(maximum, get_max_immortal_age_for_generation(isnum(gen) ? gen : HIGHEST_GENERATION_LIMIT))
	return rand(minimum, max_age * 0.1)

/datum/preference/numeric/immortal_age/is_valid(value, datum/preferences/preferences)
	if(!isnum(value) || value < minimum || value > maximum)
		return FALSE

	if(value == get_stored_preference(preferences, type))
		return TRUE

	var/gen = preferences?.read_preference(/datum/preference/numeric/generation)
	var/max_age = min(maximum, get_max_immortal_age_for_generation(isnum(gen) ? gen : HIGHEST_GENERATION_LIMIT))
	return value <= max_age

/datum/preference/numeric/immortal_age/deserialize(input, datum/preferences/preferences)
	if(istext(input))
		input = text2num(input)
	if(!isnum(input))
		input = minimum
	if(ispath(preferences?.read_preference(/datum/preference/choiced/splats), /datum/splat/vampire/kindred) && CONFIG_GET(flag/use_exp_tracking) && !(EXP_TYPE_KINDRED in preferences?.exp))
		return clamp(round(input), minimum, maximum)
	var/gen = preferences?.read_preference(/datum/preference/numeric/generation)
	var/max_age = min(maximum, get_max_immortal_age_for_generation(isnum(gen) ? gen : HIGHEST_GENERATION_LIMIT))
	return clamp(round(input), minimum, max_age)

/// Return the base freebie-point budget granted by immortal age.
/proc/get_freebie_point_budget(immortal_age, generation = null)
	if(isnum(generation) && generation <= 2)
		return INFINITY

	var/points = 15

	switch(immortal_age)
		if(-INFINITY to 10)
			points = 15
		if(11 to 25)
			points = 20
		if(26 to 49)
			points = 30
		if(50 to 99)
			points = 50
		if(100 to 149)
			points = 70
		if(150 to 199)
			points = 90
		if(200 to 299)
			points = 125
		if(300 to 499)
			points = 150
		if(500 to 999)
			points = 200
		if(1000 to 1999)
			points = 250
		if(2000 to 2999)
			points = 300
		if(3000 to 4999)
			points = 400
		if(5000 to 5999)
			points = 450
		if(6000 to 11999)
			points = 500
		if(12000 to INFINITY)
			points = INFINITY

	return points


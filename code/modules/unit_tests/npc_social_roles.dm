/// AssignSocialRole uses pick(). Order and repetitions matter even when sets match.
/datum/unit_test/npc_social_roles/Run()
	var/datum/socialrole/defaults = allocate(/datum/socialrole)
	var/datum/socialrole/security = allocate(/datum/socialrole/endronsecurity)
	var/list/appearance = list("s_tones", "hair_colors", "female_hair")
	var/list/palette = list("s_tones", "hair_colors")
	var/list/role_fields = list(
		/datum/socialrole/poorfemale = appearance,
		/datum/socialrole/stripfemale = appearance,
		/datum/socialrole/usualfemale = appearance,
		/datum/socialrole/bouncer = appearance,
		/datum/socialrole/poormale = palette,
		/datum/socialrole/usualmale = palette,
		/datum/socialrole/shop = palette,
		/datum/socialrole/bandit = list("s_tones"),
		/datum/socialrole/guard = list("hair_colors"),
		/datum/socialrole/richfemale = list("hair_colors"),
		/datum/socialrole/richmale = list("hair_colors"),
	)
	var/list/endron_roles = list(/datum/socialrole/endronlabsecurity, /datum/socialrole/endronexecsecurity, /datum/socialrole/endronsecurity)
	for(var/guard_path in endron_roles)
		role_fields[guard_path] = appearance + list("male_hair", "male_facial", "neutral_phrases", "random_phrases", "help_phrases")
	var/list/seen = list()
	for(var/role_path in role_fields)
		var/datum/socialrole/role = GLOB.npc_social_roles[role_path]
		if(!role || role.type != role_path || role.parent_type != /datum/socialrole)
			return Fail("Unexpected NPC registration or parent for [role_path]", __FILE__, __LINE__)
		var/is_endron = (role_path in endron_roles)
		for(var/field in role_fields[role_path])
			var/datum/socialrole/reference = (is_endron && field != "hair_colors" && field != "female_hair") ? security : defaults
			var/list/expected = reference.vars[field]
			var/list/actual = role.vars[field]
			if(!length(expected) || length(actual) != length(expected))
				return Fail("Wrong length for [role_path].[field]", __FILE__, __LINE__)
			if(actual == expected || (actual in seen))
				return Fail("Shared mutable list for [role_path].[field]", __FILE__, __LINE__)
			seen += list(actual)
			for(var/i in 1 to length(expected))
				if(actual[i] != expected[i])
					return Fail("Wrong element [i] in [role_path].[field]", __FILE__, __LINE__)

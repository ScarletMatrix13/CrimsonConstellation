/datum/unit_test/discipline_allocation/Run()
	var/mob/dead/new_player/user = EASY_ALLOCATE()
	var/datum/preferences/prefs = new(new /datum/client_interface)
	var/datum/preference_middleware/disciplines/editor = locate() in prefs.middleware
	prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/kindred
	prefs.value_cache[/datum/preference/choiced/subsplat/vampire_clan] = "Ventrue"
	prefs.value_cache[/datum/preference/numeric/generation] = 13
	prefs.value_cache[/datum/preference/numeric/immortal_age] = 10
	var/dominate = "/datum/discipline/dominate"
	var/presence = "/datum/discipline/presence"
	var/fortitude = "/datum/discipline/fortitude"
	prefs.discipline_levels = list()
	prefs.active_disciplines = list()
	prefs.learned_disciplines = list()
	TEST_ASSERT(editor.set_discipline_level(list("discipline" = dominate, "level" = 1), user), "First dot")
	TEST_ASSERT(editor.set_discipline_level(list("discipline" = presence, "level" = 1), user), "Last dot")
	TEST_ASSERT(!editor.set_discipline_level(list("discipline" = fortitude, "level" = 1), user), "No third point")
	TEST_ASSERT(editor.set_discipline_active(list("discipline" = dominate, "active" = 0), user), "Remove the starting allocation")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 1, "A refunded starting allocation must not occupy a slot")
	TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 1, "Check refunded points and stored lessons")
	TEST_ASSERT(editor.set_discipline_level(list("discipline" = presence, "level" = 2), user), "Reallocate the freed dot immediately")
	TEST_ASSERT(editor.set_discipline_active(list("discipline" = presence, "active" = 0), user), "Refund all dots")
	TEST_ASSERT(editor.set_discipline_level(list("discipline" = fortitude, "level" = 2), user), "Spend all refunded points elsewhere")

	prefs.learned_disciplines[dominate] = 1
	prefs.active_disciplines[dominate] = TRUE
	TEST_ASSERT(editor.set_discipline_active(list("discipline" = dominate, "active" = 0), user), "Deactivate a discipline taught in play")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 2, "Inactive lessons must be retained")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_level(dominate), 1, "Check refunded points and stored lessons")
	TEST_ASSERT(editor.set_discipline_active(list("discipline" = dominate, "active" = 1), user), "Re-enable a lesson with no starting points left")
	var/list/data = editor.get_ui_data(user)
	TEST_ASSERT_EQUAL(data["known_discipline_count"], 2, "Check refunded points and stored lessons")
	TEST_ASSERT_EQUAL(data["active_discipline_count"], 2, "Check refunded points and stored lessons")
	TEST_ASSERT_EQUAL(data["discipline_points_spent"], 2, "Check refunded points and stored lessons")

	prefs.value_cache[/datum/preference/numeric/immortal_age] = 1200
	prefs.value_cache[/datum/preference/numeric/generation] = 7
	TEST_ASSERT_EQUAL(get_selectable_discipline_level(/datum/discipline/dominate), 6, "Dominate supports six dots")
	TEST_ASSERT(editor.set_discipline_level(list("discipline" = presence, "level" = 6), user), "Presence supports six dots")
	TEST_ASSERT(!editor.set_discipline_level(list("discipline" = fortitude, "level" = 6), user), "The intrinsic maximum also applies")
	prefs.value_cache[/datum/preference/numeric/generation] = 15
	TEST_ASSERT(!editor.set_discipline_level(list("discipline" = dominate, "level" = 5), user), "A cap of three cannot grant five dots")
	TEST_ASSERT(!editor.set_discipline_level(list("discipline" = "/datum/discipline/bloodheal", "level" = 1), user), "Non-selectable disciplines must be rejected")

	var/other_slot = prefs.default_slot + 1
	prefs.savefile.set_entry("character[other_slot]", list(
		"discipline_levels" = list("/datum/discipline/auspex" = 2),
		"learned_disciplines" = list("/datum/discipline/auspex" = 1, "/datum/discipline/thaumaturgy" = 1),
		"active_disciplines" = list("/datum/discipline/auspex" = TRUE),
	))
	var/list/original_sheet = prefs.get_known_discipline_levels(other_slot)
	TEST_ASSERT_EQUAL(length(original_sheet), 2, "Count stored lessons exactly once, including inactive ones")
	TEST_ASSERT_EQUAL(original_sheet["/datum/discipline/auspex"], 2, "Use the higher of the starting and learned levels")
	TEST_ASSERT_EQUAL(original_sheet["/datum/discipline/thaumaturgy"], 1, "Switching sheets must not free a lesson slot")
	TEST_ASSERT(!(presence in original_sheet), "The open slot must not contribute powers to the original character")

	prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/ghoul
	prefs.value_cache[/datum/preference/numeric/generation] = 16
	prefs.update_generation_discipline_side_effects(16)
	data = editor.get_ui_data(user)
	TEST_ASSERT_EQUAL(data["generation_discipline_cap"], 1, "Ghouls can select only one dot per discipline")
	TEST_ASSERT_EQUAL(data["generation_discipline_count_cap"], 3, "Ghouls have three slots regardless of the hidden generation value")
	TEST_ASSERT(dominate in data["clan_disciplines"], "Switching to a ghoul must not replace its clan with Caitiff")

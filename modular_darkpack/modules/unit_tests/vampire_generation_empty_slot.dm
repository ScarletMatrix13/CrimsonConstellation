/// An empty character slot gets a generation and an immortal age the player is allowed to have
/datum/unit_test/vampire_generation_empty_slot

/datum/unit_test/vampire_generation_empty_slot/Run()
	var/datum/preferences/preferences
	try
		preferences = new(new /datum/client_interface)
		preferences.savefile = new /datum/json_savefile(null)
		preferences.max_save_slots = 2
		preferences.default_slot = 1
		preferences.save_character()
		var/list/old_stats = preferences.preference_storyteller_stats
		preferences.switch_to_slot(2)
		TEST_ASSERT_EQUAL(preferences.default_slot, 2, "Select the new character on the first switch")
		TEST_ASSERT(preferences.tainted_character_profiles, "Refresh the character list on the first switch")
		var/list/new_character = preferences.savefile.get_entry("character2")
		TEST_ASSERT(new_character?["real_name"], "Save the new character's name before returning to TGUI")
		TEST_ASSERT(preferences.preference_storyteller_stats != old_stats, "Do not reuse the previous character's stats")
	catch(var/exception/error)
		TEST_FAIL("setting up an empty character slot threw: [error.name]")
		return

	var/generation = preferences.read_preference(/datum/preference/numeric/generation)
	TEST_ASSERT(isnum(generation), "an empty slot got no generation")
	TEST_ASSERT(generation >= get_player_min_generation(preferences), "an empty slot got generation [generation], below what this player may take")
	TEST_ASSERT(isnum(preferences.read_preference(/datum/preference/numeric/immortal_age)), "an empty slot got no immortal age")

/datum/unit_test/vampire_generation_slot_switch/Run()
	var/datum/preferences/prefs = new(new /datum/client_interface)
	prefs.savefile = new /datum/json_savefile(null)
	prefs.max_save_slots = 2
	prefs.default_slot = 1
	prefs.exp = list(EXP_TYPE_KINDRED = 10 * 60)
	prefs.grant_whitelist(SPLAT_KINDRED)
	var/datum/preference/generation_pref = GLOB.preference_entries[/datum/preference/numeric/generation]
	var/datum/preference/age_pref = GLOB.preference_entries[/datum/preference/numeric/immortal_age]
	prefs.save_character()
	var/list/vampire = prefs.savefile.get_entry("character1")
	vampire["splats"] = SPLAT_KINDRED
	vampire["generation"] = 12
	vampire["immortal_age"] = 149
	prefs.switch_to_slot(2)
	TEST_ASSERT(prefs.write_preference(GLOB.preference_entries[/datum/preference/choiced/splats], SPLAT_NONE), "Set the second slot to mortal")
	TEST_ASSERT(prefs.write_preference(generation_pref, 16), "Give the mortal slot a hidden generation with a 10-year cap")
	prefs.save_character()
	prefs.switch_to_slot(1)
	TEST_ASSERT_EQUAL(prefs.read_preference(age_pref.type), 149, "Use the vampire's generation, not the mortal's")
	TEST_ASSERT_EQUAL(prefs.freebie_point_budget_cached, 25, "Restore the vampire's age budget")
	TEST_ASSERT(prefs.update_preference(generation_pref, 11), "Select generation 11")
	TEST_ASSERT(prefs.update_preference(age_pref, 199), "Set the generation 11 maximum age")
	TEST_ASSERT(prefs.update_preference(generation_pref, 14), "Select generation 14")
	TEST_ASSERT_EQUAL(prefs.read_preference(age_pref.type), 49, "Clamp age immediately after changing generation")
	TEST_ASSERT_EQUAL(prefs.freebie_point_budget_cached, 20, "Recalculate the budget from the clamped age")
	prefs.save_character()
	TEST_ASSERT_EQUAL(vampire["immortal_age"], 49, "Persist the clamped age in the vampire's slot")

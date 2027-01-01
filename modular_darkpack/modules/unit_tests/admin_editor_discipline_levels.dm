/// The admin editor accepts every dot it draws and never takes a clan discipline away from the player's own menu
/datum/unit_test/admin_editor_discipline_levels

/datum/unit_test/admin_editor_discipline_levels/Run()
	var/datum/preferences/preferences = new(new /datum/client_interface)
	preferences.value_cache[/datum/preference/choiced/subsplat/vampire_clan] = /datum/subsplat/vampire_clan/ventrue::name
	preferences.discipline_levels = list()
	var/datum/admin_preference_editor/editor = allocate(/datum/admin_preference_editor)
	editor.target_prefs = preferences

	var/list/disciplines = editor.build_discipline_cache()
	for(var/disc_path in disciplines)
		var/max_level = disciplines[disc_path]["max_level"]
		TEST_ASSERT(editor.store_discipline_level(disc_path, max_level), "[disc_path] refused its own last dot, [max_level]")
		TEST_ASSERT_EQUAL(preferences.discipline_levels[disc_path], max_level, "[disc_path] was not saved")
		TEST_ASSERT(!editor.store_discipline_level(disc_path, max_level + 1), "[disc_path] accepted a dot it does not have")
		TEST_ASSERT(editor.store_discipline_level(disc_path, 0), "[disc_path] could not be cleared")

	var/list/clan_paths = list()
	for(var/clan_discipline in get_vampire_clan(/datum/subsplat/vampire_clan/ventrue).clan_disciplines)
		clan_paths += "[clan_discipline]"
	TEST_ASSERT_EQUAL(length(preferences.discipline_levels), length(clan_paths), "only the clan disciplines may stay listed at 0 dots")
	for(var/disc_path in clan_paths)
		TEST_ASSERT(disc_path in preferences.discipline_levels, "the player lost the clan discipline [disc_path]")

/// An empty character slot gets a generation and an immortal age the player is allowed to have
/datum/unit_test/vampire_generation_empty_slot

/datum/unit_test/vampire_generation_empty_slot/Run()
	var/datum/preferences/preferences
	try
		preferences = new(new /datum/client_interface)
		preferences.switch_to_slot(2)
	catch(var/exception/error)
		TEST_FAIL("setting up an empty character slot threw: [error.name]")
		return

	var/generation = preferences.read_preference(/datum/preference/numeric/generation)
	TEST_ASSERT(isnum(generation), "an empty slot got no generation")
	TEST_ASSERT(generation >= get_player_min_generation(preferences), "an empty slot got generation [generation], below what this player may take")
	TEST_ASSERT(isnum(preferences.read_preference(/datum/preference/numeric/immortal_age)), "an empty slot got no immortal age")

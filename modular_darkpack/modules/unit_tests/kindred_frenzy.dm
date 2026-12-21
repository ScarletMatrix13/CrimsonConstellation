/// A Kindred who loses control gets the hunger frenzy instead of a runtime on the frenzy message
/datum/unit_test/kindred_frenzy

/datum/unit_test/kindred_frenzy/Run()
	var/mob/living/carbon/human/consistent/vampire = EASY_ALLOCATE()
	vampire.mind_initialize()
	vampire.add_splat(/datum/splat/vampire/kindred)
	vampire.enter_frenzy_mode(source = "unit test")
	TEST_ASSERT(vampire.has_status_effect(/datum/status_effect/frenzy/vampire_hunger), "a Kindred entered frenzy without the hunger frenzy effect")

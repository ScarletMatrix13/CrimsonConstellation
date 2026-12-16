/datum/unit_test/initial_ru_names/Run()
	var/obj/structure/grille/first = EASY_ALLOCATE()
	var/obj/structure/grille/second = EASY_ALLOCATE()
	var/list/expected = ru_names_toml(initial(first.name))
	TEST_ASSERT(length(expected), "The test needs a translated item")
	TEST_ASSERT_EQUAL(json_encode(first.ru_names), json_encode(expected), "All cases and gender match the dictionary")
	first.ru_names[GENITIVE] = "changed"
	TEST_ASSERT_EQUAL(second.ru_names[GENITIVE], expected[GENITIVE], "Instances have separate declensions")
	var/list/fresh = second.initial_ru_names()
	TEST_ASSERT_EQUAL(fresh[GENITIVE], expected[GENITIVE], "The template is not shared with an instance")
	first.name = "window"
	TEST_ASSERT_EQUAL(json_encode(first.initial_ru_names()), json_encode(ru_names_toml("window")), "A custom name does not use the type's template")

/datum/unit_test/wall_frill_visibility/Run()
	var/turf/tile = run_loc_floor_bottom_left
	var/was_dense = tile.density
	tile.density = TRUE
	var/obj/effect/wall_frill/frill = EASY_ALLOCATE()
	var/datum/component/seethrough/blocked = frill.GetComponent(/datum/component/seethrough)
	tile.density = FALSE
	frill.update_seethrough()
	var/datum/component/seethrough/visible = frill.GetComponent(/datum/component/seethrough)
	var/watched = length(visible?.watched_turfs)
	frill.update_seethrough()
	var/datum/component/seethrough/repeated = frill.GetComponent(/datum/component/seethrough)
	tile.density = TRUE
	frill.update_seethrough()
	tile.density = was_dense
	TEST_ASSERT(!blocked, "Dense tiles do not need a perimeter")
	TEST_ASSERT(watched > 0, "Opening the tile enables the fade effect")
	TEST_ASSERT_EQUAL(visible, repeated, "Repeated smoothing reuses the perimeter")
	TEST_ASSERT(!length(visible.watched_turfs), "Closing the tile releases the perimeter")
	frill.update_seethrough()
	TEST_ASSERT_EQUAL(length(visible.watched_turfs), watched, "Reopening restores the same perimeter")

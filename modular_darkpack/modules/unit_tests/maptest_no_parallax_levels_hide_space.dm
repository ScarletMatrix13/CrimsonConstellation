/// Parallax only draws over space plane turfs, a level that turns it off must not have any
/datum/unit_test/maptest_no_parallax_levels_hide_space
	test_flags = UNIT_TEST_MAP_TEST
	priority = TEST_LONGER

/datum/unit_test/maptest_no_parallax_levels_hide_space/Run()
	for(var/z_level in SSmapping.levels_by_all_traits(list(ZTRAIT_STATION, ZTRAIT_NOPARALLAX)))
		for(var/turf/level_turf as anything in Z_TURFS(z_level))
			if(PLANE_TO_TRUE(level_turf.plane) == PLANE_SPACE)
				TEST_FAIL("[level_turf.type] at [AREACOORD(level_turf)] shows space on a level without parallax")
				break

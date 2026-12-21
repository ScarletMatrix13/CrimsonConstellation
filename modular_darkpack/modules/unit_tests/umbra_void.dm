/// Impassable Umbra filler holds no lighting object and no air links, walkable Umbra keeps both
/datum/unit_test/umbra_void
	var/turf/walkable_spot
	var/void_type
	var/walkable_type

/datum/unit_test/umbra_void/Run()
	walkable_spot = get_step(run_loc_floor_bottom_left, EAST)
	void_type = run_loc_floor_bottom_left.type
	walkable_type = walkable_spot.type
	allocate(/obj/minespot, walkable_spot)
	var/turf/open/void = run_loc_floor_bottom_left.ChangeTurf(/turf/open/umbra)
	var/turf/open/walkable = walkable_spot.ChangeTurf(/turf/open/umbra)
	void.immediate_calculate_adjacent_turfs()
	walkable.immediate_calculate_adjacent_turfs()

	TEST_ASSERT(!walkable.density, "an Umbra tile with a minespot is not walkable")
	TEST_ASSERT(walkable.lighting_object, "a walkable Umbra tile lost its lighting object")
	TEST_ASSERT(length(walkable.atmos_adjacent_turfs), "a walkable Umbra tile lost its air links")
	TEST_ASSERT(!void.lighting_object, "the Umbra void got a lighting object")
	TEST_ASSERT(!length(void.atmos_adjacent_turfs), "the Umbra void is linked into atmos")
	TEST_ASSERT(!(void in walkable.atmos_adjacent_turfs), "a walkable Umbra tile shares air with the void")
	TEST_ASSERT_NOTNULL(void.return_air(), "the Umbra void returns no air")

/datum/unit_test/umbra_void/Destroy()
	run_loc_floor_bottom_left.ChangeTurf(void_type)
	walkable_spot.ChangeTurf(walkable_type)
	return ..()

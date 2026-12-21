/// Atmos neighbor links are two-way, a wall cuts and restores them, and a diagonal counts only past two open direct tiles
/datum/unit_test/atmos_neighbors
	/// Tile in the room corner that every check starts from
	var/turf/origin
	/// Direct neighbor that gets walled off
	var/turf/east
	/// Second direct neighbor on the way to the diagonal
	var/turf/north
	/// Diagonal tile reached through east and north
	var/turf/diagonal
	/// Turf types to put back on cleanup
	var/east_type
	var/north_type

/datum/unit_test/atmos_neighbors/Run()
	origin = run_loc_floor_bottom_left
	east = get_step(origin, EAST)
	north = get_step(origin, NORTH)
	diagonal = get_step(origin, NORTHEAST)
	east_type = east.type
	north_type = north.type
	for(var/turf/tile as anything in list(origin, east, north, diagonal))
		TEST_ASSERT(isopenturf(tile), "the test room tile at [tile.x],[tile.y] is not open")
		tile.immediate_calculate_adjacent_turfs()

	origin.immediate_calculate_adjacent_turfs()
	assert_linked("two open tiles after recalculation")
	TEST_ASSERT_NULL(origin.atmos_adjacent_turfs[east], "atmos neighbors are stored under keys again")
	TEST_ASSERT(diagonal in origin.get_atmos_adjacent_turfs(alldir = TRUE), "a diagonal past two open tiles is not a neighbor")
	TEST_ASSERT(!(diagonal in origin.get_atmos_adjacent_turfs()), "a diagonal is listed among direct neighbors")

	east = replace_turf(east, /turf/closed/wall)
	TEST_ASSERT(!(east in origin.atmos_adjacent_turfs), "an open tile is still linked to a wall")
	TEST_ASSERT(!(origin in east.atmos_adjacent_turfs), "a wall is still linked to an open tile")
	TEST_ASSERT(!TURFS_CAN_SHARE(origin, east), "an open tile can share air with a wall")
	TEST_ASSERT(!TURFS_CAN_SHARE(east, origin), "a wall can share air with an open tile")
	TEST_ASSERT(!(diagonal in origin.get_atmos_adjacent_turfs(alldir = TRUE)), "a diagonal stays a neighbor with the east tile walled off")

	east = replace_turf(east, east_type)
	assert_linked("the tiles after the wall came down")
	TEST_ASSERT(diagonal in origin.get_atmos_adjacent_turfs(alldir = TRUE), "a diagonal did not come back after the wall came down")

	north = replace_turf(north, /turf/closed/wall)
	TEST_ASSERT(!(diagonal in origin.get_atmos_adjacent_turfs(alldir = TRUE)), "a diagonal stays a neighbor with the north tile walled off")

/// Fails unless origin and east list each other and pass TURFS_CAN_SHARE both ways
/datum/unit_test/atmos_neighbors/proc/assert_linked(what)
	TEST_ASSERT(east in origin.atmos_adjacent_turfs, "[what]: the first does not list the second")
	TEST_ASSERT(origin in east.atmos_adjacent_turfs, "[what]: the second does not list the first")
	for(var/turf/tile as anything in list(origin, east))
		TEST_ASSERT_EQUAL(length(tile.atmos_adjacent_turfs), length(unique_list(tile.atmos_adjacent_turfs)), "[what]: duplicate neighbors at [tile.x],[tile.y]")
	TEST_ASSERT(TURFS_CAN_SHARE(origin, east), "[what]: the first cannot share air with the second")
	TEST_ASSERT(TURFS_CAN_SHARE(east, origin), "[what]: the second cannot share air with the first")

/// Swaps a tile for another turf type and rebuilds its air links at once
/datum/unit_test/atmos_neighbors/proc/replace_turf(turf/tile, new_type)
	var/turf/changed = tile.ChangeTurf(new_type)
	changed.immediate_calculate_adjacent_turfs()
	return changed

/datum/unit_test/atmos_neighbors/Destroy()
	if(east)
		replace_turf(east, east_type)
	if(north)
		replace_turf(north, north_type)
	return ..()

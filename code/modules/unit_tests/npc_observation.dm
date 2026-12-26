/// Compare against a fresh query per level. Occupancy can change without advancing world.time.
/datum/unit_test/npc_observation/proc/compare(turf/start, turf/end)
	var/datum/spatial_grid_cell/cell = SSspatial_grid.get_cell_of(end)
	var/list/saved = cell.client_contents
	var/exception/failure
	try
		for(var/occupants in list(0, 1, 1000, 0))
			var/list/sample = list()
			for(var/i in 1 to occupants)
				sample += end
			cell.client_contents = sample
			for(var/radius in list(0, 1, 12, 17, 35))
				var/turf/floor = start
				var/expected = FALSE
				for(var/depth in 0 to 2)
					if(floor)
						expected ||= length(SSspatial_grid.orthogonal_range_search(floor, SPATIAL_GRID_CONTENTS_TYPE_CLIENTS, radius)) > 0
					var/actual = SSspatial_grid.has_clients_in_cells(start, radius, depth)
					if(actual != expected)
						TEST_FAIL("Grid differs with [occupants] occupants, radius [radius], depth [depth]")
					if(floor && depth < 2)
						floor = GET_TURF_ABOVE(floor)
	catch(var/exception/error)
		failure = error
	cell.client_contents = saved
	TEST_ASSERT_NULL(failure, "Spatial search raised [failure]")

/datum/unit_test/npc_observation/proc/ordinary_floors()
	if(world.maxz < 3 || length(SSmapping.multiz_levels) < 3)
		return
	var/turf/start = locate(SPATIAL_GRID_CELLSIZE, SPATIAL_GRID_CELLSIZE, 1)
	var/turf/middle = locate(start.x, start.y, 2)
	var/turf/end = locate(start.x, start.y, 3)
	if((start.turf_flags | middle.turf_flags) & RESERVATION_TURF)
		return
	var/list/lower_link = SSmapping.multiz_levels[1]
	var/list/upper_link = SSmapping.multiz_levels[2]
	var/first = lower_link[Z_LEVEL_UP]
	var/second = upper_link[Z_LEVEL_UP]
	var/exception/failure
	try
		lower_link[Z_LEVEL_UP] = TRUE
		upper_link[Z_LEVEL_UP] = TRUE
		compare(start, end)
	catch(var/exception/error)
		failure = error
	lower_link[Z_LEVEL_UP] = first
	upper_link[Z_LEVEL_UP] = second
	TEST_ASSERT_NULL(failure, "Ordinary floor query raised [failure]")

/datum/unit_test/npc_observation/Run()
	TEST_ASSERT(!SSspatial_grid.has_clients_in_cells(null, 12, 2), "Missing turf should have no observers")
	ordinary_floors()
	var/turf/border = locate(SPATIAL_GRID_CELLSIZE, SPATIAL_GRID_CELLSIZE, run_loc_floor_bottom_left.z)
	var/turf/across = get_step(border, NORTHEAST)
	compare(border, across)
	compare(across, across)
	var/turf/start = locate(1, 1, run_loc_floor_bottom_left.z)
	var/turf/middle = locate(world.maxx, 1, start.z)
	var/turf/end = locate(world.maxx, world.maxy, start.z)
	// A reservation can represent a vertical stack at three different XY positions on one map.
	var/datum/turf_reservation/stack = allocate(/datum/turf_reservation)
	stack.z_size = 3
	stack.bottom_left_turfs = list(end, middle, start)
	stack.top_right_turfs = stack.bottom_left_turfs.Copy()
	var/list/saved = SSmapping.used_turfs
	var/start_flags = start.turf_flags
	var/middle_flags = middle.turf_flags
	var/exception/failure
	// No sleeping, moving atoms or emitting grid signals while the fixture is installed.
	try
		SSmapping.used_turfs = saved.Copy()
		SSmapping.used_turfs[start] = stack
		SSmapping.used_turfs[middle] = stack
		start.turf_flags |= RESERVATION_TURF
		middle.turf_flags |= RESERVATION_TURF
		compare(start, end)
		compare(start, middle)
		compare(start, start)
	catch(var/exception/error)
		failure = error
	start.turf_flags = start_flags
	middle.turf_flags = middle_flags
	SSmapping.used_turfs = saved
	TEST_ASSERT_NULL(failure, "Reservation query raised [failure]")

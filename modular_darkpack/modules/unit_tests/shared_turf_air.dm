/// Open turfs of one kind share one air mixture that breathing, extra gas, fire and a freezer crate leave as it was
/datum/unit_test/shared_turf_air
	var/first_type
	var/second_type

/datum/unit_test/shared_turf_air/Run()
	first_type = run_loc_floor_bottom_left.type
	second_type = run_loc_floor_top_right.type
	var/turf/open/first = run_loc_floor_bottom_left.ChangeTurf(/turf/open/floor/plating)
	var/turf/open/second = run_loc_floor_top_right.ChangeTurf(/turf/open/floor/plating)

	var/datum/gas_mixture/air = first.air
	TEST_ASSERT_EQUAL(air, second.air, "two plating turfs got separate air mixtures")
	var/moles = air.total_moles()
	var/pressure = air.return_pressure()
	var/temperature = air.return_temperature()

	var/datum/gas_mixture/breath = first.remove_air(moles * BREATH_PERCENTAGE)
	TEST_ASSERT(breath?.total_moles() > 0, "a breath taken from the turf held no gas")
	TEST_ASSERT(breath != air && !istype(breath, /datum/gas_mixture/immutable), "a breath taken from the turf was not a separate mixture")
	TEST_ASSERT_EQUAL(air.total_moles(), moles, "taking a breath drained the turf")
	TEST_ASSERT_EQUAL(air.return_pressure(), pressure, "taking a breath lowered the turf pressure")

	var/datum/gas_mixture/plasma = allocate(/datum/gas_mixture)
	plasma.set_gas(/datum/gas/plasma, 50)
	plasma.temperature = T20C
	first.assume_air(plasma)
	TEST_ASSERT(!second.air.moles[/datum/gas/plasma], "plasma given to one turf showed up on another")

	first.hotspot_expose(PLASMA_MINIMUM_BURN_TEMPERATURE * 2, CELL_VOLUME)
	TEST_ASSERT(isnull(first.active_hotspot), "hotspot_expose lit a fire in the turf air")
	TEST_ASSERT_EQUAL(first.air.return_temperature(), temperature, "hotspot_expose heated the turf air")

	var/obj/structure/closet/crate/freezer/freezer = allocate(/obj/structure/closet/crate/freezer, first)
	TEST_ASSERT(freezer.open(force = TRUE, special_effects = FALSE), "the freezer crate did not open")
	freezer.internal_air.set_gas(/datum/gas/nitrogen, 200)
	freezer.internal_air.temperature = 1000
	freezer.process_internal_air(SSOBJ_DT)
	TEST_ASSERT_EQUAL(first.air.return_temperature(), temperature, "an open freezer crate full of hot gas changed the turf temperature")
	TEST_ASSERT_EQUAL(second.air.return_temperature(), temperature, "an open freezer crate changed the temperature of another turf")

/datum/unit_test/shared_turf_air/Destroy()
	run_loc_floor_bottom_left.ChangeTurf(first_type)
	run_loc_floor_top_right.ChangeTurf(second_type)
	return ..()

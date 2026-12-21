/// A human keeps breathing on shared turf air without draining it or taking oxygen damage
/datum/unit_test/shared_turf_air_breathing
	var/original_type

/datum/unit_test/shared_turf_air_breathing/Run()
	original_type = run_loc_floor_bottom_left.type
	var/turf/open/floor = run_loc_floor_bottom_left.ChangeTurf(/turf/open/floor/plating)
	var/datum/gas_mixture/air = floor.return_air()
	var/moles = air.total_moles()

	var/mob/living/carbon/human/consistent/lab_rat = allocate(/mob/living/carbon/human/consistent, floor)
	for(var/i in 1 to 5)
		// Life() breathes only on every fourth SSmobs fire, which a test cannot advance
		lab_rat.breathe(SSMOBS_DT)
		lab_rat.Life(SSMOBS_DT)
		TEST_ASSERT(!lab_rat.failed_last_breath && !lab_rat.has_alert(ALERT_NOT_ENOUGH_OXYGEN), "a human failed breath [i] on shared turf air")

	TEST_ASSERT_EQUAL(lab_rat.get_oxy_loss(), 0, "a human took oxygen damage breathing shared turf air")
	TEST_ASSERT_EQUAL(floor.return_air(), air, "the turf air was replaced while a human breathed it")
	TEST_ASSERT_EQUAL(air.total_moles(), moles, "a human breathing changed the moles in the turf air")

/datum/unit_test/shared_turf_air_breathing/Destroy()
	run_loc_floor_bottom_left.ChangeTurf(original_type)
	return ..()

/// A clock corrected a moment back is not a new day, a wrap past midnight is
/datum/unit_test/midnight_rollover

/datum/unit_test/midnight_rollover/Run()
	var/saved_rollovers = GLOB.midnight_rollovers
	var/saved_last_timeofday = GLOB.rollovercheck_last_timeofday

	GLOB.rollovercheck_last_timeofday = world.timeofday + 5
	var/after_small_step = update_midnight_rollover()
	GLOB.rollovercheck_last_timeofday = world.timeofday + MIDNIGHT_ROLLOVER - 10
	var/after_midnight = update_midnight_rollover()

	// the runner times tests with REALTIMEOFDAY, so put the counter back before asserting
	GLOB.midnight_rollovers = saved_rollovers
	GLOB.rollovercheck_last_timeofday = saved_last_timeofday

	TEST_ASSERT_EQUAL(after_small_step, saved_rollovers, "a half second clock step back counted as midnight")
	TEST_ASSERT_EQUAL(after_midnight, saved_rollovers + 1, "a wrap past midnight was not counted")

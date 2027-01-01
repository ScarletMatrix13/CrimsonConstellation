/// Possession moves the client to another body before the targeting ends, the old body must not stay in it
/datum/unit_test/discipline_targeting_without_client

/datum/unit_test/discipline_targeting_without_client/Run()
	var/mob/living/carbon/human/caster = allocate(/mob/living/carbon/human/consistent)
	var/datum/action/discipline/action = allocate(/datum/action/discipline, caster, new /datum/discipline/dominate(5))
	action.Grant(caster)
	action.RegisterSignal(caster, COMSIG_MOB_CLICKON, TYPE_PROC_REF(/datum/action/discipline, handle_click))
	action.targeting = TRUE

	action.end_targeting()

	TEST_ASSERT(!action.targeting, "the discipline is still in targeting mode")
	TEST_ASSERT(!action._signal_procs?[caster]?[COMSIG_MOB_CLICKON], "clicks of the old body still go to the discipline")

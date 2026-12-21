/// Atoms with the same name share one declension list instead of building a copy each
/datum/unit_test/ru_names_shared

/datum/unit_test/ru_names_shared/Run()
	var/obj/item/crowbar/first = allocate(/obj/item/crowbar)
	var/obj/item/crowbar/second = allocate(/obj/item/crowbar)
	TEST_ASSERT_EQUAL(second.declent_ru(GENITIVE), "карманного лома", "the crowbar lost its declensions")
	TEST_ASSERT(first.ru_names == second.ru_names, "two crowbars built separate declension lists")

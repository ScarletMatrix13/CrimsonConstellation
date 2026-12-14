/datum/unit_test/shared_vitae_feeding/Run()
	var/mob/living/carbon/human/consistent/brujah = EASY_ALLOCATE()
	var/mob/living/carbon/human/consistent/ventrue = EASY_ALLOCATE()
	var/mob/living/carbon/human/consistent/recipient = EASY_ALLOCATE()
	TEST_ASSERT(brujah.make_kindred(13, clan = get_vampire_clan(/datum/subsplat/vampire_clan/brujah)), "Failed to make the Brujah donor Kindred")
	TEST_ASSERT(ventrue.make_kindred(13, clan = get_vampire_clan(/datum/subsplat/vampire_clan/ventrue)), "Failed to make the Ventrue donor Kindred")
	TEST_ASSERT(brujah.is_clan(/datum/subsplat/vampire_clan/brujah), "The first donor should be a Brujah")
	TEST_ASSERT(ventrue.is_clan(/datum/subsplat/vampire_clan/ventrue), "The second donor should be a Ventrue")
	brujah.bloodpool = 5
	ventrue.bloodpool = 5

	TEST_ASSERT(recipient.can_receive_shared_vitae(), "A living mortal should accept shared feeding")
	TEST_ASSERT(!brujah.can_receive_shared_vitae(), "A Kindred should use the existing exclusive feeding path")
	TEST_ASSERT(recipient.receive_shared_vitae(brujah), "The mortal should accept the first donor's vitae")
	var/datum/splat/vampire/ghoul/ghoul = get_ghoul_splat(recipient)
	TEST_ASSERT(ghoul, "The first donor should ghoul the recipient")
	TEST_ASSERT_EQUAL(recipient.get_discipline_dots(/datum/discipline/celerity), 1, "The ghoul should gain Celerity from the Brujah")
	TEST_ASSERT_EQUAL(recipient.get_discipline_dots(/datum/discipline/dominate), 0, "The ghoul should have no Dominate before the Ventrue feeds")

	TEST_ASSERT(recipient.receive_shared_vitae(ventrue), "The ghoul should accept another donor's vitae while the first dose remains")
	TEST_ASSERT_EQUAL(get_ghoul_splat(recipient), ghoul, "Feeding must keep the original ghoul splat")
	TEST_ASSERT_EQUAL(recipient.reagents.get_reagent_amount(/datum/reagent/blood/vitae), 200, "Both doses should coexist in the body")
	TEST_ASSERT_EQUAL(recipient.get_discipline_dots(/datum/discipline/dominate), 1, "The ghoul should gain Dominate from the Ventrue")
	TEST_ASSERT_EQUAL(recipient.get_discipline_dots(/datum/discipline/celerity), 1, "The ghoul should keep Celerity from the Brujah")
	TEST_ASSERT_EQUAL(recipient.get_discipline_dots(/datum/discipline/presence), 1, "The shared discipline should stay at level one")

	var/discipline_count = length(ghoul.powers)
	TEST_ASSERT(recipient.receive_shared_vitae(ventrue), "The ghoul should accept another dose from the same donor")
	TEST_ASSERT_EQUAL(length(ghoul.powers), discipline_count, "Repeating a donor must not duplicate disciplines")
	TEST_ASSERT_EQUAL(brujah.bloodpool, 4, "The first donor should spend one point for one dose")
	TEST_ASSERT_EQUAL(ventrue.bloodpool, 3, "The second donor should spend one point per completed dose")

	recipient.reagents.maximum_volume = recipient.reagents.total_volume
	TEST_ASSERT(!recipient.receive_shared_vitae(ventrue), "A full recipient should reject the dose")
	TEST_ASSERT_EQUAL(ventrue.bloodpool, 3, "A rejected dose must not cost the donor vitae")

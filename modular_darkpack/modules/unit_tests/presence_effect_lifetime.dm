/// A Presence effect ends only for its own caster, and the halo stays until the last effect ends
/datum/unit_test/presence_effect_lifetime

/datum/unit_test/presence_effect_lifetime/Run()
	var/mob/living/carbon/human/caster = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/other_caster = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent)

	victim.apply_status_effect(/datum/status_effect/presence/entrancement, caster, 2 MINUTES)
	victim.apply_status_effect(/datum/status_effect/presence/majesty, other_caster, 1 MINUTES)
	TEST_ASSERT(HAS_TRAIT(victim, TRAIT_PACIFISM), "Majesty did not pacify its victim")

	victim.remove_status_effect(/datum/status_effect/presence/majesty, caster)
	TEST_ASSERT(victim.has_status_effect(/datum/status_effect/presence/majesty), "one caster ended another caster's Majesty")

	victim.remove_status_effect(/datum/status_effect/presence/majesty, other_caster)
	TEST_ASSERT(!HAS_TRAIT(victim, TRAIT_PACIFISM), "pacifism outlived Majesty")
	TEST_ASSERT_NOTNULL(victim.overlays_standing[POWERS_LAYER], "the halo went out while Entrancement still holds")

	victim.remove_status_effect(/datum/status_effect/presence/entrancement)
	TEST_ASSERT_NULL(victim.alerts["presence_entrancement"], "the alert outlived Entrancement")
	TEST_ASSERT_NULL(victim.overlays_standing[POWERS_LAYER], "the halo outlived the last Presence effect")

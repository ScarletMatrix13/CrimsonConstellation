/// Entrancement names its caster on the alert and keeps the halo for as long as the victim stays entranced
/datum/unit_test/presence_entrancement_alert

/datum/unit_test/presence_entrancement_alert/Run()
	var/mob/living/carbon/human/caster = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent)
	var/datum/discipline/presence/presence = allocate(/datum/discipline/presence, 3)
	presence.assign(caster)
	var/datum/discipline_power/presence/entrancement/entrancement = presence.get_power(/datum/discipline_power/presence/entrancement)
	entrancement.successes = 2
	entrancement.activate(victim)
	entrancement.deactivate(victim, TRUE)

	var/atom/movable/screen/alert/entrancement_alert
	for(var/category in victim.alerts)
		var/atom/movable/screen/alert/alert = victim.alerts[category]
		if(alert.name == "Очарование")
			entrancement_alert = alert
	TEST_ASSERT_NOTNULL(entrancement_alert, "the entranced victim has no Entrancement alert")
	var/caster_name = copytext_char(caster.get_visible_name(add_id_name = FALSE, examiner = victim), 2)
	TEST_ASSERT(findtext(entrancement_alert.desc, caster_name), "the alert does not name the caster: [entrancement_alert.desc]")
	TEST_ASSERT_NOTNULL(victim.overlays_standing[POWERS_LAYER], "the halo went out while the victim is still entranced")

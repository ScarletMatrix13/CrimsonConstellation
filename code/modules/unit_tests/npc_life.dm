/// Exercise both sides of the common pressure band and the gravity callbacks.
/mob/living/carbon/human/npc/environment_probe
	var/pressure_inspections = 0

/mob/living/carbon/human/npc/environment_probe/calculate_affecting_pressure(pressure)
	pressure_inspections++
	return ..()

/datum/gas_mixture/npc_pressure_probe
	var/pressure_value = ONE_ATMOSPHERE

/datum/gas_mixture/npc_pressure_probe/return_pressure()
	return pressure_value

/datum/unit_test/npc_environment/proc/force_gravity(datum/source, atom/other, list/amounts)
	SIGNAL_HANDLER
	amounts += 4

/datum/unit_test/npc_environment/Run()
	var/mob/living/carbon/human/npc/environment_probe/probe = allocate(/mob/living/carbon/human/npc/environment_probe)
	var/datum/gas_mixture/npc_pressure_probe/air = allocate(/datum/gas_mixture/npc_pressure_probe)
	for(var/pressure in list(ONE_ATMOSPHERE, WARNING_LOW_PRESSURE, WARNING_HIGH_PRESSURE - 1))
		air.pressure_value = pressure
		probe.seconds_in_low_pressure = 8
		probe.dna.species.handle_environment_pressure(probe, air, SSMOBS_DT)
		TEST_ASSERT_EQUAL(probe.seconds_in_low_pressure, 0, "Normal pressure did not clear exposure")
	TEST_ASSERT_EQUAL(probe.pressure_inspections, 0, "Normal pressure scanned the inventory")
	for(var/pressure in list(WARNING_LOW_PRESSURE - 1, WARNING_HIGH_PRESSURE))
		air.pressure_value = pressure
		probe.dna.species.handle_environment_pressure(probe, air, SSMOBS_DT)
	TEST_ASSERT_EQUAL(probe.pressure_inspections, 2, "A pressure warning bypassed equipment")
	var/turf/ground = get_turf(probe)
	var/normal = probe.has_gravity(ground)
	RegisterSignal(ground, COMSIG_TURF_HAS_GRAVITY, PROC_REF(force_gravity))
	TEST_ASSERT_EQUAL(probe.has_gravity(ground), 4, "Missing turf gravity")
	UnregisterSignal(ground, COMSIG_TURF_HAS_GRAVITY)
	RegisterSignal(probe, COMSIG_ATOM_HAS_GRAVITY, PROC_REF(force_gravity))
	TEST_ASSERT_EQUAL(probe.has_gravity(ground), 4, "Missing atom gravity")
	UnregisterSignal(probe, COMSIG_ATOM_HAS_GRAVITY)
	TEST_ASSERT_EQUAL(probe.has_gravity(ground), normal, "Removed gravity persisted")
	var/expected_bleeding = 0
	for(var/obj/item/bodypart/part as anything in probe.get_bodyparts())
		part.cached_bleed_rate = 0.25
		expected_bleeding += part.cached_bleed_rate
	TEST_ASSERT_EQUAL(probe.get_bleed_rate(), expected_bleeding * GET_PHYSIOLOGY(probe, PHYS_COEFF_BLEED), "A limb was missed or counted twice")

/datum/unit_test/npc_wakeup/Run()
	var/mob/living/carbon/human/npc/npc = allocate(/mob/living/carbon/human/npc)
	npc.last_grab = world.time - 10 SECONDS
	npc.tupik_loc = npc.loc
	npc.tupik_steps = 0
	npc.skipped_life_ticks = 0
	npc.dormant = TRUE
	COOLDOWN_START(npc, dormancy_check_cooldown, 30 SECONDS)
	COOLDOWN_START(npc, choose_path_cooldown, 30 SECONDS)
	TEST_ASSERT(npc.can_npc_move() && npc.life_can_wait(), "Probe needs an unobserved, mobile NPC")
	var/atom/origin = npc.loc
	for(var/i in 1 to 2)
		npc.dormant = (i == 1)
		npc.Life(SSMOBS_DT)
		TEST_ASSERT_EQUAL(npc.loc, origin, "Probe must not actually move")
	TEST_ASSERT_EQUAL(npc.skipped_life_ticks, 0, "Wakeup should flush deferred time")
	TEST_ASSERT_EQUAL(npc.tupik_steps, 2, "Two stationary Life calls must not count more than twice")

/// The fifth dormant call delivers physiology once. Behaviour still runs every tick.
/datum/unit_test/npc_life_stride
	var/list/elapsed = list()

/datum/unit_test/npc_life_stride/proc/record_tick(mob/living/source, seconds_per_tick)
	SIGNAL_HANDLER
	elapsed += seconds_per_tick

/datum/unit_test/npc_life_stride/Run()
	var/mob/living/carbon/human/npc/probe = allocate(/mob/living/carbon/human/npc)
	probe.last_grab = world.time - 10 SECONDS
	probe.staying = TRUE
	probe.dormant = TRUE
	COOLDOWN_START(probe, dormancy_check_cooldown, 30 SECONDS)
	RegisterSignal(probe, COMSIG_LIVING_LIFE, PROC_REF(record_tick))
	for(var/i in 1 to 4)
		probe.nutrition = 300
		probe.Life(SSMOBS_DT)
		TEST_ASSERT_EQUAL(probe.nutrition, 400, "Behaviour must run during deferred physiology")
	TEST_ASSERT_EQUAL(length(elapsed), 0, "Dormant physiology ran early")
	probe.Life(SSMOBS_DT)
	probe.Life(SSMOBS_DT)
	probe.dormant = FALSE
	probe.Life(SSMOBS_DT)
	UnregisterSignal(probe, COMSIG_LIVING_LIFE)
	TEST_ASSERT_EQUAL(length(elapsed), 2, "Unexpected number of Life callbacks")
	TEST_ASSERT_EQUAL(elapsed[1], 5 * SSMOBS_DT, "Full stride lost elapsed time")
	TEST_ASSERT_EQUAL(elapsed[2], 2 * SSMOBS_DT, "Partial stride was not flushed on wake")
	TEST_ASSERT_EQUAL(probe.skipped_life_ticks, 0, "Wake left deferred ticks behind")

/datum/unit_test/npc_movement_gates/Run()
	var/mob/living/carbon/human/npc/probe = allocate(/mob/living/carbon/human/npc)
	probe.last_grab = world.time - 1.5 SECONDS + 1
	TEST_ASSERT(!probe.can_npc_move(), "Recently grabbed NPC moved early")
	probe.last_grab = world.time - 1.5 SECONDS
	TEST_ASSERT(probe.can_npc_move(), "Grab delay must expire at equality")
	probe.is_talking = TRUE
	TEST_ASSERT(!probe.can_npc_move(), "Talking NPC started walking")
	probe.is_talking = FALSE
	ADD_TRAIT(probe, TRAIT_IMMOBILIZED, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(!probe.can_npc_move(), "Immobilization without a status was ignored")
	REMOVE_TRAIT(probe, TRAIT_IMMOBILIZED, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(probe.can_npc_move(), "Removing the last blocker must take effect in the same tick")

	probe.dormant = TRUE
	COOLDOWN_START(probe, dormancy_check_cooldown, 30 SECONDS)
	probe.tupik_loc = probe.loc
	probe.tupik_steps = 3
	probe.walktarget = get_step(probe, EAST)
	probe.apply_status_effect(/datum/status_effect/incapacitating/knockdown, 1 SECONDS)
	TEST_ASSERT(probe.IsKnockdown(), "Knockdown fixture was not applied")
	probe.Life(SSMOBS_DT)
	TEST_ASSERT_EQUAL(probe.tupik_steps, 3, "Knockdown must prevent the stuck step during deferred physiology")

/mob/living/carbon/human/npc/downed_target_probe
	aggressive = TRUE
	var/attack_attempts = 0

/mob/living/carbon/human/npc/downed_target_probe/attack_and_pursue(mob/living/target)
	attack_attempts++
	return TRUE

/datum/unit_test/npc_keeps_attacking_downed_target/Run()
	var/mob/living/carbon/human/npc/downed_target_probe/probe = allocate(/mob/living/carbon/human/npc/downed_target_probe)
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	probe.danger_source = target
	probe.last_threat_time = world.time - 31 SECONDS

	target.set_stat(UNCONSCIOUS)
	probe.respond_to_danger(target)
	TEST_ASSERT_EQUAL(probe.danger_source, target, "NPC disengaged from an unconscious target")

	target.set_stat(CONSCIOUS)
	ADD_TRAIT(target, TRAIT_TORPOR, TRAIT_SOURCE_UNIT_TESTS)
	probe.respond_to_danger(target)
	TEST_ASSERT_EQUAL(probe.danger_source, target, "NPC disengaged from a torpored target")
	TEST_ASSERT_EQUAL(probe.attack_attempts, 2, "NPC did not keep attacking the incapacitated target")

	REMOVE_TRAIT(target, TRAIT_TORPOR, TRAIT_SOURCE_UNIT_TESTS)
	target.set_stat(DEAD)
	probe.respond_to_danger(target)
	TEST_ASSERT_NULL(probe.danger_source, "NPC continued combat against a dead target")

/datum/unit_test/npc_blocked_step/Run()
	var/mob/living/carbon/human/npc/probe = allocate(/mob/living/carbon/human/npc)
	var/turf/target = get_step(probe, EAST)
	var/obj/machinery/door/airlock/instant/door = allocate(/obj/machinery/door/airlock/instant, target)
	probe.set_density(TRUE)
	TEST_ASSERT(probe.skip_blocked_step(target, EAST), "A solid adjacent door should block pathfinding")
	probe.walktarget = target
	var/atom/old_loc = probe.loc
	step_to(probe, target, 0)
	TEST_ASSERT_EQUAL(probe.loc, old_loc, "Native search crossed the closed door")
	TEST_ASSERT_EQUAL(probe.walktarget, target, "Native search actually entered NPC.Move")
	TEST_ASSERT(!probe.skip_blocked_step(null, EAST), "An invalid target must fall back to native movement")
	TEST_ASSERT(!probe.skip_blocked_step(target, WEST), "Recheck the target after a direction signal")
	probe.set_density(FALSE)
	TEST_ASSERT(!probe.skip_blocked_step(target, EAST), "Nondense walkers can enter blocked tiles")
	probe.set_density(TRUE)
	door.set_density(FALSE)
	TEST_ASSERT(!probe.skip_blocked_step(target, EAST), "A door opened during the tick should not block the step")
	door.set_density(TRUE)
	door.bound_width = ICON_SIZE_X / 2
	TEST_ASSERT(!probe.skip_blocked_step(target, EAST), "A partial obstacle requires native pathfinding")
	door.bound_width = ICON_SIZE_X
	probe.bound_height = ICON_SIZE_Y / 2
	TEST_ASSERT(!probe.skip_blocked_step(target, EAST), "A smaller walker requires native pathfinding")

/// Combining two mood ticks loses both recovery and the intermediate update.
/datum/unit_test/npc_mood
	var/updates = 0

/datum/unit_test/npc_mood/proc/record_update(mob/living/source, amount)
	SIGNAL_HANDLER
	updates++

/datum/unit_test/npc_mood/Run()
	var/mob/living/carbon/human/npc/probe = allocate(/mob/living/carbon/human/npc)
	var/datum/mood/mood = probe.mob_mood
	mood.mood_level = MOOD_LEVEL_NEUTRAL
	mood.set_sanity(40)
	RegisterSignal(probe, COMSIG_CARBON_SANITY_UPDATE, PROC_REF(record_update))
	mood.process(1)
	mood.process(1)
	TEST_ASSERT(abs(mood.sanity - 41.4) < 0.001, "Two mood ticks must restore 1.4 sanity")
	TEST_ASSERT_EQUAL(updates, 2, "Same severity band still needs both sanity signals")

	mood.set_sanity(40)
	updates = 0
	mood.process(2)
	TEST_ASSERT(abs(mood.sanity - 40.7) < 0.001, "A single tick restores only 0.7 regardless of duration")
	TEST_ASSERT_EQUAL(updates, 1, "A merged tick cannot reproduce both signals")
	// Compare every mood band with the original adjust_sanity call, including
	// neutral, both upper bounds, recovery and trait overrides.
	var/list/rates = list(-0.3, -0.15, -0.1, -0.05, 0, 0.2, 0.3, 0.4, 0.6)
	for(var/traits in 0 to 3)
		if(traits & 1)
			ADD_TRAIT(probe, TRAIT_APATHETIC, TRAIT_SOURCE_UNIT_TESTS)
		if(traits & 2)
			ADD_TRAIT(probe, TRAIT_UNSTABLE, TRAIT_SOURCE_UNIT_TESTS)
		for(var/level in MOOD_LEVEL_SAD4 to MOOD_LEVEL_HAPPY4)
			var/floor_value = SANITY_UNSTABLE
			if(level == MOOD_LEVEL_SAD4)
				floor_value = SANITY_INSANE
			else if(level == MOOD_LEVEL_SAD3)
				floor_value = SANITY_CRAZY
			else if(level >= MOOD_LEVEL_HAPPY3)
				floor_value = SANITY_NEUTRAL
			for(var/start in list(40, 100, 124.9, 125, 150, 151))
				mood.mood_level = level
				mood.sanity = start
				updates = 0
				mood.adjust_sanity(rates[level], floor_value, level >= MOOD_LEVEL_HAPPY3 ? SANITY_MAXIMUM : SANITY_GREAT)
				var/expected = mood.sanity
				var/events = updates
				mood.sanity = start
				updates = 0
				mood.process(1)
				TEST_ASSERT_EQUAL(mood.sanity, expected, "Mood [level] changed at [start], traits [traits]")
				TEST_ASSERT_EQUAL(updates, events, "Sanity signal mismatch in band [level]")
		REMOVE_TRAIT(probe, TRAIT_APATHETIC, TRAIT_SOURCE_UNIT_TESTS)
		REMOVE_TRAIT(probe, TRAIT_UNSTABLE, TRAIT_SOURCE_UNIT_TESTS)
	UnregisterSignal(probe, COMSIG_CARBON_SANITY_UPDATE)

	probe.nutrition = 400
	mood.update_nutrition_moodlets()
	var/food_category = "nutrition"
	var/datum/mood_event/fed = mood.mood_events[food_category]
	TEST_ASSERT(fed?.type == /datum/mood_event/fed, "Expected the standard nutrition event")
	updates = 0
	RegisterSignal(probe, COMSIG_CARBON_MOOD_UPDATE, PROC_REF(record_update))
	mood.mood_modifier = 0
	mood.update_nutrition_moodlets()
	TEST_ASSERT_EQUAL(mood.mood_events[food_category], fed, "Refreshing food replaced the existing event")
	TEST_ASSERT_EQUAL(mood.mood, 0, "A changed mood multiplier was ignored")
	TEST_ASSERT_EQUAL(updates, 1, "A food refresh should still send one update")
	probe.nutrition = NUTRITION_LEVEL_WELL_FED
	mood.update_nutrition_moodlets()
	TEST_ASSERT(istype(mood.mood_events[food_category], /datum/mood_event/wellfed), "The boundary must replace a stale nutrition event")
	UnregisterSignal(probe, COMSIG_CARBON_MOOD_UPDATE)

/// Test repeated updates within one band, including external changes to modifiers.
/datum/unit_test/npc_sanity_ticks
	var/updates = 0

/datum/unit_test/npc_sanity_ticks/proc/record_update(mob/living/source)
	SIGNAL_HANDLER
	updates++
	if(updates == 1000)
		source.add_movespeed_modifier(/datum/movespeed_modifier/sanity/insane)
		source.add_actionspeed_modifier(allocate(/datum/actionspeed_modifier/high_sanity))

/datum/unit_test/npc_sanity_ticks/Run()
	var/mob/living/carbon/human/npc/probe = allocate(/mob/living/carbon/human/npc)
	var/datum/mood/mood = probe.mob_mood
	var/threshold = probe.crit_threshold
	mood.set_sanity(10)
	TEST_ASSERT(probe.crit_threshold > threshold, "Low sanity did not change critical health")
	RegisterSignal(probe, COMSIG_CARBON_SANITY_UPDATE, PROC_REF(record_update))
	for(var/i in 1 to 1000)
		mood.set_sanity(105 + (i % 2))
	UnregisterSignal(probe, COMSIG_CARBON_SANITY_UPDATE)
	TEST_ASSERT_EQUAL(updates, 1000, "Same-band changes lost callbacks")
	TEST_ASSERT_EQUAL(probe.crit_threshold, threshold, "Previous critical health penalty remained")
	TEST_ASSERT(!probe.movespeed_modification?[MOVESPEED_ID_SANITY], "A listener's stale penalty survived the tick")
	var/high = get_cached_actionspeed_modifier(/datum/actionspeed_modifier/high_sanity)
	TEST_ASSERT_EQUAL(probe.actionspeed_modification?[ACTIONSPEED_ID_SANITY], high, "Same-type replacement survived the signal")
	mood.set_sanity(SANITY_NEUTRAL)
	TEST_ASSERT_NULL(probe.actionspeed_modification?[ACTIONSPEED_ID_SANITY], "Disturbed sanity retained the speed bonus")
	mood.set_sanity(SANITY_UNSTABLE)
	var/low = get_cached_actionspeed_modifier(/datum/actionspeed_modifier/low_sanity)
	TEST_ASSERT_EQUAL(probe.actionspeed_modification?[ACTIONSPEED_ID_SANITY], low, "Falling sanity missed its penalty")
	mood.set_sanity(SANITY_GREAT)
	TEST_ASSERT_EQUAL(probe.actionspeed_modification?[ACTIONSPEED_ID_SANITY], high, "Sanity recovery did not restore speed")

/// The wardrobe replenishes these for every crowd. Traits belong to each
/// item, and other contributors must survive a change of food flags.
/datum/unit_test/npc_wardrobe_traits/Run()
	var/obj/item/organ/heart/first = allocate(/obj/item/organ/heart)
	var/obj/item/organ/heart/second = allocate(/obj/item/organ/heart)
	TEST_ASSERT(HAS_TRAIT_FROM_ONLY(first, TRAIT_VALID_DNA_INFUSION, /datum/component/edible), "Initial GORE trait missing or duplicated")
	ADD_TRAIT(first, TRAIT_VALID_DNA_INFUSION, TRAIT_SOURCE_UNIT_TESTS)
	first.AddComponentFrom(TRAIT_SOURCE_UNIT_TESTS, /datum/component/edible, foodtypes = GORE)
	first.AddComponentFrom(SOURCE_EDIBLE_INNATE, /datum/component/edible, foodtypes = MEAT)
	TEST_ASSERT(HAS_TRAIT_FROM(first, TRAIT_VALID_DNA_INFUSION, /datum/component/edible), "Second GORE source was lost")
	first.RemoveComponentSource(TRAIT_SOURCE_UNIT_TESTS, /datum/component/edible)
	TEST_ASSERT(HAS_TRAIT_FROM_ONLY(first, TRAIT_VALID_DNA_INFUSION, TRAIT_SOURCE_UNIT_TESTS), "Last GORE removal affected an unrelated trait source")
	first.AddComponentFrom(SOURCE_EDIBLE_INNATE, /datum/component/edible, foodtypes = GORE)
	var/datum/component/edible/food = first.GetComponent(/datum/component/edible)
	TEST_ASSERT(HAS_TRAIT_FROM(first, TRAIT_VALID_DNA_INFUSION, /datum/component/edible), "Re-adding GORE did not restore infusion")
	qdel(food)
	TEST_ASSERT(HAS_TRAIT_FROM_ONLY(first, TRAIT_VALID_DNA_INFUSION, TRAIT_SOURCE_UNIT_TESTS), "Detached edible component still grants infusion")
	TEST_ASSERT(HAS_TRAIT_FROM_ONLY(second, TRAIT_VALID_DNA_INFUSION, /datum/component/edible), "A different heart lost its trait")

	var/obj/item/storage/backpack/satchel/pack = allocate(/obj/item/storage/backpack/satchel)
	var/storage_type = pack.atom_storage.type
	TEST_ASSERT(HAS_TRAIT_FROM_ONLY(pack, TRAIT_COMBAT_MODE_SKIP_INTERACTION, storage_type), "Satchel lost combat-mode protection")
	ADD_TRAIT(pack, TRAIT_COMBAT_MODE_SKIP_INTERACTION, TRAIT_SOURCE_UNIT_TESTS)
	pack.create_storage(7, WEIGHT_CLASS_NORMAL, 21, storage_type = storage_type)
	REMOVE_TRAIT(pack, TRAIT_COMBAT_MODE_SKIP_INTERACTION, TRAIT_SOURCE_UNIT_TESTS)
	TEST_ASSERT(HAS_TRAIT_FROM_ONLY(pack, TRAIT_COMBAT_MODE_SKIP_INTERACTION, storage_type), "Storage replacement leaked or removed the source")

/// The same death both records the killer and releases equipment held by the NPC.
/datum/unit_test/npc_death_equipment/Run()
	var/mob/living/carbon/human/npc/civilian = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/killer = allocate(/mob/living/carbon/human/consistent, get_step(civilian, EAST))
	killer.killed_count = 4
	civilian.last_attacker = killer
	var/obj/item/crowbar/tool = allocate(/obj/item/crowbar)
	TEST_ASSERT(civilian.put_in_active_hand(tool), "Failed to equip NPC")
	civilian.my_weapon = tool
	civilian.register_sticky_item(tool)
	civilian.npc_stow_weapon()
	civilian.npc_draw_weapon()
	TEST_ASSERT_EQUAL(civilian.get_active_held_item(), tool, "Lost the drawn weapon")
	TEST_ASSERT(HAS_TRAIT(tool, TRAIT_NODROP), "Drawing the weapon removed its protection")

	TEST_ASSERT(civilian.death(), "Lost the parent death result")
	TEST_ASSERT_EQUAL(killer.killed_count, 5, "A kill must be counted exactly once")
	TEST_ASSERT(killer.warrant, "The fifth civilian kill must trigger a warrant")
	TEST_ASSERT(!HAS_TRAIT(tool, TRAIT_NODROP), "Death did not release the weapon")
	TEST_ASSERT_EQUAL(tool.loc, get_turf(civilian), "The dropped weapon did not reach the ground")
	qdel(tool)
	TEST_ASSERT_NULL(civilian.my_weapon, "The corpse kept a deleted weapon")

/datum/unit_test/npc_empty_weapon_backup/Run()
	var/mob/living/carbon/human/npc/police/officer = allocate(/mob/living/carbon/human/npc/police)
	var/obj/item/gun/ballistic/automatic/pistol/darkpack/m1911/weapon = allocate(/obj/item/gun/ballistic/automatic/pistol/darkpack/m1911, officer)
	var/obj/item/melee/baton/vamp/baton = allocate(/obj/item/melee/baton/vamp, officer)
	officer.my_weapon = weapon
	officer.my_backup_weapon = baton
	officer.has_weapon = TRUE
	officer.spawned_weapon = TRUE
	TEST_ASSERT(officer.put_in_active_hand(weapon), "Failed to draw NPC firearm")
	TEST_ASSERT(officer.equip_to_appropriate_slot(baton), "Failed to stow NPC backup baton")
	officer.register_sticky_item(weapon)
	officer.register_sticky_item(baton)
	officer.RegisterSignal(weapon, COMSIG_GUN_EMPTY, TYPE_PROC_REF(/mob/living/carbon/human/npc, handle_empty_gun))

	weapon.shoot_with_empty_chamber(officer)

	TEST_ASSERT_EQUAL(officer.my_weapon, baton, "NPC should switch to its backup baton when the gun is empty")
	TEST_ASSERT_EQUAL(officer.get_active_held_item(), baton, "NPC should draw its backup baton when the gun is empty")

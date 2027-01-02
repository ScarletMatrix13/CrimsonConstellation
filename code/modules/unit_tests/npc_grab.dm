/// Deliberately keep the grip intact, as if a contested attempt failed.
/mob/living/carbon/human/npc/grab_probe
	var/attempts = 0
	var/warnings = 0

/mob/living/carbon/human/npc/grab_probe/execute_resist()
	attempts++

/mob/living/carbon/human/npc/grab_probe/say_urgent(message)
	warnings++

/datum/unit_test/npc_grab_clock/Run()
	var/mob/living/carbon/human/npc/grab_probe/held = allocate(/mob/living/carbon/human/npc/grab_probe)
	var/mob/living/carbon/human/holder = allocate(/mob/living/carbon/human/consistent, get_step(held, EAST))
	holder.set_pulling(held)
	var/datum/npc_grab/response = held.grab_response
	TEST_ASSERT(response, "No response to a successful grip")
	response.next_attempt = world.time + 30 SECONDS
	held.last_grab = world.time - 5 SECONDS + 1
	held.handle_automated_movement()
	TEST_ASSERT_EQUAL(held.warnings, 0, "Early warning")
	held.last_grab--
	holder.setGrabState(GRAB_AGGRESSIVE)
	held.update_incapacitated()
	held.handle_automated_movement()
	TEST_ASSERT_EQUAL(held.warnings, 1, "Escalating the hold restarted its clock")
	held.last_grab = world.time - 15 SECONDS
	held.handle_automated_movement()
	TEST_ASSERT_EQUAL(held.attempts, 0, "Guaranteed attempt was early")
	held.last_grab--
	ADD_TRAIT(holder, TRAIT_CHARMER, TRAIT_SOURCE_UNIT_TESTS)
	held.handle_automated_movement()
	TEST_ASSERT_EQUAL(held.attempts, 0, "Grab ignored Presence")
	REMOVE_TRAIT(holder, TRAIT_CHARMER, TRAIT_SOURCE_UNIT_TESTS)
	held.next_move = world.time + 1
	held.handle_automated_movement()
	TEST_ASSERT_EQUAL(held.attempts, 0, "Grab ignored shared action cooldown")
	held.next_move = world.time
	held.handle_automated_movement()
	for(var/i in 1 to 25)
		held.can_npc_move()
		held.handle_automated_movement()
	TEST_ASSERT_EQUAL(held.attempts, 1, "Repeated calls duplicated a forced attempt")
	TEST_ASSERT_EQUAL(held.warnings, 1, "Repeated warnings in one hold")
	held.on_player_takeover()
	TEST_ASSERT_NULL(held.grab_response, "Player inherited an AI grip response")
	holder.stop_pulling()
	TEST_ASSERT_NULL(held.danger_source, "Cancelled grip caused a delayed retaliation")

/datum/unit_test/npc_grab_escape/Run()
	var/mob/living/carbon/human/npc/held = allocate(/mob/living/carbon/human/npc)
	// Keep the holder beyond counter range so this only tests escaping.
	var/mob/living/carbon/human/holder = allocate(/mob/living/carbon/human/consistent, get_step(get_step(held, EAST), EAST))
	holder.set_pulling(held)
	held.last_grab = world.time - 16 SECONDS
	held.next_move = world.time
	held.handle_automated_movement()
	TEST_ASSERT_NULL(held.pulledby, "Ordinary grip survived forced resistance")
	TEST_ASSERT_NULL(holder.pulling, "Holder kept a stale pull")
	TEST_ASSERT_NULL(held.grab_response, "Escape did not clear the hold")
	TEST_ASSERT_EQUAL(held.danger_source, holder, "Civilian forgot whom to flee")
	TEST_ASSERT_NULL(held.last_attacker, "Grab counted as a damaging hit")
	TEST_ASSERT(held.reaction_slot > 0 && held.can_npc_move(), "Escape was not scheduled immediately")

/datum/unit_test/npc_grab_sleep/Run()
	var/mob/living/carbon/human/npc/grab_probe/held = allocate(/mob/living/carbon/human/npc/grab_probe)
	var/mob/living/carbon/human/holder = allocate(/mob/living/carbon/human/consistent, get_step(held, EAST))
	holder.set_pulling(held)
	held.last_grab = world.time - 16 SECONDS
	held.next_move = world.time
	ADD_TRAIT(holder, TRAIT_CHARMER, TRAIT_SOURCE_UNIT_TESTS)
	held.Sleeping(30 SECONDS)
	held.Paralyze(40 SECONDS, TRUE)
	TEST_ASSERT(held.IsSleeping() && held.IsParalyzed(), "Failed to apply sleep and paralysis")
	held.handle_automated_movement()
	TEST_ASSERT_EQUAL(held.warnings, 0, "Sleeping captive warned the holder")
	TEST_ASSERT(!held.grab_response.warned, "Sleeping captive consumed its warning")
	TEST_ASSERT_EQUAL(held.attempts, 0, "Sleeping captive tried to resist")

	held.SetSleeping(0)
	TEST_ASSERT(!held.IsSleeping() && held.IsParalyzed(), "Paralysis should outlast sleep")
	held.handle_automated_movement()
	TEST_ASSERT_EQUAL(held.warnings, 0, "Paralyzed captive warned the holder")
	TEST_ASSERT(!held.grab_response.warned, "Paralyzed captive consumed its warning")
	TEST_ASSERT_EQUAL(held.attempts, 0, "Paralyzed captive tried to resist")
	held.SetParalyzed(0)
	held.handle_automated_movement()
	TEST_ASSERT_EQUAL(held.warnings, 1, "Recovered captive did not warn the holder")

/datum/unit_test/npc_grab_gun/Run()
	for(var/level in list(GRAB_PASSIVE, GRAB_AGGRESSIVE))
		var/mob/living/carbon/human/npc/fighter = allocate(/mob/living/carbon/human/npc)
		var/mob/living/carbon/human/holder = allocate(/mob/living/carbon/human/consistent, get_step(fighter, EAST))
		var/obj/item/gun/ballistic/gun = allocate(/obj/item/gun/ballistic/automatic/pistol/darkpack/m1911)
		if(level == GRAB_PASSIVE)
			TEST_ASSERT(fighter.put_in_active_hand(gun), "Cannot equip test gun")
			fighter.spawned_weapon = TRUE
		else
			gun.forceMove(fighter)
		fighter.my_weapon = gun
		fighter.register_sticky_item(gun)
		fighter.has_weapon = TRUE
		fighter.Aggro(holder, provoked = TRUE)
		holder.set_pulling(fighter)
		holder.setGrabState(level)
		fighter.update_incapacitated()
		fighter.next_move = world.time
		fighter.next_click = world.time - 1
		var/ammo = gun.get_ammo()
		ADD_TRAIT(fighter, TRAIT_HANDS_BLOCKED, TRAIT_SOURCE_UNIT_TESTS)
		fighter.handle_automated_movement()
		TEST_ASSERT_EQUAL(gun.get_ammo(), ammo, "An independent hand block was ignored")
		REMOVE_TRAIT(fighter, TRAIT_HANDS_BLOCKED, TRAIT_SOURCE_UNIT_TESTS)
		fighter.handle_automated_movement()
		TEST_ASSERT_EQUAL(fighter.get_active_held_item(), gun, "Shooter lost the gun during the grab")
		TEST_ASSERT_EQUAL(gun.get_ammo(), ammo - 1, "Held shooter did not fire at grip [level]")
		TEST_ASSERT(!GLOB.move_manager.processing_on(fighter, SSmovement), "Held shooter started a pursuit")
		fighter.handle_automated_movement()
		TEST_ASSERT_EQUAL(gun.get_ammo(), ammo - 1, "Repeated request bypassed fire delay")
		holder.stop_pulling()
		TEST_ASSERT_EQUAL(fighter.danger_source, holder, "Release ended an existing fight")

/datum/unit_test/npc_grab_wall_drop/Run()
	var/mob/living/carbon/human/npc/victim = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/thrower = allocate(/mob/living/carbon/human/consistent, get_step(victim, EAST))
	var/obj/item/test_item = allocate(/obj/item/crowbar, victim)
	TEST_ASSERT(victim.put_in_active_hand(test_item), "Cannot put test item in the NPC hand")
	victim.mark_grab_throw(thrower)
	TEST_ASSERT(victim.try_drop_held_items_on_wall_impact(100), "Guaranteed wall-impact drop did not release an item")
	TEST_ASSERT_EQUAL(test_item.loc, get_turf(victim), "Dropped NPC item did not land on the turf")

/datum/unit_test/npc_grab_counter/Run()
	var/mob/living/carbon/human/npc/civilian = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/holder = allocate(/mob/living/carbon/human/consistent, get_step(get_step(civilian, EAST), EAST))
	civilian.has_weapon = TRUE
	civilian.my_weapon = allocate(/obj/item/melee/baton/vamp, civilian)
	// Force the uncommon branch. The holder has already moved out of reach.
	civilian.Aggro(holder, provoked = TRUE)
	civilian.grab_response = new
	civilian.grab_response.counter_target = holder
	civilian.handle_automated_movement()
	TEST_ASSERT_NULL(civilian.grab_response, "Out-of-reach response remained pending")
	TEST_ASSERT_NULL(civilian.danger_source, "Cancelled counter started a chase")
	TEST_ASSERT(civilian.has_weapon && !civilian.spawned_weapon, "Cancellation lost or drew a stowed weapon")
	TEST_ASSERT_EQUAL(civilian.fleeing_from, holder, "Civilian did not choose to leave")

	civilian.Aggro(holder, provoked = TRUE)
	civilian.grab_response = new
	civilian.grab_response.counter_target = holder
	civilian.respond_to_failed_theft(holder)
	TEST_ASSERT_NULL(civilian.grab_response, "Theft left a second attack pending")
	TEST_ASSERT_EQUAL(civilian.danger_source, holder, "Aborting a counter cancelled a new fight")

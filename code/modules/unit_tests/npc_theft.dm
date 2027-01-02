/// Count confirmed removals independently of speech cooldowns and combat.
/mob/living/carbon/human/npc/theft_probe
	var/thefts = 0
	var/mob/living/last_thief

/mob/living/carbon/human/npc/theft_probe/react_to_theft(mob/living/thief)
	thefts++
	last_thief = thief

/mob/living/carbon/human/npc/theft_dummy
	var/thefts
	var/mob/living/last_thief
	var/test_theft_roll_result
	var/list/test_witnesses

/mob/living/carbon/human/npc/theft_dummy/react_to_theft(mob/living/thief)
	thefts++
	last_thief = thief
	return ..()

/mob/living/carbon/human/npc/theft_dummy/roll_for_npc_theft(mob/living/thief)
	return test_theft_roll_result

/mob/living/carbon/human/npc/theft_dummy/get_crime_witnesses(mob/living/suspect)
	if(!isnull(test_witnesses))
		return test_witnesses
	return ..()

/datum/unit_test/npc_theft_strip/Run()
	var/mob/living/carbon/human/npc/theft_probe/victim = allocate(/mob/living/carbon/human/npc/theft_probe)
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/clothing/under/uniform = allocate(/obj/item/clothing/under/color/grey)
	TEST_ASSERT(victim.equip_to_slot_if_possible(uniform, ITEM_SLOT_ICLOTHING), "Could not equip uniform")
	for(var/key in list(STRIPPABLE_ITEM_LPOCKET, STRIPPABLE_ITEM_RPOCKET))
		var/datum/strippable_item/mob_item_slot/pocket = GLOB.strippable_human_items[key]
		var/obj/item/pen/loot = allocate(/obj/item/pen)
		var/before = victim.thefts
		pocket.finish_equip(victim, loot, thief)
		TEST_ASSERT_EQUAL(pocket.get_item(victim), loot, "Could not fill [key]")
		TEST_ASSERT(pocket.try_unequip(victim, thief), "Expected an accessible pocket")
		TEST_ASSERT_EQUAL(victim.thefts, before, "Equipping or inspecting [key] counted as theft")
		pocket.finish_unequip(victim, thief)
		TEST_ASSERT_EQUAL(thief.get_active_held_item(), loot, "Loot from [key] did not reach the free hand")
		thief.dropItemToGround(loot)
		TEST_ASSERT_EQUAL(loot.loc, get_turf(victim), "Loot from [key] could not be dropped")
		TEST_ASSERT_EQUAL(victim.thefts, before + 1, "Expected one theft from [key]")
		TEST_ASSERT_EQUAL(victim.last_thief, thief, "Wrong thief")

	var/datum/strippable_item/hand/hand = GLOB.strippable_human_items[STRIPPABLE_ITEM_LHAND]
	var/obj/item/crowbar/tool = allocate(/obj/item/crowbar)
	TEST_ASSERT(victim.put_in_hand(tool, hand.hand_index), "Could not equip tool")
	ADD_TRAIT(tool, TRAIT_NODROP, TRAIT_SOURCE_UNIT_TESTS)
	hand.finish_unequip(victim, thief)
	TEST_ASSERT_EQUAL(victim.thefts, 2, "Failed removal caused a reaction")
	REMOVE_TRAIT(tool, TRAIT_NODROP, TRAIT_SOURCE_UNIT_TESTS)
	hand.finish_unequip(victim, thief)
	TEST_ASSERT_EQUAL(victim.thefts, 3, "Missing hand theft")

	var/datum/strippable_item/mob_item_slot/jumpsuit/suit = GLOB.strippable_human_items[STRIPPABLE_ITEM_JUMPSUIT]
	var/obj/item/clothing/accessory/armband/band = allocate(/obj/item/clothing/accessory/armband)
	TEST_ASSERT(uniform.attach_accessory(band), "Could not attach accessory")
	suit.finish_strip_accessory(victim, thief, uniform, band)
	suit.finish_strip_accessory(victim, thief, uniform, band)
	TEST_ASSERT_EQUAL(victim.thefts, 4, "An accessory can only be stolen once")
	suit.finish_unequip(victim, thief)
	TEST_ASSERT_EQUAL(victim.thefts, 5, "Missing clothing theft")

	var/obj/item/restraints/handcuffs/cuffs = allocate(/obj/item/restraints/handcuffs, victim)
	victim.set_handcuffed(cuffs)
	var/datum/strippable_item/cuff_slot = GLOB.strippable_human_items[STRIPPABLE_ITEM_HANDCUFFS]
	cuff_slot.finish_unequip(victim, thief)
	TEST_ASSERT_NULL(victim.handcuffed, "Cuffs were not removed")
	TEST_ASSERT_EQUAL(victim.thefts, 5, "Removing restraints counted as theft")

/datum/unit_test/npc_theft_storage/Run()
	var/mob/living/carbon/human/npc/theft_probe/victim = allocate(/mob/living/carbon/human/npc/theft_probe)
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/storage/backpack/bag = allocate(/obj/item/storage/backpack)
	TEST_ASSERT(victim.equip_to_slot_if_possible(bag, ITEM_SLOT_BACK), "Could not equip backpack")
	var/obj/item/storage/wallet/wallet = allocate(/obj/item/storage/wallet, bag)
	var/obj/item/pen/loot = allocate(/obj/item/pen, wallet)
	loot.attempt_pickup(thief, skip_grav = TRUE)
	TEST_ASSERT_EQUAL(thief.get_active_held_item(), loot, "Expected a successful manual pickup")
	TEST_ASSERT_EQUAL(victim.thefts, 1, "A nested pickup should notify only the wearer")
	TEST_ASSERT_EQUAL(victim.last_thief, thief, "Wrong thief for wallet pickup")

	// Darkling Trickery removes to a turf before moving to the user's hands.
	TEST_ASSERT(wallet.remove_item_from_storage(get_turf(thief), thief), "Scripted removal failed")
	var/datum/strippable_item/back = GLOB.strippable_human_items[STRIPPABLE_ITEM_BACK]
	ADD_TRAIT(bag, TRAIT_NODROP, TRAIT_SOURCE_UNIT_TESTS)
	back.finish_unequip(victim, thief)
	TEST_ASSERT_EQUAL(victim.thefts, 1, "Scripted removal or empty bag counted as theft")
	var/obj/item/pen/other = allocate(/obj/item/pen, bag)
	back.finish_unequip(victim, thief)
	TEST_ASSERT_EQUAL(other.loc, get_turf(victim), "A stuck backpack did not drop its contents")
	TEST_ASSERT_EQUAL(victim.thefts, 2, "Emptying an attached bag should count once")
	REMOVE_TRAIT(bag, TRAIT_NODROP, TRAIT_SOURCE_UNIT_TESTS)

/datum/unit_test/npc_theft_cash/Run()
	var/mob/living/carbon/human/npc/theft_probe/victim = allocate(/mob/living/carbon/human/npc/theft_probe)
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/storage/backpack/bag = allocate(/obj/item/storage/backpack)
	TEST_ASSERT(victim.equip_to_slot_if_possible(bag, ITEM_SLOT_BACK), "Could not equip backpack")
	var/obj/item/storage/wallet/wallet = allocate(/obj/item/storage/wallet, bag)
	var/obj/item/stack/dollar/cash = allocate(/obj/item/stack/dollar, wallet, 10, FALSE)
	TEST_ASSERT_NULL(cash.split_n_take(thief, 11), "Overdraw succeeded")
	TEST_ASSERT_EQUAL(victim.thefts, 0, "Failed split triggered an alarm")
	var/obj/item/stack/dollar/taken = cash.split_n_take(thief, 3)
	TEST_ASSERT_EQUAL(taken?.amount, 3, "Could not split money")
	TEST_ASSERT_EQUAL(victim.thefts, 1, "Missing partial theft")
	cash.item_interaction(thief, taken, list())
	TEST_ASSERT_EQUAL(taken.amount, 10, "Could not transfer the rest")
	TEST_ASSERT_EQUAL(victim.thefts, 2, "Merging a stack bypassed the alarm")

/datum/unit_test/npc_wallet_payment/Run()
	var/mob/living/carbon/human/npc/theft_probe/owner = allocate(/mob/living/carbon/human/npc/theft_probe)
	var/mob/living/carbon/human/recipient = allocate(/mob/living/carbon/human/consistent)
	TEST_ASSERT_NULL(owner.npc_wallet, "A bare NPC must not spawn an inaccessible wallet")
	TEST_ASSERT(owner.equip_to_slot_if_possible(allocate(/obj/item/clothing/under/color/grey), ITEM_SLOT_ICLOTHING), "Missing wallet pocket")
	owner.bank_balance_generated = TRUE
	owner.bank_balance = 200
	owner.equip_bank_wallet()
	TEST_ASSERT_EQUAL(owner.available_bank_money(), 200, "Missing starting cash")
	var/obj/item/stack/dollar/taken = owner.bank_cash.split_stack(75)
	TEST_ASSERT_EQUAL(taken?.get_amount(), 75, "Unexpected split amount")
	TEST_ASSERT(!owner.spend_bank_money(126, recipient), "Paid more than the remaining stack")
	TEST_ASSERT(owner.spend_bank_money(50, recipient), "Could not pay from the remaining cash")
	var/obj/item/stack/dollar/paid = recipient.get_active_held_item()
	TEST_ASSERT_EQUAL(paid?.get_amount(), 50, "The recipient did not receive the payment")
	TEST_ASSERT_EQUAL(owner.thefts, 0, "Voluntary payment triggered a theft alarm")
	TEST_ASSERT_EQUAL(owner.available_bank_money(), 75, "Payment was not deducted exactly once")
	owner.npc_wallet.forceMove(get_turf(owner))
	TEST_ASSERT(!owner.spend_bank_money(1, recipient), "A stolen wallet still funded a payment")
	qdel(owner.bank_cash)
	TEST_ASSERT_NULL(owner.bank_cash, "Deleted cash retained by the NPC")
	qdel(owner.npc_wallet)
	TEST_ASSERT_NULL(owner.npc_wallet, "Deleted wallet retained by the NPC")
	owner.equip_bank_wallet()
	TEST_ASSERT_EQUAL(owner.available_bank_money(), 0, "Re-equipping the wallet recreated its original cash")
	qdel(taken)

/datum/unit_test/npc_theft_response/Run()
	var/mob/living/carbon/human/npc/theft_dummy/civilian = allocate(/mob/living/carbon/human/npc/theft_dummy)
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent, get_step(civilian, EAST))
	var/obj/item/pen/stolen_pen = allocate(/obj/item/pen)
	civilian.socialrole = new /datum/socialrole
	thief.mind = new /datum/mind(null)
	civilian.test_theft_roll_result = ROLL_FAILURE
	civilian.test_witnesses = list()
	civilian.realistic_say("Привет!")
	TEST_ASSERT(!civilian.can_be_stolen_from(thief, stolen_pen), "A failed theft roll should block the removal")
	TEST_ASSERT(!civilian.is_talking && civilian.reaction_slot > 0, "Theft must interrupt speech and schedule flight")
	TEST_ASSERT_EQUAL(civilian.danger_source, thief, "Civilian fled the wrong person")
	TEST_ASSERT_NULL(civilian.last_attacker, "Theft incorrectly assigned murder credit")
	var/theft_plea_was_used = FALSE
	for(var/phrase in civilian.socialrole.theft_phrases)
		if(LAZYACCESS(civilian.urgent_speech_deadlines, phrase) > world.time)
			theft_plea_was_used = TRUE
			break
	TEST_ASSERT(theft_plea_was_used, "Missing theft alarm")
	TEST_ASSERT(thief.warrant, "Stealing from an NPC must trigger a theft warrant")
	TEST_ASSERT_EQUAL(thief.warrant_points, 1, "A failed theft without witnesses should count once")
	civilian.danger_source = null
	thief.warrant = FALSE
	thief.warrant_points = 0
	civilian.test_theft_roll_result = ROLL_SUCCESS
	TEST_ASSERT(civilian.can_be_stolen_from(thief, stolen_pen), "A successful theft roll should allow removal")
	civilian.react_to_theft(thief)
	TEST_ASSERT_NULL(civilian.danger_source, "A successful theft roll must not alert the victim")
	TEST_ASSERT(!thief.warrant, "A successful theft roll must not issue a warrant")

	var/mob/living/carbon/human/npc/theft_dummy/strip_victim = allocate(/mob/living/carbon/human/npc/theft_dummy)
	var/mob/living/carbon/human/strip_thief = allocate(/mob/living/carbon/human/consistent)
	strip_victim.socialrole = new /datum/socialrole
	strip_thief.mind = new /datum/mind(null)
	strip_victim.test_theft_roll_result = ROLL_FAILURE
	strip_victim.test_witnesses = list()
	TEST_ASSERT(strip_victim.equip_to_slot_if_possible(allocate(/obj/item/clothing/under/color/grey), ITEM_SLOT_ICLOTHING), "Missing pockets for the theft test")
	var/obj/item/pen/strip_loot = allocate(/obj/item/pen)
	TEST_ASSERT(strip_victim.equip_to_slot_if_possible(strip_loot, ITEM_SLOT_LPOCKET), "Could not equip test loot")
	TEST_ASSERT(!finish_unequip_mob(strip_loot, strip_victim, strip_thief), "Failed theft should cancel stripping")
	TEST_ASSERT_EQUAL(strip_loot.loc, strip_victim, "Failed theft should leave the item on its owner")

	civilian.apply_status_effect(/datum/status_effect/incapacitating/sleeping, 5 SECONDS)
	civilian.test_witnesses = list()
	civilian.react_to_theft(thief)
	TEST_ASSERT_EQUAL(LAZYACCESS(civilian.delayed_theft_reports, REF(thief)), "waiting", "Theft from an incapacitated NPC should be reported after recovery")
	TEST_ASSERT(!thief.warrant, "An incapacitated NPC should not issue an immediate warrant")

	var/mob/living/carbon/human/npc/police/police = allocate(/mob/living/carbon/human/npc/police, get_step(civilian, WEST))
	var/mob/living/carbon/human/npc/witness_one = allocate(/mob/living/carbon/human/npc, get_step(civilian, NORTH))
	var/mob/living/carbon/human/npc/witness_two = allocate(/mob/living/carbon/human/npc, get_step(civilian, SOUTH))
	civilian.test_witnesses = list(police, witness_one, witness_two)
	civilian.report_theft_to_police(thief)
	TEST_ASSERT_EQUAL(civilian.thefts, 2, "Sleeping NPC theft should be recorded by the test probe")
	TEST_ASSERT_NULL(civilian.danger_source, "A sleeping NPC must not accuse the thief")
	TEST_ASSERT(thief.warrant, "A nearby police witness should detect theft from a sleeping NPC")
	TEST_ASSERT_EQUAL(thief.warrant_points, 1, "Three witnesses should add one theft point")
	TEST_ASSERT_EQUAL(police.danger_source, thief, "Nearby police should pursue the thief")
	civilian.test_witnesses = list(police, witness_one)
	civilian.report_theft_to_police(thief)
	TEST_ASSERT_EQUAL(thief.warrant_points, 1, "Two witnesses should not add a theft point")
	civilian.set_stat(DEAD)
	civilian.danger_source = null
	civilian.react_to_theft(thief)
	TEST_ASSERT_NULL(civilian.danger_source, "Corpse reacted to looting")

/datum/unit_test/npc_theft_one_report/Run()
	var/mob/living/carbon/human/npc/theft_dummy/victim = allocate(/mob/living/carbon/human/npc/theft_dummy)
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent)
	thief.mind = new /datum/mind(null)
	victim.socialrole = new /datum/socialrole
	victim.test_witnesses = list()
	for(var/i in 1 to 3)
		victim.test_witnesses += allocate(/mob/living/carbon/human/npc)
	victim.respond_to_failed_theft(thief)
	TEST_ASSERT_EQUAL(thief.warrant_points, 1, "The victim and three witnesses reported the same attempt twice")
	victim.apply_status_effect(/datum/status_effect/incapacitating/sleeping, 5 SECONDS)
	victim.react_to_theft(thief)
	TEST_ASSERT_EQUAL(thief.warrant_points, 2, "A separate witnessed removal must still count")
	TEST_ASSERT_NULL(LAZYACCESS(victim.delayed_theft_reports, REF(thief)), "Recovery should not report an already witnessed theft")

/datum/unit_test/npc_theft_roll/Run()
	var/datum/storyteller_roll/npc_theft/theft_roll = allocate(/datum/storyteller_roll/npc_theft)
	TEST_ASSERT_EQUAL(theft_roll.difficulty, 8, "NPC theft roll should use difficulty 8")
	TEST_ASSERT(STAT_STEALTH in theft_roll.applicable_stats, "NPC theft roll should use Stealth")
	TEST_ASSERT(STAT_SUBTERFUGE in theft_roll.applicable_stats, "NPC theft roll should use Subterfuge")
	TEST_ASSERT_EQUAL(theft_roll.roll_output_type, ROLL_FLAG_ROLLER, "NPC theft roll should not be visible to nearby witnesses")
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent)
	var/full_dice = 0
	for(var/stat_type in theft_roll.applicable_stats)
		full_dice += thief.st_get_stat(stat_type, include_auto_successes = FALSE)
	TEST_ASSERT_EQUAL(theft_roll.using_dice(thief, null), floor(full_dice / 2), "NPC theft should use half the normal dice pool")

/datum/unit_test/npc_theft_high_alert_items/Run()
	var/mob/living/carbon/human/npc/theft_dummy/victim = allocate(/mob/living/carbon/human/npc/theft_dummy)
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent)
	thief.mind = new /datum/mind(null)
	victim.test_theft_roll_result = ROLL_SUCCESS
	var/obj/item/clothing/under/uniform = allocate(/obj/item/clothing/under/color/grey)
	var/obj/item/storage/backpack/bag = allocate(/obj/item/storage/backpack)
	var/obj/item/storage/wallet/wallet = allocate(/obj/item/storage/wallet)
	var/obj/item/gun/ballistic/automatic/pistol/darkpack/m1911/pistol = allocate(/obj/item/gun/ballistic/automatic/pistol/darkpack/m1911)
	var/obj/item/knife/knife = allocate(/obj/item/knife)
	TEST_ASSERT(!victim.can_be_stolen_from(thief, uniform), "Clothing should fail a theft attempt against an alert NPC")
	TEST_ASSERT(!victim.can_be_stolen_from(thief, bag), "Bags should fail a theft attempt against an alert NPC")
	TEST_ASSERT(victim.can_be_stolen_from(thief, wallet), "Wallets should use the normal theft roll")
	TEST_ASSERT(!victim.can_be_stolen_from(thief, pistol), "Weapons should fail a theft attempt against an alert NPC")
	TEST_ASSERT(victim.can_be_stolen_from(thief, knife), "A small knife should use the normal theft roll")
	victim.test_theft_roll_result = ROLL_FAILURE
	victim.apply_status_effect(/datum/status_effect/incapacitating/sleeping, 5 SECONDS)
	TEST_ASSERT(victim.can_be_stolen_from(thief, uniform), "Could not steal clothing from a sleeping NPC")
	TEST_ASSERT(victim.can_be_stolen_from(thief, bag), "Could not steal a bag from a sleeping NPC")
	TEST_ASSERT(victim.can_be_stolen_from(thief, pistol), "Could not steal a weapon from a sleeping NPC")

/datum/unit_test/npc_theft_sleeping_wallet/Run()
	var/mob/living/carbon/human/npc/theft_probe/victim = allocate(/mob/living/carbon/human/npc/theft_probe)
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent)
	thief.mind = new /datum/mind(null)
	// A sleeping NPC cannot pick up a new weapon. Draw it before falling asleep.
	var/obj/item/gun/ballistic/automatic/pistol/darkpack/m1911/pistol = allocate(/obj/item/gun/ballistic/automatic/pistol/darkpack/m1911)
	TEST_ASSERT(victim.put_in_active_hand(pistol), "Could not equip the NPC's pistol")
	victim.register_sticky_item(pistol)
	victim.apply_status_effect(/datum/status_effect/incapacitating/sleeping, 5 SECONDS)
	var/obj/item/clothing/under/uniform = allocate(/obj/item/clothing/under/color/grey)
	TEST_ASSERT(victim.equip_to_slot_if_possible(uniform, ITEM_SLOT_ICLOTHING), "Could not equip the sleeping NPC's uniform")
	var/obj/item/storage/wallet/wallet = allocate(/obj/item/storage/wallet)
	TEST_ASSERT(victim.equip_to_slot_if_possible(wallet, ITEM_SLOT_LPOCKET), "Could not put a wallet in the sleeping NPC's pocket")
	finish_unequip_mob(wallet, victim, thief)
	TEST_ASSERT_EQUAL(thief.get_active_held_item(), wallet, "Stolen wallet was not put in the free active hand")
	var/obj/item/pen/pen = allocate(/obj/item/pen)
	TEST_ASSERT(victim.equip_to_slot_if_possible(pen, ITEM_SLOT_RPOCKET), "Could not put an item in the sleeping NPC's pocket")
	finish_unequip_mob(pen, victim, thief)
	TEST_ASSERT_EQUAL(pen.loc, get_turf(victim), "Stolen pocket item did not leave the sleeping NPC")
	thief.dropItemToGround(wallet)

	finish_unequip_mob(uniform, victim, thief)
	TEST_ASSERT_EQUAL(thief.get_active_held_item(), uniform, "Stolen clothing was not put in the free active hand")
	thief.dropItemToGround(uniform)

	var/obj/item/storage/backpack/bag = allocate(/obj/item/storage/backpack)
	TEST_ASSERT(victim.equip_to_slot_if_possible(bag, ITEM_SLOT_BACK), "Could not equip the sleeping NPC's backpack")
	finish_unequip_mob(bag, victim, thief)
	TEST_ASSERT_EQUAL(thief.get_active_held_item(), bag, "Stolen bag was not put in the free active hand")
	thief.dropItemToGround(bag)

	TEST_ASSERT(victim.is_holding(pistol) && IS_UNCONSCIOUS(victim), "The sleeping NPC must still be holding its pistol")
	finish_unequip_mob(pistol, victim, thief)
	TEST_ASSERT_EQUAL(thief.get_active_held_item(), pistol, "Stolen weapon was not put in the free active hand")
	TEST_ASSERT(!HAS_TRAIT(pistol, TRAIT_NODROP), "Stolen weapon kept the NPC's no-drop trait")

/datum/unit_test/npc_repeated_theft_warrant/Run()
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent)
	TEST_ASSERT(thief.issue_theft_warrant(), "The first theft alert was not issued")
	TEST_ASSERT(thief.issue_theft_warrant(), "A repeat theft alert was suppressed")

/datum/unit_test/npc_wanted_points/Run()
	var/mob/living/carbon/human/npc/theft_dummy/victim = allocate(/mob/living/carbon/human/npc/theft_dummy)
	var/mob/living/carbon/human/offender = allocate(/mob/living/carbon/human/consistent)
	offender.mind = new /datum/mind(null)
	var/mob/living/carbon/human/npc/witness_one = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/npc/witness_two = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/npc/witness_three = allocate(/mob/living/carbon/human/npc)
	victim.test_witnesses = list(witness_one, witness_two)
	victim.record_witnessed_crime(offender, "нападение", CRIME_FIREFIGHT)
	TEST_ASSERT_EQUAL(offender.warrant_points, 0, "Two witnesses should not add wanted points")

	victim.test_witnesses = list(witness_one, witness_two, witness_three)
	victim.record_witnessed_crime(offender, "нападение", CRIME_FIREFIGHT)
	victim.report_theft_to_police(offender)
	TEST_ASSERT_EQUAL(offender.warrant_points, 2, "Each witnessed crime should add one wanted point")
	TEST_ASSERT(offender.warrant, "Witnessed crimes should set the existing warrant flag")

/datum/unit_test/npc_assault_series/Run()
	var/mob/living/carbon/human/npc/theft_dummy/victim = allocate(/mob/living/carbon/human/npc/theft_dummy)
	var/mob/living/carbon/human/npc/theft_dummy/other_victim = allocate(/mob/living/carbon/human/npc/theft_dummy)
	var/mob/living/carbon/human/offender = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/other_offender = allocate(/mob/living/carbon/human/consistent)
	offender.mind = new /datum/mind(null)
	other_offender.mind = new /datum/mind(null)
	var/mob/living/carbon/human/npc/witness = allocate(/mob/living/carbon/human/npc)
	victim.test_witnesses = list(witness, witness)
	victim.record_witnessed_crime(offender, "нападение", CRIME_FIREFIGHT)
	TEST_ASSERT_EQUAL(offender.warrant_points, 0, "An unwitnessed hit counted as an assault")
	victim.test_witnesses += witness
	other_victim.test_witnesses = victim.test_witnesses
	for(var/i in 1 to 5)
		victim.record_witnessed_crime(offender, "нападение", CRIME_FIREFIGHT)
	TEST_ASSERT_EQUAL(offender.warrant_points, 1, "Repeated hits counted as separate assaults")
	sleep(11 SECONDS)
	victim.record_witnessed_crime(offender, "нападение", CRIME_FIREFIGHT)
	TEST_ASSERT_EQUAL(offender.warrant_points, 1, "An attack after a long pause counted again")
	victim.record_witnessed_crime(other_offender, "нападение", CRIME_FIREFIGHT)
	TEST_ASSERT_EQUAL(other_offender.warrant_points, 1, "Another attacker was suppressed")
	other_victim.record_witnessed_crime(offender, "нападение", CRIME_FIREFIGHT)
	TEST_ASSERT_EQUAL(offender.warrant_points, 2, "An attack on another victim was suppressed")
	victim.report_theft_to_police(offender)
	TEST_ASSERT_EQUAL(offender.warrant_points, 3, "An assault suppressed an unrelated theft")

/datum/unit_test/npc_handcuffs_drop_sticky_weapon/Run()
	var/mob/living/carbon/human/npc/police/officer = allocate(/mob/living/carbon/human/npc/police)
	var/obj/item/weapon = officer.my_weapon
	var/obj/item/backup = officer.my_backup_weapon
	var/obj/item/restraints/handcuffs/cuffs = allocate(/obj/item/restraints/handcuffs, officer)
	TEST_ASSERT(officer.npc_draw_weapon(), "Failed to draw the officer's issued weapon")
	officer.set_handcuffed(cuffs)
	TEST_ASSERT_EQUAL(weapon.loc, get_turf(officer), "Handcuffing an NPC should drop its sticky weapon")
	TEST_ASSERT(!HAS_TRAIT(weapon, TRAIT_NODROP), "A dropped NPC weapon should no longer be sticky")
	TEST_ASSERT(!(weapon in officer.drop_on_death_list) && officer.my_weapon != weapon, "A dropped weapon should not remain linked to its NPC")
	TEST_ASSERT(backup && (backup in officer.drop_on_death_list) && backup.loc == officer, "The stowed baton must stay with the officer")

/datum/unit_test/npc_police_equipment/Run()
	var/mob/living/carbon/human/npc/police/officer = allocate(/mob/living/carbon/human/npc/police)
	TEST_ASSERT_EQUAL(officer.my_backup_weapon_type, /obj/item/melee/baton/vamp, "NPC police should keep a baton as a backup weapon")
	TEST_ASSERT_EQUAL(officer.extra_mags, 3, "NPC police should receive one extra weapon magazine")
	TEST_ASSERT_EQUAL(officer.role_weapons_chances[/mob/living/carbon/human/npc/bandit][/obj/item/gun/ballistic/automatic/darkpack/mac10], 8, \
		"Braddock 9mm should spawn three times less often")
	TEST_ASSERT_EQUAL(officer.st_get_stat(STAT_STAMINA), 3, "NPC police should have stamina 3")
	TEST_ASSERT_EQUAL(officer.st_get_stat(STAT_STRENGTH), 3, "NPC police should have strength 3")
	TEST_ASSERT_EQUAL(officer.st_get_stat(STAT_DEXTERITY), 3, "NPC police should have dexterity 3")
	if(!istype(officer.l_store, /obj/item/restraints/handcuffs) && !istype(officer.r_store, /obj/item/restraints/handcuffs))
		officer.equip_npc_handcuffs()
	TEST_ASSERT(istype(officer.l_store, /obj/item/restraints/handcuffs) || istype(officer.r_store, /obj/item/restraints/handcuffs), \
		"NPC police should have handcuffs in a pocket")

/datum/unit_test/npc_guard_restraints/Run()
	var/mob/living/carbon/human/npc/guard/guard = allocate(/mob/living/carbon/human/npc/guard)
	TEST_ASSERT(istype(guard.l_store, /obj/item/restraints/handcuffs/cable/zipties) \
		|| istype(guard.r_store, /obj/item/restraints/handcuffs/cable/zipties), \
		"NPC guards should have zipties in a pocket")
	TEST_ASSERT(guard.is_private_guard(), "NPC guard should be recognised as private guard")

/datum/unit_test/npc_police_arrest_policy/Run()
	var/mob/living/carbon/human/npc/police/officer = allocate(/mob/living/carbon/human/npc/police)
	if(!istype(officer.l_store, /obj/item/restraints/handcuffs) && !istype(officer.r_store, /obj/item/restraints/handcuffs))
		officer.equip_npc_handcuffs()
	var/mob/living/carbon/human/consistent/suspect = allocate(/mob/living/carbon/human/consistent, get_step(officer, EAST))
	suspect.SetUnconscious(5 SECONDS, TRUE)

	TEST_ASSERT(officer.can_arrest_criminal(suspect), "Police should be able to arrest an incapacitated low-point suspect")
	suspect.SetUnconscious(0, TRUE)
	suspect.adjust_stamina_loss(suspect.max_stamina)
	TEST_ASSERT(officer.can_arrest_criminal(suspect), "Police should arrest a player in a stamina knockout")
	suspect.set_stamina_loss(0)
	officer.mark_arrest_target(suspect)
	TEST_ASSERT(officer.can_arrest_criminal(suspect), "Police should arrest a conscious attacker marked for arrest")
	officer.clear_arrest_target(suspect)
	for(var/i in 1 to 4)
		TEST_ASSERT_EQUAL(officer.record_police_attack(suspect, i == 4), i >= 4, \
			"Repeated police attacks should escalate to lethal response")
	TEST_ASSERT(!officer.is_arrest_target(suspect), "A repeatedly attacking suspect should no longer be an arrest target")
	suspect.warrant_points = 6
	TEST_ASSERT(!officer.can_arrest_criminal(suspect), "Police should not arrest a suspect above five wanted points")
	suspect.warrant_points = 5
	suspect.SetUnconscious(0, TRUE)
	TEST_ASSERT(!officer.can_arrest_criminal(suspect), "Police should not start an arrest while the suspect is conscious")
	suspect.SetUnconscious(5 SECONDS, TRUE)
	var/obj/item/restraints/handcuffs/cuffs = officer.get_arrest_cuffs()
	officer.dropItemToGround(cuffs)
	TEST_ASSERT(!officer.can_arrest_criminal(suspect), "Police without handcuffs should use lethal combat instead")

/datum/unit_test/npc_hobo_cash_limits/Run()
	var/mob/living/carbon/human/npc/hobo/hobo = allocate(/mob/living/carbon/human/npc/hobo)
	hobo.generate_bank_balance()
	TEST_ASSERT(hobo.bank_balance <= 50, "A hobo's wallet must contain at most $50")
	TEST_ASSERT_EQUAL(hobo.limit_drug_sale_payout(150), 100, "A hobo must pay at most $100 for drugs")
	TEST_ASSERT_EQUAL(hobo.limit_drug_sale_payout(75), 75, "Drug payouts below the hobo's cap should be unchanged")

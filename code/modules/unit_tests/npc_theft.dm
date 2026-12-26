/// Count confirmed removals independently of speech cooldowns and combat.
/mob/living/carbon/human/npc/theft_probe
	var/thefts = 0
	var/mob/living/last_thief

/mob/living/carbon/human/npc/theft_probe/react_to_theft(mob/living/thief)
	thefts++
	last_thief = thief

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
		TEST_ASSERT_EQUAL(loot.loc, get_turf(victim), "Loot did not leave [key]")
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

/datum/unit_test/npc_theft_response/Run()
	var/mob/living/carbon/human/npc/civilian = allocate(/mob/living/carbon/human/npc)
	var/mob/living/carbon/human/thief = allocate(/mob/living/carbon/human/consistent, get_step(civilian, EAST))
	civilian.realistic_say("Привет!")
	civilian.react_to_theft(thief)
	TEST_ASSERT(!civilian.is_talking && civilian.reaction_slot > 0, "Theft must interrupt speech and schedule flight")
	TEST_ASSERT_EQUAL(civilian.danger_source, thief, "Civilian fled the wrong person")
	TEST_ASSERT_NULL(civilian.last_attacker, "Theft incorrectly assigned murder credit")
	TEST_ASSERT(LAZYACCESS(civilian.urgent_speech_deadlines, "ВОР!") > world.time, "Missing theft alarm")
	civilian.set_stat(DEAD)
	civilian.danger_source = null
	civilian.react_to_theft(thief)
	TEST_ASSERT_NULL(civilian.danger_source, "Corpse reacted to looting")

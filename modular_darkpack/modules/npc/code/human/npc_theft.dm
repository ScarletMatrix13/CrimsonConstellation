/// Resolve the wearer only during a manual strip or pickup. A wallet can be
/// inside a backpack, but a bag lying on the ground no longer belongs to an NPC.
/obj/item/proc/npc_theft_victim(mob/taker)
	if(!isliving(taker) || QDELETED(taker))
		return
	var/obj/item/carried = src
	while(isitem(carried.loc))
		carried = carried.loc
	var/mob/living/carbon/human/npc/wearer = carried.loc
	if(!istype(wearer) || wearer == taker || QDELETED(wearer))
		return

	// Releasing restraints is help. The same cuffs in a pocket are ordinary loot.
	var/slot = wearer.get_slot_by_item(carried)
	if(!slot || (slot & (ITEM_SLOT_HANDCUFFED | ITEM_SLOT_LEGCUFFED)))
		return
	if(slot == ITEM_SLOT_OCLOTHING && wearer.wear_suit.breakouttime)
		return
	if(slot == ITEM_SLOT_MASK && istype(carried, /obj/item/clothing/mask/muzzle))
		return
	return wearer

/// When an NPC is alert, clothing, bags, and substantial weapons cannot be stolen with a successful roll.
/obj/item/proc/is_npc_theft_high_alert_item()
	if(istype(src, /obj/item/clothing) || istype(src, /obj/item/gun))
		return TRUE
	if(istype(src, /obj/item/storage) && !istype(src, /obj/item/storage/wallet))
		return TRUE
	if((istype(src, /obj/item/melee) || istype(src, /obj/item/knife)) && w_class > WEIGHT_CLASS_SMALL)
		return TRUE
	return FALSE

/// A failed theft check must happen before the item leaves its owner.
/obj/item/proc/can_attempt_npc_theft(mob/taker)
	var/mob/living/carbon/human/npc/victim = npc_theft_victim(taker)
	if(!victim)
		return TRUE
	var/mob/living/living_taker = taker
	return victim.can_be_stolen_from(living_taker, src)

/obj/item/canStrip(mob/stripper, mob/owner)
	if(isnpc(owner) && HAS_TRAIT_FROM_ONLY(src, TRAIT_NODROP, NPC_ITEM_TRAIT))
		return !(item_flags & ABSTRACT)
	return ..()

/// Manual removal only. Direct spells and scripted storage transfers stay silent.
/datum/storage/proc/report_npc_theft(mob/taker)
	var/obj/item/container = parent
	if(!istype(container) || QDELETED(container) || container.loc == taker || isturf(container.loc))
		return
	var/mob/living/carbon/human/npc/victim = container.npc_theft_victim(taker)
	victim?.react_to_theft(taker)

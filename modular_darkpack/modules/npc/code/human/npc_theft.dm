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

/// Manual removal only. Direct spells and scripted storage transfers stay silent.
/datum/storage/proc/report_npc_theft(mob/taker)
	var/obj/item/container = parent
	if(!istype(container) || QDELETED(container) || container.loc == taker || isturf(container.loc))
		return
	var/mob/living/carbon/human/npc/victim = container.npc_theft_victim(taker)
	victim?.react_to_theft(taker)

/mob/living/carbon/human/npc
	/// Roll each choice in order until the first success. The last choice always succeeds.
	var/static/list/role_weapons_chances = list(
		/mob/living/carbon/human/npc/bandit = list(
			/obj/item/gun/ballistic/automatic/pistol/darkpack/deagle = 25,
			/obj/item/gun/ballistic/revolver/darkpack/snub = 25,
			/obj/item/gun/ballistic/automatic/darkpack/uzi = 25,
			/obj/item/gun/ballistic/automatic/darkpack/mac10 = 8,
			/obj/item/melee/baseball_bat/vamp = 100,
		),
		/mob/living/carbon/human/npc/police = list(
			/obj/item/gun/ballistic/revolver/darkpack/magnum = 66,
			/obj/item/gun/ballistic/automatic/darkpack/ar15 = 100,
		)
	)

	var/extra_mags = 3
	var/extra_loaded_rounds = 10
	var/has_weapon = FALSE
	var/my_weapon_type = null
	var/obj/item/my_weapon = null
	var/my_backup_weapon_type = null
	var/obj/item/my_backup_weapon = null
	var/obj/item/ammo_box/my_ammo_box
	var/bank_balance = 0
	var/bank_balance_generated = FALSE
	var/obj/item/storage/wallet/darkpack/npc_wallet
	var/obj/item/stack/dollar/bank_cash
	var/drug_sale_payout_cap = 0
	var/spawned_weapon = FALSE
	var/list/drop_on_death_list

/mob/living/carbon/human/npc/LateInitialize()
	assign_npc_post()
	generate_bank_balance()
	equip_bank_wallet()

	var/list/choices = role_weapons_chances[type]
	if(choices)
		for(var/weapon in choices)
			if(prob(choices[weapon]))
				my_weapon = new weapon(src)
				break

	if(!my_weapon && my_weapon_type)
		my_weapon = new my_weapon_type(src)

	if(my_weapon)
		has_weapon = TRUE
		equip_to_appropriate_slot(my_weapon)
		register_sticky_item(my_weapon)

	if(my_backup_weapon_type)
		my_backup_weapon = new my_backup_weapon_type(src)
		equip_to_appropriate_slot(my_backup_weapon)
		register_sticky_item(my_backup_weapon)

	for(var/obj/item/gun/ballistic/gun in drop_on_death_list)
		RegisterSignal(gun, COMSIG_GUN_EMPTY, PROC_REF(handle_empty_gun))

	if(!my_weapon && my_backup_weapon)
		select_backup_weapon()

/mob/living/carbon/human/npc/proc/generate_bank_balance()
	if(bank_balance_generated)
		return

	bank_balance_generated = TRUE
	var/budget_roll = rand(1, 100)
	if(budget_roll <= 70)
		bank_balance = rand(0, 4) * 50
	else if(budget_roll <= 95)
		bank_balance = rand(5, 10) * 50
	else
		bank_balance = rand(11, 20) * 50

/mob/living/carbon/human/npc/proc/equip_bank_wallet()
	if(npc_wallet)
		return
	// A bare NPC can be created before its role and outfit are assigned.
	// Its pockets and ID slot don't exist yet. Don't leave invisible cash in contents.
	if(!socialrole && !w_uniform && !back?.atom_storage && !belt?.atom_storage)
		return

	generate_bank_balance()
	npc_wallet = new /obj/item/storage/wallet/darkpack(src)
	RegisterSignal(npc_wallet, COMSIG_QDELETING, PROC_REF(forget_bank_item))

	for(var/obj/item/stack/dollar/old_cash in list(l_store, r_store))
		qdel(old_cash)

	for(var/obj/item/vamp/keys/key in list(l_store, r_store))
		if(!npc_wallet.atom_storage.attempt_insert(key, src, override = TRUE, messages = FALSE))
			stack_trace("Could not put [key] in [src]'s wallet.")

	if(bank_balance)
		bank_cash = new /obj/item/stack/dollar(src, bank_balance)
		RegisterSignal(bank_cash, COMSIG_QDELETING, PROC_REF(forget_bank_item))
		if(!npc_wallet.atom_storage.attempt_insert(bank_cash, src, override = TRUE, messages = FALSE))
			stack_trace("Could not put [bank_cash] in [src]'s wallet.")

	var/wallet_equipped = FALSE
	if(!l_store)
		wallet_equipped = equip_to_slot_if_possible(npc_wallet, ITEM_SLOT_LPOCKET, \
			disable_warning = TRUE, redraw_mob = FALSE, bypass_equip_delay_self = TRUE, indirect_action = TRUE)
	if(!wallet_equipped && !r_store)
		wallet_equipped = equip_to_slot_if_possible(npc_wallet, ITEM_SLOT_RPOCKET, \
			disable_warning = TRUE, redraw_mob = FALSE, bypass_equip_delay_self = TRUE, indirect_action = TRUE)
	if(!wallet_equipped)
		wallet_equipped = equip_to_storage(npc_wallet, ITEM_SLOT_BACK, indirect_action = TRUE)
	if(!wallet_equipped)
		wallet_equipped = equip_to_storage(npc_wallet, ITEM_SLOT_BELT, indirect_action = TRUE)
	if(!wallet_equipped)
		wallet_equipped = equip_to_slot_if_possible(npc_wallet, ITEM_SLOT_ID, \
			disable_warning = TRUE, redraw_mob = FALSE, bypass_equip_delay_self = TRUE, indirect_action = TRUE)
	if(!wallet_equipped)
		stack_trace("Could not equip [src]'s wallet.")

/// A stolen stack may be merged or spent while the original owner is still alive.
/mob/living/carbon/human/npc/proc/forget_bank_item(obj/item/source)
	SIGNAL_HANDLER
	if(source == npc_wallet)
		npc_wallet = null
		if(bank_cash)
			UnregisterSignal(bank_cash, COMSIG_QDELETING)
	else if(source != bank_cash)
		return
	bank_cash = null
	bank_balance = 0

/mob/living/carbon/human/npc/proc/equip_npc_handcuffs(cuff_type = /obj/item/restraints/handcuffs)
	var/obj/item/restraints/handcuffs/cuffs = new cuff_type(src)
	cuffs.slot_flags |= ITEM_SLOT_POCKETS
	var/cuffs_equipped = FALSE
	if(!l_store)
		cuffs_equipped = equip_to_slot_if_possible(cuffs, ITEM_SLOT_LPOCKET, \
			disable_warning = TRUE, redraw_mob = FALSE, bypass_equip_delay_self = TRUE, indirect_action = TRUE)
	if(!cuffs_equipped && !r_store)
		cuffs_equipped = equip_to_slot_if_possible(cuffs, ITEM_SLOT_RPOCKET, \
			disable_warning = TRUE, redraw_mob = FALSE, bypass_equip_delay_self = TRUE, indirect_action = TRUE)
	if(!cuffs_equipped)
		cuffs_equipped = equip_to_storage(cuffs, ITEM_SLOT_BACK, indirect_action = TRUE)
	if(!cuffs_equipped)
		cuffs_equipped = equip_to_storage(cuffs, ITEM_SLOT_BELT, indirect_action = TRUE)
	if(!cuffs_equipped)
		stack_trace("Could not equip [src]'s handcuffs.")

/// The initial budget is only a spawn value. Theft can move the entire wallet
/// or reduce the stack without changing that number. Never regenerate the cash.
/mob/living/carbon/human/npc/proc/available_bank_money()
	if(QDELETED(npc_wallet) || QDELETED(bank_cash) || bank_cash.loc != npc_wallet || get(npc_wallet, /mob) != src)
		return 0
	return bank_cash.get_amount()

/// Split the original stack directly. A voluntary payment must not trigger
/// the strip/theft checks used by split_n_take().
/mob/living/carbon/human/npc/proc/spend_bank_money(amount, mob/living/recipient)
	if(!isnum(amount) || amount < 0 || amount != round(amount) || amount > available_bank_money())
		return FALSE
	if(!amount)
		return TRUE
	if(recipient && (QDELETED(recipient) || recipient == src))
		return FALSE
	var/obj/item/stack/dollar/payment = bank_cash.split_stack(amount)
	if(!payment)
		return FALSE
	bank_balance = available_bank_money()
	if(recipient)
		recipient.put_in_hands(payment, merge_stacks = FALSE)
	else
		qdel(payment)
	return TRUE

/mob/living/carbon/human/npc/proc/register_sticky_item(obj/item/item)
	if(!length(drop_on_death_list))
		register_weapon_impacts()
	ADD_TRAIT(item, TRAIT_NODROP, NPC_ITEM_TRAIT)
	LAZYADD(drop_on_death_list, item)
	RegisterSignal(item, COMSIG_QDELETING, PROC_REF(forget_sticky_item))
	RegisterSignal(item, COMSIG_MOVABLE_MOVED, PROC_REF(on_weapon_moved))

/// Drawing and stowing keep the item in the NPC. Dropping, looting and forced
/// transfers sever ownership immediately, even if the player picks it up later.
/mob/living/carbon/human/npc/proc/on_weapon_moved(obj/item/item)
	SIGNAL_HANDLER
	if(item.loc == src)
		return
	// Burst shots are scheduled by the gun. Its first pending shot does not
	// normally recheck the shooter's hand.
	if(!client && !mind && istype(item, /obj/item/gun))
		var/obj/item/gun/gun = item
		gun.firing_burst = FALSE
	forget_sticky_item(item)

/mob/living/carbon/human/npc/proc/forget_sticky_item(obj/item/item)
	SIGNAL_HANDLER
	UnregisterSignal(item, list(COMSIG_QDELETING, COMSIG_MOVABLE_MOVED, COMSIG_GUN_EMPTY))
	LAZYREMOVE(drop_on_death_list, item)
	if(!length(drop_on_death_list))
		unregister_weapon_impacts()
	if(my_ammo_box == item)
		my_ammo_box = null
	if(my_backup_weapon == item)
		my_backup_weapon = null
	if(my_weapon == item)
		select_backup_weapon()
	if(!QDELETED(item))
		REMOVE_TRAIT(item, TRAIT_NODROP, NPC_ITEM_TRAIT)

/// Do not draw during an incoming hit. The ordinary combat turn owns that action.
/mob/living/carbon/human/npc/proc/select_backup_weapon()
	my_weapon = my_backup_weapon
	my_backup_weapon = null
	if(QDELETED(my_weapon) || my_weapon.loc != src)
		my_weapon = null
	has_weapon = !!my_weapon
	spawned_weapon = has_weapon && get_active_held_item() == my_weapon
	if(has_weapon || aggressive || !danger_source || client || mind || stat == DEAD || QDELETED(src))
		return
	// A civilian can lose the last weapon between AI decisions. Release only
	// our chase, otherwise it competes with the escape for movement priority.
	var/datum/move_loop/has_target/dist_bound/move_to/npc_chase/chase = move_packet?.existing_loops[SSmovement]
	if(istype(chase))
		qdel(chase)
	if(!pulledby && !grab_response)
		SSnpcreactions.request(src, TRUE)

/// The caller has already confirmed a distinct successful impact. Only roll
/// once, even if both hands hold equipment. Other no-drop sources still win.
/mob/living/carbon/human/npc/proc/try_knock_weapon()
	if(mind || client || stat == DEAD || !length(drop_on_death_list))
		return FALSE
	for(var/obj/item/weapon in held_items)
		if((weapon != my_weapon && weapon != my_backup_weapon) || weapon.loc != src)
			continue
		if(!HAS_TRAIT_FROM_ONLY(weapon, TRAIT_NODROP, NPC_ITEM_TRAIT))
			continue
		if(!prob(10))
			return FALSE
		if(!release_held_equipment(weapon))
			return FALSE
		visible_message(span_danger("[capitalize(declent_ru(NOMINATIVE))] роняет [weapon.declent_ru(ACCUSATIVE)]!"), vision_distance = COMBAT_MESSAGE_RANGE)
		return TRUE
	return FALSE

/// A successful wall impact from a grab throw has a 25% chance to drop one
/// item from the hands. Sticky NPC equipment loses ownership normally.
/mob/living/carbon/human/npc/proc/try_drop_held_items_on_wall_impact(chance = 25)
	if(mind || client || stat == DEAD || !prob(chance))
		return FALSE
	for(var/obj/item/held_item in get_held_items())
		if(QDELETED(held_item) || held_item.loc != src)
			continue
		if(!release_held_equipment(held_item))
			continue
		visible_message(span_danger("[capitalize(declent_ru(NOMINATIVE))] роняет [held_item.declent_ru(ACCUSATIVE)]!"), vision_distance = COMBAT_MESSAGE_RANGE)
		return TRUE
	return FALSE

/// A successful drop transfers ownership through on_weapon_moved exactly once.
/mob/living/carbon/human/npc/proc/release_held_equipment(obj/item/item)
	REMOVE_TRAIT(item, TRAIT_NODROP, NPC_ITEM_TRAIT)
	if(QDELETED(item) || item.loc != src)
		return FALSE
	if(is_holding(item) && dropItemToGround(item))
		return TRUE
	if(!QDELETED(item) && item.loc == src)
		ADD_TRAIT(item, TRAIT_NODROP, NPC_ITEM_TRAIT)
	return FALSE

/mob/living/proc/disarm_held_items()
	drop_all_held_items()

/mob/living/carbon/human/npc/disarm_held_items()
	release_sticky_held_items()
	..()

/mob/living/carbon/human/npc/proc/release_sticky_held_items()
	for(var/obj/item/item as anything in get_held_items())
		if(HAS_TRAIT_FROM_ONLY(item, TRAIT_NODROP, NPC_ITEM_TRAIT))
			release_held_equipment(item)

/mob/living/carbon/human/npc/update_handcuffed()
	. = ..()
	if(handcuffed)
		release_sticky_held_items()

/mob/living/carbon/human/npc/proc/drop_sticky_items_on_death()
	if(!length(drop_on_death_list))
		return
	for(var/obj/item/item in drop_on_death_list.Copy())
		if(QDELETED(item) || item.loc != src)
			continue
		REMOVE_TRAIT(item, TRAIT_NODROP, NPC_ITEM_TRAIT)
		if(!QDELETED(item) && item.loc == src)
			dropItemToGround(item, TRUE)

/mob/living/carbon/human/npc/proc/finish_weapon_use()
	if(my_weapon && is_holding(my_weapon))
		npc_stow_weapon()
	else
		spawned_weapon = FALSE

/// COMSIG_GUN_FIRED precedes the cooldown check and the actual shot. Inspect
/// the real chamber only on the next combat action, never on a deferred callback.
/mob/living/carbon/human/npc/proc/prepare_npc_attack()
	if(mind || client || handcuffed || stat == DEAD)
		return FALSE
	if(!has_weapon)
		return aggressive && !get_active_held_item()
	if(QDELETED(my_weapon) || my_weapon.loc != src)
		select_backup_weapon()
		return FALSE
	if(get_active_held_item() != my_weapon && !npc_draw_weapon())
		return FALSE
	spawned_weapon = TRUE
	var/obj/item/gun/ballistic/gun = my_weapon
	if(!istype(gun))
		return TRUE
	if(gun.firing_burst || gun.fire_cd)
		return FALSE
	if(gun.chambered?.loaded_projectile)
		return TRUE

	// Pump-action guns retain the spent shell until the fore-end cycles.
	if(!gun.semi_auto && gun.chambered && world.time < gun.chambered.shot_timestamp + gun.rack_delay)
		return FALSE
	if(reload_npc_gun(gun))
		return !QDELETED(gun) && my_weapon == gun && gun.loc == src && get_active_held_item() == gun
	handle_empty_gun(gun)
	return FALSE

/// The regular attack checks the reserve first. An unexpected dry fire uses
/// the same fallback. Drawing the backup never grants a second attack.
/mob/living/carbon/human/npc/proc/handle_empty_gun(obj/item/gun/ballistic/gun)
	SIGNAL_HANDLER
	if(client || mind || handcuffed || IS_UNCONSCIOUS_OR_CRIT(src) || QDELETED(gun))
		return
	if(gun != my_weapon || gun.loc != src || gun != get_active_held_item())
		return
	if(!npc_stow_weapon() || my_weapon != gun)
		return
	select_backup_weapon()
	if(has_weapon && !handcuffed)
		npc_draw_weapon()

/// The SPAS-12 draws from its actual box, never the generic loose-round budget.
/mob/living/carbon/human/npc/proc/load_npc_round(obj/item/gun/ballistic/gun, obj/item/ammo_box/magazine/internal/mag)
	if(istype(gun, /obj/item/gun/ballistic/shotgun/spas12))
		var/obj/item/ammo_box/box = my_ammo_box
		if(QDELETED(box) || box == mag || get(box, /mob) != src)
			return FALSE
		var/obj/item/ammo_casing/reserve = box.get_round()
		if(!reserve?.loaded_projectile || !mag.give_round(reserve))
			return FALSE
		box.update_appearance()
		return TRUE

	if(extra_loaded_rounds <= 0 || !ispath(mag.ammo_type, /obj/item/ammo_casing))
		return FALSE
	var/obj/item/ammo_casing/round = new mag.ammo_type()
	if(!mag.give_round(round))
		qdel(round)
		return FALSE
	extra_loaded_rounds--
	return TRUE

/// The empty magazine falls to the floor, leaving the other hand free. Use the
/// gun's normal insertion code so acceptance, open bolts and icons stay in sync.
/mob/living/carbon/human/npc/proc/load_npc_magazine(obj/item/gun/ballistic/gun)
	if(extra_mags <= 0 || !ispath(gun.spawn_magazine_type, gun.accepted_magazine_type))
		return FALSE
	if(gun.bolt_type == BOLT_TYPE_OPEN && gun.chambered)
		gun.clear_chambered()
	gun.magazine?.forceMove(drop_location())
	if(QDELETED(gun) || my_weapon != gun || gun.loc != src || gun.magazine || get_active_held_item() != gun)
		return FALSE
	var/obj/item/ammo_box/magazine/replacement = new gun.spawn_magazine_type(src)
	if(!gun.insert_magazine(src, replacement, FALSE))
		qdel(replacement)
		return FALSE
	extra_mags--
	return TRUE

/mob/living/carbon/human/npc/proc/reload_npc_gun(obj/item/gun/ballistic/gun)
	var/obj/item/ammo_box/magazine/mag = gun.magazine
	if(mag && (mag.loc != gun || !istype(mag, gun.accepted_magazine_type)))
		return FALSE
	if(!mag?.ammo_count(countempties = FALSE))
		if(gun.internal_magazine)
			if(!istype(mag, /obj/item/ammo_box/magazine/internal) || !load_npc_round(gun, mag))
				return FALSE
		else if(!load_npc_magazine(gun))
			return FALSE

	if(QDELETED(gun) || my_weapon != gun || gun.loc != src || get_active_held_item() != gun)
		return FALSE
	if(istype(gun, /obj/item/gun/ballistic/revolver))
		// One full turn is enough even if some chambers are empty.
		for(var/index in 1 to mag.max_ammo)
			gun.chamber_round()
			if(gun.chambered?.loaded_projectile)
				return TRUE
		return FALSE

	if(!gun.chambered?.loaded_projectile)
		if(gun.bolt_type == BOLT_TYPE_LOCKING && gun.bolt_locked)
			gun.drop_bolt(src)
		else
			gun.rack(src)
	return !!gun?.chambered?.loaded_projectile

/mob/living/carbon/human/npc/proc/npc_stow_weapon()
	return move_npc_weapon(my_weapon, draw = FALSE)

/mob/living/carbon/human/npc/proc/npc_draw_weapon()
	return move_npc_weapon(my_weapon, draw = TRUE)

/// Only this NPC's no-drop trait may be lifted while the weapon changes slots.
/mob/living/carbon/human/npc/proc/move_npc_weapon(obj/item/weapon, draw)
	if(QDELETED(weapon) || weapon.loc != src || (draw && get_active_held_item()))
		return FALSE
	REMOVE_TRAIT(weapon, TRAIT_NODROP, NPC_ITEM_TRAIT)
	if(!QDELETED(weapon) && weapon.loc == src && temporarilyRemoveItemFromInventory(weapon))
		if(QDELETED(weapon) || weapon.loc != src)
			return FALSE
		if(draw)
			put_in_active_hand(weapon)
		else
			equip_to_appropriate_slot(weapon)
	if(QDELETED(weapon) || weapon.loc != src || my_weapon != weapon)
		return FALSE
	ADD_TRAIT(weapon, TRAIT_NODROP, NPC_ITEM_TRAIT)
	spawned_weapon = get_active_held_item() == weapon
	return spawned_weapon == draw

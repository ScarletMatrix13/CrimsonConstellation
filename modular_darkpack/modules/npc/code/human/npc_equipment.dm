/mob/living/carbon/human/npc
	/// Roll each choice in order until the first success. The last choice always succeeds.
	var/static/list/role_weapons_chances = list(
		/mob/living/carbon/human/npc/bandit = list(
			/obj/item/gun/ballistic/automatic/pistol/darkpack/deagle = 33,
			/obj/item/gun/ballistic/revolver/darkpack/snub = 33,
			/obj/item/melee/baseball_bat/vamp = 100,
		),
		/mob/living/carbon/human/npc/police = list(
			/obj/item/gun/ballistic/revolver/darkpack/magnum = 66,
			/obj/item/gun/ballistic/automatic/darkpack/ar15 = 100,
		)
	)

	var/extra_mags = 2
	var/extra_loaded_rounds = 10
	var/has_weapon = FALSE
	var/my_weapon_type = null
	var/obj/item/my_weapon = null
	var/my_backup_weapon_type = null
	var/obj/item/my_backup_weapon = null
	var/spawned_weapon = FALSE
	var/spawned_backup_weapon = FALSE
	var/list/drop_on_death_list

/mob/living/carbon/human/npc/LateInitialize()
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
		if(istype(my_weapon, /obj/item/gun/ballistic))
			RegisterSignal(my_weapon, COMSIG_GUN_FIRED, PROC_REF(handle_gun))
			RegisterSignal(my_weapon, COMSIG_GUN_EMPTY, PROC_REF(handle_empty_gun))
		register_sticky_item(my_weapon)

	if(my_backup_weapon_type)
		my_backup_weapon = new my_backup_weapon_type(src)
		equip_to_appropriate_slot(my_backup_weapon)
		register_sticky_item(my_backup_weapon)

/mob/living/carbon/human/npc/proc/register_sticky_item(obj/item/my_item)
	ADD_TRAIT(my_item, TRAIT_NODROP, NPC_ITEM_TRAIT)
	if(!drop_on_death_list?.len)
		drop_on_death_list = list()
	drop_on_death_list += my_item
	RegisterSignal(my_item, COMSIG_QDELETING, PROC_REF(forget_sticky_item))

/// A weapon can be looted and deleted while the corpse still exists.
/mob/living/carbon/human/npc/proc/forget_sticky_item(obj/item/item)
	SIGNAL_HANDLER
	if(my_weapon == item)
		my_weapon = null
	if(my_backup_weapon == item)
		my_backup_weapon = null
	LAZYREMOVE(drop_on_death_list, item)

/mob/living/carbon/human/npc/proc/drop_sticky_items_on_death()
	if(!LAZYLEN(drop_on_death_list))
		return

	for(var/obj/item/dropping_item in drop_on_death_list)
		LAZYREMOVE(drop_on_death_list, dropping_item)
		REMOVE_TRAIT(dropping_item, TRAIT_NODROP, NPC_ITEM_TRAIT)
		dropItemToGround(dropping_item, TRUE)

/// If the gun was lost or replaced, it cannot be stowed or used again.
/mob/living/carbon/human/npc/proc/finish_weapon_use()
	if(get_active_held_item() == my_weapon)
		npc_stow_weapon()
	else
		has_weapon = FALSE

/mob/living/carbon/human/npc/proc/handle_gun(obj/item/gun/ballistic/weapon, mob/living/user, atom/target, params, zone_override)
	SIGNAL_HANDLER

	if(weapon.loc != src)
		UnregisterSignal(weapon, COMSIG_GUN_FIRED)
		UnregisterSignal(weapon, COMSIG_GUN_EMPTY)
		return

	if(!istype(weapon, /obj/item/gun/ballistic))
		return

	if(istype(weapon.magazine, /obj/item/ammo_box/magazine/internal))
		var/obj/item/ammo_box/magazine/internal_mag = weapon.magazine
		if(extra_loaded_rounds)
			internal_mag.give_round(new internal_mag.ammo_type())
			extra_loaded_rounds--
		addtimer(CALLBACK(src, PROC_REF(rack_held_gun), weapon), weapon.rack_delay)
		return

	if(!weapon.magazine.ammo_count() && extra_mags)
		extra_mags--
		weapon.eject_magazine_npc(src, new weapon.spawn_magazine_type(src))
		weapon.rack(src)
		if(!weapon.chambered)
			weapon.chamber_round()

/mob/living/carbon/human/npc/proc/rack_held_gun(obj/item/gun/ballistic/weapon)
	if(weapon.bolt_locked)
		weapon.drop_bolt()
	weapon.rack(src)

/mob/living/carbon/human/npc/proc/handle_empty_gun()
	SIGNAL_HANDLER

	UnregisterSignal(my_weapon, COMSIG_GUN_FIRED)
	UnregisterSignal(my_weapon, COMSIG_GUN_EMPTY)
	npc_stow_weapon()

	if(!my_backup_weapon || spawned_backup_weapon)
		return
	npc_draw_backup_weapon()
	my_weapon = my_backup_weapon
	spawned_backup_weapon = TRUE

/mob/living/carbon/human/npc/proc/npc_stow_weapon()
	move_npc_weapon(my_weapon, draw = FALSE)

/mob/living/carbon/human/npc/proc/npc_draw_weapon()
	move_npc_weapon(my_weapon, draw = TRUE)

/mob/living/carbon/human/npc/proc/npc_draw_backup_weapon()
	move_npc_weapon(my_backup_weapon, draw = TRUE)

/// Only this NPC's no-drop trait may be lifted while the weapon changes slots.
/mob/living/carbon/human/npc/proc/move_npc_weapon(obj/item/weapon, draw)
	if(!weapon)
		return

	REMOVE_TRAIT(weapon, TRAIT_NODROP, NPC_ITEM_TRAIT)
	temporarilyRemoveItemFromInventory(weapon, TRUE)
	if(draw)
		put_in_active_hand(weapon)
	else
		equip_to_appropriate_slot(weapon)
	ADD_TRAIT(weapon, TRAIT_NODROP, NPC_ITEM_TRAIT)
	spawned_weapon = draw

/obj/item/gun/ballistic/proc/eject_magazine_npc(mob/user, obj/item/ammo_box/magazine/tac_load = null)
	if(bolt_type == BOLT_TYPE_OPEN)
		chambered = null
	if(magazine.ammo_count())
		playsound(src, load_sound, load_sound_volume, load_sound_vary)
	else
		playsound(src, load_empty_sound, load_sound_volume, load_sound_vary)
	magazine.forceMove(drop_location())
	var/obj/item/ammo_box/magazine/old_mag = magazine

	if(tac_load)
		tac_load.forceMove(src)
		if(bolt_type == BOLT_TYPE_OPEN && !bolt_locked)
			chamber_round(TRUE)
		magazine = tac_load
	else
		magazine = null

	old_mag.forceMove(get_turf(user))
	old_mag.update_icon()
	update_icon()

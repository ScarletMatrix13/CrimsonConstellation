/obj/item/knife/vamp/necromantic_soul
	name = "душекованный нож"
	desc = "Быстрый клинок из выкованной души. Он связан с призвавшим его некромантом и исчезает через время."
	w_class = WEIGHT_CLASS_NORMAL
	slot_flags = ITEM_SLOT_BELT
	sharpness = SHARP_EDGED
	embed_type = null
	hitsound = 'sound/items/weapons/slash.ogg'
	attack_verb_continuous = list("режет", "рассекает")
	attack_verb_simple = list("режет", "рассекает")
	force = 1 LETHAL_TTRPG_DAMAGE
	damtype = BRUTE
	attack_speed = 0.6 SECONDS
	custom_price = 0
	var/datum/weakref/bound_mob_ref
	var/datum/weakref/bound_mind_ref
	var/datum/weakref/offering_ref

/obj/item/knife/vamp/necromantic_soul/Initialize(mapload)
	. = ..()
	QDEL_IN(src, 10 MINUTES)
	RegisterSignal(src, COMSIG_ITEM_PRE_STORAGE_INSERTION, PROC_REF(check_storage_owner))

/obj/item/knife/vamp/necromantic_soul/proc/bind_to_necromancer(mob/living/necromancer, datum/necromancy_offering/soul_blade/source_offering)
	bound_mob_ref = WEAKREF(necromancer)
	if(necromancer.mind)
		bound_mind_ref = WEAKREF(necromancer.mind)
	offering_ref = WEAKREF(source_offering)

/obj/item/knife/vamp/necromantic_soul/proc/is_bound_necromancer(mob/user)
	if(!user)
		return FALSE
	var/datum/mind/bound_mind = bound_mind_ref?.resolve()
	if(bound_mind)
		return user.mind == bound_mind
	return bound_mob_ref?.resolve() == user

/obj/item/knife/vamp/necromantic_soul/attempt_pickup(mob/living/user, skip_grav = FALSE)
	if(!is_bound_necromancer(user))
		qdel(src)
		return TRUE
	return ..()

/obj/item/knife/vamp/necromantic_soul/proc/check_storage_owner(datum/source, atom/storage_parent, mob/user, force, messages)
	SIGNAL_HANDLER
	if(is_bound_necromancer(user))
		return
	qdel(src)
	return BLOCK_STORAGE_INSERT

/obj/item/knife/vamp/necromantic_soul/mob_can_equip(mob/living/user, slot, disable_warning = FALSE, bypass_equip_delay_self = FALSE, ignore_equipped = FALSE, indirect_action = FALSE)
	if(!is_bound_necromancer(user))
		return FALSE
	return ..()

/obj/item/knife/vamp/necromantic_soul/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(ismob(loc) && !is_bound_necromancer(loc))
		qdel(src)

/obj/item/knife/vamp/necromantic_soul/attack(mob/living/target_mob, mob/living/user, list/modifiers, list/attack_modifiers)
	if(!is_bound_necromancer(user))
		qdel(src)
		return TRUE
	return ..()

/obj/item/knife/vamp/necromantic_soul/afterattack(atom/target, mob/user, list/modifiers, list/attack_modifiers)
	. = ..()
	if(!is_bound_necromancer(user))
		qdel(src)
		return
	if(!isliving(target))
		return
	var/mob/living/victim = target
	if(victim.stat == DEAD || victim.bloodpool <= 1)
		return
	victim.adjust_blood_pool(-1)
	to_chat(victim, span_userdanger("Клинок вытягивает из вас кровь. Вы теряете 1 пункт крови."))

/obj/item/knife/vamp/necromantic_soul/Destroy(force)
	var/datum/necromancy_offering/soul_blade/source_offering = offering_ref?.resolve()
	source_offering?.restore_stock(src)
	return ..()

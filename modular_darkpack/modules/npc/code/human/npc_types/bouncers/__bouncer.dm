/mob/living/carbon/human/npc/bouncer

	//Assigns an ID to NPCs that guard certain doors, must match a barrier's ID
	var/protected_zone_id = "test"

	var/list/denial_phrases = list("I HAVE NO DENIAL PHRASE")
	var/list/entry_phrases = list("I HAVE NO ENTRY PHRASE")
	var/list/police_block_phrases = list("I HAVE NO POLICE BAN PHRASE")
	var/list/block_phrases = list("I HAVE NO BLOCK PHRASE")

	staying = TRUE

	var/datum/vip_barrier_perm/linked_perm = null

	var/message_cooldown = 0
	var/repeat_delay = 8 SECONDS
	var/resume_neutral_direction_delay = 4 SECONDS

	var/is_dominated = FALSE //Whether or not the man is dominated
	var/is_in_awe = FALSE //Whether or not the man is being hit by presence

	var/our_role = /datum/socialrole/bouncer

	var/is_guarding = TRUE

	my_weapon_type = /obj/item/gun/ballistic/shotgun/vampire
	my_backup_weapon_type = /obj/item/melee/baton/vamp

	//Behavior settings
	aggressive=TRUE

/mob/living/carbon/human/npc/bouncer/Initialize(mapload)
	.=..()

	if(mapload && src.type == /mob/living/carbon/human/npc/bouncer)
		CRASH("Bouncer created using default type, please use a child of this type in mapping.")

	AssignSocialRole(our_role)

	RegisterSignal(src, COMSIG_MOB_STATCHANGE, PROC_REF(stat_change_process_is_guarding))

	if(SSbouncer_barriers.vip_barrier_perms?[protected_zone_id])
		linked_perm = SSbouncer_barriers.vip_barrier_perms[protected_zone_id]
		linked_perm.add_bouncer(src)
	else if(mapload && SSbouncer_barriers.initialized)
		CRASH("A Bouncer was created for vip_barrier_perms that were not loaded!")

/// The outfit can fill both pockets. Let the wallet collect keys and cash first.
/mob/living/carbon/human/npc/bouncer/LateInitialize()
	. = ..()
	equip_npc_handcuffs(/obj/item/restraints/handcuffs/cable/zipties)

/mob/living/carbon/human/npc/bouncer/Destroy()
	if(linked_perm)
		linked_perm.linked_bouncers -= src
		linked_perm = null

	return ..()

/mob/living/carbon/human/npc/bouncer/on_knockedout_trait_gain(datum/source)
	..()
	set_is_guarding_false()

/mob/living/carbon/human/npc/bouncer/on_immobilized_trait_gain(datum/source)
	..()
	set_is_guarding_false()

/mob/living/carbon/human/npc/bouncer/on_restrained_trait_gain(datum/source)
	..()
	set_is_guarding_false()

/mob/living/carbon/human/npc/bouncer/on_knockedout_trait_loss(datum/source)
	..()
	set_is_guarding_true()

/mob/living/carbon/human/npc/bouncer/on_immobilized_trait_loss(datum/source)
	..()
	set_is_guarding_true()

/mob/living/carbon/human/npc/bouncer/on_restrained_trait_loss(datum/source)
	..()
	set_is_guarding_true()


/mob/living/carbon/human/npc/bouncer/AssignSocialRole(datum/socialrole/bouncer/role, dont_random = FALSE)
	. = ..(role, dont_random)

	if(role && ispath(role, /datum/socialrole/bouncer))
		var/datum/socialrole/bouncer/social_role = new role()
		denial_phrases = social_role.denial_phrases
		entry_phrases = social_role.entry_phrases
		police_block_phrases = social_role.police_block_phrases
		block_phrases = social_role.block_phrases
		my_weapon_type = role.bouncer_weapon_type
		my_backup_weapon_type = role.bouncer_backup_weapon_type

/mob/living/carbon/human/npc/bouncer/proc/stat_change_process_is_guarding(datum/source, statchange)
	if(statchange >= HARD_CRIT)
		is_guarding = FALSE
		if(statchange == DEAD)
			linked_perm.process_dead_bouncer(src)
	else if (!HAS_TRAIT(src, TRAIT_RESTRAINED) && !HAS_TRAIT(src, TRAIT_KNOCKEDOUT) && !HAS_TRAIT(src, TRAIT_IMMOBILIZED))
		is_guarding = TRUE
		SShumannpcpool.wake(src)
	else
		return
	linked_perm.check_barrier_guarded()

/mob/living/carbon/human/npc/bouncer/proc/set_is_guarding_true(datum/source)
	if(stat >= HARD_CRIT)
		return
	is_guarding = TRUE
	SShumannpcpool.wake(src)
	linked_perm.check_barrier_guarded()

/mob/living/carbon/human/npc/bouncer/proc/set_is_guarding_false(datum/source)
	is_guarding = FALSE
	linked_perm.check_barrier_guarded()

/mob/living/carbon/human/npc/bouncer/examine(mob/user)
	. = ..()

	if(can_be_reasoned_with() && in_range(src, user))
		var/list/interact_options = list(
			"Уговорить пропустить" = image(icon = 'icons/obj/toys/dice.dmi', icon_state = "d10"),
			"Запугать" = image(icon = 'icons/obj/toys/dice.dmi', icon_state = "d10")
		)

		var/obj/item/held_item = user.get_active_held_item()
		if(held_item && istype(held_item, /obj/item/card/police))
			interact_options["Показать значок"] = image(icon = held_item.icon, icon_state = held_item.icon_state)
		var/picked_option = show_radial_menu(user, src, interact_options, radius = 38, require_near = TRUE)
		switch(picked_option)
			if("Уговорить пропустить")
				to_chat(user, span_notice("Вы пробуете уговорить охрану пропустить вас."))
				linked_perm.notify_barrier_social_bypass(user, src, FALSE, STAT_EMPATHY)
			if("Запугать")
				to_chat(user, span_notice("Вы пробуете пройти, надавив на охрану."))
				linked_perm.notify_barrier_social_bypass(user, src, FALSE, STAT_INTIMIDATION)
			if("Показать значок")
				to_chat(user, span_notice("Вы показываете [held_item.declent_ru(ACCUSATIVE)] и требуете вас пропустить."))
				linked_perm.notify_barrier_social_bypass(user, src, TRUE)


/mob/living/carbon/human/npc/bouncer/proc/can_be_reasoned_with()
	if(!is_guarding || loc != duty_post)
		return FALSE
	return TRUE


/mob/living/carbon/human/npc/bouncer/proc/speak_seldom(phrase, mob/target)
	if(can_be_reasoned_with() && world.time > message_cooldown)
		message_cooldown = world.time + repeat_delay
		realistic_say(phrase)
		dir = get_dir(loc, get_turf(target))
		addtimer(CALLBACK(src, PROC_REF(resume_neutral_direction)), resume_neutral_direction_delay)

/mob/living/carbon/human/npc/bouncer/proc/resume_neutral_direction()
	dir = initial(dir)

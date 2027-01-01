/datum/discipline/obtenebration
	name = "Затмение"
	desc = {"Власть над тьмой, что вас окружает.
● Театр теней: пассивно
●● Покрывало ночи: Манипуляция + Оккультизм (сложность 7)
●●● Руки Бездны: Манипуляция + Оккультизм (сложность 7)
●●●● Чёрный метаморфоз: Манипуляция + Смелость (сложность 7)
●●●●● Сумеречный облик: пассивно"}
	id = DISCIPLINE_OBTENEBRATION
	icon_state = "obtenebration"
	clan_restricted = TRUE
	power_type = /datum/discipline_power/obtenebration
	signature_clan = VAMPIRE_CLAN_LASOMBRA

/datum/discipline/obtenebration/post_gain(post_gain_applied)
	. = ..()
	if(!post_gain_applied)
		var/datum/action/ritual_drawing/mysticism/mystic = new()
		mystic.Grant(owner)
		mystic.level = level

/datum/discipline/obtenebration/post_loss()
	. = ..()
	for(var/datum/action/action as anything in owner.actions)
		if(istype(action, /datum/action/ritual_drawing/mysticism))
			qdel(action)

/datum/discipline_power/obtenebration
	name = "Obtenebration power name"
	desc = "Obtenebration power description"

	effect_sound = 'sound/effects/magic/voidblink.ogg'

/obj/item/ammo_casing/magic/tentacle/lasombra
	projectile_type = /obj/projectile/tentacle/lasombra
	icon_state = ""

/obj/projectile/tentacle/lasombra
	icon = 'icons/effects/beam.dmi'
	damage_type = BURN
	icon_state = "curse0"

/datum/discipline_power/obtenebration/shadow_play
	name = "Театр теней"
	desc = "Сгустите тени так, чтобы сквозь них ничего нельзя было разглядеть."

	level = 1
	check_flags = DISC_CHECK_CONSCIOUS | DISC_CHECK_CAPABLE | DISC_CHECK_IMMOBILE
	target_type = TARGET_TURF | TARGET_MOB | TARGET_OBJ | TARGET_SELF
	range = 7
	vitae_cost = 1

	multi_activate = TRUE
	duration_length = 1 SCENES
	cooldown_length = 1 TURNS
	frenzy_usable = FALSE

	var/list/shadows = list() // A list of all active shadows
	var/datum/action/clear_shadows/cbutton // The button to clear everything

/datum/discipline_power/obtenebration/shadow_play/activate(target)
	. = ..()
	var/atom/movable/new_shadow = new(target)
	new_shadow.set_light(discipline.level+2, -5) // Ideally, the shadows would be a special thing impenetrable by anyone but the user, but this works for now 	// CORVAX EDIT
	shadows += new_shadow

	if(!cbutton) // Grant the button if it doesn't exist
		cbutton = new(src)
		cbutton.Grant(owner)

	addtimer(CALLBACK(src, .proc/remove_shadow, new_shadow), duration_length) // 3 minute timer per shadow

/datum/discipline_power/obtenebration/shadow_play/proc/remove_shadow(atom/movable/old_shadow)
	if(old_shadow && (old_shadow in shadows)) // Check if shadow still exists
		shadows -= old_shadow
		qdel(old_shadow)

	if(!length(shadows) && cbutton) // Remove the button if there are no shadows left
		cbutton.Remove(owner)
		QDEL_NULL(cbutton)

/datum/discipline_power/obtenebration/shadow_play/proc/remove_all_shadows()
	for(var/atom/movable/all_shadows in shadows)
		qdel(all_shadows)
	shadows.Cut()

	if(cbutton)
		cbutton.Remove(owner)
		QDEL_NULL(cbutton)

/datum/discipline_power/obtenebration/shroud_of_night
	name = "Покрывало ночи"
	desc = "Тени вытягиваются в щупальца и подтаскивают к вам врагов."

	level = 2
	check_flags = DISC_CHECK_CONSCIOUS | DISC_CHECK_CAPABLE | DISC_CHECK_LYING | DISC_CHECK_IMMOBILE
	target_type = TARGET_MOB
	range = 7
	vitae_cost = 0

	aggravating = TRUE
	violates_masquerade = TRUE

	cooldown_length = 5 SECONDS

/datum/discipline_power/obtenebration/shroud_of_night/pre_activation_checks(atom/target)
	if(SSroll.storyteller_roll_datum(owner, difficulty = 7, applic_stats = list(STAT_MANIPULATION, STAT_OCCULT)))
		return TRUE
	return FALSE

/datum/discipline_power/obtenebration/shroud_of_night/activate(mob/living/target)
	. = ..()
	target.Stun(1 SECONDS)
	var/obj/item/ammo_casing/magic/tentacle/lasombra/casing = new (owner.loc)
	casing.fire_casing(target, owner, null, null, null, ran_zone(), 0,  owner)

/datum/discipline_power/obtenebration/arms_of_the_abyss
	name = "Руки Бездны"
	desc = "Тени становятся вашими руками: хватайте и калечьте на расстоянии."

	level = 3
	check_flags = DISC_CHECK_CAPABLE | DISC_CHECK_IMMOBILE
	target_type = TARGET_TURF
	range = 7

	violates_masquerade = TRUE
	cooldown_length = 1 TURNS

	var/list/active_tentacles = list()
	var/aggro_mode = ABYSS_TENTACLE_MODE_AGGRESSIVE

/datum/discipline_power/obtenebration/arms_of_the_abyss/activate(atom/target)
	. = ..()
	var/turf/target_turf = get_turf(target)

	if(target_turf && target_turf.get_lumcount() <= 0.4)
		// Remove any existing tentacles first
		for(var/mob/living/basic/abyss_tentacle/T in active_tentacles)
			if(T && !QDELETED(T))
				T.release_grabbed_mob()
				qdel(T)
		active_tentacles.Cut()

		var/roll = SSroll.storyteller_roll_datum(owner, difficulty = 7, applic_stats = list(STAT_MANIPULATION, STAT_OCCULT), numerical = TRUE)
		var/has_action = !!(locate(/datum/action/aggro_mode) in owner.actions)

		if(!has_action)
			var/datum/action/aggro_mode/A = new(src)
			A.Grant(owner)

		// Create tentacles based on successes
		for(var/i in 1 to roll)
			var/mob/living/basic/abyss_tentacle/new_tentacle
			// For the first tentacle, use the target turf
			if(i == 1 && !target_turf.is_blocked_turf(exclude_mobs = TRUE))
				new_tentacle = new /mob/living/basic/abyss_tentacle(target_turf, owner)
			else
				// For additional tentacles, find nearby valid turfs
				var/list/open_turfs = list()
				for(var/turf/T in orange(3, target_turf))
					if(!T.is_blocked_turf(exclude_mobs = TRUE) && T.get_lumcount() <= 0.4)
						open_turfs += T
				if(open_turfs.len)
					new_tentacle = new /mob/living/basic/abyss_tentacle(pick(open_turfs), owner)

			// if we ended up making a new tentacle add it to our list and inherit set aggro_mode
			if(new_tentacle)
				new_tentacle.ai_controller?.set_blackboard_key(BB_ABYSS_TENTACLE_MODE, aggro_mode)
				active_tentacles += new_tentacle
	else
		to_chat(usr, span_warning("Здесь слишком светло - теням не из чего соткаться!"))
		return FALSE

/datum/discipline_power/obtenebration/black_metamorphosis
	name = "Чёрный метаморфоз"
	desc = "Слейтесь с тьмой внутри себя и облачитесь в броню из теней."

	level = 4
	check_flags = DISC_CHECK_CONSCIOUS | DISC_CHECK_CAPABLE | DISC_CHECK_IMMOBILE
	vitae_cost = 2

	violates_masquerade = TRUE
	toggled = TRUE
	duration_length = 999 SCENES

	var/activating = FALSE
	var/successful = FALSE

/datum/discipline_power/obtenebration/black_metamorphosis/pre_activation_checks()	// CORVAX EDIT
	. = ..()
	if(!.)
		return FALSE

	if(activating)
		to_chat(owner, span_warning("Чёрный метаморфоз уже начался!"))
		return FALSE

	if(owner.get_generation() >= 10)
		activating = TRUE
		to_chat(owner, span_warning("Тело начинает сливаться с тенями..."))
		if(do_after(owner, 2 TURNS, timed_action_flags = (IGNORE_USER_LOC_CHANGE | IGNORE_TARGET_LOC_CHANGE | IGNORE_HELD_ITEM), interaction_key = disc_interaction_key))
			return TRUE
	else if(owner.get_generation() <= 9)
		activating = TRUE
		to_chat(owner, span_warning("Тело стремительно сливается с тенями..."))
		if(do_after(owner, 1 TURNS, timed_action_flags = (IGNORE_USER_LOC_CHANGE | IGNORE_TARGET_LOC_CHANGE | IGNORE_HELD_ITEM), interaction_key = disc_interaction_key))
			return TRUE

	activating = FALSE
	return FALSE

/datum/discipline_power/obtenebration/black_metamorphosis/activate()
	. = ..()
	activating = FALSE
	var/roll = SSroll.storyteller_roll_datum(owner, difficulty = 7, applic_stats = list(STAT_MANIPULATION, STAT_COURAGE))
	switch(roll)
		if(ROLL_SUCCESS)
			successful = TRUE
			owner.damage_resistance += 25 // CRIMSON EDIT ADD - Makes Obtenebration not as strong as some other stuff
			animate(owner, color = "#000000", time = 1 SECONDS, loop = 1)
			to_chat(owner, span_green("Вы сливаетесь с тенями воедино!"))
		if(ROLL_FAILURE)
			to_chat(owner, span_warning("Тени не желают вам подчиняться!"))
			deactivate()
		if(ROLL_BOTCH)
			owner.apply_damage(60, AGGRAVATED) // 2 levels of lethal damage on a botch	// CORVAX EDIT - not so easy
			to_chat(owner, span_danger("Слиться с тенями не удалось - они набрасываются на вас!"))
			deactivate()

/datum/discipline_power/obtenebration/black_metamorphosis/deactivate()
	. = ..()
	if(!successful)
		return
	to_chat(owner, span_notice("Тени сползают с вашего тела."))
	playsound(owner.loc, 'sound/effects/magic/voidblink.ogg', 50, FALSE)
	owner.damage_resistance -= 25 // CRIMSON EDIT - Reduces Strength of Obetenebration 4
	animate(owner, color = initial(owner.color), time = 1 SECONDS, loop = 1)

/datum/discipline_power/obtenebration/tenebrous_form
	name = "Сумеречный облик"
	desc = "Станьте тенью: вам страшны лишь огонь, солнечный свет и магия!"

	level = 5
	check_flags = DISC_CHECK_CONSCIOUS | DISC_CHECK_CAPABLE | DISC_CHECK_IMMOBILE | DISC_CHECK_LYING
	vitae_cost = 3
	duration_length = 999 SCENES
	toggled = TRUE

	violates_masquerade = TRUE

	cooldown_length = 1 TURNS
	var/activating = FALSE
	var/saved_density

/datum/discipline_power/obtenebration/tenebrous_form/pre_activation_checks()
	. = ..()
	if(activating) // Prevent multi-activation while the do_after is ongoing
		to_chat(owner, span_warning("Вы уже принимаете Сумеречный облик!"))
		return FALSE

	// do_after timer based on generation; gen 9 and below can spend more BP per turn, so it activates faster
	if(owner.get_generation() >= 10)
		activating = TRUE
		to_chat(owner, span_warning("Тело медленно расплывается чернильным пятном тени..."))
		if(do_after(owner, 3 TURNS, timed_action_flags = (IGNORE_USER_LOC_CHANGE | IGNORE_TARGET_LOC_CHANGE | IGNORE_HELD_ITEM), interaction_key = disc_interaction_key))
			return TRUE
	else if(owner.get_generation() == 9)
		activating = TRUE
		to_chat(owner, span_warning("Тело расплывается чернильным пятном тени..."))
		if(do_after(owner, 2 TURNS, timed_action_flags = (IGNORE_USER_LOC_CHANGE | IGNORE_TARGET_LOC_CHANGE | IGNORE_HELD_ITEM), interaction_key = disc_interaction_key))
			return TRUE
	else if(owner.get_generation() <= 8)
		activating = TRUE
		to_chat(owner, span_warning("Тело стремительно расплывается чернильным пятном тени..."))
		if(do_after(owner, 1 TURNS, timed_action_flags = (IGNORE_USER_LOC_CHANGE | IGNORE_TARGET_LOC_CHANGE | IGNORE_HELD_ITEM), interaction_key = disc_interaction_key))
			return TRUE

/datum/discipline_power/obtenebration/tenebrous_form/activate()
	. = ..()
	activating = FALSE
	playsound(owner.loc, 'sound/effects/magic/voidblink.ogg', 50, FALSE)
	MODIFY_PHYSIOLOGY(owner, BRUTE, 0.1)
	MODIFY_PHYSIOLOGY(owner, BURN, 2)
	MODIFY_PHYSIOLOGY(owner, AGGRAVATED, 0.1)
	MODIFY_PHYSIOLOGY(owner, STAMINA, 0.1)
	MODIFY_PHYSIOLOGY(owner, BRAIN, 0.1)
	animate(owner, color = "#000000", time = 3 SECONDS, loop = 1, alpha = 50)	// CORVAX EDIT

	apply_wibbly_filters(owner)	// CORVAX EDIT

	ADD_TRAIT(owner, TRAIT_STUNIMMUNE, MAGIC_TRAIT)
	ADD_TRAIT(owner, TRAIT_PUSHIMMUNE, MAGIC_TRAIT)
	ADD_TRAIT(owner, TRAIT_NOBLOOD, MAGIC_TRAIT)
	ADD_TRAIT(owner, TRAIT_PACIFISM, MAGIC_TRAIT) // Can't physically attack while in this form
	ADD_TRAIT(owner, TRAIT_HANDS_BLOCKED, MAGIC_TRAIT)	// CORVAX EDIT
	ADD_TRAIT(owner, TRAIT_MOVE_FLYING, MAGIC_TRAIT) // Flying to simulate being unaffected by gravity	// CORVAX EDIT
	ADD_TRAIT(owner, TRAIT_PIERCEIMMUNE, MAGIC_TRAIT)	//Stops bullets from embedding and taser electrodes no longer connect
	owner.pass_flags |= (PASSDOORS | PASSTABLE | PASSSTRUCTURE | PASSVEHICLE | PASSMOB | PASSGLASS) // Phase through doors & fences / tables / machines, dumpsters, barrels, lampposts	// CORVAX EDIT


	saved_density = owner.density
	owner.density = FALSE

/datum/discipline_power/obtenebration/tenebrous_form/deactivate()
	. = ..()
	to_chat(owner, span_notice("Вы возвращаетесь в привычный облик."))
	playsound(owner.loc, 'sound/effects/magic/voidblink.ogg', 50, FALSE)
	MODIFY_PHYSIOLOGY(owner, BRUTE, 10)
	MODIFY_PHYSIOLOGY(owner, BURN, 0.5)
	MODIFY_PHYSIOLOGY(owner, AGGRAVATED, 10)
	MODIFY_PHYSIOLOGY(owner, STAMINA, 10)
	MODIFY_PHYSIOLOGY(owner, BRAIN, 10)
	animate(owner, color = initial(owner.color), time = 3 SECONDS, loop = 1, alpha = 255)	// CORVAX EDIT

	remove_wibbly_filters(owner)	// CORVAX EDIT

	REMOVE_TRAIT(owner, TRAIT_STUNIMMUNE, MAGIC_TRAIT)
	REMOVE_TRAIT(owner, TRAIT_PUSHIMMUNE, MAGIC_TRAIT)
	REMOVE_TRAIT(owner, TRAIT_NOBLOOD, MAGIC_TRAIT)
	REMOVE_TRAIT(owner, TRAIT_PACIFISM, MAGIC_TRAIT)
	REMOVE_TRAIT(owner, TRAIT_HANDS_BLOCKED, MAGIC_TRAIT)	// CORVAX EDIT
	REMOVE_TRAIT(owner, TRAIT_MOVE_FLYING, MAGIC_TRAIT)	// CORVAX EDIT
	REMOVE_TRAIT(owner, TRAIT_PIERCEIMMUNE, MAGIC_TRAIT)	//Stops bullets from embedding and taser electrodes no longer connect
	owner.pass_flags &= ~(PASSDOORS | PASSTABLE | PASSSTRUCTURE | PASSVEHICLE | PASSMOB | PASSGLASS)	// CORVAX EDIT

	owner.density = saved_density

//ACTIONS

// Aggro mode control for Arms of the Abyss
/datum/action/aggro_mode
	name = "Управление щупальцами"
	desc = "Переключает поведение Рук Бездны"
	button_icon = 'modular_darkpack/master_files/icons/hud/screen_gen.dmi'
	button_icon_state = "harm"
	var/current_mode = ABYSS_TENTACLE_MODE_AGGRESSIVE
	var/datum/discipline_power/obtenebration/arms_of_the_abyss/abyss_power

/datum/action/aggro_mode/New(Target)
	. = ..()
	abyss_power = Target
	current_mode = abyss_power.aggro_mode

/datum/action/aggro_mode/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return

	if(!owner || !isliving(owner))
		return

	var/mob/living/carbon/human/tentacle_owner = owner

	if(!istype(tentacle_owner))
		return

	var/list/options = list(
		"Агрессивный (хватать и ранить)" = ABYSS_TENTACLE_MODE_AGGRESSIVE,
		"Сдерживание (хватать и удерживать, не раня)" = ABYSS_TENTACLE_MODE_CONTROL,
		"Пассивный (не нападать и не хватать)" = ABYSS_TENTACLE_MODE_PASSIVE
	)

	var/picked = tgui_input_list(tentacle_owner, "Выберите поведение щупалец", "Режим щупалец", options)
	if(!picked || !tentacle_owner)
		return
	var/select = options[picked]
	if(!abyss_power)
		return
	abyss_power.aggro_mode = select
	current_mode = select

	var/tentacles = 0
	for(var/mob/living/basic/abyss_tentacle/T in abyss_power?.active_tentacles)
		if(T && !QDELETED(T))
			var/was_passive = (T.ai_controller?.blackboard[BB_ABYSS_TENTACLE_MODE] == ABYSS_TENTACLE_MODE_PASSIVE)
			T.ai_controller?.set_blackboard_key(BB_ABYSS_TENTACLE_MODE, abyss_power.aggro_mode)
			tentacles++

			if(select == ABYSS_TENTACLE_MODE_PASSIVE && T.ai_controller?.blackboard[BB_ABYSS_TENTACLE_GRABBED])
				T.release_grabbed_mob()
			else if(was_passive && select != ABYSS_TENTACLE_MODE_PASSIVE)
				T.recently_released.Cut()

	if(tentacles)
		to_chat(tentacle_owner, span_notice("Режим щупалец: [picked]."))
		update_button_icon()

/datum/action/aggro_mode/proc/update_button_icon()
	switch(current_mode)
		if(ABYSS_TENTACLE_MODE_AGGRESSIVE)
			button_icon_state = "harm"
		if(ABYSS_TENTACLE_MODE_CONTROL)
			button_icon_state = "grab"
		if(ABYSS_TENTACLE_MODE_PASSIVE)
			button_icon_state = "disarm"
	build_all_button_icons()

// Shadow removal button for Shadow Play
/datum/action/clear_shadows
	name = "Развеять тени"
	desc = "Развеивает все тени, созданные Театром теней"
	button_icon = 'icons/mob/effects/genetics.dmi'
	button_icon_state = "shadow_portal"
	var/datum/discipline_power/obtenebration/shadow_play/power

/datum/action/clear_shadows/New(Target)
	. = ..()
	power = Target

/datum/action/clear_shadows/Trigger(mob/clicker, trigger_flags)
	. = ..()
	if(!.)
		return
	if(!power)
		return FALSE
	power.remove_all_shadows()

//CORVAX EDIT START
/datum/discipline_power/obtenebration/tenebrous_form/post_gain(post_gain_applied)
	. = ..()
	if(owner)
		RegisterSignal(owner, COMSIG_LIVING_DEATH, PROC_REF(on_owner_death), override = TRUE)

/// Drops the shadow form, and with it the flight, when its owner dies
/datum/discipline_power/obtenebration/tenebrous_form/proc/on_owner_death(mob/living/source, gibbed)
	SIGNAL_HANDLER
	if(active && source == owner)
		try_deactivate(direct = TRUE)
//CORVAX EDIT END

/mob/living/carbon/human/npc/police
	aggressive = TRUE
	my_backup_weapon_type = /obj/item/melee/baton/vamp
	var/mob/living/carbon/human/arresting_criminal
	var/mob/living/carbon/human/arrested_criminal
	var/was_staying_before_arrest = FALSE

/mob/living/carbon/human/npc/police/Initialize(mapload)
	. = ..()

	AssignSocialRole(/datum/socialrole/police)

/mob/living/carbon/human/npc/police/LateInitialize()
	. = ..()

	equip_npc_handcuffs()

/// A resident normally returns to its post even when staying. Custody takes
/// precedence over that return, but must not strand an officer in water.
/mob/living/carbon/human/npc/police/needs_route()
	if((arresting_criminal || arrested_criminal) && !npc_open_water(loc))
		return FALSE
	return ..()

/mob/living/carbon/human/npc/police/Life()
	. = ..()

	if(arresting_criminal)
		return
	if(arrested_criminal)
		if(!QDELETED(arrested_criminal) && arrested_criminal.stat != DEAD && arrested_criminal.handcuffed)
			return
		arrested_criminal = null
		staying = was_staying_before_arrest
		COOLDOWN_RESET(src, choose_path_cooldown)
		SShumannpcpool.wake(src)

	if (IS_UNCONSCIOUS_OR_CRIT(src))
		return
	if (!prob(10))
		return

	INVOKE_ASYNC(src, PROC_REF(check_for_criminals))

/mob/living/carbon/human/npc/police/check_for_criminals()
	if(arresting_criminal || arrested_criminal)
		return
	return ..()

/mob/living/carbon/human/npc/police/respond_to_danger(mob/living/target)
	if(arresting_criminal && arresting_criminal != target)
		arresting_criminal = null
		staying = was_staying_before_arrest

	var/mob/living/carbon/human/human_target
	if(ishuman(target))
		human_target = target

	if(human_target && human_target.z == z && can_arrest_criminal(human_target))
		if(arresting_criminal == human_target)
			return

		if(!Adjacent(human_target))
			if(!pulledby)
				face_atom(human_target)
				start_routine_walk(/datum/move_loop/has_target/dist_bound/move_to/npc_chase, human_target, 1)
			return

		var/obj/item/restraints/handcuffs/cuffs = get_arrest_cuffs()
		arresting_criminal = human_target
		was_staying_before_arrest = staying
		staying = TRUE
		end_combat()
		stop_npc_movement()
		INVOKE_ASYNC(src, PROC_REF(attempt_criminal_arrest), human_target, cuffs)
		return

	if(iscarbon(target))
		var/mob/living/carbon/carbon_target = target
		if(carbon_target.handcuffed)
			end_combat()
			return

	return ..()

/mob/living/carbon/human/npc/police/proc/get_arrest_cuffs()
	if(istype(l_store, /obj/item/restraints/handcuffs))
		return l_store
	if(istype(r_store, /obj/item/restraints/handcuffs))
		return r_store

/mob/living/carbon/human/npc/police/proc/can_arrest_criminal(mob/living/carbon/human/target)
	if(!target || QDELETED(target) || target.stat == DEAD || target.handcuffed || target.warrant_points > 5)
		return FALSE
	if(!IS_UNCONSCIOUS_OR_CRIT(target) && !HAS_TRAIT(target, TRAIT_TORPOR))
		return FALSE
	if(!target.canBeHandcuffed() || HAS_TRAIT(target, TRAIT_NO_CUFF))
		return FALSE
	return !isnull(get_arrest_cuffs())

/mob/living/carbon/human/npc/police/proc/attempt_criminal_arrest(mob/living/carbon/human/target, obj/item/restraints/handcuffs/cuffs)
	if(QDELETED(src) || arresting_criminal != target)
		return
	if(QDELETED(target) || QDELETED(cuffs))
		arresting_criminal = null
		staying = was_staying_before_arrest
		if(!QDELETED(target))
			Aggro(target)
		return
	if(target.stat == DEAD || (!IS_UNCONSCIOUS_OR_CRIT(target) && !HAS_TRAIT(target, TRAIT_TORPOR)) || !can_arrest_criminal(target))
		arresting_criminal = null
		staying = was_staying_before_arrest
		Aggro(target)
		return

	cuffs.attempt_to_cuff(target, src)
	// A direct attack may have interrupted this arrest during the do_after.
	if(QDELETED(src) || arresting_criminal != target)
		return

	arresting_criminal = null
	if(QDELETED(target) || target.stat == DEAD || (danger_source && danger_source != target))
		staying = was_staying_before_arrest
		return
	if(target.handcuffed)
		arrested_criminal = target
		stop_npc_movement()
		return

	staying = was_staying_before_arrest
	Aggro(target)

// There was a todo here for creating a npc that stands still. But it seems like we did implement that behavoir
/mob/living/carbon/human/npc/police/static
	// fights_anyway = TRUE
	staying = TRUE

/*
/mob/living/carbon/human/npc/police/Initialize(mapload)
	. = ..()

	if(prob(66))
		set_body_model(FAT_BODY_MODEL)
*/

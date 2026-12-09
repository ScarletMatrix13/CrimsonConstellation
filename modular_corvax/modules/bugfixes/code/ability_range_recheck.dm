/**
 * Re-checks a targeted power once the caster has waited on a prompt or a timed action.
 *
 * can_activate() checks range, direct sight and the target's state only before activation.
 * A power that sleeps afterwards (tgui input, radial menu, do_after without the target)
 * lets the caster walk away while the window is open and still hit the target from anywhere,
 * so such a power calls this before it touches the target.
 *
 * Arguments:
 * * target - what the power is being used on.
 * * alert - whether the caster is told why the power fizzled.
 */
/datum/discipline_power/proc/can_still_affect(atom/target, alert = TRUE)
	if(QDELETED(owner) || QDELETED(target))
		return FALSE
	if((check_flags & DISC_CHECK_CONSCIOUS) && HAS_TRAIT(owner, TRAIT_KNOCKEDOUT))
		return FALSE
	if(target == owner)
		return TRUE

	// get_dist() ignores z, and activation allows a target seen on a connected level (through open space), so only an unrelated level is out of reach
	var/turf/our_turf = get_turf(owner)
	var/turf/target_turf = get_turf(target)
	if(!our_turf || !target_turf || !(target_turf.z in SSmapping.get_connected_levels(our_turf)) || get_dist(our_turf, target_turf) > range)
		if(alert)
			to_chat(owner, span_warning("[capitalize(target.declent_ru(NOMINATIVE))] слишком далеко!"))
		return FALSE

	if((check_flags & DISC_CHECK_DIRECT_SEE) && !can_see(owner, target, range))
		if(alert)
			to_chat(owner, span_warning("Чтобы применить \"[src]\", нужно видеть цель напрямую!"))
		return FALSE

	if((target_type & TARGET_LIVING) && isliving(target))
		var/mob/living/living_target = target
		if(living_target.stat == DEAD)
			if(alert)
				to_chat(owner, span_warning("\"[src]\" не действует на мёртвых!"))
			return FALSE

	return TRUE

/// Eye Drink takes the eyes of a corpse next to the caster; the corpse's spirit may answer for minutes.
/datum/action/cooldown/power/gift/eye_drink/proc/can_still_drink(mob/living/carbon/human/human_target, obj/item/organ/eyes/victim_eyeballs)
	if(QDELETED(owner) || HAS_TRAIT(owner, TRAIT_KNOCKEDOUT))
		return FALSE
	if(QDELETED(human_target) || QDELETED(victim_eyeballs) || human_target.stat != DEAD || victim_eyeballs.owner != human_target || !(human_target in range(1, owner)))
		to_chat(owner, span_warning("Нужно оставаться рядом с мертвецом, пока его глаза при нём."))
		return FALSE
	return TRUE

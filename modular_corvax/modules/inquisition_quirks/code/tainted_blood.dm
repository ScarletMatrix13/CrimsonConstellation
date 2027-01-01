/**
 * The holder's blood hurts a Kindred who feeds directly from them.
 */
/datum/quirk/darkpack/inquisition/tainted_blood
	name = "Tainted Blood"
	ru_name = "Испорченная кровь (Общество)"
	desc = "Ваша кровь ядовита для вампиров. Первый же глоток причиняет им боль и вызывает рвоту, а вы приходите в себя. Доступно только Обществу Леопольда."
	icon = FA_ICON_DROPLET_SLASH
	value = 5
	ttrpg_sources = list(/datum/source_book/vtm20/hunterhunted2)

/**
 * Reject a Kindred's sip unless the holder has gained a full splat.
 *
 * Arguments:
 * * victim - Character being bitten.
 */
/mob/living/carbon/human/proc/is_tainted_sip(mob/living/victim)
	if(!victim.get_quirk(/datum/quirk/darkpack/inquisition/tainted_blood))
		return FALSE
	return !victim.get_full_splat() && !!get_kindred_splat(src)

/// TRUE when the bite was rejected, so the victim wakes up and remembers it.
/datum/status_effect/kissed/var/cut_short = FALSE

/**
 * Hurt the vampire, break their grab and wake the victim, unless the sip took their last blood.
 *
 * Arguments:
 * * victim - Character who has already lost the blood point.
 */
/mob/living/carbon/human/proc/suffer_tainted_blood(mob/living/victim)
	if(victim.bloodpool <= 0)
		handle_drink_dry(victim)
	to_chat(src, span_userdanger("Кровь обжигает вам горло!"))
	adjust_brute_loss(10)
	// An aggressive grab would keep the victim helpless even awake.
	stop_pulling()
	var/datum/status_effect/kissed/kiss = victim.has_status_effect(/datum/status_effect/kissed)
	// A painful bite never put the victim to sleep.
	if(!kiss || victim.stat == DEAD)
		return
	kiss.cut_short = TRUE
	qdel(kiss)
	victim.SetSleeping(0)
	victim.SetParalyzed(0, TRUE)
	to_chat(victim, span_notice("Оцепенение спадает, и вы приходите в себя."))

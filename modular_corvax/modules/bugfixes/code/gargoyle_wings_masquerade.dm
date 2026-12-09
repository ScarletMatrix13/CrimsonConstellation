/obj/item/organ/wings/functional/gargoyle
	/// Throttles the spread wings Masquerade check to once per turn
	COOLDOWN_DECLARE(wings_masquerade_cooldown)

/obj/item/organ/wings/functional/gargoyle/on_life(seconds_per_tick)
	. = ..()
	if(!COOLDOWN_FINISHED(src, wings_masquerade_cooldown))
		return
	COOLDOWN_START(src, wings_masquerade_cooldown, 1 TURNS)
	if(!wings_seen())
		return
	var/mob/living/carbon/human/human_owner = owner
	if(!istype(human_owner) || !human_owner.has_conscious_witness())
		return
	SEND_SIGNAL(owner, COMSIG_MASQUERADE_VIOLATION, wings_open ? "летает на крыльях" : "ходит с расправленными крыльями")

/// Whether onlookers can see the spread wings for what they are
/obj/item/organ/wings/functional/gargoyle/proc/wings_seen()
	var/datum/bodypart_overlay/mutant/wings/functional/gargoyle/overlay = bodypart_overlay
	if(overlay.hidden || (owner.obscured_slots & overlay.slot_blocker))
		return FALSE
	var/datum/action/gargoyle_statue_form/statue = locate() in owner.actions
	return !statue?.active

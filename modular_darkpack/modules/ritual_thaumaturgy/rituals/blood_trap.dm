/obj/ritual_rune/thaumaturgy/blood_trap
	name = "ward"
	ru_name = "Охранный знак"
	desc = "Создаёт Кровавую ловушку, что оберегает тремера и его домен."
	icon_state = "rune2"
	word = "DUH'K-A'U"

/obj/ritual_rune/thaumaturgy/blood_trap/complete()
	. = ..()
	if(!activated)
		activated = TRUE
		alpha = 28
		var/list/activator_faction = last_activator?.get_faction() // CORVAX EDIT ADD
		if(activator_faction)	// CORVAX EDIT ADD
			activator_bonus = last_activator.thaum_damage_plus
			faction = activator_faction.Copy() // CORVAX EDIT CHANGE - ORIGINAL: faction = last_activator.faction.Copy()
			faction -= FACTION_NEUTRAL
		AddElement(/datum/element/connect_loc, list(COMSIG_ATOM_ENTERED = PROC_REF(on_crossed)))

/obj/ritual_rune/thaumaturgy/blood_trap/proc/on_crossed(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	SIGNAL_HANDLER

	if(isliving(arrived) && activated)
		var/mob/living/L = arrived
		if(length(L.get_faction() & faction)) // CORVAX EDIT CHANGE - ORIGINAL: if(length(L.faction & faction))
			return
		L.adjust_fire_loss(50 + activator_bonus)
		log_combat(last_activator || src, L, "burned", addition = "with a ward rune at [loc_name(src)] ([50 + activator_bonus] burn damage)") // CORVAX EDIT CHANGE
		playsound(loc, 'modular_darkpack/modules/powers/sounds/thaum.ogg', 50, FALSE)
		qdel(src)

/obj/ritual_rune/thaumaturgy/blood_trap/Destroy()
	if(loc)
		UnregisterSignal(loc, COMSIG_ATOM_ENTERED)
	return ..()

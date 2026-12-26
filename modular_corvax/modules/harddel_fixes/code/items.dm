/// The feed effect stayed in active_displays and vis_contents when the camera turned off without an appearance update
/obj/machinery/status_display/evac/proc/on_greenscreen_deleted(obj/effect/abstract/greenscreen_display/display)
	SIGNAL_HANDLER
	vis_contents -= display
	LAZYREMOVE(active_displays, display)
	update_appearance()

/// The urn held its owner and the power held the urn, smashing it or deleting the owner left a hard delete behind
/obj/item/storage/urn/proc/set_owner(mob/living/new_owner)
	own = new_owner
	RegisterSignal(new_owner, COMSIG_QDELETING, PROC_REF(on_owner_deleted))

/obj/item/storage/urn/proc/on_owner_deleted(datum/source)
	SIGNAL_HANDLER
	own = null

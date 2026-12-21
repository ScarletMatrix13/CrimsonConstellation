/// Festive snow drawn as a turf overlay, it outlives ChangeTurf and melts in explosions like the decal object it replaces
/datum/element/snow_cover
	element_flags = ELEMENT_DETACH_ON_HOST_DESTROY
	var/mutable_appearance/snow

/datum/element/snow_cover/Attach(datum/target)
	. = ..()
	if(!isturf(target))
		return ELEMENT_INCOMPATIBLE
	snow ||= make_snow()
	RegisterSignal(target, COMSIG_ATOM_UPDATE_OVERLAYS, PROC_REF(add_snow), override = TRUE)
	RegisterSignal(target, COMSIG_TURF_CHANGE, PROC_REF(on_turf_change), override = TRUE)
	RegisterSignals(target, list(COMSIG_ATOM_EX_ACT, COMSIG_ATOM_BLOB_ACT), PROC_REF(Detach), override = TRUE)
	var/turf/snowy_turf = target
	snowy_turf.update_appearance(UPDATE_OVERLAYS)

/datum/element/snow_cover/Detach(turf/source)
	UnregisterSignal(source, list(COMSIG_ATOM_UPDATE_OVERLAYS, COMSIG_TURF_CHANGE, COMSIG_ATOM_EX_ACT, COMSIG_ATOM_BLOB_ACT))
	if(!QDELING(source))
		source.update_appearance(UPDATE_OVERLAYS)
	return ..()

/datum/element/snow_cover/proc/make_snow()
	var/mutable_appearance/snow_look = new()
	snow_look.icon = /obj/effect/decal/snow_overlay::icon
	snow_look.icon_state = /obj/effect/decal/snow_overlay::icon_state
	snow_look.layer = /obj/effect/decal/snow_overlay::layer
	snow_look.alpha = /obj/effect/decal/snow_overlay::alpha
	snow_look.appearance_flags = RESET_COLOR | RESET_ALPHA
	return snow_look

/datum/element/snow_cover/proc/add_snow(atom/source, list/overlay_list)
	SIGNAL_HANDLER
	overlay_list += snow

/datum/element/snow_cover/proc/on_turf_change(turf/source, path, list/new_baseturfs, flags, list/post_change_callbacks)
	SIGNAL_HANDLER
	post_change_callbacks += CALLBACK(src, PROC_REF(cover_changed_turf))

/// Same rule as /obj/effect/decal/proc/NeverShouldHaveComeHere
/datum/element/snow_cover/proc/cover_changed_turf(turf/changed)
	if(isclosedturf(changed) || (isgroundlessturf(changed) && !GET_TURF_BELOW(changed)))
		return
	changed.AddElement(/datum/element/snow_cover)

/// Snow stays through a change to another open turf and goes away under a wall or in an explosion, as the old decal object did
/datum/unit_test/snow_cover
	var/original_turf_type

/datum/unit_test/snow_cover/Run()
	var/turf/snowy = run_loc_floor_bottom_left
	original_turf_type = snowy.type
	snowy.AddElement(/datum/element/snow_cover)
	TEST_ASSERT(has_snow(snowy), "the element added no snow")

	snowy.ChangeTurf(/turf/open/floor/plating)
	TEST_ASSERT(has_snow(snowy), "snow was lost when the turf changed to plating")

	snowy.ChangeTurf(/turf/closed/wall)
	TEST_ASSERT(!has_snow(snowy), "snow stayed on a wall")

	snowy.ChangeTurf(/turf/open/floor/plating)
	snowy.AddElement(/datum/element/snow_cover)
	SEND_SIGNAL(snowy, COMSIG_ATOM_EX_ACT, EXPLODE_LIGHT)
	TEST_ASSERT(!has_snow(snowy), "snow survived an explosion")

/datum/unit_test/snow_cover/Destroy()
	run_loc_floor_bottom_left.RemoveElement(/datum/element/snow_cover)
	run_loc_floor_bottom_left.ChangeTurf(original_turf_type)
	return ..()

/datum/unit_test/snow_cover/proc/has_snow(turf/checked)
	var/list/new_overlays = list()
	SEND_SIGNAL(checked, COMSIG_ATOM_UPDATE_OVERLAYS, new_overlays)
	for(var/mutable_appearance/overlay as anything in new_overlays)
		if(overlay.icon_state == /obj/effect/decal/snow_overlay::icon_state)
			return TRUE
	return FALSE

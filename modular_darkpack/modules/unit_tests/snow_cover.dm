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

/// Winter grass sits on its own tile, has something to show under the snow and takes footprints
/datum/unit_test/snowy_grass
	var/original_turf_type
	var/original_outdoors
	var/original_festive
	var/original_allow_holidays

/datum/unit_test/snowy_grass/Run()
	var/turf/ground = run_loc_floor_bottom_left
	var/area/ground_area = ground.loc
	original_turf_type = ground.type
	original_outdoors = ground_area.outdoors
	original_festive = GLOB.holidays?[FESTIVE_SEASON]
	original_allow_holidays = CONFIG_GET(flag/allow_holidays)
	ground_area.outdoors = TRUE
	CONFIG_SET(flag/allow_holidays, TRUE)
	LAZYSET(GLOB.holidays, FESTIVE_SEASON, TRUE)

	var/turf/open/misc/grass/grass = ground.ChangeTurf(/turf/open/misc/grass)
	var/matrix/shift = matrix(grass.transform)
	TEST_ASSERT(!shift.c && !shift.f, "winter grass is drawn [shift.c],[shift.f] pixels off its tile")
	TEST_ASSERT(icon_exists(grass.icon, grass.icon_state), "winter grass has no sprite under the snow")

	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human/consistent, grass)
	var/overlays_before = length(grass.update_overlays())
	walker.forceMove(get_step(grass, EAST))
	walker.forceMove(grass)
	TEST_ASSERT(length(grass.update_overlays()) > overlays_before, "a human left no footprints on winter grass")

/datum/unit_test/snowy_grass/Destroy()
	var/area/ground_area = run_loc_floor_bottom_left.loc
	ground_area.outdoors = original_outdoors
	CONFIG_SET(flag/allow_holidays, original_allow_holidays)
	if(original_festive)
		GLOB.holidays[FESTIVE_SEASON] = original_festive
	else
		LAZYREMOVE(GLOB.holidays, FESTIVE_SEASON)
	SEND_SIGNAL(run_loc_floor_bottom_left, COMSIG_ATOM_EX_ACT, EXPLODE_LIGHT)
	run_loc_floor_bottom_left.ChangeTurf(original_turf_type)
	return ..()

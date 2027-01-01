/turf/open
	/// How much fuel this open turf provides to turf fires
	var/flammability = 0.2 // TURF_FIRE
	var/obj/effect/abstract/turf_fire/turf_fire // TURF_FIRE

	var/snow_overlay // DECOR

/turf/open/Initialize(mapload)
	. = ..()
	// DECOR
	var/area/my_area = astype(loc)
	if(snow_overlay && my_area?.outdoors && check_holidays(FESTIVE_SEASON))
		add_festive_snow() // CORVAX EDIT CHANGE - SENDMAPS_LOAD - ORIGINAL: new snow_overlay(src) // MERRRRRRRRRRY CHRISTMAS

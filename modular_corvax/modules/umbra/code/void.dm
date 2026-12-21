/turf/open/umbra
	/// One air for every impassable tile, nobody stands there to breathe it
	var/static/datum/gas_mixture/immutable/planetary/void_air

/turf/open/umbra/Initialize(mapload)
	var/is_void = density && !(locate(/obj/minespot) in src)
	if(is_void)
		blocks_air = TRUE
		init_air = FALSE
	. = ..()
	if(!is_void)
		return
	if(!void_air)
		void_air = new
		void_air.parse_string_immutable(initial_gas_mix)
	air = void_air
	// Set after the parent call, so the turf gets neither a lighting object nor the starlight overlay
	space_lit = TRUE

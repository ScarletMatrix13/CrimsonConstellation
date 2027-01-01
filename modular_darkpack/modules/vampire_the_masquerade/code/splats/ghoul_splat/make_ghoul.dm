/mob/living/proc/make_ghoul(mob/living/domitor)
	RETURN_TYPE(/datum/splat/vampire/ghoul)

	. = add_splat(/datum/splat/vampire/ghoul, domitor) // CORVAX EDIT CHANGE - ORIGINAL: return add_splat(/datum/splat/vampire/ghoul, domitor)
	if(. && domitor) // CORVAX EDIT ADD
		log_combat(domitor, src, "ghouled") // CORVAX EDIT ADD

/mob/living/carbon/human/splat/ghoul
	auto_splats = list(/datum/splat/vampire/ghoul)

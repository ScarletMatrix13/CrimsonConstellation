/mob/dead/observer
	has_emotion = TRUE

/mob/dead/observer/Initialize(mapload)
	// Keep the body's soul even if ghostize() clears the mind or the corpse turns to dust.
	var/mob/living/body = astype(loc)
	if(body)
		necromantic_soul = body.get_necromantic_soul()
	return ..()

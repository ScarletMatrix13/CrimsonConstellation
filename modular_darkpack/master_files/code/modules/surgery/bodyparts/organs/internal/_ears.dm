/obj/item/organ/ears/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/selling/organ, 150, "organ", TRUE, -1, 0)

/obj/item/organ/heart/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/selling/organ, 1200, "organ", TRUE, -1, 0)

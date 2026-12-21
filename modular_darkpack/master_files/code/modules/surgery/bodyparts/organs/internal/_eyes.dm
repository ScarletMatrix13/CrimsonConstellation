/obj/item/organ/eyes/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/selling/organ, 300, "organ", TRUE, -1, 0)

/obj/item/organ/lungs/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/selling/organ, 1000, "organ", TRUE, -1, 0)

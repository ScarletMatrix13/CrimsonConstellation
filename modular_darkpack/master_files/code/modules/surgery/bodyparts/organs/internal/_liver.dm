/obj/item/organ/liver/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/selling/organ, 300, "organ", TRUE, -1, 0)

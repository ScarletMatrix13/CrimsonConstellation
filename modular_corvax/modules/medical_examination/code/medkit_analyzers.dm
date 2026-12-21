/// tg medkits still reach players through the black market, mapped kits and dumpster loot; the analyzers packed in them go away with the rest.
/obj/item/storage/medkit/Initialize(mapload)
	. = ..()
	for(var/obj/item/healthanalyzer/analyzer in src)
		qdel(analyzer)

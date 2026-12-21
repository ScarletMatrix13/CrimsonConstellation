// Invisible landmarks still counted against every client's view each tick, so they leave only their turf behind
GLOBAL_LIST_EMPTY(npc_wall_turfs)
GLOBAL_LIST_EMPTY(npc_beacon_turfs)
GLOBAL_LIST_EMPTY(npc_ability_turfs)

/obj/effect/landmark/npcwall/Initialize(mapload)
	. = ..()
	return mark_npc_turf(GLOB.npc_wall_turfs)

/obj/effect/landmark/npcbeacon/Initialize(mapload)
	. = ..()
	return mark_npc_turf(GLOB.npc_beacon_turfs)

/obj/effect/landmark/npcability/Initialize(mapload)
	. = ..()
	return mark_npc_turf(GLOB.npc_ability_turfs)

/obj/effect/landmark/proc/mark_npc_turf(list/marked_turfs)
	var/turf/landmark_turf = get_turf(src)
	if(landmark_turf)
		marked_turfs[landmark_turf] = TRUE
	return INITIALIZE_HINT_QDEL

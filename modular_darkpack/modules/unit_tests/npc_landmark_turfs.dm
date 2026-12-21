/// NPC wall, beacon and ability landmarks are deleted at init and leave their turf in the lists NPC pathing reads
/datum/unit_test/npc_landmark_turfs
	test_flags = UNIT_TEST_MAP_TEST

/datum/unit_test/npc_landmark_turfs/Run()
	for(var/obj/effect/landmark/landmark as anything in GLOB.landmarks_list)
		if(istype(landmark, /obj/effect/landmark/npcwall) || istype(landmark, /obj/effect/landmark/npcbeacon) || istype(landmark, /obj/effect/landmark/npcability))
			TEST_FAIL("[landmark.type] at [AREACOORD(landmark)] is still on the map")

	var/turf/marked = run_loc_floor_bottom_left
	var/list/lookups = list(
		/obj/effect/landmark/npcwall = GLOB.npc_wall_turfs,
		/obj/effect/landmark/npcbeacon/directed = GLOB.npc_beacon_turfs,
		/obj/effect/landmark/npcability = GLOB.npc_ability_turfs,
	)
	for(var/landmark_type in lookups)
		var/list/marked_turfs = lookups[landmark_type]
		var/obj/effect/landmark/landmark = new landmark_type(marked)
		var/was_marked = marked_turfs[marked]
		marked_turfs -= marked
		TEST_ASSERT(QDELETED(landmark), "[landmark_type] stayed on the map")
		TEST_ASSERT(was_marked, "[landmark_type] did not mark its turf")

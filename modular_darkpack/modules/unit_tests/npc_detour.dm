/// An NPC that has to step away from its target to get around an obstacle must not walk straight back
/datum/unit_test/npc_detour

/datum/unit_test/npc_detour/Run()
	var/turf/corner = run_loc_floor_bottom_left
	var/turf/target = locate(corner.x + 1, corner.y + 4, corner.z)
	for(var/list/blocked in list(list(0, 2), list(1, 2), list(2, 2), list(2, 1)))
		allocate(/obj/structure/hedge, locate(corner.x + blocked[1], corner.y + blocked[2], corner.z))
	var/mob/living/carbon/human/npc/walker = allocate(/mob/living/carbon/human/npc, locate(corner.x + 1, corner.y + 1, corner.z))
	walker.last_grab = world.time - 10 SECONDS
	walker.walktarget = target
	walker.patrol_anchor = walker.loc
	walker.patrol_access = new(walker, no_id = TRUE)
	walker.patrol_steps = list(target, get_step(target, SOUTH), get_step(walker, NORTH))
	walker.npc_walk_to(target)
	var/datum/move_loop/loop = GLOB.move_manager.processing_on(walker, SSmovement)
	var/list/path = list()
	for(var/attempt in 1 to 14)
		TEST_ASSERT(!QDELETED(loop), "The patrol stopped before reaching its target")
		loop.move()
		path += "[walker.x - corner.x],[walker.y - corner.y]"
		if(walker.loc == target)
			return
	TEST_FAIL("the walker never got around the hedge: [jointext(path, " ")]")

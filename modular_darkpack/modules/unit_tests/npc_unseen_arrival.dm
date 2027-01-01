/datum/unit_test/npc_arrival

/datum/unit_test/npc_arrival/Run()
	var/turf/destination = run_loc_floor_bottom_left
	TEST_ASSERT(!is_on_player_screen(destination), "An unseen spawn point should be available")

	var/mob/living/carbon/human/consistent/watcher = allocate(/mob/living/carbon/human/consistent, destination)
	watcher.enable_client_mobs_in_contents()
	var/visible = is_on_player_screen(destination)
	watcher.clear_important_client_contents()
	TEST_ASSERT(visible, "An NPC must not spawn in sight of a player")

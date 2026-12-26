/datum/unit_test/apply_all_clans

/datum/unit_test/apply_all_clans/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human/consistent)

	human.mock_client = new /datum/client_interface()

	human.make_kindred(13)
	for(var/type in valid_subtypesof(/datum/subsplat/vampire_clan))
		human.set_clan(type)
		TEST_ASSERT(human.is_clan(type), "[type] was somehow not applied to the human")

	// Verify there is no extra bugs when missing a client
	human.mock_client = null
	for(var/type in valid_subtypesof(/datum/subsplat/vampire_clan))
		human.set_clan(type)
		TEST_ASSERT(human.is_clan(type), "[type] was somehow not applied to the human without a client")

/// Exercise the preference order used at spawn, without pre-setting the mob's generation.
/datum/unit_test/clan_spawn_preferences/Run()
	var/datum/preferences/prefs = new(new /datum/client_interface)
	prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/kindred
	prefs.value_cache[/datum/preference/choiced/subsplat/vampire_clan] = "Nagaraja"
	prefs.value_cache[/datum/preference/numeric/immortal_age] = 10
	for(var/generation in list(13, 14, 15, 16))
		var/mob/living/carbon/human/consistent/human = EASY_ALLOCATE()
		prefs.value_cache[/datum/preference/numeric/generation] = generation
		prefs.apply_prefs_to(human, FALSE)
		TEST_ASSERT_EQUAL(human.get_generation(), generation, "Spawn must honor the saved generation")
		var/obj/item/ritual_tome/necromancy/tome = locate() in human.gather_belongings()
		if(generation >= 15)
			TEST_ASSERT(human.is_clan(/datum/subsplat/vampire_clan/caitiff), "Thin-blood inherited a saved clan")
			TEST_ASSERT(!tome, "Thin-blood received a Nagaraja tome")
		else
			TEST_ASSERT(human.is_clan(/datum/subsplat/vampire_clan/nagaraja), "Saved clan lost on spawn")
			TEST_ASSERT(tome, "Nagaraja did not receive a tome")
	qdel(prefs)

/datum/unit_test/clan_spawn_keys/Run()
	for(var/latejoin in list(FALSE, TRUE))
		var/mob/living/carbon/human/consistent/human = EASY_ALLOCATE()
		human.make_kindred(13)
		human.set_clan(/datum/subsplat/vampire_clan/brujah, joining_round = TRUE)
		var/obj/item/melee/baseball_bat/vamp/bat = EASY_ALLOCATE()

		// The minimal CI map has no clan doors.
		var/list/previous_locks = GLOB.city_door_lock_ids
		GLOB.city_door_lock_ids = list(LOCKACCESS_BRUJAH)
		if(latejoin)
			SEND_SIGNAL(human, COMSIG_MOB_LOGIN)
		human.put_in_r_hand(bat)
		SEND_SIGNAL(human, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
		SEND_SIGNAL(human, COMSIG_MOB_LOGIN)
		SEND_SIGNAL(human, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
		GLOB.city_door_lock_ids = previous_locks

		TEST_ASSERT_EQUAL(human.held_items[2], bat, "A clan key displaced the job weapon")
		TEST_ASSERT(istype(human.held_items[1], /obj/item/vamp/keys/brujah), "Clan key did not reach the free hand")
		var/key_count = 0
		for(var/obj/item/vamp/keys/brujah/keys in human)
			key_count++
		TEST_ASSERT_EQUAL(key_count, 1, "Reconnecting must not grant a second key")

/// A connected player waiting in the lobby must not prevent other players from receiving their outfits.
/datum/unit_test/clan_roundstart_equipment/Run()
	var/mob/dead/new_player/waiting = EASY_ALLOCATE()
	waiting.key = "WaitingForRoundstartTest"
	TEST_ASSERT(waiting.ckey && !waiting.new_character, "Expected a lobby player without a body")

	var/mob/dead/new_player/joining = EASY_ALLOCATE()
	var/mob/living/carbon/human/consistent/human = EASY_ALLOCATE()
	human.make_kindred(10, get_vampire_clan(/datum/subsplat/vampire_clan/giovanni))
	human.mind_initialize()
	human.mind.set_assigned_role(SSjob.get_job(JOB_LA_SQUADRA))
	joining.new_character = human

	var/list/previous_players = GLOB.new_player_list
	GLOB.new_player_list = list(waiting, joining)
	SSticker.equip_characters()
	GLOB.new_player_list = previous_players
	joining.new_character = null
	waiting.key = null

	TEST_ASSERT(istype(human.r_store, /obj/item/vamp/keys/giovanni), "Missing La Squadra keys")
	TEST_ASSERT(human.back && (locate(/obj/item/ritual_tome/necromancy) in human.back), "Missing La Squadra tome")


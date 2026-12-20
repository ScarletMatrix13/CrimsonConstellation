/datum/unit_test/discipline_allocation/Run()
	var/mob/dead/new_player/user = EASY_ALLOCATE()
	var/datum/preferences/prefs = new(new /datum/client_interface)
	prefs.revoke_whitelist(WHITELIST_TRUSTED)
	var/datum/preference_middleware/disciplines/editor = locate() in prefs.middleware
	prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/kindred
	prefs.value_cache[/datum/preference/choiced/subsplat/vampire_clan] = "Ventrue"
	prefs.value_cache[/datum/preference/numeric/generation] = 13
	prefs.value_cache[/datum/preference/numeric/immortal_age] = 10
	var/dominate = "/datum/discipline/dominate"
	var/presence = "/datum/discipline/presence"
	var/fortitude = "/datum/discipline/fortitude"
	prefs.discipline_levels = list()
	prefs.active_disciplines = list()
	prefs.learned_disciplines = list()
	TEST_ASSERT(editor.set_discipline_level(list("discipline" = dominate, "level" = 1), user), "First dot")
	TEST_ASSERT(editor.set_discipline_level(list("discipline" = presence, "level" = 1), user), "Last dot")
	TEST_ASSERT(!editor.set_discipline_level(list("discipline" = fortitude, "level" = 1), user), "No third point")
	TEST_ASSERT(editor.set_discipline_active(list("discipline" = dominate, "active" = 0), user), "Remove the starting allocation")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 1, "A refunded starting allocation must not occupy a slot")
	TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 1, "Check refunded points and stored lessons")
	TEST_ASSERT(editor.set_discipline_level(list("discipline" = presence, "level" = 2), user), "Reallocate the freed dot immediately")
	TEST_ASSERT(editor.set_discipline_active(list("discipline" = presence, "active" = 0), user), "Refund all dots")
	TEST_ASSERT(editor.set_discipline_level(list("discipline" = fortitude, "level" = 2), user), "Spend all refunded points elsewhere")

	prefs.learned_disciplines[dominate] = 1
	prefs.active_disciplines[dominate] = TRUE
	TEST_ASSERT(editor.set_discipline_active(list("discipline" = dominate, "active" = 0), user), "Deactivate a discipline taught in play")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 2, "Inactive lessons must be retained")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_level(dominate), 1, "Check refunded points and stored lessons")
	TEST_ASSERT(editor.set_discipline_active(list("discipline" = dominate, "active" = 1), user), "Re-enable a lesson with no starting points left")
	var/list/data = editor.get_ui_data(user)
	TEST_ASSERT_EQUAL(data["known_discipline_count"], 2, "Check refunded points and stored lessons")
	TEST_ASSERT_EQUAL(data["active_discipline_count"], 2, "Check refunded points and stored lessons")
	TEST_ASSERT_EQUAL(data["discipline_points_spent"], 2, "Check refunded points and stored lessons")

	prefs.value_cache[/datum/preference/numeric/immortal_age] = 1200
	prefs.value_cache[/datum/preference/numeric/generation] = 7
	TEST_ASSERT_EQUAL(get_selectable_discipline_level(/datum/discipline/dominate), 6, "Dominate supports six dots")
	TEST_ASSERT(editor.set_discipline_level(list("discipline" = presence, "level" = 6), user), "Presence supports six dots")
	TEST_ASSERT(!editor.set_discipline_level(list("discipline" = fortitude, "level" = 6), user), "The intrinsic maximum also applies")
	prefs.value_cache[/datum/preference/numeric/generation] = 15
	TEST_ASSERT(!editor.set_discipline_level(list("discipline" = dominate, "level" = 5), user), "A cap of three cannot grant five dots")
	TEST_ASSERT(!editor.set_discipline_level(list("discipline" = "/datum/discipline/bloodheal", "level" = 1), user), "Non-selectable disciplines must be rejected")

	var/other_slot = prefs.default_slot + 1
	prefs.savefile.set_entry("character[other_slot]", list(
		"discipline_levels" = list("/datum/discipline/auspex" = 2),
		"learned_disciplines" = list("/datum/discipline/auspex" = 1, "/datum/discipline/thaumaturgy" = 1),
		"active_disciplines" = list("/datum/discipline/auspex" = TRUE),
	))
	var/list/original_sheet = prefs.get_known_discipline_levels(other_slot)
	TEST_ASSERT_EQUAL(length(original_sheet), 2, "Count stored lessons exactly once, including inactive ones")
	TEST_ASSERT_EQUAL(original_sheet["/datum/discipline/auspex"], 2, "Use the higher of the starting and learned levels")
	TEST_ASSERT_EQUAL(original_sheet["/datum/discipline/thaumaturgy"], 1, "Switching sheets must not free a lesson slot")
	TEST_ASSERT(!(presence in original_sheet), "The open slot must not contribute powers to the original character")

	prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/ghoul
	prefs.value_cache[/datum/preference/numeric/generation] = 16
	prefs.update_generation_discipline_side_effects(16)
	data = editor.get_ui_data(user)
	TEST_ASSERT_EQUAL(data["generation_discipline_cap"], 1, "Ghouls can select only one dot per discipline")
	TEST_ASSERT_EQUAL(data["generation_discipline_count_cap"], 3, "Ghouls have three slots regardless of the hidden generation value")
	TEST_ASSERT(dominate in data["clan_disciplines"], "Switching to a ghoul must not replace its clan with Caitiff")

/datum/unit_test/thin_blood_allocation/Run()
	var/mob/dead/new_player/user = EASY_ALLOCATE()
	for(var/generation in 15 to 16)
		var/datum/preferences/prefs = new(new /datum/client_interface)
		prefs.revoke_whitelist(WHITELIST_TRUSTED)
		var/datum/preference_middleware/disciplines/editor = locate() in prefs.middleware
		prefs.exp[EXP_TYPE_KINDRED] = 0
		prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/kindred
		prefs.value_cache[/datum/preference/numeric/generation] = generation
		prefs.value_cache[/datum/preference/numeric/immortal_age] = 10
		var/cap = get_max_discipline_level(generation)
		var/lesson = "/datum/discipline/fortitude"
		var/rare_lesson = "/datum/discipline/thaumaturgy"
		var/unearned = "/datum/discipline/presence"
		prefs.discipline_levels = list()
		prefs.active_disciplines = list()
		prefs.learned_disciplines = list()
		prefs.discipline_levels[unearned] = 1
		TEST_ASSERT(!editor.set_discipline_level(list("discipline" = unearned, "level" = 2), user), "A starting allocation cannot bypass teaching")
		prefs.record_learned_discipline(lesson, 1)
		prefs.record_learned_discipline(rare_lesson, cap - 1)
		prefs.record_learned_discipline(rare_lesson, 1)
		prefs.apply_loaded_generation()
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 2, "Remove unearned choices only")
		TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 0, "Permanent levels are free")
		TEST_ASSERT(!editor.set_discipline_level(list("discipline" = rare_lesson, "level" = cap + 1), user), "Generation cap still applies")
		TEST_ASSERT(editor.set_discipline_level(list("discipline" = rare_lesson, "level" = cap), user), "Improve a rare lesson")
		TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 1, "Pay only for the extra dot")
		TEST_ASSERT(editor.set_discipline_level(list("discipline" = lesson, "level" = 2), user), "Improve an in-round lesson")
		if(generation == 15)
			TEST_ASSERT(!editor.set_discipline_level(list("discipline" = lesson, "level" = 3), user), "Enforce the point budget")
		var/list/saved = prefs.savefile.get_entry("character[prefs.default_slot]")
		TEST_ASSERT_EQUAL(saved["learned_disciplines"][rare_lesson], cap - 1, "Save the permanent lesson separately")
		TEST_ASSERT_EQUAL(saved["discipline_levels"][rare_lesson], cap, "Save the chosen level in the same slot")
		prefs.apply_loaded_generation()
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_level(rare_lesson), cap, "Loading preserves the paid level")
		TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 2, "Loading preserves both upgrades")
		var/mob/living/carbon/human/consistent/character = EASY_ALLOCATE()
		TEST_ASSERT(character.make_kindred(generation), "Create a thin-blood")
		prefs.on_prefs_applied_disciplines(character)
		TEST_ASSERT_EQUAL(character.get_discipline(/datum/discipline/thaumaturgy)?.level, cap, "Spawn with the upgraded lesson")
		TEST_ASSERT_EQUAL(character.get_discipline(/datum/discipline/fortitude)?.level, 2, "Spawn with the upgraded lesson")
		TEST_ASSERT(editor.set_discipline_active(list("discipline" = rare_lesson, "active" = 0), user), "Deactivate an upgrade")
		prefs.apply_loaded_generation()
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_level(rare_lesson), cap - 1, "The original lesson survives a refund")
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 2, "Inactive lessons still count")
		TEST_ASSERT(!(rare_lesson in prefs.active_disciplines), "Inactive choices must not reactivate on load")
		TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 1, "Refund only the extra dot")
		TEST_ASSERT(editor.set_discipline_active(list("discipline" = rare_lesson, "active" = 1), user), "Reactivate a lesson at capacity")
		TEST_ASSERT(editor.set_discipline_level(list("discipline" = lesson, "level" = 0), user), "Return to the taught level")
		TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 0, "Refund every extra dot")
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_level(lesson), 1, "Never erase the lesson")

/datum/unit_test/thin_blood_admin_allocation/Run()
	var/mob/dead/new_player/user = EASY_ALLOCATE()
	for(var/generation in 15 to 16)
		var/datum/preferences/prefs = new(new /datum/client_interface)
		prefs.revoke_whitelist(WHITELIST_TRUSTED)
		var/datum/preference_middleware/disciplines/editor = locate() in prefs.middleware
		prefs.exp[EXP_TYPE_KINDRED] = 0
		prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/kindred
		prefs.value_cache[/datum/preference/numeric/generation] = generation
		prefs.value_cache[/datum/preference/numeric/immortal_age] = 10
		var/grant = "/datum/discipline/thaumaturgy"
		var/lesson = "/datum/discipline/fortitude"
		var/other = "/datum/discipline/presence"
		var/cap = get_max_discipline_count(generation)
		prefs.discipline_levels = list()
		prefs.active_disciplines = list()
		prefs.learned_disciplines = list()
		prefs.record_learned_discipline(lesson, 1)
		if(generation == 15)
			prefs.record_learned_discipline("/datum/discipline/dominate", 1)
		TEST_ASSERT(prefs.set_admin_discipline(grant, 2), "Grant the last available discipline")
		prefs.apply_loaded_generation()
		TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 2, "Admin dots use the normal budget")
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_level(grant), 2, "Load the chosen admin level")
		TEST_ASSERT(!editor.set_discipline_level(list("discipline" = lesson, "level" = 2), user), "No free upgrade while the budget is spent")
		TEST_ASSERT(editor.set_discipline_level(list("discipline" = grant, "level" = 1), user), "Reduce an admin allocation")
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_level(grant), 1, "The original admin level is not a floor")
		TEST_ASSERT(editor.set_discipline_level(list("discipline" = lesson, "level" = 2), user), "Reallocate the freed dot")
		TEST_ASSERT(editor.set_discipline_level(list("discipline" = grant, "level" = 0), user), "Remove the final admin dot")
		prefs.apply_loaded_generation()
		TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 1, "Refund every admin dot")
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_level(grant), 0, "No forced level after loading")
		TEST_ASSERT(!(grant in prefs.active_disciplines), "Zero dots must not grant an active power")
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), cap, "Zero dots still occupy storage")
		var/list/data = editor.get_ui_data(user)
		TEST_ASSERT_EQUAL(data["learned_disciplines"][grant], 0, "Show the unlock without a minimum level")
		var/list/saved = prefs.savefile.get_entry("character[prefs.default_slot]")
		TEST_ASSERT_EQUAL(saved["learned_disciplines"][grant], 0, "Save the unlock even with no dots")
		var/list/validation = validate_discipline_sheet(prefs.get_known_discipline_levels(), list(), TRUE, FALSE, cap)
		TEST_ASSERT_EQUAL(validation["total"], cap, "Lesson checks must include zero-dot unlocks")
		TEST_ASSERT(!prefs.set_admin_discipline(other, 1), "Admin grants cannot displace stored knowledge")
		TEST_ASSERT(!editor.set_discipline_level(list("discipline" = other, "level" = 1), user), "Do not unlock unrelated disciplines")
		TEST_ASSERT(editor.set_discipline_level(list("discipline" = grant, "level" = 1), user), "Spend a dot again at full storage")
		TEST_ASSERT(editor.set_discipline_active(list("discipline" = grant, "active" = 0), user), "Deactivate the grant")
		TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 1, "Inactive grants cost nothing")
		TEST_ASSERT(editor.set_discipline_active(list("discipline" = grant, "active" = 1), user), "Reactivate at the standard cost")
		TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 2, "Reactivation restores the chosen allocation")
		TEST_ASSERT(prefs.set_admin_discipline(grant, 0), "The admin can revoke the unlock")
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), cap - 1, "Revocation frees the slot")
		TEST_ASSERT(!editor.set_discipline_level(list("discipline" = grant, "level" = 1), user), "Revoked grants cannot be selected")

/datum/unit_test/discipline_identity_reset/Run()
	var/mob/dead/new_player/user = EASY_ALLOCATE()
	var/datum/preferences/prefs = new(new /datum/client_interface)
	var/datum/preference_middleware/disciplines/editor = locate() in prefs.middleware
	var/datum/preference/choiced/splats/splat_pref = GLOB.preference_entries[/datum/preference/choiced/splats]
	var/datum/preference/choiced/subsplat/vampire_clan/clan_pref = GLOB.preference_entries[/datum/preference/choiced/subsplat/vampire_clan]
	var/ghoul = splat_pref.serialize(/datum/splat/vampire/ghoul)
	var/kindred = splat_pref.serialize(/datum/splat/vampire/kindred)
	prefs.grant_whitelist(WHITELIST_TRUSTED)
	prefs.grant_whitelist(kindred)
	prefs.grant_whitelist(ghoul)
	prefs.value_cache[splat_pref.type] = /datum/splat/vampire/kindred
	prefs.value_cache[clan_pref.type] = get_caitiff_clan_choice()
	prefs.value_cache[/datum/preference/numeric/generation] = 15
	prefs.exp[EXP_TYPE_KINDRED] = 0
	var/rare = "/datum/discipline/thaumaturgy"
	var/common = "/datum/discipline/auspex"
	prefs.record_learned_discipline(rare, 2)
	prefs.learned_disciplines[common] = 1
	prefs.set_admin_discipline("/datum/discipline/quietus", 2)
	prefs.generation_disabled_disciplines["/datum/discipline/fortitude"] = TRUE
	TEST_ASSERT(prefs.update_preference(splat_pref, kindred), "Reselect current splat")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_level(rare), 2, "Same choice must preserve lessons")
	prefs.revoke_whitelist(ghoul)
	TEST_ASSERT(!prefs.update_preference(splat_pref, ghoul), "Reject a locked splat")
	TEST_ASSERT_EQUAL(length(prefs.learned_disciplines), 3, "Rejected changes must not destroy knowledge")
	prefs.grant_whitelist(ghoul)
	TEST_ASSERT(prefs.update_preference(splat_pref, ghoul), "Change to ghoul")
	TEST_ASSERT(!length(prefs.discipline_levels) && !length(prefs.learned_disciplines) && !length(prefs.active_disciplines) && !length(prefs.generation_disabled_disciplines), "Reset all four lists")
	TEST_ASSERT(!length(prefs.get_discipline_ids()), "No fallback powers after reset")
	TEST_ASSERT(prefs.update_preference(clan_pref, "Tremere"), "Select a ghoul clan")
	prefs.revoke_whitelist(WHITELIST_TRUSTED)
	var/list/data = editor.get_ui_data(user)
	TEST_ASSERT_EQUAL(data["known_discipline_count"], 0, "Available clan choices alone do not occupy storage")
	for(var/discipline in list(common, "/datum/discipline/dominate", rare))
		TEST_ASSERT(editor.set_discipline_level(list("discipline" = discipline, "level" = 1), user), "Spend each ghoul dot")
	TEST_ASSERT_EQUAL(prefs.get_spent_discipline_points(), 3, "All three dots are available")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 3, "All three slots are used")
	prefs.grant_whitelist(WHITELIST_TRUSTED)
	prefs.record_learned_discipline(rare, 1)
	TEST_ASSERT(prefs.update_preference(clan_pref, "Tremere"), "Reselect the same clan")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 3, "No reset on same clan")
	TEST_ASSERT(prefs.update_preference(clan_pref, "Ventrue"), "Change clan")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 0, "No clan carryover")
	TEST_ASSERT(!length(prefs.get_discipline_ids()), "No automatic default powers on a clan change")
	prefs.record_learned_discipline(common, 1)
	TEST_ASSERT(prefs.update_preference(splat_pref, SPLAT_NONE), "Leave the vampire splat")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 0, "No powers survive a switch to mortal")

/datum/unit_test/discipline_trusted_limits/Run()
	var/mob/dead/new_player/user = EASY_ALLOCATE()
	for(var/gen in list(15, 16, 1))
		var/datum/preferences/prefs = new(new /datum/client_interface)
		var/datum/preference_middleware/disciplines/editor = locate() in prefs.middleware
		prefs.grant_whitelist(WHITELIST_TRUSTED)
		prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/kindred
		prefs.value_cache[/datum/preference/choiced/subsplat/vampire_clan] = get_caitiff_clan_choice()
		prefs.value_cache[/datum/preference/numeric/generation] = gen
		prefs.value_cache[/datum/preference/numeric/immortal_age] = 10
		prefs.exp[EXP_TYPE_KINDRED] = 0
		var/lesson = "/datum/discipline/fortitude"
		var/grant = "/datum/discipline/dominate"
		var/granted = 0
		for(var/discipline in subtypesof(/datum/discipline))
			var/level = get_selectable_discipline_level(discipline)
			if(!level)
				continue
			TEST_ASSERT(prefs.set_admin_discipline("[discipline]", level), "Trusted accepts [discipline] at generation [gen]")
			granted++
		TEST_ASSERT(!prefs.set_admin_discipline(grant, 7), "Respect intrinsic maximum even for admins")
		prefs.record_learned_discipline(lesson, 1)
		prefs.update_generation_discipline_side_effects(gen)
		prefs.apply_loaded_generation()
		var/list/data = editor.get_ui_data(user)
		TEST_ASSERT_EQUAL(data["known_discipline_count"], granted, "All powers in storage")
		TEST_ASSERT_EQUAL(data["active_discipline_count"], granted, "All powers stay active")
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_level(grant), 6, "Loading preserves high levels")
		TEST_ASSERT(editor.set_discipline_active(list("discipline" = grant, "active" = 0), user), "Disable an over-cap grant")
		TEST_ASSERT(editor.set_discipline_active(list("discipline" = grant, "active" = 1), user), "Reactivate at full capacity")
		TEST_ASSERT(editor.set_discipline_level(list("discipline" = grant, "level" = 5), user), "Reduce an admin grant")
		TEST_ASSERT(editor.set_discipline_level(list("discipline" = grant, "level" = 6), user), "Spend past the normal budget")
		var/cap = get_max_discipline_count(gen)
		var/list/validation = validate_discipline_sheet(prefs.get_known_discipline_levels(), list(), TRUE, FALSE, cap)
		TEST_ASSERT(validation["valid"], "Trusted passes the lesson check")
		var/mob/living/carbon/human/consistent/character = EASY_ALLOCATE()
		TEST_ASSERT(character.make_kindred(gen), "Create a Trusted character")
		prefs.on_prefs_applied_disciplines(character)
		for(var/key in prefs.active_disciplines)
			TEST_ASSERT_EQUAL(character.get_discipline_dots(text2path(key)), prefs.get_known_discipline_level(key), "Spawn with [key] at the chosen rank")
		prefs.revoke_whitelist(WHITELIST_TRUSTED)
		TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), cap, "Revocation immediately trims excess storage")
		TEST_ASSERT_EQUAL(prefs.learned_disciplines[lesson], 1, "Keep taught dots ahead of admin unlocks")
		TEST_ASSERT(prefs.get_spent_discipline_points() <= 2, "Revocation restores the dot budget")
		for(var/discipline in subtypesof(/datum/discipline))
			if(get_selectable_discipline_level(discipline) && !("[discipline]" in prefs.learned_disciplines))
				TEST_ASSERT(!prefs.set_admin_discipline("[discipline]", 1), "Normal grant restrictions apply again")
				break
		prefs.save_preferences()
		prefs.savefile.set_entry("discipline_trusted", TRUE)
		prefs.load_preferences()
		TEST_ASSERT(!prefs.has_whitelist(WHITELIST_TRUSTED), "A stale legacy flag cannot restore Trusted")
		for(var/discipline in prefs.active_disciplines)
			TEST_ASSERT(prefs.get_known_discipline_level(discipline) <= get_max_discipline_level(gen), "Respect the generation after revocation")

/datum/unit_test/discipline_revoke_order/Run()
	var/datum/preferences/prefs = new(new /datum/client_interface)
	prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/ghoul
	prefs.value_cache[/datum/preference/choiced/subsplat/vampire_clan] = "Ventrue"
	prefs.value_cache[/datum/preference/numeric/generation] = 15
	prefs.grant_whitelist(WHITELIST_TRUSTED)
	prefs.set_admin_discipline("/datum/discipline/auspex", 1)
	prefs.set_admin_discipline("/datum/discipline/thaumaturgy", 1)
	prefs.set_admin_discipline("/datum/discipline/dominate", 1)
	prefs.learned_disciplines["/datum/discipline/necromancy"] = 1
	prefs.revoke_whitelist(WHITELIST_TRUSTED)
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_count(), 3, "Only the extra entry is removed")
	TEST_ASSERT(!("/datum/discipline/auspex" in prefs.learned_disciplines), "Keep the inactive lesson, native and rare grants")
	TEST_ASSERT(!("/datum/discipline/necromancy" in prefs.active_disciplines), "Inactive knowledge stays inactive")

/datum/unit_test/discipline_pending_revoke/Run()
	var/old_tracking = CONFIG_GET(flag/use_exp_tracking)
	CONFIG_SET(flag/use_exp_tracking, TRUE)
	check_pending_revoke()
	CONFIG_SET(flag/use_exp_tracking, old_tracking)

/datum/unit_test/discipline_pending_revoke/proc/check_pending_revoke()
	var/datum/preferences/prefs = new(new /datum/client_interface)
	prefs.exp = list()
	prefs.grant_whitelist(WHITELIST_TRUSTED)
	prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/kindred
	prefs.value_cache[/datum/preference/choiced/subsplat/vampire_clan] = get_caitiff_clan_choice()
	prefs.value_cache[/datum/preference/numeric/generation] = 15
	prefs.value_cache[/datum/preference/numeric/immortal_age] = 10
	var/list/saved = prefs.savefile.get_entry("character[prefs.default_slot]")
	saved["generation"] = 8
	saved["immortal_age"] = 900
	prefs.set_admin_discipline("/datum/discipline/dominate", 5)
	prefs.revoke_whitelist(WHITELIST_TRUSTED)
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_level("/datum/discipline/dominate"), 5, "Provisional values must not destroy saved dots")
	TEST_ASSERT(saved["restore_discipline_limits"], "Defer until the real generation is available")
	prefs.exp[EXP_TYPE_KINDRED] = 1800
	prefs.refresh_playtime_gating()
	TEST_ASSERT(!saved["restore_discipline_limits"], "Reconcile on playtime refresh")
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_level("/datum/discipline/dominate"), 5, "Keep legitimate generation 8 dots")
	prefs.grant_whitelist(WHITELIST_TRUSTED)
	prefs.exp = list()
	prefs.set_admin_discipline("/datum/discipline/dominate", 6)
	prefs.revoke_whitelist(WHITELIST_TRUSTED)
	TEST_ASSERT_EQUAL(prefs.get_known_discipline_level("/datum/discipline/dominate"), 5, "A confirmed generation needs no second lookup to revoke Trusted")

/datum/unit_test/discipline_ghoul_admin/Run()
	var/datum/preferences/prefs = new(new /datum/client_interface)
	var/datum/admin_preference_editor/editor = new
	editor.target_prefs = prefs
	editor.selected_slot = prefs.default_slot
	prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/ghoul
	prefs.value_cache[/datum/preference/choiced/subsplat/vampire_clan] = "Tremere"
	prefs.value_cache[/datum/preference/numeric/generation] = 15
	var/list/data = editor.ui_data()
	TEST_ASSERT(isnull(data["generation"]) && isnull(data["immortal_age"]), "A ghoul has no Kindred generation controls")
	var/list/info = data["generation_info"]
	TEST_ASSERT_EQUAL(info["title"], "Гуль", "Do not label the ghoul a thin-blood")
	TEST_ASSERT_EQUAL(info["discipline_cap"], 1, "Ghoul level cap")
	TEST_ASSERT_EQUAL(info["discipline_count_cap"], 3, "Ghoul storage cap")
	prefs.value_cache[/datum/preference/choiced/splats] = /datum/splat/vampire/kindred
	data = editor.ui_data()
	TEST_ASSERT_EQUAL(data["generation"], 15, "A Kindred still has generation controls")
	qdel(editor)
	qdel(prefs)

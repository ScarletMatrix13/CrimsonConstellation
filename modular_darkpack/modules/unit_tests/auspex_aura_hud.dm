/// Aura images keep only the smoke and the layer holder in vis_contents and reach only viewers near them
/datum/unit_test/auspex_aura_hud

/datum/unit_test/auspex_aura_hud/Run()
	var/datum/atom_hud/data/auspex_aura/aura_hud = GLOB.huds[DATA_HUD_AUSPEX_AURAS]
	var/turf/start = run_loc_floor_bottom_left
	var/far_x = start.x + 59 <= world.maxx ? start.x + 59 : start.x - 59
	var/beside_far_x = far_x > start.x ? far_x - 1 : far_x + 1
	var/mob/living/carbon/human/viewer = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human/consistent)
	var/mob/dead/observer/ghost = allocate(/mob/dead/observer)

	var/image/aura_image = target.hud_list[AUSPEX_AURA_HUD]
	TEST_ASSERT(length(aura_image.vis_contents) <= 2, "the aura image holds [length(aura_image.vis_contents)] objects in vis_contents")
	var/obj/effect/aura_overlay/aura_layers = locate() in aura_image.vis_contents
	TEST_ASSERT(length(aura_layers?.overlays) >= 4, "the aura layers are missing from the layer holder overlays")
	TEST_ASSERT(aura_hud.hud_atoms_all_z_levels[target], "a human is not an aura HUD atom")
	TEST_ASSERT(!aura_hud.hud_atoms_all_z_levels[ghost], "an observer is an aura HUD atom")

	aura_hud.show_to(viewer)
	TEST_ASSERT(aura_hud.sees_aura_of(viewer, target), "the viewer does not see the aura next to them")
	target.forceMove(locate(far_x, start.y, start.z))
	TEST_ASSERT(!aura_hud.sees_aura_of(viewer, target), "the viewer sees an aura 59 tiles away")
	viewer.forceMove(locate(beside_far_x, start.y, start.z))
	TEST_ASSERT(aura_hud.sees_aura_of(viewer, target), "aura sight did not follow the viewer")
	aura_hud.hide_from(viewer)
	TEST_ASSERT_NULL(aura_hud.sight_by_viewer[viewer], "aura sight outlived the HUD")

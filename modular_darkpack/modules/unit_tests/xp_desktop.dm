/datum/unit_test/xp_desktop/Run()
	var/obj/machinery/computer/pc/device = EASY_ALLOCATE()
	var/mob/living/carbon/human/consistent/user = EASY_ALLOCATE()
	var/list/catalog = device.ui_static_data(user)["programs"]
	TEST_ASSERT_EQUAL(length(catalog), length(device.installed_programs), "The static catalog covers every installed program")
	var/list/data = device.ui_data(user)
	TEST_ASSERT(!("programs" in data), "Periodic updates omit the catalog")
	TEST_ASSERT_EQUAL(length(data["program_data"]), 0, "No windows start open")

	var/datum/pc_program/notepad/notes = device.get_program(/datum/pc_program/notepad)
	TEST_ASSERT(device.open_program(notes.type), "Open an installed program")
	TEST_ASSERT(device.open_program(notes.type), "Focusing an open program succeeds")
	notes.current_text = "test"
	data = device.ui_data(user)
	var/list/windows = data["program_data"]
	TEST_ASSERT_EQUAL(length(windows), 1, "Focusing does not duplicate the window")
	TEST_ASSERT_EQUAL(windows["[notes.type]"]["text"], "test", "Open windows receive fresh data")
	device.close_all_programs()
	data = device.ui_data(user)
	TEST_ASSERT_EQUAL(length(data["program_data"]), 0, "No stale window survives closing")
	TEST_ASSERT(!device.open_program(/datum/pc_program), "Uninstalled programs cannot be opened")

	// Check the same desktop across a privacy change. Restore state before assertions.
	var/datum/pc_network/network = GLOB.pc_networks[PC_NETWORK_PUBLIC]
	var/was_private = network.private
	network.private = TRUE
	var/hidden = json_encode(device.ui_data(user)["available_networks"])
	network.private = FALSE
	var/shown = json_encode(device.ui_data(user)["available_networks"])
	network.private = was_private
	TEST_ASSERT(!findtext(hidden, network.id) && findtext(shown, network.id), "Visibility is checked again after privacy changes")

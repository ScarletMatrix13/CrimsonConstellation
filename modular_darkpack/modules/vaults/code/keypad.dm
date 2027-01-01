GLOBAL_LIST_EMPTY(vault_doors)
//CG Edit Start: Lets characters remember relevant keypad codes
GLOBAL_LIST_EMPTY(keypads)
//CG Edit End

/proc/create_unique_pincode()
	var/pincode = ""
	for(var/i in 1 to 5)
		pincode += "[rand(0, 9)]" //Generates a random digit and adds it to the pincode
	return pincode

/obj/keypad
	name = "keypad"
	desc = "Без кода не откроется."
	icon = 'modular_darkpack/modules/vaults/icons/keypad.dmi'
	icon_state = "keypad"
	layer = SIGN_LAYER
	anchored = TRUE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF | FREEZE_PROOF
	var/list/connected_shutters = list()
	var/pincode
	var/id = 0

/obj/keypad/Initialize(mapload)
	. = ..()
//CG Edit Start: Lets characters remember relevant keypad codes
	for(var/obj/keypad/keypad_candidate in GLOB.keypads)
		if(keypad_candidate && keypad_candidate.id == id)
			pincode = keypad_candidate.pincode
	if(!pincode) pincode = create_unique_pincode()
	GLOB.keypads.Add(src)
	return INITIALIZE_HINT_LATELOAD

/obj/keypad/Destroy(force)
	GLOB.keypads.RemoveAll(src)
	. = ..()
//CG Edit End

/obj/keypad/LateInitialize()
	if(!id)
		return
	connect_to_shutters()

/obj/keypad/proc/connect_to_shutters()
	for(var/obj/machinery/door/poddoor/shutters/S in range(20, src))
		if(S.id == id)
			connected_shutters += S

/obj/keypad/attack_hand(mob/user)
	. = ..()
	if(!length(connected_shutters))
		to_chat(user, span_warning("К панели не подключены ставни."))
		return

	var/choice = tgui_alert(user, "Ввести код или закрыть ставни?", "Кодовая панель", list("Ввести код", "Закрыть ставни", "Отмена"))
	if(choice == "Ввести код")
		var/input = tgui_input_text(user, "Введите пятизначный код:", "Кодовая панель")
		if("[input]" == pincode)
			to_chat(user, span_notice("ДОСТУП РАЗРЕШЁН"))
			user.log_message("opened the shutters of [src] (id [id]) with the pincode", LOG_GAME) // CORVAX EDIT ADD
			for(var/obj/machinery/door/poddoor/shutters/S in connected_shutters)
				if(S.density)
					INVOKE_ASYNC(S, TYPE_PROC_REF(/obj/machinery/door/poddoor/shutters, open))
		else
			to_chat(user, span_warning("ДОСТУП ЗАПРЕЩЁН"))

	else if(choice == "Закрыть ставни")
		for(var/obj/machinery/door/poddoor/shutters/S in connected_shutters)
			if(!S.density)
				INVOKE_ASYNC(S, TYPE_PROC_REF(/obj/machinery/door/poddoor/shutters, close))

/obj/keypad/armory
	id = 10

/obj/keypad/bankvault
	id = 11

/obj/keypad/panic_room
	id = 12

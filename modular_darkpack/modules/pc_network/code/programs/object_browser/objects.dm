///these are both array lists because when I tried to datumize them the callbacks got fucky.
/obj
	var/network_auth
	var/network_id
	/// AUTOMATION_SIGNAL = list("network" = id, "allow_restricted" = FALSE), see /datum/component/networked
	var/list/pc_network_switches

/obj/proc/get_network_id()
	var/datum/component/networked/net = GetComponent(/datum/component/networked)
	return net?.network_id

/obj/proc/get_pc_actions()
	return list()

/obj/proc/get_pc_triggers()
	return list()

/obj/proc/get_pc_variables()
	return list()

/obj/Initialize(mapload)
	. = ..()
	if(network_id)
		add_network_component()

/obj/proc/add_network_component()
	AddComponent(/datum/component/networked, get_pc_actions(), network_id, get_pc_triggers(), pc_network_switches, get_pc_variables())

/obj/effect/add_network_component()
	return

/obj/machinery/button
	network_auth = PC_NETWORK_ADMIN
	network_id = PC_NETWORK_OFFLINE

/obj/machinery/button/get_pc_actions()
	return list(
		"press" = list(
			AUTOMATION_NAME = "Аварийное управление",
			AUTOMATION_DESC = "Активирует защищённую кнопку.",
			AUTOMATION_CALLBACK = CALLBACK(src, TYPE_PROC_REF(/obj/machinery/button, pc_network_press)),
			AUTOMATION_MIN_ROLE = network_auth,
			AUTOMATION_ALLOW_AUTOMATE = TRUE,
		)
	)

/obj/machinery/button/get_pc_triggers()
	return list(
		"pressed" = list(
			AUTOMATION_NAME = "Кнопка нажата",
			AUTOMATION_DESC = "Срабатывает при нажатии кнопки.",
			AUTOMATION_SIGNAL = COMSIG_BUTTON_PRESSED,
			AUTOMATION_MIN_ROLE = PC_NETWORK_USER,
		),
	)

/obj/machinery/button/proc/pc_network_press(datum/bank_account/account, mob/user)
	if(!user)
		return FALSE
	return attempt_press(user)

/obj/item/assembly
	network_id = PC_NETWORK_OFFLINE

/obj/item/assembly/signaler/get_pc_triggers()
	return list(
		"received" = list(
			AUTOMATION_NAME = "Получен сигнал",
			AUTOMATION_DESC = "Срабатывает при получении сигнала с подходящим кодом.",
			AUTOMATION_SIGNAL = COMSIG_ASSEMBLY_SIGNALER_RECEIVED,
			AUTOMATION_MIN_ROLE = PC_NETWORK_USER,
		),
	)

/obj/item/assembly/signaler/get_pc_actions()
	return list(
		"send" = list(
			AUTOMATION_NAME = "Отправить сигнал",
			AUTOMATION_DESC = "Передаёт код устройства на заданной частоте.",
			AUTOMATION_CALLBACK = CALLBACK(src, PROC_REF(pc_send_signal)),
			AUTOMATION_MIN_ROLE = PC_NETWORK_USER,
			AUTOMATION_ALLOW_AUTOMATE = TRUE,
		),
	)

/obj/item/assembly/signaler/proc/pc_send_signal(datum/bank_account/account, mob/user)
	if(!secured || !isturf(get_turf(src))) // signal() dereferences the turf, nullspace would runtime
		return FALSE
	if(cooldown_length > 0)
		if(TIMER_COOLDOWN_RUNNING(src, COOLDOWN_SIGNALLER_SEND))
			return FALSE
		TIMER_COOLDOWN_START(src, COOLDOWN_SIGNALLER_SEND, cooldown_length)
	INVOKE_ASYNC(src, PROC_REF(signal))
	return TRUE

/obj/item/assembly/infra/get_pc_triggers()
	return list(
		"beam_broken" = list(
			AUTOMATION_NAME = "Луч прерван",
			AUTOMATION_DESC = "Срабатывает при пересечении луча.",
			AUTOMATION_SIGNAL = COMSIG_ASSEMBLY_INFRA_TRIGGERED,
			AUTOMATION_MIN_ROLE = PC_NETWORK_USER,
		),
	)

/obj/item/assembly/infra/get_pc_actions()
	return list(
		"toggle_power" = list(
			AUTOMATION_NAME = "Переключить луч",
			AUTOMATION_DESC = "Включает или отключает излучатель.",
			AUTOMATION_CALLBACK = CALLBACK(src, PROC_REF(pc_toggle_power)),
			AUTOMATION_MIN_ROLE = PC_NETWORK_USER,
			AUTOMATION_ALLOW_AUTOMATE = TRUE,
		),
		"toggle_visible" = list(
			AUTOMATION_NAME = "Переключить видимость",
			AUTOMATION_DESC = "Показывает или скрывает луч.",
			AUTOMATION_CALLBACK = CALLBACK(src, PROC_REF(pc_toggle_visible)),
			AUTOMATION_MIN_ROLE = PC_NETWORK_USER,
			AUTOMATION_ALLOW_AUTOMATE = TRUE,
		),
	)

/obj/item/assembly/infra/proc/pc_toggle_power(datum/bank_account/account, mob/user)
	if(!secured)
		return FALSE
	toggle_on()
	return TRUE

/obj/item/assembly/infra/proc/pc_toggle_visible(datum/bank_account/account, mob/user)
	if(!secured)
		return FALSE
	toggle_visible()
	return TRUE

/obj/item/assembly/voice/get_pc_triggers()
	return list(
		"heard" = list(
			AUTOMATION_NAME = "Голос распознан",
			AUTOMATION_DESC = "Срабатывает, когда анализатор слышит заданную фразу или голос, а в режиме датчика — любую речь.",
			AUTOMATION_SIGNAL = COMSIG_ASSEMBLY_VOICE_TRIGGERED,
			AUTOMATION_MIN_ROLE = PC_NETWORK_USER,
		),
	)

/datum/pc_hack/adware
	name = "Рекламный вирус"
	desc = "Заполняет экран устройства назойливой рекламой."

/datum/pc_hack/adware/can_target(atom/target)
	if(!istype(target, /obj/machinery/computer/pc))
		return "У устройства [target.get_network_device_id()] нет экрана."
	return null

/datum/pc_hack/adware/execute(datum/pc_program/hacking/source, atom/target, mob/user)
	var/obj/machinery/computer/pc/target_pc = target
	if(!istype(target_pc))
		return "Устройство отключилось во время взлома."
	target_pc.infect_adware(HACK_ADWARE_DURATION)
	target_pc.visible_message(span_warning("Экран [target_pc] заполняют рекламные окна!"))
	return "Реклама на [target_pc.get_network_device_id()] будет показываться [DisplayTimeText(HACK_ADWARE_DURATION)]."

/datum/pc_hack/imageboard_tap
	name = "Перехват сообщений"
	desc = "Временно копирует сюда сообщения с имиджборда, отправленные с этого устройства."
	difficulty_mod = 1

/datum/pc_hack/imageboard_tap/can_target(atom/target)
	var/obj/machinery/computer/pc/target_pc = target
	if(!istype(target_pc))
		return "[target.get_network_device_id()] не является компьютером."
	if(!target_pc.get_program(/datum/pc_program/imageboard))
		return "На [target.get_network_device_id()] нет приложения «Имиджборд»."
	return null

/datum/pc_hack/imageboard_tap/execute(datum/pc_program/hacking/source, atom/target, mob/user)
	var/obj/machinery/computer/pc/target_pc = target
	var/datum/pc_program/imageboard/board = istype(target_pc) ? target_pc.get_program(/datum/pc_program/imageboard) : null
	if(!board)
		return "Имиджборд исчез во время взлома."
	board.tap = WEAKREF(source)
	board.tap_until = world.time + HACK_TAP_DURATION
	return "Перехват на [target.get_network_device_id()] включён. Новые сообщения появятся в разделе «Перехваты»."

/datum/pc_hack/locate
	name = "Найти устройство"
	desc = "Определяет примерное местоположение устройства."
	difficulty_mod = 1

/datum/pc_hack/locate/execute(datum/pc_program/hacking/source, atom/target, mob/user)
	var/area/where = get_area(target)
	if(!where)
		return "Сигнал потерян. [target.get_network_device_id()] не передаёт местоположение."
	return "Устройство [target.get_network_device_id()] находится в районе [where.name]."

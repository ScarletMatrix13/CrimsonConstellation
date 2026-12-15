/datum/pc_hack/bank_tap
	name = "Перехват переводов"
	desc = "Записывает платежи из приложения «Банк». Часть средств иногда попадает на счёт, открытый на этом ПК."
	difficulty_mod = 2

/datum/pc_hack/bank_tap/can_target(atom/target)
	var/obj/machinery/computer/pc/target_pc = target
	if(!istype(target_pc))
		return "[target.get_network_device_id()] не является компьютером."
	if(!target_pc.get_program(/datum/pc_program/bank))
		return "На [target.get_network_device_id()] нет приложения «Банк»."
	return null

/datum/pc_hack/bank_tap/execute(datum/pc_program/hacking/source, atom/target, mob/user)
	var/obj/machinery/computer/pc/target_pc = target
	var/datum/pc_program/bank/bank = istype(target_pc) ? target_pc.get_program(/datum/pc_program/bank) : null
	if(!bank)
		return "Приложение «Банк» исчезло во время взлома."
	bank.tap = WEAKREF(source)
	bank.tap_until = world.time + HACK_BANK_TAP_DURATION
	return "Перехват на [target.get_network_device_id()] включён. Переводы появятся в разделе «Платежи»."

/datum/pc_hack/atm_tap
	name = "Перехват в банкомате"
	desc = "Записывает пополнения и снятия в этом банкомате. Часть снятых средств иногда попадает на счёт, открытый на этом ПК."
	difficulty_mod = 2

/datum/pc_hack/atm_tap/applies_to(atom/target)
	return istype(target, /obj/machinery/atm)

/datum/pc_hack/atm_tap/execute(datum/pc_program/hacking/source, atom/target, mob/user)
	var/obj/machinery/atm/atm = target
	if(!istype(atm))
		return "Банкомат отключился во время взлома."
	source.tap_atm(atm, HACK_BANK_TAP_DURATION)
	return "Перехват на [atm.get_network_device_id()] включён. Снятия и пополнения появятся в разделе «Платежи»."

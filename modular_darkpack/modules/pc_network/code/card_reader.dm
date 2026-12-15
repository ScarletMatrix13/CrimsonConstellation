/obj/machinery/pc_card_reader
	name = "сетевой считыватель карт"
	desc = "Сканирует банковскую карту или удостоверение и временно передаёт данные в фонд ETF, чтобы оператор мог зарегистрировать счёт."
	icon = 'icons/obj/machines/turret_control.dmi'
	icon_state = "control"
	density = FALSE
	anchored = TRUE
	network_id = PC_NETWORK_PUBLIC
	var/scan_duration = 30 SECONDS

/obj/machinery/pc_card_reader/attackby(obj/item/I, mob/user, params)
	var/datum/component/networked/comp = GetComponent(/datum/component/networked)
	var/datum/pc_network/current_network = GLOB.pc_networks[comp.network_id]
	if(istype(I, /obj/item/card/credit) || istype(I, /obj/item/card/id))
		var/datum/bank_account/acc = null
		if(istype(I, /obj/item/card/credit))
			var/obj/item/card/credit/C = I
			acc = C.registered_account
		else if(istype(I, /obj/item/card/id))
			var/obj/item/card/id/ID = I
			acc = ID.registered_account
		if(!acc)
			to_chat(user, span_warning("К карте не привязан счёт."))
			return
		if(!current_network?.etf)
			to_chat(user, span_warning("В этой сети нет фонда ETF."))
			return
		current_network.etf.publish_card(acc, scan_duration, src)
		to_chat(user, span_notice("Карта доступна оператору фонда сети [current_network.name] в течение [DisplayTimeText(scan_duration)] для регистрации."))
		balloon_alert(user, "карта зарегистрирована")
		return
	return ..()

/obj/machinery/pc_card_reader/examine(mob/user)
	. = ..()
	var/datum/component/networked/C = GetComponent(/datum/component/networked)
	var/datum/pc_network/current_network = GLOB.pc_networks[C.network_id]
	if(current_network)
		. += span_notice("Подключено к сети [current_network.name].")

/obj/machinery/pc_area_scanner
	name = "сетевой сканер помещения"
	desc = "Учитывает наличные и товары в помещении и передаёт данные в финансовый журнал сети."
	icon = 'icons/obj/machines/cell_charger.dmi'
	icon_state = "scellbig"
	density = FALSE
	anchored = TRUE
	network_id = PC_NETWORK_PUBLIC
	var/area/scanned_area
	var/scanned_dollars = 0
	var/list/scanned_commodities = list()
	var/last_scan_time = 0
	COOLDOWN_DECLARE(scan_cooldown)

/obj/machinery/pc_area_scanner/Destroy()
	scanned_area = null
	return ..()

/obj/machinery/pc_area_scanner/proc/scan()
	var/area/A = get_area(src)
	scanned_area = A
	scanned_dollars = 0
	scanned_commodities = list()
	last_scan_time = world.time
	if(!A)
		return
	var/list/queue = A.contents.Copy()
	for(var/atom/AM in queue)
		if(AM == src || ismob(AM))
			continue
		if(istype(AM, /obj/item/stack/dollar))
			var/obj/item/stack/dollar/D = AM
			scanned_dollars += D.get_item_credit_value()
			continue
		if(istype(AM, /obj/item))
			var/obj/item/I = AM
			var/datum/commodity/C = SScommodities.commodity_for_item(I)
			if(C)
				var/units = 1
				if(istype(I, /obj/item/stack))
					var/obj/item/stack/S = I
					units = S.amount
				scanned_commodities[C.ticker] += units
		if(length(AM.contents))
			queue += AM.contents

/obj/machinery/pc_area_scanner/attack_hand(mob/living/user, list/modifiers)
	if(!COOLDOWN_FINISHED(src, scan_cooldown))
		balloon_alert(user, "калибровка")
		return TRUE
	COOLDOWN_START(src, scan_cooldown, 10 SECONDS)
	scan()
	balloon_alert(user, "сканирование завершено")
	return TRUE

/obj/machinery/pc_area_scanner/examine(mob/user)
	. = ..()
	var/datum/component/networked/C = GetComponent(/datum/component/networked)
	var/datum/pc_network/current_network = GLOB.pc_networks[C.network_id]
	if(current_network)
		. += span_notice("Подключено к сети [current_network.name].")

/obj/machinery/pc_card_reader/loan
	name = "сетевой кредитный терминал"
	desc = "Сканирует банковскую карту или удостоверение. Оператор сети временно получает возможность выдать заём или взыскать долг."

/obj/machinery/pc_card_reader/loan/attackby(obj/item/I, mob/user, params)
	var/datum/component/networked/comp = GetComponent(/datum/component/networked)
	var/datum/pc_network/current_network = GLOB.pc_networks[comp.network_id]
	if(istype(I, /obj/item/card/credit) || istype(I, /obj/item/card/id))
		var/datum/bank_account/acc = null
		if(istype(I, /obj/item/card/credit))
			var/obj/item/card/credit/C = I
			acc = C.registered_account
		else
			var/obj/item/card/id/ID = I
			acc = ID.registered_account
		if(!acc)
			to_chat(user, span_warning("К карте не привязан счёт."))
			return
		if(!current_network?.treasury)
			to_chat(user, span_warning("У этой сети нет казны."))
			return
		current_network.treasury.publish_card(acc, scan_duration)
		to_chat(user, span_notice("Карта доступна оператору сети [current_network.name] в течение [DisplayTimeText(scan_duration)] для выдачи займа или взыскания долга."))
		balloon_alert(user, "карта зарегистрирована")
		return
	return ..()

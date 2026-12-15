/obj/machinery/pc_cash_depositor
	name = "сетевой терминал внесения наличных"
	desc = "Усиленный купюроприёмник. Пересчитывает и уничтожает купюры, зачисляя сумму в казну сети."
	icon = 'icons/obj/machines/cell_charger.dmi'
	icon_state = "scellbig"
	density = TRUE
	anchored = TRUE
	network_id = PC_NETWORK_PUBLIC

/obj/machinery/pc_cash_depositor/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!iscash(tool))
		return ..()
	var/datum/component/networked/C = GetComponent(/datum/component/networked)
	var/datum/pc_network/current_network = GLOB.pc_networks[C.network_id]
	var/datum/pc_treasury/treasury = current_network?.treasury
	if(!treasury)
		to_chat(user, span_warning("[src] не подключён к казне сети."))
		return ITEM_INTERACT_BLOCKING
	var/value = tool.get_item_credit_value()
	if(value < 1)
		return ITEM_INTERACT_BLOCKING
	treasury.deposit(value)
	to_chat(user, span_notice("[src] уничтожает [value] [MONEY_NAME] и зачисляет сумму в казну сети [current_network.name]."))
	balloon_alert(user, "внесено [value]")
	qdel(tool)
	return ITEM_INTERACT_SUCCESS

/obj/machinery/pc_cash_depositor/examine(mob/user)
	. = ..()
	var/datum/component/networked/C = GetComponent(/datum/component/networked)
	var/datum/pc_network/current_network = GLOB.pc_networks[C.network_id]
	if(current_network)
		. += span_notice("Подключено к сети [current_network.name].")

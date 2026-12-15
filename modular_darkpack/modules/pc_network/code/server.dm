/obj/item/flatpack/pc_server
	name = "домашний сервер"
	machine_path = /obj/machinery/pc_server

/obj/machinery/pc_server
	name = "сетевой сервер"
	desc = "Сервер в стойке. Подключите его к существующей сети или создайте новую. Мультитул можно привязать к сети сервера."
	icon = 'modular_darkpack/modules/pc_network/icons/racks.dmi'
	icon_state = "rack_2"
	density = TRUE
	anchored = TRUE
	SET_BASE_VISUAL_PIXEL(0, 4)
	var/datum/pc_network/player/network
	/// Hack difficulty this server adds to its network, set by the Computers skill of whoever tuned it
	var/hack_contribution = 0

/obj/machinery/pc_server/examine(mob/user)
	. = ..()
	if(network)
		. += span_notice("Сеть [network.name]. Серверов в сети — [length(network.servers)].")
		if(network.private)
			. += span_notice("Сеть частная.")
		if(network.is_restricted)
			. += span_notice("Доступ к сети ограничен.")
	else
		. += span_notice("Сервер не подключён к сети.")

/obj/machinery/pc_server/Destroy()
	detune()
	return ..()

/obj/machinery/pc_server/update_overlays()
	. = ..()
	if(network)
		. += emissive_appearance(icon, "rack_2_emissive", src)
		. += mutable_appearance(icon, "rack_2_on", src)

/obj/machinery/pc_server/proc/tune(datum/pc_network/player/new_network, mob/living/tuner)
	// 5 + Computers
	hack_contribution = clamp(5 + (tuner ? tuner.st_get_stat(STAT_COMPUTER) : 0), 6, 10)
	if(network == new_network)
		network.recalculate_difficulty()
		return
	detune()
	network = new_network
	network.add_server(src)
	update_appearance()
	set_light(1, 2, COLOR_FIRE_LIGHT_RED)

/obj/machinery/pc_server/proc/detune()
	var/datum/pc_network/player/old = network
	network = null
	hack_contribution = 0
	old?.remove_server(src)
	update_appearance()
	set_light(0, 0, COLOR_FIRE_LIGHT_RED)

/// Tunes to an existing network. Private or restricted networks need a Computers roll first.
/obj/machinery/pc_server/proc/try_tune(mob/living/user, datum/pc_network/player/target)
	if(target != network && (target.private || target.is_restricted))
		var/datum/storyteller_roll/hack_network/roll = new()
		roll.difficulty = target.hack_difficulty
		var/result = roll.st_roll(user, src) // can sleep
		qdel(roll)
		if(QDELETED(target) || !user.Adjacent(src))
			return FALSE
		if(result != ROLL_SUCCESS)
			to_chat(user, span_warning("Не удалось взломать сеть [target.name]."))
			return FALSE
	tune(target, user)
	to_chat(user, span_notice("Вы подключаете сервер к сети [target.name]."))
	return TRUE

/obj/machinery/pc_server/attack_hand(mob/user, list/modifiers)
	. = ..()
	if(.)
		return
	var/list/options = list()
	if(network)
		options += list("Изменить видимость сети", "Изменить ограничение доступа", "Отключиться")
	options += list("Создать сеть", "Подключиться к сети")
	var/choice = tgui_input_list(user, "Настройки сервера", name, options)
	if(!choice || !user.Adjacent(src))
		return

	switch(choice)
		if("Создать сеть")
			var/new_name = sanitize(tgui_input_text(user, "Введите название новой сети.", "Создать сеть", max_length = 32))
			if(!new_name || !user.Adjacent(src))
				return
			for(var/net_id in GLOB.pc_networks)
				var/datum/pc_network/existing = GLOB.pc_networks[net_id]
				if(existing && LOWER_TEXT(existing.name) == LOWER_TEXT(new_name))
					to_chat(user, span_warning("Сеть с таким названием уже есть."))
					return
			var/datum/pc_network/player/new_net = new /datum/pc_network/player(new_name)
			tune(new_net, user)
			to_chat(user, span_notice("Сеть [new_name] создана. Сервер подключён."))
			new_net.send_password_to(user)

		if("Подключиться к сети")
			var/list/choices = list()
			for(var/net_id in GLOB.pc_networks)
				var/datum/pc_network/player/net = GLOB.pc_networks[net_id]
				if(istype(net))
					choices[net.name] = net
			if(!length(choices))
				to_chat(user, span_warning("Нет сетей игроков для подключения."))
				return
			var/picked = tgui_input_list(user, "Выберите сеть.", "Подключиться к сети", choices)
			if(!picked || !user.Adjacent(src))
				return
			var/datum/pc_network/player/target = choices[picked]
			if(QDELETED(target))
				return
			try_tune(user, target)

		if("Изменить видимость сети")
			if(!network)
				return
			network.private = !network.private
			to_chat(user, span_notice("Сеть [network.name] теперь [network.private ? "частная" : "общедоступная"]."))

		if("Изменить ограничение доступа")
			if(!network)
				return
			network.is_restricted = !network.is_restricted
			to_chat(user, span_notice("Доступ к сети [network.name] теперь [network.is_restricted ? "ограничен" : "открыт"]."))

		if("Отключиться")
			var/net_name = network?.name
			detune()
			to_chat(user, span_notice("Сервер отключён от сети [net_name]."))

/// Pairs the multitool with this server's network. The multitool's buffer then holds the network.
/obj/machinery/pc_server/multitool_act(mob/living/user, obj/item/multitool/tool)
	if(!network)
		balloon_alert(user, "сервер не подключён к сети!")
		return ITEM_INTERACT_BLOCKING
	tool.set_buffer(network)
	balloon_alert(user, "сеть привязана")
	to_chat(user, span_notice("Вы привязываете [tool] к сети [network.name]."))
	return ITEM_INTERACT_SUCCESS

/proc/find_pc_network_by_name(net_name)
	if(!istext(net_name))
		return null
	var/lowered = LOWER_TEXT(net_name)
	for(var/net_id in GLOB.pc_networks)
		var/datum/pc_network/player/net = GLOB.pc_networks[net_id]
		if(istype(net) && LOWER_TEXT(net.name) == lowered)
			return net
	return null

/proc/get_or_create_player_network(net_name, mob/creator)
	if(!istext(net_name) || !length(net_name))
		return null
	var/datum/pc_network/player/net = find_pc_network_by_name(net_name)
	if(net)
		return net
	net = new /datum/pc_network/player(net_name)
	net.send_password_to(creator)
	return net

/obj/machinery/pc_server/mapped
	/// Name of the network to tune to on mapload. If null the server is just left untuned.
	var/mapped_network_name
	var/mapped_private
	var/mapped_restricted
	/// If set, this server's hack_contribution is forced to this value (1-10) instead of 5 + the tuner's Computers
	var/mapped_hack_difficulty

/obj/machinery/pc_server/mapped/Initialize(mapload)
	. = ..()
	if(mapload)
		return INITIALIZE_HINT_LATELOAD

/obj/machinery/pc_server/mapped/post_machine_initialize()
	. = ..()
	if(!mapped_network_name)
		return

	// A mapped networked device may have already made the network.
	var/datum/pc_network/player/net = get_or_create_player_network(mapped_network_name)
	if(!isnull(mapped_private))
		net.private = mapped_private
	if(!isnull(mapped_restricted))
		net.is_restricted = mapped_restricted

	tune(net, null)

/// Applies the mapped hack difficulty after the normal Computers-based calculation.
/obj/machinery/pc_server/mapped/tune(datum/pc_network/player/new_network, mob/living/tuner)
	. = ..()
	if(isnull(mapped_hack_difficulty) || !network)
		return
	hack_contribution = mapped_hack_difficulty
	network.recalculate_difficulty()

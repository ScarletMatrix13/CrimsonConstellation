/obj/item/smartphone
	name = "smartphone"
	desc = "Карманное устройство, с которого можно позвонить кому угодно."
	icon = 'modular_darkpack/modules/phones/icons/phone.dmi'
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/phones/icons/phone_onfloor.dmi')
	base_icon_state = "phone"
	icon_state = "phone"
	inhand_icon_state = "phone"
	lefthand_file = 'modular_darkpack/modules/phones/icons/lefthand.dmi'
	righthand_file = 'modular_darkpack/modules/phones/icons/righthand.dmi'
	item_flags = NOBLUDGEON
	w_class = WEIGHT_CLASS_SMALL
	resistance_flags = FIRE_PROOF | ACID_PROOF
	// Who owns this phone on initialization?
	var/datum/weakref/owner_weakref
	// There's a radio in my phone that calls me stud muffin.
	var/obj/item/radio/vampire/phone_radio
	// Cooldown for the phone call sound.
	COOLDOWN_DECLARE(ringer_cooldown)
	// Contacts the phone has saved.
	var/list/contacts = list()
	// Contacts the phone has blocked.
	var/list/blocked_contacts = list()
	// The phone history of the phone.
	var/list/phone_history_list = list()
	// Currently viewed newscaster channel. Used for IRC Announcements
	var/obj/machinery/newscaster/irc_channel
	// Do we have a SIM card?
	var/obj/item/sim_card/sim_card
	/// If we should spawn a SIM card as init, what should its type be?
	var/default_sim_card_type = /obj/item/sim_card
	// There's a wiki in our phone. Literally.
	var/obj/item/book/manual/wiki/wiki_book
	// Is the phone opened?
	var/opened = FALSE
	/// Is this phone always open?
	var/always_open = FALSE
	// The phone's current state.
	VAR_PRIVATE/current_state = PHONE_AVAILABLE
	// The number the phone has dialed.
	var/dialed_number
	// The frequency in use for a phone call.
	var/secure_frequency
	// Current sound to play when the phone is ringing.
	var/call_sound = 'modular_darkpack/modules/phones/sounds/call.ogg'
	// If the phone should play a sound when ringing.
	var/ringer = TRUE
	// If the phone shows balloon alerts when ringing.
	var/vibration = TRUE
	// ID of the timer that the phone uses for ringing. Deleted once the user denies a phone call or misses it.
	var/phone_ringing_timer = null
	// The phone number of the phone calling us. If any.
	var/incoming_phone_number = null

	/// A list of associative lists with three indeces: NETWORK_ID, OUR_ROLE and USE_JOB_TITLE. So that contact_networks is populated on init.
	var/list/contact_networks_pre_init = null
	/// A list of contact networks to be added in. Order matters, as if members overlap they will only get the first contact.
	var/list/contact_networks = null
	var/important_contact_of = null
	custom_price = 100
	//texting stuff
	var/list/conversations = list()
	var/current_viewed_conversation = null
	var/phone_background = ""
	var/endpost_username = null //username for the endpost app

/obj/item/smartphone/Initialize(mapload)
	. = ..()
	GLOB.phones_list += src
	if(!sim_card && default_sim_card_type)
		sim_card = new default_sim_card_type(src)
		sim_card.phone_weakref = WEAKREF(src)
	phone_radio = new(src)
	phone_radio.keyslot = new
	phone_radio.radio_noise = FALSE
	phone_radio.canhear_range = 1
	irc_channel = new()
	wiki_book = new()
	become_hearing_sensitive(ROUNDSTART_TRAIT)
	phone_background = "BG_[rand(1,18)]" // pick a random phone background when spawned

/obj/item/smartphone/proc/update_initialized_contacts(mob/living/carbon/owner, client/owner_client)
	owner_weakref = WEAKREF(owner)
	var/contact_name = owner_client?.prefs?.read_preference(/datum/preference/text/phone_contact_name) || owner?.real_name // Allows setting a custom contact name
	if(LAZYLEN(contact_networks_pre_init))
		LAZYINITLIST(contact_networks)
		for(var/list/contact_network_info as anything in contact_networks_pre_init)
			var/list/network_contacts = GLOB.contact_networks[contact_network_info[NETWORK_ID]]

			var/our_role = contact_network_info[OUR_ROLE]
			if(contact_network_info[USE_JOB_TITLE] && !isnull(owner) && owner?.job)
				var/datum/job/job = SSjob.get_job(owner.job)
				our_role = job_title_ru(job.title) // CORVAX EDIT CHANGE - ORIGINAL: our_role = job.title

			var/datum/contact_network/contact_network = new(network_contacts, our_role)
			contact_networks += contact_network

			var/datum/contact/our_contact = new(contact_name, sim_card.phone_number, our_role, WEAKREF(src))
			network_contacts |= our_contact

	for(var/obj/item/smartphone/P as anything in GLOB.phones_list)
		P.update_contacts()

	if(important_contact_of && owner && sim_card.phone_number)
		GLOB.important_contacts[important_contact_of] = new /datum/phonecontact(contact_name, sim_card.phone_number)

	var/name_pref = owner_client?.prefs?.read_preference(/datum/preference/text/phone_published_name)
	if(name_pref)
		publish_number(owner, name_pref, save = FALSE)

	SEND_SIGNAL(src, COMSIG_PHONE_CONTACTS_INITIALIZED, owner, owner_client)	// CORVAX EDIT ADD

/obj/item/smartphone/Destroy(force)
	unpublish_number()
	SEND_SIGNAL(src, COMSIG_ALL_MASQUERADE_REINFORCE)
	GLOB.phones_list -= src
	for(var/datum/contact_network/contact_network as anything in contact_networks)
		for(var/datum/contact/our_contact in contact_network.contacts)
			if(our_contact.number == sim_card.phone_number)
				contact_network.contacts -= our_contact

	remove_shared_particles("phone_ringing", delete_on_empty = FALSE)

	lose_hearing_sensitivity(ROUNDSTART_TRAIT)
	UnregisterSignal(src, COMSIG_MOVABLE_HEAR)
	if(sim_card)
		QDEL_NULL(sim_card)
	if(phone_radio)
		QDEL_NULL(phone_radio.keyslot)
		QDEL_NULL(phone_radio)
	if(irc_channel)
		QDEL_NULL(irc_channel)
	if(wiki_book)
		QDEL_NULL(wiki_book)
	return ..()

/obj/item/smartphone/examine(mob/user)
	. = ..()
	. += span_notice("[EXAMINE_HINT("Используйте в руке")], чтобы посмотреть на экран.")
	. += span_notice("[EXAMINE_HINT("Alt-клик")] или [EXAMINE_HINT("ПКМ")] включает и выключает экран.")
	if(sim_card)
		. += span_notice("[EXAMINE_HINT("Ctrl-клик")] вынимает [sim_card.declent_ru(ACCUSATIVE)].")
		if(sim_card.phone_number && (user.is_holding(src) || isobserver(user)))
			. += span_notice("Номер телефона: [span_bold("[sim_card.phone_number]")].")
	else
		. += span_notice("Сюда можно [EXAMINE_HINT("вставить")] SIM-карту.")

/obj/item/smartphone/attack_self(mob/user, modifiers)
	. = ..()
	if(!opened)
		toggle_screen(user)
	ui_interact(user)

/obj/item/smartphone/click_alt(mob/user)
	if(!user.is_holding(src))
		return CLICK_ACTION_BLOCKING
	toggle_screen(user)
	return CLICK_ACTION_SUCCESS

/obj/item/smartphone/item_ctrl_click(mob/user)
	if(!user.is_holding(src))
		return CLICK_ACTION_BLOCKING
	if(!sim_card)
		balloon_alert(user, "нет SIM-карты!")
		return CLICK_ACTION_BLOCKING
	if(do_after(user, 2 SECONDS, src))
		balloon_alert(user, "сим-карта извлечена!")
		log_phone("[key_name(user)] removed a SIM card with the number [sim_card.phone_number] [loc_name(user)]") // CORVAX EDIT CHANGE
		switch(current_state)
			if(PHONE_CALLING)
				hang_up_phone_call(dialed_number)
			if(PHONE_RINGING)
				decline_phone_call()
			if(PHONE_IN_CALL)
				end_phone_call()
		user.put_in_hands(sim_card)
		sim_card.phone_weakref = null
		sim_card = null
		SStgui.update_uis(src)
		return CLICK_ACTION_SUCCESS
	return CLICK_ACTION_BLOCKING

/obj/item/smartphone/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	if(!istype(tool, /obj/item/sim_card))
		return NONE
	if(sim_card)
		balloon_alert(user, "сим-карта уже стоит!")
		return ITEM_INTERACT_BLOCKING
	if(!user.transferItemToLoc(tool, src))
		balloon_alert(user, "не удалось вставить!")
		return ITEM_INTERACT_BLOCKING
	balloon_alert(user, "сим-карта вставлена!")
	sim_card = tool
	sim_card.phone_weakref = WEAKREF(src)
	log_phone("[key_name(user)] inserted a SIM card with the number [sim_card.phone_number] [loc_name(user)]") // CORVAX EDIT CHANGE
	SStgui.update_uis(src)
	return ITEM_INTERACT_SUCCESS

/obj/item/smartphone/update_icon_state()
	. = ..()
	icon_state = (opened && !always_open) ? "[base_icon_state]_on" : base_icon_state
	inhand_icon_state = (opened && !always_open) ? "[base_icon_state]_on" : base_icon_state

/obj/item/smartphone/ui_status(mob/user, datum/ui_state/state)
	if(!opened)
		return UI_CLOSE
	return ..()

/obj/item/smartphone/ui_interact(mob/user, datum/tgui/ui)
	deliver_phone_photos(user) // CORVAX EDIT ADD - PHONE_MEDIA
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Telephone")
		ui.open()

/obj/item/smartphone/ui_assets(mob/user)
	return list(
		get_asset_datum(/datum/asset/simple/phone_assets),
	)

/obj/item/smartphone/ui_data(mob/living/user)
	var/list/data = list()
	if(sim_card)
		data["my_number"] = sim_card.phone_number
		data["no_sim_card"] = FALSE
	else
		data["my_number"] = "SIM-карта не вставлена"
		data["no_sim_card"] = TRUE
	data["phone_in_call"] = (current_state == PHONE_IN_CALL) ? TRUE : FALSE
	data["phone_ringing"] = (current_state == PHONE_RINGING) ? TRUE : FALSE
	data["phone_calling"] = (current_state == PHONE_CALLING) ? TRUE : FALSE
	data["ringer"] = ringer
	data["vibration"] = vibration
	data["speaker_mode"] = (phone_radio.canhear_range == 3) ? TRUE : FALSE
	data["muted"] = !phone_radio.get_broadcasting()
	data["on_hold"] = !phone_radio.get_listening()

	var/list/published_numbers = list()
	for(var/contact, number in SSphones.published_phone_numbers)
		UNTYPED_LIST_ADD(published_numbers, list(
			"name" = contact,
			"number" = number,
		))
	data["published_numbers"] = published_numbers
	data["sim_published"] = sim_card?.published // CORVAX EDIT CHANGE - no SIM card. ORIGINAL: data["sim_published"] = sim_card.published
	data["sim_published_name"] = sim_card?.published_name // CORVAX EDIT CHANGE - no SIM card. ORIGINAL: data["sim_published_name"] = sim_card.published_name

	var/list/our_contacts = list()
	for(var/datum/phonecontact/contact in contacts)
		UNTYPED_LIST_ADD(our_contacts, list(
			"name" = contact.name,
			"number" = contact.number,
		))
	data["our_contacts"] = our_contacts

	var/list/our_blocked_contacts = list()
	for(var/datum/phonecontact/contact in blocked_contacts)
		UNTYPED_LIST_ADD(our_blocked_contacts, list(
			"name" = contact.name,
			"number" = contact.number,
		))
	data["our_blocked_contacts"] = our_blocked_contacts

	var/list/phone_history = list()
	for(var/datum/phone_history/PH in phone_history_list)
		UNTYPED_LIST_ADD(phone_history, list(
			"type" = PH.call_type,
			"type_tooltip" = PH.call_type_tooltip,
			"name" = PH.name,
			"number" = PH.number,
			"time" = PH.time
		))
	data["phone_history"] = phone_history

	var/calling_user = incoming_phone_number ? incoming_phone_number : dialed_number
	if(calling_user)
		data["calling_user"] = get_number_contact_name(calling_user)
	else
		data["calling_user"] = ""

	data["time"] = server_timestamp("hh:mm", ic_time = TRUE)
	data["date"] = phone_date_ru()
	data["background_url"] = phone_background
	data["city_name"] = SSmapping.current_map.get_display_name()

	var/list/conversations_list = list()
	for(var/datum/phone_conversation/convo in conversations)
		var/contact_name = convo.service_name || convo.contact_number // CORVAX EDIT CHANGE - BANK_SMS. ORIGINAL: var/contact_name = convo.contact_number

		for(var/datum/phonecontact/contact in contacts)
			if(contact.number == convo.contact_number)
				contact_name = contact.name
				break

		if(contact_name == convo.contact_number && (convo.contact_number in SSphones.published_phone_numbers))
			contact_name = SSphones.published_phone_numbers[convo.contact_number]

		var/last_msg = ""
		var/last_timestamp = 0
		if(length(convo.messages) > 0)
			var/datum/phone_message/last_message = convo.messages[length(convo.messages)]
			last_msg = last_message.message_text // replaces the phone number under the name
			last_timestamp = last_message.timestamp

		UNTYPED_LIST_ADD(conversations_list, list(
			"contact_name" = contact_name,
			"number" = convo.contact_number,
			"last_message_text" = last_msg,
			"last_timestamp" = last_timestamp,
		))

	data["conversations"] = conversations_list

	if(current_viewed_conversation)
		data["current_conversation_messages"] = format_conversation(current_viewed_conversation)
	else
		data["current_conversation_messages"] = list()

	// CORVAX EDIT REMOVAL - the feed goes out as static data, only when it changes (modular_corvax/modules/phones/code/endpost_feed.dm). ORIGINAL: data["posts"] = SSphones.endpost_posts
	data["endpost_username"] = endpost_username
	data["show_endpost_registration"] = !endpost_username || user.st_get_stat(STAT_TECHNOLOGY) >= 3 //only let big brains change their usernames
	data["is_admin"] = is_admin(user)

	return data

/obj/item/smartphone/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/mob/user = ui.user

	// CRIMSON GRID ADDITION START - normal taps!!
	if(COOLDOWN_FINISHED(src, tap_sound_cooldown))
		var/static/list/ignored_actions_for_clicksound = list(
			"terminal_sound",
			"keyboard_click",
			"viewing_newscaster_channel"
		)

		if(!(action in ignored_actions_for_clicksound) && ringer)
			playsound(loc, 'modular_vcg/master_files/sounds/item/smartphone/aosp/Effect_Tick.ogg', 10, FALSE)
			COOLDOWN_START(src, tap_sound_cooldown, 0.1 SECONDS)
		if(action == "clicksound")
			return
	// CRIMSON GRID ADDITION END - normal taps!!

	var/passed_number = params["number"]
	switch(action)
		if("call")
			start_phone_call(user, params["number"])
			log_phone("[key_name(user)] called [params["number"]] [loc_name(user)]") // CORVAX EDIT CHANGE
			return TRUE

		if("hang")
			if(current_state == PHONE_IN_CALL)
				end_phone_call()
			else
				hang_up_phone_call(dialed_number)
			return TRUE

		if("accept")
			accept_phone_call(user)
			log_phone("[key_name(user)] answered a phone call [loc_name(user)]") // CORVAX EDIT CHANGE
			return TRUE

		if("decline")
			decline_phone_call()
			log_phone("[key_name(user)] declined a phone call [loc_name(user)]") // CORVAX EDIT CHANGE
			return TRUE

		if("publish_number")
			to_chat(user, span_notice("Под этим текстом вы будете значиться в справочнике. Например: Джейн Доу | Управляющая клубом \"Anarchy Rose\""))
			var/name = tgui_input_text(user, "Имя в справочнике", "Публикация номера", max_length = MAX_MESSAGE_LEN)
			if(!name)
				to_chat(user, span_danger("Чтобы опубликовать номер, нужно ввести текст."))
				return
			var/make_persistent = tgui_alert(user, "Хотите сделать этот номер постоянным между раундами? Если у этого персонажа уже есть постоянный номер, он будет заменён.", "Сохранение номера", list("Да", "Нет"))
			if(!sim_card)
				to_chat(user, span_danger("Чтобы опубликовать номер, вставьте SIM-карту."))
				return
			for(var/contact in SSphones.published_phone_numbers)
				if(SSphones.published_phone_numbers[contact] == sim_card.phone_number)
					to_chat(user, span_danger("Ошибка: этот номер уже опубликован."))
					return TRUE
			publish_number(user, name, save = (make_persistent == "Да"))
			return TRUE

		if("unpublish_number")
			for(var/contact in SSphones.published_phone_numbers)
				if(SSphones.published_phone_numbers[contact] != sim_card.phone_number)
					continue
				var/make_persistent = FALSE
				var/mob/living/carbon/owner = owner_weakref?.resolve()
				var/name_pref = owner.client?.prefs?.read_preference(/datum/preference/text/phone_published_name)
				if(name_pref)
					make_persistent = tgui_alert(user, "Хотите удалить этот номер из постоянных?", "Сохранение номера", list("Удалить", "Только на сегодня"))
				unpublish_number(user, contact, save = (make_persistent == "Удалить"))
				return TRUE

		// ori's request to add a custom background URL
		if("custom_background")
			to_chat(user, span_danger("НЕ ставьте изображения, которые можно счесть непристойными, а также отсылающие к событиям после [CURRENT_STATION_YEAR] года. Рекомендуемый размер: 400x600 "))
			var/custom_background = tgui_input_text(user, "Вставьте ссылку на изображение", "Свои обои")
			if(!custom_background)
				to_chat(user, span_danger("Чтобы поставить свои обои, нужна ссылка на изображение."))
				return
			if(!validate_allowed_image_url(user, custom_background))
				return FALSE

			phone_background = custom_background
			log_phone("[key_name(user)] set a custom background image on [src]: [custom_background] [loc_name(user)]") // CORVAX EDIT CHANGE
			return TRUE

		if("add_contact")
			var/number = passed_number || tgui_input_text(user, "Введите номер", "Новый контакт")
			if(!number)
				to_chat(user, span_danger("Нужно указать номер."))
				return FALSE
			if(length(number) > 15)
				to_chat(user, span_danger("Номер слишком длинный"))
				return FALSE
			for(var/datum/phonecontact/contact as anything in contacts)
				if(contact.number == number)
					to_chat(user, span_danger("Этот номер уже есть в ваших контактах!"))
					return FALSE
			var/stripped_number = replacetext(number, " ", "") // remove spaces
			var/new_contact_name = tgui_input_text(user, "Введите имя", "Новый контакт")
			if(!new_contact_name)
				to_chat(user, span_danger("Контакту нужно имя."))
				return FALSE
			for(var/datum/phonecontact/contact as anything in contacts)
				if(contact.number == number)
					to_chat(user, span_danger("Этот номер уже есть в ваших контактах!"))
					return FALSE

			var/datum/phonecontact/new_contact = new()
			new_contact.number = "[stripped_number]"
			new_contact.name = "[new_contact_name]"
			contacts += new_contact
			log_phone("[key_name(user)] added a new contact: [new_contact_name] ([stripped_number]) [loc_name(user)]") // CORVAX EDIT CHANGE
			return TRUE

		if("remove_contact")
			var/number = passed_number || tgui_input_text(user, "Введите номер", "Удаление контакта")
			if(length(number) > 15)
				to_chat(user, span_danger("Номер слишком длинный"))
				return FALSE
			for(var/datum/phonecontact/contact in contacts)
				if(contact.number == number)
					contacts -= contact
					log_phone("[key_name(user)] removed a contact with number: [number] [loc_name(user)]") // CORVAX EDIT CHANGE
					return TRUE
			return FALSE

		if("block")
			var/block_number = passed_number || tgui_input_text(user, "Введите номер, который нужно заблокировать", "Блокировка номера")
			if(!block_number)
				to_chat(user, span_warning("Нужно указать номер."))
				return FALSE
			if(length(block_number) > 15)
				to_chat(user, span_warning("Некорректный номер."))
				return FALSE
			for(var/datum/phonecontact/contact as anything in blocked_contacts)
				if(contact.number == block_number)
					to_chat(user, span_danger("Этот номер уже заблокирован!"))
					return FALSE

			var/datum/phonecontact/blocked_contact = new()
			block_number = replacetext(block_number, " ", "")
			blocked_contact.number = "[block_number]"
			blocked_contact.name = "Заблокированный [length(blocked_contacts)+1]"
			blocked_contacts += blocked_contact
			return TRUE

		if("unblock")
			var/number = passed_number || tgui_input_text(user, "Введите номер, который нужно разблокировать", "Разблокировка номера")
			if(!number)
				to_chat(user, span_warning("Нужно указать номер."))
				return FALSE
			for(var/datum/phonecontact/unblocked_contact in blocked_contacts)
				if(unblocked_contact.number == number)
					blocked_contacts -= unblocked_contact
					return TRUE
			return FALSE

		if("delete_call_history")
			if(!length(phone_history_list))
				to_chat(user, span_danger("Журнал вызовов пуст, удалять нечего."))
				return FALSE

			to_chat(user, span_notice("Записей в журнале вызовов: [length(phone_history_list)]"))
			var/number_of_deletions = tgui_input_number(user, "Сколько записей удалить?", "Очистка журнала", max_value = length(phone_history_list))
			if(!number_of_deletions)
				return FALSE

			//Delete the call history depending on the amount inputed by the User
			if(number_of_deletions > length(phone_history_list))
				//Verify if the requested amount in bigger than the history list.
				to_chat(user, span_warning("Нельзя удалить больше записей, чем есть в журнале."))
				return FALSE
			else
				phone_history_list.Cut(1, number_of_deletions + 1)
			to_chat(user, span_notice("Удалено записей: [number_of_deletions]. Осталось: [length(phone_history_list)]"))
			return TRUE

		if("terminal_sound")
			if(ringer)
				playsound(loc, 'sound/machines/terminal/terminal_select.ogg', 15, TRUE)
			return TRUE

		if("silent")
			ringer = !ringer
			balloon_alert(user, "звук [ringer ? "включён" : "выключен"]!")
			if(!ringer)
				remove_shared_particles("phone_ringing", delete_on_empty = FALSE)
			return TRUE

		if("vibration")
			vibration = !vibration
			balloon_alert(user, "вибрация [vibration ? "включена" : "выключена"]!")
			return TRUE

		if("speaker")
			if(phone_radio.canhear_range == 1)
				phone_radio.canhear_range = 3
				balloon_alert(user, "динамик включён!")
			else
				phone_radio.canhear_range = 1
				balloon_alert(user, "динамик выключен!")
			return TRUE

		if("set_background")
			// CORVAX EDIT CHANGE START - SAFE_IMAGE_URLS. ORIGINAL: phone_background = params["background_url"]
			var/background_key = params["background_url"]
			if(!istext(background_key) || !findtext(background_key, regex(@"^BG_[0-9]{1,2}$")))
				return FALSE
			phone_background = background_key
			// CORVAX EDIT CHANGE END
			return TRUE

		if("mute")
			if(!phone_radio.is_on())
				return FALSE
			phone_radio.set_broadcasting(!phone_radio.get_broadcasting())
			balloon_alert(user, "микрофон [!phone_radio.get_broadcasting() ? "выключен" : "включён"]!")

		if("hold_call")
			phone_radio.set_listening(!phone_radio.get_listening())
			if(!phone_radio.get_listening())
				phone_radio.set_on(FALSE) // do not use set_phone_radio() as it fully resets the radio
				balloon_alert(user, "вызов на удержании!")
			else
				phone_radio.set_on(TRUE)
				balloon_alert(user, "разговор продолжен!")

		if("wiki")
			wiki_book.display_content(user)

		if("view_conversation")
			current_viewed_conversation = params["contact_number"]
			var/datum/phone_conversation/conversation = get_conversation(current_viewed_conversation)
			if(!conversation)
				conversation = new(current_viewed_conversation)
			return TRUE

		// CORVAX EDIT REMOVAL - posting moved to modular_corvax/modules/phones/code/endpost_feed.dm (ids, comments, rate limit). ORIGINAL: if("submit_post") submit_post(user, params["body"])

		if("endpost_registration")
			endpost_registration(user)
			return TRUE

		// CORVAX EDIT REMOVAL - deleting posts moved to modular_corvax/modules/phones/code/endpost_feed.dm ("endpost_delete": the author or an admin, by post id). ORIGINAL: if("remove_endpost") admin-only, by index into SSphones.endpost_posts

		if("keyboard_click")
			/* //CRIMSON EDIT REMOVAL START
			if(ringer)
				playsound(loc, 'modular_darkpack/modules/phones/sounds/keyboard_click.ogg', 75, TRUE)
			*/ // CRIMSON EDIT REMOVAL END
			// CRIMSON EDIT ADDITION START
			if(!ringer)
				return TRUE
			var/key_action = params["sound"]
			var/static/alist/sound_map = alist(
				"del" = 'modular_vcg/master_files/sounds/item/smartphone/aosp/KeypressDelete.ogg',
				"ret" = 'modular_vcg/master_files/sounds/item/smartphone/aosp/KeypressReturn.ogg',
				"spb" = 'modular_vcg/master_files/sounds/item/smartphone/aosp/KeypressSpacebar.ogg',
			)
			var/sound_to_play
			if(!key_action)
				sound_to_play = 'modular_vcg/master_files/sounds/item/smartphone/aosp/KeypressStandard.ogg'
			else if(key_action in sound_map)
				sound_to_play = sound_map[key_action]
			else
				sound_to_play = 'modular_vcg/master_files/sounds/item/smartphone/aosp/KeypressInvalid.ogg'

			playsound(loc, sound_to_play, 35, FALSE)
			// CRIMSON EDIT ADDITION END
			return TRUE
		if("send_message")
			// CORVAX EDIT CHANGE START - PHONE_MEDIA. ORIGINAL: var/contact_number = params["contact_number"] / var/message_text = params["message_text"] / if(!contact_number || !message_text)
			var/contact_number = phone_clean_number(params["contact_number"])
			var/message_text = phone_clean_text(params["message_text"])
			if(!contact_number || !message_text || !sim_card || !sms_ready(user))
			// CORVAX EDIT CHANGE END
				return FALSE
			send_text_message(user, contact_number, message_text)
			if(ringer)
				playsound(loc, 'modular_darkpack/modules/phones/sounds/text_send.ogg', 50, TRUE)
			return TRUE

	return FALSE

/obj/item/smartphone/proc/publish_number(mob/user, sim_name, save = FALSE)
	SSphones.published_phone_numbers[sim_name] = sim_card.phone_number
	to_chat(user, span_notice("Your number is now published."))
	sim_card.published = TRUE
	sim_card.published_name = sim_name
	var/mob/living/carbon/human/owner = owner_weakref?.resolve()
	if(save && owner && owner.client?.prefs)
		log_phone("[key_name(user)] published their number ([sim_name])/[sim_card.phone_number] to the persistent phonebook [loc_name(user)]") // CORVAX EDIT CHANGE
		owner.write_preference_midround(/datum/preference/text/phone_published_name, sim_name)

/obj/item/smartphone/proc/unpublish_number(mob/user, contact, save = FALSE)
	if(isnull(contact))
		for(var/published_contact in SSphones.published_phone_numbers)
			if(SSphones.published_phone_numbers[published_contact] == sim_card.phone_number)
				contact = sim_card.published_name
				break
		if(isnull(contact))
			return
	SSphones.published_phone_numbers -= contact
	sim_card.published = FALSE
	sim_card.published_name = null
	if(user)
		to_chat(user, span_notice("Your number is now unpublished."))
	var/mob/living/carbon/human/owner = owner_weakref?.resolve()
	var/name_pref = owner.client?.prefs?.read_preference(/datum/preference/text/phone_published_name)
	if(save && owner && name_pref)
		log_phone("[key_name(user)] unpublished their number ([contact])/[sim_card.phone_number] from the persistent phonebook [loc_name(user)]") // CORVAX EDIT CHANGE
		owner.write_preference_midround(/datum/preference/text/phone_published_name, null)

/obj/item/smartphone/proc/get_conversation(contact_number)
	for(var/datum/phone_conversation/convo in conversations)
		if(convo.contact_number == contact_number)
			return convo

/obj/item/smartphone/proc/send_text_message(mob/user, contact_number, message_text)
	if(!contact_number || !message_text)
		return FALSE

	var/contact_name = get_number_contact_name(contact_number)
	var/datum/phone_conversation/conversation = get_conversation(contact_number)

	if(!conversation)
		conversation = new(contact_name, contact_number)
		conversations += conversation

	conversation.add_message(message_text, TRUE)

	var/obj/item/smartphone/receiving_phone = SSphones.get_phone_from_number(contact_number)
	if(receiving_phone?.takes_messages_from(sim_card.phone_number)) // CORVAX EDIT CHANGE - PHONE_MEDIA. ORIGINAL: if(receiving_phone)
		var/recv_contact_name = receiving_phone.get_number_contact_name(sim_card.phone_number)
		var/datum/phone_conversation/recv_conversation = receiving_phone.get_conversation(sim_card.phone_number)
		if(!recv_conversation)
			recv_conversation = new(recv_contact_name, sim_card.phone_number)
			receiving_phone.conversations += recv_conversation
		recv_conversation.add_message(message_text, FALSE)
		addtimer(CALLBACK(receiving_phone, PROC_REF(after_text_received), recv_contact_name, message_text), rand(1 SECONDS, 2 SECONDS)) //simulate random delay before sending an audible/visible alert // CORVAX EDIT CHANGE - PHONE_MEDIA. ORIGINAL: addtimer(CALLBACK(receiving_phone, PROC_REF(after_text_received), contact_name, message_text), ...)
		log_phone("[key_name(user)] sent a text to [contact_number]: [message_text] [loc_name(user)]", list("sender" = contact_name, "receiver" = recv_contact_name, "message" = message_text)) // CORVAX EDIT CHANGE
	return TRUE

//stuff to do after a text is received
/obj/item/smartphone/proc/after_text_received(contact_name, message_text)
	// This should support having your notifications set to hidden to not show details without opening the app.
	receive_notification("Message+", contact_name, message_text)

/obj/item/smartphone/proc/format_conversation(contact_number)
	var/datum/phone_conversation/conversation = get_conversation(contact_number)

	if(!conversation)
		conversation = new("Неизвестный", contact_number)

	var/list/formatted_messages = list()
	for(var/datum/phone_message/msg in conversation.messages)
		UNTYPED_LIST_ADD(formatted_messages, list(
			"contact_name" = msg.contact_name,
			"number" = msg.number,
			"message_text" = msg.message_text,
			"time" = msg.time,
			"is_outgoing" = msg.is_outgoing,
			"photo" = msg.photo?.url(), // CORVAX EDIT ADD - PHONE_MEDIA
		))

	return formatted_messages

/obj/item/smartphone/proc/toggle_screen(mob/user)
	opened = always_open || !opened
	update_appearance(UPDATE_ICON_STATE)

// CORVAX EDIT REMOVAL - /obj/item/smartphone/proc/submit_post() moved to modular_corvax/modules/phones/code/endpost_feed.dm ("submit_post" in ui_act)

/obj/item/smartphone/proc/endpost_registration(mob/user)
	// CORVAX EDIT ADD START - PHONE_MEDIA
	var/mob/living/living_user = user
	if(endpost_username && !(istype(living_user) && living_user.st_get_stat(STAT_TECHNOLOGY) >= 3))
		return FALSE
	// CORVAX EDIT ADD END
	var/new_username = tgui_input_text(user, "Придумайте имя пользователя:", "Регистрация в EndPost", max_length = 14) //max size of 14 chars or it starts bumping elements around
	// CORVAX EDIT ADD START - PHONE_MEDIA
	new_username = trim(new_username)
	if(!new_username || QDELETED(src))
		return FALSE
	if(!endpost_username_allowed(new_username))
		to_chat(user, span_warning("В имени можно использовать только русские и латинские буквы, цифры, пробел, дефис, подчёркивание и точку."))
		return FALSE
	if(endpost_username_taken(new_username))
		balloon_alert(user, "имя занято!")
		return FALSE
	// CORVAX EDIT ADD END
	log_phone("[key_name(user)] [endpost_username ? "updated" : "registered"] their username as [new_username] [loc_name(user)]") // CORVAX EDIT CHANGE
	endpost_username = new_username
	return TRUE

/proc/phone_date_ru(ic_time = TRUE, with_year = TRUE)
	var/weekday = capitalize(ru_weekday_name(server_timestamp("DDD", ic_time = ic_time)))
	var/day = text2num(server_timestamp("DD", ic_time = ic_time))
	var/month = ru_month_name(text2num(server_timestamp("MM", ic_time = ic_time)), GENITIVE)
	. = "[weekday], [day] [month]"
	if(with_year)
		. += " [server_timestamp("YYYY", ic_time = ic_time)]"

/proc/log_phone(text, list/data)
	logger.Log(LOG_CATEGORY_PDA_CHAT, text, data)

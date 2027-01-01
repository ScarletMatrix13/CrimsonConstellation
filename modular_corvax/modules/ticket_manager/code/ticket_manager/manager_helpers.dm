/// Returns `/datum/help_ticket` by id from `all_tickets`
/datum/ticket_manager/proc/get_help_ticket_by_id(help_ticket_id)
	if(!help_ticket_id)
		return null

	return all_tickets[help_ticket_id]

/// Everyone who may be staff on some ticket type
/datum/ticket_manager/proc/get_staff_clients()
	var/list/staff = GLOB.admins | GLOB.mentors
	list_clear_nulls(staff)
	return staff

/datum/ticket_manager/proc/can_send_message(client/user, datum/help_ticket/needed_ticket)
	if(needed_ticket.state != TICKET_OPEN)
		to_chat(
			user,
			span_danger("Этот тикет уже закрыт! Создайте новый при необходимости."),
			MESSAGE_TYPE_ADMINPM
		)

		return FALSE

	if(needed_ticket.has_staff_access(user))
		return TRUE

	if(!needed_ticket.admin_replied)
		to_chat(
			user,
			span_danger("На ваш тикет ещё не ответил ни один администратор! Ожидайте ответа."),
			MESSAGE_TYPE_ADMINPM
		)

		return FALSE

	if(!needed_ticket.linked_admin && needed_ticket.external_replies_left <= 0)
		to_chat(
			user,
			span_danger("У вашего тикета нет привязанного администратора! Ожидайте пока кто-то вам ответит."),
			MESSAGE_TYPE_ADMINPM
		)

		return FALSE

	if(!COOLDOWN_FINISHED(user, ticket_response))
		to_chat(
			user,
			span_danger("Слишком быстро! Разрешено писать 1 сообщение в [TICKET_REPLY_COOLDOWN / (1 SECONDS)] секунд."),
			MESSAGE_TYPE_ADMINPM
		)

		return FALSE

	return TRUE

/datum/ticket_manager/proc/link_admin_to_ticket(client/admin, datum/help_ticket/needed_ticket)
	if(!admin || !needed_ticket)
		CRASH("Tried to link admin to ticket with invalid arguments!")

	needed_ticket.link_admin(admin)

/datum/ticket_manager/proc/unlink_admin_from_ticket(client/admin, datum/help_ticket/needed_ticket)
	if(isnull(admin) || isnull(needed_ticket))
		CRASH("Tried to unlink admin from ticket with invalid arguments!")

	if(!needed_ticket.has_staff_access(admin))
		message_admins(
			"[key_name_admin(admin)] попытался отказаться от тикета #[needed_ticket.id], не имея прав доступа к нему!"
		)

		stack_trace("Tried to unlink admin from ticket without required rights!")
		return FALSE

	if(needed_ticket.linked_admin?.client != admin)
		message_admins(
			"[key_name_admin(admin)] попытался отказаться от тикета #[needed_ticket.id], к которому не привязан."
		)

		stack_trace("Tried to unlink admin from ticket not being linked admin!")
		return FALSE

	if(needed_ticket.unlink_linked_admin())
		log_admin("[key_name(admin)] отказался от тикета #[needed_ticket.id].")

		SStgui.update_uis(src)
		for(var/client/admin_to_notify as anything in get_staff_clients())
			if(!needed_ticket.has_staff_access(admin_to_notify))
				continue

			to_chat(
				admin_to_notify,
				span_admin("[key_name_admin(admin)] отказался от тикета [TICKET_OPEN_LINK(needed_ticket.id, "#[needed_ticket.id]")]."),
				MESSAGE_TYPE_ADMINPM
			)

/// Adds user to ticket writers when he starts typing. Used for type indicator in ticket chat UI
/datum/ticket_manager/proc/add_to_ticket_writers(client/writer, datum/help_ticket/needed_ticket, update_ui = TRUE)
	if(!writer || !needed_ticket)
		CRASH("Tried to add writer to ticket with invalid arguments!")

	if(needed_ticket.has_staff_access(writer) && !needed_ticket.linked_admin)
		message_admins("[key_name_admin(writer)] начал отвечать на тикет #[needed_ticket.id].")
		log_admin("[key_name(writer)] начал отвечать на тикет #[needed_ticket.id].")

	needed_ticket.writers |= writer.key
	if(update_ui)
		SStgui.update_uis(src)

/// Removes user from ticket writers when he stops typing or sends message. Used for type indicator in ticket chat UI
/datum/ticket_manager/proc/remove_from_ticket_writers(client/writer, datum/help_ticket/needed_ticket, update_ui = TRUE)
	if(!writer || !needed_ticket)
		CRASH("Tried to remove writer to ticket with invalid arguments!")

	if(needed_ticket.has_staff_access(writer) && !needed_ticket.linked_admin)
		message_admins("[key_name_admin(writer)] перестал отвечать на тикет #[needed_ticket.id].")
		log_admin("[key_name(writer)] перестал отвечать на тикет #[needed_ticket.id].")

	needed_ticket.writers -= writer.key
	if(update_ui)
		SStgui.update_uis(src)

/// Returns `message` as it may be shown: only admins keep HTML markup (attachments), other staff get it escaped
/datum/ticket_manager/proc/escape_staff_markup(client/staff, message)
	if(check_rights_for(staff, R_ADMIN))
		return message
	return html_encode(message)

/// Adds a message to the ticket; only admins may include HTML markup (attachments).
/datum/ticket_manager/proc/add_ticket_message(client/sender, datum/help_ticket/needed_ticket, message)
	if(!sender || !message || !needed_ticket)
		CRASH("Invalid arguments passed to ticket_manager add_ticket_message()!")

	var/sender_is_staff = needed_ticket.has_staff_access(sender) && sender.key != needed_ticket.initiator_key
	if(sender_is_staff)
		link_admin_to_ticket(sender, needed_ticket)
		needed_ticket.admin_replied = TRUE
		message = escape_staff_markup(sender, message)
		send_chat_message_to_player(sender, needed_ticket, message)
		needed_ticket.notify_external_admin_chat_handled("Answered by [key_name(sender)]")
	else
		COOLDOWN_START(sender, ticket_response, TICKET_REPLY_COOLDOWN)
		if(!needed_ticket.linked_admin && needed_ticket.external_replies_left > 0)
			needed_ticket.external_replies_left--
		send_chat_message_to_admin(sender, needed_ticket, message)
		// Players never put markup into the ticket window
		message = sanitize(message)

	remove_from_ticket_writers(sender, needed_ticket, FALSE)
	needed_ticket.messages += list(list(
		"sender" = sender.key,
		"public_sender" = ticket_public_key(sender.key),
		"message" = emoji_parse(message),
		"time" = TICKET_TIMESTAMP(),
	))
	if(needed_ticket.ticket_type_id == TICKET_TYPE_ADMIN)
		SSplexora.aticket_pm(needed_ticket, message, sender_is_staff ? sender.ckey : null)

	deltimer(needed_ticket.ticket_autoclose_timer_id)
	if(needed_ticket.ticket_type_hidden != TICKET_TYPE_HIDDEN_PM)
		needed_ticket.ticket_autoclose_timer_id = addtimer(CALLBACK(src, TYPE_PROC_REF(/datum/ticket_manager, autoclose_ticket), needed_ticket), TICKET_AUTOCLOSE_TIMER, TIMER_STOPPABLE)

	SStgui.update_uis(src)

/// Changes ticket state. Allowed new states: TICKET_OPEN, TICKET_CLOSED, TICKET_RESOLVED
/datum/ticket_manager/proc/set_ticket_state(client/admin, datum/help_ticket/needed_ticket, new_state, external_actor = null, plexora_close_type = null, plexora_close_reason = AHELP_CLOSEREASON_NONE)
	if(!needed_ticket || isnull(new_state))
		CRASH("Invalid parameters passed to ticket_manager set_ticket_state()!")

	var/user_message
	var/admin_message
	var/log_message
	var/ticket_id = needed_ticket.id
	var/ticket_closed = new_state == TICKET_CLOSED
	var/datum/persistent_client/initiator = needed_ticket.initiator_client
	// Who did it: an in-game staff member, a Discord admin (external_actor is their ckey), or nobody (autoclose)
	var/actor_name = admin ? key_name_admin(admin) : (external_actor ? "[external_actor] (Discord)" : null)
	var/actor_log_name = admin ? key_name(admin) : (external_actor ? "[external_actor] (Discord)" : null)
	var/actor_key = admin ? admin.key : external_actor
	var/relay_to_plexora = needed_ticket.ticket_type_id == TICKET_TYPE_ADMIN

	if(new_state != TICKET_OPEN)
		deltimer(needed_ticket.ticket_autoclose_timer_id)
		needed_ticket.ticket_autoclose_timer_id = null

		if(initiator.current_help_ticket != needed_ticket)
			CRASH("Ticket with id [ticket_id] is not the current help ticket for [initiator.ckey]!")

		needed_ticket.closed_at = TICKET_TIMESTAMP()
		initiator.current_help_ticket = null

		var/blackbox_action = ticket_closed ? TICKET_AHELP_ACTION_CLOSED : TICKET_AHELP_ACTION_RESOLVED
		if(!actor_name)
			admin_message = "Тикет #[ticket_id] был автоматически закрыт!"
			user_message = "Ваш тикет был автоматически закрыт! Вы можете создать новый если вам всё ещё нужна помощь."
			needed_ticket.log_to_blackbox(blackbox_action, "[blackbox_action] automatically", null, "TicketManager")
		else
			admin_message = "[actor_name] [ticket_closed ? "закрыл" : "решил"] тикет #[ticket_id]!"
			log_message = "[actor_log_name] [ticket_closed ? "закрыл" : "решил"] тикет #[ticket_id]!"
			user_message = "Ваш тикет #[ticket_id] был [ticket_closed ? "закрыт" : "решён"]!"
			needed_ticket.log_to_blackbox(blackbox_action, "[blackbox_action] by [actor_key]", null, ckey(actor_key))

		if(relay_to_plexora)
			var/close_type = isnull(plexora_close_type) ? (ticket_closed ? AHELP_CLOSETYPE_CLOSE : AHELP_CLOSETYPE_RESOLVE) : plexora_close_type
			SSplexora.aticket_closed(needed_ticket, actor_key ? ckey(actor_key) : "ticketmanager", close_type, plexora_close_reason)

		SEND_SIGNAL(needed_ticket, COMSIG_ADMIN_HELP_MADE_INACTIVE)
		needed_ticket.notify_external_admin_chat_handled(actor_key ? "[ticket_closed ? "Closed" : "Resolved"] by [actor_key]" : "Closed automatically")
	else
		if(initiator.current_help_ticket)
			if(admin)
				to_chat(admin, span_danger("[key_name(initiator.ckey)] уже имеет открытый тикет!"), MESSAGE_TYPE_ADMINPM)
			return

		deltimer(needed_ticket.ticket_autoclose_timer_id)
		needed_ticket.ticket_autoclose_timer_id = null

		initiator.current_help_ticket = needed_ticket
		needed_ticket.closed_at = null
		user_message = "Ваш тикет #[ticket_id] был снова открыт! Проверьте Тикет Менеджер нажав F1!"
		admin_message = "[actor_name] открыл тикет #[ticket_id]!"
		log_message = "[actor_log_name] открыл тикет #[ticket_id]!"
		needed_ticket.log_to_blackbox(TICKET_AHELP_ACTION_REOPENED, "Reopened by [actor_key]", ckey(actor_key))
		if(relay_to_plexora)
			SSplexora.aticket_reopened(needed_ticket, ckey(actor_key))

	needed_ticket.state = new_state
	SStgui.update_uis(src)

	if(initiator.client)
		to_chat(initiator.client, custom_boxed_message("[needed_ticket.get_boxed_message_class()]", "[user_message]"), MESSAGE_TYPE_ADMINPM)
	message_admins(span_admin(admin_message))
	log_admin_private(log_message || admin_message)
	internal_admin_ticket_log(needed_ticket, admin_message)

/datum/ticket_manager/proc/autoclose_ticket(datum/help_ticket/needed_ticket)
	if(!needed_ticket)
		CRASH("Tried to autoclose null ticket!")

	// guard against stale timers
	if(needed_ticket.state != TICKET_OPEN || needed_ticket.initiator_client?.current_help_ticket != needed_ticket)
		return

	set_ticket_state(null, needed_ticket, TICKET_CLOSED)

/datum/ticket_manager/proc/convert_ticket(client/converter, datum/help_ticket/needed_ticket)
	if(needed_ticket.convert(converter))
		SStgui.update_uis(src)

/// Adds little notification to ticket chat about player disconnect
/datum/ticket_manager/proc/client_logout(datum/persistent_client/p_client)
	var/datum/help_ticket/needed_ticket = p_client.current_help_ticket
	if(!needed_ticket)
		return

	var/client/user = p_client.client
	if(!user)
		return

	remove_from_ticket_writers(user, needed_ticket, FALSE)
	needed_ticket.messages += list(list(
		"sender" = TICKET_LOG_SENDER_CLIENT_DISCONNECTED,
		"message" = "[user.key] отключился",
		"time" = TICKET_TIMESTAMP(),
	))
	SStgui.update_uis(src)
	if(needed_ticket.ticket_type_id == TICKET_TYPE_ADMIN)
		SSplexora.aticket_connection(needed_ticket, TRUE)
	// Gotta async this cause clients only logout on destroy, and sleeping in destroy is disgusting
	INVOKE_ASYNC(needed_ticket, TYPE_PROC_REF(/datum/help_ticket, log_to_blackbox), TICKET_AHELP_ACTION_DISCONNECTED, "Client disconnected", user.ckey)

/// Adds little notification to ticket chat about player reconnect
/datum/ticket_manager/proc/client_login(datum/persistent_client/p_client)
	var/datum/help_ticket/needed_ticket = p_client.current_help_ticket
	if(!needed_ticket)
		return

	var/client/user = p_client.client
	if(!user)
		return

	needed_ticket.messages += list(list(
		"sender" = TICKET_LOG_SENDER_CLIENT_CONNECTED,
		"message" = "[user.key] подключился",
		"time" = TICKET_TIMESTAMP(),
	))
	SStgui.update_uis(src)
	if(needed_ticket.ticket_type_id == TICKET_TYPE_ADMIN)
		SSplexora.aticket_connection(needed_ticket, FALSE)
	needed_ticket.log_to_blackbox(TICKET_AHELP_ACTION_RECONNECTED, "Client reconnected", user.ckey)

/// Send admin ticket reply to player, if he's online. And make some logs for other admins.
/// Chat renders `raw_message` as HTML: pass it through escape_staff_markup() first.
/datum/ticket_manager/proc/send_chat_message_to_player(client/admin, datum/help_ticket/needed_ticket, raw_message)
	var/message = emoji_parse(raw_message)
	var/id = needed_ticket.id
	var/is_pm = needed_ticket.ticket_type_hidden == TICKET_TYPE_HIDDEN_PM

	var/text_span_class = needed_ticket.get_text_span_class()
	var/title = span_class(text_span_class, ("Ответ на тикет #[id]"))
	if(is_pm)
		title = span_class(text_span_class, ("Личное сообщение от администратора"))

	var/client/player = needed_ticket.get_initiator_client()
	var/admin_key = key_name(admin, TRUE, FALSE)
	var/player_key = needed_ticket.initiator_client.ckey
	if(player)
		player_key = key_name(player, TRUE, FALSE)

		send_adminhelp_message(
			player,
			fieldset_block(
				title,\
				"[TICKET_REPLY_LINK(id, ticket_public_key(admin.key))]\n\n\
				[span_class(text_span_class, message)]\n\n\
				[span_class(text_span_class, "Нажмите на ник, чтобы ответить. Либо [TICKET_OPEN_LINK(id, "откройте чат")].")]",\
				"boxed_message [needed_ticket.get_boxed_message_class()]"\
			)
		)

	var/log_prefix = "[is_pm ? "PM" : "Ticket #[id]"]: [admin_key] → [player_key]:"
	var/log_message = "[message]"

	for(var/client/admin_client as anything in get_staff_clients())
		if(needed_ticket.has_staff_access(admin_client))
			to_chat(admin_client, span_notice("[span_bold(log_prefix)] [log_message]"), MESSAGE_TYPE_ADMINPM)

	log_admin_private("[log_prefix] [log_message]")
	needed_ticket.log_to_blackbox(TICKET_AHELP_ACTION_REPLY, message, needed_ticket.initiator_ckey, admin.ckey)

/// Send player ticket reply to admin, if he's online. And make some logs for other admins
/datum/ticket_manager/proc/send_chat_message_to_admin(client/player, datum/help_ticket/needed_ticket, raw_message)
	var/message = emoji_parse(sanitize(trim(raw_message)))
	if(!message)
		return

	var/id = needed_ticket.id
	var/is_pm = needed_ticket.ticket_type_hidden == TICKET_TYPE_HIDDEN_PM
	var/title = span_class(needed_ticket.get_text_span_class(), ("Ответ на тикет #[id]"))
	if(is_pm)
		title = span_class(needed_ticket.get_text_span_class(), ("Ответ на личное сообщение"))

	var/client/linked_admin = needed_ticket.linked_admin?.client
	var/admin_key = needed_ticket.linked_admin?.ckey || "Discord"
	var/player_key = key_name(player, TRUE, FALSE)
	if(linked_admin)
		admin_key = key_name(linked_admin, TRUE, FALSE)

		var/ticket_body_actions = check_rights_for(linked_admin, R_ADMIN) ? TICKET_ADMIN(player.mob, id) : TICKET_MENTOR(player.mob, id)
		var/chat_message = "\
			[TICKET_REPLY_LINK(id, player.key)]\n\n\
			[span_class(needed_ticket.get_text_span_class(), message)]\n\n\
			[ticket_body_actions]\
		"
		var/fieldset_block_message = fieldset_block(title, chat_message, "boxed_message [needed_ticket.get_boxed_message_class()]")

		send_adminhelp_message(linked_admin, fieldset_block_message)

	var/log_prefix = "[is_pm ? "PM" : "Ticket #[id]"]: [player_key] → [admin_key]:"
	var/log_message = "[message]"

	for(var/client/admin as anything in get_staff_clients())
		if(admin == linked_admin || !needed_ticket.has_staff_access(admin))
			continue

		to_chat(admin, span_notice("[span_bold(log_prefix)] [log_message]"), MESSAGE_TYPE_ADMINPM)

	log_admin_private("[log_prefix] [log_message]")
	SEND_SIGNAL(needed_ticket, COMSIG_ADMIN_HELP_REPLIED)
	needed_ticket.log_to_blackbox(TICKET_AHELP_ACTION_REPLY, message, needed_ticket.linked_admin?.ckey, player.ckey)

/// Adds a staff reply that came from outside the game (Plexora). `message` is already sanitized.
/datum/ticket_manager/proc/add_external_ticket_message(display_name, sender_ckey, datum/help_ticket/needed_ticket, message)
	if(!display_name || !message || !needed_ticket)
		CRASH("Invalid arguments passed to ticket_manager add_external_ticket_message()!")

	var/id = needed_ticket.id
	var/text_span_class = needed_ticket.get_text_span_class()
	message = emoji_parse(message)
	needed_ticket.admin_replied = TRUE
	needed_ticket.external_replies_left = TICKET_EXTERNAL_REPLIES
	needed_ticket.messages += list(list(
		"sender" = display_name,
		"message" = message,
		"time" = TICKET_TIMESTAMP(),
	))

	send_adminhelp_message(
		needed_ticket.get_initiator_client(),
		fieldset_block(\
			span_class(text_span_class, "Ответ на тикет #[id]"), \
			"[span_adminsay(display_name)]\n\n[span_class(text_span_class, message)]\n\n[span_class(text_span_class, "Чтобы ответить, [TICKET_OPEN_LINK(id, "откройте чат")].")]", \
			"boxed_message [needed_ticket.get_boxed_message_class()]" \
		)
	)

	var/log_prefix = "Ticket #[id]: [sender_ckey] (Discord) → [needed_ticket.initiator_key]:"
	for(var/client/staff as anything in get_staff_clients())
		if(needed_ticket.has_staff_access(staff))
			to_chat(staff, span_notice("[span_bold(log_prefix)] [message]"), MESSAGE_TYPE_ADMINPM)
	log_admin_private("[log_prefix] [message]")
	needed_ticket.log_to_blackbox(TICKET_AHELP_ACTION_REPLY, message, needed_ticket.initiator_ckey, sender_ckey)

	deltimer(needed_ticket.ticket_autoclose_timer_id)
	needed_ticket.ticket_autoclose_timer_id = addtimer(CALLBACK(src, TYPE_PROC_REF(/datum/ticket_manager, autoclose_ticket), needed_ticket), TICKET_AUTOCLOSE_TIMER, TIMER_STOPPABLE)
	SStgui.update_uis(src)

/// Checking existing user ticket, and send message to it IF staff has written something
/datum/ticket_manager/proc/open_ticket(client/staff, datum/help_ticket/target_ticket, message)
	if(!target_ticket?.has_user_access(staff))
		return FALSE

	if(message)
		add_ticket_message(staff, target_ticket, message)

	staff.ticket_to_open = target_ticket.id
	ui_interact(staff.mob)
	return TRUE

/// Logging any actions on ticket initiator mob/client, and sending it to ticket chat
/// Stripped all html tags, so we got only text
/proc/admin_ticket_log(thing, message, player_message, log_in_blackbox)
	var/mob/user = thing
	var/client/user_client = istype(user) ? user.client : user
	if(!istype(user_client))
		return

	var/datum/help_ticket/user_ticket = user_client.persistent_client.current_help_ticket
	if(isnull(user_ticket))
		return

	user_ticket.messages += list(list(
		"sender" = TICKET_LOG_SENDER_ADMIN_TICKET_LOG,
		"message" = strip_html_full(message),
		"time" = TICKET_TIMESTAMP(),
	))

	if(log_in_blackbox)
		user_ticket.log_to_blackbox(TICKET_AHELP_ACTION_ASSIGNED, strip_html_full(message), user_client.ckey, usr?.ckey)

	SStgui.update_uis(GLOB.ticket_manager)

/// Logging internal ticket actions. Requires only ticket datum and message
/proc/internal_admin_ticket_log(datum/help_ticket/ticket, message)
	if(!ticket || !message)
		return

	ticket.messages += list(list(
		"sender" = TICKET_LOG_SENDER_ADMIN_TICKET_LOG,
		"message" = strip_html_full(message),
		"time" = TICKET_TIMESTAMP(),
	))

	SStgui.update_uis(GLOB.ticket_manager)

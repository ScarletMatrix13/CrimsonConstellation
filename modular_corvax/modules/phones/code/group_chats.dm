/// Most numbers a group chat holds, its creator included
#define PHONE_GROUP_MAX_MEMBERS 10
/// Longest group chat name, in characters
#define PHONE_GROUP_MAX_NAME 32
/// Group chats one number may be in
#define PHONE_GROUP_MAX_PER_NUMBER 10
/// Messages a group chat keeps; the oldest one goes when a new one comes
#define PHONE_GROUP_MAX_MESSAGES 100
/// How often one person may start a group chat, write into one, and add a number to one
#define PHONE_GROUP_CREATE_COOLDOWN (10 SECONDS)
#define PHONE_GROUP_SEND_COOLDOWN (1 SECONDS)
#define PHONE_GROUP_ADD_COOLDOWN (2 SECONDS)

#define PHONE_GROUP_EVENT_CREATE "create"
#define PHONE_GROUP_EVENT_ADD "add"
#define PHONE_GROUP_EVENT_LEAVE "leave"

// A global rather than an SSphones var: the darkpack SSphones Recover() carries over only its own lists
/// Every group chat of the round
GLOBAL_LIST_EMPTY(phone_group_chats)
/// Number the next group chat gets
GLOBAL_VAR_INIT(phone_group_next_id, 1)

/datum/phone_message
	/// PHONE_GROUP_EVENT_* for a service line of a group chat, null for a message
	var/event
	/// Who the service line is about: the number that was added
	var/event_number

/// A chat of several numbers. It belongs to the numbers, not to phones: a SIM card moved to another phone takes its groups along
/datum/phone_group_chat
	var/id
	var/name
	/// Phone numbers in the chat
	var/list/members = list()
	/// Messages oldest first. `number` of each is its sender
	var/list/datum/phone_message/messages = list()

/datum/phone_group_chat/New(name)
	id = GLOB.phone_group_next_id++
	src.name = name
	GLOB.phone_group_chats += src

/datum/phone_group_chat/Destroy(force)
	GLOB.phone_group_chats -= src
	QDEL_LIST(messages)
	return ..()

/// Puts a message from `sender_number` into the chat, shows it to every member and notifies them
/datum/phone_group_chat/proc/post(sender_number, message_text, datum/phone_photo/photo)
	var/datum/phone_message/message = new(null, sender_number, message_text)
	if(photo)
		message.set_photo(photo)
	keep_message(message)
	for(var/number in members)
		var/obj/item/smartphone/member_phone = SSphones.get_phone_from_number(number)
		if(!member_phone)
			continue
		member_phone.push_phone_state()
		// Nothing from a blocked number reaches the phone: the message is not shown to it either
		if(number == sender_number || member_phone.has_blocked(sender_number))
			continue
		var/notice = "[member_phone.get_number_contact_name(sender_number)]: [message_text]"
		addtimer(CALLBACK(member_phone, TYPE_PROC_REF(/obj/item/smartphone, after_text_received), name, notice), rand(1 SECONDS, 2 SECONDS))

/// Records who joined or left. Each member reads it with the names their own phone knows
/datum/phone_group_chat/proc/add_event(event, actor_number, event_number, push = TRUE)
	var/datum/phone_message/message = new(null, actor_number, "")
	message.event = event
	message.event_number = event_number
	keep_message(message)
	if(push)
		push_to_members()

/// Adds a message to the history and drops the oldest one once there are too many
/datum/phone_group_chat/proc/keep_message(datum/phone_message/message)
	messages += message
	if(length(messages) <= PHONE_GROUP_MAX_MESSAGES)
		return
	qdel(messages[1])
	messages.Cut(1, 2)

/datum/phone_group_chat/proc/push_to_members()
	for(var/number in members)
		var/obj/item/smartphone/member_phone = SSphones.get_phone_from_number(number)
		member_phone?.push_phone_state()

/// The chat as `viewer` sees it, with `messages` only when it is open
/datum/phone_group_chat/proc/ui_entry(obj/item/smartphone/viewer, with_messages = FALSE)
	var/viewer_number = viewer.sim_card.phone_number
	var/list/member_entries = list()
	for(var/number in members)
		UNTYPED_LIST_ADD(member_entries, list(
			"number" = number,
			"name" = number == viewer_number ? "Вы" : viewer.get_number_contact_name(number),
		))
	// What a blocked number writes is not shown; who joined and left is
	var/datum/phone_message/last_message
	for(var/index in length(messages) to 1 step -1)
		var/datum/phone_message/candidate = messages[index]
		if(candidate.event || !viewer.has_blocked(candidate.number))
			last_message = candidate
			break
	. = list(
		"id" = id,
		"name" = name,
		"members" = member_entries,
		"last_message_text" = last_message ? event_text(last_message, viewer) : "",
		"last_timestamp" = last_message?.timestamp || 0,
	)
	if(!with_messages)
		return
	var/list/message_entries = list()
	for(var/datum/phone_message/message as anything in messages)
		if(!message.event && viewer.has_blocked(message.number))
			continue
		UNTYPED_LIST_ADD(message_entries, list(
			"sender_name" = message.number == viewer_number ? "Вы" : viewer.get_number_contact_name(message.number),
			"number" = message.number,
			"message_text" = event_text(message, viewer),
			"time" = message.time,
			"is_outgoing" = message.number == viewer_number,
			"photo" = message.photo?.url(),
			"system" = !isnull(message.event),
		))
	.["messages"] = message_entries

/// Text of a message, or of a service line in names `viewer` knows
/datum/phone_group_chat/proc/event_text(datum/phone_message/message, obj/item/smartphone/viewer)
	if(!message.event)
		return message.message_text
	var/viewer_number = viewer.sim_card.phone_number
	var/by_viewer = message.number == viewer_number
	var/actor = by_viewer ? "Вы" : viewer.get_number_contact_name(message.number)
	switch(message.event)
		if(PHONE_GROUP_EVENT_CREATE)
			return "[actor] [by_viewer ? "создали" : "создаёт"] чат «[name]»"
		if(PHONE_GROUP_EVENT_ADD)
			var/added = message.event_number == viewer_number ? "вас" : viewer.get_number_contact_name(message.event_number)
			return "[actor] [by_viewer ? "добавили" : "добавляет"] [added]"
		if(PHONE_GROUP_EVENT_LEAVE)
			return "[actor] [by_viewer ? "вышли" : "выходит"] из чата"

/// Whether somebody with a SIM card is still in the chat
/datum/phone_group_chat/proc/has_reachable_member()
	for(var/number in members)
		if(phone_number_exists(number))
			return TRUE
	return FALSE

/// Whether `number` may be put into one more group chat by `inviter_number`
/proc/phone_group_invitable(number, inviter_number)
	if(!phone_number_exists(number) || phone_group_count(number) >= PHONE_GROUP_MAX_PER_NUMBER)
		return FALSE
	var/obj/item/smartphone/invited_phone = SSphones.get_phone_from_number(number)
	return !invited_phone || invited_phone.takes_messages_from(inviter_number)

/proc/phone_find_group(id)
	if(istext(id))
		id = text2num(id)
	for(var/datum/phone_group_chat/group as anything in GLOB.phone_group_chats)
		if(group.id == id)
			return group

/obj/item/smartphone
	/// Id of the group chat on screen
	var/current_viewed_group

/// How many group chats a number is in
/proc/phone_group_count(number)
	. = 0
	for(var/datum/phone_group_chat/group as anything in GLOB.phone_group_chats)
		if(number in group.members)
			.++

/// Group chats this phone's number is in
/obj/item/smartphone/proc/phone_groups()
	. = list()
	if(!sim_card)
		return
	for(var/datum/phone_group_chat/group as anything in GLOB.phone_group_chats)
		if(sim_card.phone_number in group.members)
			. += group

/// The group chat the window asked about, if this phone's number is in it
/obj/item/smartphone/proc/find_my_group(id)
	var/datum/phone_group_chat/group = phone_find_group(id)
	if(group && sim_card && (sim_card.phone_number in group.members))
		return group

/obj/item/smartphone/ui_static_data(mob/user)
	. = ..()
	var/list/groups = list()
	for(var/datum/phone_group_chat/group as anything in phone_groups())
		UNTYPED_LIST_ADD(groups, group.ui_entry(src))
	.["group_chats"] = groups
	.["group_max_members"] = PHONE_GROUP_MAX_MEMBERS
	var/datum/phone_group_chat/open_group = find_my_group(current_viewed_group)
	.["current_group"] = open_group?.ui_entry(src, with_messages = TRUE)

/obj/item/smartphone/ui_act(action, params, datum/tgui/ui)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	switch(action)
		if("group_create")
			if(!sim_card)
				return TRUE
			var/own_number = sim_card.phone_number
			var/list/invited = list()
			var/list/wanted = params["numbers"]
			// More numbers than a chat holds is not a list a phone sends
			if(!islist(wanted) || length(wanted) >= PHONE_GROUP_MAX_MEMBERS)
				return TRUE
			for(var/raw_number in wanted)
				var/number = phone_clean_number(raw_number)
				if(!number || number == own_number || (number in invited) || !phone_group_invitable(number, own_number))
					continue
				invited += number
			if(!length(invited))
				balloon_alert(user, "некого добавить!")
				return TRUE
			if(phone_group_count(own_number) >= PHONE_GROUP_MAX_PER_NUMBER)
				balloon_alert(user, "слишком много чатов!")
				return TRUE
			if(!endpost_cooldown_ready(user, "group_create", PHONE_GROUP_CREATE_COOLDOWN))
				balloon_alert(user, "слишком часто!")
				return TRUE
			var/name = trim(copytext_char("[params["name"]]", 1, PHONE_GROUP_MAX_NAME + 1))
			if(!length(name))
				name = "Групповой чат"
			var/datum/phone_group_chat/group = new(name)
			group.members += own_number
			group.add_event(PHONE_GROUP_EVENT_CREATE, own_number, push = FALSE)
			for(var/number in invited)
				group.members += number
				group.add_event(PHONE_GROUP_EVENT_ADD, own_number, number, push = FALSE)
				var/obj/item/smartphone/invited_phone = SSphones.get_phone_from_number(number)
				invited_phone?.push_phone_state()
			current_viewed_group = group.id
			log_phone("[key_name(user)] created group chat #[group.id] \"[name]\" with [jointext(group.members, ", ")] [loc_name(user)]")
			push_phone_state()
			return TRUE

		if("view_group")
			var/datum/phone_group_chat/group = find_my_group(params["group"])
			current_viewed_group = group?.id
			push_phone_state()
			return TRUE

		if("group_send")
			var/datum/phone_group_chat/group = find_my_group(params["group"])
			var/message_text = trim(copytext_char("[params["message_text"]]", 1, MAX_MESSAGE_LEN + 1))
			if(!group || !length(message_text))
				return TRUE
			if(!endpost_cooldown_ready(user, "group_send", PHONE_GROUP_SEND_COOLDOWN))
				balloon_alert(user, "слишком часто!")
				return TRUE
			group.post(sim_card.phone_number, message_text)
			log_phone("[key_name(user)] texted group chat #[group.id] \"[group.name]\": [message_text] [loc_name(user)]", list("sender" = sim_card.phone_number, "group" = group.name, "message" = message_text))
			if(ringer)
				playsound(loc, 'modular_darkpack/modules/phones/sounds/text_send.ogg', 50, TRUE)
			return TRUE

		if("group_send_photo")
			var/datum/phone_group_chat/group = find_my_group(params["group"])
			var/datum/phone_photo/photo = find_gallery_photo(params["photo"])
			if(!group || !photo || !mms_ready(user))
				return TRUE
			group.post(sim_card.phone_number, "Фотография", photo)
			log_phone("[key_name(user)] sent a photo [photo.asset_name] to group chat #[group.id] \"[group.name]\" [loc_name(user)]")
			if(ringer)
				playsound(loc, 'modular_darkpack/modules/phones/sounds/text_send.ogg', 50, TRUE)
			return TRUE

		if("group_add_member")
			var/datum/phone_group_chat/group = find_my_group(params["group"])
			var/number = phone_clean_number(params["number"])
			if(!group || !number)
				return TRUE
			if(number in group.members)
				balloon_alert(user, "уже в чате!")
				return TRUE
			if(length(group.members) >= PHONE_GROUP_MAX_MEMBERS)
				balloon_alert(user, "чат заполнен!")
				return TRUE
			// One answer for a number that does not exist, has too many chats or has blocked the asker, and for asking too often: none of it is the asker's to know
			if(!phone_group_invitable(number, sim_card.phone_number) || !endpost_cooldown_ready(user, "group_add", PHONE_GROUP_ADD_COOLDOWN))
				balloon_alert(user, "не удалось добавить!")
				return TRUE
			group.members += number
			group.add_event(PHONE_GROUP_EVENT_ADD, sim_card.phone_number, number)
			log_phone("[key_name(user)] added [number] to group chat #[group.id] \"[group.name]\" [loc_name(user)]")
			var/obj/item/smartphone/added_phone = SSphones.get_phone_from_number(number)
			if(added_phone)
				addtimer(CALLBACK(added_phone, TYPE_PROC_REF(/obj/item/smartphone, after_text_received), group.name, "Вас добавили в чат"), rand(1 SECONDS, 2 SECONDS))
			return TRUE

		if("group_leave")
			var/datum/phone_group_chat/group = find_my_group(params["group"])
			if(!group)
				return TRUE
			var/number = sim_card.phone_number
			group.add_event(PHONE_GROUP_EVENT_LEAVE, number)
			group.members -= number
			current_viewed_group = null
			log_phone("[key_name(user)] left group chat #[group.id] \"[group.name]\" [loc_name(user)]")
			if(!group.has_reachable_member())
				qdel(group)
			push_phone_state()
			return TRUE

#undef PHONE_GROUP_MAX_MEMBERS
#undef PHONE_GROUP_MAX_NAME
#undef PHONE_GROUP_MAX_PER_NUMBER
#undef PHONE_GROUP_MAX_MESSAGES
#undef PHONE_GROUP_CREATE_COOLDOWN
#undef PHONE_GROUP_SEND_COOLDOWN
#undef PHONE_GROUP_ADD_COOLDOWN
#undef PHONE_GROUP_EVENT_CREATE
#undef PHONE_GROUP_EVENT_ADD
#undef PHONE_GROUP_EVENT_LEAVE

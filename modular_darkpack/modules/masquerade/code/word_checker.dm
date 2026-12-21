/mob/living/carbon/human/npc/Hear(atom/movable/speaker, datum/language/message_language, raw_message, radio_freq, radio_freq_name, radio_freq_color, list/spans, list/message_mods = list(), message_range = 0, source)
	. = ..()
	if(stat >= SOFT_CRIT)
		return FALSE

	var/dist = get_dist(speaker, src) - message_range
	if(dist > 0 && dist <= EAVESDROP_RANGE && !HAS_TRAIT(src, TRAIT_GOOD_HEARING))
		raw_message = stars(raw_message)
	if(message_range != INFINITY && dist > EAVESDROP_RANGE && !HAS_TRAIT(src, TRAIT_GOOD_HEARING))
		return FALSE

	if(!has_language(message_language))
		return FALSE

	var/treated_message = translate_language(speaker, message_language, raw_message, spans, message_mods)
	var/is_breach = SSmasquerade.is_breaching_phrase(treated_message)
	if(is_breach)
		SEND_SIGNAL(src, COMSIG_SEEN_MASQUERADE_VIOLATION, speaker)
	return TRUE

/obj/item/smartphone/proc/handle_hearing(datum/source, list/hearing_args)
	SIGNAL_HANDLER

	if(current_state == PHONE_IN_CALL)
		if(istype(hearing_args[HEARING_SPEAKER], /atom/movable/virtualspeaker))
			return
		var/message = compose_message(hearing_args[HEARING_SPEAKER], hearing_args[HEARING_LANGUAGE], hearing_args[HEARING_RAW_MESSAGE], hearing_args[HEARING_RADIO_FREQ], hearing_args[HEARING_RADIO_FREQ_NAME], hearing_args[HEARING_RADIO_FREQ_COLOR], hearing_args[HEARING_SPANS], hearing_args[HEARING_MESSAGE_MODE], FALSE)
		// CORVAX EDIT CHANGE START - MASQUERADE_BREACHES. ORIGINAL: SSmasquerade.log_phone_message(message, source) / var/is_breach = ... / if(is_breach) SEND_SIGNAL(src, COMSIG_SEEN_MASQUERADE_VIOLATION, hearing_args[HEARING_SPEAKER])
		var/is_breach = SSmasquerade.is_breaching_phrase(hearing_args[HEARING_RAW_MESSAGE])
		SSmasquerade.log_surveillance(message, is_breach ? hearing_args[HEARING_SPEAKER] : null, \
			notice = "Вы сболтнули лишнего. Свидетельство о нарушении хранится на аппарате прослушки.")
		// CORVAX EDIT CHANGE END

/obj/item/radio/vampire/talk_into_impl(atom/movable/talking_movable, message, channel, list/spans, datum/language/language, list/message_mods)
	. = ..()
	var/obj/item/smartphone/phone_loc = loc
	if(!istype(phone_loc))
		return
	if(!phone_loc.violation_observer)
		return
	// CORVAX EDIT CHANGE START - MASQUERADE_BREACHES. ORIGINAL: SSmasquerade.log_phone_message("[talking_movable.name]: [message]", phone_loc) / var/is_breach = MASQUERADE_FILTER_CHECK(LOWER_TEXT(message)) / if(is_breach) SEND_SIGNAL(phone_loc, COMSIG_SEEN_MASQUERADE_VIOLATION, talking_movable)
	var/is_breach = SSmasquerade.is_breaching_phrase(message)
	SSmasquerade.log_surveillance("[talking_movable.name]: [message]", is_breach ? talking_movable : null, \
		notice = "Вы сболтнули лишнего. Свидетельство о нарушении хранится на аппарате прослушки.")
	// CORVAX EDIT CHANGE END

// CORVAX EDIT REMOVE - MASQUERADE_BREACHES: the filter macro is gone, #undef MASQUERADE_FILTER_CHECK

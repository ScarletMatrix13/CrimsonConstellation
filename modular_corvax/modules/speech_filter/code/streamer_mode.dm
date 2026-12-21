#define SPEECH_FILTER_VIEW_STREAMER (1<<0)
#define SPEECH_FILTER_VIEW_MAT (1<<1)
#define SPEECH_FILTER_VIEW_MESSAGE "speechFilter/set"
#define SPEECH_FILTER_FILE "config/crimson/speech_filter.json"

/datum/preference/toggle/streamer_mode
	category = PREFERENCE_CATEGORY_GAME_PREFERENCES
	savefile_key = "streamer_mode"
	savefile_identifier = PREFERENCE_PLAYER
	default_value = FALSE

/datum/preference/toggle/streamer_mode/apply_to_client(client/client, value)
	if(istype(client))
		client.update_speech_filter_view()

/datum/preference/toggle/hide_mat
	category = PREFERENCE_CATEGORY_GAME_PREFERENCES
	savefile_key = "hide_mat"
	savefile_identifier = PREFERENCE_PLAYER
	default_value = FALSE

/datum/preference/toggle/hide_mat/apply_to_client(client/client, value)
	if(istype(client))
		client.update_speech_filter_view()

/client
	var/speech_filter_toggles = NONE
	/// Lists hidden from this player's own screen, null for everyone who has both toggles off
	var/list/speech_filter_view

/// The text as this player sees it
/proc/speech_filter_view_text(client/viewer, text)
	if(!viewer?.speech_filter_view)
		return text
	var/list/result = speech_filter_apply(text, viewer.speech_filter_view)
	return result["text"]

/// Whether this player's toggles hide anything in the text
/proc/speech_filter_hides(client/viewer, text)
	if(!viewer?.speech_filter_view)
		return FALSE
	var/list/result = speech_filter_apply(text, viewer.speech_filter_view)
	return result["text"] != text

/// A freshly loaded page has no lists, so they go out before the messages queued for it
/datum/tgui_window/proc/send_speech_filter_on_ready()
	if(!client || (!pooled && client.tgui_panel?.window != src))
		return
	client.update_speech_filter_view()
	if(client.speech_filter_view)
		send_message(SPEECH_FILTER_VIEW_MESSAGE, client.speech_filter_view, force = TRUE)

/client/proc/update_speech_filter_view()
	if(!prefs)
		return
	var/toggles = NONE
	if(prefs.read_preference(/datum/preference/toggle/streamer_mode))
		toggles |= SPEECH_FILTER_VIEW_STREAMER
	if(prefs.read_preference(/datum/preference/toggle/hide_mat))
		toggles |= SPEECH_FILTER_VIEW_MAT
	if(toggles == speech_filter_toggles)
		return
	speech_filter_toggles = toggles
	speech_filter_view = speech_filter_build_view(toggles)
	var/datum/tgui_window/panel_window = tgui_panel?.window
	for(var/window_id in tgui_windows)
		var/datum/tgui_window/window = tgui_windows[window_id]
		if((window.pooled || window == panel_window) && window.status != TGUI_WINDOW_CLOSED)
			window.send_message(SPEECH_FILTER_VIEW_MESSAGE, speech_filter_view)

/proc/speech_filter_build_view(toggles)
	var/list/lists = speech_filter_lists()
	if(!lists)
		return null
	var/list/view = list()
	if(toggles & SPEECH_FILTER_VIEW_STREAMER)
		if(lists["streamer"])
			view["streamer"] = lists["streamer"]
		if(length(lists["symbols"]))
			view["symbols"] = lists["symbols"]
	if((toggles & SPEECH_FILTER_VIEW_MAT) && lists["mat"])
		view["mat"] = lists["mat"]
	return length(view) ? view : null

/proc/speech_filter_lists()
	var/static/list/lists
	var/static/loaded = FALSE
	if(loaded)
		return lists
	loaded = TRUE
	if(!fexists(SPEECH_FILTER_FILE))
		return
	lists = speech_filter_parse(file2text(SPEECH_FILTER_FILE))
	if(!lists)
		log_config("JSON parsing failure for [SPEECH_FILTER_FILE]")
	return lists

#undef SPEECH_FILTER_VIEW_STREAMER
#undef SPEECH_FILTER_VIEW_MAT
#undef SPEECH_FILTER_VIEW_MESSAGE
#undef SPEECH_FILTER_FILE

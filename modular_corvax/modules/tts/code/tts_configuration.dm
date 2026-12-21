/datum/config_entry/flag/tts_enabled
	default = FALSE
	protection = CONFIG_ENTRY_LOCKED | CONFIG_ENTRY_HIDDEN

/datum/config_entry/flag/tts_npc_enabled
	default = FALSE
	protection = CONFIG_ENTRY_LOCKED

/datum/config_entry/string/tts_token_silero
	default = ""
	protection = CONFIG_ENTRY_LOCKED | CONFIG_ENTRY_HIDDEN

/datum/config_entry/flag/tts_cache_enabled
	default = FALSE
	protection = CONFIG_ENTRY_LOCKED | CONFIG_ENTRY_HIDDEN

/datum/config_entry/string/ffmpeg_cpuaffinity
	default = ""
	protection = CONFIG_ENTRY_LOCKED | CONFIG_ENTRY_HIDDEN

/datum/config_entry/string/tts_api_url_silero
	default = ""
	protection = CONFIG_ENTRY_LOCKED | CONFIG_ENTRY_HIDDEN

/datum/config_entry/number/tts_ffmpeg_workers
	default = 2
	min_val = 1
	max_val = 8
	protection = CONFIG_ENTRY_LOCKED

/// Observe speech after the ordinary say() checks, not just the request to speak.
/datum/unit_test/npc_dialogue
	var/list/spoken = list()

/datum/unit_test/npc_dialogue/proc/record_line(datum/source, list/speech_args)
	SIGNAL_HANDLER
	spoken += speech_args[SPEECH_MESSAGE]

/datum/unit_test/npc_dialogue/Run()
	var/mob/living/carbon/human/npc/speaker = allocate(/mob/living/carbon/human/npc)
	RegisterSignal(speaker, COMSIG_MOB_SAY, PROC_REF(record_line))

	speaker.realistic_say("Стой!")
	TEST_ASSERT(speaker.active_typing_indicator && speaker.is_talking, "Missing immediate typing indicator")
	TEST_ASSERT_EQUAL(timeleft(speaker.talk_finish_timer), CEILING(0.5 SECONDS, world.tick_lag), "Wrong minimum typing delay")
	TEST_ASSERT_EQUAL(length(spoken), 0, "Ordinary line skipped typing")
	speaker.cancel_talking()

	// Twenty characters in Russian occupy more than twenty bytes.
	var/line = "Отпустите меня, сэр!"
	speaker.realistic_say(line)
	TEST_ASSERT_EQUAL(timeleft(speaker.talk_finish_timer), CEILING(1 SECONDS, world.tick_lag), "Typing time must count characters")
	// Deliver the callback directly so this test never sleeps or depends on server load.
	deltimer(speaker.talk_finish_timer)
	speaker.finish_talking(line)
	TEST_ASSERT_EQUAL(length(spoken), 1, "An ordinary line was lost or repeated")
	TEST_ASSERT_EQUAL(spoken[1], line, "The wrong line was delivered")
	TEST_ASSERT(!speaker.active_typing_indicator && !speaker.is_talking, "Speech did not release the speaker")

	speaker.realistic_say("Очень длинная реплика, которую придётся прервать прямо сейчас.")
	var/pending = speaker.talk_finish_timer
	TEST_ASSERT_EQUAL(timeleft(pending), CEILING(2 SECONDS, world.tick_lag), "Typing time exceeded the cap")
	speaker.say_urgent("ВОР!")
	TEST_ASSERT(!timeleft(pending) && !speaker.is_talking && !speaker.active_typing_indicator, "Alarm left a line pending")
	TEST_ASSERT(!HAS_TRAIT(speaker, TRAIT_THINKING_IN_CHARACTER), "Interrupted speaker still typing")
	TEST_ASSERT_EQUAL(length(spoken), 2, "Alarm was delayed")
	TEST_ASSERT_EQUAL(spoken[2], "ВОР!", "Alarm did not replace the ordinary line")
	speaker.say_urgent("ВОР!")
	speaker.say_urgent("Отпусти меня!")
	speaker.say_urgent("ВОР!")
	TEST_ASSERT_EQUAL(length(spoken), 3, "Duplicate alarms and unrelated warnings must have independent cooldowns")
	TEST_ASSERT_EQUAL(spoken[3], "Отпусти меня!", "Grab warning was suppressed")
	speaker.urgent_speech_deadlines["ВОР!"] = world.time
	speaker.say_urgent("ВОР!")
	TEST_ASSERT_EQUAL(length(spoken), 4, "An expired alarm cooldown still blocked speech")

	ADD_TRAIT(speaker, TRAIT_MUTE, TRAIT_SOURCE_UNIT_TESTS)
	speaker.say_urgent("Помогите!")
	TEST_ASSERT_EQUAL(length(spoken), 4, "Muted NPC bypassed speech checks")
	REMOVE_TRAIT(speaker, TRAIT_MUTE, TRAIT_SOURCE_UNIT_TESTS)
	speaker.realistic_say(line)
	pending = speaker.talk_finish_timer
	TEST_ASSERT(pending, "No line pending at takeover")
	speaker.on_player_takeover()
	TEST_ASSERT(!timeleft(pending) && !speaker.is_talking && !speaker.active_typing_indicator, "Takeover left a line pending")
	speaker.realistic_say(line)
	pending = speaker.talk_finish_timer
	TEST_ASSERT(pending, "No line pending at death")
	speaker.set_stat(DEAD)
	TEST_ASSERT(!timeleft(pending) && !speaker.is_talking && !speaker.active_typing_indicator, "Death left a line pending")

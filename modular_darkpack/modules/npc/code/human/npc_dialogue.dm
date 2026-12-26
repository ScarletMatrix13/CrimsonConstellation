/mob/living/carbon/human/npc
	var/is_talking = FALSE
	var/talk_finish_timer
	/// Allocated only for NPCs that shout. Keys are fixed warning phrases.
	var/list/urgent_speech_deadlines
	COOLDOWN_DECLARE(annoyed_cooldown)

/mob/living/carbon/human/npc/proc/can_npc_speak()
	return !QDELETED(src) && !mind && !client && !IS_UNCONSCIOUS_OR_CRIT(src) && can_speak()

/// Show typing immediately. One cancellable timer covers the entire line.
/mob/living/carbon/human/npc/proc/realistic_say(message)
	if(!message || is_talking || !can_npc_speak())
		return
	if(!danger_source)
		stop_npc_movement()

	var/typing_delay = clamp(length_char(message) * (0.05 SECONDS), 0.5 SECONDS, 2 SECONDS)
	is_talking = TRUE
	talk_finish_timer = addtimer(CALLBACK(src, PROC_REF(finish_talking), message), typing_delay, TIMER_STOPPABLE)
	ADD_TRAIT(src, TRAIT_THINKING_IN_CHARACTER, CURRENTLY_TYPING_TRAIT)
	create_typing_indicator()

/// A theft alarm must not silence an unrelated warning during a grab.
/mob/living/carbon/human/npc/proc/say_urgent(message)
	if(!message)
		return
	cancel_talking()
	if(LAZYACCESS(urgent_speech_deadlines, message) > world.time || !can_npc_speak())
		return
	LAZYSET(urgent_speech_deadlines, message, world.time + 3 SECONDS)
	say(message)

/mob/living/carbon/human/npc/proc/finish_talking(message)
	if(!is_talking)
		return
	clear_speech_indicators()
	if(can_npc_speak())
		say(message)

/mob/living/carbon/human/npc/proc/cancel_talking()
	if(!is_talking)
		return
	deltimer(talk_finish_timer)
	clear_speech_indicators()

/mob/living/carbon/human/npc/proc/clear_speech_indicators()
	is_talking = FALSE
	talk_finish_timer = null
	REMOVE_TRAIT(src, TRAIT_THINKING_IN_CHARACTER, CURRENTLY_TYPING_TRAIT)
	remove_typing_indicator()

/mob/living/carbon/human/npc/proc/handle_bumped(mob/living/carbon/human/npc/source, mob/living/bumping)
	SIGNAL_HANDLER

	if(bumping.can_mobswap_with(source) && prob(25))
		return

	source.Annoy(bumping)

/mob/living/carbon/human/npc/proc/handle_helped(mob/living/carbon/human/npc/source, mob/living/helper)
	SIGNAL_HANDLER

	source.Annoy(helper)

/mob/living/carbon/human/npc/proc/Annoy(atom/source)
	if(danger_source || !can_npc_move())
		return

	if(!COOLDOWN_FINISHED(src, annoyed_cooldown))
		return
	COOLDOWN_START(src, annoyed_cooldown, 5 SECONDS)

	if(source)
		addtimer(CALLBACK(src, PROC_REF(face_annoyance), source), rand(0.3 SECONDS, 0.7 SECONDS))

	var/phrase = "Ого."
	if(prob(50))
		phrase = pick(socialrole?.neutral_phrases)
	else if(gender == MALE)
		phrase = pick(socialrole?.male_phrases)
	else
		phrase = pick(socialrole?.female_phrases)
	realistic_say(phrase)

/mob/living/carbon/human/npc/proc/face_annoyance(atom/source)
	if(!danger_source && !QDELETED(source) && !client && !mind && stat < HARD_CRIT)
		face_atom(source)

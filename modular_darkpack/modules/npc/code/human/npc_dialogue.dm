/mob/living/carbon/human/npc
	var/is_talking = FALSE
	var/talk_start_timer
	var/talk_finish_timer
	COOLDOWN_DECLARE(annoyed_cooldown)

/// A threat may interrupt the delay before typing or the delay before speech.
/mob/living/carbon/human/npc/proc/realistic_say(message)
	if(!message || stat >= HARD_CRIT || is_talking)
		return
	if(!danger_source)
		stop_npc_movement()
	is_talking = TRUE

	talk_start_timer = addtimer(CALLBACK(src, PROC_REF(start_talking), message), 1 SECONDS, TIMER_STOPPABLE)

/mob/living/carbon/human/npc/proc/start_talking(message)
	talk_start_timer = null
	if(!is_talking)
		return
	ADD_TRAIT(src, TRAIT_THINKING_IN_CHARACTER, CURRENTLY_TYPING_TRAIT)
	create_typing_indicator()
	var/typing_delay = round(length_char(message) * 0.5)
	talk_finish_timer = addtimer(CALLBACK(src, PROC_REF(finish_talking), message), max(3 SECONDS, typing_delay), TIMER_STOPPABLE)

/mob/living/carbon/human/npc/proc/finish_talking(message)
	clear_speech_indicators()
	say(message)
	is_talking = FALSE

/mob/living/carbon/human/npc/proc/cancel_talking()
	if(!is_talking)
		return
	is_talking = FALSE
	deltimer(talk_start_timer)
	deltimer(talk_finish_timer)
	clear_speech_indicators()

/mob/living/carbon/human/npc/proc/clear_speech_indicators()
	talk_start_timer = null
	talk_finish_timer = null
	remove_typing_indicator()
	REMOVE_TRAIT(src, TRAIT_THINKING_IN_CHARACTER, CURRENTLY_TYPING_TRAIT)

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

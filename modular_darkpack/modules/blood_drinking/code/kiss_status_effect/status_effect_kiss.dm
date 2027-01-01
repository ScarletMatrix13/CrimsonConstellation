/datum/status_effect/kissed
	id = "kissed"
	duration = 30 SECONDS
	status_type = STATUS_EFFECT_REFRESH
	alert_type = /atom/movable/screen/alert/status_effect/kissed

/datum/status_effect/kissed/on_apply()
	. = ..()
	to_chat(owner, span_userlove("Острые клыки пронзают кожу, но боль быстро гаснет, уступая место тёплому онемению...")) //feel free to change these
	owner.add_client_colour(/datum/client_colour/brightened, "kissed")
	owner.add_mood_event("kissed", /datum/mood_event/kissed) // CRIMSON EDIT ADD - bitten by vamp mood
	if(ishuman(owner))
		var/mob/living/carbon/human/H = owner
		H.adjust_eye_blur(15)
		H.adjust_dizzy(10)

/datum/status_effect/kissed/on_remove()
	// CORVAX EDIT ADD START - INQUISITION_QUIRKS
	if(cut_short)
		owner.remove_client_colour("kissed")
		owner.clear_mood_event("kissed")
		return ..()
	// CORVAX EDIT ADD END
	to_chat(owner, span_userlove("Вы приходите в себя и почти ничего не можете вспомнить о последних минутах. В памяти осталось только приятное тепло.")) //feel free to change these
	owner.remove_client_colour("kissed")
	owner.SetSleeping(50)
	if(ishuman(owner))
		var/mob/living/carbon/human/H = owner
		H.adjust_confusion(10)
	return ..()

/atom/movable/screen/alert/status_effect/kissed
	name = "Поцелуй"
	desc = "Тело затапливает наслаждение!"
	icon_state = "in_love" //would be good to give this it's own icon eventually

/datum/client_colour/brightened
	priority = CLIENT_COLOR_IMPORTANT_PRIORITY
	color = list(1.15,0,0,0,1.15,0,0,0,1.15,0,0,0)

// CRIMSON EDIT ADD START - bitten by vamp mood
/datum/mood_event/kissed
	description = "Я ничего не помню, но по какой-то причине испытываю эйфорию."
	mood_change = 50
	timeout = 5 MINUTES
// CRIMSON EDIT ADD END - bitten by vamp mood

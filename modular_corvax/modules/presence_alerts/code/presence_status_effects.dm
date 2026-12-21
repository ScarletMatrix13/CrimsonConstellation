/// A Presence power acting on its victim: the effect, its halo and the alert with the caster's name share one timer
/datum/status_effect/presence
	id = STATUS_EFFECT_ID_ABSTRACT
	status_type = STATUS_EFFECT_REPLACE
	alert_type = /atom/movable/screen/alert/status_effect/presence
	show_duration = TRUE
	var/datum/weakref/caster_ref
	/// %CASTER% is the caster as the victim sees them, %(...)% follows the caster's gender
	var/alert_text = ""
	var/pacifies = FALSE

/datum/status_effect/presence/on_creation(mob/living/new_owner, mob/living/caster, effect_duration)
	caster_ref = WEAKREF(caster)
	if(effect_duration)
		duration = effect_duration
	. = ..()
	if(linked_alert)
		linked_alert.desc = get_alert_text()

/datum/status_effect/presence/on_apply()
	show_presence_halo(owner)
	if(pacifies)
		ADD_TRAIT(owner, TRAIT_PACIFISM, id)
	return TRUE

/datum/status_effect/presence/on_remove()
	if(pacifies)
		REMOVE_TRAIT(owner, TRAIT_PACIFISM, id)
	var/mob/living/carbon/victim = owner
	if(istype(victim) && !presence_holds(victim))
		victim.remove_overlay(POWERS_LAYER)

/// Passing the caster to remove_status_effect leaves alone the same effect cast by someone else
/datum/status_effect/presence/before_remove(mob/living/remover)
	return isnull(remover) || remover == caster_ref?.resolve()

/datum/status_effect/presence/proc/get_alert_text()
	var/mob/living/caster = caster_ref?.resolve()
	if(!caster)
		return "Наваждение ещё держит вас."
	var/caster_name = capitalize(caster.get_visible_name(add_id_name = FALSE, examiner = owner))
	return genderize_decode(caster, replacetext(alert_text, "%CASTER%", caster_name) + "<br>Нажмите, чтобы найти %(его,её,его,их)% взглядом.")

/datum/status_effect/presence/proc/point_at_caster()
	var/mob/living/caster = caster_ref?.resolve()
	if(!caster || !owner.client)
		return
	if(!(caster in view(owner)))
		to_chat(owner, span_warning("[capitalize(caster.get_visible_name(add_id_name = FALSE, examiner = owner))] сейчас не на виду."))
		return
	var/image/arrow = image('icons/hud/screen_gen.dmi', caster, "arrow")
	SET_PLANE_EXPLICIT(arrow, POINT_PLANE, caster)
	arrow.pixel_z = 16
	flick_overlay_global(arrow, list(owner.client), 2 SECONDS)

/datum/status_effect/presence/entrancement
	id = "presence_entrancement"
	alert_type = /atom/movable/screen/alert/status_effect/presence/entrancement
	alert_text = "Вас очаровал%(,а,о,и)% %CASTER%. Вы с радостью служите %(ему,ей,ему,им)% и стараетесь угодить."

/datum/status_effect/presence/entrancement/on_remove()
	. = ..()
	var/mob/living/caster = caster_ref?.resolve()
	var/message = caster ? "Желание во всём угождать [caster.declent_ru(DATIVE)] проходит." : "Желание во всём угождать проходит."
	to_chat(owner, span_hypnophrase(message))

/datum/status_effect/presence/majesty
	id = "presence_majesty"
	alert_type = /atom/movable/screen/alert/status_effect/presence/majesty
	alert_text = "%CASTER% подавляет вас своим величием. Перечить %(ему,ей,ему,им)% трудно, поднять руку немыслимо. Боль развеет наваждение."
	pacifies = TRUE

/datum/status_effect/presence/dread
	id = "presence_dread"
	alert_type = /atom/movable/screen/alert/status_effect/presence/dread
	alert_text = "%CASTER% внушает вам неодолимый ужас. Поднять руку вы не в силах."
	pacifies = TRUE

/datum/status_effect/presence/dread/on_remove()
	. = ..()
	var/mob/living/caster = caster_ref?.resolve()
	var/message = caster ? "Ужас перед [caster.declent_ru(INSTRUMENTAL)] отступает." : "Ужас отступает."
	to_chat(owner, span_notice(message))

/atom/movable/screen/alert/status_effect/presence
	icon_state = "hypnosis"
	clickable_glow = TRUE

/atom/movable/screen/alert/status_effect/presence/MouseEntered(location, control, params)
	var/datum/status_effect/presence/effect = attached_effect
	if(istype(effect))
		desc = effect.get_alert_text()
	return ..()

/atom/movable/screen/alert/status_effect/presence/Click(location, control, params)
	. = ..()
	if(!.)
		return
	var/datum/status_effect/presence/effect = attached_effect
	if(istype(effect))
		effect.point_at_caster()

/atom/movable/screen/alert/status_effect/presence/entrancement
	name = "Очарование"

/atom/movable/screen/alert/status_effect/presence/majesty
	name = "Преклонение"

/atom/movable/screen/alert/status_effect/presence/dread
	name = "Устрашающий взор"

/proc/show_presence_halo(mob/living/carbon/target)
	if(!istype(target))
		return
	target.remove_overlay(POWERS_LAYER)
	var/mutable_appearance/presence_overlay = mutable_appearance('modular_darkpack/modules/powers/icons/presence.dmi', "presence", -POWERS_LAYER)
	presence_overlay.pixel_z = 1
	target.overlays_standing[POWERS_LAYER] = presence_overlay
	target.apply_overlay(POWERS_LAYER)

/proc/presence_holds(mob/living/target)
	return (locate(/datum/status_effect/presence) in target.status_effects) || target.has_status_effect(/datum/status_effect/awe)

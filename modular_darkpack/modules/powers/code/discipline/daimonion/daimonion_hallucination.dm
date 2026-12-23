/datum/status_effect/psychomania
	id = "daimonion_psychomania"
	duration = 40 SECONDS
	tick_interval = 10 SECONDS
	status_type = STATUS_EFFECT_REPLACE
	alert_type = null
	var/tormented
	var/panicked

/datum/status_effect/psychomania/on_apply(mob/living/caster)
	var/outcome = rand(1, 100)
	tormented = outcome <= 55
	panicked = outcome > 45
	if(tormented)
		to_chat(owner, span_cult("Стоит закрыть глаза, и всё начинается заново. Кошмар не отпускает вас."))
		owner.adjust_confusion(10 SECONDS)
	if(panicked)
		owner.enter_frenzy_mode(caster, fleeing = TRUE, source = "Психоматия")
	return TRUE

/datum/status_effect/psychomania/tick(seconds_between_ticks)
	if(owner.stat == DEAD)
		qdel(src)
		return
	if(tormented)
		owner.apply_status_effect(/datum/status_effect/daimonion_dread)
		owner.adjust_confusion(6 SECONDS)
		owner.playsound_local(owner, 'modular_darkpack/modules/powers/sounds/daimonion_laughs/eldritchlaugh.ogg', 45, TRUE)
	if(panicked)
		to_chat(owner, span_cult("ОНО СНОВА ЗДЕСЬ!"))
		owner.Knockdown(8 SECONDS)
		owner.Immobilize(8 SECONDS)

/obj/effect/client_image_holder/baali_demon
	name = "infernal demon"
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	image_icon = 'modular_darkpack/modules/deprecated/icons/32x48.dmi'
	image_state = "baali"
	var/mob/living/target
	var/contact_message = "Чьи-то руки сжимают вашу голову. Ад коснулся вас!"
	var/contact_sound = 'modular_darkpack/modules/powers/sounds/daimonion_laughs/demonlaugh1.ogg'
	var/contact_deadline
	COOLDOWN_DECLARE(move_cooldown)

/obj/effect/client_image_holder/baali_demon/Initialize(mapload, list/mobs_which_see_us)
	target = mobs_which_see_us[1]
	. = ..(mapload, list(target))
	moveToNullspace()
	RegisterSignal(target, COMSIG_MOB_LOGOUT, PROC_REF(hide_image_from))
	var/turf/start = locate(/turf/closed) in range(7, target)
	if(!start)
		start = get_ranged_target_turf(target, pick(GLOB.cardinals), 4)
	shown_image.loc = start
	target.playsound_local(start, 'sound/effects/meteorimpact.ogg', 75, TRUE)
	contact_deadline = world.time + 6 SECONDS
	START_PROCESSING(SSfastprocess, src)

/obj/effect/client_image_holder/baali_demon/add_seer(mob/new_seer)
	if(new_seer == target && !(new_seer in who_sees_us))
		return ..()

/obj/effect/client_image_holder/baali_demon/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	target = null
	return ..()

/obj/effect/client_image_holder/baali_demon/process(seconds_per_tick)
	if(QDELETED(target) || target.stat == DEAD || !get_turf(target))
		qdel(src)
		return
	if(!COOLDOWN_FINISHED(src, move_cooldown))
		return
	COOLDOWN_START(src, move_cooldown, 0.4 SECONDS)
	var/turf/destination = get_turf(target)
	var/turf/position = shown_image.loc
	if(!position || position.z != destination.z || world.time >= contact_deadline)
		shown_image.loc = destination
	else if(get_dist(position, destination) > 1)
		shown_image.dir = get_dir(position, destination)
		shown_image.loc = get_step(position, shown_image.dir)
		target.playsound_local(shown_image.loc, 'sound/effects/meteorimpact.ogg', 65, TRUE)
	if(get_dist(shown_image.loc, destination) <= 1)
		SEND_SIGNAL(src, COMSIG_BAALI_DEMON_REACHED_TARGET, target)
		on_contact(target)
		qdel(src)

/obj/effect/client_image_holder/baali_demon/proc/on_contact(mob/living/victim)
	to_chat(victim, span_cult(contact_message))
	victim.Knockdown(8 SECONDS)
	victim.Immobilize(8 SECONDS)
	victim.apply_status_effect(/datum/status_effect/daimonion_dread)
	victim.playsound_local(shown_image.loc, contact_sound, 50, FALSE)

/obj/effect/client_image_holder/baali_demon/spectre
	name = "specter"
	image_icon = 'modular_darkpack/modules/deprecated/icons/mob.dmi'
	image_state = "shade"
	contact_message = "Призрак касается вас ледяной рукой. Он что-то у вас отнял."
	contact_sound = 'modular_darkpack/modules/powers/sounds/daimonion_laughs/eldritchlaugh.ogg'

/obj/effect/client_image_holder/baali_demon/wyrm
	name = "wyrmic avatar"
	image_icon = 'modular_darkpack/modules/deprecated/icons/48x64.dmi'
	image_state = "bigskeleton"
	contact_message = "ВИРМ ЗАМЕТИЛ МЕНЯ!"
	contact_sound = 'modular_darkpack/modules/powers/sounds/daimonion_laughs/malklaugh.ogg'

/obj/effect/client_image_holder/baali_demon/tremere
	name = "RECLAIMER"
	image_icon = 'modular_darkpack/modules/deprecated/icons/48x64.dmi'
	image_state = "4armstzi"
	contact_message = "Он забирает вашу витэ!"
	contact_sound = 'modular_darkpack/modules/powers/sounds/daimonion_laughs/malklaugh.ogg'

/obj/effect/client_image_holder/baali_demon/banu
	name = "LOREMASTER"
	image_icon = 'modular_darkpack/modules/antediluvian_sarcophagus/icons/the_antediluvian.dmi'
	image_state = "eva"
	contact_message = "Он вырывает ваше сердце!"
	contact_sound = 'modular_darkpack/modules/powers/sounds/daimonion_laughs/malklaugh.ogg'

// Base radio type we use for our custom behaviors.
/obj/item/radio/headset/darkpack
	name = "\improper P25 radio"
	desc = "Портативная рация с гарнитурой, работающая в цифровом стандарте P25."
	icon = 'modular_darkpack/modules/radios/icons/radio.dmi'
	icon_state = "p25"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/radios/icons/onfloor.dmi')
	freqlock = RADIO_FREQENCY_LOCKED

// Military Radio
/obj/item/radio/headset/darkpack/military
	name = "military radio"
	radio_network = NETWORK_MILITARY

/obj/item/radio/headset/darkpack/military/Initialize(mapload)
	. = ..()
	set_frequency(FREQ_MILITARY)
	radio_id = rand(1, 999) // Since we wont have a tranceiver for these, we're just auto-assigning a random ID. This isn't foolproof.

/obj/item/radio/headset/darkpack/pmc
	name = "military radio"
	radio_network = NETWORK_ENDRON

/obj/item/radio/headset/darkpack/pmc/Initialize(mapload)
	. = ..()
	set_frequency(FREQ_ENDRON)
	AddElement(/datum/element/earhealing)
	AddComponent(/datum/component/wearertargeting/earprotection) //Allows for explosive fuckups to not fuck up communication
	radio_id = rand(1, 999) // Since we wont have a tranceiver for these, we're just auto-assigning a random ID. This isn't foolproof.

// Police Radio get a special button to call for backup.
/obj/item/radio/headset/darkpack/police
	name = "police radio"
	icon_state = "pp25"
	COOLDOWN_DECLARE(emergency_cooldown)
	custom_price = 50
	maptext_width = 40
	maptext_x = -4

/obj/item/radio/headset/darkpack/police/Destroy(force)
	. = ..()
	if(ismob(loc))
		UnregisterSignal(loc, COMSIG_MOVABLE_MOVED)
	maptext = null

/obj/item/radio/headset/darkpack/police/examine(mob/user)
	. = ..()
	var/turf/current_turf = get_turf(src)
	. += span_info("Координаты GPS: " + english_list(list(current_turf.x, current_turf.y, current_turf.z), and_text = ", "))
	. += span_notice("Сбоку есть красная кнопка вызова подкрепления. Она нажимается через [EXAMINE_HINT("Ctrl-Shift-клик")].")

/obj/item/radio/headset/darkpack/police/add_context(atom/source, list/context, obj/item/held_item, mob/user)
	. = NONE
	if(isnull(held_item))
		context[SCREENTIP_CONTEXT_CTRL_SHIFT_LMB] = "Вызвать подкрепление"
		return CONTEXTUAL_SCREENTIP_SET

/obj/item/radio/headset/darkpack/police/MouseEntered(location, control, params)
	. = ..()
	if(((get(src, /mob) == usr) || loc?.atom_storage || (item_flags & IN_INVENTORY)) && !QDELETED(src)) //nullspace exists.
		update_maptext()
		RegisterSignal(usr, COMSIG_MOVABLE_MOVED, PROC_REF(update_maptext))

/obj/item/radio/headset/darkpack/police/MouseExited()
	. = ..()
	UnregisterSignal(usr, COMSIG_MOVABLE_MOVED)
	maptext = null

/obj/item/radio/headset/darkpack/police/proc/update_maptext(atom/old_loc, dir, forced)
	SIGNAL_HANDLER

	var/turf/current_turf = get_turf(src)
	maptext = MAPTEXT("<div align='center' valign='bottom'>[current_turf.x], [current_turf.y], [current_turf.z]</div>")

/obj/item/radio/headset/darkpack/police/click_ctrl_shift(mob/user)
	var/confirmation_popup = tgui_alert(user, "Точно отправить экстренный вызов подкрепления?", "Вызов подкрепления", list("Отмена", "Подтвердить"))
	if(confirmation_popup != "Подтвердить")
		return
	if(!COOLDOWN_FINISHED(src, emergency_cooldown))
		balloon_alert(user, "кнопка ещё не готова!")
		return
	if(radio_network != NETWORK_POLICE)
		balloon_alert(user, "нет связи с сетью!")
		return
	user.balloon_alert_to_viewers("бип!", "вызов отправлен!")
	SEND_SIGNAL(SSdcs, COMSIG_GLOB_REPORT_CRIME, CRIME_EMERGENCY, get_turf(src))
	user.log_message("triggered the police emergency alarm on [src]", LOG_GAME) // CORVAX EDIT ADD
	COOLDOWN_START(src, emergency_cooldown, 30 SECONDS)

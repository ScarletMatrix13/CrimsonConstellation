/datum/status_effect/blood_bond
	id = "circulation"
	duration = INFINITY
	status_type = STATUS_EFFECT_UNIQUE
	alert_type = /atom/movable/screen/alert/status_effect/blood_bond
	/// The Regnant of a Blood Bond, null unless Blood Bond made in round
	var/regnant_name	// CORVAX EDIT ORIGINAL: var/mob/living/regnant_name

/datum/status_effect/blood_bond/on_creation(mob/living/new_owner, regnant)
	. = ..()
	if(.)
		var/display_name
		if(istype(regnant, /mob/living))
			var/mob/living/M = regnant
			display_name = M.real_name
			regnant_name = M
			regnant_mob = M
		else
			display_name = "[regnant]"
			regnant_name = "[regnant]"
			regnant_mob = null
		linked_alert.desc = "Вы связаны узами крови. Ваш сюзерен — [display_name]!"
		add_bond_overlays()

/atom/movable/screen/alert/status_effect/blood_bond
	name = "Узы крови"
	desc = "Вы связаны узами крови!"
	icon_state = "blood_bond"
	icon = 'modular_darkpack/modules/vitae/icons/blood_bond.dmi'

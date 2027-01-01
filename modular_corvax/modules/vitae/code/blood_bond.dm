/datum/status_effect/blood_bond
	var/mob/living/regnant_mob
	var/datum/atom_hud/alternate_appearance/basic/blood_bond/regnant_overlay
	var/datum/atom_hud/alternate_appearance/basic/blood_bond/tral_overlay

/datum/status_effect/blood_bond/proc/add_bond_overlays()
	if(QDELETED(owner) || !owner)
		return
	if(!regnant_mob || QDELETED(regnant_mob))
		return

	var/image/regnant_icon = image('modular_corvax/modules/vitae/icons/blood_bond.dmi', regnant_mob, "regnant")
	SET_PLANE_EXPLICIT(regnant_icon, ABOVE_GAME_PLANE, regnant_mob)
	regnant_overlay = regnant_mob.add_alt_appearance(
		/datum/atom_hud/alternate_appearance/basic/blood_bond,
		"blood_bond_tral_[REF(owner)]",
		regnant_icon,
		owner,
	)

	var/image/tral_icon = image('modular_corvax/modules/vitae/icons/blood_bond.dmi', owner, "thrall")
	SET_PLANE_EXPLICIT(tral_icon, ABOVE_GAME_PLANE, owner)
	tral_overlay = owner.add_alt_appearance(
		/datum/atom_hud/alternate_appearance/basic/blood_bond,
		"blood_bond_regnant_[REF(regnant_mob)]_[REF(owner)]",
		tral_icon,
		regnant_mob,
	)

/datum/status_effect/blood_bond/on_remove()
	QDEL_NULL(regnant_overlay)
	QDEL_NULL(tral_overlay)
	return ..()

/datum/atom_hud/alternate_appearance/basic/blood_bond
	var/mob/living/viewer

/datum/atom_hud/alternate_appearance/basic/blood_bond/New(key, image/I, mob/living/viewer)
	src.viewer = viewer
	return ..(key, I, NONE)

/datum/atom_hud/alternate_appearance/basic/blood_bond/mobShouldSee(mob/M)
	return M == viewer

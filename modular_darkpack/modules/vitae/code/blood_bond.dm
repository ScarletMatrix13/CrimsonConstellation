/mob/living/carbon/human/proc/blood_bond(mob/living/carbon/human/regnant)
	// CORVAX EDIT START
	if(src.has_status_effect(/datum/status_effect/blood_bond))
		regnant.visible_message(
			"[capitalize(regnant.declent_ru(NOMINATIVE))] вливает кровь в рот [declent_ru(DATIVE)], но та словно не усваивается.",
			"Вы напоили [declent_ru(ACCUSATIVE)] своей витэ, но узы не образуются — [src.ru_p_they()] уже связан%(,а,о,ы)%."
		)
		to_chat(src, span_warning("Эта кровь не находит отклика: вы уже связаны узами крови, и новые узы не могут заменить или перекрыть их."))
		message_admins("[ADMIN_LOOKUPFLW(regnant)] attempted to bloodbond [ADMIN_LOOKUPFLW(src)] (ALREADY BONDED).")
		log_combat(regnant, src, "attempted to bloodbond", addition = "(ALREADY BONDED)") // CORVAX EDIT CHANGE
		return
	// CORVAX EDIT END

	if(HAS_TRAIT(src, TRAIT_UNBONDABLE) || HAS_TRAIT(regnant, TRAIT_DEFICIENT_VITAE) || HAS_TRAIT(src, TRAIT_TRUE_FAITH) || HAS_TRAIT(src, TRAIT_MERIT_UNTAMABLE))	// CORVAX EDIT
		regnant.visible_message("[capitalize(regnant.declent_ru(NOMINATIVE))] вливает кровь в рот [declent_ru(DATIVE)]!", "Вы напоили [declent_ru(ACCUSATIVE)] своей витэ.")
		to_chat(src, span_warning("Эта <b>КРОВЬ</b> пьянит... но к тому, кто её дал, вы не чувствуете ничего."))
		message_admins("[ADMIN_LOOKUPFLW(regnant)] has attempted to bloodbond [ADMIN_LOOKUPFLW(src)] (UNBONDABLE/UNBONDING).")
		log_combat(regnant, src, "attempted to bloodbond", addition = "(UNBONDABLE/UNBONDING)") // CORVAX EDIT CHANGE
	else
		apply_status_effect(/datum/status_effect/blood_bond, regnant)
		regnant.visible_message("[capitalize(regnant.declent_ru(NOMINATIVE))] вливает кровь в рот [declent_ru(DATIVE)]!", "Вы напоили [declent_ru(ACCUSATIVE)] своей витэ.")
		to_chat(src, span_phobia("Эта <b>КРОВЬ</b> пьянит..."))
		message_admins("[ADMIN_LOOKUPFLW(regnant)] has bloodbonded [ADMIN_LOOKUPFLW(src)].")
		log_combat(regnant, src, "bloodbonded") // CORVAX EDIT CHANGE

// Homebrew?
/datum/quirk/darkpack/illegal_identity
	name = "Fake Documents"
	ru_name = "Поддельные документы"
	desc = "Нелегальный иммигрант? Официально мертвы? Родились волком? Полиция от вас не в восторге."
	ttrpg_sources = list(/datum/source_book/homebrew = WE_MADE_IT_UP)
	value = 0
	quirk_flags = QUIRK_HUMAN_ONLY|QUIRK_HIDE_FROM_SCAN
	icon = FA_ICON_FILE_CIRCLE_XMARK
	mob_trait = TRAIT_ILLEGAL_IDENTITY
	gain_text = span_warning("С документами у вас всё плохо.")
	lose_text = span_notice("С документами у вас полный порядок.")
	medical_record_text = "Пациент поступил без действительного удостоверения личности."
	//excluded_clans = list(VAMPIRE_CLAN_RAVNOS) // They are forced to take this
	failure_message = "О, а вот и мои настоящие документы, просто завалялись не там..."

/datum/quirk_constant_data/illegal_identity
	associated_typepath = /datum/quirk/darkpack/illegal_identity
	customization_options = list(
		/datum/preference/text/illegal_identity,
		/datum/preference/choiced/fake_gender,
		/datum/preference/toggle/fake_organ_donor,
		/datum/preference/numeric/fake_age
	)

/datum/quirk/darkpack/illegal_identity/add()
	. = ..()
	var/mob/living/carbon/human/criminal = astype(quirk_holder)
	if(!criminal)
		return
	for(var/item in criminal.gather_belongings()) // Relink passports and cards after quirk is applied
		if(istype(item, /obj/item/identification))
			var/obj/item/identification/passport = item
			passport.link_human(criminal)
			continue
		if(istype(item, /obj/item/card))
			var/obj/item/card/card = item
			card.link_to_human(criminal)
			continue


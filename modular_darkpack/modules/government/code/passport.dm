/datum/loadout_item/pocket_items/passport
	name = "Удостоверение личности"
	item_path = /obj/item/identification/passport

/datum/loadout_item/pocket_items/passport/insert_path_into_outfit(datum/outfit/outfit, mob/living/carbon/human/equipper, visuals_only = FALSE)
	if(visuals_only)
		return ..()
	var/country = equipper?.client?.prefs?.read_preference(/datum/preference/choiced/country_of_origin)
	//USA Country of Origin gets drivers license, not passport
	if(country == "United States")
		LAZYADD(outfit.backpack_contents, /obj/item/identification/drivers_license)
	else
		return ..()

/obj/item/identification/passport
	name = "passport"
	desc = "Книжечка с чьей-то фотографией и личными данными. Не потеряйте!"
	base_icon_state = "passport"
	icon_state = "passport1"

	/// Country of origin for the passport holder
	var/country_of_origin = "United States"

/obj/item/identification/passport/link_human(mob/living/carbon/human/user)
	. = ..()

	country_of_origin = user.dna.country_of_origin
	if(country_of_origin == "United States")
		country_of_origin = "[user.dna.state_of_origin], United States"
	icon_state = pick("[base_icon_state]1", base_icon_state)

/obj/item/identification/passport/examine(mob/user)
	. = ..()
	flick("[base_icon_state]0", src)

/obj/item/identification/passport/get_owner_information(mob/user)
	var/id_examine = span_slightly_larger(separator_hr("Вы осматриваете [src]...</em>"))
	id_examine += "<div class='img_by_text_container'>"
	id_examine += "[icon2html(get_owner_id_photo(), user, extra_classes = "hugeicon")]"
	id_examine += "<div class='img_text'>"
	id_examine += span_notice(jointext(list(
		" &bull; Имя: [owner]",
		" &bull; Год рождения: [dob]",
		" &bull; Страна выдачи: [country_of_origin]",
		" &bull; Год выдачи: [issued_year]",
		" &bull; Год окончания: [expiry_year]",
		" &bull; Пол: [owner_gender]",
	), "<br>"))
	id_examine += "</div>" // container
	id_examine += "</div>" // text

	return boxed_message(id_examine)

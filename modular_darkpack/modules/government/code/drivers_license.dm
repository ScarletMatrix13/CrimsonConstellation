/obj/item/identification/drivers_license
	name = "driver's license"
	desc = "Карточка, которая даёт владельцу право иметь автомобиль и управлять им. Заодно служит удостоверением личности."
	icon_state = "drivers"

	var/issuing_state = DEFAULT_STATE_NAME
	var/organ_donor

	var/additional_text = ""

/obj/item/identification/drivers_license/link_human(mob/living/carbon/human/user)
	. = ..()

	if(fake)
		organ_donor = user.dna.fake_organ_donor
	else
		organ_donor = user.dna.organ_donor

	if(user.dna.country_of_origin == "United States")
		issuing_state = user.dna.state_of_origin

/obj/item/identification/drivers_license/get_owner_information(mob/user)
	var/id_examine = span_slightly_larger(separator_hr("Вы осматриваете [src]..."))
	id_examine += "<div class='img_by_text_container'>"
	id_examine += "[icon2html(get_owner_id_photo(), user, extra_classes = "hugeicon")]"
	id_examine += "<div class='img_text'>"
	var/organ_donor_text = organ_donor ? "ДА" : "НЕТ"
	var/additional_blurb = additional_text ? " &bull; [additional_text]" : ""
	id_examine += span_notice(jointext(list(
		" &bull; Имя: [owner]",
		" &bull; Год рождения: [dob]",
		" &bull; Штат выдачи: [issuing_state]",
		" &bull; Год выдачи: [issued_year]",
		" &bull; Год окончания: [expiry_year]",
		" &bull; Пол: [owner_gender]",
		" &bull; Донор органов: [organ_donor_text]",
		additional_blurb,
	), "<br>"))
	id_examine += "</div>" // container
	id_examine += "</div>" // text

	return boxed_message(id_examine)

/obj/item/identification/drivers_license/state_issued_id
	name = "state issued identification"
	desc = "Удостоверение, выданное штатом " + DEFAULT_STATE_NAME + ", являющееся действительным документом, удостоверяющим личность. <b>НЕ даёт права управлять транспортным средством!</b>"
	icon_state = "state_id"
	additional_text = span_boldwarning("НЕ ДОПУЩЕН К УПРАВЛЕНИЮ ТРАНСПОРТНЫМИ СРЕДСТВАМИ")

/obj/item/identification/drivers_license/international
	name = "international driver's license"
	desc = "Временное водительское удостоверение, выдаваемое иностранцам и действительное на время их пребывания в США."

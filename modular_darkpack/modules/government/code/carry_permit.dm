/obj/item/identification/carry_permit
	name = "concealed carry permit"
	desc = "Разрешение на скрытое ношение огнестрельного оружия в общественных местах. Выдано местным департаментом полиции."
	icon = 'modular_darkpack/modules/government/icons/docs.dmi'
	icon_state = "weapons"
	worn_icon_state = ""
	slot_flags = NONE
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/government/icons/docsonfloor.dmi')

	var/issuing_state = DEFAULT_STATE_NAME
	var/additional_text = ""

/obj/item/identification/carry_permit/get_owner_information(mob/user)
	var/id_examine = span_slightly_larger(separator_hr("Вы осматриваете [src]..."))
	id_examine += "<div class='img_by_text_container'>"
	id_examine += "[icon2html(get_owner_id_photo(), user, extra_classes = "hugeicon")]"
	id_examine += "<div class='img_text'>"
	var/additional_blurb = additional_text ? " &bull; [additional_text]" : ""
	id_examine += span_notice(jointext(list(
		" &bull; Имя: [owner]",
		" &bull; Год рождения: [dob]",
		" &bull; Штат выдачи: [issuing_state]",
		" &bull; Год выдачи: [issued_year]",
		" &bull; Год окончания: [expiry_year]",
		" &bull; Пол: [owner_gender]",
		additional_blurb,
	), "<br>"))
	id_examine += "</div>" // container
	id_examine += "</div>" // text

	return boxed_message(id_examine)

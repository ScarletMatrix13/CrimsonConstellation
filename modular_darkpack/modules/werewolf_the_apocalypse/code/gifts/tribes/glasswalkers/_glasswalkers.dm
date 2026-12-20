/*
/datum/action/cooldown/power/gift/hands_full_of_thunder
	name = "Гром в ладонях"
	desc = "Призовите духов машин, чтобы стрелять из оружия без патронов."
	button_icon_state = "hands_full_of_thunder"
	rank = 2
	gnosis_cost = 1

/datum/action/cooldown/power/gift/hands_full_of_thunder/Activate(atom/target)
	. = ..()
	ADD_TRAIT(owner, TRAIT_THUNDERSHOT, "thunder")
	to_chat(owner, span_notice("Вы чувствуете покалывание электричества в пальцах..."))
	spawn(1 SCENES)
		REMOVE_TRAIT(owner, TRAIT_THUNDERSHOT, "thunder")
		to_chat(owner, span_notice("Покалывание в кончиках пальцев затихает..."))
*/

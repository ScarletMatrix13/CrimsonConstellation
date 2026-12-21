/datum/antagonist/ert/darkpack/swat
	martial_art_to_grant = /datum/martial_art/cqc
	bonus_skills = list(
		STAT_FIREARMS = 4,
		STAT_BRAWL = 4,
		STAT_DEXTERITY = 4,
		STAT_STRENGTH = 4,
		STAT_ATHLETICS = 4,
		STAT_MEDICINE = 3,
	)

/datum/antagonist/ert/darkpack/swat/leader
	name = "Лейтенант SWAT"
	outfit = /datum/outfit/job/vampire/swat_lieutenant
	role = "Лейтенант SWAT"
	bonus_skills = list(
		STAT_FIREARMS = 5,
		STAT_BRAWL = 5,
		STAT_DEXTERITY = 5,
		STAT_STRENGTH = 5,
		STAT_ATHLETICS = 5,
		STAT_MEDICINE = 5,
	)

/datum/antagonist/ert/darkpack/swat/medic
	name = "Полевой медик SWAT"
	outfit = /datum/outfit/job/vampire/swat_medic
	role = "Полевой медик SWAT"
	bonus_skills = list(
		STAT_FIREARMS = 4,
		STAT_BRAWL = 4,
		STAT_DEXTERITY = 4,
		STAT_STRENGTH = 4,
		STAT_ATHLETICS = 4,
		STAT_MEDICINE = 5,
	)

/obj/item/radio/headset/darkpack/police/autolink/Initialize(mapload)
	. = ..()
	set_frequency(FREQ_POLICE)
	radio_id = rand(1, 999)

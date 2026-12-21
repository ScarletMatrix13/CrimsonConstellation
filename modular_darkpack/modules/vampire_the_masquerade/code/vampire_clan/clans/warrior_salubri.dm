/datum/subsplat/vampire_clan/salubri/warrior
	name = "Warrior Salubri"
	ru_name = "Салюбри-воины"
	id = VAMPIRE_CLAN_WARRIOR_SALUBRI
	desc = "Салюбри - один из тринадцати изначальных кланов потомков Каина. Они верят, что вампирское существование - мука, избавить от которой может лишь Голконда или смерть. Каста целителей из милосердия заботится о больных и умирающих. Каста воинов доблестно защищает остальные касты и яростно истребляет тех, кого уже не спасти: демонопоклонников, бесчеловечных вампиров и всех, кто посягает на хрупкий симбиоз, созданный детьми Саулота."
	icon = "valeren"
	curse = "Питаться могут только от тех, кого одолели в бою."
	clan_disciplines = list(
		/datum/discipline/auspex,
		/datum/discipline/fortitude,
		/datum/discipline/valeren
	)
	subsplat_traits = list()
	male_clothes = /obj/item/clothing/under/vampire/salubri
	female_clothes = /obj/item/clothing/under/vampire/salubri/female
	enlightenment = FALSE
	subsplat_keys = /obj/item/vamp/keys/salubri

/datum/subsplat/vampire_clan/salubri/warrior/on_join_round(mob/living/carbon/human/joining)
	. = ..()
	sense_the_sin_text = "[joining] pursues an endless revenge."

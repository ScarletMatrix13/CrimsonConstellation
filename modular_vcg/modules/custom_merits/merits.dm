/datum/quirk/darkpack/homestuck
	name = "Home Stuck"
	ru_name = "Хоумстак"
	desc = "Окружающим трудно разобрать вашу речь."
	value = 0
	icon = FA_ICON_HOUSE_USER
	allowed_splats = list(SPLAT_KINDRED, SPLAT_GHOUL)
	included_clans = list(VAMPIRE_CLAN_MALKAVIAN)

/datum/quirk/darkpack/homestuck/add(client/client_source)
	quirk_holder.AddComponent(/datum/component/speechmod, replacements = list("a"="4", "A"="4", "i"="1", "I"="1", "e"="3", "E"="3", "а"="4", "А"="4", "и"="1", "И"="1", "е"="3", "Е"="3"), uppercase = TRUE)

/datum/quirk/darkpack/persistent_scars
	name = "Persistent Scars"
	ru_name = "Стойкие шрамы"
	desc = "У вас есть шрамы, которые, кажется, держатся дольше обычного."
	value = 0
	icon = FA_ICON_HAND_DOTS
	allowed_splats = list(SPLAT_KINDRED)

/datum/quirk/item_quirk/photographer
	darkpack_allowed = TRUE

/datum/quirk/darkpack/ghoul_armblade
	name = "Armblade"
	ru_name = "Костяной клинок"
	desc = "С помощью Преображения в одной из ваших рук спрятан ужасающе острый костяной клинок."
	value = 5
	icon = FA_ICON_PERSON_RIFLE
	allowed_splats = list(SPLAT_GHOUL)
	included_clans = list(VAMPIRE_CLAN_TZIMISCE)

/datum/quirk/darkpack/ghoul_armblade/add_unique(client/client_source)
	var/mob/living/carbon/human/human_holder = quirk_holder
	var/obj/item/organ/cyberimp/arm/toolkit/tzimisce/arm_blade = new()
	arm_blade.Insert(human_holder)

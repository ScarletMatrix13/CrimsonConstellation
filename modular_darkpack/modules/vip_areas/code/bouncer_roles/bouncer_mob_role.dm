/datum/socialrole/bouncer
	is_criminal = TRUE

	//Appearence
	min_age = 18
	max_age = 85
	male_names = null
	surnames = null

	male_hair = list(
		"Balding Hair",
		"Bedhead",
		"Bedhead 2",
		"Bedhead 3",
		"Boddicker",
		"Business Hair",
		"Business Hair 2",
		"Business Hair 3",
		"Business Hair 4",
		"Coffee House",
		"Combover",
		"Crewcut",
		"Father",
		"Flat Top",
		"Gelled Back",
		"Joestar",
		"Keanu Hair",
		"Oxton",
		"Volaju"
	)
	male_facial = list(
		"Beard (Abraham Lincoln)",
		"Beard (Chinstrap)",
		"Beard (Full)",
		"Beard (Cropped Fullbeard)",
		"Beard (Hipster)",
		"Beard (Neckbeard)",
		"Beard (Three o Clock Shadow)",
		"Beard (Five o Clock Shadow)",
		"Beard (Seven o Clock Shadow)",
		"Moustache (Hulk Hogan)",
		"Moustache (Watson)",
		"Sideburns (Elvis)",
		"Sideburns",
		"Shaved"
	)

	shoes = list(/obj/item/clothing/shoes/vampire/jackboots)
	uniforms = list(/obj/item/clothing/under/vampire/guard)
	pockets = list(/obj/item/vamp/keys/npc, /obj/item/stack/dollar/rand)
	backpacks = list()

	//Voice Lines
	neutral_phrases = list(
		"Приятель, сделай-ка шаг назад.",
		"Дальше только для VIP.",
		"Веди себя прилично."
	)
	random_phrases = list(
		"Тихая сегодня ночка."
	)

	answer_phrases = list("Вот дерьмо.")
	help_phrases = list(
		"Тебе пора на выход.",
		"Пойдём, покажу, где дверь.",
		"Спокойная была ночь, пока ты не заявился.",
		"Мне от этого будет больнее, чем тебе."
	)


	//Phrase said when someone is denied entry
	var/denial_phrases = list(
		"Тебя нет в списке.",
		"Входа нет. Для тебя - нет.",
		"Дальше закрытое мероприятие."
	)


	var/entry_phrases = list(
		"Рад снова вас видеть.",
		"Добро пожаловать на тёмную сторону.",
		"Вас уже ждут.",
		"Как всегда, рады вам."
	)

	var/police_block_phrases = list(
		"К чёрту легавых.",
		"Да ну? Вот с ордером и приходи.",
		"Без ордера не войдёшь.",
		"Я свои права знаю. Вали отсюда."
	)

	var/block_phrases = list(
		"Тебе же сказали: проваливай.",
		"Последний раз говорю: не пройдёшь.",
		"Складно заливаешь, дружок. А теперь брысь."
	)

	var/bouncer_weapon_type = /obj/item/gun/ballistic/shotgun/vampire
	var/bouncer_backup_weapon_type = /obj/item/claymore/machete

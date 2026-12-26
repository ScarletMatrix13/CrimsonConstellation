// Keep the three registered roles independent. Each expansion builds a fresh list.
#define ENDRON_SECURITY_S_TONES list( \
	"albino", \
	"caucasian1", \
	"caucasian2", \
	"caucasian3" \
)
#define ENDRON_SECURITY_MALE_HAIR list( \
	"Balding Hair", \
	"Bedhead", \
	"Bedhead 2", \
	"Bedhead 3", \
	"Boddicker", \
	"Business Hair", \
	"Business Hair 2", \
	"Business Hair 3", \
	"Business Hair 4", \
	"Coffee House", \
	"Combover", \
	"Crewcut", \
	"Father", \
	"Flat Top", \
	"Gelled Back", \
	"Joestar", \
	"Keanu Hair", \
	"Oxton", \
	"Volaju" \
)
#define ENDRON_SECURITY_MALE_FACIAL list( \
	"Beard (Abraham Lincoln)", \
	"Beard (Chinstrap)", \
	"Beard (Full)", \
	"Beard (Cropped Fullbeard)", \
	"Beard (Hipster)", \
	"Beard (Neckbeard)", \
	"Beard (Three o Clock Shadow)", \
	"Beard (Five o Clock Shadow)", \
	"Beard (Seven o Clock Shadow)", \
	"Moustache (Hulk Hogan)", \
	"Moustache (Watson)", \
	"Sideburns (Elvis)", \
	"Sideburns", \
	"Shaved" \
)
#define ENDRON_SECURITY_NEUTRAL_PHRASES list( \
	"Проходим, не задерживаемся.", \
	"Мне платят за то, чтобы таких, как ты, тут не было.", \
	"Эх, сейчас бы волчатинки.", \
	"Как тебе форма?", \
	"Слушай, найди меня попозже - угощу пивом." \
)
#define ENDRON_SECURITY_RANDOM_PHRASES list( \
	"Тихая сегодня ночка.", \
	"У меня и братья, и отец тоже работают на \"Эндрон\"." \
)
#define ENDRON_SECURITY_HELP_PHRASES list( \
	"Понеслась!", \
	"А ну стоять!!", \
	"Брось оружие!", \
	"Ни с места!!", \
	"Я тебе не просто сторож из торгового центра!" \
)

/datum/socialrole/endronlabsecurity
	s_tones = ENDRON_SECURITY_S_TONES

	min_age = 18
	max_age = 55
	male_names = null
	surnames = null

	male_hair = ENDRON_SECURITY_MALE_HAIR
	male_facial = ENDRON_SECURITY_MALE_FACIAL

	shoes = list(/obj/item/clothing/shoes/vampire/jackboots)
	uniforms = list(/obj/item/clothing/under/vampire/pentex_janitor)
	pockets = list(/obj/item/vamp/keys/npc, /obj/item/stack/dollar/rand)
	gloves = list(/obj/item/clothing/gloves/vampire/latex)
	suits = list(/obj/item/clothing/suit/vampire/vest)
	glasses = list(/obj/item/clothing/glasses/vampire/sun)
	hats = list(/obj/item/clothing/head/beret/black)
	masks = list(/obj/item/clothing/mask/gas/explorer)

	neutral_phrases = ENDRON_SECURITY_NEUTRAL_PHRASES
	random_phrases = ENDRON_SECURITY_RANDOM_PHRASES
	answer_phrases = list("Мне бы кофе.")
	help_phrases = ENDRON_SECURITY_HELP_PHRASES

/datum/socialrole/endronexecsecurity
	s_tones = ENDRON_SECURITY_S_TONES

	min_age = 18
	max_age = 45
	male_names = null
	surnames = null

	male_hair = ENDRON_SECURITY_MALE_HAIR
	male_facial = ENDRON_SECURITY_MALE_FACIAL

	shoes = list(/obj/item/clothing/shoes/vampire/jackboots)
	uniforms = list(/obj/item/clothing/under/vampire/pentex_suit)
	pockets = list(/obj/item/vamp/keys/npc, /obj/item/stack/dollar/rand)
	gloves = list(/obj/item/clothing/gloves/vampire/work)
	suits = list(/obj/item/clothing/suit/vampire/vest)
	glasses = list(/obj/item/clothing/glasses/sunglasses/oval) // CORVAX EDIT
	hats = list(/obj/item/clothing/head/vampire/pentex_beret)
	masks = list(/obj/item/clothing/mask/gas/sechailer)

	neutral_phrases = ENDRON_SECURITY_NEUTRAL_PHRASES
	random_phrases = ENDRON_SECURITY_RANDOM_PHRASES
	answer_phrases = list("Мне бы кофе.")
	help_phrases = ENDRON_SECURITY_HELP_PHRASES

/datum/socialrole/endronsecurity
	s_tones = ENDRON_SECURITY_S_TONES

	min_age = 18
	max_age = 55
	male_names = null
	surnames = null

	male_hair = ENDRON_SECURITY_MALE_HAIR
	male_facial = ENDRON_SECURITY_MALE_FACIAL

	shoes = list(/obj/item/clothing/shoes/vampire/jackboots)
	uniforms = list(/obj/item/clothing/under/vampire/pentex_turtleneck)
	pockets = list(/obj/item/vamp/keys/npc, /obj/item/stack/dollar/rand)
	gloves = list(/obj/item/clothing/gloves/vampire/work)
	suits = list(/obj/item/clothing/suit/vampire/vest)
	glasses = list(/obj/item/clothing/glasses/vampire/sun)
	hats = list(/obj/item/clothing/head/beret/black)
	masks = list(/obj/item/clothing/mask/vampire/balaclava)

	neutral_phrases = ENDRON_SECURITY_NEUTRAL_PHRASES
	random_phrases = ENDRON_SECURITY_RANDOM_PHRASES
	answer_phrases = list("Мне бы кофе.")
	help_phrases = ENDRON_SECURITY_HELP_PHRASES

#undef ENDRON_SECURITY_S_TONES
#undef ENDRON_SECURITY_MALE_HAIR
#undef ENDRON_SECURITY_MALE_FACIAL
#undef ENDRON_SECURITY_NEUTRAL_PHRASES
#undef ENDRON_SECURITY_RANDOM_PHRASES
#undef ENDRON_SECURITY_HELP_PHRASES

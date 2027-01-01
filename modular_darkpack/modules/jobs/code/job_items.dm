
/obj/item/card
	var/shows_name = FALSE
	/// Set this to a string to only have the last name of identity show up.
	var/title_if_lastname_only = ""
	/// Uses alt_title passed from job preferences. title_if_lastname_only takes priority over this.
	var/use_alt_title = FALSE

/obj/item/card/proc/link_to_human(mob/living/carbon/human/linked, alt_title)
	if(!shows_name)
		return
	var/listed_name = HAS_TRAIT(linked, TRAIT_ILLEGAL_IDENTITY) ? "[linked.dna.fake_name_identity]" : "[linked.real_name]"
	if(title_if_lastname_only)
		listed_name = "[title_if_lastname_only] [last_name(listed_name)]"
	else if(use_alt_title)
		listed_name = "[alt_title] [last_name(listed_name)]"
	name = "\improper [initial(name)] - ([listed_name])"

/obj/item/card/prince
	name = "leader badge"
	desc = "Царь горы!"
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "prince_id"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'

/obj/item/card/sheriff
	name = "head security badge"
	desc = "Знак чести и преданности делу."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "head_sec_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'

	shows_name = TRUE
	title_if_lastname_only = "Глава Безопасности"

/obj/item/card/camarilla
	name = "security badge"
	desc = "Знак чести и преданности делу."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "sec_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'

/obj/item/card/clerk
	name = "clerk lanyard"
	desc = "Подтверждает, что владелец знает толк в бюрократии."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "red_id"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "red_id"

/obj/item/card/clerk/harpy
	name = "public relations manager lanyard"
	desc = "Удостоверяет, что владелец отвечает за связи с общественностью в \"Трансамерике\"."

	shows_name = TRUE

/obj/item/card/tower_employee
	name = "Millennium Tower employee ID"
	desc = "Пропуск сотрудника Башни Миллениум. Может, по нему дают бесплатные пончики."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "green_id"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "green_id"

	shows_name = TRUE
	use_alt_title = TRUE

/obj/item/card/bruiser
	name = "bruiser badge"
	desc = "Знак крепкого характера."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "bruiser_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "bruiser_badge"

/obj/item/card/sweeper
	name = "sweeper badge"
	desc = "Знак того, кто видит дальше других."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "sweeper_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "sweeper_badge"

/obj/item/card/emissary
	name = "emissary badge"
	desc = "Знак того, к чьему голосу прислушиваются. Прошит золотой нитью."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "emissary_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "emissary_badge"

/obj/item/card/baron
	name = "eagle badge"
	desc = "Знак вожака. Гордый орёл в золоте собственного гнезда."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "eagle_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "eagle_badge"

/obj/item/card/tapster
	name = "bartender badge"
	desc = "Значок с изображением бокала."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "tapster_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	ONFLOOR_ICONSTATE_HELPER("brusier_badge")
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "bruiser_badge"

/obj/item/card/clinic
	name = "medical lanyard"
	desc = "Подтверждает медицинскую квалификацию."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "green_id"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'

	shows_name = TRUE
	use_alt_title = TRUE

/obj/item/card/clinic/director
	name = "clinic director's lanyard"
	desc = "Подтверждает не только медицинскую квалификацию, но и власть над клиникой."

	title_if_lastname_only = "Директор"

/obj/item/card/archive
	name = "scholar lanyard"
	desc = "Знак любви к культуреture."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "grey_id"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'

	shows_name = TRUE
	title_if_lastname_only = "Библиотекарь"

/obj/item/card/regent
	name = "erudite scholar badge"
	desc = "Знак глубокого понимания культуры."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "regent_id"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	ONFLOOR_ICONSTATE_HELPER("grey_id")
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'

	shows_name = TRUE
	title_if_lastname_only = "Директор Библиотеки"

/obj/item/card/cleaning
	name = "janitor ID card"
	desc = "Удостоверяет, что владелец работает уборщиком."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "blue_card"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "blue_card"

	shows_name = TRUE

/obj/item/card/graveyard
	name = "keeper ID card"
	desc = "Удостоверяет, что владелец работает на кладбище."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "blue_card"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'

	shows_name = TRUE

/obj/item/card/dealer
	name = "business ID card"
	desc = "Знак делового человека."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "red_card"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'

	shows_name = TRUE

/obj/item/card/supplytech
	name = "technician nametag"
	desc = "Удостоверяет, что владелец работает на складе."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "supply_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "head_sec_badge"

	shows_name = TRUE

/obj/item/card/hunter
	name = "cross"
	desc = "Когда ты войдёшь в землю, которую даёт тебе Господь Бог твой, тогда не научись делать мерзости, какие делали народы сии: не должен находиться у тебя проводящий сына своего или дочь свою чрез огонь, прорицатель, гадатель, ворожея, чародей, обаятель, вызывающий духов, волшебник и вопрошающий мёртвых; ибо мерзок пред Господом всякий, делающий это, и за сии-то мерзости Господь Бог твой изгоняет их от лица твоего (Второзаконие 18:9-12)."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "hunter_badge"
	slot_flags = ITEM_SLOT_ID | ITEM_SLOT_NECK | ITEM_SLOT_BELT
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'

/obj/item/card/hunter/silver
	name = "silver cross"
	icon_state = "hunter_silver"

/obj/item/card/hunter/gothic
	name = "gothic cross"
	icon_state = "hunter_gothic"

/obj/item/card/hunter/attack_self(mob/living/user)
	. = ..()
	if(!user.mind)
		return
	if(!user.mind?.holy_role)
		return
	if(!COOLDOWN_FINISHED(user, true_faith_cd))
		return
	COOLDOWN_START(user, true_faith_cd, 30 SECONDS)
	do_sparks(rand(5, 9), FALSE, user)
	playsound(user.loc, 'modular_darkpack/modules/jobs/sounds/cross.ogg', 100, FALSE, 8, 0.9)
	for(var/mob/living/M in get_hearers_in_view(4, src))
		bang(get_turf(src), M, user)

/obj/item/card/hunter/proc/bang(turf/turf, mob/living/living_mob, mob/living/user)	// CORVAX EDIT
	if(living_mob.stat == DEAD || living_mob == user || living_mob.mind?.holy_role) // Can't flash yourself
		return

	if(HAS_TRAIT(living_mob, TRAIT_REPELLED_BY_HOLINESS))
		living_mob.show_message(span_warning(span_bold("ГОСПОДЬ ВИДИТ ТЕБЯ!")), MSG_AUDIBLE)
		living_mob.emote("scream")
		living_mob.pointed(user)
		var/distance = max(0, get_dist(get_turf(src), turf))
		living_mob.flash_act(affect_silicon = 1)
		living_mob.Paralyze(max(10/max(1, distance), 5))
		living_mob.Knockdown(max(100/max(1, distance), 40))
		log_combat(user, living_mob, "repelled with true faith", src) // CORVAX EDIT ADD

/obj/item/card/hunter/attack(mob/living/target, mob/living/user)
	. = ..()
	if(HAS_TRAIT(user, TRAIT_PACIFISM))
		return
	if(!COOLDOWN_FINISHED(user, true_faith_cd))
		return
	if(HAS_TRAIT(target, TRAIT_REPELLED_BY_HOLINESS) && target != user && !target.mind?.holy_role)
		COOLDOWN_START(user, true_faith_cd, 30 SECONDS)
		lightningbolt(target)
		log_combat(user, target, "smote with true faith", src) // CORVAX EDIT ADD
		to_chat(target, span_userdanger("Небеса карают вас за грехи!"))

// POLICE
/obj/item/card/police
	name = "police officer badge"
	desc = "Серебряная звезда из гладкого полированного металла. Такие носят полицейские Департамента полиции Сан-Франциско."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "police_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "police_badge"

	shows_name = TRUE
	title_if_lastname_only = "Офицер"

/obj/item/card/police/sergeant
	name = "police sergeant badge"
	desc = "Золотая звезда с тонкой гравировкой, залитой десятикаратным золотом. Такие носят капитаны Департамента полиции Сан-Франциско."

	title_if_lastname_only = "Сержант"

/obj/item/card/police/captain
	name = "police captain badge"
	desc = "Золотая звезда с тонкой гравировкой, залитой десятикаратным золотом. Такие носят капитаны Департамента полиции Сан-Франциско."

	title_if_lastname_only = "Капитан"

/obj/item/card/police/fbi
	name = "FBI special agent badge"
	desc = "Довольно вычурный значок из полированного металла под золото. На нём выгравировано: \"Federal Bureau of Investigation\"."

	title_if_lastname_only = "Федеральный Агент"

/obj/item/card/dispatcher
	name = "emergency dispatcher ID card"
	desc = "При поддержке правительства."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "red_id"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "red_id"

	shows_name = TRUE
	title_if_lastname_only = "Диспетчер"

// CULTISTS
/obj/item/card/bahari
	name = "cultist badge"
	desc = "Знак вашей преданности Тёмной Матери."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "id14"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "police_badge"

/obj/item/card/noddist
	name = "cultist badge"
	desc = "Знак вашей преданности Тёмному Отцу."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "id15"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "police_badge"

//TZIMISCE ROLES
/obj/item/card/voivode
	name = "ancient badge"
	desc = "Приходится носить эту дрянь, иначе вас не признают."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "id12"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "head_sec_badge"

/obj/item/card/bogatyr
	name = "dusty badge"
	desc = "Приходится носить: так хочет Воевода."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "id12"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "head_sec_badge"

// PRIMOGEN STUFF
/obj/item/card/primogen
	name = "mysterious primogen badge"
	desc = "При поддержке теневого правительства."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "id12"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "head_sec_badge"

/obj/item/card/whip
	name = "primogen's whip badge"
	desc = "Знак того, что вы служите важной особе."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "onyx_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "onyx_badge"

/obj/item/card/steward
	name = "primogen's steward badge"
	desc = "Знак того, что вы прекрасно умеете заботиться о чужом имуществе."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "emerald_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "emerald_badge"

/obj/item/card/myrmidon
	name = "primogen's myrmidon badge"
	desc = "Знак того, что вам можно доверить охрану важной особы, но не самой важной."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "ruby_badge"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "ruby_badge"

/obj/item/card/park_ranger
	name = "park ranger lanyard"
	desc = "Только вы можете предотвратить лесные пожары."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "grey_id"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "grey_id"

	shows_name = TRUE
	title_if_lastname_only = "Рейнджер"

/obj/item/card/park_ranger/oversight
	name = "NPS Oversight Committee lanyard"
	desc = "Вы провели в лесу достаточно времени, чтобы знать: ничто там вас не пугает. Кроме одного. Начальства."

	title_if_lastname_only = "NPS Advisor"

/obj/item/card/park_ranger/leader
	name = "lead park ranger lanyard"
	desc = "Это ваши леса и ваша земля. Берегите их."

	title_if_lastname_only = "Lead Ranger"

/obj/item/card/park_ranger/guide
	name = "park guide lanyard"
	desc = "Запомните: лютых волков не бывает. По крайней мере, так вы говорите людям."

	title_if_lastname_only = "Guide"

/obj/item/card/park_ranger/biologist
	name = "NPS Biologist lanyard"
	desc = "Любите природу? Отлично, теперь её у вас на попечении целая уйма."

	title_if_lastname_only = "Park Biologist"

/obj/item/card/pentex
	name = MAIN_EVIL_COMPANY + " employee lanyard"
	desc = "Поздравляем, наёмный раб."
	icon = 'modular_darkpack/modules/jobs/icons/id_items.dmi'
	icon_state = "green_id"
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/jobs/icons/id_onfloors.dmi')
	worn_icon = 'modular_darkpack/modules/jobs/icons/id_worn.dmi'
	worn_icon_state = "green_id"

	shows_name = TRUE
	use_alt_title = TRUE

/obj/item/card/pentex/branch_lead
	name = MAIN_EVIL_COMPANY + " branch lead lanyard"
	desc = "Разве я так уж плох?"

	shows_name = FALSE

/obj/item/card/pentex/executive
	name = MAIN_EVIL_COMPANY + " executive lanyard"
	desc = "Клиенты всё раскупают."

	shows_name = FALSE

/obj/item/card/pentex/affairs
	name = "\improper " + MAIN_EVIL_COMPANY + " internal affairs lanyard"
	desc = "А юристы всё отрицают."

	use_alt_title = FALSE

/obj/item/card/pentex/secchief
	name = "\improper " + MAIN_EVIL_COMPANY + " chief of security lanyard"
	desc = "Что не всплыло, то не преступление. Вот бы ещё " + MAIN_EVIL_COMPANY + " раскошелилась вам хоть на один танк."

	title_if_lastname_only = MAIN_EVIL_COMPANY + " Глава Охраны"

/obj/item/card/pentex/sec
	name = "\improper " + MAIN_EVIL_COMPANY + " security agent lanyard"
	desc = "Корпоративная служба безопасности: на ступень выше охранника из торгового центра. А платят больше, чем настоящему копу."

	shows_name = FALSE

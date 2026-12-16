//discipline stuff
GLOBAL_LIST_INIT(rare_discipline_types, list(
	/datum/discipline/quietus,
	/datum/discipline/temporis,
	/datum/discipline/serpentis,
	/datum/discipline/dementation,
	/datum/discipline/obtenebration,
	/datum/discipline/thaumaturgy,
	/datum/discipline/necromancy,
	/datum/discipline/valeren,
	/datum/discipline/obeah,
	/datum/discipline/daimonion,
	/datum/discipline/melpominee,
	/datum/discipline/mytherceria,
	/datum/discipline/visceratika,
	/datum/discipline/thanatosis,
	/datum/discipline/vicissitude,
))

// warns a player if they have no discipline dots assigned before joining
// returns TRUE if they want to proceed, FALSE if they want to go back and fix their disciplines
/mob/dead/new_player/proc/check_discipline_warning()
	if(!client?.prefs)
		return TRUE
	var/splat = client.prefs.read_preference(/datum/preference/choiced/splats)
	if(!ispath(splat, /datum/splat/vampire))
		return TRUE

	var/generation = client.prefs.read_preference(/datum/preference/numeric/generation)
	if(ispath(splat, /datum/splat/vampire/kindred))
		client.prefs.reconcile_disciplines_for_generation(generation)
	var/discipline_count = length(client.prefs.active_disciplines)
	var/has_any_discipline = discipline_count > 0
	var/discipline_points_spent = client.prefs.get_spent_discipline_points()

	var/discipline_points_budget
	if(ispath(splat, /datum/splat/vampire/kindred))
		var/immortal_age = client.prefs.read_preference(/datum/preference/numeric/immortal_age)
		discipline_points_budget = get_discipline_point_budget(immortal_age)["points"]
	else if(ispath(splat, /datum/splat/vampire/ghoul))
		discipline_points_budget = get_ghoul_discipline_budget(discipline_count)["points"]

	// we are assuming that diablerists gain discipline points or disciplines, and ghouls may potentially have these set higher than they can normally achieve.
	if(!client.prefs.has_whitelist(WHITELIST_TRUSTED) && discipline_points_spent > discipline_points_budget && !client.prefs.read_preference(/datum/preference/toggle/diablerist) && !ispath(splat, /datum/splat/vampire/ghoul))
		tgui_alert(src, "На Дисциплины потрачено пунктов: [discipline_points_spent], а вашему персонажу доступно только [discipline_points_budget]! Исправьте настройки персонажа, прежде чем входить в игру.", "Перерасход пунктов Дисциплин", list("OK"))
		return FALSE

	// CORVAX EDIT CHANGE START
	if(!has_any_discipline)
		var/choice = tgui_alert(src, "Вы не распределили ни одной точки Дисциплин! Персонаж появится в игре без Дисциплин (кроме врождённых). Вы уверены?", "Дисциплины не настроены", list("Да, войти", "Назад"))
		if(choice == "Да, войти")
			client.prefs.discipline_state_initialized = TRUE
			client.prefs.save_character()
		return choice == "Да, войти"
	// CORVAX EDIT CHANGE END
	return TRUE

// Sheet limits are waived for Trusted. Teacher eligibility is checked separately.
// no greater than 2 non-clan rare disciplines
// 1 rare in addition to non-clan means you get max 1 common additional on top of that
// no rare additionals means you get a max of 2 common additionals
/proc/validate_discipline_sheet(list/discipline_levels, list/clan_disciplines, is_trusted = FALSE, allow_rare_lesson = FALSE, maximum_disciplines = 5)
	var/list/result = list()
	var/list/violations = list()
	var/total = 0
	var/additional = 0
	var/additional_rare = 0

	for(var/disc_path in discipline_levels)
		// An unlocked discipline still occupies a storage slot at zero allocated dots.
		if(isnull(discipline_levels[disc_path]))
			continue
		total++
		if(!(disc_path in clan_disciplines))
			additional++
			if(text2path(disc_path) in GLOB.rare_discipline_types)
				additional_rare++

	if(!is_trusted && total > maximum_disciplines)
		violations += "Дисциплин слишком много: [total] при пределе в [maximum_disciplines]."
	if(!is_trusted)
		if(!allow_rare_lesson && additional_rare > 2)
			violations += "Редких неклановых Дисциплин: [additional_rare]! Игрокам без статуса доверенного доступно не больше 2.\n"
		else if(!allow_rare_lesson && additional_rare == 1 && additional > 2)
			violations += "При одной редкой неклановой Дисциплине разрешена только одна обычная неклановая (сейчас обычных: [additional - 1]).\n"
		else if(additional_rare == 0 && additional > 2)
			violations += "Обычных неклановых Дисциплин: [additional]! Игрокам без статуса доверенного доступно не больше 2, если нет редкой."

	result["total"] = total
	result["additional"] = additional
	result["additional_rare"] = additional_rare
	result["valid"] = !length(violations)
	result["violations"] = violations
	return result

// for validating a mob's sheet before teaching them a new one
// validated against the above criteria
/proc/validate_mob_sheet(mob/living/carbon/human/human, discipline_type_to_add = null, mob/living/teacher = null)
	var/datum/splat/vampire/vamp_splat = get_splat_with_discipline(human)
	if(!vamp_splat)
		return null

	// Count inactive lessons and powers gained this round once each, using only the current character's save.
	var/list/discipline_levels = list()
	var/client/student_client = GET_CLIENT(human)
	var/datum/preferences/prefs = student_client?.prefs
	if(teacher && prefs && human.mind?.original_character?.resolve() == human)
		discipline_levels = prefs.get_known_discipline_levels(human.mind.original_character_slot_index)
	for(var/datum/action/discipline/disc_action as anything in vamp_splat.powers)
		var/datum/discipline/disc = disc_action.discipline
		if(!disc?.selectable)
			continue
		if(ispath(disc.type, /datum/discipline/path))
			continue
		discipline_levels["[disc.type]"] = disc.level

	if(discipline_type_to_add)
		var/disc_key = "[discipline_type_to_add]"
		if(!discipline_levels[disc_key])
			discipline_levels[disc_key] = 1

	var/list/clan_disciplines = list()
	var/datum/subsplat/vampire_clan/clan = human.get_clan()
	if(clan)
		for(var/disc_type in clan.clan_disciplines)
			if(ispath(disc_type, /datum/discipline))
				clan_disciplines += "[disc_type]"

	var/is_trusted = prefs?.has_whitelist(WHITELIST_TRUSTED) || FALSE
	var/maximum_disciplines = human.get_discipline_count_limit()

	// The native teacher exception only changes the rarity check.
	var/allow_rare_lesson = (discipline_type_to_add in GLOB.rare_discipline_types) && is_native_discipline_lesson(teacher, human, discipline_type_to_add)
	return validate_discipline_sheet(discipline_levels, clan_disciplines, is_trusted, allow_rare_lesson, maximum_disciplines)

/datum/preference_middleware/disciplines
	action_delegations = list(
		"set_discipline_level" = PROC_REF(set_discipline_level),
		"set_discipline_active" = PROC_REF(set_discipline_active),
	)

/datum/preference_middleware/disciplines/get_ui_data(mob/user)
	if(preferences.current_window != PREFERENCE_TAB_CHARACTER_PREFERENCES)
		return list()
	var/splat = preferences.read_preference(/datum/preference/choiced/splats)
	if(ispath(splat, /datum/splat/vampire) && (!CONFIG_GET(flag/use_exp_tracking) || (EXP_TYPE_LIVING in preferences.exp)))
		var/saved_generation = preferences.read_preference(/datum/preference/numeric/generation)
		preferences.reconcile_disciplines_for_generation(saved_generation)

	var/list/data = list()
	data["discipline_levels"] = list()
	for(var/discipline in preferences.discipline_levels)
		var/level = preferences.discipline_levels[discipline]
		data["discipline_levels"]["[discipline]"] = level
	data["learned_disciplines"] = preferences.learned_disciplines.Copy()
	data["active_disciplines"] = preferences.active_disciplines.Copy()
	data["generation_disabled_disciplines"] = preferences.generation_disabled_disciplines.Copy()

	var/is_ghoul = ispath(preferences.read_preference(/datum/preference/choiced/splats), /datum/splat/vampire/ghoul)
	data["clan_disciplines"] = list()
	data["clan_name"] = null
	var/generation = preferences.read_preference(/datum/preference/numeric/generation)
	var/clan_value = preferences.read_preference(/datum/preference/choiced/subsplat/vampire_clan)
	if(preferences.is_thin_blood_character())
		clan_value = /datum/subsplat/vampire_clan/caitiff
	var/datum/subsplat/vampire_clan/clan_datum = clan_value ? get_vampire_clan(clan_value) : null
	if(clan_datum)
		data["clan_name"] = clan_datum.ru_name || clan_datum.name
		for(var/disc_type in clan_datum.clan_disciplines)
			data["clan_disciplines"] += "[disc_type]"

	var/immortal_age = preferences.read_preference(/datum/preference/numeric/immortal_age)
	var/list/budget_info = is_ghoul ? get_ghoul_discipline_budget() : get_discipline_point_budget(immortal_age)
	data["discipline_points_available"] = budget_info["points"]
	data["discipline_points_spent"] = preferences.get_spent_discipline_points()
	data["discipline_tier"] = budget_info["tier"]
	data["discipline_tier_details"] = budget_info["details"]
	data["is_trusted"] = preferences?.has_whitelist(WHITELIST_TRUSTED)
	data["max_trusted_generation"] = MAX_TRUSTED_GENERATION
	data["max_public_generation"] = MAX_PUBLIC_GENERATION
	data["highest_generation_limit"] = HIGHEST_GENERATION_LIMIT

	data["max_immortal_age"] = get_max_immortal_age_for_generation(isnum(generation) ? generation : HIGHEST_GENERATION_LIMIT) // CORVAX EDIT ADD
	// CORVAX EDIT ADD START
	data["generation_locked"] = preferences.is_generation_locked()
	data["diablerist_locked"] = preferences.is_diablerist_locked()
	data["player_min_generation"] = get_player_min_generation(preferences)
	data["playtime_tracking"] = CONFIG_GET(flag/use_exp_tracking)
	data["living_minutes"] = (EXP_TYPE_LIVING in preferences.exp) ? preferences.exp[EXP_TYPE_LIVING] : null
	data["generation_info"] = get_generation_info(generation)
	data["generation_discipline_cap"] = is_ghoul ? 1 : get_max_discipline_level(generation)
	data["generation_discipline_count_cap"] = is_ghoul ? 3 : get_max_discipline_count(generation)
	data["is_clanless"] = clan_datum?.type == /datum/subsplat/vampire_clan/caitiff
	data["known_discipline_count"] = preferences.get_known_discipline_count()
	data["active_discipline_count"] = length(preferences.active_disciplines)
	// CORVAX EDIT END
	return data

/proc/get_discipline_point_budget(immortal_age)
	var/points = 30
	switch(immortal_age)
		if(-INFINITY to 10)
			points = 2
		if(11 to 25)
			points = 3
		if(26 to 49)
			points = 4
		if(50 to 99)
			points = 5
		if(100 to 199)
			points = 7
		if(200 to 299)
			points = 8
		if(300 to 499)
			points = 10
		if(500 to 999)
			points = 12
		if(1000 to 1999)
			points = 14
		if(2000 to 2999)
			points = 18
		if(3000 to 3999)
			points = 20
		if(4000 to 4999)
			points = 25
		if(5000 to 5999)
			points = 28
	if(immortal_age <= 10)
		return list(
			"points" = points,
			"tier" = "Птенец",
			"details" = "Вы птенец: совсем недавно прошли Становление и только учитесь управлять Зверем, кровью и новыми силами. Ваш социальный возраст не зависит от поколения: птенцом может быть и Сородич ранней линии крови.")
	if(immortal_age <= 49)
		return list(
			"points" = points,
			"tier" = "Слабокровный",
			"details" = "Вы Слабокровный: в основном представители пятнадцатого и четырнадцятого поколения. В ваших жилах проклятие Каина разбавлено настолько сильно, что оно находится на самой границе между человеком и нежитью. Вы почти не способны использовать классические сверхъестественные дары, часто не принадлежите ни к одному из великих кланов и с огромным трудом можете создать себе подобных. Взамен вы сохраняете близость к жизни, можете есть обычную пищу, дольше выдерживаете губительный солнечный свет и даже способны иметь смертных детей. Древние вампиры презирают и боятся вас, считая появление слабокровных предзнаменованием скорой гибели всего рода Каина.")
	if(immortal_age <= 149)
		return list(
			"points" = points,
			"tier" = "Неонат",
			"details" = "Вы неонат и уже начинаете осваиваться в не-жизни. Вы научились сдерживать свои порывы настолько, что вас по большей части предоставили самому себе, но Сородичи постарше по-прежнему чуют вашу неопытность за версту. Друзья и родные, которых вы знали, стареют и умирают своей смертью, и каждая такая потеря оставляет в душе незаживающий шрам. Те, с кем вы ещё общаетесь, но кому не рассказали о Становлении, наверняка уже удивляются, почему вы не стареете и никогда не показываетесь днём. Поэтому вы привыкли сохранять самообладание и держать карты при себе, особенно когда имеете дело с людом. Смертных, которые связывают вас с прежней жизнью, остаётся всё меньше, и вам придётся искать утешения в ком-то другом... иначе вместе с ними начнёт угасать и ваша Человечность.\n\nНеонаты составляют основу современного вампирского общества. Это молодые бессмертные, обращенные в последние десятилетия или пару веков назад. Они сохраняют тесную связь со смертным миром, хорошо разбираются в современных технологиях и культуре, но часто становятся пешками в чужих интригах. Каждый вечер они борются за свое место под луной, учатся контролировать внутреннего зверя и постигать законы тайного сообщества.")
	if(immortal_age <= 499)
		return list(
			"points" = points,
			"tier" = "Анцилла",
			"details" = "Вы анцилла, уважаемый член общества Сородичей. По меркам анархов вы древность, по меркам Камарильи - вампир средних лет. Нити, связывавшие вас с прежней жизнью, истлели больше века назад, когда умерли ваши близкие. За эти годы у вас появилась новая семья: собственные потомки или друзья, дружба с которыми прошла через десятилетия. Вы зрелый, уравновешенный вампир, и к вам часто обращаются, когда решение требует ещё одного мнения или когда нужно сделать что-то важное.")
	if(immortal_age <= 2999)
		return list(
			"points" = points,
			"tier" = "Старейшина",
			"details" = "Вы старейшина своего клана, ходячий учебник истории. Вы привыкли помалкивать о своём истинном возрасте и происхождении и наверняка успели нажить целую котерию врагов, часть которых ещё жива, а часть уже нет. Вы ползёте сквозь время, как извилистая многоножка, из века в век, которых не узнаёте, и каждый раз заново учитесь и приспосабливаетесь к переменчивым нравам. Быть может, вы очнулись от торпора после битвы, которую то ли помните, то ли нет, и оказались в совершенно незнакомом мире. Скорее всего, за вами тянется слава, добрая или дурная, за что-то, что вы совершили (или не совершали) сотни лет назад. Кого-то ваше общество утешает, потому что вы хоть одно знакомое лицо, а кто-то мечтает обратить вас в пепел за мелкую обиду, нанесённую много жизней назад. Если ваш истинный возраст раскроется, Камарилья наверняка попытается приставить вас к делу как силовика... или же какой-нибудь честолюбивый упырь явится совершить над вами диаблери и забрать вашу силу себе. Вы дожили до этих ночей, потому что стары, хитры и осторожны. Вы дорожите заведённым порядком и по возможности держитесь подальше от мелочных дрязг молодых Сородичей.\n\nСтарейшины обычно превышают триста или пятьсот лет не-жизни. Именно они составляют правящую элиту ночного сообщества, занимая посты Князей городов, советников и тайных кардиналов. Они обладают огромным политическим весом, несметными богатствами и глубоким пониманием вампирских дисциплин. Они мыслят масштабами столетий, плетут сложные интриги и смотрят на молодых сородичей как на расходный материал.")
	if(immortal_age <= 5999)
		return list(
			"points" = points,
			"tier" = "Мафусаил",
			"details" = "Мафусаилы или Метузелахи, их возраст исчисляется тысячелетиями. Они застали падение древних империй и помнят времена, когда боги ходили по земле. Кровь этих существ настолько сильна, что обычная человеческая кровь перестает утолять их голод. Они редко появляются на публике, предпочитая управлять событиями из глубокой тени или погружаться в длительный сон на сотни лет, чтобы переждать бурные эпохи и сохранить остатки своего рассудка.")
	if(immortal_age <= 9999)
		return list(
			"points" = points,
			"tier" = "Патриарх",
			"details" = "Патриархи или Допотопные являются основателями великих кланов. Именно они восстали против второго поколения, свергли своих создателей и положили начало вечной тайной войне, известной как Джихад. Каждый Патриарх обладает способностями, способными менять ландшафты, подчинять целые народы или стирать города с лица земли. Большинство из них пребывает в многовековом магическом сне, но даже во сне продолжает дергать за ниточки своих потомков.")
	if(immortal_age < 12000)
		return list(
			"points" = points,
			"tier" = "Дети Каина",
			"details" = "Дети Каина были обращены самим Каином, чтобы скрасить его вечную тоску в стенах Первого Города. Они обладали почти божественной силой, уступая лишь своему создателю. По легендам, они были уничтожены собственными потомками во время великого восстания, предшествовавшего Всемирному Потопу.")
	return list(
		"points" = points,
		"tier" = "Каин",
		"details" = "Каин это первый вампир и прародитель всех ночных хищников, чье проклятие породило шестнадцать поколений бессмертных. Он стоит на самой вершине иерархии как мифический отец всех сородичей. Согласно преданиям, он был проклят Создателем за убийство брата Авеля и обрел вечную жизнь, жажду крови и непереносимость солнечного света. Его мощь настолько безгранична, что не поддается измерению или описанию.")

/proc/get_ghoul_discipline_budget(discipline_count = 0)
	return list(
		"points" = 3,
		"tier" = "Гуль",
		"details" = "Вы гуль, рабочий класс общества Сородичей. Уже не смертный, но и не Сородич: чужой в обоих мирах. Возможно, у вас есть домитор или, скажем так, \"работодатель\": Сородич, который регулярно поит вас своей кровью, а она дарит вам долгую жизнь без старости и сверхъестественные способности. Реже встречаются гули-одиночки, которые добывают кровь Сородичей где придётся. На такое смотрят крайне косо, и если об этом узнает Камарилья, дело может кончиться вашей смертью. Вы стараетесь не высовываться и делаете что велено: один косой взгляд, и вас убьют, а убийце это обойдётся разве что в мелкую услугу тому Сородичу, который держит ваш поводок. Вы можете выполнять поручения домитора днём и пользоваться простейшими проявлениями сил, которые получаете с выпитой кровью... но пока вы её пьёте, вместе с ней вам достаётся и проклятие клана.")

/datum/preference_middleware/disciplines/get_constant_data()
	var/list/data = list()

	for(var/discipline_type in subtypesof(/datum/discipline))
		var/max_level = get_selectable_discipline_level(discipline_type)
		if(!max_level)
			continue
		var/datum/discipline/discipline = new discipline_type

		var/list/disc_data = list()
		disc_data["name"] = discipline.name
		disc_data["desc"] = discipline.desc
		disc_data["max_level"] = max_level
		disc_data["icon"] = initial(discipline.icon)
		disc_data["icon_state"] = discipline.icon_state
		disc_data["rarity"] = (discipline_type in GLOB.rare_discipline_types) ? "rare" : "common"
		data["[discipline_type]"] = disc_data
		qdel(discipline)

	return data


/// Use the same intrinsic cap for the preference UI and for writes.
/proc/get_selectable_discipline_level(datum/discipline/discipline_type)
	if(!ispath(discipline_type, /datum/discipline) || discipline_type == /datum/discipline || ispath(discipline_type, /datum/discipline/path) || !initial(discipline_type.selectable))
		return 0
	return initial(discipline_type.max_selectable_level) || length(subtypesof(initial(discipline_type.power_type)))

/// Only an in-round lesson grants permanent dots.
/datum/preferences/proc/record_learned_discipline(discipline, level)
	learned_disciplines[discipline] = max(learned_disciplines[discipline] || 0, level)
	active_disciplines[discipline] = TRUE
	generation_disabled_disciplines -= discipline
	discipline_state_initialized = TRUE

/// Store absolute levels for spawning, but never charge a thin-blood for their permanent dots.
/datum/preferences/proc/discipline_point_cost(discipline, level)
	if(is_thin_blood_character())
		return max(0, level - (learned_disciplines[discipline] || 0))
	return level

/datum/preferences/proc/get_spent_discipline_points()
	var/spent = 0
	for(var/discipline in active_disciplines)
		spent += discipline_point_cost(discipline, discipline_levels[discipline] || 0)
	return spent

// sets the character's level in a given discipline
// if you dont put any dots in it, aka level 0, it means you don't spawn in with that discipline
/datum/preference_middleware/disciplines/proc/set_discipline_level(list/params, mob/user)
	SHOULD_NOT_SLEEP(TRUE)

	if(!isnewplayer(user) && ("[user.client.prefs.default_slot]" in user.persistent_client.joined_as_slots))
		to_chat(user, span_warning("Нельзя менять точки Дисциплин у персонажа, который уже играл в этом раунде.")) // so people dont mess up their saves
		return FALSE

	var/discipline = params["discipline"]
	var/new_level = text2num(params["level"])

	if(!istext(discipline) || isnull(new_level) || new_level < 0 || round(new_level) != new_level)
		return FALSE

	var/discipline_type = text2path(discipline)
	var/discipline_cap = get_selectable_discipline_level(discipline_type)
	if(!discipline_cap || new_level > discipline_cap)
		return FALSE
	var/splat = preferences.read_preference(/datum/preference/choiced/splats)
	var/is_ghoul = ispath(splat, /datum/splat/vampire/ghoul)
	if(!is_ghoul && !ispath(splat, /datum/splat/vampire/kindred))
		return FALSE
	var/datum/subsplat/vampire_clan/clan = get_vampire_clan(preferences.read_preference(/datum/preference/choiced/subsplat/vampire_clan))
	if(!(discipline_type in clan?.clan_disciplines) && !(discipline in preferences.discipline_levels) && !(discipline in preferences.learned_disciplines) && !(discipline in preferences.active_disciplines) && !(discipline in preferences.generation_disabled_disciplines))
		return FALSE
	var/generation = preferences.read_preference(/datum/preference/numeric/generation)
	if(preferences.is_thin_blood_character())
		var/base_level = preferences.learned_disciplines[discipline]
		if(isnull(base_level))
			to_chat(user, span_warning("Сначала изучите Дисциплину в раунде или получите её от администратора."))
			return FALSE
		if(new_level <= base_level)
			new_level = 0 // Refund only the extra dots. The learned level remains active.
	var/max_level = is_ghoul ? 1 : get_max_discipline_level(generation)
	var/trusted = preferences.has_whitelist(WHITELIST_TRUSTED)
	if(!trusted && (new_level > max_level || (new_level && preferences.learned_disciplines[discipline] > max_level)))
		to_chat(user, span_warning("Максимальный уровень этой Дисциплины для персонажа: [max_level]."))
		return FALSE

	var/immortal_age = preferences.read_preference(/datum/preference/numeric/immortal_age)
	var/list/budget_info = is_ghoul ? get_ghoul_discipline_budget() : get_discipline_point_budget(immortal_age)
	var/point_budget = budget_info["points"]
	var/old_level = preferences.discipline_levels[discipline] || 0
	var/old_cost = (discipline in preferences.active_disciplines) ? preferences.discipline_point_cost(discipline, old_level) : 0
	var/new_cost = preferences.discipline_point_cost(discipline, new_level)
	var/current_total = preferences.get_spent_discipline_points()
	var/new_total = current_total - old_cost + new_cost

	if(!trusted && new_cost > old_cost && new_total > point_budget) // Allow refunds even when over budget.
		return FALSE

	var/max_disciplines = is_ghoul ? 3 : get_max_discipline_count(generation)
	if(new_level > 0 && !preferences.has_discipline_slot(discipline, max_disciplines))
		to_chat(user, span_warning("Этот персонаж может владеть не более чем [max_disciplines] Дисциплинами."))
		return FALSE

	preferences.discipline_levels[discipline] = new_level
	preferences.discipline_state_initialized = TRUE
	if(new_level > 0)
		preferences.active_disciplines[discipline] = TRUE
	else if(!preferences.learned_disciplines[discipline])
		preferences.active_disciplines -= discipline
	preferences.generation_disabled_disciplines -= discipline
	on_disciplines_changed()

	preferences.save_character()
	return TRUE

/datum/preference_middleware/disciplines/proc/set_discipline_active(list/params, mob/user)
	SHOULD_NOT_SLEEP(TRUE)

	if(!isnewplayer(user) && ("[user.client.prefs.default_slot]" in user.persistent_client.joined_as_slots))
		to_chat(user, span_warning("Нельзя менять активные Дисциплины после появления персонажа."))
		return FALSE

	var/discipline = params["discipline"]
	var/active = text2num(params["active"])
	if(!istext(discipline) || isnull(active) || !ispath(preferences.read_preference(/datum/preference/choiced/splats), /datum/splat/vampire))
		return FALSE

	var/level = preferences.get_known_discipline_level(discipline)
	if(level <= 0)
		return FALSE

	if(!active)
		var/taught_level = preferences.learned_disciplines[discipline]
		if(taught_level && (preferences.is_thin_blood_character() || taught_level >= level))
			preferences.discipline_levels -= discipline
		preferences.active_disciplines -= discipline
		preferences.generation_disabled_disciplines -= discipline
		preferences.discipline_state_initialized = TRUE
		on_disciplines_changed()
		preferences.save_character()
		return TRUE

	if(discipline in preferences.active_disciplines)
		return TRUE
	if(preferences.is_thin_blood_character() && !(discipline in preferences.learned_disciplines))
		return FALSE
	var/is_ghoul = ispath(preferences.read_preference(/datum/preference/choiced/splats), /datum/splat/vampire/ghoul)
	var/generation = preferences.read_preference(/datum/preference/numeric/generation)
	var/max_level = is_ghoul ? 1 : get_max_discipline_level(generation)
	var/max_count = is_ghoul ? 3 : get_max_discipline_count(generation)
	var/trusted = preferences.has_whitelist(WHITELIST_TRUSTED)
	if((!trusted && level > max_level) || level > get_selectable_discipline_level(text2path(discipline)))
		to_chat(user, span_warning("Эта Дисциплина уровня [level] превышает потолок поколения: [max_level]."))
		return FALSE
	if(!trusted && (length(preferences.active_disciplines) >= max_count || !preferences.has_discipline_slot(discipline, max_count)))
		to_chat(user, span_warning("Активно может быть не более [max_count] Дисциплин."))
		return FALSE
	var/startup_level = preferences.discipline_point_cost(discipline, preferences.discipline_levels[discipline] || 0)
	if(!trusted && startup_level > 0)
		var/spent_points = preferences.get_spent_discipline_points()
		var/list/budget_info = is_ghoul ? get_ghoul_discipline_budget(length(preferences.active_disciplines) + 1) : get_discipline_point_budget(preferences.read_preference(/datum/preference/numeric/immortal_age))
		if(spent_points + startup_level > budget_info["points"])
			to_chat(user, span_warning("Для активации этой Дисциплины не хватает точек. Освобождённые точки: [budget_info["points"] - spent_points]."))
			return FALSE

	preferences.active_disciplines[discipline] = TRUE
	preferences.generation_disabled_disciplines -= discipline
	preferences.discipline_state_initialized = TRUE
	on_disciplines_changed()
	preferences.save_character()
	return TRUE

/datum/preferences/proc/get_known_discipline_level(discipline)
	var/discipline_key = "[discipline]"
	var/level = max(discipline_levels[discipline_key] || 0, learned_disciplines[discipline_key] || 0)
	return level

/// A player can open a different sheet mid-round. Only the original slot counts towards a lesson.
/datum/preferences/proc/get_known_discipline_levels(slot = null)
	var/list/allocations = discipline_levels
	var/list/lessons = learned_disciplines
	var/list/active = active_disciplines
	var/list/generation_disabled = generation_disabled_disciplines
	if(slot && slot != default_slot)
		var/list/saved_character = savefile.get_entry("character[slot]")
		allocations = saved_character?["discipline_levels"]
		lessons = saved_character?["learned_disciplines"]
		active = saved_character?["active_disciplines"]
		generation_disabled = saved_character?["generation_disabled_disciplines"]

	var/list/known = list()
	for(var/discipline in allocations)
		// Inactive starting choices remember their dots for reactivation without reserving a slot.
		if(allocations[discipline] > 0 && (isnull(active) || (discipline in active) || (discipline in generation_disabled)))
			known[discipline] = allocations[discipline]
	for(var/discipline in lessons)
		if(!isnull(lessons[discipline]))
			known[discipline] = max(known[discipline] || 0, lessons[discipline])
	return known

/datum/preferences/proc/get_known_discipline_count()
	return length(get_known_discipline_levels())

/datum/preferences/proc/has_discipline_slot(discipline, max_count)
	if(has_whitelist(WHITELIST_TRUSTED))
		return TRUE
	var/list/stored = get_known_discipline_levels()
	return (discipline in stored) || length(stored) < max_count

/// Preserve real lessons first, then clan powers, then rare powers. Ties follow save order.
/datum/preferences/proc/prioritized_disciplines(list/known, list/clan_keys)
	var/list/lessons = list()
	var/list/native = list()
	var/list/rare = list()
	var/list/other = list()
	for(var/key in known)
		if(learned_disciplines[key] > 0)
			lessons += key
		else if(key in clan_keys)
			native += key
		else if(text2path(key) in GLOB.rare_discipline_types)
			rare += key
		else
			other += key
	return lessons + native + rare + other

/// Normal generation changes keep disabled levels for later. On losing Trusted,
/// also refund any starting dots above the available budget, never a lesson.
/datum/preferences/proc/reconcile_disciplines_for_generation(generation, restore_limits = FALSE)
	var/trusted = has_whitelist(WHITELIST_TRUSTED)
	var/is_ghoul = ispath(read_preference(/datum/preference/choiced/splats), /datum/splat/vampire/ghoul)
	var/max_level = is_ghoul ? 1 : get_max_discipline_level(generation)
	var/max_count = is_ghoul ? 3 : get_max_discipline_count(generation)
	var/changed = FALSE
	var/list/known = get_known_discipline_levels()
	if(!trusted && (length(known) > max_count || restore_limits))
		var/list/clan_keys = list()
		var/datum/subsplat/vampire_clan/clan = is_thin_blood_character() ? null : get_vampire_clan(read_preference(/datum/preference/choiced/subsplat/vampire_clan))
		for(var/clan_type in clan?.clan_disciplines)
			clan_keys += "[clan_type]"
		var/list/budget = is_ghoul ? get_ghoul_discipline_budget() : get_discipline_point_budget(read_preference(/datum/preference/numeric/immortal_age))
		var/remaining = budget["points"]
		var/list/kept = list()
		for(var/key in prioritized_disciplines(known, clan_keys))
			kept[key] = known[key]
			var/overflow = length(kept) > max_count
			// Native rare lessons may legitimately exceed the usual rarity limit.
			if(restore_limits && !overflow && !learned_disciplines[key] && !(key in clan_keys))
				var/list/check = validate_discipline_sheet(kept, clan_keys, maximum_disciplines = max_count)
				overflow = !check["valid"]
			if(overflow)
				kept -= key
				discipline_levels -= key
				learned_disciplines -= key
				active_disciplines -= key
				generation_disabled_disciplines -= key
				changed = TRUE
				continue
			if(!restore_limits || !(key in active_disciplines) || !discipline_levels[key])
				continue
			var/base = is_thin_blood_character() ? (learned_disciplines[key] || 0) : 0
			var/allowed = min(max_level, remaining + base)
			if(discipline_levels[key] > allowed)
				discipline_levels[key] = allowed
				changed = TRUE
			remaining -= discipline_point_cost(key, discipline_levels[key])

	for(var/key in active_disciplines.Copy())
		var/level = get_known_discipline_level(key)
		if(!level)
			active_disciplines -= key
		else if(!trusted && level > max_level)
			active_disciplines -= key
			generation_disabled_disciplines[key] = TRUE

	for(var/key in generation_disabled_disciplines.Copy())
		var/level = get_known_discipline_level(key)
		if(level && !trusted && level > max_level)
			continue
		if(level)
			active_disciplines[key] = TRUE
		generation_disabled_disciplines -= key

	if(changed)
		save_character()
	return active_disciplines

/// Reset only after an accepted change in the character editor. Loading a slot, editing
/// generation and recalculating the automatic Caitiff clan are not identity changes.
/datum/preferences/update_preference(datum/preference/preference, preference_value)
	if(!istype(preference, /datum/preference/choiced/splats) && !istype(preference, /datum/preference/choiced/subsplat/vampire_clan))
		return ..()
	var/datum/preference/choiced/choice = preference
	if(!(preference_value in choice.get_choices_serialized()))
		return FALSE
	if(parent?.mob && !isnewplayer(parent.mob) && ("[default_slot]" in parent.mob.persistent_client?.joined_as_slots))
		return FALSE
	var/old_value = read_preference(preference.type)
	. = ..()
	if(!. || old_value == read_preference(preference.type))
		return
	discipline_levels = list()
	learned_disciplines = list()
	active_disciplines = list()
	generation_disabled_disciplines = list()
	discipline_state_initialized = TRUE
	var/datum/preference_middleware/disciplines/editor = locate() in middleware
	editor.on_disciplines_changed()
	save_character()

/// Drops quirks the new discipline sheet no longer qualifies for and refreshes the quirk menu.
/datum/preference_middleware/disciplines/proc/on_disciplines_changed()
	preferences.validate_quirks()
	var/datum/preference_middleware/quirks/quirk_middleware = locate() in preferences.middleware
	quirk_middleware?.tainted = TRUE

/datum/preferences/apply_prefs_to(mob/living/carbon/human/character, icon_updates = TRUE, list/do_not_apply)
	if(!isnull(character))
		RegisterSignal(character, COMSIG_HUMAN_PREFS_APPLIED, PROC_REF(on_prefs_applied_disciplines), override = TRUE)
	. = ..()

/datum/preferences/proc/on_prefs_applied_disciplines(mob/living/carbon/human/character)
	SIGNAL_HANDLER
	UnregisterSignal(character, COMSIG_HUMAN_PREFS_APPLIED)

	if(isdummy(character))
		return

	var/datum/splat/vampire/vampire_splat = get_splat_with_discipline(character)

	if(!vampire_splat)
		return

	reconcile_disciplines_for_generation(character.get_generation())
	var/has_any = length(active_disciplines) > 0

	if(!has_any && !discipline_state_initialized)
		var/datum/subsplat/vampire_clan/clan = character.get_clan()
		if(clan)
			var/default_count = min(3, character.get_discipline_count_limit(), length(clan.clan_disciplines))
			var/assigned_count = 0
			for(var/disc_type in clan.clan_disciplines)
				if(assigned_count >= default_count)
					break
				if(!ispath(disc_type, /datum/discipline))
					continue
				discipline_levels["[disc_type]"] = 1
				active_disciplines["[disc_type]"] = TRUE
				var/result = character.change_st_power_level(disc_type, 1)
				if(!result)
					character.give_st_power(disc_type, 1)
				assigned_count++
		discipline_state_initialized = TRUE
		save_character()
	else
		for(var/disc_path in active_disciplines)
			var/discipline = text2path(disc_path)
			if(!discipline)
				continue
			var/level = max(discipline_levels[disc_path] || 0, learned_disciplines[disc_path] || 0)
			if(!level)
				continue
			var/result = character.change_st_power_level(discipline, level)
			if(!result)
				character.give_st_power(discipline, level) // load em up

	//SSticker.OnRoundend(CALLBACK(src, PROC_REF(save_disciplines), character))

/datum/preferences/proc/save_disciplines(mob/living/carbon/human/character)
	if(QDELETED(character))
		return

	var/datum/splat/vampire/vampire_splat = get_splat_with_discipline(character)
	if(!vampire_splat)
		return

	var/changed = FALSE
	for(var/datum/action/discipline/disc_action as anything in vampire_splat.powers)
		var/datum/discipline/disc = disc_action.discipline
		if(!disc?.selectable)
			continue
		if(ispath(disc.type, /datum/discipline/path))
			continue
		var/disc_key = "[disc.type]"
		var/in_game_level = disc.level
		var/prefs_level = discipline_levels[disc_key] || 0
		if(in_game_level > prefs_level)
			if(disc_key in learned_disciplines)
				learned_disciplines[disc_key] = max(in_game_level, learned_disciplines[disc_key])
			else
				discipline_levels[disc_key] = in_game_level
			active_disciplines[disc_key] = TRUE
			discipline_state_initialized = TRUE
			changed = TRUE

	if(changed)
		save_character()

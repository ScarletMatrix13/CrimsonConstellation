GLOBAL_LIST_INIT(bloodpool_by_gen, list(
	0, // 1st (unlimited)
	0, // 2nd (unlimited)
	0, // 3rd (unbounded, but blood still has to be gathered)
	50, // 4th (Methuselahs)
	40, // 5th
	30, // 6th (Elders)
	20, // 7th
	15, // 8th
	14, // 9th (Ancillae)
	13, // 10th
	12, // 11th (Neonates)
	11, // 12th
	10, // 13th
	10, // 14th (Thin-Blooded)
	10, // 15th
	10 // 16th
))

GLOBAL_LIST_INIT(vitae_spending_rate_by_gen, list(
	10, // 1st (Caine, speculative)
	10, // 2nd (2nd Generation, speculative)
	10, // 3rd (Antediluvians, speculative)
	10, // 4th (Methuselahs)
	8, // 5th
	6, // 6th (Elders)
	4, // 7th
	3, // 8th
	2, // 9th (Ancillae)
	1, // 10th
	1, // 11th (Neonates)
	1, // 12th
	1, // 13th
	1, // 14th (Thin-Blooded)
	1, // 15th
	1 // 16th
))

/**
 * Get the maximum bloodpool for the given Kindred Generation as per V20 p. 270
 *
 * Arguments:
 * * gen - Generation to check
 */
/proc/get_max_bloodpool(gen)
	gen = clamp(gen, 1, length(GLOB.bloodpool_by_gen))
	return GLOB.bloodpool_by_gen[gen]

/**
 * Get the vitae spending rate for the given Kindred Generation as per V20 p. 270
 *
 * Arguments:
 * * gen - Generation to check
 */
/proc/get_vitae_spending_rate(gen)
	gen = clamp(gen, 1, length(GLOB.vitae_spending_rate_by_gen))
	return GLOB.vitae_spending_rate_by_gen[gen]

/// Return the maximum permanent Discipline level allowed by Generation.
/proc/get_max_discipline_level(gen)
	switch(gen)
		if(-INFINITY to 2)
			return 10
		if(3)
			return 10
		if(4)
			return 9
		if(5)
			return 8
		if(6)
			return 7
		if(7)
			return 6
		if(8 to 13)
			return 5
		if(14)
			return 4
		if(15)
			return 3
	return 2

/// The number of distinct learned Disciplines allowed by Generation.
/proc/get_max_discipline_count(gen)
	return get_max_discipline_level(gen)

/mob/living/proc/get_discipline_level_limit()
	if(get_ghoul_splat(src))
		return 1
	return get_max_discipline_level(get_generation())

/mob/living/proc/get_discipline_count_limit()
	if(get_ghoul_splat(src))
		return 3
	return get_max_discipline_count(get_generation())

/// How much blood can be spent on supernatural effects in one use.
/proc/get_usable_blood_per_use(gen)
	switch(gen)
		if(16)
			return 4
		if(15)
			return 6
		if(1 to 3)
			return get_vitae_spending_rate(gen)
	return get_max_bloodpool(gen)

/// Return the blood that can currently be spent on supernatural effects.
/mob/living/proc/get_spendable_blood_pool()
	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(src)
	if(!kindred)
		return bloodpool
	if(has_inexhaustible_bloodpool(kindred.generation))
		return get_usable_blood_per_use(kindred.generation)
	return min(bloodpool, get_usable_blood_per_use(kindred.generation), max(bloodpool - get_inactive_blood_reserve(kindred.generation), 0))

/// Return a safe blood-pool fraction for HUD and diagnostics.
/mob/living/proc/get_bloodpool_fraction()
	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(src)
	if(kindred && has_inexhaustible_bloodpool(kindred.generation))
		return 1
	if(maxbloodpool <= 0)
		return bloodpool > 0 ? 1 : 0
	return clamp(bloodpool / maxbloodpool, 0, 1)

/// Blood needed to keep a Thin-Blood's body functioning, rather than fuel powers.
/proc/get_inactive_blood_reserve(gen)
	switch(gen)
		if(16)
			return 6
		if(15)
			return 4
	return 0

/// Whether the Generation stores an effectively unbounded amount of blood.
/proc/has_unbounded_bloodpool(gen)
	return gen <= 3

/// Whether the Generation has effectively inexhaustible blood.
/proc/has_inexhaustible_bloodpool(gen)
	return gen <= 2

/// The canonical social/lore label for a Generation.
/proc/get_generation_title(gen)
	switch(gen)
		if(1)
			return "Каин"
		if(2)
			return "Дети Каина"
		if(3)
			return "Допотопный"
		if(4 to 5)
			return "Мафусаил"
		if(6 to 8)
			return "Старейшина"
		if(9 to 10)
			return "Служитель"
		if(11 to 13)
			return "Неонат"
		if(14 to 16)
			return "Слабокровный"
	return "Сородич"

/// Return UI metadata for Generation selection and Discipline validation.
/proc/get_generation_info(gen)
	var/list/info = list()
	info["generation"] = gen
	info["title"] = get_generation_title(gen)
	info["discipline_cap"] = get_max_discipline_level(gen)
	info["discipline_count_cap"] = get_max_discipline_count(gen)
	info["usable_blood"] = get_usable_blood_per_use(gen)
	info["thin_blood"] = gen >= 15
	info["max_age"] = get_max_immortal_age_for_generation(gen)
	if(has_inexhaustible_bloodpool(gen))
		info["blood_pool"] = "∞"
	else if(has_unbounded_bloodpool(gen))
		info["blood_pool"] = "без ограничений"
	else
		info["blood_pool"] = "[get_max_bloodpool(gen)]"
	switch(gen)
		if(16)
			info["description"] = "16-е поколение. Слабокровный по природе не наследует клан и не получает его клановые Дисциплины: он считается Каитиффом. Его кровь почти человеческая, потому для сверхъестественных действий доступно только 4 пункта из общего запаса 10. Он плохо сопротивляется солнечному свету, может питаться человеческой едой и практически не способен к полноценному Становлению. Потолок Дисциплины и число разных изученных Дисциплин равны 2."
		if(15)
			info["description"] = "15-е поколение. Этот Слабокровный также не наследует клан и считается Каитиффом. Из 10 пунктов крови только 6 можно использовать для Дисциплин, лечения и усиления тела. Он может есть человеческую пищу, переносит солнце тяжело, но слабее обычных Сородичей, и способен совершить Становление только при крайне малой вероятности успеха. Потолок одной Дисциплины и число разных Дисциплин равны 3."
		if(14)
			info["description"] = "14-е поколение. Вампир с сильно истончённой кровью, стоящий на границе между обычными Сородичами и Слабокровными. Ему доступны до 4 точек в одной Дисциплине и не более 4 разных изученных Дисциплин. Возраст после Становления может быть различным; поколение определяет силу крови, но не социальный статус."
		if(11 to 13)
			info["description"] = "[gen]-е поколение относится к последним обычным поколениям кровной линии. Потолок одной Дисциплины и число разных изученных Дисциплин равны 5. Звание «неонат», «анцилла» или «старейшина» определяется возрастом после Становления, а не номером поколения."
		if(9 to 10)
			info["description"] = "[gen]-е поколение имеет крепкую по сравнению с молодыми Сородичами кровь. Потолок Дисциплины и число разных изученных Дисциплин равны 5. Социальное положение зависит от реального опыта: даже Сородич этого поколения может оставаться птенцом, если его Становление произошло недавно."
		if(6 to 8)
			info["description"] = "[gen]-е поколение входит в число сильных линий крови. Максимум одной Дисциплины составляет [get_max_discipline_level(gen)], столько же разных Дисциплин можно изучить. Это не делает молодого обращённого автоматически старейшиной: возраст и статус определяются временем после Становления."
		if(4 to 5)
			info["description"] = "Мафусаилы 4–5-го поколения — древние линии крови, связанные с многотысячелетней историей Каинитов. Пределы [gen]-го поколения: до [get_max_discipline_level(gen)] точек в одной Дисциплине и не более стольких разных Дисциплин. Возраст персонажа всё равно выбирается отдельно и определяет его опытный титул."
		if(3)
			info["description"] = "3-е поколение — Допотопные, патриархи, связанные с происхождением основных кланов и Джихадом. Им доступен легендарный предел до 10 точек в одной Дисциплине и до 10 разных Дисциплин. Их кровь хранится без верхнего предела, но не появляется сама и должна восполняться."
		if(2)
			info["description"] = "2-е поколение — Дети Каина: Енох, Ирад и Зилла. Это мифические вампиры Первого Города, обращённые самим Каином. Обычный предел Дисциплин к ним не применяется; поколение доступно только администратору."
		if(1)
			info["description"] = "1-е поколение — Каин, мифический первый вампир, проклятый за убийство Авеля. Обычный предел развития к нему не применяется, а значения его легендарных сил задаёт администратор."
	return info

/**
 * Get the mob's Generation if they're a Kindred, or their effective Generation
 * if they're a Ghoul or some other splat.
 */
/mob/living/proc/get_generation()
	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(src)
	if (!kindred)
		return get_ghoul_splat(src) ? GHOUL_GENERATION : HUMAN_GENERATION

	return kindred.generation

/**
 * Set the Kindred's Generation and update bloodpool size and vitae spending
 * rates appropriately.
 */
/datum/splat/vampire/kindred/proc/set_generation(generation = DEFAULT_GENERATION)
	src.generation = generation

	update_bloodpool_size()

	update_vitae_spending_rate()
	update_thin_blood_traits()
	var/mob/living/carbon/human/human_owner = astype(owner)
	human_owner?.reconcile_discipline_powers()

/datum/splat/vampire/kindred/proc/update_thin_blood_traits()
	PRIVATE_PROC(TRUE)
	if(generation >= 15)
		ADD_TRAIT(owner, TRAIT_EAT_FOOD, "thin_blood_generation")
	else
		REMOVE_TRAIT(owner, TRAIT_EAT_FOOD, "thin_blood_generation")

/mob/living/carbon/human/proc/reconcile_discipline_powers()
	var/datum/splat/vampire/vampire = get_splat_with_discipline(src)
	if(!vampire)
		return
	var/generation = get_generation()
	var/max_level = get_max_discipline_level(generation)
	var/max_count = get_max_discipline_count(generation)
	var/active_count = 0
	if(length(vampire.powers))
		for(var/datum/action/discipline/action as anything in vampire.powers.Copy())
			var/datum/discipline/discipline = action.discipline
			if(!discipline?.selectable || ispath(discipline.type, /datum/discipline/path))
				continue
			active_count++
			if(discipline.level > max_level || active_count > max_count)
				remove_st_power(discipline.type)

	var/datum/preferences/preferences = client?.prefs
	if(!preferences?.discipline_state_initialized)
		return
	active_count = 0
	for(var/datum/action/discipline/current_action as anything in vampire.powers)
		if(current_action.discipline?.selectable && !ispath(current_action.discipline.type, /datum/discipline/path))
			active_count++
	for(var/discipline_key in preferences.active_disciplines)
		var/discipline_type = text2path(discipline_key)
		var/discipline_level = preferences.get_known_discipline_level(discipline_key)
		if(!ispath(discipline_type, /datum/discipline) || discipline_level <= 0 || discipline_level > max_level)
			continue
		if(!vampire.get_power(discipline_type))
			if(active_count >= max_count)
				continue
			give_st_power(discipline_type, discipline_level)
			active_count++
		else
			change_st_power_level(discipline_type, discipline_level)

/**
 * Internal proc to update bloodpool size on Generation change.
 */
/datum/splat/vampire/kindred/proc/update_bloodpool_size()
	PRIVATE_PROC(TRUE)

	var/was_full = (owner.bloodpool >= owner.maxbloodpool)

	owner.maxbloodpool = get_max_bloodpool(generation)
	if(has_inexhaustible_bloodpool(generation))
		owner.bloodpool = max(owner.bloodpool, 1)
	else if(has_unbounded_bloodpool(generation))
		owner.bloodpool = max(owner.bloodpool, 0)
	else if(was_full)
		owner.bloodpool = owner.maxbloodpool
	else
		owner.bloodpool = clamp(owner.bloodpool, 0, owner.maxbloodpool)
	owner.update_blood_hud()

/**
 * Internal proc to update vitae spending rate and its related abilities on
 * Generation change.
 */
/datum/splat/vampire/kindred/proc/update_vitae_spending_rate()
	PRIVATE_PROC(TRUE)

	vitae_spending_rate = get_vitae_spending_rate(generation)
	owner.change_st_power_level(/datum/discipline/bloodheal, vitae_spending_rate)

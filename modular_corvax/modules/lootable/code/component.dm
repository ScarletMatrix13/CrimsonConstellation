GLOBAL_LIST_INIT(lootable_components, list())

/datum/component/lootable
	var/active = FALSE
	var/list/datum/loot_tier/loot_table
	var/searching = FALSE
	var/search_time = 8 SECONDS
	var/difficulty = 7

/datum/component/lootable/Initialize(list/loot_table, search_time = 8 SECONDS, difficulty = 7)
	if(!isobj(parent) || !islist(loot_table) || !length(loot_table))
		return COMPONENT_INCOMPATIBLE
	for(var/entry in loot_table)
		if(!istype(entry, /datum/loot_tier))
			CRASH("lootable: ожидался /datum/loot_tier, получено [entry]")
	src.loot_table = sort_list(loot_table, /proc/cmp_loot_tier_min)
	src.search_time = search_time
	src.difficulty = difficulty
	GLOB.lootable_components += src
	RegisterSignal(parent, COMSIG_ATOM_ATTACK_HAND, PROC_REF(on_attack_hand))

/datum/component/lootable/Destroy(force)
	GLOB.lootable_components -= src
	return ..()

/datum/component/lootable/proc/on_attack_hand(datum/source, mob/living/user, list/modifiers)
	SIGNAL_HANDLER
	if(!isliving(user) || QDELETED(src) || QDELETED(parent))
		return
	INVOKE_ASYNC(src, PROC_REF(try_search), user)
	return COMPONENT_CANCEL_ATTACK_CHAIN

/datum/component/lootable/proc/try_search(mob/living/user)
	if(searching)
		to_chat(user, span_warning("Вы уже что-то обыскиваете."))
		return
	if(user.combat_mode)
		return
	searching = TRUE
	to_chat(user, span_notice("Вы начинаете обыскивать [parent.declent_ru(ACCUSATIVE)]..."))
	if(!do_after(user, search_time, target = parent))
		to_chat(user, span_warning("Вы прерываете поиск."))
		searching = FALSE
		return
	searching = FALSE
	resolve_search(user)

/datum/component/lootable/proc/resolve_search(mob/living/user)
	if(!active)
		to_chat(user, span_notice("В данный момент здесь нет ничего интересного для вас."))
		return

	var/result = SSroll.storyteller_roll_datum(user, roll_datum = /datum/storyteller_roll/loot_search, difficulty = src.difficulty)

	if(result < 0)
		active = FALSE
		to_chat(user, span_warning("Вы находите что-то ценное, но от неаккуратности ломаете это! Здесь больше нечего искать."))
		return

	if(result == 0)
		to_chat(user, span_notice("Вы ничего не находите, несмотря на все старания, возможно стоит поискать получше."))
		return

	var/datum/loot_tier/matched
	for(var/datum/loot_tier/tier in loot_table)
		if(tier.matches(result))
			matched = tier
			break

	if(!matched)
		to_chat(user, span_notice("Вы находите какую-то мелочь, но она бесполезна."))
		stack_trace("lootable: результат [result] не попал ни в один тир у [parent]")
		return

	var/loot_path = pick(matched.loot)
	new loot_path(get_turf(parent))
	user.log_message("found [loot_path] searching [parent]", LOG_GAME)

	active = FALSE
	to_chat(user, span_green("Вы успешно находите что-то ценное!"))

/// Both slot menus must keep the active slot while its character is in the round.
/datum/preferences/proc/can_change_character_slot(mob/user)
	if(isnewplayer(user) || !("[default_slot]" in user.persistent_client.joined_as_slots))
		return TRUE
	if(check_rights_for(user.client, R_ADMIN))
		to_chat(user, span_warning("При смене слота в раунде данные могут сохраниться не у того персонажа."))
		return TRUE
	to_chat(user, span_warning("Пока вы в игре за этого персонажа, менять слот нельзя. Вернитесь в лобби, чтобы выбрать другого."))
	return FALSE

/// Why the loaded sheet cannot enter the round, or null if it can.
/// Does not sleep: the roundstart spawn loop calls it for every player.
/datum/preferences/proc/get_join_problem()
	var/datum/st_stat/freebie/budget = preference_storyteller_stats[STAT_FREEBIE_POINTS]
	if(budget && budget.get_points() < 0)
		return "Нельзя войти в игру с отрицательным числом свободных пунктов! Исправьте настройки персонажа."
	return get_discipline_overspend_problem()

/// Why the discipline dots exceed the budget of the sheet, or null. Same rule as the ready button.
/datum/preferences/proc/get_discipline_overspend_problem()
	var/splat = read_preference(/datum/preference/choiced/splats)
	var/is_ghoul = ispath(splat, /datum/splat/vampire/ghoul)
	if(!is_ghoul && !ispath(splat, /datum/splat/vampire/kindred))
		return null
	if(!is_ghoul && (has_unlimited_disciplines(splat) || read_preference(/datum/preference/toggle/diablerist)))
		return null
	var/spent = get_spent_discipline_points()
	var/list/budget_info = is_ghoul ? get_ghoul_discipline_budget(length(active_disciplines)) : get_discipline_point_budget(read_preference(/datum/preference/numeric/immortal_age))
	var/budget = budget_info["points"]
	if(spent <= budget)
		return null
	return "На Дисциплины потрачено пунктов: [spent], а вашему персонажу доступно только [budget]! Исправьте настройки персонажа, прежде чем входить в игру."

/// Show why the active sheet cannot join. Returns TRUE if it can.
/mob/dead/new_player/proc/check_sheet_can_join()
	var/problem = client?.prefs?.get_join_problem()
	if(!problem)
		return TRUE
	tgui_alert(src, problem, "О нет!")
	return FALSE

/// Every latejoin path ends here, including the fallback job list that skips the latejoin menu.
/mob/dead/new_player/AttemptLateSpawn(rank)
	if(!check_sheet_can_join())
		return FALSE
	return ..()

/// Send a player whose sheet may not spawn back to the lobby and free the job they held.
/// The round start cannot wait for a window, so the reason goes to chat.
/mob/dead/new_player/proc/reject_spawn(reason)
	SSjob.FreeRole(src)
	mind.set_assigned_role(SSjob.get_job_type(/datum/job/unassigned))
	// Round start lists the player before the body exists. A latejoin entry is from an earlier body.
	if(!mind.late_joiner)
		GLOB.joined_player_list -= ckey
	spawning = FALSE
	unready()
	to_chat(src, span_userdanger(reason))

/datum/preference_middleware/disciplines
	var/static/list/protected_preferences = list("splats", "vampire_clan", "generation", "immortal_age")

/datum/preference_middleware/disciplines/pre_set_preference(mob/user, preference, value)
	if(!(preference in protected_preferences))
		return FALSE
	if(!isnewplayer(user) && ("[preferences.default_slot]" in user.persistent_client.joined_as_slots))
		to_chat(user, span_warning("Этот персонаж уже играл в этом раунде, его сплат, клан, поколение и возраст сейчас менять нельзя."))
		return TRUE
	return FALSE

/// Random writes skip the reset above and reroll for every body and preview.
/// The saved clan could then differ from the body, and old dots and quirks would stay.
/datum/preferences/should_randomize(datum/preference/preference, is_antag)
	var/datum/preference_middleware/disciplines/sheet = locate() in middleware
	if(preference.savefile_key in sheet?.protected_preferences)
		return FALSE
	return ..()

/// Points to add to the balance when a quirk is removed automatically. Flaws have a negative price.
/// Loading passes refund_merits = FALSE: an old save can hold a merit that was never paid for.
/datum/preferences/proc/removed_quirk_cost(quirk_name, refund_merits)
	var/price = SSquirks.quirk_points[quirk_name]
	return refund_merits ? price : min(price, 0)

/// The load filter drops duplicate and conflicting quirks, but the saved balance still counts them.
/// Take back the points of dropped flaws. Dropped merits are not refunded.
/datum/preferences/proc/settle_dropped_quirks(list/dropped)
	var/list/known_quirks = SSquirks.get_quirks()
	var/cost = 0
	var/list/names = list()
	for(var/quirk_name in dropped)
		var/datum/quirk/quirk_type = known_quirks[quirk_name]
		// A quirk deleted from the game has no price to settle.
		if(!quirk_type)
			continue
		cost += removed_quirk_cost(quirk_name, FALSE)
		var/datum/quirk/prototype = SSquirks.quirk_prototypes[quirk_type]
		names |= prototype.get_display_name()
	if(!length(names))
		return
	var/datum/st_stat/freebie/budget = preference_storyteller_stats[STAT_FREEBIE_POINTS]
	budget?.increase_points(cost)
	to_chat(parent, boxed_message(span_greentext("Следующие черты несовместимы с другими чертами персонажа и сняты:\n[names.Join("\n")]")))

/// Older sheets saved the total paid, but not which categories can refund it.
/// Only infer the split if it matches the saved total. Never change scores or available points.
/datum/preferences/proc/restore_refund_categories()
	var/datum/st_stat/freebie/budget = preference_storyteller_stats[STAT_FREEBIE_POINTS]
	if(!budget || budget.freebie_cost_spent <= 0)
		return

	var/list/bought_by_pool = list()
	for(var/stat_type in preference_storyteller_stats)
		var/datum/st_stat/stat = preference_storyteller_stats[stat_type]
		if(stat.type == stat.abstract_type)
			// A category with a recorded cost already uses the new accounting.
			if(stat != budget && stat.freebie_cost_spent)
				return
			continue
		if(!stat.editable)
			continue
		var/bought = stat.get_pure_score() - stat.starting_score
		if(bought > 0)
			bought_by_pool[stat.abstract_type] += bought

	var/total = 0
	for(var/pool_type in bought_by_pool)
		var/datum/st_stat/pool = preference_storyteller_stats[pool_type]
		// A save older than the category has no pool to refund into.
		if(!pool)
			return
		var/paid_dots = max(0, bought_by_pool[pool_type] - pool.starting_points())
		var/cost = paid_dots * pool.freebie_point_cost
		bought_by_pool[pool_type] = cost
		total += cost

	if(total != budget.freebie_cost_spent)
		return
	for(var/pool_type in bought_by_pool)
		var/datum/st_stat/pool = preference_storyteller_stats[pool_type]
		pool.freebie_cost_spent = bought_by_pool[pool_type]

/// Restore the unspent points of a saved sheet. Category pools cannot be negative.
/datum/st_stat/proc/load_points(amount)
	set_points(amount)

/// An automatically removed flaw can leave a debt. set_points would clear it on every reload.
/datum/st_stat/freebie/load_points(amount)
	points = amount || 0

/// The original category allowance is separate from the saved unspent points.
/datum/st_stat/proc/starting_points()
	return initial(points)

/// Admins compare the sheet a character joined with against later rolls.
/// Roundstart bodies are fully set up before the key moves in, latejoin ones get quirks after it.
/mob/dead/new_player/transfer_character()
	. = ..()
	var/mob/living/body = .
	if(!istype(body))
		return
	if(ishuman(body) && body.mind?.late_joiner)
		body.RegisterSignal(body, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED, TYPE_PROC_REF(/mob/living, on_joined_setup_finished))
		return
	body.log_joined_sheet()

/mob/living/proc/on_joined_setup_finished(datum/source)
	SIGNAL_HANDLER
	UnregisterSignal(src, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)
	log_joined_sheet()

/mob/living/proc/log_joined_sheet()
	var/list/parts = list()
	var/datum/st_stat/budget = LAZYACCESS(storyteller_stats, STAT_FREEBIE_POINTS)
	if(budget)
		parts += "free points [budget.get_points()]"
	parts += get_sheet_score_text()

	var/list/splat_names = list()
	for(var/datum/splat/splat as anything in splats)
		splat_names += splat.name
	if(length(splat_names))
		parts += "splats: [splat_names.Join(", ")]"

	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(src)
	if(kindred)
		var/mob/living/carbon/carbon_self = src
		var/age_text = istype(carbon_self) ? ", age [carbon_self.chronological_age]" : ""
		parts += "clan [kindred.clan?.name || "none"], generation [kindred.generation][age_text]"

	var/datum/splat/vampire/vampire = get_splat_with_discipline(src)
	if(vampire)
		var/list/discipline_text = list()
		var/list/active_disciplines = vampire.get_active_disciplines() // its RETURN_TYPE says datum but it returns a list
		for(var/datum/discipline/discipline as anything in active_disciplines)
			discipline_text += "[discipline.name] [discipline.level]"
		parts += "disciplines: [length(discipline_text) ? discipline_text.Join(", ") : "none"]"

	var/list/merits = list()
	var/list/flaws = list()
	for(var/datum/quirk/quirk as anything in quirks)
		if(quirk.value < 0)
			flaws += quirk.name
		else
			merits += quirk.name
	parts += "merits: [length(merits) ? merits.Join(", ") : "none"]"
	parts += "flaws: [length(flaws) ? flaws.Join(", ") : "none"]"

	log_message("joined with sheet: [parts.Join("; ")]", LOG_STATS)

/// Non-zero dots grouped by category, with the category total first.
/mob/living/proc/get_sheet_score_text()
	var/list/dots_by_category = list()
	var/list/totals = list()
	for(var/stat_path in storyteller_stats)
		var/datum/st_stat/stat = storyteller_stats[stat_path]
		if(stat.type == stat.abstract_type)
			continue
		var/score = stat.get_pure_score()
		if(!score)
			continue
		LAZYADD(dots_by_category[stat.category], "[stat.name] [score]")
		totals[stat.category] += score
	var/list/category_text = list()
	for(var/category in dots_by_category)
		var/list/dots = dots_by_category[category]
		category_text += "[category] [totals[category]] ([dots.Join(", ")])"
	return category_text

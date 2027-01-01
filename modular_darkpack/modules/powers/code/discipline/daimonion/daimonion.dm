/datum/discipline/daimonion
	name = "Демонизм"
	desc = {"Черпайте силу у демонов и у самой преисподней. Исподволь управляйте людьми, а когда придётся, призывайте пламя и защищайте себя.
● Запах греха: Восприятие + Эмпатия против Самоконтроля цели (сложность 4)
●● Низменный страх: Смекалка + Запугивание против Смелости цели (сложность 4)
●●● Всесожжение: без проверки
●●●● Психоматия: отбрасывает цель, но после "Запаха греха" цель бросает наименьшую Добродетель (сложность 6)
●●●●● Осуждение: Интеллект + Оккультизм против Воли цели"}
	id = DISCIPLINE_DAIMONION
	action_type = /datum/action/discipline/daimonion
	icon_state = "daimonion"
	clan_restricted = TRUE
	power_type = /datum/discipline_power/daimonion
	signature_clan = VAMPIRE_CLAN_BAALI
	max_selectable_level = 5 	// CRIMSON GRID ADD END: DARK THAUMATURGY

// CRIMSON GRID ADD: DARK THAUMATURGY 2
/datum/discipline/daimonion/post_gain()
	. = ..()
	var/datum/action/ritual_drawing/dark_thaumaturgy/dark_thaumaturgy = new()
	dark_thaumaturgy.Grant(owner)
	dark_thaumaturgy.level = level
// CRIMSON GRID ADD END: DARK THAUMATURGY 2

/datum/discipline_power/daimonion
	name = "Daimonion power name"
	desc = "Daimonion power description"

	activate_sound = 'modular_darkpack/modules/deprecated/sounds/protean_activate.ogg'
	deactivate_sound = 'modular_darkpack/modules/deprecated/sounds/protean_deactivate.ogg'
	var/theirpower = 0	// CORVAX EDIT

//SENSE THE SIN
/datum/discipline_power/daimonion/sense_the_sin
	name = "Запах греха"
	desc = "Почуйте грехи и жестокости своей жертвы."

	target_type = TARGET_HUMAN
	range = 7
	level = 1
	vitae_cost = 0
	frenzy_usable = FALSE

	ttrpg_sources = list(
		//Percetion + Empathy vs Self Control OR Instinct + 4.
		//Needing 2 successes to see Clans come from the success requirements to see "central derangement or formative trauma from the subject's past",
		//which we interpret at their Splat & Clan here.
		/datum/source_book/vtm20 = 445,
		//Humanity 9+ making you appear human is made up, technically you are being so human that you are fooling demons.
		/datum/source_book/homebrew = WE_MADE_IT_UP,
	)

	cancelable = TRUE
	var/successes
	var/list/sensed_targets = list()

/datum/storyteller_roll/sense_the_sin
	bumper_text = "запах греха"
	applicable_stats = list(STAT_PERCEPTION, STAT_EMPATHY)
	roll_output_type = ROLL_FLAG_ROLLER

/datum/discipline_power/daimonion/sense_the_sin/pre_activation_checks(mob/living/target)
	successes = SSroll.storyteller_roll_datum(
		owner,
		target,
		roll_datum = /datum/storyteller_roll/sense_the_sin,
		difficulty = (max(target.st_get_stat(STAT_SELF_CONTROL), target.st_get_stat(STAT_INSTINCT)) + 4),
		numerical = TRUE,
	)
	if(successes <= 0)
		return FALSE
	return TRUE

///How many successes you need to see Splat information.
#define SUCCESS_REQUIREMENT_SPLAT 3

/datum/discipline_power/daimonion/sense_the_sin/activate(mob/living/carbon/human/target)
	. = ..()
	if(!.)
		return FALSE
	sensed_targets |= WEAKREF(target)
	if(HAS_TRAIT(target, TRAIT_TRUE_FAITH))	// CORVAX EDIT
		to_chat(owner, span_phobia("Аура цели обладает ослепительным, обжигающим сиянием. Перед вами непроницаемая стена веры."))
		owner.emote("scream")
		owner.flash_act(affect_silicon = 1)
		owner.Paralyze(max(10/max(1, range), 5))
	if(target.st_get_stat(STAT_CHARISMA) <= 2)
		to_chat(owner, span_notice("Ни обаянием, ни влиянием цель не блещет."))
	if(target.st_get_stat(STAT_PERMANENT_WILLPOWER) <= 2)
		to_chat(owner, span_notice("Воля цели слаба."))
	if(target.st_get_stat(STAT_STRENGTH) <= 2)
		to_chat(owner, span_notice("Тело цели слабо и немощно."))
	if(target.st_get_stat(STAT_DEXTERITY) <= 2)
		to_chat(owner, span_notice("Цель неуклюжа."))

	var/datum/st_stat/morality_path/morality/stat_morality = target.storyteller_stats[STAT_MORALITY]
	if(!length(target.splats) || ((stat_morality?.morality_path?.alignment == MORALITY_HUMANITY) && (stat_morality?.get_score() >= 9)))
		to_chat(owner, span_notice("[target.declent_ru(NOMINATIVE)] — жалкий червь без сильных сторон и явных слабостей, обычный человек."))
		return

	if(successes < SUCCESS_REQUIREMENT_SPLAT)
		return

	if(get_garou_splat(target))
		to_chat(owner, span_notice("Природная погибель цели - серебро..."))
	else if(get_shifter_splat(target))
		to_chat(owner, span_notice("Цель ближе к животному чем к человеку..."))

	if(get_kindred_splat(target))
		var/datum/subsplat/vampire_clan/target_clan = target.get_clan()
		if(!target_clan)
			return
		var/target_sense_the_sin_weakness = target_clan.sense_the_sin_text
		baali_get_stolen_disciplines(target, owner)
		if(target_sense_the_sin_weakness)
			to_chat(owner, span_notice("[target.name] [target_sense_the_sin_weakness]"))
	//Ghoul temp stuff while persistent bloodbonds isn't here.
	if(get_ghoul_splat(target))
		to_chat(owner, span_notice("[target.declent_ru(NOMINATIVE)] — человек, пристрастившийся к вампирской витэ.."))

	/* DARKPACK TODO - bloodbonds
	if(get_ghoul_splat(target))
		var/mob/living/carbon/human/ghoul = target

		if(domitor)
			to_chat(owner, span_notice("Цель зависима от Витэ, её домитором является [domitor.real_name]"))
		else
			to_chat(owner, span_notice("Цель зависима от Витэ, но она независима и свободна."))
	*/
	/* DARKPACK TODO : Kuei-Jin
	if(iscathayan(target))
		if(target.mind.dharma?.Po == "Legalist")
			to_chat(owner, span_notice("[target] hates to be controlled!"))
		if(target.mind.dharma?.Po == "Rebel")
			to_chat(owner, span_notice("[target] doesn't like to be touched."))
		if(target.mind.dharma?.Po == "Monkey")
			to_chat(owner, span_notice("[target] is too focused on money, toys and other sources of easy pleasure."))
		if(target.mind.dharma?.Po == "Demon")
			to_chat(owner, span_notice("[target] is addicted to pain, as well as to inflicting it to others."))
		if(target.mind.dharma?.Po == "Fool")
			to_chat(owner, span_notice("[target] doesn't like to be pointed at!"))
	*/

#undef SUCCESS_REQUIREMENT_SPLAT

/datum/discipline_power/daimonion/sense_the_sin/proc/baali_get_stolen_disciplines(mob/living/target, mob/living/owner)
	if(!owner || !target)
		return
	var/datum/splat/vampire/kindred/vampire = get_kindred_splat(target)
	if(!vampire)
		return
	var/datum/subsplat/vampire_clan/target_clan = vampire.clan
	for(var/datum/action/discipline/disc_action as anything in vampire.powers)
		var/datum/discipline/discipline = disc_action.discipline
		if(!discipline?.selectable)
			continue
		var/signature_clan = discipline.signature_clan
		if(!signature_clan)
			continue
		if(signature_clan != target_clan.id)
			to_chat(owner, span_warning("[target.declent_ru(NOMINATIVE)] владеет краденой Дисциплиной: [discipline.name]!"))

//FEAR OF THE VOID BELOW
/datum/discipline_power/daimonion/fear_of_the_void_below
	name = "Низменный страх"
	desc = "Вселите в цель ужас."

	level = 2
	check_flags = DISC_CHECK_CONSCIOUS

	target_type = TARGET_HUMAN
	range = 7
	cooldown_length = 30 SECONDS // CRIMSON GRID ADD: DARK THAUMATURGY
	vitae_cost = 0

	var/datum/storyteller_roll/fear_of_the_void_below/fear_of_the_void_below_roll
	// CRIMSON GRID ADD: DARK THAUMATURGY
	var/datum/storyteller_roll/fear_of_the_void_below_resist/fear_of_the_void_below_resist
	var/success_count
	// CRIMSON GRID ADD END: DARK THAUMATURGY

/datum/storyteller_roll/fear_of_the_void_below
	bumper_text = "низменный страх"
	applicable_stats = list(STAT_WITS, STAT_INTIMIDATION)
	roll_output_type = ROLL_FLAG_ROLLER
	numerical = TRUE // CRIMSON GRID ADD: DARK THAUMATURGY

// CRIMSON GRID ADD: DARK THAUMATURGY
/datum/storyteller_roll/fear_of_the_void_below_resist
	bumper_text = "обуздание Зверя"
	applicable_stats = list(STAT_COURAGE)
	roll_output_type = NONE
	numerical = TRUE
// CRIMSON GRID ADD END: DARK THAUMATURGY

/datum/discipline_power/daimonion/fear_of_the_void_below/pre_activation_checks(mob/living/target)
	if(!fear_of_the_void_below_roll)
		fear_of_the_void_below_roll = new()
	fear_of_the_void_below_roll.difficulty = target.st_get_stat(STAT_COURAGE) + 4
	var/roll = fear_of_the_void_below_roll.st_roll(owner, target)
	if(roll != ROLL_SUCCESS)
		to_chat(owner, span_warning("Воля [target.declent_ru(GENITIVE)] слишком сильна, внушить страх не удаётся!"))
		return FALSE
	return TRUE

// CRIMSON GRID ADD: DARK THAUMATURGY 2
/datum/discipline_power/daimonion/fear_of_the_void_below/pre_activation_checks(mob/living/target)
	theirpower = target.st_get_stat(STAT_COURAGE) + 4	// CORVAX EDIT
	if(HAS_TRAIT(target, TRAIT_TRUE_FAITH))	// CORVAX EDIT
		theirpower += 10

	success_count = SSroll.storyteller_roll_datum(owner, target, /datum/storyteller_roll/fear_of_the_void_below, difficulty = theirpower)
	log_combat(owner, target, "rolled Daimonion 'Fear of the Void Below' on", addition = "([success_count] successes vs difficulty [theirpower][success_count <= 0 ? ", resisted" : ""])") // CORVAX EDIT ADD
	if(success_count <= 0)
		to_chat(owner, span_warning("Воля [target.declent_ru(GENITIVE)] слишком сильна, внушить страх не удаётся!"))
		return FALSE
	if(get_kindred_splat(target))
		if(!fear_of_the_void_below_resist)
			fear_of_the_void_below_resist = new()
		var/resist_count = SSroll.storyteller_roll_datum(target, owner, /datum/storyteller_roll/fear_of_the_void_below_resist, difficulty = owner.st_get_stat(STAT_PERMANENT_WILLPOWER))
		log_combat(target, owner, "rolled to resist Daimonion 'Fear of the Void Below' from", addition = "([resist_count] vs [success_count] successes, [resist_count > success_count ? "resisted" : "failed"])") // CORVAX EDIT ADD
		if(resist_count > success_count)
			to_chat(owner, span_warning(genderize_decode(target, "Вам не удаётся окутать страхом разум [target.declent_ru(GENITIVE)]: [target.ru_p_they()] усмиря%(ет,ют)% своего Зверя!")))
			return FALSE
	return TRUE
// CRIMSON GRID ADD END: DARK THAUMATURGY 2

/datum/discipline_power/daimonion/fear_of_the_void_below/activate(mob/living/carbon/human/target)
	. = ..()
	// CRIMSON GRID ADD: DARK THAUMATURGY
	target.apply_status_effect(/datum/status_effect/daimonion_dread) // CRIMSON GRID ADD: DARK THAUMATURGY 2
	target.emote("tremble")
	target.emote(pick("scream","cry"))
	to_chat(target, span_warning("Вас захлёстывает самый большой ваш страх!"))
	switch(success_count)
		if(1)
			target.adjust_confusion(3 SECONDS)
		if(2)
			GLOB.move_manager.move_away(target, owner, 10, target.cached_multiplicative_slowdown, 1 SCENES)
			to_chat(target, span_userdanger("Б Е Г И !"))
		if(3 to INFINITY)
			target.Immobilize(3 SECONDS)
			if(target.body_position == STANDING_UP)
				target.toggle_resting()
			target.adjust_temp_blindness(3 SECONDS) // You're "unconscious"
	// CRIMSON GRID ADD END: DARK THAUMATURGY

//CONFLAGRATION
#define DAIMONION_FLAME_LIMIT 5
#define DAIMONION_FLAME_LIFETIME (10 SECONDS)
#define DAIMONION_FLAME_DAMAGE_PER_SECOND 2
#define DAIMONION_FLAME_MULTIPLIER(points) (1 + ((points) - 1) * 0.5)

/datum/action/discipline/daimonion
	var/list/pending_choices

/datum/action/discipline/daimonion/begin_targeting()
	var/datum/discipline_power/daimonion/conflagration/fire = discipline.current_power
	if(!istype(fire))
		return ..()
	if(!owner?.client || targeting || pending_choices || !fire.can_activate_untargeted(TRUE))
		return
	var/list/choices = fire.blood_choices()
	if(!length(choices))
		to_chat(owner, span_warning("Не хватает крови или места для пламени."))
		return
	pending_choices = choices
	var/choice = tgui_input_list(owner, fire.center ? "Сколько крови добавить?" : "Сколько крови вложить?", fire.name, choices)
	if(QDELETED(src) || pending_choices != choices)
		return
	pending_choices = null
	if(!choice || QDELETED(fire) || discipline?.current_power != fire || !owner?.client || !fire.can_activate_untargeted(TRUE))
		return
	if(!(choice in fire.blood_choices()))
		to_chat(owner, span_warning("Выбранная сила пламени больше недоступна."))
		return
	fire.selected_cost = choice
	return ..()

/datum/action/discipline/daimonion/end_targeting()
	pending_choices = null
	var/datum/discipline_power/daimonion/conflagration/fire = discipline?.current_power
	if(istype(fire))
		fire.selected_cost = null
	return ..()

/datum/discipline_power/daimonion/conflagration
	name = "Всесожжение"
	desc = "Метните сгусток чёрно-зелёного пламени. Он вспыхнет при попадании в цель или препятствие. Каждый пункт крови усиливает очаг. Пока огонь не погас, его можно подпитать."
	level = 3
	check_flags = DISC_CHECK_CONSCIOUS | DISC_CHECK_CAPABLE | DISC_CHECK_IMMOBILE
	target_type = TARGET_LIVING | TARGET_TURF | TARGET_OBJ
	range = 7
	cooldown_length = 30 SECONDS
	cooldown_override = TRUE
	duration_override = TRUE
	multi_activate = TRUE
	activate_sound = 'modular_darkpack/modules/powers/sounds/daimonion_fireball.ogg'
	aggravating = TRUE
	hostile = TRUE
	violates_masquerade = TRUE
	vitae_cost = 0
	var/selected_cost
	var/strength = 0
	var/turf/open/center
	var/list/flames = list()
	var/obj/projectile/daimonion_fireball/in_flight

/datum/discipline_power/daimonion/conflagration/Destroy(force)
	QDEL_NULL(in_flight)
	QDEL_LIST(flames)
	center = null
	return ..()

/datum/discipline_power/daimonion/conflagration/proc/available_tiles(turf/open/origin, limit)
	var/list/tiles = list()
	if(!istype(origin))
		return tiles
	var/list/frontier = list(origin)
	var/list/visited = list(origin)
	for(var/depth in 0 to 2)
		var/list/next_frontier = list()
		for(var/turf/open/tile as anything in frontier)
			if(isgroundlessturf(tile) || tile.is_blocked_turf(exclude_mobs = TRUE))
				continue
			if(!tile.turf_fire)
				tiles += tile
				if(length(tiles) >= limit)
					return tiles
			if(depth == 2)
				continue
			for(var/direction in GLOB.cardinals)
				var/turf/open/neighbor = get_step(tile, direction)
				if(!istype(neighbor) || (neighbor in visited) || !(neighbor in tile.atmos_adjacent_turfs) || !tile.Adjacent(neighbor))
					continue
				visited += neighbor
				next_frontier += neighbor
		frontier = next_frontier
	return tiles

/datum/discipline_power/daimonion/conflagration/proc/blood_choices()
	var/max_cost = min(DAIMONION_FLAME_LIMIT - strength, owner.get_spendable_blood_pool())
	var/list/choices = list()
	for(var/cost in 1 to max_cost)
		choices += cost
	return choices

/datum/discipline_power/daimonion/conflagration/can_activate(atom/target, alert = FALSE)
	var/turf/caster_turf = get_turf(owner)
	var/turf/open/selected = get_turf(target)
	if(!caster_turf || !selected || caster_turf.z != selected.z || !..())
		return FALSE
	if(center && (!istype(selected) || !(selected.turf_fire in flames)))
		if(alert)
			to_chat(owner, span_warning("Подпитать можно только уже призванное пламя."))
		return FALSE
	return TRUE

/datum/discipline_power/daimonion/conflagration/can_activate_untargeted(alert = FALSE)
	return ..() && !in_flight

/datum/discipline_power/daimonion/conflagration/activate(atom/target)
	var/cost = selected_cost
	selected_cost = null
	var/turf/start = get_turf(owner)
	var/turf/destination = get_turf(target)
	if(in_flight || !start || !destination || !(cost in blood_choices()))
		return FALSE
	. = ..()
	if(!.)
		return FALSE
	owner.adjust_blood_pool(-cost)
	in_flight = new(start)
	in_flight.spell = src
	in_flight.cost = cost
	in_flight.firer = owner
	in_flight.original = destination
	in_flight.fire(get_angle(start, destination), start == destination ? destination : null)

/datum/discipline_power/daimonion/conflagration/proc/ignite_at(turf/origin, cost)
	var/list/tiles = available_tiles(origin, cost)
	if(!length(tiles) && !length(flames))
		do_cooldown(TRUE)
		return
	if(!center)
		center = tiles[1]
	strength += cost
	for(var/turf/open/tile as anything in tiles)
		var/obj/effect/abstract/turf_fire/infernal/daimonion/flame = new(tile, 30, COLOR_VERY_DARK_LIME_GREEN)
		flames += flame
		for(var/mob/living/victim in flame.loc)
			victim.adjust_fire_stacks(3, overwrite_color = flame.hex_color)
			victim.ignite_mob()
	for(var/obj/effect/abstract/turf_fire/infernal/daimonion/flame as anything in flames)
		if(!QDELETED(flame))
			flame.damage_per_second = DAIMONION_FLAME_DAMAGE_PER_SECOND * DAIMONION_FLAME_MULTIPLIER(strength)
	addtimer(CALLBACK(src, PROC_REF(extinguish_flames)), DAIMONION_FLAME_LIFETIME, TIMER_UNIQUE | TIMER_OVERRIDE | TIMER_DELETE_ME)
	if(strength == DAIMONION_FLAME_LIMIT)
		do_cooldown(TRUE)
	owner.update_action_buttons()

/datum/discipline_power/daimonion/conflagration/proc/extinguish_flames()
	QDEL_LIST(flames)
	selected_cost = null
	center = null
	strength = 0
	if(!in_flight && !get_cooldown())
		do_cooldown(TRUE)
	owner?.update_action_buttons()

/obj/projectile/daimonion_fireball
	name = "сгусток адского пламени"
	icon = 'icons/obj/weapons/guns/projectiles.dmi'
	icon_state = "fireball"
	color = COLOR_VERY_DARK_LIME_GREEN
	light_system = OVERLAY_LIGHT
	light_range = 2
	light_color = COLOR_VERY_DARK_LIME_GREEN
	pass_flags = NONE
	can_hit_turfs = TRUE
	damage = 0
	range = 10
	speed = 0.8
	var/datum/discipline_power/daimonion/conflagration/spell
	var/cost

/obj/projectile/daimonion_fireball/impact(atom/target)
	if(deletion_queued || QDELETED(spell))
		return
	deletion_queued = PROJECTILE_IMPACT_DELETE
	var/turf/landing = get_turf(src)
	if(isliving(target) && landing.Adjacent(target))
		landing = get_turf(target)
	spell.in_flight = null
	spell.ignite_at(landing, cost)
	spell = null

/obj/projectile/daimonion_fireball/on_range()
	deletion_queued = NONE
	impact(loc)
	return ..()

/obj/projectile/daimonion_fireball/Destroy()
	if(!QDELETED(spell) && spell.in_flight == src)
		spell.in_flight = null
		if(!spell.center)
			spell.do_cooldown(TRUE)
	spell = null
	return ..()

/obj/effect/abstract/turf_fire/infernal/daimonion
	var/damage_per_second = DAIMONION_FLAME_DAMAGE_PER_SECOND

/obj/effect/abstract/turf_fire/infernal/daimonion/process(seconds_per_tick)
	fire_power = max(fire_power, 30)
	. = ..()
	if(QDELETED(src))
		return
	for(var/mob/living/victim in loc)
		victim.apply_damage(damage_per_second * seconds_per_tick, BURN, spread_damage = TRUE)

#undef DAIMONION_FLAME_LIMIT
#undef DAIMONION_FLAME_LIFETIME
#undef DAIMONION_FLAME_DAMAGE_PER_SECOND
#undef DAIMONION_FLAME_MULTIPLIER

//PSYCHOMANIA
/datum/discipline_power/daimonion/psychomania
	name = "Психоматия"
	desc = "Опрокиньте цель. Но если цель уже находится под влиянием вашего \"Запаха греха\", воплотите её кошмар. У цели выбирается её низшая Добродетель. При провале ужас может перейти в Безумие. Кошмар может нарушить Маскарад."
	level = 4
	target_type = TARGET_HUMAN | TARGET_LIVING
	range = 7
	cooldown_length = 30 SECONDS
	vitae_cost = 1

/datum/storyteller_roll/psychomania
	bumper_text = "психоматия"
	roll_output_type = ROLL_FLAG_ROLLER | ROLL_FLAG_TARGET
	difficulty = 6

/datum/storyteller_roll/psychomania/using_stats(mob/living/roller)
	var/list/virtues = roller.is_enlightenment() ? list(STAT_CONVICTION, STAT_INSTINCT, STAT_COURAGE) : list(STAT_CONSCIENCE, STAT_SELF_CONTROL, STAT_COURAGE)
	var/lowest_virtue
	var/lowest_score = INFINITY
	for(var/virtue in virtues)
		var/score = roller.st_get_stat(virtue)
		if(isnum(score) && score < lowest_score)
			lowest_virtue = virtue
			lowest_score = score
	return list(lowest_virtue || STAT_COURAGE)

/datum/discipline_power/daimonion/psychomania/activate(mob/living/target)
	. = ..()
	if(!.)
		return FALSE
	var/datum/discipline_power/daimonion/sense_the_sin/sense = discipline.get_power(/datum/discipline_power/daimonion/sense_the_sin)
	if(!(WEAKREF(target) in sense?.sensed_targets))
		to_chat(target, span_cult("Внезапный ужас подкашивает вам ноги!"))
		target.Knockdown(5 SECONDS)
		target.Immobilize(5 SECONDS)
		if(isturf(target.loc) && !target.buckled && !target.anchored)
			var/distance = rand(2, 3)
			var/direction = get_dir(get_turf(owner), target) || owner.dir
			target.safe_throw_at(get_ranged_target_turf(target, direction, distance), distance, 1, spin = FALSE, gentle = TRUE)
		return TRUE
	var/result = SSroll.storyteller_roll_datum(target, owner, /datum/storyteller_roll/psychomania)
	resolve_roll(target, result)

/datum/discipline_power/daimonion/psychomania/proc/resolve_roll(mob/living/target, result)
	if(result == ROLL_SUCCESS)
		to_chat(owner, span_notice("Цель совладала со своим страхом."))
		to_chat(target, span_notice("Вы узнаёте свой кошмар и отгоняете его."))
		return
	if(result == ROLL_BOTCH)
		to_chat(owner, span_cult("Кошмар вырвался на волю. Цель теряет контроль над собой!"))
		target.apply_status_effect(/datum/status_effect/psychomania, owner)
	else if(result == ROLL_FAILURE)
		to_chat(owner, span_cult("Страх цели обрёл плоть."))
	else
		return
	if(prob(25))
		SEND_SIGNAL(owner, COMSIG_MASQUERADE_VIOLATION, "внушает сверхъестественный ужас")
	var/datum/splat/werewolf/shifter/shifter = get_shifter_splat(target)
	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(target)
	if(shifter?.tribe)
		shifter.tribe.psychomania_effect(target, owner)
	else if(kindred?.clan)
		kindred.clan.psychomania_effect(target, owner)
	else
		to_chat(target, span_cult("Вы узнаёте этот силуэт. Он пришёл за вами."))
		new /obj/effect/client_image_holder/baali_demon(get_turf(target), list(target))

/datum/discipline_power/daimonion/condemnation
	name = "Осуждение"
	desc = "Навсегда наложите на цель одно из доступных вашему поколению осуждений. При успехе расходуется текущая кровь"
	level = 5
	check_flags = DISC_CHECK_CONSCIOUS | DISC_CHECK_CAPABLE | DISC_CHECK_IMMOBILE
	target_type = TARGET_LIVING
	range = 7
	violates_masquerade = TRUE
	vitae_cost = 0
	frenzy_usable = FALSE
	cooldown_length = 90 SECONDS
	multi_activate = TRUE
	var/datum/status_effect/condemnation/chosen_curse

/datum/storyteller_roll/condemnation
	bumper_text = "осуждение"
	applicable_stats = list(STAT_INTELLIGENCE, STAT_OCCULT)
	roll_output_type = ROLL_FLAG_ROLLER

/datum/discipline_power/daimonion/condemnation/can_activate(mob/living/target, alert = FALSE)
	if(!..())
		return FALSE
	if(target.has_status_effect(/datum/status_effect/condemnation))
		if(alert)
			to_chat(owner, span_warning("На цель уже наложено Осуждение!"))
		return FALSE
	return TRUE

/datum/discipline_power/daimonion/condemnation/pre_activation_checks(mob/living/target)
	var/list/choices = list()
	var/generation = owner.get_generation()
	for(var/datum/status_effect/condemnation/curse as anything in subtypesof(/datum/status_effect/condemnation))
		if(!isnum(generation) || generation > curse::genrequired || owner.get_spendable_blood_pool() < curse::bloodcost)
			continue
		choices["[curse::name] — [curse::effect_description]"] = curse
	if(!length(choices))
		to_chat(owner, span_warning("Ваше поколение или запас крови не позволяют наложить Осуждение."))
		return FALSE
	var/choice = tgui_input_list(owner, "Какое наказание постигнет цель?", name, choices)
	if(!choice || QDELETED(src) || QDELETED(owner) || QDELETED(target) || !can_activate(target, TRUE))
		return FALSE
	var/datum/status_effect/condemnation/selected = choices[choice]
	generation = owner.get_generation()
	if(!selected || !isnum(generation) || generation > selected::genrequired || owner.get_spendable_blood_pool() < selected::bloodcost)
		to_chat(owner, span_warning("Это наказание больше недоступно."))
		return FALSE
	chosen_curse = selected
	return TRUE

/datum/discipline_power/daimonion/condemnation/activate(mob/living/target)
	var/datum/status_effect/condemnation/curse = chosen_curse
	chosen_curse = null
	if(!curse || target.has_status_effect(/datum/status_effect/condemnation))
		return FALSE
	. = ..()
	if(!.)
		return FALSE
	var/difficulty = target.st_get_stat(STAT_TEMPORARY_WILLPOWER)
	if(HAS_TRAIT(target, TRAIT_TRUE_FAITH))
		difficulty += 10
	if(SSroll.storyteller_roll_datum(owner, target, /datum/storyteller_roll/condemnation, difficulty = difficulty) != ROLL_SUCCESS)
		to_chat(owner, span_warning("Воля цели устояла перед Осуждением."))
		return
	if(target.apply_status_effect(curse))
		owner.adjust_blood_pool(-curse::bloodcost)
		owner.update_action_buttons()
		to_chat(owner, span_cult("Осуждение наложено: [curse::name]."))

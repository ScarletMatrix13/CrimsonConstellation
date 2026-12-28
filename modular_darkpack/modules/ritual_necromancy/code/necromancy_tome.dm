#define MORTAL_SOUL_HEALING 5
#define SUPERNATURAL_SOUL_BLOOD 10
#define SUPERNATURAL_SOUL_CAPACITY 5

/obj/item/ritual_tome/necromancy
	name = "necromancy tome"
	desc = "Старинный том в переплёте из очень странной кожи."
	icon_state = "necronomicon"
	icon = 'modular_darkpack/modules/ritual_necromancy/icons/necromancy_tome.dmi'
	ONFLOOR_ICON_HELPER('modular_darkpack/modules/ritual_necromancy/icons/necromancy_tome_onfloor.dmi')
	rune_type = /obj/ritual_rune/necromancy
	discipline_type = /datum/discipline/necromancy
	/// Stock belongs to this copy of the book. Souls belong to the reader.
	var/list/products_list = list(
		new /datum/necromancy_offering/spirit,
		new /datum/necromancy_offering/mend,
		new /datum/necromancy_offering/special/rally,
		new /datum/necromancy_offering/special/mantle,
		new /datum/necromancy_offering/keys,
		new /datum/necromancy_offering/obolus,
		new /datum/necromancy_offering/soul_blade,
	)

/mob/living
	/// Temporary blood-pool increase from supernatural souls; cleared at round end.
	var/necromancy_bloodpool_bonus = 0
	var/datum/callback/necromancy_roundend_callback
	/// Exchanges that add two summon slots each until the end of the round.
	var/necromancy_summon_slots_bought_this_round = 0

/mob/living/proc/register_necromancy_roundend_reset()
	if(necromancy_roundend_callback)
		return
	necromancy_roundend_callback = CALLBACK(src, PROC_REF(reset_necromancy_round_bonuses))
	SSticker.OnRoundend(necromancy_roundend_callback)

/mob/living/proc/reset_necromancy_round_bonuses()
	necromancy_roundend_callback = null
	var/had_temporary_blood_capacity = necromancy_bloodpool_bonus > 0
	necromancy_bloodpool_bonus = 0
	necromancy_summon_slots_bought_this_round = 0
	if(!had_temporary_blood_capacity)
		return
	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(src)
	if(kindred)
		kindred.update_bloodpool_size()

/// Damage that can be healed by exchanging mortal souls at full blood.
/mob/living/proc/get_necromancy_healable_damage()
	var/damage = get_total_damage() + get_stamina_loss()
	var/mob/living/carbon/carbon_owner = astype(src)
	for(var/obj/item/organ/organ as anything in carbon_owner?.organs)
		damage += max(0, organ.damage)
	return damage

/mob/living/proc/heal_necromancy_soul_damage(healing_amount)
	if(healing_amount <= 0)
		return 0
	var/healed = heal_ordered_damage(healing_amount, list(BRUTE, TOX, OXY, STAMINA, BURN, AGGRAVATED), update_health = FALSE)
	var/remaining_healing = healing_amount - healed
	if(remaining_healing > 0 && iscarbon(src))
		var/mob/living/carbon/carbon_owner = src
		for(var/obj/item/organ/organ as anything in carbon_owner.organs)
			if(!organ.damage)
				continue
			var/organ_healing = min(remaining_healing, organ.damage)
			var/actual_healing = abs(organ.apply_organ_damage(-organ_healing))
			healed += actual_healing
			remaining_healing -= actual_healing
			if(remaining_healing <= 0)
				break
	if(healed)
		updatehealth()
	return healed

/obj/item/ritual_tome/necromancy/Destroy(force)
	QDEL_LIST(products_list)
	return ..()

/obj/item/ritual_tome/necromancy/attack_self(mob/user)
	var/mob/living/living_user = astype(user)
	if(!living_user || !living_user.get_discipline(/datum/discipline/necromancy))
		to_chat(user, span_cult("Гримуар с зарисовками множества ритуалов и манипуляций. Увы, вы почти ничего в нём не понимаете."))
		return
	ui_interact(user)
	. = ..()

/// When blood cannot be restored, only mortal souls can be used, for healing.
/mob/living/proc/necromancy_needs_blood(generation)
	return !has_inexhaustible_bloodpool(generation) && (has_unbounded_bloodpool(generation) || bloodpool < maxbloodpool)

/// Use the same limits when drawing the book and when the reader confirms a batch.
/mob/living/proc/necromancy_soul_limit(generation, special = FALSE)
	var/available = round(special ? collected_special_souls : collected_souls)
	if(available <= 0)
		return 0
	if(!necromancy_needs_blood(generation))
		if(special)
			return 0
		return min(available, CEILING(get_necromancy_healable_damage() / MORTAL_SOUL_HEALING, 1))
	if(has_unbounded_bloodpool(generation))
		return available
	// Each supernatural soul restores 10 but raises the cap by 5. Stop at the
	// same point as repeated single exchanges, before spending a soul at full blood.
	var/deficit_per_soul = special ? (SUPERNATURAL_SOUL_BLOOD - SUPERNATURAL_SOUL_CAPACITY) : 1
	return min(available, CEILING((maxbloodpool - bloodpool) / deficit_per_soul, 1))

// NecromancyVendor.jsx in tgui/interfaces
/obj/item/ritual_tome/necromancy/ui_status(mob/user, datum/ui_state/state)
	var/mob/living/reader = astype(user)
	if(!reader?.get_discipline(/datum/discipline/necromancy))
		return UI_CLOSE
	return ..()

/obj/item/ritual_tome/necromancy/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NecromancyVendor", capitalize(declent_ru(NOMINATIVE)))
		ui.open()

/obj/item/ritual_tome/necromancy/ui_data(mob/user)
	var/mob/living/reader = astype(user)
	var/list/products = list()
	for(var/datum/necromancy_offering/offer as anything in products_list)
		products += list(list(
			"ref" = REF(offer),
			"name" = offer.title,
			"details" = offer.details,
			"icon" = offer.symbol,
			"price" = offer.price,
			"special" = offer.special,
			"icon_color" = offer.icon_color,
			"artifact" = offer.artifact,
			"stock" = offer.stock,
			"blocked" = offer.blocked_reason(reader),
		))
	var/mob/living/carbon/human/master = astype(reader)
	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(reader)
	var/generation = kindred?.generation || 0
	var/can_read = !!reader?.get_discipline(/datum/discipline/necromancy)
	var/maximum_soul_conversion = 0
	var/maximum_special_conversion = 0
	var/mortal_souls_heal = kindred && !reader.necromancy_needs_blood(generation)
	var/blood_display = "Кровь доступна только Сородичам."
	if(kindred)
		if(can_read)
			maximum_soul_conversion = reader.necromancy_soul_limit(generation)
			maximum_special_conversion = reader.necromancy_soul_limit(generation, special = TRUE)
		if(has_inexhaustible_bloodpool(generation))
			blood_display = "Неиссякаемый запас крови"
		else if(has_unbounded_bloodpool(generation))
			blood_display = "Кровь: [reader.bloodpool] · лимит неограничен"
		else
			blood_display = "Кровь: [reader.bloodpool] / [reader.maxbloodpool]"
	return list(
		"souls" = reader?.collected_souls || 0,
		"special_souls" = reader?.collected_special_souls || 0,
		"free_slots" = master?.free_undead_slots() || 0,
		"max_slots" = master?.undead_slot_capacity() || 0,
		"summon_slots_purchased" = reader?.necromancy_summon_slots_bought_this_round || 0,
		"blood_display" = blood_display,
		"max_soul_conversion" = maximum_soul_conversion,
		"max_special_soul_conversion" = maximum_special_conversion,
		"mortal_souls_heal" = mortal_souls_heal,
		"can_convert_souls" = maximum_soul_conversion > 0,
		"can_use_supernatural_soul" = maximum_special_conversion > 0,
		"nothing_to_restore" = can_read && mortal_souls_heal,
		"product_records" = products,
	)

/obj/item/ritual_tome/necromancy/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/living/reader = astype(ui.user, /mob/living)
	if(!reader?.get_discipline(/datum/discipline/necromancy))
		return FALSE
	switch(action)
		if("purchase")
			var/datum/necromancy_offering/offer = locate(params["ref"]) in products_list
			return purchase(reader, offer)
		if("convert_mortal_souls")
			return convert_mortal_souls(reader, params["amount"], params["heal"])
		if("exchange_souls_for_summon_slot")
			return exchange_souls_for_summon_slot(reader)
		if("use_supernatural_soul")
			return use_supernatural_soul(reader, params["amount"])

/obj/item/ritual_tome/necromancy/proc/exchange_souls_for_summon_slot(mob/living/reader)
	if(!reader)
		return FALSE
	if(!reader.get_discipline(/datum/discipline/necromancy))
		return FALSE
	var/mob/living/carbon/human/master = astype(reader)
	if(!master)
		return FALSE
	if(master.undead_slot_capacity() >= 30)
		to_chat(reader, span_warning("Достигнут предел в 30 мест для нежити."))
		return FALSE
	if(reader.collected_souls < 3)
		to_chat(reader, span_warning("Для обмена на слот призыва требуется 3 смертные души."))
		return FALSE
	reader.collected_souls -= 3
	reader.necromancy_summon_slots_bought_this_round++
	reader.register_necromancy_roundend_reset()
	to_chat(reader, span_notice("Вы обмениваете 3 смертные души на 2 места для нежити. Свободных мест [master.free_undead_slots()]/[master.undead_slot_capacity()]."))
	return TRUE

/obj/item/ritual_tome/necromancy/proc/convert_mortal_souls(mob/living/reader, amount, heal = null)
	if(!reader?.get_discipline(/datum/discipline/necromancy) || !IS_FINITE(amount) || amount < 1)
		return FALSE
	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(reader)
	if(!kindred)
		return FALSE
	var/should_heal = !reader.necromancy_needs_blood(kindred.generation)
	// A delayed click on "restore blood" must not spend souls on wounds, or vice versa.
	if(!isnull(heal) && heal != should_heal)
		return FALSE
	amount = min(round(amount), reader.necromancy_soul_limit(kindred.generation))
	if(amount <= 0)
		return FALSE
	if(should_heal)
		var/healed = reader.heal_necromancy_soul_damage(amount * MORTAL_SOUL_HEALING)
		if(healed <= 0)
			return FALSE
		amount = min(amount, CEILING(healed / MORTAL_SOUL_HEALING, 1))
		reader.collected_souls -= amount
		to_chat(reader, span_notice("Потрачено смертных душ: [amount]. Исцелено урона тела и органов: [healed]."))
		return TRUE
	var/blood_before = reader.bloodpool
	reader.adjust_blood_pool(amount)
	var/blood_restored = reader.bloodpool - blood_before
	if(blood_restored <= 0)
		return FALSE
	reader.collected_souls -= amount
	to_chat(reader, span_notice("Потрачено смертных душ: [amount]. Кровь +[blood_restored]."))
	return TRUE

/obj/item/ritual_tome/necromancy/proc/use_supernatural_soul(mob/living/reader, amount = 1)
	if(!reader?.get_discipline(/datum/discipline/necromancy) || !IS_FINITE(amount) || amount < 1)
		return FALSE
	var/datum/splat/vampire/kindred/kindred = get_kindred_splat(reader)
	if(!kindred)
		return FALSE
	amount = min(round(amount), reader.necromancy_soul_limit(kindred.generation, special = TRUE))
	if(amount <= 0)
		return FALSE
	var/blood_before = reader.bloodpool
	var/blood_capacity_bonus = 0
	if(!has_unbounded_bloodpool(kindred.generation))
		blood_capacity_bonus = amount * SUPERNATURAL_SOUL_CAPACITY
		reader.necromancy_bloodpool_bonus += blood_capacity_bonus
		reader.maxbloodpool += blood_capacity_bonus
		reader.register_necromancy_roundend_reset()
	reader.adjust_blood_pool(amount * SUPERNATURAL_SOUL_BLOOD)
	var/blood_restored = max(0, reader.bloodpool - blood_before)
	if(!blood_restored && !blood_capacity_bonus)
		return FALSE
	reader.collected_special_souls -= amount
	to_chat(reader, span_notice("Потрачено сверхъестественных душ: [amount]. Кровь +[blood_restored], временный максимум +[blood_capacity_bonus]."))
	return TRUE

#undef MORTAL_SOUL_HEALING
#undef SUPERNATURAL_SOUL_BLOOD
#undef SUPERNATURAL_SOUL_CAPACITY

/obj/item/ritual_tome/necromancy/proc/purchase(mob/living/reader, datum/necromancy_offering/offer)
	if(!reader || !(offer in products_list))
		return FALSE
	var/blocked = offer.blocked_reason(reader)
	if(blocked)
		to_chat(reader, span_warning(blocked))
		return FALSE
	if(!offer.grant(reader))
		return FALSE
	if(offer.special)
		reader.collected_special_souls -= offer.price
	else
		reader.collected_souls -= offer.price
	if(!isnull(offer.stock))
		offer.stock--
	to_chat(reader, span_notice("Гримуар принимает подношение. Вы получаете «[offer.title]»."))
	return TRUE

/datum/necromancy_offering
	var/title
	var/details
	var/symbol
	var/price
	var/special = FALSE
	var/icon_color = "#c6a5ea"
	var/artifact = FALSE
	/// Null means a repeatable service.
	var/stock
	var/item_path

/datum/necromancy_offering/proc/blocked_reason(mob/living/reader)
	if(!reader?.get_discipline(/datum/discipline/necromancy))
		return "Требуется Некромантия."
	if(!isnull(stock) && stock <= 0)
		return "В этой книге больше нет."
	if(special && reader.collected_special_souls < price)
		return "Не хватает сверхъестественных душ."
	if(!special && reader.collected_souls < price)
		return "Не хватает смертных душ."
	return null

/datum/necromancy_offering/proc/grant(mob/living/reader)
	var/turf/destination = get_turf(reader)
	if(!destination || !item_path)
		return FALSE
	var/obj/item/reward = new item_path(destination)
	return !QDELETED(reward)

/datum/necromancy_offering/keys
	title = "Ключи от кладбища"
	details = "Открывают доступ на кладбище. Можно приобрести до 3 раз на гримуар."
	symbol = "key"
	price = 1
	stock = 3
	item_path = /obj/item/vamp/keys/graveyard

/datum/necromancy_offering/obolus
	title = "Обол"
	details = "Старинную монету можно продать в ломбарде. Можно приобрести до 3 раз на гримуар."
	symbol = "coins"
	price = 2
	stock = 3
	item_path = /obj/item/coin/iron/obolus

/datum/necromancy_offering/soul_blade
	title = "Душекованный нож"
	details = "Быстрый клинок из выкованной души. При нанесении удара отнимает у живой цели 1 пункт крови. Исчезает через время."
	symbol = "skull"
	icon_color = "#dff7ff"
	price = 5
	stock = 1
	artifact = TRUE
	item_path = /obj/item/knife/vamp/necromantic_soul

/datum/necromancy_offering/soul_blade/grant(mob/living/reader)
	var/turf/destination = get_turf(reader)
	if(!destination)
		return FALSE
	var/obj/item/knife/vamp/necromantic_soul/blade = new(destination)
	blade.bind_to_necromancer(reader, src)
	active_blade = blade
	return TRUE

/datum/necromancy_offering/soul_blade/proc/restore_stock(obj/item/knife/vamp/necromantic_soul/blade)
	if(active_blade != blade)
		return
	active_blade = null
	stock = 1

/datum/necromancy_offering/soul_blade
	var/obj/item/knife/vamp/necromantic_soul/active_blade

/datum/necromancy_offering/spirit
	title = "Зов из-за Завесы"
	details = "Призывает одного духа без траты крови. Занимает одно место. Время восстановления общее с «Призрачной ордой»."
	symbol = "ghost"
	price = 1

/datum/necromancy_offering/spirit/blocked_reason(mob/living/reader)
	. = ..()
	if(.)
		return
	var/mob/living/carbon/human/master = astype(reader)
	var/datum/discipline/necromancy/necromancy = reader.get_discipline(/datum/discipline/necromancy)
	var/datum/discipline_power/power = necromancy.get_power(/datum/discipline_power/necromancy/ethereal_horde)
	if(!master || !power)
		return "Требуется Некромантия II."
	if(!master.free_undead_slots())
		return "В орде нет свободных мест."
	if(!power.check_discipline_flags() || HAS_TRAIT(reader, TRAIT_IN_FRENZY))
		return "Сейчас нельзя призвать духа."
	if(power.active || power.get_cooldown())
		return "Призрачная орда восстанавливается."
	for(var/other_type in power.grouped_powers)
		var/datum/discipline_power/other = necromancy.get_power(other_type)
		if(other?.active || other?.get_cooldown())
			return "Дождитесь восстановления Некромантии."

/datum/necromancy_offering/spirit/grant(mob/living/carbon/human/reader)
	if(!reader.add_beastmaster_minion(/mob/living/basic/beastmaster/giovanni_zombie/level1))
		return FALSE
	var/datum/discipline/necromancy/necromancy = reader.get_discipline(/datum/discipline/necromancy)
	var/datum/discipline_power/power = necromancy.get_power(/datum/discipline_power/necromancy/ethereal_horde)
	power.do_cooldown()
	power.do_effect_sound()
	power.do_masquerade_violation()
	return TRUE

/datum/necromancy_offering/mend
	title = "Сшивание плоти"
	details = "Восстанавливает до 30 здоровья каждому вашему раненому зомби и духу в пределах 7 клеток."
	symbol = "heart"
	price = 2

/datum/necromancy_offering/mend/proc/wounded_minions(mob/living/reader)
	var/list/wounded = list()
	for(var/mob/living/basic/beastmaster/giovanni_zombie/minion in reader.beastmaster_minions)
		if(!QDELETED(minion) && minion.stat != DEAD && minion.health < minion.maxHealth && IN_GIVEN_RANGE(reader, minion, 7))
			wounded += minion
	return wounded

/datum/necromancy_offering/mend/blocked_reason(mob/living/reader)
	. = ..()
	if(!. && !length(wounded_minions(reader)))
		return "Рядом нет раненых слуг орды."

/datum/necromancy_offering/mend/grant(mob/living/reader)
	var/healed = 0
	for(var/mob/living/minion in wounded_minions(reader))
		healed += minion.heal_ordered_damage(30, list(BRUTE, BURN))
	return healed > 0

/datum/necromancy_offering/special
	price = 1
	special = TRUE

/datum/necromancy_offering/special/blocked_reason(mob/living/reader)
	. = ..()
	if(.)
		return
	if(!ishuman(reader) || reader.stat != STABLE || HAS_TRAIT(reader, TRAIT_INCAPACITATED) || HAS_TRAIT(reader, TRAIT_IN_FRENZY))
		return "Сейчас нельзя управлять ордой."

/datum/necromancy_offering/special/rally
	title = "Сбор орды"
	details = "Возвращает ваших отставших зомби и духов с этого этажа на свободные клетки рядом с вами. Они прекращают атаку."
	symbol = "people-group"

/// Use the smallest square that fits the horde. The first four rings fit 80 undead.
/datum/necromancy_offering/special/rally/proc/rally_radius(mob/living/reader)
	var/count = 0
	for(var/mob/living/basic/beastmaster/giovanni_zombie/servant in reader.beastmaster_minions)
		if(can_recall(servant, reader))
			count++
	return clamp(CEILING((sqrt(count + 1) - 1) / 2, 1), 1, 4)

/// Expand one step at a time so doors and walls still block the outer rings.
/datum/necromancy_offering/special/rally/proc/rally_points(mob/living/reader, radius)
	var/list/points = list()
	if(!isturf(reader.loc))
		return points
	var/list/visited = list(reader.loc)
	var/list/frontier = list(reader.loc)
	for(var/step in 1 to radius)
		var/list/next_ring = list()
		for(var/turf/origin as anything in frontier)
			for(var/turf/open/destination in orange(1, origin))
				if((destination in visited) || !origin.Adjacent(destination))
					continue
				visited += destination
				if(isspaceturf(destination) || isopenspaceturf(destination) || islava(destination) || destination.is_blocked_turf(exclude_mobs = TRUE))
					continue
				next_ring += destination
				if(!(locate(/mob/living) in destination))
					points += destination
		frontier = next_ring
	return points

/datum/necromancy_offering/special/rally/proc/can_recall(mob/living/servant, mob/living/reader)
	return !QDELETED(servant) && servant.stat != DEAD && !servant.buckled && !servant.anchored && isturf(servant.loc) && servant.z == reader.z

/datum/necromancy_offering/special/rally/blocked_reason(mob/living/reader)
	. = ..()
	if(.)
		return
	var/radius = rally_radius(reader)
	var/list/points = rally_points(reader, radius)
	if(!length(points))
		return "Рядом нет свободных клеток."
	for(var/mob/living/basic/beastmaster/giovanni_zombie/servant in reader.beastmaster_minions)
		if(!can_recall(servant, reader) || IN_GIVEN_RANGE(servant, reader, radius))
			continue
		for(var/turf/point in points)
			if(check_teleport_valid(servant, point, TELEPORT_CHANNEL_MAGIC))
				return null
	return "На этом этаже нет слуг, которых можно вернуть."

/datum/necromancy_offering/special/rally/grant(mob/living/carbon/human/reader)
	var/radius = rally_radius(reader)
	var/list/points = rally_points(reader, radius)
	var/recalled = FALSE
	for(var/mob/living/basic/beastmaster/giovanni_zombie/servant in reader.beastmaster_minions)
		if(!can_recall(servant, reader) || IN_GIVEN_RANGE(servant, reader, radius))
			continue
		for(var/turf/point in points)
			if(!check_teleport_valid(servant, point, TELEPORT_CHANNEL_MAGIC))
				continue
			if(do_teleport(servant, point, no_effects = TRUE, channel = TELEPORT_CHANNEL_MAGIC))
				points -= point
				recalled = TRUE
				var/datum/component/obeys_commands/obeys = reader.minion_command_components[servant]
				var/datum/pet_command/attack/beastmaster/attack = obeys?.available_commands["Attack"]
				attack?.restore_owner_command(servant)
			break
	return recalled

/datum/necromancy_offering/special/mantle
	title = "Костяной покров"
	details = "На 30 секунд снижает физический урон и урон от ожогов на 30% у ваших зомби и духов в радиусе 7 клеток. Не суммируется."
	symbol = "shield"

/datum/necromancy_offering/special/mantle/proc/unprotected_minions(mob/living/reader)
	var/list/targets = list()
	for(var/mob/living/basic/beastmaster/giovanni_zombie/servant in reader.beastmaster_minions)
		if(!QDELETED(servant) && servant.stat != DEAD && IN_GIVEN_RANGE(servant, reader, 7) && !servant.has_status_effect(/datum/status_effect/bone_mantle))
			targets += servant
	return targets

/datum/necromancy_offering/special/mantle/blocked_reason(mob/living/reader)
	. = ..()
	if(!. && !length(unprotected_minions(reader)))
		return "Рядом нет слуг без костяного покрова."

/datum/necromancy_offering/special/mantle/grant(mob/living/reader)
	var/protected_any = FALSE
	for(var/mob/living/servant in unprotected_minions(reader))
		if(servant.apply_status_effect(/datum/status_effect/bone_mantle))
			protected_any = TRUE
	return protected_any

/datum/status_effect/bone_mantle
	id = "bone_mantle"
	alert_type = null
	duration = 30 SECONDS
	tick_interval = STATUS_EFFECT_NO_TICK

/datum/status_effect/bone_mantle/on_apply()
	. = ..()
	if(.)
		RegisterSignal(owner, COMSIG_MOB_APPLY_DAMAGE_MODIFIERS, PROC_REF(reduce_damage))

/datum/status_effect/bone_mantle/on_remove()
	UnregisterSignal(owner, COMSIG_MOB_APPLY_DAMAGE_MODIFIERS)
	return ..()

/datum/status_effect/bone_mantle/proc/reduce_damage(datum/source, list/damage_mods, damage_amount, damagetype)
	SIGNAL_HANDLER
	if(damage_amount > 0 && (damagetype == BRUTE || damagetype == BURN))
		damage_mods += 0.7

/datum/crafting_recipe/necrotome
	name = "Necromantic Ritualism Tome"
	time = 10 SECONDS
	reqs = list(/obj/item/paper = 3, /obj/item/ectoplasm = 1)
	result = /obj/item/ritual_tome/necromancy
	category = CAT_MISC
	skill_required_for_use = STAT_OCCULT
	skill_dots_minimum = 1

/datum/crafting_recipe/necrotome/is_recipe_available(mob/user)
	. = ..()
	var/mob/living/living_user = astype(user)
	if(!living_user?.get_discipline(/datum/discipline/necromancy))
		return FALSE

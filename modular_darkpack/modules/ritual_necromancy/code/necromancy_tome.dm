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
	)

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

// NecromancyVendor.jsx in tgui/interfaces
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
			"stock" = offer.stock,
			"blocked" = offer.blocked_reason(reader),
		))
	var/mob/living/carbon/human/master = astype(reader)
	return list(
		"souls" = reader?.collected_souls || 0,
		"special_souls" = reader?.collected_special_souls || 0,
		"free_slots" = master?.free_undead_slots() || 0,
		"product_records" = products,
	)

/obj/item/ritual_tome/necromancy/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || action != "purchase")
		return
	var/datum/necromancy_offering/offer = locate(params["ref"]) in products_list
	return purchase(astype(ui.user, /mob/living), offer)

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
	/// Null means a repeatable service.
	var/stock
	var/item_path

/datum/necromancy_offering/proc/blocked_reason(mob/living/reader)
	if(!reader?.get_discipline(/datum/discipline/necromancy))
		return "Требуется Некромантия."
	if(!isnull(stock) && stock <= 0)
		return "В этой книге больше нет."
	if(special && reader.collected_special_souls < price)
		return "Не хватает особых душ."
	if(!special && reader.collected_souls < price)
		return "Не хватает душ."
	return null

/datum/necromancy_offering/proc/grant(mob/living/reader)
	var/turf/destination = get_turf(reader)
	if(!destination || !item_path)
		return FALSE
	var/obj/item/reward = new item_path(destination)
	return !QDELETED(reward)

/datum/necromancy_offering/keys
	title = "Ключи от кладбища"
	details = "Открывают доступ на кладбище."
	symbol = "key"
	price = 1
	stock = 1
	item_path = /obj/item/vamp/keys/graveyard

/datum/necromancy_offering/obolus
	title = "Обол"
	details = "Старинную монету можно продать в ломбарде."
	symbol = "coins"
	price = 2
	stock = 1
	item_path = /obj/item/coin/iron/obolus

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

/datum/necromancy_offering/special/rally/proc/rally_points(mob/living/reader)
	var/list/points = list()
	if(!isturf(reader.loc))
		return points
	for(var/turf/open/destination in orange(1, reader))
		if(isspaceturf(destination) || isopenspaceturf(destination) || islava(destination) || destination.is_blocked_turf())
			continue
		if(reader.Adjacent(destination))
			points += destination
	return points

/datum/necromancy_offering/special/rally/proc/can_recall(mob/living/servant, mob/living/reader)
	return !QDELETED(servant) && servant.stat != DEAD && !servant.buckled && !servant.anchored && isturf(servant.loc) && servant.z == reader.z && !IN_GIVEN_RANGE(servant, reader, 1)

/datum/necromancy_offering/special/rally/blocked_reason(mob/living/reader)
	. = ..()
	if(.)
		return
	var/list/points = rally_points(reader)
	if(!length(points))
		return "Рядом нет свободных клеток."
	for(var/mob/living/basic/beastmaster/giovanni_zombie/servant in reader.beastmaster_minions)
		if(!can_recall(servant, reader))
			continue
		for(var/turf/point in points)
			if(check_teleport_valid(servant, point, TELEPORT_CHANNEL_MAGIC))
				return null
	return "На этом этаже нет слуг, которых можно вернуть."

/datum/necromancy_offering/special/rally/grant(mob/living/carbon/human/reader)
	var/list/points = rally_points(reader)
	var/recalled = FALSE
	for(var/mob/living/basic/beastmaster/giovanni_zombie/servant in reader.beastmaster_minions)
		if(!can_recall(servant, reader))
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

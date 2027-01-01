/// When each person may next take a letter, keyed by ckey
GLOBAL_LIST_EMPTY(postal_letter_cooldowns)

// Runs before the upstream attack_hand, which hands out a letter only when this returns nothing
/obj/lettermachine/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(. || money < 10)
		return
	if(!has_addressee(user))
		say("Писем пока нет.")
		return TRUE
	if(GLOB.postal_letter_cooldowns[user.ckey] > world.time)
		say("Следующее письмо можно будет взять чуть позже.")
		return TRUE
	GLOB.postal_letter_cooldowns[user.ckey] = world.time + POSTAL_LETTER_COOLDOWN

/// Whether a letter taken by `user` would have anyone to go to: letters are never addressed to the one who takes them
/obj/lettermachine/proc/has_addressee(mob/living/user)
	for(var/mob/living/carbon/human/addressee in GLOB.player_list)
		if(addressee.stat != DEAD && addressee != user)
			return TRUE
	return FALSE

/// Hands the whole balance out in cash
/obj/lettermachine/attack_hand_secondary(mob/user, list/modifiers)
	. = ..()
	if(. == SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN)
		return
	if(money <= 0)
		say("На балансе пусто.")
		return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
	var/payout = money
	money = 0
	user.put_in_hands(new /obj/item/stack/dollar(loc, payout))
	user.log_message("took $[payout] out of [src]", LOG_ECON)
	say("Деньги выданы.")
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/obj/lettermachine/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_ATOM_EXAMINE, PROC_REF(examine_delivery_rules))

/obj/lettermachine/proc/examine_delivery_rules(atom/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	examine_list += span_notice("Письмо отдают адресату из рук в руки. Он распишется, и квитанцию можно сдать сюда.")
	examine_list += span_notice("[EXAMINE_HINT("ПКМ")] забирает внесённые деньги.")

/// Pays `user` for the delivery `receipt` records. FALSE when the receipt is not theirs
/obj/lettermachine/proc/pay_delivery(mob/living/user, obj/item/mark/receipt)
	if(receipt.courier_key != user.ckey)
		say("Квитанция выписана на другого курьера.")
		return FALSE
	user.put_in_hands(new /obj/item/stack/dollar(loc, POSTAL_DELIVERY_REWARD))
	user.log_message("was paid $[POSTAL_DELIVERY_REWARD] by [src] for delivering a letter to [receipt.recipient_name]", LOG_ECON)
	return TRUE

/obj/item/mark
	desc = "Расписка адресата в получении письма. Почтовый автомат платит по ней тому, кто письмо доставил."
	/// Ckey of the courier this receipt pays
	var/courier_key
	/// Who delivered the letter, as the recipient signed for it
	var/courier_name
	/// Who signed for the letter
	var/recipient_name

/obj/item/mark/Initialize(mapload, mob/living/courier, mob/living/recipient)
	// The upstream sprite is a wax seal; a receipt is a paper slip, on the floor too
	icon = 'icons/obj/service/bureaucracy.dmi'
	icon_state = "paperslip_words"
	onflooricon = null
	. = ..()
	// An opened letter drops a bare mark anyone could cash; receipts are written on delivery instead
	if(!courier)
		return INITIALIZE_HINT_QDEL
	courier_key = courier.ckey
	courier_name = courier.real_name
	recipient_name = recipient.real_name

/obj/item/mark/examine(mob/user)
	. = ..()
	. += span_notice("Письмо для [recipient_name] доставил [courier_name].")

/obj/item/letter
	/// Who is handing the letter over right now
	var/datum/weakref/offered_by
	/// When the hand-over was accepted, so a failed one does not count later
	var/offered_at

/obj/item/letter/on_offer_taken(mob/living/offerer, mob/living/taker)
	. = ..()
	if(.)
		return
	offered_by = WEAKREF(offerer)
	offered_at = world.time

/obj/item/letter/equipped(mob/user, slot, initial)
	. = ..()
	var/mob/living/courier = offered_by?.resolve()
	offered_by = null
	if(!courier || offered_at != world.time || user != mail_target_weakref?.resolve())
		return
	var/obj/item/mark/receipt = new(get_turf(courier), courier, user)
	courier.put_in_hands(receipt)
	to_chat(courier, span_notice("[capitalize(user.declent_ru(NOMINATIVE))] расписывается в получении."))
	to_chat(user, span_notice("Вы расписываетесь в получении письма."))

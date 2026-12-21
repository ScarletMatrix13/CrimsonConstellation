// CORVAX - The bank texts the card holder's phone about card purchases, ATM withdrawals and deposits, and says where they happened.
// The number is bound when the holder spawns into a job with a phone; otherwise the first phone the holder carries is used.

#define BANK_SMS_NUMBER "8800"
#define BANK_SMS_NAME "Банк"

/datum/bank_account
	/// Phone number that gets the bank's texts about card operations
	var/sms_phone_number

/datum/phone_conversation
	/// Name shown in the phone's conversation list for numbers that are not real phones (the bank)
	var/service_name

/obj/item/smartphone/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_PHONE_CONTACTS_INITIALIZED, PROC_REF(on_contacts_initialized))

/obj/item/smartphone/proc/on_contacts_initialized(datum/source, mob/living/carbon/owner, client/owner_client)
	SIGNAL_HANDLER
	var/mob/living/carbon/human/holder = owner
	if(istype(holder) && holder.account_id && sim_card?.phone_number)
		var/datum/bank_account/account = SSeconomy.bank_accounts_by_id["[holder.account_id]"]
		account?.sms_phone_number = sim_card.phone_number

/// "Machine, Area" for the bank's texts
/proc/bank_sms_place(atom/where)
	if(!where)
		return "место не указано"
	var/area_name = get_area_name(where)
	var/where_name = where.declent_ru(NOMINATIVE)
	return area_name ? "[capitalize(where_name)], [area_name]" : capitalize(where_name)

/// The phone that gets this account's texts: the bound number, else a phone carried by the account's holder
/datum/bank_account/proc/find_sms_phone()
	if(sms_phone_number)
		var/obj/item/smartphone/bound_phone = SSphones.get_phone_from_number(sms_phone_number)
		if(!QDELETED(bound_phone))
			return bound_phone
	if(!account_id)
		return null
	for(var/mob/living/carbon/human/holder as anything in GLOB.human_list)
		if(QDELETED(holder) || "[holder.account_id]" != "[account_id]")
			continue
		for(var/obj/item/smartphone/carried_phone in holder.get_all_contents())
			if(carried_phone.sim_card?.phone_number)
				sms_phone_number = carried_phone.sim_card.phone_number
				return carried_phone
	return null

/datum/bank_account/proc/send_bank_sms(text)
	var/obj/item/smartphone/phone = find_sms_phone()
	if(!phone)
		log_econ("Bank SMS for [account_holder] not sent, no phone: [text]")
		return
	if(!phone.takes_messages_from(BANK_SMS_NUMBER))
		return
	var/datum/phone_conversation/conversation = phone.get_conversation(BANK_SMS_NUMBER)
	if(!conversation)
		conversation = new(BANK_SMS_NAME, BANK_SMS_NUMBER)
		phone.conversations += conversation
	conversation.service_name = BANK_SMS_NAME
	conversation.add_message(text, FALSE)
	SStgui.update_uis(phone)
	addtimer(CALLBACK(phone, TYPE_PROC_REF(/obj/item/smartphone, after_text_received), BANK_SMS_NAME, text), 1 SECONDS)
	log_econ("Bank SMS for [account_holder] sent to [phone.sim_card?.phone_number]: [text]")

/// A card payment. item_name is optional: what was bought
/datum/bank_account/proc/sms_purchase(amount, item_name, atom/where)
	var/what = item_name ? " за «[item_name]»" : ""
	send_bank_sms("Списание [MONEY_SYMBOL][amount][what]. [bank_sms_place(where)]. Баланс: [MONEY_SYMBOL][account_balance]")

/datum/bank_account/proc/sms_withdrawal(amount, atom/where)
	send_bank_sms("Снятие наличных [MONEY_SYMBOL][amount]. [bank_sms_place(where)]. Баланс: [MONEY_SYMBOL][account_balance]")

/datum/bank_account/proc/sms_deposit(amount, atom/where)
	send_bank_sms("Пополнение [MONEY_SYMBOL][amount]. [bank_sms_place(where)]. Баланс: [MONEY_SYMBOL][account_balance]")

#undef BANK_SMS_NUMBER
#undef BANK_SMS_NAME

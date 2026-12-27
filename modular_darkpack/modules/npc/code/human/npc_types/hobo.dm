/mob/living/carbon/human/npc/hobo
	bloodquality = BLOOD_QUALITY_LOW
	old_movement = TRUE
	// CRIMSON EDIT ADDITION START - drug dealing
	drug_price = 0.5
	drug_purchase_limit = 1
	drug_purchase_reset_time = 20 MINUTES
	drug_sale_payout_cap = 100
	// CRIMSON EDIT ADDITION END - drug dealing

/mob/living/carbon/human/npc/hobo/generate_bank_balance()
	if(bank_balance_generated)
		return

	bank_balance_generated = TRUE
	bank_balance = rand(0, 50)

/mob/living/carbon/human/npc/hobo/Initialize(mapload)
	. = ..()

	var/datum/socialrole/assign_role = pick(/datum/socialrole/poormale, /datum/socialrole/poorfemale)
	AssignSocialRole(assign_role)

/mob/living/carbon/human/npc/guard
	staying = TRUE
	aggressive = TRUE
	my_weapon_type = /obj/item/gun/ballistic/automatic/pistol/darkpack/m1911
	my_backup_weapon_type = /obj/item/melee/baton/vamp

/mob/living/carbon/human/npc/guard/Initialize(mapload)
	. = ..()

	AssignSocialRole(/datum/socialrole/guard)
	equip_npc_handcuffs(/obj/item/restraints/handcuffs/cable/zipties)

/mob/living/carbon/human/npc/guard/Life()
	. = ..()

	if(IS_UNCONSCIOUS_OR_CRIT(src) || !prob(10))
		return

	INVOKE_ASYNC(src, PROC_REF(check_for_criminals))

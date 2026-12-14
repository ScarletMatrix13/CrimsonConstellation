/// Register pointing signals and grant actions on the owner.
/mob/living/carbon/human/proc/register_beastmaster_signals()
	if(!(locate(/datum/action/beastmaster_command/toggle_follow) in actions))
		var/datum/action/beastmaster_command/toggle_follow/toggle_follow = new()
		toggle_follow.Grant(src)
		var/datum/action/beastmaster_command/end_aggression/endaggro = new()
		endaggro.Grant(src)
		// CORVAX EDIT START
		var/datum/action/beastmaster_command/targeted/sic_em/sic_em = new()
		sic_em.Grant(src)
		// CORVAX EDIT END

/mob/living/carbon/human/proc/unregister_beastmaster_signals()
	//remove action buttons
	for(var/datum/action/beastmaster_command/beastmaster_cmd in actions)
		beastmaster_cmd.Remove(src)

/// Offer horde orders only while the owner controls at least one spirit or zombie.
/mob/living/carbon/human/proc/update_necromancy_commands()
	var/datum/action/beastmaster_command/attack_all/attack_all = locate() in actions
	var/datum/action/beastmaster_command/targeted/add_friend/add_friend = locate() in actions
	if(locate(/mob/living/basic/beastmaster/giovanni_zombie) in beastmaster_minions)
		if(!attack_all)
			attack_all = new()
			attack_all.Grant(src)
		if(!add_friend)
			add_friend = new()
			add_friend.Grant(src)
	else
		QDEL_NULL(attack_all)
		QDEL_NULL(add_friend)

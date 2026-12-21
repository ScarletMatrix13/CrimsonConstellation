SUBSYSTEM_DEF(loot)
	name = "Loot Activation"
	ss_flags = SS_NO_FIRE

	var/initial_delay = 10 MINUTES
	var/initial_variance = 5 MINUTES
	var/cooldown_base = 15 MINUTES
	var/cooldown_variance = 5 MINUTES
	var/cooldown_increment = 5 MINUTES

/datum/controller/subsystem/loot/Initialize()
	var/delay = initial_delay + rand(-initial_variance, initial_variance)
	addtimer(CALLBACK(src, PROC_REF(activate_batch)), delay)
	return SS_INIT_SUCCESS

/datum/controller/subsystem/loot/proc/activate_batch()
	var/list/inactive = list()
	for(var/datum/component/lootable/LC in GLOB.lootable_components)
		if(!LC.active)
			inactive += LC

	var/total = length(GLOB.lootable_components)
	var/initial_inactive = length(inactive)
	var/activated = 0

	if(initial_inactive)
		activated = min(initial_inactive, rand(20, 35))
		for(var/i in 1 to activated)
			var/datum/component/lootable/LC = pick_n_take(inactive)
			if(LC)
				LC.active = TRUE

	var/round_elapsed = world.time - SSticker.round_start_time
	var/timestamp = time2text(round_elapsed, "hh:mm:ss")

	log_game("LOOT: Активация лутбоксов — активировано [activated] из [total] (неактивных было: [initial_inactive]).")
	message_admins("\[[timestamp]\] Активировано [activated] лутбоксов из [initial_inactive] неактивных. ([total - initial_inactive + activated]/[total])")

	var/delay = cooldown_base + rand(-cooldown_variance, cooldown_variance)
	cooldown_base += cooldown_increment
	addtimer(CALLBACK(src, PROC_REF(activate_batch)), delay)

/datum/loot_tier
	var/min_successes
	var/max_successes
	var/list/loot

/datum/loot_tier/New(min_successes, max_successes, list/loot)
	. = ..()
	if(!isnum(min_successes) || min_successes < 1)
		CRASH("loot_tier: min_successes должен быть >= 1, получено [min_successes]")
	if(!isnull(max_successes) && max_successes < min_successes)
		CRASH("loot_tier: max_successes ([max_successes]) < min_successes ([min_successes])")
	if(!islist(loot) || !length(loot))
		CRASH("loot_tier: пустой список лута")
	src.min_successes = min_successes
	src.max_successes = max_successes
	src.loot = loot

/datum/loot_tier/proc/matches(successes)
	if(successes < min_successes)
		return FALSE
	if(!isnull(max_successes) && successes > max_successes)
		return FALSE
	return TRUE

/proc/make_loot_tier(min_successes, max_successes, list/loot)
	return new /datum/loot_tier(min_successes, max_successes, loot)

/proc/cmp_loot_tier_min(datum/loot_tier/a, datum/loot_tier/b)
	return a.min_successes - b.min_successes

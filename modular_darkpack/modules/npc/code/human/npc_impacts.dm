#define NPC_SHOVE_WINDOW (30 SECONDS)

/// Each character has a separate series on this victim. Weak keys do not
/// retain deleted bodies.
/datum/npc_shove_series
	var/count = 0
	var/last_shove

/mob/living/carbon/human/npc
	var/list/shove_series
	/// A melee hit can also throw its victim into a wall during afterattack().
	var/datum/weakref/last_melee_attacker
	var/last_melee_time
	var/datum/weakref/grab_thrower
	var/grab_throw_time

/// DISARM_HIT comes after the hand block check and can_disarm(). A weapon
/// such as a sledgehammer can shove as a side effect of its own attack.
/mob/living/carbon/human/npc/proc/on_npc_shove(datum/source, mob/living/shover, zone, obj/item/weapon)
	SIGNAL_HANDLER
	if(weapon || client || mind || stat == DEAD || QDELETED(shover) || shover == src)
		return
	if(isnpc(shover) && !shover.client && !shover.mind)
		return

	var/datum/weakref/key_ref = WEAKREF(shover)
	for(var/datum/weakref/actor as anything in shove_series)
		var/datum/npc_shove_series/old = shove_series[actor]
		if(world.time >= old.last_shove + NPC_SHOVE_WINDOW || !actor.resolve())
			shove_series -= actor
	var/datum/npc_shove_series/series = LAZYACCESS(shove_series, key_ref)
	if(!series)
		series = new
		LAZYSET(shove_series, key_ref, series)
	else if(series.last_shove == world.time)
		return
	series.last_shove = world.time
	series.count = min(4, series.count + 1)

	try_knock_weapon()
	if(QDELETED(src) || QDELETED(shover))
		return
	if(series.count >= 4 || danger_source == shover)
		Aggro(shover, provoked = TRUE)
		return
	if(danger_source || grab_response)
		return
	release_from_talk()
	cancel_talking()
	if(can_npc_speak())
		var/static/list/warnings = list("Эй! Прекрати толкаться.", "Перестаньте сейчас же!", "Вы что себе позволяете?!")
		addtimer(CALLBACK(src, PROC_REF(shove_warning), warnings[series.count]), 0, TIMER_UNIQUE | TIMER_STOPPABLE)

/mob/living/carbon/human/npc/proc/shove_warning(message)
	realistic_say(message)

#undef NPC_SHOVE_WINDOW

/// The aggression relay also reports attempts and misses. Listen for resolved
/// impacts separately, and only on NPCs that actually received a weapon.
/mob/living/carbon/human/npc/proc/register_weapon_impacts()
	RegisterSignal(src, COMSIG_HUMAN_GOT_PUNCHED, PROC_REF(on_npc_punched))
	RegisterSignal(src, COMSIG_MOVABLE_IMPACT, PROC_REF(on_npc_wall_impact))
	RegisterSignal(src, COMSIG_ATOM_HITBY, PROC_REF(on_npc_hit_by_item))

/mob/living/carbon/human/npc/proc/unregister_weapon_impacts()
	UnregisterSignal(src, list(COMSIG_HUMAN_GOT_PUNCHED, COMSIG_MOVABLE_IMPACT, COMSIG_ATOM_HITBY))
	last_melee_attacker = null

/mob/living/carbon/human/npc/proc/on_npc_punched(datum/source, mob/living/attacker, damage, attack_type, obj/item/bodypart/limb, armor_block)
	SIGNAL_HANDLER
	if(damage > 0 && armor_block < 100)
		record_melee_impact(attacker)

/mob/living/carbon/human/npc/attacked_by(obj/item/attacking_item, mob/living/user, list/modifiers, list/attack_modifiers)
	if(!length(drop_on_death_list))
		return ..()
	attack_modifiers ||= list()
	. = ..(attacking_item, user, modifiers, attack_modifiers)
	if(. > 0 && !QDELETED(src))
		record_melee_impact(user, attack_modifiers[MELEE_ROLL_FAILED])

/mob/living/carbon/human/npc/proc/record_melee_impact(mob/living/attacker, missed = FALSE)
	if(QDELETED(attacker) || attacker == src || !length(drop_on_death_list))
		return
	last_melee_time = world.time
	last_melee_attacker = WEAKREF(attacker)
	if(!missed)
		try_knock_weapon()

/mob/living/carbon/human/npc/proc/mark_grab_throw(mob/living/thrower)
	if(QDELETED(thrower) || thrower == src)
		return
	grab_thrower = WEAKREF(thrower)
	grab_throw_time = world.time

/mob/living/carbon/human/npc/proc/on_npc_wall_impact(datum/source, atom/obstacle, datum/thrownthing/flight, caught)
	SIGNAL_HANDLER
	// Potence shoves use gentle throws. The shove already has its own roll.
	if(caught || !flight || flight.gentle || !iswallturf(obstacle))
		return
	var/mob/living/thrower = flight.get_thrower()
	if(!istype(thrower) || thrower == src)
		return
	if(flight.start_time == last_melee_time && last_melee_attacker?.resolve() == thrower)
		return
	if(grab_thrower?.resolve() == thrower && world.time <= grab_throw_time + 1 SECONDS)
		try_drop_held_items_on_wall_impact()
		grab_thrower = null
		grab_throw_time = 0
	try_knock_weapon()

/mob/living/carbon/human/npc/proc/on_npc_hit_by_item(datum/source, atom/movable/missile, skipcatch, hitpush, blocked, datum/thrownthing/flight)
	SIGNAL_HANDLER
	if(blocked || !flight || flight.gentle || !isitem(missile) || missile.throwforce <= 0)
		return
	var/mob/living/thrower = flight.get_thrower()
	if(istype(thrower) && thrower != src)
		try_knock_weapon()

/// Pellets from a single shell share this set even when they arrive on
/// different ticks. Separate shots and separate victims still roll independently.
/obj/projectile
	var/list/npc_impact_targets

/obj/projectile/proc/first_npc_impact(atom/target)
	if(!npc_impact_targets)
		return TRUE
	var/datum/weakref/target_ref = WEAKREF(target)
	if(npc_impact_targets[target_ref])
		return FALSE
	npc_impact_targets[target_ref] = TRUE
	return TRUE

/mob/living/carbon/human/npc/apply_projectile_effects(obj/projectile/proj, def_zone, armor_check)
	var/roll_for_hit = length(drop_on_death_list) && armor_check < 100 && proj.damage > 0 && proj.firer != src && proj.first_npc_impact(src)
	. = ..()
	if(roll_for_hit && !QDELETED(src))
		try_knock_weapon()

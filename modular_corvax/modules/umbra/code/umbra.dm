/turf/open/umbra/zPassIn(direction)
	if(direction == DOWN)
		return TRUE
	return FALSE

/turf/open/umbra/zPassOut(direction)
	if(direction == DOWN)
		return TRUE
	return FALSE

/turf/open/umbra/Enter(atom/movable/movable, atom/oldloc)
	. = ..()
	if(.)
		movable.set_currently_z_moving(CURRENTLY_Z_FALLING_FROM_MOVE)

/turf/open/umbra/Entered(atom/movable/movable)
	. = ..()
	if(movable.set_currently_z_moving(CURRENTLY_Z_FALLING))
		zFall(movable, falling_from_move = TRUE)

/turf/open/umbra/initialize_occupant(atom/movable/occupant)
	. = ..()
	zfall_if_on_turf(occupant)

/turf/open/umbra/proc/zfall_if_on_turf(atom/movable/movable)
	if(QDELETED(movable) || movable.loc != src)
		return
	zFall(movable)

/// A single die against an easy difficulty: failure or botch on a fall leaves no body
/datum/storyteller_roll/umbra_fall
	bumper_text = "падение"
	difficulty = 3
	roll_output_type = ROLL_FLAG_ROLLER

/datum/storyteller_roll/umbra_fall/using_dice(mob/living/roller, atom/target)
	return 1

/turf/open/umbra
	/// Roll made for each mob that falls; anything below a success means no body is left
	var/static/datum/storyteller_roll/umbra_fall/fall_roll = new
	/// Brute dealt to the chest on landing; above the defibrillator limit, so a corpse needs treatment first
	var/fall_body_damage = 200
	/// Brute dealt to each leg on landing
	var/fall_leg_damage = 50

/// Health a mob that can enter torpor is kept above, so the landing itself never causes Final Death
#define UMBRA_FALL_TORPOR_MARGIN 25

/turf/open/umbra/zFall(atom/movable/falling, levels = 1, force = FALSE, falling_from_move = FALSE)
	if(falling.has_gravity() <= NEGATIVE_GRAVITY)
		return FALSE
	// Cars are anchored, so the stock check always refuses them: run it with anchoring allowed
	if(istype(falling, /obj/darkpack_car))
		force = !!falling.can_z_move(DOWN, src, null, ZMOVE_FALL_FLAGS | ZMOVE_ALLOW_ANCHORED)
	var/list/victims = get_fall_victims(falling)
	// The stock impact damage depends on posture and can kill outright; apply_fall_outcome() deals damage instead
	for(var/mob/living/victim as anything in victims)
		RegisterSignal(victim, COMSIG_LIVING_Z_IMPACT, PROC_REF(cancel_impact_damage), override = TRUE)
	. = ..(falling, levels * 100, force, falling_from_move)
	for(var/mob/living/victim as anything in victims)
		UnregisterSignal(victim, COMSIG_LIVING_Z_IMPACT)
	if(!.)
		return
	for(var/mob/living/victim as anything in victims)
		apply_fall_outcome(victim)

/// Signal proc for [COMSIG_LIVING_Z_IMPACT]: the landing damage is dealt by apply_fall_outcome()
/turf/open/umbra/proc/cancel_impact_damage(mob/living/source, levels, turf/impacted_turf)
	SIGNAL_HANDLER
	return ZIMPACT_CANCEL_DAMAGE

/// Living mobs that go down together with `falling`: itself, its buckled carrier and anyone riding inside
/turf/open/umbra/proc/get_fall_victims(atom/movable/falling)
	var/atom/movable/carrier = falling
	var/mob/living/falling_living = astype(falling)
	if(falling_living?.buckled)
		carrier = falling_living.buckled
	. = list()
	for(var/atom/movable/moving as anything in carrier.get_z_move_affected())
		if(isliving(moving))
			. |= moving
			continue
		for(var/mob/living/rider in moving)
			. |= rider

/// Mortals die and Kindred fall into torpor; with bad luck nothing is left to save
/turf/open/umbra/proc/apply_fall_outcome(mob/living/victim)
	if(QDELETED(victim) || victim.stat == DEAD || HAS_TRAIT(victim, TRAIT_TORPOR))
		return
	var/list/hits = list(BODY_ZONE_L_LEG = fall_leg_damage, BODY_ZONE_R_LEG = fall_leg_damage, BODY_ZONE_CHEST = fall_body_damage)
	for(var/zone in hits)
		var/damage = hits[zone]
		if(HAS_TRAIT(victim, TRAIT_CAN_ENTER_TORPOR))
			damage = min(damage, victim.health - (HEALTH_THRESHOLD_TORPOR_DEAD + UMBRA_FALL_TORPOR_MARGIN))
		if(damage > 0)
			victim.apply_damage(damage, BRUTE, zone, forced = TRUE)
	if(QDELETED(victim))
		return
	var/obliterated = fall_roll.st_roll(victim, victim) != ROLL_SUCCESS
	var/is_kindred = !!get_kindred_splat(victim)
	if(victim.mind)
		victim.log_message("fell into the Umbra and [is_kindred ? (obliterated ? "met Final Death" : "fell into torpor") : (obliterated ? "was gibbed" : "died")]", LOG_GAME)
	if(is_kindred)
		if(obliterated)
			victim.death()
		else
			victim.torpor(DAMAGE_TRAIT)
		return
	if(obliterated)
		victim.gib(DROP_ALL_REMAINS)
	else
		victim.death()

#undef UMBRA_FALL_TORPOR_MARGIN

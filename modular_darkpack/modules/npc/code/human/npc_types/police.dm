/mob/living/carbon/human/npc/police
	aggressive = TRUE
	my_backup_weapon_type = /obj/item/melee/baton/vamp
	var/mob/living/carbon/human/arresting_criminal
	var/mob/living/carbon/human/arrested_criminal
	var/was_staying_before_arrest = FALSE
	var/turf/arrest_destination
	var/list/arrest_targets
	var/list/police_attack_records

/mob/living/carbon/human/set_handcuffed(new_value)
	var/obj/item/restraints/handcuffs/old_cuffs = handcuffed
	. = ..()
	if(!old_cuffs || new_value || !src || QDELETED(src) || (!client && !mind))
		return
	for(var/mob/living/carbon/human/npc/police/officer in view(DEFAULT_SIGHT_DISTANCE, src))
		if(officer.z == z && !IS_UNCONSCIOUS_OR_CRIT(officer))
			officer.Aggro(src, attacked = FALSE, provoked = TRUE)
			officer.mark_arrest_target(src)

/datum/npc_police_attack
	var/count = 0
	var/lethal = FALSE
	var/last_attack

/mob/living/carbon/human/npc/police/Initialize(mapload)
	. = ..()

	AssignSocialRole(/datum/socialrole/police)
	st_set_stat(STAT_STAMINA, 3)
	st_set_stat(STAT_STRENGTH, 3)
	st_set_stat(STAT_DEXTERITY, 3)

/mob/living/carbon/human/npc/police/LateInitialize()
	. = ..()

	equip_npc_handcuffs()

/// A resident normally returns to its post even when staying. Custody takes
/// precedence over that return, but must not strand an officer in water.
/mob/living/carbon/human/npc/police/needs_route()
	if(arrested_criminal)
		return arrested_criminal.handcuffed && arrest_destination && loc != arrest_destination
	if(arresting_criminal && !npc_open_water(loc))
		return FALSE
	return ..()

/mob/living/carbon/human/npc/police/select_patrol_target()
	if(!arrested_criminal)
		return ..()
	if(!arrested_criminal.handcuffed)
		arrested_criminal = null
		arrest_destination = null
		reset_patrol()
		return
	if(!arrest_destination)
		arrest_destination = find_arrest_destination()
		reset_patrol()
	if(!arrest_destination)
		COOLDOWN_START(src, choose_path_cooldown, 5 SECONDS)
		return
	if(loc == arrest_destination)
		stop_npc_movement()
		reset_patrol()
		staying = TRUE
		return
	if(pulling != arrested_criminal)
		start_pulling(arrested_criminal, state = GRAB_AGGRESSIVE)
	if(!patrol_search)
		patrol_search = new(src, patrol_blocker, arrest_destination)
		patrol_blocker = null
	var/datum/npc_route_search/search = patrol_search
	var/list/steps = search.advance(src)
	if(patrol_search != search || !search.finished)
		return
	patrol_search = null
	if(!length(steps))
		COOLDOWN_START(src, choose_path_cooldown, 5 SECONDS)
		return
	patrol_access = search.access_info
	patrol_steps = steps
	swimming_to_shore = FALSE
	returning_to_post = FALSE
	patrol_anchor = loc
	walktarget = patrol_steps[1]
	face_atom(patrol_steps[length(patrol_steps)])

/mob/living/carbon/human/npc/police/Life()
	. = ..()

	if(arresting_criminal)
		return
	if(arrested_criminal)
		if(!QDELETED(arrested_criminal) && arrested_criminal.stat != DEAD && arrested_criminal.handcuffed)
			escort_arrested_criminal()
			return
		arrested_criminal = null
		arrest_destination = null
		stop_pulling()
		staying = was_staying_before_arrest
		COOLDOWN_RESET(src, choose_path_cooldown)
		SShumannpcpool.wake(src)

	if (IS_UNCONSCIOUS_OR_CRIT(src))
		return
	if (!prob(10))
		return

	INVOKE_ASYNC(src, PROC_REF(check_for_criminals))

/mob/living/carbon/human/npc/police/check_for_criminals()
	if(arresting_criminal || arrested_criminal)
		return
	return ..()

/mob/living/carbon/human/npc/police/respond_to_danger(mob/living/target)
	if(is_player_law_enforcement(target))
		end_combat()
		return
	if(isnpc(target) && !target.client && !target.mind)
		end_combat()
		return
	if(arresting_criminal && arresting_criminal != target)
		arresting_criminal = null
		staying = was_staying_before_arrest

	var/mob/living/carbon/human/human_target
	if(ishuman(target))
		human_target = target

	if(human_target && human_target.z == z && is_arrest_target(human_target))
		if(!Adjacent(human_target))
			face_atom(human_target)
			start_routine_walk(/datum/move_loop/has_target/dist_bound/move_to/npc_chase, human_target, 1)
			return

		if(!human_target.handcuffed && can_arrest_criminal(human_target))
			var/obj/item/restraints/handcuffs/cuffs = get_arrest_cuffs()
			arresting_criminal = human_target
			was_staying_before_arrest = staying
			staying = TRUE
			end_combat()
			stop_npc_movement()
			INVOKE_ASYNC(src, PROC_REF(attempt_criminal_arrest), human_target, cuffs)
			return

		if(!human_target.handcuffed)
			if(pulling != human_target)
				start_pulling(human_target, state = GRAB_AGGRESSIVE)
			end_combat()
			stop_npc_movement()
			return

	if(human_target && human_target.z == z && can_arrest_criminal(human_target))
		if(arresting_criminal == human_target)
			return

		if(!Adjacent(human_target))
			if(!pulledby)
				face_atom(human_target)
				start_routine_walk(/datum/move_loop/has_target/dist_bound/move_to/npc_chase, human_target, 1)
			return

		var/obj/item/restraints/handcuffs/cuffs = get_arrest_cuffs()
		arresting_criminal = human_target
		was_staying_before_arrest = staying
		staying = TRUE
		end_combat()
		stop_npc_movement()
		INVOKE_ASYNC(src, PROC_REF(attempt_criminal_arrest), human_target, cuffs)
		return

	if(iscarbon(target))
		var/mob/living/carbon/carbon_target = target
		if(carbon_target.handcuffed)
			end_combat()
			return

	return ..()

/mob/living/carbon/human/npc/police/proc/get_arrest_cuffs()
	if(istype(l_store, /obj/item/restraints/handcuffs))
		return l_store
	if(istype(r_store, /obj/item/restraints/handcuffs))
		return r_store

/proc/is_player_law_enforcement(mob/living/target)
	if(!ishuman(target) || !target.mind || !target.mind.assigned_role)
		return FALSE
	var/datum/job/role = target.mind.assigned_role
	return /datum/job_department/police in role.departments_list

/mob/living/carbon/human/npc/police/proc/mark_arrest_target(mob/living/carbon/human/target)
	if(!target || QDELETED(target) || target.stat == DEAD)
		return
	var/datum/weakref/target_ref = WEAKREF(target)
	for(var/datum/weakref/existing as anything in arrest_targets)
		if(existing == target_ref)
			return
	LAZYADD(arrest_targets, target_ref)

/mob/living/carbon/human/npc/police/proc/clear_arrest_target(mob/living/carbon/human/target)
	var/datum/weakref/target_ref = WEAKREF(target)
	for(var/datum/weakref/existing as anything in arrest_targets)
		if(existing == target_ref)
			arrest_targets -= existing
			break

/mob/living/carbon/human/npc/police/proc/is_arrest_target(mob/living/carbon/human/target)
	if(!target || QDELETED(target))
		return FALSE
	var/datum/weakref/target_ref = WEAKREF(target)
	for(var/datum/weakref/existing as anything in arrest_targets)
		if(existing == target_ref)
			return TRUE
	return FALSE

/mob/living/carbon/human/npc/police/proc/get_police_attack_record(mob/living/attacker)
	if(!attacker)
		return
	var/datum/weakref/attacker_ref = WEAKREF(attacker)
	var/datum/npc_police_attack/record = LAZYACCESS(police_attack_records, attacker_ref)
	if(!record)
		record = new
		LAZYSET(police_attack_records, attacker_ref, record)
	return record

/mob/living/carbon/human/npc/police/proc/record_police_attack(mob/living/attacker, lethal = FALSE)
	if(!ishuman(attacker) || is_player_law_enforcement(attacker))
		return FALSE
	var/datum/npc_police_attack/record = get_police_attack_record(attacker)
	if(record.last_attack && world.time >= record.last_attack + 30 SECONDS)
		record.count = 0
		record.lethal = FALSE
	record.count++
	record.last_attack = world.time
	record.lethal ||= lethal
	mark_arrest_target(attacker)
	if(record.lethal || record.count >= 4)
		clear_arrest_target(attacker)
		return TRUE
	return FALSE

/mob/living/carbon/human/npc/police/proc/is_arrestable_for_cuffs(mob/living/carbon/human/target)
	if(!target || QDELETED(target) || target.stat == DEAD)
		return FALSE
	if(IS_UNCONSCIOUS_OR_CRIT(target) || HAS_TRAIT(target, TRAIT_TORPOR))
		return TRUE
	if(target.has_status_effect(/datum/status_effect/incapacitating/stamcrit))
		return TRUE
	return target.get_stamina_loss() >= target.max_stamina

/mob/living/carbon/human/npc/police/handle_attacked(datum/source, atom/attacker, attack_flags)
	if(attack_flags & ATTACKER_SHOVING)
		return
	if(!isliving(attacker) || is_player_law_enforcement(attacker))
		return
	var/severe = record_police_attack(attacker)
	if(severe)
		Aggro(attacker, attacked = TRUE, provoked = TRUE)
	else
		respond_to_danger(attacker)

/mob/living/carbon/human/npc/police/on_npc_punched(datum/source, mob/living/attacker, damage, attack_type, obj/item/bodypart/limb, armor_block)
	SIGNAL_HANDLER
	if(damage > 0 && armor_block < 100)
		record_melee_impact(attacker)

/mob/living/carbon/human/npc/police/attacked_by(obj/item/attacking_item, mob/living/user, list/modifiers, list/attack_modifiers)
	if(!length(drop_on_death_list))
		. = ..()
	else
		. = ..(attacking_item, user, modifiers, attack_modifiers)
	if(. > 0 && !QDELETED(src) && istype(user))
		var/lethal = isgun(attacking_item) || (attacking_item?.force >= 15)
		record_police_attack(user, lethal)

/mob/living/carbon/human/npc/police/apply_projectile_effects(obj/projectile/proj, def_zone, armor_check)
	. = ..()
	if(!QDELETED(src) && proj?.firer && proj.damage > 0 && armor_check < 100)
		record_police_attack(proj.firer, TRUE)
		if(!is_arrest_target(proj.firer))
			Aggro(proj.firer, attacked = TRUE, provoked = TRUE)

/mob/living/carbon/human/npc/police/proc/find_arrest_destination()
	var/best
	var/best_distance = INFINITY
	for(var/turf/candidate as anything in get_area_turfs(/area/vtm/interior/police, z, subtypes = TRUE))
		if(!npc_safe_ground(candidate))
			continue
		var/distance = get_dist(src, candidate)
		if(distance < best_distance)
			best = candidate
			best_distance = distance
	return best

/mob/living/carbon/human/npc/police/proc/escort_arrested_criminal()
	if(!arrested_criminal || QDELETED(arrested_criminal) || !arrested_criminal.handcuffed)
		return
	if(!arrest_destination)
		arrest_destination = find_arrest_destination()
		reset_patrol()
	if(!arrest_destination)
		return
	if(loc == arrest_destination)
		staying = TRUE
		return
	if(pulling != arrested_criminal)
		start_pulling(arrested_criminal, state = GRAB_AGGRESSIVE)

/mob/living/carbon/human/npc/police/proc/can_arrest_criminal(mob/living/carbon/human/target)
	if(!target || QDELETED(target) || target.stat == DEAD || target.handcuffed || target.warrant_points > 5)
		return FALSE
	if(!target.canBeHandcuffed() || HAS_TRAIT(target, TRAIT_NO_CUFF))
		return FALSE
	if(!is_arrest_target(target) && !is_arrestable_for_cuffs(target))
		return FALSE
	return !isnull(get_arrest_cuffs())

/mob/living/carbon/human/npc/police/proc/attempt_criminal_arrest(mob/living/carbon/human/target, obj/item/restraints/handcuffs/cuffs)
	if(QDELETED(src) || arresting_criminal != target)
		return
	if(QDELETED(target) || QDELETED(cuffs))
		arresting_criminal = null
		staying = was_staying_before_arrest
		if(!QDELETED(target))
			Aggro(target)
		return
	if(target.stat == DEAD || (!is_arrest_target(target) && !is_arrestable_for_cuffs(target)) || !can_arrest_criminal(target))
		arresting_criminal = null
		staying = was_staying_before_arrest
		Aggro(target)
		return

	cuffs.attempt_to_cuff(target, src)
	// A direct attack may have interrupted this arrest during the do_after.
	if(QDELETED(src) || arresting_criminal != target)
		return

	arresting_criminal = null
	if(QDELETED(target) || target.stat == DEAD || (danger_source && danger_source != target))
		staying = was_staying_before_arrest
		return
	if(target.handcuffed)
		arrested_criminal = target
		start_pulling(target, state = GRAB_AGGRESSIVE)
		arrest_destination = find_arrest_destination()
		clear_arrest_target(target)
		end_combat()
		danger_source = null
		stop_npc_movement()
		reset_patrol()
		SShumannpcpool.wake(src)
		return

	staying = was_staying_before_arrest
	Aggro(target)

// There was a todo here for creating a npc that stands still. But it seems like we did implement that behavoir
/mob/living/carbon/human/npc/police/static
	// fights_anyway = TRUE
	staying = TRUE

/*
/mob/living/carbon/human/npc/police/Initialize(mapload)
	. = ..()

	if(prob(66))
		set_body_model(FAT_BODY_MODEL)
*/

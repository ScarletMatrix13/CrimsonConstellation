#define NPC_GRAB_WARNING (5 SECONDS)
#define NPC_GRAB_STRUGGLE (15 SECONDS)
#define NPC_GRAB_RESIST_CHANCE 20

/// Only held civilians and fighters need this state. Escalating the same grab
/// keeps its deadlines. No timer, polling list or allocation for other NPCs.
/datum/npc_grab
	var/warned = FALSE
	var/struggled = FALSE
	var/next_attempt
	var/mob/living/counter_target
	var/disarm = FALSE
	var/countering = FALSE

/mob/living/carbon/human/npc
	var/last_grab = -1.5 SECONDS
	var/datum/npc_grab/grab_response

/// Track real changes of holder. grabbedby() also fires for failed attempts.
/mob/living/carbon/human/npc/set_pulledby(new_pulledby)
	var/atom/movable/previous = pulledby
	. = ..()
	if(previous == pulledby || QDELETED(src))
		return
	var/datum/npc_grab/old_grab = grab_response
	if(old_grab?.counter_target)
		finish_counter(old_grab)
	else
		clear_grab_response()
	if(mind || client || stat == DEAD)
		return

	var/mob/living/holder = pulledby
	if(istype(holder) && (!isnpc(holder) || holder.client || holder.mind))
		last_grab = world.time
		grab_response = new
		grab_response.next_attempt = last_grab + 1.5 SECONDS
		cancel_talking()
		release_from_talk()
		if(inspection_site)
			reset_patrol()
		if(pursuit)
			forget_pursuit()
		SSnpcreactions.cancel(src)
		stop_npc_movement()
	else if(!pulledby && old_grab && isliving(previous) && !QDELETED(previous))
		released_from_grab(previous, old_grab)
	if(decision_batch || danger_source || pulledby)
		SShumannpcpool.wake(src)

/mob/living/carbon/human/npc/proc/clear_grab_response()
	var/datum/npc_grab/response = grab_response
	grab_response = null
	last_grab = initial(last_grab)
	if(response?.counter_target && pulling == response.counter_target)
		stop_pulling()

/// Only the grab itself may be ignored, never other sources of blocked hands.
/mob/living/carbon/human/npc/proc/can_fight_held(atom/target)
	if(!pulledby || !target || target != danger_source || (!aggressive && !has_weapon))
		return FALSE
	if(client || mind || IS_UNCONSCIOUS_OR_CRIT(src) || !isturf(loc) || !has_active_hand())
		return FALSE
	if(INCAPACITATED_IGNORING(src, INCAPABLE_GRAB) || (status_effects && IsIncapacitated()))
		return FALSE
	if(HAS_TRAIT(src, TRAIT_HANDS_BLOCKED) && !HAS_TRAIT_FROM_ONLY(src, TRAIT_HANDS_BLOCKED, CHOKEHOLD_TRAIT))
		return FALSE
	return !HAS_TRAIT(src, TRAIT_IMMOBILIZED) || HAS_TRAIT_FROM_ONLY(src, TRAIT_IMMOBILIZED, CHOKEHOLD_TRAIT)

/mob/living/carbon/human/npc/can_unarmed_attack()
	if(pulledby && can_fight_held(danger_source))
		return TRUE
	return ..()

/// A grab may have blocked pickup before the first combat turn. Allow
/// drawing the NPC's own weapon only. can_put_in_hand still checks the limb.
/mob/living/carbon/human/npc/put_in_hand_check(obj/item/item)
	if(pulledby && item && (item == my_weapon || item == my_backup_weapon) && !(mobility_flags & MOBILITY_PICKUP) \
		&& HAS_TRAIT_FROM_ONLY(src, TRAIT_HANDS_BLOCKED, CHOKEHOLD_TRAIT) && can_fight_held(danger_source))
		return !(SEND_SIGNAL(src, COMSIG_LIVING_TRY_PUT_IN_HAND, item) & COMPONENT_LIVING_CANT_PUT_IN_HAND)
	return ..()

/// The ordinary decision queue is the only source of voluntary attempts.
/// Moving the captive or clicking repeatedly cannot buy another roll.
/mob/living/carbon/human/npc/proc/handle_grab()
	var/datum/npc_grab/response = grab_response
	var/mob/living/holder = pulledby
	if(!response || !isliving(holder) || QDELETED(holder) || mind || client || IS_UNCONSCIOUS_OR_CRIT(src) || IsParalyzed())
		return
	if(!response.warned && world.time >= last_grab + NPC_GRAB_WARNING)
		response.warned = TRUE
		say_urgent((aggressive || has_weapon) ? "Отпусти, пока цел!" : "Отпусти меня!")
		if(grab_response != response || QDELETED(src))
			return

	if(!danger_source && aggressive && world.time >= last_grab + 1.5 SECONDS)
		Aggro(holder, provoked = TRUE)
	if(grab_response != response || QDELETED(src) || next_move > world.time)
		return

	if(can_resist() && !HAS_TRAIT(src, TRAIT_RESTRAINED) && !HAS_TRAIT(holder, TRAIT_CHARMER))
		var/overdue = !response.struggled && world.time > last_grab + NPC_GRAB_STRUGGLE
		if(overdue || world.time >= response.next_attempt)
			response.next_attempt = world.time + SShumannpcpool.wait
			if(overdue || prob(NPC_GRAB_RESIST_CHANCE))
				response.struggled = response.struggled || overdue
				execute_resist()
				return

	if(danger_source && (aggressive || has_weapon))
		respond_to_danger(danger_source)

/// An established fight wins over the occasional defensive blow. Never
/// credit a theft or a simple pull as the last hit for a murder warrant.
/mob/living/carbon/human/npc/proc/released_from_grab(mob/living/holder, datum/npc_grab/response)
	if(IS_UNCONSCIOUS_OR_CRIT(holder) || HAS_TRAIT(holder, TRAIT_CHARMER))
		return
	if(danger_source && (has_weapon || aggressive))
		return
	if(aggressive)
		if(response.warned)
			Aggro(holder, provoked = TRUE)
		return

	// One draw per prolonged hold. 92% leave, 7% strike once, at most
	// 1% try a disarm. A civilian never pursues someone just for a pull.
	var/choice = 100
	if(response.warned && ishuman(holder) && Adjacent(holder) && !get_active_held_item())
		choice = rand(1, 100)
	if(has_weapon && choice > 8)
		leave_holder(holder)
		return
	if(!Aggro(holder, provoked = TRUE) || pulledby || danger_source != holder || choice > 8)
		return
	var/obj/item/weapon = holder.get_active_held_item()
	response.disarm = choice == 1 && !has_weapon && (istype(weapon, /obj/item/gun) || weapon?.force > 0)
	response.counter_target = holder
	grab_response = response
	SSnpcreactions.cancel(src)

/// Armed civilians normally use the combat path. Here they only want distance.
/mob/living/carbon/human/npc/proc/leave_holder(mob/living/holder)
	fleeing_from = holder
	remember_combatant(holder)
	SShumannpcpool.wake(src)

#undef NPC_GRAB_WARNING
#undef NPC_GRAB_STRUGGLE
#undef NPC_GRAB_RESIST_CHANCE

/// A civilian who has just resisted still owes the normal action cooldown.
/mob/living/carbon/human/npc/proc/handle_counter(datum/npc_grab/response)
	var/mob/living/target = response.counter_target
	if(!can_counter(target))
		finish_counter(response)
		return
	if(response.countering || next_move > world.time || next_click >= world.time)
		return
	response.countering = TRUE
	INVOKE_ASYNC(src, PROC_REF(counter_once), response, target)

/mob/living/carbon/human/npc/proc/can_counter(mob/living/target)
	return !QDELETED(target) && target == danger_source && !IS_UNCONSCIOUS_OR_CRIT(target) \
		&& !IS_UNCONSCIOUS_OR_CRIT(src) && can_npc_move() && !incapacitated && !HAS_TRAIT(src, TRAIT_HANDS_BLOCKED) \
		&& !pulledby && isturf(loc) && isturf(target.loc) && Adjacent(target)

/mob/living/carbon/human/npc/proc/counter_once(datum/npc_grab/response, mob/living/target)
	var/obj/item/weapon = target.get_active_held_item()
	if(has_weapon && !prepare_npc_attack())
		finish_counter(response)
		return
	if(grab_response != response || !can_counter(target))
		finish_counter(response)
		return
	ClickOn(target, response.disarm ? "right=1" : null)
	if(grab_response != response || QDELETED(target))
		finish_counter(response)
		return
	mark_attacking(target)
	if(response.disarm && !QDELETED(weapon) && isturf(weapon.loc) && !pulling)
		try_counter_grab(response, target)
	finish_counter(response)

/// Stepping away during the cooldown must not turn a single blow into a chase.
/mob/living/carbon/human/npc/proc/finish_counter(datum/npc_grab/response)
	if(grab_response != response)
		return
	var/mob/living/target = response.counter_target
	clear_grab_response()
	if(danger_source != target || QDELETED(target) || mind || client || stat == DEAD)
		return
	if(has_weapon)
		end_combat()
		leave_holder(target)
	else if(!pulledby)
		SSnpcreactions.request(src, TRUE)

/// Only a successful disarm in reach can lead to this. Each stage uses
/// normal block checks and upgrade delays. Never start a second grab.
/mob/living/carbon/human/npc/proc/try_counter_grab(datum/npc_grab/response, mob/living/target)
	for(var/level in GRAB_PASSIVE to GRAB_KILL)
		sleep(max(world.tick_lag, next_move - world.time))
		if(grab_response != response || !can_counter(target) || next_move > world.time || target.get_active_held_item())
			return
		if(level == GRAB_PASSIVE)
			if(pulling || target.pulledby)
				return
		else if(pulling != target || grab_state != level - 1)
			return
		if(grab(target) != GRAB_SUCCESS || pulling != target || grab_state != level)
			return
		changeNext_move(CLICK_CD_MELEE)
	// Release even if the victim does not resist.
	sleep(1 SECONDS)

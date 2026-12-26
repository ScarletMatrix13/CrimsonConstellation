// DARKPACK TODO - This should include clans.

/**
 * # Subsplat
 *
 * Represents the "splats" described in splatbooks, e.g. clans, tribes, factions and kiths.
 * These are the "real" splats but we call them subsplats as we used that type path for what WW calls supernaturals
 * A more official term sometimes used, especially for games in the Chronicles of Darkness, is "character axis".
 *
 * These at present are only stored on splats as a var for a given subtype and requires mostly implementing its own handling for everything.
 */
/datum/subsplat
	abstract_type = /datum/subsplat

	/// Name of the splat
	var/name
	/// Description of what the splat is and what it does
	var/desc
	/// If set, the roleplay level that is displayed in preferences as a guide to players.
	var/roleplay_level
	/// ID for trait sources and whatnot
	var/id

	/// List of traits that are applied to members of this subsplat
	var/list/subsplat_traits = list()

	/// Typepath of keys for this subsplats's exclusive hideout
	var/obj/item/vamp/keys/subsplat_keys
	/// If we check the list of ids of city doors before granting the subsplat key
	var/check_doors_for_keys = TRUE

/datum/subsplat/proc/on_gain(mob/living/carbon/human/gaining_mob, datum/splat/gaining_splat, joining_round)
	SHOULD_CALL_PARENT(TRUE)

	// Applies on_join_round effects when a client logs into this mob
	if(joining_round)
		RegisterSignal(gaining_mob, COMSIG_MOB_LOGIN, PROC_REF(on_join_round))
		RegisterSignal(gaining_mob, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED, PROC_REF(apply_after_setup))

	// Add unique subsplat features as traits
	for (var/trait in subsplat_traits)
		ADD_TRAIT(gaining_mob, trait, SUBSPLAT_TRAIT)

/**
 * Undoes the effects of on_gain more or less
 * remove the effects of gaining the subsplat.
 *
 * Arguments:
 * * losing_mob - Human losing the subsplat.
 */
/datum/subsplat/proc/on_lose(mob/living/carbon/human/losing_mob)
	SHOULD_CALL_PARENT(TRUE)
	UnregisterSignal(losing_mob, list(COMSIG_MOB_LOGIN, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED))

	// Remove unique subsplat feature traits
	for (var/trait in subsplat_traits)
		REMOVE_TRAIT(losing_mob, trait, SUBSPLAT_TRAIT)

	return


/**
 * Applies subsplat-specific effects when the
 * mob that has the subsplat logs into their mob
 * at roundstart. Anything that's not innate
 * to the subsplat and more part of its social
 * structure or whatnot should go in here.
 *
 * Arguments:
 * * joining - Human with this subsplat joining the round.
 */
/datum/subsplat/proc/on_join_round(mob/living/carbon/human/joining)
	SIGNAL_HANDLER
	SHOULD_CALL_PARENT(TRUE)

	UnregisterSignal(joining, COMSIG_MOB_LOGIN)

/**
 * Applies anything that should only be applied when joining the round through late-start or round-start
 * This exludes spawning as a ghost and other such sources. This is for stuff like outfits or teleporting players to locations.
 *
 * Arguments:
 * * source - Human with this subsplat joining the round.
 */
/datum/subsplat/proc/apply_after_setup(mob/living/carbon/human/source)
	SIGNAL_HANDLER
	SHOULD_CALL_PARENT(TRUE)

	UnregisterSignal(source, COMSIG_HUMAN_CHARACTER_SETUP_FINISHED)

	// Login precedes job equipment on latejoin. Wait for the outfit in both spawn paths.
	if(!subsplat_keys || !check_doors_for_keys || !key_has_matching_door(subsplat_keys))
		return

	var/obj/item/vamp/keys/keys = new subsplat_keys(source)
	if(source.put_in_r_hand(keys) || source.put_in_l_hand(keys))
		return
	if(source.equip_in_one_of_slots(keys, list(LOCATION_LPOCKET, LOCATION_RPOCKET, LOCATION_BACKPACK), qdel_on_fail = FALSE, indirect_action = TRUE))
		return
	if(source.equip_to_storage(keys, ITEM_SLOT_ID, indirect_action = TRUE))
		return

	keys.forceMove(source.drop_location())
	// At roundstart the client may still be in the lobby.
	var/client/recipient = source.client || GLOB.directory[ckey(source.mind?.key)]
	if(recipient)
		to_chat(recipient, span_warning("Для ключей нет места. Они лежат у ваших ног."))

/// Displays description and roleplay level of the subsplat.
/datum/subsplat/proc/show_lore(mob/user)
	if(desc)
		to_chat(user, span_notice("[uppertext(get_display_name())]<br>[desc]"))
	if(roleplay_level)
		to_chat(user, span_notice("<br>УРОВЕНЬ ОТЫГРЫША: [roleplay_level] <br>Уровень отыгрыша показывает, насколько сложно играть таким персонажем. Всего их три: \"Для новичков\", \"Средний\" и \"Высокий\"."))

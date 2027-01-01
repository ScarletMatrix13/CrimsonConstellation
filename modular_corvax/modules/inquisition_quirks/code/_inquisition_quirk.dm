/**
 * Check for any job of the Society of Leopold, novices included.
 *
 * Arguments:
 * * job - Assigned job, or null before the character has a role.
 */
/proc/is_society_of_leopold_job(datum/job/job)
	return /datum/job_department/society_of_leopold in job?.departments_list

/**
 * Society merits for mortals, ghouls and kinfolk.
 */
/datum/quirk/darkpack/inquisition
	abstract_type = /datum/quirk/darkpack/inquisition
	allowed_splats = list(SPLAT_NONE, SPLAT_GHOUL, SPLAT_KINFOLK)

/**
 * Check the actual job at spawn, not just the saved preferences.
 *
 * Arguments:
 * * new_holder - Character about to receive this quirk.
 * * quirk_transfer - TRUE when moving an existing quirk to another body.
 * * client_source - Client that supplied the quirk, if any.
 * * unique - TRUE runs the one-time setup for a newly gained quirk.
 * * announce - TRUE shows the gain message for a new quirk.
 */
/datum/quirk/darkpack/inquisition/add_to_holder(mob/living/new_holder, quirk_transfer = FALSE, client/client_source, unique = TRUE, announce = TRUE)
	// The mind can reach a new body after its quirks, so a transfer has no job to check yet.
	if(!quirk_transfer && !is_society_of_leopold_job(new_holder?.mind?.assigned_role))
		return FALSE
	// A full splat takes precedence even if the body still has its former half splat.
	if(new_holder.get_full_splat())
		return FALSE
	return ..()

/**
 * Check whether a quirk limits this character to Inquisition jobs.
 *
 * Read unsaved changes for the active slot and stored names for all other slots.
 *
 * Arguments:
 * * slot - One-based character slot number.
 */
/datum/preferences/proc/slot_has_inquisition_quirk(slot)
	var/list/quirk_names = slot == default_slot ? all_quirks : savefile.get_entry("character[slot]")?["all_quirks"]
	for(var/quirk_name in quirk_names)
		if(ispath(SSquirks.quirks[quirk_name], /datum/quirk/darkpack/inquisition))
			return TRUE
	return FALSE

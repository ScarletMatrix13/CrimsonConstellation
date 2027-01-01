/**
 * Invisible ward on a doorway, window or ladder that keeps supernatural beings out.
 *
 * It stands on the turf, so it works when the door or the glass is gone.
 * It blocks both directions. The icon faces the street when there is one.
 * Ghosts see the object itself. The Society and those who tried to enter see an image of it.
 */
/obj/effect/sanctuary_ward
	name = "освящённый порог"
	desc = "Сверхъестественным существам трудно его переступить."
	icon = 'modular_corvax/modules/inquisition_quirks/icons/sanctuary.dmi'
	icon_state = "sanctuary_ward"
	invisibility = INVISIBILITY_OBSERVER
	anchored = TRUE
	/// Sanctuary this ward belongs to
	var/datum/sanctuary/sanctuary
	/// Shows the ward to everyone who knows about it
	var/datum/atom_hud/alternate_appearance/basic/sanctuary_ward/sight
	/// Image used by sight
	var/image/ward_image
	/// FALSE on ladders: people can step on the tile, and only climbing is tested
	var/blocks_steps = TRUE

/**
 * Arguments:
 * * mapload - TRUE when created with the map.
 * * icon_direction - Direction of the line on the floor.
 * * sanctuary - Sanctuary that owns this ward.
 */
/obj/effect/sanctuary_ward/Initialize(mapload, icon_direction, datum/sanctuary/sanctuary)
	. = ..()
	// The ward keeps the results of the rolls in its sanctuary and cannot work alone.
	if(!sanctuary)
		return INITIALIZE_HINT_QDEL
	src.sanctuary = sanctuary
	sanctuary.wards += src
	setDir(icon_direction)
	ward_image = image(icon, src, icon_state, dir = dir)
	// The image must not catch clicks meant for the door.
	ward_image.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	sight = add_alt_appearance(/datum/atom_hud/alternate_appearance/basic/sanctuary_ward, "sanctuary_ward", ward_image, NONE, sanctuary)
	// Glass can be broken and replaced during the round.
	RegisterSignals(loc, list(COMSIG_ATOM_EXITED, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON), PROC_REF(on_turf_changed))
	update_glass()

/obj/effect/sanctuary_ward/Destroy()
	sight = null
	ward_image = null
	if(sanctuary)
		sanctuary.wards -= src
		if(!length(sanctuary.wards) && !QDELETED(sanctuary))
			qdel(sanctuary)
		sanctuary = null
	return ..()

/**
 * React to glass that appeared on the tile or left it.
 *
 * Arguments:
 * * source - Turf of the ward.
 * * changed - Atom that appeared or left.
 */
/obj/effect/sanctuary_ward/proc/on_turf_changed(turf/source, atom/changed)
	SIGNAL_HANDLER
	if(istype(changed, /obj/structure/window))
		update_glass()

/**
 * Hide the line while glass closes the window. The ward itself keeps working.
 */
/obj/effect/sanctuary_ward/proc/update_glass()
	alpha = (locate(/obj/structure/window) in loc) ? 0 : 255
	ward_image.alpha = alpha

/obj/effect/sanctuary_ward/examine(mob/user)
	. = ..()
	if(isAdminObserver(user))
		. += span_notice("Создатель: [sanctuary.creator_name].")

/obj/effect/sanctuary_ward/CanAllowThrough(atom/movable/mover, border_dir)
	. = ..()
	if(blocks_steps && length(get_barred(mover)))
		return FALSE

/obj/effect/sanctuary_ward/Bumped(atom/movable/bumped_atom)
	. = ..()
	test_entry(bumped_atom)

/**
 * List the beings who still need a roll before the mover can enter. Return null if there are none.
 *
 * Riders and people inside a closet count too. Someone in the hands or bag of a mortal does not,
 * such as a vampire in the form of a rat: being carried in is an invitation.
 *
 * Arguments:
 * * mover - Atom that wants to enter.
 */
/obj/effect/sanctuary_ward/proc/get_barred(atom/movable/mover)
	// Mortals of the Inquisition can bring anyone in.
	if(is_host(mover) || is_host(mover.pulledby))
		return
	var/list/passengers = list(mover) + mover.buckled_mobs
	// A changed form keeps the original body inside. That body does not roll separately.
	if(!isliving(mover))
		passengers += mover.contents
	for(var/mob/living/being in passengers)
		if(is_supernatural_being(being) && !is_society_member(being) && !(sanctuary.get_key(being) in sanctuary.admitted))
			LAZYADD(., being)

/**
 * Check for a mortal member of the Inquisition.
 *
 * Arguments:
 * * candidate - Atom to check, or null.
 */
/obj/effect/sanctuary_ward/proc/is_host(atom/movable/candidate)
	if(!isliving(candidate) || issupernatural(candidate))
		return FALSE
	var/mob/living/person = candidate
	return is_society_of_leopold_job(person.mind?.assigned_role)

/**
 * Check for a ghoul or kinfolk of the Society of Leopold, who must be able to enter their own church.
 *
 * Vampires and shapeshifters get no exception, even if they keep a Society job.
 *
 * Arguments:
 * * being - Supernatural mob to check.
 */
/obj/effect/sanctuary_ward/proc/is_society_member(mob/living/being)
	if(!length(being.splats) || !is_society_of_leopold_job(being.mind?.assigned_role))
		return FALSE
	for(var/datum/splat/splat as anything in being.splats)
		if(splat.id != SPLAT_GHOUL && splat.id != SPLAT_KINFOLK)
			return FALSE
	return TRUE

/**
 * Check for a supernatural being, including one in an animal form that has no splats of its own.
 *
 * Arguments:
 * * being - Mob to check.
 */
/obj/effect/sanctuary_ward/proc/is_supernatural_being(mob/living/being)
	if(being.stat == DEAD)
		return FALSE
	if(issupernatural(being))
		return TRUE
	var/datum/status_effect/shapechange_mob/changed_form = locate() in being.status_effects
	if(changed_form)
		return issupernatural(changed_form.caster_mob)
	// The Animalism rat has no status effect. An ordinary rat has no mind.
	return istype(being, /mob/living/basic/mouse/vampire) && being.mind

/**
 * Roll for everyone who is barred. Return TRUE if the mover can enter.
 *
 * Arguments:
 * * mover - Atom that tried to enter.
 */
/obj/effect/sanctuary_ward/proc/test_entry(atom/movable/mover)
	. = TRUE
	for(var/mob/living/being as anything in get_barred(mover))
		if(!sanctuary.test_will(being))
			. = FALSE

/**
 * Test someone who climbs a ladder, and whoever they drag. Return TRUE if both can pass.
 *
 * Ladders move people without collisions, so the ladder has to ask.
 *
 * Arguments:
 * * climber - Mob that uses the ladder.
 */
/obj/effect/sanctuary_ward/proc/test_climber(mob/climber)
	. = test_entry(climber)
	if(climber.pulling && !test_entry(climber.pulling))
		return FALSE

/**
 * Ward on either end of a ladder that leads out of the home.
 */
/obj/effect/sanctuary_ward/ladder
	blocks_steps = FALSE

/**
 * Shows a ward to its creator, the Society of Leopold and those who tried to enter.
 */
/datum/atom_hud/alternate_appearance/basic/sanctuary_ward
	/// Sanctuary that decides who can see the ward
	var/datum/sanctuary/sanctuary

/**
 * Arguments:
 * * key - Text ID of this appearance on the ward.
 * * ward_image - Image shown to the viewers.
 * * options - AA_* flags.
 * * sanctuary - Sanctuary that owns the ward.
 */
/datum/atom_hud/alternate_appearance/basic/sanctuary_ward/New(key, image/ward_image, options = NONE, datum/sanctuary/sanctuary)
	// The parent checks every player at once and needs the sanctuary for that.
	src.sanctuary = sanctuary
	return ..()

/datum/atom_hud/alternate_appearance/basic/sanctuary_ward/Destroy()
	. = ..()
	sanctuary = null

/datum/atom_hud/alternate_appearance/basic/sanctuary_ward/mobShouldSee(mob/viewer)
	// Ghosts already see the ward itself.
	if(!isliving(viewer))
		return FALSE
	// Login checks this again after the job is assigned, so late arrivals see old wards too.
	return is_society_of_leopold_job(viewer.mind?.assigned_role) || (sanctuary.get_key(viewer) in sanctuary.known_to)

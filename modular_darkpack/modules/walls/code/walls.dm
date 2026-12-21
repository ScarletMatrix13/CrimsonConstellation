/obj/structure/window/fulltile
	icon = 'modular_darkpack/modules/deprecated/icons/obj/smooth_structures/window.dmi'

/obj/structure/window/reinforced/fulltile
	icon = 'modular_darkpack/modules/deprecated/icons/obj/smooth_structures/reinforced_window.dmi'

/obj/effect/wall_frill
	name = "wall frill"
	desc = "Hey how are you reading this."
	icon = 'modular_darkpack/modules/walls/icons/wallfrills.dmi'
	base_icon_state = "wall"
	plane = GAME_PLANE
	layer = ABOVE_ALL_MOB_LAYER
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/wall_frill/Initialize(mapload)
	. = ..()
	if(isnull(loc))
		. = INITIALIZE_HINT_QDEL
		CRASH("[type] created in nullspace, this should not happen!")
	update_seethrough()

/* If we want to have transpanecy for ALL mobs instead of just you.
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(update_alpha),
		COMSIG_ATOM_EXITED = PROC_REF(update_alpha),
	)
	AddElement(/datum/element/connect_loc, loc_connections)

/obj/effect/wall_frill/proc/update_alpha()
	if(locate(/mob/living) in get_turf(src))
		alpha = 128
	else
		alpha = 255
*/

/obj/effect/wall_frill/proc/update_seethrough()
	var/turf/our_turf = get_turf(src)
	var/datum/component/seethrough/comp = GetComponent(/datum/component/seethrough)
	// A solid tile cannot be occupied. Smoothing handles later density changes,
	// so there is no need to watch nine turfs when creating a frill here.
	if(our_turf.density)
		// If a passable tile was just closed, retain the component so pending
		// fade-out callbacks can still remove their images from clients.
		if(length(comp?.watched_turfs))
			comp.dismantle_perimeter()
		return

	if(!comp)
		AddComponent(/datum/component/seethrough, SEE_THROUGH_MAP_WALLS, perimeter_reset_timer = 24 HOURS)
	else if(!length(comp.watched_turfs))
		comp.setup_perimeter(src)

/turf/closed/wall/vampwall
	name = "old brick wall"
	desc = "Толстая кладка из старого кирпича. Отделяет одну комнату от другой."
	icon = 'modular_darkpack/modules/walls/icons/walls.dmi'
	icon_state = "wall-0"
	base_icon_state = "wall"
	abstract_type = /turf/closed/wall/vampwall
	opacity = TRUE
	density = TRUE
	smoothing_flags = SMOOTH_BITMASK
	smoothing_groups = SMOOTH_GROUP_CITY_WALL
	canSmoothWith = SMOOTH_GROUP_CITY_WALL

	baseturfs = /turf/open/floor/plating/concrete

	var/obj/effect/wall_frill/wall_frill
	var/frill_icon = /obj/effect/wall_frill::icon

/turf/closed/wall/vampwall/attackby(obj/item/W, mob/user, params)
	return

/turf/closed/wall/vampwall/attack_hand(mob/user)
	return

// CRIMSON EDIT ADD START - Welders no longer deconstruct city walls
/turf/closed/wall/vampwall/try_decon(obj/item/I, mob/user)
	if(I.tool_behaviour == TOOL_WELDER)
		to_chat(user, span_warning("Стена слишком прочная, её не прорезать."))
	return FALSE
// CRIMSON EDIT ADD END - Welders no longer deconstruct city walls

/turf/closed/wall/vampwall/mouse_drop_receive(atom/dropped, mob/user, params)
	. = ..()
	if(!isliving(user))
		return
	var/mob/living/living_user = user
	if(!living_user.combat_mode)
		//Adds the component only once. We do it here & not in Initialize() because there are tons of walls & we don't want to add to their init times
		LoadComponent(/datum/component/leanable, dropped)
	else
		if(get_dist(user, src) < 2)
			var/turf/user_turf = get_turf(user)
			var/turf/above_turf = GET_TURF_ABOVE(user_turf)
			if(living_user.can_z_move(UP, user_turf, above_turf, ZMOVE_STAIRS_FLAGS, user))
				climb_wall(user, above_turf)
			else
				to_chat(user, span_warning("Туда не забраться!"))

/turf/closed/wall/vampwall/proc/climb_wall(mob/living/user, turf/above_turf)
	if(user.body_position != STANDING_UP)
		return
	if(above_turf && istype(above_turf, /turf/open/openspace))
		to_chat(user, span_notice("Вы начинаете карабкаться наверх..."))
		add_fingerprint(user)
		// CRIMSON GRID ADDITION START | Makes the City Running gift climbing timer shorter
		var/climb_delay = 1 TURNS
		if(user.has_status_effect(/datum/status_effect/city_running)) //if city running is active make climbing faster
			climb_delay *= 0.25

		var/result = do_after(user, climb_delay, src) // CRIMSON EDIT - 682 - ORIGINAL: var/result = do_after(user, 1 TURNS, src)
		//CRIMSON GRID ADITTION END
		if(!result || HAS_TRAIT(user, LEANING_TRAIT))
			to_chat(user, span_notice("Вас отвлекли, и забраться не вышло."))
			return

		//(Botch, slip and take damage), (Fail, fail to climb), (Success, climb up successfully)

		var/datum/storyteller_roll/climbing/climb_roll = new()
		var/roll = climb_roll.st_roll(user, src)
		switch(roll)
			if(ROLL_BOTCH)
				user.ZImpactDamage(loc, 1)
				to_chat(user, span_warning("Вы срываетесь со стены!"))
				return
			if(ROLL_FAILURE)
				to_chat(user, span_warning("Забраться наверх не удалось."))
				return
			else
				user.zMove(UP, above_turf)
				var/turf/forward_turf = get_step(user.loc, user.dir)
				if(forward_turf && !forward_turf.density)
					user.forceMove(forward_turf)
					to_chat(user, span_notice("Вы забрались наверх."))

/turf/closed/wall/vampwall/ex_act(severity, target)
	return

#define CULL_JUNCTIONS (NORTH_JUNCTION|EAST_JUNCTION|WEST_JUNCTION|NORTHWEST_JUNCTION|NORTHEAST_JUNCTION)
/turf/closed/wall/vampwall/set_smoothed_icon_state(new_junction)
	. = ..()

	// Our wall is not generally visible.
	if((new_junction & CULL_JUNCTIONS) == CULL_JUNCTIONS)
		if(wall_frill)
			QDEL_NULL(wall_frill)
		return

	if(!wall_frill)
		var/turf/north = get_step(src, NORTH)
		if(isnull(north)) // edge of the map
			return
		wall_frill = new(north)
		wall_frill.icon = frill_icon
		wall_frill.name = name
		wall_frill.desc = desc
	else
		// New frills already did this in Initialize().
		wall_frill.update_seethrough()
	wall_frill.icon_state = icon_state

#undef CULL_JUNCTIONS

/turf/closed/wall/vampwall/Destroy()
	. = ..()
	if(wall_frill)
		QDEL_NULL(wall_frill)

/turf/closed/wall/vampwall/rich
	name = "rich-looking wall"
	desc = "Толстая кладка из дорогого кирпича. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/rich/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/rich/frill.dmi'

/turf/closed/wall/vampwall/rich/old
	name = "old rich-looking wall"
	desc = "Толстая кладка из старого кирпича. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/rich_old/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/rich_old/frill.dmi'

/turf/closed/wall/vampwall/brick_old
	icon = 'icons/obj/smooth_structures/darkpack/wall/brick_old/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/brick_old/frill.dmi'

/turf/closed/wall/vampwall/junk
	name = "junk brick wall"
	desc = "Толстая кладка из грязного кирпича. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/junk/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/junk/frill.dmi'

/turf/closed/wall/vampwall/junk/alt
	icon = 'icons/obj/smooth_structures/darkpack/wall/junk_alt/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/junk_alt/frill.dmi'

/turf/closed/wall/vampwall/market
	name = "concrete wall"
	desc = "Массивная бетонная плита. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/market/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/market/frill.dmi'

/turf/closed/wall/vampwall/old
	name = "old brick wall"
	desc = "Толстая кладка из старого кирпича. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/old/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/old/frill.dmi'

/turf/closed/wall/vampwall/painted
	name = "painted brick wall"
	desc = "Толстая кладка из крашеного кирпича. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/painted/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/painted/frill.dmi'

/turf/closed/wall/vampwall/brick
	name = "brick wall"
	desc = "Толстая кирпичная кладка. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/brick/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/brick/frill.dmi'

/turf/closed/wall/vampwall/redbrick
	name = "red brick wall"
	desc = "Толстая кладка из красного кирпича. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/red_brick/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/red_brick/frill.dmi'

/turf/closed/wall/vampwall/city
	name = "wall"
	desc = "Толща бетона и кирпича. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/city/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/city/frill.dmi'

/turf/closed/wall/vampwall/metal
	name = "metal wall"
	desc = "Массивный лист металла. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/metal/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/metal/frill.dmi'

/turf/closed/wall/vampwall/metal/reinforced
	name = "reinforced metal wall"
	desc = "Массивный лист армированного металла. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/metal_reinforced/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/metal_reinforced/frill.dmi'

/turf/closed/wall/vampwall/metal/alt
	name = "metal wall"
	desc = "Массивный лист металла. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/metal_alt/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/metal_alt/frill.dmi'

/turf/closed/wall/vampwall/metal/glass
	name = "metal wall"
	desc = "Массивный лист металла. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/metal_glass/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/metal_glass/frill.dmi'
	opacity = FALSE

/turf/closed/wall/vampwall/bar
	name = "dark brick wall"
	desc = "Толстая кирпичная кладка. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/bar/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/bar/frill.dmi'

/turf/closed/wall/vampwall/wood
	name = "wood wall"
	desc = "Стена из грязных брёвен. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/wood/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/wood/frill.dmi'

/turf/closed/wall/vampwall/rust
	name = "rusty wall"
	desc = "Массивный лист ржавого металла. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/rust/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/rust/frill.dmi'

/turf/closed/wall/vampwall/dirtywood
	name = "dirty wood wall"
	desc = "Массивный лист бурого металла. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/wood_dirty/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/wood_dirty/frill.dmi'

/turf/closed/wall/vampwall/green
	name = "green wall"
	desc = "Массивный лист зелёного металла. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/green/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/green/frill.dmi'

/turf/closed/wall/vampwall/rustbad
	name = "rusty wall"
	desc = "Массивный лист ржавого металла. Отделяет одну комнату от другой."
	icon = 'icons/obj/smooth_structures/darkpack/wall/rustbad/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/rustbad/frill.dmi'

/turf/closed/wall/vampwall/rock
	name = "rock wall"
	desc = "Скальная гряда, отрезающая целый район."
	//icon = 'icons/obj/smooth_structures/darkpack/wall/rock/wall.dmi'
	icon = 'modular_darkpack/modules/walls/icons/rock_wall.dmi' // Unfortuante case where its autocutting is a bit lacking so I manually edit it.
	frill_icon = 'icons/obj/smooth_structures/darkpack/wall/rock/frill.dmi'

/*
/turf/closed/wall/vampwall/rock/brown
	icon = 'icons/obj/smooth_structures/darkpack/mojave/rock_brown/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/mojave/rock_brown/frill.dmi'

/turf/closed/wall/vampwall/rock/brown/full
	icon = 'icons/obj/smooth_structures/darkpack/mojave/rock_brown_full/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/mojave/rock_brown_full/frill.dmi'

/turf/closed/wall/vampwall/mojave/brick
	icon = 'icons/obj/smooth_structures/darkpack/mojave/brick/wall.dmi'
	frill_icon = 'icons/obj/smooth_structures/darkpack/mojave/brick/frill.dmi'
*/

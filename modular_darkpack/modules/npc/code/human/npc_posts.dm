/// Residents share the original connected footprint of their building.
/// Once there is a breach, new neighbours do not become part of the old building.
GLOBAL_LIST_EMPTY(npc_buildings)

/mob/living/carbon/human/npc
	/// Null for passers-by, even after they enter a shop during a fight.
	var/turf/home_post
	/// May differ from home_post while the original room is damaged or inaccessible.
	var/turf/duty_post
	var/datum/npc_building/home_building

/// Called once after map objects (including stairs) have initialized.
/mob/living/carbon/human/npc/proc/assign_npc_post()
	var/turf/origin = get_turf(src)
	if(!origin)
		return
	if(npc_building_floor(origin))
		home_building = GLOB.npc_buildings[origin]
		if(!home_building)
			home_building = new(origin)
		if(is_private_guard())
			home_building.index_staff_entrances()
	else if(!staying)
		return
	home_post = origin
	duty_post = origin

/// The public sewer tunnels are not one enormous building connecting every basement.
/proc/npc_building_floor(turf/tile)
	if(!isopenturf(tile) || tile.density || is_space_or_openspace(tile))
		return FALSE
	var/area/room = tile.loc
	return istype(room, /area/vtm) && !room.outdoors && room.type != /area/vtm/interior/sewer && !npc_open_water(tile)

/// Doors (even locked ones) connect rooms structurally. Furniture is movable.
/// Window borders and walls still separate buildings that happen to share an area.
/proc/npc_same_structure(turf/from, turf/destination, direction)
	if(!npc_building_floor(destination))
		return FALSE
	for(var/obj/structure/window/pane in from)
		if(pane.density && (pane.fulltile || pane.dir == direction))
			return FALSE
	for(var/obj/structure/window/pane in destination)
		if(pane.density && (pane.fulltile || pane.dir == REVERSE_DIR(direction)))
			return FALSE
	return TRUE

/// Store links by landing, not by stair object. A rebuilt flight can be used again.
/datum/npc_building
	var/list/stair_links = list()
	/// Also the work queue during the initial flood. A scraped floor often has
	/// no damage flag: remember whether bare concrete was already there.
	var/list/original_floors = list()
	var/recheck_ruins_at = 0

/// Map stairs are indexed once, after atom initialization. No object references
/// survive here. Each actual crossing rechecks both ends of the flight.
/proc/npc_stair_landings()
	var/static/list/links
	if(links)
		return links
	links = list()
	for(var/obj/structure/stairs/stair as anything in GLOB.stairs)
		if(!stair.isTerminator())
			continue
		var/turf/lower = get_turf(stair)
		var/turf/upper = get_step_multiz(stair, stair.dir | UP)
		if(!upper)
			continue
		LAZYADD(links[lower], upper)
		LAZYADD(links[upper], lower)

	return links

/datum/npc_building/New(turf/origin)
	var/list/links = npc_stair_landings()
	original_floors[origin] = origin.type
	GLOB.npc_buildings[origin] = src
	var/index = 1
	while(index <= length(original_floors))
		var/turf/tile = original_floors[index++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(tile, direction)
			if(!next || GLOB.npc_buildings[next] || !npc_same_structure(tile, next, direction))
				continue
			GLOB.npc_buildings[next] = src
			original_floors[next] = next.type
		for(var/turf/landing as anything in links[tile])
			if(!npc_building_floor(landing) || (GLOB.npc_buildings[landing] && GLOB.npc_buildings[landing] != src))
				continue
			LAZYADD(stair_links[tile], landing)
			if(!GLOB.npc_buildings[landing])
				GLOB.npc_buildings[landing] = src
				original_floors[landing] = landing.type

/// Only a real flight with an intact landing can connect two floors. Return the
/// horizontal step the mover must take. Stairs and gravity perform the Z move.
/mob/living/carbon/human/npc/proc/npc_stair_step(turf/from, turf/destination)
	if(!home_building || !(destination in home_building.stair_links[from]))
		return
	var/ascending = !!(get_dir_multiz(from, destination) & UP)
	var/turf/lower = ascending ? from : destination
	var/turf/upper = ascending ? destination : from
	var/obj/structure/stairs/stair = locate() in lower
	if(!stair || !stair.isTerminator() || get_step_multiz(stair, stair.dir | UP) != upper)
		return
	var/turf/opening = get_step_multiz(stair, UP)
	if(!isopenspaceturf(opening) || !npc_safe_ground(destination) || destination.is_blocked_turf(exclude_mobs = (from != loc)))
		return
	if(ascending)
		if(can_z_move(UP, lower, opening, z_move_flags = ZMOVE_ALLOW_BUCKLED) && !can_z_move(DOWN, upper, z_move_flags = ZMOVE_FALL_FLAGS))
			return get_step(stair, stair.dir)
	else if(can_z_move(DOWN, opening, lower, z_move_flags = ZMOVE_FALL_FLAGS))
		return opening

/datum/npc_building/proc/intact_floor(turf/open/tile)
	if(!tile || !original_floors[tile] || !npc_building_floor(tile) || !npc_safe_ground(tile) || tile.broken || tile.burnt)
		return FALSE
	// The soil exposed by a blast is walkable, but it cannot replace a room.
	// Keep originally earthen areas eligible for a post.
	if(istype(tile, /turf/open/misc/dirt) && ispath(original_floors[tile], /turf/open/floor))
		return FALSE
	if(tile.type == /turf/open/floor/plating/concrete || tile.type == /turf/open/floor/plating)
		return original_floors[tile] == tile.type
	return TRUE

/// An isolated slab surrounded by ruins is not a surviving room.
/datum/npc_building/proc/intact_room(turf/tile)
	if(!intact_floor(tile))
		return FALSE
	if(length(original_floors) == 1)
		return TRUE
	for(var/direction in GLOB.cardinals)
		if(intact_floor(get_step(tile, direction)))
			return TRUE
	return FALSE

/// No path attempts into a completely destroyed building. Check for repairs
/// at most once a minute for the whole building, even if it housed many NPCs.
/datum/npc_building/proc/has_shelter()
	if(world.time < recheck_ruins_at)
		return FALSE
	for(var/turf/tile as anything in original_floors)
		if(intact_room(tile))
			return TRUE
	recheck_ruins_at = world.time + 1 MINUTES
	return FALSE

/// Damage can leave a walkable surface without a usable post. Doors, stairs
/// and places already occupied by another guard are poor replacements.
/mob/living/carbon/human/npc/proc/npc_safe_post(turf/open/tile)
	if(home_building)
		if(!home_building.intact_room(tile))
			return FALSE
	else if(tile != home_post || !npc_safe_ground(tile) || tile.broken || tile.burnt)
		return FALSE
	if(tile.is_blocked_turf(source_atom = src))
		return FALSE
	return !(locate(/obj/structure/vampdoor) in tile) && !(locate(/obj/structure/stairs) in tile)

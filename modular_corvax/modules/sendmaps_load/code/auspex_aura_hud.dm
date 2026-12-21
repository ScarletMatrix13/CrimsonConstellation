// The widest regular view is 24x20 with Heightened Senses, 12 tiles from the centre, plus a margin for sprites over the screen edge
#define AURA_SIGHT_RANGE 14

/datum/atom_hud/data/auspex_aura
	var/list/datum/aura_sight/sight_by_viewer = list()

/datum/atom_hud/data/auspex_aura/show_to(mob/new_viewer)
	if(new_viewer && !hud_users_all_z_levels[new_viewer])
		sight_by_viewer[new_viewer] = new /datum/aura_sight(src, new_viewer)
	return ..()

/datum/atom_hud/data/auspex_aura/hide_from(mob/former_viewer, absolute = FALSE)
	. = ..()
	if(!former_viewer || hud_users_all_z_levels[former_viewer])
		return
	var/datum/aura_sight/sight = sight_by_viewer[former_viewer]
	if(sight)
		sight_by_viewer -= former_viewer
		qdel(sight)

/// Mobs without an aura image, observers among them, have nothing to show
/datum/atom_hud/data/auspex_aura/add_atom_to_hud(atom/new_hud_atom)
	if(!new_hud_atom?.hud_list?[AUSPEX_AURA_HUD])
		return FALSE
	return ..()

/datum/atom_hud/data/auspex_aura/add_atom_to_single_mob_hud(mob/requesting_mob, atom/hud_atom)
	if(sees_aura_of(requesting_mob, hud_atom))
		return ..()

/datum/atom_hud/data/auspex_aura/add_all_atoms_to_single_mob_hud(mob/requesting_mob, list/atom/hud_atoms)
	var/list/atom/near_atoms = list()
	for(var/atom/hud_atom as anything in hud_atoms)
		if(sees_aura_of(requesting_mob, hud_atom))
			near_atoms += hud_atom
	return ..(requesting_mob, near_atoms)

/datum/atom_hud/data/auspex_aura/add_atom_to_all_mob_huds(list/mob/requesting_mobs, atom/hud_atom)
	var/list/mob/near_viewers = list()
	for(var/mob/requesting_mob as anything in requesting_mobs)
		if(sees_aura_of(requesting_mob, hud_atom))
			near_viewers += requesting_mob
	return ..(near_viewers, hud_atom)

/datum/atom_hud/data/auspex_aura/add_single_hud_category_on_atom(atom/hud_atom, hud_category_to_add)
	if(!hud_atoms_all_z_levels[hud_atom] || !hud_atom.active_hud_list?[hud_category_to_add] || QDELING(hud_atom) || !(hud_category_to_add in hud_icons))
		return ..()
	var/turf/atom_turf = get_turf(hud_atom)
	if(!atom_turf)
		return FALSE
	add_atom_to_all_mob_huds(get_hud_users_for_z_level(atom_turf.z), hud_atom)
	return TRUE

/datum/atom_hud/data/auspex_aura/on_look_z_level_changed(atom/movable/user, turf/old_turf, turf/new_turf)
	var/datum/aura_sight/sight = sight_by_viewer[user]
	sight?.refresh(new_turf)
	return ..()

/datum/atom_hud/data/auspex_aura/proc/sees_aura_of(mob/viewer, atom/hud_atom)
	var/datum/aura_sight/sight = sight_by_viewer[viewer]
	if(!sight)
		return FALSE
	var/datum/spatial_grid_cell/aura_cell = SSspatial_grid.get_cell_of(hud_atom)
	return aura_cell && sight.watched_cells[aura_cell]

/datum/atom_hud/data/auspex_aura/proc/is_showing_to(mob/viewer)
	return hud_users_all_z_levels[viewer] && !queued_to_see[viewer]

/datum/aura_sight
	var/datum/atom_hud/data/auspex_aura/hud
	var/mob/viewer
	var/list/datum/spatial_grid_cell/watched_cells = list()

/datum/aura_sight/New(datum/atom_hud/data/auspex_aura/hud, mob/viewer)
	. = ..()
	src.hud = hud
	src.viewer = viewer
	RegisterSignal(viewer, COMSIG_MOVABLE_MOVED, PROC_REF(on_viewer_moved))
	var/static/list/container_connections = list(
		COMSIG_MOVABLE_MOVED = PROC_REF(on_viewer_moved),
	)
	AddComponent(/datum/component/connect_containers, viewer, container_connections)
	refresh()

/datum/aura_sight/Destroy(force)
	hud = null
	viewer = null
	watched_cells = null
	return ..()

/datum/aura_sight/proc/on_viewer_moved(datum/source)
	SIGNAL_HANDLER
	refresh()

/datum/aura_sight/proc/refresh(turf/view_turf)
	view_turf ||= get_view_turf()
	var/list/datum/spatial_grid_cell/new_cells = list()
	if(view_turf)
		var/z_level = view_turf.z
		for(var/levels_below in 0 to 10)
			for(var/datum/spatial_grid_cell/cell as anything in SSspatial_grid.get_cells_in_range(locate(view_turf.x, view_turf.y, z_level), AURA_SIGHT_RANGE))
				new_cells[cell] = TRUE
			if(!SSmapping.level_trait(z_level, ZTRAIT_DOWN))
				break
			z_level--

	var/list/datum/spatial_grid_cell/added_cells = new_cells - watched_cells
	var/list/datum/spatial_grid_cell/removed_cells = watched_cells - new_cells
	watched_cells = new_cells
	for(var/datum/spatial_grid_cell/cell as anything in removed_cells)
		UnregisterSignal(cell, list(SPATIAL_GRID_CELL_ENTERED(SPATIAL_GRID_CONTENTS_TYPE_HEARING), SPATIAL_GRID_CELL_EXITED(SPATIAL_GRID_CONTENTS_TYPE_HEARING)))
		hide_auras_in(cell.hearing_contents)
	for(var/datum/spatial_grid_cell/cell as anything in added_cells)
		RegisterSignal(cell, SPATIAL_GRID_CELL_ENTERED(SPATIAL_GRID_CONTENTS_TYPE_HEARING), PROC_REF(on_cell_entered))
		RegisterSignal(cell, SPATIAL_GRID_CELL_EXITED(SPATIAL_GRID_CONTENTS_TYPE_HEARING), PROC_REF(on_cell_exited))
		show_auras_in(cell.hearing_contents)

/// Looking up or down moves the view a level, the same way the base HUD follows it
/datum/aura_sight/proc/get_view_turf()
	var/turf/viewer_turf = get_turf(viewer)
	var/turf/look_turf = get_turf(astype(viewer, /mob/living)?.looking_holder)
	if(!viewer_turf || !look_turf)
		return viewer_turf
	return locate(viewer_turf.x, viewer_turf.y, look_turf.z)

/datum/aura_sight/proc/on_cell_entered(datum/source, entering)
	SIGNAL_HANDLER
	show_auras_in(islist(entering) ? entering : list(entering))

/datum/aura_sight/proc/on_cell_exited(datum/source, exiting)
	SIGNAL_HANDLER
	hide_auras_in(islist(exiting) ? exiting : list(exiting))

/datum/aura_sight/proc/show_auras_in(list/movables)
	if(!hud.is_showing_to(viewer))
		return
	for(var/atom/movable/thing as anything in movables)
		if(hud.hud_atoms_all_z_levels[thing])
			hud.add_atom_to_single_mob_hud(viewer, thing)

/datum/aura_sight/proc/hide_auras_in(list/movables)
	for(var/atom/movable/thing as anything in movables)
		if(hud.hud_atoms_all_z_levels[thing] && !hud.sees_aura_of(viewer, thing))
			hud.remove_atom_from_single_hud(viewer, thing)

#undef AURA_SIGHT_RANGE

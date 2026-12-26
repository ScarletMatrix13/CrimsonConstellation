PROCESSING_SUBSYSTEM_DEF(turf_fire)
	name = "Turf Fire"
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	wait = 1 SECONDS
	/// Incomplete coverage (e.g. during map load) requires the ordinary lookup.
	var/indexed_npc_fires = 0

/// Number of active fires whose sight radius intersects this cell. A positive
/// count is only a hint. Individual NPCs still need the real view() check.
/datum/spatial_grid_cell
	var/nearby_turf_fires = 0

/obj/effect/abstract/turf_fire
	var/list/npc_alert_cells

/obj/effect/abstract/turf_fire/proc/index_for_npcs()
	if(!SSspatial_grid.initialized || !isturf(loc))
		SShumannpcpool.fire_dirty = TRUE
		return
	npc_alert_cells = SSspatial_grid.get_cells_in_range(src, DEFAULT_SIGHT_DISTANCE)
	for(var/datum/spatial_grid_cell/cell as anything in npc_alert_cells)
		if(!cell.nearby_turf_fires)
			SShumannpcpool.fire_dirty = TRUE
		cell.nearby_turf_fires++
	SSturf_fire.indexed_npc_fires++

/obj/effect/abstract/turf_fire/proc/unindex_for_npcs()
	if(!npc_alert_cells)
		return
	for(var/datum/spatial_grid_cell/cell as anything in npc_alert_cells)
		cell.nearby_turf_fires--
	npc_alert_cells = null
	SSturf_fire.indexed_npc_fires--

/obj/effect/abstract/turf_fire/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	if(npc_alert_cells)
		unindex_for_npcs()
		index_for_npcs()
	return ..()

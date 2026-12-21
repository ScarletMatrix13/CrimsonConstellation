/// A player this close to a spawn point keeps an animal from appearing there
#define WILDLIFE_HIDDEN_RANGE 9

/// Brings hunted game back to where the map placed it, one animal of each kind per fire
SUBSYSTEM_DEF(wildlife)
	name = "Wildlife"
	wait = 3 MINUTES
	ss_flags = SS_NO_INIT | SS_BACKGROUND
	runlevels = RUNLEVEL_GAME
	/// Animal types that come back
	var/list/respawn_types = list(
		/mob/living/basic/deer,
		/mob/living/basic/goose,
		/mob/living/basic/rabbit,
	)
	/// Type = turfs the map placed animals of that type on
	var/list/spawn_points = list()
	/// Type = how many the map placed, the most there will be again
	var/list/target_counts = list()
	/// Type = weakrefs to the animals of that type still counted as alive
	var/list/tracked = list()

/// Remembers an animal the map placed
/datum/controller/subsystem/wildlife/proc/register_mapped(mob/living/basic/animal)
	if(!(animal.type in respawn_types))
		return
	LAZYADD(spawn_points[animal.type], get_turf(animal))
	target_counts[animal.type]++
	LAZYADD(tracked[animal.type], WEAKREF(animal))

/datum/controller/subsystem/wildlife/fire(resumed)
	for(var/animal_type in target_counts)
		var/alive = 0
		var/list/refs = tracked[animal_type]
		for(var/datum/weakref/ref as anything in LAZYCOPY(refs))
			var/mob/living/animal = ref.resolve()
			if(QDELETED(animal) || animal.stat == DEAD)
				tracked[animal_type] -= ref
				continue
			alive++
		if(alive < target_counts[animal_type])
			respawn(animal_type)

/// Puts one animal of `animal_type` on a spawn point no player can see
/datum/controller/subsystem/wildlife/proc/respawn(animal_type)
	for(var/turf/spot as anything in shuffle(spawn_points[animal_type]))
		if(player_nearby(spot))
			continue
		var/mob/living/animal = new animal_type(spot)
		LAZYADD(tracked[animal_type], WEAKREF(animal))
		return

/// Checks players directly instead of scanning every atom in range: a forest tile range holds thousands of them
/datum/controller/subsystem/wildlife/proc/player_nearby(turf/spot)
	for(var/mob/living/watcher as anything in GLOB.player_list)
		if(!isliving(watcher) || watcher.z != spot.z)
			continue
		if(get_dist(watcher, spot) <= WILDLIFE_HIDDEN_RANGE)
			return TRUE
	return FALSE

/mob/living/basic/Initialize(mapload)
	. = ..()
	if(mapload)
		SSwildlife.register_mapped(src)

#undef WILDLIFE_HIDDEN_RANGE

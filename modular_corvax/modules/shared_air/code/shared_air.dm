GLOBAL_LIST_EMPTY(shared_turf_air)

/turf/open/proc/get_shared_air()
	RETURN_TYPE(/datum/gas_mixture/immutable/planetary/shared)
	var/turf/parent = parent_type
	var/temperature_override
	// the same rule create_gas_mixture() uses to apply the turf temperature
	if(temperature != initial(temperature) || temperature != initial(parent.temperature))
		temperature_override = temperature
	return get_shared_turf_air(initial_gas_mix, temperature_override)

/proc/get_shared_turf_air(gas_string, temperature)
	RETURN_TYPE(/datum/gas_mixture/immutable/planetary/shared)
	var/key = "[gas_string]|[temperature]"
	var/datum/gas_mixture/immutable/planetary/shared/mix = GLOB.shared_turf_air[key]
	if(mix)
		return mix
	mix = new
	mix.parse_string_immutable(gas_string)
	if(!isnull(temperature))
		mix.initial_temperature = temperature
	mix.garbage_collect()
	GLOB.shared_turf_air[key] = mix
	return mix

/datum/gas_mixture/immutable/planetary/shared
	initial_temperature = T20C

/datum/gas_mixture/immutable/planetary/shared/heat_capacity()
	return values_dot(moles, GAS_META[META_GAS_SPECIFIC_HEAT]) || HEAT_CAPACITY_VACUUM

/datum/gas_mixture/immutable/planetary/shared/heat_capacity_archive()
	return values_dot(moles_archive, GAS_META[META_GAS_SPECIFIC_HEAT]) || HEAT_CAPACITY_VACUUM

/datum/gas_mixture/immutable/planetary/shared/remove(amount)
	var/total_moles = values_sum(moles)
	amount = min(amount, total_moles)
	if(amount <= 0)
		return null
	return remove_ratio(amount / total_moles)

/datum/gas_mixture/immutable/planetary/shared/copy()
	return remove_ratio(1)

// The other side takes on our air, as if it opened onto an endless room
/datum/gas_mixture/immutable/planetary/shared/equalize(datum/gas_mixture/other)
	var/datum/gas_mixture/sample = remove_ratio(other.volume / volume)
	. = !!other.compare(sample)
	other.copy_from(sample)

/datum/gas_mixture/immutable/planetary/shared/remove_ratio(ratio)
	var/datum/gas_mixture/turf/removed = new(volume)
	if(ratio <= 0)
		return removed
	ratio = min(ratio, 1)
	removed.temperature = temperature
	var/list/removed_moles = removed.moles
	for(var/gas_id, value in moles)
		removed_moles[gas_id] = QUANTIZE(value * ratio)
	return removed

/datum/gas_mixture/immutable/planetary/shared/remove_specific(gas_id, amount)
	amount = min(amount, moles[gas_id])
	if(amount <= 0)
		return null
	var/datum/gas_mixture/turf/removed = new
	removed.temperature = temperature
	removed.moles[gas_id] = amount
	return removed

/datum/gas_mixture/immutable/planetary/shared/remove_specific_ratio(gas_id, ratio)
	if(ratio <= 0)
		return null
	ratio = min(ratio, 1)
	var/datum/gas_mixture/turf/removed = new
	removed.temperature = temperature
	removed.moles[gas_id] = QUANTIZE(moles[gas_id] * ratio)
	return removed

/datum/gas_mixture/immutable/planetary/shared/remove_moles_beyond_excess_pressure(max_pressure)
	return null

/datum/gas_mixture/immutable/planetary/shared/assert_gas(gas_id)
	return

/datum/gas_mixture/immutable/planetary/shared/assert_gases(...)
	return

/datum/gas_mixture/immutable/planetary/shared/add_gas(gas_id)
	return

/datum/gas_mixture/immutable/planetary/shared/add_gases(...)
	return

/datum/gas_mixture/immutable/planetary/shared/set_gas(gas_specie, amount)
	return

/datum/gas_mixture/immutable/planetary/shared/set_temperature(target_temp)
	return

/datum/gas_mixture/immutable/planetary/shared/adjust_gas(gas, amount)
	return

/datum/gas_mixture/immutable/planetary/shared/adjust_multiple_gases(list/gases_moles)
	return

/datum/gas_mixture/immutable/planetary/shared/convert_gas(datum/gas/reactant, datum/gas/product, conversion_amount)
	return

/datum/gas_mixture/immutable/planetary/shared/electrolyze(working_power, electrolyzer_args)
	return

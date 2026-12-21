## Shared Air

Module ID: SHARED_AIR

### Description:

The server runs as a 32-bit DreamDaemon close to its 4 GB address space limit. Every open turf used to own a gas mixture with three lists; on San Fangcisco that is about 300 thousand datums and 900 thousand lists, roughly 170 MB.

Open turfs that are not space and do not block air now point at one shared mixture per pair of `initial_gas_mix` and turf temperature (`/datum/gas_mixture/immutable/planetary/shared`, cached in `GLOB.shared_turf_air`). Cold turfs keep their own cold mixture. The mixture never changes:

- `remove()`, `remove_ratio()`, `remove_specific()`, `remove_specific_ratio()` and `copy()` return a new mutable `/datum/gas_mixture/turf` with the requested part and leave the source alone, so breathing works and a room never drains.
- `merge()`, `set_gas()`, `adjust_gas()`, `set_temperature()` and the other setters do nothing. `garbage_collect()` restores the initial gas and temperature, so writes that end in it are undone.
- `equalize()` gives the other mixture the turf's air at the same concentration, as if it opened onto an endless room. Open freezers, crates and morgue trays take on room air and do not warm or cool the room.
- On the turf: `assume_air()` drops the gas, `remove_air()` returns the copied part, `hotspot_expose()` lights nothing, and such turfs are never activated, processed by LINDA or checked for differences at roundstart.

What players lose: gas released into a room is gone, and a floor next to space keeps its air instead of venting. Venting or bursting a tank, reagent gas puffs (phlogiston plasma, nitrous oxide) and effects that heat or chill room air no longer show. Turfs that still get their own mixture (a unit test, the map generator repressurize module) keep the full LINDA behaviour.

### TG Proc/File Changes:

- `code/modules/atmospherics/environmental/LINDA_turf_tile.dm`: `/turf/open/Initialize`, `assume_air`, `remove_air`, `process_cell`.
- `code/modules/atmospherics/environmental/LINDA_fire.dm`: `/turf/open/hotspot_expose`.
- `code/controllers/subsystem/air.dm`: `add_to_active`, `setup_allturfs`.
- Direct writes of `.temperature` on turf air go through `set_temperature()`: `code/game/turfs/open/_open.dm` (`TakeTemperature`), `code/game/objects/items/devices/powersink.dm` (`release_heat`), `code/game/machinery/spaceheater.dm` (`process_atmos`), `code/modules/research/experimentor/experiments.dm` (hot and cold air leaks), `code/modules/antagonists/heretic/knowledge/void_lore.dm` (void ascension `on_life`), `code/modules/assembly/igniter.dm` (condenser `activate`), `code/modules/events/space_vines/vine_mutations.dm` (`temp_stabilisation`), `code/modules/reagents/chemistry/reagents/food_reagents.dm` (frost oil `expose_turf`), `code/game/objects/effects/effect_system/fluid_spread/effects_smoke.dm` (`chill_turf`).
- `code/modules/unit_tests/atmos_pressure_tanks.dm`: the test room gets its own air so released gas can be counted.
- `tgstation.dme`: includes.

### Modular Overrides:

- `modular_corvax/modules/shared_air/code/shared_air.dm`: `GLOB.shared_turf_air`, `/proc/get_shared_turf_air`, `/turf/open/proc/get_shared_air`, `/datum/gas_mixture/immutable/planetary/shared`.

### Defines:

- `code/__DEFINES/~~~corvax/shared_air.dm`: `IS_SHARED_AIR`.

### Included files that are not contained in this module:

- `modular_darkpack/modules/unit_tests/shared_turf_air.dm`, `modular_darkpack/modules/unit_tests/shared_turf_air_breathing.dm`: unit tests.

### Credits:

Corvax.

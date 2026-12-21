## Compact atmos neighbor lists

Module ID: ATMOS_NEIGHBORS

### Description:

`/turf/var/atmos_adjacent_turfs` stores unique turf references, not turf-to-TRUE mappings. A plain list of at most six entries takes less memory than an associative one: 57 MiB less on San Fangcisco, and atmos initialization is about 12% faster.

Both initialization and later recalculation update both ends of each link. Diagonal queries test the original direct neighbors, not the growing result list. Nothing else read the list by key.

On an upstream merge conflict keep insertions as `|=` and membership checks as `in`. Any new upstream code that reads `atmos_adjacent_turfs[turf]` must be changed to `turf in atmos_adjacent_turfs`.

The unit test `atmos_neighbors` covers two-way links, a wall cutting and restoring them, and diagonals.

### TG Proc/File Changes:

- `code/modules/atmospherics/environmental/LINDA_system.dm`: `/turf/proc/init_immediate_calculate_adjacent_turfs`, `/turf/proc/immediate_calculate_adjacent_turfs`, `/turf/proc/get_atmos_adjacent_turfs`
- `code/__DEFINES/atmospherics/atmos_helpers.dm`: `TURFS_CAN_SHARE`

### Modular Overrides:

- N/A

### Defines:

- N/A

### Included files that are not contained in this module:

- `modular_darkpack/modules/unit_tests/atmos_neighbors.dm`

### Credits:

svtn

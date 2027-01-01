## Character sheets

Module ID: CHARACTER_SHEET

### Description:

Quirks removed while a sheet loads take back the points of flaws but do not refund merits: older saves can hold merits that were never paid for. Removals in the menu refund merits as before.

Each new slot starts with its own scores. Loading a sheet keeps its saved balances, including extra points. Older sheets only recorded total freebie spending. Category refunds are inferred only if the costs match that total; the remaining points are not recalculated from scores.

A freebie debt left by an automatically removed flaw is kept across reloads. Debt blocks entry. Kindred also need to stay within their discipline budget unless marked as diablerists. The ready button checks the active sheet. Every latejoin path is checked in `AttemptLateSpawn`. The final check uses the slot that actually spawns, since the sheet can change after readiness or during a wait. A rejected player stays in the lobby and the job is freed.

Stats use category points first. Quirks and stats share the same freebie balance. Changing species, splat, clan or disciplines can remove incompatible quirks. Only the cost of the removed traits changes the balance. Loading a sheet drops duplicate and conflicting quirks the same way and tells the player. Removing a flaw manually requires enough unspent points to cover it. A manual stat reset starts with the default pools and keeps the selected traits.

Changing splat, clan, generation or immortal age resets the disciplines to the clan defaults on the server. Repeating the same value does not reset them. A character already played this round cannot change these four preferences outside the lobby.

These four preferences are never randomized by the randomize button or the random body setting. Such writes skip the reset and are rolled again for every body and preview. A new slot still gets random starting values.

The OOC slot selector refreshes the open sheet. Only disciplines already listed on the active sheet can be assigned dots. A zero-dot entry can represent a taught discipline. Existing disciplines and scores are not reset. No offline migration is required.

### TG Proc/File Changes:

- `code/controllers/subsystem/processing/quirks.dm`: filter duplicate and conflicting traits by name.
- `code/modules/client/preferences/middleware/quirks.dm`: validate selections before changing the balance and refresh compatibility.
- `code/modules/client/preferences.dm`: slot changes and trait validation.
- `code/modules/client/preferences_savefile.dm`: initialize new slots, restore refund categories without changing saved budgets, settle quirks dropped on load.
- `modular_vcg/modules/lobby_join_stuff/code/change_character_slot.dm`: OOC slot selection.
- `modular_darkpack/modules/powers/code/discipline_pref_middleware.dm`: active sheet check.
- `modular_darkpack/modules/storyteller_stats/code/stat_pref_middleware.dm` and `_st_stats.dm`: purchases, refunds and resets.
- `code/modules/lobby_menu/lobby_menu.dm`: sheet check on the ready button.
- `code/modules/mob/dead/new_player/latejoin_menu.dm`: leave sheet checks to the shared latejoin path.
- `code/modules/mob/dead/new_player/new_player.dm`: check the final slot in `create_character` and handle a rejected latejoin.
- `tgui/packages/tgui/interfaces/PreferencesMenu/CharacterPreferences/MainPage.tsx` and `SplatsPage.tsx`: leave discipline resets to the server.
- `tgui/packages/tgui/interfaces/PreferencesMenu/CharacterPreferences/QuirksPage.tsx`: reason a flaw cannot be removed.
- `tgui/packages/tgui/interfaces/PreferencesMenu/components/ConfirmModal.tsx`: warning about removed quirks.
- `tgstation.dme`: module includes.

### Modular Overrides:

- `code/character_sheet.dm`: slot checks, join checks, discipline reset, category spending and freebie balance. Overrides `/mob/dead/new_player/AttemptLateSpawn` and the `pre_set_preference` and `post_set_preference` hooks of `/datum/preference_middleware/disciplines`.

### Defines:

N/A

### Included files that are not contained in this module:

N/A

### Credits:

Corvax. Quirk compatibility and selection changes adapted from the Numina branch.

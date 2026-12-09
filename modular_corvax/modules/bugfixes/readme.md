## Bugfixes

Module ID: ATM_PIN, ROULETTE_CARDS, VITAE_FEEDING_LOCK, SAFE_IMAGE_URLS, ZULO_NONLETHALS, JITTER_Z_CHANGE, STATUE_FORM_ALPHA, GARGOYLE_WINGS_MASQUERADE, ABILITY_RANGE_RECHECK, WALL_GRAFFITI, FLIGHT_ON_DEATH

### Description:

Assorted fixes to upstream behaviour.

- **ATM_PIN.** Any player can open devtools in tgui (`.winset "browser-options=+devtools"`), so ui_data is public and ui_act takes any input.
  - ATM: balance and holder are sent only after login; PIN and account id are never sent. `withdraw`, `change_pin` and `deposit` require login. A new PIN must be 4 digits. 3 wrong PINs eject the card.
  - Vault door: the code is not sent. 3 wrong codes lock the keypad for 30 seconds.
- **ROULETTE_CARDS.** Roulette and slot machines take darkpack debit cards (`GetCreditCard()`); binding an owner asks for the PIN. Roulette bets go through `check_pin`, winnings drop as dollars, and only the owner card can unbolt it. Owner names are not shown.
- **SAFE_IMAGE_URLS.** Clients load other players' image links, so a link to an attacker's host leaks the viewer's IP. `is_safe_image_url()` accepts only `https://<host from GLOB.safe_image_hosts>/<path>.<jpg|jpeg|png|webp>`. It is checked when a headshot or phone wallpaper is set and when a headshot is sent to the examine panel or admin editor. `set_background` accepts only `BG_<n>` keys.
- **VITAE_FEEDING_LOCK.** A mob being fed vitae gets `/datum/status_effect/receiving_vitae`; other Kindred cannot start feeding it until the first one finishes. The effect expires one second after the feeding window.
- **ZULO_NONLETHALS.** Zulo form has `TRAIT_TASER_PEPPER_IMMUNE`: taser electrodes do not catch, the hand taser does nothing, pepper spray counts as blocked.
- **STATUE_FORM_ALPHA.** Statue form (Stillness of Death) tinted the mob through a `color` matrix. While `color` is a matrix BYOND folds alpha into it: `animate(alpha = 255)` from ending Skin of the Chameleon rewrote the matrix, the `alpha` var stayed at 10/40, and clearing the colour on leaving the statue left the gargoyle nearly invisible for good. The tint is now a colour filter (`color_matrix_filter`), so `alpha` stays independent.
- **GARGOYLE_WINGS_MASQUERADE.** Spread gargoyle wings breach the Masquerade like an inhuman face: once per turn, if a conscious witness is in view, the wings are not tucked, clothing does not hide them (`slot_blocker`) and the gargoyle is not in statue form. Witness reason: flying or walking with spread wings.
- **JITTER_Z_CHANGE.** The jitter shake (`do_jitter_animation`, a looped parallel `animate()`) keeps rendering on the client with the old plane offset after the mob moves to a z level on another plane layer (stairs, ladders, manholes). The emissive blockers of the stale appearance then draw on the game plane and the mob shows as a black silhouette until the shake ends. Jitter now stops the running animation on such a z change; the next jitter tick starts a new one with the current planes.
- **FLIGHT_ON_DEATH.** Fliers stayed in the air after death, so a corpse hung over open space instead of falling.
  - Corax (raven and hybrid forms) only land with the flight button. They now land as soon as they fall unconscious, into crit or die (the button's stat signal).
  - Gargoyle wings land from `on_life`, which a dead body does not run. They now close on the first death tick (`on_death`); unconscious gargoyles already landed through `can_fly()`. Formaldehyde stops `on_death`, so an embalmed gargoyle corpse keeps hovering.
  - Obtenebration Tenebrous Form ends when its owner dies, which drops the flight with the rest of the form. It still lasts through unconsciousness.
- **ABILITY_RANGE_RECHECK.** Range, direct sight and target state were checked only when an ability started, so a caster could open its prompt, walk away and still hit the target. `/datum/discipline_power/proc/can_still_affect` repeats those checks after the wait: `pre_activation()` calls it for every targeted power, and powers that wait inside `activate()` call it themselves.
  - A target on a connected z level (seen through open space) stays valid, as it is on activation.
  - Gifts and rituals have no such framework and re-check their own bound: Eye Drink (corpse next to the garou, eyes in it), Fatal Flaw (sight distance), Comforting Darkness, the gargoyle and zombie rituals (invoker at the rune, bodies still on it), Vaulderie goblet (still held next to the drinker).
  - Baal's Caress and Comforting Darkness also spend no more blood than the caster has left.
- One-line fixes:
  - Conjured flames had `heat` 0 and could not light anything.
  - Putrefaction rolled 1 die because its roll subtype path was wrong. It rolls the full pool now, and its damage per success is halved to 12.5.
  - Headshots were hidden for non-donators; the gate is removed.
  - Ghoul vitae message runtimed on mindless mobs.
  - WALL_GRAFFITI: mapped wall graffiti (`/obj/effect/decal/graffiti`) lies on the floor below a wall and is shifted onto it with `pixel_z`. It drew on the floor plane, under the wall, so the wall hid it; it is on the game plane now.

### TG Proc/File Changes:

- `code/game/machinery/roulette_machine.dm`: `var/my_card`, `ui_data`, `ui_act`, `item_interaction`, `dispense_prize` (ROULETTE_CARDS)
- `code/game/machinery/slotmachine.dm`: `item_interaction`, `has_funds_to_pay` (ROULETTE_CARDS)
- `code/__DEFINES/~~~corvax/traits/declarations.dm`, `code/_globalvars/traits/_traits.dm`, `code/_globalvars/traits/admin_tooling.dm`: `TRAIT_TASER_PEPPER_IMMUNE` (ZULO_NONLETHALS)
- `modular_darkpack/modules/economy/code/atm.dm`: vars, `item_interaction`, `ui_data`, `ui_act` (ATM_PIN)
- `modular_darkpack/modules/vaults/code/vaultdoors.dm`: vars, `ui_data`, `ui_act` (ATM_PIN)
- `modular_darkpack/modules/flavor_text/code/preferences.dm`: `/datum/preference/text/headshot/is_valid` (SAFE_IMAGE_URLS)
- `modular_darkpack/modules/flavor_text/code/examine.dm`: `/datum/examine_panel/ui_data` (SAFE_IMAGE_URLS)
- `modular_darkpack/modules/powers/code/admin_preference_editor.dm`: `ui_data` (SAFE_IMAGE_URLS)
- `modular_darkpack/modules/phones/code/_phone.dm`: `ui_act` (SAFE_IMAGE_URLS)
- `modular_darkpack/modules/vampire_the_masquerade/code/kindred/give_vitae.dm`: `Activate`, `teach_discipline` (VITAE_FEEDING_LOCK)
- `modular_darkpack/modules/vitae/code/ghouling.dm`: `send_ghoul_vitae_consumption_message` (VITAE_FEEDING_LOCK)
- `modular_darkpack/modules/powers/code/discipline/vicissitude/zulo.dm`: `inherent_traits` (ZULO_NONLETHALS)
- `modular_darkpack/modules/powers/code/discipline/thanatosis/thanatosis.dm`: `/datum/storyteller_roll/putrefaction`, `putrefaction/activate`
- `modular_vcg/modules/donator/code/prefs_and_client.dm`: removed the headshot donator gate
- `tgui/packages/tgui/darkpack_interfaces/Atm/types.ts`, `tgui/packages/tgui/interfaces/VaultDoor.jsx`: removed fields the server no longer sends
- `modular_darkpack/modules/merits_flaws/code/positive_quirks/stillness_of_death.dm`: `activate_statue` (STATUE_FORM_ALPHA)
- ABILITY_RANGE_RECHECK, under `modular_darkpack/modules/`:
  - `powers/code/discipline/__discipline_power.dm`: `pre_activation`
  - `powers/code/discipline/`: `mytherceria.dm` (`darkling_trickery`, `riddle_phantastique`), `dementation.dm` (`eyes_of_chaos`), `melpominee.dm` (`the_missing_voice`), `auspex/auspex.dm` (`telepathy`), `dominate/dominate.dm` (`autonomic_mastery`), `obeah/obeah.dm` (`mens_sana`), `daimonion/daimonion.dm` (`condemnation`), `presence/presence.dm` (`dread_gaze`), `quietus/quietus.dm` (`dagons_call`, `baals_caress`)
  - `werewolf_the_apocalypse/code/gifts/`: `innate/eye_drink.dm`, `tribes/shadowlords.dm` (`fatal_flaw`)
  - rituals: `ritual_abyss_mysticism/code/rituals/comforting_darkness.dm`, `ritual_thaumaturgy/rituals/gargoyle_transformation.dm`, `ritual_necromancy/code/rituals/zombie.dm`, `sabbat/code/vaulderie_goblet.dm`

### Modular Overrides:

- `code/ability_range_recheck.dm`: `/datum/discipline_power/proc/can_still_affect`, `/datum/action/cooldown/power/gift/eye_drink/proc/can_still_drink` (ABILITY_RANGE_RECHECK)
- `code/conjured_flame_heat.dm`: `/obj/item/lighter/conjured/flame` `heat`
- `code/jitter_z_change.dm`: `/datum/status_effect/jitter/on_apply`, `on_remove`, `proc/stop_shake_on_z_layer_change`
- `code/safe_image_urls.dm`: `GLOB.safe_image_hosts`, `/proc/is_safe_image_url`
- `code/vitae_feeding_lock.dm`: `/datum/status_effect/receiving_vitae`, `give_vitae/proc/claim_vitae_target`, `release_vitae_target`
- `code/zulo_nonlethals.dm`: `/datum/status_effect/tased/on_apply`, `handtaser/baton_effect`, `handtaser/get_stun_description`, `/mob/living/carbon/human/is_pepper_proof`
- `code/wall_graffiti.dm`: `/obj/effect/decal/graffiti` `plane`, `layer` (WALL_GRAFFITI)
- `code/gargoyle_wings_masquerade.dm`: `/obj/item/organ/wings/functional/gargoyle` `wings_masquerade_cooldown`, `on_life`, `proc/wings_seen` (GARGOYLE_WINGS_MASQUERADE)
- `code/flight_on_death.dm`: `/datum/action/innate/togglecorvidflight/update_status_on_signal`, `/datum/action/innate/toggle_fera_flight/update_status_on_signal`, `/obj/item/organ/wings/functional/gargoyle/on_death`, `/datum/discipline_power/obtenebration/tenebrous_form/post_gain`, `proc/on_owner_death` (FLIGHT_ON_DEATH)

### Defines:

- N/A

### Included files that are not contained in this module:

- N/A

### Credits:

- Corvax team

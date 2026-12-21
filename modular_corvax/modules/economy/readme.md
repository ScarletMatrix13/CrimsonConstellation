## Economy

Module ID: ECONOMY

### Description:

Sale payout, city-wide demand, sale prices, new sellables, hunting, timber and postal pay.

**Payout.** A sale pays `cost * clamp(0.4 + 0.15 * successes, 0.25, 1) * demand` per unit; a stack counts each sheet. Successes come from the Charisma + Finance roll, difficulty 6. Nothing sells above its `cost`. Street sales to NPCs (`drug_dealing.dm`) use the same multiplier times the NPC's `drug_price`, without demand.

**Demand.** `/datum/sale_demand`, one per `object_category`, shared by the city and updated when read. Each unit sold lowers it by `drop_per_unit`; it recovers to 1 over `recovery_time` and never drops below `floor`. Parameters are in `GLOB.sale_demand_params`. When a sale takes demand below 0.5, the pawnbroker says so.

| Category | Drop per unit | Recovery | Floor |
|---|---|---|---|
| fish, timber | 0.01 | 15 min | 0.2 |
| game | 0.05 | 15 min | 0.2 |
| organ, gun | 0.1 | 15 min | 0.2 |
| art | 0.05 | 20 min | 0.3 |
| documents, trophy, regalia | 0.05 | 15 min | 0.3 |
| meth, cocaine, weed | 0.03 | 15 min | 0.2 |
| clothing | 0.02 | 15 min | 0.2 |
| anything else | 0.05 | 15 min | 0.2 |

**Appraisal.** With Finance 3+, examining a sellable item shows its base price and, when demand is low, that it sells worse than usual.

**Prices.** All sale prices are in `sale_prices.dm` (`build_sale_price_overrides()`) and replace whatever cost the item's `AddComponent` passed. Nothing bought for cash may sell for more than it costs to buy: the unit test `sale_below_shop_price` checks every product of every `/obj/structure/retail` except the occult archives (`/obj/structure/retail/occult` and the Baali rune under it), which sell for research points and favor; `sale_below_cargo_price` checks every cargo crate with fixed contents. Crates with random contents (`test_ignored`, such as the aquarium fish case) are checked by hand: two random fish average about 90 at the best price against a crate price of 100. Every occult artifact, found, bought in the archives or given by the Fetish merit, sells for 400.

**New sellables** (`build_added_sellables()`):

- Firearms, including those taken from NPCs: black market, `gun`.
- Busts, the golden violin and paintings from persistent frames: pawnshop, `art`. Blank canvases do not sell.
- Coins and doubloons: pawnshop, `coin`.
- Musical instruments, cameras, binoculars, laptops, broadcast cameras: pawnshop, `instrument` and `electronics`.
- The Book of Nod and the Revelations of the Dark Mother: pawnshop, `books`.
- Wood logs: pawnshop, `timber`.

**Hunting.** A dead deer (150), goose (40) or rabbit (30) dragged onto a black market counter sells whole, `game`; prices in `GLOB.carcass_prices`. An animal with a mind (a sentient one) does not sell. `SSwildlife` remembers where the map placed these animals and every 3 minutes puts one of each kind back if fewer are alive, on a spot with no player within 9 tiles.

**Postal**, at most about 6000 an hour. The courier hands the letter to the addressee with the give action; when the addressee takes it, the courier gets a receipt in their name. The letter machine pays `POSTAL_DELIVERY_REWARD` (300) for a receipt only to that courier. One person takes a letter at most once per `POSTAL_LETTER_COOLDOWN` (3 minutes), which is the only cap on pay. A letter never goes to the one who took it, and with nobody else alive the machine gives none. Right-clicking the machine hands out its whole balance in cash to whoever clicks; the balance is shared, as upstream.

**Slot machines.** Every upstream prize (small, big, jackpot and free spins) is cut to `SLOT_PRIZE_MULT` (0.4), so a $5 spin returns about $4.3 on average. At full prizes it returned about $10.7, and once a machine ran out of cash its winnings went to the balance, which pays out in full, so the machines printed money without limit.

On a merge conflict in an upstream file below, take the upstream side and re-apply the marked lines. Prices go into `sale_prices.dm`, not into upstream files.

### TG Proc/File Changes:

- `modular_darkpack/modules/economy/code/selling/lombard.dm`: `/obj/lombard/proc/calculate_sale_price` returns `negotiate_sale_price()`; `mouse_drop_receive` hands carcasses to `try_sell_carcass()`; two strings translated
- `modular_vcg/modules/drug_dealing/code/drug_dealing.dm`: `handle_drug_sale` uses `sale_multiplier()`; `display_darkpack_examine_text` strings translated
- `modular_darkpack/modules/postal/code/postal.dm`: `/obj/lettermachine/attack_hand` puts the letter in hand; `item_interaction` pays through `pay_delivery()`; `/obj/item/letter/Initialize` skips the taker
- `modular_darkpack/modules/unit_tests/_darkpack_unit_tests.dm`: includes `sale_below_cargo_price.dm` and `sale_below_shop_price.dm`

### Modular Overrides:

- `sale_appraisal.dm`: `/datum/component/selling/RegisterWithParent`, `UnregisterFromParent`
- `sale_prices.dm`: `/obj/item/Initialize`; new type `/datum/component/selling/painting`
- `sale_payout.dm`: new procs `/obj/lombard/proc/negotiate_sale_price`, `negotiate_price`
- `carcass_sale.dm`: new proc `/obj/lombard/proc/try_sell_carcass`
- `delivery_pay.dm`: `/obj/lettermachine/attack_hand`, `/obj/lettermachine/attack_hand_secondary`, `/obj/lettermachine/Initialize`, `/obj/item/mark/Initialize`, `/obj/item/mark/examine`, `/obj/item/letter/on_offer_taken`, `/obj/item/letter/equipped`
- `wildlife_respawn.dm`: `/mob/living/basic/Initialize`; new subsystem `SSwildlife`
- `slot_machine.dm`: `/obj/machinery/computer/slot_machine/give_money`, `give_prizes`

### Defines:

- `code/__DEFINES/~~~corvax/economy.dm`: `SALE_MULT_BASE`, `SALE_MULT_PER_SUCCESS`, `SALE_MULT_MIN`, `SALE_MULT_MAX`, `SALE_DEMAND_LOW`, `SALE_DEMAND_REDUCED`, `POSTAL_DELIVERY_REWARD`, `POSTAL_LETTER_COOLDOWN`, `SLOT_PRIZE_MULT`

### Included files that are not contained in this module:

- `code/__DEFINES/~~~corvax/economy.dm`
- `modular_darkpack/modules/unit_tests/sale_below_cargo_price.dm`
- `modular_darkpack/modules/unit_tests/sale_below_shop_price.dm`

### Credits:

Corvax team

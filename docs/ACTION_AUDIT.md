# WP1 — Baseline and action audit (first pass, 2026-12-30)

Audit only: no gameplay was changed for this document. Verdicts come from reading
the code paths named; they are not device playtests.

## Baseline
- Branch `feature/human-world-gameplay-roadmap` = the planning documents plus the tested game from `integration/city-expansion` (`15bbdc2`).
- Godot 4.8, GL Compatibility, Android first.
- Nine headless suites in `tests/` pass on `15bbdc2`. `prison_validation` took 457 s, longer than the other suites.
- Not done: physical-device playtest, frame-time or memory measurement, screenshots/video of movement and dialogue.

## Action matrix

| Label | Where | What the code really does | Verdict | Fix needed |
|---|---|---|---|---|
| COLLECT MEAL (prison) | `GameState.prison_activity("canteen")` | Sets hunger to 100, shows "You ate your prison meal"; player plays `sit_eat` wherever they stand | **False** | Server hands over a tray → carry → sit → separate EAT; hunger changes on eating |
| EAT ($) at diner, bakery, grill | `use_venue` | Takes money, changes stats at once, plays a pose | Misleading | Order → served item at counter → eat |
| BUY PRODUCE / BUY SNACKS | `use_venue` | Buying raises hunger immediately; nothing is received | **False** | Put an item in hand/bag; eating is separate |
| Riverside Market purchase | `_market_service` | Money → meal in inventory | Partly true | Visible handover |
| Café coffee | `_cafe_service` | Money → `coffee` in inventory; nothing in the game consumes it | **Defect** | Add DRINK, or serve and drink at the table |
| EAT A HOT MEAL / HOME-COOKED (phone) | `eat_food` | Removes item, raises hunger; no eating animation | Partly true | Play eating action, block while driving |
| COOK A MEAL (phone) | `home_action("cook")` | Takes $15, adds a meal, adds energy; no ingredients, station or animation | **False** | Ingredients + cooker interaction; meal appears in kitchen |
| SLEEP / RELAX (phone) | `home_action` | Skips time from anywhere near home; no bed or seat | Misleading | Use the bed or sofa |
| Complete starter delivery $75 (phone) | `accept_delivery_job` | Pays instantly; no item, no travel | **False** | Remove, or turn into a real carry-and-hand-over |
| Employer shift delivery | `game_state.gd` `job_delivery_stage` | Reaching a point completes it; nothing carried or handed over | Misleading | Carry an item, hand it over |
| World jobs (22 boards, e.g. UNLOAD THE SHIP, PICK THE FRUIT) | `world_jobs.gd` | Walk over gold markers; counter goes up | **False** (includes the 16 added in C7) | Pick up, carry and put down per job type; rename until then |
| Hospital supplies | `collect_hospital_supplies` | Entering the market advances a stage | Misleading | Pick up a box and hand it to the nurse |
| LIFT WEIGHTS, SHOOT HOOPS, SHOWER, WORK A SHIFT (prison) | `prison_activity` | Pose plus instant stat change; no weights, ball or bench use | Partly true | Snap to the equipment, show the object |
| REST ON BUNK | `prison_activity("bunk")` | Pose plus energy; player is not placed on the bunk | Partly true | Lie on the bunk |

Still to audit: dialogue choice verbs (offer, help, accept, give), story steps, property and vehicle-shop purchases, taxi boarding.

## Controls (for WP3)
- `mobile_controls.gd`: fixed stick, radius 68 px, dead zone 0.07 (about 5 px).
- `player.gd`: any input above 0.01 gives at least 1.35 m/s, so a settling thumb starts walking. No jog tier, hysteresis or smoothing; running is a held button.
- One finger owns the stick (good). No saved position, size or left-handed layout.

## Save data (for WP2)
`GameState.save_game()` writes one `ConfigFile` with no schema version. Add one before new persistent state.

## Update 2026-12-30 — first fixes (tests: `tests/actions_validation.gd`, `tests/world_validation.gd`)
| Action | Now |
|---|---|
| Prison meal | Collect tray → carry → sit at a table → eat; hunger changes only when eating finishes; one tray per meal; trays are taken when the meal ends |
| Diner, bakery, grill, produce, snacks | Buying puts the food in your hands; EAT is separate; walking off keeps the food uneaten |
| Café coffee | Served in hand; DRINK gives the effect |
| Phone "eat a meal" | Takes it from the bag and plays eating before hunger changes |
| Complete starter delivery $75 | Removed |
| Jobs: docks, bread, water, market, timber | Pick up each load, carry it, put it down |
| The other 17 jobs | Hidden until built; their places stay on the map |
| Save data | Schema version 2, backup of the previous save, one-time copy of the pre-version save |

Still open: cooking, sleeping, relaxing, employer deliveries, hospital supplies, prison equipment, shop handovers.
No phone test yet. Carry poses could not be seen here because character models do not download in the build sandbox.

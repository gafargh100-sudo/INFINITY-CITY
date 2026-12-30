# INFINITY CITY — Claude Recommendations

**Contributor:** Claude · **Date:** 2026-12-30 · **Status:** proposals, awaiting the owner. Nothing here is implemented by this report.

Basis: I have been building this game on `integration/city-expansion` and ran its nine test suites. Evidence is in [ACTION_AUDIT.md](ACTION_AUDIT.md). I have not tested on a phone.

## Priorities

| # | P | Proposal | Player value | Evidence | Size | How to verify |
|---|---|---|---|---|---|---|
| C1 | P0 | One **carry-and-handle system** (item in the world → in hand → placed/consumed), used by meals, shopping, deliveries and every job | Fixes most false verbs at once | 22 job boards, meals and deliveries are counters | M | Tests: no reward without the item moving |
| C2 | P0 | **Joystick**: larger (about 90 px), dead zone near 0.2, walk/jog/run bands with hysteresis | Stops accidental walking | Dead zone 0.07; minimum speed 1.35 m/s | S | Unit tests on thresholds; phone check by owner |
| C3 | P0 | **Save version + backup copy** before adding memory or inventory state | No lost progress | Save file has no version | S | Old-save load test |
| C4 | P0 | **Phone performance check** built in: record average and worst frame time and memory to a file the owner can send | Real numbers instead of guesses; the world has grown a lot | No device measurement exists | S | Owner runs a 10-minute route |
| C5 | P1 | **Batch static world meshes** (merge per place/cell) | Fewer draw calls on Android | New places are many separate meshes; unmeasured | M | C4 before and after |
| C6 | P1 | **Twelve deep people, not two hundred shallow ones**: profile, voice, memory and a weekly life for named NPCs; background people stay light | Believable relationships at phone-friendly cost | Six-domain goal needs authored depth | L | One finished journey per domain |
| C7 | P1 | **Extract only as you touch**: move each system WP2 changes out of `city.gd` / `game_state.gd` into its own script | Safer changes without a risky rewrite | 3,400 and 2,800 non-blank lines | M | Existing suites stay green |
| C8 | P1 | **Fewer jobs, done properly**: finish 5 physical jobs; label the rest "coming soon" or hide them | Honest and more fun | Jobs are currently marker tours | M | Each job has an end-to-end test |
| C9 | P2 | **Radio before voices**: two original stations reading world events | Big atmosphere for small size | No radio exists | M | Handoff tests; licences recorded |

## Compared with the other reports
- [OpenAI](OPENAI_RECOMMENDATIONS.md): **agree** with the vertical-slice gate and Android budget; **adapt** shared event contracts — start as signals from C1, not a framework first.
- [Grok](GROK_RECOMMENDATIONS.md): **agree** with save versioning and memory over population; **adapt** splitting the big scripts (C7: incrementally). Its CI-runner concern does not match this branch's history, where both workflows have completed successfully.
- [Gemini](GEMINI_RECOMMENDATIONS.md): **agree** with a single money ledger when money code is touched; **disagree** with freezing all world work behind a full refactor. Its audit was manifest-only, as it says.

## Suggested order
C3 → C1 with the meal collect/eat flow → C2 → C4 → WP4 dialogue layout → C8 → C6 → C5 → C9.

## Decisions for the owner
1. Jobs that are only marker tours: rebuild 5 properly first and hide the rest, or keep all visible while rebuilding?
2. The instant "starter delivery" on the phone: remove it now?
3. Older requests (fuel, airports and flights, swimming and boats, world events): after this roadmap's sections, or mixed in?

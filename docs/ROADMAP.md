# Infinity City roadmap

Two plans from the owner. **Plan 2 ("Development and fixes 2", received
2026-12-28) now sets the order.** Unfinished steps of plan 1 are folded into it.
Rules: after each section, test, push, send a ZIP with a report (implemented,
systems affected, tested, passed/failed, limitations, outstanding). Never call
unfinished work complete.

## Plan 2

- [x] A1. Tap to target (highest priority): tap aims, same again unaims, another
      switches, empty space clears; auto-clear; firearm and melee.
- [x] A4. Prison cells of up to four, quarrels, officers step in, only the starter
      is punished.
- [x] A2, A3, A5. Ten temperaments, witness reactions, daily routines (home,
      work, lunch, errands, leisure, sleep) with entering buildings, fewer people
      out at night, varied height and clothing colour, memory of blows and of
      kindness. Still waiting on C: farming routines, different communities and
      the two new cities' populations. Residents travel on foot only.
      **Required AI behaviour:** peaceful and ordinary residents should avoid
      unnecessary trouble, retreat from threats, and seek help when appropriate;
      cowards flee readily; brave residents may defend themselves without
      escalating needlessly; thug-type NPCs are the exception and may provoke,
      threaten, fight, obstruct vehicles and commit crimes. NPC responses must
      reflect temperament and context, not random aggression. Police logic must
      distinguish an aggressor from a person acting in self-defence.
      (Plan 1 step 5 done in part; step 4 pavement walking.)
- [x] B6-B11. Combat: armed residents, weapon switching, punch/kick/block/dodge,
      bats and batons, firearms with ammunition, reload and line of sight,
      knockdowns, ambulance, police and self-defence. Still to polish: fights
      between two passers-by, block/dodge/reload/draw animations, an ambulance
      vehicle, armed police response.
- [ ] C12-C16. World about three times larger: three cities, towns, farms,
      mountains, rivers, looping highway with interchanges and heavy traffic,
      modernised city, better vehicles. (Plan 1 steps 10, 13.) Plan the map first.
      Stage 1 done (plan in WORLD_PLAN.md): land, roads, highway loop, six
      settlements, river, mountains, tunnel, traffic, map and GPS. Stage 2: handling
      per car body. Stage 3: suburb, industry, tractors, paid jobs. Remaining work
      is listed there.
- [ ] D17. Fuel for every vehicle, gauge, station finder, pumps, phone fuel
      delivery, saved fuel levels.
- [ ] E18-E19. Airports and flights; swimming (about 70% of NPCs can), boats,
      harbours.
- [ ] F20. Distinct environment styles and visual quality, within phone limits.
- [ ] G21-G23. World events, places worth exploring, consistent economy.
      (Plan 1 steps 6, 7, 11, 14, 15.)
- [ ] H24-H27. Standards and required tests, applied to every section.

Also still owed from plan 1: step 8 (officer walks you to your cell, numbered
uniforms), step 9 (phone ringing, message alerts, car radio programmes) and
step 12 (prison society).

# Plan 1 (received 2026-12-27)

Rules: do the steps in order, one at a time. After each step: test, push to
`integration/city-expansion`, send the ZIP, tick it here, then start the next.
If interrupted, resume at the first unticked step.

- [x] 0. Rename the hero Franklin to **Musty** (display name only; id stays `franklin`).
      Story movie scenes of 1-2 minutes before each chapter's gameplay objective;
      player can watch or skip to the mission.
- [x] 1. Player walks by himself on first prison spawn (fix). Cellmates must come back
      after yard recreation. NPC names and looks must match (male / female).
- [x] 2. `scripts/conversation_performance.gd` lines 27 and 165: use `if mesh is ArrayMesh:`
      instead of `if mesh != null:`.
- [x] 3. Bigger, lively prison: up to 50 prisoners, 2 per cell, more blocks, cells and
      buildings; up to 20 guards with posts and shifts who give orders (come out, back to
      cell, shower, meals). Free by day, locked from evening meal to breakfast. Every
      prisoner has a story; talk to guards and prisoners; some are aggressive and are never
      released. Fighting adds 5 real minutes. Sentence after arrest is 20 real minutes.
- [ ] 4. Nothing placed on roads; NPCs sit beside roads, not on them; vehicles keep their
      lane. Smarter NPCs (fight back, run, talk) with temperament-aware decisions: most
      residents avoid trouble, while thug-type NPCs are more likely to provoke or persist
      in obstruction. A troublemaker who deliberately blocks a car and refuses to move
      after **more than five (at least six) horn warnings** becomes wanted; police must
      respond, pursue, arrest and transfer the offender into custody. Self-defence must
      not be treated as equivalent to aggression.
- [ ] 5. Sleep at home and in the cell: skips 5 game hours.
- [ ] 6. Jobs are actually performed, not just "go there and get paid".
- [ ] 7. Dynamic missions emerging from city life (owner asked for considered advice).
- [ ] 8. Tiered cell block (reference: railed upper walkways, open stairs, barred cells
      facing a central hall). An officer walks behind the player to the assigned cell and
      only allows that way (no teleport). Uniforms with the prisoner number front and back.
- [ ] 9. Sound: talk, music, phone ringing for Brad, message and transfer alerts, car radio
      channels with programmes (music, podcasts, talk). **No footstep sounds.**
- [ ] 10. A city that lives without the player: routines, identities, goals, memories;
      bigger city; breakdowns that need help; roaming taxis.
- [ ] 11. Human interaction as a core system: contacts, calls, invitations, friend circles,
      account numbers and transfers, dislike / betrayal / rivalry; less menu-driven.
- [ ] 12. Prison society: routines, characters, conflicts, opportunities.
- [ ] 13. Vehicles: handling, interiors, damage, fuel, maintenance, dealerships, garages,
      customisation, traffic AI, motorcycles, first-person driving, scenic journeys.
- [ ] 14. The world moves on while the player is away (cheap background simulation).
- [ ] 15. Businesses, employment, property, investment, markets; deep personalities;
      exploration, hidden places and secret stories.
- [ ] 16. Standards for every step: a populated living world, meaningful things to do,
      freedom, believable consequences, tested and optimised. No decoration-only features.

## Requests added later
The owner can add items at any time with "add to roadmap ...". Record them here.


## Development progress — 2026-12-30

### Plan 1, Step 4 — road safety and offender response

- Progress reported in the development build: nearby residents receive vehicle-horn warnings; after repeated warnings, a persistent obstruction offender can be flagged as wanted and a police-alert notice is generated. This is not yet proof of the required six-or-more-warning threshold or temperament-aware refusal behaviour.
- **Not complete:** police dispatch, patrol navigation, vehicle interception, arrest, custody transfer, and correct wanted-status resolution have not yet been verified as implemented end to end.
- **Acceptance test:** a thug-type NPC deliberately blocks a vehicle and refuses to move after at least six horn warnings; the NPC becomes wanted, police receive the alert, a patrol reaches and stops the offender, and the arrest/custody outcome is recorded. A peaceful NPC should normally avoid or leave the obstruction situation, and an NPC acting in self-defence must not be wrongly flagged. The player must be able to observe the full sequence in-game.
- Do not tick Step 4 until the complete sequence passes Godot runtime testing. Source-level checks alone are insufficient.


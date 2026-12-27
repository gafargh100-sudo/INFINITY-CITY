# Infinity City roadmap (owner's plan, received 2026-12-27)

Rules: do the steps in order, one at a time. After each step: test, push to
`integration/city-expansion`, send the ZIP, tick it here, then start the next.
If interrupted, resume at the first unticked step.

- [ ] 0. Rename the hero Franklin to **Musty** (display name only; id stays `franklin`).
      Story movie scenes of 1-2 minutes before each chapter's gameplay objective;
      player can watch or skip to the mission.
- [ ] 1. Player walks by himself on first prison spawn (fix). Cellmates must come back
      after yard recreation. NPC names and looks must match (male / female).
- [ ] 2. `scripts/conversation_performance.gd` lines 27 and 165: use `if mesh is ArrayMesh:`
      instead of `if mesh != null:`.
- [ ] 3. Bigger, lively prison: up to 50 prisoners, 2 per cell, more blocks, cells and
      buildings; up to 20 guards with posts and shifts who give orders (come out, back to
      cell, shower, meals). Free by day, locked from evening meal to breakfast. Every
      prisoner has a story; talk to guards and prisoners; some are aggressive and are never
      released. Fighting adds 5 real minutes. Sentence after arrest is 20 real minutes.
- [ ] 4. Nothing placed on roads; NPCs sit beside roads, not on them; vehicles keep their
      lane. Smarter NPCs (fight back, run, talk). A troublemaker may block a car; if he
      ignores 5 horn blasts, police arrest him if they catch him.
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

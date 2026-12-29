# INFINITY CITY — Living Development Roadmap

> Status source of truth for the project. Keep this roadmap open: new ideas, defects, device feedback and balance changes are added as work is discovered. A checkbox is completed only after implementation, automated validation where possible, and an in-engine/device check appropriate to the feature.

## Product direction

Build a convincing, persistent 3D human-life simulation in an original contemporary West African city. The world should feel inhabited: people have motives, relationships, routines, memories and consequences; player actions have physical meaning; controls are dependable on a touchscreen; the interface protects the view of the world; and visual fidelity is balanced against stable Android performance.

**Quality rule:** do not call a feature complete because a script or UI exists. Verify its player-facing behaviour. Do not replace missing implementation with a menu, a notice, an inventory counter or a simulated animation.

## Delivery and evidence rules

- Work in small, reviewable sections, preserving existing working systems.
- After each completed section, run the relevant Godot 4.8 import/parser/headless regression workflow and inspect logs.
- For touch/UI, gameplay and visual changes, include an Android build and physical-device playtest when available. Mark device validation separately from CI.
- Produce a ZIP package for each completed section, containing the complete runnable Godot project and a concise change/evidence note. Keep the package reproducible from the exact commit.
- Keep source assets, licences and credits intact. Do not silently replace licensed assets or add unlicensed models, textures, voices or music.
- Maintain a changelog/progress log and leave incomplete work visibly open.
- No claims of photorealism, stable frame rate or device compatibility without measured evidence.

## Status key

- [ ] Planned / not yet verified
- [x] Implemented and verified to the stated acceptance criteria
- [~] In progress or implemented but awaiting required validation

---

## Section 0 — Baseline and safe development

- [x] Confirm repository and Godot 4 Android-first project identity.
- [x] Establish this living roadmap and Claude handoff scope.
- [ ] Capture a clean baseline: current branch/commit, project import result, core regression results, current Android build and screenshots/video of movement, driving, dialogue, interactions and representative city views.
- [ ] Inventory existing verbs, interactables, NPC profiles, dialogue panels, touch-control scripts, vehicle controls, render settings and current CI artifact packaging.
- [ ] Record current known defects without changing unrelated gameplay.

**Acceptance:** baseline is reproducible and existing systems are mapped before implementation. Planning documents alone do not count as gameplay completion.

## Section 1 — Human-world learning journey: six connected domains

Implement the six domains through named NPCs, daily routines, branching conversations, world events and consequential choices. This is an experiential life-simulation layer, not six disconnected lesson menus.

### 1. Human nature
- [ ] NPC-specific emotional state: trust, fear, confidence, stress, affection, frustration and ambition, with bounded and explainable changes.
- [ ] Motives and needs influence schedules, dialogue, willingness to help, conflict and opportunities.
- [ ] NPCs remember meaningful player actions, promises, help, betrayals and unresolved conflicts.
- [ ] Emotional reactions are contextual, gradual and not reduced to one universal morality score.

### 2. Ethics
- [ ] Choices model integrity, responsibility, fairness, loyalty and consequences.
- [ ] NPCs can disagree about a decision; consequences depend on affected people and context.
- [ ] Reputation is multi-dimensional and community-specific; avoid a simplistic good/evil meter.
- [ ] Player promises, obligations, honesty and repair after harm affect relationships and future opportunities.

### 3. Culture
- [ ] NPCs represent varied, internally diverse cultural backgrounds and perspectives without stereotypes.
- [ ] Dialogue, etiquette, food, celebrations, work and social expectations are authored with context and respect.
- [ ] Cultural misunderstandings can be resolved through listening and learning, not caricature or automatic penalties.
- [ ] Provide a content review checklist for cultural accuracy and respectful representation.

### 4. Tradition
- [ ] Family, heritage, customs and community values appear in NPC backstories, gatherings and recurring events.
- [ ] Traditions are lived activities: prepare, attend, contribute, talk, help and reflect.
- [ ] NPCs may interpret or adapt traditions differently across generations and personal circumstances.
- [ ] Player participation and choices create persistent memories and relationship changes.

### 5. Lifestyle
- [ ] NPC needs and daily routines connect work, rest, food, health, leisure, learning and personal development.
- [ ] Food and service actions are physical, contextual and stateful (see Section 4).
- [ ] Player lifestyle choices affect energy, health, mood, skills, relationships and time.
- [ ] Routines vary by occupation, resources, family responsibilities and individual goals.

### 6. Human interaction
- [ ] Build reusable interaction systems for communication, friendship, negotiation, leadership, cooperation and conflict.
- [ ] Conversation options respond to relationship history, NPC temperament, knowledge and current situation.
- [ ] Negotiation includes offers, counteroffers, constraints and outcomes rather than one-tap success.
- [ ] Leadership and group activities require trust, coordination and follow-through.

### NPC architecture and replay value
- [ ] Give every major NPC a distinct profile: values, goals, fears, relationships, routines, knowledge, boundaries and voice.
- [ ] Use domain tags to connect NPCs to one or more of the six learning domains; do not assign a whole domain to one stereotype.
- [ ] Add a persistent memory/event model with bounded memory, relevance/decay rules and save migration.
- [ ] Build recurring but varied activities: community events, family obligations, career progression, mentorship, disputes, cultural events, personal goals and relationship milestones.
- [ ] Make revisits meaningful through changing schedules, remembered player choices, evolving goals and new situations—not artificial daily rewards or repetitive dialogue.
- [ ] Add accessibility and content safeguards for sensitive topics; avoid exploitative or discriminatory outcomes.

**Acceptance:** at least one end-to-end NPC journey per domain is playable; choices produce observable and saved changes to dialogue, schedules, relationships or world state; repeat visits expose changed state; save/load preserves it; regression tests cover consequences.

## Section 2 — Analog controller and touch movement

- [ ] Inspect current joystick implementation and identify why the control feels undersized and why a small touch drift triggers walk/push/run before the finger settles.
- [ ] Make the joystick larger and user-positionable within safe screen bounds; allow comfortable touch movement without accidental UI overlap.
- [ ] Support pointer/finger capture: movement remains attached to the initiating touch until release, with no jump when the finger first lands or crosses the visual knob.
- [ ] Add a configurable inner dead zone, stable direction sampling and speed hysteresis so tiny finger motion does not trigger locomotion.
- [ ] Separate walk, jog and run thresholds with hysteresis and short input smoothing; transitions should be immediate when intentionally crossed but stable near thresholds.
- [ ] Ensure release reliably returns to idle and a second finger cannot steal the active joystick touch.
- [ ] Persist joystick position/scale and provide a reset-to-default option.
- [ ] Check thumb reach, left/right-handed layouts, different aspect ratios and safe areas.
- [ ] Tune driving separately: low-speed precision, steering response, acceleration and braking must not inherit on-foot thresholds blindly.

**Acceptance:** no unintended movement while the player places or repositions a thumb; stable walk at low input; deliberate run threshold; reliable release; no touch conflicts; tested walking and driving on Android at multiple screen sizes.

## Section 3 — World-first dialogue and HUD layout

- [ ] Replace full-screen dialogue obstruction with a compact, anchored dialogue surface that leaves the character and environment visible.
- [ ] Keep NPC identity/name, current line and response choices readable without covering the interaction target or essential movement space.
- [ ] Use progressive disclosure: show only the current exchange; expand history/details only on demand.
- [ ] Respect safe areas, aspect ratios, font scaling and touch target size.
- [ ] Position every feature by gameplay priority: movement and camera unobstructed; interaction prompts near targets but not on top of them; phone/map as deliberate panels; driving controls reachable and non-overlapping; status information compact.
- [ ] Add clear focus/close/back behaviour and prevent modal deadlocks.
- [ ] Maintain consistent visual hierarchy, spacing, contrast and input affordances across all screens.
- [ ] Audit every HUD panel and popup, not only dialogue, for unnecessary screen coverage.

**Acceptance:** player can see the NPC and surrounding scene throughout normal conversation; choices are easy to tap; HUD does not block critical world cues; layout passes narrow/wide and landscape Android checks.

## Section 4 — Verb-to-world action integrity

Create a canonical action registry and audit every player-facing verb, button, dialogue choice, mission instruction and objective. A verb must produce the physical/world action it promises.

- [ ] Define action contracts for verbs including: approach, talk, greet, ask, offer, help, accept, decline, buy, pay, collect, pick up, carry, store, equip, use, eat, drink, cook, serve, deliver, give, take, open, enter, exit, sit, sleep, work, study, drive, board, ride, park, lock, unlock, repair, treat and complete.
- [ ] Each action contract defines actor, target, preconditions, animation/physical interaction, state transition, inventory/money/time effects, feedback, failure cases and persistence.
- [ ] Add contextual action resolution so the same verb behaves correctly for the selected target and situation.
- [ ] **Collect meal:** player must physically approach the prepared/served meal, trigger a pickup/receive action, see the meal transfer into a hand/carry state or inventory, and then eat/consume it through a distinct action. Only then should inventory, hunger/energy and world state update. A phone notification or counter increment alone is not collection.
- [ ] **Buy vs collect vs eat:** buying pays and creates a fulfilment state; collecting receives the physical item; eating consumes it. Do not collapse these into one action unless the actual interaction is explicitly a direct handover/eat.
- [ ] **Cook vs receive:** cooking requires ingredients, a cooking station and an authored cooking interaction; it creates a prepared meal at a world location. Receiving a meal requires a handover or pickup.
- [ ] **Deliver:** require the correct carried item, travel to the recipient/drop-off, perform handover, and only then complete the objective and grant payment.
- [ ] **Enter/exit/board/drive:** physically move between world states with correct position, collision, animation, camera and input ownership.
- [ ] Remove or rename misleading verbs where a physical action cannot yet be implemented.
- [ ] Add action-level tests and end-to-end tests for high-frequency verbs and mission completion.

**Acceptance:** no visible verb claims an action that did not happen; item and money state match the physical interaction; failed preconditions explain why; saves preserve the result; mission objectives cannot be completed by skipping the required action.

## Section 5 — Human-scale graphics, animation and world construction

- [ ] Audit every prominent human model for realistic proportions, face/skin/hair materials, clothing fit, footwear, rig integrity and animation quality.
- [ ] Prioritise original high-quality human characters with distinct faces, hairstyles, body proportions, outfits and believable locomotion; avoid toy-like silhouettes and generic repeated meshes.
- [ ] Improve facial expression, eye direction, head/hand gestures, interaction poses, locomotion blending, sitting, eating, carrying, working and driving animations.
- [ ] Replace high-visibility procedural placeholder buildings, vehicles, interiors and street props with coherent, detailed, correctly scaled authored assets.
- [ ] Improve architecture, façade depth, windows, signage, materials, road markings, sidewalks, vegetation, furniture, lighting and environmental storytelling.
- [ ] Use consistent PBR material response, believable texture scale, controlled reflections, shadows and colour grading.
- [ ] Keep original IP and verify all asset licences and credits.
- [ ] Build a quality tier: hero assets, mid-distance assets and distant LODs; use instancing, shared materials, occlusion/frustum culling and collision proxies.
- [ ] Keep the Android GL Compatibility profile as the safe baseline unless measured tests justify an optional higher tier.
- [ ] Measure frame time (not just average FPS), memory, thermal behaviour, loading time and stutter on the target Samsung device.
- [ ] Establish performance budgets and automated asset-size checks; reduce costly effects before sacrificing control responsiveness.

**Acceptance:** representative street, indoor, character and vehicle scenes meet an agreed visual review checklist; no major floating/intersection/material defects; measured Android performance is stable for a sustained play session. Do not label the game photorealistic without evidence.

## Section 6 — QA, packaging and release discipline

- [ ] Expand Godot headless regression coverage for NPC state, saves, action contracts, movement state, UI layout and mission flow.
- [ ] Add reproducible touch/UI test scenarios and record manual device checks.
- [ ] Keep CI logs and diagnostic artifacts for failed runs.
- [ ] After each completed section, generate a full project ZIP from the tested commit; include a manifest with commit SHA, Godot version, test results and known limitations.
- [ ] Verify ZIP integrity and that the extracted project opens in Godot.
- [ ] Keep the existing main branch stable; develop in feature branches and merge only after review and green CI.
- [ ] Track outstanding bugs and performance regressions in this roadmap.

## Suggested build order

1. Baseline and action/UI/control audits.
2. Section 4 action integrity foundation (prevents new gameplay from building on false verbs).
3. Section 2 joystick and driving touch stability.
4. Section 3 dialogue/HUD visibility.
5. Section 1 NPC profile, memory and six-domain slice, then expand domain journeys.
6. Section 5 art pipeline and measured quality upgrades in small batches.
7. Section 6 regression, device validation and ZIP release for every section.

## Open backlog

- [ ] Traffic lane discipline, congestion and collision avoidance.
- [ ] Multi-floor navigation, stairs, elevators and door interactions.
- [ ] Richer family and household simulation.
- [ ] Distinct NPC voices, lip-sync and contextual facial animation.
- [ ] Expanded vehicle classes, interiors, damage, repair and service interactions.
- [ ] Mission journal and wider consequence chains.
- [ ] Accessibility options and localisation.
- [ ] Additional player-requested features and defects discovered during playtests.

## Progress log

### 2026-12-29
- Created this regenerated roadmap and a detailed Claude implementation handoff.
- Repository baseline documentation describes an Android-first Godot 4 project with existing NPC routines, conversations, missions, inventory, home, vehicles and procedural/GLB assets. These are existing documented systems, not proof that every feature is currently verified in a device build.
- No gameplay section is marked complete by this roadmap update. The baseline capture and all new gameplay acceptance checks remain open.

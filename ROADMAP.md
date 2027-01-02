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
- [~] Capture a clean baseline (commit and headless results recorded in `docs/ACTION_AUDIT.md`; device build check and video still open): current branch/commit, project import result, core regression results, current Android build and screenshots/video of movement, driving, dialogue, interactions and representative city views.
- [~] Inventory (first pass in `docs/ACTION_AUDIT.md`) of existing verbs, interactables, NPC profiles, dialogue panels, touch-control scripts, vehicle controls, render settings and current CI artifact packaging.
- [ ] Record current known defects without changing unrelated gameplay.

**Acceptance:** baseline is reproducible and existing systems are mapped before implementation. Planning documents alone do not count as gameplay completion.

## Section 1 — Human-world learning journey: six connected domains

Implement the six domains through named NPCs, daily routines, branching conversations, world events and consequential choices. This is an experiential life-simulation layer, not six disconnected lesson menus.

### 1. Human nature
- [~] NPC-specific emotional state: trust, fear, confidence, stress, affection, frustration and ambition, with bounded and explainable changes.
- [ ] Motives and needs influence schedules, dialogue, willingness to help, conflict and opportunities.
- [~] NPCs remember meaningful player actions, promises, help, betrayals and unresolved conflicts.
- [~] Emotional reactions are contextual, gradual and not reduced to one universal morality score.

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

- [~] Inspect current joystick implementation and identify why the control feels undersized and why a small touch drift triggers walk/push/run before the finger settles.
- [~] Make the joystick larger and user-positionable within safe screen bounds; allow comfortable touch movement without accidental UI overlap.
- [~] Support pointer/finger capture: movement remains attached to the initiating touch until release, with no jump when the finger first lands or crosses the visual knob.
- [~] Add a configurable inner dead zone, stable direction sampling and speed hysteresis so tiny finger motion does not trigger locomotion.
- [~] Separate walk, jog and run thresholds with hysteresis and short input smoothing; transitions should be immediate when intentionally crossed but stable near thresholds.
- [~] Ensure release reliably returns to idle and a second finger cannot steal the active joystick touch.
- [~] Persist joystick position/scale and provide a reset-to-default option.
- [~] Check thumb reach, left/right-handed layouts, different aspect ratios and safe areas.
- [~] Tune driving separately: low-speed precision, steering response, acceleration and braking must not inherit on-foot thresholds blindly.

**Acceptance:** no unintended movement while the player places or repositions a thumb; stable walk at low input; deliberate run threshold; reliable release; no touch conflicts; tested walking and driving on Android at multiple screen sizes.

## Section 3 — World-first dialogue and HUD layout

- [~] Replace full-screen dialogue obstruction with a compact, anchored dialogue surface that leaves the character and environment visible.
- [~] Keep NPC identity/name, current line and response choices readable without covering the interaction target or essential movement space.
- [ ] Use progressive disclosure: show only the current exchange; expand history/details only on demand.
- [~] Respect safe areas, aspect ratios, font scaling and touch target size.
- [~] Position every feature by gameplay priority: movement and camera unobstructed; interaction prompts near targets but not on top of them; phone/map as deliberate panels; driving controls reachable and non-overlapping; status information compact.
- [~] Add clear focus/close/back behaviour and prevent modal deadlocks.
- [~] Maintain consistent visual hierarchy, spacing, contrast and input affordances across all screens.
- [~] Audit every HUD panel and popup, not only dialogue, for unnecessary screen coverage.

**Acceptance:** player can see the NPC and surrounding scene throughout normal conversation; choices are easy to tap; HUD does not block critical world cues; layout passes narrow/wide and landscape Android checks.

## Section 4 — Verb-to-world action integrity

Create a canonical action registry and audit every player-facing verb, button, dialogue choice, mission instruction and objective. A verb must produce the physical/world action it promises.

- [ ] Define action contracts for verbs including: approach, talk, greet, ask, offer, help, accept, decline, buy, pay, collect, pick up, carry, store, equip, use, eat, drink, cook, serve, deliver, give, take, open, enter, exit, sit, sleep, work, study, drive, board, ride, park, lock, unlock, repair, treat and complete.
- [ ] Each action contract defines actor, target, preconditions, animation/physical interaction, state transition, inventory/money/time effects, feedback, failure cases and persistence.
- [ ] Add contextual action resolution so the same verb behaves correctly for the selected target and situation.
- [~] **Collect meal:** player must physically approach the prepared/served meal, trigger a pickup/receive action, see the meal transfer into a hand/carry state or inventory, and then eat/consume it through a distinct action. Only then should inventory, hunger/energy and world state update. A phone notification or counter increment alone is not collection.
- [~] **Buy vs collect vs eat:** buying pays and creates a fulfilment state; collecting receives the physical item; eating consumes it. Do not collapse these into one action unless the actual interaction is explicitly a direct handover/eat.
- [~] **Cook vs receive:** cooking requires ingredients, a cooking station and an authored cooking interaction; it creates a prepared meal at a world location. Receiving a meal requires a handover or pickup.
- [~] **Deliver:** require the correct carried item, travel to the recipient/drop-off, perform handover, and only then complete the objective and grant payment.
- [ ] **Enter/exit/board/drive:** physically move between world states with correct position, collision, animation, camera and input ownership.
- [ ] Remove or rename misleading verbs where a physical action cannot yet be implemented.
- [ ] Add action-level tests and end-to-end tests for high-frequency verbs and mission completion.

**Acceptance:** no visible verb claims an action that did not happen; item and money state match the physical interaction; failed preconditions explain why; saves preserve the result; mission objectives cannot be completed by skipping the required action.

## Section 5 — Complete-world visual fidelity, physical environment and collision

Graphics and appearance apply to the entire world, not only human characters. This section covers the player, every NPC, vehicles, interiors, buildings, distant mountain and skyline views, roads, terrain, barriers, props, weather, lighting, effects, animation, physics presentation and collision.

- [ ] Audit player and NPC models for believable human proportions, faces, skin/hair materials, clothing fit, footwear, rigs and animation quality.
- [ ] Create distinct, high-quality human appearances with natural locomotion, facial expression, eye direction, gestures, interaction poses and contextual animations.
- [ ] Upgrade vehicles across exterior bodywork, wheels, glass, lights, interiors, materials, suspension presentation, damage and animation.
- [ ] Improve the full environment: architecture, façade depth, windows, signage, interiors, roads, lane markings, sidewalks, terrain, vegetation, barriers, street furniture, distant mountains, skyline and horizon transitions.
- [ ] Ensure scale, perspective, texture density, material response, lighting, shadows, reflections, colour grading and weather remain coherent from close-up to distant views.
- [ ] Audit collision and physics across roads, curbs, barriers, buildings, vehicles, props, slopes and terrain. Collision shapes must match visible geometry closely enough to prevent floating, clipping, invisible walls, snagging and vehicles passing through solid objects.
- [ ] Improve camera behaviour, occlusion handling, draw distance and LOD transitions so the world remains convincing while moving and driving.
- [ ] Use hero, mid-distance and distant asset tiers; use instancing, shared materials, culling and efficient collision proxies without visibly degrading important objects.
- [ ] Preserve original IP and verify asset licences and credits.
- [ ] Keep Android GL Compatibility as the safe baseline unless measured tests justify an optional higher tier.
- [ ] Measure frame time, memory, thermal behaviour, loading time and stutter on target Android hardware; set explicit performance budgets.

**Acceptance:** representative player, NPC, vehicle, road, barrier, terrain/mountain, interior and street scenes pass a visual and collision review; no major visible/collision mismatch; Android performance is measured in a sustained play session. Do not claim perfection or photorealism without evidence.

## Section 6 — Hearing: audio, speech, radio and soundscape

Treat hearing as one complete world system. What the player hears must match what is happening, where it is happening, and what the player is doing. Audio is not decorative background added after gameplay; it is part of immersion and feedback.

### World sound and ambience
- [ ] Build layered, location-aware ambience for streets, homes, shops, workplaces, roads, nature, weather and community spaces.
- [ ] Use spatial 3D audio with believable distance attenuation, direction, occlusion and interior/exterior transitions.
- [ ] Add contextual sound effects for footsteps by surface, doors, vehicles, traffic, horns, engines, tyres, collisions, object handling, cooking, eating, household activity and interactions.
- [ ] Ensure sound effects correspond to actual physical actions and state changes; never play a pickup, impact, door or engine sound when that action did not occur.
- [ ] Mix ambience, effects, speech and music with sensible priorities, ducking and dynamic range; prevent harsh clipping and repetitive sound loops.

### Conversational talk and human voices
- [ ] Give player/NPC conversations natural voice delivery where voice assets are available: appropriate timing, pauses, emotion, conversational turn-taking and contextual reactions.
- [ ] Match spoken lines to the displayed dialogue and NPC identity; avoid mismatched voices or speech that continues after a conversation ends.
- [ ] Support subtitles/captions, text fallback, volume controls and accessibility options.
- [ ] Add spatial positioning and indoor/outdoor acoustic differences for NPC speech.
- [ ] Keep voice casting, generated speech and recorded material properly licensed and culturally respectful.
- [ ] Assign every named and recurring NPC a distinct, stable, recognisable voice identity keyed to the NPC's persistent ID; preserve the casting across scenes, save/load and repeat conversations.
- [ ] Define each voice profile with its assigned voice asset/preset, language/accent, pitch range, timbre, speaking rate and expressive range; do not use demographic stereotypes as a shortcut for casting.
- [ ] Route every spoken line through the current speaker's identity and line asset. The voice must match the visible NPC and displayed subtitle; speaker changes must switch identity cleanly.
- [ ] Prevent shared-player race conditions, cross-NPC voice leakage, overlapping lines, stale callbacks and speech continuing after a turn, conversation, scene or NPC interaction ends.
- [ ] Extend voice coverage beyond the current small initial cast and track each asset's preset/model, language, licence and provenance.
- [ ] Add automated coverage checks and tests for missing assets, unknown NPC IDs, simultaneous speakers, speaker changes, interruption, scene changes, save/load and fallback. Missing/unknown voices must fall back transparently to subtitles/text, not a misleading generic NPC voice.
- [ ] Debug failures and repeat tests until the voice acceptance suite passes; record Android listening checks on phone speaker and headphones/Bluetooth.

### Radio stations in vehicles and at home
- [ ] Build an in-world radio system accessible inside vehicles and at home through believable radio devices or controls.
- [ ] Provide multiple fictional stations with distinct formats, station identities, presenters, music programming, news/community segments and transitions.
- [ ] Radio must be controllable: power, station selection, tuning/next station, volume, mute and persistence where appropriate.
- [ ] Radio playback should respond to context: enter/exit vehicle, leave home, switch devices, turn off the radio and change audio focus without duplicated playback.
- [ ] Use only original, public-domain or properly licensed music, speech and station content. Do not embed unlicensed commercial tracks.
- [ ] Design a content pipeline for adding stations and programmes without hard-coding all content into gameplay scripts.

### Audio engineering and validation
- [ ] Establish a consistent loudness/mixing target and prevent clipping, sudden volume jumps and overlapping loops.
- [ ] Add audio settings for master, ambience, effects, voices and radio/music, with saved preferences.
- [ ] Profile audio CPU/memory use and test Bluetooth/headphones, phone speaker and mute/silent behaviour where supported.
- [ ] Test indoor/outdoor transitions, vehicle movement, radio handoff, NPC dialogue, save/load and interruption/resume.
- [ ] Keep audio assets compressed appropriately while preserving perceptual quality.

**Acceptance:** a complete playthrough slice has coherent ambience, physical action sounds, NPC conversational audio/subtitle fallback, and working vehicle/home radio; spatial and volume behaviour is reviewed on Android; all assets have clear rights. No claim of “perfect sound” without listening tests across representative devices.

## Section 7 — QA, packaging and release discipline

- [ ] Expand Godot headless regression coverage for NPC state, saves, action contracts, movement state, UI layout and mission flow.
- [ ] Add reproducible touch/UI test scenarios and record manual device checks.
- [ ] Keep CI logs and diagnostic artifacts for failed runs.
- [ ] After each completed section, generate a full project ZIP from the tested commit; include a manifest with commit SHA, Godot version, test results and known limitations.
- [ ] Verify ZIP integrity and that the extracted project opens in Godot.
- [ ] Keep the existing main branch stable; develop in feature branches and merge only after review and green CI.
- [ ] Track outstanding bugs and performance regressions in this roadmap.

## Section 8 — New game, save, load and delete (owner request, 2026-12-31)

Reached from the in-game phone, app **SAVE & LOAD**.

- [~] **New game:** starts again from the first scene; saved slots are kept.
- [~] **Save game:** progress is saved into any of 5 slots; replacing a save asks first.
- [~] **Load game:** choose one of the 5 saves and continue from it, standing where it was saved (the street door if saved indoors).
- [~] **Delete game:** removes one save permanently, after a confirmation.
- [~] Where the active car was left is kept in the save.
- [ ] Choose a save from the start screen, before the city is built.

**Acceptance:** `tests/save_validation.tscn` passes and the owner confirms all four actions on the phone.

## Section 9 — Real-world, film-like appearance (owner request, 2026-12-31)

The game still looks like a cartoon. The target is an appearance that matches real life. GTA V is a reference for quality only: no copying of its art, characters, places or branding.

- [ ] Realistic human characters with real proportions, faces, skin, hair and clothing, and natural animation.
- [ ] Realistic vehicles: body shapes, glass, paint reflections, lights and interiors.
- [ ] Buildings, roads and nature with photographic (PBR) materials, weathering and fine detail instead of flat colours and boxes.
- [ ] Natural lighting: sky, sun, shadows, ambient light, reflections and night lights.
- [ ] Licensed assets only, with the source and licence of each recorded.
- [ ] Levels of detail and streaming so that it still runs on the owner's Android phone.

**Plan:** finish one street, one building, one person and one car to the target standard first; measure frame rate, memory and load time on the phone; then roll out if the owner approves the look.

**Depends on:** real 3D models and textures. Code alone cannot produce photographic people or cars.

## Section 10 — A living, rotating prison (owner request, 2026-12-31)

- [~] Both cell blocks are populated (west and east), so the cells opposite are not empty.
- [~] Short, medium, long and life sentences; a release holds the cell door open, then a new intake arrives.
- [~] Arrest puts you in a random cell with a free bed; a holding cell takes the overflow.
- [~] Cellmates change: short-timer, lifer, alone for a while, or a new arrival.
- [~] `PrisonManager` autoload keeps the simulation apart from the 3D scene, ticks once a second anywhere in the city, and signals releases, intakes and cell changes.
- [~] Sentences, lifers and cell assignments are saved.
- [ ] Sentences do not run while the game is closed (by design; change if wanted).
- [ ] People you have had arrested in the city are still kept in a separate list, not in these cells.

**Acceptance:** `tests/prison_validation.tscn` passes and the owner confirms on the phone.

## Section 11 — Android, iOS, Windows/Linux laptops and Mac (owner request, 2026-12-31)

- [ ] Android: export an installable APK (today it is played through the Godot editor).
- [~] Windows and Linux: keyboard and mouse play without traps (the captured mouse must be freed when a menu opens), with on-screen key help.
- [ ] Mac: the same, plus an exported app; signing needs an Apple developer account.
- [ ] iOS: export needs a Mac with Xcode and an Apple developer account.
- [ ] Graphics quality settings per device.

## Section 12 — Sitting, lying and sleeping (owner request, 2026-12-31)

- [~] SIT shows only beside something you can sit on: chairs, benches, sofas, beds, prison bunks and prison dining benches. No chair appears from nowhere.
- [~] LIE DOWN beside a bed at home, a hospital bed or your prison bunk; lying slowly restores energy.
- [~] SLEEP in your own bed or bunk from 19:00 skips to 07:00 behind a fade; sentences and job deadlines are not skipped.
- [~] Other people use the same chairs and beds (done in R13).
- [ ] Check how the downloaded character model lines up on each piece of furniture, on the phone.

## Suggested build order

1. Baseline and action/UI/control audits.
2. Section 4 action integrity foundation (prevents new gameplay from building on false verbs).
3. Section 2 joystick and driving touch stability.
4. Section 3 dialogue/HUD visibility.
5. Section 1 NPC profile, memory and six-domain slice, then expand domain journeys.
6. Section 5 complete-world visual and collision quality in measured batches.
7. Section 6 hearing: ambience, voices, radio and sound validation.
8. Section 7 regression, device validation and ZIP release for every section.

## Open backlog

- [ ] Traffic lane discipline, congestion and collision avoidance.
- [ ] Multi-floor navigation, stairs, elevators and door interactions.
- [ ] Richer family and household simulation.
- [ ] Expanded NPC voice casting, lip-sync and contextual facial animation.
- [ ] Expanded vehicle classes, interiors, damage, repair and service interactions.
- [ ] Mission journal and wider consequence chains.
- [ ] Accessibility options and localisation.
- [ ] Additional player-requested features and defects discovered during playtests.

### Carried over from the owner's earlier plans (details in `docs/ROADMAP.md` and `docs/WORLD_PLAN.md`)
- [ ] Fuel: gauges, consumption, pumps, phone fuel delivery.
- [ ] Airports and flights between the cities; swimming; boats and harbours.
- [ ] Environment styles and dynamic world events.
- [ ] NPC blocking the car and repeated horn use drawing police; officer escort and numbered prison uniforms; prison society.
- [~] World: curved map, car called to the player, connected places with work (headless tests pass; awaiting phone check).


## Teamwork, independent thinking and technical recommendations

INFINITY CITY is a collaborative project. Claude is expected to contribute as an active technical team member, not only as an implementation executor. Independent thinking, constructive criticism and well-supported recommendations are welcome and encouraged.

- [ ] **Proactively identify improvements:** review gameplay, NPC intelligence, graphics, controls, audio, performance, architecture, accessibility and player experience for opportunities to improve the project.
- [ ] **Recommend better approaches:** when an alternative is technically stronger, explain the trade-offs and recommend it instead of blindly implementing a weaker approach.
- [ ] **Challenge decisions constructively:** raise concerns about feasibility, stability, security, maintainability, performance, licensing or player experience, and propose practical alternatives.
- [ ] **Discover new opportunities:** suggest features and systems not yet captured in the roadmap when they materially improve the intended life-simulation experience.
- [ ] **Research significant recommendations:** use reliable documentation, compatibility evidence, practical tests and realistic estimates rather than unsupported claims.
- [ ] **Consider whole-project impact:** explain dependencies, risks, Android implications, integration costs and effects on existing and planned systems.
- [ ] **Maintain a recommendation backlog:** record proposed ideas, expected player value, rationale, complexity, dependencies, risks and suggested priority. Keep proposals distinct from approved implementation tasks.
- [ ] **Communicate openly:** report what is working, what needs improvement, technical disagreements, blockers and recommended next steps.
- [ ] **Seek alignment on major changes:** do not silently change the project's core direction or treat a proposal as an approved requirement. Present significant scope or architectural changes for discussion and approval before proceeding.
- [ ] **Keep recommendations actionable:** where possible, provide a small proof of concept, test, benchmark or source reference to support important technical proposals.

**Acceptance:** recommendations are documented with rationale and impact; significant decisions are surfaced for discussion; approved recommendations are incorporated into the roadmap and implementation plan. Recommendations must not be reported as implemented features.



## Multi-contributor recommendations and prioritisation

INFINITY CITY uses one shared GitHub repository as the team's source of truth. The project owner welcomes independent recommendations from ChatGPT (OpenAI), Claude, Grok and Gemini. Each contributor must bring their own judgement and must not simply copy another contributor's list.

### Required recommendation reports

- [x] **OpenAI / ChatGPT:** `docs/OPENAI_RECOMMENDATIONS.md` — initial independent report committed for team review.
- [x] **Claude:** `docs/CLAUDE_RECOMMENDATIONS.md` — report committed for owner review. Top P0: a shared carry-and-handle system for truthful actions, joystick dead zone and speed bands, save versioning, on-phone performance capture.
  Original brief: create and maintain `docs/CLAUDE_RECOMMENDATIONS.md`. Inspect the actual repository and roadmap first; provide independent technical and creative recommendations, evidence/references where useful, dependencies, risks, complexity and priority.
- [x] **Grok:** `docs/GROK_RECOMMENDATIONS.md` — independent recommendations received and committed for team review. The report's repository-absence statements reflect an earlier snapshot; see its upload note. Its code-level claims remain subject to source verification.
- [ ] **Gemini:** `docs/GEMINI_RECOMMENDATIONS.md` — draft proposal received; pending project-owner review. The current submission is based on manifest-only inspection, so code-level observations must be verified against readable source before being treated as findings.

### Prioritisation standard

Every recommendation must include:
- Priority: **P0 critical/foundation**, **P1 high impact**, **P2 valuable**, or **P3 exploratory**.
- Player/project benefit and the problem it solves.
- Technical rationale and evidence or a clearly labelled assumption.
- Dependencies, affected systems and integration risks.
- Estimated complexity (small/medium/large) and a suggested validation method.
- Status: proposed, needs research, accepted, deferred, rejected or implemented-and-verified.

### Team review and integration

1. Contributors independently inspect and write their reports; do not treat another contributor's proposal as your own independent finding.
2. Claude should add its report and prioritised summary to the roadmap's recommendations section. Grok's report is now linked here; Gemini's draft report is linked for review. Source-level conclusions must be verified before acceptance. Keep full details in contributor report files so ROADMAP.md remains readable.
3. Compare proposals, identify agreement, disagreement, duplicates and missing evidence. Preserve attribution when consolidating overlapping ideas.
4. Present major trade-offs and a recommended order to the project owner. Do not silently convert proposals into approved implementation tasks.
5. Once the project owner approves an item, add it to the relevant roadmap section with acceptance criteria and dependencies.
6. Update report and roadmap statuses only when supported by evidence. A recommendation is not implementation, and a code change is not verification.

**Working principle:** one repository, four independent AI contributors, one shared project vision, and the project owner retains final scope and priority decisions.

## Progress log

### 2026-12-29
- Created this regenerated roadmap and a detailed Claude implementation handoff.
- Repository baseline documentation describes an Android-first Godot 4 project with existing NPC routines, conversations, missions, inventory, home, vehicles and procedural/GLB assets. These are existing documented systems, not proof that every feature is currently verified in a device build.
- No gameplay section is marked complete by this roadmap update. The baseline capture and all new gameplay acceptance checks remain open.

### 2026-12-29 — audiovisual scope clarified
- Expanded Section 5 to cover the entire visible world, including player, NPCs, vehicles, mountain/terrain/road/barrier views, collision and physical presentation.
- Added Section 6, Hearing: world ambience, spatial sound, conversational voices, vehicle and home radio stations, audio mixing, accessibility, licensing and Android listening validation.
- Renumbered QA and packaging as Section 7. All audiovisual implementation items remain open until built and tested.


### 2026-12-29 — distinct NPC voice identity requirement
- Added a mandatory per-NPC voice identity and speaker-routing requirement to Section 6.
- Claude owns implementation, debugging, automated validation and Android listening checks. Documentation is not evidence of a working feature; do not mark complete until runtime behaviour and tests are verified.

### 2026-12-30 — collaborative technical recommendations
- Added a roadmap section inviting independent technical ideas, constructive challenges, research-backed recommendations and a maintained proposal backlog from the AI contributors.
- Significant changes remain subject to discussion and approval; recommendations are kept distinct from implemented or approved scope.

### 2026-12-30 — Gemini recommendations draft received
- Recorded `docs/GEMINI_RECOMMENDATIONS.md` as a draft proposal pending project-owner review.
- Gemini reported that its first audit was manifest-only; code-level conclusions remain unverified until the relevant source files are inspected.


### 2026-12-30 — Grok recommendations received
- Added `docs/GROK_RECOMMENDATIONS.md` as Grok's independent proposal, preserving its supplied report and adding a repository-state note to distinguish its inspected snapshot from the current branch.
- No recommendations have been approved or implemented by this documentation update.

### 2026-12-30 — game brought onto this branch; WP1 first pass
- Merged the tested game (`15bbdc2`) into this branch; planning documents unchanged.
- Added `docs/ACTION_AUDIT.md` and `docs/CLAUDE_RECOMMENDATIONS.md`. No section of this roadmap is complete.

### 2026-12-30 — WP2 started (not complete)
- Meals, drinks and shop food are now held, carried and eaten as separate steps; five jobs are physical carry jobs; the free delivery button is gone; saves are versioned and backed up.
- Details and what is still open: `docs/ACTION_AUDIT.md`.

### 2026-12-30 — startup crash and lag fixes (not yet confirmed on a phone)
- Reported: pressing Play in the Godot editor on Android loaded for over a minute, then Godot closed.
- Character, furniture and prop models are read once and shared; people load theirs only when the player is near.
- Fixed scenery and vehicle bodies are joined into fewer meshes (`scripts/scenery_batcher.gd`); round shapes simplified; one shorter shadow cascade on phones.
- Section 2, part only: touch dead zone, stick centre follows the thumb, walk / jog / run bands. Resizing, safe area and saved layouts are still open.
- Sandbox measurements (no phone, stand-in character models): memory 815 MB to about 530 MB; draw calls at the start point 3,900 to about 1,600; all ten test suites pass.

### 2026-12-30 — R4: start screen, start log, light start
- R3 was reported to still hang and close on the owner's phone. The cause is not yet known; no phone log exists.
- New first screen (`scenes/boot.tscn`) shows before the city is built, records each loading step, and reports the last step after a failed start.
- Phones start "light" by default: no runtime model downloads or cached models, plain stand-in people, no shadows. Full quality is a button.
- Sandbox: light start reaches the running game; all ten suites pass. Not confirmed on a phone.

### 2026-12-30 — R5: from the owner's phone start log
- Log (Adreno 640, light start): scripts 18 s, vehicles 6 s, buildings 57 s, closed after "prison and residents" at 84 s; memory 194 MB, so not memory.
- The city now builds across frames behind a progress screen, and identical box meshes are shared (about 13,000 shapes, 2,200 distinct).
- Sandbox: all ten suites pass; light and full staged starts reach the game. Speed-up on the phone is not yet measured.

### 2026-12-31 — R6: objective panel and joystick
- Owner reported that the objective and update panel stopped changing. Not reproduced in the sandbox. The panel now also re-reads both lines four times a second.
- Section 2, part only: joystick radius 68 to 104 with a larger knob, takes a thumb in the lower left, and stops short of the SIT button. Resizing, safe area and saved layouts are still open.
- Sandbox: all ten test suites pass. Not confirmed on a phone.

### 2026-12-31 — R7: save slots and new game
- Added Section 8 (save system, built) and Section 9 (realistic appearance, not started) at the owner's request.
- Phone app SAVE & LOAD: 5 slots, load, delete, new game. The automatic save still works as before.
- Sandbox: all eleven test suites pass. Not confirmed on a phone.

### 2026-12-31 — R8: rotating prison
- Added Section 10 (built) and Section 11 (platforms, not started).
- Fixed: the old fixed cell layout left the cells opposite the player empty.
- Fixed: a person whose 3D model failed to download was invisible; a plain figure now stands in.
- Not confirmed on a phone.
- Sandbox: all eleven test suites pass.

### 2026-12-31 — R9: laptop play
- M opens the map, F is melee; the captured mouse is freed when the phone, map, a conversation or an action menu opens; the first-run help shows keys where there is no touchscreen.
- Fixed: the map logged thousands of errors when its view was very small.
- Sandbox: all eleven suites pass. Not tried on a real laptop or phone.

### 2026-12-31 — R10: control size and parked car
- Section 2, part only: joystick and action buttons can be SMALL, NORMAL or LARGE in phone Settings. Dragging them elsewhere and safe-area handling are still open.
- The active car is saved where it was left, instead of returning to the dealership bay.
- Sandbox: all eleven test suites pass. Not confirmed on a phone.

### 2026-12-31 — R11: real seats and beds
- Added Section 12 (first two items built).
- Fixed: on a first start without a connection the player was invisible; a plain figure now stands in.
- Sandbox: all twelve test suites pass. Not confirmed on a phone.

### 2026-12-31 — R12: sleeping
- SLEEP appears while lying in a home bed or prison bunk.
- Sandbox: all twelve test suites pass. Not confirmed on a phone.

### 2027-01-01 — R13: shared seats and cell benches
- Other characters sit only on real furniture, walking to a free seat nearby; no more bench props appearing under them. Two people never take the same place.
- Cells are 0.5 m deeper with a bench on each side wall, to sit facing or beside a cellmate. The cellmate joins when you sit, and sleeps on the top bunk at night.
- Yard benches can be sat on. Not confirmed on a phone.

### 2027-01-01 — R14: controls
- Move the joystick (drag, then DONE), left-handed layout, dead zone choice, reset, and margins for notches and rounded corners. Running no longer flickers at its threshold; steering is gentler near the centre.
- Section 2 still needs the owner's phone check: walking, driving and notch margins on the device.

### 2027-01-01 — R16: conversations
- Dialogue is a sheet along the bottom, sized to its content; joystick and edge panels step back; the camera avoids blocked angles.
- Back / Escape closes the menu, map, phone or conversation before leaving. Conversation text can be set large.
- Open: a history view of earlier lines; a full audit of the map and phone pages on a device; owner's phone check.

### 2027-01-01 — R17: feelings (first slice of Section 1)
- Each person keeps trust, warmth and fear with dated reasons; temperament changes how much they scare; feelings ease with time and are saved.
- Observable in greetings, "What do you think of me?", refusing to walk with you, and keeping their distance when badly frightened.
- Open: confidence, stress, frustration and ambition; motives driving schedules; the other five domains.

### 2027-01-01 — R18: buy, cook, carry, eat (Section 4)
- Riverside Market puts the meal in your hands; you eat it or pack it into your bag. Full hands are not charged.
- Cooking happens at your kitchen counter, takes a few seconds, is paid only when finished, and leaves the meal in your hands. Home-cooked food now gives its energy when eaten.
- Checked by the actions suite. Not confirmed on a phone.
- Open: a visible seller handover and stocked shelves; ingredients as separate items; delivery jobs must require the carried item; the wider verb audit.

### 2027-01-02 — R19: roofs, roads, traffic, filling stations, uniforms
- Cell block: concrete ceiling and metro-tile roof over both sides' upper cells.
- Roads: fixed objects found standing in carriageways (buildings, dealership walls, bridge rails, props); traffic, police and taxis keep to their lane and stop at stop lines; parked commuter cars are hidden.
- More traffic near the player anywhere on the road network; more residents in the outer towns.
- Filling stations: five in the city plus the highway service areas. Repair is charged and includes one free respray; a respray alone costs $150.
- Uniforms: orange for prisoners (including the jailed player), navy for prison officers.
- Fixed: a cellmate could stay sitting on the top bunk in the daytime.
- Checked in the sandbox by the 12 test suites. Not confirmed on a phone. Uniforms were only seen on the stand-in figures, not on the downloaded character models.
- Open: fuel consumption and refuelling.

### 2027-01-02 — R20: deliveries are carried and handed over
- Courier gigs, work-shift deliveries and hospital supply runs: collect the package, carry it in your hands, press HAND OVER at the destination. Reaching the marker alone no longer completes them.
- Full hands cannot take a package; a cancelled, expired or confiscated job removes it.
- Checked by the actions suite and the other 11 suites in the sandbox. Not confirmed on a phone.
- Open: the elite express contract still completes on arrival; Daniel's documents are handed over in conversation without being shown in your hands; no receiving person stands at courier drop-offs.

### 2027-01-02 — R21: uniforms refitted (owner phone report on R19/R20)
- Reported: no number on the prisoner uniform, and the clothes underneath showed through.
- The model's own clothing is now coloured (orange or navy) instead of tubes hung over it; head, hands and shoes keep their look. Number on chest and back (player IC-7001).
- Rendered on two test rigs (three.js Soldier and Xbot, not shipped). The game's downloaded people could not be loaded in the sandbox, so awaiting a phone check.

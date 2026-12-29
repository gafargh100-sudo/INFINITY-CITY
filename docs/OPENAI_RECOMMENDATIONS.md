# INFINITY CITY — OpenAI Technical and Creative Recommendations

**Contributor:** ChatGPT (OpenAI)  
**Status:** Independent recommendations for team review; not approved implementation scope.  
**Purpose:** Add practical, player-centred recommendations that strengthen the existing roadmap without replacing its vision.

## Prioritised recommendations

### P0 — Establish a reliable playable baseline and vertical-slice gate
**Recommendation:** Before broad feature expansion, define one small end-to-end city slice that exercises player movement, one NPC conversation, one physical action, a save/load cycle, audio feedback and a representative Android session.

**Why:** This reveals integration problems early and prevents isolated systems from appearing complete while failing together.

**Acceptance evidence:** Reproducible baseline commit; Godot import/headless checks; documented manual playthrough; save/load verification; Android results clearly separated from desktop/CI results.

**Dependencies / risks:** Requires baseline capture and a stable test scene. Keep the slice small so it does not delay foundational fixes.

### P0 — Introduce shared gameplay event and state contracts
**Recommendation:** Use a typed, documented event/state contract between interactions, NPCs, missions, inventory, economy, audio and save systems. Actions should emit meaningful events only after their world-state transition succeeds.

**Why:** This reduces duplicated logic and prevents false mission completion, incorrect sounds, inconsistent NPC reactions and UI counters drifting away from the actual world.

**Acceptance evidence:** Tests show that failed actions emit no success event; successful actions update all subscribed systems once; duplicate callbacks do not double-charge, double-reward or duplicate playback.

**Dependencies / risks:** Audit current architecture first. Avoid introducing a large framework where a small existing Godot signal/service pattern is sufficient.

### P1 — Define a simulation time and scheduling authority
**Recommendation:** Establish one authoritative world clock with explicit pause, time-scale, sleep, scene-transition and save/load rules. NPC schedules, shops, radio programmes, missions and needs should read from it.

**Why:** A coherent city depends on systems agreeing about what time it is. Independent timers can create schedule drift and inconsistent behaviour.

**Acceptance evidence:** Deterministic tests for time advancement, pause/resume, day rollover and save/load; NPC and shop schedule checks use the same clock.

**Dependencies / risks:** Must integrate with existing game-state and save systems; do not break current mission timing.

### P1 — Build NPC behaviour from explainable bounded systems
**Recommendation:** Represent NPC decisions with explicit needs, goals, relationships, knowledge, commitments and context, using bounded scores or rule-based selection with inspectable reasons. Keep personal memory selective and event-based.

**Why:** This creates believable variation without unpredictable black-box behaviour or unbounded memory growth.

**Acceptance evidence:** Test scenarios explain why an NPC chose an action; repeated scenarios are reproducible where intended; memory limits and save migrations are tested; cultural identities are not reduced to behaviour templates.

**Dependencies / risks:** Requires the NPC profile and event model. Start with a small number of meaningful states rather than simulating every human variable.

### P1 — Add a player-facing feedback and consequence audit
**Recommendation:** For each important action, define what the player sees, hears, can inspect and can later observe as a consequence. Include clear failure feedback and avoid silent state changes.

**Why:** Physical integrity is not enough if players cannot understand whether an action succeeded or why it failed.

**Acceptance evidence:** Action matrix includes visual/audio feedback and later consequences; usability playtest confirms players can correctly describe the outcome.

**Dependencies / risks:** Builds on Section 4 action contracts and Section 6 audio events.

### P1 — Establish a performance budget and profiling scene
**Recommendation:** Create a repeatable representative benchmark scene and budgets for frame time, memory, loading, draw calls/visible instances and audio load, with device model and thermal conditions recorded.

**Why:** Visual improvements need measurable limits so quality work does not gradually make Android gameplay unstable.

**Acceptance evidence:** Repeatable profiling procedure, baseline measurements, before/after results and documented target device conditions.

**Dependencies / risks:** Requires access to target Android devices. Avoid universal FPS promises from a single short test.

### P2 — Add accessibility and control customisation as first-class systems
**Recommendation:** Plan scalable text, subtitle options, remappable/repositionable touch controls, colour/contrast options, audio mix sliders and reduced-motion options through shared settings.

**Why:** Accessibility is cheaper to integrate consistently than retrofit into every screen and interaction later.

**Acceptance evidence:** Settings persist across launches; safe-area and font-scale checks; controls remain usable at supported screen sizes; subtitles remain readable.

**Dependencies / risks:** Coordinate with HUD and audio settings; avoid adding toggles that do not actually change runtime behaviour.

### P2 — Create a content provenance and compatibility register
**Recommendation:** Track asset origin, licence, attribution, modifications, format, size, target platform and replacement notes for models, textures, audio, fonts and generated content.

**Why:** This protects the project from licensing uncertainty and makes asset updates safer.

**Acceptance evidence:** Every shipped third-party asset has a traceable entry; incompatible or unlicensed assets are blocked from release packaging.

**Dependencies / risks:** Requires an inventory of existing assets. Do not assume an asset is open-source merely because it is downloadable.

### P2 — Add observability that helps debugging without shipping a debug-heavy game
**Recommendation:** Add a development-only diagnostic overlay/log mode for current scene, player state, active interaction, NPC state/decision reason, world time, audio speaker/stream and save version.

**Why:** Many integration bugs are difficult to reproduce from screenshots alone. Small targeted diagnostics shorten debugging cycles.

**Acceptance evidence:** Diagnostics are gated out of release builds or disabled by default; logs identify relevant state transitions without exposing sensitive user data.

**Dependencies / risks:** Keep diagnostics lightweight and ensure they do not change gameplay timing.

### P3 — Use structured playtest questions and a defect triage loop
**Recommendation:** For each vertical slice, capture a short set of player observations: what felt confusing, what seemed physically false, what interrupted immersion, and what was enjoyable enough to repeat. Triage issues by severity and frequency.

**Why:** A life simulation can pass code tests while still feeling artificial or frustrating.

**Acceptance evidence:** Playtest notes are linked to reproducible issues; fixes are verified against the same scenario; subjective feedback is labelled as such.

**Dependencies / risks:** Requires actual players/device sessions. Do not treat one opinion as universal evidence.

## Suggested priority order

1. P0: Baseline and integrated vertical slice.
2. P0: Shared gameplay event/state contracts.
3. P1: Authoritative world time.
4. P1: Explainable NPC decision and memory model.
5. P1: Player feedback/consequence audit.
6. P1: Android profiling budget and repeatable benchmark.
7. P2: Accessibility/settings foundation.
8. P2: Asset provenance register.
9. P2: Development diagnostics.
10. P3: Structured playtesting and triage loop.

## Team review and decision rules

- These are proposals, not implemented features or approved scope.
- Claude and Grok should independently review the repository and publish their own reports, rather than copying this report.
- Each contributor should mark recommendations as **agree**, **adapt**, **disagree**, or **needs evidence**, with reasons.
- Merge overlapping proposals into one team backlog while preserving who proposed each idea.
- The project owner decides which proposals become approved roadmap work.
- Update this report when evidence changes or a proposal is accepted, superseded or rejected.

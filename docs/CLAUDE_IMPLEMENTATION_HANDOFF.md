# Claude Implementation Handoff — INFINITY CITY

## Assignment

Work on the existing **gafargh100-sudo/INFINITY-CITY** Godot 4 project. This is an Android-first 3D life simulation, not a new project. Preserve existing gameplay and project structure. Follow `ROADMAP.md` as the canonical checklist.

The user's direction: make the city feel like a convincing human world; let NPCs and their lived experiences teach through play; make touch controls comfortable and predictable; keep dialogue from hiding the world; ensure every verb produces the action it promises; raise visual quality without sacrificing Android performance.

## Required working method

1. Inspect the existing code before editing. Identify the exact scripts/scenes responsible for each behaviour.
2. Capture the baseline and report the current branch/commit, Godot version, CI status, and known defects.
3. Work in small independent sections. Do not attempt a risky whole-project rewrite.
4. Preserve save compatibility. Add explicit save migrations when adding persistent NPC/action state.
5. Add automated regression tests and run the existing Godot validation workflow after each section.
6. Do not mark roadmap items done until acceptance criteria pass. Distinguish code/CI verification from physical Android playtesting.
7. After a section is complete, package the complete runnable project as a ZIP from the exact tested commit. Include a manifest with commit SHA, Godot version, tests, device validation status and known limitations.
8. Keep licences and asset credits. Do not add paid services or unlicensed assets without approval.
9. Never claim photorealism or stable frame rate without visual review and device measurements.

## Work packages

### WP1 — Baseline and action audit
- Map NPC definitions, routines, dialogue, social state, save/load, player controls, vehicle controls, interaction prompts and all visible verbs.
- Produce an action matrix: verb, UI location, target, current code path, actual effect, mismatch, required fix, test.
- Find every instance where a label implies a physical action but only changes a counter/flag.
- Do not change gameplay in the audit-only commit unless a clear blocker is found and separately documented.

### WP2 — Verb-to-world action integrity (priority)
Build a canonical action contract/registry. For each action define actor, target, preconditions, physical animation/interaction, state transition, inventory/money/time effects, feedback, failure cases and save persistence.

Critical example:
- Buy meal: payment and order/fulfilment state.
- Collect meal: player approaches the actual meal/serving point and performs a pickup or handover; the item becomes carried or enters inventory.
- Eat meal: separate consume action; item is removed and hunger/energy/mood changes.
- Cooking must use ingredients and a cooking station, then place a prepared meal in the world.
- Delivery requires the correct item to be carried to the recipient and handed over before completion/reward.

Do not represent physical collection with a UI-only counter. If the current project cannot support a promised verb, implement the physical action or change the label so it truthfully describes what happens.

### WP3 — Touch joystick and driving
- Inspect current mobile control implementation and reproduce the premature walk/jog/run triggering.
- Increase effective touch area and visual size; allow repositioning within safe bounds and saved layout settings.
- Implement touch ownership/capture, stable initial touch origin, dead zone, smoothing and hysteresis between walk/jog/run.
- Ensure thumb settling and micro-drift do not start movement.
- Separate on-foot and vehicle input profiles. Validate steering, low-speed precision, acceleration and braking.
- Test release, multitouch, edges, left/right-handed use and varied aspect ratios.

### WP4 — Dialogue and HUD
- Replace screen-covering dialogue with a compact anchored panel.
- Keep NPC and world visible; keep line and response choices readable and tappable.
- Audit all UI panels and interaction prompts for overlap and obstruction.
- Respect Android safe areas, aspect ratios and font scaling.
- Avoid adding more full-screen panels to solve small interaction problems.

### WP5 — Six-domain human-world learning and replayability
Implement the six domains through NPCs and events:
1. Human nature — emotions, ambition, relationships, trust, fear, motivation.
2. Ethics — integrity, responsibility, fairness, loyalty, consequences.
3. Culture — varied societies' ways of understanding and interacting with the world.
4. Tradition — customs, heritage, family and community values.
5. Lifestyle — daily routines, work, health, social life and personal development.
6. Human interaction — communication, friendship, negotiation, leadership and conflict.

Do not build six passive lesson menus. Give NPCs distinct profiles, values, motives, schedules, relationships, boundaries and memories. Their states and the player's choices must affect conversations, trust, opportunities, routines, missions and world events. Different NPCs may participate in several domains. Represent cultures respectfully and avoid stereotypes.

Create replay value through persistent consequences and evolving lives: NPCs remember help, promises, missed commitments, gifts, conflict and reconciliation; recurring events and personal goals change over time; repeat visits reveal new situations rather than repetitive daily reward prompts.

### WP6 — Complete-world visuals, collision and performance
Graphics and appearance apply to everything: player, every NPC, vehicles, interiors, buildings, mountain and skyline views, roads, barriers, terrain, props, lighting, animation and collision. Audit visible geometry against collision shapes; prevent clipping, floating, snagging and vehicles passing through solid objects. Improve materials, scale, detail, camera, LOD and distance transitions. Measure Android frame time, memory and thermal behaviour.

### WP7 — Hearing: audio, conversational talk and radio
Treat all hearing-related systems as one category:
- Location-aware ambience for streets, homes, shops, workplaces, roads, weather and nature.
- Contextual sound effects for footsteps, doors, engines, tyres, horns, collisions, object handling, cooking, eating and other physical actions.
- Spatial NPC/player conversational voices with natural timing, emotion and turn-taking; spoken lines must match the displayed dialogue and NPC.
- Subtitles/text fallback and independent volume controls for voices, effects, ambience and radio.
- Functional in-world radio stations in vehicles and at home, with power, station selection, volume, mute, presenters/programmes and correct playback handoff when entering/exiting or changing devices.
- Use original, public-domain or properly licensed music and speech only.
- Validate spatial audio, indoor/outdoor transitions, clipping, loudness, interruptions, Bluetooth/headphones and phone speaker playback on Android.



#### WP7 voice identity and speaker-routing requirement
- Give every named and recurring NPC a stable, individually recognisable voice identity keyed to their persistent NPC ID. Preserve the casting across scenes, save/load and repeat conversations.
- Define each voice profile with its assigned voice asset/preset, language/accent, pitch range, timbre, speaking rate and expressive range. Do not use demographic stereotypes as a shortcut for casting.
- Route every spoken line through the current speaker's identity and line asset. The voice must match the visible NPC and displayed subtitle. A speaker change must switch identity cleanly; one NPC must never inherit another NPC's voice.
- Keep each NPC recognisable across emotional deliveries while allowing natural changes in pace, tone and expression.
- Prevent shared-player race conditions, overlapping lines, stale callbacks and speech continuing after a turn, conversation, scene or NPC interaction ends. Define interruption, cancellation, queueing and audio-focus behaviour.
- Extend voice coverage beyond the current small initial cast. Track voice assets, preset/model, language, licence and provenance. Missing/unknown voices must fall back transparently to subtitles/text, not a misleading generic voice.
- Add automated coverage checks and tests for missing assets, unknown NPC IDs, simultaneous speakers, speaker changes, interruption, scene changes, save/load and fallback. Run the tests, debug failures, and repeat until the acceptance suite passes.
- Verify on Android with phone speaker and headphones/Bluetooth; report what was actually tested and any remaining limitations.

**Voice acceptance:** every voiced named/recurring NPC has a unique stable casting; dialogue lines are correctly attributed to the visible speaker; interruption and turn-taking are reliable; no cross-NPC voice leakage or orphaned playback; subtitle fallback works; tests and Android listening checks are recorded. Do not mark complete on the basis of a voice folder or generation workflow alone—verify runtime playback and speaker mapping.

### WP8 — QA, packaging and release discipline

- Audit existing stylized human GLBs and procedural assets; identify highest-impact quality gaps.
- Improve human proportions, faces, skin/hair, clothing, footwear, rigs, expressions, gestures and contextual animations.
- Upgrade high-visibility buildings, interiors, vehicles, roads and props with coherent PBR materials and scale.
- Use LOD, instancing, shared materials, culling and collision proxies.
- Keep the mobile-safe renderer baseline unless measured evidence supports another tier.
- Report sustained frame-time, memory, thermal and loading measurements on target Android hardware. If no physical device is available, leave device validation open.

## Definition of done per section

- Feature works in the actual game, not only in a menu or code stub.
- Automated tests cover critical state transitions and regressions.
- Existing save data is preserved or migrated.
- Godot import/parser/headless smoke tests pass.
- UI and gameplay are manually reviewed in-engine; Android device checks are recorded where applicable.
- Roadmap status is updated honestly.
- Full project ZIP is generated from the tested commit and verified to extract/open.

## User's priority

The user expects semantic precision. Think through what an action means in the physical world before implementing it. A character must actually perform the action, the correct object/state must change, and the player must be able to see and understand the result. Do not use UI counters as substitutes for physical gameplay.

## Current status

This is a handoff specification, not evidence that any of these work packages are implemented. Begin with WP1 and report findings before modifying core systems. Then implement WP2 first, followed by WP3 and WP4. Keep the remaining work open and visible in ROADMAP.md.


## Additional user clarification — audiovisual quality
The user expects the visual and audio experience to feel coherent and convincing throughout the game. Visual scope is the entire environment and every object/character, including collision—not just character models. Hearing includes ambience, sound effects, conversational talk and radio at home/in vehicles. Do not promise a perfect result; define review criteria, test on actual devices and iterate until defects are reduced and documented.


## Required independent recommendations report

The user wants Claude to participate as an active member of a three-contributor AI team alongside ChatGPT (OpenAI) and Grok. The three contributors should independently review the project, contribute ideas and compare recommendations constructively.

**You must create and maintain `docs/CLAUDE_RECOMMENDATIONS.md` in this repository.** Do not wait for the user to copy another prompt. This handoff and the roadmap are the instruction to create it when you next work in the repository.

Your report must:
- Be based on your own inspection of the current repository, architecture, assets, tests and roadmap.
- Contain original technical and creative recommendations, not a paraphrase of the OpenAI report.
- Prioritise each proposal as P0 (critical/foundation), P1 (high impact), P2 (valuable) or P3 (exploratory).
- Explain player/project value, rationale, dependencies, affected systems, risks, complexity and validation evidence.
- Distinguish verified findings from assumptions and research questions.
- Include a recommended implementation order and identify proposals that need the project owner's decision.
- Link to `docs/OPENAI_RECOMMENDATIONS.md` and note where you agree, adapt, disagree or need more evidence, with reasons. Do not claim to speak for Grok.
- Add a concise, prioritised summary and link to your full report in the multi-contributor recommendations section of `ROADMAP.md`.
- Keep proposals separate from approved scope and implemented work. Do not mark recommendations as completed features.

Grok is also expected to create `docs/GROK_RECOMMENDATIONS.md` independently and add a prioritised summary and link to the roadmap. Preserve contributor attribution when proposals are compared or consolidated.

The project owner retains final approval over scope and priorities. Your role is to bring independent engineering judgement, constructive criticism and creative initiative, not merely execute instructions.

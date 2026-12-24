# Android performance and release checklist

## In-game performance readout
The HUD shows live FPS and active node count. Use this as a quick diagnostic only; it is not a substitute for profiling.

## Physical-device test
1. Open the project in Godot 4 and let all GLB imports finish.
2. Run the project on the target Samsung Android device.
3. Test for at least 10 minutes: Central District, all destination interiors, map open/close, phone scrolling, NPC conversations and the traffic loop.
4. Record FPS at idle, while moving through the crowd, and with the map/phone open.
5. Repeat after the device has warmed up. Watch for sustained frame drops, overheating, crashes, missing models and touch input problems.
6. Check that bank balances, job shifts, college credits, inventory, health, relationships and mission state survive closing and reopening the game.

Initial mobile target: sustain 30 FPS on the target device, avoid repeated frame drops below 20 FPS, and keep memory stable over the full test. Reduce pedestrian count, shadow quality, material complexity or traffic count if profiling shows a bottleneck.

## Release export
1. Install the Android export templates matching the exact Godot editor version.
2. If exporting from the Godot Android editor, use its supported on-device export setup where available. If exporting from a desktop editor, configure OpenJDK 17 and the Android SDK paths in Editor Settings.
3. Add an Android export preset. Set a permanent package ID, app name, version, landscape/portrait choice and ARM64 architecture.
4. Create your own release signing keystore and store its password securely outside GitHub. Never commit the keystore, passwords or a populated export_presets.cfg containing credentials.
5. Export a release APK for direct device testing, or an AAB for Google Play.
6. Install the exported artifact on the target device and test fresh install, save persistence, permissions, audio, touch controls and app resume.
7. Keep a signed backup of the keystore and record the package ID/version used for each release.

## Current status
This repository has not yet produced a signed Android release artifact. The release keystore and signing identity must be created and controlled by the owner. Godot import/startup validation and physical-device profiling must pass before release. The live FPS/node counter is diagnostic, not proof of a successful benchmark.


## New production-feature verification

These checks are required on the target Samsung phone before the next testing milestone is accepted:

### Character and vehicle visuals
- [ ] Confirm distant NPCs do not download/render detailed character meshes until they enter the visibility radius.
- [ ] Confirm model downloads are serialized, cached, and fall back cleanly on failed/slow mobile data.
- [ ] Confirm all twelve additional civilian GLBs download, cache and replace temporary fallback meshes.
- [ ] Confirm Franklin and Brad use distinct models and switching in both directions works repeatedly.
- [ ] Confirm Idle/Walk/Run transitions remain smooth for civilians and the player.
- [ ] Enter the owned vehicle and verify the camera sits behind the dashboard, sees the windscreen and road, and does not clip through the roof.
- [ ] Verify the steering wheel and front wheels respond to steering and all four wheels rotate with travel.
- [ ] Verify traffic and police use lightweight GLBs, police lights still work, and missing downloads leave usable fallbacks.

### Mobile controls and map
- [ ] Drag-scroll the phone through every page without activating buttons accidentally.
- [ ] Drag-scroll the destination list and verify every location can be selected.
- [ ] Confirm the minimap stays fixed in its screen frame and cannot be dragged away.
- [ ] Confirm the full map opens/closes without covering or disabling essential controls.
- [ ] Test joystick, Talk, Jump, Shoot and right-side camera-look gestures with one and multiple fingers.

### World time and daily activities
- [ ] Confirm one real minute advances the game clock by exactly one in-game hour.
- [ ] Confirm a full in-game day takes 24 real minutes and the HUD clock remains visible.
- [ ] Confirm a prison sentence day decreases only at a real in-game day boundary.
- [ ] Confirm sleeping for eight in-game hours takes eight real minutes and does not instantly skip a sentence day.
- [ ] Confirm sit, sleep and relax lock/unlock player movement correctly and restore the character pose afterward.

### Correctional campus
- [ ] Confirm the player can walk around the prison yard and interact with inmates and guards.
- [ ] Confirm the closed perimeter and gate prevent leaving before release.
- [ ] Confirm the cell blocks, exercise yard, admin/mess buildings and guard towers are visible and collision-safe.
- [ ] Confirm release places the player outside the gate, not back inside the campus.
- [ ] Profile the full prison population and traffic on the target device for sustained 30 FPS and stable memory.

None of these checks is marked complete until it has been performed on the physical Android device.


## CI runner availability blocker — 2026-12-24

The Godot Validation workflow has been strengthened to use Godot 4.3's explicit headless resource-import mode, verbose logs, a longer main-scene startup smoke test, and log-artifact upload. Duplicate feature-branch push runs have been removed; pull requests and main still validate.

The latest pull-request run (run 51623662086, commit 65bfdee3bc0bce48c64a6228b7df6f92828152db) fails before any job step begins: GitHub reports no executed steps and no runner allocation. The previous successful main-branch run (run 51405374075) did allocate a runner and passed all five steps. This points to an Actions runner/plan/permissions availability problem, not a demonstrated Godot script failure.

- [ ] Restore GitHub-hosted runner allocation for this repository/account.
- [ ] Re-run the PR workflow and capture the Godot import and startup logs.
- [ ] Fix every actual parser/import/startup error revealed by those logs.
- [ ] Require the Godot Validation check to pass before merge.

Do not mark CI as passing based on a workflow run that never started its steps.

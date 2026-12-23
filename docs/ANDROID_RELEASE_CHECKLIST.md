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
1. In Godot, install the matching Android export templates.
2. Configure Android SDK/JDK paths in Editor Settings.
3. Add an Android export preset. Set a permanent package ID, app name, version, landscape/portrait choice and ARM64 architecture.
4. Create a release signing keystore and store its password securely outside GitHub. Never commit the keystore or passwords.
5. Export a release APK for direct device testing, or an AAB for Google Play.
6. Install the exported artifact on the target device and test fresh install, save persistence, permissions, audio, touch controls and app resume.
7. Keep a signed backup of the keystore and record the package ID/version used for each release.

## Current status
This repository has not yet produced a signed Android release artifact. Godot import/startup validation and physical-device profiling must pass before release. The live FPS/node counter is diagnostic, not proof of a successful benchmark.

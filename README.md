# INFINITY CITY

A 3D open-world global city life simulation game.

## First testing milestone

This is the first feature-complete prototype intended for an initial Godot import and device test. It is not yet verified as runnable on a device.

Included:
- Procedurally assembled Central District with roads, buildings and collision.
- Third-person player movement, follow camera, jumping and touchscreen camera look.
- On-screen Android movement, jump, talk and phone controls.
- Four named pedestrian characters you can approach and talk to.
- First mission: accept Maya's request, find the glowing parcel marker, return to Maya and receive $150.
- HUD showing the current mission and conversation feedback.
- In-game phone panel showing wallet balance and placeholder app categories.
- Godot 4 with GL Compatibility renderer for mobile testing.

## Requirements
- Godot 4.3 or newer.
- Renderer: GL Compatibility.

## First test
1. Download or clone the repository.
2. Open the project folder in Godot.
3. Let Godot import the project.
4. Run the main scene.
5. Walk close to a pedestrian and press TALK (or E on keyboard).
6. Speak to Maya to start the mission.
7. Follow the glowing LOST PARCEL marker and walk close to it.
8. Return to Maya and speak to her to complete the mission and receive $150.
9. Open the phone using PHONE (or Tab).

## Controls
- WASD or arrow keys: move.
- Mouse / touchscreen drag: rotate camera.
- Space: jump on desktop.
- E / TALK: interact with nearby pedestrian.
- Tab / PHONE: open or close phone.
- Escape: release mouse on desktop.
- On-screen directional buttons: move on Android.

## Known limitations
- NPCs are stationary prototype characters; schedules, walking routines and deeper dialogue are not implemented yet.
- The phone is an initial interface, not yet connected to real job, banking, messaging or map systems.
- Mission progress and wallet are not yet saved between sessions.
- City is a small test district, not the full planned metropolis.
- No Android APK has been built yet.

## Development rule
Do not describe a feature as working on-device until it has been run and verified in Godot. Record actual errors from the first import/test and fix those before adding more systems.

## Roadmap
1. Verify this prototype in Godot on Android and fix issues.
2. Add moving pedestrians, richer conversations, stranger-help missions and persistent saves.
3. Add phone apps, jobs, salaries, banking, education, relationships and property.
4. Expand the city with transport, traffic, businesses, events and more districts.

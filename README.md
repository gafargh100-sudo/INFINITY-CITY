# INFINITY CITY

A 3D life-simulation game built in Godot 4 for Android and desktop.

## Current playable milestone
- Third-person movement, camera look and jump.
- Realistic human character meshes for the player and named pedestrians (download assets once using the script below).
- Central District exploration and pedestrian conversations.
- Five named districts with physical destination buildings and outdoor landmarks.
- GPS destinations placed at reachable entrances, with routes drawn along the city street grid.
- First stranger-help mission: accept Maya's request, find her parcel, return it and earn $150.
- Phone panel with wallet and contact information.
- Touch controls for movement, jumping and talking.


## City navigation milestone
The map destinations now correspond to 3D structures or outdoor landmarks in the world. The bank, careers office, university, hospital, market, café and Maya's home have collision-enabled exterior buildings with named signs and marked entrance areas. Central Plaza, Student Square and Riverside Park are outdoor landmarks. Their entrance/visit points are the GPS targets.

The current road layout is a fixed grid. GPS guidance calculates a Manhattan-style route across that grid, then adds short walking connectors from the player to the road and from the road to the destination entrance. This is not yet full A* pathfinding, traffic-aware navigation, or enterable building interiors. Those are separate milestones.

## Required character assets
The human models are separate CC0 GLB assets. From the project root in Termux, run:

```sh
bash tools/download_character_assets.sh
```

Then reopen the project in Godot and allow the GLB files to import. The models are static meshes at this stage: they replace the capsule people, but skeletal walking animations and facial animation are not yet implemented.

Assets are from Mint's free CC0 character library:
- Realistic Young Black Man
- Realistic Young Black Woman
- Realistic Human (male in white shirt)

## Run
1. Open this folder in Godot 4.
2. Wait for asset import to finish.
3. Run the main scene.
4. Use the left touch pad to move and drag the right side of the screen to rotate the camera.
5. Approach Maya and press TALK to start the parcel mission.
6. Follow the objective marker, then return to Maya.
7. Use PHONE to view the wallet.

## Controls
- WASD / arrow keys: move.
- Mouse or touchscreen drag: camera.
- Space: jump.
- E / TALK: interact.
- Tab / PHONE: open phone.
- Escape: release mouse.

## Honest limitations
This is an early playable slice, not the complete planned global city. The supplied realistic human models are static and do not yet have walk cycles. NPC schedules, traffic, saving, full phone apps, jobs, college, relationships and the wider city remain future work. Test on the target Android device before treating the build as verified.

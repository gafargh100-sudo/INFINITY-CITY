# Pedestrian Navigation

INFINITY CITY builds a runtime 3D navigation mesh from the city's static collision geometry during world startup.

## Current behaviour

- NPCs use `NavigationAgent3D` to request paths around baked building and wall geometry.
- The navigation mesh is baked with an agent radius and height so pedestrian paths keep clearance from walls.
- Wandering destinations are sampled near each NPC's home position and accepted only when they lie close to the walkable navigation surface.
- Brad's meeting movement and recruited-companion following use the same pathfinding system instead of direct-line steering.
- Navigation-agent avoidance helps pedestrians steer around one another.
- Character movement uses collision-aware `CharacterBody3D.move_and_slide()`; idle/walk/run animation changes use a short blend.
- NPCs are held until the navigation bake is complete. If baking produces no walkable polygons, pedestrians remain paused rather than walking through geometry.

## Current scope and limitations

- The current city is a compact, mostly single-level prototype. The navigation mesh is baked once at startup from static colliders.
- New or moved static buildings require a navigation rebake.
- Stairs, elevators, locked doors, scripted door opening, and multi-floor navigation links are not implemented by this change.
- NPC animation quality still depends on the animation clips included in each character rig.
- Automated Godot import/parser and startup smoke tests do not replace visual and movement testing in the Android build.

## Validation

The Godot 4.8 workflow checks project import, script parsing, headless startup, and project packaging. A real device test is still required to confirm that pedestrians route around the actual rendered city as expected.

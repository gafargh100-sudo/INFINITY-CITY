# Character assets

INFINITY CITY downloads its licensed character GLB files automatically on first launch.

- The installer is `scripts/character_assets.gd` and is registered as the `CharacterAssets` autoload.
- Files are cached in Godot's writable `user://characters/` directory; they are not written into the project folder.
- Only missing files are requested. The downloads are sequential to reduce network pressure on mobile devices.
- The game can start without a connection, but the rigged human models will only appear after their files have been downloaded successfully.
- Local GLB files in this folder can be used as offline overrides.

Source: Vinish.Dev, Rigged People 3D Models. Models are released under Creative Commons Attribution 4.0 (CC BY 4.0). Required attribution: "Character name" by vinish.dev, https://vinish.dev/free-3d-models/people/, CC BY 4.0.


## Facial rig requirement

Every character intended for story dialogue should expose at least one of:
- facial blend shapes for expressions, mouth movement and blinking; or
- a deforming facial skeleton with jaw and/or eyebrow bones.

The dialogue performance system detects supported controls at import time. The Godot asset validation suite fails a character asset that has no supported facial controls, rather than silently treating a rigid face as fully animated.

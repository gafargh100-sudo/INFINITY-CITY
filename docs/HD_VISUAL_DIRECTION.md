# INFINITY CITY — HD Visual Direction

## Visual target

INFINITY CITY is an original contemporary open-world city with a grounded, high-detail visual presentation. The target is a coherent HD world across gameplay, not a high-resolution menu over placeholder geometry.

The visual language should be believable modern West African urban life: locally plausible architecture, street layouts, shopfronts, signage, vehicles, clothing, street furniture, vegetation, lighting and surface wear. It must remain an original IP and must not reproduce protected GTA characters, maps, missions or assets.

## Whole-game quality requirements

- **Characters:** properly proportioned, rigged human models; believable faces, skin and hair materials; detailed clothing and footwear; distinct silhouettes; consistent animation quality; no mannequin-like placeholder figures.
- **Vehicles:** complete exterior geometry, correct proportions, wheel arches, tyres, alloy rims, glazing, mirrors, lights, bumpers, grille, plates, interiors, steering wheels and animated wheels. Different vehicle classes must not share one box-car silhouette.
- **Buildings:** designed architectural silhouettes, façade depth, windows with frames and reflections, doors, signage, roof equipment, balconies and service access. Important venues need finished, furnished interiors and visible staff.
- **Streets:** layered asphalt and concrete materials, lane markings, crossings, curbs, drains, manholes, pavements, road signs, poles, traffic lights and believable wear.
- **Objects:** authored models and materials for benches, bins, kiosks, barriers, fences, shop displays, vegetation, street lights and indoor props.
- **Lighting:** physically plausible sun/sky balance, contact shadows, warm/cool interior lighting, emissive practical lights, exposure and colour grading.
- **Presentation:** coherent texture scale, consistent material response, no obvious intersections, floating props, blank façades or repeated obvious geometry.

## Asset and performance pipeline

1. Replace the most visible placeholder geometry with production-quality, correctly scaled assets.
2. Use PBR materials with albedo, normal, roughness and metallic maps where appropriate. Prefer 2K textures for hero assets and 1K/trim atlases for repeated city assets; use mipmaps and texture compression.
3. Use LODs, instancing, occlusion/frustum culling, collision proxies and shared materials for city-scale performance.
4. Keep a mobile rendering profile and test on the target Samsung device. Do not enable expensive renderer features blindly.
5. Validate every imported model for scale, origin, forward axis, rig, animations, collision, texture paths, licensing and file size.
6. Build the city in approved geographic blocks. Do not expand the map until the master road, junction, building-footprint and entrance layout is approved.

## Current implementation status

The current project still contains procedural placeholder geometry and downloaded character GLBs. The recent visual foundation pass improves material response, street markings, building façade/roof detail, vehicle exterior fittings, lighting balance, anti-aliasing and texture filtering.

This is a foundation pass, **not a claim that the entire game is already photorealistic or at final HD asset quality**. Production-quality character, vehicle, building, environment and prop assets still need to replace the remaining primitives. Runtime performance and visual quality must be checked on the target Android device before calling the HD target achieved.


## Character identity and wardrobe implementation

Named residents use the available distinct human model set rather than one shared crowd mesh: casual man/woman, business man/woman, doctor, construction worker, runner woman and soldier. Franklin and Brad have separate protagonist model identities. Maya, Daniel, Amina, David, Sarah, Ibrahim, Grace, Leo and the six service attendants have explicit model assignments. A wardrobe pass applies identity-specific clothing tints when imported material names identify fabric/clothing surfaces and attaches small role accessories to matching skeleton bones where those bones exist.

This is an improvement over one generic model, but it is not yet a complete character-creation pipeline. Production character work still requires individually authored faces, hair, skin, clothing meshes, footwear, body proportions, rigged animation sets and quality review for every named character. Reusing the same base GLB for two residents is not considered a finished distinct character.

## Audio implementation and outstanding voice work

The audio manager now has layered city music/ambience, interior room tones, pooled overlapping sound effects, varied footsteps, traffic engine loops with speed-linked pitch, occasional positional traffic horns, vehicle engine audio, police sirens, door sounds and UI/interaction cues. The sound system remains lightweight and uses generated PCM loops so the prototype does not need large audio downloads to start.

**Spoken character dialogue is a separate requirement.** The current game still displays dialogue text; it does not yet have a full recorded voice cast. The audio manager supports per-character greeting recordings under `res://audio/voices/<npc_id>/greeting.ogg`, `.mp3` or `.wav`, but those recordings must be produced and added. Do not mistake an interaction tone for a spoken line. A production sound pass still needs recorded dialogue with distinct Nigerian-English character voices, layered ambience for each district, indoor crowd/room sounds, footsteps by surface, vehicle pass-bys, tyre/brake sounds, horns, police radio/siren, doors, phones and mission stingers.


## Combat, public ATM placement and voice licensing

- The player uses a distinct forward-leaning two-arm aiming pose while targeting with a firearm, and a guarded melee stance with a short punch extension on impact. Pose updates run after the imported character animation player so the combat posture remains visible.
- Unarmed melee damage is one third of the equivalent bullet damage, rounded to the nearest whole health point. NPC-specific bullet resistance is respected.
- Public ATMs are positioned directly beside the bank, hospital and Riverside Market buildings, not on the road surface. All three are registered as map destinations and wallet-service interaction points.
- Main character dialogue is being generated with Kokoro-82M American English presets. The model and inference package are Apache-2.0; see `audio/voices/OPEN_SOURCE_VOICE_CREDITS.md` for per-character voice credits once generated assets are committed.


## Vehicle usability and correctional-facility population

- Purchased cars spawn in a marked customer parking bay beside INFINITY MOTORS, away from the carriageway. A new purchase is ready to drive; older locked saves offer an explicit unlock-and-drive action.
- The touch driving layout exposes GAS and BRAKE / REV while seated. The left joystick steers and can also accelerate or brake. Reverse engages only after the vehicle slows to a stop. A speed/gear readout is shown while driving.
- Vehicle steering follows the visual front of the car, and the collision body is aligned more closely with the wheelbase. The driver exits beside the car rather than being dropped at a distant point.
- City Correctional Facility now has four named inmates, an officer, bounded inmate movement inside the facility, individual dialogue, and Kokoro-82M open-source American English voice lines.
- These changes improve first-playable realism but do not make the city production-complete. The next realism passes still need a wider pedestrian population with schedules, traffic rules and collision response, more authored vehicle models/animations, richer prison routines and cell access, and device-side visual/performance testing.


## 2026-12-24: realistic vehicle, interior and prison pass

- The project now targets Godot's Mobile renderer instead of GL Compatibility so the PBR car and furniture materials can use the mobile Vulkan renderer on supported Android hardware.
- Five licensed hero vehicle GLBs are cached on the device: executive sedan, luxury SUV, boxy off-roader, rear-engine sports coupe and retro city car. The hero models include a complete cockpit, glazing, separate wheels and steering wheel. Owned cars and dealership display cars use these models; traffic and police switch to detailed models only near the player and use lighter fallback geometry at distance.
- The owned-car camera is positioned at the driver's seat and looks through the front windscreen. Steering wheel and front wheels respond to steering; wheel rotation follows vehicle speed. Separate GAS and BRAKE pedals remain on the right, with a horizontal-only steering joystick on the left.
- Eleven CC BY 4.0 furniture models are cached after the vehicle downloads. Selected residential, dealership, bank, office, hospital, cafe and university interiors receive real-scale sofa, armchair, desk, chair, dining set, bookshelf, wardrobe, floor lamp and coffee-table models with collision bodies. Procedural interior props remain as fallback.
- Prison now has two enclosed inmate cells, barred sliding gates, bunks, toilets, an officer station and a separate fenced exercise yard with benches and exercise bars. Inmates return to cells at lock-up; gates remain open while they walk back.
- The city uses textured concrete and noise-varied asphalt/facade materials, updated sky lighting, shadows, filmic tone mapping and subtle atmospheric fog.
- Phone contacts support message threads and custom-value transfers from the player's bank account. Transfer history and recipient balances persist.

### Remaining work and validation limits

- This is not yet a complete photorealistic HD world. Bespoke facial/body assets and richer character animation, authored building exteriors, proper asphalt/concrete PBR texture sets, traffic-rule/collision polish, richer interiors for every destination and the full city-map/entrance audit remain.
- High-detail car and furniture files are downloaded once at runtime and cached under `user://`; if a download fails, the procedural fallback remains. The first download pass uses mobile data.
- The latest GitHub Actions jobs were created but no runner was assigned (`runner_id=0`, no steps). Therefore the latest changes have not been parsed, smoke-tested or packaged by CI. Android visual, touch and performance testing is still required.

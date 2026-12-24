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

The current project still contains procedural placeholder geometry and downloaded character GLBs. The recent visual foundation pass improves material response, street markings, building façade/roof detail, vehicle exterior fittings, lighting balance, anti-aliasing and texture filtering. The latest city pass adds a warmer physically motivated sun/sky balance, softer directional shadows, subtle distance haze, controlled bloom, roughness variation on facade/asphalt/ground surfaces, darker asphalt, transparent architectural glazing, and three window bays per building elevation instead of one central placeholder window. Anisotropic texture filtering is raised to 8x for oblique road and facade surfaces. These are still procedural improvements; they do not replace authored high-resolution PBR asset sets or a complete environment art pass.

### Current environment and vehicle-detail pass

The latest procedural art pass adds ground-floor commercial frontage to the generic city blocks: tinted shop glazing, framed mullions, a distinct entrance, a projecting canopy, individual fascia colours and readable shop signs. Street trees now use several overlapping foliage masses with varied green values rather than one spherical crown. These additions use shared low-cost primitive meshes and standard materials so the existing GL Compatibility mobile renderer remains in place.

The shared vehicle cockpit now has additional driver-facing instrument dials, metallic gauge rings, small vent slats, a glovebox, rear-view mirror and sun visors. These details are positioned around the existing first-person windscreen camera and are intended to make the cabin more legible while driving. They are still procedural geometry; they are not a substitute for scanned or artist-authored vehicle interiors.

The latest vehicle refinement adds a sloped front and rear windscreen, subtle hood character lines, a layered grille with narrow metallic bars, lower rocker panels and restrained door shoulder/contour creases. These details improve the vehicle's silhouette and highlight control without introducing real-time lights or expensive post-processing. The glazing angle and driver sightline still need in-engine visual review across vehicle classes.

**Mobile budget:** keep the Compatibility renderer, avoid per-object real-time lights, favour shared materials and static geometry, keep texture sizes modest, and profile frame time, memory and thermal behaviour on the Samsung target before increasing scene density. Any future higher-quality renderer profile must be optional and benchmarked rather than replacing the mobile-safe default.

This is a foundation pass, **not a claim that the entire game is already photorealistic or at final HD asset quality**. Production-quality character, vehicle, building, environment and prop assets still need to replace the remaining primitives. Runtime performance and visual quality must be checked on the target Android device before calling the HD target achieved.


## Mobile-first interface and world clock

- The full map is a fixed HUD panel and its drawing surface does not pan when touched or dragged. The always-visible minimap remains anchored to the bottom-right screen region and tracks the player.
- Phone and map panels use viewport-relative anchors so they remain on-screen on narrow Android displays. Scrollable lists use vertical touch scrolling, with larger tap targets and reduced scroll dead-zone.
- World time runs at one real second per in-game minute: one game hour per real minute and one game day per 24 real minutes. Prison sentences use this same clock and cannot be skipped from the phone.
- Prison routines are scheduled against game hours rather than rapid real-time toggles.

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


### Cockpit visibility and cabin openings

The procedural cabin uses a solid roof with open side and front/rear window apertures. Glazing and structural pillars are layered into those openings; an opaque closed cabin loft must not sit behind the glass, because it blocks the driver's view. The first-person camera remains inside the cabin, looking through the front windshield. Verify visibility in Godot at driver eye height and check the view at steering extremes before treating the cockpit as complete.


### Reflective glazing and ground-floor entrances

Procedural facade glazing uses opaque, dark reflective materials over the solid facade mesh. This avoids transparent sorting and wall-through-pane artifacts in the GL Compatibility mobile renderer. Window bays now include shallow projecting concrete brows for shade and stronger facade depth. Ground-floor shopfronts use the same reflective glazing language, with a separately framed glazed entrance leaf and metal pull handle. These details improve readability at street level without introducing per-object dynamic lighting or high-resolution texture dependencies. They remain a procedural art pass; verify reflections, contrast and readability on the target Android device.


### Imported character and vehicle asset foundation

The current player car, traffic cars and police car now prefer imported, animated GLB assets loaded by the cached `VehicleAssets` manager. Brad can use a rigged 74-joint character with idle, walk, run and grasp clips through `CharacterAssets`. Asset sources, CC0 licensing, file sizes, animation clips, cache behaviour and the remaining human-quality limitations are recorded in [3D_ASSET_PIPELINE.md](3D_ASSET_PIPELINE.md). The procedural vehicle geometry remains only as an offline/download-failure fallback. Android profiling is still required before increasing the number of visible vehicles or NPCs.

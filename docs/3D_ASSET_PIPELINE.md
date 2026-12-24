# Runtime 3D Asset Integration

This pass replaces the main player car, traffic cars and police car visuals with imported GLB scenes. It also adds a rigged protagonist model for Brad.

## Character

- Asset: [Gorgehold Scout](https://3dassets.dev/assets/gorgehold-survivor-gallery-and-operations-gorgehold-sc-5418288a)
- Cached file URL: https://cdn.3dassets.dev/assets/32901/v1/model.glb
- Licence: CC0 1.0 Universal.
- Reported source stats: 98,536 triangles, 74-joint skeleton, 8 materials, 3 textures, 4 clips (idle, walk, run, grasp), approximately 2.2 MB.
- The GLB is downloaded by `CharacterAssets` and cached as `user://characters/brad.glb`. Brad switches to it when available; the existing character asset remains the offline/failure fallback.
- The source describes this as a stylized third-person character, not a final close-up photorealistic human. It is a rigged foundation while a bespoke civilian character set is developed.

## Vehicles

`scripts/vehicle_assets.gd` downloads only the model requested by the scene, imports it with Godot's built-in `GLTFDocument`, and caches it under `user://vehicle_models/`. Subsequent launches use the cached GLB; no plugin or full asset pack download is required.

| Runtime key | Model | CDN file | Approx. file size | Geometry | Animation clips |
|---|---|---|---:|---:|---|
| `city-car` | City car | `assets/32487/v1/model.glb` | 1.02 MB | 31.0k tris | door-open/close, bonnet-open/close, boot-open/close, steer, wheel-roll |
| `saloon` | Four-door saloon | `assets/32490/v1/model.glb` | 0.97 MB | 30.3k tris | door-open/close, bonnet-open/close, boot-open/close, steer, wheel-roll |
| `suv` | Mid-size SUV | `assets/32500/v1/model.glb` | 1.04 MB | 30.6k tris | door-open/close, bonnet-open/close, boot-open/close, steer, wheel-roll |
| `police` | Police patrol car | `assets/32523/v1/model.glb` | 1.00 MB | 31.4k tris | door-open/close, bonnet-open/close, boot-open/close, steer, wheel-roll, beacon-spin |

Source pack: [Car Park and Road Vehicle Fleet](https://3dassets.dev/packs/car-park-and-road-vehicle-fleet), CC0 1.0 Universal. The pack publishes original generic vehicle designs with no real manufacturer branding. Its asset metadata reports the models as AI-generated. Each vehicle is around 1 MB, uses eight or nine materials, and includes separate named wheel/door/bonnet/boot pivots.

## Runtime behaviour

- Owned vehicles select a saloon or SUV model from the vehicle type.
- Traffic instances share the city-car GLB resources and animate wheel rotation from vehicle speed.
- Police use the dedicated patrol car; wheel motion remains active while the roof beacon spins and the existing siren/light logic runs.
- Imported models replace the procedural visual children after the first successful download. Collision shapes and vehicle movement remain owned by the existing gameplay scripts.
- If a download or import fails, the procedural model remains available so the city can still start.
- Vehicle files are cached once per device. The first use requires a network connection and consumes roughly 1 MB per requested model; later launches are offline-capable for models already cached.

## Android budget and remaining work

The vehicle assets are approximately 30–31k triangles each and are shared through duplicated scene instances rather than downloading a new copy per traffic car. Only the models actually used are downloaded. Brad's current rig is about 98.5k triangles; keep it for the player only until on-device profiling confirms the cost. The project remains on GL Compatibility.

This is an imported-asset foundation, not a claim that every NPC is now photorealistic or that Android performance has been measured. The next human pass should supply several civilian body/face/hair/outfit variants on a common rig, with LOD meshes and the complete walk/run/talk/gesture/interaction/death animation set. The current scout is not the final civilian look.


## Existing NPC character asset credit

The eight existing NPC GLBs are still sourced from the Vinish.Dev character library and remain in use for the current NPC roster. The library's character asset page states CC BY 4.0. Preserve its attribution in the game's credits:

> Character models and animation source by vinish.dev — CC BY 4.0 — https://vinish.dev/free-3d-models/

Do not remove embedded copyright metadata from those files. The new Brad scout and the vehicle pack above are CC0 and do not require attribution.

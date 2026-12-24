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

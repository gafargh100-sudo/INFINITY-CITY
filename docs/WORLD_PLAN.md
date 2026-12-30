# World plan (Development 2, section C)

One connected world of about 1.24 km by 1.24 km. `+x` is east, `+z` is south.
`scripts/world_data.gd` is the single source of these positions: the builder,
map, GPS and traffic all read from it.

| Area | Kind | Centre (x, z) | Character |
|------|------|---------------|-----------|
| Infinity City | city | 0, 0 | The original city: missions, prison, services |
| Port Aurora | harbour city | 325, 335 | Pale and teal flat roofs, sea, piers, lighthouse, cranes |
| Highridge | mountain city | -320, -315 | Stone and timber gables, observatory, lodge |
| Maple Heights | suburb | -327, -90 | Pastel family homes, small park |
| Ironside Works | industrial estate | 360, -95 | Warehouses, smoking chimneys, storage tanks |
| Millbrook | river town | 340, -345 | Brick, windmill, bakery |
| Greenfield | farms | -355, 130 | Barns, fields, silos, tractors, dirt lanes |
| Oko Village | village | -210, 370 | Low homes with thatch-coloured roofs, well, market shop |

## Roads
- Highway loop (18 m wide) around everything, with eight numbered exits.
- Ridge tunnel on the northern side; four service areas.
- Sealed roads link the city to the loop, Millbrook, Highridge and Port Aurora.
- Dirt roads serve the farms and Oko.
- The river runs from the northern mountains to the eastern sea, bridged where
  roads cross it.

## Loading
Settlements are drawn when the player is within 420 m. Their residents exist
only within 170 m and are removed beyond 240 m.

## Stage status
Stage 1 (land, roads, settlements, traffic, map and GPS), stage 2 (handling per
car body, speed camera) and stage 3 (suburb, industrial estate, working tractors,
one paid daily job in six places; see `scripts/world_jobs.gd`) are built.

Still to do in section C:
- More activities and events in the two new cities.
- Overpasses and fuller interchanges.
- Handling, braking and camera at speed; heavy-vehicle turning.
- Modernising the original city (item 15).
- Distinct vehicle designs (item 16).

The service-area pumps are scenery until the fuel system (section D).

## Curved map patch (C6)
- Highway winds round the world; country roads and town streets curve (control points in `WorldData.ROADS`, `WorldData.BENDS`).
- Mountains are irregular ridged meshes; woods mix round and pointed trees; the map draws curves and contour hills.
- A car called from the phone arrives within reach, in front of the player when there is room.
- The original city centre keeps its street grid (buildings, missions and traffic are laid out on it).

## No empty corners (C7)
- 16 destinations (`scripts/world_places.gd`), each with a road, people, a paid job and a map mark.
- Riverside paths and Commons Lane close the large gaps; fields, hay, boulders, flowers and denser woods cover the rest.
- Tests: every place is reachable by road with usable work spots; no ground inside the highway is more than 110 m from a road.
- The fishing spots are land activities; swimming and sailing are not built yet.

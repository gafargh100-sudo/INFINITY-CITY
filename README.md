# INFINITY CITY

INFINITY CITY is a 3D life-simulation project built with Godot 4, targeting Android first.

## Implemented gameplay systems

- Third-person movement, touch controls, camera and jump.
- Named city districts, discoverable destinations, map panning/zoom and road-grid GPS guidance, including INFINITY ARMORY and INFINITY MOTORS.
- Physical destination buildings with collision, interior floor space and street-facing door openings.
- Destination interactions:
  - INFINITY ARMORY: a dedicated weapon retailer with display racks and a 10-item catalogue spanning standard to premium equipment; purchases are saved to the player inventory.
  - INFINITY MOTORS: a glass-front showroom with a display car and 20 vehicles ranging from affordable starter cars to ultra-luxury models; owned vehicles are saved to the player collection. A parked-car security state supports locking and unlocking; full player driving and vehicle spawning remain future work.
  - Bank: deposit and withdraw cash in $50 transactions.
  - Careers office: apply for work, start a shift, complete a timed delivery objective and return for salary.
  - University: pay tuition, enroll and earn course credits through repeat classes/exams.
  - Market: purchase meals and maintain an inventory.
  - Hospital: pay for treatment and restore health.
  - Café: purchase coffee.
- Phone career applications for Metro Logistics, City Bank, Riverside Market and City Hospital.
- Social progression: acquaintance to friend, optional dating, and a basic partner/household milestone.
- Two stranger-help missions: Maya's missing parcel and Daniel's lost phone, each with GPS objectives, deadlines, rewards and reduced rewards after failure.
- Personal home in the Residential District with a bedroom, kitchen and living room; sleep restores energy and health, cooking costs groceries and adds a meal, and relaxing improves mood.
- Parked-car lock state and theft timer: a locked parked car is protected; an unlocked parked car can be stolen after being left unattended.
- Persistent save data for money, bank balance, health, energy, mood, career, education, inventory, relationships, vehicle ownership/security and mission progress.
- Pedestrian CharacterBody movement with collision and automatic Idle/Walk animation selection when the imported model contains those clips.
- Scheduled civilian commuter traffic with named drivers, work destinations and homebound evening journeys; sidewalks, pedestrian crossings, streetlights, trees and facade detailing.

## Rigged human characters (Android-friendly setup)

The project now has a first-launch character installer. When the device is online, Godot downloads the eight licensed GLB models directly into its writable `user://characters/` cache, then loads them for the player and pedestrians. You do not need to download, extract or copy the models manually. The download is sequential and only missing files are requested; if a download fails, the game keeps running and retries on a later launch. Allow the first launch time and an internet connection for the models to arrive. The preferred character roles are:
- `casual-man.glb`
- `casual-woman.glb`
- `business-man.glb`
- `business-woman.glb`
- `doctor.glb`
- `construction-worker.glb`
- `runner-woman.glb`

The installer retrieves individual GLB files from the model author’s official file host. A local copy placed in `assets/characters/` can still be used as an offline override.

These models have textured clothing and faces, 17-bone humanoid rigs, and Idle/Walk/Run clips. They are game-ready stylized characters, not photorealistic scans. Credit required under CC BY 4.0:
"Casual Man" (and other used character names) by vinish.dev, https://vinish.dev/free-3d-models/people/, CC BY 4.0.

## Civilian population and shared humanoid animation

- The central city population now includes 12 additional named residents, bringing the authored starting population to 21 named characters including Maya, Daniel, Amina, David, Sarah, Ibrahim, Grace, Leo and Brad.
- Residents select from the eight licensed, downloadable character assets already supported by the first-launch installer. The additional population reuses those distinct character/outfit models; it does not claim 21 unique meshes.
- Player and pedestrian locomotion now use one shared animation mapper. It discovers each model's embedded Idle/Stand, Walk, and Run/Jog/Sprint clips and maps them to a common playback interface. NPCs can select run clips when moving quickly, such as when meeting or following the player.
- The model collection currently consists of stylized textured characters, not photorealistic scans. Per-character facial customization, additional hairstyle variants, a larger unique civilian asset library, and a verified common skeleton/retargeting pipeline remain future art and animation work. The current shared mapper standardizes clip selection/playback; it does not itself retarget incompatible skeletons.
- The expanded population and animation changes are on the feature branch and require Godot validation plus an Android playtest before they should be treated as verified in-game.

## Interactive conversations — first implementation

- Talking to a person opens a dialogue panel with the NPC's words and up to three selectable player responses.
- The selected player line is shown on screen before the NPC's reply, so the player can see both sides of the exchange.
- Residents, service attendants and inmates have different response topics; ordinary residents can be asked about their day, work or offered help.
- Maya's parcel mission and Daniel's lost-phone mission now require the player to explicitly accept the request. Declining or asking for more details does not silently start the mission timer.
- Helpful responses can increase relationship trust and contribute to friendship progression.
- This is the first dialogue layer. Persistent conversation memory, branching dialogue trees, voice acting, lip-sync, contextual facial expressions and fully authored individual storylines remain future work.

## Next gameplay and visual development priorities

- Expand the conversation system into branching, remembered relationships: NPCs should recognize prior help, missed promises, jobs, gifts and important player choices.
- Build missions around meeting strangers, helping residents, discovering opportunities and consequences that affect reputation, income and relationships.
- Improve visual fidelity through higher-quality unique character assets, facial and hair variation, consistent rigs, better vehicle models/interiors, richer building interiors, and carefully tuned lighting/materials.
- Profile Android frame time, memory use and asset loading after each visual upgrade. Do not trade stable mobile performance for unmeasured visual effects.

## Mobile usability, audio and vehicle presentation update

- Removed player and civilian footstep sound generation and playback. City ambience, voices, interaction cues, doors, engines, horns and police sirens remain.
- The phone home screen now presents its main features as a single vertical, full-width app list. Scroll through the list and tap a clearly labelled feature to open it; the existing bottom shortcuts remain available for frequent destinations.
- Procedural fallback vehicles now use multi-spoke alloy wheel faces, brake discs, hub caps and visible lug details. The project continues to prefer its imported detailed GLB vehicle assets when they are available, while retaining the procedural models as offline/failure fallbacks.
- The phone and vehicle presentation changes still require Godot import/runtime checks and an Android touchscreen playtest. Vehicle realism must be judged in-game, not from code changes alone.

## Free destination GPS navigation

- The full city map accepts a tap anywhere inside the playable map area and converts that screen position into a world-space destination pin. Tapping an existing landmark selects its named destination; tapping elsewhere creates a custom dropped pin.
- The player can still choose a named destination from the scrollable place list. A clear-route control removes the selected destination.
- The selected route is shown on both the full map and the always-visible minimap. Player-selected destinations take priority over automatic mission GPS until the player clears the route.
- On-screen GPS guidance reports the destination, remaining route distance and a relative next direction. The road route follows the connected city street grid and finishes at the exact selected coordinate.
- This is an in-city navigation system for the current playable map, not an internet map service. Route guidance, touch accuracy, road access and driving behaviour must be validated in Godot and on a Samsung device.

## Resident daily life, commuter vehicles and taxi service

- Eighteen named everyday residents have assigned homes in six visible residential buildings, occupations, shift routines, family/relationship context, personal goals and evening leisure activities.
- Residents follow an in-game routine: home overnight, morning errands, work during the day, leisure after work, then return home. They use the pedestrian navigation mesh to travel between destinations and stop when they arrive instead of endlessly wandering.
- Resident conversations can reveal their occupation, named home, family situation, personal goal, transport choice and current activity.
- Four named commuter cars are linked to Yusuf, Zara, Tunde and Kunle. Their driver characters are seated in their vehicles; cars leave home for work, travel to an evening leisure stop, then return home. The matching pedestrian NPC is hidden while their car is carrying them.
- Three yellow taxis with roof signs and visible drivers are stationed at Central, West Market and Financial Quarter taxi ranks. The ranks are marked on the city map.
- Walk close to a taxi and use the interaction control to board. The city map opens; choose a named destination or drop a custom GPS pin. A distance-based fare is quoted first, and the player must confirm payment from cash before the taxi departs.
- Taxis follow the city's road route to the marked entrance for named destinations. Custom pins that may be inside buildings use the nearest road junction as the drop-off. The passenger can exit after arrival.
- This is the first daily-life and taxi simulation pass. Private home interiors, deeper family/needs simulation, more individual resident schedules, additional resident-owned vehicle models, traffic signals, congestion-aware routing and taxi dispatch remain future improvements.

## Deeper city-life systems

- Residents display job-specific work tasks while on shift, including customer service, patient care, parcel handling, security checks and shop/café work. Their home, work and leisure schedules remain tied to the in-game clock.
- Home and resident-home destinations now open a separate furnished interior space with a living area, bedroom, kitchen counter and dining table. Interiors are kept outside the main navigation area so they do not interfere with the street navigation bake.
- A Riverside Park community gathering is announced each evening. Visiting the event improves the protagonist's mood and builds trust with a nearby resident; social memories are saved and shown in the phone contacts app.
- Four timed traffic signals are placed at major intersections. Commuter vehicles and taxis pause for red phases and proceed on green phases.
- The phone includes a City Taxi app. Request the nearest available taxi to your current position; it drives to a road-side pickup point, then you can board and choose a destination as before.
- These are foundational simulation systems, not a finished traffic AI or full household simulation. Lane-changing, congestion-aware route planning, indoor NPC family schedules, detailed workplace interactions and richer event activities still need further iteration and device testing.

## Run in Godot 4

1. Download or update the repository ZIP from GitHub.
2. Extract it on the Android device.
3. Open the project folder in Godot 4 and allow asset imports to finish.
4. Press Play.
5. Walk to a marked destination and press TALK to use it. Open MAP to set a destination; open PHONE for job applications and social actions.

## Controls

- On-screen analog joystick: push slightly to walk, push farther to move faster, and push fully to run. Direction and speed respond continuously to the stick.
- Drag the right side of the screen: rotate camera.
- JUMP: jump.
- TALK: speak to a nearby pedestrian or use a nearby destination.
- PHONE: open the phone.
- MAP: open city navigation.
- Keyboard: WASD / arrows, Space, E, Tab.

## Current limitations — not a release build yet

- The armory currently records purchased equipment in the inventory; weapon equipping, combat and weapon-use mechanics are not implemented. The dealership records owned vehicles and spawns the active owned car in the city. Walk up to it, unlock it on the phone, and tap DRIVE CAR. The analog joystick accelerates and steers; tap EXIT CAR to park and leave. The parked-car lock and theft timer are connected to the physical owned vehicle.

- The city architecture and vehicles are still procedural early-stage assets; sidewalks, facades and destination interiors are functional but not yet high-detail production art. The traffic loop is basic and does not yet include traffic lights, lane-changing, collision avoidance or realistic vehicle models.
- Pedestrians wander within local areas; full daily schedules, pathfinding, complex conversation memory and crowd simulation are not yet implemented.
- Rigged character playback is wired to embedded Idle/Walk/Run clips, but the first-launch installer needs an internet connection to populate the local character cache. No binary model files are committed in this repository. The models are stylized and textured, not photorealistic.
- Destination interiors are simple walk-in service spaces; detailed furnishing, door animations and deeper interior layouts remain to be built.
- Job applications, salary shifts, college credits, shopping, health treatment, friendship and dating are early gameplay systems, not a complete life simulator.
- Mission consequences currently cover two timed stranger-help quests, trust loss and reduced retry rewards. A full branching story, mission journal and wider consequence system remain future work.
- Android performance profiling, device compatibility testing, APK/AAB export, signing and release validation have not yet been completed.

Do not treat this repository as a finished or release-tested game until the Android build has been run and verified on the target device.


## Touch combat prototype

- Tap a pedestrian on screen to select and aim at that character.
- Hold the on-screen SHOOT button to fire repeatedly; the current firing interval is 0.22 seconds.
- Pedestrians have 100 health and take 25 damage per hit, so four successful hits defeat a full-health pedestrian.
- The player has 100 health. The player damage handler applies 5 damage per hit, so 20 successful hits deplete full health; defeat returns the player to the city spawn with 35 health.
- Buy weapons at INFINITY ARMORY and equip an owned weapon from the phone. The selected weapon is saved.
- This is an early fictional combat implementation. Enemy retaliation, weapon-specific firing behaviour, reload/ammunition, animation, sound, cover, law enforcement and Android device validation remain outstanding.


## Justice and prison — first implementation

- The map includes City Correctional Facility in the Civic District, with a basic secured interior and cell bunks.
- Defeating a pedestrian during combat reports a serious assault and starts a wanted response timer. When the police response timer expires, the current first-pass justice system apprehends the player automatically. There is not yet a physical pursuit or evasion mechanic.
- Arrest begins a seven in-game-day sentence. The player is moved into the prison, movement is locked while incarcerated, and the sentence/status are saved.
- Use PHONE → PRISON — COMPLETE ONE INMATE DAY to complete the inmate routine (meals, yard time and lock-up). Each completed routine advances one in-game day. After day seven the player is released outside the facility.
- This is an early system: visible police patrols, pursuit AI, court hearings, bail, prison staff/inmate social AI, detailed prison schedules and job/relationship consequences still need development. The current arrest timer represents police apprehension; it is not yet a physical police chase.


## Police pursuit and BUSTED / WASTED

- Two physical patrol vehicles circulate the Central District, display alternating red/blue emergency lights and pursue the player after the police response delay.
- Patrol vehicles also respond to wanted pedestrians. Pedestrians can occasionally commit a minor offence, become wanted and be arrested by a passing patrol.
- Arrested named pedestrians are saved in a prison roster for seven in-game days. When their sentence ends, they return to the city at their recorded location and can be encountered again.
- Police apprehension sends the player directly to the existing seven-day prison sentence.
- If player health reaches zero, the player is moved to Old Town Hospital for an eight-second recovery. If wanted status was active at the time of defeat, recovery is followed by arrest and prison; otherwise the player recovers and returns to city life.
- Hospital recovery, pending custody, and pedestrian prison records are saved.
- This is an early AI implementation: road-aware navigation, officer characters, full witness evidence, court/bail, and detailed prison social routines remain future work.


## Property ownership, premium work and companion

- The phone includes a property market with five purchasable assets. Purchases can use wallet cash and bank savings together and are saved to the player profile.
- The Riverside Duplex and High Street Retail Unit generate recurring in-game rental/business income when the player advances a world day.
- The phone offers three optional high-value contracts paying $1,800, $3,200 and $4,800. Each has a timed GPS objective; complete it and collect payment through the phone. Contract progress is saved.
- Franklin's best friend Brad is a named pedestrian who can be called from the phone. He follows Franklin as a companion after the call. Franklin has 100 health and takes 5 damage per hit; Brad has 100 health and takes 5 damage per hit, so each can withstand 20 hits at full health. Other pedestrians retain their separate combat balance.
- Wanted escape is designed around evasion: at one to three stars, reach the safehouse or keep driving/running quickly while police are no longer close. After maintaining the escape for a period, stars decay one at a time. Four- and five-star wanted levels are intentionally much harder and do not use the easy escape decay.
- Franklin and Brad are original character names in this project; this is not an adaptation or use of characters from an existing commercial game.


### Latest gameplay additions
- Franklin's phone now exposes the property market, optional high-value contracts, contract payment collection and a call-for-backup action for Brad.
- Contract destinations are connected to the GPS and world objective marker.
- Property income is deposited into the bank when an in-game day advances.
- Wanted escape is available at up to three stars through safehouse shelter or sustained fast travel while police are no longer close. Higher wanted levels increase police pursuit speed and do not receive the easy escape decay.
- Franklin and Brad are both designed with 100 health and 5 damage received per hit (20 hits to deplete full health). Brad follows Franklin after the player requests backup.
- These additions are committed but have not yet received a new GitHub Actions validation run or Android playtest.

## Vehicle visual pipeline

Player-owned vehicle classes now map to matching detailed CC BY 4.0 GLB models (with the delivery van using its low-poly van asset) with full cabins, dashboards, seats, glass and named wheel nodes. Traffic and police use separate low-poly GLB models (roughly 2,500–3,100 triangles each) so the city can show varied vehicles without rendering hero-car geometry on every distant vehicle. Models are fetched on demand, cached locally, and reused; the procedural car remains a fallback if a download is unavailable. The player camera moves to a driver eye point behind the dashboard and looks through the windscreen. Vehicle wheels rotate from actual travel distance.

## Phone controls and world time

The navigation display now includes a fixed minimap frame that cannot be dragged away, plus a larger map with a scrollable destination list. Phone and map lists support touch-drag scrolling, and the movement joystick/buttons have larger touch targets. The game clock advances at one real minute per in-game hour, so a full in-game day takes 24 real minutes. Prison sentence days now advance with the game clock rather than a tap-to-skip action. Sitting, sleeping and relaxing activities are available; dedicated animation clips are used when the loaded character rig provides them, with a temporary fallback pose otherwise.

## Correctional campus

The prison destination has been moved into an expanded correctional district with a secured perimeter, entrance gate, guard towers, separate accommodation blocks, administration/mess buildings and an exercise yard. This is an initial campus blockout; detailed prison interiors, staff/inmate routines, security systems and more character-specific prison activities remain in development.

## Android performance policy

High-detail vehicles are used only for the player-owned close-up car. Low-poly traffic and police assets are used for the surrounding simulation. Vehicle GLBs are downloaded only when required and cached in `user://vehicles/`; a download failure leaves a working fallback model. Actual device profiling and visual validation on the target Samsung phone are still required.


## Expanded civilian asset collection

The original eight rigged character assets are now supplemented by twelve everyday civilian models with different faces, hairstyles, clothing and body proportions. The added models range from about 13,900 to 18,100 triangles, carry textured clothing, and share the same 17-bone humanoid skeleton with Idle, Walk and Run clips. This gives the city a broader set of actual character meshes rather than just additional names assigned to repeated models. NPC visibility and simulation are distance-culled to help Android performance. These are detailed game-ready stylized-realistic assets, not photogrammetry scans or a claim of photorealism.


## Android asset streaming and regression tests

Civilian GLB models are requested on demand: the player loads the active protagonist model, while distant NPCs defer their character model until they enter the visibility radius. Downloads are serialized, cached locally, and retain the local fallback model if a request fails. This avoids downloading the entire character library at game startup. The Godot Validation workflow now imports project resources, launches the main scene, runs a core gameplay regression scene (clock rate, prison sentence day boundary, and Franklin/Brad switching), and uploads diagnostic logs when a runner is available.


## Curated Vinish.dev city asset pack

The game-zone asset installer supplies six detailed taxi models, six taxi-rank accessories, twelve lightweight traffic vehicles, ten city-kit models, twenty street props, five UI icons, exhaust VFX and eight vehicle/city OGG sounds. Models are downloaded sequentially and cached under `user://game_zone/`; procedural vehicle and environment objects remain as fallbacks. Detailed models are used by the boardable taxi fleet and traffic, while selected street and taxi-rank props are placed around the city. CC BY 4.0 attribution is in `assets/CREDITS_VINISH_DEV.md`. Footstep sounds remain excluded.

The GitHub validation workflow downloads the curated assets, checks GLB structure, animation clips, wheel nodes, audio and mobile asset budgets, imports the project in Godot 4.8, runs the core gameplay regression scene, smoke-tests the main scene, and packages an offline project ZIP only after successful checks. A green CI run and physical Samsung performance test are still required before calling this a verified release build.

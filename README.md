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
- Basic looping road traffic, sidewalks, pedestrian crossings, streetlights, trees and facade detailing.
- Lightweight procedural exhaust-puff particles on traffic vehicles; no footstep sounds have been reintroduced.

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

## Vinish.dev Game Zone asset integration

- The existing character installer downloads eight selected rigged character GLBs into the Android-writable `user://characters/` cache.
- The first-launch installer downloads six taxi GLBs, the complete taxi-rank scene, twelve lightweight traffic vehicles, five city-kit models and twenty street props into the Android-writable `user://game_zone/` cache. Two traffic actors use detailed taxi models; other traffic uses low-poly vehicles to protect mobile performance.
- Models are loaded from cache at runtime and are not committed as large binary files. An internet connection is needed for the first download; failed downloads are skipped and missing assets can be retried on a later launch.
- The existing eight rigged people models remain integrated with their Idle, Walk and Run animation clips. Selected city-kit apartment blocks replace two generic buildings; street lights, a traffic signal, hydrants, bus stop, signs, bins, vending machine, food cart, bicycle, scooter, utility pole, billboard and other street details are instantiated from cached GLBs.
- The main HUD, map, smartphone and mobile touch buttons share a native Godot Theme and StyleBoxFlat visual system: dark glass panels, teal focus states, warm-gold highlights, active navigation states and responsive screen placement. No web UI is embedded.
- The map now includes Central Taxi Rank. Vinish.dev attribution is recorded in `assets/CREDITS_VINISH_DEV.md`.

**Still outstanding:** integrating selected city ambience/vehicle audio, imported sprite-sheet VFX and icon packs; full boardable taxi calling with destination selection and fares; and Godot parser/runtime plus Android performance testing. This is a first integration milestone, not a claim that the entire Vinish.dev library has been imported or the game is release-ready.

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

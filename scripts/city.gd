extends Node3D

const INTERACTION_MENU = preload("res://scripts/interaction_menu.gd")
const VISUAL_STYLE = preload("res://scripts/visual_style.gd")
const SURFACES = preload("res://scripts/material_library.gd")
const INTERIOR_PROPS := preload("res://scripts/interior_props.gd")
const CONTROLS_HELP := preload("res://scripts/controls_help.gd")
const TOUCH := preload("res://scripts/touch_scroll.gd")
const STORY_MOVIE := preload("res://scripts/story_movie.gd")
const DAY_NIGHT := preload("res://scripts/day_night.gd")
var lit_window_glass: StandardMaterial3D
var sun_light: DirectionalLight3D
var world_environment: Environment
var _smooth_graphics := false
var controls_help: CanvasLayer
var hud_layer: CanvasLayer
var story_movie: CanvasLayer
const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const MOBILE_CONTROLS_SCENE: PackedScene = preload("res://scenes/mobile_controls.tscn")
const NPC_SCRIPT = preload("res://scripts/npc.gd")
const MAP_SCRIPT = preload("res://scripts/map_view.gd")
const STORY = preload("res://scripts/story_mode.gd")
const OBJECTIVES = preload("res://scripts/objective_guide.gd")
const ROUTE_GUIDE_SCRIPT = preload("res://scripts/route_guide.gd")
const COMPASS_SCRIPT = preload("res://scripts/compass_arrow.gd")
const ROUTER = preload("res://scripts/road_router.gd")
const TRAFFIC_SCRIPT = preload("res://scripts/traffic_vehicle.gd")
const TAXI_SCRIPT = preload("res://scripts/taxi_vehicle.gd")
const ROAD_FLOW_SCRIPT = preload("res://scripts/road_flow.gd")
const POLICE_SCRIPT = preload("res://scripts/police_vehicle.gd")
const OWNED_VEHICLE_SCRIPT = preload("res://scripts/owned_vehicle.gd")
const TRAFFIC_SIGNAL_SCRIPT = preload("res://scripts/traffic_signal.gd")
const DISTRICT_SCRIPT = preload("res://scripts/district_expansion.gd")
const CITIZEN_SCRIPT = preload("res://scripts/citizen_director.gd")
const COMBAT_SCRIPT = preload("res://scripts/combat.gd")
const WORLD_SCRIPT = preload("res://scripts/world_builder.gd")
const HIGHWAY_SCRIPT = preload("res://scripts/highway_traffic.gd")
const JOBS_SCRIPT = preload("res://scripts/world_jobs.gd")
const TOKEN_SCRIPT = preload("res://scripts/token_hunt.gd")
const DECOR = preload("res://scripts/interior_decor.gd")
const CITY_LIFE_DIRECTOR_SCRIPT = preload("res://scripts/city_life_director.gd")

var building_materials: Array[StandardMaterial3D] = []
var road_surface_material: StandardMaterial3D
var ground_surface_material: StandardMaterial3D
var facade_noise_texture: NoiseTexture2D
var mission_label: Label
var notice_label: Label
var dialogue_panel: PanelContainer
var dialogue_speaker_label: Label
var dialogue_text_label: Label
var dialogue_player_label: Label
var dialogue_choice_buttons: Array[Button] = []
var dialogue_close_button: Button
var _dialogue_scroll: ScrollContainer
var _dialogue_grid: GridContainer
var _hud_top: PanelContainer
var phone_panel: PanelContainer
var phone_details: Label
var objective_marker: Node3D
var map_panel: PanelContainer
var map_view: Control
var mini_map_view: Control
var tracked_objective_id := ""
var tracked_objective: Dictionary = {}
var route_guide: Node3D
var compass_arrow: Control
var next_objective_button: Button
var sit_button: Button
var lie_button: Button
var sleep_button: Button
var _night_fade: ColorRect
var leave_button: Button
var taxi_card: PanelContainer
var taxi_card_label: Label
var taxi_pay_button: Button
var taxi_skip_button: Button
var taxi_pick_button: Button
var taxi_pending: Dictionary = {}
var places_column: VBoxContainer
var places_filter := "all"
var _dialogue_end_timer := 0.0
var current_building_id: String = ""
var current_building_exit: Vector3 = Vector3.ZERO
var navigation_label: Label
var navigation_destination: Dictionary = {}
var navigation_user_selected: bool = false
var performance_label: Label
var performance_refresh_timer: float = 0.0
var owned_vehicle: CharacterBody3D
var boarded_taxi: CharacterBody3D
var current_home_interior: Node3D
var home_interior_counter: int = 0
var city_life_director: Node
var spawned_vehicle_id: String = ""
var drive_button: Button
var exit_vehicle_button: Button
var vehicle_speed_label: Label
var aimed_target: Node3D
var targeting: Node
var combat: Node
var world_jobs: Node3D
var combat_status_label: Label
var interaction_button: Button
var interaction_menu: PanelContainer
var mobile_controls: CanvasLayer
var _mirrored := false
var _menu_opened_at := Vector3.ZERO
var navigation_region: NavigationRegion3D
var navigation_ready: bool = false
var brad_building_visit_timer: float = 65.0
var brad_building_visit_index: int = 0
var prison_complex: PrisonComplex
const PRISON_DIRECTOR = preload("res://scripts/prison_director.gd")
const TARGETING = preload("res://scripts/targeting.gd")
var prison_director: Node3D
var prison_outside_time: float = 0.0
var prisoner_confined: bool = false
var district_expansion: Node3D
var _game_zone_asset_ids_added: Dictionary = {}
var _npcs_created: bool = false
var _last_cinematic_story_stage: int = -1
var _last_cinematic_friend_stage: int = -1
var _last_cinematic_patient_stage: int = -1
var _last_cinematic_brad_job_stage: int = -1
var _last_dialogue_camera_signature: String = ""

signal ready_to_play

var _building := false


func _ready() -> void:
	get_tree().quit_on_go_back = false
	# Behind the start screen the city is built a little at a time, and nothing
	# in it runs until it is whole.
	_building = Breather.staged
	if _building:
		process_mode = Node.PROCESS_MODE_DISABLED
		StoryCinematicDirector.set_process(false)
	BuildingBlocks.rects.clear()
	_setup_input_actions()
	GameState.saving.connect(_note_car_spot)
	_create_lighting()
	await Breather.rest(self)
	_create_materials()
	await Breather.rest(self)
	_create_ground()
	await Breather.rest(self)
	_create_roads()
	await Breather.rest(self)
	BootLog.mark("roads")
	_create_city_furniture()
	await Breather.rest(self)
	_setup_game_zone_assets()
	_create_street_objects()
	await Breather.rest(self)
	_create_environment_detail_pass()
	await Breather.rest(self)
	_create_traffic()
	_create_gas_stations()
	await Breather.rest(self)
	_create_traffic_signals()
	await Breather.rest(self)
	_create_taxis()
	await Breather.rest(self)
	BootLog.mark("vehicles")
	city_life_director = CITY_LIFE_DIRECTOR_SCRIPT.new()
	city_life_director.name = "CityLifeDirector"
	add_child(city_life_director)
	await Breather.rest(self)
	_create_police_patrols()
	await Breather.rest(self)
	await _create_buildings()
	BootLog.mark("buildings")
	await _create_residential_homes()
	BootLog.mark("residential homes")
	await _create_destination_buildings()
	BootLog.mark("destination buildings")
	district_expansion = DISTRICT_SCRIPT.new()
	district_expansion.window_glass = lit_window_glass
	add_child(district_expansion)
	if not district_expansion.is_built:
		await district_expansion.built
	BootLog.mark("districts")
	add_child(PrisonComplex.build_gatehouse())
	BootLog.mark("buildings")
	_setup_navigation_world()
	BuildingBlocks.add(self, PrisonComplex.GATEHOUSE_RECT.get_center(), PrisonComplex.GATEHOUSE_RECT.size)
	prison_complex = PrisonComplex.new()
	add_child(prison_complex)
	await Breather.rest(self)
	var gates := Node3D.new()
	gates.name = "PrisonGates"
	add_child(gates)
	prison_complex.build_gates(gates)
	prison_director = PRISON_DIRECTOR.new()
	prison_director.city = self
	prison_director.complex = prison_complex
	add_child(prison_director)
	targeting = TARGETING.new()
	targeting.city = self
	add_child(targeting)
	await Breather.rest(self)
	add_child(TOKEN_SCRIPT.new())
	var citizens := CITIZEN_SCRIPT.new()
	citizens.name = "CitizenDirector"
	citizens.city = self
	add_child(citizens)
	await Breather.rest(self)
	BootLog.mark("prison and residents")
	_create_player()
	await Breather.rest(self)
	_last_cinematic_story_stage = GameState.story_stage
	_last_cinematic_friend_stage = GameState.friend_mission_stage
	_last_cinematic_patient_stage = GameState.patient_transport_stage
	_last_cinematic_brad_job_stage = GameState.brad_network_job_stage
	_create_objective_marker()
	_create_mobile_controls()
	await Breather.rest(self)
	var world := WORLD_SCRIPT.new()
	world.name = "World"
	add_child(world)
	if not world.is_built:
		await world.built
	BootLog.mark("countryside")
	var highway := HIGHWAY_SCRIPT.new()
	highway.name = "HighwayTraffic"
	add_child(highway)
	await Breather.rest(self)
	world_jobs = JOBS_SCRIPT.new()
	world_jobs.name = "WorldJobs"
	world_jobs.set("city", self)
	add_child(world_jobs)
	await Breather.rest(self)
	combat = COMBAT_SCRIPT.new()
	combat.name = "Combat"
	combat.city = self
	add_child(combat)
	await Breather.rest(self)
	controls_help = CONTROLS_HELP.new()
	add_child(controls_help)
	story_movie = STORY_MOVIE.new()
	add_child(story_movie)
	_create_title_marker()
	_create_hud()
	await Breather.rest(self)
	GameState.hud_updated.connect(_refresh_hud)
	VISUAL_STYLE.cull_small_details(self)
	GameState.hud_updated.connect(_apply_graphics_quality)
	_apply_graphics_quality()
	CharacterAssets.download_status_changed.connect(_on_character_download_status)
	_refresh_hud()
	GameState.set_notice("Light start: plain people, nothing downloaded." if GameState.light_mode else CharacterAssets.get_status())
	BootLog.mark("people and screens")
	if _building:
		_building = false
		process_mode = Node.PROCESS_MODE_INHERIT
		StoryCinematicDirector.set_process(true)
	_bake_scenery.call_deferred()


func _process(delta: float) -> void:
	_keep_panel_current(delta)
	_update_eating(delta)
	_update_cooking(delta)
	if not StoryCinematicDirector.is_playing():
		if Input.is_action_just_pressed("interact"):
			_on_interaction_pressed()
		if Input.is_action_just_pressed("phone"):
			_toggle_phone()
		if Input.is_action_just_pressed("sit") and sit_button.visible:
			_toggle_sit()
		if Input.is_action_just_pressed("lie") and lie_button.visible:
			_toggle_lie()
		if Input.is_action_just_pressed("map"):
			_toggle_map()
		if Input.is_action_just_pressed("horn") and is_instance_valid(owned_vehicle):
			AudioManager.play_horn_at(owned_vehicle)
	_sync_owned_vehicle()
	_update_mission_cinematic_triggers()
	_update_dialogue_cinematic()
	_spawn_released_npcs()
	_update_brad_building_routine(delta)
	_update_prison_schedule(delta)
	if is_instance_valid(GameState.player) and is_instance_valid(aimed_target) and _has_equipped_weapon() and Arsenal.is_gun(combat.weapon()):
		GameState.player.call("set_combat_stance", "shoot", aimed_target)
	if Input.is_action_pressed("shoot"):
		_fire_at_aimed_target()
	_sync_objective_navigation()
	_update_navigation_guidance(delta)
	_update_interaction_prompt()
	_update_context_buttons()
	_update_touch_controls()
	_watch_dialogue(delta)
	if is_instance_valid(mini_map_view):
		mini_map_view.queue_redraw()
	# Keep the full-screen map's live player marker and facing arrow current
	# whenever the map is open, not only on the minimap.
	if is_instance_valid(map_panel) and map_panel.visible and is_instance_valid(map_view):
		map_view.queue_redraw()
	if is_instance_valid(performance_label):
		performance_label.visible = bool(GameState.settings.show_fps)
	performance_refresh_timer -= delta
	if performance_refresh_timer <= 0.0 and is_instance_valid(performance_label):
		performance_label.text = "FPS %d  •  NODES %d" % [Engine.get_frames_per_second(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]
		performance_refresh_timer = 1.0

func _setup_input_actions() -> void:
	_add_key_action("interact", KEY_E)
	_add_key_action("phone", KEY_TAB)
	_add_key_action("horn", KEY_H)
	_add_key_action("map", KEY_M)
	_add_key_action("sit", KEY_C)
	_add_key_action("lie", KEY_Z)
	_add_key_action("shoot", KEY_F)

func _add_key_action(action_name: String, key: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = key
	if not InputMap.action_has_event(action_name, event):
		InputMap.action_add_event(action_name, event)

## HIGH keeps shadows, bloom and smooth edges; SMOOTH trades them for frame rate.
func _apply_graphics_quality() -> void:
	var smooth := GameState.light_mode or str(GameState.settings.get("graphics", "high")) == "smooth"
	if smooth == _smooth_graphics:
		return
	_smooth_graphics = smooth
	sun_light.shadow_enabled = not smooth
	world_environment.glow_enabled = not smooth
	get_viewport().scaling_3d_scale = 0.75 if smooth else 1.0
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if smooth else Viewport.MSAA_2X

func _create_lighting() -> void:
	# A warmer, more natural daylight rig with softer shadows and a controlled distance haze.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.28
	sun.shadow_enabled = true
	# Two cascades keep nearby shadows sharp at a phone-friendly cost.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 70.0
	# On a phone every extra cascade draws the street again, so one shorter one.
	if OS.has_feature("mobile"):
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 40.0
	sun.directional_shadow_blend_splits = false
	sun.shadow_bias = 0.045
	sun.shadow_blur = 1.25
	sun.light_angular_distance = 0.38
	add_child(sun)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_material := VISUAL_STYLE.sky_material()
	env.sky = Sky.new()
	env.sky.sky_material = sky_material
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.72, 0.78, 0.86)
	env.ambient_light_energy = 0.55
	env.ambient_light_sky_contribution = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.tonemap_white = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.70, 0.76)
	env.fog_density = 0.0008
	env.fog_sun_scatter = 0.10
	env.fog_aerial_perspective = 0.25
	env.fog_sky_affect = 0.18
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.025
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.14
	environment.environment = env
	add_child(environment)
	lit_window_glass = StandardMaterial3D.new()
	lit_window_glass.albedo_color = Color(0.16, 0.28, 0.38)
	lit_window_glass.metallic = 0.6
	lit_window_glass.roughness = 0.12
	lit_window_glass.emission_enabled = true
	lit_window_glass.emission = Color(1.0, 0.76, 0.42)
	lit_window_glass.emission_energy_multiplier = 0.0
	var day_night := DAY_NIGHT.new()
	day_night.sun = sun
	day_night.env = env
	day_night.sky = sky_material
	day_night.lit_glass = lit_window_glass
	day_night.skyline_glass = StandardMaterial3D.new()
	VISUAL_STYLE.add_skyline(self, day_night.skyline_glass)
	add_child(day_night)
	sun_light = sun
	world_environment = env

# Noise at full contrast reads as camouflage; keep it as a faint surface grain.
func _soft_grain(darkest: float) -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(darkest, darkest, darkest))
	ramp.set_color(1, Color.WHITE)
	return ramp

func _create_materials() -> void:
	# Shared procedural surface texture adds material variation without large external texture packs.
	var facade_noise := FastNoiseLite.new()
	facade_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	facade_noise.frequency = 0.045
	facade_noise.fractal_octaves = 3
	facade_noise.fractal_gain = 0.48
	facade_noise_texture = NoiseTexture2D.new()
	facade_noise_texture.width = 256
	facade_noise_texture.height = 256
	facade_noise_texture.seamless = true
	facade_noise_texture.noise = facade_noise
	facade_noise_texture.color_ramp = _soft_grain(0.84)
	building_materials.append(SURFACES.concrete(Color(0.24, 0.35, 0.50)))
	building_materials.append(SURFACES.brick(Color(0.60, 0.30, 0.22)))
	building_materials.append(SURFACES.concrete(Color(0.62, 0.62, 0.66)))
	building_materials.append(SURFACES.concrete(Color(0.22, 0.46, 0.50)))
	building_materials.append(SURFACES.brick(Color(0.70, 0.50, 0.32)))
	road_surface_material = VISUAL_STYLE.surface(Color(0.17, 0.175, 0.185), 0.09, 5.0, 0.62, 0.82, 0.55)
	ground_surface_material = VISUAL_STYLE.surface(Color(0.23, 0.34, 0.15), 0.035, 9.0, 0.55, 1.0, 0.7)

func _create_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	add_child(ground)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(364.0, 364.0)
	mesh.mesh = plane
	mesh.material_override = ground_surface_material
	ground.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(364.0, 0.2, 364.0)
	collision.shape = shape
	collision.position.y = -0.1
	ground.add_child(collision)

func _create_roads() -> void:
	for road in MAP_SCRIPT.ROAD_GRID:
		var width := 12.0 if is_zero_approx(road) else 7.0
		var lift := 0.0 if is_zero_approx(road) else 0.008
		_add_road(Vector3(road, 0.024 + lift, 0), Vector3(width, 0.04, 356))
		_add_road(Vector3(0, 0.02 + lift, road), Vector3(356, 0.04, width))
	_add_road_markings()
	_add_sidewalks()

func _add_sidewalks() -> void:
	var concrete := VISUAL_STYLE.paving(Color(0.56, 0.54, 0.51))
	for offset in [-7.8,7.8]:
		for piece in RoadRouter.between_crossings(-178.0, 178.0):
			_add_street_box("Pavement", Vector3(piece[1] - piece[0], 0.06, 2.2), Vector3((piece[0] + piece[1]) * 0.5, 0.04, offset), concrete)
			_add_street_box("Pavement", Vector3(2.2, 0.06, piece[1] - piece[0]), Vector3(offset, 0.04, (piece[0] + piece[1]) * 0.5), concrete)
	var crossing_material := StandardMaterial3D.new()
	crossing_material.albedo_color = Color(0.85,0.86,0.82)
	for i in range(-3,4):
		for crossing in [Vector3(float(i)*1.5,0.07,7.0),Vector3(float(i)*1.5,0.07,-7.0)]:
			var stripe := MeshInstance3D.new()
			var stripe_mesh := Shapes.box(Vector3(0.85,0.04,2.0))
			stripe.mesh = stripe_mesh
			stripe.material_override = crossing_material
			stripe.position = crossing
			add_child(stripe)

func _add_road(position: Vector3, size: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := Shapes.box(size)
	mesh.mesh = box
	mesh.material_override = road_surface_material
	mesh.position = position
	add_child(mesh)

func _add_road_markings() -> void:
	var centre_line := StandardMaterial3D.new()
	centre_line.albedo_color = Color(0.96, 0.78, 0.28)
	centre_line.roughness = 0.72
	var lane_line := StandardMaterial3D.new()
	lane_line.albedo_color = Color(0.78, 0.82, 0.82)
	lane_line.roughness = 0.82
	# Main avenue centre dashes.
	for i in range(-35, 36):
		_add_road_dash(Vector3(float(i) * 5.0, 0.06, 0), Vector3(2.5, 0.035, 0.16), centre_line)
		_add_road_dash(Vector3(0, 0.065, float(i) * 5.0), Vector3(0.16, 0.035, 2.5), centre_line)
	# Secondary streets receive lane separators and proper stop-line cues.
	for road_offset in MAP_SCRIPT.ROAD_GRID:
		if is_zero_approx(road_offset):
			continue
		for dash_index in range(-35, 36, 2):
			_add_road_dash(Vector3(float(dash_index) * 5.0, 0.065, road_offset), Vector3(1.8, 0.035, 0.12), lane_line)
			_add_road_dash(Vector3(road_offset, 0.065, float(dash_index) * 5.0), Vector3(0.12, 0.035, 1.8), lane_line)
	for crossing_index in range(-3, 4):
		_add_road_dash(Vector3(float(crossing_index) * 1.5, 0.075, 6.8), Vector3(0.85, 0.04, 1.6), lane_line)
		_add_road_dash(Vector3(float(crossing_index) * 1.5, 0.075, -6.8), Vector3(0.85, 0.04, 1.6), lane_line)


func _add_road_dash(at: Vector3, dimensions: Vector3, material: Material) -> void:
	var dash := MeshInstance3D.new()
	var mesh := Shapes.box(dimensions)
	dash.mesh = mesh
	dash.material_override = material
	dash.position = at
	add_child(dash)


func _create_city_furniture() -> void:
	var lamp_material := StandardMaterial3D.new()
	lamp_material.albedo_color = Color(0.12, 0.15, 0.18)
	var glow_material := StandardMaterial3D.new()
	glow_material.albedo_color = Color(1.0, 0.82, 0.48)
	glow_material.emission_enabled = true
	glow_material.emission = Color(1.0, 0.55, 0.2)
	for position in [Vector3(-45,0,-8),Vector3(-15,0,-8),Vector3(15,0,-8),Vector3(45,0,-8),Vector3(-45,0,8),Vector3(-15,0,8),Vector3(15,0,8),Vector3(45,0,8),Vector3(-8,0,-45),Vector3(-8,0,-15),Vector3(-8,0,15),Vector3(-8,0,45),Vector3(8,0,-45),Vector3(8,0,-15),Vector3(8,0,15),Vector3(8,0,45)]:
		var lamp := Node3D.new()
		lamp.position = position
		add_child(lamp)
		var pole := MeshInstance3D.new()
		var pole_mesh := CylinderMesh.new()
		pole_mesh.top_radius = 0.09
		pole_mesh.bottom_radius = 0.14
		pole_mesh.height = 5.2
		pole.mesh = pole_mesh
		pole.material_override = lamp_material
		pole.position.y = 2.6
		lamp.add_child(pole)
		var arm := MeshInstance3D.new()
		var arm_mesh := Shapes.box(Vector3(1.0,0.12,0.12))
		arm.mesh = arm_mesh
		arm.material_override = lamp_material
		arm.position = Vector3(0.42,5.0,0)
		lamp.add_child(arm)
		var bulb := MeshInstance3D.new()
		var bulb_mesh := SphereMesh.new()
		bulb_mesh.radius = 0.22
		bulb_mesh.height = 0.44
		bulb.mesh = bulb_mesh
		bulb.material_override = glow_material
		bulb.position = Vector3(0.82,4.95,0)
		lamp.add_child(bulb)
	for position in [Vector3(-35,0,-35),Vector3(35,0,-35),Vector3(-35,0,35),Vector3(35,0,35),Vector3(-75,0,10),Vector3(75,0,10)]:
		var tree := Node3D.new()
		tree.position = position
		add_child(tree)
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.28
		trunk_mesh.bottom_radius = 0.4
		trunk_mesh.height = 3.0
		trunk.mesh = trunk_mesh
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color(0.28,0.17,0.11)
		trunk.material_override = bark
		trunk.position.y = 1.5
		tree.add_child(trunk)
		# Overlapping canopy masses create a fuller, less geometric tropical street tree.
		var foliage_colors := [Color(0.075, 0.24, 0.12), Color(0.11, 0.31, 0.16), Color(0.16, 0.36, 0.18), Color(0.09, 0.27, 0.19)]
		var canopy_offsets := [Vector3(0.0, 4.0, 0.0), Vector3(1.05, 3.75, 0.35), Vector3(-0.95, 3.82, -0.25), Vector3(0.25, 4.45, -0.85), Vector3(-0.25, 3.65, 0.95)]
		for canopy_index in range(canopy_offsets.size()):
			var crown := MeshInstance3D.new()
			crown.name = "CanopyCluster_%02d" % canopy_index
			var crown_mesh := SphereMesh.new()
			crown_mesh.radius = 1.42 if canopy_index == 0 else 1.18
			crown_mesh.height = 2.45 if canopy_index == 0 else 2.05
			crown.mesh = crown_mesh
			var foliage := StandardMaterial3D.new()
			foliage.albedo_color = foliage_colors[canopy_index % foliage_colors.size()]
			foliage.roughness = 0.92
			crown.material_override = foliage
			crown.position = canopy_offsets[canopy_index]
			tree.add_child(crown)


func _create_street_objects() -> void:
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.34, 0.37, 0.38)
	concrete.roughness = 0.92
	var dark_metal := StandardMaterial3D.new()
	dark_metal.albedo_color = Color(0.055, 0.07, 0.08)
	dark_metal.metallic = 0.68
	dark_metal.roughness = 0.48
	var painted_metal := StandardMaterial3D.new()
	painted_metal.albedo_color = Color(0.12, 0.32, 0.36)
	painted_metal.metallic = 0.36
	painted_metal.roughness = 0.58
	var curb := StandardMaterial3D.new()
	curb.albedo_color = Color(0.48, 0.5, 0.49)
	curb.roughness = 0.9
	# Raised kerbs separate the carriageway from the pedestrian pavement.
	for offset in [-6.2, 6.2]:
		for piece in RoadRouter.between_crossings(-90.0, 90.0, 0.3):
			_add_street_box("Kerb_Horizontal", Vector3(piece[1] - piece[0], 0.22, 0.24), Vector3((piece[0] + piece[1]) * 0.5, 0.11, offset), curb)
			_add_street_box("Kerb_Vertical", Vector3(0.24, 0.22, piece[1] - piece[0]), Vector3(offset, 0.11, (piece[0] + piece[1]) * 0.5), curb)
	# Drainage grates and manhole covers add scale and street-level detail.
	for x in [-72.0, -42.0, -12.0, 18.0, 48.0, 78.0]:
		_add_street_box("StormDrain", Vector3(0.85, 0.035, 0.28), Vector3(x, 0.09, 6.45), dark_metal)
		_add_street_box("StormDrain", Vector3(0.85, 0.035, 0.28), Vector3(x, 0.09, -6.45), dark_metal)
	for position in [Vector3(-26,0.09,-5.2), Vector3(26,0.09,5.2), Vector3(-5.2,0.09,26), Vector3(5.2,0.09,-26)]:
		var cover := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.48
		disc.bottom_radius = 0.48
		disc.height = 0.045
		cover.mesh = disc
		cover.material_override = dark_metal
		cover.position = position
		add_child(cover)
	# Public benches: separate seat, back and supports, placed clear of the walk line.
	for position in [Vector3(-36,0,-9.4), Vector3(36,0,9.4), Vector3(-9.4,0,36), Vector3(9.4,0,-36)]:
		var bench := Node3D.new()
		bench.position = position
		add_child(bench)
		Seating.add(bench, Vector3(0, 0.61, 0), Vector3(0, 0, 1), 1.8, 0.52)
		_add_street_box_to(bench, "BenchSeat", Vector3(1.8,0.12,0.52), Vector3(0,0.55,0), concrete)
		_add_street_box_to(bench, "BenchBack", Vector3(1.8,0.62,0.12), Vector3(0,0.9,-0.2), painted_metal)
		for leg_x in [-0.72,0.72]:
			_add_street_box_to(bench, "BenchLeg", Vector3(0.12,0.55,0.12), Vector3(leg_x,0.28,0), dark_metal)
	# Street bins with lids and a visible rim.
	for position in [Vector3(-18,0,-9.3), Vector3(18,0,9.3), Vector3(-9.3,0,18), Vector3(9.3,0,-18), Vector3(-54,0,9.3), Vector3(54,0,-9.3)]:
		var bin := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.28
		cylinder.bottom_radius = 0.24
		cylinder.height = 0.82
		bin.mesh = cylinder
		bin.material_override = painted_metal
		bin.position = position + Vector3(0,0.5,0)
		add_child(bin)
		var lid := MeshInstance3D.new()
		var lid_mesh := CylinderMesh.new()
		lid_mesh.top_radius = 0.3
		lid_mesh.bottom_radius = 0.3
		lid_mesh.height = 0.07
		lid.mesh = lid_mesh
		lid.material_override = dark_metal
		lid.position = position + Vector3(0,0.94,0)
		add_child(lid)
	# Directional street-name signs on four main approaches.
	for position in [Vector3(-8.4,0,-14), Vector3(8.4,0,14), Vector3(-14,0,8.4), Vector3(14,0,-8.4)]:
		var post := Node3D.new()
		post.position = position
		add_child(post)
		var pole := MeshInstance3D.new()
		var pole_mesh := CylinderMesh.new()
		pole_mesh.top_radius = 0.045
		pole_mesh.bottom_radius = 0.07
		pole_mesh.height = 3.1
		pole.mesh = pole_mesh
		pole.material_override = dark_metal
		pole.position.y = 1.55
		post.add_child(pole)
		var sign := MeshInstance3D.new()
		var sign_mesh := Shapes.box(Vector3(1.15,0.42,0.07))
		sign.mesh = sign_mesh
		sign.material_override = painted_metal
		sign.position = Vector3(0,2.72,0)
		post.add_child(sign)
		var lettering := Label3D.new()
		lettering.text = "CENTRAL DISTRICT"
		lettering.font_size = 16
		lettering.position = Vector3(0,2.72,0.05)
		lettering.modulate = Color(0.94,0.95,0.86)
		post.add_child(lettering)


	# Dedicated, marked customer parking bay beside INFINITY MOTORS.
	var parking_paint := StandardMaterial3D.new()
	parking_paint.albedo_color = Color(0.88, 0.84, 0.66)
	parking_paint.roughness = 0.9
	for side_x in [87.0, 90.0]:
		var line := MeshInstance3D.new()
		var line_mesh := Shapes.box(Vector3(0.12, 0.025, 6.0))
		line.mesh = line_mesh
		line.material_override = parking_paint
		line.position = Vector3(side_x, 0.035, -15.0)
		add_child(line)
	var end_line := MeshInstance3D.new()
	var end_mesh := Shapes.box(Vector3(3.0, 0.025, 0.12))
	end_line.mesh = end_mesh
	end_line.material_override = parking_paint
	end_line.position = Vector3(88.5, 0.035, -18.0)
	add_child(end_line)

func _create_environment_detail_pass() -> void:
	# Low-cost sidewalk joints and planted corners add scale at street level.
	var joint_material := StandardMaterial3D.new()
	joint_material.albedo_color = Color(0.27, 0.30, 0.31)
	joint_material.roughness = 0.96
	for side in [-1.0, 1.0]:
		for index in range(1, 18):
			var x := -81.0 + float(index) * 9.0
			_add_street_box("SidewalkExpansionJoint", Vector3(0.035, 0.012, 2.8), Vector3(x, 0.035, side * 8.55), joint_material)
			var z := -81.0 + float(index) * 9.0
			_add_street_box("SidewalkExpansionJoint", Vector3(2.8, 0.012, 0.035), Vector3(side * 8.55, 0.035, z), joint_material)
	var planter_material := StandardMaterial3D.new()
	planter_material.albedo_color = Color(0.30, 0.28, 0.23)
	planter_material.roughness = 0.94
	var leaf_material := StandardMaterial3D.new()
	leaf_material.albedo_color = Color(0.12, 0.31, 0.17)
	leaf_material.roughness = 0.92
	for planter_position in [Vector3(-37.0, 0.0, -9.1), Vector3(37.0, 0.0, 9.1), Vector3(-9.1, 0.0, 37.0), Vector3(9.1, 0.0, -37.0)]:
		var planter := Node3D.new()
		planter.position = planter_position
		add_child(planter)
		_add_street_box_to(planter, "ConcretePlanter", Vector3(2.6, 0.52, 1.05), Vector3.ZERO, planter_material)
		for shrub_index in range(3):
			var shrub := MeshInstance3D.new()
			var shrub_mesh := SphereMesh.new()
			shrub_mesh.radius = 0.43
			shrub_mesh.height = 0.72
			shrub.mesh = shrub_mesh
			shrub.material_override = leaf_material
			shrub.position = Vector3(-0.72 + float(shrub_index) * 0.72, 0.48, 0.0)
			planter.add_child(shrub)
	# Short protective bollards mark the corners without blocking pedestrian paths.
	var bollard_material := StandardMaterial3D.new()
	bollard_material.albedo_color = Color(0.16, 0.19, 0.21)
	bollard_material.metallic = 0.42
	bollard_material.roughness = 0.52
	for corner in [Vector2(-7.5, -7.5), Vector2(7.5, -7.5), Vector2(-7.5, 7.5), Vector2(7.5, 7.5)]:
		for offset in [-0.72, 0.72]:
			var bollard := MeshInstance3D.new()
			var bollard_mesh := CylinderMesh.new()
			bollard_mesh.top_radius = 0.075
			bollard_mesh.bottom_radius = 0.095
			bollard_mesh.height = 0.72
			bollard.mesh = bollard_mesh
			bollard.material_override = bollard_material
			bollard.position = Vector3(corner.x + offset, 0.36, corner.y)
			add_child(bollard)


## Plays the title card for the opening and for each new chapter.
func replay_chapter_movie() -> void:
	if is_instance_valid(phone_panel):
		phone_panel.visible = false
	var chapter := mini(GameState.chapter, STORY.LAST_CHAPTER)
	story_movie.offer(chapter, STORY.chapter_heading(chapter))

func _update_chapter_card() -> bool:
	var player := GameState.player
	if not is_instance_valid(player) or GameState.is_in_prison or GameState.dialogue_active or StoryCinematicDirector.is_playing():
		return false
	if is_instance_valid(controls_help) or (is_instance_valid(phone_panel) and phone_panel.visible) or not current_building_id.is_empty() or player.get_parent() != self:
		return false
	var seen_key := "intro_seen" if GameState.chapter == 1 else "card_%d" % GameState.chapter
	if GameState.story_flags.has(seen_key) or not STORY.active(GameState):
		return false
	GameState.story_flags[seen_key] = true
	GameState.save_game()
	var heading: String = STORY.chapter_heading(GameState.chapter)
	if GameState.chapter <= STORY.LAST_CHAPTER:
		story_movie.offer(GameState.chapter, heading)
	else:
		var card: Dictionary = STORY.CHAPTERS[GameState.chapter]
		StoryCinematicDirector.play_mission_intro(player, null, heading, str(card.lines[0]), card.lines.slice(1))
	return true

func _update_mission_cinematic_triggers() -> void:
	var story_changed := GameState.story_stage != _last_cinematic_story_stage
	var friend_changed := GameState.friend_mission_stage != _last_cinematic_friend_stage
	var patient_changed := GameState.patient_transport_stage != _last_cinematic_patient_stage
	var brad_job_changed := GameState.brad_network_job_stage != _last_cinematic_brad_job_stage
	if _update_chapter_card():
		return
	story_changed = false # Chapter cards announce the story now.
	var changed := (story_changed and GameState.story_stage > 0) or (friend_changed and GameState.friend_mission_stage > 0) or (patient_changed and GameState.patient_transport_stage > 0) or (brad_job_changed and GameState.brad_network_job_stage > 0)
	_last_cinematic_story_stage = GameState.story_stage
	_last_cinematic_friend_stage = GameState.friend_mission_stage
	_last_cinematic_patient_stage = GameState.patient_transport_stage
	_last_cinematic_brad_job_stage = GameState.brad_network_job_stage
	if not changed or not is_instance_valid(GameState.player):
		return
	var focus_npc_id := ""
	var title := "A NEW CHAPTER"
	var subtitle := "The city keeps moving. Your story moves with it."
	if story_changed:
		focus_npc_id = "brad"
		title = "INFINITY CITY"
		subtitle = "A new chapter with Brad."
	elif patient_changed:
		focus_npc_id = "stranger_6"
		title = "A LIFE IN YOUR HANDS"
		subtitle = "Grace is counting on you."
	elif friend_changed:
		focus_npc_id = "stranger_1" if GameState.friend_mission_stage in [1, 3] else "stranger_2"
		title = "PEOPLE REMEMBER"
		subtitle = "A friendship opens another door."
	elif brad_job_changed:
		focus_npc_id = "brad"
		title = "BUSINESS BETWEEN FRIENDS"
		subtitle = "Brad has an opportunity to discuss."
	var mission_character := _find_nearest_talkable_npc(80.0, focus_npc_id) if not focus_npc_id.is_empty() else null
	if StoryCinematicDirector.has_method("play_mission_intro"):
		StoryCinematicDirector.call("play_mission_intro", GameState.player, mission_character, title, subtitle)
	else:
		var focus := mission_character.global_position + Vector3(0.0, 1.1, 0.0) if is_instance_valid(mission_character) else GameState.player.global_position + Vector3(0.0, 1.15, 0.0)
		GameState.player.call("play_mission_cinematic", focus, 3.4, 60.0)

func _update_dialogue_cinematic() -> void:
	if StoryCinematicDirector.is_playing():
		return
	if not GameState.dialogue_active or not is_instance_valid(GameState.player):
		_last_dialogue_camera_signature = ""
		return
	var signature := "%s|%s|%s" % [GameState.dialogue_npc_id, GameState.dialogue_text, GameState.dialogue_player_text]
	if signature == _last_dialogue_camera_signature:
		return
	_last_dialogue_camera_signature = signature
	var speaker := _find_nearest_talkable_npc(24.0, GameState.dialogue_npc_id)
	if not is_instance_valid(speaker):
		GameState.player.call("play_mission_cinematic", GameState.player.global_position + Vector3(0.0, 1.1, 0.0), 2.2, 60.0)
		return
	var player_speaking := not GameState.dialogue_player_text.is_empty()
	var line := GameState.dialogue_player_text if player_speaking else GameState.dialogue_text
	var lower_line := line.to_lower()
	var emotion := "neutral"
	var gesture := "talking"
	if lower_line.contains("sorry") or lower_line.contains("apolog") or lower_line.contains("let you down"):
		emotion = "sad"
		gesture = "apologetic"
	elif lower_line.contains("angry") or lower_line.contains("furious") or lower_line.contains("unacceptable"):
		emotion = "angry"
		gesture = "angry"
	elif lower_line.contains("thank") or lower_line.contains("great") or lower_line.contains("happy") or lower_line.contains("friend"):
		emotion = "happy"
		gesture = "welcoming"
	elif lower_line.contains("help") or lower_line.contains("because") or lower_line.contains("opportunity") or lower_line.contains("listen"):
		emotion = "concerned"
		gesture = "explaining"
	else:
		gesture = "explaining" if player_speaking else "talking"
	var speaker_gesture := gesture if not player_speaking else "listening"
	if speaker.has_method("set_conversation_performance"):
		speaker.call("set_conversation_performance", emotion if not player_speaking else "neutral", speaker_gesture)
	if GameState.player.has_method("set_conversation_performance"):
		GameState.player.call("set_conversation_performance", emotion if player_speaking else "neutral", gesture if player_speaking else "listening")
	if not current_building_id.is_empty() or GameState.is_in_prison:
		return
	var player_head := GameState.player.global_position + Vector3(0.0, 1.15, 0.0)
	var npc_head := speaker.global_position + Vector3(0.0, 1.15, 0.0)
	var midpoint := (player_head + npc_head) * 0.5
	var line_direction := (npc_head - player_head).normalized()
	var side_direction := Vector3.UP.cross(line_direction).normalized()
	var side := -1.0 if player_speaking else 1.0
	var camera_position := _clear_shot(midpoint, side_direction * side, line_direction, speaker)
	GameState.player.call("play_dialogue_cutscene", camera_position, midpoint + Vector3.DOWN * 0.55, 2.4, side)

# The side of the conversation with nothing in the way: a parked car or a wall
# must not fill the picture.
func _clear_shot(midpoint: Vector3, sideways: Vector3, onwards: Vector3, speaker: Node3D) -> Vector3:
	var skip: Array[RID] = []
	for body in [GameState.player, speaker]:
		if body is CollisionObject3D:
			skip.append((body as CollisionObject3D).get_rid())
	var space := get_world_3d().direct_space_state
	var shots: Array = [[3.7, 2.2, 1.0], [-3.7, 2.2, 1.0], [2.6, -2.4, 1.4], [-2.6, -2.4, 1.4], [1.6, -2.8, 2.4]]
	var first := Vector3.INF
	for shot: Array in shots:
		var at: Vector3 = midpoint + sideways * float(shot[0]) + onwards * float(shot[1]) + Vector3.UP * float(shot[2])
		if first == Vector3.INF:
			first = at
		var ray := PhysicsRayQueryParameters3D.create(midpoint + Vector3.UP * 0.2, at, 0xffffffff, skip)
		if space.intersect_ray(ray).is_empty():
			return at
	return first


func _add_street_box(label: String, dimensions: Vector3, at: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var box := Shapes.box(dimensions)
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	add_child(mesh)


func _add_street_box_to(parent: Node3D, label: String, dimensions: Vector3, at: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var box := Shapes.box(dimensions)
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	parent.add_child(mesh)

func _create_traffic() -> void:
	var flow := Node3D.new()
	flow.name = "RoadFlow"
	flow.set_script(ROAD_FLOW_SCRIPT)
	add_child(flow)
	# These cars belong to named residents and leave their home areas for real shifts.
	var traffic_positions := [
		Vector3(80.0, 0.0, -7.0),
		Vector3(-14.0, 0.0, -73.0),
		Vector3(50.0, 0.0, 83.0),
		Vector3(-80.0, 0.0, 47.0)
	]
	var commuter_profiles := [
		{"driver":"YUSUF","resident_id":"resident_02","job":"BANK ACCOUNTANT","asset":"business-man","home":traffic_positions[0],"work":Vector3(48,0,-48),"leisure":Vector3(30,0,-30),"start_hour":8,"end_hour":17},
		{"driver":"ZARA","resident_id":"resident_04","job":"HOSPITAL NURSE","asset":"woman-denim-jacket","home":traffic_positions[1],"work":Vector3(-70,0,-45),"leisure":Vector3(-30,0,-30),"start_hour":7,"end_hour":16},
		{"driver":"TUNDE","resident_id":"resident_03","job":"DELIVERY DRIVER","asset":"casual-man","home":traffic_positions[2],"work":Vector3(72,0,42),"leisure":Vector3(30,0,30),"start_hour":9,"end_hour":18},
		{"driver":"KUNLE","resident_id":"resident_12","job":"SECURITY OFFICER","asset":"business-man","home":traffic_positions[3],"work":Vector3(-60,0,3),"leisure":Vector3(-30,0,30),"start_hour":8,"end_hour":17}
	]
	for i in range(traffic_positions.size()):
		var vehicle := CharacterBody3D.new()
		vehicle.name = "CommuterVehicle_%02d" % i
		vehicle.set_script(TRAFFIC_SCRIPT)
		vehicle.set("route_offset", [0,6,5,3][i])
		vehicle.position = traffic_positions[i]
		add_child(vehicle)
		vehicle.call("configure_commuter", commuter_profiles[i])
	# Ambient drivers on the new ring roads, keeping to their own side.
	var loops: Array = [[-101.8, -101.8, 101.8, 101.8], [-141.8, -141.8, 141.8, 141.8], [28.2, -141.8, 141.8, -28.2], [-141.8, 28.2, -28.2, 141.8]]
	for i in range(12):
		var edge: Array = loops[i % loops.size()]
		var corners: Array[Vector3] = [Vector3(edge[0], 0, edge[1]), Vector3(edge[0], 0, edge[3]), Vector3(edge[2], 0, edge[3]), Vector3(edge[2], 0, edge[1])]
		var ambient := CharacterBody3D.new()
		ambient.name = "RingTraffic_%02d" % i
		ambient.set_script(TRAFFIC_SCRIPT)
		ambient.set("route", corners)
		ambient.set("route_offset", i / loops.size() + 1)
		ambient.set("cruise_speed", 6.0 + float(i % 3))
		ambient.position = corners[(i / loops.size()) % 4]
		add_child(ambient)

func _create_traffic_signals() -> void:
	var intersections := [Vector3(0,0,0), Vector3(0,0,60), Vector3(60,0,0), Vector3(-60,0,0)]
	for index in range(intersections.size()):
		var signal_node := Node3D.new()
		signal_node.name = "TrafficSignal_%02d" % index
		signal_node.set_script(TRAFFIC_SIGNAL_SCRIPT)
		var centre: Vector3 = intersections[index]
		signal_node.position = centre + Vector3(RoadRouter.city_half_width(centre.x) + 0.7, 0.0, RoadRouter.city_half_width(centre.z) + 0.7)
		signal_node.set_meta("crossing", centre)
		signal_node.set("phase_offset", float(index) * 2.5)
		add_child(signal_node)

func _create_taxis() -> void:
	var taxi_positions := [Vector3(10.0, 0.0, 14.0), Vector3(-53.6, 0.0, 12.0), Vector3(53.6, 0.0, -12.0), Vector3(106.6, 0.0, 40.0), Vector3(-106.6, 0.0, -40.0), Vector3(40.0, 0.0, -106.6)]
	for index in range(taxi_positions.size()):
		var taxi := CharacterBody3D.new()
		taxi.name = "CityTaxi_%02d" % (index + 1)
		taxi.set_script(TAXI_SCRIPT)
		taxi.set("taxi_id", index + 1)
		taxi.position = taxi_positions[index]
		add_child(taxi)

func _setup_game_zone_assets() -> void:
	if not GameZoneAssets.assets_updated.is_connected(_refresh_game_zone_asset_props):
		GameZoneAssets.assets_updated.connect(_refresh_game_zone_asset_props)
	call_deferred("_refresh_game_zone_asset_props")


func _refresh_game_zone_asset_props() -> void:
	var placements := [
		{"id":"bus-stop","position":Vector3(-39.0,0.0,11.0),"scale":1.0},
		{"id":"wheelie-bin","position":Vector3(18.0,0.0,16.0),"scale":0.8},
		{"id":"dumpster","position":Vector3(-24.0,0.0,-18.0),"scale":0.9},
		{"id":"parking-meter","position":Vector3(9.4,0.0,-25.6),"scale":0.85},
		{"id":"food-cart","position":Vector3(-11.0,0.0,35.5),"scale":0.9},
		{"id":"vending-machine","position":Vector3(35.0,0.0,-22.0),"scale":0.9},
		{"id":"street-name-sign","position":Vector3(7.2,0.0,8.0),"scale":0.85},
		{"id":"bike-rack","position":Vector3(36.0,0.0,18.0),"scale":0.9},
		{"id":"utility-pole","position":Vector3(-37.0,0.0,-14.0),"scale":0.9},
		{"id":"road-works-sign","position":Vector3(44.0,0.0,35.2),"scale":0.85},
		{"id":"street-bollard","position":Vector3(-7.0,0.0,-35.0),"scale":0.9},
		{"id":"billboard","position":Vector3(38.5,0.0,42.0),"scale":0.8},
		{"id":"taxi-rank-shelter","position":Vector3(12.5,0.0,17.0),"scale":0.85},
		{"id":"taxi-rank-sign","position":Vector3(11.5,0.0,19.5),"scale":0.85}
	]
	for item in placements:
		var asset_id := str(item["id"])
		if bool(_game_zone_asset_ids_added.get(asset_id, false)):
			continue
		var model := GameZoneAssets.get_environment_model(asset_id) if asset_id not in GameZoneAssets.TAXI_PROP_IDS else GameZoneAssets.get_taxi_prop_model(asset_id)
		if model == null:
			continue
		model.name = "GameZone_" + asset_id.replace("-", "_")
		model.position = item["position"]
		model.scale = Vector3.ONE * float(item["scale"])
		add_child(model)
		_game_zone_asset_ids_added[asset_id] = true


func _create_police_patrols() -> void:
	for i in range(2):
		var patrol := CharacterBody3D.new()
		patrol.name = "PolicePatrol_%02d" % i
		patrol.set_script(POLICE_SCRIPT)
		patrol.set("patrol_offset", i * 3)
		patrol.position = Vector3(-61.8 if i == 0 else 61.8, 0.0, -2.5 if i == 0 else 61.8)
		add_child(patrol)

func _create_buildings() -> void:
	var lots := [Vector3(-21, 0, -21), Vector3(21, 0, -21), Vector3(-21, 0, 21), Vector3(21, 0, 21), Vector3(-48, 0, -18), Vector3(48, 0, -18), Vector3(-48, 0, 18), Vector3(48, 0, 18), Vector3(-18, 0, -48), Vector3(18, 0, -48), Vector3(-18, 0, 48), Vector3(18, 0, 48)]
	for i in range(lots.size()):
		await Breather.rest(self)
		var height := 9.0 + float((i * 7) % 5) * 4.0
		_add_building(lots[i], Vector3(10.0, height, 10.0), i)

func _create_residential_homes() -> void:
	var homes := [
		{"name":"WEST MARKET APARTMENTS","position":Vector3(-78,0,12),"color":Color(0.72,0.56,0.38)},
		{"name":"FINANCIAL QUARTER FLATS","position":Vector3(78,0,-12),"color":Color(0.58,0.68,0.74)},
		{"name":"RIVERSIDE FAMILY HOUSE","position":Vector3(48,0,78),"color":Color(0.72,0.66,0.48)},
		{"name":"OLD TOWN TERRACE","position":Vector3(-12,0,-78),"color":Color(0.62,0.58,0.52)},
		{"name":"CENTRAL DISTRICT APARTMENTS","position":Vector3(78,0,42),"color":Color(0.62,0.68,0.58)},
		{"name":"UNIVERSITY STAFF HOUSING","position":Vector3(-78,0,42),"color":Color(0.58,0.62,0.72)}
	]
	for index in range(homes.size()):
		await Breather.rest(self)
		var home: Dictionary = homes[index]
		var building := StaticBody3D.new()
		building.name = "ResidentialHome_%02d" % index
		building.position = home.position
		add_child(building)
		BuildingBlocks.add(self, Vector2(home.position.x, home.position.z), Vector2(9.3, 7.8))
		var wall_material := SURFACES.brick(home.color)
		var walls := MeshInstance3D.new()
		var wall_mesh := Shapes.box(Vector3(9.0, 8.4, 7.5))
		walls.mesh = wall_mesh
		walls.material_override = wall_material
		walls.position.y = 4.2
		building.add_child(walls)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(9.0, 8.4, 7.5)
		collision.shape = shape
		collision.position.y = 4.2
		building.add_child(collision)
		var roof := MeshInstance3D.new()
		var roof_mesh := PrismMesh.new()
		roof_mesh.size = Vector3(9.8, 2.4, 8.3)
		roof.mesh = roof_mesh
		var roof_material := StandardMaterial3D.new()
		roof_material.albedo_color = Color(0.18, 0.21, 0.24)
		roof_material.roughness = 0.72
		roof.material_override = roof_material
		roof.position.y = 9.6
		building.add_child(roof)
		var door := MeshInstance3D.new()
		var door_mesh := Shapes.box(Vector3(1.05, 2.15, 0.12))
		door.mesh = door_mesh
		var door_material := StandardMaterial3D.new()
		door_material.albedo_color = Color(0.20, 0.12, 0.08)
		door.material_override = door_material
		door.position = Vector3(0, 1.08, 3.82)
		building.add_child(door)
		var window_material := StandardMaterial3D.new()
		window_material.albedo_color = Color(0.12, 0.28, 0.34)
		window_material.metallic = 0.22
		window_material.roughness = 0.2
		_dress_home(building, window_material, home.color)
		var sign := Label3D.new()
		sign.text = str(home.name)
		sign.position = Vector3(0, 11.4, 0)
		sign.font_size = 22
		sign.modulate = Color(0.96, 0.84, 0.58)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		building.add_child(sign)

# Three floors of windows, balconies over the door and planting at the front.
func _dress_home(building: Node3D, glass: Material, tint: Color) -> void:
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.92, 0.9, 0.85)
	var rail := StandardMaterial3D.new()
	rail.albedo_color = Color(0.15, 0.17, 0.2)
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = tint.lerp(Color(0.15, 0.45, 0.18), 0.85)
	for floor_index in 3:
		var y := 1.55 + floor_index * 2.7
		for side in [-1.0, 1.0]:
			for x in [-2.65, 2.65]:
				_decor_box(building, Vector3(1.85, 1.5, 0.06), Vector3(x, y, side * 3.77), trim)
				_decor_box(building, Vector3(1.6, 1.25, 0.08), Vector3(x, y, side * 3.8), glass)
			for z in [-1.8, 1.8]:
				_decor_box(building, Vector3(0.08, 1.25, 1.4), Vector3(side * 4.52, y, z), glass)
		if floor_index > 0:
			_decor_box(building, Vector3(2.4, 0.14, 0.9), Vector3(0, y - 0.8, 4.2), trim)
			_decor_box(building, Vector3(2.4, 0.08, 0.06), Vector3(0, y + 0.2, 4.62), rail)
			for x in [-1.15, -0.55, 0.0, 0.55, 1.15]:
				_decor_box(building, Vector3(0.06, 0.9, 0.06), Vector3(x, y - 0.28, 4.62), rail)
			_decor_box(building, Vector3(1.0, 1.9, 0.08), Vector3(0, y - 0.05, 3.8), glass)
	_decor_box(building, Vector3(9.1, 0.18, 7.6), Vector3(0, 2.9, 0), trim)
	for x in [-3.3, 3.3]:
		_decor_box(building, Vector3(1.8, 0.45, 0.5), Vector3(x, 0.23, 4.1), rail)
		_decor_box(building, Vector3(1.6, 0.4, 0.4), Vector3(x, 0.62, 4.1), leaves)

func _decor_box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := Shapes.box(size)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.visibility_range_end = 160.0
	parent.add_child(instance)

func _add_building(lot_position: Vector3, size: Vector3, index: int) -> void:
	var building := StaticBody3D.new()
	building.name = "Building_%02d" % index
	building.position = lot_position + Vector3(0, size.y * 0.5, 0)
	add_child(building)
	var mesh := MeshInstance3D.new()
	var box := Shapes.box(size)
	mesh.mesh = box
	mesh.material_override = building_materials[index % building_materials.size()]
	building.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	building.add_child(collision)
	_add_windows(building, size)
	_add_building_storefront(building, size, index)
	_add_rooftop_architecture(building, size, index)
	var roof := MeshInstance3D.new()
	var roof_box := Shapes.box(Vector3(size.x + 0.8, 0.55, size.z + 0.8))
	roof.mesh = roof_box
	var roof_material := StandardMaterial3D.new()
	roof_material.albedo_color = Color(0.1,0.13,0.17)
	roof.material_override = roof_material
	roof.position.y = size.y * 0.5 + 0.25
	building.add_child(roof)
	var base := MeshInstance3D.new()
	var base_box := Shapes.box(Vector3(size.x + 0.35,0.45,size.z + 0.35))
	base.mesh = base_box
	var base_material := StandardMaterial3D.new()
	base_material.albedo_color = Color(0.22,0.26,0.29)
	base.material_override = base_material
	base.position.y = -size.y * 0.5 + 0.22
	building.add_child(base)
	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = Color(0.55,0.58,0.6)
	for trim_x in [-size.x * 0.42,size.x * 0.42]:
		var trim := MeshInstance3D.new()
		var trim_box := Shapes.box(Vector3(0.22,size.y,0.22))
		trim.mesh = trim_box
		trim.material_override = trim_material
		trim.position = Vector3(trim_x,0,size.z * 0.5 + 0.08)
		building.add_child(trim)

func _add_building_storefront(building: Node3D, size: Vector3, index: int) -> void:
	# Ground-floor shopfronts give otherwise generic blocks a believable street-level use.
	# Opaque reflective glazing sits over the solid wall mesh. Alpha blending made
	# the wall show through and flattened the storefront windows on mobile.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.025, 0.075, 0.095)
	glass.metallic = 0.7
	glass.roughness = 0.08
	var dark_frame := StandardMaterial3D.new()
	dark_frame.albedo_color = Color(0.055, 0.07, 0.075)
	dark_frame.metallic = 0.42
	dark_frame.roughness = 0.38
	var sign_material := StandardMaterial3D.new()
	var sign_colors := [Color(0.10, 0.25, 0.31), Color(0.42, 0.18, 0.10), Color(0.12, 0.30, 0.20), Color(0.32, 0.25, 0.12)]
	sign_material.albedo_color = sign_colors[index % sign_colors.size()]
	sign_material.roughness = 0.64
	var frontage_z := size.z * 0.5 + 0.08
	var ground_y := -size.y * 0.5
	var panel_width := size.x * 0.66
	var panel := MeshInstance3D.new()
	panel.name = "GroundFloorShopfrontGlass"
	var panel_mesh := Shapes.box(Vector3(panel_width, 1.75, 0.075))
	panel.mesh = panel_mesh
	panel.material_override = glass
	panel.position = Vector3(0.0, ground_y + 1.28, frontage_z)
	building.add_child(panel)
	# Strong mullions and a separate entrance read clearly from street level.
	for x in [-panel_width * 0.5, 0.0, panel_width * 0.5]:
		var mullion := MeshInstance3D.new()
		var mullion_mesh := Shapes.box(Vector3(0.09, 1.95, 0.12))
		mullion.mesh = mullion_mesh
		mullion.material_override = dark_frame
		mullion.position = Vector3(x, ground_y + 1.28, frontage_z + 0.025)
		building.add_child(mullion)
	var door := MeshInstance3D.new()
	door.name = "ShopEntranceDoor"
	var door_mesh := Shapes.box(Vector3(0.82, 1.92, 0.10))
	door.mesh = door_mesh
	door.material_override = dark_frame
	door.position = Vector3(-panel_width * 0.32, ground_y + 1.28, frontage_z + 0.07)
	building.add_child(door)
	# A glazed door leaf and a small metal pull handle make the entrance legible.
	var door_glass := MeshInstance3D.new()
	var door_glass_mesh := Shapes.box(Vector3(0.56, 1.30, 0.035))
	door_glass.mesh = door_glass_mesh
	door_glass.material_override = glass
	door_glass.position = Vector3(-panel_width * 0.32, ground_y + 1.48, frontage_z + 0.13)
	building.add_child(door_glass)
	var handle_material := StandardMaterial3D.new()
	handle_material.albedo_color = Color(0.62, 0.66, 0.68)
	handle_material.metallic = 0.78
	handle_material.roughness = 0.24
	var door_handle := MeshInstance3D.new()
	var handle_mesh := Shapes.box(Vector3(0.035, 0.16, 0.045))
	door_handle.mesh = handle_mesh
	door_handle.material_override = handle_material
	door_handle.position = Vector3(-panel_width * 0.32 + 0.20, ground_y + 1.22, frontage_z + 0.17)
	building.add_child(door_handle)
	var canopy := MeshInstance3D.new()
	canopy.name = "ShopAwning"
	var canopy_mesh := Shapes.box(Vector3(panel_width + 0.55, 0.16, 0.82))
	canopy.mesh = canopy_mesh
	canopy.material_override = sign_material
	canopy.position = Vector3(0.0, ground_y + 2.48, frontage_z + 0.34)
	building.add_child(canopy)
	var fascia := MeshInstance3D.new()
	fascia.name = "BusinessSignFascia"
	var fascia_mesh := Shapes.box(Vector3(panel_width + 0.28, 0.62, 0.16))
	fascia.mesh = fascia_mesh
	fascia.material_override = sign_material
	fascia.position = Vector3(0.0, ground_y + 3.02, frontage_z + 0.08)
	building.add_child(fascia)
	var sign := Label3D.new()
	var names := ["CORNER STORE", "CITY SERVICES", "FAMILY MART", "LOCAL MARKET", "BUSINESS HUB", "FOOD & DRINK"]
	sign.text = names[index % names.size()]
	sign.font_size = 20
	sign.position = Vector3(0.0, ground_y + 3.02, frontage_z + 0.18)
	sign.modulate = Color(0.96, 0.91, 0.78)
	sign.no_depth_test = false
	building.add_child(sign)
	# Short metal awning brackets add depth without expensive dynamic geometry.
	for x in [-panel_width * 0.42, panel_width * 0.42]:
		var bracket := MeshInstance3D.new()
		var bracket_mesh := Shapes.box(Vector3(0.07, 0.52, 0.07))
		bracket.mesh = bracket_mesh
		bracket.material_override = dark_frame
		bracket.position = Vector3(x, ground_y + 2.18, frontage_z + 0.35)
		building.add_child(bracket)


func _add_windows(parent: Node3D, size: Vector3) -> void:
	# Opaque dark reflective panes avoid alpha sorting and wall-through-glass
	# artifacts because the procedural facade remains solid behind each pane.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.035, 0.095, 0.135)
	glass.metallic = 0.75
	glass.roughness = 0.08
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.075, 0.095, 0.12)
	frame.metallic = 0.48
	frame.roughness = 0.3
	var sill := StandardMaterial3D.new()
	sill.albedo_color = Color(0.38, 0.42, 0.45)
	sill.roughness = 0.68
	var lintel := StandardMaterial3D.new()
	lintel.albedo_color = Color(0.25, 0.29, 0.32)
	lintel.roughness = 0.82
	for floor_index in range(1, int(size.y / 3.0)):
		var window_y := float(floor_index) * 3.0 - size.y * 0.5
		# Three properly spaced window bays per elevation replace the single-window placeholder.
		for window_column in range(3):
			var window_offset := (float(window_column) - 1.0) * 2.8
			for face in [-1.0, 1.0]:
				_add_facade_window(parent, Vector3(1.35, 1.25, 0.1), Vector3(window_offset, window_y, face * (size.z * 0.5 + 0.06)), lit_window_glass if (floor_index * 2 + window_column + int(face) + absi(int(parent.position.x + parent.position.z))) % 3 == 0 else glass, frame, sill)
				_add_facade_window(parent, Vector3(0.1, 1.25, 1.35), Vector3(face * (size.x * 0.5 + 0.06), window_y, window_offset), glass, frame, sill)
				# A projecting concrete brow gives each bay depth and shade.
				INTERIOR_PROPS.add_piece(parent, Vector3(1.62, 0.12, 0.24), Vector3(window_offset, window_y + 0.72, face * (size.z * 0.5 + 0.12)), lintel, false)
				INTERIOR_PROPS.add_piece(parent, Vector3(0.24, 0.12, 1.62), Vector3(face * (size.x * 0.5 + 0.12), window_y + 0.72, window_offset), lintel, false)
		# Continuous floor bands and subtle vertical piers give the facade real depth.
		for face in [-1.0, 1.0]:
			INTERIOR_PROPS.add_piece(parent, Vector3(size.x + 0.12, 0.12, 0.16), Vector3(0, window_y - 1.0, face * (size.z * 0.5 + 0.04)), sill, false)
			INTERIOR_PROPS.add_piece(parent, Vector3(0.16, 0.12, size.z + 0.12), Vector3(face * (size.x * 0.5 + 0.04), window_y - 1.0, 0), sill, false)
	for pier_x in [-size.x * 0.38, 0.0, size.x * 0.38]:
		INTERIOR_PROPS.add_piece(parent, Vector3(0.14, size.y - 0.6, 0.12), Vector3(pier_x, 0.0, size.z * 0.5 + 0.12), frame, false)
		INTERIOR_PROPS.add_piece(parent, Vector3(0.12, size.y - 0.6, 0.14), Vector3(size.x * 0.5 + 0.12, 0.0, pier_x), frame, false)


func _add_facade_window(parent: Node3D, pane_size: Vector3, at: Vector3, glass: Material, frame: Material, sill: Material) -> void:
	var frame_size := pane_size + Vector3(0.18, 0.18, 0.16)
	INTERIOR_PROPS.add_piece(parent, frame_size, at, frame, false)
	INTERIOR_PROPS.add_piece(parent, pane_size, at + Vector3(0, 0, signf(at.z) * 0.095) if pane_size.z < pane_size.x else at + Vector3(signf(at.x) * 0.095, 0, 0), glass, false)



func _add_rooftop_architecture(building: Node3D, size: Vector3, seed: int) -> void:
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.32, 0.35, 0.37)
	concrete.roughness = 0.88
	var vent_material := StandardMaterial3D.new()
	vent_material.albedo_color = Color(0.12, 0.15, 0.18)
	vent_material.metallic = 0.28
	vent_material.roughness = 0.62
	for side in [-1.0, 1.0]:
		INTERIOR_PROPS.add_piece(building, Vector3(size.x + 0.5, 0.24, 0.24), Vector3(0, size.y * 0.5 + 0.5, side * (size.z * 0.5 + 0.12)), concrete, false)
		INTERIOR_PROPS.add_piece(building, Vector3(0.24, 0.24, size.z + 0.5), Vector3(side * (size.x * 0.5 + 0.12), size.y * 0.5 + 0.5, 0), concrete, false)
	for vent_index in range(2):
		var vent := Vector3(-1.8 + float(vent_index) * 3.6, size.y * 0.5 + 0.92, -1.0 if seed % 2 == 0 else 1.0)
		INTERIOR_PROPS.add_piece(building, Vector3(1.25, 0.72, 1.0), vent, vent_material, false)
		for louver in range(3):
			INTERIOR_PROPS.add_piece(building, Vector3(1.28, 0.055, 0.08), vent + Vector3(0, -0.2 + float(louver) * 0.18, 0.54), concrete, false)

func _create_destination_buildings() -> void:
	for location in MAP_SCRIPT.LOCATIONS:
		await Breather.rest(self)
		var kind := str(location.get("building_type", ""))
		var centre: Vector2 = location.get("building_position", Vector2.ZERO)
		# Resident homes are built as individual residential structures above;
		# taxi ranks are open kerbside stands occupied by the taxi vehicles.
		if kind == "taxi" or kind == "gas" or kind == "prison" or kind == "job" or bool(location.get("venue", false)) or str(location.get("id", "")).begins_with("home_"):
			continue
		if kind == "plaza" or kind == "park":
			_create_open_landmark(location, centre, kind)
			continue
		if kind == "atm":
			_create_atm_kiosk(location, centre)
			continue
		var building := StaticBody3D.new()
		building.name = "Destination_" + str(location.id)
		building.position = Vector3(centre.x, 4.5, centre.y)
		building.add_to_group("city_locations")
		add_child(building)

		var width := 14.0
		var depth := 12.0
		var height := 9.0
		var wall_material := StandardMaterial3D.new()
		match kind:
			"bank":
				wall_material.albedo_color = Color(0.25, 0.34, 0.43)
				height = 12.0
			"atm":
				wall_material.albedo_color = Color(0.12, 0.35, 0.37)
				width = 4.0
				depth = 3.0
				height = 2.8
			"office":
				wall_material.albedo_color = Color(0.32, 0.39, 0.46)
				height = 10.0
			"university":
				wall_material.albedo_color = Color(0.56, 0.43, 0.29)
				width = 18.0
				depth = 14.0
				height = 10.0
			"hospital":
				wall_material.albedo_color = Color(0.72, 0.75, 0.76)
				height = 10.0
			"market":
				wall_material.albedo_color = Color(0.48, 0.31, 0.22)
				height = 7.0
			"cafe":
				wall_material.albedo_color = Color(0.42, 0.25, 0.19)
				height = 7.0
			"home":
				wall_material.albedo_color = Color(0.48, 0.37, 0.31)
				width = 11.0
				depth = 10.0
				height = 7.0
			"player_home":
				wall_material.albedo_color = Color(0.62, 0.48, 0.34)
				width = 16.0
				depth = 14.0
				height = 8.0
			"weapons":
				wall_material.albedo_color = Color(0.12, 0.19, 0.25)
				width = 17.0
				depth = 14.0
				height = 8.5
			"dealership":
				wall_material.albedo_color = Color(0.16, 0.22, 0.28)
				width = 23.0
				depth = 19.0
				height = 8.0
		wall_material.albedo_texture = facade_noise_texture
		wall_material.uv1_triplanar = true
		wall_material.uv1_scale = Vector3(3.0, 3.0, 3.0)
		wall_material.roughness = 0.9
		building.position.y = height * 0.5

		# Interior floor and four walls leave a real doorway on the street-facing side.
		BuildingBlocks.add(self, centre, Vector2(width + 0.3, depth + 0.3))
		INTERIOR_PROPS.add_piece(building, Vector3(width, 0.35, depth), Vector3(0, -height * 0.5 + 0.175, 0), wall_material, true)
		INTERIOR_PROPS.add_piece(building, Vector3(width, height, 0.45), Vector3(0, 0, -depth * 0.5), wall_material, true)
		if kind == "weapons" or kind == "dealership":
			for front_x in [-width * 0.5 + 0.35, width * 0.5 - 0.35]:
				INTERIOR_PROPS.add_piece(building, Vector3(0.7, height, 0.45), Vector3(front_x, 0, depth * 0.5), wall_material, true)
			INTERIOR_PROPS.add_piece(building, Vector3(width, 1.2, 0.45), Vector3(0, height * 0.5 - 0.6, depth * 0.5), wall_material, true)
		else:
			INTERIOR_PROPS.add_piece(building, Vector3(width, height, 0.45), Vector3(0, 0, depth * 0.5), wall_material, true)
		var street_side := -1.0 if centre.x > 0.0 else 1.0
		var side_x := street_side * width * 0.5
		INTERIOR_PROPS.add_piece(building, Vector3(0.45, height, depth), Vector3(-side_x, 0, 0), wall_material, true)
		var door_gap := 3.2
		var side_segment := (depth - door_gap) * 0.5
		INTERIOR_PROPS.add_piece(building, Vector3(0.45, height, side_segment), Vector3(side_x, 0, -(door_gap + side_segment) * 0.5), wall_material, true)
		INTERIOR_PROPS.add_piece(building, Vector3(0.45, height, side_segment), Vector3(side_x, 0, (door_gap + side_segment) * 0.5), wall_material, true)
		# Door frame makes the entrance readable without blocking the opening.
		var frame_material := StandardMaterial3D.new()
		frame_material.albedo_color = Color(0.12, 0.16, 0.2)
		for door_z in [-1.7, 1.7]:
			INTERIOR_PROPS.add_piece(building, Vector3(0.22, 3.4, 0.22), Vector3(side_x, -height * 0.5 + 1.7, door_z), frame_material, false)
		INTERIOR_PROPS.add_piece(building, Vector3(0.22, 0.22, 3.6), Vector3(side_x, -height * 0.5 + 3.5, 0), frame_material, false)

		var roof_mesh := MeshInstance3D.new()
		var roof_box := Shapes.box(Vector3(width + 0.8, 0.35, depth + 0.8))
		roof_mesh.mesh = roof_box
		var roof_material := StandardMaterial3D.new()
		roof_material.albedo_color = Color(0.12, 0.16, 0.2)
		roof_mesh.material_override = roof_material
		roof_mesh.position.y = height * 0.5 + 0.15
		building.add_child(roof_mesh)

		var window_material := StandardMaterial3D.new()
		window_material.albedo_color = Color(0.32, 0.68, 0.82)
		window_material.metallic = 0.12
		window_material.roughness = 0.24
		for side in [-1.0, 1.0]:
			for floor_y in range(1, int(height / 3.0)):
				var window := MeshInstance3D.new()
				var pane := Shapes.box(Vector3(1.7, 1.25, 0.08))
				window.mesh = pane
				window.material_override = window_material
				window.position = Vector3(side * width * 0.25, float(floor_y) * 2.7 - height * 0.5, depth * 0.5 + 0.05)
				building.add_child(window)

		# The back and the blank side get windows too, and a parapet tops it off.
		for floor_y in range(1, int(height / 3.0)):
			var y := float(floor_y) * 2.7 - height * 0.5
			for step in [-0.25, 0.25]:
				_decor_box(building, Vector3(1.7, 1.25, 0.08), Vector3(step * width, y, -depth * 0.5 - 0.25), window_material)
				_decor_box(building, Vector3(0.08, 1.25, 1.7), Vector3(-street_side * (width * 0.5 + 0.25), y, step * depth), window_material)
		for edge in [-1.0, 1.0]:
			_decor_box(building, Vector3(width + 0.9, 0.5, 0.2), Vector3(0, height * 0.5 + 0.55, edge * (depth * 0.5 + 0.35)), frame_material)
			_decor_box(building, Vector3(0.2, 0.5, depth + 0.9), Vector3(edge * (width * 0.5 + 0.35), height * 0.5 + 0.55, 0), frame_material)

		if kind != "weapons" and kind != "dealership":
			var sign := Label3D.new()
			sign.text = str(location.name).to_upper()
			sign.font_size = 24
			sign.position = Vector3(0, height * 0.5 - 1.0, depth * 0.5 + 0.12)
			sign.modulate = Color(1.0, 0.83, 0.45)
			sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			building.add_child(sign)

		if kind == "weapons" or kind == "dealership":
			_add_premium_storefront(building, kind, width, height, depth)
		_create_destination_interior(building, kind, width, depth, height)
		_add_destination_architecture(building, kind, width, depth, height)
		_create_location_entrance(location)


func _update_prison_schedule(delta: float) -> void:
	if not navigation_ready:
		return
	_confine_prisoner(PrisonComplex.phase_for_hour(GameState.game_hour), delta)


func _confine_prisoner(phase: Dictionary, delta: float) -> void:
	var player := GameState.player as CharacterBody3D
	if not is_instance_valid(player):
		return
	if not GameState.is_in_prison:
		if prisoner_confined:
			prisoner_confined = false
			player.set_vehicle_camera_mode(false)
		return
	if GameState.hospital_recovery_timer > 0.0:
		return
	if not prisoner_confined:
		prisoner_confined = true
		_put_prisoner_in_cell(player)
		return
	if PrisonComplex.allowed(player.global_position, phase):
		prison_outside_time = 0.0
		return
	if not PrisonComplex.inside_compound(player.global_position):
		player.global_position = PrisonComplex.cell_spawn(PrisonManager.player_cell)
		player.velocity = Vector3.ZERO
		return
	# Locked up but still out: you have until the doors close to walk back.
	prison_outside_time += delta
	if prison_outside_time < PrisonComplex.LOCKUP_GRACE:
		return
	prison_outside_time = 0.0
	player.global_position = PrisonComplex.cell_spawn(PrisonManager.player_cell)
	player.velocity = Vector3.ZERO
	GameState.set_notice("An officer escorted you back to your cell.")


func _put_prisoner_in_cell(player: CharacterBody3D) -> void:
	# An arrest can happen mid-journey, so detach from any vehicle first.
	if player.get_parent() is CharacterBody3D:
		var vehicle := player.get_parent()
		if vehicle == boarded_taxi:
			boarded_taxi.set("passenger", null)
			boarded_taxi.set("trip_active", false)
			boarded_taxi.set("available", true)
			boarded_taxi = null
		elif vehicle == owned_vehicle:
			owned_vehicle.set("driver", null)
			owned_vehicle.set("current_speed", 0.0)
		player.reparent(self, true)
		player.collision_layer = 1
		player.collision_mask = 1
		(player.get_node("CollisionShape3D") as CollisionShape3D).disabled = false
		(player.get_node("HumanVisual") as Node3D).visible = true
	player.set_physics_process(true)
	current_building_id = ""
	PrisonManager.ensure_player_cell()
	player.global_position = PrisonComplex.cell_spawn(PrisonManager.player_cell)
	player.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.set_vehicle_camera_mode(false)
	# Looking from the back of the cell, out through the bars to the landing.
	player.call("face_direction", Vector3(-PrisonComplex.cell_side(PrisonManager.player_cell), 0.0, 0.0))


func _add_destination_architecture(building: StaticBody3D, kind: String, width: float, depth: float, height: float) -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.38, 0.42, 0.45)
	stone.roughness = 0.72
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.075, 0.095, 0.12)
	metal.metallic = 0.62
	metal.roughness = 0.28
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.3, 0.38, 0.9)
	glass.metallic = 0.38
	glass.roughness = 0.16
	# Architectural corner piers and a continuous roofline make the venues read as complete buildings.
	for x_side in [-1.0, 1.0]:
		INTERIOR_PROPS.add_piece(building, Vector3(0.24, height, 0.28), Vector3(x_side * (width * 0.5 + 0.02), 0, depth * 0.5 + 0.08), stone, false)
		INTERIOR_PROPS.add_piece(building, Vector3(0.24, height, 0.28), Vector3(x_side * (width * 0.5 + 0.02), 0, -depth * 0.5 - 0.08), stone, false)
		# Side elevations receive glazing, not blank walls.
		for floor_index in range(1, int(height / 3.0)):
			var pane_y := float(floor_index) * 2.7 - height * 0.5
			for z_side in [-1.0, 1.0]:
				INTERIOR_PROPS.add_piece(building, Vector3(0.08, 1.25, 1.65), Vector3(x_side * (width * 0.5 + 0.24), pane_y, z_side * depth * 0.24), glass, false)
				INTERIOR_PROPS.add_piece(building, Vector3(0.16, 1.42, 0.1), Vector3(x_side * (width * 0.5 + 0.25), pane_y, z_side * depth * 0.24 - 0.86), metal, false)
				INTERIOR_PROPS.add_piece(building, Vector3(0.16, 1.42, 0.1), Vector3(x_side * (width * 0.5 + 0.25), pane_y, z_side * depth * 0.24 + 0.86), metal, false)
	# Rear elevation glazing and service details.
	for floor_index in range(1, int(height / 3.0)):
		var pane_y := float(floor_index) * 2.7 - height * 0.5
		for x_side in [-1.0, 1.0]:
			INTERIOR_PROPS.add_piece(building, Vector3(1.55, 1.2, 0.08), Vector3(x_side * width * 0.25, pane_y, -depth * 0.5 - 0.24), glass, false)
	INTERIOR_PROPS.add_piece(building, Vector3(width + 0.5, 0.16, 0.24), Vector3(0, height * 0.5 + 0.28, depth * 0.5 + 0.08), stone, false)
	if kind in ["bank", "hospital", "university", "dealership", "office"]:
		for vent_index in range(2):
			INTERIOR_PROPS.add_piece(building, Vector3(1.1, 0.55, 0.9), Vector3(-width * 0.22 + float(vent_index) * width * 0.44, height * 0.5 + 0.62, -depth * 0.18), metal, false)
			for louver in range(3):
				INTERIOR_PROPS.add_piece(building, Vector3(1.12, 0.045, 0.08), Vector3(-width * 0.22 + float(vent_index) * width * 0.44, height * 0.5 + 0.42 + float(louver) * 0.14, -depth * 0.18 + 0.48), stone, false)

func _create_atm_kiosk(location: Dictionary, centre: Vector2) -> void:
	var kiosk := StaticBody3D.new()
	kiosk.name = "Infinity_ATM_" + str(location.get("id", "public"))
	kiosk.position = Vector3(centre.x, 1.35, centre.y)
	kiosk.add_to_group("city_locations")
	add_child(kiosk)
	var shell_material := StandardMaterial3D.new()
	shell_material.albedo_color = Color(0.08, 0.22, 0.27)
	shell_material.metallic = 0.35
	shell_material.roughness = 0.42
	var shell := MeshInstance3D.new()
	var shell_box := Shapes.box(Vector3(3.8, 2.7, 2.4))
	shell.mesh = shell_box
	shell.material_override = shell_material
	kiosk.add_child(shell)
	var collision := CollisionShape3D.new()
	var shell_shape := BoxShape3D.new()
	shell_shape.size = shell_box.size
	collision.shape = shell_shape
	kiosk.add_child(collision)
	var screen := MeshInstance3D.new()
	var screen_box := Shapes.box(Vector3(1.0, 0.72, 0.08))
	screen.mesh = screen_box
	var screen_material := StandardMaterial3D.new()
	screen_material.albedo_color = Color(0.08, 0.72, 0.66)
	screen_material.emission_enabled = true
	screen_material.emission = Color(0.02, 0.28, 0.24)
	screen.material_override = screen_material
	screen.position = Vector3(0.0, 0.25, 1.25)
	kiosk.add_child(screen)
	var label := Label3D.new()
	label.text = str(location.get("name", "INFINITY ATM")).to_upper()
	label.font_size = 28
	label.position = Vector3(0.0, 1.0, 1.26)
	label.modulate = Color(0.45, 0.95, 0.86)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	kiosk.add_child(label)

func _create_destination_interior(building: StaticBody3D, kind: String, width: float, depth: float, height: float) -> void:
	var floor_y := -height * 0.5 + 0.35
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.32,0.2,0.13)
	var fabric := StandardMaterial3D.new()
	fabric.albedo_color = Color(0.18,0.36,0.42)
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.72,0.74,0.7)
	match kind:
		"bank":
			INTERIOR_PROPS.add_piece(building, Vector3(7.0,1.0,1.0), Vector3(0,floor_y,-2.0), wood, true)
			INTERIOR_PROPS.add_piece(building, Vector3(2.0,1.8,0.8), Vector3(-3.5,floor_y+0.4,-4.0), pale, true)
			INTERIOR_PROPS.add_piece(building, Vector3(2.0,1.8,0.8), Vector3(3.5,floor_y+0.4,-4.0), pale, true)
		"office":
			for x in [-3.0,3.0]:
				INTERIOR_PROPS.add_piece(building, Vector3(2.5,0.18,1.4), Vector3(x,floor_y+0.9,-2.0), wood, true)
				INTERIOR_PROPS.add_piece(building, Vector3(0.55,1.6,0.55), Vector3(x,floor_y+0.15,-3.8), fabric, true)
		"university":
			for row in range(2):
				for col in range(3):
					INTERIOR_PROPS.add_piece(building, Vector3(3.4,0.16,0.85), Vector3(-5.0+float(col)*5.0,floor_y+0.8,-3.0+float(row)*3.2), wood, true)
			INTERIOR_PROPS.add_piece(building, Vector3(7.0,2.0,0.18), Vector3(0,floor_y+2.0,-5.8), pale, false)
		"market":
			for shelf_x in [-4.0,0.0,4.0]:
				INTERIOR_PROPS.add_piece(building, Vector3(1.0,2.1,5.0), Vector3(shelf_x,floor_y+0.9,-2.0), wood, true)
		"hospital":
			for bed_x in [-3.0,3.0]:
				INTERIOR_PROPS.add_piece(building, Vector3(2.2,0.35,4.0), Vector3(bed_x,floor_y+0.35,-2.0), pale, true)
				Seating.add(building, Vector3(bed_x,floor_y+0.53,-2.0), Vector3(0,0,-1), 2.2, 4.0, true)
				INTERIOR_PROPS.add_piece(building, Vector3(2.3,0.18,0.25), Vector3(bed_x,floor_y+0.62,-4.0), fabric, false)
		"cafe":
			for table_x in [-3.0,3.0]:
				INTERIOR_PROPS.add_piece(building, Vector3(1.8,0.15,1.8), Vector3(table_x,floor_y+1.0,-2.0), wood, true)
				INTERIOR_PROPS.add_piece(building, Vector3(0.45,1.0,0.45), Vector3(table_x,floor_y+0.5,-3.2), fabric, true)
		"home":
			INTERIOR_PROPS.add_piece(building, Vector3(4.0,1.0,1.4), Vector3(0,floor_y+0.5,-2.0), fabric, true)
		"player_home":
			# Bedroom: raised bed, headboard and bedside table.
			Seating.add(building, Vector3(-4.3,floor_y+0.67,-2.8), Vector3(0,0,-1), 3.8, 4.6, true).set_meta("sleep", true)
			INTERIOR_PROPS.add_piece(building, Vector3(3.8,0.42,5.0), Vector3(-4.3,floor_y+0.28,-2.8), pale, true)
			INTERIOR_PROPS.add_piece(building, Vector3(3.9,0.18,4.6), Vector3(-4.3,floor_y+0.58,-2.8), fabric, false)
			INTERIOR_PROPS.add_piece(building, Vector3(4.0,1.1,0.25), Vector3(-4.3,floor_y+0.9,-5.2), wood, true)
			INTERIOR_PROPS.add_piece(building, Vector3(1.0,0.7,1.0), Vector3(-6.8,floor_y+0.35,0.6), wood, true)
			# Kitchen counter and cooker.
			INTERIOR_PROPS.add_piece(building, Vector3(5.4,1.1,1.2), Vector3(4.2,floor_y+0.55,-4.5), wood, true)
			INTERIOR_PROPS.add_piece(building, Vector3(1.5,0.12,1.1), Vector3(4.2,floor_y+1.14,-4.5), pale, false)
			INTERIOR_PROPS.add_piece(building, Vector3(2.0,0.9,0.9), Vector3(5.2,floor_y+0.45,-2.2), pale, true)
			# Living room sofa and coffee table.
			INTERIOR_PROPS.add_piece(building, Vector3(4.8,0.6,1.5), Vector3(3.2,floor_y+0.3,2.5), fabric, true)
			INTERIOR_PROPS.add_piece(building, Vector3(4.8,0.7,0.3), Vector3(3.2,floor_y+0.95,3.1), fabric, true)
			Seating.add(building, Vector3(3.2,floor_y+0.6,2.35), Vector3(0,0,-1), 4.8, 1.2)
			INTERIOR_PROPS.add_piece(building, Vector3(2.2,0.35,1.4), Vector3(-0.4,floor_y+0.35,2.5), wood, true)
		"weapons":
			var rack_material := StandardMaterial3D.new()
			rack_material.albedo_color = Color(0.08,0.11,0.14)
			var glass_material := StandardMaterial3D.new()
			glass_material.albedo_color = Color(0.22,0.55,0.66,0.32)
			glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			for rack_x in [-5.0,0.0,5.0]:
				INTERIOR_PROPS.add_piece(building, Vector3(3.4,0.18,1.0), Vector3(rack_x,floor_y+1.0,-4.4), rack_material, true)
				INTERIOR_PROPS.add_piece(building, Vector3(3.4,0.18,1.0), Vector3(rack_x,floor_y+2.0,-4.4), rack_material, true)
				INTERIOR_PROPS.add_piece(building, Vector3(3.4,0.12,1.0), Vector3(rack_x,floor_y+3.0,-4.4), glass_material, false)
				for display_index in range(3):
					var display := MeshInstance3D.new()
					var display_mesh := Shapes.box(Vector3(0.22,0.55,1.25))
					display.mesh = display_mesh
					var display_material := StandardMaterial3D.new()
					display_material.albedo_color = Color(0.42,0.48,0.52)
					display.material_override = display_material
					display.position = Vector3(rack_x-0.9+float(display_index)*0.9,floor_y+1.38,-4.4)
					building.add_child(display)
			INTERIOR_PROPS.add_piece(building, Vector3(5.0,0.9,1.1), Vector3(0,floor_y+0.45,2.7), wood, true)
		"dealership":
			var showroom_floor := StandardMaterial3D.new()
			showroom_floor.albedo_color = Color(0.22,0.25,0.28)
			INTERIOR_PROPS.add_piece(building, Vector3(18.0,0.08,12.0), Vector3(0,floor_y+0.2,0.2), showroom_floor, false)
			_add_showroom_vehicle(building, Vector3(-6.0,-height*0.5+0.4,-1.0), Color(0.72,0.12,0.09))
			_add_showroom_vehicle(building, Vector3(0.0,-height*0.5+0.4,-1.0), Color(0.12,0.38,0.72))
			_add_showroom_vehicle(building, Vector3(6.0,-height*0.5+0.4,-1.0), Color(0.76,0.68,0.42))
			INTERIOR_PROPS.add_piece(building, Vector3(4.0,0.12,1.4), Vector3(-7.0,floor_y+0.9,-4.5), wood, false)
			INTERIOR_PROPS.add_piece(building, Vector3(4.0,0.12,1.4), Vector3(7.0,floor_y+0.9,-4.5), wood, false)
	_add_interior_finishings(building, kind, width, depth, height, floor_y)


func _add_interior_finishings(building: StaticBody3D, kind: String, width: float, depth: float, height: float, floor_y: float) -> void:
	DECOR.dress_room(building, width, depth, floor_y, Color(0.25, 0.36, 0.48), kind in ["cafe", "player_home", "university", "bank"])
	# Common architectural finish: layered floor, wall trim, art, ceiling fixtures,
	# warm/cool lighting and plants. Venue-specific furniture is added below.
	var floor_trim := StandardMaterial3D.new()
	floor_trim.albedo_color = Color(0.22, 0.25, 0.27)
	floor_trim.roughness = 0.72
	var rug_material := StandardMaterial3D.new()
	rug_material.albedo_color = Color(0.12, 0.25, 0.28) if kind in ["bank", "office", "hospital", "university"] else Color(0.34, 0.18, 0.12)
	rug_material.roughness = 0.94
	INTERIOR_PROPS.add_piece(building, Vector3(minf(width - 2.0, 8.0), 0.045, minf(depth - 2.0, 4.5)), Vector3(0.0, floor_y + 0.02, 1.0), rug_material, false)
	INTERIOR_PROPS.add_piece(building, Vector3(width - 0.8, 0.12, 0.12), Vector3(0, -height * 0.5 + 0.52, -depth * 0.5 + 0.28), floor_trim, false)

	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.72, 0.55, 0.27)
	brass.metallic = 0.72
	brass.roughness = 0.28
	var art_material := StandardMaterial3D.new()
	art_material.albedo_color = Color(0.08, 0.24, 0.31)
	var light_material := StandardMaterial3D.new()
	light_material.albedo_color = Color(1.0, 0.82, 0.55)
	light_material.emission_enabled = true
	light_material.emission = Color(0.7, 0.43, 0.18)
	for art_x in [-width * 0.24, width * 0.24]:
		INTERIOR_PROPS.add_piece(building, Vector3(2.0, 1.35, 0.12), Vector3(art_x, 1.1, -depth * 0.5 + 0.32), brass, false)
		INTERIOR_PROPS.add_piece(building, Vector3(1.72, 1.08, 0.08), Vector3(art_x, 1.1, -depth * 0.5 + 0.24), art_material, false)
	for lamp_x in [-width * 0.25, width * 0.25]:
		INTERIOR_PROPS.add_piece(building, Vector3(1.15, 0.10, 0.78), Vector3(lamp_x, height * 0.5 - 0.42, 0.0), light_material, false)
		var light := OmniLight3D.new()
		light.position = Vector3(lamp_x, height * 0.5 - 0.85, 0.0)
		light.light_color = Color(1.0, 0.84, 0.66) if kind not in ["hospital", "prison"] else Color(0.76, 0.88, 1.0)
		light.light_energy = 0.8
		light.omni_range = 10.0
		building.add_child(light)

	# Decorative indoor plants, with no collision so they never obstruct navigation.
	for plant_x in [-width * 0.5 + 1.25, width * 0.5 - 1.25]:
		var pot := MeshInstance3D.new()
		var pot_mesh := CylinderMesh.new()
		pot_mesh.top_radius = 0.34
		pot_mesh.bottom_radius = 0.27
		pot_mesh.height = 0.62
		pot.mesh = pot_mesh
		var pot_material := StandardMaterial3D.new()
		pot_material.albedo_color = Color(0.22, 0.16, 0.12)
		pot.material_override = pot_material
		pot.position = Vector3(plant_x, floor_y + 0.31, -depth * 0.5 + 1.35)
		building.add_child(pot)
		var leaves := MeshInstance3D.new()
		var leaves_mesh := SphereMesh.new()
		leaves_mesh.radius = 0.62
		leaves_mesh.height = 1.42
		leaves.mesh = leaves_mesh
		var leaf_material := StandardMaterial3D.new()
		leaf_material.albedo_color = Color(0.12, 0.32, 0.17)
		leaves.material_override = leaf_material
		leaves.position = Vector3(plant_x, floor_y + 0.72, -depth * 0.5 + 1.35)
		building.add_child(leaves)

	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.28, 0.16, 0.095)
	wood.roughness = 0.62
	var upholstery := StandardMaterial3D.new()
	upholstery.albedo_color = Color(0.12, 0.28, 0.34) if kind != "hospital" else Color(0.68, 0.78, 0.8)
	upholstery.roughness = 0.9
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.18, 0.21, 0.23)
	metal.metallic = 0.68
	metal.roughness = 0.3
	var screen := StandardMaterial3D.new()
	screen.albedo_color = Color(0.035, 0.18, 0.2)
	screen.emission_enabled = true
	screen.emission = Color(0.02, 0.12, 0.13)

	match kind:
		"bank":
			INTERIOR_PROPS.add_desk(building, Vector3(0, floor_y, -4.1), 8.0, wood, metal)
			for x in [-2.4, 0.0, 2.4]:
				INTERIOR_PROPS.add_monitor(building, Vector3(x, floor_y + 1.0, -4.0), screen, metal)
			for x in [-4.0, -1.4, 1.4, 4.0]:
				INTERIOR_PROPS.add_chair(building, Vector3(x, floor_y, 1.8), upholstery, metal)
			for x in [-3.2, 3.2]:
				INTERIOR_PROPS.add_piece(building, Vector3(0.10, 0.9, 0.10), Vector3(x, floor_y + 0.45, -0.4), brass, false)
				INTERIOR_PROPS.add_piece(building, Vector3(0.10, 0.9, 0.10), Vector3(x, floor_y + 0.45, 1.0), brass, false)
				INTERIOR_PROPS.add_piece(building, Vector3(0.10, 0.06, 1.5), Vector3(x, floor_y + 0.9, 0.3), brass, false)
			INTERIOR_PROPS.add_label(building, "CUSTOMER SERVICE", Vector3(0, 2.5, -depth * 0.5 + 0.55), Color(0.96, 0.82, 0.5))
		"hospital":
			INTERIOR_PROPS.add_desk(building, Vector3(0, floor_y, -4.0), 7.0, upholstery, metal)
			INTERIOR_PROPS.add_monitor(building, Vector3(-1.6, floor_y + 1.0, -3.9), screen, metal)
			INTERIOR_PROPS.add_monitor(building, Vector3(1.4, floor_y + 1.0, -3.9), screen, metal)
			for x in [-4.5, -1.5, 1.5, 4.5]:
				INTERIOR_PROPS.add_chair(building, Vector3(x, floor_y, 1.5), upholstery, metal)
			for x in [-3.0, 3.0]:
				INTERIOR_PROPS.add_piece(building, Vector3(0.07, 1.6, 0.07), Vector3(x + 1.25, floor_y + 0.8, -1.6), metal, false)
				INTERIOR_PROPS.add_piece(building, Vector3(1.2, 0.06, 0.06), Vector3(x + 1.25, floor_y + 1.55, -1.6), upholstery, false)
				INTERIOR_PROPS.add_piece(building, Vector3(0.65, 0.9, 0.55), Vector3(x - 1.35, floor_y + 0.48, -1.2), metal, false)
			INTERIOR_PROPS.add_label(building, "RECEPTION  •  PATIENT SERVICES", Vector3(0, 2.3, -depth * 0.5 + 0.55), Color(0.65, 0.9, 0.96))
		"market":
			INTERIOR_PROPS.add_desk(building, Vector3(0, floor_y, -4.0), 6.0, wood, metal)
			for shelf_x in [-5.0, -1.7, 1.7, 5.0]:
				for shelf_y in [0.75, 1.55]:
					for product_z in [-3.2, -2.0, -0.8]:
						INTERIOR_PROPS.add_piece(building, Vector3(0.52, 0.42, 0.48), Vector3(shelf_x, floor_y + shelf_y, product_z), upholstery if int(absf(shelf_x * 10.0 + product_z * 10.0)) % 2 == 0 else wood, false)
				INTERIOR_PROPS.add_piece(building, Vector3(0.8, 0.12, 0.7), Vector3(shelf_x, floor_y + 0.45, 2.5), wood, false)
			INTERIOR_PROPS.add_monitor(building, Vector3(0, floor_y + 1.0, -3.8), screen, metal)
			INTERIOR_PROPS.add_label(building, "RIVERSIDE FRESH MARKET", Vector3(0, 2.1, -depth * 0.5 + 0.55), Color(0.95, 0.8, 0.45))
		"cafe":
			INTERIOR_PROPS.add_desk(building, Vector3(0, floor_y, -4.3), 6.5, wood, metal)
			for x in [-3.8, 0.0, 3.8]:
				INTERIOR_PROPS.add_monitor(building, Vector3(x * 0.42, floor_y + 1.0, -4.2), screen, metal)
				INTERIOR_PROPS.add_chair(building, Vector3(x, floor_y, 1.0), upholstery, metal)
				INTERIOR_PROPS.add_chair(building, Vector3(x, floor_y, 3.1), upholstery, metal)
				INTERIOR_PROPS.add_piece(building, Vector3(1.55, 0.14, 1.25), Vector3(x, floor_y + 0.95, 2.05), wood, true)
				INTERIOR_PROPS.add_piece(building, Vector3(0.12, 0.9, 0.12), Vector3(x - 0.55, floor_y + 0.45, 2.05), metal, true)
				INTERIOR_PROPS.add_piece(building, Vector3(0.12, 0.9, 0.12), Vector3(x + 0.55, floor_y + 0.45, 2.05), metal, true)
				INTERIOR_PROPS.add_piece(building, Vector3(0.12, 0.9, 0.12), Vector3(x, floor_y + 0.45, 1.6), metal, true)
				INTERIOR_PROPS.add_piece(building, Vector3(0.12, 0.9, 0.12), Vector3(x, floor_y + 0.45, 2.5), metal, true)
			INTERIOR_PROPS.add_label(building, "COFFEE  •  FRESH FOOD", Vector3(0, 2.2, -depth * 0.5 + 0.55), Color(0.95, 0.78, 0.54))
		"office":
			for x in [-3.5, 3.5]:
				INTERIOR_PROPS.add_desk(building, Vector3(x, floor_y, -2.4), 3.2, wood, metal)
				INTERIOR_PROPS.add_monitor(building, Vector3(x, floor_y + 1.0, -2.2), screen, metal)
				INTERIOR_PROPS.add_chair(building, Vector3(x, floor_y, 0.2), upholstery, metal)
				INTERIOR_PROPS.add_piece(building, Vector3(1.0, 1.8, 0.45), Vector3(x - 1.0, floor_y + 0.9, -4.5), wood, false)
				for shelf in range(3):
					INTERIOR_PROPS.add_piece(building, Vector3(0.88, 0.12, 0.42), Vector3(x - 1.0, floor_y + 0.5 + float(shelf) * 0.55, -4.25), brass, false)
		"university":
			for row in range(2):
				for col in range(3):
					var x := -5.0 + float(col) * 5.0
					var z := -2.2 + float(row) * 3.4
					INTERIOR_PROPS.add_piece(building, Vector3(2.5, 0.14, 1.05), Vector3(x, floor_y + 0.92, z), wood, true)
					INTERIOR_PROPS.add_chair(building, Vector3(x, floor_y, z + 0.95), upholstery, metal)
			INTERIOR_PROPS.add_piece(building, Vector3(7.0, 1.6, 0.22), Vector3(0, floor_y + 2.2, -5.8), art_material, false)
			INTERIOR_PROPS.add_label(building, "CITY UNIVERSITY  •  LEARNING CENTRE", Vector3(0, 2.5, -depth * 0.5 + 0.55), Color(0.96, 0.82, 0.5))
		"dealership":
			INTERIOR_PROPS.add_desk(building, Vector3(-7.0, floor_y, -5.1), 4.0, wood, metal)
			INTERIOR_PROPS.add_desk(building, Vector3(7.0, floor_y, -5.1), 4.0, wood, metal)
			for x in [-7.0, 7.0]:
				INTERIOR_PROPS.add_chair(building, Vector3(x, floor_y, -3.0), upholstery, metal)
				INTERIOR_PROPS.add_monitor(building, Vector3(x, floor_y + 1.0, -5.0), screen, metal)
			INTERIOR_PROPS.add_label(building, "INFINITY MOTORS  •  SALES & FINANCE", Vector3(0, 2.6, -depth * 0.5 + 0.55), Color(1.0, 0.82, 0.42))
		"weapons":
			INTERIOR_PROPS.add_piece(building, Vector3(12.0, 0.95, 1.1), Vector3(0, floor_y + 0.48, 2.7), wood, true)
			for x in [-4.0, 0.0, 4.0]:
				INTERIOR_PROPS.add_piece(building, Vector3(3.0, 0.10, 1.2), Vector3(x, floor_y + 1.2, -4.6), metal, false)
				INTERIOR_PROPS.add_piece(building, Vector3(3.0, 0.10, 1.2), Vector3(x, floor_y + 2.1, -4.6), metal, false)
			INTERIOR_PROPS.add_label(building, "INFINITY ARMORY  •  CUSTOMER COUNTER", Vector3(0, 2.6, -depth * 0.5 + 0.55), Color(0.55, 0.9, 0.92))
		"player_home":
			INTERIOR_PROPS.add_piece(building, Vector3(2.2, 0.12, 1.4), Vector3(-0.4, floor_y + 0.9, 2.5), wood, true)
			for x in [-2.5, 2.5]:
				INTERIOR_PROPS.add_chair(building, Vector3(x, floor_y, 2.5), upholstery, wood)
			INTERIOR_PROPS.add_piece(building, Vector3(0.45, 1.5, 0.45), Vector3(6.3, floor_y + 0.75, 2.8), wood, true)
			INTERIOR_PROPS.add_piece(building, Vector3(0.8, 0.08, 0.65), Vector3(6.3, floor_y + 1.55, 2.8), brass, false)
		_:
			INTERIOR_PROPS.add_chair(building, Vector3(-2.5, floor_y, 1.6), upholstery, metal)
			INTERIOR_PROPS.add_chair(building, Vector3(2.5, floor_y, 1.6), upholstery, metal)


func _add_premium_storefront(building: StaticBody3D, kind: String, width: float, height: float, depth: float) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12,0.35,0.43,0.42) if kind == "dealership" else Color(0.12,0.28,0.35,0.48)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.25
	glass.roughness = 0.18
	# Street-facing display glazing and slim architectural mullions.
	for pane_x in [-width*0.32,-width*0.16,width*0.16,width*0.32]:
		INTERIOR_PROPS.add_piece(building, Vector3(width*0.13,height*0.62,0.12), Vector3(pane_x,-height*0.02,depth*0.5+0.12), glass, false)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.86,0.65,0.25) if kind == "dealership" else Color(0.12,0.78,0.72)
	trim.emission_enabled = true
	trim.emission = trim.albedo_color * 0.22
	INTERIOR_PROPS.add_piece(building, Vector3(width+0.6,0.24,0.32), Vector3(0,height*0.5-0.25,depth*0.5+0.2), trim, false)
	var awning := MeshInstance3D.new()
	var awning_mesh := Shapes.box(Vector3(width+0.4,0.22,1.0))
	awning.mesh = awning_mesh
	awning.material_override = trim
	awning.position = Vector3(0,height*0.5-1.7,depth*0.5+0.42)
	building.add_child(awning)
	var sign := Label3D.new()
	sign.text = "INFINITY ARMORY" if kind == "weapons" else "INFINITY MOTORS  •  SHOWROOM"
	sign.font_size = 30 if kind == "dealership" else 26
	sign.position = Vector3(0,height*0.5-0.9,depth*0.5+0.42)
	sign.modulate = Color(0.48,0.96,0.88) if kind == "weapons" else Color(1.0,0.82,0.42)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	building.add_child(sign)
	for side in [-1.0,1.0]:
		var planter := MeshInstance3D.new()
		var pot := CylinderMesh.new()
		pot.top_radius = 0.55
		pot.bottom_radius = 0.48
		pot.height = 0.75
		planter.mesh = pot
		var pot_material := StandardMaterial3D.new()
		pot_material.albedo_color = Color(0.16,0.18,0.2)
		planter.material_override = pot_material
		planter.position = Vector3(side*(width*0.5+1.1),-height*0.5+0.38,depth*0.5+0.8)
		building.add_child(planter)

func _add_showroom_vehicle(parent: Node3D, origin: Vector3, body_color: Color) -> void:
	var vehicle := Node3D.new()
	vehicle.name = "ShowroomVehicle"
	vehicle.position = origin
	parent.add_child(vehicle)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = body_color
	paint.metallic = 0.55
	paint.roughness = 0.24
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.055,0.12,0.16)
	glass.metallic = 0.25
	glass.roughness = 0.12
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.025,0.03,0.035)
	VehicleVisuals.add_vehicle_shell(vehicle, paint, glass, 2.15, 4.25, "sedan")
	for x in [-1.12,1.12]:
		for z in [-1.35,1.35]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.42
			wheel_mesh.bottom_radius = 0.42
			wheel_mesh.height = 0.28
			wheel.mesh = wheel_mesh
			wheel.material_override = rubber
			wheel.rotation.z = PI*0.5
			wheel.position = Vector3(x,0.48,z)
			vehicle.add_child(wheel)
	var headlamp := StandardMaterial3D.new()
	headlamp.albedo_color = Color(0.92,0.95,0.88)
	headlamp.emission_enabled = true
	headlamp.emission = Color(0.7,0.75,0.65)
	for x in [-0.72,0.72]:
		var lamp := MeshInstance3D.new()
		var lamp_mesh := Shapes.box(Vector3(0.42,0.18,0.08))
		lamp.mesh = lamp_mesh
		lamp.material_override = headlamp
		lamp.position = Vector3(x,0.88,2.16)
		vehicle.add_child(lamp)
	VehicleVisuals.add_exterior_details(vehicle, 2.15, 4.25)
	# Showroom stock matches the street cars once the shared body is available.
	GameZoneAssets.assets_updated.connect(func(): _restyle_showroom_vehicle(vehicle))
	_restyle_showroom_vehicle.call_deferred(vehicle)


func _restyle_showroom_vehicle(vehicle: Node3D) -> void:
	if is_instance_valid(vehicle) and not vehicle.has_meta("restyled") and VehicleStyle.apply(vehicle, VehicleStyle.TRAFFIC_STYLES[absi(roundi(vehicle.global_position.x + vehicle.global_position.z * 3.0)) % 9]):
		vehicle.set_meta("restyled", true)

func _create_open_landmark(location: Dictionary, centre: Vector2, kind: String) -> void:
	var landmark := Node3D.new()
	landmark.name = "Landmark_" + str(location.id)
	landmark.position = Vector3(centre.x, 0.0, centre.y)
	landmark.add_to_group("city_locations")
	add_child(landmark)
	if kind == "plaza":
		var platform := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 7.0
		disc.bottom_radius = 7.0
		# The plaza is the great crossing itself: paving set flush in the road.
		disc.height = 0.012
		platform.mesh = disc
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color(0.48, 0.51, 0.49)
		platform.material_override = stone
		platform.position.y = 0.045
		landmark.add_child(platform)
	else:
		for i in range(5):
			var tree := MeshInstance3D.new()
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.22
			trunk.bottom_radius = 0.32
			trunk.height = 2.2
			tree.mesh = trunk
			var bark := StandardMaterial3D.new()
			bark.albedo_color = Color(0.3, 0.19, 0.12)
			tree.material_override = bark
			tree.position = Vector3(float(i - 2) * 3.0, 1.1, 0.0)
			landmark.add_child(tree)
			var crown := MeshInstance3D.new()
			var foliage := SphereMesh.new()
			foliage.radius = 1.7
			foliage.height = 3.2
			crown.mesh = foliage
			var green := StandardMaterial3D.new()
			green.albedo_color = Color(0.16, 0.38, 0.2)
			crown.material_override = green
			crown.position = tree.position + Vector3(0, 1.8, 0)
			landmark.add_child(crown)
	_create_location_entrance(location)

func _create_location_entrance(location: Dictionary) -> void:
	var target: Vector2 = location.position
	var entrance := Area3D.new()
	entrance.name = "Entrance_" + str(location.id)
	entrance.position = Vector3(target.x, 0.0, target.y)
	entrance.add_to_group("city_location_entrances")
	var trigger := CollisionShape3D.new()
	var trigger_shape := SphereShape3D.new()
	trigger_shape.radius = 2.8
	trigger.shape = trigger_shape
	trigger.position.y = 1.0
	entrance.add_child(trigger)
	entrance.body_entered.connect(_on_city_location_entered.bind(location))
	add_child(entrance)

	var marker := MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 1.0
	ring.bottom_radius = 1.0
	ring.height = 0.08
	marker.mesh = ring
	var marker_material := StandardMaterial3D.new()
	marker_material.albedo_color = Color(0.18, 0.78, 0.72)
	marker_material.emission_enabled = true
	marker_material.emission = Color(0.05, 0.35, 0.3)
	marker.material_override = marker_material
	marker.position = Vector3(target.x, 0.12, target.y)
	add_child(marker)

func _on_city_location_entered(body: Node3D, location: Dictionary) -> void:
	if body == GameState.player:
		GameState.set_notice("Entrance: %s. Tap the action button to enter." % str(location.name))

func _enter_destination_building(location: Dictionary) -> void:
	AudioManager.play_door()
	var kind := str(location.get("building_type", ""))
	if kind in ["plaza", "park", "atm"]:
		GameState.interact_with_location(str(location.id))
		return
	var centre: Vector2 = location.get("building_position", location.get("position", Vector2.ZERO))
	var inside_x := centre.x - 2.5 if centre.x > 0.0 else centre.x + 2.5
	if is_zero_approx(centre.x):
		inside_x = 2.5
	current_building_id = str(location.id)
	GameState.player_inside_home = kind == "player_home"
	current_building_exit = Vector3(location.position.x, 0.2, location.position.y)
	if kind in ["home", "player_home"]:
		var interior_spawn := _create_home_interior(str(location.get("name", "Home")))
		if is_instance_valid(GameState.player):
			GameState.player.global_position = interior_spawn
	else:
		if is_instance_valid(GameState.player):
			GameState.player.global_position = Vector3(inside_x, 0.2, centre.y)
	if is_instance_valid(GameState.player) and GameState.player is CharacterBody3D:
		(GameState.player as CharacterBody3D).velocity = Vector3.ZERO
	if is_instance_valid(GameState.player):
		GameState.player.call("face_direction", Vector3(0.0, 0.0, -1.0))
	AudioManager.set_interior_audio(true, kind)
	GameState.interact_with_location(current_building_id)
	GameState.set_notice("Inside %s. Explore the furnished interior; use INTERACT to leave." % str(location.name))

func _exit_destination_building() -> void:
	AudioManager.play_door()
	AudioManager.set_interior_audio(false)
	if is_instance_valid(GameState.player):
		GameState.player.global_position = current_building_exit
		if GameState.player is CharacterBody3D:
			(GameState.player as CharacterBody3D).velocity = Vector3.ZERO
	var exited_id := current_building_id
	# Step out looking away from the door so "forward" walks into the street.
	if is_instance_valid(GameState.player):
		var outward := Vector3(0.0, 0.0, 1.0)
		for location in MAP_SCRIPT.LOCATIONS:
			if str(location.id) == exited_id:
				var centre: Vector2 = location.get("building_position", location.position)
				var away: Vector2 = (location.position as Vector2) - centre
				if away.length() > 0.5:
					outward = Vector3(away.x, 0.0, away.y).normalized()
		GameState.player.call("face_direction", outward)
	current_building_id = ""
	GameState.player_inside_home = false
	if is_instance_valid(current_home_interior):
		current_home_interior.queue_free()
		current_home_interior = null
	GameState.set_notice("You left %s." % exited_id.replace("_", " ").capitalize())

func _create_player() -> void:
	var player := PLAYER_SCENE.instantiate()
	player.position = Vector3(0, 0.2, 9)
	if GameState.resume_position is Vector3:
		player.position = GameState.resume_position + Vector3(0, 0.2, 0)
		GameState.resume_position = null
	add_child(player)
	GameState.set_player(player)

func _spawn_released_npcs() -> void:
	for record in GameState.take_released_npcs():
		_spawn_released_npc_record(record)
	# Rebuild recruited companions from the save file after a game restart; keep their saved release position.
	for recruit in GameState.npc_crew:
		var recruit_id := str(recruit.get("id", ""))
		var already_spawned := false
		for resident in get_tree().get_nodes_in_group("talkable_npcs"):
			if str(resident.get("npc_id")) == recruit_id:
				already_spawned = true
				break
		if not already_spawned:
			_spawn_released_npc_record(recruit)

func _spawn_released_npc_record(record: Dictionary) -> void:
	var restored_position: Vector3 = record.get("position", PrisonComplex.RELEASE_POINT)
	var npc_id := str(record.get("id", "released_resident"))
	var npc_name := str(record.get("name", "Former inmate"))
	var asset_id := str(record.get("asset", "casual-woman"))
	_add_npc(npc_id, npc_name, restored_position, Color.WHITE)
	var restored: Node = null
	for resident in get_tree().get_nodes_in_group("talkable_npcs"):
		if str(resident.get("npc_id")) == npc_id:
			restored = resident
			break
	if is_instance_valid(restored):
		restored.set("character_asset_id", asset_id)
		restored.set("is_companion", bool(record.get("companion", false)))
		restored.set("model_load_attempted", false)
	if bool(record.get("companion", false)):
		GameState.set_notice("%s has been released and recruited to your crew. They are following you." % npc_name)
	else:
		GameState.set_notice("%s has been released from City Correctional Facility and returned to the city." % npc_name)

# Runs once everything is standing. See SceneryBatcher.
func _bake_scenery() -> void:
	var world := find_child("World", true, false)
	var containers: Array = world.settlements.values() if world != null else []
	var gates := find_child("PrisonGates", true, false)
	if gates != null:
		gates.add_to_group("no_batch")
	if is_instance_valid(objective_marker):
		objective_marker.add_to_group("no_batch")
	await SceneryBatcher.bake_scenery(self, containers)
	BootLog.mark("scenery joined")
	ready_to_play.emit()


func _setup_navigation_world() -> void:
	# Bake from the real static collision geometry so walls and building footprints
	# become non-walkable areas. Keep the bake bounded to this compact city block.
	navigation_region = NavigationRegion3D.new()
	navigation_region.name = "WorldNavigationRegion"
	var nav_mesh := NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	# Car barriers are not walls to people on foot.
	nav_mesh.geometry_collision_mask = 0xFFFFFFFF & ~BuildingBlocks.LAYER
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_mesh.agent_radius = 0.5
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_max_climb = 0.25
	nav_mesh.agent_max_slope = 38.0
	nav_mesh.cell_size = 0.5
	# Match the default NavigationServer map height to avoid rasterization mismatch warnings.
	nav_mesh.cell_height = 0.25
	nav_mesh.filter_walkable_low_height_spans = true
	navigation_region.navigation_mesh = nav_mesh
	add_child(navigation_region)

	# NavigationRegion3D bakes its own descendants. Move the already-built world
	# geometry under it without changing local transforms (both parents are identity).
	var world_children := get_children()
	for child in world_children:
		# The roaming cars stay outside: they are not walls, and the ones waiting
		# below ground would shift the whole walking mesh.
		if child == navigation_region or child.name == "RoadFlow":
			continue
		remove_child(child)
		navigation_region.add_child(child)

	navigation_region.bake_finished.connect(_on_navigation_bake_finished)
	navigation_region.bake_navigation_mesh(true)

func _on_navigation_bake_finished() -> void:
	# Let the NavigationServer synchronize the freshly baked map before agents query it.
	await get_tree().physics_frame
	var baked_mesh: NavigationMesh = navigation_region.navigation_mesh
	while _building:
		await get_tree().process_frame
	if _npcs_created:
		return
	_npcs_created = true
	BootLog.mark("walking paths ready")
	if baked_mesh == null or baked_mesh.get_polygon_count() == 0:
		GameState.set_notice("City navigation could not be built. Residents are present but pedestrian movement is paused.")
		_create_npcs()
		return
	navigation_ready = true
	_create_npcs()

func _create_npcs() -> void:
	_add_npc("maya", "Maya", Vector3(5, 0, 9), Color(0.82, 0.36, 0.52))
	_add_npc("stranger_1", "Daniel", Vector3(-8, 0, 7), Color(0.25, 0.58, 0.82))
	_add_npc("stranger_2", "Amina", Vector3(-76, 0, -45), Color(0.72, 0.62, 0.28))
	_add_npc("stranger_3", "David", Vector3(-80, 0, 21), Color(0.36, 0.72, 0.48))
	_add_npc("stranger_4", "Sarah", Vector3(82, 0, -7), Color(0.76, 0.42, 0.64))
	_add_npc("stranger_5", "Ibrahim", Vector3(82, 0, 49), Color(0.34, 0.58, 0.74))
	_add_npc("stranger_6", "Grace", Vector3(52, 0, 83), Color(0.68, 0.54, 0.3))
	_add_npc("stranger_7", "Leo", Vector3(-8, 0, -73), Color(0.42, 0.68, 0.48))
	_add_npc("brad", "Brad", Vector3(3, 0, 13), Color(0.22, 0.52, 0.88))
	_add_npc("resident_01", "Chika", Vector3(-78, 0, 17), Color.WHITE, false, "woman-summer-dress")
	_add_npc("resident_02", "Yusuf", Vector3(78, 0, -7), Color.WHITE, false, "man-hoodie")
	_add_npc("resident_03", "Tunde", Vector3(48, 0, 83), Color.WHITE, false, "man-flannel-shirt")
	_add_npc("resident_04", "Zara", Vector3(-12, 0, -73), Color.WHITE, false, "woman-denim-jacket")
	_add_npc("resident_05", "Samuel", Vector3(-76, 0, 19), Color.WHITE, false, "man-with-backpack")
	_add_npc("resident_06", "Fatima", Vector3(80, 0, -7), Color.WHITE, false, "woman-puffer-jacket")
	_add_npc("resident_07", "Kemi", Vector3(-76, 0, 47), Color.WHITE, false, "woman-tracksuit")
	_add_npc("resident_08", "Emeka", Vector3(80, 0, 49), Color.WHITE, false, "man-shorts-cap")
	_add_npc("resident_09", "Aisha", Vector3(50, 0, 83), Color.WHITE, false, "woman-dungarees")
	_add_npc("resident_10", "Peter", Vector3(-10, 0, -73), Color.WHITE, false, "man-polo-shirt")
	_add_npc("resident_11", "Hauwa", Vector3(80, 0, 45), Color.WHITE, false, "woman-oversized-sweater")
	_add_npc("resident_12", "Kunle", Vector3(-80, 0, 47), Color.WHITE, false, "older-man-cardigan")
	var resident_profiles := {
		"stranger_2": {"home":Vector3(-78,0,47),"work":Vector3(-70,0,-45),"leisure":Vector3(-30,0,60),"job":"Hospital doctor","owns_vehicle":false,"relationship":"Single","goal":"Become a senior consultant"},
		"stranger_3": {"home":Vector3(-78,0,17),"work":Vector3(30,0,30),"leisure":Vector3(0,0,0),"job":"Construction worker","owns_vehicle":false,"relationship":"Married","goal":"Build a family home"},
		"stranger_4": {"home":Vector3(78,0,-7),"work":Vector3(48,0,-48),"leisure":Vector3(30,0,-30),"job":"Bank teller","owns_vehicle":false,"relationship":"Single","goal":"Save for a postgraduate course"},
		"stranger_5": {"home":Vector3(78,0,47),"work":Vector3(72,0,42),"leisure":Vector3(30,0,30),"job":"Logistics planner","owns_vehicle":false,"relationship":"Married","goal":"Start a family business"},
		"stranger_6": {"home":Vector3(48,0,83),"work":Vector3(0,0,0),"leisure":Vector3(45,0,64),"job":"Cafe barista","owns_vehicle":false,"relationship":"In a relationship","goal":"Open a coffee shop"},
		"stranger_7": {"home":Vector3(-12,0,-73),"work":Vector3(-60,0,3),"leisure":Vector3(-30,0,30),"job":"Security officer","owns_vehicle":false,"relationship":"Single","goal":"Buy a home of his own"},
		"resident_01": {"home":Vector3(-78,0,17),"work":Vector3(-60,0,3),"leisure":Vector3(-30,0,0),"job":"Market shop assistant","owns_vehicle":false,"relationship":"Married","goal":"Save for a family home"},
		"resident_02": {"home":Vector3(78,0,-7),"work":Vector3(48,0,-48),"leisure":Vector3(30,0,-30),"job":"Bank accountant","owns_vehicle":true,"relationship":"Single","goal":"Earn a promotion"},
		"resident_03": {"home":Vector3(48,0,83),"work":Vector3(72,0,42),"leisure":Vector3(30,0,30),"job":"Courier driver","owns_vehicle":true,"relationship":"Engaged","goal":"Start a delivery business"},
		"resident_04": {"home":Vector3(-12,0,-73),"work":Vector3(-70,0,-45),"leisure":Vector3(-30,0,-30),"job":"Hospital nurse","owns_vehicle":true,"relationship":"Single","goal":"Finish professional training"},
		"resident_05": {"home":Vector3(-78,0,17),"work":Vector3(-60,0,3),"leisure":Vector3(-30,0,30),"job":"Market wholesaler","owns_vehicle":false,"relationship":"Married","goal":"Expand the family shop"},
		"resident_06": {"home":Vector3(78,0,-7),"work":Vector3(48,0,-48),"leisure":Vector3(30,0,-30),"job":"Bank customer adviser","owns_vehicle":false,"relationship":"Married","goal":"Buy an apartment"},
		"resident_07": {"home":Vector3(-78,0,47),"work":Vector3(-30,0,70),"leisure":Vector3(0,0,60),"job":"University lecturer","owns_vehicle":false,"relationship":"Single","goal":"Publish a research paper"},
		"resident_08": {"home":Vector3(78,0,47),"work":Vector3(72,0,42),"leisure":Vector3(0,0,-30),"job":"Logistics supervisor","owns_vehicle":false,"relationship":"Married","goal":"Spend more time with family"},
		"resident_09": {"home":Vector3(48,0,83),"work":Vector3(-70,0,-45),"leisure":Vector3(30,0,30),"job":"Clinic receptionist","owns_vehicle":false,"relationship":"Single","goal":"Save for a vehicle"},
		"resident_10": {"home":Vector3(-12,0,-73),"work":Vector3(72,0,42),"leisure":Vector3(-30,0,0),"job":"Taxi fleet mechanic","owns_vehicle":false,"relationship":"Married","goal":"Open a repair garage"},
		"resident_11": {"home":Vector3(78,0,47),"work":Vector3(0,0,0),"leisure":Vector3(30,0,30),"job":"Cafe manager","owns_vehicle":false,"relationship":"In a relationship","goal":"Open a second cafe"},
		"resident_12": {"home":Vector3(-78,0,47),"work":Vector3(-60,0,3),"leisure":Vector3(-30,0,30),"job":"Security officer","owns_vehicle":true,"relationship":"Married","goal":"Build a secure future"}
	}
	var resident_personal_lives := {
		"stranger_2":{"home_name":"University Staff Housing","family":"single and regularly checks on her grandmother","leisure_activity":"walking through the riverside park"},
		"stranger_3":{"home_name":"West Market Apartments","family":"married and raising a young son","leisure_activity":"watching football with neighbours"},
		"stranger_4":{"home_name":"Financial Quarter Flats","family":"single and close to her older brother","leisure_activity":"reading at a quiet cafe"},
		"stranger_5":{"home_name":"Central District Apartments","family":"married and supporting his parents","leisure_activity":"playing basketball with friends"},
		"stranger_6":{"home_name":"Riverside Family House","family":"lives with her partner","leisure_activity":"trying new food places"},
		"stranger_7":{"home_name":"Old Town Terrace","family":"single and saving to move closer to work","leisure_activity":"playing chess at the community centre"},
		"resident_01":{"home_name":"West Market Apartments","family":"lives with her husband and young daughter","leisure_activity":"taking her daughter to the park"},
		"resident_02":{"home_name":"Financial Quarter Flats","family":"single and saving for his own place","leisure_activity":"meeting friends at the cafe"},
		"resident_03":{"home_name":"Riverside Family House","family":"engaged and helping to support his parents","leisure_activity":"playing football with friends"},
		"resident_04":{"home_name":"Old Town Terrace","family":"single and close to her younger sister","leisure_activity":"visiting the riverside walkway"},
		"resident_05":{"home_name":"West Market Apartments","family":"lives with his wife and son","leisure_activity":"watching local football"},
		"resident_06":{"home_name":"Financial Quarter Flats","family":"married with one child","leisure_activity":"shopping with her family"},
		"resident_07":{"home_name":"University Staff Housing","family":"single and regularly visits her parents","leisure_activity":"reading at the city park"},
		"resident_08":{"home_name":"Central District Apartments","family":"married and raising two children","leisure_activity":"having dinner with his family"},
		"resident_09":{"home_name":"Riverside Family House","family":"single and supporting her mother","leisure_activity":"meeting friends after work"},
		"resident_10":{"home_name":"Old Town Terrace","family":"married and sharing a home with his wife","leisure_activity":"working on cars at a friend's garage"},
		"resident_11":{"home_name":"Central District Apartments","family":"lives with her partner","leisure_activity":"trying new restaurants"},
		"resident_12":{"home_name":"University Staff Housing","family":"married and lives close to his parents","leisure_activity":"playing chess with neighbours"}
	}
	for profile_id in resident_personal_lives:
		resident_profiles[profile_id].merge(resident_personal_lives[profile_id], true)
	var resident_shifts := {
		"stranger_2":{"work_start":7,"work_end":16},
		"stranger_3":{"work_start":7,"work_end":17},
		"stranger_4":{"work_start":8,"work_end":17},
		"stranger_5":{"work_start":8,"work_end":18},
		"stranger_6":{"work_start":10,"work_end":18},
		"stranger_7":{"work_start":9,"work_end":17},
		"resident_01":{"work_start":8,"work_end":16},
		"resident_02":{"work_start":8,"work_end":17},
		"resident_03":{"work_start":9,"work_end":18},
		"resident_04":{"work_start":7,"work_end":16},
		"resident_05":{"work_start":6,"work_end":15},
		"resident_06":{"work_start":9,"work_end":18},
		"resident_07":{"work_start":8,"work_end":16},
		"resident_08":{"work_start":7,"work_end":17},
		"resident_09":{"work_start":8,"work_end":16},
		"resident_10":{"work_start":9,"work_end":18},
		"resident_11":{"work_start":7,"work_end":16},
		"resident_12":{"work_start":8,"work_end":17}
	}
	for profile_id in resident_shifts:
		resident_profiles[profile_id].merge(resident_shifts[profile_id], true)
	for resident in get_tree().get_nodes_in_group("talkable_npcs"):
		var resident_id := str(resident.get("npc_id"))
		if resident_profiles.has(resident_id):
			resident.call("configure_daily_life", resident_profiles[resident_id])
			var tag := resident.get_node_or_null("Label3D") as Label3D
			if is_instance_valid(tag):
				tag.text = "%s\n%s" % [str(resident.get("npc_name")), str(resident_profiles[resident_id].job)]
	for commuter in get_tree().get_nodes_in_group("commuter_vehicles"):
		if is_instance_valid(commuter) and commuter.has_method("sync_resident_state"):
			commuter.call("sync_resident_state")
	_create_building_attendants()


func _create_building_attendants() -> void:
	# Staff are real talkable characters placed at the service side of each interior.
	var staff := [
		{"id":"attendant_bank","name":"Nadia","asset":"business-woman","location":"city_bank","role":"bank"},
		{"id":"attendant_hospital","name":"Nurse Amara","asset":"woman-oversized-sweater","location":"old_town_hospital","role":"hospital"},
		{"id":"attendant_market","name":"Samuel","asset":"casual-man","location":"riverside_market","role":"market"},
		{"id":"attendant_cafe","name":"Zara","asset":"runner-woman","location":"old_town_cafe","role":"cafe"},
		{"id":"attendant_dealership","name":"Michael","asset":"business-man","location":"car_dealership","role":"dealership"},
		{"id":"attendant_university","name":"Dr. Bello","asset":"older-man-cardigan","location":"university","role":"university"},
		{"id":"attendant_prison","name":"Officer James","asset":"soldier","location":"city_prison","role":"prison"}
	]
	for record in staff:
		var location: Dictionary = {}
		for candidate in MAP_SCRIPT.LOCATIONS:
			if str(candidate.id) == str(record.location):
				location = candidate
				break
		if location.is_empty():
			continue
		var centre: Vector2 = location.building_position
		var inside_x := centre.x - 2.5 if centre.x > 0.0 else centre.x + 2.5
		if is_zero_approx(centre.x):
			inside_x = 2.5
		var spawn := Vector3(inside_x, 0.2, centre.y - 2.0)
		if str(record.role) == "prison":
			spawn = PrisonComplex.OFFICER_POSITION
		_add_npc(str(record.id), str(record.name), spawn, Color.WHITE)
		for attendant in get_tree().get_nodes_in_group("talkable_npcs"):
			if str(attendant.get("npc_id")) == str(record.id):
				attendant.set("character_asset_id", str(record.asset))
				var old_model := attendant.get_node_or_null("HumanCharacter")
				if is_instance_valid(old_model):
					attendant.remove_child(old_model)
					old_model.queue_free()
				attendant.set("model_load_attempted", false)
				attendant.set("is_attendant", true)
				attendant.set("attendant_role", str(record.role))
				attendant.set("wander_radius", 0.0)
				break


func _update_brad_building_routine(delta: float) -> void:
	if not navigation_ready or GameState.active_protagonist_id == "brad" or GameState.is_in_prison:
		return
	brad_building_visit_timer -= delta
	if brad_building_visit_timer > 0.0:
		return
	brad_building_visit_timer = 95.0
	var brad: Node = null
	for candidate in get_tree().get_nodes_in_group("brad"):
		if is_instance_valid(candidate):
			brad = candidate
			break
	if not is_instance_valid(brad) or not brad.has_method("start_building_visit") or GameState.brad_meeting_active or GameState.brad_meeting_arrived:
		return
	var destinations := ["city_bank", "riverside_market", "old_town_cafe", "old_town_hospital", "university", "car_dealership"]
	var wanted_id: String = destinations[brad_building_visit_index % destinations.size()]
	brad_building_visit_index += 1
	for location in MAP_SCRIPT.LOCATIONS:
		if str(location.id) != wanted_id:
			continue
		var centre: Vector2 = location.building_position
		var entrance: Vector3 = Vector3(location.position.x, 0.2, location.position.y)
		var inside_x := centre.x - 2.5 if centre.x > 0.0 else centre.x + 2.5
		var interior := Vector3(inside_x, 0.2, centre.y + 1.5)
		if is_zero_approx(centre.x):
			interior.x = 2.5
		brad.call("start_building_visit", entrance, interior)
		return

func _add_npc(npc_id: String, npc_name: String, npc_position: Vector3, _color: Color, _prison_population: bool = false, character_asset_override: String = "") -> void:
	for existing in get_tree().get_nodes_in_group("talkable_npcs"):
		if str(existing.get("npc_id")) == npc_id:
			return
	for prisoner in GameState.npc_prisoners:
		if str(prisoner.get("id", "")) == npc_id:
			return
	var recruited_companion := false
	var spawn_position := npc_position
	for recruit in GameState.npc_crew:
		if str(recruit.get("id", "")) == npc_id:
			recruited_companion = true
			spawn_position = recruit.get("position", npc_position)
			break
	var npc := CharacterBody3D.new()
	npc.set_script(NPC_SCRIPT)
	npc.set("npc_id", npc_id)
	npc.set("npc_name", npc_name)
	npc.set("is_companion", recruited_companion)
	npc.set("is_inmate", _prison_population)
	var character_id := "casual-woman"
	if npc_id == "brad":
		character_id = "business-man"
	match npc_id:
		"stranger_1":
			character_id = "casual-man"
		"stranger_2":
			character_id = "business-woman"
		"stranger_3":
			character_id = "construction-worker"
		"stranger_4":
			character_id = "business-woman"
		"stranger_5":
			character_id = "business-man"
		"stranger_6":
			character_id = "runner-woman"
		"stranger_7":
			character_id = "soldier"
	if not character_asset_override.is_empty():
		character_id = character_asset_override
	npc.set("character_asset_id", character_id)
	if npc_id == "brad":
		npc.set("is_companion", GameState.brad_is_companion)
		npc.set("health", 100)
		npc.set("max_health", 100)
		npc.set("hit_damage_received", 5)
		npc.add_to_group("brad")
		if GameState.brad_meeting_active:
			npc.set("is_meeting", true)
			npc.set("meeting_entrance", GameState.brad_meeting_entrance)
			npc.set("meeting_target", GameState.brad_meeting_target)
			npc.set("meeting_inside", false)
	npc.position = spawn_position
	if npc_id == "brad" and GameState.brad_meeting_arrived:
		npc.position = GameState.brad_meeting_target
	add_child(npc)
	if navigation_ready:
		npc.call_deferred("set_navigation_ready")
	if npc_id == "brad" and GameState.active_protagonist_id == "brad":
		npc.visible = false
		npc.set_physics_process(false)
		npc.set_process(false)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.75
	collision.shape = capsule
	collision.position.y = 0.88
	npc.add_child(collision)
	var name_tag := Label3D.new()
	name_tag.text = npc_name
	name_tag.position.y = 2.15
	name_tag.font_size = 26
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	npc.add_child(name_tag)

func _create_objective_marker() -> void:
	objective_marker = Node3D.new()
	add_child(objective_marker)
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color(1.0, 0.74, 0.14)
	var glow := gold.duplicate() as StandardMaterial3D
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(1.0, 0.78, 0.2, 0.22)
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	for part in [[1.1, 0.1, 0.12, gold], [0.35, 26.0, 13.0, glow]]:
		var mesh := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = part[0]
		cylinder.bottom_radius = part[0]
		cylinder.height = part[1]
		cylinder.cap_top = part[1] < 1.0
		cylinder.cap_bottom = false
		mesh.mesh = cylinder
		mesh.material_override = part[3]
		mesh.position.y = part[2]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		objective_marker.add_child(mesh)
	var tag := Label3D.new()
	tag.name = "Title"
	tag.position.y = 3.4
	tag.font_size = 40
	tag.outline_size = 12
	tag.modulate = Color(1.0, 0.86, 0.35)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	objective_marker.add_child(tag)
	route_guide = ROUTE_GUIDE_SCRIPT.new()
	add_child(route_guide)

func _create_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "GameHUD"
	add_child(hud_layer)
	var top := PanelContainer.new()
	top.position = Vector2(16, 16)
	top.custom_minimum_size = Vector2(390, 104)
	hud_layer.add_child(top)
	_hud_top = top
	var top_column := VBoxContainer.new()
	top.add_child(top_column)
	var heading := Label.new()
	heading.text = "INFINITY CITY  •  MUSTY"
	heading.add_theme_font_size_override("font_size", 18)
	top_column.add_child(heading)
	mission_label = Label.new()
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_label.custom_minimum_size = Vector2(360, 42)
	top_column.add_child(mission_label)
	notice_label = Label.new()
	notice_label.position = Vector2(16, 132)
	notice_label.custom_minimum_size = Vector2(520, 72)
	notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_layer.add_child(notice_label)
	dialogue_panel = PanelContainer.new()
	dialogue_panel.name = "CharacterDialoguePanel"
	# A sheet along the bottom that is only as tall as what it holds, so the
	# person you are talking to stays in view above it.
	dialogue_panel.anchor_left = 0.17
	dialogue_panel.anchor_right = 0.83
	dialogue_panel.anchor_top = 1.0
	dialogue_panel.anchor_bottom = 1.0
	dialogue_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialogue_panel.offset_top = -8.0
	dialogue_panel.offset_bottom = -8.0
	dialogue_panel.visible = false
	dialogue_panel.z_index = 120
	dialogue_panel.custom_minimum_size = Vector2(0, 0)
	var dialogue_style := StyleBoxFlat.new()
	dialogue_style.bg_color = Color(0.025, 0.045, 0.075, 0.9)
	dialogue_style.border_color = Color(0.72, 0.56, 0.29, 0.9)
	dialogue_style.set_border_width_all(2)
	dialogue_style.set_corner_radius_all(14)
	dialogue_style.content_margin_left = 10.0
	dialogue_style.content_margin_right = 10.0
	dialogue_style.content_margin_top = 8.0
	dialogue_style.content_margin_bottom = 8.0
	dialogue_panel.add_theme_stylebox_override("panel", dialogue_style)
	hud_layer.add_child(dialogue_panel)
	var dialogue_column := VBoxContainer.new()
	dialogue_column.add_theme_constant_override("separation", 5)
	dialogue_panel.add_child(dialogue_column)
	dialogue_speaker_label = Label.new()
	dialogue_speaker_label.add_theme_font_size_override("font_size", 20)
	dialogue_speaker_label.add_theme_color_override("font_color", Color(0.96, 0.78, 0.38))
	var heading_row := HBoxContainer.new()
	dialogue_column.add_child(heading_row)
	dialogue_speaker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_row.add_child(dialogue_speaker_label)
	var dialogue_scroll := ScrollContainer.new()
	_dialogue_scroll = dialogue_scroll
	dialogue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialogue_column.add_child(dialogue_scroll)
	dialogue_text_label = Label.new()
	dialogue_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_text_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dialogue_text_label.add_theme_font_size_override("font_size", 16)
	dialogue_scroll.add_child(dialogue_text_label)
	TOUCH.pass_drags_through(dialogue_text_label)
	dialogue_player_label = Label.new()
	dialogue_player_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_player_label.custom_minimum_size = Vector2(0, 30)
	dialogue_player_label.add_theme_font_size_override("font_size", 14)
	dialogue_player_label.add_theme_color_override("font_color", Color(0.55, 0.82, 1.0))
	dialogue_column.add_child(dialogue_player_label)
	var response_row := GridContainer.new()
	_dialogue_grid = response_row
	response_row.columns = 2
	response_row.add_theme_constant_override("h_separation", 6)
	response_row.add_theme_constant_override("v_separation", 5)
	dialogue_column.add_child(response_row)
	for response_index in range(8):
		var response_button := Button.new()
		response_button.custom_minimum_size = Vector2(0, 48)
		response_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		response_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		response_button.pressed.connect(GameState.respond_to_dialogue.bind(response_index))
		response_row.add_child(response_button)
		dialogue_choice_buttons.append(response_button)
	dialogue_close_button = Button.new()
	dialogue_close_button.text = "CLOSE"
	dialogue_close_button.custom_minimum_size = Vector2(150, 48)
	dialogue_close_button.pressed.connect(_close_character_dialogue)
	heading_row.add_child(dialogue_close_button)
	navigation_label = Label.new()
	navigation_label.position = Vector2(16, 205)
	navigation_label.custom_minimum_size = Vector2(340, 44)
	navigation_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_layer.add_child(navigation_label)
	performance_label = Label.new()
	performance_label.position = Vector2(16, 265)
	performance_label.text = "FPS --  •  NODES --"
	performance_label.add_theme_font_size_override("font_size", 13)
	performance_label.visible = false
	hud_layer.add_child(performance_label)
	combat_status_label = Label.new()
	combat_status_label.position = Vector2(16, 320)
	combat_status_label.custom_minimum_size = Vector2(340, 42)
	combat_status_label.text = TARGETING.PROMPT
	hud_layer.add_child(combat_status_label)
	interaction_button = Button.new()
	interaction_button.name = "ContextInteractionButton"
	interaction_button.text = "INTERACT"
	interaction_button.visible = false
	interaction_button.focus_mode = Control.FOCUS_NONE
	interaction_button.anchor_left = 0.5
	interaction_button.anchor_right = 0.5
	interaction_button.anchor_top = 0.82
	interaction_button.anchor_bottom = 0.82
	interaction_button.offset_left = -175
	interaction_button.offset_top = 0
	interaction_button.offset_right = 175
	interaction_button.offset_bottom = 58
	interaction_button.add_theme_font_size_override("font_size", 20)
	interaction_button.custom_minimum_size = Vector2(350, 64)
	interaction_button.mouse_filter = Control.MOUSE_FILTER_STOP
	interaction_button.z_index = 100
	# Use the Button's pressed signal so mouse and Android touch share
	# the same reliable activation path.
	interaction_button.pressed.connect(_on_interaction_pressed)
	hud_layer.add_child(interaction_button)
	interaction_menu = INTERACTION_MENU.new()
	interaction_menu.chosen.connect(_on_interaction_chosen)
	var phone_button := Button.new()
	phone_button.text = "PHONE"
	phone_button.anchor_left = 1.0
	phone_button.anchor_right = 1.0
	phone_button.offset_left = -142
	phone_button.offset_right = -12
	phone_button.offset_top = 12
	phone_button.offset_bottom = 64
	phone_button.custom_minimum_size = Vector2(130, 52)
	phone_button.pressed.connect(_toggle_phone)
	hud_layer.add_child(phone_button)
	drive_button = Button.new()
	drive_button.text = "DRIVE CAR"
	drive_button.anchor_left = 1.0
	drive_button.anchor_right = 1.0
	drive_button.offset_left = -142
	drive_button.offset_right = -12
	drive_button.offset_top = 126
	drive_button.offset_bottom = 178
	drive_button.custom_minimum_size = Vector2(130, 52)
	drive_button.visible = false
	drive_button.pressed.connect(_toggle_vehicle_entry)
	hud_layer.add_child(drive_button)
	exit_vehicle_button = Button.new()
	exit_vehicle_button.text = "EXIT & LOCK"
	exit_vehicle_button.anchor_left = 1.0
	exit_vehicle_button.anchor_right = 1.0
	exit_vehicle_button.offset_left = -142
	exit_vehicle_button.offset_right = -12
	exit_vehicle_button.offset_top = 132
	exit_vehicle_button.offset_bottom = 204
	exit_vehicle_button.custom_minimum_size = Vector2(130, 72)
	exit_vehicle_button.visible = false
	exit_vehicle_button.pressed.connect(_exit_owned_vehicle)
	hud_layer.add_child(exit_vehicle_button)
	vehicle_speed_label = Label.new()
	vehicle_speed_label.anchor_left = 1.0
	vehicle_speed_label.anchor_right = 1.0
	vehicle_speed_label.offset_left = -170
	vehicle_speed_label.offset_right = -8
	vehicle_speed_label.offset_top = 184
	vehicle_speed_label.offset_bottom = 220
	vehicle_speed_label.custom_minimum_size = Vector2(162, 36)
	vehicle_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vehicle_speed_label.add_theme_font_size_override("font_size", 22)
	vehicle_speed_label.text = "D  •  0 km/h"
	vehicle_speed_label.visible = false
	hud_layer.add_child(vehicle_speed_label)
	compass_arrow = COMPASS_SCRIPT.new()
	compass_arrow.anchor_left = 0.5
	compass_arrow.anchor_right = 0.5
	compass_arrow.offset_left = -110
	compass_arrow.offset_right = 110
	compass_arrow.offset_top = 64
	compass_arrow.offset_bottom = 164
	compass_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass_arrow.visible = false
	hud_layer.add_child(compass_arrow)
	next_objective_button = _hud_button(hud_layer, "NEXT GOAL ▸", _cycle_objective)
	next_objective_button.position = Vector2(414, 16)
	next_objective_button.size = Vector2(150, 48)
	sit_button = _hud_button(hud_layer, "SIT", _toggle_sit)
	_anchor_bottom_centre(sit_button, -300.0, -190.0)
	lie_button = _hud_button(hud_layer, "LIE DOWN", _toggle_lie)
	_anchor_bottom_centre(lie_button, -300.0, -190.0)
	# Stacked above SIT, clear of the joystick.
	lie_button.offset_top -= 74.0
	lie_button.offset_bottom -= 74.0
	sleep_button = _hud_button(hud_layer, "SLEEP", _sleep)
	_anchor_bottom_centre(sleep_button, -300.0, -190.0)
	sleep_button.offset_top -= 148.0
	sleep_button.offset_bottom -= 148.0
	leave_button = _hud_button(hud_layer, "EXIT", _exit_destination_building)
	_anchor_bottom_centre(leave_button, 190.0, 300.0)
	taxi_pick_button = _hud_button(hud_layer, "PICK DESTINATION", _toggle_map)
	_anchor_bottom_centre(taxi_pick_button, 190.0, 390.0)
	taxi_skip_button = _hud_button(hud_layer, "SKIP RIDE ⏩", _skip_taxi_ride)
	_anchor_bottom_centre(taxi_skip_button, 190.0, 350.0)
	var map_button := Button.new()
	map_button.text = "MAP"
	map_button.anchor_left = 1.0
	map_button.anchor_right = 1.0
	map_button.offset_left = -142
	map_button.offset_right = -12
	map_button.offset_top = 70
	map_button.offset_bottom = 122
	map_button.custom_minimum_size = Vector2(130, 52)
	map_button.pressed.connect(_toggle_map)
	hud_layer.add_child(map_button)
	mini_map_view = Control.new()
	mini_map_view.name = "AlwaysVisibleMiniMap"
	mini_map_view.clip_contents = true
	mini_map_view.set_script(load("res://scripts/map_view.gd"))
	mini_map_view.set("mini_mode", true)
	mini_map_view.set("zoom", 1.25)
	# Top right, beside PHONE and MAP, so it never covers JUMP or RUN.
	mini_map_view.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mini_map_view.offset_left = -360
	mini_map_view.offset_top = 12
	mini_map_view.offset_right = -156
	mini_map_view.offset_bottom = 162
	mini_map_view.custom_minimum_size = Vector2(204, 150)
	mini_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(mini_map_view)
	map_panel = PanelContainer.new()
	map_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_panel.anchor_left = 0.025
	map_panel.anchor_top = 0.04
	map_panel.anchor_right = 0.975
	map_panel.anchor_bottom = 0.96
	map_panel.offset_left = 0
	map_panel.offset_top = 0
	map_panel.offset_right = 0
	map_panel.offset_bottom = 0
	map_panel.custom_minimum_size = Vector2(0, 0)
	map_panel.visible = false
	var map_style := StyleBoxFlat.new()
	map_style.bg_color = Color(0.03, 0.05, 0.08)
	map_style.set_corner_radius_all(14)
	map_style.set_content_margin_all(10.0)
	map_panel.add_theme_stylebox_override("panel", map_style)
	# Solid and above the HUD buttons, so nothing shows through the map.
	map_panel.z_index = 110
	hud_layer.add_child(map_panel)
	var map_column := VBoxContainer.new()
	map_panel.add_child(map_column)
	var map_heading := Label.new()
	map_heading.text = "CITY MAP  •  EXPLORE DISTRICTS & SET DESTINATION"
	map_heading.add_theme_font_size_override("font_size", 20)
	map_column.add_child(map_heading)
	var map_help := Label.new()
	map_help.text = "TAP ANYWHERE ON THE MAP TO DROP A PIN  •  OR CHOOSE A NAMED PLACE"
	map_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_help.add_theme_font_size_override("font_size", 12)
	map_column.add_child(map_help)
	var map_actions := HBoxContainer.new()
	map_column.add_child(map_actions)
	for tool in [["  +  ", func(): map_view.zoom_by(1.35)], ["  −  ", func(): map_view.zoom_by(0.74)], ["CENTRE ON ME", func(): map_view.recentre()]]:
		var tool_button := Button.new()
		tool_button.text = tool[0]
		tool_button.custom_minimum_size = Vector2(56, 40)
		tool_button.pressed.connect(tool[1])
		map_actions.add_child(tool_button)
	for entry in [["ALL", "all"], ["WORK", "work"], ["FOOD & FUN", "fun"], ["SERVICES", "service"]]:
		var filter_button := Button.new()
		filter_button.text = entry[0]
		filter_button.custom_minimum_size = Vector2(64, 40)
		filter_button.pressed.connect(func():
			places_filter = entry[1]
			_fill_places())
		map_actions.add_child(filter_button)
	var clear_route_button := Button.new()
	clear_route_button.text = "CLEAR GPS ROUTE"
	clear_route_button.custom_minimum_size = Vector2(0, 40)
	clear_route_button.pressed.connect(_clear_navigation_destination)
	map_actions.add_child(clear_route_button)
	var map_content := HBoxContainer.new()
	# Without this the row, and so the whole map, collapses to zero height.
	map_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_column.add_child(map_content)
	map_view = Control.new()
	map_view.set_script(load("res://scripts/map_view.gd"))
	map_view.custom_minimum_size = Vector2(0, 0)
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.mouse_filter = Control.MOUSE_FILTER_STOP
	map_view.clip_contents = true
	map_content.add_child(map_view)
	map_view.destination_selected.connect(_set_navigation_destination)
	var places_scroll := ScrollContainer.new()
	places_scroll.name = "DiscoverPlacesScroll"
	places_scroll.custom_minimum_size = Vector2(250, 0)
	places_scroll.size_flags_horizontal = Control.SIZE_FILL
	places_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	places_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	places_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	places_scroll.scroll_deadzone = 8
	places_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	map_content.add_child(places_scroll)
	places_column = VBoxContainer.new()
	places_column.custom_minimum_size.x = 240
	places_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	places_scroll.add_child(places_column)
	_fill_places()
	var map_close := Button.new()
	map_close.text = "CLOSE MAP"
	map_close.pressed.connect(_toggle_map)
	map_column.add_child(map_close)
	taxi_card = PanelContainer.new()
	taxi_card.set_anchors_preset(Control.PRESET_CENTER)
	taxi_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	taxi_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	taxi_card.z_index = 130
	taxi_card.visible = false
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.03, 0.05, 0.09, 0.98)
	card_style.border_color = Color(0.95, 0.75, 0.25)
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(16)
	card_style.set_content_margin_all(20.0)
	taxi_card.add_theme_stylebox_override("panel", card_style)
	hud_layer.add_child(taxi_card)
	var card_column := VBoxContainer.new()
	card_column.add_theme_constant_override("separation", 12)
	taxi_card.add_child(card_column)
	taxi_card_label = Label.new()
	taxi_card_label.custom_minimum_size = Vector2(440, 0)
	taxi_card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	taxi_card_label.add_theme_font_size_override("font_size", 22)
	card_column.add_child(taxi_card_label)
	taxi_pay_button = Button.new()
	taxi_pay_button.custom_minimum_size.y = 68
	taxi_pay_button.add_theme_font_size_override("font_size", 22)
	taxi_pay_button.pressed.connect(_confirm_taxi_ride)
	card_column.add_child(taxi_pay_button)
	var cancel_button := Button.new()
	cancel_button.text = "CANCEL"
	cancel_button.custom_minimum_size.y = 56
	cancel_button.pressed.connect(func(): taxi_card.visible = false)
	card_column.add_child(cancel_button)
	phone_panel = preload("res://scripts/phone_ui.gd").new() as PanelContainer
	phone_panel.name = "InfinitySmartphone"
	phone_panel.set("city_node", self)
	phone_panel.visible = false
	hud_layer.add_child(phone_panel)
	# Fill the height and grow leftwards, so wide pages never push CLOSE off screen.
	phone_panel.custom_minimum_size = Vector2.ZERO
	phone_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	phone_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	phone_panel.offset_left = -402
	phone_panel.offset_right = -12
	phone_panel.offset_top = 12
	phone_panel.offset_bottom = -12
	phone_panel.connect("map_requested", _toggle_map)
	hud_layer.add_child(interaction_menu)

var _panel_timer := 0.0


# The objective and update lines are also re-read on a clock, so a change that
# nobody announced, or a countdown, still reaches the screen.
func _keep_panel_current(delta: float) -> void:
	_panel_timer -= delta
	if _panel_timer > 0.0 or not is_instance_valid(mission_label):
		return
	_panel_timer = 0.25
	var mission := GameState.get_mission_text()
	if mission_label.text != mission:
		mission_label.text = mission
	if notice_label.text != GameState.notice:
		notice_label.text = GameState.notice

func _on_character_download_status(message: String) -> void:
	GameState.set_notice(message)

func _refresh_hud() -> void:
	if is_instance_valid(mission_label):
		mission_label.text = GameState.get_mission_text()
		notice_label.text = GameState.notice
	if is_instance_valid(dialogue_panel):
		dialogue_panel.visible = GameState.dialogue_active
		if GameState.dialogue_active:
			dialogue_speaker_label.text = GameState.dialogue_speaker
			dialogue_text_label.text = GameState.dialogue_text
			dialogue_player_label.text = "YOU: " + GameState.dialogue_player_text if not GameState.dialogue_player_text.is_empty() else ""
			dialogue_player_label.visible = not GameState.dialogue_player_text.is_empty()
			for response_index in range(dialogue_choice_buttons.size()):
				var response_button := dialogue_choice_buttons[response_index]
				if response_index < GameState.dialogue_choices.size():
					var response: Dictionary = GameState.dialogue_choices[response_index]
					response_button.text = str(response.get("label", "RESPOND"))
					response_button.visible = true
				else:
					response_button.visible = false
			# Always offer a way out: some chats have no goodbye choice.
			dialogue_close_button.visible = true
			_fit_dialogue()
			# Keep the response above other HUD controls on every screen size.
			dialogue_panel.move_to_front()
	if is_instance_valid(phone_panel):
		phone_panel.call("refresh")

# Text size follows the phone setting; the sheet takes only the room it needs.
func _fit_dialogue() -> void:
	var bigger := float(GameState.settings.get("text_size", 1.0))
	dialogue_text_label.add_theme_font_size_override("font_size", roundi(18.0 * bigger))
	dialogue_player_label.add_theme_font_size_override("font_size", roundi(15.0 * bigger))
	for button in dialogue_choice_buttons:
		button.add_theme_font_size_override("font_size", roundi(15.0 * bigger))
	_dialogue_grid.columns = 3 if GameState.dialogue_choices.size() > 4 else 2
	_size_dialogue()


# At most three lines of speech show at once; longer speech scrolls.
func _size_dialogue() -> void:
	var lines := clampi(dialogue_text_label.get_line_count(), 1, 3)
	var tall := float(lines * (dialogue_text_label.get_line_height() + 3))
	var margin: float = 8.0 + (mobile_controls.insets().w if is_instance_valid(mobile_controls) else 0.0)
	if is_equal_approx(_dialogue_scroll.custom_minimum_size.y, tall) and is_equal_approx(dialogue_panel.size.y, dialogue_panel.get_combined_minimum_size().y):
		return
	_dialogue_scroll.custom_minimum_size.y = tall
	dialogue_panel.offset_bottom = -margin
	dialogue_panel.offset_top = -margin


# Android's back button, or Escape, closes whatever is on top before leaving.
func _go_back() -> void:
	if is_instance_valid(interaction_menu) and interaction_menu.visible:
		interaction_menu.close()
	elif is_instance_valid(map_panel) and map_panel.visible:
		_toggle_map()
	elif is_instance_valid(phone_panel) and phone_panel.visible:
		_toggle_phone()
	elif GameState.dialogue_active:
		_close_character_dialogue()
	else:
		GameState.save_game()
		get_tree().quit()


func _something_open() -> bool:
	return GameState.dialogue_active or [interaction_menu, map_panel, phone_panel].any(func(panel) -> bool: return is_instance_valid(panel) and panel.visible)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode == KEY_ESCAPE and _something_open():
		_go_back()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		_go_back()


func _close_character_dialogue() -> void:
	GameState.dialogue_active = false
	GameState.dialogue_player_text = ""
	GameState.dialogue_choices.clear()
	GameState.hud_updated.emit()

func _find_nearest_talkable_npc(max_distance: float, required_npc_id: String = "") -> Node3D:
	if not is_instance_valid(GameState.player):
		return null
	var nearest_npc: Node3D = null
	var nearest_distance := max_distance
	for candidate in get_tree().get_nodes_in_group("talkable_npcs"):
		if not is_instance_valid(candidate):
			continue
		if not required_npc_id.is_empty() and str(candidate.get("npc_id")) != required_npc_id:
			continue
		var distance: float = candidate.global_position.distance_to(GameState.player.global_position)
		if distance <= nearest_distance:
			nearest_distance = distance
			nearest_npc = candidate
	return nearest_npc

func _set_interaction_prompt(prompt: String, enabled: bool) -> void:
	if not is_instance_valid(interaction_button):
		return
	# Keep the control on-screen at all times. Only its action and enabled state change.
	interaction_button.visible = true
	if interaction_button.text != prompt:
		interaction_button.text = prompt
	interaction_button.disabled = not enabled
	interaction_button.modulate = Color(1.0, 1.0, 1.0, 1.0) if enabled else Color(0.72, 0.76, 0.82, 0.78)

func _find_nearest_taxi(max_distance: float = 4.5) -> Node3D:
	if not is_instance_valid(GameState.player):
		return null
	var nearest: Node3D
	var best_distance := max_distance
	for candidate in get_tree().get_nodes_in_group("city_taxis"):
		if not is_instance_valid(candidate) or not candidate.has_method("can_board"):
			continue
		if not bool(candidate.call("can_board", GameState.player)):
			continue
		var distance := GameState.player.global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest = candidate
	return nearest

# --- Contextual interaction -------------------------------------------------
# Every valid action is collected first. One action runs straight away; two or
# more open a menu so the player always decides.

const INTERACT_NPC_RANGE := 4.5
const INTERACT_PLACE_RANGE := 5.5
const OBJECTIVE_NPCS := {"meet_maya": "maya", "return_maya": "maya", "retry_maya": "maya", "talk_daniel": "stranger_1", "retry_daniel": "stranger_1", "return_phone": "stranger_1", "friend_daniel": "stranger_1", "friend_amina": "stranger_2", "patient_confirm": "stranger_6", "story_brad": "brad", "story_report": "brad", "story_deal": "brad", "friend_start": "stranger_1"}

func _action(id: String, label: String, run: Callable) -> Dictionary:
	return {"id": id, "label": label, "run": run}

func _npcs_within(reach: float) -> Array:
	var near: Array = []
	var here: Vector3 = GameState.player.global_position
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		if is_instance_valid(npc) and npc.visible and npc.global_position.distance_to(here) <= reach:
			near.append(npc)
	near.sort_custom(func(x, y): return x.global_position.distance_squared_to(here) < y.global_position.distance_squared_to(here))
	return near

## True when the player is standing with Brad for a meeting they arranged.
func _brad_meeting_ready(brad: Node3D) -> bool:
	if GameState.brad_meeting_arrived:
		return true
	if not GameState.brad_meeting_active:
		return false
	# Brad may still be walking the last steps; being together there is enough.
	var here: Vector3 = GameState.player.global_position
	return here.distance_to(GameState.brad_meeting_target) <= 8.0 or here.distance_to(GameState.brad_meeting_entrance) <= 8.0 or brad.global_position.distance_to(GameState.brad_meeting_target) <= 3.0

func _npc_actions(reach: float) -> Array:
	var actions: Array = []
	var objective_ids := {}
	for objective in OBJECTIVES.list(GameState):
		if OBJECTIVE_NPCS.has(str(objective.id)):
			objective_ids[OBJECTIVE_NPCS[str(objective.id)]] = true
	for npc in _npcs_within(reach):
		if current_building_id.is_empty() and bool(npc.get("is_attendant")) and _behind_wall(npc):
			continue
		var id := str(npc.get("npc_id"))
		var display := str(npc.get("npc_name")).to_upper()
		if id == "brad":
			if _brad_meeting_ready(npc):
				actions.append(_action("meet_brad", "★ MEET BRAD", _meet_brad_here))
			if GameState.brad_network_job_stage == 1:
				actions.append(_action("brad_deal", "★ MEET BRAD ABOUT THE DEAL", GameState.meet_brad_for_deal))
		var label := "TALK TO %s" % display
		if id == "maya" and GameState.mission_stage == 2:
			label = "★ GIVE PARCEL TO MAYA"
		elif objective_ids.has(id):
			label = "★ " + label
		actions.append(_action("talk_" + id, label, _talk_to.bind(npc)))
	return actions

## Staff serving indoors cannot be talked to from the street through a wall.
func _behind_wall(npc: Node3D) -> bool:
	var lift := Vector3(0.0, 1.5, 0.0)
	var query := PhysicsRayQueryParameters3D.create(GameState.player.global_position + lift, npc.global_position + lift)
	query.collision_mask = 0xffffffff & ~BuildingBlocks.LAYER
	var skip: Array[RID] = [(GameState.player as CollisionObject3D).get_rid()]
	for other in get_tree().get_nodes_in_group("talkable_npcs"):
		skip.append((other as CollisionObject3D).get_rid())
	query.exclude = skip
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _talk_to(npc: Node3D) -> void:
	if is_instance_valid(npc):
		GameState.talk_to_npc(npc)

func _meet_brad_here() -> void:
	if GameState.brad_meeting_active:
		GameState.brad_arrived_at_meeting()
	GameState.meet_brad()

## Things to do for the current story step that are not talking to someone.
func _story_actions() -> Array:
	var actions: Array = []
	var step: String = STORY.step(GameState)
	var here := Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	if step == "clue_cafe" and here.distance_to(STORY.CAFE_DOOR) < 8.0:
		actions.append(_action(step, "★ ASK ABOUT MAYA'S PARCEL", GameState.story_find_clue.bind(step)))
	elif step == "clue_market" and here.distance_to(STORY.MARKET_DOOR) < 8.0:
		actions.append(_action(step, "★ ASK THE TRADERS", GameState.story_find_clue.bind(step)))
	elif step == "lost_parcel" and GameState.player.global_position.distance_to(GameState.objective_position) < 4.5:
		actions.append(_action("parcel_sealed", "★ TAKE IT TO MAYA UNTOUCHED", GameState.story_take_parcel.bind(true)))
		actions.append(_action("parcel_cash", "★ KEEP $200 FOR YOURSELF", GameState.story_take_parcel.bind(false)))
	return actions

# Eating is its own step: you must be holding the food, and in prison you sit
# at a table to do it.
func _eat_actions() -> Array:
	if not GameState.can_eat():
		return []
	var verb := "DRINK YOUR " if GameState.held_item.kind == "drink" else "EAT YOUR "
	if GameState.is_in_prison:
		if PrisonComplex.table_seat(GameState.player.global_position).is_empty():
			return []
		verb = "SIT AND EAT YOUR "
	var actions := [_action("eat_held", verb + str(GameState.held_item.name).to_upper(), _eat_held)]
	if GameState.held_item.has("bag"):
		actions.append(_action("pack_held", "PUT YOUR %s IN YOUR BAG" % str(GameState.held_item.name).to_upper(), func(): GameState.pack_held()))
	return actions


func _parcel_actions() -> Array:
	var player := GameState.player as Node3D
	var actions: Array = []
	for item in GameState.parcel_actions(Vector2(player.global_position.x, player.global_position.z)):
		actions.append(_action(item.id, item.label, item.run))
	return actions


# Repair and respray, whether you sit in the car or stand beside it.
func _station_actions() -> Array:
	if not is_instance_valid(owned_vehicle) or absf(float(owned_vehicle.get("current_speed"))) > 1.0 \
			or GasStation.bay_near(get_tree(), owned_vehicle.global_position) == null:
		return []
	var actions: Array = []
	var car := owned_vehicle
	var cost := GasStation.repair_cost(float(car.get("vehicle_condition")))
	if cost > 0:
		actions.append(_action("station_repair", "REPAIR CAR  •  $%d" % cost, func(): GameState.station_repair(car)))
	var price := GameState.respray_price(car)
	actions.append(_action("station_respray", "RESPRAY %s  •  %s" % [str(GameState.next_paint(car)[0]), "FREE" if price == 0 else "$%d" % price], func(): GameState.station_respray(car)))
	return actions


func _create_gas_stations() -> void:
	for index in GasStation.CITY.size():
		add_child(GasStation.build(GasStation.CITY[index][0], GasStation.CITY[index][1], index + 1))


const STOVE_SPOT := Vector3(3.7, 0.0, 2.8)  # In front of the kitchen counter at home.

func _stove_actions() -> Array:
	if not GameState.at_stove or GameState.cooking_time > 0.0 or not GameState.held_item.is_empty():
		return []
	return [_action("cook_meal", "COOK A MEAL  •  $%d" % GameState.GROCERY_COST, func(): GameState.start_cooking())]


func _update_cooking(delta: float) -> void:
	var player := GameState.player
	if not is_instance_valid(player):
		return
	GameState.at_stove = GameState.player_inside_home and is_instance_valid(current_home_interior) \
		and player.global_position.distance_to(current_home_interior.to_global(STOVE_SPOT)) < 2.0
	if GameState.cooking_time <= 0.0:
		return
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.5
	GameState.tick_cooking(delta, moving or not GameState.at_stove)
	if GameState.cooking_time > 0.0:
		player.call("face_direction", Vector3(0.0, 0.0, 1.0))
		player.call("perform_activity", "serve", 0.3)
	else:
		player.call("stand_up")


func _eat_held() -> void:
	var player := GameState.player
	if GameState.is_in_prison:
		var seat := PrisonComplex.table_seat(player.global_position)
		if seat.is_empty():
			return
		player.global_position = seat[0]
		player.call("face_direction", seat[1])
	GameState.start_eating()


func _update_eating(delta: float) -> void:
	var player := GameState.player
	if not is_instance_valid(player):
		return
	# Trays go back when the meal is over.
	if GameState.held_item.has("meal") and str(GameState.held_item.meal) != GameState.meal_key():
		GameState.drop_held()
		GameState.set_notice("Mealtime is over. The officers took the trays back.")
	if GameState.eating_time <= 0.0:
		return
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.5 or not player.is_physics_processing()
	GameState.tick_eating(delta, moving)
	if GameState.eating_time > 0.0:
		player.call("perform_activity", "sit_eat", 0.3)
	else:
		player.call("stand_up")


func _available_interactions() -> Array:
	var actions: Array = []
	var player := GameState.player
	if not is_instance_valid(player) or GameState.dialogue_active:
		return actions
	if is_instance_valid(owned_vehicle) and is_instance_valid(owned_vehicle.get("driver")):
		actions.append(_action("leave_car", "EXIT & LOCK CAR", _exit_owned_vehicle))
		actions.append_array(_station_actions())
		return actions
	if is_instance_valid(boarded_taxi):
		if not bool(boarded_taxi.get("trip_active")):
			actions.append(_action("leave_taxi", "EXIT TAXI", _leave_taxi))
			actions.append(_action("taxi_destination", "CHOOSE TAXI DESTINATION", _toggle_map))
		return actions
	if GameState.is_in_prison:
		var activity := PrisonComplex.nearest_activity(player.global_position)
		if not activity.is_empty():
			actions.append(_action("prison_" + str(activity.id), str(activity.prompt), _do_prison_activity.bind(str(activity.id))))
		actions.append_array(_eat_actions())
		actions.append_array(_npc_actions(2.6))
		return actions
	if not current_building_id.is_empty():
		if _at_venue_counter():
			actions.append(_action("venue", str(GameState.VENUE_SERVICES[current_building_id].prompt), _use_venue_counter))
		actions.append_array(_parcel_actions())
		actions.append_array(_eat_actions())
		actions.append_array(_stove_actions())
		actions.append_array(_npc_actions(INTERACT_NPC_RANGE))
		actions.append(_action("exit_building", "EXIT BUILDING", _exit_destination_building))
		return actions
	actions.append_array(_story_actions())
	actions.append_array(_parcel_actions())
	actions.append_array(_eat_actions())
	actions.append_array(_station_actions())
	if is_instance_valid(world_jobs):
		actions.append_array(world_jobs.actions_for(player))
	for hurt in get_tree().get_nodes_in_group("injured_npcs"):
		if hurt.visible and not hurt.ambulance_called and hurt.global_position.distance_to(player.global_position) < INTERACT_NPC_RANGE:
			actions.append(_action("ambulance", "CALL AN AMBULANCE", combat.call_ambulance.bind(hurt)))
			break
	actions.append_array(_npc_actions(INTERACT_NPC_RANGE))
	var here := Vector2(player.global_position.x, player.global_position.z)
	var places: Array = []
	for location in MAP_SCRIPT.LOCATIONS:
		if here.distance_to(location.position) < INTERACT_PLACE_RANGE:
			places.append(location)
	places.sort_custom(func(x, y): return here.distance_squared_to(x.position) < here.distance_squared_to(y.position))
	for location in places:
		var kind := str(location.get("building_type", ""))
		if kind == "job":
			continue
		var verb := "VIEW: " if kind in ["plaza", "park", "atm", "taxi", "gas"] else "ENTER "
		actions.append(_action("place_" + str(location.id), verb + str(location.name).to_upper(), _use_location.bind(location)))
	var taxi := _find_nearest_taxi()
	if is_instance_valid(taxi):
		actions.append(_action("board_taxi", "BOARD TAXI", _board_taxi.bind(taxi)))
	if is_instance_valid(owned_vehicle) and player.global_position.distance_to(owned_vehicle.global_position) <= 4.5:
		actions.append(_action("drive_car", "UNLOCK & DRIVE YOUR CAR" if GameState.car_is_locked else "DRIVE YOUR CAR", _toggle_vehicle_entry))
	return actions

func _update_interaction_prompt() -> void:
	if not is_instance_valid(interaction_button):
		return
	var actions := _available_interactions()
	if is_instance_valid(interaction_menu) and interaction_menu.visible:
		# Close a menu that no longer matches where the player is.
		var moved := is_instance_valid(GameState.player) and GameState.player.global_position.distance_to(_menu_opened_at) > 2.0
		var covered := (is_instance_valid(map_panel) and map_panel.visible) or (is_instance_valid(phone_panel) and phone_panel.visible)
		if moved or covered or actions.is_empty() or StoryCinematicDirector.is_playing():
			interaction_menu.close()
	if actions.size() >= 2:
		_set_interaction_prompt("CHOOSE ACTION  (%d)" % actions.size(), true)
	elif actions.size() == 1:
		_set_interaction_prompt(str(actions[0].label), true)
	elif GameState.is_in_prison and is_instance_valid(GameState.player):
		_set_interaction_prompt(str(PrisonComplex.phase_for_hour(GameState.game_hour).name), false)
	elif is_instance_valid(boarded_taxi):
		_set_interaction_prompt("TAXI EN ROUTE", false)
	else:
		_set_interaction_prompt("MOVE CLOSER TO INTERACT", false)

func _on_interaction_pressed() -> void:
	if StoryCinematicDirector.is_playing():
		return
	var actions := _available_interactions()
	if actions.size() >= 2:
		_menu_opened_at = GameState.player.global_position
		interaction_menu.open(actions)
	elif actions.size() == 1:
		(actions[0].run as Callable).call()
	else:
		GameState.set_notice("Move closer to a person or a marked destination to interact.")

func _on_interaction_chosen(action_id: String) -> void:
	# Look the action up again: the person or car may have moved away since.
	for action in _available_interactions():
		if str(action.id) == action_id:
			(action.run as Callable).call()
			return
	GameState.set_notice("That is no longer within reach. Move closer and try again.")

func _at_venue_counter() -> bool:
	if not GameState.VENUE_SERVICES.has(current_building_id) or not is_instance_valid(GameState.player):
		return false
	for location in MAP_SCRIPT.LOCATIONS:
		if str(location.id) == current_building_id:
			var centre: Vector2 = location.building_position
			return Vector2(GameState.player.global_position.x, GameState.player.global_position.z).distance_to(centre + Vector2(0.0, -3.0)) < 2.6
	return false


func _use_venue_counter() -> void:
	var served: bool = GameState.VENUE_SERVICES.get(current_building_id, {}).has("serves")
	if GameState.use_venue(current_building_id) and not served:
		_act_out(current_building_id)

func _do_prison_activity(activity_id: String) -> void:
	if GameState.prison_activity(activity_id) and activity_id != "canteen":
		_act_out(activity_id)

func _leave_taxi() -> void:
	if is_instance_valid(boarded_taxi):
		boarded_taxi.call("exit_passenger")
		boarded_taxi = null

func _board_taxi(taxi: Node3D) -> void:
	if is_instance_valid(taxi) and bool(taxi.call("board", GameState.player, self)):
		boarded_taxi = taxi as CharacterBody3D
		_toggle_map()

func _use_location(location: Dictionary) -> void:
	var kind := str(location.get("building_type", ""))
	if kind == "taxi":
		GameState.set_notice("%s is marked on your city map. Use GPS to navigate there." % str(location.get("name", "Destination")))
	elif kind not in ["plaza", "park", "atm"]:
		_enter_destination_building(location)
	else:
		GameState.interact_with_location(str(location.id))


# The player is seen doing the thing, not just reading a notice about it.
func _act_out(activity_id: String) -> void:
	var poses := {"shower": "stretch", "workshop": "type", "bunk": "sit", "canteen": "sit_eat", "payphone": "phone", "weights": "curls", "hoops": "hoops", "iron_gym": "curls", "neon_club": "dance", "harbor_grill": "sit_eat", "city_library": "sit_read", "star_cinema": "sit", "pixel_arcade": "type", "bayview_hotel": "sit", "fire_station": "sweep", "infinity_mall": "phone"}
	if poses.has(activity_id) and is_instance_valid(GameState.player):
		GameState.player.call("perform_activity", poses[activity_id], 7.0)

func _set_navigation_destination(location: Dictionary) -> void:
	AudioManager.play_ui()
	if is_instance_valid(boarded_taxi) and bool(boarded_taxi.get("trip_active")):
		GameState.set_notice("Your taxi is already travelling. You can choose another destination after arrival.")
		return
	navigation_destination = location.duplicate(true)
	navigation_user_selected = true
	_apply_destination()
	GameState.set_notice("GPS destination set: %s. Follow the arrows." % str(location.get("name", "Dropped Pin")))
	# Selections come from the map or the phone, so close whichever is open.
	if is_instance_valid(phone_panel):
		phone_panel.visible = false
	if is_instance_valid(boarded_taxi):
		_offer_taxi_ride(navigation_destination)
		return
	if is_instance_valid(map_panel):
		map_panel.visible = false

func _apply_destination() -> void:
	if is_instance_valid(map_view):
		map_view.set_destination(navigation_destination)
	if is_instance_valid(mini_map_view):
		mini_map_view.set_destination(navigation_destination)

func _offer_taxi_ride(destination: Dictionary) -> void:
	taxi_pending = destination.duplicate(true)
	var fare := int(boarded_taxi.call("quote_fare", taxi_pending))
	taxi_card_label.text = "TAXI TO %s\nFare: $%d    Your cash: $%d" % [str(destination.get("name", "Dropped Pin")).to_upper(), fare, GameState.wallet]
	taxi_pay_button.text = "PAY $%d AND RIDE" % fare if GameState.wallet >= fare else "NOT ENOUGH CASH"
	taxi_pay_button.disabled = GameState.wallet < fare
	taxi_card.visible = true

func _confirm_taxi_ride() -> void:
	taxi_card.visible = false
	if is_instance_valid(boarded_taxi) and bool(boarded_taxi.call("start_trip", taxi_pending)):
		GameState.taxi_rides += 1
		if is_instance_valid(map_panel):
			map_panel.visible = false

func _skip_taxi_ride() -> void:
	if is_instance_valid(boarded_taxi):
		boarded_taxi.call("skip_trip")

func _clear_navigation_destination() -> void:
	AudioManager.play_ui()
	navigation_user_selected = false
	navigation_destination.clear()
	if is_instance_valid(map_view):
		map_view.set_destination({})
	if is_instance_valid(mini_map_view):
		mini_map_view.set_destination({})
	_sync_objective_navigation()
	GameState.set_notice("GPS destination cleared.")

func _cycle_objective() -> void:
	var goals := OBJECTIVES.list(GameState)
	if goals.is_empty():
		return
	var index := 0
	for i in goals.size():
		if str(goals[i].id) == tracked_objective_id:
			index = (i + 1) % goals.size()
	tracked_objective_id = str(goals[index].id)
	navigation_user_selected = false
	GameState.set_notice("Now tracking: %s. %s" % [goals[index].title, goals[index].hint])

func _sync_objective_navigation() -> void:
	var goals := OBJECTIVES.list(GameState)
	tracked_objective = {}
	for goal in goals:
		if str(goal.id) == tracked_objective_id:
			tracked_objective = goal
	if tracked_objective.is_empty() and not goals.is_empty():
		tracked_objective = goals[0]
		tracked_objective_id = str(tracked_objective.id)
	next_objective_button.visible = goals.size() > 1
	var target: Variant = tracked_objective.get("position")
	objective_marker.visible = target != null and current_building_id.is_empty()
	if target != null:
		var spot: Vector2 = BuildingBlocks.outside(target) if BuildingBlocks.is_driving(GameState.player) else target
		objective_marker.position = Vector3(spot.x, 0.0, spot.y)
		(objective_marker.get_node("Title") as Label3D).text = str(tracked_objective.title).to_upper()
	# A place the player picked wins until they reach it.
	if navigation_user_selected:
		var chosen: Vector2 = navigation_destination.get("position", Vector2.ZERO)
		if is_instance_valid(GameState.player) and Vector2(GameState.player.global_position.x, GameState.player.global_position.z).distance_to(chosen) < 9.0 and not is_instance_valid(boarded_taxi):
			navigation_user_selected = false
			GameState.set_notice("You have arrived at %s." % str(navigation_destination.get("name", "your destination")))
		else:
			return
	var next: Dictionary = {}
	if target != null:
		next = {"id": tracked_objective.id, "name": tracked_objective.title, "district": tracked_objective.hint, "position": target}
	if str(next.get("id", "")) != str(navigation_destination.get("id", "")) or (not next.is_empty() and (next.position as Vector2).distance_to(navigation_destination.get("position", Vector2.ZERO)) > 1.0):
		navigation_destination = next
		_apply_destination()

func _update_navigation_guidance(delta: float) -> void:
	if not is_instance_valid(navigation_label):
		return
	compass_arrow.visible = false
	if navigation_destination.is_empty() or not is_instance_valid(GameState.player):
		route_guide.clear()
		navigation_label.text = "" if tracked_objective.is_empty() else "%s  •  %s" % [tracked_objective.title, tracked_objective.hint]
		return
	var target: Vector2 = navigation_destination.get("position", Vector2.ZERO)
	var current := Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	var destination_name := str(navigation_destination.get("name", "Dropped Pin"))
	# A driver is guided to the street outside, never into a building.
	var driving := BuildingBlocks.is_driving(GameState.player)
	if driving:
		target = BuildingBlocks.outside(target)
	if current.distance_to(target) < (BuildingBlocks.PARKED_REACH if driving else 4.0):
		route_guide.clear()
		navigation_label.text = "ARRIVED  •  %s" % destination_name
		return
	# There are no city roads inside the prison: point straight at the spot.
	var route := PackedVector2Array([current, target]) if GameState.is_in_prison else ROUTER.route(current, target)
	var total := ROUTER.length(route)
	var waypoint: Vector2 = route[1] if route.size() > 1 else target
	if current.distance_to(waypoint) < 3.0 and route.size() > 2:
		waypoint = route[2]
	var direction := (waypoint - current).normalized()
	var heading: Vector2 = MAP_SCRIPT.player_heading()
	var instruction := "Go straight"
	if heading.dot(direction) < -0.5:
		instruction = "Turn around"
	elif heading.dot(direction) < 0.7:
		instruction = "Turn right" if heading.cross(direction) > 0.0 else "Turn left"
	navigation_label.text = "GPS  •  %s  •  %dm\n%s" % [destination_name, roundi(total), instruction]
	var indoors := not current_building_id.is_empty() or GameState.is_in_prison
	if indoors or not bool(GameState.settings.route_arrows):
		route_guide.clear()
	else:
		route_guide.show_route(route, delta)
	var camera := get_viewport().get_camera_3d()
	if camera != null and not indoors and (not is_instance_valid(map_panel) or not map_panel.visible) and not GameState.dialogue_active:
		var forward := -camera.global_transform.basis.z
		compass_arrow.angle = Vector2(forward.x, forward.z).normalized().angle_to(direction)
		compass_arrow.caption = "%dm" % roundi(total)
		compass_arrow.visible = true
		compass_arrow.queue_redraw()

func _fill_places() -> void:
	for child in places_column.get_children():
		places_column.remove_child(child)
		child.queue_free()
	var groups := {"work": ["office", "bank", "university", "dealership", "weapons"], "fun": ["cafe", "market", "park", "plaza", "cinema", "club", "arcade", "restaurant", "gym", "mall"], "service": ["hospital", "atm", "police", "fire", "prison", "library", "hotel", "player_home", "home", "taxi", "gas"]}
	var here := Vector2.ZERO
	if is_instance_valid(GameState.player):
		here = Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	var places: Array = MAP_SCRIPT.LOCATIONS.duplicate()
	places.sort_custom(func(a, b): return here.distance_to(a.position) < here.distance_to(b.position))
	for location in places:
		if places_filter != "all" and not str(location.get("building_type", "")) in groups[places_filter]:
			continue
		var place_button := Button.new()
		place_button.text = "%s\n%dm • %s" % [location.name, roundi(here.distance_to(location.position)), location.district]
		place_button.custom_minimum_size.y = 56
		place_button.clip_text = true
		place_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		place_button.pressed.connect(_set_navigation_destination.bind(location))
		places_column.add_child(place_button)
	TOUCH.pass_drags_through(places_column)

func _hud_button(layer: CanvasLayer, text_value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 17)
	button.visible = false
	button.z_index = 100
	button.pressed.connect(action)
	layer.add_child(button)
	return button

func _anchor_bottom_centre(button: Button, left: float, right: float) -> void:
	button.anchor_left = 0.5
	button.anchor_right = 0.5
	button.anchor_top = 0.82
	button.anchor_bottom = 0.82
	button.offset_left = left
	button.offset_right = right
	button.offset_top = 0.0
	button.offset_bottom = 64.0

func _toggle_sit() -> void:
	if is_instance_valid(GameState.player):
		GameState.player.call("toggle_sit")

func _sleep() -> void:
	if not GameState.sleep_until_morning():
		return
	# The night passes behind a moment of darkness.
	if not is_instance_valid(_night_fade):
		_night_fade = ColorRect.new()
		_night_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_night_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		hud_layer.add_child(_night_fade)
	_night_fade.color = Color(0.0, 0.0, 0.02, 1.0)
	_night_fade.create_tween().tween_property(_night_fade, "color:a", 0.0, 1.6).set_delay(0.5)

func _toggle_lie() -> void:
	if is_instance_valid(GameState.player):
		GameState.player.call("toggle_lie")

func _update_context_buttons() -> void:
	var player := GameState.player
	if not is_instance_valid(player) or not is_instance_valid(sit_button):
		return
	var riding := is_instance_valid(boarded_taxi)
	var driving := is_instance_valid(owned_vehicle) and is_instance_valid(owned_vehicle.get("driver"))
	var busy := GameState.dialogue_active or (is_instance_valid(map_panel) and map_panel.visible) or (is_instance_valid(phone_panel) and phone_panel.visible)
	# Only offered where there is something to sit or lie on.
	var free: bool = not riding and not driving and not busy
	var sitting := bool(player.get("sitting"))
	var lying := bool(player.get("lying"))
	var where: Vector3 = (player as Node3D).global_position
	sit_button.visible = free and not lying and (sitting or Seating.nearest(get_tree(), where, false, player) != null)
	sit_button.text = "STAND" if sitting else "SIT"
	lie_button.visible = free and (lying or Seating.nearest(get_tree(), where, true, player) != null)
	lie_button.text = "GET UP" if lying else "LIE DOWN"
	var bed: Node = player.get("rest_spot") if lying else null
	sleep_button.visible = free and is_instance_valid(bed) and bool(bed.get_meta("sleep", false))
	leave_button.visible = not current_building_id.is_empty() and not busy
	var moving_taxi := riding and bool(boarded_taxi.get("trip_active"))
	taxi_skip_button.visible = moving_taxi and not busy
	taxi_pick_button.visible = riding and not moving_taxi and not busy
	if not riding and is_instance_valid(taxi_card):
		taxi_card.visible = false

## The joystick and action buttons step aside while the map or phone is open.
func _update_touch_controls() -> void:
	if not is_instance_valid(mobile_controls):
		return
	# Cutscenes get a clean screen.
	var cutscene: bool = StoryCinematicDirector.is_playing() or (is_instance_valid(story_movie) and story_movie.playing)
	if is_instance_valid(hud_layer):
		hud_layer.visible = not cutscene
	var covered := cutscene or GameState.dialogue_active or (is_instance_valid(map_panel) and map_panel.visible) or (is_instance_valid(phone_panel) and phone_panel.visible)
	# On a laptop the mouse steers the camera; a menu needs the pointer back.
	# Left-handed play mirrors the buttons beside the stick too.
	if bool(GameState.settings.get("left_handed", false)) != _mirrored:
		_mirrored = not _mirrored
		for button in [sit_button, lie_button, sleep_button, leave_button, taxi_pick_button, taxi_skip_button]:
			var left: float = button.offset_left
			button.offset_left = -button.offset_right
			button.offset_right = -left
	# While talking, the panels around the edge step back from the scene.
	var talking := GameState.dialogue_active
	if talking:
		_size_dialogue()
	for piece: Control in [_hud_top, compass_arrow, navigation_label, combat_status_label, next_objective_button, interaction_button]:
		if is_instance_valid(piece):
			piece.modulate.a = 0.0 if talking else 1.0
	var menu_open: bool = covered or (is_instance_valid(interaction_menu) and interaction_menu.visible)
	if menu_open and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if mobile_controls.visible == covered:
		mobile_controls.visible = not covered
		if covered:
			mobile_controls.call("release_all")

func _watch_dialogue(delta: float) -> void:
	if not GameState.dialogue_active:
		_dialogue_end_timer = 0.0
		return
	# Story narration has nobody to walk away from; it waits for CONTINUE.
	if GameState.dialogue_npc_id.is_empty():
		return
	var speaker := _find_nearest_talkable_npc(9.0, GameState.dialogue_npc_id)
	if not is_instance_valid(speaker):
		_close_character_dialogue()
		return
	# After a goodbye the panel closes by itself.
	if GameState.dialogue_choices.is_empty():
		_dialogue_end_timer += delta
		if _dialogue_end_timer > 2.2:
			_close_character_dialogue()
	else:
		_dialogue_end_timer = 0.0

func _toggle_map() -> void:
	if is_instance_valid(map_panel):
		map_panel.visible = not map_panel.visible
		if map_panel.visible and is_instance_valid(map_view):
			# Above every HUD button, so none of them steals a tap on the map.
			map_panel.move_to_front()
			if is_instance_valid(phone_panel):
				phone_panel.visible = false
			_fill_places()
			map_view.recentre()
			map_view.queue_redraw()

func _toggle_phone() -> void:
	if is_instance_valid(phone_panel):
		phone_panel.visible = not phone_panel.visible
		if phone_panel.visible:
			phone_panel.move_to_front()
			phone_panel.modulate.a = 0.0
			phone_panel.create_tween().tween_property(phone_panel, "modulate:a", 1.0, 0.18)
		_refresh_hud()

func _create_title_marker() -> void:
	var label := Label3D.new()
	label.text = "INFINITY CITY  |  CENTRAL DISTRICT"
	label.font_size = 42
	label.modulate = Color(0.95, 0.78, 0.38)
	label.position = Vector3(0, 8, -18)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func _create_mobile_controls() -> void:
	mobile_controls = MOBILE_CONTROLS_SCENE.instantiate()
	add_child(mobile_controls)


func _has_equipped_weapon() -> bool:
	return not GameState.equipped_weapon_id.is_empty() and int(GameState.weapon_inventory.get(GameState.equipped_weapon_id, 0)) > 0


func _fire_at_aimed_target() -> void:
	combat.primary()


func _find_melee_target() -> Node3D:
	if not is_instance_valid(GameState.player):
		return null
	var visual := GameState.player.get_node_or_null("HumanVisual") as Node3D
	var forward := Vector3.ZERO
	if is_instance_valid(visual):
		forward = -visual.global_transform.basis.z
		forward.y = 0.0
		forward = forward.normalized()
	var nearest: Node3D
	var nearest_distance := 2.65
	for candidate in get_tree().get_nodes_in_group("talkable_npcs"):
		if not candidate is Node3D:
			continue
		var npc := candidate as Node3D
		var offset := npc.global_position - GameState.player.global_position
		var flat_offset := Vector3(offset.x, 0.0, offset.z)
		var distance := flat_offset.length()
		if distance > nearest_distance or absf(offset.y) > 1.8:
			continue
		if forward.length() > 0.1 and forward.dot(flat_offset.normalized()) < 0.05:
			continue
		nearest = npc
		nearest_distance = distance
	return nearest


func _perform_melee_attack() -> void:
	combat.strike(false)


func repair_active_vehicle() -> void:
	if not is_instance_valid(owned_vehicle):
		GameState.set_notice("No active vehicle is available for repair.")
		return
	if is_instance_valid(owned_vehicle.get("driver")):
		GameState.set_notice("Park and exit your vehicle before requesting repairs.")
		return
	var condition := float(owned_vehicle.get("vehicle_condition"))
	if condition >= 99.5:
		GameState.set_notice("%s is already in good condition." % str(owned_vehicle.get("display_name")))
		return
	var repair_cost := maxi(75, roundi((100.0 - condition) * 12.0))
	if GameState.wallet < repair_cost:
		GameState.set_notice("The mobile mechanic needs $%d. Your available cash is $%d." % [repair_cost, GameState.wallet])
		return
	GameState.wallet -= repair_cost
	owned_vehicle.call("repair_vehicle")
	GameState.save_game()
	GameState.set_notice("Mobile mechanic repaired %s for $%d. Vehicle condition: 100%%." % [str(owned_vehicle.get("display_name")), repair_cost])


func _note_car_spot() -> void:
	if is_instance_valid(owned_vehicle) and spawned_vehicle_id == GameState.active_vehicle_id:
		GameState.car_spot = [spawned_vehicle_id, owned_vehicle.global_position, owned_vehicle.rotation.y]

func _sync_owned_vehicle() -> void:
	if GameState.active_vehicle_id.is_empty():
		if is_instance_valid(owned_vehicle):
			owned_vehicle.queue_free()
		owned_vehicle = null
		spawned_vehicle_id = ""
		if is_instance_valid(drive_button):
			drive_button.visible = false
		if is_instance_valid(exit_vehicle_button):
			exit_vehicle_button.visible = false
		if is_instance_valid(vehicle_speed_label):
			vehicle_speed_label.visible = false
		return
	if is_instance_valid(owned_vehicle) and spawned_vehicle_id != GameState.active_vehicle_id:
		owned_vehicle.queue_free()
		owned_vehicle = null
	if not is_instance_valid(owned_vehicle):
		owned_vehicle = CharacterBody3D.new()
		owned_vehicle.set_script(OWNED_VEHICLE_SCRIPT)
		owned_vehicle.name = "PlayerOwnedVehicle"
		owned_vehicle.set("vehicle_id", GameState.active_vehicle_id)
		spawned_vehicle_id = GameState.active_vehicle_id
		var vehicle_info: Dictionary = GameState.VEHICLE_CATALOG.get(GameState.active_vehicle_id, {})
		owned_vehicle.set("display_name", str(vehicle_info.get("name", "Owned Car")))
		var palette := [Color(0.12,0.32,0.62),Color(0.62,0.12,0.1),Color(0.18,0.42,0.3),Color(0.72,0.62,0.28)]
		var vehicle_index := maxi(0, GameState.VEHICLE_CATALOG.keys().find(GameState.active_vehicle_id))
		owned_vehicle.set("paint_color", palette[posmod(vehicle_index, palette.size())])
		# Dedicated forecourt bay east of the dealership footprint, clear of the avenue.
		owned_vehicle.position = Vector3(88.5, 0.0, -15.0)
		owned_vehicle.set("locked", GameState.car_is_locked)
		var spot: Array = GameState.car_spot
		if spot.size() == 3 and str(spot[0]) == GameState.active_vehicle_id:
			owned_vehicle.position = spot[1]
			owned_vehicle.rotation.y = float(spot[2])
		add_child(owned_vehicle)
	if is_instance_valid(drive_button):
		var driving := is_instance_valid(owned_vehicle.get("driver"))
		var car_distance := GameState.player.global_position.distance_to(owned_vehicle.global_position) if is_instance_valid(GameState.player) else INF
		var close_to_car := car_distance <= 4.5
		drive_button.visible = close_to_car and not driving
		var marker := owned_vehicle.get_node_or_null("VehicleMarker") as Label3D
		if is_instance_valid(marker):
			marker.visible = not driving and car_distance <= 40.0
			marker.text = "LOCKED CAR" if GameState.car_is_locked else "YOUR CAR"
		drive_button.text = "UNLOCK & DRIVE" if GameState.car_is_locked else "DRIVE CAR"
		exit_vehicle_button.visible = driving
		vehicle_speed_label.visible = driving
		if driving:
			var speed := float(owned_vehicle.get("current_speed"))
			var gear := "R" if speed < -0.2 else "D"
			vehicle_speed_label.text = "%s  •  %d km/h" % [gear, roundi(absf(speed) * 3.6)]

# Sets the car down just ahead of the player, broadside so the door is to hand.
# If something is in the way it tries close by, turning round the player.
func _park_in_front(player: Node3D) -> bool:
	var facing: Vector2 = MAP_SCRIPT.player_heading()
	if facing.length_squared() < 0.5:
		facing = Vector2(0, -1)
	var shape := BoxShape3D.new()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1 | BuildingBlocks.LAYER
	var skip: Array[RID] = [(player as CollisionObject3D).get_rid(), (owned_vehicle as CollisionObject3D).get_rid()]
	query.exclude = skip
	var space := get_world_3d().direct_space_state
	for turn in [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0, 135.0, -135.0, 180.0]:
		var toward := facing.rotated(deg_to_rad(turn))
		# Broadside first, then nose-on where the gap is narrow.
		for option in [[3.0, true], [3.8, false], [4.3, true]]:
			var spot: Vector2 = Vector2(player.global_position.x, player.global_position.z) + toward * float(option[0])
			var forward: Vector2 = Vector2(-toward.y, toward.x) if option[1] else toward
			var yaw := atan2(forward.x, forward.y)
			shape.size = Vector3(2.3, 1.0, 4.6)
			query.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(spot.x, player.global_position.y + 0.9, spot.y))
			if BuildingBlocks.inside(spot, 1.0) or WorldData.near_river(spot, 1.0) or not space.intersect_shape(query, 1).is_empty():
				continue
			owned_vehicle.global_position = Vector3(spot.x, 0.0, spot.y)
			owned_vehicle.rotation.y = yaw
			owned_vehicle.set("current_speed", 0.0)
			_sync_owned_vehicle()
			GameState.set_notice("Your %s is right in front of you." % str(owned_vehicle.get("display_name")))
			return true
	return false


# Brings any registered car to the player.
func call_vehicle(vehicle_id: String) -> bool:
	var player := GameState.player
	if not GameState.owned_vehicles.has(vehicle_id) or not is_instance_valid(player):
		return false
	if GameState.is_in_prison:
		GameState.set_notice("Cars cannot be delivered to the correctional facility.")
		return false
	if not current_building_id.is_empty():
		GameState.set_notice("Step outside first, then call your car.")
		return false
	if is_instance_valid(boarded_taxi) or (is_instance_valid(owned_vehicle) and is_instance_valid(owned_vehicle.get("driver"))):
		GameState.set_notice("Leave your current vehicle before calling another.")
		return false
	GameState.active_vehicle_id = vehicle_id
	# Delivered locked, so a parked car cannot be stolen; DRIVE unlocks it.
	GameState.car_is_locked = true
	GameState.car_is_parked = true
	_sync_owned_vehicle()
	var here := Vector2(player.global_position.x, player.global_position.z)
	if _park_in_front(player):
		return true
	var road := ROUTER.kerb(here)
	var vertical := is_equal_approx(road.x, ROUTER.nearest_road(road.x))
	var along := Vector2(0.0, 1.0) if vertical else Vector2(1.0, 0.0)
	var across := Vector2(1.0, 0.0) if vertical else Vector2(0.0, 1.0)
	var side := signf((here - road).dot(across))
	if side == 0.0:
		side = 1.0
	# Park on the player's side of the street, never on top of them.
	var spot := road + across * side * 2.4
	for step in [0.0, 5.0, -5.0, 10.0, -10.0]:
		var candidate: Vector2 = road + across * side * 2.4 + along * float(step)
		var clear := candidate.distance_to(here) > 3.2
		for other in get_tree().get_nodes_in_group("road_vehicles"):
			if Vector2(other.global_position.x, other.global_position.z).distance_to(candidate) < 5.0:
				clear = false
		if clear:
			spot = candidate
			break
	owned_vehicle.global_position = Vector3(spot.x, 0.05, spot.y)
	owned_vehicle.rotation = Vector3(0.0, 0.0 if vertical else PI * 0.5, 0.0)
	owned_vehicle.set("velocity", Vector3.ZERO)
	owned_vehicle.set("current_speed", 0.0)
	owned_vehicle.set("locked", true)
	AudioManager.play_horn_at(owned_vehicle)
	var info: Dictionary = GameState.VEHICLE_CATALOG.get(vehicle_id, {})
	GameState.set_notice("Your %s has arrived, %dm away. Walk over and tap UNLOCK & DRIVE." % [str(info.get("name", "car")), roundi(spot.distance_to(here))])
	navigation_user_selected = false
	GameState.save_game()
	return true

func _toggle_vehicle_entry() -> void:
	if GameState.is_in_prison:
		return
	if not is_instance_valid(owned_vehicle) or not is_instance_valid(GameState.player):
		return
	if GameState.car_is_locked:
		GameState.unlock_owned_car()
	var entered := bool(owned_vehicle.call("enter_vehicle", GameState.player, self))
	if entered:
		GameState.set_notice("You are in the driver's seat. Use the left joystick to steer and accelerate, or the on-screen GAS and BRAKE controls.")
	_sync_owned_vehicle()

func _exit_owned_vehicle() -> void:
	if is_instance_valid(owned_vehicle):
		owned_vehicle.call("exit_vehicle")
	_sync_owned_vehicle()


func _create_home_interior(home_name: String) -> Vector3:
	if is_instance_valid(current_home_interior):
		current_home_interior.queue_free()
	home_interior_counter += 1
	var room_origin := Vector3(260.0 + float(home_interior_counter) * 32.0, 0.0, 900.0)
	current_home_interior = Node3D.new()
	current_home_interior.name = "HomeInterior_" + str(home_interior_counter)
	current_home_interior.position = room_origin
	add_child(current_home_interior)
	_add_interior_box(current_home_interior, "Floor", Vector3(12.0,0.3,10.0), Vector3(0.0,-0.15,0.0), Color(0.34,0.25,0.18), true)
	_add_interior_box(current_home_interior, "BackWall", Vector3(12.0,3.4,0.25), Vector3(0.0,1.55,-5.0), Color(0.72,0.66,0.56), true)
	_add_interior_box(current_home_interior, "LeftWall", Vector3(0.25,3.4,10.0), Vector3(-6.0,1.55,0.0), Color(0.68,0.62,0.54), true)
	_add_interior_box(current_home_interior, "RightWall", Vector3(0.25,3.4,10.0), Vector3(6.0,1.55,0.0), Color(0.68,0.62,0.54), true)
	_add_interior_box(current_home_interior, "FrontWall", Vector3(12.0,3.4,0.25), Vector3(0.0,1.55,5.0), Color(0.72,0.66,0.56), true)
	_add_interior_box(current_home_interior, "FrontDoor", Vector3(1.35,2.25,0.10), Vector3(0.0,1.12,4.82), Color(0.20,0.12,0.08), false)
	_add_interior_box(current_home_interior, "Ceiling", Vector3(12.0,0.2,10.0), Vector3(0.0,3.35,0.0), Color(0.76,0.73,0.66), false)
	_add_interior_box(current_home_interior, "Sofa", Vector3(3.0,0.5,1.15), Vector3(-2.6,0.25,-2.0), Color(0.18,0.28,0.34), false)
	_add_interior_box(current_home_interior, "SofaBack", Vector3(3.0,0.6,0.28), Vector3(-2.6,0.75,-2.5), Color(0.18,0.28,0.34), false)
	Seating.add(current_home_interior, Vector3(-2.6,0.5,-1.9), Vector3(0,0,1), 3.0, 0.9)
	Seating.add(current_home_interior, Vector3(3.2,0.78,-2.5), Vector3(0,0,-1), 2.55, 2.8, true, Vector3(-1,0,0)).set_meta("sleep", true)
	_add_interior_box(current_home_interior, "CoffeeTable", Vector3(1.8,0.35,0.9), Vector3(-2.4,0.55,0.0), Color(0.28,0.16,0.09), false)
	_add_interior_box(current_home_interior, "BedBase", Vector3(2.7,0.55,3.0), Vector3(3.2,0.28,-2.5), Color(0.34,0.28,0.22), false)
	_add_interior_box(current_home_interior, "BedMattress", Vector3(2.55,0.22,2.8), Vector3(3.2,0.67,-2.5), Color(0.78,0.78,0.72), false)
	_add_interior_box(current_home_interior, "KitchenCounter", Vector3(3.4,0.95,0.8), Vector3(3.7,0.48,3.7), Color(0.28,0.31,0.32), false)
	_add_interior_box(current_home_interior, "DiningTable", Vector3(2.0,0.75,1.5), Vector3(-2.6,0.38,3.0), Color(0.34,0.20,0.11), false)
	var title := Label3D.new()
	title.text = home_name.to_upper()
	title.position = Vector3(0.0,3.0,-4.7)
	title.font_size = 24
	title.modulate = Color(0.96,0.82,0.54)
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	current_home_interior.add_child(title)
	DECOR.dress_room(current_home_interior, 12.0, 10.0, -0.19, Color(0.55, 0.2, 0.18), true)
	return room_origin + Vector3(0.0,0.2,4.0)

func _add_interior_box(parent: Node3D, object_name: String, dimensions: Vector3, at: Vector3, tint: Color, solid: bool) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = object_name
	var box_mesh := Shapes.box(dimensions)
	mesh_node.mesh = box_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.78
	mesh_node.material_override = material
	mesh_node.position = at
	parent.add_child(mesh_node)
	if solid:
		var body := StaticBody3D.new()
		body.name = object_name + "Collision"
		body.position = at
		parent.add_child(body)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = dimensions
		collision.shape = shape
		body.add_child(collision)

func request_taxi_pickup() -> void:
	if GameState.is_in_prison:
		return
	if not is_instance_valid(GameState.player):
		GameState.set_notice("Taxi request unavailable: player position is not ready.")
		return
	var nearest: Node3D
	var best_distance := INF
	for candidate in get_tree().get_nodes_in_group("city_taxis"):
		if not is_instance_valid(candidate) or not candidate.has_method("dispatch_pickup"):
			continue
		if not bool(candidate.get("available")) or bool(candidate.get("trip_active")):
			continue
		var distance := GameState.player.global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest = candidate
	if not is_instance_valid(nearest):
		GameState.set_notice("No taxi is available right now. Try a taxi rank or request again later.")
		return
	if nearest.call("dispatch_pickup", GameState.player.global_position):
		GameState.set_notice("Taxi requested. Your driver is on the way from the nearest taxi rank.")

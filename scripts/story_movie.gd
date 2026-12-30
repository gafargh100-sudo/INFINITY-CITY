extends CanvasLayer

# The chapter movies: short scenes acted out in the city before the player gets
# the next objective. The player can watch them, tap through them or skip.
# The city is paused while one is on screen.

signal finished

const SCRIPTS := preload("res://scripts/story_movie_scripts.gd")
const BODY_ANIMATOR := preload("res://scripts/body_animator.gd")
const WARDROBE := preload("res://scripts/character_wardrobe.gd")

# Who can appear. "asset" is the character model, "female" picks the stand-in
# figure used until that model has been downloaded.
const CAST := {
	"musty": {"name": "Musty", "asset": "casual-man", "identity": "franklin", "female": false, "color": Color(0.20, 0.34, 0.62)},
	"brad": {"name": "Brad", "asset": "business-man", "identity": "brad", "female": false, "color": Color(0.16, 0.18, 0.22)},
	"maya": {"name": "Maya", "asset": "casual-woman", "identity": "maya", "female": true, "color": Color(0.78, 0.30, 0.48)},
	"daniel": {"name": "Daniel", "asset": "casual-man", "identity": "stranger_1", "female": false, "color": Color(0.24, 0.55, 0.36)},
	"amina": {"name": "Amina", "asset": "business-woman", "identity": "stranger_2", "female": true, "color": Color(0.90, 0.90, 0.94)},
	"grace": {"name": "Grace", "asset": "runner-woman", "identity": "stranger_6", "female": true, "color": Color(0.30, 0.62, 0.52)},
}

var playing := false
var line_index := 0
var lines: Array = []

var _chapter := 0
var _stage: Node3D
var _camera: Camera3D
var _previous_camera: Camera3D
var _actors: Dictionary = {}
var _set: Dictionary = {}
var _hidden: Array[Node3D] = []
var _time_left := 0.0
var _shot_time := 0.0
var _shot_from := Vector3.ZERO
var _shot_to := Vector3.ZERO
var _shot_look := Vector3.ZERO
var _speaking: Node3D
var _prompt: Control
var _screen: Control
var _name_label: Label
var _line_label: Label
var _progress: ProgressBar
var _fade: ColorRect


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_prompt()
	_build_screen()
	visible = false
	CharacterAssets.asset_ready.connect(_on_asset_ready)


# The city is paused, so it cannot tidy its own buttons away.
func _show_city_controls(wanted: bool) -> void:
	for property in ["hud_layer", "mobile_controls"]:
		var layer_node: Variant = get_parent().get(property)
		if is_instance_valid(layer_node):
			layer_node.visible = wanted
	var controls: Variant = get_parent().get("mobile_controls")
	if not wanted and is_instance_valid(controls):
		controls.call("release_all")


# Swaps a stand-in for the real person if the download finishes mid-scene.
func _on_asset_ready(asset_id: String) -> void:
	for id in _actors:
		var actor: Node3D = _actors[id]
		if str(CAST[id].asset) != asset_id or actor.has_meta("model"):
			continue
		var replacement := _make_actor(str(id))
		if not replacement.has_meta("model"):
			replacement.free()
			continue
		_stage.add_child(replacement)
		replacement.global_transform = actor.global_transform
		if _speaking == actor:
			_speaking = replacement
		_actors[id] = replacement
		actor.queue_free()


## Asks the player whether to watch the chapter movie or go straight to the mission.
func offer(chapter: int, heading: String) -> void:
	if playing or not SCRIPTS.has_movie(chapter):
		return
	_chapter = chapter
	playing = true
	visible = true
	get_tree().paused = true
	_show_city_controls(false)
	CharacterAssets.process_mode = Node.PROCESS_MODE_ALWAYS
	for id in CAST:
		CharacterAssets.request_character_model(str(CAST[id].asset))
	(_prompt.get_node("Box/Column/Title") as Label).text = heading
	_prompt.visible = true
	_screen.visible = false


func watch() -> void:
	if not playing or not _prompt.visible:
		return
	_prompt.visible = false
	_screen.visible = true
	lines = SCRIPTS.movie(_chapter)
	line_index = -1
	_previous_camera = get_viewport().get_camera_3d()
	_stage = Node3D.new()
	_stage.name = "StoryMovieStage"
	_stage.process_mode = Node.PROCESS_MODE_ALWAYS
	get_parent().add_child(_stage)
	_camera = Camera3D.new()
	_camera.fov = 48.0
	_stage.add_child(_camera)
	_camera.make_current()
	_next_line()


## Ends the prompt or the movie and hands the city back to the player.
func close() -> void:
	if not playing:
		return
	playing = false
	visible = false
	for node in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_hidden.clear()
	_actors.clear()
	_set = {}
	_speaking = null
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	if is_instance_valid(_stage):
		_stage.queue_free()
	_stage = null
	_show_city_controls(true)
	get_tree().paused = false
	finished.emit()


## Total running time of a chapter movie if nobody taps.
static func running_time(chapter: int) -> float:
	var total := 0.0
	for line in SCRIPTS.movie(chapter):
		total += line_time(str(line.text))
	return total


static func line_time(text: String) -> float:
	return clampf(2.4 + float(text.split(" ", false).size()) * 0.36, 4.5, 9.0)


func _process(delta: float) -> void:
	if not playing or not _screen.visible:
		return
	_time_left -= delta
	_shot_time += delta
	if is_instance_valid(_camera):
		var glide := clampf(_shot_time / 9.0, 0.0, 1.0)
		_camera.global_position = _shot_from.lerp(_shot_to, glide)
		_camera.look_at(_shot_look)
	if is_instance_valid(_speaking) and not _speaking.has_meta("model"):
		_speaking.get_child(0).position.y = absf(sin(_shot_time * 5.0)) * 0.015
	_fade.color.a = maxf(0.0, _fade.color.a - delta * 2.2)
	_progress.value = float(line_index) + 1.0 - clampf(_time_left / line_time(str(lines[line_index].text)), 0.0, 1.0)
	if _time_left <= 0.0:
		_next_line()


func _next_line() -> void:
	line_index += 1
	if line_index >= lines.size():
		close()
		return
	var line: Dictionary = lines[line_index]
	if line.has("set"):
		_dress_set(line)
		_fade.color.a = 1.0
	_time_left = line_time(str(line.text))
	_shot_time = 0.0
	var who := str(line.get("who", ""))
	_name_label.text = str(CAST.get(who, {}).get("name", "")).to_upper()
	_name_label.visible = not _name_label.text.is_empty()
	_line_label.text = str(line.text)
	_progress.max_value = lines.size()
	_speaking = _actors.get(who)
	for id in _actors:
		var actor: Node3D = _actors[id]
		_pose(actor, str(line.get("poses", {}).get(id, "talk" if id == who else "listen")))
	_frame_shot(str(line.get("shot", "close" if is_instance_valid(_speaking) else "wide")))


# A set is a place in the city with the actors who are standing there.
func _dress_set(line: Dictionary) -> void:
	for actor in _actors.values():
		actor.queue_free()
	_actors.clear()
	_set = SCRIPTS.SETS[str(line.set)]
	var centre: Vector3 = _set.at
	var cast: Array = line.cast
	var along: Vector3 = (_set.open as Vector3).cross(Vector3.UP).normalized()
	for index in cast.size():
		var spread := (float(index) - float(cast.size() - 1) * 0.5) * 1.8
		var actor := _make_actor(str(cast[index]))
		_stage.add_child(actor)
		actor.global_position = centre + along * spread
		# Turn partly to each other and partly to the camera side.
		var toward: Vector3 = (_set.open as Vector3) - along * signf(spread) * 1.2
		actor.rotation.y = atan2(-toward.x, -toward.z)
		_actors[str(cast[index])] = actor
	_clear_the_frame(centre)


# Passers-by, the player and parked traffic would otherwise stand in the shot.
func _clear_the_frame(centre: Vector3) -> void:
	for node in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_hidden.clear()
	var extras: Array = get_tree().get_nodes_in_group("talkable_npcs")
	extras.append(GameState.player)
	for vehicle in get_parent().get_children():
		if vehicle is CharacterBody3D and not vehicle in extras:
			extras.append(vehicle)
	for node in extras:
		if is_instance_valid(node) and node.visible and node.global_position.distance_to(centre) < 14.0:
			node.visible = false
			_hidden.append(node)


func _frame_shot(kind: String) -> void:
	var centre: Vector3 = _set.at
	var open: Vector3 = (_set.open as Vector3).normalized()
	var along := open.cross(Vector3.UP).normalized()
	var chest := Vector3.UP * 1.25
	var side := 1.0 if line_index % 2 == 0 else -1.0
	match kind:
		"sky":
			_shot_from = centre + open * 16.0 + along * 10.0 + Vector3.UP * 15.0
			_shot_to = centre + open * 11.0 + along * 3.0 + Vector3.UP * 7.0
			_shot_look = centre + chest
		"wide":
			_shot_from = centre + open * 5.6 + along * 2.2 * side + Vector3.UP * 1.9
			_shot_to = centre + open * 5.0 + along * 0.8 * side + Vector3.UP * 1.7
			_shot_look = centre + Vector3.UP * 1.0
		_:
			var face: Vector3 = _speaking.global_position if is_instance_valid(_speaking) else centre
			var forward := -_speaking.global_basis.z if is_instance_valid(_speaking) else open
			_shot_from = face + forward * 2.5 + along * 0.35 * side + Vector3.UP * 1.6
			_shot_to = face + forward * 2.0 + along * 0.2 * side + Vector3.UP * 1.55
			_shot_look = face + Vector3.UP * 1.38
	_camera.global_position = _shot_from
	_camera.look_at(_shot_look)


func _make_actor(id: String) -> Node3D:
	var info: Dictionary = CAST[id]
	var actor := Node3D.new()
	actor.name = id
	var model: Node3D = CharacterAssets.get_character_model(str(info.asset))
	if model == null:
		actor.add_child(_stand_in(info))
		return actor
	model.scale = Vector3.ONE * 0.94
	model.rotation.y = PI
	WARDROBE.apply(model, str(info.identity), str(info.asset))
	actor.add_child(model)
	actor.set_meta("model", true)
	actor.set_meta("animator", BODY_ANIMATOR.attach(model))
	return actor


func _pose(actor: Node3D, pose: String) -> void:
	if actor.has_meta("animator"):
		(actor.get_meta("animator") as Node).call("set_pose", pose)


# A simple figure, clearly a man or a woman, for a phone that is still downloading.
func _stand_in(info: Dictionary) -> Node3D:
	var figure := Node3D.new()
	var female := bool(info.female)
	var cloth := _material(info.color)
	var skin := _material(Color(0.42, 0.28, 0.19))
	var dark := _material(Color(0.07, 0.06, 0.06))
	for x in [-0.11, 0.11]:
		_part(figure, _cylinder(0.085, 0.085, 0.82), Vector3(x, 0.41, 0.0), dark)
		_part(figure, _cylinder(0.055, 0.055, 0.66), Vector3(x * 2.6, 1.12, 0.0), skin)
	_part(figure, _cylinder(0.19 if female else 0.25, 0.17, 0.66), Vector3(0.0, 1.15, 0.0), cloth)
	if female:
		_part(figure, _cylinder(0.18, 0.34, 0.45), Vector3(0.0, 0.72, 0.0), cloth)
	var head := SphereMesh.new()
	head.radius = 0.15
	head.height = 0.32
	_part(figure, head, Vector3(0.0, 1.66, 0.0), skin)
	var hair := SphereMesh.new()
	hair.radius = 0.165
	hair.height = 0.46 if female else 0.2
	_part(figure, hair, Vector3(0.0, 1.66 if female else 1.77, 0.06 if female else 0.01), dark)
	return figure


func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	return mesh


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material


func _part(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.material_override = material
	parent.add_child(part)


# --- Screen ---------------------------------------------------------------

func _build_prompt() -> void:
	_prompt = Control.new()
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_prompt)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.03, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_prompt.add_child(shade)
	var box := CenterContainer.new()
	box.name = "Box"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_prompt.add_child(box)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 18)
	box.add_child(column)
	var title := Label.new()
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48))
	column.add_child(title)
	column.add_child(_button("▶  WATCH THE STORY", watch, Vector2(420, 76), "Watch"))
	column.add_child(_button("SKIP TO MISSION", close, Vector2(420, 66), "Skip"))


func _build_screen() -> void:
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen)
	# Tapping anywhere moves to the next line.
	var tap := Button.new()
	tap.name = "Tap"
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	tap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state in ["normal", "hover", "pressed", "focus"]:
		tap.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	tap.pressed.connect(func() -> void:
		if _shot_time > 0.4:
			_next_line())
	_screen.add_child(tap)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_fade)
	_bar(0.0, 0.0, 0.0, 54.0)
	_bar(0.74, 1.0, 0.0, 0.0)
	_name_label = _text(0.76, 0.82, 24, Color(1.0, 0.82, 0.48))
	_line_label = _text(0.82, 0.95, 24, Color(0.96, 0.96, 0.96))
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.anchor_left = 0.25
	_progress.anchor_right = 0.75
	_progress.anchor_top = 0.97
	_progress.anchor_bottom = 0.98
	_screen.add_child(_progress)
	var skip := _button("SKIP MOVIE  ▶▶", close, Vector2(210, 46), "SkipMovie")
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -226.0
	skip.offset_right = -16.0
	skip.offset_top = 4.0
	skip.offset_bottom = 50.0
	_screen.add_child(skip)


func _button(text: String, action: Callable, size: Vector2, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = size
	button.add_theme_font_size_override("font_size", 22 if size.y > 50.0 else 17)
	button.pressed.connect(action)
	return button


func _bar(top: float, bottom: float, offset_top: float, offset_bottom: float) -> void:
	var bar := ColorRect.new()
	bar.color = Color(0.01, 0.012, 0.02, 0.9)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.anchor_right = 1.0
	bar.anchor_top = top
	bar.anchor_bottom = bottom
	bar.offset_top = offset_top
	bar.offset_bottom = offset_bottom
	_screen.add_child(bar)


func _text(top: float, bottom: float, size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.anchor_left = 0.08
	label.anchor_right = 0.92
	label.anchor_top = top
	label.anchor_bottom = bottom
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	_screen.add_child(label)
	return label

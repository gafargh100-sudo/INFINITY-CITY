extends Node
## Story-focused cutscene director: letterbox framing and deliberate actor-to-actor camera cuts.

var _playing: bool = false
var _layer: CanvasLayer
var _top_bar: ColorRect
var _bottom_bar: ColorRect
var _title: Label
var _subtitle: Label
var _active_player: Node3D
var _active_actor: Node3D
var _run := 0
var _started_ms := 0

func _ready() -> void:
	_build_overlay()

func is_playing() -> bool:
	return _playing

func _build_overlay() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "StoryCinematicOverlay"
	_layer.layer = 90
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	_top_bar = ColorRect.new()
	_top_bar.color = Color(0.015, 0.018, 0.025, 0.94)
	_top_bar.anchor_right = 1.0
	_top_bar.offset_bottom = 42.0
	_top_bar.custom_minimum_size = Vector2(0.0, 42.0)
	root.add_child(_top_bar)
	_bottom_bar = ColorRect.new()
	_bottom_bar.color = Color(0.015, 0.018, 0.025, 0.94)
	_bottom_bar.anchor_top = 1.0
	_bottom_bar.anchor_right = 1.0
	_bottom_bar.anchor_bottom = 1.0
	_bottom_bar.offset_top = -42.0
	root.add_child(_bottom_bar)
	_title = Label.new()
	_title.anchor_left = 0.08
	_title.anchor_top = 0.72
	_title.anchor_right = 0.92
	_title.anchor_bottom = 0.80
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48))
	root.add_child(_title)
	_subtitle = Label.new()
	_subtitle.anchor_left = 0.08
	_subtitle.anchor_top = 0.80
	_subtitle.anchor_right = 0.92
	_subtitle.anchor_bottom = 0.87
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle.add_theme_color_override("font_color", Color(0.94, 0.94, 0.94))
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Outlined so story text reads over bright streets.
	for label in [_title, _subtitle]:
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
		label.add_theme_constant_override("outline_size", 8)
	_subtitle.add_theme_font_size_override("font_size", 20)
	root.add_child(_subtitle)
	var skip := Label.new()
	skip.text = "TAP TO SKIP"
	skip.anchor_left = 0.7
	skip.anchor_top = 1.0
	skip.anchor_right = 0.98
	skip.anchor_bottom = 1.0
	skip.offset_top = -36.0
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip.add_theme_font_size_override("font_size", 16)
	root.add_child(skip)
	_layer.visible = false

func _input(event: InputEvent) -> void:
	# A moment's grace, so a thumb already on the screen does not skip it.
	if not _playing or Time.get_ticks_msec() - _started_ms < 700:
		return
	if (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed:
		get_viewport().set_input_as_handled()
		skip_cutscene()

func skip_cutscene() -> void:
	if not _playing:
		return
	if is_instance_valid(_active_player):
		_active_player.set("cinematic_time_remaining", 0.0)
		_active_player.set("cinematic_camera_override", false)
	_finish(_active_player)

func play_mission_intro(player: Node3D, featured_actor: Node3D, title: String, subtitle: String, lines: Array = []) -> void:
	if _playing or not is_instance_valid(player):
		return
	_playing = true
	_run += 1
	var run := _run
	_started_ms = Time.get_ticks_msec()
	_active_player = player
	_active_actor = featured_actor
	_layer.visible = true
	_title.text = title
	_subtitle.text = subtitle
	_set_overlay_alpha(0.0)
	if player.has_method("set_story_cinematic_active"):
		player.call("set_story_cinematic_active", true)
	if player.has_method("set_story_performance_active"):
		player.call("set_story_performance_active", true)
	if player.has_method("set_conversation_performance"):
		player.call("set_conversation_performance", "concerned", "explaining")
	var actor_a := player.global_position + Vector3(0.0, 1.15, 0.0)
	var actor_b := featured_actor.global_position + Vector3(0.0, 1.15, 0.0) if is_instance_valid(featured_actor) else actor_a + Vector3(0.0, 0.0, -3.0)
	if player.has_method("set_story_look_target"):
		player.call("set_story_look_target", actor_b)
	if is_instance_valid(featured_actor):
		if featured_actor.has_method("set_conversation_performance"):
			featured_actor.call("set_conversation_performance", "neutral", "listening")
		if featured_actor.has_method("set_story_performance_active"):
			featured_actor.call("set_story_performance_active", true)
		if featured_actor.has_method("set_story_cinematic_hold"):
			featured_actor.call("set_story_cinematic_hold", true)
		if featured_actor.has_method("set_story_look_target"):
			featured_actor.call("set_story_look_target", actor_a)
	var line := actor_b - actor_a
	line.y = 0.0
	if line.length_squared() < 0.1:
		line = Vector3.FORWARD
	line = line.normalized()
	var side := Vector3.UP.cross(line).normalized()
	var midpoint := (actor_a + actor_b) * 0.5
	await _fade_overlay(0.0, 1.0, 0.35)
	if run != _run:
		return
	if not is_instance_valid(player):
		_finish(player)
		return
	# Establishing two-shot: show both people and enough of their surroundings.
	player.call("play_dialogue_cutscene", midpoint + side * 6.2 + line * 2.0 + Vector3.UP * 2.6, midpoint, 1.65 + 0.9, 1.0)
	await get_tree().create_timer(1.65 + (0.9 if lines.size() > 0 else 0.0)).timeout
	if run != _run:
		return
	if not is_instance_valid(player):
		_finish(player)
		return
	# Featured character close-up, then a reverse over-the-shoulder shot.
	_subtitle.text = str(lines[0]) if lines.size() > 0 else "The people you meet can change your direction."
	player.call("play_dialogue_cutscene", actor_b + side * 2.8 + line * 0.8 + Vector3.UP * 0.9, actor_b, 1.45 + 0.9, 1.0)
	await get_tree().create_timer(1.45 + (0.9 if lines.size() > 0 else 0.0)).timeout
	if run != _run:
		return
	if not is_instance_valid(player):
		_finish(player)
		return
	_subtitle.text = str(lines[1]) if lines.size() > 1 else "What happens next is shaped by your choices."
	player.call("play_dialogue_cutscene", actor_a - side * 2.8 - line * 0.8 + Vector3.UP * 0.9, actor_a, 1.45 + 0.9, -1.0)
	await get_tree().create_timer(1.45 + (0.9 if lines.size() > 0 else 0.0)).timeout
	if run != _run:
		return
	if not is_instance_valid(player):
		_finish(player)
		return
	# Return to a wider two-shot before handing control back.
	player.call("play_dialogue_cutscene", midpoint + side * 4.8 - line * 1.5 + Vector3.UP * 1.8, midpoint, 1.0, -1.0)
	await get_tree().create_timer(1.0).timeout
	if run != _run:
		return
	await _fade_overlay(1.0, 0.0, 0.4)
	if run != _run:
		return
	_finish(player)

# Untyped: the player may already have been freed by a scene change.
func _finish(player: Variant) -> void:
	_run += 1 # Stops the shot sequence that was playing.
	if is_instance_valid(player) and player.has_method("set_story_performance_active"):
		player.call("set_story_performance_active", false)
	if is_instance_valid(player) and player.has_method("set_story_cinematic_active"):
		player.call("set_story_cinematic_active", false)
	if is_instance_valid(_active_actor) and _active_actor.has_method("set_story_performance_active"):
		_active_actor.call("set_story_performance_active", false)
	if is_instance_valid(_active_actor) and _active_actor.has_method("set_story_cinematic_hold"):
		_active_actor.call("set_story_cinematic_hold", false)
	_active_player = null
	_active_actor = null
	_playing = false
	if is_instance_valid(_layer):
		_layer.visible = false

func _set_overlay_alpha(value: float) -> void:
	for control in [_top_bar, _bottom_bar]:
		if is_instance_valid(control):
			var tint: Color = (control as ColorRect).color
			tint.a = value * 0.94
			control.color = tint
	var title_tint := _title.modulate
	title_tint.a = value
	_title.modulate = title_tint
	var subtitle_tint := _subtitle.modulate
	subtitle_tint.a = value
	_subtitle.modulate = subtitle_tint

func _fade_overlay(from_value: float, to_value: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_method(_set_overlay_alpha, from_value, to_value, duration)
	await tween.finished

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
	_subtitle.add_theme_font_size_override("font_size", 16)
	_subtitle.add_theme_color_override("font_color", Color(0.94, 0.94, 0.94))
	root.add_child(_subtitle)
	_layer.visible = false

func play_mission_intro(player: Node3D, featured_actor: Node3D, title: String, subtitle: String) -> void:
	if _playing or not is_instance_valid(player):
		return
	_playing = true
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
	if not is_instance_valid(player):
		_finish(player)
		return
	# Establishing two-shot: show both people and enough of their surroundings.
	player.call("play_dialogue_cutscene", midpoint + side * 6.2 + line * 2.0 + Vector3.UP * 2.6, midpoint, 1.65, 1.0)
	await get_tree().create_timer(1.65).timeout
	if not is_instance_valid(player):
		_finish(player)
		return
	# Featured character close-up, then a reverse over-the-shoulder shot.
	_subtitle.text = "The people you meet can change your direction."
	player.call("play_dialogue_cutscene", actor_b + side * 2.8 + line * 0.8 + Vector3.UP * 0.9, actor_b, 1.45, 1.0)
	await get_tree().create_timer(1.45).timeout
	if not is_instance_valid(player):
		_finish(player)
		return
	_subtitle.text = "What happens next is shaped by your choices."
	player.call("play_dialogue_cutscene", actor_a - side * 2.8 - line * 0.8 + Vector3.UP * 0.9, actor_a, 1.45, -1.0)
	await get_tree().create_timer(1.45).timeout
	if not is_instance_valid(player):
		_finish(player)
		return
	# Return to a wider two-shot before handing control back.
	player.call("play_dialogue_cutscene", midpoint + side * 4.8 - line * 1.5 + Vector3.UP * 1.8, midpoint, 1.0, -1.0)
	await get_tree().create_timer(1.0).timeout
	await _fade_overlay(1.0, 0.0, 0.4)
	_finish(player)

# Untyped: the player may already have been freed by a scene change.
func _finish(player: Variant) -> void:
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

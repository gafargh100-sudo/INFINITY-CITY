extends PanelContainer
## Choice list shown when the interaction button has two or more valid actions.

signal chosen(action_id: String)

var _list: VBoxContainer
var _scroll: ScrollContainer


func _init() -> void:
	name = "InteractionMenu"
	visible = false
	z_index = 120
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.08, 0.12, 0.96)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(14)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var title := Label.new()
	title.text = "WHAT DO YOU WANT TO DO?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	column.add_child(title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = "CANCEL"
	cancel.custom_minimum_size = Vector2(380, 52)
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(close)
	column.add_child(cancel)


func open(actions: Array) -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for action in actions:
		var button := Button.new()
		button.text = str(action.label)
		button.set_meta("action_id", str(action.id))
		button.custom_minimum_size = Vector2(380, 58)
		button.clip_text = true
		button.focus_mode = Control.FOCUS_NONE
		# PASS lets a finger drag scroll a long list.
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.add_theme_font_size_override("font_size", 19)
		button.pressed.connect(_pick.bind(str(action.id)))
		_list.add_child(button)
	var room := get_viewport_rect().size.y - 190.0
	_scroll.custom_minimum_size = Vector2(380, clampf(actions.size() * 66.0, 66.0, maxf(132.0, room)))
	_scroll.scroll_vertical = 0
	visible = true
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	move_to_front()


func option_ids() -> Array:
	return _list.get_children().map(func(button): return str(button.get_meta("action_id")))


func close() -> void:
	visible = false


func _pick(action_id: String) -> void:
	close()
	chosen.emit(action_id)

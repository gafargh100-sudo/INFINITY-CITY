extends Node
## Drives the map and phone with real touch events, the way a finger would.

var city: Node
var failures := 0

func _ready() -> void:
	var existed := FileAccess.file_exists(GameState.SAVE_PATH)
	var backup := FileAccess.get_file_as_bytes(GameState.SAVE_PATH) if existed else PackedByteArray()
	get_tree().root.size = Vector2i(1280, 720)
	# The opening cutscene has its own test; skip it here.
	GameState.story_flags["intro_seen"] = true
	city = load("res://scenes/main.tscn").instantiate()
	add_child(city)
	for i in 1800:
		await get_tree().physics_frame
		if city.navigation_ready:
			break
	await _frames(60)
	await _run()
	city.queue_free()
	await _frames(2)
	if existed:
		var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
		file.store_buffer(backup)
		file.close()
	elif FileAccess.file_exists(GameState.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
	print("INFINITY_CITY_MAP_TESTS: %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame

func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		failures += 1

func _touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = get_tree().root.get_final_transform() * at
	event.pressed = pressed
	Input.parse_input_event(event)

func _tap(at: Vector2) -> void:
	_touch(at, true)
	await _frames(3)
	_touch(at, false)
	await _frames(4)

func _swipe(from: Vector2, to: Vector2) -> void:
	_touch(from, true)
	await _frames(2)
	var last := from
	for step in range(1, 9):
		var next := from.lerp(to, step / 8.0)
		var event := InputEventScreenDrag.new()
		event.index = 0
		event.position = get_tree().root.get_final_transform() * next
		event.relative = get_tree().root.get_final_transform().basis_xform(next - last)
		Input.parse_input_event(event)
		last = next
		await _frames(1)
	_touch(to, false)
	await _frames(4)

func _button(root: Node, starts_with: String) -> Button:
	for button in root.find_children("*", "Button", true, false):
		if button.text.begins_with(starts_with) and button.is_visible_in_tree():
			return button
	return null

func _destination() -> String:
	return str(city.navigation_destination.get("name", ""))

func _run() -> void:
	StoryCinematicDirector.set_process(false)
	GameState.is_in_prison = false
	var intro := _button(city, "GOT IT")
	if intro != null:
		intro.pressed.emit()

	# The map itself.
	city._toggle_map()
	await _frames(8)
	var map: Rect2 = city.map_view.get_global_rect()
	_check(map.size.x > 500.0 and map.size.y > 300.0, "map has room on screen: %s" % str(map.size))
	_check(city.map_panel.get_global_rect().encloses(map), "map stays inside its panel")
	_check(not city.mobile_controls.visible, "joystick steps aside while the map is open")
	await _tap(map.get_center() + Vector2(60, -40))
	_check(not city.map_panel.visible and _destination() != "", "tapping the map sets the GPS: %s" % _destination())
	city._toggle_map()
	await _frames(8)
	# Bottom-left corner sits under the joystick; it must still reach the map.
	city._clear_navigation_destination()
	await _tap(Vector2(map.position.x + 50, map.end.y - 50))
	_check(not city.map_panel.visible and _destination() == "Dropped Pin", "a tap near the joystick corner works: %s" % _destination())
	city._toggle_map()
	await _frames(8)
	# Far enough down that the player has not already arrived there.
	var listed: Button = city.places_column.get_child(5)
	var listed_name := listed.text.get_slice("\n", 0)
	city._clear_navigation_destination()
	await _tap(listed.get_global_rect().get_center())
	_check(city.navigation_user_selected and _destination() == listed_name, "tapping the side list guides to %s: got %s (button %s)" % [listed_name, _destination(), str(listed.get_global_rect())])

	# The phone's full list.
	city._clear_navigation_destination()
	city._toggle_phone()
	await _frames(8)
	var phone = city.phone_panel
	var tile := _button(phone, "◉")
	_check(tile != null, "phone home shows PLACES & GPS")
	await _tap(tile.get_global_rect().get_center())
	_check(phone.current_page == "places", "tapping it opens the list")
	var entries: Array = phone.page_root.get_children().filter(func(node): return node.has_meta("place_id"))
	_check(entries.size() == city.MAP_SCRIPT.LOCATIONS.size(), "every location is listed: %d" % entries.size())
	var view: Rect2 = phone.page_scroll.get_global_rect()
	await _swipe(view.get_center() + Vector2(0, 150), view.get_center() - Vector2(0, 150))
	_check(phone.page_scroll.scroll_vertical > 100 and not city.navigation_user_selected and phone.visible, "swiping scrolls without selecting: %d" % phone.page_scroll.scroll_vertical)
	# A message arriving must not rebuild the list, nor anything under a finger.
	GameState.notice = "A new message while you read the list."
	phone.refresh()
	_check(is_instance_valid(entries[0]) and entries[0].is_inside_tree(), "a new message leaves the place list alone")
	var title: Vector2 = phone.page_title.get_global_rect().get_center()
	_touch(title, true) # A finger resting on the heading, which does nothing.
	await _frames(2)
	GameState.wallet += 1
	phone.refresh()
	_check(is_instance_valid(entries[0]) and entries[0].is_inside_tree(), "the page is not rebuilt under your finger")
	_touch(title, false)
	GameState.wallet -= 1
	await _frames(4)
	entries = phone.page_root.get_children().filter(func(node): return node.has_meta("place_id") and not node.is_queued_for_deletion())
	var far: Button = entries.back()
	phone.page_scroll.ensure_control_visible(far)
	await _frames(4)
	var far_id := str(far.get_meta("place_id"))
	await _tap(far.get_global_rect().get_center())
	_check(city.navigation_user_selected and str(city.navigation_destination.get("id", "")) == far_id, "tapping the farthest place guides there: %s" % _destination())
	_check(not phone.visible and not city.map_panel.visible, "phone closes and the map stays shut")
	await _frames(20)
	_check(city.mobile_controls.visible, "joystick returns afterwards")
	_check(city.navigation_user_selected, "the chosen place is not overridden by the mission")

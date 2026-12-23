extends Control

var zoom: float = 3.0
var pan := Vector2.ZERO
var dragging := false
var last_pointer := Vector2.ZERO
var map_size := Vector2(560, 560)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(true)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.035, 0.075, 0.09, 0.97), true)
	draw_rect(rect, Color(0.28, 0.66, 0.68), false, 3.0)
	var center := size * 0.5 + pan
	var player_pos := Vector2.ZERO
	if is_instance_valid(GameState.player):
		player_pos = Vector2(GameState.player.global_position.x, GameState.player.global_position.z)
	var world_center := player_pos - pan / zoom
	for x in range(-90, 91, 30):
		var sx := center.x + (float(x) - world_center.x) * zoom
		draw_line(Vector2(sx, 0), Vector2(sx, size.y), Color(0.12, 0.20, 0.22), 1.0)
	for z in range(-90, 91, 30):
		var sy := center.y + (float(z) - world_center.y) * zoom
		draw_line(Vector2(0, sy), Vector2(size.x, sy), Color(0.12, 0.20, 0.22), 1.0)
	# Main roads and cross streets from the current Central District layout.
	_draw_world_road(Vector2(0, 0), Vector2(180, 12), world_center, center, Color(0.24, 0.29, 0.32))
	_draw_world_road(Vector2(0, 0), Vector2(12, 180), world_center, center, Color(0.24, 0.29, 0.32))
	for road_x in [-60, -30, 30, 60]:
		_draw_world_road(Vector2(road_x, 0), Vector2(7, 180), world_center, center, Color(0.20, 0.25, 0.28))
	for road_z in [-60, -30, 30, 60]:
		_draw_world_road(Vector2(0, road_z), Vector2(180, 7), world_center, center, Color(0.20, 0.25, 0.28))
	# Building footprints and labels.
	var lots := [Vector2(-22,-22), Vector2(22,-22), Vector2(-22,22), Vector2(22,22), Vector2(-48,-18), Vector2(48,-18), Vector2(-48,18), Vector2(48,18), Vector2(-18,-48), Vector2(18,-48), Vector2(-18,48), Vector2(18,48)]
	for lot in lots:
		var p := _world_to_map(lot, world_center, center)
		draw_rect(Rect2(p - Vector2(5,5) * zoom, Vector2(10,10) * zoom), Color(0.34,0.43,0.48), true)
	# Pedestrian markers.
	for npc in get_tree().get_nodes_in_group("talkable_npcs"):
		if is_instance_valid(npc):
			var npos := Vector2(npc.global_position.x, npc.global_position.z)
			draw_circle(_world_to_map(npos, world_center, center), 5.0, Color(0.25,0.85,0.72))
	# Mission marker.
	if GameState.mission_stage == 1 or GameState.mission_stage == 2:
		var objective := Vector2(GameState.objective_position.x, GameState.objective_position.z)
		draw_circle(_world_to_map(objective, world_center, center), 7.0, Color(1.0,0.68,0.16))
	# Player marker, centered with a heading arrow.
	draw_circle(center, 9.0, Color(0.22,0.68,1.0))
	draw_line(center, center + Vector2(0,-17), Color.WHITE, 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(14, 26), "CENTRAL DISTRICT", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85,0.94,0.95))
	draw_string(ThemeDB.fallback_font, Vector2(14, size.y - 14), "● YOU   ● PEOPLE   ● MISSION", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.86,0.9,0.9))

func _draw_world_road(world_pos: Vector2, world_size: Vector2, world_center: Vector2, map_center: Vector2, color: Color) -> void:
	var top_left := _world_to_map(world_pos - world_size * 0.5, world_center, map_center)
	var rect_size := world_size * zoom
	draw_rect(Rect2(top_left, rect_size), color, true)

func _world_to_map(world_pos: Vector2, world_center: Vector2, map_center: Vector2) -> Vector2:
	return map_center + (world_pos - world_center) * zoom

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			last_pointer = event.position
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = minf(zoom * 1.15, 7.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = maxf(zoom / 1.15, 1.2)
	elif event is InputEventMouseMotion and dragging:
		pan += event.position - last_pointer
		last_pointer = event.position
	elif event is InputEventScreenTouch:
		dragging = event.pressed
		last_pointer = event.position
	elif event is InputEventScreenDrag and dragging:
		pan += event.position - last_pointer
		last_pointer = event.position
	queue_redraw()

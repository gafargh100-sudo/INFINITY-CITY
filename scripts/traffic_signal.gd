extends Node3D

@export var cycle_seconds: float = 18.0
@export var phase_offset: float = 0.0
@export var horizontal_green: bool = true

var elapsed: float = 0.0
var red_lamp: MeshInstance3D
var green_lamp: MeshInstance3D

func _ready() -> void:
	add_to_group("city_traffic_signals")
	_build_lamps()

func _process(delta: float) -> void:
	elapsed = fposmod(elapsed + delta, maxf(2.0, cycle_seconds))
	_update_lamps()

## True for a vehicle about to enter this crossing on red.
func holds(vehicle_position: Vector3, direction: Vector3) -> bool:
	var centre: Vector3 = get_meta("crossing", global_position)
	var offset := centre - vehicle_position
	var horizontal := absf(direction.x) >= absf(direction.z)
	var ahead := offset.x * signf(direction.x) if horizontal else offset.z * signf(direction.z)
	var aside := absf(offset.z) if horizontal else absf(offset.x)
	var line := RoadRouter.city_half_width(centre.x if horizontal else centre.z)
	return ahead > line + 0.5 and ahead < line + 3.5 and aside < 6.0 and not is_green_for(direction)

func is_green_for(direction: Vector3) -> bool:
	var horizontal := absf(direction.x) >= absf(direction.z)
	var first_half := fposmod(elapsed + phase_offset, cycle_seconds) < cycle_seconds * 0.5
	return horizontal == (first_half == horizontal_green)

func _build_lamps() -> void:
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.09
	pole_mesh.bottom_radius = 0.12
	pole_mesh.height = 3.2
	pole.mesh = pole_mesh
	pole.position.y = 1.6
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.12, 0.14, 0.16)
	pole.material_override = pole_mat
	add_child(pole)
	var housing := MeshInstance3D.new()
	var housing_mesh := Shapes.box(Vector3(0.42, 0.92, 0.34))
	housing.mesh = housing_mesh
	housing.position = Vector3(0.0, 3.05, 0.0)
	housing.material_override = pole_mat
	add_child(housing)
	red_lamp = _lamp(Color(0.95, 0.12, 0.08), Vector3(0.0, 3.34, 0.18))
	green_lamp = _lamp(Color(0.12, 0.9, 0.35), Vector3(0.0, 2.76, 0.18))
	_update_lamps()

func _lamp(tint: Color, at: Vector3) -> MeshInstance3D:
	var lamp := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.13
	sphere.height = 0.26
	lamp.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 0.12
	lamp.material_override = material
	lamp.position = at
	add_child(lamp)
	return lamp

func _update_lamps() -> void:
	if not is_instance_valid(red_lamp) or not is_instance_valid(green_lamp):
		return
	var first_half := fposmod(elapsed + phase_offset, cycle_seconds) < cycle_seconds * 0.5
	var green_active := first_half == horizontal_green
	green_lamp.visible = green_active
	red_lamp.visible = not green_active

extends Node
## Moves the sun, sky, haze and window lights with the in-game clock.

var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial
var lit_glass: StandardMaterial3D
var skyline_glass: StandardMaterial3D
var _sky_horizon := Color.BLACK
var _sky_top := Color.BLACK

const NIGHT := {"top": Color(0.04, 0.07, 0.17), "horizon": Color(0.19, 0.24, 0.40), "light": Color(0.62, 0.72, 1.0), "energy": 0.55, "ambient": 1.7}
const DUSK := {"top": Color(0.16, 0.20, 0.42), "horizon": Color(1.0, 0.56, 0.30), "light": Color(1.0, 0.64, 0.38), "energy": 0.95, "ambient": 0.65}
const DAY := {"top": Color(0.16, 0.38, 0.70), "horizon": Color(0.68, 0.80, 0.90), "light": Color(1.0, 0.95, 0.86), "energy": 1.35, "ambient": 0.55}
# hour -> look; values in between are blended.
var keys := [[0.0, NIGHT], [5.0, NIGHT], [6.5, DUSK], [9.0, DAY], [16.0, DAY], [18.25, DUSK], [20.0, NIGHT], [24.0, NIGHT]]

var _elapsed := 1.0

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < 0.5:
		return
	_elapsed = 0.0
	apply(float(GameState.game_hour) + float(GameState.game_minute) / 60.0)

func apply(hour: float) -> void:
	var from: Array = keys[0]
	var to: Array = keys[1]
	for index in range(keys.size() - 1):
		if hour >= keys[index][0] and hour <= keys[index + 1][0]:
			from = keys[index]
			to = keys[index + 1]
			break
	var t := inverse_lerp(from[0], to[0], hour)
	var a: Dictionary = from[1]
	var b: Dictionary = to[1]
	var horizon: Color = a.horizon.lerp(b.horizon, t)
	# Changing the sky rebuilds its reflections, so only do it on a visible shift.
	var top: Color = a.top.lerp(b.top, t)
	if _colour_shift(horizon, _sky_horizon) + _colour_shift(top, _sky_top) > 0.03:
		_sky_horizon = horizon
		_sky_top = top
		sky.set_shader_parameter("top_color", top)
		sky.set_shader_parameter("horizon_color", horizon)
		sky.set_shader_parameter("ground_color", horizon.darkened(0.6))
	env.fog_light_color = horizon
	env.ambient_light_energy = lerpf(a.ambient, b.ambient, t)
	sun.light_color = a.light.lerp(b.light, t)
	sun.light_energy = lerpf(a.energy, b.energy, t)
	# The sun crosses the sky from 6:00 to 19:00; at night it acts as moonlight.
	var arc := clampf((hour - 6.0) / 13.0, 0.0, 1.0)
	var is_day := hour > 6.0 and hour < 19.0
	sun.rotation_degrees = Vector3(-(12.0 + 48.0 * sin(arc * PI)) if is_day else -45.0, lerpf(-80.0, 70.0, arc) if is_day else -30.0, 0.0)
	var darkness := clampf(1.0 - (sun.light_energy - 0.55) / 0.4, 0.0, 1.0)
	lit_glass.emission_energy_multiplier = darkness * 0.85
	if skyline_glass != null:
		skyline_glass.emission_energy_multiplier = darkness * 1.3

func _colour_shift(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)

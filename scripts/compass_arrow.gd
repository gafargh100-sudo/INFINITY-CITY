extends Control

# Screen arrow that points at the next turn, relative to where the camera faces.

var angle := 0.0
var caption := ""


func _draw() -> void:
	var centre := Vector2(size.x * 0.5, 30.0)
	draw_circle(centre, 28.0, Color(0.03, 0.07, 0.1, 0.78))
	var tip := Vector2(0, -22).rotated(angle)
	var left := Vector2(-14, 14).rotated(angle)
	var notch := Vector2(0, 6).rotated(angle)
	var right := Vector2(14, 14).rotated(angle)
	draw_colored_polygon(PackedVector2Array([centre + tip, centre + right, centre + notch]), Color(1.0, 0.76, 0.18))
	draw_colored_polygon(PackedVector2Array([centre + tip, centre + notch, centre + left]), Color(1.0, 0.84, 0.36))
	draw_string_outline(ThemeDB.fallback_font, Vector2(0, 76), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, 6, Color(0, 0, 0, 0.8))
	draw_string(ThemeDB.fallback_font, Vector2(0, 76), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color.WHITE)

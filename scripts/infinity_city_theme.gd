extends RefCounted

const INK := Color(0.018, 0.035, 0.058, 0.97)
const PANEL := Color(0.035, 0.065, 0.092, 0.96)
const PANEL_HOVER := Color(0.075, 0.13, 0.16, 1.0)
const TEAL := Color(0.22, 0.82, 0.74, 1.0)
const GOLD := Color(0.96, 0.72, 0.32, 1.0)
const TEXT := Color(0.93, 0.96, 0.98, 1.0)
const MUTED := Color(0.60, 0.70, 0.77, 1.0)

static func create_theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = 16
	result.set_color("font_color", "Label", TEXT)
	result.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.35))
	result.set_font_size("font_size", "Label", 15)
	result.set_color("font_color", "Button", TEXT)
	result.set_color("font_hover_color", "Button", TEAL)
	result.set_color("font_pressed_color", "Button", GOLD)
	result.set_color("font_disabled_color", "Button", MUTED)
	result.set_font_size("font_size", "Button", 15)
	result.set_constant("h_separation", "Button", 10)
	result.set_constant("v_separation", "Button", 8)
	result.set_stylebox("normal", "Button", _button_style(PANEL, Color(0.14, 0.27, 0.32, 1.0)))
	result.set_stylebox("hover", "Button", _button_style(PANEL_HOVER, TEAL))
	result.set_stylebox("pressed", "Button", _button_style(Color(0.06, 0.22, 0.22, 1.0), GOLD))
	result.set_stylebox("disabled", "Button", _button_style(Color(0.035, 0.05, 0.065, 1.0), Color(0.13, 0.18, 0.20, 1.0)))
	result.set_stylebox("focus", "Button", _button_style(PANEL_HOVER, TEAL))
	result.set_stylebox("panel", "PanelContainer", _panel_style())
	result.set_stylebox("background", "ProgressBar", _panel_style())
	result.set_color("font_color", "LineEdit", TEXT)
	result.set_color("caret_color", "LineEdit", TEAL)
	result.set_stylebox("normal", "LineEdit", _panel_style())
	result.set_stylebox("focus", "LineEdit", _button_style(PANEL, TEAL))
	result.set_stylebox("read_only", "LineEdit", _button_style(INK, MUTED))
	result.set_constant("separation", "VBoxContainer", 8)
	result.set_constant("separation", "HBoxContainer", 8)
	var fill := StyleBoxFlat.new()
	fill.bg_color = TEAL
	fill.corner_radius_top_left = 5
	fill.corner_radius_top_right = 5
	fill.corner_radius_bottom_left = 5
	fill.corner_radius_bottom_right = 5
	result.set_stylebox("fill", "ProgressBar", fill)
	return result

static func _button_style(color: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 13
	style.content_margin_right = 13
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	return style

static func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = Color(0.15, 0.32, 0.37, 0.95)
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

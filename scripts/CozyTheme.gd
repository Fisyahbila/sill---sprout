extends RefCounted

## Palet & Theme bersama gaya Cozy Pastel untuk seluruh layar Sill & Sprout.
## Dipakai via: const COZY := preload("res://scripts/CozyTheme.gd")

const PANEL_BG: Color = Color("#FAF3E6")
const BORDER: Color = Color("#8C6D53")
const TEXT: Color = Color("#4A3728")
const TEXT_MUTED: Color = Color("#8C6D53")
const TEXT_DISABLED: Color = Color("#B3A493")
const BUTTON_BG: Color = Color("#F3E4CC")
const BUTTON_HOVER: Color = Color("#FBF0DE")
const BUTTON_PRESSED: Color = Color("#E3CCA8")
const BUTTON_DISABLED: Color = Color("#EFE8DD")
const TRACK_BG: Color = Color("#EADCC5")
const ACCENT_SAGE: Color = Color("#A8C69F")
const WALL_DAY: Color = Color("#E6EDDD")

static func make_box(bg: Color, border: Color = BORDER, border_width: int = 2, radius: int = 10, margin: float = 8.0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	return sb

static func build_theme() -> Theme:
	var t: Theme = Theme.new()
	t.default_font_size = 14
	
	# Panel krem hangat + garis tepi cokelat lembut
	var panel_box: StyleBoxFlat = make_box(PANEL_BG)
	t.set_stylebox("panel", "Panel", panel_box)
	t.set_stylebox("panel", "PanelContainer", panel_box)
	
	# Button
	var btn_normal: StyleBoxFlat = make_box(BUTTON_BG, BORDER, 2, 10, 6.0)
	btn_normal.content_margin_left = 10.0
	btn_normal.content_margin_right = 10.0
	var btn_hover: StyleBoxFlat = make_box(BUTTON_HOVER, BORDER, 2, 10, 6.0)
	btn_hover.content_margin_left = 10.0
	btn_hover.content_margin_right = 10.0
	var btn_pressed: StyleBoxFlat = make_box(BUTTON_PRESSED, BORDER, 2, 10, 6.0)
	btn_pressed.content_margin_left = 10.0
	btn_pressed.content_margin_right = 10.0
	var btn_disabled: StyleBoxFlat = make_box(BUTTON_DISABLED, Color(BORDER, 0.45), 2, 10, 6.0)
	btn_disabled.content_margin_left = 10.0
	btn_disabled.content_margin_right = 10.0
	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_stylebox("hover_pressed", "Button", btn_pressed)
	t.set_stylebox("disabled", "Button", btn_disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_constant("h_separation", "Button", 8)
	t.set_constant("icon_max_width", "Button", 22)
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(color_name, "Button", TEXT)
		t.set_color(color_name, "CheckButton", TEXT)
	t.set_color("font_disabled_color", "Button", TEXT_DISABLED)
	t.set_color("font_disabled_color", "CheckButton", TEXT_DISABLED)
	
	# CheckButton tanpa kotak (hanya toggle)
	for state_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state_name, "CheckButton", StyleBoxEmpty.new())
	
	# Label
	t.set_color("font_color", "Label", TEXT)
	
	# ProgressBar
	t.set_stylebox("background", "ProgressBar", make_box(TRACK_BG, BORDER, 1, 6, 0.0))
	t.set_stylebox("fill", "ProgressBar", make_box(ACCENT_SAGE, ACCENT_SAGE.darkened(0.25), 1, 6, 0.0))
	t.set_color("font_color", "ProgressBar", TEXT)
	
	# HSlider
	var slider_box: StyleBoxFlat = make_box(TRACK_BG, BORDER, 1, 4, 0.0)
	slider_box.content_margin_top = 3.0
	slider_box.content_margin_bottom = 3.0
	var grabber_box: StyleBoxFlat = make_box(ACCENT_SAGE, ACCENT_SAGE.darkened(0.25), 1, 4, 0.0)
	grabber_box.content_margin_top = 3.0
	grabber_box.content_margin_bottom = 3.0
	t.set_stylebox("slider", "HSlider", slider_box)
	t.set_stylebox("grabber_area", "HSlider", grabber_box)
	t.set_stylebox("grabber_area_highlight", "HSlider", grabber_box)
	
	# Separator
	var h_line: StyleBoxLine = StyleBoxLine.new()
	h_line.color = Color(BORDER, 0.5)
	h_line.thickness = 2
	t.set_stylebox("separator", "HSeparator", h_line)
	var v_line: StyleBoxLine = StyleBoxLine.new()
	v_line.color = Color(BORDER, 0.5)
	v_line.thickness = 2
	v_line.vertical = true
	t.set_stylebox("separator", "VSeparator", v_line)
	
	# Tooltip
	t.set_stylebox("panel", "TooltipPanel", make_box(PANEL_BG, BORDER, 1, 6, 6.0))
	t.set_color("font_color", "TooltipLabel", TEXT)
	
	return t

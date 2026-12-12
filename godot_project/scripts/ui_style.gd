extends RefCounted
class_name UIStyle
## Cohesive warm-crafted UI StyleBox builders (Sunnybrook Elementary cream, teal, amber & slate palette).

const COL_CREAM := Color("#FAF6EE")
const COL_CREAM_DARK := Color("#EFE8DA")
const COL_SLATE := Color("#1E303C")
const COL_SLATE_SOFT := Color("#3E5462")
const COL_TEAL := Color("#217A82")
const COL_TEAL_LIGHT := Color("#2B99A2")
const COL_AMBER := Color("#E59F28")
const COL_AMBER_DARK := Color("#C47E14")
const COL_CORAL := Color("#D64B3A")
const COL_GREEN := Color("#2E8F5B")
const COL_BORDER := Color("#D8CEBC")


static func panel_box(bg := COL_CREAM, radius := 14, border_col := COL_BORDER, border_w := 2, shadow := true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	if shadow:
		sb.shadow_color = Color(0.08, 0.12, 0.16, 0.24)
		sb.shadow_size = 14
		sb.shadow_offset = Vector2(0, 5)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


static func dark_glass(radius := 14, alpha := 0.88) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.16, 0.20, alpha)
	sb.set_corner_radius_all(radius)
	sb.border_color = Color(1.0, 0.96, 0.88, 0.18)
	sb.set_border_width_all(1)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func pill_box(bg: Color, radius := 999) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func style_button(btn: Button, bg: Color, text_col := Color.WHITE, radius := 10, font_size := 15) -> void:
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.75, 0.75, 0.7))

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.set_corner_radius_all(radius)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover := normal.duplicate()
	hover.bg_color = bg.lightened(0.10)

	var pressed := normal.duplicate()
	pressed.bg_color = bg.darkened(0.12)

	var disabled := normal.duplicate()
	disabled.bg_color = bg.darkened(0.35)
	disabled.bg_color.a = 0.55

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)


static func make_pill(text: String, bg: Color, text_col := Color.WHITE, font_size := 12) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", pill_box(bg))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", text_col)
	pc.add_child(lbl)
	return pc

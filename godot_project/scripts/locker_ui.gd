extends Control
class_name LockerUI
## Warm cream-and-teal Personal Locker #104 storage modal matching TradeUI.
## Displays a live 165x165 3D turntable inspector and side-by-side 2-column grids
## for transferring items cleanly between the player's Backpack and Locker #104.

signal locker_closed()

var _backdrop: ColorRect = null
var _modal_panel: PanelContainer = null

var _summary_lbl: Label = null
var _backpack_meta_lbl: Label = null
var _locker_meta_lbl: Label = null

var _preview_3d: ItemPreview3D = null
var _preview_location_pill: PanelContainer = null
var _preview_location_lbl: Label = null
var _preview_info_rtl: RichTextLabel = null
var _preview_hint_lbl: Label = null

var _backpack_grid: GridContainer = null
var _locker_grid: GridContainer = null
var _backpack_empty_lbl: Label = null
var _locker_empty_lbl: Label = null

var _inspected_item_id: String = ""
var _inspected_in_locker: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()

	if GameState.has_signal("inventory_changed"):
		GameState.inventory_changed.connect(_on_inventory_changed)


func _build_ui() -> void:
	# Translucent backdrop dimmer behind the floating modal
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.06, 0.11, 0.15, 0.50)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 84)
	margin.add_theme_constant_override("margin_right", 84)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 34)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_modal_panel = PanelContainer.new()
	_modal_panel.add_theme_stylebox_override("panel", UIStyle.panel_box(UIStyle.COL_CREAM, 18, UIStyle.COL_TEAL, 2, true))
	margin.add_child(_modal_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	_modal_panel.add_child(root_vb)

	# --- 1. HEADER BAR ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vb.add_child(header)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 3)
	header.add_child(title_col)

	var title_line := HBoxContainer.new()
	title_line.add_theme_constant_override("separation", 10)
	title_col.add_child(title_line)

	var title_lbl := Label.new()
	title_lbl.text = "🔒 Your Personal Locker #104"
	title_lbl.add_theme_font_size_override("font_size", 23)
	title_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	title_line.add_child(title_lbl)

	var saved_pill := UIStyle.make_pill("★ AUTO-SAVED", UIStyle.COL_AMBER, UIStyle.COL_SLATE, 11)
	saved_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_line.add_child(saved_pill)

	var sub_lbl := Label.new()
	sub_lbl.text = "Safely stash extra items between trades (automatically saved!)"
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
	title_col.add_child(sub_lbl)

	var summary_box := PanelContainer.new()
	summary_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	summary_box.add_theme_stylebox_override("panel", UIStyle.panel_box(UIStyle.COL_CREAM_DARK, 10, UIStyle.COL_BORDER, 1, false))
	header.add_child(summary_box)

	_summary_lbl = Label.new()
	_summary_lbl.add_theme_font_size_override("font_size", 13)
	_summary_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	summary_box.add_child(_summary_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕ Close [Esc]"
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UIStyle.style_button(close_btn, UIStyle.COL_SLATE_SOFT, Color.WHITE, 10, 14)
	close_btn.pressed.connect(close_locker)
	header.add_child(close_btn)

	# --- 2. CENTER 3D ITEM SHOWCASE (165x165 Live Turntable) ---
	var showcase_center := CenterContainer.new()
	showcase_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.add_child(showcase_center)

	var showcase_card := PanelContainer.new()
	showcase_card.custom_minimum_size = Vector2(760, 186)
	showcase_card.add_theme_stylebox_override("panel", UIStyle.panel_box(Color("#1A2B36"), 14, Color("#2E4858"), 2, false))
	showcase_center.add_child(showcase_card)

	var showcase_hb := HBoxContainer.new()
	showcase_hb.add_theme_constant_override("separation", 18)
	showcase_card.add_child(showcase_hb)

	# Left: Studio-lit 165x165 3D Turntable Preview
	var preview_frame := PanelContainer.new()
	preview_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	preview_frame.add_theme_stylebox_override("panel", UIStyle.panel_box(Color("#13222C"), 12, Color("#2D4A5C"), 1, false))
	showcase_hb.add_child(preview_frame)

	_preview_3d = ItemPreview3D.new(Vector2i(165, 165))
	preview_frame.add_child(_preview_3d)

	# Right: Tier, Category, Value & Description Inspector
	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 6)
	showcase_hb.add_child(info_vb)

	var info_top := HBoxContainer.new()
	info_top.add_theme_constant_override("separation", 10)
	info_vb.add_child(info_top)

	var inspector_tag := Label.new()
	inspector_tag.text = "LIVE 3D ITEM INSPECTOR"
	inspector_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector_tag.add_theme_font_size_override("font_size", 11)
	inspector_tag.add_theme_color_override("font_color", Color("#9EC4D4"))
	info_top.add_child(inspector_tag)

	_preview_location_pill = PanelContainer.new()
	_preview_location_pill.add_theme_stylebox_override("panel", UIStyle.pill_box(UIStyle.COL_TEAL))
	info_top.add_child(_preview_location_pill)

	_preview_location_lbl = Label.new()
	_preview_location_lbl.text = "BACKPACK"
	_preview_location_lbl.add_theme_font_size_override("font_size", 11)
	_preview_location_lbl.add_theme_color_override("font_color", Color.WHITE)
	_preview_location_pill.add_child(_preview_location_lbl)

	_preview_info_rtl = RichTextLabel.new()
	_preview_info_rtl.bbcode_enabled = true
	_preview_info_rtl.fit_content = false
	_preview_info_rtl.scroll_active = false
	_preview_info_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_info_rtl.custom_minimum_size = Vector2(460, 108)
	_preview_info_rtl.add_theme_font_size_override("normal_font_size", 14)
	_preview_info_rtl.add_theme_color_override("default_color", Color("#F5F2EA"))
	info_vb.add_child(_preview_info_rtl)

	_preview_hint_lbl = Label.new()
	_preview_hint_lbl.text = "Hover any item to inspect in 3D • Click any card to move between Backpack & Locker #104"
	_preview_hint_lbl.add_theme_font_size_override("font_size", 12)
	_preview_hint_lbl.add_theme_color_override("font_color", Color("#A7C2CE"))
	info_vb.add_child(_preview_hint_lbl)

	# --- 3. SIDE-BY-SIDE 2-COLUMN SCROLLABLE GRIDS ---
	var grids_hb := HBoxContainer.new()
	grids_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grids_hb.add_theme_constant_override("separation", 14)
	root_vb.add_child(grids_hb)

	var left_panel := _make_storage_column(
		"🎒 YOUR BACKPACK",
		"Click item to Stash in Locker →",
		Color("#F3EDE0"),
		UIStyle.COL_BORDER,
		UIStyle.COL_TEAL,
		false
	)
	grids_hb.add_child(left_panel)

	var right_panel := _make_storage_column(
		"🔒 LOCKER #104 STORAGE",
		"← Click item to Take to Backpack",
		Color("#EFE9DB"),
		Color("#D8C59E"),
		UIStyle.COL_AMBER_DARK,
		true
	)
	grids_hb.add_child(right_panel)


func _make_storage_column(
	title_text: String,
	action_hint: String,
	bg_col: Color,
	border_col: Color,
	accent_col: Color,
	is_locker: bool
) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UIStyle.panel_box(bg_col, 14, border_col, 2, false))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	vb.add_child(head)

	var title_lbl := Label.new()
	title_lbl.text = title_text
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	head.add_child(title_lbl)

	var meta_lbl := Label.new()
	meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_lbl.add_theme_font_size_override("font_size", 12)
	meta_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
	head.add_child(meta_lbl)

	var hint_lbl := Label.new()
	hint_lbl.text = action_hint
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", accent_col)
	head.add_child(hint_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 210)
	vb.add_child(scroll)

	var inner_vb := VBoxContainer.new()
	inner_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner_vb.add_theme_constant_override("separation", 8)
	scroll.add_child(inner_vb)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	inner_vb.add_child(grid)

	var empty_lbl := Label.new()
	empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empty_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	empty_lbl.custom_minimum_size = Vector2(0, 120)
	empty_lbl.add_theme_font_size_override("font_size", 14)
	empty_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
	if is_locker:
		empty_lbl.text = "Locker #104 is currently empty.\nClick any item in Your Backpack on the left to safely stash it here!"
		_locker_meta_lbl = meta_lbl
		_locker_grid = grid
		_locker_empty_lbl = empty_lbl
	else:
		empty_lbl.text = "Your Backpack is empty!\nClick any item in Locker #104 on the right to bring it along."
		_backpack_meta_lbl = meta_lbl
		_backpack_grid = grid
		_backpack_empty_lbl = empty_lbl
	inner_vb.add_child(empty_lbl)

	return pc


func open_locker() -> void:
	_inspected_item_id = ""
	_refresh_ui()
	_select_default_preview()
	visible = true
	Sfx.play("locker")


func close_locker() -> void:
	if not visible:
		return
	visible = false
	Sfx.play("click")
	locker_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_locker()
		get_viewport().set_input_as_handled()


func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close_locker()


func _on_inventory_changed() -> void:
	if visible:
		_refresh_ui()


func _get_locker_items() -> Array[String]:
	var result: Array[String] = []
	var raw: Variant = GameState.get("locker_inventory")
	if raw is Array:
		var arr: Array = raw as Array
		for entry: Variant in arr:
			var id_str: String = str(entry)
			if GameData.ITEMS.has(id_str):
				result.append(id_str)
	return result


func _calc_list_value(items: Array[String]) -> int:
	var total: int = 0
	for item_id: String in items:
		if GameData.ITEMS.has(item_id):
			var item: Dictionary = GameData.ITEMS[item_id]
			total += int(item["value"])
	return total


func _refresh_ui() -> void:
	var backpack_items: Array[String] = GameState.player_inventory
	var locker_items: Array[String] = _get_locker_items()

	var bp_val: int = _calc_list_value(backpack_items)
	var lk_val: int = _calc_list_value(locker_items)
	var total_val: int = bp_val + lk_val

	_summary_lbl.text = "🎒 %d pts   •   🔒 %d pts   •   ★ Combined: %d pts" % [bp_val, lk_val, total_val]
	_backpack_meta_lbl.text = "(%d item%s • %d pts)" % [
		backpack_items.size(),
		"" if backpack_items.size() == 1 else "s",
		bp_val,
	]
	_locker_meta_lbl.text = "(%d item%s • %d pts)" % [
		locker_items.size(),
		"" if locker_items.size() == 1 else "s",
		lk_val,
	]

	for c: Node in _backpack_grid.get_children():
		c.queue_free()
	for c: Node in _locker_grid.get_children():
		c.queue_free()

	for item_id: String in backpack_items:
		if GameData.ITEMS.has(item_id):
			_backpack_grid.add_child(_create_item_card(item_id, false))

	for item_id: String in locker_items:
		if GameData.ITEMS.has(item_id):
			_locker_grid.add_child(_create_item_card(item_id, true))

	_backpack_empty_lbl.visible = backpack_items.is_empty()
	_locker_empty_lbl.visible = locker_items.is_empty()


func _create_item_card(item_id: String, in_locker: bool) -> Button:
	var item: Dictionary = GameData.ITEMS[item_id]
	var tier_col: Color = item["tier_color"]
	var item_name: String = str(item["name"])
	var tier_name: String = str(item["tier_name"])
	var category: String = str(item["category"])
	var value: int = int(item["value"])

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 74)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.text = ""

	var normal_bg := Color("#FFFDF8") if not in_locker else Color("#FCF9F0")
	var hover_bg := Color("#DFF2EE") if not in_locker else Color("#FBF0D6")
	var hover_border := UIStyle.COL_TEAL if not in_locker else UIStyle.COL_AMBER_DARK

	var sb := StyleBoxFlat.new()
	sb.bg_color = normal_bg
	sb.set_corner_radius_all(10)
	sb.border_color = tier_col.lerp(UIStyle.COL_BORDER, 0.35)
	sb.set_border_width_all(2)

	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = hover_bg
	hover.border_color = hover_border
	hover.set_border_width_all(2)

	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = hover_bg.darkened(0.06)

	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)

	# Rich multi-tone inner card content (mouse_filter = IGNORE so full card responds cleanly)
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_right", 10)
	pad.add_theme_constant_override("margin_top", 7)
	pad.add_theme_constant_override("margin_bottom", 7)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(pad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_row)

	var name_lbl := Label.new()
	name_lbl.text = item_name
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(name_lbl)

	var val_lbl := Label.new()
	val_lbl.text = "%d pts" % value
	val_lbl.add_theme_font_size_override("font_size", 12)
	val_lbl.add_theme_color_override("font_color", UIStyle.COL_AMBER_DARK)
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(val_lbl)

	var mid_lbl := Label.new()
	mid_lbl.text = "%s • %s" % [tier_name.to_upper(), category]
	mid_lbl.add_theme_font_size_override("font_size", 11)
	mid_lbl.add_theme_color_override("font_color", tier_col.darkened(0.14))
	mid_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(mid_lbl)

	var action_lbl := Label.new()
	action_lbl.text = "← Take to Backpack" if in_locker else "Stash in Locker →"
	action_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if in_locker else HORIZONTAL_ALIGNMENT_RIGHT
	action_lbl.add_theme_font_size_override("font_size", 11)
	action_lbl.add_theme_color_override("font_color", UIStyle.COL_AMBER_DARK if in_locker else UIStyle.COL_TEAL)
	action_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(action_lbl)

	btn.mouse_entered.connect(_on_item_hovered.bind(item_id, in_locker))
	btn.pressed.connect(_on_item_clicked.bind(item_id, in_locker))
	return btn


func _on_item_hovered(item_id: String, in_locker: bool) -> void:
	_show_item_in_preview(item_id, in_locker)


func _on_item_clicked(item_id: String, in_locker: bool) -> void:
	var moved: bool = false
	if in_locker:
		if GameState.has_method("withdraw_from_locker"):
			moved = bool(GameState.call("withdraw_from_locker", item_id))
	else:
		if GameState.has_method("deposit_to_locker"):
			moved = bool(GameState.call("deposit_to_locker", item_id))

	if moved:
		Sfx.play("locker")
		_refresh_ui()
		_show_item_in_preview(item_id, not in_locker)
	else:
		Sfx.play("click")


func _select_default_preview() -> void:
	if not GameState.player_inventory.is_empty():
		_show_item_in_preview(GameState.player_inventory[0], false)
		return
	var locker_items: Array[String] = _get_locker_items()
	if not locker_items.is_empty():
		_show_item_in_preview(locker_items[0], true)
		return
	_show_item_in_preview("", false)


func _show_item_in_preview(item_id: String, in_locker: bool) -> void:
	_inspected_item_id = item_id
	_inspected_in_locker = in_locker
	_preview_3d.set_item(item_id)

	if item_id.is_empty() or not GameData.ITEMS.has(item_id):
		_preview_location_pill.visible = false
		_preview_info_rtl.text = "[i]Hover over any item in your Backpack or Locker #104 to inspect it in 3D.[/i]"
		return

	var item: Dictionary = GameData.ITEMS[item_id]
	var tier_col: Color = item["tier_color"]
	var hex_t: String = tier_col.to_html(false)

	_preview_location_pill.visible = true
	if in_locker:
		_preview_location_pill.add_theme_stylebox_override("panel", UIStyle.pill_box(UIStyle.COL_AMBER))
		_preview_location_lbl.text = "LOCKER #104"
		_preview_location_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
		_preview_hint_lbl.text = "Currently stashed safely in Locker #104 — click its card to take it into your Backpack!"
	else:
		_preview_location_pill.add_theme_stylebox_override("panel", UIStyle.pill_box(UIStyle.COL_TEAL))
		_preview_location_lbl.text = "IN BACKPACK"
		_preview_location_lbl.add_theme_color_override("font_color", Color.WHITE)
		_preview_hint_lbl.text = "Currently in your Backpack — click its card to stash it safely in Locker #104!"

	_preview_info_rtl.text = "[b][font_size=18]%s[/font_size][/b]\n[b][color=#%s]%s[/color][/b]  •  [color=#9EE0D8]%s[/color]  •  [b][color=#FFD666]%d PTS[/color][/b]\n\n[color=#D5E2E8]%s[/color]" % [
		str(item["name"]),
		hex_t,
		str(item["tier_name"]).to_upper(),
		str(item["category"]),
		int(item["value"]),
		str(item["desc"]),
	]

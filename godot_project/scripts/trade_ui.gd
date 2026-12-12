extends Control
class_name TradeUI
## Split-screen Trade Negotiation Studio with live 3D rotating item previews,
## dynamic subjective valuation math, bundle offers, rumors, and strategic haggling.

signal trade_closed()
signal trade_succeeded(npc_id: String)

var _current_npc_id: String = ""
var _selected_player_items: Array[String] = []
var _selected_npc_items: Array[String] = []
var _haggle_used: bool = false
var _haggle_bonus_mult: float = 1.0

var _panel: PanelContainer
var _npc_name_lbl: Label
var _npc_role_lbl: Label
var _group_pill_box: HBoxContainer
var _prefs_box: HBoxContainer
var _speech_lbl: Label

var _player_preview: ItemPreview3D
var _npc_preview: ItemPreview3D
var _player_item_info: RichTextLabel
var _npc_item_info: RichTextLabel

var _player_grid: GridContainer
var _npc_grid: GridContainer

var _deal_bar: ProgressBar
var _deal_summary_lbl: Label
var _haggle_btns: Dictionary = {}
var _haggle_status_lbl: Label
var _confirm_btn: Button
var _rumor_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _build_ui() -> void:
	# Subtle left-edge vignette gradient feel via right-docked floating studio panel
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 520)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIStyle.panel_box(UIStyle.COL_CREAM, 18, UIStyle.COL_BORDER, 2, true))
	margin.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_panel.add_child(vbox)

	# --- 1. NPC HEADER ROW ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.add_theme_constant_override("separation", 2)
	header.add_child(name_col)

	var top_line := HBoxContainer.new()
	top_line.add_theme_constant_override("separation", 10)
	name_col.add_child(top_line)

	_npc_name_lbl = Label.new()
	_npc_name_lbl.add_theme_font_size_override("font_size", 24)
	_npc_name_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	top_line.add_child(_npc_name_lbl)

	_group_pill_box = HBoxContainer.new()
	_group_pill_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top_line.add_child(_group_pill_box)

	_npc_role_lbl = Label.new()
	_npc_role_lbl.add_theme_font_size_override("font_size", 14)
	_npc_role_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
	name_col.add_child(_npc_role_lbl)

	_prefs_box = HBoxContainer.new()
	_prefs_box.add_theme_constant_override("separation", 6)
	name_col.add_child(_prefs_box)

	var close_btn := Button.new()
	close_btn.text = "✕ Step Back"
	UIStyle.style_button(close_btn, UIStyle.COL_SLATE_SOFT, Color.WHITE, 10, 14)
	close_btn.pressed.connect(close_trade)
	header.add_child(close_btn)

	# --- 2. SPEECH BUBBLE ---
	var speech_box := PanelContainer.new()
	speech_box.add_theme_stylebox_override("panel", UIStyle.panel_box(Color("#FFFDF8"), 12, Color("#E3D9C6"), 1, false))
	vbox.add_child(speech_box)

	var speech_row := HBoxContainer.new()
	speech_row.add_theme_constant_override("separation", 10)
	speech_box.add_child(speech_row)

	_speech_lbl = Label.new()
	_speech_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speech_lbl.add_theme_font_size_override("font_size", 15)
	_speech_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	speech_row.add_child(_speech_lbl)

	_rumor_btn = Button.new()
	_rumor_btn.text = "💬 Ask for Tip"
	UIStyle.style_button(_rumor_btn, UIStyle.COL_AMBER, UIStyle.COL_SLATE, 10, 13)
	_rumor_btn.pressed.connect(_on_ask_rumor)
	speech_row.add_child(_rumor_btn)

	# --- 3. DUAL 3D LIVE TURNTABLE SHOWCASE ---
	var showcase_row := HBoxContainer.new()
	showcase_row.add_theme_constant_override("separation", 12)
	vbox.add_child(showcase_row)

	# Left Showcase (Your Selected Item)
	var p_card := _make_showcase_card("YOUR OFFER PREVIEW", true)
	showcase_row.add_child(p_card)

	# Right Showcase (Their Selected Item)
	var n_card := _make_showcase_card("THEIR ITEM PREVIEW", false)
	showcase_row.add_child(n_card)

	# --- 4. DUAL INTERACTIVE INVENTORY GRIDS ---
	var inv_row := HBoxContainer.new()
	inv_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inv_row.add_theme_constant_override("separation", 12)
	vbox.add_child(inv_row)

	var p_inv_panel := _make_inventory_panel("YOUR BACKPACK (Click to Offer)", true)
	inv_row.add_child(p_inv_panel)

	var n_inv_panel := _make_inventory_panel("THEIR COLLECTION (Click to Request)", false)
	inv_row.add_child(n_inv_panel)

	# --- 5. HAGGLE PITCH BAR ---
	var haggle_panel := PanelContainer.new()
	haggle_panel.add_theme_stylebox_override("panel", UIStyle.panel_box(UIStyle.COL_CREAM_DARK, 12, UIStyle.COL_BORDER, 1, false))
	vbox.add_child(haggle_panel)

	var h_row := HBoxContainer.new()
	h_row.add_theme_constant_override("separation", 8)
	haggle_panel.add_child(h_row)

	var h_title := Label.new()
	h_title.text = "HAGGLE PITCH (+20%):"
	h_title.add_theme_font_size_override("font_size", 13)
	h_title.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	h_row.add_child(h_title)

	for spec in [
		["rarity", "✦ Highlight Rarity"],
		["passion", "★ Appeal to Interest"],
		["charm", "☺ Friendly Charm"],
	]:
		var btn := Button.new()
		btn.text = spec[1]
		UIStyle.style_button(btn, UIStyle.COL_TEAL, Color.WHITE, 9, 13)
		btn.pressed.connect(_on_haggle_pressed.bind(spec[0]))
		h_row.add_child(btn)
		_haggle_btns[spec[0]] = btn

	_haggle_status_lbl = Label.new()
	_haggle_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_haggle_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_haggle_status_lbl.add_theme_font_size_override("font_size", 13)
	_haggle_status_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
	h_row.add_child(_haggle_status_lbl)

	# --- 6. DEAL FAIRNESS BAR & CONFIRM BUTTON ---
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	vbox.add_child(footer)

	var meter_col := VBoxContainer.new()
	meter_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter_col.add_theme_constant_override("separation", 4)
	footer.add_child(meter_col)

	_deal_summary_lbl = Label.new()
	_deal_summary_lbl.add_theme_font_size_override("font_size", 14)
	_deal_summary_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	meter_col.add_child(_deal_summary_lbl)

	_deal_bar = ProgressBar.new()
	_deal_bar.min_value = 0.0
	_deal_bar.max_value = 100.0
	_deal_bar.show_percentage = false
	_deal_bar.custom_minimum_size = Vector2(0, 16)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color("#DDD4C3")
	bg_sb.set_corner_radius_all(8)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = UIStyle.COL_TEAL
	fill_sb.set_corner_radius_all(8)
	_deal_bar.add_theme_stylebox_override("background", bg_sb)
	_deal_bar.add_theme_stylebox_override("fill", fill_sb)
	meter_col.add_child(_deal_bar)

	_confirm_btn = Button.new()
	_confirm_btn.text = "🤝 MAKE TRADE!"
	_confirm_btn.custom_minimum_size = Vector2(200, 48)
	UIStyle.style_button(_confirm_btn, UIStyle.COL_GREEN, Color.WHITE, 12, 17)
	_confirm_btn.pressed.connect(_on_confirm_trade)
	footer.add_child(_confirm_btn)


func _make_showcase_card(title_text: String, is_player: bool) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UIStyle.panel_box(Color("#1A2B36"), 14, Color("#2E4858"), 2, false))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	pc.add_child(hbox)

	var preview := ItemPreview3D.new(Vector2i(146, 146))
	hbox.add_child(preview)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override("separation", 4)
	hbox.add_child(info_col)

	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("#9EC4D4"))
	info_col.add_child(title)

	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.custom_minimum_size = Vector2(180, 118)
	rtl.add_theme_font_size_override("normal_font_size", 13)
	rtl.add_theme_color_override("default_color", Color("#F5F2EA"))
	info_col.add_child(rtl)

	if is_player:
		_player_preview = preview
		_player_item_info = rtl
	else:
		_npc_preview = preview
		_npc_item_info = rtl
	return pc


func _make_inventory_panel(title_text: String, is_player: bool) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UIStyle.panel_box(Color("#F3EDE0"), 12, UIStyle.COL_BORDER, 1, false))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)

	var lbl := Label.new()
	lbl.text = title_text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
	vb.add_child(lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 165)
	vb.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)

	if is_player:
		_player_grid = grid
	else:
		_npc_grid = grid
	return pc


func open_trade(npc_id: String) -> void:
	_current_npc_id = npc_id
	_selected_player_items.clear()
	_selected_npc_items.clear()
	_haggle_used = false
	_haggle_bonus_mult = 1.0

	GameState.mark_npc_met(npc_id)
	var npc: Dictionary = GameData.NPCS[npc_id]

	_npc_name_lbl.text = npc["name"]
	_npc_role_lbl.text = "%s • %s" % [npc["role"], npc["room"]]
	_speech_lbl.text = "\"%s\"" % npc["greeting"]
	_haggle_status_lbl.text = "Pick an angle to boost your offer!"

	for k in _haggle_btns.keys():
		var b: Button = _haggle_btns[k]
		b.disabled = false
		UIStyle.style_button(b, UIStyle.COL_TEAL, Color.WHITE, 9, 13)

	# Group pill
	for c in _group_pill_box.get_children():
		c.queue_free()
	_group_pill_box.add_child(UIStyle.make_pill(npc["group"].to_upper(), npc["group_color"], Color.WHITE, 12))

	# Loved & Disliked preference pills
	for c in _prefs_box.get_children():
		c.queue_free()
	for cat in npc["loved"]:
		_prefs_box.add_child(UIStyle.make_pill("♥ Loves %s (1.55x)" % cat, UIStyle.COL_GREEN, Color.WHITE, 11))
	for cat in npc["disliked"]:
		_prefs_box.add_child(UIStyle.make_pill("✕ Dislikes %s (0.7x)" % cat, Color("#8E5650"), Color.WHITE, 11))

	# Pre-select the player's first item & NPC's first item for immediate visual sparkle!
	if not GameState.player_inventory.is_empty():
		_selected_player_items.append(GameState.player_inventory[0])
	var npc_inv: Array = GameState.npc_inventories[npc_id]
	if not npc_inv.is_empty():
		_selected_npc_items.append(npc_inv[0])

	_rebuild_grids()
	_update_previews()
	_update_deal_meter()
	visible = true
	Sfx.play("open_trade")


func close_trade() -> void:
	if not visible:
		return
	visible = false
	Sfx.play("click")
	trade_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_trade()
		get_viewport().set_input_as_handled()


func _rebuild_grids() -> void:
	for c in _player_grid.get_children():
		c.queue_free()
	for c in _npc_grid.get_children():
		c.queue_free()

	for item_id in GameState.player_inventory:
		_player_grid.add_child(_create_item_card(item_id, true))

	var npc_inv: Array = GameState.npc_inventories[_current_npc_id]
	for item_id in npc_inv:
		_npc_grid.add_child(_create_item_card(item_id, false))


func _create_item_card(item_id: String, is_player: bool) -> Button:
	var item: Dictionary = GameData.ITEMS[item_id]
	var selected := (item_id in _selected_player_items) if is_player else (item_id in _selected_npc_items)

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 68)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var val_str := ""
	var locked_req: Dictionary = {}
	if is_player:
		var ev := GameData.evaluate_item_for_npc(item_id, _current_npc_id)
		if ev["mult"] > 1.05:
			val_str = "%d pts (★ %d to them!)" % [ev["base"], ev["value"]]
		elif ev["mult"] < 0.95:
			val_str = "%d pts (↓ %d to them)" % [ev["base"], ev["value"]]
		else:
			val_str = "%d pts" % ev["base"]
	else:
		locked_req = GameData.get_locked_trade_req(_current_npc_id, item_id)
		if not locked_req.is_empty():
			var req_id: String = str(locked_req["required_item"])
			var req_name: String = GameData.ITEMS[req_id]["name"]
			val_str = "🔒 Requires: %s" % req_name
		else:
			val_str = "Value: %d pts • %s" % [item["value"], item["category"]]

	var check := "✓ " if selected else ""
	btn.text = "%s%s\n%s" % [check, item["name"], val_str]

	var border_col: Color = UIStyle.COL_AMBER if not locked_req.is_empty() else item["tier_color"]
	var bg_col := Color("#D8EFEA") if selected else (Color("#FFF7E4") if not locked_req.is_empty() else Color("#FFFDF8"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.set_corner_radius_all(10)
	sb.border_color = UIStyle.COL_TEAL if selected else border_col.lerp(UIStyle.COL_BORDER, 0.35)
	sb.set_border_width_all(3 if selected else 2)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6

	var hover := sb.duplicate()
	hover.bg_color = bg_col.darkened(0.04)

	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	btn.add_theme_color_override("font_hover_color", UIStyle.COL_SLATE)
	btn.add_theme_color_override("font_pressed_color", UIStyle.COL_SLATE)

	btn.pressed.connect(_on_item_clicked.bind(item_id, is_player))
	btn.mouse_entered.connect(_on_item_hovered.bind(item_id, is_player))
	return btn


func _on_item_hovered(item_id: String, is_player: bool) -> void:
	_show_item_in_preview(item_id, is_player)


func _on_item_clicked(item_id: String, is_player: bool) -> void:
	Sfx.play("click")
	var arr := _selected_player_items if is_player else _selected_npc_items
	if item_id in arr:
		arr.erase(item_id)
	else:
		arr.append(item_id)
	_rebuild_grids()
	_show_item_in_preview(item_id, is_player)
	_update_deal_meter()


func _update_previews() -> void:
	var p_id: String = _selected_player_items[-1] if not _selected_player_items.is_empty() else (GameState.player_inventory[0] if not GameState.player_inventory.is_empty() else "")
	var npc_inv: Array = GameState.npc_inventories[_current_npc_id]
	var n_id: String = _selected_npc_items[-1] if not _selected_npc_items.is_empty() else (str(npc_inv[0]) if not npc_inv.is_empty() else "")
	_show_item_in_preview(p_id, true)
	_show_item_in_preview(n_id, false)


func _show_item_in_preview(item_id: String, is_player: bool) -> void:
	var prev := _player_preview if is_player else _npc_preview
	var rtl := _player_item_info if is_player else _npc_item_info
	prev.set_item(item_id)
	if item_id.is_empty() or not GameData.ITEMS.has(item_id):
		rtl.text = "[i]Select an item below to inspect in 3D.[/i]"
		return

	var item: Dictionary = GameData.ITEMS[item_id]
	var tcol: Color = item["tier_color"]
	var hex_t := tcol.to_html(false)
	var extra := ""
	if is_player:
		var ev := GameData.evaluate_item_for_npc(item_id, _current_npc_id)
		if not ev["tag"].is_empty():
			extra = "\n[b][color=#%s]%s → %d pts[/color][/b]" % [ev["tag_color"].to_html(false), ev["tag"], ev["value"]]
		else:
			extra = "\n[color=#C8DCE4]Offer Value: %d pts[/color]" % ev["value"]
	else:
		var locked_req: Dictionary = GameData.get_locked_trade_req(_current_npc_id, item_id)
		if not locked_req.is_empty():
			var req_name: String = GameData.ITEMS[str(locked_req["required_item"])]["name"]
			extra = "\n[b][color=#FFB84D]🔒 SPECIFIC TRADE: Requires %s[/color][/b]" % req_name
		else:
			extra = "\n[b][color=#FFD666]Asking Value: %d pts[/color][/b]" % item["value"]

	rtl.text = "[b]%s[/b]\n[color=#%s]%s[/color] • %s%s\n[color=#C8D6DE]%s[/color]" % [
		item["name"], hex_t, item["tier_name"].to_upper(), item["category"], extra, item["desc"]
	]


func _check_locked_requirements() -> Dictionary:
	## Returns { "ok": bool, "missing_item_name": String, "reason": String, "has_locked": bool }
	var has_locked := false
	for npc_item_id in _selected_npc_items:
		var req: Dictionary = GameData.get_locked_trade_req(_current_npc_id, npc_item_id)
		if not req.is_empty():
			has_locked = true
			var req_id: String = str(req["required_item"])
			if not (req_id in _selected_player_items):
				return {
					"ok": false,
					"has_locked": true,
					"missing_item_name": GameData.ITEMS[req_id]["name"],
					"npc_item_name": GameData.ITEMS[npc_item_id]["name"],
					"reason": str(req["reason"]),
				}
	return {"ok": true, "has_locked": has_locked, "missing_item_name": "", "npc_item_name": "", "reason": ""}


func _calc_totals() -> Dictionary:
	var offer_val := 0.0
	for item_id in _selected_player_items:
		var ev := GameData.evaluate_item_for_npc(item_id, _current_npc_id)
		offer_val += float(ev["value"])
	offer_val *= _haggle_bonus_mult

	var ask_val := 0.0
	for item_id in _selected_npc_items:
		# If a locked specific-item trade's exact requirement is offered, count its asking price as matched!
		var req: Dictionary = GameData.get_locked_trade_req(_current_npc_id, item_id)
		if not req.is_empty() and str(req["required_item"]) in _selected_player_items:
			var req_ev := GameData.evaluate_item_for_npc(str(req["required_item"]), _current_npc_id)
			ask_val += minf(float(GameData.ITEMS[item_id]["value"]), float(req_ev["value"]))
		else:
			ask_val += float(GameData.ITEMS[item_id]["value"])

	return {
		"offer": int(round(offer_val)),
		"ask": int(round(ask_val)),
	}


func _update_deal_meter() -> void:
	var t := _calc_totals()
	var offer: int = t["offer"]
	var ask: int = t["ask"]
	var lock_check := _check_locked_requirements()
	var fill_sb: StyleBoxFlat = _deal_bar.get_theme_stylebox("fill")

	if _selected_player_items.is_empty() or _selected_npc_items.is_empty():
		_deal_bar.value = 0.0
		_deal_summary_lbl.text = "Select at least 1 item on each side to propose a trade."
		_confirm_btn.disabled = true
		fill_sb.bg_color = UIStyle.COL_SLATE_SOFT
		return

	if not bool(lock_check["ok"]):
		_deal_bar.value = 35.0
		_deal_summary_lbl.text = "🔒 SPECIFIC ITEM REQUIRED! %s demands: %s" % [GameData.NPCS[_current_npc_id]["name"], str(lock_check["missing_item_name"])]
		fill_sb.bg_color = UIStyle.COL_AMBER
		_confirm_btn.disabled = false
		return

	var ratio := float(offer) / maxf(1.0, float(ask))
	_deal_bar.value = clampf(ratio * 100.0, 0.0, 100.0)

	var bonus_txt := " (incl. +20% Haggle!)" if _haggle_bonus_mult > 1.05 else ""
	if offer >= ask:
		if bool(lock_check["has_locked"]):
			_deal_summary_lbl.text = "🔓 REQUIREMENT MET! Ready to complete this special trade!"
		else:
			_deal_summary_lbl.text = "✓ FAIR DEAL! Your Offer: %d pts%s  vs.  Their Value: %d pts" % [offer, bonus_txt, ask]
		fill_sb.bg_color = UIStyle.COL_GREEN
		_confirm_btn.disabled = false
	elif ratio >= 0.82:
		_deal_summary_lbl.text = "Almost there! Your Offer: %d pts%s  vs.  Their Value: %d pts (Try Haggling or bundling!)" % [offer, bonus_txt, ask]
		fill_sb.bg_color = UIStyle.COL_AMBER
		_confirm_btn.disabled = false
	else:
		_deal_summary_lbl.text = "Offer too low: %d pts%s  vs.  Their Value: %d pts" % [offer, bonus_txt, ask]
		fill_sb.bg_color = UIStyle.COL_CORAL
		_confirm_btn.disabled = false


func _on_haggle_pressed(angle: String) -> void:
	if _haggle_used:
		return
	_haggle_used = true
	var npc: Dictionary = GameData.NPCS[_current_npc_id]
	for k in _haggle_btns.keys():
		_haggle_btns[k].disabled = true

	if npc["haggle_weakness"] == angle:
		_haggle_bonus_mult = 1.20
		_haggle_status_lbl.text = "★ Pitch landed! +20% value!"
		_haggle_status_lbl.add_theme_color_override("font_color", UIStyle.COL_GREEN)
		_speech_lbl.text = "\"Ooh, good point! You really know how to pitch a deal—I'll value your offer 20% higher!\""
		Sfx.play("haggle_win")
	else:
		_haggle_bonus_mult = 1.05
		_haggle_status_lbl.text = "Mildly convinced (+5%)"
		_haggle_status_lbl.add_theme_color_override("font_color", UIStyle.COL_AMBER_DARK)
		_speech_lbl.text = "\"Heh, nice sales pitch—not quite my style, though I'll give you a small +5% bump for effort!\""
		Sfx.play("haggle_miss")
	_update_deal_meter()


func _on_ask_rumor() -> void:
	var npc: Dictionary = GameData.NPCS[_current_npc_id]
	_speech_lbl.text = "💬 \"%s\"" % npc["rumor"]
	Sfx.play("click")


func _on_confirm_trade() -> void:
	if _selected_player_items.is_empty() or _selected_npc_items.is_empty():
		return
	var lock_check := _check_locked_requirements()
	if not bool(lock_check["ok"]):
		_speech_lbl.text = "🔒 \"%s\"" % str(lock_check["reason"])
		Sfx.play("trade_reject")
		return
	var t := _calc_totals()
	var npc: Dictionary = GameData.NPCS[_current_npc_id]
	if t["offer"] >= t["ask"]:
		var p_copy := _selected_player_items.duplicate()
		var n_copy := _selected_npc_items.duplicate()
		GameState.execute_trade(_current_npc_id, p_copy, n_copy)
		_selected_player_items.clear()
		_selected_npc_items.clear()
		_haggle_used = false
		_haggle_bonus_mult = 1.0
		for k in _haggle_btns.keys():
			_haggle_btns[k].disabled = false
		_haggle_status_lbl.text = "Trade complete! Want to keep trading?"
		_speech_lbl.text = "✨ \"%s\"" % npc["accept"]
		Sfx.play("trade_success")
		trade_succeeded.emit(_current_npc_id)
		_rebuild_grids()
		_update_previews()
		_update_deal_meter()
	else:
		_speech_lbl.text = "\"%s\"" % npc["reject"]
		Sfx.play("trade_reject")

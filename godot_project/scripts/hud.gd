extends Control
class_name GameHUD
## Clean, warm-crafted exploration HUD, Trade-Up Journal overlay, and Victory Showcase.

signal journal_toggled(is_open: bool)
signal restart_requested()
signal save_requested()

var _top_bar: MarginContainer
var _bottom_bar: VBoxContainer
var _room_lbl: Label
var _clock_lbl: Label
var _progress_bar: ProgressBar
var _progress_lbl: Label
var _trades_lbl: Label
var _best_item_preview: ItemPreview3D
var _best_item_lbl: Label
var _journal_btn: Button
var _prompt_panel: PanelContainer
var _prompt_lbl: Label
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _ticker_panel: PanelContainer
var _ticker_lbl: Label
var _ticker_timer: float = 0.0

var _journal_overlay: PanelContainer
var _missions_box: VBoxContainer
var _chain_box: VBoxContainer
var _rumors_box: VBoxContainer
var _directory_box: VBoxContainer
var journal_open: bool = false

var _victory_overlay: Control
var _victory_preview: ItemPreview3D
var _victory_stats_lbl: Label
var _victory_chain_lbl: RichTextLabel

var _intro_banner: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_build_journal_overlay()
	_build_victory_overlay()
	_build_intro_banner()

	GameState.inventory_changed.connect(_refresh_hud)
	GameState.trade_completed.connect(_on_trade_completed)
	GameState.rumor_discovered.connect(_on_rumor_discovered)
	GameState.victory_achieved.connect(_on_victory)
	GameState.mission_ready.connect(_on_mission_ready)
	GameState.missions_updated.connect(_refresh_hud)
	_refresh_hud()


func _build_hud() -> void:
	# --- TOP BAR ---
	_top_bar = MarginContainer.new()
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.add_theme_constant_override("margin_left", 22)
	_top_bar.add_theme_constant_override("margin_right", 22)
	_top_bar.add_theme_constant_override("margin_top", 18)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(top_row)

	# Top-Left: School & Room Indicator
	var room_panel := PanelContainer.new()
	room_panel.add_theme_stylebox_override("panel", UIStyle.dark_glass(14, 0.84))
	top_row.add_child(room_panel)

	var room_vb := VBoxContainer.new()
	room_vb.add_theme_constant_override("separation", 2)
	room_panel.add_child(room_vb)

	var school_tag := Label.new()
	school_tag.text = "SUNNYBROOK ELEMENTARY"
	school_tag.add_theme_font_size_override("font_size", 11)
	school_tag.add_theme_color_override("font_color", Color("#F2C454"))
	room_vb.add_child(school_tag)

	_room_lbl = Label.new()
	_room_lbl.text = "Main Hallway"
	_room_lbl.add_theme_font_size_override("font_size", 20)
	_room_lbl.add_theme_color_override("font_color", Color("#FAF7F0"))
	room_vb.add_child(_room_lbl)

	_clock_lbl = Label.new()
	_clock_lbl.text = "🕒 Day 1 • 8:00 AM • Morning Arrival"
	_clock_lbl.add_theme_font_size_override("font_size", 12)
	_clock_lbl.add_theme_color_override("font_color", Color("#9EE6DC"))
	room_vb.add_child(_clock_lbl)

	# Legend mini-row
	var leg := HBoxContainer.new()
	leg.add_theme_constant_override("separation", 8)
	room_vb.add_child(leg)
	for g in ["Student", "Teacher", "Administrator", "Staff"]:
		var dot := Label.new()
		dot.text = "● %s" % g
		dot.add_theme_font_size_override("font_size", 11)
		dot.add_theme_color_override("font_color", GameData.GROUP_COLORS[g].lightened(0.28))
		leg.add_child(dot)

	# Top-Center: Trade-Up Ladder Progress
	var prog_panel := PanelContainer.new()
	prog_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_panel.add_theme_stylebox_override("panel", UIStyle.dark_glass(14, 0.82))
	top_row.add_child(prog_panel)

	var prog_vb := VBoxContainer.new()
	prog_vb.add_theme_constant_override("separation", 6)
	prog_panel.add_child(prog_vb)

	var prog_head := HBoxContainer.new()
	prog_vb.add_child(prog_head)

	_progress_lbl = Label.new()
	_progress_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_lbl.add_theme_font_size_override("font_size", 14)
	_progress_lbl.add_theme_color_override("font_color", Color("#FAF6EC"))
	prog_head.add_child(_progress_lbl)

	_trades_lbl = Label.new()
	_trades_lbl.add_theme_font_size_override("font_size", 13)
	_trades_lbl.add_theme_color_override("font_color", Color("#9EE0D8"))
	prog_head.add_child(_trades_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 250.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0, 12)
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(1, 1, 1, 0.14)
	pb_bg.set_corner_radius_all(6)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color("#F2BD3E")
	pb_fill.set_corner_radius_all(6)
	_progress_bar.add_theme_stylebox_override("background", pb_bg)
	_progress_bar.add_theme_stylebox_override("fill", pb_fill)
	prog_vb.add_child(_progress_bar)

	var goal_sub := Label.new()
	goal_sub.text = "Goal: Trade up from a Red Paperclip (3 pts) to Principal Vance's 1985 Golden Trophy (250 pts)!"
	goal_sub.add_theme_font_size_override("font_size", 11)
	goal_sub.add_theme_color_override("font_color", Color("#B8CBD4"))
	prog_vb.add_child(goal_sub)

	# Top-Right: Live 3D Current Best Item Badge + Journal Button
	var item_panel := PanelContainer.new()
	item_panel.add_theme_stylebox_override("panel", UIStyle.dark_glass(14, 0.86))
	top_row.add_child(item_panel)

	var item_hb := HBoxContainer.new()
	item_hb.add_theme_constant_override("separation", 10)
	item_panel.add_child(item_hb)

	_best_item_preview = ItemPreview3D.new(Vector2i(68, 68))
	item_hb.add_child(_best_item_preview)

	var item_vb := VBoxContainer.new()
	item_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	item_vb.add_theme_constant_override("separation", 4)
	item_hb.add_child(item_vb)

	_best_item_lbl = Label.new()
	_best_item_lbl.add_theme_font_size_override("font_size", 13)
	_best_item_lbl.add_theme_color_override("font_color", Color("#FAF6EC"))
	item_vb.add_child(_best_item_lbl)

	_journal_btn = Button.new()
	_journal_btn.text = "📖 Journal & Missions [Tab]"
	UIStyle.style_button(_journal_btn, UIStyle.COL_TEAL, Color.WHITE, 8, 12)
	_journal_btn.pressed.connect(toggle_journal)
	item_vb.add_child(_journal_btn)

	# --- TOAST NOTIFICATION (Perfectly Centered Upper-Top!) ---
	var toast_wrap := CenterContainer.new()
	toast_wrap.anchor_left = 0.0
	toast_wrap.anchor_right = 1.0
	toast_wrap.anchor_top = 0.0
	toast_wrap.anchor_bottom = 0.0
	toast_wrap.offset_left = 0
	toast_wrap.offset_right = 0
	toast_wrap.offset_top = 114
	toast_wrap.offset_bottom = 170
	toast_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_wrap)

	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", UIStyle.panel_box(Color("#1E3642"), 12, Color("#F2C454"), 2, true))
	_toast_panel.visible = false
	toast_wrap.add_child(_toast_panel)

	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 15)
	_toast_lbl.add_theme_color_override("font_color", Color("#FFF8E6"))
	_toast_panel.add_child(_toast_lbl)

	# --- BOTTOM CENTER INTERACTION PROMPT & CONTROLS ---
	_bottom_bar = VBoxContainer.new()
	_bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_bar.offset_top = -125
	_bottom_bar.offset_bottom = -16
	_bottom_bar.alignment = BoxContainer.ALIGNMENT_END
	_bottom_bar.add_theme_constant_override("separation", 8)
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bottom_bar)

	var prompt_center := CenterContainer.new()
	prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.add_child(prompt_center)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", UIStyle.panel_box(Color("#FAF5E8"), 999, UIStyle.COL_AMBER, 2, true))
	_prompt_panel.visible = false
	prompt_center.add_child(_prompt_panel)

	_prompt_lbl = Label.new()
	_prompt_lbl.add_theme_font_size_override("font_size", 16)
	_prompt_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	_prompt_panel.add_child(_prompt_lbl)

	var ctrl_center := CenterContainer.new()
	ctrl_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.add_child(ctrl_center)

	var ctrl_pill := UIStyle.make_pill("WASD: Move  •  Arrows / Right-Drag: Camera  •  E: Trade / Pick Up / Locker  •  M: Map  •  Tab: Journal", Color(0.10, 0.16, 0.20, 0.72), Color("#E6E2D8"), 12)
	ctrl_center.add_child(ctrl_pill)

	# --- LIVE SCHOOL TRADE TICKER (Bottom-Left Ambient Feed for Autonomous NPC Trades!) ---
	_ticker_panel = PanelContainer.new()
	_ticker_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_ticker_panel.offset_left = 22
	_ticker_panel.offset_right = 500
	_ticker_panel.offset_top = -124
	_ticker_panel.offset_bottom = -64
	_ticker_panel.add_theme_stylebox_override("panel", UIStyle.dark_glass(12, 0.84))
	_ticker_panel.visible = false
	add_child(_ticker_panel)

	_ticker_lbl = Label.new()
	_ticker_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticker_lbl.add_theme_font_size_override("font_size", 13)
	_ticker_lbl.add_theme_color_override("font_color", Color("#FCE9B2"))
	_ticker_panel.add_child(_ticker_lbl)


func _build_intro_banner() -> void:
	## Friendly non-blocking welcome card on launch (dismisses on button click or any movement!).
	_intro_banner = PanelContainer.new()
	_intro_banner.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_intro_banner.offset_left = -330
	_intro_banner.offset_right = 330
	_intro_banner.offset_top = -230
	_intro_banner.offset_bottom = -90
	_intro_banner.add_theme_stylebox_override("panel", UIStyle.panel_box(UIStyle.COL_CREAM, 16, UIStyle.COL_AMBER, 2, true))
	add_child(_intro_banner)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	_intro_banner.add_child(hb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	hb.add_child(vb)

	var t := Label.new()
	t.text = "Welcome to Sunnybrook Trade-Up!"
	t.add_theme_font_size_override("font_size", 19)
	t.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	vb.add_child(t)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = "You start with one humble Red Paperclip. Trade with students, teachers, administrators, and staff across the school—spot what they love (1.55x) or crave (2.1x!), pitch smart haggles, and climb all the way to Principal Vance's 1985 Golden Trophy!"
	body.add_theme_font_size_override("font_size", 13)
	body.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
	vb.add_child(body)

	var go_btn := Button.new()
	go_btn.text = "Let's Trade!"
	go_btn.custom_minimum_size = Vector2(120, 44)
	UIStyle.style_button(go_btn, UIStyle.COL_TEAL, Color.WHITE, 10, 15)
	go_btn.pressed.connect(func():
		Sfx.play("click")
		_intro_banner.visible = false
	)
	hb.add_child(go_btn)


func _build_journal_overlay() -> void:
	_journal_overlay = PanelContainer.new()
	_journal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_journal_overlay.offset_left = 80
	_journal_overlay.offset_right = -80
	_journal_overlay.offset_top = 64
	_journal_overlay.offset_bottom = -64
	_journal_overlay.add_theme_stylebox_override("panel", UIStyle.panel_box(UIStyle.COL_CREAM, 18, UIStyle.COL_TEAL, 3, true))
	_journal_overlay.visible = false
	add_child(_journal_overlay)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_journal_overlay.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	vb.add_child(head)

	var title := Label.new()
	title.text = "📖 Sunnybrook Journal, Missions & Directory"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	head.add_child(title)

	var save_btn := Button.new()
	save_btn.text = "💾 Save Now"
	UIStyle.style_button(save_btn, UIStyle.COL_GREEN, Color.WHITE, 10, 13)
	save_btn.pressed.connect(func():
		Sfx.play("click")
		save_requested.emit()
	)
	head.add_child(save_btn)

	var reset_btn := Button.new()
	reset_btn.text = "↻ New Game"
	UIStyle.style_button(reset_btn, UIStyle.COL_CORAL, Color.WHITE, 10, 13)
	reset_btn.pressed.connect(func():
		Sfx.play("click")
		toggle_journal()
		restart_requested.emit()
	)
	head.add_child(reset_btn)

	var close := Button.new()
	close.text = "✕ Close [Tab]"
	UIStyle.style_button(close, UIStyle.COL_SLATE_SOFT, Color.WHITE, 10, 13)
	close.pressed.connect(toggle_journal)
	head.add_child(close)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	vb.add_child(cols)

	_missions_box = _make_journal_column(cols, "🏆 MISSIONS & SPECIAL REWARDS")
	_chain_box = _make_journal_column(cols, "📈 TRADES & SCHOOL BUZZ")
	_rumors_box = _make_journal_column(cols, "💬 RUMORS & TIPS")
	_directory_box = _make_journal_column(cols, "🏫 SCHOOL TRADERS (14)")


func _make_journal_column(parent: Control, heading: String) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UIStyle.panel_box(Color("#FFFDF8"), 12, UIStyle.COL_BORDER, 1, false))
	parent.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pc.add_child(vb)

	var lbl := Label.new()
	lbl.text = heading
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", UIStyle.COL_TEAL)
	vb.add_child(lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	return list


func _build_victory_overlay() -> void:
	_victory_overlay = ColorRect.new()
	_victory_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.color = Color(0.06, 0.11, 0.15, 0.78)
	_victory_overlay.visible = false
	add_child(_victory_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 560)
	card.add_theme_stylebox_override("panel", UIStyle.panel_box(UIStyle.COL_CREAM, 20, UIStyle.COL_AMBER, 3, true))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var crown := Label.new()
	crown.text = "🏆 TRADE-UP CHAMPION OF SUNNYBROOK ELEMENTARY! 🏆"
	crown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crown.add_theme_font_size_override("font_size", 22)
	crown.add_theme_color_override("font_color", UIStyle.COL_AMBER_DARK)
	vb.add_child(crown)

	var prev_center := CenterContainer.new()
	vb.add_child(prev_center)
	var prev_bg := PanelContainer.new()
	prev_bg.add_theme_stylebox_override("panel", UIStyle.panel_box(Color("#1A2C38"), 16, UIStyle.COL_AMBER, 2, false))
	prev_center.add_child(prev_bg)
	_victory_preview = ItemPreview3D.new(Vector2i(230, 230))
	prev_bg.add_child(_victory_preview)

	_victory_stats_lbl = Label.new()
	_victory_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_stats_lbl.add_theme_font_size_override("font_size", 16)
	_victory_stats_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	vb.add_child(_victory_stats_lbl)

	_victory_chain_lbl = RichTextLabel.new()
	_victory_chain_lbl.bbcode_enabled = true
	_victory_chain_lbl.custom_minimum_size = Vector2(640, 110)
	_victory_chain_lbl.add_theme_font_size_override("normal_font_size", 14)
	_victory_chain_lbl.add_theme_color_override("default_color", UIStyle.COL_SLATE_SOFT)
	vb.add_child(_victory_chain_lbl)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 14)
	vb.add_child(btns)

	var keep_btn := Button.new()
	keep_btn.text = "Keep Exploring School"
	UIStyle.style_button(keep_btn, UIStyle.COL_TEAL, Color.WHITE, 10, 15)
	keep_btn.pressed.connect(func():
		Sfx.play("click")
		_victory_overlay.visible = false
	)
	btns.add_child(keep_btn)

	var replay_btn := Button.new()
	replay_btn.text = "↻ New Paperclip Challenge"
	UIStyle.style_button(replay_btn, UIStyle.COL_AMBER, UIStyle.COL_SLATE, 10, 15)
	replay_btn.pressed.connect(func():
		Sfx.play("click")
		_victory_overlay.visible = false
		restart_requested.emit()
	)
	btns.add_child(replay_btn)


func _refresh_hud() -> void:
	var best_id := GameState.get_highest_value_item()
	var net := GameState.get_total_net_worth()
	var best_val := 0
	var best_name := "Empty"
	if not best_id.is_empty():
		best_val = GameData.ITEMS[best_id]["value"]
		best_name = GameData.ITEMS[best_id]["name"]

	_progress_bar.value = clampf(float(best_val), 0.0, 250.0)
	_progress_lbl.text = "Best Item: %s (%d pts)  •  Backpack Net Worth: %d pts" % [best_name, best_val, net]
	_trades_lbl.text = "Trades: %d  •  Items: %d" % [GameState.trade_history.size(), GameState.player_inventory.size()]

	_best_item_preview.set_item(best_id)
	var locker_cnt: int = GameState.locker_inventory.size()
	var bag_str := "%d bag • %d locker" % [GameState.player_inventory.size(), locker_cnt] if locker_cnt > 0 else "%d in bag" % GameState.player_inventory.size()
	_best_item_lbl.text = "%s\n%d pts (%s)" % [best_name, best_val, bag_str]

	# Highlight Journal button when a mission reward is ready to claim!
	var ready_count := 0
	for m in GameData.MISSIONS:
		var st: Dictionary = GameState.get_mission_status(str(m["id"]))
		if bool(st["completed"]) and not bool(st["claimed"]):
			ready_count += 1
	if _journal_btn != null:
		if ready_count > 0:
			_journal_btn.text = "🏆 Claim Mission (%d) [Tab]" % ready_count
			UIStyle.style_button(_journal_btn, UIStyle.COL_AMBER, UIStyle.COL_SLATE, 8, 12)
		else:
			_journal_btn.text = "📖 Journal & Missions [Tab]"
			UIStyle.style_button(_journal_btn, UIStyle.COL_TEAL, Color.WHITE, 8, 12)

	if journal_open:
		_refresh_journal()


func _refresh_journal() -> void:
	for box in [_missions_box, _chain_box, _rumors_box, _directory_box]:
		for c in box.get_children():
			c.queue_free()

	# 0. Missions & Special Reward Items
	for m in GameData.MISSIONS:
		var mid: String = str(m["id"])
		var st: Dictionary = GameState.get_mission_status(mid)
		var reward_id: String = str(m["reward_item"])
		var reward_item: Dictionary = GameData.ITEMS[reward_id]
		var claimed: bool = bool(st["claimed"])
		var completed: bool = bool(st["completed"])

		var card_bg := Color("#E4F4EB") if claimed else (Color("#FFF4D4") if completed else Color("#F6F0E4"))
		var card_border := UIStyle.COL_GREEN if claimed else (UIStyle.COL_AMBER if completed else UIStyle.COL_BORDER)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIStyle.panel_box(card_bg, 10, card_border, 2 if completed and not claimed else 1, false))
		_missions_box.add_child(card)

		var mvb := VBoxContainer.new()
		mvb.add_theme_constant_override("separation", 4)
		card.add_child(mvb)

		var mtitle := Label.new()
		mtitle.text = "%s (%s)" % [str(m["title"]), str(m["giver"])]
		mtitle.add_theme_font_size_override("font_size", 13)
		mtitle.add_theme_color_override("font_color", UIStyle.COL_SLATE)
		mvb.add_child(mtitle)

		var mdesc := Label.new()
		mdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mdesc.text = str(m["desc"])
		mdesc.add_theme_font_size_override("font_size", 11)
		mdesc.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
		mvb.add_child(mdesc)

		var mprog := Label.new()
		mprog.text = "Progress: %d / %d  •  Reward: %s (%d pts)" % [int(st["progress"]), int(st["goal"]), str(reward_item["name"]), int(reward_item["value"])]
		mprog.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mprog.add_theme_font_size_override("font_size", 11)
		mprog.add_theme_color_override("font_color", UIStyle.COL_TEAL)
		mvb.add_child(mprog)

		if claimed:
			var done_lbl := Label.new()
			done_lbl.text = "✓ Reward Claimed!"
			done_lbl.add_theme_font_size_override("font_size", 12)
			done_lbl.add_theme_color_override("font_color", UIStyle.COL_GREEN)
			mvb.add_child(done_lbl)
		elif completed:
			var claim_btn := Button.new()
			claim_btn.text = "★ Claim %s!" % str(reward_item["name"])
			UIStyle.style_button(claim_btn, UIStyle.COL_AMBER, UIStyle.COL_SLATE, 8, 12)
			claim_btn.pressed.connect(func():
				if GameState.claim_mission(mid):
					Sfx.play("mission_complete")
					show_toast("🏆 Mission Complete! Earned special item: %s!" % str(reward_item["name"]))
					_refresh_hud()
			)
			mvb.add_child(claim_btn)

	# 1. Trade-up chain
	if GameState.trade_history.is_empty():
		var empty := Label.new()
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.text = "No trades completed yet!\nWalk up to Leo in Classroom 101 or anyone in the hallway and press [E] to start trading!"
		empty.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
		_chain_box.add_child(empty)
	else:
		for rec in GameState.trade_history:
			var gave_names: Array[String] = []
			for iid in rec["gave"]:
				gave_names.append(GameData.ITEMS[iid]["name"])
			var got_names: Array[String] = []
			for iid in rec["got"]:
				got_names.append(GameData.ITEMS[iid]["name"])
			var lbl := Label.new()
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.text = "#%d with %s (%s)\n   Gave: %s\n   Got:  %s  [Net: %d pts]" % [
				rec["step"], rec["npc_name"], rec["npc_group"],
				", ".join(gave_names), ", ".join(got_names), rec["net_worth"]
			]
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
			_chain_box.add_child(lbl)

	# Recent autonomous NPC-to-NPC trades across Sunnybrook!
	if not GameState.school_trade_feed.is_empty():
		var sep := Label.new()
		sep.text = "\n🏫 LIVE SCHOOL TRADES"
		sep.add_theme_font_size_override("font_size", 13)
		sep.add_theme_color_override("font_color", UIStyle.COL_AMBER_DARK)
		_chain_box.add_child(sep)
		for entry in GameState.school_trade_feed.slice(0, 8):
			var elbl := Label.new()
			elbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			elbl.text = "• %s" % str(entry.get("summary", ""))
			elbl.add_theme_font_size_override("font_size", 12)
			elbl.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
			_chain_box.add_child(elbl)

	# 2. Rumors
	if GameState.discovered_rumors.is_empty():
		var empty_r := Label.new()
		empty_r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_r.text = "Talk to people around Sunnybrook Elementary to uncover who wants what!"
		empty_r.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
		_rumors_box.add_child(empty_r)
	else:
		for r in GameState.discovered_rumors:
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", UIStyle.panel_box(Color("#F6F0E4"), 10, UIStyle.COL_BORDER, 1, false))
			var lbl := Label.new()
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.text = "%s (%s • %s):\n\"%s\"" % [r["npc_name"], r["group"], r["room"], r["rumor"]]
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
			card.add_child(lbl)
			_rumors_box.add_child(card)

	# 3. Directory grouped by school role!
	for grp in ["Student", "Teacher", "Administrator", "Staff"]:
		var g_lbl := Label.new()
		g_lbl.text = "— %sS —" % grp.to_upper()
		g_lbl.add_theme_font_size_override("font_size", 12)
		g_lbl.add_theme_color_override("font_color", GameData.GROUP_COLORS[grp])
		_directory_box.add_child(g_lbl)
		for npc_id in GameData.NPCS.keys():
			var npc: Dictionary = GameData.NPCS[npc_id]
			if npc["group"] != grp:
				continue
			var met := GameState.met_npcs.has(npc_id)
			var mark := "✓ " if met else "○ "
			var likes := ", ".join(npc["loved"]) if met else "Meet to discover"
			var entry := Label.new()
			entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			entry.text = "%s%s (%s) — %s\n    Loves: %s" % [mark, npc["name"], npc["role"], npc["room"], likes]
			entry.add_theme_font_size_override("font_size", 12)
			entry.add_theme_color_override("font_color", UIStyle.COL_SLATE if met else UIStyle.COL_SLATE_SOFT)
			_directory_box.add_child(entry)


func toggle_journal() -> void:
	journal_open = not journal_open
	_journal_overlay.visible = journal_open
	if journal_open:
		_refresh_journal()
	Sfx.play("click")
	journal_toggled.emit(journal_open)


var _in_trade_mode: bool = false
var _prompt_npc: Node = null
var _prompt_pickup: Node = null
var _prompt_locker: Node = null


func set_trade_mode(active: bool) -> void:
	_in_trade_mode = active
	_top_bar.visible = not active
	_bottom_bar.visible = not active
	if active:
		_intro_banner.visible = false
		_toast_panel.visible = false
		_ticker_panel.visible = false


func set_nearby_npc(npc: Node) -> void:
	_prompt_npc = npc
	_refresh_prompt()


func set_nearby_pickup(pickup: Node) -> void:
	_prompt_pickup = pickup
	_refresh_prompt()


func set_nearby_locker(locker: Node) -> void:
	_prompt_locker = locker
	_refresh_prompt()


func _refresh_prompt() -> void:
	if _prompt_pickup != null and is_instance_valid(_prompt_pickup):
		var item: Dictionary = GameData.ITEMS[_prompt_pickup.item_id]
		_prompt_lbl.text = "✦ Press [E] to Pick Up %s (%d pts • %s)" % [item["name"], item["value"], item["category"]]
		_prompt_panel.visible = true
	elif _prompt_locker != null and is_instance_valid(_prompt_locker):
		_prompt_lbl.text = "🔒 Press [E] to Open Your Locker #104 (%d items stored)" % GameState.locker_inventory.size()
		_prompt_panel.visible = true
	elif _prompt_npc != null and is_instance_valid(_prompt_npc):
		var d: Dictionary = _prompt_npc.npc_data
		_prompt_lbl.text = "Press [E] to Trade with %s  •  %s (%s)" % [d["name"], d["role"], d["group"]]
		_prompt_panel.visible = true
	else:
		_prompt_panel.visible = false


func show_school_trade_ticker(summary: String) -> void:
	if _in_trade_mode:
		return
	_ticker_lbl.text = "🏫 School Buzz: %s" % summary
	_ticker_panel.visible = true
	_ticker_timer = 6.5
	if journal_open:
		_refresh_journal()


func show_toast(msg: String) -> void:
	if _in_trade_mode:
		return
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_timer = 3.8


func _on_trade_completed(rec: Dictionary) -> void:
	var got_names: Array[String] = []
	for iid in rec["got"]:
		got_names.append(GameData.ITEMS[iid]["name"])
	show_toast("✨ Traded with %s! Received: %s" % [rec["npc_name"], ", ".join(got_names)])


func _on_rumor_discovered(npc_id: String) -> void:
	var npc: Dictionary = GameData.NPCS[npc_id]
	show_toast("💬 New school tip logged from %s! Press [Tab] for Journal." % npc["name"])


func _on_mission_ready(mission_id: String) -> void:
	var m: Dictionary = GameData.get_mission_by_id(mission_id)
	if not m.is_empty():
		Sfx.play("mission_complete")
		show_toast("🏆 Mission Ready: %s! Press [Tab] to claim your special item!" % str(m["title"]))
	_refresh_hud()


func _on_victory() -> void:
	Sfx.play("victory")
	_victory_preview.set_item("school_trophy")
	_victory_stats_lbl.text = "You traded all the way from a 3-pt Red Paperclip to the 250-pt 1985 Golden Owl Trophy in %d trades!" % GameState.trade_history.size()
	var parts: Array[String] = ["Red Paperclip"]
	for rec in GameState.trade_history:
		var got_n: Array[String] = []
		for iid in rec["got"]:
			got_n.append(GameData.ITEMS[iid]["name"])
		parts.append("[b]%s[/b] (%s)" % [" + ".join(got_n), rec["npc_name"]])
	_victory_chain_lbl.text = " → ".join(parts)
	_victory_overlay.visible = true


func _process(delta: float) -> void:
	_room_lbl.text = GameState.current_room
	var clk: Node = get_node_or_null("/root/SchoolClock")
	if clk != null and _clock_lbl != null:
		_clock_lbl.text = "🕒 Day %d • %s • %s" % [int(clk.get("day")), str(clk.call("get_formatted_time")), str(clk.call("get_period_name"))]
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
	if _ticker_timer > 0.0:
		_ticker_timer -= delta
		if _ticker_timer <= 0.0:
			_ticker_panel.visible = false
	# Dismiss welcome card automatically once player starts walking
	if _intro_banner.visible and (Input.is_action_pressed("move_forward") or Input.is_action_pressed("move_back") or Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right")):
		_intro_banner.visible = false

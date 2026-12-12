extends Control
class_name SchoolMapUI
## Live architectural School Map UI for Sunnybrook Elementary.
## Renders both a sleek Bottom-Right dark-glass Live Minimap (230x175 px, clickable to expand)
## and a centered Expanded Full School Blueprint Map (880x620 px, warm cream-and-slate)
## with exact room geometry, doorway gaps, live NPCs, Locker #104, pickups, and player arrow.

signal full_map_toggled(is_open: bool)

const WORLD_MIN_X: float = -15.5
const WORLD_MAX_X: float = 17.0
const WORLD_MIN_Z: float = -12.5
const WORLD_MAX_Z: float = 14.5

var full_map_open: bool = false

var _player_ref: Node3D = null
var _npcs_ref: Array = []
var _locker_pos: Vector3 = Vector3(-4.2, 0.0, -2.25)
var _spawner_ref: Node3D = null
var _minimap_allowed: bool = true

# Bottom-right Live Minimap nodes
var _minimap_panel: PanelContainer = null
var _minimap_normal_sb: StyleBoxFlat = null
var _minimap_hover_sb: StyleBoxFlat = null
var _minimap_canvas: _MapCanvas = null
var _minimap_room_lbl: Label = null

# Centered Full School Blueprint Map nodes
var _full_backdrop: ColorRect = null
var _full_center: CenterContainer = null
var _full_panel: PanelContainer = null
var _full_canvas: _MapCanvas = null
var _full_clock_lbl: Label = null
var _full_room_pill_lbl: Label = null
var _full_stats_lbl: Label = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_minimap()
	_build_full_map()
	_sync_visibility()


func setup(player_ref: Node3D, npcs_ref: Array, locker_pos: Vector3, spawner_ref: Node3D) -> void:
	_player_ref = player_ref
	_npcs_ref = npcs_ref
	_locker_pos = locker_pos
	_spawner_ref = spawner_ref
	if _minimap_canvas != null:
		_minimap_canvas.bind_refs(player_ref, npcs_ref, locker_pos, spawner_ref)
	if _full_canvas != null:
		_full_canvas.bind_refs(player_ref, npcs_ref, locker_pos, spawner_ref)


func set_minimap_visible(vis: bool) -> void:
	_minimap_allowed = vis
	if not vis and full_map_open:
		full_map_open = false
		full_map_toggled.emit(false)
	_sync_visibility()


func toggle_full_map() -> void:
	if not full_map_open and not _minimap_allowed:
		return
	full_map_open = not full_map_open
	Sfx.play("click")
	_sync_visibility()
	if full_map_open:
		_refresh_full_map_header()
	full_map_toggled.emit(full_map_open)


func close_full_map() -> void:
	if not full_map_open:
		return
	full_map_open = false
	Sfx.play("click")
	_sync_visibility()
	full_map_toggled.emit(false)


func _sync_visibility() -> void:
	if _minimap_panel != null:
		_minimap_panel.visible = _minimap_allowed and not full_map_open
	if _full_backdrop != null:
		_full_backdrop.visible = full_map_open
	if _full_center != null:
		_full_center.visible = full_map_open


func _unhandled_input(event: InputEvent) -> void:
	if full_map_open and event.is_action_pressed("ui_cancel"):
		close_full_map()
		get_viewport().set_input_as_handled()
		return


func _build_minimap() -> void:
	_minimap_normal_sb = UIStyle.dark_glass(14, 0.88)
	_minimap_normal_sb.content_margin_left = 10
	_minimap_normal_sb.content_margin_right = 10
	_minimap_normal_sb.content_margin_top = 8
	_minimap_normal_sb.content_margin_bottom = 8

	_minimap_hover_sb = _minimap_normal_sb.duplicate() as StyleBoxFlat
	_minimap_hover_sb.border_color = Color("#F2C454")
	_minimap_hover_sb.set_border_width_all(2)

	_minimap_panel = PanelContainer.new()
	_minimap_panel.custom_minimum_size = Vector2(236.0, 178.0)
	_minimap_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_minimap_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_minimap_panel.add_theme_stylebox_override("panel", _minimap_normal_sb)
	_minimap_panel.gui_input.connect(_on_minimap_gui_input)
	_minimap_panel.mouse_entered.connect(_on_minimap_hover.bind(true))
	_minimap_panel.mouse_exited.connect(_on_minimap_hover.bind(false))
	add_child(_minimap_panel)
	_minimap_panel.anchor_left = 1.0
	_minimap_panel.anchor_top = 1.0
	_minimap_panel.anchor_right = 1.0
	_minimap_panel.anchor_bottom = 1.0
	_minimap_panel.offset_left = -256.0
	_minimap_panel.offset_top = -196.0
	_minimap_panel.offset_right = -20.0
	_minimap_panel.offset_bottom = -18.0

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap_panel.add_child(vb)

	# Subtle compact header row
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(head)

	var map_lbl := Label.new()
	map_lbl.text = "MAP [M]"
	map_lbl.add_theme_font_size_override("font_size", 11)
	map_lbl.add_theme_color_override("font_color", Color("#F2C454"))
	map_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(map_lbl)

	_minimap_room_lbl = Label.new()
	_minimap_room_lbl.text = "Main Hallway"
	_minimap_room_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_minimap_room_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_minimap_room_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_minimap_room_lbl.add_theme_font_size_override("font_size", 11)
	_minimap_room_lbl.add_theme_color_override("font_color", Color("#C9DBE3"))
	_minimap_room_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_minimap_room_lbl)

	_minimap_canvas = _MapCanvas.new(false)
	_minimap_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_minimap_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_minimap_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_minimap_canvas)


func _on_minimap_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			toggle_full_map()
			accept_event()


func _on_minimap_hover(hovered: bool) -> void:
	if _minimap_panel != null:
		_minimap_panel.add_theme_stylebox_override("panel", _minimap_hover_sb if hovered else _minimap_normal_sb)


func _build_full_map() -> void:
	_full_backdrop = ColorRect.new()
	_full_backdrop.color = Color(0.06, 0.11, 0.15, 0.56)
	_full_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_backdrop.gui_input.connect(_on_full_backdrop_input)
	_full_backdrop.visible = false
	add_child(_full_backdrop)
	_full_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_full_center = CenterContainer.new()
	_full_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full_center.visible = false
	add_child(_full_center)
	_full_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_full_panel = PanelContainer.new()
	_full_panel.custom_minimum_size = Vector2(880.0, 620.0)
	_full_panel.add_theme_stylebox_override("panel", UIStyle.panel_box(UIStyle.COL_CREAM, 18, UIStyle.COL_TEAL, 3, true))
	_full_center.add_child(_full_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_full_panel.add_child(vb)

	# --- 1. BLUEPRINT HEADER ---
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	head.add_child(title_col)

	var title_line := HBoxContainer.new()
	title_line.add_theme_constant_override("separation", 10)
	title_col.add_child(title_line)

	var title_lbl := Label.new()
	title_lbl.text = "🗺 Sunnybrook Elementary — School Blueprint"
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE)
	title_line.add_child(title_lbl)

	var room_pill := PanelContainer.new()
	room_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	room_pill.add_theme_stylebox_override("panel", UIStyle.pill_box(UIStyle.COL_TEAL))
	title_line.add_child(room_pill)

	_full_room_pill_lbl = Label.new()
	_full_room_pill_lbl.text = "Main Hallway"
	_full_room_pill_lbl.add_theme_font_size_override("font_size", 11)
	_full_room_pill_lbl.add_theme_color_override("font_color", Color.WHITE)
	room_pill.add_child(_full_room_pill_lbl)

	_full_clock_lbl = Label.new()
	_full_clock_lbl.text = "Live Campus Floorplan • Real-Time NPC & Pickup Tracker"
	_full_clock_lbl.add_theme_font_size_override("font_size", 13)
	_full_clock_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
	title_col.add_child(_full_clock_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕ Close [M / Esc]"
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UIStyle.style_button(close_btn, UIStyle.COL_SLATE_SOFT, Color.WHITE, 10, 14)
	close_btn.pressed.connect(close_full_map)
	head.add_child(close_btn)

	# --- 2. ARCHITECTURAL BLUEPRINT FRAME ---
	var map_frame := PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var frame_sb := UIStyle.panel_box(Color("#F6F1E5"), 12, Color("#C6BDA8"), 2, false)
	frame_sb.content_margin_left = 8
	frame_sb.content_margin_right = 8
	frame_sb.content_margin_top = 8
	frame_sb.content_margin_bottom = 8
	map_frame.add_theme_stylebox_override("panel", frame_sb)
	vb.add_child(map_frame)

	_full_canvas = _MapCanvas.new(true)
	_full_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_full_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(_full_canvas)

	# --- 3. CRISP LEGEND & LIVE STATS FOOTER ---
	var legend_panel := PanelContainer.new()
	var leg_sb := UIStyle.panel_box(UIStyle.COL_CREAM_DARK, 10, UIStyle.COL_BORDER, 1, false)
	leg_sb.content_margin_left = 12
	leg_sb.content_margin_right = 12
	leg_sb.content_margin_top = 7
	leg_sb.content_margin_bottom = 7
	legend_panel.add_theme_stylebox_override("panel", leg_sb)
	vb.add_child(legend_panel)

	var leg_row := HBoxContainer.new()
	leg_row.add_theme_constant_override("separation", 12)
	legend_panel.add_child(leg_row)

	var legend_items: Array[Array] = [
		["▲ You", UIStyle.COL_SLATE],
		["■ Locker #104", UIStyle.COL_AMBER_DARK],
		["◆ Pickup", Color("#C28612")],
		["● Student", GameData.GROUP_COLORS["Student"]],
		["● Teacher", GameData.GROUP_COLORS["Teacher"]],
		["● Admin", GameData.GROUP_COLORS["Administrator"]],
		["● Staff", GameData.GROUP_COLORS["Staff"]],
	]
	for entry: Array in legend_items:
		var lbl := Label.new()
		lbl.text = str(entry[0])
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", entry[1])
		leg_row.add_child(lbl)

	_full_stats_lbl = Label.new()
	_full_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_full_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_full_stats_lbl.add_theme_font_size_override("font_size", 12)
	_full_stats_lbl.add_theme_color_override("font_color", UIStyle.COL_SLATE_SOFT)
	leg_row.add_child(_full_stats_lbl)


func _on_full_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close_full_map()


func _refresh_full_map_header() -> void:
	if _full_room_pill_lbl != null:
		_full_room_pill_lbl.text = "📍 %s" % GameState.current_room

	var clock_node: Node = get_node_or_null("/root/SchoolClock")
	if _full_clock_lbl != null:
		if clock_node != null and clock_node.has_method("get_formatted_time") and clock_node.has_method("get_period_name"):
			var day_num: int = int(clock_node.get("day"))
			var time_str: String = str(clock_node.call("get_formatted_time"))
			var period_str: String = str(clock_node.call("get_period_name"))
			_full_clock_lbl.text = "🕒 Day %d  •  %s  —  %s" % [day_num, time_str, period_str]
		else:
			_full_clock_lbl.text = "Live Campus Floorplan  •  Real-Time NPC & Pickup Tracker"

	if _full_stats_lbl != null:
		var pickup_count: int = _count_active_pickups()
		_full_stats_lbl.text = "NPCs: %d  •  Pickups on Campus: %d" % [_npcs_ref.size(), pickup_count]


func _count_active_pickups() -> int:
	if _spawner_ref != null and is_instance_valid(_spawner_ref):
		if _spawner_ref.has_method("get_active_pickups"):
			var active_raw: Variant = _spawner_ref.call("get_active_pickups")
			if active_raw is Array:
				return (active_raw as Array).size()
		var count: int = 0
		for child: Node in _spawner_ref.get_children():
			if child is Node3D and is_instance_valid(child):
				if child.has_method("can_collect") and not bool(child.call("can_collect")):
					continue
				if "is_collected" in child and bool(child.get("is_collected")):
					continue
				count += 1
		return count
	var group_count: int = 0
	var group_nodes: Array[Node] = get_tree().get_nodes_in_group("world_pickups")
	for node: Node in group_nodes:
		if node is Node3D and is_instance_valid(node):
			if "is_collected" in node and bool(node.get("is_collected")):
				continue
			group_count += 1
	return group_count


func _process(delta: float) -> void:
	if _minimap_panel != null and _minimap_panel.visible:
		if _minimap_room_lbl != null:
			_minimap_room_lbl.text = GameState.current_room
		if _minimap_canvas != null:
			_minimap_canvas.advance_anim(delta)
			_minimap_canvas.queue_redraw()

	if full_map_open:
		_refresh_full_map_header()
		if _full_canvas != null:
			_full_canvas.advance_anim(delta)
			_full_canvas.queue_redraw()


# ==============================================================================
# DEDICATED ARCHITECTURAL MAP CANVAS (_draw)
# ==============================================================================
class _MapCanvas extends Control:
	const WORLD_MIN_X: float = -15.5
	const WORLD_MAX_X: float = 17.0
	const WORLD_MIN_Z: float = -12.5
	const WORLD_MAX_Z: float = 14.5
	const WORLD_W: float = 32.5
	const WORLD_H: float = 27.0

	# Exact room footprints matching school_builder.gd
	const ROOMS: Array[Dictionary] = [
		{
			"name": "Main Hallway",
			"short": "HALL",
			"rect": Rect2(-15.0, -3.0, 30.0, 6.0),
			"label_pos": Vector2(0.0, 0.0),
			"fill_full": Color("#EAE4D6"),
			"fill_mini": Color(0.24, 0.32, 0.38, 0.88),
		},
		{
			"name": "Classroom 101",
			"short": "101",
			"rect": Rect2(-15.0, -12.0, 12.0, 9.0),
			"label_pos": Vector2(-9.0, -7.5),
			"fill_full": Color("#EFE3C8"),
			"fill_mini": Color(0.30, 0.29, 0.24, 0.85),
		},
		{
			"name": "Library Nook",
			"short": "LIB",
			"rect": Rect2(-3.0, -12.0, 6.0, 9.0),
			"label_pos": Vector2(0.0, -7.5),
			"fill_full": Color("#EEDAC9"),
			"fill_mini": Color(0.33, 0.25, 0.25, 0.85),
		},
		{
			"name": "Front Reception",
			"short": "REC",
			"rect": Rect2(3.0, -12.0, 5.4, 9.0),
			"label_pos": Vector2(5.7, -7.5),
			"fill_full": Color("#D9E3EC"),
			"fill_mini": Color(0.21, 0.27, 0.36, 0.86),
		},
		{
			"name": "Principal's Office",
			"short": "PRIN",
			"rect": Rect2(8.4, -12.0, 6.6, 9.0),
			"label_pos": Vector2(11.7, -7.5),
			"fill_full": Color("#CEDBE8"),
			"fill_mini": Color(0.25, 0.24, 0.37, 0.88),
		},
		{
			"name": "Cafeteria",
			"short": "CAFE",
			"rect": Rect2(-15.0, 3.0, 14.0, 9.0),
			"label_pos": Vector2(-8.0, 7.5),
			"fill_full": Color("#DCEAE0"),
			"fill_mini": Color(0.22, 0.33, 0.29, 0.85),
		},
		{
			"name": "Custodian's Corner",
			"short": "CUST",
			"rect": Rect2(-1.0, 3.0, 6.0, 7.0),
			"label_pos": Vector2(2.0, 6.5),
			"fill_full": Color("#E1E4E2"),
			"fill_mini": Color(0.26, 0.29, 0.31, 0.85),
		},
		{
			"name": "Sunny Courtyard",
			"short": "YARD",
			"rect": Rect2(5.0, 3.0, 11.4, 10.8),
			"label_pos": Vector2(10.7, 8.4),
			"fill_full": Color("#D6EBC6"),
			"fill_mini": Color(0.23, 0.37, 0.24, 0.88),
		},
	]

	# Exact interior & exterior walls with accurate doorway openings from school_builder.gd
	const SOLID_WALLS: Array[Array] = [
		# Outer school walls
		[Vector2(-15.0, -12.0), Vector2(15.0, -12.0)],
		[Vector2(-15.0, -12.0), Vector2(-15.0, 12.0)],
		[Vector2(15.0, -12.0), Vector2(15.0, 3.0)],
		[Vector2(-15.0, 12.0), Vector2(-1.0, 12.0)],
		[Vector2(-1.0, 3.0), Vector2(-1.0, 12.0)],
		[Vector2(-1.0, 10.0), Vector2(5.0, 10.0)],
		[Vector2(5.0, 3.0), Vector2(5.0, 10.0)],
		# Hallway North Partition (z = -3.0) with 3 doorways
		[Vector2(-15.0, -3.0), Vector2(-10.4, -3.0)],
		[Vector2(-7.6, -3.0), Vector2(-2.2, -3.0)],
		[Vector2(2.2, -3.0), Vector2(4.8, -3.0)],
		[Vector2(7.6, -3.0), Vector2(15.0, -3.0)],
		# Hallway South Partition (z = 3.0) with 3 doorways
		[Vector2(-15.0, 3.0), Vector2(-10.3, 3.0)],
		[Vector2(-6.7, 3.0), Vector2(0.7, 3.0)],
		[Vector2(3.3, 3.0), Vector2(8.2, 3.0)],
		[Vector2(11.8, 3.0), Vector2(15.0, 3.0)],
		# Wing dividers
		[Vector2(-3.0, -12.0), Vector2(-3.0, -3.0)],
		[Vector2(3.0, -12.0), Vector2(3.0, -3.0)],
		# Principal's Office divider solid bottom stub (doorway is z = -7.2..-4.4)
		[Vector2(8.4, -4.4), Vector2(8.4, -3.0)],
	]

	# Glass executive partition between Front Reception & Principal's Office
	const GLASS_WALLS: Array[Array] = [
		[Vector2(8.4, -12.0), Vector2(8.4, -7.2)],
	]

	# Low brick garden walls framing the Sunny Courtyard
	const COURTYARD_WALLS: Array[Array] = [
		[Vector2(5.0, 10.0), Vector2(5.0, 13.8)],
		[Vector2(5.0, 13.8), Vector2(16.4, 13.8)],
		[Vector2(16.4, 3.0), Vector2(16.4, 13.8)],
		[Vector2(15.0, 3.0), Vector2(16.4, 3.0)],
	]

	# Doorway thresholds for crisp architectural polish in Full Map view
	const DOORWAYS: Array[Array] = [
		[Vector2(-10.4, -3.0), Vector2(-7.6, -3.0)],
		[Vector2(-2.2, -3.0), Vector2(2.2, -3.0)],
		[Vector2(4.8, -3.0), Vector2(7.6, -3.0)],
		[Vector2(-10.3, 3.0), Vector2(-6.7, 3.0)],
		[Vector2(0.7, 3.0), Vector2(3.3, 3.0)],
		[Vector2(8.2, 3.0), Vector2(11.8, 3.0)],
		[Vector2(8.4, -7.2), Vector2(8.4, -4.4)],
	]

	var _is_full_map: bool = false
	var _player_ref: Node3D = null
	var _npcs_ref: Array = []
	var _locker_pos: Vector3 = Vector3(-4.2, 0.0, -2.25)
	var _spawner_ref: Node3D = null
	var _anim_time: float = 0.0

	var _scale_px: float = 1.0
	var _origin_px: Vector2 = Vector2.ZERO


	func _init(is_full: bool = false) -> void:
		_is_full_map = is_full


	func bind_refs(player_ref: Node3D, npcs_ref: Array, locker_pos: Vector3, spawner_ref: Node3D) -> void:
		_player_ref = player_ref
		_npcs_ref = npcs_ref
		_locker_pos = locker_pos
		_spawner_ref = spawner_ref
		queue_redraw()


	func advance_anim(delta: float) -> void:
		_anim_time += delta


	func _compute_transform() -> void:
		var pad: float = 18.0 if _is_full_map else 4.0
		var avail_w: float = maxf(10.0, size.x - pad * 2.0)
		var avail_h: float = maxf(10.0, size.y - pad * 2.0)
		_scale_px = minf(avail_w / WORLD_W, avail_h / WORLD_H)
		var map_w: float = WORLD_W * _scale_px
		var map_h: float = WORLD_H * _scale_px
		_origin_px = Vector2((size.x - map_w) * 0.5, (size.y - map_h) * 0.5)


	func _world_to_canvas(wx: float, wz: float) -> Vector2:
		return Vector2(
			_origin_px.x + (wx - WORLD_MIN_X) * _scale_px,
			_origin_px.y + (wz - WORLD_MIN_Z) * _scale_px
		)


	func _world_rect_to_canvas(r: Rect2) -> Rect2:
		var tl: Vector2 = _world_to_canvas(r.position.x, r.position.y)
		return Rect2(tl, Vector2(r.size.x * _scale_px, r.size.y * _scale_px))


	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return
		_compute_transform()

		var font: Font = ThemeDB.fallback_font
		_draw_backdrop_grid()
		_draw_rooms(font)
		_draw_walls()
		_draw_locker(font)
		_draw_pickups()
		_draw_npcs(font)
		_draw_player(font)
		if _is_full_map:
			_draw_compass_rose(font)


	func _draw_backdrop_grid() -> void:
		if not _is_full_map:
			# Subtle dark-slate blueprint inner surface for the minimap
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.13, 0.17, 0.72), true)
			return

		# Subtle architectural drafting gridlines across the blueprint canvas
		var grid_col := Color(0.54, 0.50, 0.42, 0.14)
		var gx: float = -15.0
		while gx <= 16.5:
			var a: Vector2 = _world_to_canvas(gx, WORLD_MIN_Z)
			var b: Vector2 = _world_to_canvas(gx, WORLD_MAX_Z)
			draw_line(a, b, grid_col, 1.0)
			gx += 2.0
		var gz: float = -12.0
		while gz <= 14.0:
			var a: Vector2 = _world_to_canvas(WORLD_MIN_X, gz)
			var b: Vector2 = _world_to_canvas(WORLD_MAX_X, gz)
			draw_line(a, b, grid_col, 1.0)
			gz += 2.0


	func _draw_rooms(font: Font) -> void:
		var active_room: String = GameState.current_room

		for room: Dictionary in ROOMS:
			var world_rect: Rect2 = room["rect"]
			var canvas_rect: Rect2 = _world_rect_to_canvas(world_rect)
			var fill_col: Color = room["fill_full"] if _is_full_map else room["fill_mini"]
			var room_name: String = str(room["name"])

			# Subtle active room warm tint so player immediately spots their wing
			if room_name == active_room:
				fill_col = fill_col.lerp(Color("#FFE79E"), 0.22 if _is_full_map else 0.16)

			draw_rect(canvas_rect, fill_col, true)

			# Architectural accents inside specific rooms on the Full Blueprint Map
			if _is_full_map:
				if room_name == "Library Nook":
					var rug_rect: Rect2 = _world_rect_to_canvas(Rect2(-1.8, -9.7, 3.6, 3.8))
					draw_rect(rug_rect, Color(0.72, 0.29, 0.22, 0.22), true)
					draw_rect(rug_rect, Color(0.72, 0.29, 0.22, 0.42), false, 1.5)
				elif room_name == "Sunny Courtyard":
					var patio_rect: Rect2 = _world_rect_to_canvas(Rect2(5.4, 3.4, 10.2, 9.6))
					draw_rect(patio_rect, Color(0.92, 0.87, 0.76, 0.46), true)
				elif room_name == "Principal's Office":
					# Trophy pedestal indicator inside Principal Vance's Office
					var ped_pt: Vector2 = _world_to_canvas(13.8, -7.8)
					draw_circle(ped_pt, 5.0, Color(0.89, 0.65, 0.16, 0.35))

			# Room Labels
			var label_world: Vector2 = room["label_pos"]
			var label_px: Vector2 = _world_to_canvas(label_world.x, label_world.y)
			if _is_full_map:
				var fsize: int = 12 if room_name != "Front Reception" else 11
				var text: String = room_name.to_upper()
				if room_name == "Principal's Office":
					text = "PRINCIPAL'S\nOFFICE"
				elif room_name == "Front Reception":
					text = "FRONT\nRECEPTION"
				elif room_name == "Custodian's Corner":
					text = "CUSTODIAN'S\nCORNER"
				var lines: PackedStringArray = text.split("\n")
				var line_h: float = float(fsize) + 2.0
				var start_y: float = label_px.y - (float(lines.size() - 1) * line_h * 0.5)
				var txt_col: Color = Color(0.14, 0.24, 0.30, 0.55 if room_name != active_room else 0.78)
				for idx: int in range(lines.size()):
					var line_str: String = lines[idx]
					var sz: Vector2 = font.get_string_size(line_str, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize)
					var pos := Vector2(label_px.x - sz.x * 0.5, start_y + float(idx) * line_h + float(fsize) * 0.35)
					draw_string(font, pos, line_str, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize, txt_col)
			else:
				var short_txt: String = str(room["short"])
				var mfsize: int = 8
				var msz: Vector2 = font.get_string_size(short_txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, mfsize)
				var mpos := Vector2(label_px.x - msz.x * 0.5, label_px.y + float(mfsize) * 0.35)
				draw_string(font, mpos, short_txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, mfsize, Color(0.95, 0.97, 1.0, 0.30))


	func _draw_walls() -> void:
		# Doorway subtle threshold dashes in Full Map view
		if _is_full_map:
			for dw: Array in DOORWAYS:
				var da: Vector2 = _world_to_canvas((dw[0] as Vector2).x, (dw[0] as Vector2).y)
				var db: Vector2 = _world_to_canvas((dw[1] as Vector2).x, (dw[1] as Vector2).y)
				draw_dashed_line(da, db, Color(0.45, 0.56, 0.62, 0.45), 1.5, 4.0)

		# Solid interior & perimeter architectural walls
		var wall_col: Color = Color("#213844") if _is_full_map else Color(0.84, 0.91, 0.96, 0.85)
		var wall_w: float = 3.0 if _is_full_map else 1.75
		for seg: Array in SOLID_WALLS:
			var a: Vector2 = _world_to_canvas((seg[0] as Vector2).x, (seg[0] as Vector2).y)
			var b: Vector2 = _world_to_canvas((seg[1] as Vector2).x, (seg[1] as Vector2).y)
			draw_line(a, b, wall_col, wall_w, true)

		# Glass partition wall (Front Reception <-> Principal's Office)
		var glass_col: Color = Color("#3D96AA") if _is_full_map else Color(0.55, 0.88, 0.98, 0.85)
		for gseg: Array in GLASS_WALLS:
			var ga: Vector2 = _world_to_canvas((gseg[0] as Vector2).x, (gseg[0] as Vector2).y)
			var gb: Vector2 = _world_to_canvas((gseg[1] as Vector2).x, (gseg[1] as Vector2).y)
			draw_line(ga, gb, glass_col, 2.4 if _is_full_map else 1.5, true)

		# Courtyard low brick garden walls
		var brick_col: Color = Color("#B56241") if _is_full_map else Color(0.85, 0.56, 0.40, 0.85)
		var brick_w: float = 2.6 if _is_full_map else 1.6
		for cseg: Array in COURTYARD_WALLS:
			var ca: Vector2 = _world_to_canvas((cseg[0] as Vector2).x, (cseg[0] as Vector2).y)
			var cb: Vector2 = _world_to_canvas((cseg[1] as Vector2).x, (cseg[1] as Vector2).y)
			draw_line(ca, cb, brick_col, brick_w, true)


	func _draw_locker(font: Font) -> void:
		var pt: Vector2 = _world_to_canvas(_locker_pos.x, _locker_pos.z)
		var half: float = 6.0 if _is_full_map else 3.4
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 3.0)

		# Subtle warm golden aura
		draw_circle(pt, half + 3.0 + pulse * 1.5, Color(0.95, 0.76, 0.22, 0.24))

		var sq := Rect2(pt - Vector2(half, half), Vector2(half * 2.0, half * 2.0))
		draw_rect(sq, Color("#F5BE38"), true)
		draw_rect(sq, Color("#1A2D38"), false, 1.8 if _is_full_map else 1.2)
		# Crisp inner gold highlight dot
		draw_rect(Rect2(pt - Vector2(half * 0.35, half * 0.35), Vector2(half * 0.7, half * 0.7)), Color("#FFF4C2"), true)

		if _is_full_map:
			_draw_map_tag(font, pt + Vector2(0.0, -half - 9.0), "Locker #104", Color("#FFF6D6"), Color("#8A5B0B"), 10)


	func _draw_pickups() -> void:
		var positions: Array[Vector3] = _get_active_pickup_positions()
		var r: float = (5.2 if _is_full_map else 2.8) + sin(_anim_time * 4.2) * (0.6 if _is_full_map else 0.3)

		for pos: Vector3 in positions:
			var pt: Vector2 = _world_to_canvas(pos.x, pos.z)
			var diamond := PackedVector2Array([
				pt + Vector2(0.0, -r),
				pt + Vector2(r * 0.85, 0.0),
				pt + Vector2(0.0, r),
				pt + Vector2(-r * 0.85, 0.0),
			])
			draw_circle(pt, r * 1.35, Color(1.0, 0.88, 0.35, 0.22))
			draw_colored_polygon(diamond, Color("#FFE05C"))
			draw_polyline(PackedVector2Array([diamond[0], diamond[1], diamond[2], diamond[3], diamond[0]]), Color("#8C5708"), 1.2 if _is_full_map else 0.9, true)
			draw_circle(pt, maxf(1.0, r * 0.24), Color("#FFFDF0"))


	func _get_active_pickup_positions() -> Array[Vector3]:
		var positions: Array[Vector3] = []
		if _spawner_ref != null and is_instance_valid(_spawner_ref):
			if _spawner_ref.has_method("get_active_pickups"):
				var active_raw: Variant = _spawner_ref.call("get_active_pickups")
				if active_raw is Array:
					for entry: Variant in (active_raw as Array):
						var p3d: Node3D = entry as Node3D
						if p3d != null and is_instance_valid(p3d):
							positions.append(p3d.global_position)
					return positions
			for child: Node in _spawner_ref.get_children():
				var p3d: Node3D = child as Node3D
				if p3d == null or not is_instance_valid(p3d):
					continue
				if p3d.has_method("can_collect") and not bool(p3d.call("can_collect")):
					continue
				if "is_collected" in p3d and bool(p3d.get("is_collected")):
					continue
				positions.append(p3d.global_position)
			return positions

		var group_nodes: Array[Node] = get_tree().get_nodes_in_group("world_pickups")
		for node: Node in group_nodes:
			var p3d: Node3D = node as Node3D
			if p3d == null or not is_instance_valid(p3d):
				continue
			if "is_collected" in p3d and bool(p3d.get("is_collected")):
				continue
			positions.append(p3d.global_position)
		return positions


	func _draw_npcs(font: Font) -> void:
		var dot_r: float = 5.6 if _is_full_map else 3.0
		var placed_labels: Array[Rect2] = []

		for npc_variant: Variant in _npcs_ref:
			if not (npc_variant is Node3D):
				continue
			var npc_node: Node3D = npc_variant as Node3D
			if not is_instance_valid(npc_node):
				continue

			var npc_pos: Vector3 = npc_node.global_position
			var pt: Vector2 = _world_to_canvas(npc_pos.x, npc_pos.z)

			var gcol: Color = Color("#2A9D8F")
			var npc_name: String = ""
			var raw_data: Variant = npc_node.get("npc_data")
			if raw_data is Dictionary:
				var d: Dictionary = raw_data as Dictionary
				if d.has("group_color"):
					gcol = d["group_color"]
				if d.has("name"):
					npc_name = str(d["name"])

			# Crisp border ring + filled role-colored dot
			var ring_col: Color = Color("#162630") if _is_full_map else Color(1.0, 1.0, 1.0, 0.85)
			draw_circle(pt, dot_r + (1.6 if _is_full_map else 0.9), ring_col)
			draw_circle(pt, dot_r, gcol)
			# Specular top-left pip for cozy tactile polish
			draw_circle(pt + Vector2(-dot_r * 0.28, -dot_r * 0.28), dot_r * 0.26, Color(1.0, 1.0, 1.0, 0.45))

			if _is_full_map and not npc_name.is_empty():
				var fsize: int = 10
				var tsize: Vector2 = font.get_string_size(npc_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize)
				var pill_w: float = tsize.x + 8.0
				var pill_h: float = float(fsize) + 4.0

				# Smart collision-avoidance offsets so nearby NPCs never stack text
				var candidate_offsets: Array[Vector2] = [
					Vector2(0.0, dot_r + pill_h * 0.5 + 3.0),
					Vector2(0.0, -dot_r - pill_h * 0.5 - 3.0),
					Vector2(dot_r + pill_w * 0.5 + 4.0, 0.0),
					Vector2(-dot_r - pill_w * 0.5 - 4.0, 0.0),
					Vector2(0.0, dot_r + pill_h * 1.5 + 5.0),
				]
				var chosen_center: Vector2 = pt + candidate_offsets[0]
				for off: Vector2 in candidate_offsets:
					var test_center: Vector2 = pt + off
					var test_rect := Rect2(test_center - Vector2(pill_w * 0.5, pill_h * 0.5), Vector2(pill_w, pill_h))
					var overlaps: bool = false
					for existing: Rect2 in placed_labels:
						if test_rect.intersects(existing):
							overlaps = true
							break
					if not overlaps:
						chosen_center = test_center
						break

				placed_labels.append(Rect2(chosen_center - Vector2(pill_w * 0.5, pill_h * 0.5), Vector2(pill_w, pill_h)))
				_draw_map_tag(font, chosen_center, npc_name, Color(0.99, 0.98, 0.94, 0.90), gcol.darkened(0.32), fsize)


	func _draw_player(font: Font) -> void:
		if _player_ref == null or not is_instance_valid(_player_ref):
			return

		var ppos: Vector3 = _player_ref.global_position
		var pt: Vector2 = _world_to_canvas(ppos.x, ppos.z)

		# Derive player forward direction on XZ map plane
		var fwd := Vector2(0.0, -1.0)
		var yaw_var: Variant = _player_ref.get("camera_yaw")
		if yaw_var is float or yaw_var is int:
			var yaw: float = float(yaw_var)
			fwd = Vector2(-sin(yaw), -cos(yaw)).normalized()
		else:
			var f3: Vector3 = -_player_ref.global_transform.basis.z
			var f2 := Vector2(f3.x, f3.z)
			if f2.length_squared() > 0.0001:
				fwd = f2.normalized()

		var right := Vector2(-fwd.y, fwd.x)
		var arrow_len: float = 11.5 if _is_full_map else 6.8
		var arrow_w: float = 8.0 if _is_full_map else 4.8
		var pulse: float = 0.5 + 0.5 * sin(_anim_time * 3.8)

		# Subtle directional sight cone ahead of player
		var cone_len: float = 24.0 if _is_full_map else 13.0
		var cone_half_w: float = 12.0 if _is_full_map else 6.5
		var cone := PackedVector2Array([
			pt,
			pt + fwd * cone_len + right * cone_half_w,
			pt + fwd * cone_len - right * cone_half_w,
		])
		draw_colored_polygon(cone, Color(1.0, 0.88, 0.40, 0.20 if _is_full_map else 0.24))

		# Pulsing golden locator halo
		draw_circle(pt, (10.0 if _is_full_map else 5.8) + pulse * (3.0 if _is_full_map else 1.8), Color(1.0, 0.84, 0.28, 0.28))

		# Crisp chevron directional arrow triangle (white core + warm gold border)
		var tip: Vector2 = pt + fwd * arrow_len
		var back_l: Vector2 = pt - fwd * (arrow_len * 0.62) - right * (arrow_w * 0.65)
		var notch: Vector2 = pt - fwd * (arrow_len * 0.28)
		var back_r: Vector2 = pt - fwd * (arrow_len * 0.62) + right * (arrow_w * 0.65)

		var poly := PackedVector2Array([tip, back_l, notch, back_r])
		var outline := PackedVector2Array([tip, back_l, notch, back_r, tip])

		draw_polyline(outline, Color("#14222B"), 4.2 if _is_full_map else 2.8, true)
		draw_colored_polygon(poly, Color("#FFFDF5"))
		draw_polyline(outline, Color("#F5BE38"), 2.0 if _is_full_map else 1.3, true)

		if _is_full_map:
			_draw_map_tag(font, pt + Vector2(0.0, -arrow_len - 10.0), "YOU", Color("#1E303C"), Color("#FFE066"), 10)


	func _draw_map_tag(font: Font, center_pos: Vector2, text: String, bg_col: Color, txt_col: Color, fsize: int) -> void:
		var tsize: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize)
		var pad_x: float = 4.0
		var pad_y: float = 2.0
		var box_size := Vector2(tsize.x + pad_x * 2.0, float(fsize) + pad_y * 2.0)
		var box_pos := center_pos - box_size * 0.5
		draw_rect(Rect2(box_pos, box_size), bg_col, true)
		draw_rect(Rect2(box_pos, box_size), Color(0.15, 0.24, 0.30, 0.22), false, 1.0)
		var baseline := Vector2(box_pos.x + pad_x, box_pos.y + float(fsize) + pad_y * 0.5 - 1.0)
		draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize, txt_col)


	func _draw_compass_rose(font: Font) -> void:
		# Crisp architectural compass rose tucked in the top-left corner of the blueprint sheet
		var c := Vector2(34.0, 34.0)
		var r: float = 14.0
		draw_circle(c, r + 4.0, Color(0.96, 0.94, 0.89, 0.85))
		draw_arc(c, r + 2.0, 0.0, TAU, 24, Color("#6D7D86"), 1.2, true)
		# North red-amber pointer & South slate pointer
		var n_tri := PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(3.5, 0.0), c + Vector2(-3.5, 0.0)])
		var s_tri := PackedVector2Array([c + Vector2(0.0, r), c + Vector2(3.5, 0.0), c + Vector2(-3.5, 0.0)])
		draw_colored_polygon(n_tri, Color("#D64B3A"))
		draw_colored_polygon(s_tri, Color("#3E5462"))
		draw_line(c + Vector2(-r * 0.72, 0.0), c + Vector2(r * 0.72, 0.0), Color("#3E5462"), 1.3, true)
		var n_sz: Vector2 = font.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10)
		draw_string(font, Vector2(c.x - n_sz.x * 0.5, c.y - r - 4.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color("#1E303C"))

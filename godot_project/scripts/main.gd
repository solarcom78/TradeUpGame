extends Node3D
## Root game controller coordinating Sunnybrook Elementary, save/load, school clock & schedules,
## continuous world pickups, personal Locker #104, missions, live school map, and trading.

const PickupSpawnerScript := preload("res://scripts/pickup_spawner.gd")
const NpcTradeManagerScript := preload("res://scripts/npc_trade_manager.gd")
const LockerUIScript := preload("res://scripts/locker_ui.gd")
const SchoolMapUIScript := preload("res://scripts/school_map_ui.gd")

var _school: SchoolBuilder
var _player: PlayerController
var _pickup_spawner: Node3D
var _npc_trade_mgr: Node
var _trade_cam: Camera3D
var _hud: GameHUD
var _trade_ui: TradeUI
var _locker_ui: Control
var _map_ui: Control

var _in_trade: bool = false
var _in_locker: bool = false
var _active_npc: NpcController = null
var _cam_target_pos: Vector3 = Vector3.ZERO
var _cam_target_look: Vector3 = Vector3.ZERO
var _autosave_timer: float = 0.0


func _ready() -> void:
	var capture_mode: bool = "--capture-shots" in OS.get_cmdline_user_args()
	var loaded_save: bool = false
	if not capture_mode:
		loaded_save = GameState.load_game()

	# 1. Spawn Player (restoring saved position if returning!)
	_player = PlayerController.new()
	if loaded_save:
		_player.position = GameState.saved_player_pos
	else:
		_player.position = Vector3(-6.4, 0.05, 0.35)
	_player.camera_yaw = deg_to_rad(-62.0)
	_player.camera_pitch = -16.0
	add_child(_player)

	# 2. Build Sunlit School World, Personal Locker #104 & 14 Scheduled Roaming NPCs
	_school = SchoolBuilder.new()
	add_child(_school)
	_school.build_school(_player)

	# 3. Spawn Continuous World Pickups Across Sunnybrook Elementary
	_pickup_spawner = PickupSpawnerScript.new()
	add_child(_pickup_spawner)
	_pickup_spawner.set_player_ref(_player)
	_pickup_spawner.spawn_all()

	# 4. Launch Autonomous NPC-to-NPC Trade Manager
	_npc_trade_mgr = NpcTradeManagerScript.new()
	add_child(_npc_trade_mgr)
	_npc_trade_mgr.setup(_school.npcs)

	# 5. Dedicated Cinematic Trade Camera
	_trade_cam = Camera3D.new()
	_trade_cam.fov = 44.0
	_trade_cam.near = 0.1
	_trade_cam.far = 120.0
	add_child(_trade_cam)
	_player.camera.current = true

	# 6. UI Layer (HUD + Live Minimap/Full Map + Locker UI + Trade UI)
	var ui_layer := CanvasLayer.new()
	add_child(ui_layer)

	_hud = GameHUD.new()
	ui_layer.add_child(_hud)

	_map_ui = SchoolMapUIScript.new()
	ui_layer.add_child(_map_ui)
	var locker_pos: Vector3 = _school.storage_locker.global_position if _school.storage_locker != null else Vector3(-4.2, 0.0, -2.25)
	_map_ui.setup(_player, _school.npcs, locker_pos, _pickup_spawner)

	_locker_ui = LockerUIScript.new()
	ui_layer.add_child(_locker_ui)

	_trade_ui = TradeUI.new()
	ui_layer.add_child(_trade_ui)

	# 7. Wire Signals
	_player.nearest_npc_changed.connect(_on_nearest_npc_changed)
	_player.nearest_pickup_changed.connect(_on_nearest_pickup_changed)
	_player.nearest_locker_changed.connect(_on_nearest_locker_changed)
	_player.interact_requested.connect(_on_interact_requested)
	_player.pickup_requested.connect(_on_pickup_requested)
	_player.locker_requested.connect(_on_locker_requested)
	_npc_trade_mgr.npc_trade_happened.connect(_on_npc_trade_happened)
	_trade_ui.trade_closed.connect(_on_trade_closed)
	_trade_ui.trade_succeeded.connect(_on_trade_succeeded)
	_locker_ui.locker_closed.connect(_on_locker_closed)
	_map_ui.full_map_toggled.connect(_on_full_map_toggled)
	_hud.journal_toggled.connect(_on_journal_toggled)
	_hud.restart_requested.connect(_on_restart_requested)
	_hud.save_requested.connect(_on_save_requested)

	var clk: Node = get_node_or_null("/root/SchoolClock")
	if clk != null and clk.has_signal("period_changed"):
		clk.period_changed.connect(_on_period_changed)

	if loaded_save:
		var day_num: int = int(clk.get("day")) if clk != null else 1
		_hud.show_toast("💾 Welcome back! Restored Day %d progress (%d pts)." % [day_num, GameState.get_combined_net_worth()])

	if capture_mode:
		_run_visual_capture()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_journal") and not _in_trade and not _in_locker:
		if _map_ui.full_map_open:
			_map_ui.close_full_map()
		_hud.toggle_journal()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_map") and not _in_trade and not _in_locker:
		if _hud.journal_open:
			_hud.toggle_journal()
		_map_ui.toggle_full_map()
		get_viewport().set_input_as_handled()


func _sync_pause_and_lock() -> void:
	var any_modal: bool = _in_trade or _in_locker or _hud.journal_open or _map_ui.full_map_open
	_player.movement_locked = any_modal
	var clk: Node = get_node_or_null("/root/SchoolClock")
	if clk != null:
		clk.set("paused", any_modal)
	_map_ui.set_minimap_visible(not _in_trade and not _in_locker and not _hud.journal_open)


func _on_nearest_npc_changed(npc: Node) -> void:
	if not _in_trade and not _in_locker:
		_hud.set_nearby_npc(npc)


func _on_nearest_pickup_changed(pickup: Node) -> void:
	if not _in_trade and not _in_locker:
		_hud.set_nearby_pickup(pickup)


func _on_nearest_locker_changed(locker: Node) -> void:
	if not _in_trade and not _in_locker:
		_hud.set_nearby_locker(locker)


func _on_pickup_requested(pickup: Node) -> void:
	if _in_trade or _in_locker or _hud.journal_open or _map_ui.full_map_open or pickup == null:
		return
	if pickup.has_method("can_collect") and not pickup.can_collect():
		return
	var item_id: String = pickup.item_id
	pickup.collect(_player.global_position)
	GameState.add_picked_up_item(item_id)
	GameState.save_game(_player.global_position)
	Sfx.play("pickup")
	var item: Dictionary = GameData.ITEMS[item_id]
	_hud.set_nearby_pickup(null)
	_hud.show_toast("✦ Picked up %s (%d pts • %s)!" % [item["name"], item["value"], item["category"]])


func _on_locker_requested(_locker: Node) -> void:
	if _in_trade or _in_locker or _hud.journal_open or _map_ui.full_map_open:
		return
	_in_locker = true
	_hud.set_nearby_locker(null)
	_hud.set_trade_mode(true)
	_locker_ui.open_locker()
	Sfx.play("locker")
	_sync_pause_and_lock()


func _on_locker_closed() -> void:
	_in_locker = false
	_hud.set_trade_mode(false)
	GameState.save_game(_player.global_position)
	_sync_pause_and_lock()


func _on_full_map_toggled(_is_open: bool) -> void:
	_sync_pause_and_lock()


func _on_period_changed(_period_id: String, period_name: String, day: int) -> void:
	Sfx.play("bell")
	_hud.show_toast("🔔 Bell Ring! Day %d — %s" % [day, period_name])
	GameState.save_game(_player.global_position)


func _on_npc_trade_happened(summary: String, record: Dictionary) -> void:
	GameState.record_npc_trade(summary, record)
	_hud.show_school_trade_ticker(summary)


func _on_interact_requested(npc: Node) -> void:
	if _in_trade or _in_locker or _hud.journal_open or _map_ui.full_map_open or npc == null:
		return
	_active_npc = npc as NpcController
	if _active_npc == null:
		return
	_in_trade = true
	_player.visible = false
	_hud.set_nearby_npc(null)
	_hud.set_nearby_pickup(null)
	_hud.set_nearby_locker(null)
	_hud.set_trade_mode(true)
	_active_npc.set_player_trading(true)
	for n in _school.npcs:
		n.set_labels_suppressed(true)
	if _school.storage_locker != null:
		_school.storage_locker.set_labels_suppressed(true)

	_trade_cam.global_transform = _player.camera.global_transform
	_trade_cam.current = true
	var framing := _active_npc.get_camera_framing()
	_cam_target_pos = framing["pos"]
	_cam_target_look = framing["target"]

	_trade_ui.open_trade(_active_npc.npc_id)
	_sync_pause_and_lock()


func _on_trade_succeeded(_npc_id: String) -> void:
	if _active_npc != null:
		_active_npc.play_trade_celebration()
	GameState.save_game(_player.global_position)


func _on_trade_closed() -> void:
	_in_trade = false
	if _active_npc != null:
		_active_npc.set_player_trading(false)
	_active_npc = null
	_player.visible = true
	_player.camera.current = true
	_hud.set_trade_mode(false)
	for n in _school.npcs:
		n.set_labels_suppressed(false)
	if _school.storage_locker != null:
		_school.storage_locker.set_labels_suppressed(false)
	_sync_pause_and_lock()


func _on_journal_toggled(_is_open: bool) -> void:
	_sync_pause_and_lock()


func _on_save_requested() -> void:
	GameState.save_game(_player.global_position)
	_hud.show_toast("💾 Progress saved! (Day & inventory stored safely)")


func _on_restart_requested() -> void:
	if _in_trade:
		_trade_ui.close_trade()
	if _in_locker:
		_locker_ui.close_locker()
	if _map_ui.full_map_open:
		_map_ui.close_full_map()
	GameState.delete_save()
	var clk: Node = get_node_or_null("/root/SchoolClock")
	if clk != null and clk.has_method("reset"):
		clk.call("reset")
	if _pickup_spawner != null and _pickup_spawner.has_method("reset_pickups"):
		_pickup_spawner.reset_pickups()
	_player.position = Vector3(-6.4, 0.05, 0.35)
	_player.velocity = Vector3.ZERO
	_hud.show_toast("🔄 Fresh start! Save cleared — you have 1 glossy Red Paperclip!")


func _process(delta: float) -> void:
	if _in_trade and _trade_cam.current:
		_trade_cam.global_position = _trade_cam.global_position.lerp(_cam_target_pos, 7.5 * delta)
		var desired := _trade_cam.global_transform.looking_at(_cam_target_look, Vector3.UP)
		_trade_cam.global_transform = _trade_cam.global_transform.interpolate_with(desired, 7.5 * delta)
	elif not _in_trade and not _in_locker:
		_autosave_timer += delta
		if _autosave_timer >= 30.0:
			_autosave_timer = 0.0
			GameState.save_game(_player.global_position)


func _run_visual_capture() -> void:
	var out_dir := "/Users/david/.gemini/antigravity/brain/8025081a-50c1-4bfa-a040-0a6e47de09bb/scratch"
	DirAccess.make_dir_recursive_absolute(out_dir)

	for _i in range(12):
		await get_tree().process_frame

	# Shot 1: Main Hallway showing Locker #104, School Clock, Live Minimap!
	_player.position = Vector3(-4.2, 0.05, -0.4)
	_player.camera_yaw = deg_to_rad(8.0)
	_player.camera_pitch = -15.0
	for _i in range(14):
		await get_tree().process_frame
	await _save_shot(out_dir + "/shot_v3_locker_minimap.png")

	# Shot 2: Full School Blueprint Map [M]
	_map_ui.toggle_full_map()
	for _i in range(10):
		await get_tree().process_frame
	await _save_shot(out_dir + "/shot_v3_full_map.png")
	_map_ui.close_full_map()
	for _i in range(6):
		await get_tree().process_frame

	# Shot 3: Specific-Item Locked Trade UI with Principal Vance (1985 Trophy -> Requires Antique Globe!)
	for n in _school.npcs:
		if n.npc_id == "npc_vance":
			_on_interact_requested(n)
			break
	for _i in range(28):
		await get_tree().process_frame
	await _save_shot(out_dir + "/shot_v3_locked_trade.png")

	print("V3 VISUAL CAPTURE COMPLETE!")
	get_tree().quit()


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("Saved screenshot: ", path)

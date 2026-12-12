extends Node3D
## Root game controller coordinating the sunlit school world, player, world pickups,
## autonomous NPC trading manager, cinematic trade camera, and UI.

const PickupSpawnerScript := preload("res://scripts/pickup_spawner.gd")
const NpcTradeManagerScript := preload("res://scripts/npc_trade_manager.gd")

var _school: SchoolBuilder
var _player: PlayerController
var _pickup_spawner: Node3D
var _npc_trade_mgr: Node
var _trade_cam: Camera3D
var _hud: GameHUD
var _trade_ui: TradeUI

var _in_trade: bool = false
var _active_npc: NpcController = null
var _cam_target_pos: Vector3 = Vector3.ZERO
var _cam_target_look: Vector3 = Vector3.ZERO


func _ready() -> void:
	# 1. Spawn Player in the center of the sunlit Main Hallway looking down the corridor!
	_player = PlayerController.new()
	_player.position = Vector3(-6.4, 0.05, 0.35)
	_player.camera_yaw = deg_to_rad(-62.0)
	_player.camera_pitch = -16.0
	add_child(_player)

	# 2. Build Sunlit School World & 14 Roaming NPCs
	_school = SchoolBuilder.new()
	add_child(_school)
	_school.build_school(_player)

	# 3. Spawn 10 Gleaming World Pickups Across Sunnybrook Elementary
	_pickup_spawner = PickupSpawnerScript.new()
	add_child(_pickup_spawner)
	_pickup_spawner.spawn_all()

	# 4. Launch Autonomous NPC-to-NPC Trade Manager
	_npc_trade_mgr = NpcTradeManagerScript.new()
	add_child(_npc_trade_mgr)
	_npc_trade_mgr.setup(_school.npcs)

	# 5. Dedicated Cinematic Trade Camera (interpolates smoothly from player camera to NPC hero shot)
	_trade_cam = Camera3D.new()
	_trade_cam.fov = 44.0
	_trade_cam.near = 0.1
	_trade_cam.far = 120.0
	add_child(_trade_cam)

	_player.camera.current = true

	# 6. UI Layer
	var ui_layer := CanvasLayer.new()
	add_child(ui_layer)

	_hud = GameHUD.new()
	ui_layer.add_child(_hud)

	_trade_ui = TradeUI.new()
	ui_layer.add_child(_trade_ui)

	# 7. Wire Signals
	_player.nearest_npc_changed.connect(_on_nearest_npc_changed)
	_player.nearest_pickup_changed.connect(_on_nearest_pickup_changed)
	_player.interact_requested.connect(_on_interact_requested)
	_player.pickup_requested.connect(_on_pickup_requested)
	_npc_trade_mgr.npc_trade_happened.connect(_on_npc_trade_happened)
	_trade_ui.trade_closed.connect(_on_trade_closed)
	_trade_ui.trade_succeeded.connect(_on_trade_succeeded)
	_hud.journal_toggled.connect(_on_journal_toggled)
	_hud.restart_requested.connect(_on_restart_requested)

	# Optional automated visual inspection mode (for quality verification!)
	if "--capture-shots" in OS.get_cmdline_user_args():
		_run_visual_capture()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_journal") and not _in_trade:
		_hud.toggle_journal()
		get_viewport().set_input_as_handled()


func _on_nearest_npc_changed(npc: Node) -> void:
	if not _in_trade:
		_hud.set_nearby_npc(npc)


func _on_nearest_pickup_changed(pickup: Node) -> void:
	if not _in_trade:
		_hud.set_nearby_pickup(pickup)


func _on_pickup_requested(pickup: Node) -> void:
	if _in_trade or _hud.journal_open or pickup == null:
		return
	if pickup.has_method("can_collect") and not pickup.can_collect():
		return
	var item_id: String = pickup.item_id
	pickup.collect(_player.global_position)
	GameState.add_picked_up_item(item_id)
	Sfx.play("pickup")
	var item: Dictionary = GameData.ITEMS[item_id]
	_hud.set_nearby_pickup(null)
	_hud.show_toast("✦ Picked up %s (%d pts • %s)!" % [item["name"], item["value"], item["category"]])


func _on_npc_trade_happened(summary: String, record: Dictionary) -> void:
	GameState.record_npc_trade(summary, record)
	_hud.show_school_trade_ticker(summary)


func _on_interact_requested(npc: Node) -> void:
	if _in_trade or _hud.journal_open or npc == null:
		return
	_active_npc = npc as NpcController
	if _active_npc == null:
		return
	_in_trade = true
	_player.movement_locked = true
	_player.visible = false
	_hud.set_nearby_npc(null)
	_hud.set_nearby_pickup(null)
	_hud.set_trade_mode(true)
	_active_npc.set_player_trading(true)
	for n in _school.npcs:
		n.set_labels_suppressed(true)

	# Seamlessly take over camera from player's current transform
	_trade_cam.global_transform = _player.camera.global_transform
	_trade_cam.current = true
	var framing := _active_npc.get_camera_framing()
	_cam_target_pos = framing["pos"]
	_cam_target_look = framing["target"]

	_trade_ui.open_trade(_active_npc.npc_id)


func _on_trade_succeeded(_npc_id: String) -> void:
	if _active_npc != null:
		_active_npc.play_trade_celebration()


func _on_trade_closed() -> void:
	_in_trade = false
	if _active_npc != null:
		_active_npc.set_player_trading(false)
	_active_npc = null
	_player.movement_locked = false
	_player.visible = true
	_player.camera.current = true
	_hud.set_trade_mode(false)
	for n in _school.npcs:
		n.set_labels_suppressed(false)


func _on_journal_toggled(is_open: bool) -> void:
	_player.movement_locked = is_open


func _on_restart_requested() -> void:
	if _in_trade:
		_trade_ui.close_trade()
	GameState.reset_game()
	if _pickup_spawner != null and _pickup_spawner.has_method("reset_pickups"):
		_pickup_spawner.reset_pickups()
	_player.position = Vector3(-6.4, 0.05, 0.35)
	_player.velocity = Vector3.ZERO
	_hud.show_toast("🔄 Fresh start! You have 1 glossy Red Paperclip — good luck!")


func _process(delta: float) -> void:
	if _in_trade and _trade_cam.current:
		_trade_cam.global_position = _trade_cam.global_position.lerp(_cam_target_pos, 7.5 * delta)
		var desired := _trade_cam.global_transform.looking_at(_cam_target_look, Vector3.UP)
		_trade_cam.global_transform = _trade_cam.global_transform.interpolate_with(desired, 7.5 * delta)


func _run_visual_capture() -> void:
	## Captures visual verification shots of world pickups, roaming NPCs & live NPC-to-NPC trading!
	var out_dir := "/Users/david/.gemini/antigravity/brain/8025081a-50c1-4bfa-a040-0a6e47de09bb/scratch"
	DirAccess.make_dir_recursive_absolute(out_dir)

	for _i in range(12):
		await get_tree().process_frame

	# Shot A: Classroom 101 showcasing glowing 3D pickable Neon Eraser & Prism Markers on desks!
	_player.position = Vector3(-9.3, 0.05, -5.6)
	_player.camera_yaw = deg_to_rad(32.0)
	_player.camera_pitch = -20.0
	for _i in range(14):
		await get_tree().process_frame
	await _save_shot(out_dir + "/shot_v2_pickups.png")

	# Shot B: Hallway & Library showcasing roaming NPCs + live NPC trade bubble + ambient ticker!
	var npc_a: NpcController = null
	var npc_b: NpcController = null
	for n in _school.npcs:
		if n.npc_id == "npc_penny":
			npc_a = n
		elif n.npc_id == "npc_grant":
			npc_b = n
	if npc_a != null and npc_b != null:
		npc_a.position = Vector3(-1.2, 0.0, 0.2)
		npc_b.position = Vector3(0.4, 0.0, 0.2)
		npc_a.start_npc_trade_pose(npc_b.global_position)
		npc_b.start_npc_trade_pose(npc_a.global_position)
		npc_a.show_trade_bubble("🤝 Got Anodized Pro Yo-Yo!", 5.0, Color("#FFE066"))
		npc_b.show_trade_bubble("🤝 Got Vintage First-Aid Tin!", 5.0, Color("#8CF4D8"))
		npc_a.play_trade_celebration()
		_hud.show_school_trade_ticker("Nurse Penny ⇄ VP Grant traded First-Aid Tin for Pro Yo-Yo (Main Hallway)")

	_player.position = Vector3(-3.8, 0.05, 1.4)
	_player.camera_yaw = deg_to_rad(-65.0)
	_player.camera_pitch = -15.0
	for _i in range(16):
		await get_tree().process_frame
	await _save_shot(out_dir + "/shot_v2_npc_trade.png")

	print("V2 VISUAL CAPTURE COMPLETE!")
	get_tree().quit()


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("Saved screenshot: ", path)

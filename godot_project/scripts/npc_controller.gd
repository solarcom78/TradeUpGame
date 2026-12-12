extends StaticBody3D
class_name NpcController
## Interactive school NPC (Student, Teacher, Administrator, or Staff) with
## autonomous obstacle-free roaming, smooth limb walk animation, player courtesy
## pausing, NPC-to-NPC trading poses, floating trade bubbles, and golden sparkles.

enum State { IDLE, WALKING, PLAYER_TRADING, NPC_TRADING }

const _Nav = preload("res://scripts/school_nav.gd")

var npc_id: String = ""
var npc_data: Dictionary = {}
var state: State = State.IDLE

var _model_root: Node3D
var _torso: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _torso_base_y: float = 0.6
var _base_rot_y: float = 0.0
var _time: float = 0.0
var _walk_phase: float = 0.0
var _celebrate_timer: float = 0.0
var _highlighted: bool = false

var _ring_mesh: MeshInstance3D
var _name_label: Label3D
var _role_label: Label3D
var _prompt_label: Label3D
var _trade_bubble_label: Label3D
var _sparkle_particles: GPUParticles3D
var _player_ref: Node3D = null
var _labels_suppressed: bool = false
var _head_height: float = 1.98

# Autonomous roaming & pathfollowing
var _walk_speed: float = 1.95
var _allowed_rooms: Array[String] = []
var _idle_wait: float = 4.0
var _path: Array[Vector3] = []
var _path_idx: int = 0
var _custom_walk_active: bool = false
var _on_arrived_cb: Callable = Callable()
var _paused_for_player: bool = false
var _school_clock: Node = null

# NPC-to-NPC trade pose & floating bubble state
var _trade_partner_pos: Vector3 = Vector3.ZERO
var _bubble_timer: float = 0.0
var _bubble_duration: float = 4.2
var _bubble_accent: Color = Color("#FFE066")


func _ready() -> void:
	_connect_school_clock()


func _get_school_clock() -> Node:
	if _school_clock != null and is_instance_valid(_school_clock):
		return _school_clock
	if is_inside_tree():
		_school_clock = get_node_or_null("/root/SchoolClock")
	return _school_clock


func _connect_school_clock() -> void:
	var clock: Node = _get_school_clock()
	if clock != null and clock.has_signal("period_changed"):
		if not clock.is_connected("period_changed", _on_period_changed):
			clock.connect("period_changed", _on_period_changed)


func _get_active_rooms() -> Array[String]:
	var clock: Node = _get_school_clock()
	if clock != null and clock.has_method("get_scheduled_rooms_for_npc"):
		var group_name: String = str(npc_data.get("group", ""))
		var scheduled_v: Variant = clock.call("get_scheduled_rooms_for_npc", npc_id, group_name)
		if scheduled_v is Array:
			var scheduled_rooms: Array[String] = []
			for r_v in scheduled_v as Array:
				scheduled_rooms.append(str(r_v))
			if not scheduled_rooms.is_empty():
				return scheduled_rooms
	return _allowed_rooms


func _on_period_changed(_period_id: String, _period_name: String, _day: int) -> void:
	if state != State.IDLE and state != State.WALKING:
		return
	if _custom_walk_active:
		return
	var scheduled_rooms: Array[String] = _get_active_rooms()
	if scheduled_rooms.is_empty():
		return
	var current_room: String = _Nav.get_room_for_pos(global_position)
	if current_room in scheduled_rooms:
		if state == State.WALKING and not _path.is_empty():
			var dest_room: String = _Nav.get_room_for_pos(_path[_path.size() - 1])
			if dest_room in scheduled_rooms:
				return
		else:
			return
	_pick_roam_destination(scheduled_rooms)


func get_current_destination() -> Vector3:
	if state == State.WALKING and not _path.is_empty():
		return _path[_path.size() - 1]
	return Vector3(global_position.x, 0.0, global_position.z)


func setup(id: String, player_ref: Node3D) -> void:
	npc_id = id
	npc_data = GameData.NPCS[id]
	_player_ref = player_ref
	add_to_group("trade_npcs")
	var start_pos: Vector3 = npc_data["pos"]
	position = start_pos
	_base_rot_y = float(npc_data["rot_y"])
	_time = randf() * 10.0

	_configure_personality()

	collision_layer = 1
	collision_mask = 0

	# Solid capsule collision so player doesn't clip through NPCs
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0.0, 0.825, 0.0)
	add_child(col)

	_model_root = Node3D.new()
	_model_root.rotation.y = _base_rot_y
	add_child(_model_root)

	var model_path: String = str(npc_data["model"])
	var scene: PackedScene = load(model_path) as PackedScene
	if scene != null:
		var inst: Node = scene.instantiate()
		_model_root.add_child(inst)
		_torso = inst.find_child("TorsoGroup", true, false) as Node3D
		if _torso != null:
			_torso_base_y = _torso.position.y
		_head = inst.find_child("HeadGroup", true, false) as Node3D
		_arm_l = inst.find_child("ArmL", true, false) as Node3D
		_arm_r = inst.find_child("ArmR", true, false) as Node3D
		_leg_l = inst.find_child("LegL", true, false) as Node3D
		_leg_r = inst.find_child("LegR", true, false) as Node3D

	var gcol: Color = npc_data["group_color"]
	var group_name: String = str(npc_data["group"])
	_head_height = 1.66 if group_name == "Student" else 1.98

	# Soft contact shadow + role-colored ground ring
	var shadow := MeshInstance3D.new()
	var sdisc := CylinderMesh.new()
	sdisc.top_radius = 0.36
	sdisc.bottom_radius = 0.36
	sdisc.height = 0.01
	shadow.mesh = sdisc
	shadow.position = Vector3(0.0, 0.012, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.08, 0.09, 0.12, 0.34)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = smat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)

	_ring_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.44
	torus.outer_radius = 0.50
	_ring_mesh.mesh = torus
	_ring_mesh.position = Vector3(0.0, 0.025, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = gcol
	rmat.emission_enabled = true
	rmat.emission = gcol
	rmat.emission_energy_multiplier = 0.55
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color.a = 0.55
	_ring_mesh.material_override = rmat
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_mesh)

	# Crisp overhead floating Name & Role Billboard Labels (clean, tasteful scale)
	_name_label = Label3D.new()
	_name_label.text = str(npc_data["name"])
	_name_label.font_size = 38
	_name_label.outline_size = 10
	_name_label.outline_modulate = Color("#161E26")
	_name_label.modulate = Color("#FFFDF8")
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.pixel_size = 0.0029
	_name_label.position = Vector3(0.0, _head_height + 0.14, 0.0)
	_name_label.no_depth_test = false
	add_child(_name_label)

	_role_label = Label3D.new()
	_role_label.text = "%s • %s" % [group_name.to_upper(), str(npc_data["role"])]
	_role_label.font_size = 24
	_role_label.outline_size = 8
	_role_label.outline_modulate = Color("#141A22")
	_role_label.modulate = gcol.lightened(0.38)
	_role_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_role_label.pixel_size = 0.0026
	_role_label.position = Vector3(0.0, _head_height + 0.02, 0.0)
	add_child(_role_label)

	_prompt_label = Label3D.new()
	_prompt_label.text = "[E] TRADE"
	_prompt_label.font_size = 32
	_prompt_label.outline_size = 10
	_prompt_label.outline_modulate = Color("#18222B")
	_prompt_label.modulate = Color("#FFE066")
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.pixel_size = 0.0031
	_prompt_label.position = Vector3(0.0, _head_height + 0.34, 0.0)
	_prompt_label.visible = false
	add_child(_prompt_label)

	# Live autonomous trade banter billboard floating cleanly above the name tag
	_trade_bubble_label = Label3D.new()
	_trade_bubble_label.text = ""
	_trade_bubble_label.font_size = 30
	_trade_bubble_label.outline_size = 10
	_trade_bubble_label.outline_modulate = Color("#141C24")
	_trade_bubble_label.modulate = Color("#FFE066")
	_trade_bubble_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_trade_bubble_label.pixel_size = 0.0030
	_trade_bubble_label.position = Vector3(0.0, _head_height + 0.44, 0.0)
	_trade_bubble_label.visible = false
	add_child(_trade_bubble_label)

	_setup_sparkle_particles()


func _configure_personality() -> void:
	var group_name: String = str(npc_data["group"])
	match npc_id:
		"npc_vance":
			_allowed_rooms = ["Principal's Office", "Front Reception"]
			_walk_speed = 1.75
			_idle_wait = randf_range(6.0, 10.0)
		"npc_evelyn":
			_allowed_rooms = ["Front Reception", "Main Hallway", "Principal's Office"]
			_walk_speed = 1.85
			_idle_wait = randf_range(5.0, 9.5)
		"npc_rosa":
			_allowed_rooms = ["Cafeteria", "Main Hallway"]
			_walk_speed = 1.85
			_idle_wait = randf_range(4.5, 9.0)
		"npc_maple":
			_allowed_rooms = ["Classroom 101", "Main Hallway", "Library Nook"]
			_walk_speed = 1.88
			_idle_wait = randf_range(4.5, 9.0)
		"npc_finch":
			_allowed_rooms = ["Library Nook", "Main Hallway", "Classroom 101"]
			_walk_speed = 1.78
			_idle_wait = randf_range(5.0, 9.5)
		"npc_rivera":
			_allowed_rooms = ["Sunny Courtyard", "Main Hallway", "Cafeteria"]
			_walk_speed = 2.15
			_idle_wait = randf_range(3.5, 7.5)
		"npc_gus":
			_allowed_rooms = ["Custodian's Corner", "Main Hallway", "Cafeteria", "Sunny Courtyard", "Library Nook"]
			_walk_speed = 1.92
			_idle_wait = randf_range(3.5, 7.5)
		"npc_penny":
			_allowed_rooms = ["Main Hallway", "Front Reception", "Classroom 101", "Cafeteria", "Sunny Courtyard"]
			_walk_speed = 1.95
			_idle_wait = randf_range(3.0, 7.0)
		"npc_grant":
			_allowed_rooms = ["Main Hallway", "Front Reception", "Cafeteria", "Sunny Courtyard", "Library Nook", "Classroom 101"]
			_walk_speed = 2.05
			_idle_wait = randf_range(2.5, 6.5)
		_:
			if group_name == "Student":
				_allowed_rooms = ["Main Hallway", "Classroom 101", "Library Nook", "Cafeteria", "Sunny Courtyard", "Custodian's Corner", "Front Reception"]
				_walk_speed = randf_range(1.98, 2.20)
				_idle_wait = randf_range(2.0, 7.5)
			else:
				_allowed_rooms = ["Main Hallway", "Classroom 101", "Library Nook", "Cafeteria", "Sunny Courtyard"]
				_walk_speed = randf_range(1.80, 2.05)
				_idle_wait = randf_range(4.0, 9.0)


func _setup_sparkle_particles() -> void:
	_sparkle_particles = GPUParticles3D.new()
	_sparkle_particles.amount = 26
	_sparkle_particles.lifetime = 0.95
	_sparkle_particles.one_shot = true
	_sparkle_particles.explosiveness = 0.85
	_sparkle_particles.emitting = false
	_sparkle_particles.position = Vector3(0.0, _head_height * 0.72, 0.0)

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.32
	pmat.direction = Vector3(0.0, 1.0, 0.0)
	pmat.spread = 68.0
	pmat.initial_velocity_min = 1.35
	pmat.initial_velocity_max = 2.65
	pmat.gravity = Vector3(0.0, -2.4, 0.0)
	pmat.damping_min = 0.8
	pmat.damping_max = 1.6
	pmat.scale_min = 0.55
	pmat.scale_max = 1.25
	pmat.color = Color("#FFE47A")
	_sparkle_particles.process_material = pmat

	var sphere := SphereMesh.new()
	sphere.radius = 0.042
	sphere.height = 0.084
	sphere.radial_segments = 6
	sphere.rings = 4
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color("#FFF0A6")
	smat.emission_enabled = true
	smat.emission = Color("#FFD447")
	smat.emission_energy_multiplier = 2.2
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sphere.material = smat
	_sparkle_particles.draw_pass_1 = sphere
	add_child(_sparkle_particles)


func _emit_trade_sparkles() -> void:
	if _sparkle_particles != null:
		_sparkle_particles.restart()
		_sparkle_particles.emitting = true


func set_labels_suppressed(suppressed: bool) -> void:
	_labels_suppressed = suppressed
	if suppressed:
		if _name_label != null:
			_name_label.visible = false
		if _role_label != null:
			_role_label.visible = false
		if _prompt_label != null:
			_prompt_label.visible = false
		if _trade_bubble_label != null:
			_trade_bubble_label.visible = false


func set_highlighted(active: bool) -> void:
	_highlighted = active
	if _prompt_label != null:
		_prompt_label.visible = active and not _labels_suppressed
	if _ring_mesh != null:
		var rmat: StandardMaterial3D = _ring_mesh.material_override as StandardMaterial3D
		if rmat != null:
			rmat.emission_energy_multiplier = 1.6 if active else 0.55
			rmat.albedo_color.a = 0.95 if active else 0.50


func play_trade_celebration() -> void:
	_celebrate_timer = 1.05
	_emit_trade_sparkles()


func set_player_trading(active: bool) -> void:
	if active:
		state = State.PLAYER_TRADING
		_path.clear()
		_path_idx = 0
		_custom_walk_active = false
		_on_arrived_cb = Callable()
		_paused_for_player = false
		if _player_ref != null:
			var to_p: Vector3 = _player_ref.global_position - global_position
			to_p.y = 0.0
			if to_p.length_squared() > 0.001:
				var face_yaw: float = atan2(-to_p.x, -to_p.z)
				_base_rot_y = face_yaw
				if _model_root != null:
					_model_root.rotation.y = face_yaw
	else:
		if state == State.PLAYER_TRADING:
			state = State.IDLE
			_idle_wait = randf_range(4.0, 8.5)


func walk_to(target_pos: Vector3, on_arrived: Callable = Callable()) -> void:
	if state == State.PLAYER_TRADING:
		return
	var computed: Array[Vector3] = _Nav.find_path(global_position, target_pos)
	_path = computed
	_path_idx = 0
	_on_arrived_cb = on_arrived
	_custom_walk_active = true
	_paused_for_player = false
	if _path.is_empty():
		state = State.IDLE
		_custom_walk_active = false
		var cb: Callable = _on_arrived_cb
		_on_arrived_cb = Callable()
		if cb.is_valid():
			cb.call()
	else:
		state = State.WALKING


func start_npc_trade_pose(partner_pos: Vector3) -> void:
	if state == State.PLAYER_TRADING:
		return
	state = State.NPC_TRADING
	_path.clear()
	_path_idx = 0
	_custom_walk_active = false
	_on_arrived_cb = Callable()
	_paused_for_player = false
	_trade_partner_pos = partner_pos
	var to_partner: Vector3 = partner_pos - global_position
	to_partner.y = 0.0
	if to_partner.length_squared() > 0.001:
		_base_rot_y = atan2(-to_partner.x, -to_partner.z)


func end_npc_trade_pose() -> void:
	if state == State.NPC_TRADING:
		state = State.IDLE
		_idle_wait = randf_range(4.0, 9.0)


func show_trade_bubble(text: String, duration: float = 4.2, accent: Color = Color("#FFE066")) -> void:
	if _trade_bubble_label == null:
		return
	_trade_bubble_label.text = text
	_bubble_accent = accent
	_bubble_duration = maxf(0.5, duration)
	_bubble_timer = _bubble_duration
	_trade_bubble_label.modulate = accent
	_trade_bubble_label.scale = Vector3(0.75, 0.75, 0.75)
	_trade_bubble_label.visible = not _labels_suppressed
	if not text.begins_with("💬"):
		_emit_trade_sparkles()


func get_player_ref() -> Node3D:
	return _player_ref


func is_available_for_npc_trade() -> bool:
	if state == State.PLAYER_TRADING or state == State.NPC_TRADING:
		return false
	if _custom_walk_active or _highlighted:
		return false
	return true


func hold_for_incoming_trade(duration: float = 16.0) -> void:
	if state == State.PLAYER_TRADING or state == State.NPC_TRADING:
		return
	_path.clear()
	_path_idx = 0
	_custom_walk_active = false
	_on_arrived_cb = Callable()
	state = State.IDLE
	_idle_wait = maxf(_idle_wait, duration)


func cancel_custom_walk() -> void:
	_custom_walk_active = false
	_on_arrived_cb = Callable()
	if state == State.WALKING:
		_path.clear()
		_path_idx = 0
		state = State.IDLE
		_idle_wait = randf_range(3.0, 6.5)


func is_on_custom_walk() -> bool:
	return _custom_walk_active and state == State.WALKING


func get_camera_framing() -> Dictionary:
	## Frames the NPC cleanly in the OPEN LEFT 36% of the viewport while the Trade UI occupies the right ~64%.
	var head_h: float = 0.98 if str(npc_data["group"]) == "Student" else 1.24
	var fwd: Vector3 = -_model_root.global_transform.basis.z.normalized()
	# Place camera in front of the NPC, slightly angled for a warm 3/4 portrait
	var npc_left: Vector3 = -_model_root.global_transform.basis.x.normalized()
	var cam_pos: Vector3 = global_position + fwd * 2.45 + npc_left * 0.35 + Vector3(0.0, head_h + 0.14, 0.0)
	# Compute camera's own screen-right vector so shifting the look target RIGHT places the NPC cleanly on the LEFT!
	var view_dir: Vector3 = (global_position + Vector3(0.0, head_h, 0.0) - cam_pos).normalized()
	var cam_right: Vector3 = view_dir.cross(Vector3.UP).normalized()
	var look_at_pt: Vector3 = global_position + Vector3(0.0, head_h - 0.06, 0.0) + cam_right * 0.88
	return {"pos": cam_pos, "target": look_at_pt}


func _pick_roam_destination(target_rooms_override: Array[String] = []) -> void:
	var rooms: Array[String] = target_rooms_override if not target_rooms_override.is_empty() else _get_active_rooms()
	var is_period_transition: bool = not target_rooms_override.is_empty()
	var best_target: Vector3 = Vector3.ZERO
	var found: bool = false
	var all_npcs: Array[Node] = get_tree().get_nodes_in_group("trade_npcs")
	var my_flat := Vector3(global_position.x, 0.0, global_position.z)

	for _attempt in range(10):
		var candidate: Vector3 = _Nav.get_random_waypoint(rooms)
		if not is_period_transition and candidate.distance_to(my_flat) < 2.4:
			continue
		var crowded: bool = false
		for other_n in all_npcs:
			if other_n == self or not (other_n is Node3D):
				continue
			var other_3d: Node3D = other_n as Node3D
			var o_flat := Vector3(other_3d.global_position.x, 0.0, other_3d.global_position.z)
			if o_flat.distance_to(candidate) < 1.15:
				crowded = true
				break
			if other_n is NpcController:
				var other_npc: NpcController = other_n as NpcController
				var other_dest: Vector3 = other_npc.get_current_destination()
				if other_dest.distance_to(candidate) < 1.05:
					crowded = true
					break
		if not crowded:
			best_target = candidate
			found = true
			break

	if not found:
		best_target = _Nav.get_random_waypoint(rooms)

	var new_path: Array[Vector3] = _Nav.find_path(global_position, best_target)
	if new_path.is_empty():
		_idle_wait = randf_range(4.0, 8.0)
		return

	_path = new_path
	_path_idx = 0
	_custom_walk_active = false
	_on_arrived_cb = Callable()
	state = State.WALKING


func _update_room_tracking() -> void:
	var room_now: String = _Nav.get_room_for_pos(global_position)
	if str(npc_data.get("room", "")) != room_now:
		npc_data["room"] = room_now


func _physics_process(delta: float) -> void:
	_time += delta

	var dist_to_player: float = INF
	if _player_ref != null:
		dist_to_player = global_position.distance_to(_player_ref.global_position)

	# Determine player courtesy pause (with clean hysteresis so NPCs never jitter)
	if state == State.WALKING or state == State.IDLE:
		var pause_enter: float = 2.05 if _custom_walk_active else 2.50
		var pause_exit: float = 2.35 if _custom_walk_active else 2.85
		if _paused_for_player:
			if dist_to_player > pause_exit:
				_paused_for_player = false
		else:
			if dist_to_player < pause_enter:
				_paused_for_player = true
	else:
		_paused_for_player = false

	var move_speed_now: float = 0.0
	var target_yaw: float = _base_rot_y

	match state:
		State.IDLE:
			if not _paused_for_player:
				_idle_wait -= delta
				if _idle_wait <= 0.0:
					_pick_roam_destination()
			if _player_ref != null and dist_to_player < 4.5:
				var to_p: Vector3 = _player_ref.global_position - global_position
				to_p.y = 0.0
				if to_p.length_squared() > 0.001:
					target_yaw = atan2(-to_p.x, -to_p.z)

		State.WALKING:
			if _paused_for_player:
				if _player_ref != null:
					var to_p2: Vector3 = _player_ref.global_position - global_position
					to_p2.y = 0.0
					if to_p2.length_squared() > 0.001:
						target_yaw = atan2(-to_p2.x, -to_p2.z)
			elif _path_idx < _path.size():
				var waypoint: Vector3 = _path[_path_idx]
				var cur_flat := Vector3(global_position.x, 0.0, global_position.z)
				var to_wp: Vector3 = waypoint - cur_flat
				var dist_wp: float = to_wp.length()
				var arrive_radius: float = 0.16 if _path_idx == _path.size() - 1 else 0.28

				if dist_wp <= arrive_radius:
					_path_idx += 1
					if _path_idx >= _path.size():
						var was_custom: bool = _custom_walk_active
						var cb: Callable = _on_arrived_cb
						_path.clear()
						_path_idx = 0
						_custom_walk_active = false
						_on_arrived_cb = Callable()
						state = State.IDLE
						_idle_wait = randf_range(4.0, 10.0)
						if was_custom and cb.is_valid():
							cb.call()
				else:
					var dir: Vector3 = to_wp / dist_wp
					var step_dist: float = minf(_walk_speed * delta, dist_wp)
					position.x += dir.x * step_dist
					position.z += dir.z * step_dist
					position.y = 0.0
					move_speed_now = _walk_speed
					target_yaw = atan2(-dir.x, -dir.z)
					_base_rot_y = target_yaw
					_update_room_tracking()
			else:
				state = State.IDLE
				_idle_wait = randf_range(4.0, 10.0)

		State.PLAYER_TRADING:
			if _player_ref != null:
				var to_p3: Vector3 = _player_ref.global_position - global_position
				to_p3.y = 0.0
				if to_p3.length_squared() > 0.001:
					target_yaw = atan2(-to_p3.x, -to_p3.z)

		State.NPC_TRADING:
			var to_partner: Vector3 = _trade_partner_pos - global_position
			to_partner.y = 0.0
			if to_partner.length_squared() > 0.001:
				target_yaw = atan2(-to_partner.x, -to_partner.z)

	var turn_rate: float = 9.0 if move_speed_now > 0.1 else 6.0
	if _model_root != null:
		_model_root.rotation.y = lerp_angle(_model_root.rotation.y, target_yaw, turn_rate * delta)

	_animate_body(delta, move_speed_now)
	_update_labels_and_bubble(delta, dist_to_player)


func _animate_body(delta: float, horiz_speed: float) -> void:
	# Cheerful trade celebration hop takes visual priority!
	if _celebrate_timer > 0.0:
		_celebrate_timer = maxf(0.0, _celebrate_timer - delta)
		var hop: float = sin(_celebrate_timer * PI * 3.0) * 0.16
		_model_root.position.y = maxf(0.0, hop)
		if _arm_l != null:
			_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -2.4, 14.0 * delta)
		if _arm_r != null:
			_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -2.4, 14.0 * delta)
		if _leg_l != null:
			_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 12.0 * delta)
		if _leg_r != null:
			_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 12.0 * delta)
		if _torso != null:
			_torso.position.y = lerpf(_torso.position.y, _torso_base_y, 12.0 * delta)
			_torso.rotation.x = lerpf(_torso.rotation.x, 0.0, 12.0 * delta)
		return

	_model_root.position.y = lerpf(_model_root.position.y, 0.0, 12.0 * delta)

	if horiz_speed > 0.15:
		# Lively silky-smooth walk cycle matching the player character
		_walk_phase += delta * (horiz_speed * 2.55)
		var swing: float = sin(_walk_phase) * 0.54
		var bob: float = absf(sin(_walk_phase)) * 0.038
		if _leg_l != null:
			_leg_l.rotation.x = lerpf(_leg_l.rotation.x, swing, 16.0 * delta)
		if _leg_r != null:
			_leg_r.rotation.x = lerpf(_leg_r.rotation.x, -swing, 16.0 * delta)
		if _arm_l != null:
			_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -swing * 0.78, 16.0 * delta)
		if _arm_r != null:
			_arm_r.rotation.x = lerpf(_arm_r.rotation.x, swing * 0.78, 16.0 * delta)
		if _torso != null:
			_torso.position.y = lerpf(_torso.position.y, _torso_base_y + bob, 16.0 * delta)
			_torso.rotation.x = lerpf(_torso.rotation.x, -0.045, 10.0 * delta)
		if _head != null:
			_head.rotation.x = lerpf(_head.rotation.x, 0.025, 10.0 * delta)
	elif state == State.NPC_TRADING:
		# Expressive face-to-face trade negotiation gestures!
		var gesture_l: float = -0.35 + sin(_time * 4.6) * 0.24
		var gesture_r: float = -0.35 + cos(_time * 4.1) * 0.24
		if _leg_l != null:
			_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 10.0 * delta)
		if _leg_r != null:
			_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 10.0 * delta)
		if _arm_l != null:
			_arm_l.rotation.x = lerpf(_arm_l.rotation.x, gesture_l, 10.0 * delta)
		if _arm_r != null:
			_arm_r.rotation.x = lerpf(_arm_r.rotation.x, gesture_r, 10.0 * delta)
		if _torso != null:
			_torso.position.y = lerpf(_torso.position.y, _torso_base_y + sin(_time * 3.2) * 0.015, 10.0 * delta)
			_torso.rotation.x = lerpf(_torso.rotation.x, -0.03, 10.0 * delta)
		if _head != null:
			_head.rotation.x = lerpf(_head.rotation.x, sin(_time * 5.2) * 0.09, 10.0 * delta)
	else:
		# Calm cozy idle breathing
		if _leg_l != null:
			_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 10.0 * delta)
		if _leg_r != null:
			_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 10.0 * delta)
		if _arm_l != null:
			_arm_l.rotation.x = lerpf(_arm_l.rotation.x, sin(_time * 1.5) * 0.05, 8.0 * delta)
		if _arm_r != null:
			_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -sin(_time * 1.5) * 0.05, 8.0 * delta)
		if _torso != null:
			_torso.position.y = lerpf(_torso.position.y, _torso_base_y + sin(_time * 2.1) * 0.011, 8.0 * delta)
			_torso.rotation.x = lerpf(_torso.rotation.x, 0.0, 10.0 * delta)
		if _head != null:
			_head.rotation.x = lerpf(_head.rotation.x, 0.0, 10.0 * delta)


func _update_labels_and_bubble(delta: float, dist_to_player: float) -> void:
	# Fade distant name tags cleanly so hallways stay uncluttered
	var vis: bool = dist_to_player < 10.5 and not _labels_suppressed
	if _name_label != null:
		_name_label.visible = vis
	if _role_label != null:
		_role_label.visible = vis

	if _highlighted and _prompt_label != null and not _labels_suppressed:
		_prompt_label.position.y = _head_height + 0.34 + sin(_time * 4.5) * 0.045
		var pulse: float = 1.0 + sin(_time * 4.5) * 0.06
		if _ring_mesh != null:
			_ring_mesh.scale = Vector3(pulse, 1.0, pulse)
	elif _ring_mesh != null:
		_ring_mesh.scale = Vector3.ONE

	# Update floating trade banter bubble (visible from further away so live trades catch the eye!)
	if _bubble_timer > 0.0 and _trade_bubble_label != null:
		_bubble_timer = maxf(0.0, _bubble_timer - delta)
		if _bubble_timer <= 0.0:
			_trade_bubble_label.visible = false
		else:
			var bubble_vis: bool = dist_to_player < 18.0 and not _labels_suppressed
			_trade_bubble_label.visible = bubble_vis
			if bubble_vis:
				var base_y: float = _head_height + (0.58 if _highlighted else 0.40)
				_trade_bubble_label.position.y = base_y + sin(_time * 3.4) * 0.032
				_trade_bubble_label.scale = _trade_bubble_label.scale.lerp(Vector3.ONE, 12.0 * delta)
				var alpha: float = clampf(_bubble_timer / 0.65, 0.0, 1.0)
				var col := Color(_bubble_accent.r, _bubble_accent.g, _bubble_accent.b, alpha)
				_trade_bubble_label.modulate = col
				_trade_bubble_label.outline_modulate = Color(0.08, 0.11, 0.14, alpha)
	elif _trade_bubble_label != null and _trade_bubble_label.visible:
		_trade_bubble_label.visible = false

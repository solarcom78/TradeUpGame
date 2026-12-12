extends CharacterBody3D
class_name PlayerController
## Smooth 3rd-person student character controller with procedural limb animation and camera orbit.

signal interact_requested(npc: Node)
signal nearest_npc_changed(npc: Node)
signal pickup_requested(pickup: Node)
signal nearest_pickup_changed(pickup: Node)
signal locker_requested(locker: Node)
signal nearest_locker_changed(locker: Node)

const WALK_SPEED: float = 4.8
const SPRINT_SPEED: float = 7.2
const ACCEL: float = 14.0
const GRAVITY: float = 22.0
const CAM_KEY_YAW_SPEED: float = 2.1
const CAM_KEY_PITCH_SPEED: float = 68.0
const CAM_KEY_ACCEL: float = 12.0
const CAM_PITCH_MIN: float = -48.0
const CAM_PITCH_MAX: float = -6.0
const NPC_INTERACT_RANGE: float = 2.75
const PICKUP_INTERACT_RANGE: float = 2.25
const LOCKER_INTERACT_RANGE: float = 2.40

var movement_locked: bool = false
var camera_yaw: float = 0.0
var camera_pitch: float = -24.0
var camera_distance: float = 4.6
var _is_orbiting: bool = false
var _cam_yaw_vel: float = 0.0
var _cam_pitch_vel: float = 0.0

var _model_root: Node3D
var _torso: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D

var _cam_pivot: Node3D
var _spring_arm: SpringArm3D
var camera: Camera3D

var _walk_phase: float = 0.0
var _idle_time: float = 0.0
var _nearest_npc: Node = null
var _nearest_pickup: Node = null
var _nearest_locker: Node = null
var _torso_base_y: float = 0.49


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	# Capsule collider
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.45
	col.shape = cap
	col.position = Vector3(0, 0.725, 0)
	add_child(col)

	# Load Blender-crafted 5th grade protagonist model
	_model_root = Node3D.new()
	add_child(_model_root)
	var scene: PackedScene = load("res://assets/models/characters/player.glb") as PackedScene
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

	# Soft stylized contact shadow blob under feet for extra grounded visual polish
	var shadow_mesh := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.34
	disc.bottom_radius = 0.34
	disc.height = 0.01
	shadow_mesh.mesh = disc
	shadow_mesh.position = Vector3(0, 0.012, 0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.08, 0.09, 0.12, 0.34)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mesh.material_override = smat
	shadow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow_mesh)

	# Smooth 3rd-person SpringArm camera rig
	_cam_pivot = Node3D.new()
	_cam_pivot.position = Vector3(0, 1.38, 0)
	add_child(_cam_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.spring_length = camera_distance
	_spring_arm.collision_mask = 1
	_spring_arm.margin = 0.25
	_cam_pivot.add_child(_spring_arm)

	camera = Camera3D.new()
	camera.fov = 52.0
	camera.near = 0.12
	camera.far = 140.0
	_spring_arm.add_child(camera)

	_update_camera_rig()


func _unhandled_input(event: InputEvent) -> void:
	if movement_locked:
		_is_orbiting = false
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_distance = clampf(camera_distance - 0.35, 2.8, 7.2)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = clampf(camera_distance + 0.35, 2.8, 7.2)
	elif event is InputEventMouseMotion and _is_orbiting:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		camera_yaw -= mm.relative.x * 0.0045
		camera_pitch = clampf(camera_pitch - mm.relative.y * 0.22, CAM_PITCH_MIN, CAM_PITCH_MAX)
	elif event.is_action_pressed("interact"):
		if _nearest_pickup != null and is_instance_valid(_nearest_pickup):
			pickup_requested.emit(_nearest_pickup)
		elif _nearest_locker != null and is_instance_valid(_nearest_locker):
			locker_requested.emit(_nearest_locker)
		elif _nearest_npc != null and is_instance_valid(_nearest_npc):
			interact_requested.emit(_nearest_npc)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var move_dir: Vector3 = Vector3.ZERO
	if not movement_locked:
		var inp: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if inp.length_squared() > 0.01:
			var cam_basis: Basis = Basis(Vector3.UP, camera_yaw)
			move_dir = (cam_basis * Vector3(inp.x, 0.0, inp.y)).normalized()

		# Smooth Arrow-Key camera orbit & pitch
		var yaw_input: float = Input.get_axis("cam_right", "cam_left")
		var pitch_input: float = Input.get_axis("cam_down", "cam_up")
		var cam_lerp: float = minf(CAM_KEY_ACCEL * delta, 1.0)
		_cam_yaw_vel = lerpf(_cam_yaw_vel, yaw_input * CAM_KEY_YAW_SPEED, cam_lerp)
		_cam_pitch_vel = lerpf(_cam_pitch_vel, pitch_input * CAM_KEY_PITCH_SPEED, cam_lerp)
		if absf(_cam_yaw_vel) > 0.001:
			camera_yaw += _cam_yaw_vel * delta
		else:
			_cam_yaw_vel = 0.0
		if absf(_cam_pitch_vel) > 0.001:
			camera_pitch = clampf(camera_pitch + _cam_pitch_vel * delta, CAM_PITCH_MIN, CAM_PITCH_MAX)
		else:
			_cam_pitch_vel = 0.0
	else:
		_cam_yaw_vel = 0.0
		_cam_pitch_vel = 0.0
		_is_orbiting = false

	var target_speed: float = SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	var target_vel: Vector3 = move_dir * target_speed
	velocity.x = lerpf(velocity.x, target_vel.x, ACCEL * delta)
	velocity.z = lerpf(velocity.z, target_vel.z, ACCEL * delta)
	move_and_slide()

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.25:
		var target_angle: float = atan2(-velocity.x, -velocity.z)
		_model_root.rotation.y = lerp_angle(_model_root.rotation.y, target_angle, 12.0 * delta)

	_animate_character(delta, horiz_speed)
	_update_camera_rig()
	_detect_nearest_target()
	_update_room_name()


func _update_camera_rig() -> void:
	_cam_pivot.rotation.y = camera_yaw
	_cam_pivot.rotation.x = deg_to_rad(camera_pitch)
	_spring_arm.spring_length = lerpf(_spring_arm.spring_length, camera_distance, 0.18)


func _animate_character(delta: float, speed: float) -> void:
	_idle_time += delta
	if speed > 0.3:
		_walk_phase += delta * (speed * 2.15)
		var swing: float = sin(_walk_phase) * 0.62
		var bob: float = absf(sin(_walk_phase)) * 0.045
		if _leg_l: _leg_l.rotation.x = swing
		if _leg_r: _leg_r.rotation.x = -swing
		if _arm_l: _arm_l.rotation.x = -swing * 0.78
		if _arm_r: _arm_r.rotation.x = swing * 0.78
		if _torso:
			_torso.position.y = lerpf(_torso.position.y, _torso_base_y + bob, 16.0 * delta)
			_torso.rotation.x = lerpf(_torso.rotation.x, -0.06, 10.0 * delta)
	else:
		if _leg_l: _leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 10.0 * delta)
		if _leg_r: _leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 10.0 * delta)
		if _arm_l: _arm_l.rotation.x = lerpf(_arm_l.rotation.x, sin(_idle_time * 1.8) * 0.04, 10.0 * delta)
		if _arm_r: _arm_r.rotation.x = lerpf(_arm_r.rotation.x, -sin(_idle_time * 1.8) * 0.04, 10.0 * delta)
		if _torso:
			_torso.position.y = lerpf(_torso.position.y, _torso_base_y + sin(_idle_time * 2.2) * 0.012, 8.0 * delta)
			_torso.rotation.x = lerpf(_torso.rotation.x, 0.0, 10.0 * delta)


func _detect_nearest_target() -> void:
	var best_npc: Node = null
	var best_npc_dist: float = NPC_INTERACT_RANGE
	var npcs: Array[Node] = get_tree().get_nodes_in_group("trade_npcs")
	for npc_node: Node in npcs:
		var npc3d: Node3D = npc_node as Node3D
		if npc3d == null or not is_instance_valid(npc3d):
			continue
		var d: float = global_position.distance_to(npc3d.global_position)
		if d < best_npc_dist:
			best_npc_dist = d
			best_npc = npc3d

	var best_pickup: Node = null
	var best_pickup_dist: float = PICKUP_INTERACT_RANGE
	var pickups: Array[Node] = get_tree().get_nodes_in_group("world_pickups")
	for pickup_node: Node in pickups:
		var p3d: Node3D = pickup_node as Node3D
		if p3d == null or not is_instance_valid(p3d):
			continue
		if p3d.has_method("can_collect"):
			if not bool(p3d.call("can_collect")):
				continue
		if "is_collected" in p3d and bool(p3d.get("is_collected")):
			continue
		var d: float = global_position.distance_to(p3d.global_position)
		if d < best_pickup_dist:
			best_pickup_dist = d
			best_pickup = p3d

	var best_locker: Node = null
	var best_locker_dist: float = LOCKER_INTERACT_RANGE
	var lockers: Array[Node] = get_tree().get_nodes_in_group("storage_lockers")
	for locker_node: Node in lockers:
		var l3d: Node3D = locker_node as Node3D
		if l3d == null or not is_instance_valid(l3d):
			continue
		var d: float = global_position.distance_to(l3d.global_position)
		if d < best_locker_dist:
			best_locker_dist = d
			best_locker = l3d

	# Whichever target is closer wins focus; only one target is highlighted at a time.
	var active_npc: Node = null
	var active_pickup: Node = null
	var active_locker: Node = null
	var best_dist: float = 9999.0
	if best_pickup != null and best_pickup_dist < best_dist:
		best_dist = best_pickup_dist
		active_pickup = best_pickup
		active_npc = null
		active_locker = null
	if best_locker != null and best_locker_dist < best_dist:
		best_dist = best_locker_dist
		active_locker = best_locker
		active_pickup = null
		active_npc = null
	if best_npc != null and best_npc_dist < best_dist:
		best_dist = best_npc_dist
		active_npc = best_npc
		active_pickup = null
		active_locker = null

	var prev_npc: Node = _nearest_npc if is_instance_valid(_nearest_npc) else null
	var prev_pickup: Node = _nearest_pickup if is_instance_valid(_nearest_pickup) else null
	var prev_locker: Node = _nearest_locker if is_instance_valid(_nearest_locker) else null
	var npc_was_freed: bool = (_nearest_npc != null and not is_instance_valid(_nearest_npc))
	var pickup_was_freed: bool = (_nearest_pickup != null and not is_instance_valid(_nearest_pickup))
	var locker_was_freed: bool = (_nearest_locker != null and not is_instance_valid(_nearest_locker))
	var npc_changed: bool = (active_npc != prev_npc) or npc_was_freed
	var pickup_changed: bool = (active_pickup != prev_pickup) or pickup_was_freed
	var locker_changed: bool = (active_locker != prev_locker) or locker_was_freed

	# Clear outgoing targets first so HUD receives null before any new active target.
	if npc_changed and active_npc == null:
		if prev_npc != null and prev_npc.has_method("set_highlighted"):
			prev_npc.call("set_highlighted", false)
		_nearest_npc = null
		nearest_npc_changed.emit(null)

	if pickup_changed and active_pickup == null:
		if prev_pickup != null and prev_pickup.has_method("set_highlighted"):
			prev_pickup.call("set_highlighted", false)
		_nearest_pickup = null
		nearest_pickup_changed.emit(null)

	if locker_changed and active_locker == null:
		if prev_locker != null and prev_locker.has_method("set_highlighted"):
			prev_locker.call("set_highlighted", false)
		_nearest_locker = null
		nearest_locker_changed.emit(null)

	# Activate new winning target.
	if npc_changed and active_npc != null:
		if prev_npc != null and prev_npc.has_method("set_highlighted"):
			prev_npc.call("set_highlighted", false)
		_nearest_npc = active_npc
		if _nearest_npc.has_method("set_highlighted"):
			_nearest_npc.call("set_highlighted", true)
		nearest_npc_changed.emit(_nearest_npc)

	if pickup_changed and active_pickup != null:
		if prev_pickup != null and prev_pickup.has_method("set_highlighted"):
			prev_pickup.call("set_highlighted", false)
		_nearest_pickup = active_pickup
		if _nearest_pickup.has_method("set_highlighted"):
			_nearest_pickup.call("set_highlighted", true)
		nearest_pickup_changed.emit(_nearest_pickup)

	if locker_changed and active_locker != null:
		if prev_locker != null and prev_locker.has_method("set_highlighted"):
			prev_locker.call("set_highlighted", false)
		_nearest_locker = active_locker
		if _nearest_locker.has_method("set_highlighted"):
			_nearest_locker.call("set_highlighted", true)
		nearest_locker_changed.emit(_nearest_locker)


func _update_room_name() -> void:
	var p := global_position
	var room := "Main Hallway"
	if p.z < -3.0:
		if p.x < -3.0:
			room = "Classroom 101"
		elif p.x <= 3.0:
			room = "Library Nook"
		elif p.x < 8.4:
			room = "Front Reception"
		else:
			room = "Principal's Office"
	elif p.z > 3.0:
		if p.x < -1.0:
			room = "Cafeteria"
		elif p.x < 5.0:
			room = "Custodian's Corner"
		else:
			room = "Sunny Courtyard"
	if room != GameState.current_room:
		GameState.current_room = room

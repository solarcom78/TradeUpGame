extends SubViewportContainer
class_name ItemPreview3D
## Live studio-lit 3D turntable preview widget for any Blender-crafted trade item .glb.

var _viewport: SubViewport
var _pivot: Node3D
var _camera: Camera3D
var _current_model: Node3D
var _current_item_id: String = ""
var _spin_speed: float = 0.85
var _bob_time: float = 0.0
var _web_render_accum: float = 0.0
var _pedestal_ring: MeshInstance3D


func _init(size_px: Vector2i = Vector2i(220, 220)) -> void:
	stretch = true
	custom_minimum_size = Vector2(size_px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_studio(size_px)


func _build_studio(size_px: Vector2i) -> void:
	var is_web: bool = OS.has_feature("web")
	_viewport = SubViewport.new()
	_viewport.size = size_px
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_DISABLED if is_web else Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)

	var root := Node3D.new()
	_viewport.add_child(root)

	# Studio WorldEnvironment with soft sky reflection for gorgeous gold/chrome speculars!
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.14, 0.18, 0.0)
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#86C8F4")
	sky_mat.sky_horizon_color = Color("#FFE6BD")
	sky_mat.ground_bottom_color = Color("#3C4656")
	sky_mat.ground_horizon_color = Color("#D8C2A2")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_node.environment = env
	root.add_child(env_node)

	# 3-Point Studio Lighting
	var key := DirectionalLight3D.new()
	key.light_color = Color("#FFF4E0")
	key.light_energy = 2.0
	key.rotation_degrees = Vector3(-38, 35, 0)
	root.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#BEE4F8")
	fill.light_energy = 0.85
	fill.rotation_degrees = Vector3(-18, -135, 0)
	root.add_child(fill)

	var rim := OmniLight3D.new()
	rim.light_color = Color("#FFD688")
	rim.light_energy = 1.4
	rim.position = Vector3(-0.6, 0.5, -0.7)
	root.add_child(rim)

	# Subtle glowing rarity pedestal ring underneath
	_pedestal_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.19
	torus.outer_radius = 0.22
	_pedestal_ring.mesh = torus
	_pedestal_ring.position = Vector3(0, -0.20, 0)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("#E8B944")
	ring_mat.emission_enabled = true
	ring_mat.emission = Color("#E8B944")
	ring_mat.emission_energy_multiplier = 0.7
	ring_mat.roughness = 0.3
	_pedestal_ring.material_override = ring_mat
	root.add_child(_pedestal_ring)

	_pivot = Node3D.new()
	root.add_child(_pivot)

	_camera = Camera3D.new()
	_camera.fov = 34.0
	_camera.look_at_from_position(Vector3(0.0, 0.18, 0.76), Vector3(0.0, 0.0, 0.0), Vector3.UP)
	root.add_child(_camera)


func set_item(item_id: String) -> void:
	if item_id == _current_item_id:
		return
	_current_item_id = item_id
	if _current_model != null:
		_current_model.queue_free()
		_current_model = null

	if item_id.is_empty() or not GameData.ITEMS.has(item_id):
		_pedestal_ring.visible = false
		return

	_pedestal_ring.visible = true
	var item: Dictionary = GameData.ITEMS[item_id]
	var col: Color = item["tier_color"]
	var rmat: StandardMaterial3D = _pedestal_ring.material_override
	rmat.albedo_color = col
	rmat.emission = col

	var scene: PackedScene = load(item["model"])
	if scene != null:
		_current_model = scene.instantiate()
		_pivot.add_child(_current_model)
		# Normalize rotation for crisp front-3/4 view
		_pivot.rotation = Vector3(0.08, 0.45, 0.0)
		if _viewport != null and OS.has_feature("web"):
			_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	var active: bool = _current_model != null and is_visible_in_tree()
	if not active:
		if _viewport != null and _viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return

	_bob_time += delta
	_pivot.rotation.y += delta * _spin_speed
	_pivot.position.y = sin(_bob_time * 2.1) * 0.018

	if _viewport != null:
		if OS.has_feature("web"):
			# Render tiny 3D preview turntables at ~20 FPS on Web to eliminate WebGL2 context-switch stalls on laptops!
			_web_render_accum += delta
			if _web_render_accum >= 0.05:
				_web_render_accum = 0.0
				_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:
			if _viewport.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
				_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

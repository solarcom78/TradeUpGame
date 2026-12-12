extends Node3D
class_name StorageLocker
## Personal Locker #104 interactive 3D world station in the Sunnybrook Main Hallway.
## Features a glowing gold-amber floor marker ring, mounted brass nameplate,
## subtle golden glint light, rising ambient sparkles, and a bouncing [E] interact prompt.

const PROMPT_BASE_Y: float = 2.42
const NAMEPLATE_Y: float = 2.08
const RING_OFFSET_Z: float = 0.34

var locker_name: String = "Personal Locker #104"

var _highlighted: bool = false
var _labels_suppressed: bool = false
var _time: float = 0.0

var _floor_ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _glow_disc: MeshInstance3D = null
var _glow_disc_mat: StandardMaterial3D = null
var _glint_light: OmniLight3D = null
var _sparkles: GPUParticles3D = null
var _nameplate_root: Node3D = null
var _nameplate_label: Label3D = null
var _door_badge_label: Label3D = null
var _prompt_root: Node3D = null
var _prompt_label: Label3D = null
var _prompt_sub_label: Label3D = null


func setup(world_pos: Vector3) -> void:
	add_to_group("storage_lockers")
	position = world_pos
	_time = 0.0

	_build_floor_marker()
	_build_mounted_nameplate()
	_build_door_badge()
	_build_glint_light()
	_build_sparkles()
	_build_prompt_labels()
	_refresh_label_visibility()


func _build_floor_marker() -> void:
	# Glowing gold-amber torus ring resting cleanly on the hallway terrazzo in front of the locker
	_floor_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.37
	torus.outer_radius = 0.43
	torus.rings = 32
	torus.ring_segments = 16
	_floor_ring.mesh = torus
	_floor_ring.position = Vector3(0.0, 0.024, RING_OFFSET_Z)
	_floor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(0.96, 0.75, 0.24, 0.78)
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color("#F5BE38")
	_ring_mat.emission_energy_multiplier = 1.35
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.roughness = 0.25
	_floor_ring.material_override = _ring_mat
	add_child(_floor_ring)

	# Warm translucent golden light-pool disc inside the ring
	_glow_disc = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.38
	disc.bottom_radius = 0.38
	disc.height = 0.008
	disc.radial_segments = 32
	_glow_disc.mesh = disc
	_glow_disc.position = Vector3(0.0, 0.014, RING_OFFSET_Z)
	_glow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_glow_disc_mat = StandardMaterial3D.new()
	_glow_disc_mat.albedo_color = Color(1.0, 0.85, 0.40, 0.18)
	_glow_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_disc.material_override = _glow_disc_mat
	add_child(_glow_disc)


func _build_mounted_nameplate() -> void:
	# Architectural mounted plaque sitting cleanly above the teal locker bank at y = 2.08
	_nameplate_root = Node3D.new()
	_nameplate_root.position = Vector3(0.0, NAMEPLATE_Y, -0.11)
	add_child(_nameplate_root)

	# Outer brushed-gold trim frame (sits cleanly 1cm above the 1.96m locker top cap)
	var trim := MeshInstance3D.new()
	var trim_box := BoxMesh.new()
	trim_box.size = Vector3(1.18, 0.22, 0.042)
	trim.mesh = trim_box
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#E5A82E")
	trim_mat.metallic = 0.65
	trim_mat.roughness = 0.28
	trim_mat.emission_enabled = true
	trim_mat.emission = Color("#D99B24")
	trim_mat.emission_energy_multiplier = 0.22
	trim.material_override = trim_mat
	_nameplate_root.add_child(trim)

	# Inner deep teal-slate plaque face matching Sunnybrook room signage
	var backing := MeshInstance3D.new()
	var back_box := BoxMesh.new()
	back_box.size = Vector3(1.12, 0.17, 0.048)
	backing.mesh = back_box
	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = Color("#1B3C46")
	back_mat.roughness = 0.36
	backing.material_override = back_mat
	_nameplate_root.add_child(backing)

	# Crisp golden mounted Label3D
	_nameplate_label = Label3D.new()
	_nameplate_label.text = "★ YOUR LOCKER #104"
	_nameplate_label.font_size = 34
	_nameplate_label.pixel_size = 0.0033
	_nameplate_label.modulate = Color("#FFE38A")
	_nameplate_label.outline_size = 8
	_nameplate_label.outline_modulate = Color("#12242B")
	_nameplate_label.position = Vector3(0.0, 0.0, 0.030)
	_nameplate_label.double_sided = true
	_nameplate_root.add_child(_nameplate_label)


func _build_door_badge() -> void:
	# Golden #104 plate aligned flush over the center locker door's number plate (y = 1.72)
	var plate := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	pbox.size = Vector3(0.15, 0.072, 0.014)
	plate.mesh = pbox
	plate.position = Vector3(0.0, 1.72, -0.106)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#E6AA2E")
	pmat.metallic = 0.72
	pmat.roughness = 0.24
	plate.material_override = pmat
	add_child(plate)

	_door_badge_label = Label3D.new()
	_door_badge_label.text = "#104"
	_door_badge_label.font_size = 22
	_door_badge_label.pixel_size = 0.0020
	_door_badge_label.modulate = Color("#1B2E38")
	_door_badge_label.outline_size = 0
	_door_badge_label.position = Vector3(0.0, 1.72, -0.097)
	add_child(_door_badge_label)


func _build_glint_light() -> void:
	_glint_light = OmniLight3D.new()
	_glint_light.position = Vector3(0.0, 1.55, 0.28)
	_glint_light.light_color = Color("#FFDC82")
	_glint_light.light_energy = 0.82
	_glint_light.omni_range = 3.2
	_glint_light.omni_attenuation = 1.3
	_glint_light.shadow_enabled = false
	add_child(_glint_light)


func _build_sparkles() -> void:
	# Soft, tasteful golden rising motes over the floor marker ring
	_sparkles = GPUParticles3D.new()
	_sparkles.amount = 10
	_sparkles.lifetime = 1.9
	_sparkles.preprocess = 0.9
	_sparkles.position = Vector3(0.0, 0.08, RING_OFFSET_Z)
	_sparkles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pmat.emission_ring_axis = Vector3(0.0, 1.0, 0.0)
	pmat.emission_ring_radius = 0.39
	pmat.emission_ring_inner_radius = 0.30
	pmat.emission_ring_height = 0.05
	pmat.direction = Vector3(0.0, 1.0, 0.0)
	pmat.spread = 12.0
	pmat.gravity = Vector3(0.0, 0.06, 0.0)
	pmat.initial_velocity_min = 0.14
	pmat.initial_velocity_max = 0.26
	pmat.scale_min = 0.4
	pmat.scale_max = 0.85

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.22, 0.76, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.88, 0.45, 0.0),
		Color(1.0, 0.90, 0.50, 0.88),
		Color(1.0, 0.95, 0.74, 0.60),
		Color(1.0, 0.98, 0.85, 0.0),
	])
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	pmat.color_ramp = grad_tex
	_sparkles.process_material = pmat

	var sphere := SphereMesh.new()
	sphere.radius = 0.017
	sphere.height = 0.034
	sphere.radial_segments = 6
	sphere.rings = 4
	var mmat := StandardMaterial3D.new()
	mmat.vertex_color_use_as_albedo = true
	mmat.albedo_color = Color(1.3, 1.15, 0.72, 0.9)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sphere.material = mmat
	_sparkles.draw_pass_1 = sphere
	add_child(_sparkles)


func _build_prompt_labels() -> void:
	_prompt_root = Node3D.new()
	_prompt_root.position = Vector3(0.0, PROMPT_BASE_Y, 0.14)
	_prompt_root.visible = false
	add_child(_prompt_root)

	_prompt_label = Label3D.new()
	_prompt_label.text = "[E] Open Locker #104"
	_prompt_label.font_size = 36
	_prompt_label.outline_size = 10
	_prompt_label.outline_modulate = Color("#16202B")
	_prompt_label.modulate = Color("#FFE875")
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.pixel_size = 0.0030
	_prompt_label.position = Vector3(0.0, 0.06, 0.0)
	_prompt_label.no_depth_test = false
	_prompt_root.add_child(_prompt_label)

	_prompt_sub_label = Label3D.new()
	_prompt_sub_label.text = "STASH & RETRIEVE ITEMS"
	_prompt_sub_label.font_size = 21
	_prompt_sub_label.outline_size = 7
	_prompt_sub_label.outline_modulate = Color("#131D25")
	_prompt_sub_label.modulate = Color("#9BE4DC")
	_prompt_sub_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_sub_label.pixel_size = 0.0024
	_prompt_sub_label.position = Vector3(0.0, -0.06, 0.0)
	_prompt_sub_label.no_depth_test = false
	_prompt_root.add_child(_prompt_sub_label)


func set_highlighted(active: bool) -> void:
	_highlighted = active
	_refresh_label_visibility()
	if _ring_mat != null:
		_ring_mat.emission_energy_multiplier = 2.65 if active else 1.35
		_ring_mat.albedo_color.a = 0.96 if active else 0.78
	if _glow_disc_mat != null:
		_glow_disc_mat.albedo_color.a = 0.34 if active else 0.18
	if _glint_light != null:
		_glint_light.light_energy = 1.35 if active else 0.82


func set_labels_suppressed(suppressed: bool) -> void:
	_labels_suppressed = suppressed
	_refresh_label_visibility()


func _refresh_label_visibility() -> void:
	if _nameplate_label != null:
		_nameplate_label.visible = not _labels_suppressed
	if _prompt_root != null:
		_prompt_root.visible = _highlighted and not _labels_suppressed


func _process(delta: float) -> void:
	_time += delta

	# Smooth pulsing floor ring & light pool
	if _floor_ring != null:
		var pulse_speed: float = 4.6 if _highlighted else 2.2
		var pulse_amp: float = 0.075 if _highlighted else 0.032
		var s: float = (1.06 if _highlighted else 1.0) + sin(_time * pulse_speed) * pulse_amp
		_floor_ring.scale = Vector3(s, 1.0, s)

	if _glow_disc != null:
		var ds: float = (1.08 if _highlighted else 1.0) + sin(_time * 2.2) * 0.03
		_glow_disc.scale = Vector3(ds, 1.0, ds)

	# Warm breathing golden glint
	if _glint_light != null:
		var base_e: float = 1.35 if _highlighted else 0.82
		_glint_light.light_energy = base_e + sin(_time * 3.0) * 0.12

	# Crisp bouncing prompt when player approaches Locker #104
	if _highlighted and not _labels_suppressed and _prompt_root != null:
		_prompt_root.position.y = PROMPT_BASE_Y + sin(_time * 4.8) * 0.048

extends Node3D
class_name WorldPickup
## Collectible 3D world treasure resting cleanly on desks, tables, and cozy school spots.
## Displays the real Blender .glb item floating and spinning above a glowing tier-colored halo,
## golden rising sparkles, warm glint light, and a crisp billboard pickup prompt when highlighted.

const MODEL_SCALE: float = 1.35
const BASE_MODEL_Y: float = 0.31
const PROMPT_BASE_Y: float = 0.82
const COLLECT_DURATION: float = 0.35

const FLAT_TILT_ITEMS: Array[String] = [
	"friendship_bracelet",
	"vip_hall_pass",
	"neon_eraser",
	"foil_dino_card",
	"golden_lunch_pass",
]

var item_id: String = ""
var is_collected: bool = false

var _model_pivot: Node3D = null
var _model_tilt: Node3D = null
var _halo_ring: MeshInstance3D = null
var _halo_mat: StandardMaterial3D = null
var _glow_disc: MeshInstance3D = null
var _glow_disc_mat: StandardMaterial3D = null
var _sparkles: GPUParticles3D = null
var _glint_light: OmniLight3D = null
var _prompt_root: Node3D = null
var _prompt_label: Label3D = null
var _sub_label: Label3D = null

var _tier_color: Color = Color("#E8B944")
var _highlighted: bool = false
var _time: float = 0.0

var _collecting: bool = false
var _collect_elapsed: float = 0.0
var _collect_start_global: Vector3 = Vector3.ZERO
var _collect_target_global: Vector3 = Vector3.ZERO


func setup(id: String, world_pos: Vector3) -> void:
	item_id = id
	is_collected = false
	_collecting = false
	_collect_elapsed = 0.0
	_time = randf() * TAU

	add_to_group("world_pickups")
	position = world_pos

	if not GameData.ITEMS.has(id):
		push_warning("WorldPickup.setup: Unknown item_id '%s'" % id)
		return

	var item_data: Dictionary = GameData.ITEMS[id]
	var item_name: String = str(item_data["name"])
	var tier_name: String = str(item_data["tier_name"])
	var item_value: int = int(item_data["value"])
	var item_category: String = str(item_data["category"])
	var model_path: String = str(item_data["model"])
	_tier_color = item_data["tier_color"]

	_build_halo_ring()
	_build_item_model(model_path, id)
	_build_sparkles()
	if not OS.has_feature("web"):
		_build_glint_light()
	_build_prompt_labels(item_name, tier_name, item_value, item_category)


func _build_halo_ring() -> void:
	# Glowing tier-colored torus halo resting cleanly above the surface
	_halo_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.20
	torus.outer_radius = 0.245
	torus.rings = 24
	torus.ring_segments = 16
	_halo_ring.mesh = torus
	_halo_ring.position = Vector3(0.0, 0.025, 0.0)
	_halo_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_halo_mat = StandardMaterial3D.new()
	var bright_col: Color = _tier_color.lightened(0.28)
	_halo_mat.albedo_color = Color(bright_col.r, bright_col.g, bright_col.b, 0.72)
	_halo_mat.emission_enabled = true
	_halo_mat.emission = bright_col
	_halo_mat.emission_energy_multiplier = 1.25
	_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_mat.roughness = 0.25
	_halo_ring.material_override = _halo_mat
	add_child(_halo_ring)

	# Subtle translucent light-pool disc inside the halo for extra grounded polish
	_glow_disc = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.21
	disc.bottom_radius = 0.21
	disc.height = 0.008
	disc.radial_segments = 24
	_glow_disc.mesh = disc
	_glow_disc.position = Vector3(0.0, 0.014, 0.0)
	_glow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_glow_disc_mat = StandardMaterial3D.new()
	var disc_col: Color = _tier_color.lightened(0.45)
	_glow_disc_mat.albedo_color = Color(disc_col.r, disc_col.g, disc_col.b, 0.20)
	_glow_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_disc.material_override = _glow_disc_mat
	add_child(_glow_disc)


func _build_item_model(model_path: String, id: String) -> void:
	_model_pivot = Node3D.new()
	_model_pivot.position = Vector3(0.0, BASE_MODEL_Y, 0.0)
	_model_pivot.rotation.y = randf() * TAU
	add_child(_model_pivot)

	_model_tilt = Node3D.new()
	_model_tilt.rotation.x = 0.36 if id in FLAT_TILT_ITEMS else 0.14
	_model_pivot.add_child(_model_tilt)

	var scene: PackedScene = load(model_path) as PackedScene
	if scene != null:
		var inst: Node3D = scene.instantiate() as Node3D
		if inst != null:
			inst.scale = Vector3(MODEL_SCALE, MODEL_SCALE, MODEL_SCALE)
			_model_tilt.add_child(inst)


func _build_sparkles() -> void:
	_sparkles = GPUParticles3D.new()
	_sparkles.amount = 6 if OS.has_feature("web") else 14
	_sparkles.lifetime = 1.55
	_sparkles.preprocess = 0.8
	_sparkles.position = Vector3(0.0, 0.10, 0.0)
	_sparkles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.22
	pmat.direction = Vector3(0.0, 1.0, 0.0)
	pmat.spread = 20.0
	pmat.gravity = Vector3(0.0, 0.14, 0.0)
	pmat.initial_velocity_min = 0.18
	pmat.initial_velocity_max = 0.36
	pmat.scale_min = 0.45
	pmat.scale_max = 1.0

	var grad := Gradient.new()
	var spark_col: Color = Color("#FFE99B").lerp(_tier_color.lightened(0.55), 0.25)
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(spark_col.r, spark_col.g, spark_col.b, 0.0),
		Color(spark_col.r, spark_col.g, spark_col.b, 0.95),
		Color(1.0, 0.96, 0.80, 0.75),
		Color(1.0, 0.98, 0.86, 0.0),
	])
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	pmat.color_ramp = grad_tex
	_sparkles.process_material = pmat

	var sphere := SphereMesh.new()
	sphere.radius = 0.020
	sphere.height = 0.040
	sphere.radial_segments = 6
	sphere.rings = 4
	var mmat := StandardMaterial3D.new()
	mmat.vertex_color_use_as_albedo = true
	mmat.albedo_color = Color(1.35, 1.22, 0.82, 0.92)
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sphere.material = mmat
	_sparkles.draw_pass_1 = sphere
	add_child(_sparkles)


func _build_glint_light() -> void:
	_glint_light = OmniLight3D.new()
	_glint_light.position = Vector3(0.0, 0.36, 0.0)
	_glint_light.light_color = Color("#FFE6A4").lerp(_tier_color.lightened(0.45), 0.25)
	_glint_light.light_energy = 0.65
	_glint_light.omni_range = 2.2
	_glint_light.omni_attenuation = 1.35
	_glint_light.shadow_enabled = false
	add_child(_glint_light)


func _build_prompt_labels(item_name: String, tier_name: String, item_value: int, item_category: String) -> void:
	_prompt_root = Node3D.new()
	_prompt_root.position = Vector3(0.0, PROMPT_BASE_Y, 0.0)
	_prompt_root.visible = false
	add_child(_prompt_root)

	_prompt_label = Label3D.new()
	_prompt_label.text = "[E] Pick Up %s" % item_name
	_prompt_label.font_size = 34
	_prompt_label.outline_size = 10
	_prompt_label.outline_modulate = Color("#16202B")
	_prompt_label.modulate = Color("#FFE875")
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.pixel_size = 0.0029
	_prompt_label.position = Vector3(0.0, 0.06, 0.0)
	_prompt_label.no_depth_test = false
	_prompt_root.add_child(_prompt_label)

	_sub_label = Label3D.new()
	_sub_label.text = "%s • %d PTS • %s" % [tier_name.to_upper(), item_value, item_category]
	_sub_label.font_size = 22
	_sub_label.outline_size = 8
	_sub_label.outline_modulate = Color("#141B22")
	_sub_label.modulate = _tier_color.lightened(0.45)
	_sub_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sub_label.pixel_size = 0.0025
	_sub_label.position = Vector3(0.0, -0.06, 0.0)
	_sub_label.no_depth_test = false
	_prompt_root.add_child(_sub_label)


func can_collect() -> bool:
	return not is_collected


func set_highlighted(active: bool) -> void:
	var show_highlight: bool = active and not is_collected
	_highlighted = show_highlight
	if _prompt_root != null:
		_prompt_root.visible = show_highlight
	if _halo_mat != null:
		_halo_mat.emission_energy_multiplier = 2.65 if show_highlight else 1.25
		_halo_mat.albedo_color.a = 0.96 if show_highlight else 0.72
	if _glow_disc_mat != null:
		_glow_disc_mat.albedo_color.a = 0.36 if show_highlight else 0.20
	if _glint_light != null and not _collecting:
		_glint_light.light_energy = 1.05 if show_highlight else 0.65


func collect(player_pos: Vector3) -> void:
	if is_collected:
		return
	is_collected = true
	_highlighted = false
	_collecting = true
	_collect_elapsed = 0.0

	if is_in_group("world_pickups"):
		remove_from_group("world_pickups")
	if _prompt_root != null:
		_prompt_root.visible = false
	if _sparkles != null:
		_sparkles.emitting = false

	_collect_start_global = _model_pivot.global_position if _model_pivot != null else global_position + Vector3(0.0, BASE_MODEL_Y, 0.0)
	_collect_target_global = player_pos + Vector3(0.0, 1.0, 0.0)


func _process(delta: float) -> void:
	_time += delta

	if _collecting:
		_update_collect_anim(delta)
		return

	# Gentle turntable rotation & smooth floating bob
	if _model_pivot != null:
		var spin_rate: float = 2.15 if _highlighted else 1.25
		_model_pivot.rotation.y += delta * spin_rate
		var bob_amp: float = 0.062 if _highlighted else 0.048
		_model_pivot.position.y = BASE_MODEL_Y + sin(_time * 2.6) * bob_amp

	# Halo ring pulse (more energetic when highlighted!)
	if _halo_ring != null:
		var pulse_speed: float = 5.2 if _highlighted else 2.6
		var pulse_amp: float = 0.11 if _highlighted else 0.045
		var s: float = (1.08 if _highlighted else 1.0) + sin(_time * pulse_speed) * pulse_amp
		_halo_ring.scale = Vector3(s, 1.0, s)
	if _glow_disc != null:
		var ds: float = (1.12 if _highlighted else 1.0) + sin(_time * 2.6) * 0.04
		_glow_disc.scale = Vector3(ds, 1.0, ds)

	# Soft breathing on the glint light
	if _glint_light != null:
		var base_e: float = 1.05 if _highlighted else 0.65
		_glint_light.light_energy = base_e + sin(_time * 3.4) * 0.10

	# Gentle bounce on the highlight prompt billboard
	if _highlighted and _prompt_root != null:
		_prompt_root.position.y = PROMPT_BASE_Y + sin(_time * 4.8) * 0.045


func _update_collect_anim(delta: float) -> void:
	_collect_elapsed += delta
	var u: float = clampf(_collect_elapsed / COLLECT_DURATION, 0.0, 1.0)
	var eased: float = u * u * (3.0 - 2.0 * u)

	if _model_pivot != null:
		var arc_pos: Vector3 = _collect_start_global.lerp(_collect_target_global, eased)
		arc_pos.y += sin(u * PI) * 0.45
		_model_pivot.global_position = arc_pos
		_model_pivot.rotation.y += delta * 15.0

		# Quick bright pop then smooth shrink into the player's backpack
		var shrink: float = 1.0 + sin(u * 2.0 * PI) * 0.18 if u < 0.25 else lerpf(1.18, 0.02, (u - 0.25) / 0.75)
		_model_pivot.scale = Vector3(shrink, shrink, shrink)

	# Burst of brightness fading cleanly out on the light and halo ring
	if _glint_light != null:
		var burst: float = 2.8 * pow(1.0 - u, 1.5)
		_glint_light.light_energy = maxf(0.0, burst)

	if _halo_ring != null and _halo_mat != null:
		var ring_u: float = clampf(u / 0.65, 0.0, 1.0)
		var rs: float = lerpf(1.15, 1.85, ring_u)
		_halo_ring.scale = Vector3(rs, 1.0, rs)
		_halo_mat.emission_energy_multiplier = lerpf(4.2, 0.0, ring_u)
		_halo_mat.albedo_color.a = lerpf(0.95, 0.0, ring_u)

	if _glow_disc_mat != null:
		_glow_disc_mat.albedo_color.a = lerpf(0.45, 0.0, clampf(u / 0.5, 0.0, 1.0))

	if u >= 1.0:
		queue_free()

extends Node3D
class_name SchoolBuilder
## Constructs the complete sunlit Sunnybrook Elementary 3D environment with PBR materials,
## architectural lighting, Blender-crafted props, room signage, dust motes, and all 14 NPCs.

const StorageLockerScript := preload("res://scripts/storage_locker.gd")

var npcs: Array[NpcController] = []
var storage_locker: Node3D = null
var _sun_light: DirectionalLight3D = null
var _office_trophy_prop: Node3D = null
var _mat_cache: Dictionary = {}
var _prop_cache: Dictionary = {}


func build_school(player_ref: Node3D) -> void:
	_setup_environment_and_lighting()
	_build_floors()
	_build_walls_and_ceilings()
	_build_room_signs_and_posters()
	_place_props()
	_spawn_dust_motes()
	_spawn_npcs(player_ref)

	GameState.inventory_changed.connect(_on_inventory_changed)


func _on_inventory_changed() -> void:
	# Hide the physical trophy on Principal Vance's pedestal once the player wins it!
	if _office_trophy_prop != null:
		_office_trophy_prop.visible = not ("school_trophy" in GameState.player_inventory)


func _setup_environment_and_lighting() -> void:
	var is_web: bool = OS.has_feature("web")
	# Crisp golden-morning sky + ACES Filmic tonemapping (+ SSAO & Glow on Desktop)
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#4B94DC")
	sky_mat.sky_horizon_color = Color("#CBE6FA")
	sky_mat.ground_bottom_color = Color("#6B8258")
	sky_mat.ground_horizon_color = Color("#D8DFC8")
	sky_mat.sun_angle_max = 28.0
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("#FFF4E4")
	env.ambient_light_energy = 0.72 if is_web else 0.58
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 4.0

	if not is_web:
		env.ssao_enabled = true
		env.ssao_radius = 0.85
		env.ssao_intensity = 1.45
		env.ssao_power = 1.5

		env.glow_enabled = true
		env.glow_intensity = 0.35
		env.glow_strength = 0.72
		env.glow_bloom = 0.14
		env.glow_hdr_threshold = 1.05

	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04

	world_env.environment = env
	add_child(world_env)

	# Warm golden-morning sun streaming in from the South-East Courtyard!
	_sun_light = DirectionalLight3D.new()
	_sun_light.light_color = Color("#FFF0D2")
	_sun_light.light_energy = 2.05
	_sun_light.shadow_enabled = true
	_sun_light.shadow_bias = 0.045 if is_web else 0.035
	_sun_light.shadow_normal_bias = 1.2
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if is_web else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun_light.directional_shadow_max_distance = 38.0 if is_web else 55.0
	_sun_light.rotation_degrees = Vector3(-44.0, 36.0, 0.0)
	add_child(_sun_light)

	# Architectural warm interior room lights (lean non-shadow set on WebGL2 for silky 60 FPS on Windows laptops!)
	var room_lights: Array = []
	if is_web:
		room_lights = [
			[Vector3(-6.0, 3.5, 0.0), Color("#FFF4E0"), 2.1, 14.0, false],
			[Vector3(6.5, 3.5, 0.0), Color("#FFF4E0"), 2.1, 14.0, false],
			[Vector3(-9.2, 3.5, -7.6), Color("#FFF4E2"), 2.6, 14.5, false],
			[Vector3(1.5, 3.5, -7.8), Color("#FFEED2"), 2.2, 12.5, false],
			[Vector3(11.4, 3.4, -7.5), Color("#FFEFD4"), 2.6, 13.0, false],
			[Vector3(-8.5, 3.5, 7.6), Color("#FFF4E4"), 2.8, 15.0, false],
			[Vector3(2.0, 3.4, 6.8), Color("#FFF0D8"), 1.9, 10.0, false],
		]
	else:
		room_lights = [
			# Main Hallway strip
			[Vector3(-10.0, 3.35, 0.0), Color("#FFF3DE"), 2.2, 11.0, false],
			[Vector3(-3.0, 3.35, 0.0), Color("#FFF5E4"), 2.3, 11.0, false],
			[Vector3(4.0, 3.35, 0.0), Color("#FFF3DE"), 2.3, 11.0, false],
			[Vector3(11.0, 3.35, 0.0), Color("#FFF5E4"), 2.1, 10.5, false],
			# Classroom 101
			[Vector3(-9.2, 3.35, -7.6), Color("#FFF4E2"), 3.0, 13.5, true],
			# Library Nook
			[Vector3(0.0, 3.35, -7.8), Color("#FFE9C8"), 2.4, 10.0, false],
			# Front Reception & Principal's Office
			[Vector3(5.6, 3.35, -7.5), Color("#FFF3DC"), 2.4, 10.0, false],
			[Vector3(11.6, 3.35, -7.8), Color("#FFEBCA"), 2.9, 11.0, true],
			[Vector3(11.4, 2.25, -6.4), Color("#FFF4DE"), 1.65, 6.5, false],
			# Cafeteria
			[Vector3(-8.5, 3.35, 7.6), Color("#FFF4E4"), 3.2, 14.0, true],
			# Custodian's Corner
			[Vector3(2.0, 3.35, 6.8), Color("#FFF0D8"), 2.1, 9.0, false],
			# Trophy case accent light!
			[Vector3(3.5, 2.35, -2.2), Color("#FFE294"), 1.6, 4.5, false],
		]
	for spec in room_lights:
		var omni := OmniLight3D.new()
		omni.position = spec[0]
		omni.light_color = spec[1]
		omni.light_energy = spec[2]
		omni.omni_range = spec[3]
		omni.omni_attenuation = 1.15
		omni.shadow_enabled = spec[4]
		omni.shadow_bias = 0.05
		add_child(omni)


func _get_pbr_mat(key: String, albedo_tex: String, rough_tex: String = "", normal_tex: String = "", uv_scale := Vector3(1, 1, 1), rough_val := 0.5, tint := Color.WHITE) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	if not albedo_tex.is_empty():
		m.albedo_texture = load("res://assets/textures/%s.png" % albedo_tex)
	if not rough_tex.is_empty():
		m.roughness_texture = load("res://assets/textures/%s.png" % rough_tex)
		m.roughness = 1.0
	else:
		m.roughness = rough_val
	if not normal_tex.is_empty():
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/%s.png" % normal_tex)
		m.normal_scale = 0.75
	m.uv1_scale = uv_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mat_cache[key] = m
	return m


func _make_solid_box(pos: Vector3, size: Vector3, mat: Material, with_collision := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)

	if with_collision:
		var sb := StaticBody3D.new()
		sb.position = pos
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		sb.add_child(cs)
		add_child(sb)
	return mi


func _build_floors() -> void:
	# Main Hallway (crisp fine-grained terrazzo tiles)
	var m_terrazzo := _get_pbr_mat("terrazzo", "terrazzo_albedo", "terrazzo_roughness", "terrazzo_normal", Vector3(14.0, 2.8, 1))
	_make_solid_box(Vector3(0.0, -0.1, 0.0), Vector3(30.4, 0.2, 6.2), m_terrazzo)

	# Classroom 101 + Library Nook (honey-oak wood planks)
	var m_wood_c := _get_pbr_mat("wood_c", "wood_floor_albedo", "wood_floor_roughness", "wood_floor_normal", Vector3(5.5, 4.2, 1))
	_make_solid_box(Vector3(-9.0, -0.1, -7.5), Vector3(12.2, 0.2, 9.2), m_wood_c)

	var m_wood_l := _get_pbr_mat("wood_l", "wood_floor_albedo", "wood_floor_roughness", "wood_floor_normal", Vector3(3.0, 4.2, 1))
	_make_solid_box(Vector3(0.0, -0.1, -7.5), Vector3(6.2, 0.2, 9.2), m_wood_l)

	# Front Reception + Principal's Office (deep woven slate-navy carpet)
	var m_carpet := _get_pbr_mat("carpet", "office_carpet_albedo", "office_carpet_roughness", "office_carpet_normal", Vector3(5.5, 4.2, 1))
	_make_solid_box(Vector3(9.0, -0.1, -7.5), Vector3(12.2, 0.2, 9.2), m_carpet)

	# Cafeteria (cream & sage checkerboard linoleum)
	var m_cafe := _get_pbr_mat("cafe", "cafeteria_tile_albedo", "cafeteria_tile_roughness", "cafeteria_tile_normal", Vector3(6.5, 4.2, 1))
	_make_solid_box(Vector3(-8.0, -0.1, 7.5), Vector3(14.2, 0.2, 9.2), m_cafe)

	# Custodian's Corner (terrazzo)
	var m_cust := _get_pbr_mat("cust_flr", "terrazzo_albedo", "terrazzo_roughness", "terrazzo_normal", Vector3(3.4, 3.8, 1))
	_make_solid_box(Vector3(2.0, -0.1, 6.6), Vector3(6.2, 0.2, 7.2), m_cust)

	# Sunny Courtyard Sandstone Patio
	var m_pavers := _get_pbr_mat("pavers", "pavers_albedo", "pavers_roughness", "pavers_normal", Vector3(5.5, 5.5, 1))
	_make_solid_box(Vector3(10.5, -0.11, 8.2), Vector3(11.2, 0.2, 10.6), m_pavers)

	# Lush Surrounding Campus Lawn (extends far beyond walls for clean window & courtyard vistas!)
	var m_grass := _get_pbr_mat("grass", "grass_albedo", "grass_roughness", "", Vector3(16.0, 16.0, 1))
	_make_solid_box(Vector3(2.0, -0.22, 4.0), Vector3(85.0, 0.2, 75.0), m_grass, false)

	# Cozy woven Library Reading Rug!
	var rug_mat := StandardMaterial3D.new()
	rug_mat.albedo_color = Color("#B84A39")
	rug_mat.roughness = 0.92
	_make_solid_box(Vector3(0.0, 0.008, -7.8), Vector3(3.6, 0.016, 3.8), rug_mat, false)
	var rug_in := StandardMaterial3D.new()
	rug_in.albedo_color = Color("#E8B84B")
	rug_in.roughness = 0.90
	_make_solid_box(Vector3(0.0, 0.012, -7.8), Vector3(3.1, 0.014, 3.3), rug_in, false)


func _wall_seg(x0: float, z0: float, x1: float, z1: float, height := 3.85, thickness := 0.26, mat_key := "wall", y_base := 0.0) -> void:
	var length := Vector2(x1 - x0, z1 - z0).length()
	if length < 0.05:
		return
	var mid := Vector3((x0 + x1) * 0.5, y_base + height * 0.5, (z0 + z1) * 0.5)
	var is_x := absf(x1 - x0) >= absf(z1 - z0)
	var size := Vector3(length, height, thickness) if is_x else Vector3(thickness, height, length)

	var mat: StandardMaterial3D
	if mat_key == "brick":
		mat = _get_pbr_mat("brick_%.1f_%.1f" % [length, height], "brick_albedo", "brick_roughness", "brick_normal", Vector3(maxf(1.0, length / 2.2), maxf(0.65, height / 2.0), 1.0))
	elif mat_key == "glass":
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.84, 0.95, 0.99, 0.26)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.06
		mat.metallic = 0.1
	elif mat_key == "trim":
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color("#8C5B32")
		mat.roughness = 0.42
	elif y_base > 1.5 or height < 2.0:
		# Clean sunlit plaster for upper doorway lintels & short wall headers (no squished wainscoting!)
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color("#F2ECE0")
		mat.roughness = 0.78
	else:
		mat = _get_pbr_mat("wall_%.1f_%.1f" % [length, height], "school_wall_albedo", "school_wall_roughness", "school_wall_normal", Vector3(maxf(1.0, length / 3.8), 1.0, 1.0))

	_make_solid_box(mid, size, mat, mat_key != "glass_nocoll")


func _add_window_wall(x0: float, z0: float, x1: float, z1: float, height := 3.85) -> void:
	## Creates a wall segment with a large sunlit architectural window opening (sill at 1.0m, header at 3.0m).
	_wall_seg(x0, z0, x1, z1, 1.05, 0.28, "wall", 0.0)
	_wall_seg(x0, z0, x1, z1, height - 3.05, 0.28, "wall", 3.05)
	# Warm wood sill & translucent sunlit window pane
	_wall_seg(x0, z0, x1, z1, 0.09, 0.36, "trim", 1.02)
	_wall_seg(x0, z0, x1, z1, 0.08, 0.34, "trim", 2.98)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.20)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color("#FFF4D8")
	glass_mat.emission_energy_multiplier = 0.35
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.05
	var length := Vector2(x1 - x0, z1 - z0).length()
	var is_x := absf(x1 - x0) >= absf(z1 - z0)
	var mid := Vector3((x0 + x1) * 0.5, 2.04, (z0 + z1) * 0.5)
	var sz := Vector3(length, 1.92, 0.06) if is_x else Vector3(0.06, 1.92, length)
	_make_solid_box(mid, sz, glass_mat, true)


func _build_walls_and_ceilings() -> void:
	var h := 4.25

	# --- OUTER PERIMETER ---
	# North exterior wall (z = -12.0) with sunlit windows in Classroom & Principal's Office!
	_wall_seg(-15.0, -12.0, -13.0, -12.0, h)
	_add_window_wall(-13.0, -12.0, -10.8, -12.0, h)
	_wall_seg(-10.8, -12.0, -7.2, -12.0, h)  # Chalkboard wall
	_add_window_wall(-7.2, -12.0, -5.0, -12.0, h)
	_wall_seg(-5.0, -12.0, 9.6, -12.0, h)    # Library & Reception north walls
	_add_window_wall(9.6, -12.0, 13.4, -12.0, h)  # Principal's sunlit picture window!
	_wall_seg(13.4, -12.0, 15.0, -12.0, h)

	# West exterior wall (x = -15.0) with sunlit windows in Classroom & Cafeteria!
	_wall_seg(-15.0, -12.0, -15.0, -10.2, h)
	_add_window_wall(-15.0, -10.2, -15.0, -5.0, h)
	_wall_seg(-15.0, -5.0, -15.0, 4.8, h)
	_add_window_wall(-15.0, 4.8, -15.0, 10.2, h)
	_wall_seg(-15.0, 10.2, -15.0, 12.0, h)

	# East exterior wall of school interior (x = 15.0, from z = -12 to +3)
	_wall_seg(15.0, -12.0, 15.0, -9.8, h)
	_add_window_wall(15.0, -9.8, 15.0, -5.6, h)
	_wall_seg(15.0, -5.6, 15.0, 3.0, h)

	# Cafeteria south wall (z = 12.0) & East Cafeteria wall (x = -1.0)
	_wall_seg(-15.0, 12.0, -1.0, 12.0, h)
	_wall_seg(-1.0, 3.0, -1.0, 12.0, h)

	# Custodian's Corner south wall (z = 10.0) & East wall (x = 5.0, brick exterior facing Courtyard!)
	_wall_seg(-1.0, 10.0, 5.0, 10.0, h, 0.28, "brick")
	_wall_seg(5.0, 3.0, 5.0, 10.0, h, 0.28, "brick")

	# --- HALLWAY NORTH PARTITION (z = -3.0) with 3 wide doorways ---
	_wall_seg(-15.0, -3.0, -10.4, -3.0, h)
	_wall_seg(-10.4, -3.0, -7.6, -3.0, h - 3.0, 0.26, "wall", 3.0)  # Classroom 101 lintel
	_wall_seg(-7.6, -3.0, -2.2, -3.0, h)
	_wall_seg(-2.2, -3.0, 2.2, -3.0, h - 3.1, 0.26, "wall", 3.1)    # Library archway lintel
	_wall_seg(2.2, -3.0, 4.8, -3.0, h)
	_wall_seg(4.8, -3.0, 7.6, -3.0, h - 3.0, 0.26, "wall", 3.0)     # Reception doorway lintel
	_wall_seg(7.6, -3.0, 15.0, -3.0, h)

	# --- HALLWAY SOUTH PARTITION (z = +3.0) with 3 wide doorways ---
	_wall_seg(-15.0, 3.0, -10.3, 3.0, h)
	_wall_seg(-10.3, 3.0, -6.7, 3.0, h - 3.05, 0.26, "wall", 3.05)   # Cafeteria archway lintel
	_wall_seg(-6.7, 3.0, 0.7, 3.0, h)
	_wall_seg(0.7, 3.0, 3.3, 3.0, h - 3.0, 0.26, "wall", 3.0)        # Custodian doorway lintel
	_wall_seg(3.3, 3.0, 8.2, 3.0, h, 0.28, "brick")                  # Exterior brick facade!
	_wall_seg(8.2, 3.0, 11.8, 3.0, h - 3.1, 0.28, "brick", 3.1)      # Courtyard wide double-door header!
	_wall_seg(11.8, 3.0, 15.0, 3.0, h, 0.28, "brick")

	# --- INTERIOR WING DIVIDERS ---
	_wall_seg(-3.0, -12.0, -3.0, -3.0, h)  # Classroom / Library divider
	_wall_seg(3.0, -12.0, 3.0, -3.0, h)    # Library / Reception divider
	# Glass-paned executive divider between Front Reception & Principal's Office (x = 8.4)
	_wall_seg(8.4, -12.0, 8.4, -7.2, 1.05, 0.22, "wall", 0.0)
	_wall_seg(8.4, -12.0, 8.4, -7.2, 0.09, 0.30, "trim", 1.03)       # Warm oak sill cap!
	_wall_seg(8.4, -12.0, 8.4, -7.2, 1.95, 0.08, "glass", 1.08)
	_wall_seg(8.4, -12.0, 8.4, -7.2, 0.09, 0.30, "trim", 2.98)       # Warm oak top rail!
	_wall_seg(8.4, -12.0, 8.4, -7.2, h - 3.05, 0.22, "wall", 3.05)
	_wall_seg(8.4, -7.2, 8.4, -4.4, h - 3.0, 0.22, "wall", 3.0)      # Wide doorway to Principal's Office!
	_wall_seg(8.4, -4.4, 8.4, -3.0, h, 0.22)

	# --- COURTYARD LOW BRICK GARDEN WALLS (so player stays safely in the sunny yard!) ---
	_wall_seg(5.0, 10.0, 5.0, 13.8, 1.15, 0.34, "brick")
	_wall_seg(5.0, 13.8, 16.4, 13.8, 1.15, 0.34, "brick")
	_wall_seg(16.4, 3.0, 16.4, 13.8, 1.15, 0.34, "brick")
	_wall_seg(15.0, 3.0, 16.4, 3.0, 1.15, 0.34, "brick")

	# --- WARM ACOUSTIC SCHOOL CEILINGS (with collision so SpringArm camera stays cleanly inside!) ---
	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color("#F5EFE4")
	ceil_mat.roughness = 0.88
	# Main Hallway + North Wing ceiling
	_make_solid_box(Vector3(0.0, h + 0.12, -4.5), Vector3(30.6, 0.24, 15.6), ceil_mat, true)
	# Cafeteria + Custodian's Corner ceiling
	_make_solid_box(Vector3(-5.0, h + 0.12, 7.6), Vector3(20.6, 0.24, 9.6), ceil_mat, true)

	# Exposed warm oak ceiling beams across the Main Hallway for architectural richness!
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color("#A87240")
	beam_mat.roughness = 0.48
	for bx in [-12.0, -6.0, 0.0, 6.0, 12.0]:
		_make_solid_box(Vector3(bx, h - 0.14, 0.0), Vector3(0.28, 0.28, 6.0), beam_mat, false)


func _build_room_signs_and_posters() -> void:
	# Overhead wooden room plaques above every doorway!
	var signs := [
		["ROOM 101 • 5TH GRADE", Vector3(-9.0, 3.28, -2.84), 0.0],
		["LIBRARY NOOK", Vector3(0.0, 3.36, -2.84), 0.0],
		["MAIN OFFICE & PRINCIPAL", Vector3(6.2, 3.28, -2.84), 0.0],
		["CAFETERIA", Vector3(-8.5, 3.32, 2.84), PI],
		["CUSTODIAN & LOST-AND-FOUND", Vector3(2.0, 3.28, 2.84), PI],
		["SUNNY COURTYARD", Vector3(10.0, 3.36, 2.84), PI],
	]
	var plaque_mat := StandardMaterial3D.new()
	plaque_mat.albedo_color = Color("#244E58")
	plaque_mat.roughness = 0.38

	for s in signs:
		var holder := Node3D.new()
		holder.position = s[1]
		holder.rotation.y = s[2]
		add_child(holder)

		var board := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.55, 0.36, 0.05)
		board.mesh = bm
		board.material_override = plaque_mat
		holder.add_child(board)

		var lbl := Label3D.new()
		lbl.text = s[0]
		lbl.font_size = 34
		lbl.pixel_size = 0.0044
		lbl.modulate = Color("#FCE9B8")
		lbl.outline_size = 6
		lbl.outline_modulate = Color("#162B32")
		lbl.position = Vector3(0, 0, 0.032)
		holder.add_child(lbl)

	# Framed custom illustrated school posters!
	var posters := [
		["poster_spirit", Vector3(-5.8, 1.85, -2.84), 0.0],
		["poster_science", Vector3(-14.84, 1.85, -3.8), PI * 0.5],
		["poster_reading", Vector3(0.0, 2.10, -11.84), 0.0],
		["poster_cafeteria", Vector3(-1.18, 1.90, 7.6), -PI * 0.5],
		["poster_spirit", Vector3(3.16, 1.85, -7.8), PI * 0.5],
		["poster_science", Vector3(14.84, 1.85, -1.2), -PI * 0.5],
	]
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color("#7A4D28")
	frame_mat.roughness = 0.42

	for p in posters:
		var holder := Node3D.new()
		holder.position = p[1]
		holder.rotation.y = p[2]
		add_child(holder)

		var frame := MeshInstance3D.new()
		var fbox := BoxMesh.new()
		fbox.size = Vector3(0.96, 1.36, 0.04)
		frame.mesh = fbox
		frame.material_override = frame_mat
		holder.add_child(frame)

		var art := MeshInstance3D.new()
		var abox := BoxMesh.new()
		abox.size = Vector3(0.86, 1.26, 0.045)
		art.mesh = abox
		var amat := StandardMaterial3D.new()
		amat.albedo_texture = load("res://assets/textures/%s.png" % p[0])
		amat.roughness = 0.35
		art.material_override = amat
		art.position = Vector3(0, 0, 0.008)
		holder.add_child(art)


func _spawn_prop(prop_id: String, pos: Vector3, rot_deg := 0.0, scale_v := Vector3.ONE, col_size := Vector3.ZERO) -> Node3D:
	if not _prop_cache.has(prop_id):
		_prop_cache[prop_id] = load("res://assets/models/props/%s.glb" % prop_id)
	var scene: PackedScene = _prop_cache[prop_id]
	if scene == null:
		return null
	var inst: Node3D = scene.instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_deg
	inst.scale = scale_v
	add_child(inst)

	if col_size != Vector3.ZERO:
		var sb := StaticBody3D.new()
		sb.position = pos + Vector3(0, col_size.y * 0.5, 0)
		sb.rotation_degrees.y = rot_deg
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = col_size
		cs.shape = box
		sb.add_child(cs)
		add_child(sb)
	return inst


func _place_props() -> void:
	# ================= MAIN HALLWAY =================
	# Banks of classic teal lockers (front faces +Y in Blender -> -Z in Godot; rot 180 faces +Z into hall)
	_spawn_prop("locker_bank", Vector3(-13.6, 0, -2.62), 180.0, Vector3.ONE, Vector3(1.5, 1.9, 0.48))
	_spawn_prop("locker_bank", Vector3(-12.0, 0, -2.62), 180.0, Vector3.ONE, Vector3(1.5, 1.9, 0.48))
	_spawn_prop("locker_bank", Vector3(-4.2, 0, -2.62), 180.0, Vector3.ONE, Vector3(1.5, 1.9, 0.48))
	# Personal Storage Locker #104 interactive marker right in front of locker bank (-4.2, 0, -2.62)!
	storage_locker = StorageLockerScript.new()
	add_child(storage_locker)
	storage_locker.setup(Vector3(-4.2, 0.0, -2.25))
	_spawn_prop("locker_bank", Vector3(9.8, 0, -2.62), 180.0, Vector3.ONE, Vector3(1.5, 1.9, 0.48))
	_spawn_prop("locker_bank", Vector3(11.4, 0, -2.62), 180.0, Vector3.ONE, Vector3(1.5, 1.9, 0.48))
	_spawn_prop("locker_bank", Vector3(13.0, 0, -2.62), 180.0, Vector3.ONE, Vector3(1.5, 1.9, 0.48))

	_spawn_prop("locker_bank", Vector3(-13.5, 0, 2.62), 0.0, Vector3.ONE, Vector3(1.5, 1.9, 0.48))
	_spawn_prop("locker_bank", Vector3(-11.9, 0, 2.62), 0.0, Vector3.ONE, Vector3(1.5, 1.9, 0.48))
	_spawn_prop("locker_bank", Vector3(-2.6, 0, 2.62), 0.0, Vector3.ONE, Vector3(1.5, 1.9, 0.48))
	_spawn_prop("locker_bank", Vector3(-1.0, 0, 2.62), 0.0, Vector3.ONE, Vector3(1.5, 1.9, 0.48))

	# Iconic Trophy Display Case + Bulletin Boards + Drinking Fountain
	_spawn_prop("trophy_case", Vector3(3.5, 0, -2.58), 180.0, Vector3.ONE, Vector3(2.1, 2.0, 0.54))
	_spawn_prop("bulletin_board", Vector3(5.6, 0, 2.84), 0.0)
	_spawn_prop("bulletin_board", Vector3(-14.84, 0, 0.0), -90.0)
	_spawn_prop("water_fountain", Vector3(-5.2, 0, 2.84), 0.0, Vector3.ONE, Vector3(0.56, 1.1, 0.45))
	_spawn_prop("wall_clock", Vector3(0.0, 2.92, 2.86), 0.0)

	# Potted plants welcoming doorways
	_spawn_prop("potted_plant", Vector3(7.6, 0, 2.35), 0.0, Vector3.ONE, Vector3(0.5, 1.3, 0.5))
	_spawn_prop("potted_plant", Vector3(12.4, 0, 2.35), 40.0, Vector3.ONE, Vector3(0.5, 1.3, 0.5))
	_spawn_prop("potted_plant", Vector3(-2.6, 0, -2.35), 25.0, Vector3.ONE, Vector3(0.5, 1.3, 0.5))
	_spawn_prop("potted_plant", Vector3(8.0, 0, -2.35), 75.0, Vector3.ONE, Vector3(0.5, 1.3, 0.5))

	# Architectural ceiling pendant lamps down the hallway & rooms
	for lx in [-10.0, -3.0, 4.0, 11.0]:
		_spawn_prop("ceiling_light", Vector3(lx, 4.22, 0.0))
	_spawn_prop("ceiling_light", Vector3(-9.0, 4.22, -7.5))
	_spawn_prop("ceiling_light", Vector3(0.0, 4.22, -7.5))
	_spawn_prop("ceiling_light", Vector3(11.6, 4.22, -7.5))
	_spawn_prop("ceiling_light", Vector3(-8.2, 4.22, 7.5))

	# ================= CLASSROOM 101 =================
	_spawn_prop("chalkboard", Vector3(-9.0, 0, -11.84), 180.0)
	_spawn_prop("teacher_desk", Vector3(-9.2, 0, -10.85), 0.0, Vector3.ONE, Vector3(1.65, 0.85, 0.85))
	_spawn_prop("wall_clock", Vector3(-5.0, 2.75, -11.84), 180.0)
	_spawn_prop("bookshelf", Vector3(-14.65, 0, -10.8), -90.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("bookshelf", Vector3(-3.35, 0, -9.8), 90.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("potted_plant", Vector3(-4.0, 0, -11.2), 15.0, Vector3.ONE, Vector3(0.5, 1.3, 0.5))
	# 6 Student desks in neat rows with wide center walking aisles for Leo & Maya!
	var desk_spots := [
		Vector3(-13.1, 0, -7.2), Vector3(-10.1, 0, -7.2), Vector3(-5.1, 0, -7.2),
		Vector3(-13.1, 0, -4.9), Vector3(-10.1, 0, -4.9), Vector3(-5.1, 0, -4.9),
	]
	for dp in desk_spots:
		_spawn_prop("student_desk_chair", dp, 0.0, Vector3.ONE, Vector3(0.78, 0.8, 0.88))

	# ================= LIBRARY NOOK =================
	_spawn_prop("bookshelf", Vector3(-2.68, 0, -5.6), -90.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("bookshelf", Vector3(-2.68, 0, -8.0), -90.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("bookshelf", Vector3(-2.68, 0, -10.4), -90.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("bookshelf", Vector3(2.68, 0, -5.6), 90.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("bookshelf", Vector3(2.68, 0, -8.0), 90.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("bookshelf", Vector3(2.68, 0, -10.4), 90.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("bookshelf", Vector3(-1.1, 0, -11.68), 180.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("bookshelf", Vector3(1.1, 0, -11.68), 180.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("beanbag_chair", Vector3(-1.3, 0, -10.2), 145.0, Vector3.ONE, Vector3(0.8, 0.6, 0.8))
	_spawn_prop("beanbag_chair", Vector3(1.2, 0, -10.4), -135.0, Vector3.ONE, Vector3(0.8, 0.6, 0.8))

	# ================= FRONT RECEPTION & PRINCIPAL'S OFFICE =================
	_spawn_prop("reception_desk", Vector3(5.8, 0, -7.8), 180.0, Vector3.ONE, Vector3(2.2, 1.0, 0.85))
	_spawn_prop("office_chair", Vector3(5.8, 0, -8.9), 180.0, Vector3.ONE, Vector3(0.55, 1.0, 0.55))
	_spawn_prop("filing_cabinet", Vector3(3.6, 0, -11.3), 180.0, Vector3.ONE, Vector3(0.55, 1.3, 0.65))
	_spawn_prop("filing_cabinet", Vector3(4.3, 0, -11.3), 180.0, Vector3.ONE, Vector3(0.55, 1.3, 0.65))
	_spawn_prop("potted_plant", Vector3(3.6, 0, -4.0), 0.0, Vector3.ONE, Vector3(0.5, 1.3, 0.5))

	# Principal Vance's Executive Suite!
	_spawn_prop("office_desk", Vector3(11.6, 0, -10.1), 180.0, Vector3.ONE, Vector3(2.0, 0.85, 1.0))
	_spawn_prop("office_chair", Vector3(11.6, 0, -11.1), 180.0, Vector3.ONE, Vector3(0.6, 1.1, 0.6))
	_spawn_prop("bookshelf", Vector3(14.65, 0, -10.6), 90.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))
	_spawn_prop("filing_cabinet", Vector3(9.1, 0, -11.3), 180.0, Vector3.ONE, Vector3(0.55, 1.3, 0.65))
	_spawn_prop("potted_plant", Vector3(14.1, 0, -4.2), 30.0, Vector3.ONE, Vector3(0.5, 1.3, 0.5))

	# Velvet Trophy Pedestal inside Principal Vance's Office displaying the actual 3D Golden Trophy!!
	var ped_mat := StandardMaterial3D.new()
	ped_mat.albedo_color = Color("#4E2216")
	ped_mat.roughness = 0.28
	_make_solid_box(Vector3(13.8, 0.55, -7.8), Vector3(0.62, 1.10, 0.62), ped_mat, true)
	var trophy_scene: PackedScene = load("res://assets/models/items/school_trophy.glb")
	if trophy_scene != null:
		_office_trophy_prop = trophy_scene.instantiate()
		_office_trophy_prop.position = Vector3(13.8, 1.44, -7.8)
		_office_trophy_prop.scale = Vector3(1.55, 1.55, 1.55)
		add_child(_office_trophy_prop)
		var tlight := OmniLight3D.new()
		tlight.position = Vector3(13.8, 2.05, -7.8)
		tlight.light_color = Color("#FFE078")
		tlight.light_energy = 1.6
		tlight.omni_range = 3.2
		add_child(tlight)

	# ================= CAFETERIA =================
	_spawn_prop("serving_counter", Vector3(-11.5, 0, 10.7), 0.0, Vector3.ONE, Vector3(3.9, 1.0, 1.0))
	_spawn_prop("cafeteria_table", Vector3(-11.4, 0, 6.2), 0.0, Vector3.ONE, Vector3(2.6, 0.78, 1.7))
	_spawn_prop("cafeteria_table", Vector3(-4.2, 0, 6.2), 0.0, Vector3.ONE, Vector3(2.6, 0.78, 1.7))
	_spawn_prop("cafeteria_table", Vector3(-4.2, 0, 9.6), 0.0, Vector3.ONE, Vector3(2.6, 0.78, 1.7))
	_spawn_prop("potted_plant", Vector3(-14.1, 0, 3.8), 20.0, Vector3.ONE, Vector3(0.5, 1.3, 0.5))

	# ================= CUSTODIAN'S CORNER =================
	_spawn_prop("janitor_cart", Vector3(3.6, 0, 8.4), -30.0, Vector3.ONE, Vector3(0.65, 1.1, 0.6))
	_spawn_prop("lost_found_bin", Vector3(0.4, 0, 8.6), 15.0, Vector3.ONE, Vector3(0.95, 0.8, 0.62))
	_spawn_prop("filing_cabinet", Vector3(4.3, 0, 5.0), 90.0, Vector3.ONE, Vector3(0.62, 1.3, 0.55))
	_spawn_prop("bookshelf", Vector3(-0.62, 0, 5.5), -90.0, Vector3.ONE, Vector3(1.4, 1.9, 0.42))

	# ================= SUNNY COURTYARD =================
	_spawn_prop("picnic_bench", Vector3(7.6, 0, 10.6), 12.0, Vector3.ONE, Vector3(2.1, 0.78, 1.6))
	_spawn_prop("basketball_hoop", Vector3(14.5, 0, 10.8), 45.0, Vector3.ONE, Vector3(0.9, 3.2, 0.9))
	# Lush stylized sunlit courtyard trees!
	_spawn_prop("courtyard_tree", Vector3(15.6, 0, 5.0), 15.0, Vector3(1.15, 1.15, 1.15))
	_spawn_prop("courtyard_tree", Vector3(17.8, 0, 12.8), 75.0, Vector3(1.25, 1.25, 1.25))
	_spawn_prop("courtyard_tree", Vector3(7.0, 0, 15.6), 130.0, Vector3(1.2, 1.2, 1.2))
	_spawn_prop("courtyard_tree", Vector3(12.8, 0, 15.8), 210.0, Vector3(1.1, 1.1, 1.1))
	_spawn_prop("courtyard_tree", Vector3(-18.5, 0, -8.5), 40.0, Vector3(1.3, 1.3, 1.3))
	_spawn_prop("courtyard_tree", Vector3(18.5, 0, -8.2), 95.0, Vector3(1.25, 1.25, 1.25))


func _spawn_dust_motes() -> void:
	## Subtle golden floating dust motes catching warm morning light in the hallway & courtyard!
	var gp := GPUParticles3D.new()
	gp.amount = 36 if OS.has_feature("web") else 110
	gp.lifetime = 6.5
	gp.position = Vector3(1.0, 1.9, 2.0)

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(14.0, 1.5, 8.5)
	pmat.gravity = Vector3(0.0, 0.04, 0.0)
	pmat.initial_velocity_min = 0.04
	pmat.initial_velocity_max = 0.14
	pmat.direction = Vector3(0.5, 0.3, 0.2)
	pmat.scale_min = 0.4
	pmat.scale_max = 1.0
	pmat.color = Color(1.0, 0.94, 0.76, 0.45)
	gp.process_material = pmat

	var mesh := SphereMesh.new()
	mesh.radius = 0.022
	mesh.height = 0.044
	mesh.radial_segments = 6
	mesh.rings = 4
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(1.0, 0.95, 0.80, 0.55)
	mmat.emission_enabled = true
	mmat.emission = Color("#FFE8A6")
	mmat.emission_energy_multiplier = 0.85
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mmat
	gp.draw_pass_1 = mesh
	add_child(gp)


func _spawn_npcs(player_ref: Node3D) -> void:
	for npc_id in GameData.NPCS.keys():
		var npc := NpcController.new()
		npc.setup(npc_id, player_ref)
		add_child(npc)
		npcs.append(npc)


func _process(delta: float) -> void:
	if _office_trophy_prop != null and _office_trophy_prop.visible:
		_office_trophy_prop.rotation.y += delta * 0.65
	if _sun_light != null:
		var clk: Node = get_node_or_null("/root/SchoolClock")
		if clk != null and clk.has_method("get_day_progress"):
			var p: float = float(clk.call("get_day_progress"))  # 0.0 (8 AM) -> 0.5 (Noon) -> 1.0 (4 PM)
			var pitch_deg: float = -34.0 - sin(p * PI) * 26.0
			var yaw_deg: float = lerpf(58.0, -48.0, p)
			_sun_light.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
			# Crisp golden morning -> warm bright midday -> rich honey late-afternoon!
			var morning_col := Color("#FFE8C2")
			var noon_col := Color("#FFF7E8")
			var afternoon_col := Color("#FFD49E")
			var col: Color = morning_col.lerp(noon_col, minf(p * 2.0, 1.0)) if p < 0.5 else noon_col.lerp(afternoon_col, (p - 0.5) * 2.0)
			_sun_light.light_color = col
			_sun_light.light_energy = 1.90 + sin(p * PI) * 0.35

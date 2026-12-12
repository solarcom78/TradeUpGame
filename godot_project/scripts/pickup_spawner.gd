extends Node3D
class_name PickupSpawner
## Spawns initial and periodically replenished Tier 1–3 collectible items across 16 curated,
## obstacle-free locations in Sunnybrook Elementary aligned precisely to school_builder.gd furniture.

signal item_spawned(item_id: String, room_name: String)

const SPAWN_INTERVAL: float = 26.0
const MAX_ACTIVE_PICKUPS: int = 10
const INITIAL_SPAWN_COUNT: int = 10
const MIN_PLAYER_DIST: float = 4.0

const TIER_1_ITEMS: Array[String] = [
	"red_paperclip",
	"neon_eraser",
	"origami_crane",
	"friendship_bracelet",
	"pudding_cup",
]

const TIER_2_ITEMS: Array[String] = [
	"prism_markers",
	"marble_bag",
	"gold_star_roll",
	"coffee_mug",
	"cinnamon_roll",
	"vip_hall_pass",
]

const TIER_3_ITEMS: Array[String] = [
	"desk_plant",
	"foil_dino_card",
	"solar_calculator",
	"deluxe_yoyo",
	"first_aid_tin",
	"signed_kickball",
	"star_map",
	"stamp_kit",
]

const PICKUP_PLACEMENTS: Array[Dictionary] = [
	# 1. Main Hallway — along north wall right down the player's opening sightline (clear of Locker #104 at x=-4.2)
	{
		"item_id": "origami_crane",
		"pos": Vector3(-5.8, 0.02, -1.95),
		"room": "Main Hallway",
		"location": "Main Hallway North Wall",
	},
	# 2. Classroom 101 — front-right student desk top (desk at -5.1, 0, -4.9; tabletop y=0.72, z=-5.0)
	{
		"item_id": "neon_eraser",
		"pos": Vector3(-5.1, 0.74, -5.00),
		"room": "Classroom 101",
		"location": "Classroom 101 Front Desk",
	},
	# 3. Classroom 101 — sunlit west window student desk (desk at -13.1, 0, -7.2; tabletop y=0.72, z=-7.3)
	{
		"item_id": "prism_markers",
		"pos": Vector3(-13.1, 0.74, -7.30),
		"room": "Classroom 101",
		"location": "Classroom 101 Window Desk",
	},
	# 4. Library Nook — centered on the cozy woven reading rug between the two coral beanbags
	{
		"item_id": "friendship_bracelet",
		"pos": Vector3(0.0, 0.03, -9.85),
		"room": "Library Nook",
		"location": "Library Reading Rug",
	},
	# 5. Front Reception — open left ledge of the raised cream reception counter (desk at 5.8, 0, -7.8; ledge y=1.12)
	{
		"item_id": "coffee_mug",
		"pos": Vector3(5.15, 1.13, -7.52),
		"room": "Front Reception",
		"location": "Front Reception Counter",
	},
	# 6. Principal's Office — visitor-side right corner of the mahogany executive desk (desk at 11.6, 0, -10.1; top y=0.80)
	{
		"item_id": "vip_hall_pass",
		"pos": Vector3(12.25, 0.82, -9.82),
		"room": "Principal's Office",
		"location": "Principal's Office Desk",
	},
	# 7. Cafeteria — clean center of the west lunch table (table at -11.4, 0, 6.2; top y=0.764)
	{
		"item_id": "pudding_cup",
		"pos": Vector3(-11.4, 0.78, 6.15),
		"room": "Cafeteria",
		"location": "Cafeteria West Table",
	},
	# 8. Cafeteria — clean center of the south-east lunch table (table at -4.2, 0, 9.6; top y=0.764)
	{
		"item_id": "cinnamon_roll",
		"pos": Vector3(-4.2, 0.78, 9.55),
		"room": "Cafeteria",
		"location": "Cafeteria South Table",
	},
	# 9. Custodian's Corner — right in front of the Lost & Found bin (bin at 0.4, 0, 8.6)
	{
		"item_id": "gold_star_roll",
		"pos": Vector3(0.45, 0.02, 7.65),
		"room": "Custodian's Corner",
		"location": "Lost & Found Bin",
	},
	# 10. Sunny Courtyard — sunlit cedar picnic table top (bench at 7.6, 0, 10.6; top y=0.763)
	{
		"item_id": "marble_bag",
		"pos": Vector3(7.6, 0.78, 10.60),
		"room": "Sunny Courtyard",
		"location": "Courtyard Picnic Table",
	},
	# 11. Classroom 101 — center student desk top (desk at -10.1, 0, -7.2; tabletop y=0.72, z=-7.3)
	{
		"item_id": "origami_crane",
		"pos": Vector3(-10.1, 0.74, -7.30),
		"room": "Classroom 101",
		"location": "Classroom 101 Center Desk",
	},
	# 12. Cafeteria — north-east lunch table top (table at -4.2, 0, 6.2; top y=0.764)
	{
		"item_id": "pudding_cup",
		"pos": Vector3(-4.2, 0.78, 6.15),
		"room": "Cafeteria",
		"location": "Cafeteria North-East Table",
	},
	# 13. Main Hallway — in front of the east north teal lockers (locker bank at 11.4, 0, -2.62)
	{
		"item_id": "red_paperclip",
		"pos": Vector3(11.4, 0.02, -1.95),
		"room": "Main Hallway",
		"location": "East Hallway Lockers",
	},
	# 14. Main Hallway — in front of the south teal lockers (locker bank at -2.6, 0, 2.62)
	{
		"item_id": "neon_eraser",
		"pos": Vector3(-2.6, 0.02, 1.95),
		"room": "Main Hallway",
		"location": "South Hallway Lockers",
	},
	# 15. Library Nook — sunny east side of the woven reading rug beside the bookshelves
	{
		"item_id": "star_map",
		"pos": Vector3(1.35, 0.03, -6.55),
		"room": "Library Nook",
		"location": "Library East Reading Corner",
	},
	# 16. Sunny Courtyard — open sandstone patio near the basketball court (hoop at 14.5, 0, 10.8)
	{
		"item_id": "marble_bag",
		"pos": Vector3(13.0, 0.02, 9.20),
		"room": "Sunny Courtyard",
		"location": "Courtyard Basketball Edge",
	},
]

var pickups: Array[WorldPickup] = []
var _spot_pickups: Dictionary = {}  # int spot_index -> WorldPickup
var _player_ref: Node3D = null
var _spawn_timer: float = 0.0
var _spawn_serial: int = 0


func set_player_ref(p: Node3D) -> void:
	_player_ref = p


func get_active_pickups() -> Array[WorldPickup]:
	_prune_collected()
	return pickups.duplicate()


func spawn_all() -> void:
	_clear_existing()
	_spawn_timer = 0.0
	var count: int = mini(INITIAL_SPAWN_COUNT, PICKUP_PLACEMENTS.size())
	for idx in range(count):
		var spec: Dictionary = PICKUP_PLACEMENTS[idx]
		var item_id: String = str(spec["item_id"])
		_spawn_at_spot(idx, item_id, false)


func reset_pickups() -> void:
	_clear_existing()
	_spawn_timer = 0.0
	spawn_all()


func _process(delta: float) -> void:
	_spawn_timer += delta
	if _spawn_timer < SPAWN_INTERVAL:
		return
	_spawn_timer = 0.0

	_prune_collected()
	if pickups.size() >= MAX_ACTIVE_PICKUPS:
		return
	_try_spawn_periodic_pickup()


func _try_spawn_periodic_pickup() -> void:
	var far_spots: Array[int] = []
	var all_open_spots: Array[int] = []

	var has_player: bool = _player_ref != null and is_instance_valid(_player_ref)
	var player_flat: Vector2 = Vector2.ZERO
	if has_player:
		player_flat = Vector2(_player_ref.global_position.x, _player_ref.global_position.z)

	for idx in range(PICKUP_PLACEMENTS.size()):
		if _spot_pickups.has(idx):
			continue
		all_open_spots.append(idx)
		if has_player:
			var spot_pos: Vector3 = PICKUP_PLACEMENTS[idx]["pos"]
			var spot_flat := Vector2(spot_pos.x, spot_pos.z)
			if spot_flat.distance_to(player_flat) >= MIN_PLAYER_DIST:
				far_spots.append(idx)

	var candidate_spots: Array[int] = far_spots if not far_spots.is_empty() else all_open_spots
	if candidate_spots.is_empty():
		return

	var chosen_idx: int = candidate_spots[randi() % candidate_spots.size()]
	var chosen_item: String = _pick_weighted_item_id()
	if chosen_item.is_empty():
		return

	var spawned: WorldPickup = _spawn_at_spot(chosen_idx, chosen_item, true)
	if spawned != null:
		var room_name: String = str(PICKUP_PLACEMENTS[chosen_idx]["room"])
		item_spawned.emit(chosen_item, room_name)


func _spawn_at_spot(spot_idx: int, item_id: String, animate_pop: bool) -> WorldPickup:
	if spot_idx < 0 or spot_idx >= PICKUP_PLACEMENTS.size():
		return null
	if not GameData.ITEMS.has(item_id):
		return null

	var spec: Dictionary = PICKUP_PLACEMENTS[spot_idx]
	var world_pos: Vector3 = spec["pos"]
	_spawn_serial += 1

	var pickup := WorldPickup.new()
	pickup.name = "Pickup_%s_%d" % [item_id, _spawn_serial]
	add_child(pickup)
	pickup.setup(item_id, world_pos)

	if animate_pop:
		pickup.scale = Vector3(0.05, 0.05, 0.05)
		var tw: Tween = create_tween()
		tw.set_trans(Tween.TRANS_BACK)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(pickup, "scale", Vector3.ONE, 0.55)

	pickups.append(pickup)
	_spot_pickups[spot_idx] = pickup
	return pickup


func _pick_weighted_item_id() -> String:
	var active_ids: Dictionary = {}
	for wp in pickups:
		if is_instance_valid(wp) and not wp.is_collected:
			active_ids[wp.item_id] = true

	var roll: float = randf()
	var pool: Array[String]
	if roll < 0.46:
		pool = TIER_1_ITEMS
	elif roll < 0.84:
		pool = TIER_2_ITEMS
	else:
		pool = TIER_3_ITEMS

	var fresh: Array[String] = []
	var valid_all: Array[String] = []
	for id: String in pool:
		if not GameData.ITEMS.has(id):
			continue
		valid_all.append(id)
		if not active_ids.has(id):
			fresh.append(id)

	var source: Array[String] = fresh if not fresh.is_empty() else valid_all
	if source.is_empty():
		return ""
	return source[randi() % source.size()]


func _prune_collected() -> void:
	var live: Array[WorldPickup] = []
	for wp in pickups:
		if wp != null and is_instance_valid(wp) and not wp.is_collected:
			live.append(wp)
	pickups = live

	var stale_keys: Array[int] = []
	for spot_key in _spot_pickups.keys():
		var idx: int = int(spot_key)
		var wp_v: Variant = _spot_pickups[spot_key]
		if wp_v == null or not is_instance_valid(wp_v):
			stale_keys.append(idx)
		elif wp_v is WorldPickup and (wp_v as WorldPickup).is_collected:
			stale_keys.append(idx)
	for k in stale_keys:
		_spot_pickups.erase(k)


func _clear_existing() -> void:
	for child: Node in get_children():
		if child is WorldPickup:
			var wp: WorldPickup = child as WorldPickup
			wp.is_collected = true
			if wp.is_in_group("world_pickups"):
				wp.remove_from_group("world_pickups")
			wp.queue_free()
	pickups.clear()
	_spot_pickups.clear()

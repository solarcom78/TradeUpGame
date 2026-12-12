extends Node3D
class_name PickupSpawner
## Spawns 10 thoughtfully placed Tier 1 & Tier 2 collectible items across every playable area
## of Sunnybrook Elementary, aligned precisely to school_builder.gd furniture heights so
## every treasure hovers cleanly in view with zero clipping.

const PICKUP_PLACEMENTS: Array[Dictionary] = [
	# 1. Main Hallway — in front of the north teal lockers right down the player's opening sightline
	{
		"item_id": "origami_crane",
		"pos": Vector3(-4.2, 0.02, -1.95),
		"location": "Main Hallway Lockers",
	},
	# 2. Classroom 101 — front-right student desk top (desk at -5.1, 0, -4.9; tabletop y=0.72, z=-5.0)
	{
		"item_id": "neon_eraser",
		"pos": Vector3(-5.1, 0.74, -5.00),
		"location": "Classroom 101 Front Desk",
	},
	# 3. Classroom 101 — sunlit west window student desk (desk at -13.1, 0, -7.2; tabletop y=0.72, z=-7.3)
	{
		"item_id": "prism_markers",
		"pos": Vector3(-13.1, 0.74, -7.30),
		"location": "Classroom 101 Window Desk",
	},
	# 4. Library Nook — centered on the cozy woven reading rug between the two coral beanbags
	{
		"item_id": "friendship_bracelet",
		"pos": Vector3(0.0, 0.03, -9.85),
		"location": "Library Reading Rug",
	},
	# 5. Front Reception — open left ledge of the raised cream reception counter (desk at 5.8, 0, -7.8; ledge y=1.12)
	{
		"item_id": "coffee_mug",
		"pos": Vector3(5.15, 1.13, -7.52),
		"location": "Front Reception Counter",
	},
	# 6. Principal's Office — visitor-side right corner of the mahogany executive desk (desk at 11.6, 0, -10.1; top y=0.80)
	{
		"item_id": "vip_hall_pass",
		"pos": Vector3(12.25, 0.82, -9.82),
		"location": "Principal's Office Desk",
	},
	# 7. Cafeteria — clean center of the west lunch table (table at -11.4, 0, 6.2; top y=0.764)
	{
		"item_id": "pudding_cup",
		"pos": Vector3(-11.4, 0.78, 6.15),
		"location": "Cafeteria West Table",
	},
	# 8. Cafeteria — clean center of the south-east lunch table (table at -4.2, 0, 9.6; top y=0.764)
	{
		"item_id": "cinnamon_roll",
		"pos": Vector3(-4.2, 0.78, 9.55),
		"location": "Cafeteria South Table",
	},
	# 9. Custodian's Corner — right in front of the Lost & Found bin (bin at 0.4, 0, 8.6)
	{
		"item_id": "gold_star_roll",
		"pos": Vector3(0.45, 0.02, 7.65),
		"location": "Lost & Found Bin",
	},
	# 10. Sunny Courtyard — sunlit cedar picnic table top (bench at 7.6, 0, 10.6; top y=0.763)
	{
		"item_id": "marble_bag",
		"pos": Vector3(7.6, 0.78, 10.60),
		"location": "Courtyard Picnic Table",
	},
]

var pickups: Array[WorldPickup] = []


func spawn_all() -> void:
	_clear_existing()
	for spec: Dictionary in PICKUP_PLACEMENTS:
		var item_id: String = str(spec["item_id"])
		var world_pos: Vector3 = spec["pos"]
		var pickup := WorldPickup.new()
		pickup.name = "Pickup_%s" % item_id
		add_child(pickup)
		pickup.setup(item_id, world_pos)
		pickups.append(pickup)


func reset_pickups() -> void:
	_clear_existing()
	spawn_all()


func _clear_existing() -> void:
	for child: Node in get_children():
		if child is WorldPickup:
			var wp: WorldPickup = child as WorldPickup
			wp.is_collected = true
			if wp.is_in_group("world_pickups"):
				wp.remove_from_group("world_pickups")
			wp.queue_free()
	pickups.clear()

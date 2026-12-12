extends RefCounted
class_name SchoolNav
## Obstacle-free 3D waypoint graph and Dijkstra pathfinder for Sunnybrook Elementary.
## Guarantees NPCs navigate smoothly through doorways and aisles without clipping walls or furniture.

static var _initialized: bool = false
static var _ids: Array[String] = []
static var _positions: Array[Vector3] = []
static var _node_rooms: Array[Array] = []  # Array of Array[String]
static var _is_door: Array[bool] = []
static var _adj: Array[Array] = []  # Array of Array[int]
static var _id_to_idx: Dictionary = {}


static func _ensure_init() -> void:
	if _initialized:
		return
	_initialized = true
	_ids.clear()
	_positions.clear()
	_node_rooms.clear()
	_is_door.clear()
	_adj.clear()
	_id_to_idx.clear()

	# ================= MAIN HALLWAY SPINE =================
	_add_node("h_west", Vector3(-12.5, 0.0, 0.0), ["Main Hallway"], false)
	_add_node("h_class", Vector3(-9.0, 0.0, 0.0), ["Main Hallway"], false)
	_add_node("h_mid_w", Vector3(-4.5, 0.0, 0.35), ["Main Hallway"], false)
	_add_node("h_lib", Vector3(0.0, 0.0, 0.0), ["Main Hallway"], false)
	_add_node("h_cust", Vector3(2.0, 0.0, 0.35), ["Main Hallway"], false)
	_add_node("h_trophy", Vector3(3.5, 0.0, -1.1), ["Main Hallway"], false)
	_add_node("h_recep", Vector3(6.2, 0.0, 0.0), ["Main Hallway"], false)
	_add_node("h_court", Vector3(10.0, 0.0, 0.35), ["Main Hallway"], false)
	_add_node("h_east", Vector3(12.5, 0.0, 0.0), ["Main Hallway"], false)

	# ================= CLASSROOM 101 =================
	_add_node("d_class", Vector3(-9.0, 0.0, -3.0), ["Main Hallway", "Classroom 101"], true)
	_add_node("c_aisle_s", Vector3(-7.6, 0.0, -5.8), ["Classroom 101"], false)
	_add_node("c_aisle_n", Vector3(-7.6, 0.0, -8.5), ["Classroom 101"], false)
	_add_node("c_front", Vector3(-9.2, 0.0, -9.3), ["Classroom 101"], false)
	_add_node("c_west", Vector3(-11.6, 0.0, -8.6), ["Classroom 101"], false)

	# ================= LIBRARY NOOK =================
	_add_node("d_lib", Vector3(0.0, 0.0, -3.0), ["Main Hallway", "Library Nook"], true)
	_add_node("l_center", Vector3(0.0, 0.0, -6.2), ["Library Nook"], false)
	_add_node("l_west", Vector3(-1.2, 0.0, -8.0), ["Library Nook"], false)
	_add_node("l_east", Vector3(1.2, 0.0, -8.2), ["Library Nook"], false)

	# ================= FRONT RECEPTION =================
	_add_node("d_recep", Vector3(6.2, 0.0, -3.0), ["Main Hallway", "Front Reception"], true)
	_add_node("r_center", Vector3(5.8, 0.0, -5.6), ["Front Reception"], false)
	_add_node("r_west", Vector3(4.8, 0.0, -6.3), ["Front Reception"], false)

	# ================= PRINCIPAL'S OFFICE =================
	_add_node("d_office", Vector3(8.4, 0.0, -5.8), ["Front Reception", "Principal's Office"], true)
	_add_node("o_center", Vector3(10.6, 0.0, -6.5), ["Principal's Office"], false)
	_add_node("o_desk", Vector3(11.4, 0.0, -8.2), ["Principal's Office"], false)
	_add_node("o_south", Vector3(11.8, 0.0, -5.2), ["Principal's Office"], false)

	# ================= CAFETERIA =================
	_add_node("d_cafe", Vector3(-8.5, 0.0, 3.0), ["Main Hallway", "Cafeteria"], true)
	_add_node("cf_north", Vector3(-8.0, 0.0, 5.5), ["Cafeteria"], false)
	_add_node("cf_center", Vector3(-8.0, 0.0, 8.2), ["Cafeteria"], false)
	_add_node("cf_counter", Vector3(-10.8, 0.0, 8.8), ["Cafeteria"], false)

	# ================= CUSTODIAN'S CORNER =================
	_add_node("d_cust", Vector3(2.0, 0.0, 3.0), ["Main Hallway", "Custodian's Corner"], true)
	_add_node("cu_mid", Vector3(2.0, 0.0, 5.0), ["Custodian's Corner"], false)
	_add_node("cu_center", Vector3(2.0, 0.0, 6.4), ["Custodian's Corner"], false)

	# ================= SUNNY COURTYARD =================
	_add_node("d_court", Vector3(10.0, 0.0, 3.0), ["Main Hallway", "Sunny Courtyard"], true)
	_add_node("cy_north", Vector3(10.0, 0.0, 6.2), ["Sunny Courtyard"], false)
	_add_node("cy_east", Vector3(11.8, 0.0, 6.6), ["Sunny Courtyard"], false)
	_add_node("cy_west", Vector3(8.6, 0.0, 7.2), ["Sunny Courtyard"], false)
	_add_node("cy_south", Vector3(11.0, 0.0, 10.2), ["Sunny Courtyard"], false)

	# ================= EDGES =================
	# Main Hallway spine
	_connect("h_west", "h_class")
	_connect("h_class", "h_mid_w")
	_connect("h_mid_w", "h_lib")
	_connect("h_lib", "h_cust")
	_connect("h_cust", "h_recep")
	_connect("h_cust", "h_trophy")
	_connect("h_trophy", "h_recep")
	_connect("h_recep", "h_court")
	_connect("h_court", "h_east")

	# Classroom 101
	_connect("h_class", "d_class")
	_connect("d_class", "c_aisle_s")
	_connect("c_aisle_s", "c_aisle_n")
	_connect("c_aisle_n", "c_front")
	_connect("c_aisle_n", "c_west")
	_connect("c_front", "c_west")

	# Library Nook
	_connect("h_lib", "d_lib")
	_connect("d_lib", "l_center")
	_connect("l_center", "l_west")
	_connect("l_center", "l_east")
	_connect("l_west", "l_east")

	# Front Reception & Principal's Office
	_connect("h_recep", "d_recep")
	_connect("d_recep", "r_center")
	_connect("r_center", "r_west")
	_connect("r_center", "d_office")
	_connect("d_office", "o_center")
	_connect("o_center", "o_desk")
	_connect("o_center", "o_south")

	# Cafeteria
	_connect("h_class", "d_cafe")
	_connect("d_cafe", "cf_north")
	_connect("cf_north", "cf_center")
	_connect("cf_center", "cf_counter")

	# Custodian's Corner
	_connect("h_cust", "d_cust")
	_connect("d_cust", "cu_mid")
	_connect("cu_mid", "cu_center")

	# Sunny Courtyard
	_connect("h_court", "d_court")
	_connect("d_court", "cy_north")
	_connect("cy_north", "cy_east")
	_connect("cy_north", "cy_west")
	_connect("cy_north", "cy_south")
	_connect("cy_east", "cy_south")
	_connect("cy_west", "cy_south")


static func _add_node(id: String, pos: Vector3, rooms: Array[String], is_door: bool) -> void:
	var idx: int = _ids.size()
	_id_to_idx[id] = idx
	_ids.append(id)
	_positions.append(pos)
	_node_rooms.append(rooms)
	_is_door.append(is_door)
	var empty_neighbors: Array[int] = []
	_adj.append(empty_neighbors)


static func _connect(id_a: String, id_b: String) -> void:
	if not _id_to_idx.has(id_a) or not _id_to_idx.has(id_b):
		return
	var a: int = int(_id_to_idx[id_a])
	var b: int = int(_id_to_idx[id_b])
	var adj_a: Array = _adj[a]
	var adj_b: Array = _adj[b]
	if not (b in adj_a):
		adj_a.append(b)
	if not (a in adj_b):
		adj_b.append(a)


static func get_room_for_pos(pos: Vector3) -> String:
	if pos.z < -3.0:
		if pos.x < -3.0:
			return "Classroom 101"
		elif pos.x <= 3.0:
			return "Library Nook"
		elif pos.x < 8.4:
			return "Front Reception"
		else:
			return "Principal's Office"
	elif pos.z > 3.0:
		if pos.x < -1.0:
			return "Cafeteria"
		elif pos.x < 5.0:
			return "Custodian's Corner"
		else:
			return "Sunny Courtyard"
	return "Main Hallway"


static func _find_nearest_node_idx(pos: Vector3) -> int:
	_ensure_init()
	var room: String = get_room_for_pos(pos)
	var flat_pos := Vector3(pos.x, 0.0, pos.z)
	var best_idx: int = -1
	var best_dist_sq: float = INF

	# Strictly prefer nodes in the same room (or doorway thresholds belonging to this room)
	# so we never snap through a wall into an adjacent room.
	for i in range(_positions.size()):
		var rooms: Array = _node_rooms[i]
		if room in rooms:
			var d_sq: float = flat_pos.distance_squared_to(_positions[i])
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				best_idx = i

	if best_idx != -1:
		return best_idx

	# Fallback to global closest node if ever outside mapped bounds
	for i in range(_positions.size()):
		var d_sq: float = flat_pos.distance_squared_to(_positions[i])
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best_idx = i
	return best_idx


static func find_path(from_pos: Vector3, to_pos: Vector3) -> Array[Vector3]:
	_ensure_init()
	var start_flat := Vector3(from_pos.x, 0.0, from_pos.z)
	var end_flat := Vector3(to_pos.x, 0.0, to_pos.z)
	var result: Array[Vector3] = []

	if start_flat.distance_to(end_flat) < 0.25:
		return result

	var from_room: String = get_room_for_pos(start_flat)
	var to_room: String = get_room_for_pos(end_flat)
	if from_room == to_room and start_flat.distance_to(end_flat) < 2.2:
		result.append(end_flat)
		return result

	var start_idx: int = _find_nearest_node_idx(start_flat)
	var end_idx: int = _find_nearest_node_idx(end_flat)
	if start_idx == -1 or end_idx == -1:
		result.append(end_flat)
		return result

	var n: int = _positions.size()
	var dist: Array[float] = []
	var prev: Array[int] = []
	var visited: Array[bool] = []
	dist.resize(n)
	prev.resize(n)
	visited.resize(n)
	for i in range(n):
		dist[i] = INF
		prev[i] = -1
		visited[i] = false

	dist[start_idx] = 0.0

	# Dijkstra on compact school graph (~37 nodes)
	for _step in range(n):
		var u: int = -1
		var u_dist: float = INF
		for i in range(n):
			if not visited[i] and dist[i] < u_dist:
				u_dist = dist[i]
				u = i
		if u == -1 or u == end_idx:
			break
		visited[u] = true
		var neighbors: Array = _adj[u]
		for nb_v in neighbors:
			var v: int = int(nb_v)
			if visited[v]:
				continue
			var w: float = _positions[u].distance_to(_positions[v])
			var nd: float = dist[u] + w
			if nd < dist[v]:
				dist[v] = nd
				prev[v] = u

	if dist[end_idx] == INF:
		result.append(end_flat)
		return result

	# Reconstruct node sequence
	var node_chain: Array[int] = []
	var cur: int = end_idx
	while cur != -1:
		node_chain.append(cur)
		cur = prev[cur]
	node_chain.reverse()

	for idx in node_chain:
		result.append(_positions[idx])

	# Trim redundant very-close starting node so NPCs don't micro-backtrack
	if result.size() > 1 and start_flat.distance_to(result[0]) < 0.45:
		result.remove_at(0)

	# Append exact final target if it isn't already right on the last waypoint
	if result.is_empty() or result[result.size() - 1].distance_to(end_flat) > 0.30:
		result.append(end_flat)

	return result


static func get_random_waypoint(allowed_rooms: Array = []) -> Vector3:
	_ensure_init()
	var candidates: Array[Vector3] = []
	var filter_active: bool = not allowed_rooms.is_empty()

	for i in range(_positions.size()):
		if _is_door[i]:
			continue
		if not filter_active:
			candidates.append(_positions[i])
		else:
			var rooms: Array = _node_rooms[i]
			var matched: bool = false
			for r_v in rooms:
				if r_v in allowed_rooms:
					matched = true
					break
			if matched:
				candidates.append(_positions[i])

	if candidates.is_empty():
		# Fallback to any non-door waypoint
		for i in range(_positions.size()):
			if not _is_door[i]:
				candidates.append(_positions[i])

	if candidates.is_empty():
		return Vector3.ZERO
	return candidates[randi() % candidates.size()]


static func get_nearest_waypoint(pos: Vector3) -> Vector3:
	_ensure_init()
	var idx: int = _find_nearest_node_idx(pos)
	if idx == -1:
		return Vector3(pos.x, 0.0, pos.z)
	return _positions[idx]

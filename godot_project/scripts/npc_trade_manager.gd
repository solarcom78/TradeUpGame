extends Node
class_name NpcTradeManager
## Orchestrates live autonomous NPC-to-NPC trades across Sunnybrook Elementary.
## Pairs compatible NPCs, routes them face-to-face, animates negotiation & celebration,
## swaps items in GameState.npc_inventories, and preserves the Grand Prize safely with Principal Vance.

signal npc_trade_happened(summary: String, record: Dictionary)

enum EncounterPhase { NONE, APPROACHING, NEGOTIATING, CELEBRATING }

const _Nav = preload("res://scripts/school_nav.gd")

const PROTECTED_ITEM_ID := "school_trophy"
const INITIAL_DELAY := 6.0
const MIN_INTERVAL := 12.0
const MAX_INTERVAL := 18.0
const NEGOTIATE_DURATION := 2.6
const CELEBRATE_DURATION := 1.5
const APPROACH_TIMEOUT := 16.0
const STAND_DISTANCE := 1.35
const SFX_HEARING_RANGE := 14.0

var _npcs: Array[NpcController] = []
var _player_ref: Node3D = null
var _phase: EncounterPhase = EncounterPhase.NONE
var _cooldown: float = INITIAL_DELAY
var _phase_timer: float = 0.0
var _npc_a: NpcController = null
var _npc_b: NpcController = null
var _last_pair_key: String = ""


func setup(npc_list: Array[NpcController]) -> void:
	_npcs = npc_list.duplicate()
	_player_ref = null
	for npc in _npcs:
		if npc != null and npc.get_player_ref() != null:
			_player_ref = npc.get_player_ref()
			break
	_abort_encounter(INITIAL_DELAY)


func _process(delta: float) -> void:
	if _npcs.size() < 2:
		return

	match _phase:
		EncounterPhase.NONE:
			_cooldown -= delta
			if _cooldown <= 0.0:
				if not _try_start_encounter():
					_cooldown = randf_range(6.0, 10.0)

		EncounterPhase.APPROACHING:
			if _is_encounter_interrupted():
				_abort_encounter(randf_range(8.0, 12.0))
				return
			_phase_timer += delta
			var room_a: String = _Nav.get_room_for_pos(_npc_a.global_position)
			var room_b: String = _Nav.get_room_for_pos(_npc_b.global_position)
			var dist: float = _flat_dist(_npc_a.global_position, _npc_b.global_position)
			if (room_a == room_b and dist <= STAND_DISTANCE + 0.12) or (not _npc_a.is_on_custom_walk() and dist <= 2.1):
				_begin_negotiation()
			elif _phase_timer >= APPROACH_TIMEOUT or not _npc_a.is_on_custom_walk():
				_abort_encounter(randf_range(7.0, 11.0))

		EncounterPhase.NEGOTIATING:
			if _is_encounter_interrupted():
				_abort_encounter(randf_range(8.0, 12.0))
				return
			_phase_timer -= delta
			if _phase_timer <= 0.0:
				_complete_trade_or_cancel()

		EncounterPhase.CELEBRATING:
			if _is_encounter_interrupted():
				_abort_encounter(randf_range(MIN_INTERVAL, MAX_INTERVAL))
				return
			_phase_timer -= delta
			if _phase_timer <= 0.0:
				_finish_encounter()


func _is_encounter_interrupted() -> bool:
	if _npc_a == null or _npc_b == null:
		return true
	if not is_instance_valid(_npc_a) or not is_instance_valid(_npc_b):
		return true
	if _npc_a.state == NpcController.State.PLAYER_TRADING or _npc_b.state == NpcController.State.PLAYER_TRADING:
		return true
	return false


func _abort_encounter(next_delay: float) -> void:
	if _npc_a != null and is_instance_valid(_npc_a):
		if _npc_a.state == NpcController.State.NPC_TRADING:
			_npc_a.end_npc_trade_pose()
		elif _npc_a.is_on_custom_walk():
			_npc_a.cancel_custom_walk()
	if _npc_b != null and is_instance_valid(_npc_b):
		if _npc_b.state == NpcController.State.NPC_TRADING:
			_npc_b.end_npc_trade_pose()
		elif _npc_b.is_on_custom_walk():
			_npc_b.cancel_custom_walk()
	_npc_a = null
	_npc_b = null
	_phase = EncounterPhase.NONE
	_phase_timer = 0.0
	_cooldown = next_delay


func _finish_encounter() -> void:
	if _npc_a != null and is_instance_valid(_npc_a):
		_npc_a.end_npc_trade_pose()
	if _npc_b != null and is_instance_valid(_npc_b):
		_npc_b.end_npc_trade_pose()
	_npc_a = null
	_npc_b = null
	_phase = EncounterPhase.NONE
	_phase_timer = 0.0
	_cooldown = randf_range(MIN_INTERVAL, MAX_INTERVAL)


func _try_start_encounter() -> bool:
	var available: Array[NpcController] = []
	for npc in _npcs:
		if npc == null or not is_instance_valid(npc):
			continue
		if not npc.is_available_for_npc_trade():
			continue
		if _get_tradable_items(npc.npc_id).is_empty():
			continue
		available.append(npc)

	if available.size() < 2:
		return false

	# Score all compatible NPC pairs and pick from the top lively matches!
	var scored_pairs: Array[Dictionary] = []
	for i in range(available.size()):
		for j in range(i + 1, available.size()):
			var a: NpcController = available[i]
			var b: NpcController = available[j]
			var trade: Dictionary = _find_best_trade(a.npc_id, b.npc_id)
			if trade.is_empty():
				continue

			var score: float = float(trade["score"])
			var pair_dist: float = _flat_dist(a.global_position, b.global_position)
			# Prefer pairs that don't have to cross the entire campus to meet
			score += clampf(16.0 - pair_dist * 0.65, -8.0, 14.0)

			# Slightly prefer trades near the player so the school visibly comes alive around them!
			if _player_ref != null:
				var min_p_dist: float = minf(
					_flat_dist(a.global_position, _player_ref.global_position),
					_flat_dist(b.global_position, _player_ref.global_position)
				)
				if min_p_dist < 16.0:
					score += (16.0 - min_p_dist) * 0.85

			var pair_key: String = _make_pair_key(a.npc_id, b.npc_id)
			if pair_key == _last_pair_key:
				score -= 35.0

			# Add slight organic randomness so variety stays fresh
			score += randf_range(0.0, 14.0)
			scored_pairs.append({"a": a, "b": b, "score": score})

	if scored_pairs.is_empty():
		return false

	scored_pairs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return float(x["score"]) > float(y["score"])
	)

	var top_count: int = mini(3, scored_pairs.size())
	var chosen: Dictionary = scored_pairs[randi() % top_count]
	var first: NpcController = chosen["a"] as NpcController
	var second: NpcController = chosen["b"] as NpcController

	# Keep dignified hosts (Principal Vance, Chef Rosa) in their territory by making the partner walk to them
	if first.npc_id == "npc_vance" or (first.npc_id == "npc_rosa" and second.npc_id != "npc_vance"):
		_npc_a = second
		_npc_b = first
	elif second.npc_id == "npc_vance" or second.npc_id == "npc_rosa":
		_npc_a = first
		_npc_b = second
	elif randf() < 0.5:
		_npc_a = first
		_npc_b = second
	else:
		_npc_a = second
		_npc_b = first

	_last_pair_key = _make_pair_key(_npc_a.npc_id, _npc_b.npc_id)

	# Compute an obstacle-free stand spot ~1.35m in front of _npc_b along the approach path
	var stand_pos: Vector3 = _compute_stand_pos(_npc_a.global_position, _npc_b.global_position)
	_npc_b.hold_for_incoming_trade(APPROACH_TIMEOUT + 2.0)

	var dist_now: float = _flat_dist(_npc_a.global_position, _npc_b.global_position)
	var same_room: bool = _Nav.get_room_for_pos(_npc_a.global_position) == _Nav.get_room_for_pos(_npc_b.global_position)
	if same_room and dist_now >= 0.95 and dist_now <= STAND_DISTANCE + 0.2:
		_begin_negotiation()
		return true

	_phase = EncounterPhase.APPROACHING
	_phase_timer = 0.0
	_npc_a.walk_to(stand_pos)
	return true


func _compute_stand_pos(from_pos: Vector3, host_pos: Vector3) -> Vector3:
	var host_flat := Vector3(host_pos.x, 0.0, host_pos.z)
	var approach_ref: Vector3 = _Nav.get_nearest_waypoint(host_flat)
	var path: Array[Vector3] = _Nav.find_path(from_pos, host_flat)
	if path.size() >= 2:
		approach_ref = path[path.size() - 2]
	elif path.size() == 1 and _flat_dist(from_pos, host_flat) > 0.6:
		approach_ref = Vector3(from_pos.x, 0.0, from_pos.z)

	var away_dir: Vector3 = approach_ref - host_flat
	away_dir.y = 0.0
	if away_dir.length_squared() < 0.04:
		var from_dir: Vector3 = Vector3(from_pos.x - host_flat.x, 0.0, from_pos.z - host_flat.z)
		if from_dir.length_squared() > 0.04:
			away_dir = from_dir.normalized()
		else:
			away_dir = Vector3(0.0, 0.0, 1.0)
	else:
		away_dir = away_dir.normalized()

	var candidate: Vector3 = host_flat + away_dir * STAND_DISTANCE
	# Ensure stand position remains in the host's room so they don't stand across a doorway wall
	if _Nav.get_room_for_pos(candidate) != _Nav.get_room_for_pos(host_flat):
		var wp: Vector3 = _Nav.get_nearest_waypoint(host_flat)
		var to_wp: Vector3 = wp - host_flat
		to_wp.y = 0.0
		if to_wp.length() > 0.35:
			candidate = host_flat + to_wp.normalized() * minf(STAND_DISTANCE, to_wp.length())
		else:
			candidate = wp
	return candidate


func _begin_negotiation() -> void:
	_phase = EncounterPhase.NEGOTIATING
	_phase_timer = NEGOTIATE_DURATION
	_npc_a.start_npc_trade_pose(_npc_b.global_position)
	_npc_b.start_npc_trade_pose(_npc_a.global_position)
	_npc_a.show_trade_bubble("💬 Negotiating...", NEGOTIATE_DURATION + 0.15, Color("#A8E6FF"))
	_npc_b.show_trade_bubble("💬 Negotiating...", NEGOTIATE_DURATION + 0.15, Color("#A8E6FF"))


func _complete_trade_or_cancel() -> void:
	var trade: Dictionary = _find_best_trade(_npc_a.npc_id, _npc_b.npc_id)
	if trade.is_empty():
		_npc_a.show_trade_bubble("💬 Maybe next time!", 2.2, Color("#D8E2EC"))
		_npc_b.show_trade_bubble("💬 Catch you later!", 2.2, Color("#D8E2EC"))
		_finish_encounter()
		return

	var item_a: String = str(trade["item_a"])
	var item_b: String = str(trade["item_b"])

	# Ironclad safeguard: NEVER trade away the 1985 Golden Owl Trophy or any locked-trade item!
	if _is_item_protected_for_npc(_npc_a.npc_id, item_a) or _is_item_protected_for_npc(_npc_b.npc_id, item_b):
		_finish_encounter()
		return

	var inv_a: Array = GameState.npc_inventories[_npc_a.npc_id]
	var inv_b: Array = GameState.npc_inventories[_npc_b.npc_id]
	var idx_a: int = inv_a.find(item_a)
	var idx_b: int = inv_b.find(item_b)
	if idx_a == -1 or idx_b == -1:
		_finish_encounter()
		return

	# Execute live in-place swap in GameState.npc_inventories!
	inv_a.remove_at(idx_a)
	inv_b.remove_at(idx_b)
	inv_a.append(item_b)
	inv_b.append(item_a)
	GameState.inventory_changed.emit()

	var item_a_data: Dictionary = GameData.ITEMS[item_a]
	var item_b_data: Dictionary = GameData.ITEMS[item_b]
	var item_a_name: String = str(item_a_data["name"])
	var item_b_name: String = str(item_b_data["name"])
	var name_a: String = str(_npc_a.npc_data["name"])
	var name_b: String = str(_npc_b.npc_data["name"])
	var room_name: String = _Nav.get_room_for_pos(_npc_b.global_position)

	# Joyful celebration hops, golden sparkles, and clear floating trade bubbles!
	_npc_a.play_trade_celebration()
	_npc_b.play_trade_celebration()
	_npc_a.show_trade_bubble("🤝 Got %s!" % item_b_name, 4.2, Color("#FFE066"))
	_npc_b.show_trade_bubble("🤝 Got %s!" % item_a_name, 4.2, Color("#FFE066"))

	# Gentle ambient chime if player is within hearing range (14m)
	var mid_pos: Vector3 = (_npc_a.global_position + _npc_b.global_position) * 0.5
	if _player_ref != null and _player_ref.global_position.distance_to(mid_pos) <= SFX_HEARING_RANGE:
		Sfx.play("npc_trade")

	var summary: String = "🤝 %s & %s traded %s ↔ %s (%s)" % [name_a, name_b, item_a_name, item_b_name, room_name]
	var record: Dictionary = {
		"npc_a_id": _npc_a.npc_id,
		"npc_a_name": name_a,
		"npc_b_id": _npc_b.npc_id,
		"npc_b_name": name_b,
		"item_a_id": item_a,
		"item_a_name": item_a_name,
		"item_b_id": item_b,
		"item_b_name": item_b_name,
		"room": room_name,
	}
	npc_trade_happened.emit(summary, record)

	_phase = EncounterPhase.CELEBRATING
	_phase_timer = CELEBRATE_DURATION


func _is_item_protected_for_npc(npc_id: String, item_id: String) -> bool:
	if item_id == PROTECTED_ITEM_ID:
		return true
	if GameData.NPCS.has(npc_id):
		var npc_data: Dictionary = GameData.NPCS[npc_id]
		var locked_v: Variant = npc_data.get("locked_trades", {})
		if locked_v is Dictionary:
			var locked_dict: Dictionary = locked_v as Dictionary
			if locked_dict.has(item_id):
				return true
	return false


func _get_tradable_items(npc_id: String) -> Array[String]:
	var out: Array[String] = []
	if not GameState.npc_inventories.has(npc_id):
		return out
	var inv: Array = GameState.npc_inventories[npc_id]
	for item_v in inv:
		var item_id: String = str(item_v)
		if _is_item_protected_for_npc(npc_id, item_id):
			continue
		if GameData.ITEMS.has(item_id):
			out.append(item_id)
	return out


func _find_best_trade(id_a: String, id_b: String) -> Dictionary:
	var items_a: Array[String] = _get_tradable_items(id_a)
	var items_b: Array[String] = _get_tradable_items(id_b)
	if items_a.is_empty() or items_b.is_empty():
		return {}

	var best_trade: Dictionary = {}
	var best_score: float = -INF

	for item_a in items_a:
		if _is_item_protected_for_npc(id_a, item_a):
			continue
		var data_a: Dictionary = GameData.ITEMS[item_a]
		var val_a: float = float(data_a["value"])

		for item_b in items_b:
			if _is_item_protected_for_npc(id_b, item_b) or item_b == item_a:
				continue
			var data_b: Dictionary = GameData.ITEMS[item_b]
			var val_b: float = float(data_b["value"])

			# Keep swaps economically believable (within 0.45x - 2.2x base value)
			var ratio: float = val_a / maxf(1.0, val_b)
			if ratio < 0.45 or ratio > 2.2:
				continue

			var eval_b_for_a: Dictionary = GameData.evaluate_item_for_npc(item_b, id_a)
			var eval_a_for_b: Dictionary = GameData.evaluate_item_for_npc(item_a, id_b)
			var mult_a: float = float(eval_b_for_a["mult"])
			var mult_b: float = float(eval_a_for_b["mult"])

			var a_loves_b: bool = mult_a >= 1.5
			var b_loves_a: bool = mult_b >= 1.5
			var a_dislikes_b: bool = mult_a < 0.9
			var b_dislikes_a: bool = mult_b < 0.9

			# Avoid pointless swaps where someone gets a disliked item without the other loving theirs
			if (a_dislikes_b or b_dislikes_a) and not (a_loves_b or b_loves_a):
				continue

			var score: float = 0.0
			if mult_a >= 2.0:
				score += 65.0
			elif a_loves_b:
				score += 42.0
			elif a_dislikes_b:
				score -= 22.0

			if mult_b >= 2.0:
				score += 65.0
			elif b_loves_a:
				score += 42.0
			elif b_dislikes_a:
				score -= 22.0

			# Bonus for fair, close-in-value swaps
			var closeness: float = 1.0 - minf(1.0, absf(val_a - val_b) / maxf(val_a, val_b))
			score += closeness * 18.0

			# If neither NPC specifically loves the item, require a tighter fair-value band
			if not a_loves_b and not b_loves_a:
				if ratio < 0.62 or ratio > 1.62:
					continue
				score += 8.0

			if score > best_score:
				best_score = score
				best_trade = {
					"item_a": item_a,
					"item_b": item_b,
					"score": score,
				}

	return best_trade


func _flat_dist(p1: Vector3, p2: Vector3) -> float:
	return Vector2(p1.x - p2.x, p1.z - p2.z).length()


func _make_pair_key(id_a: String, id_b: String) -> String:
	return (id_a + "|" + id_b) if id_a < id_b else (id_b + "|" + id_a)

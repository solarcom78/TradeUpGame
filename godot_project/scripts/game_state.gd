extends Node
## Live runtime state for player inventory, personal locker storage, NPC inventories,
## rumors discovered, trade history, school missions, and JSON save/load persistence.

signal inventory_changed()
signal trade_completed(record: Dictionary)
signal rumor_discovered(npc_id: String)
signal npc_trade_logged(summary: String, record: Dictionary)
signal victory_achieved()
signal missions_updated()
signal mission_ready(mission_id: String)
signal mission_claimed(mission_id: String, reward_item: String)

const SAVE_PATH: String = "user://sunnybrook_save.json"
const DEFAULT_PLAYER_POS: Vector3 = Vector3(-6.4, 0.05, 0.35)

var player_inventory: Array[String] = []
var locker_inventory: Array[String] = []
var npc_inventories: Dictionary = {}  # npc_id -> Array[String]
var met_npcs: Dictionary = {}  # npc_id -> bool
var discovered_rumors: Array[Dictionary] = []  # {npc_id, npc_name, role, group, room, rumor}
var trade_history: Array[Dictionary] = []  # {step, npc_name, npc_group, gave: Array, got: Array, net_worth}
var school_trade_feed: Array[Dictionary] = []  # Recent autonomous NPC-to-NPC trades
var pickups_collected_count: int = 0
var traded_groups: Dictionary = {}  # group_name -> bool
var claimed_missions: Dictionary = {}  # mission_id -> bool
var notified_ready_missions: Dictionary = {}  # mission_id -> bool
var has_won: bool = false
var current_room: String = "Main Hallway"
var saved_player_pos: Vector3 = DEFAULT_PLAYER_POS
var has_loaded_save: bool = false


func _ready() -> void:
	reset_game()


func reset_game() -> void:
	player_inventory = ["red_paperclip"]
	locker_inventory.clear()
	npc_inventories.clear()
	met_npcs.clear()
	discovered_rumors.clear()
	trade_history.clear()
	school_trade_feed.clear()
	pickups_collected_count = 0
	traded_groups.clear()
	claimed_missions.clear()
	notified_ready_missions.clear()
	has_won = false
	current_room = "Main Hallway"
	saved_player_pos = DEFAULT_PLAYER_POS
	has_loaded_save = false
	for npc_id_var: Variant in GameData.NPCS.keys():
		var npc_id: String = String(npc_id_var)
		var npc_cfg: Dictionary = GameData.NPCS[npc_id]
		var arr: Array[String] = []
		var items_list: Array = npc_cfg["items"]
		for item_id_var: Variant in items_list:
			arr.append(String(item_id_var))
		npc_inventories[npc_id] = arr
	inventory_changed.emit()
	missions_updated.emit()


func mark_npc_met(npc_id: String) -> void:
	if met_npcs.has(npc_id) or not GameData.NPCS.has(npc_id):
		return
	met_npcs[npc_id] = true
	var npc: Dictionary = GameData.NPCS[npc_id]
	discovered_rumors.append({
		"npc_id": npc_id,
		"npc_name": npc["name"],
		"role": npc["role"],
		"group": npc["group"],
		"room": npc["room"],
		"rumor": npc["rumor"],
	})
	rumor_discovered.emit(npc_id)
	_check_missions()
	save_game()


func get_total_net_worth() -> int:
	## Backpack net worth.
	var total: int = 0
	for item_id: String in player_inventory:
		if GameData.ITEMS.has(item_id):
			var item_data: Dictionary = GameData.ITEMS[item_id]
			total += int(item_data["value"])
	return total


func get_combined_net_worth() -> int:
	## Total collection net worth across backpack + Locker #104.
	var total: int = get_total_net_worth()
	for item_id: String in locker_inventory:
		if GameData.ITEMS.has(item_id):
			var item_data: Dictionary = GameData.ITEMS[item_id]
			total += int(item_data["value"])
	return total


func get_highest_value_item() -> String:
	if player_inventory.is_empty():
		return ""
	var best_id: String = player_inventory[0]
	var best_val: int = 0
	if GameData.ITEMS.has(best_id):
		var first_item: Dictionary = GameData.ITEMS[best_id]
		best_val = int(first_item["value"])
	for item_id: String in player_inventory:
		if not GameData.ITEMS.has(item_id):
			continue
		var item_data: Dictionary = GameData.ITEMS[item_id]
		var v: int = int(item_data["value"])
		if v > best_val:
			best_val = v
			best_id = item_id
	return best_id


func deposit_to_locker(item_id: String) -> bool:
	var idx: int = player_inventory.find(item_id)
	if idx == -1:
		return false
	player_inventory.remove_at(idx)
	locker_inventory.append(item_id)
	inventory_changed.emit()
	_check_missions()
	save_game()
	return true


func withdraw_from_locker(item_id: String) -> bool:
	var idx: int = locker_inventory.find(item_id)
	if idx == -1:
		return false
	locker_inventory.remove_at(idx)
	player_inventory.append(item_id)
	inventory_changed.emit()
	_check_missions()
	save_game()
	return true


func execute_trade(npc_id: String, player_offers: Array[String], npc_offers: Array[String]) -> void:
	if not npc_inventories.has(npc_id) or not GameData.NPCS.has(npc_id):
		return
	var npc_inv: Array = npc_inventories[npc_id]
	# Remove offered items from player and add to NPC
	for item_id: String in player_offers:
		var idx: int = player_inventory.find(item_id)
		if idx != -1:
			player_inventory.remove_at(idx)
			npc_inv.append(item_id)
	# Remove requested items from NPC and add to player
	for item_id: String in npc_offers:
		var idx: int = npc_inv.find(item_id)
		if idx != -1:
			npc_inv.remove_at(idx)
			player_inventory.append(item_id)

	var npc: Dictionary = GameData.NPCS[npc_id]
	var npc_group: String = String(npc["group"])
	traded_groups[npc_group] = true

	var record: Dictionary = {
		"step": trade_history.size() + 1,
		"npc_name": npc["name"],
		"npc_group": npc_group,
		"gave": player_offers.duplicate(),
		"got": npc_offers.duplicate(),
		"net_worth": get_total_net_worth(),
	}
	trade_history.append(record)
	inventory_changed.emit()
	trade_completed.emit(record)
	_check_missions()

	if "school_trophy" in player_inventory and not has_won:
		has_won = true
		victory_achieved.emit()

	save_game()


func add_picked_up_item(item_id: String) -> void:
	if not GameData.ITEMS.has(item_id):
		return
	player_inventory.append(item_id)
	pickups_collected_count += 1
	inventory_changed.emit()
	_check_missions()
	if item_id == "school_trophy" and not has_won:
		has_won = true
		victory_achieved.emit()
	save_game()


func record_npc_trade(summary: String, record: Dictionary) -> void:
	var entry: Dictionary = record.duplicate()
	entry["summary"] = summary
	school_trade_feed.push_front(entry)
	if school_trade_feed.size() > 24:
		school_trade_feed.resize(24)
	npc_trade_logged.emit(summary, entry)


func get_mission_status(mission_id: String) -> Dictionary:
	var m_def: Dictionary = GameData.get_mission_by_id(mission_id)
	if m_def.is_empty():
		return {
			"progress": 0,
			"goal": 1,
			"completed": false,
			"claimed": false,
		}
	var goal: int = int(m_def["goal"])
	var claimed: bool = bool(claimed_missions.get(mission_id, false))
	var raw_progress: int = 0
	match mission_id:
		"m_meet_traders":
			raw_progress = met_npcs.size()
		"m_find_pickups":
			raw_progress = pickups_collected_count
		"m_cross_groups":
			raw_progress = traded_groups.size()
		"m_locker_stash":
			var locker_ready: bool = locker_inventory.size() >= 2 and get_combined_net_worth() >= 60
			raw_progress = 1 if locker_ready else 0
		_:
			raw_progress = 0

	var completed: bool = claimed or (raw_progress >= goal)
	var progress: int = goal if claimed else mini(raw_progress, goal)
	return {
		"progress": progress,
		"goal": goal,
		"completed": completed,
		"claimed": claimed,
	}


func claim_mission(mission_id: String) -> bool:
	var m_def: Dictionary = GameData.get_mission_by_id(mission_id)
	if m_def.is_empty():
		return false
	var status: Dictionary = get_mission_status(mission_id)
	if not bool(status["completed"]) or bool(status["claimed"]):
		return false
	var reward_item: String = String(m_def["reward_item"])
	if not GameData.ITEMS.has(reward_item):
		return false

	claimed_missions[mission_id] = true
	notified_ready_missions[mission_id] = true
	player_inventory.append(reward_item)
	inventory_changed.emit()
	mission_claimed.emit(mission_id, reward_item)
	missions_updated.emit()

	if reward_item == "school_trophy" and not has_won:
		has_won = true
		victory_achieved.emit()

	save_game()
	return true


func _check_missions() -> void:
	for m_def: Dictionary in GameData.MISSIONS:
		var mid: String = String(m_def["id"])
		var status: Dictionary = get_mission_status(mid)
		if bool(status["completed"]) and not bool(status["claimed"]) and not notified_ready_missions.has(mid):
			notified_ready_missions[mid] = true
			mission_ready.emit(mid)
	missions_updated.emit()


func save_game(player_pos: Vector3 = Vector3.INF) -> void:
	if player_pos != Vector3.INF and player_pos.is_finite():
		saved_player_pos = player_pos
	elif is_inside_tree():
		var p_node: Node = get_tree().get_first_node_in_group("player")
		if p_node is Node3D:
			var p3d: Node3D = p_node as Node3D
			if p3d.global_position.is_finite():
				saved_player_pos = p3d.global_position

	var npc_inv_payload: Dictionary = {}
	for npc_id_var: Variant in npc_inventories.keys():
		var npc_id: String = String(npc_id_var)
		var inv_list: Array = npc_inventories[npc_id]
		var out_list: Array[String] = []
		for item_var: Variant in inv_list:
			out_list.append(String(item_var))
		npc_inv_payload[npc_id] = out_list

	var payload: Dictionary = {
		"version": 1,
		"player_inventory": player_inventory.duplicate(),
		"locker_inventory": locker_inventory.duplicate(),
		"npc_inventories": npc_inv_payload,
		"met_npcs": met_npcs.duplicate(),
		"discovered_rumors": discovered_rumors.duplicate(true),
		"trade_history": trade_history.duplicate(true),
		"school_trade_feed": school_trade_feed.duplicate(true),
		"pickups_collected_count": pickups_collected_count,
		"traded_groups": traded_groups.duplicate(),
		"claimed_missions": claimed_missions.duplicate(),
		"has_won": has_won,
		"current_room": current_room,
		"player_pos": [saved_player_pos.x, saved_player_pos.y, saved_player_pos.z],
	}

	var clock: Node = get_node_or_null("/root/SchoolClock")
	if clock != null and clock.has_method("serialize"):
		var clock_data: Variant = clock.call("serialize")
		if clock_data is Dictionary:
			payload["school_clock"] = clock_data

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("GameState: Failed to open save file for writing: %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var raw_text: String = file.get_as_text()
	file.close()

	var json := JSON.new()
	if json.parse(raw_text) != OK or not (json.data is Dictionary):
		push_warning("GameState: Invalid JSON in save file, starting fresh.")
		return false
	var data: Dictionary = json.data as Dictionary

	# 1. Validate & restore player backpack and locker inventories
	var loaded_player_inv: Array[String] = []
	var raw_p_inv: Variant = data.get("player_inventory", [])
	if raw_p_inv is Array:
		for item_var: Variant in (raw_p_inv as Array):
			var item_id: String = String(item_var)
			if GameData.ITEMS.has(item_id):
				loaded_player_inv.append(item_id)

	var loaded_locker_inv: Array[String] = []
	var raw_l_inv: Variant = data.get("locker_inventory", [])
	if raw_l_inv is Array:
		for item_var: Variant in (raw_l_inv as Array):
			var item_id: String = String(item_var)
			if GameData.ITEMS.has(item_id):
				loaded_locker_inv.append(item_id)

	if loaded_player_inv.is_empty() and loaded_locker_inv.is_empty():
		loaded_player_inv = ["red_paperclip"]

	player_inventory = loaded_player_inv
	locker_inventory = loaded_locker_inv

	# 2. Validate & restore NPC inventories (defaulting any newly added NPCs)
	npc_inventories.clear()
	for npc_id_var: Variant in GameData.NPCS.keys():
		var npc_id: String = String(npc_id_var)
		var npc_cfg: Dictionary = GameData.NPCS[npc_id]
		var default_arr: Array[String] = []
		var default_items: Array = npc_cfg["items"]
		for item_var: Variant in default_items:
			default_arr.append(String(item_var))
		npc_inventories[npc_id] = default_arr

	var raw_npc_invs: Variant = data.get("npc_inventories", {})
	if raw_npc_invs is Dictionary:
		var saved_npc_invs: Dictionary = raw_npc_invs as Dictionary
		for npc_id_var: Variant in saved_npc_invs.keys():
			var npc_id: String = String(npc_id_var)
			if not GameData.NPCS.has(npc_id):
				continue
			var inv_var: Variant = saved_npc_invs[npc_id_var]
			if inv_var is Array:
				var clean_arr: Array[String] = []
				for item_var: Variant in (inv_var as Array):
					var item_id: String = String(item_var)
					if GameData.ITEMS.has(item_id):
						clean_arr.append(item_id)
				npc_inventories[npc_id] = clean_arr

	# 3. Validate & restore met NPCs and discovered rumors
	met_npcs.clear()
	var raw_met: Variant = data.get("met_npcs", {})
	if raw_met is Dictionary:
		var met_dict: Dictionary = raw_met as Dictionary
		for npc_id_var: Variant in met_dict.keys():
			var npc_id: String = String(npc_id_var)
			if GameData.NPCS.has(npc_id) and bool(met_dict[npc_id_var]):
				met_npcs[npc_id] = true

	discovered_rumors.clear()
	var raw_rumors: Variant = data.get("discovered_rumors", [])
	if raw_rumors is Array:
		for entry_var: Variant in (raw_rumors as Array):
			if entry_var is Dictionary:
				var entry: Dictionary = entry_var as Dictionary
				var r_npc_id: String = String(entry.get("npc_id", ""))
				if r_npc_id.is_empty() or GameData.NPCS.has(r_npc_id):
					discovered_rumors.append(entry.duplicate(true))
	if discovered_rumors.is_empty() and not met_npcs.is_empty():
		for npc_id_var: Variant in met_npcs.keys():
			var npc_id: String = String(npc_id_var)
			var npc: Dictionary = GameData.NPCS[npc_id]
			discovered_rumors.append({
				"npc_id": npc_id,
				"npc_name": npc["name"],
				"role": npc["role"],
				"group": npc["group"],
				"room": npc["room"],
				"rumor": npc["rumor"],
			})

	# 4. Restore trade history & school trade feed
	trade_history.clear()
	var raw_history: Variant = data.get("trade_history", [])
	if raw_history is Array:
		for entry_var: Variant in (raw_history as Array):
			if entry_var is Dictionary:
				trade_history.append((entry_var as Dictionary).duplicate(true))

	school_trade_feed.clear()
	var raw_feed: Variant = data.get("school_trade_feed", [])
	if raw_feed is Array:
		for entry_var: Variant in (raw_feed as Array):
			if entry_var is Dictionary:
				school_trade_feed.append((entry_var as Dictionary).duplicate(true))
		if school_trade_feed.size() > 24:
			school_trade_feed.resize(24)

	# 5. Restore mission counters, traded groups, claimed missions
	pickups_collected_count = maxi(0, int(data.get("pickups_collected_count", 0)))

	traded_groups.clear()
	var raw_groups: Variant = data.get("traded_groups", {})
	if raw_groups is Dictionary:
		var groups_dict: Dictionary = raw_groups as Dictionary
		for grp_var: Variant in groups_dict.keys():
			var grp: String = String(grp_var)
			if GameData.GROUP_COLORS.has(grp) and bool(groups_dict[grp_var]):
				traded_groups[grp] = true

	claimed_missions.clear()
	var raw_claimed: Variant = data.get("claimed_missions", {})
	if raw_claimed is Dictionary:
		var claimed_dict: Dictionary = raw_claimed as Dictionary
		for mid_var: Variant in claimed_dict.keys():
			var mid: String = String(mid_var)
			if not GameData.get_mission_by_id(mid).is_empty() and bool(claimed_dict[mid_var]):
				claimed_missions[mid] = true

	# Pre-mark already-completed/claimed missions as notified so loading does not re-toast old notifications
	notified_ready_missions.clear()
	for m_def: Dictionary in GameData.MISSIONS:
		var mid: String = String(m_def["id"])
		var status: Dictionary = get_mission_status(mid)
		if bool(status["completed"]) or bool(status["claimed"]):
			notified_ready_missions[mid] = true

	# 6. Restore win state, room, player position, and school clock
	has_won = bool(data.get("has_won", false))
	current_room = String(data.get("current_room", "Main Hallway"))

	saved_player_pos = DEFAULT_PLAYER_POS
	var raw_pos: Variant = data.get("player_pos", [])
	if raw_pos is Array:
		var pos_arr: Array = raw_pos as Array
		if pos_arr.size() >= 3:
			var candidate := Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
			if candidate.is_finite():
				saved_player_pos = candidate

	var raw_clock: Variant = data.get("school_clock", null)
	if raw_clock is Dictionary:
		var clock: Node = get_node_or_null("/root/SchoolClock")
		if clock != null and clock.has_method("deserialize"):
			clock.call("deserialize", raw_clock as Dictionary)

	has_loaded_save = true
	inventory_changed.emit()
	missions_updated.emit()
	return true


func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var clock: Node = get_node_or_null("/root/SchoolClock")
	if clock != null and clock.has_method("deserialize"):
		clock.call("deserialize", {"day": 1, "minutes_of_day": 480.0})
	reset_game()

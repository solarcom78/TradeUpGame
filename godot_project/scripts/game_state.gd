extends Node
## Live runtime state for player inventory, NPC inventories, rumors discovered, and trade history.

signal inventory_changed()
signal trade_completed(record: Dictionary)
signal rumor_discovered(npc_id: String)
signal npc_trade_logged(summary: String, record: Dictionary)
signal victory_achieved()

var player_inventory: Array[String] = []
var npc_inventories: Dictionary = {}  # npc_id -> Array[String]
var met_npcs: Dictionary = {}  # npc_id -> bool
var discovered_rumors: Array[Dictionary] = []  # {npc_name, group, rumor}
var trade_history: Array[Dictionary] = []  # {step, npc_name, npc_group, gave: Array, got: Array, value_after}
var school_trade_feed: Array[Dictionary] = []  # Recent autonomous NPC-to-NPC trades
var has_won: bool = false
var current_room: String = "Main Hallway"


func _ready() -> void:
	reset_game()


func reset_game() -> void:
	player_inventory = ["red_paperclip"]
	npc_inventories.clear()
	met_npcs.clear()
	discovered_rumors.clear()
	trade_history.clear()
	school_trade_feed.clear()
	has_won = false
	current_room = "Main Hallway"
	for npc_id in GameData.NPCS.keys():
		var arr: Array[String] = []
		for item_id in GameData.NPCS[npc_id]["items"]:
			arr.append(item_id)
		npc_inventories[npc_id] = arr
	inventory_changed.emit()


func mark_npc_met(npc_id: String) -> void:
	if met_npcs.has(npc_id):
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


func get_total_net_worth() -> int:
	var total := 0
	for item_id in player_inventory:
		total += GameData.ITEMS[item_id]["value"]
	return total


func get_highest_value_item() -> String:
	if player_inventory.is_empty():
		return ""
	var best_id := player_inventory[0]
	var best_val: int = GameData.ITEMS[best_id]["value"]
	for item_id in player_inventory:
		var v: int = GameData.ITEMS[item_id]["value"]
		if v > best_val:
			best_val = v
			best_id = item_id
	return best_id


func execute_trade(npc_id: String, player_offers: Array[String], npc_offers: Array[String]) -> void:
	var npc_inv: Array = npc_inventories[npc_id]
	# Remove offered items from player and add to NPC
	for item_id in player_offers:
		var idx := player_inventory.find(item_id)
		if idx != -1:
			player_inventory.remove_at(idx)
			npc_inv.append(item_id)
	# Remove requested items from NPC and add to player
	for item_id in npc_offers:
		var idx := npc_inv.find(item_id)
		if idx != -1:
			npc_inv.remove_at(idx)
			player_inventory.append(item_id)

	var npc: Dictionary = GameData.NPCS[npc_id]
	var record := {
		"step": trade_history.size() + 1,
		"npc_name": npc["name"],
		"npc_group": npc["group"],
		"gave": player_offers.duplicate(),
		"got": npc_offers.duplicate(),
		"net_worth": get_total_net_worth(),
	}
	trade_history.append(record)
	inventory_changed.emit()
	trade_completed.emit(record)

	if "school_trophy" in player_inventory and not has_won:
		has_won = true
		victory_achieved.emit()


func add_picked_up_item(item_id: String) -> void:
	if not GameData.ITEMS.has(item_id):
		return
	player_inventory.append(item_id)
	inventory_changed.emit()
	if item_id == "school_trophy" and not has_won:
		has_won = true
		victory_achieved.emit()


func record_npc_trade(summary: String, record: Dictionary) -> void:
	var entry := record.duplicate()
	entry["summary"] = summary
	school_trade_feed.push_front(entry)
	if school_trade_feed.size() > 24:
		school_trade_feed.resize(24)
	npc_trade_logged.emit(summary, entry)

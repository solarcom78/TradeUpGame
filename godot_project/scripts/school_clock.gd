extends Node
## Live Sunnybrook Elementary school-day clock, period schedule, and NPC room timetable.
## Registered as Autoload `SchoolClock`. Runs from 8:00 AM (480) to 4:00 PM (960) in 4 real minutes.

signal time_updated(day: int, hour: int, minute: int, period_id: String, period_name: String)
signal period_changed(period_id: String, period_name: String, day: int)

const START_MINUTES: float = 8.0 * 60.0   # 08:00 AM = 480.0
const END_MINUTES: float = 16.0 * 60.0    # 04:00 PM = 960.0
const DAY_LENGTH_MINUTES: float = END_MINUTES - START_MINUTES
const MINUTES_PER_REAL_SECOND: float = 2.0  # 30 real sec = 1 school hour; 4 real min = full school day

const PERIODS: Array[Dictionary] = [
	{"id": "arrival", "name": "Morning Arrival", "start": 480.0, "end": 525.0},
	{"id": "class_1", "name": "Period 1: Classroom", "start": 525.0, "end": 615.0},
	{"id": "recess", "name": "Morning Recess", "start": 615.0, "end": 675.0},
	{"id": "lunch", "name": "Cafeteria Lunch", "start": 675.0, "end": 750.0},
	{"id": "library", "name": "Library & Study", "start": 750.0, "end": 825.0},
	{"id": "clubs", "name": "Afternoon Clubs", "start": 825.0, "end": 900.0},
	{"id": "trade_hour", "name": "After-School Trade Hour", "start": 900.0, "end": 960.0},
]

var day: int = 1
var minutes_of_day: float = START_MINUTES
var paused: bool = false

var _current_period_id: String = "arrival"
var _last_emitted_minute: int = -1


func _ready() -> void:
	_current_period_id = get_period_id()
	var total_min: int = int(floor(minutes_of_day))
	_last_emitted_minute = total_min
	time_updated.emit(day, total_min / 60, total_min % 60, _current_period_id, get_period_name())


func _process(delta: float) -> void:
	if paused:
		return

	minutes_of_day += delta * MINUTES_PER_REAL_SECOND
	var rolled_day: bool = false
	while minutes_of_day >= END_MINUTES:
		minutes_of_day -= DAY_LENGTH_MINUTES
		day += 1
		rolled_day = true

	var new_period_id: String = get_period_id()
	var total_min: int = int(floor(minutes_of_day))

	if new_period_id != _current_period_id or rolled_day:
		_current_period_id = new_period_id
		period_changed.emit(_current_period_id, get_period_name(), day)

	if total_min != _last_emitted_minute or rolled_day:
		_last_emitted_minute = total_min
		time_updated.emit(day, total_min / 60, total_min % 60, _current_period_id, get_period_name())


func reset() -> void:
	day = 1
	minutes_of_day = START_MINUTES
	paused = false
	_current_period_id = get_period_id()
	var total_min: int = int(floor(minutes_of_day))
	_last_emitted_minute = total_min
	time_updated.emit(day, total_min / 60, total_min % 60, _current_period_id, get_period_name())
	period_changed.emit(_current_period_id, get_period_name(), day)


func get_formatted_time() -> String:
	var total_min: int = maxi(0, int(floor(minutes_of_day))) % 1440
	var h24: int = total_min / 60
	var m: int = total_min % 60
	var suffix: String = "AM" if h24 < 12 else "PM"
	var h12: int = h24 % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, m, suffix]


func get_period_id() -> String:
	for p: Dictionary in PERIODS:
		if minutes_of_day >= float(p["start"]) and minutes_of_day < float(p["end"]):
			return str(p["id"])
	if minutes_of_day < START_MINUTES:
		return "arrival"
	return "trade_hour"


func get_period_name() -> String:
	var pid: String = get_period_id()
	for p: Dictionary in PERIODS:
		if str(p["id"]) == pid:
			return str(p["name"])
	return "Morning Arrival"


func get_day_progress() -> float:
	return clampf((minutes_of_day - START_MINUTES) / DAY_LENGTH_MINUTES, 0.0, 1.0)


func get_scheduled_rooms_for_npc(npc_id: String, group: String) -> Array[String]:
	var pid: String = get_period_id()
	var rooms: Array[String] = []

	match npc_id:
		"npc_maple":
			if pid == "arrival" or pid == "class_1":
				rooms = ["Classroom 101"]
			elif pid == "lunch":
				rooms = ["Cafeteria"]
			else:
				rooms = ["Classroom 101", "Main Hallway"]
		"npc_finch":
			if pid == "library" or pid == "class_1":
				rooms = ["Library Nook"]
			elif pid == "lunch":
				rooms = ["Cafeteria", "Library Nook"]
			else:
				rooms = ["Library Nook", "Main Hallway"]
		"npc_rivera":
			if pid == "recess" or pid == "clubs" or pid == "trade_hour":
				rooms = ["Sunny Courtyard"]
			elif pid == "lunch":
				rooms = ["Cafeteria"]
			else:
				rooms = ["Sunny Courtyard", "Main Hallway"]
		"npc_rosa":
			if pid == "lunch" or pid == "class_1":
				rooms = ["Cafeteria"]
			else:
				rooms = ["Cafeteria", "Main Hallway"]
		"npc_gus":
			if pid == "lunch":
				rooms = ["Cafeteria", "Custodian's Corner"]
			else:
				rooms = ["Custodian's Corner", "Main Hallway"]
		"npc_penny":
			if pid == "recess":
				rooms = ["Main Hallway", "Sunny Courtyard"]
			elif pid == "lunch":
				rooms = ["Cafeteria", "Main Hallway"]
			else:
				rooms = ["Main Hallway", "Front Reception"]
		"npc_vance":
			if pid == "lunch":
				rooms = ["Principal's Office", "Main Hallway"]
			else:
				rooms = ["Principal's Office", "Front Reception"]
		"npc_evelyn":
			rooms = ["Front Reception", "Main Hallway"]
		"npc_grant":
			if pid == "lunch":
				rooms = ["Cafeteria", "Main Hallway"]
			elif pid == "recess":
				rooms = ["Sunny Courtyard", "Main Hallway"]
			else:
				rooms = ["Main Hallway"]
		_:
			if group == "Student":
				match pid:
					"arrival":
						rooms = ["Main Hallway", "Classroom 101"]
					"class_1":
						rooms = ["Classroom 101"]
					"recess":
						rooms = ["Sunny Courtyard"]
					"lunch":
						rooms = ["Cafeteria"]
					"library":
						rooms = ["Library Nook", "Classroom 101"]
					"clubs":
						rooms = ["Main Hallway", "Sunny Courtyard", "Library Nook"]
					"trade_hour":
						rooms = ["Main Hallway", "Sunny Courtyard"]
					_:
						rooms = ["Main Hallway", "Classroom 101"]
			else:
				rooms = ["Main Hallway"]

	return rooms


func serialize() -> Dictionary:
	return {
		"day": day,
		"minutes_of_day": minutes_of_day,
	}


func deserialize(data: Dictionary) -> void:
	if data.is_empty():
		return
	day = maxi(1, int(data.get("day", 1)))
	minutes_of_day = clampf(float(data.get("minutes_of_day", START_MINUTES)), START_MINUTES, END_MINUTES - 0.1)
	var new_period_id: String = get_period_id()
	var period_did_change: bool = (new_period_id != _current_period_id)
	_current_period_id = new_period_id
	var total_min: int = int(floor(minutes_of_day))
	_last_emitted_minute = total_min
	time_updated.emit(day, total_min / 60, total_min % 60, _current_period_id, get_period_name())
	if period_did_change:
		period_changed.emit(_current_period_id, get_period_name(), day)

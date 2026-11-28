class_name ContentDB
extends RefCounted
## Loads all game content (news, decisions, days, notes) from res://data/*.json
## into typed Resources.
##
## Best practice (Ch. 11 "Externalizing data with JSON" + "Zero-Trust"):
## content lives outside code so it can be balanced without touching GDScript,
## and every field is validated before it becomes game data. Bad entries are
## skipped with a warning instead of crashing the game.

const NEWS_PATH: String = "res://data/news.json"
const DECISIONS_PATH: String = "res://data/decisions.json"
const DAYS_PATH: String = "res://data/days.json"
const NOTES_PATH: String = "res://data/notes.json"

const VALID_STATS: Array[String] = ["loyalty", "money", "readership"]
const VALID_OPS: Array[String] = [">", ">=", "<", "<=", "=="]

var news: Array[NewsData] = []
var decisions: Array[DecisionData] = []
var days: Dictionary[String, DayData] = {}
var notes: Dictionary[String, NoteData] = {}
var start_day: String = "D1"


func load_all() -> bool:
	news.clear()
	decisions.clear()
	days.clear()
	notes.clear()
	_load_news(_read_json(NEWS_PATH))
	_load_decisions(_read_json(DECISIONS_PATH))
	_load_days(_read_json(DAYS_PATH))
	_load_notes(_read_json(NOTES_PATH))
	var ok: bool = not news.is_empty() and days.has(start_day)
	if not ok:
		push_error("ContentDB: content failed to load - check res://data/*.json")
	return ok


func get_news_by_topic(topic: String) -> Array[NewsData]:
	var result: Array[NewsData] = []
	for item: NewsData in news:
		if item.topic == topic:
			result.append(item)
	return result


func get_decisions_by_kind(kind: String) -> Array[DecisionData]:
	var result: Array[DecisionData] = []
	for item: DecisionData in decisions:
		if item.kind == kind:
			result.append(item)
	return result


func get_decision(decision_id: String) -> DecisionData:
	for item: DecisionData in decisions:
		if item.id == decision_id:
			return item
	return null


func get_day(day_id: String) -> DayData:
	return days.get(day_id)


# --- parsing --------------------------------------------------------------

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("ContentDB: missing file %s" % path)
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		push_error("ContentDB: %s line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	var data: Variant = json.get_data()
	if typeof(data) != TYPE_DICTIONARY:
		push_error("ContentDB: %s must contain a JSON object" % path)
		return {}
	return data


func _load_news(root: Dictionary) -> void:
	for entry: Variant in root.get("news", []):
		if typeof(entry) != TYPE_DICTIONARY or not _has_strings(entry, ["id", "topic", "title"]):
			push_warning("ContentDB: skipping invalid news entry %s" % str(entry))
			continue
		var item: NewsData = NewsData.new()
		item.id = entry["id"]
		item.topic = String(entry["topic"]).to_upper()
		item.title = entry["title"]
		item.body = str(entry.get("body", ""))
		item.loyalty = _to_int(entry.get("loyalty", 0))
		item.money = _to_int(entry.get("money", 0))
		item.readership = _to_int(entry.get("readership", 0))
		news.append(item)


func _load_decisions(root: Dictionary) -> void:
	for entry: Variant in root.get("decisions", []):
		if typeof(entry) != TYPE_DICTIONARY or not _has_strings(entry, ["id", "kind", "title"]):
			push_warning("ContentDB: skipping invalid decision %s" % str(entry))
			continue
		var kind: String = String(entry["kind"]).to_upper()
		if kind not in ["ONCE", "CONTINUOUS"]:
			push_warning("ContentDB: decision %s has unknown kind %s" % [entry["id"], kind])
			continue
		var item: DecisionData = DecisionData.new()
		item.id = entry["id"]
		item.kind = kind
		item.title = entry["title"]
		item.body = str(entry.get("body", ""))
		var cost: Variant = entry.get("cost", {})
		if typeof(cost) == TYPE_DICTIONARY:
			item.cost = Vector3i(_to_int(cost.get("loyalty", 0)), _to_int(cost.get("money", 0)), _to_int(cost.get("readership", 0)))
		for effect: Variant in entry.get("effects", []):
			if typeof(effect) == TYPE_STRING and Effects.is_known(effect):
				item.effects.append(effect)
			else:
				push_warning("ContentDB: decision %s has unknown effect %s" % [item.id, str(effect)])
		decisions.append(item)


func _load_days(root: Dictionary) -> void:
	start_day = str(root.get("start_day", "D1"))
	var raw_days: Variant = root.get("days", {})
	if typeof(raw_days) != TYPE_DICTIONARY:
		return
	for day_id: String in raw_days:
		var entry: Variant = raw_days[day_id]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var day: DayData = DayData.new()
		day.id = day_id
		day.is_ending = bool(entry.get("ending", false))
		day.ending_text = str(entry.get("ending_text", ""))
		day.briefing = str(entry.get("briefing", ""))
		day.next_pass = str(entry.get("next_pass", ""))
		day.next_fail = str(entry.get("next_fail", day.next_pass))
		var quota: Variant = entry.get("news", {})
		if typeof(quota) == TYPE_DICTIONARY:
			for topic: String in quota:
				day.news_quota[topic.to_upper()] = maxi(0, _to_int(quota[topic]))
		var dquota: Variant = entry.get("decisions", {})
		if typeof(dquota) == TYPE_DICTIONARY:
			for kind: String in dquota:
				day.decision_quota[kind.to_upper()] = maxi(0, _to_int(dquota[kind]))
		for modifier: Variant in entry.get("modifiers", []):
			if typeof(modifier) == TYPE_STRING and LayoutScorer.is_known_modifier(modifier):
				day.modifiers.append(modifier)
			else:
				push_warning("ContentDB: day %s has unknown modifier %s" % [day_id, str(modifier)])
		for note_id: Variant in entry.get("notes", []):
			if typeof(note_id) == TYPE_STRING:
				day.note_ids.append(note_id)
		for cond: Variant in entry.get("conditions", []):
			if typeof(cond) == TYPE_DICTIONARY and str(cond.get("stat", "")) in VALID_STATS and str(cond.get("op", "")) in VALID_OPS:
				day.conditions.append({"stat": str(cond["stat"]), "op": str(cond["op"]), "value": _to_int(cond.get("value", 0))})
			else:
				push_warning("ContentDB: day %s has an invalid condition %s" % [day_id, str(cond)])
		days[day_id] = day
	# Second pass: make sure every branch points at an existing day.
	for day: DayData in days.values():
		if day.is_ending:
			continue
		for target: String in [day.next_pass, day.next_fail]:
			if not days.has(target):
				push_warning("ContentDB: day %s points to missing day '%s'" % [day.id, target])


func _load_notes(root: Dictionary) -> void:
	for entry: Variant in root.get("notes", []):
		if typeof(entry) != TYPE_DICTIONARY or not _has_strings(entry, ["id", "title"]):
			continue
		var note: NoteData = NoteData.new()
		note.id = entry["id"]
		note.title = entry["title"]
		note.body = str(entry.get("body", ""))
		notes[note.id] = note


static func _has_strings(entry: Dictionary, keys: Array[String]) -> bool:
	for key: String in keys:
		if typeof(entry.get(key)) != TYPE_STRING or String(entry[key]).is_empty():
			return false
	return true


## JSON numbers arrive as floats; anything non-numeric becomes 0.
static func _to_int(value: Variant) -> int:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return int(value)
	return 0

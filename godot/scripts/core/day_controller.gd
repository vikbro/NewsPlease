class_name DayController
extends RefCounted
## Domain logic for one working day (port of game/model/level.py).
## Generates what arrives on the desk, resolves memos, and settles the day.
##
## Best practice (Ch. 12 "Domain Logic Layer"): mutates the injected
## PlayerState, never touches the Scene Tree or UI. Presentation calls it
## ("call down") and reads the returned report.

var player: PlayerState
var content: ContentDB
var day: DayData
var rng: RandomNumberGenerator

var _pending_one_time: Array[DecisionData] = []
var _resolved: Dictionary[String, bool] = {}


func _init(p_player: PlayerState, p_content: ContentDB, p_rng: RandomNumberGenerator = null) -> void:
	player = p_player
	content = p_content
	rng = p_rng if p_rng else RandomNumberGenerator.new()
	day = content.get_day(player.day_id)
	if day == null:
		push_error("DayController: unknown day '%s', falling back to start day" % player.day_id)
		player.day_id = content.start_day
		day = content.get_day(player.day_id)


## Ordered list of things that land on the desk today.
## Each entry: {"type": "note" | "news" | "decision", "data": Resource}
func build_arrivals() -> Array[Dictionary]:
	var arrivals: Array[Dictionary] = []
	for note_id: String in day.note_ids:
		var note: NoteData = content.notes.get(note_id)
		if note:
			arrivals.append({"type": "note", "data": note})

	var mixed: Array[Dictionary] = []
	for news_item: NewsData in pick_news():
		mixed.append({"type": "news", "data": news_item})
	for decision: DecisionData in pick_decisions():
		mixed.append({"type": "decision", "data": decision})
	_shuffle(mixed)
	arrivals.append_array(mixed)
	return arrivals


## No duplicates within a day; stories may repeat across days (as in Python).
func pick_news() -> Array[NewsData]:
	var picked: Array[NewsData] = []
	for topic: String in day.news_quota:
		var pool: Array[NewsData] = content.get_news_by_topic(topic)
		_shuffle(pool)
		for i: int in mini(day.news_quota[topic], pool.size()):
			picked.append(pool[i])
	return picked


## A memo is only ever offered once per playthrough.
func pick_decisions() -> Array[DecisionData]:
	var picked: Array[DecisionData] = []
	for kind: String in day.decision_quota:
		var pool: Array[DecisionData] = content.get_decisions_by_kind(kind).filter(
			func(d: DecisionData) -> bool: return d.id not in player.used_decision_ids)
		_shuffle(pool)
		for i: int in mini(day.decision_quota[kind], pool.size()):
			picked.append(pool[i])
			player.used_decision_ids.append(pool[i].id)
	return picked


func resolve_decision(decision: DecisionData, accepted: bool) -> void:
	if _resolved.has(decision.id):
		return
	_resolved[decision.id] = accepted
	if not accepted:
		return
	if decision.kind == "ONCE":
		_pending_one_time.append(decision)
	elif decision.id not in player.continuous_expense_ids:
		player.continuous_expense_ids.append(decision.id)
	for effect: String in decision.effects:
		Effects.apply(effect, player)


## Settle the day: expenses, page result, branching. Returns a report for the UI.
func finish_day(placements: Array[ArticlePlacement]) -> Dictionary:
	var before: Vector3i = Vector3i(player.loyalty, player.money, player.readership)

	var expense_lines: Array[Dictionary] = []
	var expenses: Vector3i = Vector3i.ZERO
	for decision: DecisionData in _pending_one_time:
		expenses -= decision.cost
		expense_lines.append({"title": decision.title, "kind": "ONCE", "delta": -decision.cost})
	_pending_one_time.clear()
	for decision_id: String in player.continuous_expense_ids:
		var decision: DecisionData = content.get_decision(decision_id)
		if decision:
			expenses -= decision.cost
			expense_lines.append({"title": decision.title, "kind": "CONTINUOUS", "delta": -decision.cost})
	player.apply_delta(expenses)

	var page: Dictionary = LayoutScorer.score(placements, player.grid_size, day.modifiers, player.allow_coloured_articles)
	player.apply_delta(page["total"])

	var condition_results: Array[Dictionary] = evaluate_conditions()
	var passed: bool = condition_results.all(func(c: Dictionary) -> bool: return c["passed"])
	var next_id: String = day.next_pass if passed else day.next_fail
	if day.conditions.is_empty():
		next_id = day.next_pass

	var finished_day: String = day.id
	player.day_id = next_id
	player.days_played += 1

	return {
		"day_id": finished_day,
		"before": before,
		"after": Vector3i(player.loyalty, player.money, player.readership),
		"page": page,
		"expense_lines": expense_lines,
		"expenses": expenses,
		"conditions": condition_results,
		"passed": passed,
		"next_day_id": next_id,
	}


func evaluate_conditions() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for cond: Dictionary in day.conditions:
		var value: int = player.get_stat(cond["stat"])
		results.append({
			"stat": cond["stat"],
			"op": cond["op"],
			"target": cond["value"],
			"value": value,
			"passed": compare(value, cond["op"], cond["value"]),
		})
	return results


static func compare(value: int, op: String, target: int) -> bool:
	match op:
		">":
			return value > target
		">=":
			return value >= target
		"<":
			return value < target
		"<=":
			return value <= target
		"==":
			return value == target
	return false


## Fisher-Yates with our own RNG so tests can be seeded.
func _shuffle(array: Array) -> void:
	for i: int in range(array.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = array[i]
		array[i] = array[j]
		array[j] = tmp

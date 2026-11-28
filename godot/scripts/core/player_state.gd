class_name PlayerState
extends RefCounted
## Everything that persists between days (port of game/model/player.py).
##
## Best practice (Ch. 12 "Pure Data Layer"): a passive container extending
## RefCounted, outside the Scene Tree, so saving is just to_dict()/from_dict().
## It is injected into the screens that need it (Ch. 5 "dependency injection")
## instead of living in a global Autoload (avoids the God Object anti-pattern).

const DEFAULT_GRID: Vector2i = Vector2i(3, 5) # columns x rows (Python: 5 rows, 3 cols)
const SAVE_VERSION: int = 1

# Core stats
var loyalty: int = 0
var money: int = 0
var readership: int = 0
var day_id: String = "D1"
var days_played: int = 0

# Upgrades
var grid_size: Vector2i = DEFAULT_GRID
var show_loyalty: bool = false
var show_money: bool = false
var show_readership: bool = false
var allow_small_news: bool = true
var allow_medium_news: bool = false
var allow_large_news: bool = false
var allow_coloured_articles: bool = false
var allow_clock: bool = false
var allow_pause: bool = false
var work_hours: int = 12

# Story flags (has_rebellion_connection, is_rebellious, ...)
var story_flags: Dictionary[String, bool] = {}

# Decision bookkeeping
var used_decision_ids: Array[String] = []
var continuous_expense_ids: Array[String] = []


func get_stat(stat: String) -> int:
	match stat:
		"loyalty":
			return loyalty
		"money":
			return money
		"readership":
			return readership
	return 0


func apply_delta(delta: Vector3i) -> void:
	loyalty += delta.x
	money += delta.y
	readership += delta.z


func is_stat_visible(stat: String) -> bool:
	match stat:
		"loyalty":
			return show_loyalty
		"money":
			return show_money
		"readership":
			return show_readership
	return false


func can_print_size(size_code: String) -> bool:
	match size_code:
		ArticleSize.SMALL:
			return allow_small_news
		ArticleSize.MEDIUM:
			return allow_medium_news
		ArticleSize.LARGE:
			return allow_large_news
	return false


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"loyalty": loyalty,
		"money": money,
		"readership": readership,
		"day_id": day_id,
		"days_played": days_played,
		"grid_cols": grid_size.x,
		"grid_rows": grid_size.y,
		"show_loyalty": show_loyalty,
		"show_money": show_money,
		"show_readership": show_readership,
		"allow_small_news": allow_small_news,
		"allow_medium_news": allow_medium_news,
		"allow_large_news": allow_large_news,
		"allow_coloured_articles": allow_coloured_articles,
		"allow_clock": allow_clock,
		"allow_pause": allow_pause,
		"work_hours": work_hours,
		"story_flags": story_flags.duplicate(),
		"used_decision_ids": used_decision_ids.duplicate(),
		"continuous_expense_ids": continuous_expense_ids.duplicate(),
	}


## Zero-Trust load: every field falls back to its default if missing/wrong type.
static func from_dict(data: Dictionary) -> PlayerState:
	var state: PlayerState = PlayerState.new()
	state.loyalty = _int(data, "loyalty", 0)
	state.money = _int(data, "money", 0)
	state.readership = _int(data, "readership", 0)
	state.day_id = str(data.get("day_id", "D1"))
	state.days_played = _int(data, "days_played", 0)
	state.grid_size = Vector2i(clampi(_int(data, "grid_cols", DEFAULT_GRID.x), 1, 12), clampi(_int(data, "grid_rows", DEFAULT_GRID.y), 1, 12))
	state.show_loyalty = bool(data.get("show_loyalty", false))
	state.show_money = bool(data.get("show_money", false))
	state.show_readership = bool(data.get("show_readership", false))
	state.allow_small_news = bool(data.get("allow_small_news", true))
	state.allow_medium_news = bool(data.get("allow_medium_news", false))
	state.allow_large_news = bool(data.get("allow_large_news", false))
	state.allow_coloured_articles = bool(data.get("allow_coloured_articles", false))
	state.allow_clock = bool(data.get("allow_clock", false))
	state.allow_pause = bool(data.get("allow_pause", false))
	state.work_hours = clampi(_int(data, "work_hours", 12), 1, 24)
	var flags: Variant = data.get("story_flags", {})
	if typeof(flags) == TYPE_DICTIONARY:
		for key: Variant in flags:
			state.story_flags[str(key)] = bool(flags[key])
	for id: Variant in data.get("used_decision_ids", []):
		state.used_decision_ids.append(str(id))
	for id: Variant in data.get("continuous_expense_ids", []):
		state.continuous_expense_ids.append(str(id))
	return state


static func _int(data: Dictionary, key: String, fallback: int) -> int:
	var value: Variant = data.get(key, fallback)
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return int(value)
	return fallback

extends SceneTree
## Headless tests for the domain layer (no UI needed).
## Run:  godot --headless --path godot -s res://scripts/tests/run_tests.gd
##
## Best practice (Ch. 12): because data, logic and presentation are separated,
## the rules can be tested by handing them a plain PlayerState.

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	test_content_loads()
	test_grid_model()
	test_footprints()
	test_scorer_sizes_and_headline()
	test_scorer_modifiers()
	test_day_branching()
	test_decisions_and_expenses()
	test_save_round_trip()
	print("\n%d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + label)
	else:
		print("ok   " + label)


func _content() -> ContentDB:
	var db: ContentDB = ContentDB.new()
	db.load_all()
	return db


func test_content_loads() -> void:
	var db: ContentDB = _content()
	check(db.news.size() >= 19, "news loaded (%d)" % db.news.size())
	check(db.decisions.size() == 11, "decisions loaded (%d)" % db.decisions.size())
	check(db.days.size() == 14, "days loaded (%d)" % db.days.size())
	check(db.get_day("END4").is_ending, "END4 is an ending")
	check(db.get_day("DL2").modifiers == ["size_matters"], "DL2 has size_matters")


func test_grid_model() -> void:
	var grid: GridModel = GridModel.new(Vector2i(3, 5))
	check(grid.empty_count() == 15, "fresh grid empty")
	check(grid.place(1, Rect2i(0, 0, 2, 2)), "place L at 0,0")
	check(not grid.can_place(Rect2i(1, 1, 1, 1)), "overlap rejected")
	check(not grid.can_place(Rect2i(2, 4, 2, 1)), "out of bounds rejected")
	check(grid.can_place(Rect2i(0, 0, 2, 2), 1), "can re-place onto own cells")
	check(grid.place(2, Rect2i(2, 0, 1, 2)), "place rotated M at 2,0")
	check(grid.empty_count() == 9, "empty count after two pieces")
	check(grid.piece_at(Vector2i(2, 1)) == 2, "piece_at")
	grid.remove(1)
	check(grid.empty_count() == 13 and grid.can_place(Rect2i(0, 0, 2, 2)), "remove frees cells")


func test_footprints() -> void:
	check(ArticleSize.footprint("M") == Vector2i(2, 1), "M footprint")
	check(ArticleSize.footprint("M", true) == Vector2i(1, 2), "M rotated")
	check(ArticleSize.footprint("L") == Vector2i(2, 2), "L footprint")


func _news(l: int, m: int, r: int, topic: String = "WEATHER") -> NewsData:
	var n: NewsData = NewsData.new()
	n.id = "t%d%d%d" % [l, m, r]
	n.topic = topic
	n.title = n.id
	n.loyalty = l
	n.money = m
	n.readership = r
	return n


func test_scorer_sizes_and_headline() -> void:
	var placements: Array[ArticlePlacement] = [
		ArticlePlacement.new(_news(10, 0, 10), "S", Rect2i(0, 0, 1, 1)),
		ArticlePlacement.new(_news(10, 0, 10), "L", Rect2i(0, 1, 2, 2)),
	]
	check(LayoutScorer.find_headline_index(placements) == 1, "largest story is headline")
	var result: Dictionary = LayoutScorer.score(placements, Vector2i(3, 5), [], false)
	var lines: Array = result["lines"]
	check(lines[0]["delta"] == Vector3i(10, 0, 10), "S is x1")
	check(lines[1]["delta"] == Vector3i(38, 0, 38), "L headline is x2.5 x1.5 (=37.5 -> 38)")
	check(result["empty_cells"] == 10, "10 empty cells")
	check(result["empty_penalty"] == Vector3i(0, 0, -5), "empty penalty -5 readership")
	check(result["total"] == Vector3i(48, 0, 43), "total")

	var ties: Array[ArticlePlacement] = [
		ArticlePlacement.new(_news(1, 0, 1), "S", Rect2i(2, 3, 1, 1)),
		ArticlePlacement.new(_news(1, 0, 1), "S", Rect2i(1, 0, 1, 1)),
	]
	check(LayoutScorer.find_headline_index(ties) == 1, "tie -> highest on page")

	var negative: Array[ArticlePlacement] = [ArticlePlacement.new(_news(-10, 0, 16), "M", Rect2i(0, 0, 2, 1))]
	var neg_result: Dictionary = LayoutScorer.score(negative, Vector2i(2, 1), [], false)
	check(neg_result["lines"][0]["delta"].x == -24, "size amplifies negative loyalty")


func test_scorer_modifiers() -> void:
	var placements: Array[ArticlePlacement] = [ArticlePlacement.new(_news(4, 0, 4, "WEATHER"), "M", Rect2i(0, 0, 2, 1))]
	var plain: Dictionary = LayoutScorer.score(placements, Vector2i(2, 1), [], false)
	var big: Dictionary = LayoutScorer.score(placements, Vector2i(2, 1), ["size_matters"], false)
	var enc: Dictionary = LayoutScorer.score(placements, Vector2i(2, 1), ["encourage_weather"], false)
	check(plain["total"].x == 10, "M headline 4*1.6*1.5=9.6 -> 10")
	check(big["total"].x == 13, "size_matters M 4*2.2*1.5=13.2 -> 13")
	check(enc["total"].x == 14, "encourage_weather (4+2)*2.4=14.4 -> 14")
	var large: Array[ArticlePlacement] = [ArticlePlacement.new(_news(2, 0, 2), "L", Rect2i(0, 0, 2, 2))]
	var colour: Dictionary = LayoutScorer.score(large, Vector2i(2, 2), [], true)
	check(colour["total"] == Vector3i(8, 0, 11), "colour print boosts large readership")


func test_day_branching() -> void:
	var db: ContentDB = _content()
	var player: PlayerState = PlayerState.new()
	player.loyalty = 20
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	var controller: DayController = DayController.new(player, db, rng)
	var arrivals: Array[Dictionary] = controller.build_arrivals()
	var news_count: int = arrivals.filter(func(a: Dictionary) -> bool: return a["type"] == "news").size()
	check(news_count == 3, "D1 delivers 3 stories")
	check(arrivals[0]["type"] == "note", "D1 starts with a tutorial note")
	var report: Dictionary = controller.finish_day([])
	check(report["passed"] and player.day_id == "DR2", "loyalty > 10 -> DR2")

	var player2: PlayerState = PlayerState.new()
	var controller2: DayController = DayController.new(player2, db, rng)
	controller2.build_arrivals()
	controller2.finish_day([])
	check(player2.day_id == "DL2", "loyalty <= 10 -> DL2")
	var controller3: DayController = DayController.new(player2, db, rng)
	controller3.finish_day([])
	check(player2.day_id == "DL3", "unconditional day goes to next_pass")


func test_decisions_and_expenses() -> void:
	var db: ContentDB = _content()
	var player: PlayerState = PlayerState.new()
	var controller: DayController = DayController.new(player, db)
	controller.resolve_decision(db.get_decision("cont_medium_news"), true)
	controller.resolve_decision(db.get_decision("once_loyalty_meter"), true)
	controller.resolve_decision(db.get_decision("once_clock"), false)
	check(player.allow_medium_news and player.show_loyalty, "effects applied immediately")
	check(not player.allow_clock, "rejected memo has no effect")
	var report: Dictionary = controller.finish_day([])
	check(report["expenses"] == Vector3i(0, -70, 0), "day 1 expenses: 50 continuous + 20 once")
	var controller2: DayController = DayController.new(player, db)
	var report2: Dictionary = controller2.finish_day([])
	check(report2["expenses"] == Vector3i(0, -50, 0), "next day only the continuous cost")
	controller2.resolve_decision(db.get_decision("cont_bigger_paper"), true)
	check(player.grid_size == Vector2i(4, 6), "enlarge_paper grows the page")


func test_save_round_trip() -> void:
	var player: PlayerState = PlayerState.new()
	player.loyalty = 7
	player.money = -30
	player.day_id = "DR3"
	player.allow_large_news = true
	player.grid_size = Vector2i(4, 6)
	player.used_decision_ids = ["a", "b"]
	player.story_flags["is_rebellious"] = true
	var json_text: String = JSON.stringify(player.to_dict())
	var restored: PlayerState = PlayerState.from_dict(JSON.parse_string(json_text))
	check(restored.loyalty == 7 and restored.money == -30, "stats survive save")
	check(restored.day_id == "DR3" and restored.grid_size == Vector2i(4, 6), "day + grid survive save")
	check(restored.allow_large_news and restored.story_flags.get("is_rebellious", false), "upgrades + flags survive")
	check(restored.used_decision_ids.size() == 2, "used decisions survive")
	var garbage: PlayerState = PlayerState.from_dict({"loyalty": "lots", "grid_cols": 999})
	check(garbage.loyalty == 0 and garbage.grid_size.x == 12, "zero-trust load sanitises bad data")

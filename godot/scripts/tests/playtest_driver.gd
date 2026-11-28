extends Node
## Automated playtest: boots main.tscn, plays through days with simulated mouse
## input and saves screenshots to user://playtest/ (needs a display, e.g. xvfb).
## Run:  xvfb-run godot --path godot res://scenes/tests/playtest.tscn

const OUT_DIR: String = "user://playtest/"
var main: Main
var _failures: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	_run.call_deferred()


func _run() -> void:
	_pm().delete_save()
	main = load("res://scenes/main/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await _frames(10)
	await _shot("01_menu")

	main.start_new_game()
	await _frames(5)
	await _shot("02_briefing")

	Engine.time_scale = 6.0
	main.show_desk()
	await _frames(3)
	var desk: Desk = main._screen_node
	await _wait_for_arrivals(desk)
	Engine.time_scale = 1.0
	await _frames(5)
	await _shot("03_desk_day1_arrived")

	# Answer memos: approve everything.
	for memo: Node in desk._memo_column.get_children():
		if memo is MemoCard:
			(memo as MemoCard)._approve.pressed.emit()
	await get_tree().create_timer(1.2).timeout

	# Place every story at size S through real mouse input.
	var cards: Array[EnvelopeCard] = _cards(desk)
	_check(cards.size() == 3, "day 1 delivered 3 envelopes")
	var target_cells: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 2), Vector2i(2, 4)]
	for i: int in cards.size():
		cards[i]._size_buttons["S"].pressed.emit()
		await _frames(2)
		_check(desk._held != null, "piece in hand after choosing size")
		await _click_cell(desk, target_cells[i], Vector2i.ONE)
	_check(desk._grid.get_placements().size() == 3, "3 stories on the page")
	# Overlap must be rejected.
	if cards.size() > 0:
		desk._on_piece_clicked(desk._grid._pieces.values()[0])
		await _frames(2)
		await _hover_cell(desk, Vector2i(0, 2), Vector2i.ONE)
		await _shot("04_invalid_preview")
		await _click_cell(desk, Vector2i(0, 2), Vector2i.ONE)
		_check(desk._held != null, "overlapping drop rejected, still in hand")
		await _click_cell(desk, Vector2i(0, 0), Vector2i.ONE)
	await _shot("05_day1_page")

	desk._print_button.pressed.emit()
	await _frames(5)
	_check(main.current_screen == Main.Screen.REPORT, "report shown after printing")
	await _shot("06_report_day1")
	_check(_pm().has_save(), "game saved after the day")

	# --- Day 2 with upgrades to show sizes, rotation and headline ---
	main.player.allow_medium_news = true
	main.player.allow_large_news = true
	main.player.show_loyalty = true
	main.player.show_money = true
	main.player.show_readership = true
	main.player.allow_clock = true
	main._show_day_or_ending()
	await _frames(3)
	await _shot("07_briefing_day2")
	Engine.time_scale = 8.0
	main.show_desk()
	await _frames(3)
	desk = main._screen_node
	await _wait_for_arrivals(desk)
	Engine.time_scale = 1.0
	for memo: Node in desk._memo_column.get_children():
		if memo is MemoCard:
			(memo as MemoCard)._reject.pressed.emit()
	await get_tree().create_timer(1.2).timeout
	cards = _cards(desk)
	_check(cards.size() == 6, "day 2 delivered 6 envelopes")
	# L at top-left, rotated M on the right, the rest S.
	cards[0]._size_buttons["L"].pressed.emit()
	await _frames(2)
	await _click_cell(desk, Vector2i(0, 0), Vector2i(2, 2))
	cards[1]._size_buttons["M"].pressed.emit()
	await _frames(2)
	_press_rotate()
	await _frames(2)
	_check(desk._held.footprint() == Vector2i(1, 2), "right-click rotates medium to 1x2")
	await _click_cell(desk, Vector2i(2, 0), Vector2i(1, 2))
	cards[2]._size_buttons["M"].pressed.emit()
	await _frames(2)
	await _click_cell(desk, Vector2i(0, 2), Vector2i(2, 1))
	cards[3]._size_buttons["S"].pressed.emit()
	await _frames(2)
	await _hover_cell(desk, Vector2i(2, 2), Vector2i.ONE)
	await _shot("08_day2_holding")
	await _click_cell(desk, Vector2i(2, 2), Vector2i.ONE)
	var placements: Array[ArticlePlacement] = desk._grid.get_placements()
	_check(placements.size() == 4, "4 stories placed on day 2")
	var headline: int = LayoutScorer.find_headline_index(placements)
	_check(headline >= 0 and placements[headline].size_code == "L", "large story is the headline")
	await _shot("09_day2_page")
	desk._print_button.pressed.emit()
	await _frames(5)
	await _shot("10_report_day2")

	# --- Jump to an ending ---
	main.player.day_id = "END4"
	main._show_day_or_ending()
	await _frames(3)
	await _shot("11_ending")
	_check(not _pm().has_save(), "save cleared at an ending")

	print("PLAYTEST %s (%d failures). Screenshots in %s" % ["PASSED" if _failures == 0 else "FAILED", _failures, ProjectSettings.globalize_path(OUT_DIR)])
	get_tree().quit(1 if _failures > 0 else 0)


func _cards(desk: Desk) -> Array[EnvelopeCard]:
	var cards: Array[EnvelopeCard] = []
	for child: Node in desk._envelope_list.get_children():
		if child is EnvelopeCard and (child as EnvelopeCard).visible:
			cards.append(child)
	return cards


func _wait_for_arrivals(desk: Desk) -> void:
	var guard: int = 0
	while desk._arrival_index < desk._arrivals.size() and guard < 2000:
		await get_tree().process_frame
		guard += 1


func _cell_center(desk: Desk, cell: Vector2i, fp: Vector2i) -> Vector2:
	return desk._grid.cell_to_global(cell) + Vector2(fp) * desk._grid.cell_size * 0.5


func _hover_cell(desk: Desk, cell: Vector2i, fp: Vector2i) -> void:
	var pos: Vector2 = _cell_center(desk, cell, fp)
	get_tree().root.warp_mouse(pos)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	get_tree().root.push_input(motion)
	await _frames(3)


func _click_cell(desk: Desk, cell: Vector2i, fp: Vector2i) -> void:
	await _hover_cell(desk, cell, fp)
	var pos: Vector2 = _cell_center(desk, cell, fp)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = pos
		click.global_position = pos
		get_tree().root.push_input(click)
		await _frames(1)
	await _frames(2)


func _press_rotate() -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = get_tree().root.get_mouse_position()
	get_tree().root.push_input(click)


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	print("shot ", name)
	await RenderingServer.frame_post_draw
	var image: Image = get_tree().root.get_texture().get_image()
	image.save_png(OUT_DIR + name + ".png")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("ok   " + label)
	else:
		_failures += 1
		printerr("FAIL: " + label)


## Autoload names are not compile-time identifiers inside a SceneTree script.
func _pm() -> Node:
	return PersistenceManager

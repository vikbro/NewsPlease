class_name Desk
extends Control
## The editor's desk for one working day (port of game/ui/level/level_ui.py).
##
## Flow: stories/memos arrive over time -> pick a size on an envelope -> the
## article is "in hand" -> click a spot on the page to place it (Dredge-style
## grid inventory) -> SEND TO PRINT (or the shift ends) -> day_finished(report).
##
## Best practice (Ch. 6 "Call Down, Signal Up"): the Desk calls down into its
## children (NewsGrid, cards) and listens to their signals; it reports upward to
## Main only via its own signals. Domain math is delegated to DayController.

signal day_finished(report: Dictionary)
signal quit_requested

const PAPER_NAME: String = "THE DAILY TRUTH"
const SECONDS_PER_WORK_HOUR: float = 10.0
const SHIFT_START_HOUR: int = 8
const FIRST_ARRIVAL_DELAY: float = 0.6
const ARRIVAL_DELAY_RANGE: Vector2 = Vector2(1.5, 4.0)

const ENVELOPE_SCENE: PackedScene = preload("res://scenes/desk/envelope_card.tscn")
const MEMO_SCENE: PackedScene = preload("res://scenes/desk/memo_card.tscn")
const PIECE_SCENE: PackedScene = preload("res://scenes/desk/article_piece.tscn")

var player: PlayerState
var controller: DayController

var _arrivals: Array[Dictionary] = []
var _arrival_index: int = 0
var _held: ArticlePiece = null
var _cards_by_piece: Dictionary[ArticlePiece, EnvelopeCard] = {}
var _next_piece_id: int = 0
var _shift_seconds: float = 120.0
var _warned_last_hour: bool = false
var _finished: bool = false

@onready var _day_label: Label = %DayLabel
@onready var _stats_hud: StatsHud = %StatsHud
@onready var _clock_label: Label = %ClockLabel
@onready var _pause_button: Button = %PauseButton
@onready var _print_button: Button = %PrintButton
@onready var _envelope_list: VBoxContainer = %EnvelopeList
@onready var _tray_count: Label = %TrayCount
@onready var _memo_column: VBoxContainer = %MemoColumn
@onready var _grid: NewsGrid = %NewsGrid
@onready var _page_area: Control = %PageArea
@onready var _drag_layer: Control = %DragLayer
@onready var _pause_overlay: Control = %PauseOverlay
@onready var _esc_menu: Control = %EscMenu
@onready var _arrival_timer: Timer = %ArrivalTimer
@onready var _shift_timer: Timer = %ShiftTimer


## Dependency injection (Ch. 5): Main hands the Desk what it needs.
func setup(p_player: PlayerState, content: ContentDB, rng: RandomNumberGenerator = null) -> void:
	player = p_player
	controller = DayController.new(player, content, rng)


func _ready() -> void:
	_print_button.pressed.connect(_finish_day)
	_pause_button.pressed.connect(_set_paused.bind(true))
	%ResumeButton.pressed.connect(_set_paused.bind(false))
	%EscResumeButton.pressed.connect(func() -> void: _esc_menu.visible = false)
	%EscQuitButton.pressed.connect(func() -> void: quit_requested.emit())
	_arrival_timer.timeout.connect(_on_arrival_timer)
	_shift_timer.timeout.connect(_on_shift_over)
	_pause_overlay.visible = false
	_esc_menu.visible = false
	if controller:
		_begin_day()


func _begin_day() -> void:
	_day_label.text = "Day %d" % (player.days_played + 1)
	_stats_hud.show_player(player)
	_grid.configure(player.grid_size, PAPER_NAME, "Edition No. %d  -  %dx%d page" % [player.days_played + 1, player.grid_size.x, player.grid_size.y])
	_grid.position = (_page_area.size - _grid.size) * 0.5
	_pause_button.visible = player.allow_pause
	_clock_label.visible = player.allow_clock
	_shift_seconds = player.work_hours * SECONDS_PER_WORK_HOUR
	_shift_timer.start(_shift_seconds)
	_arrivals = controller.build_arrivals()
	_arrival_timer.start(FIRST_ARRIVAL_DELAY)
	_update_tray_count()


func _process(_delta: float) -> void:
	_update_clock()
	if _held:
		_update_held_piece()


# --- arrivals -------------------------------------------------------------

func _on_arrival_timer() -> void:
	if _arrival_index >= _arrivals.size():
		return
	var arrival: Dictionary = _arrivals[_arrival_index]
	_arrival_index += 1
	match arrival["type"]:
		"news":
			_spawn_envelope(arrival["data"])
		"decision":
			var memo: MemoCard = MEMO_SCENE.instantiate()
			_memo_column.add_child(memo)
			memo.setup_decision(arrival["data"], player)
			memo.resolved.connect(_on_memo_resolved)
		"note":
			var note_card: MemoCard = MEMO_SCENE.instantiate()
			_memo_column.add_child(note_card)
			note_card.setup_note(arrival["data"])
	if _arrival_index < _arrivals.size():
		# Notes come quickly one after another, the rest at a working pace.
		var next_is_note: bool = _arrivals[_arrival_index]["type"] == "note"
		_arrival_timer.start(0.3 if next_is_note else randf_range(ARRIVAL_DELAY_RANGE.x, ARRIVAL_DELAY_RANGE.y))
	_update_tray_count()


func _spawn_envelope(news: NewsData) -> void:
	var card: EnvelopeCard = ENVELOPE_SCENE.instantiate()
	_envelope_list.add_child(card)
	card.setup(news, player)
	card.size_chosen.connect(_on_size_chosen)


func _on_memo_resolved(card: MemoCard, accepted: bool) -> void:
	controller.resolve_decision(card.decision, accepted)
	EventBus.decision_resolved.emit(card.decision.id, accepted)
	_stats_hud.show_player(player)
	_pause_button.visible = player.allow_pause
	_clock_label.visible = player.allow_clock
	# Newly unlocked print sizes become available on waiting envelopes.
	for child: Node in _envelope_list.get_children():
		var envelope: EnvelopeCard = child as EnvelopeCard
		if envelope:
			envelope.setup(envelope.news, player)
	if "enlarge_paper" in card.decision.effects and accepted:
		EventBus.toast_requested.emit("Bigger paper arrives tomorrow.")


# --- holding / placing pieces ---------------------------------------------

func _on_size_chosen(card: EnvelopeCard, size_code: String) -> void:
	if _held or _finished:
		return
	var piece: ArticlePiece = PIECE_SCENE.instantiate()
	_drag_layer.add_child(piece)
	piece.setup(card.news, size_code, _next_piece_id, _grid.cell_size, player.allow_coloured_articles)
	_next_piece_id += 1
	piece.clicked.connect(_on_piece_clicked)
	_cards_by_piece[piece] = card
	card.visible = false
	_hold(piece)
	_update_tray_count()


func _on_piece_clicked(piece: ArticlePiece) -> void:
	if _held or _finished:
		return
	_grid.remove_piece(piece)
	EventBus.article_removed.emit(piece.news.id)
	piece.reparent(_drag_layer, true)
	_hold(piece)


func _hold(piece: ArticlePiece) -> void:
	_held = piece
	piece.set_held(true)
	_update_held_piece()


func _update_held_piece() -> void:
	var mouse: Vector2 = get_global_mouse_position()
	var fp: Vector2i = _held.footprint()
	if _grid.is_mouse_near_page(mouse):
		var cell: Vector2i = _grid.cell_under_mouse(fp, mouse)
		var valid: bool = _grid.can_place(_held, cell)
		_grid.show_preview(Rect2i(cell, fp), valid)
		_held.set_valid_preview(valid)
		_held.global_position = _grid.cell_to_global(cell)
	else:
		_grid.clear_preview()
		_held.set_valid_preview(true)
		_held.global_position = mouse - _held.size * 0.5


func _try_drop_held() -> void:
	var mouse: Vector2 = get_global_mouse_position()
	if not _grid.is_mouse_near_page(mouse):
		_return_held_to_tray()
		return
	var cell: Vector2i = _grid.cell_under_mouse(_held.footprint(), mouse)
	if not _grid.can_place(_held, cell):
		EventBus.toast_requested.emit("It doesn't fit there.")
		return
	var piece: ArticlePiece = _held
	_held = null
	piece.set_held(false)
	piece.set_valid_preview(true)
	_grid.add_piece(piece, cell)
	_grid.clear_preview()
	EventBus.article_placed.emit(piece.news.id, piece.size_code)


## Cancel: the story goes back into its envelope (and can be re-sized).
func _return_held_to_tray() -> void:
	var piece: ArticlePiece = _held
	_held = null
	_grid.clear_preview()
	var card: EnvelopeCard = _cards_by_piece.get(piece)
	if card:
		card.visible = true
	_cards_by_piece.erase(piece)
	piece.queue_free()
	_update_tray_count()


func _input(event: InputEvent) -> void:
	if _finished:
		return
	if _held:
		if event.is_action_pressed("rotate_article"):
			_held.toggle_rotation()
			_update_held_piece()
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_try_drop_held()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_cancel"):
			_return_held_to_tray()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and not _pause_overlay.visible:
		_esc_menu.visible = not _esc_menu.visible
		get_viewport().set_input_as_handled()


# --- clock, pause, end of day ---------------------------------------------

func _update_clock() -> void:
	if _shift_timer.is_stopped():
		return
	var elapsed: float = _shift_seconds - _shift_timer.time_left
	var hours: float = elapsed / SECONDS_PER_WORK_HOUR
	var hour: int = SHIFT_START_HOUR + int(hours)
	var minute: int = int(fmod(hours, 1.0) * 60.0) / 10 * 10
	_clock_label.text = "%02d:%02d" % [hour % 24, minute]
	var hours_left: float = _shift_timer.time_left / SECONDS_PER_WORK_HOUR
	_clock_label.add_theme_color_override("font_color", Color(0.75, 0.1, 0.1) if hours_left < 1.0 else Color(0.12, 0.1, 0.08))
	if hours_left < 1.0 and not _warned_last_hour:
		_warned_last_hour = true
		EventBus.toast_requested.emit("The bell rings. One hour until the presses roll.")


func _set_paused(value: bool) -> void:
	get_tree().paused = value
	_pause_overlay.visible = value


func _on_shift_over() -> void:
	EventBus.toast_requested.emit("Time's up! The page goes to print as it is.")
	_finish_day()


func _finish_day() -> void:
	if _finished:
		return
	if _held:
		_return_held_to_tray()
	_finished = true
	_shift_timer.stop()
	_arrival_timer.stop()
	var report: Dictionary = controller.finish_day(_grid.get_placements())
	day_finished.emit(report)


func _update_tray_count() -> void:
	var waiting: int = 0
	for child: Node in _envelope_list.get_children():
		if child is EnvelopeCard and (child as EnvelopeCard).visible:
			waiting += 1
	_tray_count.text = "%d waiting" % waiting


func _exit_tree() -> void:
	if get_tree():
		get_tree().paused = false

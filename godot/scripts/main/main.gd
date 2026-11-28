class_name Main
extends Control
## Game context / screen router (port of game/model/game.py).
##
## Best practices used:
##  * Ch. 12 "GameplayContext": Main owns the pure data (PlayerState) and the
##    content, injects them into each screen, and hands save data to the
##    PersistenceManager service.
##  * Ch. 3 "Load and free scenes dynamically": exactly one screen is alive;
##    the previous one is freed on every transition (no Scene Tree bloat).
##  * Ch. 6 "Call Down, Signal Up": screens only emit signals; Main reacts.

enum Screen { MENU, BRIEFING, DESK, REPORT, ENDING }

const MENU_SCENE: PackedScene = preload("res://scenes/ui/main_menu.tscn")
const BRIEFING_SCENE: PackedScene = preload("res://scenes/ui/briefing_screen.tscn")
const DESK_SCENE: PackedScene = preload("res://scenes/desk/desk.tscn")
const REPORT_SCENE: PackedScene = preload("res://scenes/ui/report_screen.tscn")
const ENDING_SCENE: PackedScene = preload("res://scenes/ui/ending_screen.tscn")

var content: ContentDB = ContentDB.new()
var player: PlayerState
var current_screen: Screen = Screen.MENU
var _screen_node: Control

@onready var _screen_root: Control = %ScreenRoot
@onready var _toast: Label = %Toast


func _ready() -> void:
	content.load_all()
	EventBus.toast_requested.connect(_show_toast)
	_toast.visible = false
	show_menu()


# --- transitions ----------------------------------------------------------

func show_menu() -> void:
	var menu: MainMenu = _change_screen(MENU_SCENE, Screen.MENU)
	menu.setup(PersistenceManager.has_save())
	menu.new_game_pressed.connect(start_new_game)
	menu.continue_pressed.connect(continue_game)
	menu.quit_pressed.connect(func() -> void: get_tree().quit())


func start_new_game() -> void:
	player = PlayerState.new()
	player.day_id = content.start_day
	_save()
	show_briefing()


func continue_game() -> void:
	var data: Dictionary = PersistenceManager.read_save_data()
	if data.is_empty():
		EventBus.toast_requested.emit("No valid save found.")
		return
	player = PlayerState.from_dict(data)
	if content.get_day(player.day_id) == null:
		push_warning("Save points to unknown day '%s'; restarting at %s" % [player.day_id, content.start_day])
		player.day_id = content.start_day
	_show_day_or_ending()


func show_briefing() -> void:
	var briefing: BriefingScreen = _change_screen(BRIEFING_SCENE, Screen.BRIEFING)
	briefing.setup(player, content.get_day(player.day_id))
	briefing.begin_pressed.connect(show_desk)


func show_desk() -> void:
	var desk: Desk = DESK_SCENE.instantiate()
	desk.setup(player, content) # inject before _ready
	_set_screen(desk, Screen.DESK)
	desk.day_finished.connect(_on_day_finished)
	desk.quit_requested.connect(_on_desk_quit)


func show_report(report: Dictionary) -> void:
	var report_screen: ReportScreen = _change_screen(REPORT_SCENE, Screen.REPORT)
	report_screen.setup(report, player)
	report_screen.continue_pressed.connect(_show_day_or_ending)


func show_ending() -> void:
	var ending: EndingScreen = _change_screen(ENDING_SCENE, Screen.ENDING)
	ending.setup(content.get_day(player.day_id), player)
	ending.menu_pressed.connect(show_menu)
	PersistenceManager.delete_save()


# --- handlers -------------------------------------------------------------

func _on_day_finished(report: Dictionary) -> void:
	_save() # player already advanced to the next day
	show_report(report)


## Abandoning a day throws away today's changes: reload this morning's save.
func _on_desk_quit() -> void:
	get_tree().paused = false
	show_menu()


func _show_day_or_ending() -> void:
	var day: DayData = content.get_day(player.day_id)
	if day and day.is_ending:
		show_ending()
	else:
		show_briefing()


func _save() -> void:
	PersistenceManager.write_save_data(player.to_dict())


# --- helpers --------------------------------------------------------------

func _change_screen(scene: PackedScene, screen: Screen) -> Control:
	var node: Control = scene.instantiate()
	_set_screen(node, screen)
	return node


func _set_screen(node: Control, screen: Screen) -> void:
	if is_instance_valid(_screen_node):
		_screen_node.queue_free()
	_screen_node = node
	current_screen = screen
	_screen_root.add_child(node)


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast.modulate.a = 1.0
	var tween: Tween = _toast.create_tween()
	tween.tween_interval(1.8)
	tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func() -> void: _toast.visible = false)

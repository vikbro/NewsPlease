class_name MainMenu
extends Control
## Title screen. Signals up; Main decides what each button means.

signal new_game_pressed
signal continue_pressed
signal quit_pressed

@onready var _continue_button: Button = %ContinueButton


func setup(can_continue: bool) -> void:
	if not is_node_ready():
		await ready
	_continue_button.disabled = not can_continue


func _ready() -> void:
	%NewGameButton.pressed.connect(func() -> void: new_game_pressed.emit())
	_continue_button.pressed.connect(func() -> void: continue_pressed.emit())
	%QuitButton.pressed.connect(func() -> void: quit_pressed.emit())
	%QuitButton.visible = OS.get_name() != "Web"

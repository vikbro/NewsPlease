class_name EndingScreen
extends Control
## Final screen when the day tree reaches an END node.

signal menu_pressed

@onready var _text: Label = %EndingText
@onready var _summary: Label = %SummaryLabel


func setup(day: DayData, player: PlayerState) -> void:
	if not is_node_ready():
		await ready
	_text.text = day.ending_text
	_summary.text = "Days served: %d    Loyalty %d    Money %d    Readership %d" % [
		player.days_played, player.loyalty, player.money, player.readership]


func _ready() -> void:
	%MenuButton.pressed.connect(func() -> void: menu_pressed.emit())

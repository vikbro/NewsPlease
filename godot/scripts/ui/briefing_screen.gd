class_name BriefingScreen
extends Control
## Morning briefing before a day (port of begin_level_ui.py).

signal begin_pressed

@onready var _day_title: Label = %DayTitle
@onready var _briefing: Label = %BriefingLabel
@onready var _equipment: Label = %EquipmentLabel


func setup(player: PlayerState, day: DayData) -> void:
	if not is_node_ready():
		await ready
	_day_title.text = "DAY %d" % (player.days_played + 1)
	_briefing.text = day.briefing if not day.briefing.is_empty() else "No instructions today. Do your duty."
	var sizes: PackedStringArray = []
	for code: String in ArticleSize.ALL:
		if player.can_print_size(code):
			var fp: Vector2i = ArticleSize.footprint(code)
			sizes.append("%s (%dx%d)" % [ArticleSize.display_name(code), fp.x, fp.y])
	var lines: PackedStringArray = [
		"Page: %d x %d cells" % [player.grid_size.x, player.grid_size.y],
		"Print sizes: " + ", ".join(sizes),
		"Shift: %d hours" % player.work_hours,
	]
	if player.allow_coloured_articles:
		lines.append("Colour printing available")
	_equipment.text = "\n".join(lines)


func _ready() -> void:
	%BeginButton.pressed.connect(func() -> void: begin_pressed.emit())

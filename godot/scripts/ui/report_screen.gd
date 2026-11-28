class_name ReportScreen
extends Control
## Evening report: what the page earned, what the Ministry charged
## (port of end_level_ui.py). Hidden meters stay hidden here too.

signal continue_pressed

@onready var _title: Label = %TitleLabel
@onready var _verdict: Label = %VerdictLabel
@onready var _details: RichTextLabel = %Details


func setup(report: Dictionary, player: PlayerState) -> void:
	if not is_node_ready():
		await ready
	_title.text = "EVENING REPORT - DAY %d" % player.days_played
	var assessed: bool = not (report["conditions"] as Array).is_empty()
	if assessed:
		_verdict.text = "Ministry assessment: " + ("SATISFACTORY" if report["passed"] else "UNSATISFACTORY")
		_verdict.add_theme_color_override("font_color", Color(0.15, 0.45, 0.2) if report["passed"] else Color(0.65, 0.12, 0.1))
	else:
		_verdict.text = "The Ministry has taken note of today's edition."
	_details.text = build_text(report, player)


func _ready() -> void:
	%ContinueButton.pressed.connect(func() -> void: continue_pressed.emit())


static func build_text(report: Dictionary, player: PlayerState) -> String:
	var page: Dictionary = report["page"]
	var t: String = "[table=6]"
	t += _row(["[b]Printed story[/b]", "[b]Size[/b]", "[b]x[/b]", "[b]Loyalty[/b]", "[b]Money[/b]", "[b]Readers[/b]"])
	var lines: Array = page["lines"]
	if lines.is_empty():
		t += _row(["[i]An empty page.[/i]", "", "", "", "", ""])
	for line: Dictionary in lines:
		var name: String = line["title"]
		if line["headline"]:
			name = "[color=#a01818]HEADLINE[/color] " + name
		if line.get("coloured", false):
			name += " [color=#2a6a9a](colour)[/color]"
		t += _row([name, line["size"], "%.1f" % line["multiplier"]] + _stat_cells(line["delta"], player))
	if page["empty_cells"] > 0:
		t += _row(["Blank space (%d cells)" % page["empty_cells"], "", ""] + _stat_cells(page["empty_penalty"], player))
	for expense: Dictionary in report["expense_lines"]:
		var label: String = "Ministry: %s (%s)" % [expense["title"], "once" if expense["kind"] == "ONCE" else "daily"]
		t += _row([label, "", ""] + _stat_cells(expense["delta"], player))
	t += _row(["[b]Today[/b]", "", ""] + _stat_cells(report["after"] - report["before"], player, true))
	t += _row(["[b]Total[/b]", "", ""] + _stat_cells(report["after"], player, true, false))
	t += "[/table]"
	return t


static func _stat_cells(v: Vector3i, player: PlayerState, bold: bool = false, signed: bool = true) -> Array:
	var stats: Array[String] = ["loyalty", "money", "readership"]
	var values: Array[int] = [v.x, v.y, v.z]
	var cells: Array = []
	for i: int in 3:
		var text: String = "???"
		if player.is_stat_visible(stats[i]):
			text = ("%+d" % values[i]) if signed else str(values[i])
		cells.append("[b]%s[/b]" % text if bold else text)
	return cells


static func _row(cells: Array) -> String:
	var s: String = ""
	for c: Variant in cells:
		s += "[cell padding=6,2,6,2]%s[/cell]" % str(c)
	return s

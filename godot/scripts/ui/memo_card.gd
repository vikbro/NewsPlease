class_name MemoCard
extends PanelContainer
## A Ministry memo on the desk: a decision (APPROVE / REJECT) or a plain note.

signal resolved(card: MemoCard, accepted: bool)

const STAMP_SECONDS: float = 0.7

var decision: DecisionData
var note: NoteData

@onready var _header: Label = %Header
@onready var _title: Label = %TitleLabel
@onready var _body: Label = %BodyLabel
@onready var _cost: Label = %CostLabel
@onready var _approve: Button = %ApproveButton
@onready var _reject: Button = %RejectButton
@onready var _stamp: Label = %Stamp


func setup_decision(p_decision: DecisionData, player: PlayerState) -> void:
	decision = p_decision
	if not is_node_ready():
		await ready
	_header.text = "MINISTRY MEMO - " + ("ONE-TIME" if decision.kind == "ONCE" else "DAILY")
	_title.text = decision.title
	_body.text = decision.body
	_cost.text = _format_cost(decision.cost, decision.kind, player)
	_cost.visible = not _cost.text.is_empty()
	_approve.text = "APPROVE"
	_reject.visible = true


func setup_note(p_note: NoteData) -> void:
	note = p_note
	if not is_node_ready():
		await ready
	_header.text = "NOTE"
	_title.text = note.title
	_body.text = note.body
	_cost.visible = false
	_approve.text = "GOT IT"
	_reject.visible = false


func _ready() -> void:
	_stamp.visible = false
	_approve.pressed.connect(_resolve.bind(true))
	_reject.pressed.connect(_resolve.bind(false))


func _resolve(accepted: bool) -> void:
	_approve.disabled = true
	_reject.disabled = true
	if decision:
		_stamp.text = "APPROVED" if accepted else "REJECTED"
		_stamp.add_theme_color_override("font_color", Color(0.15, 0.5, 0.2) if accepted else Color(0.7, 0.1, 0.1))
		_stamp.visible = true
		resolved.emit(self, accepted)
		await get_tree().create_timer(STAMP_SECONDS).timeout
	else:
		resolved.emit(self, accepted)
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)


static func _format_cost(cost: Vector3i, kind: String, player: PlayerState) -> String:
	var parts: PackedStringArray = []
	var names: Array[String] = ["loyalty", "money", "readership"]
	var values: Array[int] = [cost.x, cost.y, cost.z]
	for i: int in 3:
		if values[i] != 0:
			# Cost is subtracted, so a negative cost is a gain.
			parts.append("%s %+d" % [names[i].capitalize(), -values[i]])
	if parts.is_empty():
		return ""
	var when: String = "once, tonight" if kind == "ONCE" else "every night"
	var text: String = "Cost: %s (%s)" % [", ".join(parts), when]
	if cost.y > 0 and player.show_money and player.money < cost.y:
		text += "\nYou cannot really afford this."
	return text

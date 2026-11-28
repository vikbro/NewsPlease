class_name DayData
extends Resource
## One node of the branching day tree (port of game/model/day.py).
## If every condition passes -> next_pass, otherwise -> next_fail.

@export var id: String = ""
@export_multiline var briefing: String = ""
## topic -> how many stories of that topic arrive.
@export var news_quota: Dictionary[String, int] = {}
## decision kind -> how many memos of that kind arrive.
@export var decision_quota: Dictionary[String, int] = {}
## Rule modifiers for scoring, e.g. "size_matters", "encourage_weather".
@export var modifiers: Array[String] = []
@export var note_ids: Array[String] = []
## Each: {"stat": "loyalty", "op": ">", "value": 10}
@export var conditions: Array[Dictionary] = []
@export var next_pass: String = ""
@export var next_fail: String = ""
@export var is_ending: bool = false
@export_multiline var ending_text: String = ""

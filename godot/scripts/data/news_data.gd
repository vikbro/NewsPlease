class_name NewsData
extends Resource
## One news story (a "snippet" / inventory item for the newspaper canvas).
##
## Best practice (Ch. 4 "Using Resources for data"): pure data container,
## Inspector-editable, serializable, no Scene Tree overhead.

@export var id: String = ""
@export var topic: String = "WEATHER"
@export var title: String = ""
@export_multiline var body: String = ""
## Base impact of the story at size S (1 cell). Size and headline multiply this.
@export var loyalty: int = 0
@export var money: int = 0
@export var readership: int = 0


func get_base_impact() -> Vector3i:
	return Vector3i(loyalty, money, readership)

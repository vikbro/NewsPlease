class_name DecisionData
extends Resource
## A memo from a Ministry that the editor can APPROVE or REJECT.
## ONCE: cost is paid once at the end of the day.
## CONTINUOUS: cost is paid at the end of every day from now on.

@export var id: String = ""
@export_enum("ONCE", "CONTINUOUS") var kind: String = "ONCE"
@export var title: String = ""
@export_multiline var body: String = ""
## x = loyalty, y = money, z = readership (subtracted from the player).
@export var cost: Vector3i = Vector3i.ZERO
## Effect ids, applied by Effects.apply() when approved.
@export var effects: Array[String] = []

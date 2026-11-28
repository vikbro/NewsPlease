class_name StatsHud
extends HBoxContainer
## Shows loyalty / money / readership. A stat stays "???" until its meter has
## been bought from the Ministry (show_loyalty etc., as in the Python game).
## Passive presentation (Ch. 12 "Presentation Layer"): it is told what to show.

@onready var _labels: Dictionary[String, Label] = {
	"loyalty": %LoyaltyLabel,
	"money": %MoneyLabel,
	"readership": %ReadershipLabel,
}


func show_player(player: PlayerState) -> void:
	for stat: String in _labels:
		var value: String = str(player.get_stat(stat)) if player.is_stat_visible(stat) else "???"
		_labels[stat].text = "%s: %s" % [stat.capitalize(), value]

class_name Effects
extends RefCounted
## Decision consequences (port of the "Consequences" functions in dayTree.py).
## Data files refer to effects by id, so new content needs no new code.

const KNOWN: Array[String] = [
	"show_loyalty", "show_money", "show_readership",
	"allow_medium_news", "allow_large_news", "allow_coloured_articles",
	"allow_clock", "allow_pause",
	"work_hours_ten", "work_hours_eight", "work_hours_six",
	"has_rebellion_connection", "has_changed_regime",
	"has_donated_rebellion", "has_donated_party", "chose_rebellion",
	"enlarge_paper",
	"has_rebellion_records_cleaned", "has_party_records_removed",
]


static func is_known(effect_id: String) -> bool:
	return effect_id in KNOWN


static func apply(effect_id: String, player: PlayerState) -> void:
	match effect_id:
		"show_loyalty":
			player.show_loyalty = true
		"show_money":
			player.show_money = true
		"show_readership":
			player.show_readership = true
		"allow_medium_news":
			player.allow_medium_news = true
		"allow_large_news":
			player.allow_large_news = true
		"allow_coloured_articles":
			player.allow_coloured_articles = true
		"allow_clock":
			player.allow_clock = true
		"allow_pause":
			player.allow_pause = true
		"work_hours_ten":
			player.work_hours = 10
		"work_hours_eight":
			player.work_hours = 8
		"work_hours_six":
			player.work_hours = 6
		"has_rebellion_connection", "has_changed_regime", "has_donated_rebellion", "has_donated_party":
			player.story_flags[effect_id] = true
		"chose_rebellion":
			player.story_flags["is_rebellious"] = true
		"enlarge_paper":
			player.grid_size += Vector2i.ONE
		"has_rebellion_records_cleaned":
			player.story_flags["has_rebellion_records_cleaned"] = true
			player.story_flags["has_rebellion_connection"] = false
			player.story_flags["is_rebellious"] = false
			player.story_flags["has_donated_rebellion"] = false
		"has_party_records_removed":
			player.story_flags["has_party_records_removed"] = true
			player.story_flags["has_donated_party"] = false
		_:
			push_warning("Effects: unknown effect %s" % effect_id)

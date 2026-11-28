class_name TopicStyle
extends RefCounted
## Visual look per news topic. Every texture here is placeholder art (PH).

const COLOURS: Dictionary[String, Color] = {
	"WEATHER": Color(0.27, 0.47, 0.67),
	"POLITICS": Color(0.63, 0.2, 0.18),
	"AD": Color(0.27, 0.51, 0.27),
	"SPECIAL": Color(0.45, 0.35, 0.55),
}

# PH: placeholder art, replace files and keep the paths (or update them here).
const ENVELOPE_TEXTURES_PH: Dictionary[String, String] = {
	"WEATHER": "res://assets/sprites/envelopes/envelope_weather_PH.png",
	"POLITICS": "res://assets/sprites/envelopes/envelope_politics_PH.png",
	"AD": "res://assets/sprites/envelopes/envelope_ad_PH.png",
}
const ICON_TEXTURES_PH: Dictionary[String, String] = {
	"WEATHER": "res://assets/sprites/articles/topic_icon_weather_PH.png",
	"POLITICS": "res://assets/sprites/articles/topic_icon_politics_PH.png",
	"AD": "res://assets/sprites/articles/topic_icon_ad_PH.png",
}


static func colour(topic: String) -> Color:
	return COLOURS.get(topic, Color(0.4, 0.4, 0.4))


static func envelope_texture_ph(topic: String) -> Texture2D:
	return _load(ENVELOPE_TEXTURES_PH.get(topic, ENVELOPE_TEXTURES_PH["WEATHER"]))


static func icon_texture_ph(topic: String) -> Texture2D:
	return _load(ICON_TEXTURES_PH.get(topic, ICON_TEXTURES_PH["WEATHER"]))


static func _load(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

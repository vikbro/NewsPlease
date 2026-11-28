class_name EnvelopeCard
extends PanelContainer
## A story waiting in the wire tray. The editor picks a print size here,
## which spawns an ArticlePiece "in hand" (port of game/ui/envelope_ui.py).

signal size_chosen(card: EnvelopeCard, size_code: String)

var news: NewsData

@onready var _envelope_ph: TextureRect = %Envelope_PH
@onready var _topic_label: Label = %TopicLabel
@onready var _title_label: Label = %TitleLabel
@onready var _body_label: Label = %BodyLabel
@onready var _size_buttons: Dictionary[String, Button] = {
	ArticleSize.SMALL: %SmallButton,
	ArticleSize.MEDIUM: %MediumButton,
	ArticleSize.LARGE: %LargeButton,
}


func setup(p_news: NewsData, player: PlayerState) -> void:
	news = p_news
	if not is_node_ready():
		await ready
	_envelope_ph.texture = TopicStyle.envelope_texture_ph(news.topic)
	_topic_label.text = news.topic
	_topic_label.add_theme_color_override("font_color", TopicStyle.colour(news.topic))
	_title_label.text = news.title
	_body_label.text = news.body
	for code: String in _size_buttons:
		var button: Button = _size_buttons[code]
		var fp: Vector2i = ArticleSize.footprint(code)
		button.text = "%s %dx%d" % [code, fp.x, fp.y]
		var allowed: bool = player.can_print_size(code)
		button.disabled = not allowed
		button.tooltip_text = "Print %s" % ArticleSize.display_name(code) if allowed \
			else "%s printing is not authorised yet." % ArticleSize.display_name(code)


func _ready() -> void:
	for code: String in _size_buttons:
		_size_buttons[code].pressed.connect(_on_size_pressed.bind(code))


func _on_size_pressed(size_code: String) -> void:
	size_chosen.emit(self, size_code)

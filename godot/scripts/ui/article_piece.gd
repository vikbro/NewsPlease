class_name ArticlePiece
extends Panel
## A printed story on the newspaper canvas - the "inventory item".
## Its size is footprint x cell_size, so it looks exactly like what it occupies.
## Signals up (clicked) - the Desk decides what picking it up means.

signal clicked(piece: ArticlePiece)

var news: NewsData
var size_code: String = ArticleSize.SMALL
var rotated: bool = false
var piece_id: int = -1
var cell_size: float = 72.0

@onready var _topic_icon_ph: TextureRect = %TopicIcon_PH
@onready var _title_label: Label = %TitleLabel
@onready var _body_label: Label = %BodyLabel
@onready var _headline_tag: Label = %HeadlineTag
@onready var _size_tag: Label = %SizeTag


func setup(p_news: NewsData, p_size: String, p_id: int, p_cell_size: float, coloured: bool) -> void:
	news = p_news
	size_code = p_size
	piece_id = p_id
	cell_size = p_cell_size
	if not is_node_ready():
		await ready
	_topic_icon_ph.texture = TopicStyle.icon_texture_ph(news.topic)
	_title_label.text = news.title
	_body_label.text = news.body
	_size_tag.text = size_code
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.97, 0.95, 0.89)
	if coloured:
		style.bg_color = style.bg_color.lerp(TopicStyle.colour(news.topic), 0.18)
	style.border_color = TopicStyle.colour(news.topic)
	style.set_border_width_all(2)
	style.border_width_top = 5
	add_theme_stylebox_override("panel", style)
	_apply_size()
	set_headline(false)


func footprint() -> Vector2i:
	return ArticleSize.footprint(size_code, rotated)


func toggle_rotation() -> void:
	if size_code != ArticleSize.MEDIUM:
		return # S and L are square
	rotated = not rotated
	_apply_size()


func set_headline(value: bool) -> void:
	_headline_tag.visible = value


## Held = following the mouse: translucent and click-through.
func set_held(value: bool) -> void:
	modulate.a = 0.85 if value else 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE if value else Control.MOUSE_FILTER_STOP
	z_index = 10 if value else 0


func set_valid_preview(valid: bool) -> void:
	self_modulate = Color.WHITE if valid else Color(1.0, 0.6, 0.6)


func _apply_size() -> void:
	var fp: Vector2i = footprint()
	var target: Vector2 = Vector2(fp) * cell_size
	# Min size first: a Control can never be smaller than its minimum size.
	custom_minimum_size = target
	size = target
	var cells: int = fp.x * fp.y
	var font_size: int = 12 if cells == 1 else (18 if cells == 2 else 24)
	_title_label.add_theme_font_size_override("font_size", font_size)
	_body_label.visible = cells > 1
	_topic_icon_ph.visible = cells > 1
	_headline_tag.text = "* HEAD" if cells == 1 else "* HEADLINE"


func _gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		clicked.emit(self)

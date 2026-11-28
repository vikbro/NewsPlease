class_name ArticlePlacement
extends RefCounted
## A story printed on the page: which story, at what size, in which cells.

var news: NewsData
var size_code: String = ArticleSize.SMALL
var rect: Rect2i = Rect2i()


func _init(p_news: NewsData = null, p_size: String = ArticleSize.SMALL, p_rect: Rect2i = Rect2i()) -> void:
	news = p_news
	size_code = p_size
	rect = p_rect


func cell_count() -> int:
	return rect.size.x * rect.size.y

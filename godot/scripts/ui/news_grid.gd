class_name NewsGrid
extends Control
## The newspaper page: a Dredge-style grid inventory where ArticlePieces fit.
## Presentation wrapper around the pure GridModel. The Desk calls down into it;
## it never looks up the tree.

const PADDING: float = 14.0
const HEADER_HEIGHT: float = 64.0
const FOOTER_HEIGHT: float = 14.0

@export var max_cell_size: float = 76.0
## Largest area the page may take on the desk (it shrinks cells to fit upgrades).
@export var max_page_size: Vector2 = Vector2(470, 600)
## PH: placeholder paper texture.
@export var paper_texture_ph: Texture2D

var model: GridModel
var cell_size: float = 72.0
var _pieces: Dictionary[int, ArticlePiece] = {}
var _preview_rect: Rect2i = Rect2i()
var _preview_valid: bool = false
var _preview_visible: bool = false

@onready var _masthead: Label = %Masthead
@onready var _subline: Label = %Subline
@onready var _piece_layer: Control = %PieceLayer


func configure(grid_size: Vector2i, paper_name: String, subline: String) -> void:
	for piece: ArticlePiece in _pieces.values():
		piece.queue_free()
	_pieces.clear()
	model = GridModel.new(grid_size)
	var fit: Vector2 = (max_page_size - Vector2(PADDING * 2, HEADER_HEIGHT + FOOTER_HEIGHT)) / Vector2(grid_size)
	cell_size = floorf(minf(max_cell_size, minf(fit.x, fit.y)))
	custom_minimum_size = Vector2(grid_size) * cell_size + Vector2(PADDING * 2, HEADER_HEIGHT + FOOTER_HEIGHT)
	size = custom_minimum_size
	_masthead.text = paper_name
	_subline.text = subline
	_piece_layer.position = cells_origin()
	_piece_layer.size = Vector2(grid_size) * cell_size
	queue_redraw()


func cells_origin() -> Vector2:
	return Vector2(PADDING, HEADER_HEIGHT)


func cells_global_rect() -> Rect2:
	return Rect2(global_position + cells_origin(), Vector2(model.size) * cell_size)


## Cell a footprint would snap to if its centre is under the mouse.
func cell_under_mouse(fp: Vector2i, global_mouse: Vector2) -> Vector2i:
	var local: Vector2 = global_mouse - (global_position + cells_origin())
	var top_left: Vector2 = local / cell_size - Vector2(fp) * 0.5
	return Vector2i(roundi(top_left.x), roundi(top_left.y))


func is_mouse_near_page(global_mouse: Vector2) -> bool:
	return cells_global_rect().grow(cell_size * 0.5).has_point(global_mouse)


func cell_to_global(cell: Vector2i) -> Vector2:
	return global_position + cells_origin() + Vector2(cell) * cell_size


func show_preview(rect: Rect2i, valid: bool) -> void:
	_preview_rect = rect
	_preview_valid = valid
	_preview_visible = true
	queue_redraw()


func clear_preview() -> void:
	if _preview_visible:
		_preview_visible = false
		queue_redraw()


func can_place(piece: ArticlePiece, cell: Vector2i) -> bool:
	return model.can_place(Rect2i(cell, piece.footprint()), piece.piece_id)


func add_piece(piece: ArticlePiece, cell: Vector2i) -> bool:
	var rect: Rect2i = Rect2i(cell, piece.footprint())
	if not model.place(piece.piece_id, rect):
		return false
	if piece.get_parent():
		piece.reparent(_piece_layer, false)
	else:
		_piece_layer.add_child(piece)
	piece.position = Vector2(cell) * cell_size
	_pieces[piece.piece_id] = piece
	refresh_headline()
	return true


func remove_piece(piece: ArticlePiece) -> void:
	model.remove(piece.piece_id)
	_pieces.erase(piece.piece_id)
	piece.set_headline(false)
	refresh_headline()


func get_placements() -> Array[ArticlePlacement]:
	var result: Array[ArticlePlacement] = []
	for piece: ArticlePiece in _pieces.values():
		result.append(ArticlePlacement.new(piece.news, piece.size_code, model.get_rect(piece.piece_id)))
	return result


func refresh_headline() -> void:
	var ids: Array[int] = _pieces.keys()
	var placements: Array[ArticlePlacement] = []
	for id: int in ids:
		var piece: ArticlePiece = _pieces[id]
		placements.append(ArticlePlacement.new(piece.news, piece.size_code, model.get_rect(id)))
	var headline: int = LayoutScorer.find_headline_index(placements)
	for i: int in ids.size():
		_pieces[ids[i]].set_headline(i == headline)
	queue_redraw()


func _draw() -> void:
	if model == null:
		return
	var page: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(page.position + Vector2(5, 5), page.size), Color(0, 0, 0, 0.35))
	if paper_texture_ph:
		draw_texture_rect(paper_texture_ph, page, true)
	else:
		draw_rect(page, Color(0.93, 0.9, 0.84))
	draw_rect(page, Color(0.2, 0.17, 0.14), false, 2.0)
	draw_line(Vector2(PADDING, HEADER_HEIGHT - 6), Vector2(size.x - PADDING, HEADER_HEIGHT - 6), Color(0.2, 0.17, 0.14), 2.0)

	var origin: Vector2 = cells_origin()
	var cells_size: Vector2 = Vector2(model.size) * cell_size
	var line_col: Color = Color(0.55, 0.5, 0.44, 0.6)
	for x: int in range(model.size.x + 1):
		var px: float = origin.x + x * cell_size
		draw_dashed_line(Vector2(px, origin.y), Vector2(px, origin.y + cells_size.y), line_col, 1.0, 4.0)
	for y: int in range(model.size.y + 1):
		var py: float = origin.y + y * cell_size
		draw_dashed_line(Vector2(origin.x, py), Vector2(origin.x + cells_size.x, py), line_col, 1.0, 4.0)

	if _preview_visible:
		var clipped: Rect2i = _preview_rect.intersection(Rect2i(Vector2i.ZERO, model.size))
		if clipped.has_area():
			var colour: Color = Color(0.2, 0.7, 0.3, 0.35) if _preview_valid else Color(0.85, 0.2, 0.2, 0.35)
			draw_rect(Rect2(origin + Vector2(clipped.position) * cell_size, Vector2(clipped.size) * cell_size), colour)

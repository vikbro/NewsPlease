class_name GridModel
extends RefCounted
## Pure occupancy logic for the Dredge-style newspaper canvas.
## Knows nothing about Controls or the mouse, so it can be tested headless.
## Cells are addressed as Vector2i(column, row).

const EMPTY: int = -1

var size: Vector2i
var _cells: PackedInt32Array = PackedInt32Array()
var _rects: Dictionary[int, Rect2i] = {}


func _init(grid_size: Vector2i) -> void:
	size = grid_size
	_cells.resize(size.x * size.y)
	_cells.fill(EMPTY)


func is_inside(rect: Rect2i) -> bool:
	return rect.position.x >= 0 and rect.position.y >= 0 \
		and rect.end.x <= size.x and rect.end.y <= size.y


## True if every cell of rect is inside the grid and free (or owned by ignore_id).
func can_place(rect: Rect2i, ignore_id: int = EMPTY) -> bool:
	if not is_inside(rect):
		return false
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var owner_id: int = _cells[_index(Vector2i(x, y))]
			if owner_id != EMPTY and owner_id != ignore_id:
				return false
	return true


func place(piece_id: int, rect: Rect2i) -> bool:
	if not can_place(rect, piece_id):
		return false
	remove(piece_id)
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			_cells[_index(Vector2i(x, y))] = piece_id
	_rects[piece_id] = rect
	return true


func remove(piece_id: int) -> void:
	if not _rects.has(piece_id):
		return
	var rect: Rect2i = _rects[piece_id]
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			_cells[_index(Vector2i(x, y))] = EMPTY
	_rects.erase(piece_id)


func get_rect(piece_id: int) -> Rect2i:
	return _rects.get(piece_id, Rect2i())


func has_piece(piece_id: int) -> bool:
	return _rects.has(piece_id)


func piece_at(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
		return EMPTY
	return _cells[_index(cell)]


func empty_count() -> int:
	return _cells.count(EMPTY)


func total_cells() -> int:
	return size.x * size.y


func _index(cell: Vector2i) -> int:
	return cell.y * size.x + cell.x

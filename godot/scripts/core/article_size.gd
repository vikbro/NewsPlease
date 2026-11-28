class_name ArticleSize
extends RefCounted
## Print sizes and their footprints on the newspaper grid.
##
## Best practice (Ch. 5 "The stateless alternative (Static Functions)"):
## stateless helpers are static functions, not an Autoload.

const SMALL: String = "S"
const MEDIUM: String = "M"
const LARGE: String = "L"
const ALL: Array[String] = [SMALL, MEDIUM, LARGE]


## Footprint in cells (columns x rows). Rotation swaps width/height.
static func footprint(size_code: String, rotated: bool = false) -> Vector2i:
	var base: Vector2i = Vector2i.ONE
	match size_code:
		MEDIUM:
			base = Vector2i(2, 1)
		LARGE:
			base = Vector2i(2, 2)
	return Vector2i(base.y, base.x) if rotated else base


static func cell_count(size_code: String) -> int:
	var fp: Vector2i = footprint(size_code)
	return fp.x * fp.y


static func display_name(size_code: String) -> String:
	match size_code:
		SMALL:
			return "Small"
		MEDIUM:
			return "Medium"
		LARGE:
			return "Large"
	return "?"

class_name LayoutScorer
extends RefCounted
## Turns a finished newspaper page into stat changes.
##
## Design (agreed): "Area + headline bonus"
##  * Each story's base impact is multiplied by its SIZE multiplier
##    (diminishing returns per cell: S x1.0, M x1.6, L x2.5).
##    Negative impact is amplified too - a huge anti-party headline hurts more.
##  * The biggest story is the HEADLINE (ties: highest on the page, then
##    leftmost) and gets an extra x1.5.
##  * Every 2 empty cells cost 1 readership ("a thin paper looks cheap").
##  * Day modifiers: size_matters (bigger size multipliers),
##    encourage_<topic> (+2 to each stat of that topic before multipliers).
##  * Coloured print (upgrade): LARGE stories get x1.5 readership.
##
## Static and stateless (Ch. 5 "static functions"), so it is unit-tested
## headless in scripts/tests/run_tests.gd. All tuning lives in the constants.

const SIZE_MULTIPLIER: Dictionary[String, float] = {"S": 1.0, "M": 1.6, "L": 2.5}
const SIZE_MULTIPLIER_SIZE_MATTERS: Dictionary[String, float] = {"S": 1.0, "M": 2.2, "L": 3.5}
const HEADLINE_MULTIPLIER: float = 1.5
const COLOUR_LARGE_READERSHIP_MULTIPLIER: float = 1.5
const EMPTY_CELLS_PER_READER_LOST: int = 2
const ENCOURAGE_BONUS: int = 2

const MODIFIERS: Array[String] = [
	"size_matters", "encourage_weather", "encourage_politics", "encourage_ad",
]


static func is_known_modifier(modifier: String) -> bool:
	return modifier in MODIFIERS


## Index of the headline story in placements, or -1 if the page is empty.
static func find_headline_index(placements: Array[ArticlePlacement]) -> int:
	var best: int = -1
	for i: int in placements.size():
		if best == -1 or _is_better_headline(placements[i], placements[best]):
			best = i
	return best


static func size_multiplier(size_code: String, modifiers: Array[String]) -> float:
	var table: Dictionary[String, float] = SIZE_MULTIPLIER_SIZE_MATTERS if "size_matters" in modifiers else SIZE_MULTIPLIER
	return table.get(size_code, 1.0)


static func score(placements: Array[ArticlePlacement], grid_size: Vector2i, modifiers: Array[String], coloured_print: bool) -> Dictionary:
	var lines: Array[Dictionary] = []
	var total: Vector3i = Vector3i.ZERO
	var headline: int = find_headline_index(placements)
	var used_cells: int = 0

	for i: int in placements.size():
		var placement: ArticlePlacement = placements[i]
		used_cells += placement.cell_count()
		var base: Vector3i = placement.news.get_base_impact()
		if ("encourage_" + placement.news.topic.to_lower()) in modifiers:
			base += Vector3i.ONE * ENCOURAGE_BONUS
		var multiplier: float = size_multiplier(placement.size_code, modifiers)
		var is_headline: bool = i == headline
		if is_headline:
			multiplier *= HEADLINE_MULTIPLIER
		var readership_multiplier: float = multiplier
		var coloured: bool = coloured_print and placement.size_code == ArticleSize.LARGE
		if coloured:
			readership_multiplier *= COLOUR_LARGE_READERSHIP_MULTIPLIER
		var delta: Vector3i = Vector3i(
			roundi(base.x * multiplier),
			roundi(base.y * multiplier),
			roundi(base.z * readership_multiplier))
		total += delta
		lines.append({
			"news_id": placement.news.id,
			"title": placement.news.title,
			"topic": placement.news.topic,
			"size": placement.size_code,
			"headline": is_headline,
			"coloured": coloured,
			"multiplier": multiplier,
			"delta": delta,
		})

	var empty_cells: int = maxi(0, grid_size.x * grid_size.y - used_cells)
	var empty_penalty: Vector3i = Vector3i(0, 0, -(empty_cells / EMPTY_CELLS_PER_READER_LOST))
	total += empty_penalty
	return {
		"lines": lines,
		"empty_cells": empty_cells,
		"empty_penalty": empty_penalty,
		"total": total,
	}


static func _is_better_headline(a: ArticlePlacement, b: ArticlePlacement) -> bool:
	if a.cell_count() != b.cell_count():
		return a.cell_count() > b.cell_count()
	if a.rect.position.y != b.rect.position.y:
		return a.rect.position.y < b.rect.position.y
	return a.rect.position.x < b.rect.position.x

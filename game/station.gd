class_name Station
extends Node2D

## A decanting station: one graduated Erlenmeyer flask standing on the bench.
##
## The silhouette is doing real work. A cone with a neck is the single most legible
## "measure into me" shape there is, and it reads at a glance from across the room, in the
## dark, at the edge of the lamp — which is exactly the condition it will be read under.

const BODY_HEIGHT: float = 62.0
const BASE_HALF: float = 36.0
const NECK_HALF: float = 11.0
const NECK_HEIGHT: float = 26.0

var index: int = 0
var level_ml: float = 0.0
var solution: int = -1
## Two solutions in one flask. Nothing explodes; it simply cannot be filed, and the only
## remedy is the sluice — clinical, tedious, and entirely your own fault.
var contaminated: bool = false

## Set by the shift when the current order names this flask AND the player has read it.
## An unread order draws no mark, which is what makes reading one worth the goodwill.
var target_ml: float = -1.0
var tolerance_ml: float = 0.0

## How brightly the lamp is on this flask right now, 0..1. Drives whether the numeric
## readout is printed or the flask just says it does not know.
var lit: float = 0.0


func _init(station_index: int = 0) -> void:
	index = station_index
	position = Layout.station_position(station_index)


func empty_flask() -> void:
	level_ml = 0.0
	solution = -1
	contaminated = false
	queue_redraw()


func pour(solution_index: int, amount: float) -> void:
	if solution >= 0 and solution != solution_index:
		contaminated = true
	elif solution < 0:
		solution = solution_index
	level_ml = minf(Shift.FLASK_CAPACITY, level_ml + amount)
	queue_redraw()


func fill_fraction() -> float:
	return clampf(level_ml / Shift.FLASK_CAPACITY, 0.0, 1.0)


## Half-width of the cone at a given height above the base — the flask's profile, shared by
## the glass outline and the liquid surface so the two cannot disagree.
func _half_width_at(height: float) -> float:
	return lerpf(BASE_HALF, NECK_HALF, clampf(height / BODY_HEIGHT, 0.0, 1.0))


func _draw() -> void:
	_draw_liquid()
	_draw_glass()
	_draw_graduations()
	_draw_target()
	_draw_readout()


func _draw_liquid() -> void:
	if level_ml <= 0.0:
		return
	var top: float = BODY_HEIGHT * fill_fraction()
	var half: float = _half_width_at(top)
	var fluid: Color = Palette.CONTAMINATED if contaminated else Palette.solution_color(solution)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-BASE_HALF, 0.0), Vector2(BASE_HALF, 0.0),
			Vector2(half, -top), Vector2(-half, -top),
		]),
		fluid
	)
	# A meniscus line. Small, but it is the thing the player's eye actually lands on when
	# judging where to stop pouring, so it is brighter than the fluid under it.
	draw_line(Vector2(-half, -top), Vector2(half, -top), fluid.lightened(0.45), 3.0)


func _draw_glass() -> void:
	var outline: PackedVector2Array = PackedVector2Array([
		Vector2(-BASE_HALF, 0.0),
		Vector2(-NECK_HALF, -BODY_HEIGHT),
		Vector2(-NECK_HALF, -BODY_HEIGHT - NECK_HEIGHT),
		Vector2(NECK_HALF, -BODY_HEIGHT - NECK_HEIGHT),
		Vector2(NECK_HALF, -BODY_HEIGHT),
		Vector2(BASE_HALF, 0.0),
	])
	draw_colored_polygon(outline, Palette.GLASS)
	draw_polyline(outline, Palette.GLASS_EDGE, 2.5)
	draw_line(
		Vector2(-BASE_HALF, 0.0), Vector2(BASE_HALF, 0.0), Palette.GLASS_EDGE, 2.5
	)
	# Lip.
	draw_line(
		Vector2(-NECK_HALF - 4.0, -BODY_HEIGHT - NECK_HEIGHT),
		Vector2(NECK_HALF + 4.0, -BODY_HEIGHT - NECK_HEIGHT),
		Palette.GLASS_EDGE, 3.0
	)
	# Numeral, scribed into the base of the glass. This is how the player knows which flask
	# the order means without counting from the left every time.
	var font: Font = UiTheme.tracked_font()
	draw_string(
		font, Vector2(-BASE_HALF, 22.0), Layout.station_numeral(index),
		HORIZONTAL_ALIGNMENT_CENTER, BASE_HALF * 2.0, 20, Palette.GRADUATION
	)


func _draw_graduations() -> void:
	for step: int in range(1, 5):
		var height: float = BODY_HEIGHT * (float(step) / 5.0)
		var half: float = _half_width_at(height)
		draw_line(
			Vector2(half - 9.0, -height), Vector2(half, -height),
			Palette.GRADUATION, 1.5
		)


## The scribed target band. Present only when the order for this flask has been read —
## an unread order leaves the glass blank and pouring becomes a guess.
func _draw_target() -> void:
	if target_ml < 0.0:
		return
	var centre: float = BODY_HEIGHT * clampf(target_ml / Shift.FLASK_CAPACITY, 0.0, 1.0)
	var band: float = BODY_HEIGHT * (tolerance_ml / Shift.FLASK_CAPACITY)
	var half: float = _half_width_at(centre) + 13.0
	draw_line(
		Vector2(-half, -centre + band), Vector2(half, -centre + band),
		UiTheme.with_alpha(UiTheme.ACCENT, 0.40), 1.5
	)
	draw_line(
		Vector2(-half, -centre - band), Vector2(half, -centre - band),
		UiTheme.with_alpha(UiTheme.ACCENT, 0.40), 1.5
	)
	draw_line(Vector2(-half, -centre), Vector2(half, -centre), UiTheme.ACCENT, 2.5)


## What the flask tells you. Lit, it reports a number. Unlit, it reports that it cannot be
## read — never a stale or invented value, because a wrong number is worse than no number
## and the player has to be able to trust the ones they do get.
func _draw_readout() -> void:
	var font: Font = UiTheme.tracked_font()
	# Offset right of the flask's centre line rather than centred on it. The carboy always
	# comes in over the left shoulder to pour, and centred here its handle sat across the
	# first digit of the number the player is pouring *by*.
	var origin: Vector2 = Vector2(-16.0, -BODY_HEIGHT - NECK_HEIGHT - 16.0)
	if contaminated:
		draw_string(
			font, origin, "MIXED", HORIZONTAL_ALIGNMENT_CENTER, 104.0, 19,
			UiTheme.BAD
		)
		return
	if lit < 0.12:
		draw_string(
			font, origin, "-- ML", HORIZONTAL_ALIGNMENT_CENTER, 104.0, 19,
			Palette.GLASS_EDGE.darkened(0.2)
		)
		return
	draw_string(
		font, origin, "%.1f ML" % level_ml, HORIZONTAL_ALIGNMENT_CENTER, 104.0, 19,
		Palette.GRADUATION
	)

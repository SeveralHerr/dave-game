class_name Carboy
extends Node2D

## A source vessel off the rack: squat, shouldered, handled. Deliberately the opposite
## silhouette to a flask — wide where the flask is narrow — so a glance at the dark room
## tells you which is which without reading a label.

const HALF_WIDTH: float = 30.0
const BODY_TOP: float = -34.0
const SHOULDER: float = -46.0
const NECK_TOP: float = -62.0
const NECK_HALF: float = 10.0
const BASE: float = 26.0

var solution: int = 0
var home: Vector2 = Vector2.ZERO
var carried: bool = false
## Set while the player holds the pour key at a station, so the vessel tips and a stream
## draws between it and the flask. Decanting is the drawn verb; it gets an animation.
var tipping: bool = false
## Global position of the flask mouth being poured into, or INF for nothing. The stream
## belongs to the vessel doing the pouring rather than to the flask receiving it, so a
## carboy tipped over nothing still visibly tips.
var pour_target: Vector2 = Vector2.INF


func _init(solution_index: int = 0) -> void:
	solution = solution_index
	home = Layout.carboy_position(solution_index)
	position = home


func return_home() -> void:
	carried = false
	tipping = false
	rotation = 0.0
	position = home
	queue_redraw()


func _draw() -> void:
	var fluid: Color = Palette.solution_color(solution)
	_draw_stream(fluid)
	var shell: PackedVector2Array = PackedVector2Array([
		Vector2(-HALF_WIDTH, BASE),
		Vector2(-HALF_WIDTH, BODY_TOP),
		Vector2(-NECK_HALF, SHOULDER),
		Vector2(-NECK_HALF, NECK_TOP),
		Vector2(NECK_HALF, NECK_TOP),
		Vector2(NECK_HALF, SHOULDER),
		Vector2(HALF_WIDTH, BODY_TOP),
		Vector2(HALF_WIDTH, BASE),
	])
	# The contents, drawn first and generously: the carboy's colour is how the player knows
	# what they picked up, and it has to survive being at the dim end of the lamp.
	draw_colored_polygon(shell, fluid)
	draw_polyline(shell, Palette.CARBOY_SHELL.lightened(0.35), 2.5)
	draw_line(Vector2(-HALF_WIDTH, BASE), Vector2(HALF_WIDTH, BASE), Palette.CARBOY_SHELL.lightened(0.35), 2.5)

	# Label band. A pale strip across the belly, because every vessel in a building like
	# this has one and it breaks up the block of colour.
	draw_rect(
		Rect2(-HALF_WIDTH, -18.0, HALF_WIDTH * 2.0, 20.0),
		UiTheme.with_alpha(Palette.GRADUATION, 0.82), true
	)
	draw_string(
		UiTheme.tracked_font(), Vector2(-HALF_WIDTH, -3.0), Palette.solution_code(solution),
		HORIZONTAL_ALIGNMENT_CENTER, HALF_WIDTH * 2.0, 15, Color(0.10, 0.13, 0.14)
	)

	# Handle: the detail that makes it read as liftable rather than as scenery.
	draw_arc(
		Vector2(HALF_WIDTH + 2.0, -26.0), 13.0, deg_to_rad(-80.0), deg_to_rad(80.0),
		10, Palette.CARBOY_SHELL.lightened(0.35), 3.0
	)


## Drawn under the vessel so the stream leaves from behind the lip rather than on top of it.
func _draw_stream(fluid: Color) -> void:
	if not tipping or is_inf(pour_target.x) or is_inf(pour_target.y):
		return
	var lip: Vector2 = Vector2(0.0, NECK_TOP)
	var mouth: Vector2 = to_local(pour_target)
	draw_line(lip, mouth, fluid, 7.0)
	draw_line(lip, mouth, fluid.lightened(0.35), 3.0)
	# A splash where it lands. Three short strokes is enough to say "this is moving" without
	# a particle system, and it is the only thing on screen that ever looks hurried.
	for i: int in range(3):
		var spread: Vector2 = Vector2(float(i - 1) * 7.0, -6.0)
		draw_line(mouth, mouth + spread, fluid.lightened(0.5), 2.0)

class_name Schematic
extends Node2D

## The printout. Lives on its own CanvasLayer, which is the mechanical reason the ambient
## modulate over the world canvas never dims it — and the fictional reason it works: this
## is not a view of the room, it is what you know about the room, and knowing does not
## require light.
##
## It is also the honesty valve on the drawn constraint. "The exit moves whenever it is
## directly visible" is only a puzzle if the player can tell where it went; without this
## layer it would just be a room where the door is missing, which is a different and much
## worse game. So the schematic always shows the true bay, and the cost stays where the
## casting put it: on looking.

var player_position: Vector2 = Vector2.ZERO
var player_facing: Vector2 = Vector2.DOWN
var principal_position: Vector2 = Vector2.ZERO
var door_bay: int = 6
var door_authorised: bool = false


func refresh(player: Vector2, facing: Vector2, principal: Vector2, bay: int, authorised: bool) -> void:
	player_position = player
	player_facing = facing
	principal_position = principal
	door_bay = bay
	door_authorised = authorised
	queue_redraw()


func _draw() -> void:
	_draw_plan()
	_draw_bays()
	_draw_bodies()
	_draw_cone()


func _draw_plan() -> void:
	draw_rect(Layout.floor_rect(), Palette.SCHEMATIC, false, 1.5)
	draw_rect(Layout.bench_rect(), Palette.SCHEMATIC_DIM, false, 1.0)
	draw_rect(Layout.rack_rect(), Palette.SCHEMATIC_DIM, false, 1.0)
	for i: int in range(Layout.STATION_COUNT):
		var at: Vector2 = Layout.station_position(i)
		draw_polyline(
			PackedVector2Array([
				at + Vector2(-14.0, 6.0), at + Vector2(0.0, -18.0),
				at + Vector2(14.0, 6.0), at + Vector2(-14.0, 6.0),
			]),
			Palette.SCHEMATIC_DIM, 1.0
		)
	for i: int in range(Layout.CARBOY_COUNT):
		draw_arc(Layout.carboy_position(i), 13.0, 0.0, TAU, 16, Palette.SCHEMATIC_DIM, 1.0)


## Every bay drawn as an empty bracket, the live one filled and named. The player learns to
## read this strip rather than to look at the wall, which is exactly the habit the
## constraint is trying to teach.
func _draw_bays() -> void:
	var font: Font = UiTheme.tracked_font()
	for bay: int in range(Layout.bay_count()):
		var at: Vector2 = Layout.bay_position(bay)
		var normal: Vector2 = Layout.bay_normal(bay)
		var along: Vector2 = Vector2(-normal.y, normal.x)
		var half: float = Layout.DOOR_WIDTH * 0.5
		var live: bool = bay == door_bay
		var tint: Color = Palette.SCHEMATIC_MARK if live else Palette.SCHEMATIC_DIM
		draw_line(at - along * half, at + along * half, tint, 3.0 if live else 1.5)
		draw_line(at - along * half, at - along * half + normal * 10.0, tint, 1.5)
		draw_line(at + along * half, at + along * half + normal * 10.0, tint, 1.5)
		if live:
			var label: Vector2 = at - normal * 30.0 - along * half
			draw_string(
				font, label, "EGRESS" if door_authorised else "BAY %d" % (bay + 1),
				HORIZONTAL_ALIGNMENT_CENTER, half * 2.0, 16, Palette.SCHEMATIC_MARK
			)


func _draw_bodies() -> void:
	draw_arc(player_position, 24.0, 0.0, TAU, 20, Palette.SCHEMATIC, 1.5)
	# The Principal is a double ring: always placeable, never readable. The whole
	# information split of the game is these two circles and the wedge between them.
	draw_arc(principal_position, 28.0, 0.0, TAU, 22, Palette.SCHEMATIC_MARK, 1.5)
	draw_arc(principal_position, 34.0, 0.0, TAU, 22, Palette.SCHEMATIC_DIM, 1.0)


func _draw_cone() -> void:
	var points: PackedVector2Array = Attention.cone_points(player_position, player_facing)
	if points.size() < 3:
		return
	# Outline only, and only the two edges — filling it would double the lamp and make the
	# schematic compete with the thing it is supposed to be a fallback for.
	draw_line(points[0], points[1], Palette.SCHEMATIC_DIM, 1.0)
	draw_line(points[0], points[points.size() - 1], Palette.SCHEMATIC_DIM, 1.0)

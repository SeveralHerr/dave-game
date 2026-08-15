class_name Room
extends Node2D

## The dispensary floor, drawn once and never changed. Everything here is on the world
## canvas, so it is multiplied down by the ambient modulate and only becomes legible where
## the lamp lands — which is why the tile grid exists at all. A flat dark field gives the
## beam nothing to travel across; a grid tells you how far away the light is reaching.

## Walls block the lamp. Without these the beam runs off the top of the building and over
## the HUD, which reads as the room having no ceiling — and shadows are most of what makes a
## single moving light look like light rather than like a painted triangle. Only the walls
## occlude: putting an occluder on the bench would throw a shadow across the flasks standing
## on it, which is wrong from directly overhead and would hide the thing being measured.
func _ready() -> void:
	var floor_rect: Rect2 = Layout.floor_rect()
	var thickness: float = Layout.WALL_THICKNESS
	for band: Rect2 in _wall_bands(floor_rect, thickness):
		var occluder: LightOccluder2D = LightOccluder2D.new()
		var shape: OccluderPolygon2D = OccluderPolygon2D.new()
		shape.closed = true
		shape.polygon = PackedVector2Array([
			band.position,
			Vector2(band.end.x, band.position.y),
			band.end,
			Vector2(band.position.x, band.end.y),
		])
		occluder.occluder = shape
		add_child(occluder)


func _wall_bands(floor_rect: Rect2, thickness: float) -> Array[Rect2]:
	return [
		Rect2(floor_rect.position.x - thickness, floor_rect.position.y - thickness,
			floor_rect.size.x + thickness * 2.0, thickness),
		Rect2(floor_rect.position.x - thickness, floor_rect.end.y,
			floor_rect.size.x + thickness * 2.0, thickness),
		Rect2(floor_rect.position.x - thickness, floor_rect.position.y, thickness, floor_rect.size.y),
		Rect2(floor_rect.end.x, floor_rect.position.y, thickness, floor_rect.size.y),
	]


func _draw() -> void:
	_draw_floor()
	_draw_markings()
	_draw_walls()
	_draw_cabinet()
	_draw_rack()
	_draw_bench()


func _draw_floor() -> void:
	var floor_rect: Rect2 = Layout.floor_rect()
	draw_rect(floor_rect, Palette.FLOOR, true)
	var x: float = floor_rect.position.x
	while x <= floor_rect.end.x:
		draw_line(Vector2(x, floor_rect.position.y), Vector2(x, floor_rect.end.y), Palette.FLOOR_GRID, 1.0)
		x += Layout.TILE
	var y: float = floor_rect.position.y
	while y <= floor_rect.end.y:
		draw_line(Vector2(floor_rect.position.x, y), Vector2(floor_rect.end.x, y), Palette.FLOOR_GRID, 1.0)
		y += Layout.TILE


func _draw_walls() -> void:
	var floor_rect: Rect2 = Layout.floor_rect()
	var thickness: float = Layout.WALL_THICKNESS
	for band: Rect2 in _wall_bands(floor_rect, thickness):
		draw_rect(band, Palette.WALL, true)
	# One bright inner edge all the way round. This is the line the lamp catches when it
	# sweeps a wall, and it is how the player judges the size of the room in the dark.
	draw_rect(floor_rect, Palette.WALL_EDGE, false, 2.0)
	_draw_bay_numbers()


## Every bay stencilled where it actually is. The relocation notice says "EGRESS REASSIGNED
## - BAY 4" and the schematic marks the live one, but neither tells you which end of the
## building bay 4 is at until the room itself is labelled. Cheap, and it turns the printed
## line into information rather than flavour.
func _draw_bay_numbers() -> void:
	var font: Font = UiTheme.tracked_font()
	for bay: int in range(Layout.bay_count()):
		var at: Vector2 = Layout.bay_position(bay)
		var inward: Vector2 = -Layout.bay_normal(bay)
		var along: Vector2 = Vector2(-inward.y, inward.x)
		var label: Vector2 = at + inward * 26.0 + along * (Layout.DOOR_WIDTH * 0.5 + 16.0)
		draw_string(
			font, label - Vector2(28.0, -6.0), "BAY %d" % (bay + 1),
			HORIZONTAL_ALIGNMENT_CENTER, 56.0, 15, Palette.STENCIL
		)


## Painted floor. The room is deliberately much bigger than the two pieces of furniture in
## it — crossing it is the cost the constraint charges — and an empty dark field reads as an
## unfinished level rather than as a large room. Signage fixes that without adding anything
## the player has to think about.
func _draw_markings() -> void:
	var font: Font = UiTheme.tracked_font()

	# Quarantine square between the stock rack and the bench. Hatched rather than outlined:
	# a first pass painted an empty bordered rectangle here and it read as a stray box
	# somebody forgot to fill in, which is worse than leaving the floor bare.
	var pen: Rect2 = Rect2(
		Layout.RACK_RIGHT + 44.0, Layout.RACK_TOP + 96.0,
		Layout.BENCH_LEFT - Layout.RACK_RIGHT - 88.0, 330.0
	)
	draw_rect(pen, Palette.LANE, false, 2.0)
	var offset: float = -pen.size.y
	while offset < pen.size.x:
		var from: Vector2 = Vector2(
			clampf(pen.position.x + offset, pen.position.x, pen.end.x), pen.position.y
		)
		var to: Vector2 = Vector2(
			clampf(pen.position.x + offset + pen.size.y, pen.position.x, pen.end.x), pen.end.y
		)
		# Clip the diagonal to the box by shortening it at whichever edge it leaves through.
		if from.x < pen.end.x and to.x > pen.position.x:
			var span: float = to.x - from.x
			draw_line(from, Vector2(to.x, pen.position.y + span), Palette.LANE, 1.5)
		offset += 34.0
	draw_string(
		font, Vector2(pen.position.x, pen.position.y - 12.0), "QUARANTINE",
		HORIZONTAL_ALIGNMENT_CENTER, pen.size.x, 16, Palette.STENCIL
	)

	# Floor stencil, large and low contrast, filling the empty quarter of the room.
	draw_string(
		font, Vector2(Layout.FLOOR_LEFT + 340.0, Layout.FLOOR_BOTTOM - 190.0),
		"NIGHT DISPENSARY", HORIZONTAL_ALIGNMENT_CENTER, 720.0, 58, Palette.STENCIL
	)
	draw_string(
		font, Vector2(Layout.FLOOR_LEFT + 340.0, Layout.FLOOR_BOTTOM - 148.0),
		"SUBLEVEL 2   -   NO UNACCOMPANIED STAFF", HORIZONTAL_ALIGNMENT_CENTER, 720.0, 18,
		Palette.STENCIL
	)

	# Two drains. Small, but they are what make the floor read as a floor with a fall on it
	# rather than as a flat colour.
	for centre: Vector2 in [Vector2(1520.0, 900.0), Vector2(420.0, 300.0)]:
		draw_arc(centre, 22.0, 0.0, TAU, 24, Palette.FLOOR_GRID, 2.0)
		for i: int in range(5):
			var tine: float = -16.0 + float(i) * 8.0
			draw_line(
				centre + Vector2(tine, -14.0), centre + Vector2(tine, 14.0),
				Palette.FLOOR_GRID, 1.5
			)


## A bank of record drawers down the right wall, between the two bays on that side. It is
## why the Principal has somewhere to stand, and it stops the right third of the room from
## being an empty rectangle.
func _draw_cabinet() -> void:
	var cabinet: Rect2 = Rect2(Layout.FLOOR_RIGHT - 52.0, 500.0, 52.0, 212.0)
	draw_rect(cabinet, Palette.CABINET, true)
	draw_rect(cabinet, Palette.CABINET_EDGE, false, 2.0)
	for i: int in range(4):
		var top: float = cabinet.position.y + 6.0 + float(i) * 51.0
		draw_rect(
			Rect2(cabinet.position.x + 6.0, top, cabinet.size.x - 12.0, 42.0),
			Palette.CABINET_EDGE.darkened(0.4), true
		)
		# Drawer pull.
		draw_line(
			Vector2(cabinet.position.x + 16.0, top + 21.0),
			Vector2(cabinet.end.x - 16.0, top + 21.0),
			Palette.CABINET_EDGE, 2.0
		)


func _draw_rack() -> void:
	var rack: Rect2 = Layout.rack_rect()
	draw_rect(rack, Palette.RACK, true)
	draw_rect(rack, Palette.RACK_EDGE, false, 2.0)
	# Shelf brackets between the carboy stands, so the rack reads as holding them up.
	for i: int in range(Layout.CARBOY_COUNT):
		var stand: Vector2 = Layout.carboy_position(i)
		draw_line(
			Vector2(rack.position.x + 6.0, stand.y + 30.0),
			Vector2(rack.end.x - 6.0, stand.y + 30.0),
			Palette.RACK_EDGE, 3.0
		)
	draw_string(
		UiTheme.tracked_font(), Vector2(rack.position.x - 6.0, rack.position.y - 14.0),
		"STOCK", HORIZONTAL_ALIGNMENT_CENTER, rack.size.x + 12.0, 17, Palette.RACK_EDGE
	)


func _draw_bench() -> void:
	var bench: Rect2 = Layout.bench_rect()
	draw_rect(bench, Palette.BENCH, true)
	# Worktop: a lighter band along the top edge, which is what makes the slab read as a
	# surface with things standing on it rather than as a hole in the floor.
	draw_rect(Rect2(bench.position.x, bench.position.y, bench.size.x, 10.0), Palette.BENCH_TOP, true)
	draw_rect(bench, Palette.BENCH_TOP.darkened(0.25), false, 2.0)

	var sluice: Rect2 = Layout.sluice_rect()
	draw_rect(sluice, Palette.SLUICE, true)
	draw_rect(sluice, Palette.BENCH_TOP.darkened(0.4), false, 1.5)
	draw_string(
		UiTheme.tracked_font(), Vector2(sluice.position.x, sluice.end.y + 20.0),
		"SLUICE", HORIZONTAL_ALIGNMENT_CENTER, sluice.size.x, 15, Palette.BENCH_TOP
	)

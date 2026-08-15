class_name Layout
extends RefCounted

## The floor plan, as data. The lit room, the schematic overlay, the collision blockers and
## the door bays all read from here, which is what keeps the schematic *true* — a printout
## that disagreed with the room would break the one rule the player is being asked to trust.
##
## Screen space throughout. There is no camera: one room, one fixed frame, authored at
## 1920x1080 and stretched by the engine. That is a design decision rather than a shortcut —
## "the exit moves whenever it is directly visible" only has teeth if the whole floor is
## always on screen and the door's new bay is somewhere you could already see.

const VIEW_WIDTH: float = 1920.0
const VIEW_HEIGHT: float = 1080.0

const WALL_THICKNESS: float = 24.0

## Interior floor. The band above it belongs to the HUD, so nothing the player must read
## ever sits under the order card.
const FLOOR_LEFT: float = 120.0
const FLOOR_TOP: float = 208.0
const FLOOR_RIGHT: float = 1800.0
const FLOOR_BOTTOM: float = 1000.0

const TILE: float = 80.0

## Three of everything. The mash held no key down, so there is never more of a thing than
## is reasonable.
const STATION_COUNT: int = 3
const CARBOY_COUNT: int = 3

const BENCH_LEFT: float = 600.0
const BENCH_TOP_Y: float = 512.0
const BENCH_RIGHT: float = 1320.0
const BENCH_BOTTOM: float = 664.0

const RACK_LEFT: float = 196.0
const RACK_TOP: float = 320.0
const RACK_RIGHT: float = 306.0
const RACK_BOTTOM: float = 812.0

## How close the player must stand to work a station or lift a carboy.
const REACH: float = 190.0

const PLAYER_RADIUS: float = 22.0
const PLAYER_SPEED: float = 400.0

const PRINCIPAL_RADIUS: float = 24.0

const DOOR_WIDTH: float = 118.0
const DOOR_TOUCH: float = 86.0

## Roman, because the flasks are labelled by an institution.
const FLASK_NUMERALS: PackedStringArray = ["I", "II", "III"]


static func floor_rect() -> Rect2:
	return Rect2(
		FLOOR_LEFT, FLOOR_TOP, FLOOR_RIGHT - FLOOR_LEFT, FLOOR_BOTTOM - FLOOR_TOP
	)


static func bench_rect() -> Rect2:
	return Rect2(
		BENCH_LEFT, BENCH_TOP_Y, BENCH_RIGHT - BENCH_LEFT, BENCH_BOTTOM - BENCH_TOP_Y
	)


static func rack_rect() -> Rect2:
	return Rect2(RACK_LEFT, RACK_TOP, RACK_RIGHT - RACK_LEFT, RACK_BOTTOM - RACK_TOP)


## Solid furniture the player walks around. Movement resolves against these one axis at a
## time, which is enough for a floor with two boxes on it and avoids a physics server.
static func blockers() -> Array[Rect2]:
	return [bench_rect(), rack_rect()]


## Where flask I, II and III stand — on the bench top, evenly spread, far enough apart that
## the lamp cone cannot cover two of them at a comfortable working distance.
static func station_position(index: int) -> Vector2:
	var span: float = BENCH_RIGHT - BENCH_LEFT
	var step: float = span / float(STATION_COUNT + 1)
	return Vector2(BENCH_LEFT + step * float(index + 1), BENCH_TOP_Y + 46.0)


static func station_numeral(index: int) -> String:
	if index < 0 or index >= FLASK_NUMERALS.size():
		return "?"
	return FLASK_NUMERALS[index]


static func carboy_position(index: int) -> Vector2:
	var span: float = RACK_BOTTOM - RACK_TOP
	var step: float = span / float(CARBOY_COUNT + 1)
	return Vector2((RACK_LEFT + RACK_RIGHT) * 0.5, RACK_TOP + step * float(index + 1))


## The sluice: a drain channel cut into the near edge of the bench. Voiding a contaminated
## flask happens here, in full view of nobody.
static func sluice_rect() -> Rect2:
	return Rect2(BENCH_LEFT + 40.0, BENCH_BOTTOM - 34.0, BENCH_RIGHT - BENCH_LEFT - 80.0, 18.0)


## Eight numbered bays the exit can occupy: three along the top wall, two on the right,
## three along the bottom. The left wall is the rack's, so the door never lands behind it.
static func bay_count() -> int:
	return 8


static func bay_position(bay: int) -> Vector2:
	match bay:
		0: return Vector2(520.0, FLOOR_TOP)
		1: return Vector2(960.0, FLOOR_TOP)
		2: return Vector2(1400.0, FLOOR_TOP)
		3: return Vector2(FLOOR_RIGHT, 420.0)
		4: return Vector2(FLOOR_RIGHT, 790.0)
		5: return Vector2(520.0, FLOOR_BOTTOM)
		6: return Vector2(960.0, FLOOR_BOTTOM)
		_: return Vector2(1400.0, FLOOR_BOTTOM)


## Unit vector pointing out of the building from a given bay — the door leaf, the plaque and
## the threshold stripe all orient off this so a bay on the right wall does not draw as if
## it were on the top wall.
static func bay_normal(bay: int) -> Vector2:
	if bay <= 2:
		return Vector2(0.0, -1.0)
	if bay <= 4:
		return Vector2(1.0, 0.0)
	return Vector2(0.0, 1.0)


static func player_start() -> Vector2:
	return Vector2(960.0, 860.0)


static func principal_start() -> Vector2:
	return Vector2(1580.0, 330.0)


## Keeps a body inside the interior floor, accounting for its own radius.
static func clamp_to_floor(point: Vector2, radius: float) -> Vector2:
	return Vector2(
		clampf(point.x, FLOOR_LEFT + radius, FLOOR_RIGHT - radius),
		clampf(point.y, FLOOR_TOP + radius, FLOOR_BOTTOM - radius)
	)


## Axis-separated resolution against the furniture. Moving x and y independently is what
## lets the player slide along the bench instead of sticking to it, which matters here
## because they are usually walking with their eyes somewhere else.
static func resolve_move(from: Vector2, motion: Vector2, radius: float) -> Vector2:
	var out: Vector2 = from
	var boxes: Array[Rect2] = blockers()
	var candidate: Vector2 = Vector2(out.x + motion.x, out.y)
	if not _hits(candidate, radius, boxes):
		out = candidate
	candidate = Vector2(out.x, out.y + motion.y)
	if not _hits(candidate, radius, boxes):
		out = candidate
	return clamp_to_floor(out, radius)


static func _hits(point: Vector2, radius: float, boxes: Array[Rect2]) -> bool:
	for box: Rect2 in boxes:
		if box.grow(radius).has_point(point):
			return true
	return false

class_name Attention
extends RefCounted

## The lamp cone, as arithmetic.
##
## Both drawn rules in SEED.md — goodwill decays only while observed, the exit moves
## whenever it is directly visible — resolve to this one predicate, so it lives apart from
## anything that draws and can be asserted on directly. If the light on screen and the rule
## in the simulation ever disagreed, the game would be lying about the only thing it asks
## the player to reason about; `LampTexture` is generated from these same constants for
## exactly that reason.
##
## There is deliberately no glow at the player's feet. A courtesy radius would mean the door
## is "observed" the instant you touch it and could never be opened at all — and full dark
## outside the cone is what gives the schematic layer its job.

const RANGE: float = 545.0
const HALF_ANGLE_DEG: float = 23.0


## Is `point` inside the cone cast from `origin` along `facing`?
##
## `facing` need not be normalised. A zero facing observes nothing rather than everything,
## which is the safe direction to fail: a lamp pointing nowhere should not be draining
## somebody's patience.
static func observes(
	origin: Vector2,
	facing: Vector2,
	point: Vector2,
	range_px: float = RANGE,
	half_angle_deg: float = HALF_ANGLE_DEG
) -> bool:
	var offset: Vector2 = point - origin
	var distance: float = offset.length()
	if distance > range_px or distance <= 0.0:
		return false
	if facing.length_squared() < 0.000001:
		return false
	return absf(rad_to_deg(facing.angle_to(offset))) <= half_angle_deg


## How strongly `point` sits in the cone: 1.0 dead centre at the lamp, falling off to 0.0 at
## the rim and at maximum reach. Used for the flask readout, which gets less certain toward
## the edge of the light rather than snapping between known and unknown.
static func strength(origin: Vector2, facing: Vector2, point: Vector2) -> float:
	if not observes(origin, facing, point):
		return 0.0
	var offset: Vector2 = point - origin
	var radial: float = 1.0 - clampf(offset.length() / RANGE, 0.0, 1.0)
	var angular: float = 1.0 - clampf(
		absf(rad_to_deg(facing.angle_to(offset))) / HALF_ANGLE_DEG, 0.0, 1.0
	)
	return clampf(radial * 0.45 + angular * 0.55, 0.0, 1.0)


## The cone as a polygon, for the schematic layer's outline of where the lamp currently
## points. Built from the same two constants as `observes`, so what is drawn is what counts.
static func cone_points(origin: Vector2, facing: Vector2, segments: int = 12) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	points.append(origin)
	if facing.length_squared() < 0.000001 or segments < 2:
		return points
	var centre: float = facing.angle()
	var half: float = deg_to_rad(HALF_ANGLE_DEG)
	for i: int in range(segments + 1):
		var t: float = float(i) / float(segments)
		var angle: float = centre - half + half * 2.0 * t
		points.append(origin + Vector2.RIGHT.rotated(angle) * RANGE)
	return points

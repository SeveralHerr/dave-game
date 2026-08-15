extends RefCounted

## The cone predicate. Both drawn constraints resolve to this function, so if these are
## wrong the game is enforcing two rules the player was never told about.

var _T

const ORIGIN: Vector2 = Vector2(500.0, 500.0)


func test_observes_straight_ahead() -> String:
	return _T.assert_true(
		Attention.observes(ORIGIN, Vector2.RIGHT, ORIGIN + Vector2(200.0, 0.0)),
		"a point dead ahead and well inside the reach is observed"
	)


func test_ignores_behind() -> String:
	return _T.assert_false(
		Attention.observes(ORIGIN, Vector2.RIGHT, ORIGIN + Vector2(-200.0, 0.0)),
		"a point directly behind the lamp is not observed"
	)


func test_ignores_beyond_reach() -> String:
	var far: Vector2 = ORIGIN + Vector2(Attention.RANGE + 10.0, 0.0)
	return _T.assert_false(
		Attention.observes(ORIGIN, Vector2.RIGHT, far),
		"a point past the end of the beam is not observed"
	)


## The boundary is the rule the player learns by feel, so it is pinned on both sides rather
## than sampled somewhere comfortably inside.
func test_half_angle_boundary() -> String:
	var inside: Vector2 = ORIGIN + Vector2.RIGHT.rotated(
		deg_to_rad(Attention.HALF_ANGLE_DEG - 1.0)
	) * 300.0
	var outside: Vector2 = ORIGIN + Vector2.RIGHT.rotated(
		deg_to_rad(Attention.HALF_ANGLE_DEG + 1.0)
	) * 300.0
	var err: String = _T.assert_true(
		Attention.observes(ORIGIN, Vector2.RIGHT, inside), "just inside the rim is observed"
	)
	if err != "":
		return err
	return _T.assert_false(
		Attention.observes(ORIGIN, Vector2.RIGHT, outside), "just outside the rim is not"
	)


## A lamp pointing nowhere must observe nothing rather than everything. This is the safe
## direction to fail: the alternative silently drains somebody's patience on frame one.
func test_zero_facing_observes_nothing() -> String:
	return _T.assert_false(
		Attention.observes(ORIGIN, Vector2.ZERO, ORIGIN + Vector2(50.0, 0.0)),
		"a zero facing observes nothing"
	)


func test_strength_is_zero_outside_and_positive_inside() -> String:
	var err: String = _T.assert_float_eq(
		Attention.strength(ORIGIN, Vector2.RIGHT, ORIGIN + Vector2(-100.0, 0.0)),
		0.0, 0.0001, "strength behind the lamp is zero"
	)
	if err != "":
		return err
	return _T.assert_gt(
		Attention.strength(ORIGIN, Vector2.RIGHT, ORIGIN + Vector2(80.0, 0.0)),
		0.5, "strength near the lamp on the centre line is high"
	)


## Falls off toward the rim rather than snapping, because the flask readout is driven by it
## and a hard edge would make the number flicker as the player's hand moves.
func test_strength_falls_off_toward_the_rim() -> String:
	var centre: float = Attention.strength(ORIGIN, Vector2.RIGHT, ORIGIN + Vector2(300.0, 0.0))
	var rim: Vector2 = ORIGIN + Vector2.RIGHT.rotated(
		deg_to_rad(Attention.HALF_ANGLE_DEG - 0.5)
	) * 300.0
	return _T.assert_gt(centre, Attention.strength(ORIGIN, Vector2.RIGHT, rim),
		"the centre line is brighter than the rim at the same distance")


## The drawn cone and the enforced cone are built from the same two constants; this asserts
## the polygon's outer arc actually lands at the reach the predicate uses.
func test_cone_polygon_matches_the_predicate() -> String:
	var points: PackedVector2Array = Attention.cone_points(ORIGIN, Vector2.RIGHT, 8)
	var err: String = _T.assert_eq(points.size(), 10, "origin plus nine arc points")
	if err != "":
		return err
	return _T.assert_float_eq(
		points[5].distance_to(ORIGIN), Attention.RANGE, 0.5,
		"the drawn arc sits exactly at Attention.RANGE"
	)

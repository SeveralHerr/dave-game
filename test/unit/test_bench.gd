extends RefCounted

## The floor plan and the drawn verb. Decanting is the only thing in this game that changes
## a number the player is scored on, so the pour path is asserted directly rather than
## through the input layer.

var _T

var _station: Station = null


func setup() -> void:
	_station = Station.new(0)


func teardown() -> void:
	if _station != null:
		_station.free()
		_station = null


func test_a_fresh_flask_is_empty_and_unassigned() -> String:
	var err: String = _T.assert_float_eq(_station.level_ml, 0.0, 0.001, "empty")
	if err != "":
		return err
	return _T.assert_eq(_station.solution, -1, "and holding nothing in particular")


func test_pouring_raises_the_level_and_claims_the_flask() -> String:
	_station.pour(1, 25.0)
	var err: String = _T.assert_float_eq(_station.level_ml, 25.0, 0.001, "25 ml went in")
	if err != "":
		return err
	err = _T.assert_eq(_station.solution, 1, "the flask now holds SOL-3")
	if err != "":
		return err
	return _T.assert_false(_station.contaminated, "one solution is not a contamination")


func test_pouring_more_of_the_same_is_fine() -> String:
	_station.pour(1, 20.0)
	_station.pour(1, 15.0)
	var err: String = _T.assert_float_eq(_station.level_ml, 35.0, 0.001, "the pours add up")
	if err != "":
		return err
	return _T.assert_false(_station.contaminated, "same solution, still clean")


## The one way to ruin a flask, and it has to be permanent until the sluice — a
## contamination that could be poured out by adding more of the right solution would make
## the void key pointless.
func test_a_second_solution_contaminates() -> String:
	_station.pour(0, 20.0)
	_station.pour(2, 5.0)
	var err: String = _T.assert_true(_station.contaminated, "two solutions is a contamination")
	if err != "":
		return err
	_station.pour(0, 20.0)
	return _T.assert_true(_station.contaminated, "and more of the first does not fix it")


func test_the_sluice_resets_everything() -> String:
	_station.pour(0, 40.0)
	_station.pour(1, 10.0)
	_station.empty_flask()
	var err: String = _T.assert_float_eq(_station.level_ml, 0.0, 0.001, "voided to empty")
	if err != "":
		return err
	err = _T.assert_false(_station.contaminated, "and no longer mixed")
	if err != "":
		return err
	return _T.assert_eq(_station.solution, -1, "and unassigned again")


func test_a_flask_cannot_overflow_its_capacity() -> String:
	_station.pour(0, Shift.FLASK_CAPACITY * 3.0)
	return _T.assert_float_eq(
		_station.level_ml, Shift.FLASK_CAPACITY, 0.001, "the flask stops at its capacity"
	)


func test_furniture_blocks_movement() -> String:
	var bench: Rect2 = Layout.bench_rect()
	var from: Vector2 = Vector2(bench.get_center().x, bench.end.y + 120.0)
	var into: Vector2 = Layout.resolve_move(from, Vector2(0.0, -400.0), Layout.PLAYER_RADIUS)
	return _T.assert_false(
		bench.has_point(into), "walking into the bench does not put you inside it"
	)


## Per-axis resolution, so a player pressed against the bench still slides along it. They
## are usually walking with their lamp pointed somewhere else, and sticking to furniture in
## that state feels like the game seizing up.
func test_movement_slides_along_furniture() -> String:
	var bench: Rect2 = Layout.bench_rect()
	var from: Vector2 = Vector2(bench.get_center().x, bench.end.y + Layout.PLAYER_RADIUS + 2.0)
	var to: Vector2 = Layout.resolve_move(from, Vector2(60.0, -400.0), Layout.PLAYER_RADIUS)
	return _T.assert_gt(to.x, from.x, "pressed into the bench, you still move sideways")


func test_the_player_cannot_leave_the_floor() -> String:
	var out: Vector2 = Layout.resolve_move(
		Layout.player_start(), Vector2(-9000.0, 9000.0), Layout.PLAYER_RADIUS
	)
	return _T.assert_true(
		Layout.floor_rect().has_point(out), "movement is clamped to the room"
	)


## Every station has to be reachable from open floor, or an order naming it is unfillable
## and the shift is unwinnable in a way nothing else in the build would report.
func test_every_flask_is_reachable_from_open_floor() -> String:
	for i: int in range(Layout.STATION_COUNT):
		var flask: Vector2 = Layout.station_position(i)
		var standing: Vector2 = Vector2(flask.x, Layout.BENCH_BOTTOM + Layout.PLAYER_RADIUS + 6.0)
		if Layout.bench_rect().grow(Layout.PLAYER_RADIUS).has_point(standing):
			return "flask %d has no standing room in front of it" % i
		if standing.distance_to(flask) > Layout.REACH:
			return "flask %d is out of reach from the floor in front of it" % i
	return ""


func test_every_carboy_is_reachable_from_open_floor() -> String:
	for i: int in range(Layout.CARBOY_COUNT):
		var stand: Vector2 = Layout.carboy_position(i)
		var standing: Vector2 = Vector2(Layout.RACK_RIGHT + Layout.PLAYER_RADIUS + 10.0, stand.y)
		if standing.distance_to(stand) > Layout.REACH:
			return "carboy %d is out of reach from the floor beside it" % i
	return ""


func test_the_bench_and_the_rack_do_not_overlap() -> String:
	return _T.assert_false(
		Layout.bench_rect().intersects(Layout.rack_rect()),
		"the two pieces of furniture are separate"
	)

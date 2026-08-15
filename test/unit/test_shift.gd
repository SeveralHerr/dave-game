extends RefCounted

## The resource axis, asserted in the exact words the casting used: goodwill that decays
## ONLY while being observed. The word "only" is the whole design, and it is invisible in a
## screenshot — a meter that drained on a timer would look identical for the first second.

var _T

const STEP: float = 1.0 / 60.0

var _shift: Shift = null


func setup() -> void:
	_shift = Shift.new(20260815)
	_shift.begin()


func _run(seconds: float, watching: bool) -> void:
	var frames: int = int(round(seconds / STEP))
	for i: int in range(frames):
		_shift.tick(STEP, watching)


func test_goodwill_holds_when_nobody_is_being_looked_at() -> String:
	_run(3.0, false)
	return _T.assert_float_eq(
		_shift.goodwill, Shift.GOODWILL_MAX, 0.001,
		"three seconds of not looking costs nothing at all"
	)


func test_goodwill_drains_at_the_stated_rate_while_watched() -> String:
	_run(1.0, true)
	return _T.assert_float_eq(
		_shift.goodwill, Shift.GOODWILL_MAX - Shift.GOODWILL_DRAIN, 0.2,
		"one second of eye contact costs exactly one second of drain"
	)


## Look away and the number stops where it stopped. Asserted after a drain so a
## still-falling meter cannot pass by accident.
func test_goodwill_stops_the_moment_the_lamp_leaves() -> String:
	_run(1.0, true)
	var held: float = _shift.goodwill
	_run(3.0, false)
	return _T.assert_float_eq(
		_shift.goodwill, held, 0.001, "the meter freezes rather than easing back down"
	)


func test_reading_the_order_takes_a_held_look() -> String:
	_run(Shift.REVEAL_SECONDS * 0.5, true)
	var err: String = _T.assert_false(_shift.known, "half a glance reads nothing")
	if err != "":
		return err
	_run(Shift.REVEAL_SECONDS, true)
	return _T.assert_true(_shift.known, "a held look reads the clipboard")


## A glance, a look away, another glance must not add up to a read — otherwise the cheapest
## strategy is to flick the lamp across them repeatedly and the resource never gets spent.
func test_partial_glances_do_not_accumulate() -> String:
	for i: int in range(6):
		_run(Shift.REVEAL_SECONDS * 0.4, true)
		_run(0.1, false)
	return _T.assert_false(
		_shift.known, "six interrupted glances still read nothing"
	)


func test_looking_away_does_not_unlearn_a_read_order() -> String:
	_run(Shift.REVEAL_SECONDS + 0.05, true)
	var err: String = _T.assert_true(_shift.known, "order was read")
	if err != "":
		return err
	_run(5.0, false)
	return _T.assert_true(_shift.known, "what you read stays read")


## The escalation: from 03:20 the order is amended under you, which un-knows it and forces
## a second look. This is the only thing that makes the resource genuinely scarce.
func test_amendment_forces_a_second_look() -> String:
	_run(Shift.REVEAL_SECONDS + 0.05, true)
	var revision: int = _shift.current.revision
	_run(Shift.PHASE_B_AT, false)
	var err: String = _T.assert_true(_shift.known, "still known on the way into phase B")
	if err != "":
		return err
	_run(4.0, false)
	err = _T.assert_gt(_shift.current.revision, revision, "the order was amended")
	if err != "":
		return err
	return _T.assert_false(_shift.known, "an amendment withholds the order again")


func test_clock_runs_from_three_to_four() -> String:
	var err: String = _T.assert_eq(_shift.clock_text(), "03:00", "the shift starts at 03:00")
	if err != "":
		return err
	# Nudged past each boundary rather than landing exactly on it: accumulating 1/60 into a
	# float lands either side of 45.0, and a minute readout that floors would then read
	# 03:29 for a reason that has nothing to do with the clock being wrong.
	_run(Shift.DURATION * 0.5 + 0.05, false)
	err = _T.assert_eq(_shift.clock_text(), "03:30", "half the run is half the hour")
	if err != "":
		return err
	_run(Shift.DURATION * 0.5, false)
	return _T.assert_eq(_shift.clock_text(), "04:00", "the shift ends at 04:00")


func test_exhausted_goodwill_ends_the_shift() -> String:
	_run(Shift.GOODWILL_MAX / Shift.GOODWILL_DRAIN + 0.5, true)
	return _T.assert_eq(_shift.outcome_text(), "STOOD DOWN", "spent goodwill stands you down")


func test_running_out_of_clock_overruns() -> String:
	_run(Shift.DURATION + 0.1, false)
	return _T.assert_eq(_shift.outcome_text(), "OVERRUN", "04:00 with work outstanding")


## The constraint's other half: the door is only an exit once the work is done. Before that
## it is furniture, and the relocation rule is teaching itself at no cost.
func test_cannot_leave_before_the_work_is_filed() -> String:
	return _T.assert_false(_shift.try_leave(), "an unfinished shift cannot be walked out of")


func test_filing_every_order_authorises_the_exit() -> String:
	for i: int in range(Shift.ORDER_COUNT):
		var order: Order = _shift.current
		_shift.file_flask(order.station, order.solution, order.target_ml, false)
	var err: String = _T.assert_true(_shift.all_filed(), "six orders filed")
	if err != "":
		return err
	err = _T.assert_eq(_shift.accepted_count(), Shift.ORDER_COUNT, "all six were on target")
	if err != "":
		return err
	return _T.assert_true(_shift.try_leave(), "a finished shift can be left")


## Variance is recorded, never refused. The building does not punish you; it writes it down.
func test_out_of_tolerance_is_filed_with_a_variance() -> String:
	var order: Order = _shift.current
	var over: float = order.target_ml + order.tolerance_ml + 5.0
	var record: Dictionary = _shift.file_flask(order.station, order.solution, over, false)
	var err: String = _T.assert_false(bool(record["accepted"]), "it was out of tolerance")
	if err != "":
		return err
	err = _T.assert_float_eq(
		float(record["variance"]), order.tolerance_ml + 5.0, 0.001, "the variance is recorded"
	)
	if err != "":
		return err
	return _T.assert_eq(_shift.filed.size(), 1, "it was filed anyway")


func test_wrong_solution_is_rejected() -> String:
	var order: Order = _shift.current
	var wrong: int = (order.solution + 1) % Palette.solution_count()
	var record: Dictionary = _shift.file_flask(order.station, wrong, order.target_ml, false)
	return _T.assert_false(bool(record["accepted"]), "the wrong solution is not accepted")


func test_contaminated_flask_is_rejected() -> String:
	var order: Order = _shift.current
	var record: Dictionary = _shift.file_flask(
		order.station, order.solution, order.target_ml, true
	)
	return _T.assert_false(bool(record["accepted"]), "a mixed flask is not accepted")


func test_tolerances_tighten_as_the_hour_closes() -> String:
	var early: float = _shift.current.tolerance_ml
	_run(Shift.PHASE_C_AT + 1.0, false)
	_shift.file_flask(_shift.current.station, _shift.current.solution, _shift.current.target_ml, false)
	return _T.assert_gt(
		early, _shift.current.tolerance_ml, "the last orders are tighter than the first"
	)

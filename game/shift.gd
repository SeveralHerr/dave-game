class_name Shift
extends RefCounted

## The last hour of a night shift, and the goodwill you are spending to get through it.
##
## Deliberately node-free. The clock, the escalation schedule, the order queue and the
## goodwill rule are all pure state advanced by `tick()`, which means the drawn axes can be
## asserted headlessly — including the one that is invisible in a screenshot: that goodwill
## moves when and *only* when the lamp is on the Principal.

## 90 real seconds is 60 shift minutes: 03:00 to 04:00.
const DURATION: float = 90.0
const SHIFT_START_MINUTES: int = 180
const SHIFT_MINUTES: int = 60

const GOODWILL_MAX: float = 100.0
## Per second of being looked at. Roughly nine seconds of eye contact in a whole shift,
## which is generous while the Principal stands still and is not once they start following.
const GOODWILL_DRAIN: float = 11.0

## Reading the clipboard is not instantaneous — you have to hold the lamp on them, and the
## holding is what costs. A glance that lands for two frames tells you nothing.
const REVEAL_SECONDS: float = 0.35

const ORDER_COUNT: int = 6
const FLASK_CAPACITY: float = 100.0

enum Outcome {
	RUNNING,
	## Every order filed and out through the door. The only good ending.
	RELIEVED,
	## 04:00 arrived with work outstanding. Nobody says anything about it.
	OVERRUN,
	## Goodwill exhausted. The Principal takes the shift back off you.
	STOOD_DOWN,
}

## Phase boundaries in real seconds. The escalation the scope line asks for: tolerances
## tighten, orders start getting amended under you, and at 03:40 the Principal steps off
## the wall and follows you around the floor — which is what turns "don't look at them"
## from a rule you obey into a rule you fight.
const PHASE_B_AT: float = 30.0
const PHASE_C_AT: float = 60.0

var elapsed: float = 0.0
var goodwill: float = GOODWILL_MAX
var outcome: Outcome = Outcome.RUNNING

var current: Order = null
var order_index: int = 0
## False whenever there is something on the clipboard you have not read. Cleared by an
## amendment, which is the whole reason a second look is ever necessary.
var known: bool = false
var reveal_progress: float = 0.0

var filed: Array[Dictionary] = []
var variance_total: float = 0.0
## Set for one frame when the order changes under the player, so the HUD can print a line
## about it without polling for differences.
var notice: String = ""

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _amend_in: float = 0.0
var _amended: bool = false


func _init(seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value


func begin() -> void:
	elapsed = 0.0
	goodwill = GOODWILL_MAX
	outcome = Outcome.RUNNING
	order_index = 0
	filed.clear()
	variance_total = 0.0
	notice = ""
	_issue()


func phase() -> int:
	if elapsed >= PHASE_C_AT:
		return 2
	if elapsed >= PHASE_B_AT:
		return 1
	return 0


func running() -> bool:
	return outcome == Outcome.RUNNING


## 03:00 through 04:00, counting the real 90 seconds as sixty shift minutes.
func clock_text() -> String:
	var minutes: int = SHIFT_START_MINUTES + int(
		floorf(clampf(elapsed / DURATION, 0.0, 1.0) * float(SHIFT_MINUTES))
	)
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func time_left() -> float:
	return maxf(0.0, DURATION - elapsed)


func all_filed() -> bool:
	return order_index >= ORDER_COUNT


## `watching` is the single input from the world: is the lamp on the Principal this frame.
## Everything about the resource axis is decided here and nowhere else.
func tick(delta: float, watching: bool) -> void:
	if not running():
		return
	notice = ""
	elapsed += delta

	if watching:
		goodwill = maxf(0.0, goodwill - GOODWILL_DRAIN * delta)
		if current != null and not known:
			reveal_progress += delta
			if reveal_progress >= REVEAL_SECONDS:
				known = true
				notice = "ORDER READ"
	else:
		# Not a decay. Look away and the number stops exactly where it stopped — that
		# specificity is the drawn axis and softening it into a slow drain would erase it.
		reveal_progress = 0.0

	if current != null and not all_filed() and phase() > 0 and not _amended:
		_amend_in -= delta
		if _amend_in <= 0.0:
			_amend()

	if goodwill <= 0.0:
		outcome = Outcome.STOOD_DOWN
	elif elapsed >= DURATION:
		outcome = Outcome.OVERRUN


## Seal whatever is in a flask and file it under the Principal's name. Always succeeds:
## being out of tolerance is not punished, it is *recorded*, which is the difference
## between a clinical building and a game with a fail buzzer.
func file_flask(station_index: int, solution_index: int, level_ml: float, contaminated: bool) -> Dictionary:
	var record: Dictionary = {
		"station": station_index,
		"solution": solution_index,
		"level_ml": level_ml,
		"contaminated": contaminated,
		"variance": 0.0,
		"accepted": false,
	}
	if current == null or not running():
		return record
	if contaminated or not current.matches(station_index, solution_index):
		record["variance"] = current.target_ml
		record["accepted"] = false
		notice = "REJECTED - WRONG SPECIMEN"
	else:
		record["variance"] = current.variance(level_ml)
		record["accepted"] = current.within_tolerance(level_ml)
		notice = "FILED" if record["accepted"] else "FILED - VARIANCE NOTED"
	variance_total += float(record["variance"])
	filed.append(record)
	order_index += 1
	if all_filed():
		current = null
		known = true
		notice = "ALL ORDERS FILED - EGRESS AUTHORISED"
	else:
		_issue()
	return record


## Called by the world when the player reaches the exit. Only a shift with everything filed
## can actually be left; otherwise the door is just a door.
func try_leave() -> bool:
	if not running() or not all_filed():
		return false
	outcome = Outcome.RELIEVED
	return true


func _issue() -> void:
	var tolerances: PackedFloat32Array = PackedFloat32Array([4.0, 2.5, 1.5])
	var tolerance: float = tolerances[phase()]
	var target: float = float(_rng.randi_range(5, 15)) * 5.0
	current = Order.new(
		_rng.randi_range(0, Layout.STATION_COUNT - 1),
		_rng.randi_range(0, Palette.solution_count() - 1),
		target,
		tolerance
	)
	known = false
	reveal_progress = 0.0
	_amended = false
	_amend_in = 3.6 if phase() == 1 else 2.4


## The amendment. Changes the order out from under a fill already in progress and — this is
## the part that costs — un-knows it, so the only way to find out what changed is to put the
## lamp back on the person whose patience you are burning.
func _amend() -> void:
	if current == null:
		return
	_amended = true
	current.revision += 1
	var shift_ml: float = float(_rng.randi_range(2, 6)) * 5.0
	if _rng.randf() < 0.5:
		shift_ml = -shift_ml
	current.target_ml = clampf(current.target_ml + shift_ml, 15.0, 80.0)
	if phase() >= 2 and _rng.randf() < 0.45:
		current.solution = (current.solution + 1) % Palette.solution_count()
	known = false
	reveal_progress = 0.0
	notice = "ORDER AMENDED - REVISION %d" % current.revision


func outcome_text() -> String:
	match outcome:
		Outcome.RELIEVED: return "RELIEVED"
		Outcome.OVERRUN: return "OVERRUN"
		Outcome.STOOD_DOWN: return "STOOD DOWN"
		_: return "IN PROGRESS"


func accepted_count() -> int:
	var total: int = 0
	for record: Dictionary in filed:
		if bool(record["accepted"]):
			total += 1
	return total

extends RefCounted

## The drawn constraint: the exit moves whenever it is directly visible.
##
## Worth asserting rather than eyeballing, because the failure mode is invisible in play —
## a door that relocates on every frame it is lit reads as "the door is broken", and a door
## whose cooldown never expires reads as "the rule stopped working", and a screenshot of
## either one looks exactly like a screenshot of the correct behaviour.

var _T

var _door: ExitDoor = null


func setup() -> void:
	_door = ExitDoor.new()


func teardown() -> void:
	if _door != null:
		_door.free()
		_door = null


func test_door_holds_still_while_unobserved() -> String:
	var bay: int = _door.bay
	for i: int in range(120):
		_door.consider(1.0 / 60.0, false)
	return _T.assert_eq(_door.bay, bay, "two seconds unlit and the door has not moved")


func test_door_moves_when_looked_at() -> String:
	var bay: int = _door.bay
	var moved: bool = _door.consider(1.0 / 60.0, true)
	var err: String = _T.assert_true(moved, "looking at it relocates it immediately")
	if err != "":
		return err
	return _T.assert_true(_door.bay != bay, "and it lands in a different bay")


## Never the same bay twice in a row. A relocation that put the door back where it was
## would read as the rule failing, and the player would learn to distrust the schematic.
func test_door_never_relocates_onto_itself() -> String:
	for i: int in range(30):
		var before: int = _door.bay
		_door.consider(ExitDoor.RELOCATE_COOLDOWN + 0.1, true)
		if _door.bay == before:
			return "door relocated into the bay it was already in (bay %d)" % before
	return ""


## Staring costs one move, not thirty. Without the cooldown a held look would walk the door
## around the room at sixty bays a second and the schematic would be unreadable.
func test_cooldown_limits_a_held_look_to_one_move() -> String:
	_door.consider(1.0 / 60.0, true)
	var after_first: int = _door.bay
	for i: int in range(20):
		_door.consider(1.0 / 60.0, true)
	return _T.assert_eq(
		_door.bay, after_first, "a third of a second of staring is still one relocation"
	)


func test_cooldown_expires() -> String:
	_door.consider(1.0 / 60.0, true)
	var after_first: int = _door.bay
	_door.consider(ExitDoor.RELOCATE_COOLDOWN + 0.05, true)
	return _T.assert_true(_door.bay != after_first, "the door moves again once the cooldown lapses")


func test_every_bay_sits_on_a_wall() -> String:
	for bay: int in range(Layout.bay_count()):
		var at: Vector2 = Layout.bay_position(bay)
		var on_wall: bool = (
			is_equal_approx(at.y, Layout.FLOOR_TOP)
			or is_equal_approx(at.y, Layout.FLOOR_BOTTOM)
			or is_equal_approx(at.x, Layout.FLOOR_RIGHT)
		)
		if not on_wall:
			return "bay %d at %s is not on a wall" % [bay, str(at)]
	return ""


## The normal is what orients the plaque and the threshold, so a wrong one draws a doorway
## opening into the wall it is set in. Cheap to assert, silent and ugly to miss.
func test_bay_normals_point_out_of_the_building() -> String:
	for bay: int in range(Layout.bay_count()):
		var at: Vector2 = Layout.bay_position(bay)
		var outward: Vector2 = at + Layout.bay_normal(bay) * 40.0
		if Layout.floor_rect().has_point(outward):
			return "bay %d normal points back into the room" % bay
	return ""


func test_touch_range_reaches_from_in_front_of_the_door() -> String:
	var at: Vector2 = _door.position
	var inside: Vector2 = at - Layout.bay_normal(_door.bay) * 60.0
	return _T.assert_true(_door.touching(inside), "standing just inside the doorway counts as touching")


## The coupling between the lamp's reach and the door, which `consider()` cannot express:
## it takes `visible_now` as a parameter, so every test above supplies the answer to the
## only question that matters in the running game. A runtime check aimed the lamp at a door
## 840 px away and reported the constraint dead — it was not, the beam simply ends at 545 px.
##
## Both directions are the design. Close up the rule must always be able to fire, or the
## exit could be walked into while lit; from across the room it must not, or a stray sweep
## would shuffle the door all shift and the schematic would be unreadable.
func test_the_door_is_lightable_from_touching_distance() -> String:
	for bay: int in range(Layout.bay_count()):
		var at: Vector2 = Layout.bay_position(bay)
		var normal: Vector2 = Layout.bay_normal(bay)
		# Standing inside the room (the normal points out of the building), facing the door.
		var standing: Vector2 = at - normal * Layout.DOOR_TOUCH
		if not Attention.observes(standing, normal, at):
			return "bay %d cannot be lit from touching distance - the exit could be walked into while looked at" % bay
	return ""


func test_the_door_is_out_of_lamp_reach_from_the_far_side_of_the_room() -> String:
	var start: Vector2 = Layout.player_start()
	var far: Vector2 = Layout.bay_position(2)
	var err: String = _T.assert_gt(
		start.distance_to(far), Attention.RANGE,
		"the far wall is beyond the beam, so sweeping the room does not shuffle the exit"
	)
	if err != "":
		return err
	return _T.assert_false(
		Attention.observes(start, (far - start).normalized(), far),
		"and pointing straight at it from the start position still does not reach"
	)

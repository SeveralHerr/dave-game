class_name ExitDoor
extends Node2D

## The way out, and the drawn constraint: it moves whenever it is directly visible.
##
## The relocation is not random punishment — it is legible and it is instant. Put the lamp
## on the door and the door is somewhere else, with a printed line to say which bay. The
## schematic layer keeps showing the truth, so the player is never lost; they are simply
## never allowed to *look* at the thing they are walking toward.

signal relocated(bay: int)

## Long enough that sweeping the lamp past the door costs you one move rather than five,
## short enough that staring at it is hopeless.
const RELOCATE_COOLDOWN: float = 0.55

var bay: int = 6
var plaque_name: String = Ledger.PRINCIPAL_NAME
## Set once every order is filed. Before that the door is furniture — the constraint is
## still teaching itself, and the player learns the rule long before it matters.
var authorised: bool = false

var _cooldown: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(start_bay: int = 6) -> void:
	bay = start_bay
	_rng.randomize()
	position = Layout.bay_position(start_bay)
	rotation = Layout.bay_normal(start_bay).angle() - PI * 0.5


## Returns true if the door moved this frame. `visible_now` comes straight from
## Attention.observes — the same predicate that decides whether goodwill is draining.
func consider(delta: float, visible_now: bool) -> bool:
	_cooldown = maxf(0.0, _cooldown - delta)
	if not visible_now or _cooldown > 0.0:
		return false
	_relocate()
	return true


func touching(point: Vector2) -> bool:
	return point.distance_to(position) <= Layout.DOOR_TOUCH + Layout.PLAYER_RADIUS


func _relocate() -> void:
	var next: int = bay
	while next == bay:
		next = _rng.randi_range(0, Layout.bay_count() - 1)
	bay = next
	_cooldown = RELOCATE_COOLDOWN
	position = Layout.bay_position(bay)
	rotation = Layout.bay_normal(bay).angle() - PI * 0.5
	queue_redraw()
	relocated.emit(bay)


## Drawn in local space, and the node's rotation puts it on whichever wall it currently
## claims. Local -Y is *into the room* on every wall — `Layout.bay_normal` points outward
## and the rotation is built from it — so everything the player is meant to see stacks in
## that direction and a bay on the bottom wall reads the same way up as one on the top.
func _draw() -> void:
	var half: float = Layout.DOOR_WIDTH * 0.5
	var depth: float = Layout.WALL_THICKNESS

	# The opening cut through the wall.
	draw_rect(Rect2(-half, -depth, Layout.DOOR_WIDTH, depth * 2.0), Palette.DOOR_LEAF, true)
	# Frame uprights, heavier than the wall so the doorway reads as a fixture.
	draw_line(Vector2(-half, -depth), Vector2(-half, depth), Palette.DOOR_FRAME, 6.0)
	draw_line(Vector2(half, -depth), Vector2(half, depth), Palette.DOOR_FRAME, 6.0)

	# Threshold stripe on the floor inside the doorway. Hazard-tape geometry without
	# hazard-tape colours — the building marks its edges, it does not warn you about them.
	for i: int in range(7):
		var x: float = -half + 8.0 + float(i) * 15.0
		draw_line(
			Vector2(x, -depth - 4.0), Vector2(x + 9.0, -depth - 16.0),
			UiTheme.with_alpha(Palette.THRESHOLD, 0.55), 3.0
		)

	_draw_plaque(depth)

	if authorised:
		draw_line(
			Vector2(-half, -depth - 56.0), Vector2(half, -depth - 56.0),
			UiTheme.with_alpha(UiTheme.ACCENT, 0.9), 3.0
		)


## The plaque still carries the name of the person whose shift this is — and reading it
## means putting the lamp on the door, which means the door will not be here when you look
## back. That is the whole game in one prop, so it is drawn large enough to be worth it.
func _draw_plaque(depth: float) -> void:
	var plate: Rect2 = Rect2(-56.0, -depth - 48.0, 112.0, 26.0)
	draw_rect(plate, Palette.DOOR_PLAQUE, true)
	draw_rect(plate, Color(0.22, 0.26, 0.27), false, 1.5)
	draw_string(
		UiTheme.tracked_font(), Vector2(plate.position.x, plate.position.y + 19.0),
		plaque_name, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 17,
		Color(0.10, 0.13, 0.14)
	)

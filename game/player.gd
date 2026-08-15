class_name Player
extends Node2D

## The understudy, and the lamp they were issued.
##
## The body faces the lamp, not the direction of travel, because that mismatch is the whole
## motor skill of the game: by the last minute you are walking backwards toward a door with
## your light pointed away from it and a person you must not look at drifting into frame.

## Where the lamp sits relative to the body, along the facing direction. Offsetting it
## forward keeps the player's own silhouette out of the brightest part of the beam.
const LAMP_OFFSET: float = 20.0

const BODY_RADIUS: float = 24.0
const HEAD_RADIUS: float = 14.0

var facing: Vector2 = Vector2.DOWN
var carrying: Carboy = null

var _lamp: PointLight2D = null


func _init() -> void:
	position = Layout.player_start()


func _ready() -> void:
	_lamp = PointLight2D.new()
	_lamp.texture = LightTextures.cone()
	_lamp.texture_scale = LightTextures.cone_scale()
	_lamp.color = UiTheme.LAMP
	_lamp.energy = 1.35
	# Additive over a dark CanvasModulate. Godot's 2D lighting multiplies a light by the
	# surface it lands on, so adding keeps the solutions' hues instead of washing the room
	# toward white — which matters when telling amber from violet is a scored decision.
	_lamp.blend_mode = Light2D.BLEND_MODE_ADD
	# Clipped by the wall occluders in Room. A beam that ran off the top of the building and
	# over the HUD read as a room with no ceiling.
	_lamp.shadow_enabled = true
	_lamp.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	_lamp.shadow_filter_smooth = 2.0
	add_child(_lamp)

	# Spill. The cone's apex is the one spot the cone does not light, so without this the
	# player is a dark blob at the point of the beam — invisible, and it is the thing they
	# are steering. Small and warm, so it reads as light escaping the bracket rather than
	# as a second light source, and far too weak to help them see anything by.
	var spill: PointLight2D = PointLight2D.new()
	spill.texture = LightTextures.glow()
	spill.texture_scale = 1.35
	spill.color = UiTheme.LAMP
	# Weak on purpose. A first pass at 0.75 lit the figure evenly enough that the head, the
	# collar and the bracket all blew out into one pale disc — the player was visible and
	# still unreadable, which is the worse failure of the two.
	spill.energy = 0.26
	spill.blend_mode = Light2D.BLEND_MODE_ADD
	spill.shadow_enabled = false
	add_child(spill)

	_aim()


## The point light and cone cookie are placed from `Attention`'s constants, so the beam on
## screen is the predicate the rules use. Aiming is the only place the two ever meet.
func _aim() -> void:
	if _lamp == null:
		return
	_lamp.rotation = facing.angle()
	_lamp.position = facing * LAMP_OFFSET


func lamp_origin() -> Vector2:
	return position + facing * LAMP_OFFSET


func look_at_point(target: Vector2) -> void:
	var offset: Vector2 = target - position
	if offset.length_squared() < 1.0:
		return
	facing = offset.normalized()
	_aim()
	queue_redraw()


func walk(direction: Vector2, delta: float) -> void:
	if direction.length_squared() <= 0.0:
		return
	var step: Vector2 = direction.normalized() * Layout.PLAYER_SPEED * delta
	position = Layout.resolve_move(position, step, Layout.PLAYER_RADIUS)
	_aim()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, facing.angle() + PI * 0.5, Vector2.ONE)

	# Arms, drawn before the torso so they read as behind it. Two stubs is enough for a
	# figure at this size and keeps the silhouette from being a plain circle.
	draw_circle(Vector2(-BODY_RADIUS * 0.82, 2.0), 6.5, Palette.PLAYER_BODY.darkened(0.18))
	draw_circle(Vector2(BODY_RADIUS * 0.82, 2.0), 6.5, Palette.PLAYER_BODY.darkened(0.18))

	draw_circle(Vector2.ZERO, BODY_RADIUS, Palette.PLAYER_BODY)
	# Collar: separates head from torso from directly overhead, where they would otherwise
	# merge into one blob.
	draw_arc(
		Vector2(0.0, -4.0), BODY_RADIUS * 0.72, PI, TAU, 16,
		Palette.PLAYER_BODY.darkened(0.3), 2.5
	)
	draw_circle(Vector2(0.0, -7.0), HEAD_RADIUS, Palette.PLAYER_HEAD)

	# The lamp bracket. The one warm-coloured thing on the figure, sitting at the front of
	# the head, so which way the player is looking is readable even unlit on the schematic.
	draw_rect(Rect2(-9.0, -26.0, 18.0, 8.0), Palette.PLAYER_BRACKET, true)
	draw_line(Vector2(-9.0, -26.0), Vector2(-17.0, -38.0), Palette.PLAYER_BRACKET, 2.5)
	draw_line(Vector2(9.0, -26.0), Vector2(17.0, -38.0), Palette.PLAYER_BRACKET, 2.5)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

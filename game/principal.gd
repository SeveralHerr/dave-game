class_name Principal
extends Node2D

## D. AVERY, whose shift this is, standing there holding the clipboard.
##
## Taller than the player, wider at the shoulders, and carrying the brightest object in the
## building. That contrast is the point: you can always see roughly where they are, so
## avoiding them is a decision rather than a guess — and what you cannot see, ever, without
## paying for it, is what is written on the board they are holding.

const HEIGHT: float = 74.0
const SHOULDER_HALF: float = 30.0
const HIP_HALF: float = 21.0
const HEAD_RADIUS: float = 15.0

const BOARD_WIDTH: float = 34.0
const BOARD_HEIGHT: float = 44.0

## Phase C. Slow — slower than the player, always — because this is a pressure, not a chase.
const FOLLOW_SPEED: float = 84.0
const DRIFT_SPEED: float = 34.0
## They stop at conversational distance and simply stand there, which is worse.
const STANDOFF: float = 210.0

var facing: Vector2 = Vector2.DOWN
## True while the lamp is on them, used only for drawing — the goodwill arithmetic lives in
## Shift and is handed the same boolean, so the tell and the rule share one source.
var observed: bool = false


func _init() -> void:
	position = Layout.principal_start()


func _ready() -> void:
	var glow: PointLight2D = PointLight2D.new()
	glow.texture = LightTextures.glow()
	glow.texture_scale = 1.9
	glow.color = UiTheme.ACCENT
	glow.energy = 0.55
	glow.blend_mode = Light2D.BLEND_MODE_ADD
	glow.position = Vector2(0.0, -HEIGHT * 0.5)
	add_child(glow)


## Phase 0 they hold the wall. Phase 1 they drift, slowly, in your general direction.
## Phase 2 they follow, and the endgame becomes walking backwards toward a door you are not
## allowed to look at while keeping a person out of your cone.
func advance(delta: float, phase: int, target: Vector2) -> void:
	var speed: float = 0.0
	if phase == 1:
		speed = DRIFT_SPEED
	elif phase >= 2:
		speed = FOLLOW_SPEED
	if speed <= 0.0:
		queue_redraw()
		return
	var offset: Vector2 = target - position
	if offset.length() > STANDOFF:
		var step: Vector2 = offset.normalized() * speed * delta
		position = Layout.resolve_move(position, step, Layout.PRINCIPAL_RADIUS)
	if offset.length_squared() > 1.0:
		facing = offset.normalized()
	queue_redraw()


func _draw() -> void:
	var coat: Color = Palette.PRINCIPAL_COAT
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-HIP_HALF, 0.0),
			Vector2(-SHOULDER_HALF, -HEIGHT * 0.62),
			Vector2(-SHOULDER_HALF * 0.72, -HEIGHT),
			Vector2(SHOULDER_HALF * 0.72, -HEIGHT),
			Vector2(SHOULDER_HALF, -HEIGHT * 0.62),
			Vector2(HIP_HALF, 0.0),
		]),
		coat
	)
	# Lapel line, so the coat is a coat and not a wedge.
	draw_line(Vector2(0.0, -HEIGHT), Vector2(0.0, -HEIGHT * 0.28), Palette.PRINCIPAL_TRIM, 2.0)
	draw_circle(Vector2(0.0, -HEIGHT - HEAD_RADIUS * 0.6), HEAD_RADIUS, Palette.PRINCIPAL_HEAD)

	_draw_clipboard()

	# Being looked at is drawn as a thin ring, not a colour change or a shake. Deadpan:
	# they notice, they do not react.
	if observed:
		draw_arc(
			Vector2(0.0, -HEIGHT * 0.5), SHOULDER_HALF + 16.0, 0.0, TAU, 28,
			UiTheme.with_alpha(UiTheme.BAD, 0.75), 2.0
		)


func _draw_clipboard() -> void:
	var held: Vector2 = Vector2(SHOULDER_HALF * 0.55, -HEIGHT * 0.52)
	var board: Rect2 = Rect2(
		held.x - BOARD_WIDTH * 0.5, held.y - BOARD_HEIGHT * 0.5, BOARD_WIDTH, BOARD_HEIGHT
	)
	draw_rect(board, Palette.CLIPBOARD, true)
	draw_rect(board, Color(0.30, 0.33, 0.32), false, 1.5)
	# Clip at the top, then ruled lines. Six of them: one per order on tonight's sheet.
	draw_rect(
		Rect2(held.x - 8.0, board.position.y - 3.0, 16.0, 6.0), Color(0.42, 0.46, 0.45), true
	)
	for i: int in range(6):
		var y: float = board.position.y + 9.0 + float(i) * 6.0
		draw_line(
			Vector2(board.position.x + 4.0, y), Vector2(board.end.x - 4.0, y),
			Color(0.42, 0.46, 0.45, 0.75), 1.0
		)

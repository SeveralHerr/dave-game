class_name Dispensary
extends Node2D

## Fifjadsiaiofjudsew — the whole game, assembled and stepped.
##
## The five drawn axes meet here and nowhere else:
##   verb        decant       — `_decant()`, the only thing that changes a flask
##   subject     night shift  — `Shift`, ticked below, 03:00 to 04:00 in ninety seconds
##   resource    goodwill     — `watching`, computed once and handed to Shift.tick
##   constraint  the exit     — `_door.consider()`, fed the same predicate as `watching`
##   perspective understudy   — `Ledger`, which owns the name on everything
##
## Both rules that punish looking read from one `Attention.observes` call each, on the same
## lamp origin, in the same frame. That is deliberate: if the door and the Principal
## disagreed about what "directly visible" meant, the player would be learning two rules
## instead of one, and the collision the casting handed us would stop being a collision.

const POUR_RATE: float = 34.0
const NOTICE_SECONDS: float = 2.4

const HUD_LAYER: int = 5
const SCHEMATIC_LAYER: int = 1
const REPORT_LAYER: int = 50

var shift: Shift = null
var ledger: Ledger = null

var _player: Player = null
var _principal: Principal = null
var _door: ExitDoor = null
var _schematic: Schematic = null
var _hud: ShiftHud = null
var _report: ResultsScreen = null
var _stations: Array[Station] = []
var _carboys: Array[Carboy] = []

var _notice_left: float = 0.0
var _over: bool = false
## Set from the mouse each frame in normal play, but writable, so the devtools bridge can
## aim the lamp without a cursor. Every rule in the game reads from here.
var _aim: Vector2 = Vector2(960.0, 400.0)
## Set by `aim_lamp`, cleared by the first real mouse motion. Without it the bridge cannot
## aim at anything: `_read_aim` overwrites the aim from the cursor on the very next frame,
## so a scripted lamp lasts a fraction of a second and every assertion about looking at
## something silently measures wherever the mouse happened to be sitting.
var _aim_locked: bool = false


func _ready() -> void:
	ledger = Ledger.new()
	ledger.load_ledger()
	_build_world()
	_build_overlays()
	_start_shift()


func _build_world() -> void:
	# The clear colour is not a canvas item, so the CanvasModulate below never touches it and
	# the default mid grey frames the dark room in a bright border. Set here rather than left
	# to project.godot alone because this is the version I could verify was applied.
	RenderingServer.set_default_clear_color(Palette.VOID)

	var ambient: CanvasModulate = CanvasModulate.new()
	ambient.color = Palette.AMBIENT
	add_child(ambient)

	var room: Room = Room.new()
	room.name = "Room"
	add_child(room)

	for i: int in range(Layout.STATION_COUNT):
		var station: Station = Station.new(i)
		station.name = "Station%d" % i
		add_child(station)
		_stations.append(station)

	for i: int in range(Layout.CARBOY_COUNT):
		var carboy: Carboy = Carboy.new(i)
		carboy.name = "Carboy%d" % i
		add_child(carboy)
		_carboys.append(carboy)

	_door = ExitDoor.new()
	_door.name = "ExitDoor"
	_door.plaque_name = ledger.plaque()
	_door.relocated.connect(_on_door_relocated)
	add_child(_door)

	_principal = Principal.new()
	_principal.name = "Principal"
	add_child(_principal)

	_player = Player.new()
	_player.name = "Player"
	add_child(_player)


func _build_overlays() -> void:
	var schematic_layer: CanvasLayer = CanvasLayer.new()
	schematic_layer.name = "SchematicLayer"
	schematic_layer.layer = SCHEMATIC_LAYER
	add_child(schematic_layer)
	_schematic = Schematic.new()
	_schematic.name = "Schematic"
	schematic_layer.add_child(_schematic)

	var hud_layer: CanvasLayer = CanvasLayer.new()
	# Named to match devtools_config.hud_layer_name so the harness's UI validation knows
	# which layer is chrome and which is the room.
	hud_layer.name = "HUD"
	hud_layer.layer = HUD_LAYER
	add_child(hud_layer)
	_hud = ShiftHud.new()
	_hud.name = "ShiftHud"
	hud_layer.add_child(_hud)

	var report_layer: CanvasLayer = CanvasLayer.new()
	report_layer.name = "ReportLayer"
	report_layer.layer = REPORT_LAYER
	add_child(report_layer)
	_report = ResultsScreen.new()
	_report.name = "ShiftReport"
	_report.heading = "SHIFT REPORT"
	_report.again_label = "TAKE ANOTHER SHIFT"
	_report.menu_label = "CLOCK OFF"
	_report.visible = false
	_report.again_requested.connect(_start_shift)
	_report.menu_requested.connect(func() -> void: get_tree().quit())
	report_layer.add_child(_report)


func _start_shift() -> void:
	_over = false
	_notice_left = 0.0
	if _report != null:
		_report.visible = false
	shift = Shift.new()
	shift.begin()

	for station: Station in _stations:
		station.empty_flask()
	for carboy: Carboy in _carboys:
		carboy.return_home()
	if _player != null:
		_player.position = Layout.player_start()
		_player.carrying = null
	if _principal != null:
		_principal.position = Layout.principal_start()
	if _door != null:
		_door.authorised = false
		_door.plaque_name = ledger.plaque()
		_door.queue_redraw()
	if _hud != null:
		_hud.set_standing_in_for(ledger.plaque())
		_hud.set_notice("")
	_sync_hud()


func _process(delta: float) -> void:
	if _over or shift == null:
		return
	_read_aim()
	_move(delta)
	_carry()

	# One lamp, one origin, one predicate — computed here and shared by every rule that
	# cares about looking. See the class comment.
	var origin: Vector2 = _player.lamp_origin()
	var facing: Vector2 = _player.facing
	var watching: bool = Attention.observes(origin, facing, _principal_eyeline())
	_principal.observed = watching

	shift.tick(delta, watching)
	_decant(delta)
	_principal.advance(delta, shift.phase(), _player.position)
	_light_stations(origin, facing)

	# Same predicate, same origin, same frame as `watching` above. A relocation announces
	# itself through the `relocated` signal, so the return value is deliberately discarded.
	_door.consider(delta, Attention.observes(origin, facing, _door.position))
	_door.authorised = shift.all_filed()

	if shift.all_filed() and _door.touching(_player.position):
		if shift.try_leave():
			_finish()

	if not shift.notice.is_empty():
		_show_notice(shift.notice)
	_notice_left = maxf(0.0, _notice_left - delta)
	if _notice_left <= 0.0 and _hud != null:
		_hud.set_notice("")

	_sync_hud()
	_schematic.refresh(
		_player.position, facing, _principal.position, _door.bay, _door.authorised
	)

	if not shift.running():
		_finish()


func _read_aim() -> void:
	if not _aim_locked and get_viewport() != null:
		_aim = get_global_mouse_position()
	_player.look_at_point(_aim)


## The eyeline is the clipboard, not the floor the Principal is standing on. Aiming at their
## feet should not cost you anything — you have to actually look at the person.
func _principal_eyeline() -> Vector2:
	return _principal.position + Vector2(0.0, -Principal.HEIGHT * 0.55)


func _move(delta: float) -> void:
	var direction: Vector2 = Vector2(
		Input.get_axis("walk_left", "walk_right"),
		Input.get_axis("walk_up", "walk_down")
	)
	_player.walk(direction, delta)


func _carry() -> void:
	if _player.carrying == null:
		return
	var held: Carboy = _player.carrying
	if held.tipping and not is_inf(held.pour_target.x):
		# Mid-pour the vessel goes to the flask rather than staying on the hip. Held at the
		# shoulder it drew straight over the player and the flask both, and the one moment
		# the player most needs to see the meniscus was the moment it was covered up.
		held.position = held.pour_target + Vector2(-106.0, -14.0)
		held.rotation = 0.95
	else:
		# Otherwise carried out to the side, in front of the shoulder — never centred on the
		# body, or the vessel hides the figure and you lose track of which way you are facing.
		held.position = _player.position + _player.facing.rotated(0.7) * 42.0
		held.rotation = 0.0
	held.queue_redraw()


func _decant(delta: float) -> void:
	for carboy: Carboy in _carboys:
		carboy.tipping = false
		carboy.pour_target = Vector2.INF
	var held: Carboy = _player.carrying
	if held == null or not Input.is_action_pressed("decant"):
		return
	var station: Station = nearest_station()
	if station == null:
		return
	held.tipping = true
	held.pour_target = station.position + Vector2(0.0, -Station.BODY_HEIGHT - 18.0)
	station.pour(held.solution, POUR_RATE * delta)


## How brightly the lamp falls on each flask. This is what decides whether a flask reports a
## number or reports that it cannot be read — the information denial that makes decanting
## compete with the other two demands on the beam.
func _light_stations(origin: Vector2, facing: Vector2) -> void:
	for station: Station in _stations:
		var lit: float = Attention.strength(origin, facing, station.position + Vector2(0.0, -30.0))
		if not is_equal_approx(lit, station.lit):
			station.lit = lit
			station.queue_redraw()


func nearest_station() -> Station:
	var best: Station = null
	var best_distance: float = Layout.REACH
	for station: Station in _stations:
		var distance: float = _player.position.distance_to(station.position)
		if distance <= best_distance:
			best_distance = distance
			best = station
	return best


func nearest_carboy() -> Carboy:
	var best: Carboy = null
	var best_distance: float = Layout.REACH
	for carboy: Carboy in _carboys:
		if carboy.carried:
			continue
		var distance: float = _player.position.distance_to(carboy.position)
		if distance <= best_distance:
			best_distance = distance
			best = carboy
	return best


func _unhandled_input(event: InputEvent) -> void:
	# Any real cursor movement hands the lamp straight back to the player, so a scripted aim
	# never strands somebody who picks up the mouse mid-session.
	if event is InputEventMouseMotion:
		_aim_locked = false
	if _over or shift == null:
		return
	if event.is_action_pressed("lift"):
		_toggle_carry()
	elif event.is_action_pressed("seal"):
		_seal()
	elif event.is_action_pressed("void"):
		_void()


func _toggle_carry() -> void:
	if _player.carrying != null:
		var held: Carboy = _player.carrying
		held.carried = false
		held.tipping = false
		held.rotation = 0.0
		held.position = _player.position + _player.facing * 46.0
		held.queue_redraw()
		_player.carrying = null
		_show_notice("SET DOWN")
		return
	var carboy: Carboy = nearest_carboy()
	if carboy == null:
		_show_notice("NOTHING IN REACH")
		return
	carboy.carried = true
	_player.carrying = carboy
	_show_notice("LIFTED %s" % Palette.solution_name(carboy.solution))


## Seal and file. Always accepted, never refused — a variance is recorded, not punished.
func _seal() -> void:
	var station: Station = nearest_station()
	if station == null:
		_show_notice("NO FLASK IN REACH")
		return
	if station.level_ml <= 0.0:
		_show_notice("FLASK %s IS EMPTY" % Layout.station_numeral(station.index))
		return
	shift.file_flask(station.index, station.solution, station.level_ml, station.contaminated)
	# Read the notice here rather than letting _process pick it up. Input is handled before
	# _process, and the next tick() clears `notice` at the top — so the one line the player
	# most wants to see is exactly the one that would be swallowed.
	_show_notice(shift.notice)
	station.empty_flask()
	_sync_targets()


func _void() -> void:
	var station: Station = nearest_station()
	if station == null:
		_show_notice("NO FLASK IN REACH")
		return
	station.empty_flask()
	_show_notice("FLASK %s VOIDED TO SLUICE" % Layout.station_numeral(station.index))
	_sync_targets()


## The scribed target band appears on exactly one flask, and only once the order has been
## read. Everything else on the bench stays blank, which is what stops the player from
## working out the order by elimination and skipping the Principal entirely.
func _sync_targets() -> void:
	for station: Station in _stations:
		var wanted: bool = (
			shift.current != null and shift.known and shift.current.station == station.index
		)
		var target: float = shift.current.target_ml if wanted else -1.0
		var tolerance: float = shift.current.tolerance_ml if wanted else 0.0
		if not is_equal_approx(target, station.target_ml) or not is_equal_approx(tolerance, station.tolerance_ml):
			station.target_ml = target
			station.tolerance_ml = tolerance
			station.queue_redraw()


func _sync_hud() -> void:
	if _hud == null or shift == null:
		return
	_sync_targets()
	_hud.set_clock(shift.clock_text())
	_hud.set_goodwill(shift.goodwill)
	_hud.show_order(shift.current, shift.known, shift.order_index)


func _show_notice(text: String) -> void:
	_notice_left = NOTICE_SECONDS
	if _hud != null:
		_hud.set_notice(text)


func _on_door_relocated(bay: int) -> void:
	_show_notice("EGRESS REASSIGNED - BAY %d" % (bay + 1))


func _finish() -> void:
	if _over:
		return
	_over = true
	ledger.record_shift()
	if _door != null:
		_door.plaque_name = ledger.plaque()
		_door.queue_redraw()
	if _hud != null:
		_hud.set_standing_in_for(ledger.plaque())
	if _report == null:
		return
	_report.visible = true
	_report.present(report_rows(), [], verdict_line())


## Split out so a test can assert the report's contents without instantiating the screen.
func report_rows() -> Array:
	return [
		{"label": "OUTCOME", "value": shift.outcome_text()},
		{"label": "FILED", "value": "%d / %d" % [shift.filed.size(), Shift.ORDER_COUNT]},
		{"label": "IN TOLERANCE", "value": str(shift.accepted_count())},
		{"label": "TOTAL VARIANCE", "value": "%.1f ML" % shift.variance_total},
		{"label": "GOODWILL LEFT", "value": str(int(ceil(shift.goodwill)))},
		{"label": "CLOCKED OUT", "value": shift.clock_text()},
	]


## The deadpan payoff. Filed under their name, and one more letter of it gone.
func verdict_line() -> String:
	var remaining: int = Ledger.letters_remaining(ledger.shifts)
	if remaining <= 0:
		return "FILED UNDER %s.   THE NAME ON THE DOOR IS NOT THEIRS ANY MORE." % ledger.plaque()
	if remaining == 1:
		return "FILED UNDER %s.   ONE LETTER OF THE NAME REMAINS." % ledger.plaque()
	return "FILED UNDER %s.   %d LETTERS OF THE NAME REMAIN." % [ledger.plaque(), remaining]

# ------------------------------------------------------------- devtools-facing accessors

## Aim the lamp without a cursor. The bridge needs this because every rule in the game keys
## off where the lamp points, and a headless or scripted session has no mouse to point it.
func aim_lamp(at: Vector2) -> void:
	_aim = at
	_aim_locked = true
	if _player != null:
		_player.look_at_point(at)


func place_player(at: Vector2) -> void:
	if _player != null:
		_player.position = Layout.clamp_to_floor(at, Layout.PLAYER_RADIUS)


func player_node() -> Player:
	return _player


func principal_node() -> Principal:
	return _principal


func door_node() -> ExitDoor:
	return _door


func station_node(index: int) -> Station:
	if index < 0 or index >= _stations.size():
		return null
	return _stations[index]


func carboy_node(index: int) -> Carboy:
	if index < 0 or index >= _carboys.size():
		return null
	return _carboys[index]


func hud_node() -> ShiftHud:
	return _hud


## Merged into every devtools reply as `status`. A shift that has quietly died still answers
## the bus with well-formed zeros, and these four fields are what make that visible.
func status_snapshot() -> Dictionary:
	if shift == null:
		return {"shift": "absent"}
	return {
		"clock": shift.clock_text(),
		"outcome": shift.outcome_text(),
		"goodwill": snappedf(shift.goodwill, 0.1),
		"order_known": shift.known,
		"filed": shift.order_index,
		"door_bay": -1 if _door == null else _door.bay,
		"watching": _principal != null and _principal.observed,
	}

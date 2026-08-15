extends RefCounted

## Project DevTools verbs for Fifjadsiaiofjudsew.
##
## Every rule in this game keys off where a lamp is pointing, and the bridge has no cursor.
## Without `aim_lamp` there is no way to assert the two drawn constraints at runtime at all
## — you can read that goodwill is 100 and learn nothing, because nothing was ever looked
## at. These verbs exist to put the game into states the generic primitives cannot express:
## a lamp on a person, a lamp on a door, a flask part-filled.
##
## Every setter here leaves the game somewhere the game itself could have got to. `fill_flask`
## goes through `Station.pour`, so contamination still happens; `read_order` advances the
## same reveal the player would have to hold the lamp for. A verb that wrote the flask level
## directly would be testing a number nobody can reach by playing.

var _dev: Node


func register_commands(dev: Node) -> void:
	_dev = dev
	dev.register_command("aim_lamp", _cmd_aim_lamp)
	dev.register_command("place_player", _cmd_place_player)
	dev.register_command("fill_flask", _cmd_fill_flask)
	dev.register_command("read_order", _cmd_read_order)
	dev.register_command("shift_state", _cmd_shift_state)
	dev.register_command("skip_to", _cmd_skip_to)

	# Merged into every reply. A shift that has ended, or a scene that never built, keeps
	# answering the bus with well-formed zeros otherwise — which looks exactly like a pass.
	dev.register_status_provider(_status)


func _game() -> Dispensary:
	if _dev == null:
		return null
	var scene: Node = _dev.get_tree().current_scene
	return scene as Dispensary


func _status(_args: Dictionary) -> Dictionary:
	var game: Dispensary = _game()
	if game == null:
		return {"game": "absent"}
	return game.status_snapshot()


func _fail(message: String) -> Dictionary:
	return {"success": false, "message": message, "data": {}}


## Point the lamp at a world position, or straight at a named subject. Naming the subject is
## what makes an assertion readable: `--args '{"at":"principal"}'` says what the test means.
func _cmd_aim_lamp(args: Dictionary) -> Dictionary:
	var game: Dispensary = _game()
	if game == null:
		return _fail("dispensary not in tree")
	var target: Vector2 = Vector2.ZERO
	var subject: String = str(args.get("at", ""))
	match subject:
		"principal":
			target = game.principal_node().position + Vector2(0.0, -Principal.HEIGHT * 0.55)
		"door":
			target = game.door_node().position
		"flask":
			target = Layout.station_position(int(args.get("index", 0)))
		"away":
			# Deliberately provided. "Look at nothing" is a state the rules care about and
			# it is awkward to express as a coordinate without knowing where the door went.
			target = game.player_node().position + Vector2(0.0, 400.0)
		_:
			if not args.has("x") or not args.has("y"):
				return _fail("pass at=principal|door|flask|away, or x and y")
			target = Vector2(float(args["x"]), float(args["y"]))
	game.aim_lamp(target)
	return {
		"success": true,
		"message": "lamp aimed at %s" % (subject if not subject.is_empty() else str(target)),
		"data": {"aim": [target.x, target.y], "facing": [
			game.player_node().facing.x, game.player_node().facing.y
		]},
	}


func _cmd_place_player(args: Dictionary) -> Dictionary:
	var game: Dispensary = _game()
	if game == null:
		return _fail("dispensary not in tree")
	var subject: String = str(args.get("at", ""))
	var target: Vector2 = Vector2.ZERO
	if subject == "bench":
		target = Layout.station_position(int(args.get("index", 0))) + Vector2(0.0, 150.0)
	elif subject == "rack":
		target = Layout.carboy_position(int(args.get("index", 0))) + Vector2(150.0, 0.0)
	elif subject == "door":
		target = game.door_node().position - Layout.bay_normal(game.door_node().bay) * 60.0
	elif args.has("x") and args.has("y"):
		target = Vector2(float(args["x"]), float(args["y"]))
	else:
		return _fail("pass at=bench|rack|door, or x and y")
	game.place_player(target)
	return {
		"success": true,
		"message": "player placed",
		"data": {"position": [game.player_node().position.x, game.player_node().position.y]},
	}


## Fill a flask the way the player would, through Station.pour — so pouring a second
## solution into a part-filled flask still contaminates it and the verb cannot be used to
## manufacture a state the bench cannot reach.
func _cmd_fill_flask(args: Dictionary) -> Dictionary:
	var game: Dispensary = _game()
	if game == null:
		return _fail("dispensary not in tree")
	var index: int = int(args.get("index", 0))
	var station: Station = game.station_node(index)
	if station == null:
		return _fail("no flask %d" % index)
	var solution: int = int(args.get("solution", 0))
	var amount: float = float(args.get("ml", 40.0))
	station.pour(solution, amount)
	return {
		"success": true,
		"message": "flask %s now %.1f ml" % [Layout.station_numeral(index), station.level_ml],
		"data": {
			"level_ml": station.level_ml,
			"solution": station.solution,
			"contaminated": station.contaminated,
		},
	}


## Hold the lamp on the clipboard long enough to read it, and pay for it. Goes through
## Shift.tick with `watching` true rather than setting `known` — so the goodwill this costs
## is the goodwill a player would have spent, and a test can assert on the price.
func _cmd_read_order(args: Dictionary) -> Dictionary:
	var game: Dispensary = _game()
	if game == null or game.shift == null:
		return _fail("no shift running")
	var before: float = game.shift.goodwill
	var step: float = 1.0 / 60.0
	var spent: float = 0.0
	while not game.shift.known and spent < float(args.get("max_seconds", 2.0)):
		game.shift.tick(step, true)
		spent += step
	return {
		"success": game.shift.known,
		"message": "order read" if game.shift.known else "order still withheld",
		"data": {
			"known": game.shift.known,
			"goodwill_spent": snappedf(before - game.shift.goodwill, 0.01),
			"seconds": snappedf(spent, 0.01),
			"order": "" if game.shift.current == null else game.shift.current.to_line(),
		},
	}


## Advance the shift clock without playing it, so the escalation phases and the endings are
## reachable in a test that does not want to sit through ninety seconds.
func _cmd_skip_to(args: Dictionary) -> Dictionary:
	var game: Dispensary = _game()
	if game == null or game.shift == null:
		return _fail("no shift running")
	var seconds: float = float(args.get("seconds", 30.0))
	var step: float = 1.0 / 60.0
	var elapsed: float = 0.0
	while elapsed < seconds and game.shift.running():
		game.shift.tick(step, false)
		elapsed += step
	return {
		"success": true,
		"message": "advanced to %s (phase %d)" % [game.shift.clock_text(), game.shift.phase()],
		"data": {
			"clock": game.shift.clock_text(),
			"phase": game.shift.phase(),
			"outcome": game.shift.outcome_text(),
		},
	}


func _cmd_shift_state(_args: Dictionary) -> Dictionary:
	var game: Dispensary = _game()
	if game == null:
		return _fail("dispensary not in tree")
	var data: Dictionary = game.status_snapshot()
	data["report"] = game.report_rows()
	data["plaque"] = game.ledger.plaque()
	return {"success": true, "message": "shift state", "data": data}

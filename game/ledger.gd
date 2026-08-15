class_name Ledger
extends RefCounted

## What survives a shift.
##
## The scope line asks for a loop that "resets visibly changed", and the perspective axis
## asks the game to remember that none of this is filed under your name. Both land on the
## same object: the plaque on the door still says D. AVERY, and every shift you stand in
## for them eats one more letter of it and replaces it with a letter of this game's title.
##
## Six letters in the name, six shifts to consume it. That is the whole arc and it is
## deliberately reachable in about ten minutes.

const PRINCIPAL_NAME: String = "D. AVERY"
const CORROSION: String = "FIFJADSIAIOFJUDSEW"
const DEFAULT_PATH: String = "user://fifjadsiaiofjudsew.cfg"

var shifts: int = 0

var _path: String = DEFAULT_PATH


func _init(path: String = DEFAULT_PATH) -> void:
	_path = path


func load_ledger() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(_path) != OK:
		shifts = 0
		return
	shifts = int(config.get_value("shift", "completed", 0))


func save_ledger() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("shift", "completed", shifts)
	config.save(_path)


func record_shift() -> void:
	shifts += 1
	save_ledger()


func plaque() -> String:
	return name_after(shifts)


## The name with `count` of its letters replaced, left to right. Punctuation and the space
## are skipped — the format of the plaque survives, only the person in it goes.
static func name_after(count: int) -> String:
	var out: String = ""
	var eaten: int = 0
	for i: int in range(PRINCIPAL_NAME.length()):
		var ch: String = PRINCIPAL_NAME[i]
		if ch == "." or ch == " ":
			out += ch
			continue
		if eaten < count and eaten < CORROSION.length():
			out += CORROSION[eaten]
		else:
			out += ch
		eaten += 1
	return out


## How many letters are left before the name is entirely gone — the report prints this and
## it is the only forward-looking number in the whole build.
static func letters_remaining(count: int) -> int:
	var letters: int = 0
	for i: int in range(PRINCIPAL_NAME.length()):
		var ch: String = PRINCIPAL_NAME[i]
		if ch != "." and ch != " ":
			letters += 1
	return maxi(0, letters - count)

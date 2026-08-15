class_name Order
extends RefCounted

## One line off the clipboard: put this much of this solution in that flask, to that
## tolerance. The whole drawn verb — decant — is expressed by these four numbers.

var station: int = 0
var solution: int = 0
var target_ml: float = 40.0
var tolerance_ml: float = 4.0
## Bumped when the Principal amends the order mid-fill. It is the reason you have to look
## at them twice, which is the reason the resource drains at all.
var revision: int = 1


func _init(
	station_index: int = 0,
	solution_index: int = 0,
	target: float = 40.0,
	tolerance: float = 4.0
) -> void:
	station = station_index
	solution = solution_index
	target_ml = target
	tolerance_ml = tolerance


func flask_label() -> String:
	return "FLASK %s" % Layout.station_numeral(station)


## Deliberately flat. No adjectives, no urgency, no exclamation — the mash had no
## punctuation in it and the building does not raise its voice.
func to_line() -> String:
	return "%s   %s   %d ML   TOL %s%.1f" % [
		flask_label(), Palette.solution_code(solution), int(round(target_ml)),
		char(0x00B1), tolerance_ml,
	]


func variance(level_ml: float) -> float:
	return absf(level_ml - target_ml)


func within_tolerance(level_ml: float) -> bool:
	return variance(level_ml) <= tolerance_ml


func matches(station_index: int, solution_index: int) -> bool:
	return station == station_index and solution == solution_index

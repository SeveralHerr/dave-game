extends RefCounted

## The perspective axis and the "resets visibly changed" half of the scope line, which are
## the same object: the name on the door is somebody else's, and standing in for them eats
## it one letter at a time.

var _T


func test_a_fresh_ledger_shows_their_name_intact() -> String:
	return _T.assert_eq(Ledger.name_after(0), Ledger.PRINCIPAL_NAME, "shift one is entirely theirs")


func test_each_shift_eats_exactly_one_letter() -> String:
	var first: String = Ledger.name_after(1)
	var err: String = _T.assert_eq(first.length(), Ledger.PRINCIPAL_NAME.length(), "the plaque keeps its shape")
	if err != "":
		return err
	err = _T.assert_eq(first[0], Ledger.CORROSION[0], "the first letter has been replaced")
	if err != "":
		return err
	return _T.assert_eq(
		first.substr(1), Ledger.PRINCIPAL_NAME.substr(1), "and nothing else has"
	)


## Punctuation and the space survive. The format of the plaque outlives the person on it,
## which is a better joke than mangling it into noise.
func test_punctuation_is_never_eaten() -> String:
	var full: String = Ledger.name_after(99)
	var err: String = _T.assert_eq(full[1], ".", "the full stop stays")
	if err != "":
		return err
	return _T.assert_eq(full[2], " ", "the space stays")


func test_the_name_is_fully_consumed_in_six_shifts() -> String:
	var letters: int = Ledger.PRINCIPAL_NAME.replace(".", "").replace(" ", "").length()
	var err: String = _T.assert_eq(letters, 6, "six letters in the name")
	if err != "":
		return err
	err = _T.assert_eq(Ledger.letters_remaining(6), 0, "six shifts consumes it")
	if err != "":
		return err
	return _T.assert_gt(Ledger.letters_remaining(5), 0, "five shifts does not")


func test_letters_remaining_never_goes_negative() -> String:
	return _T.assert_eq(Ledger.letters_remaining(50), 0, "past the end it stays at zero")


## Round-trips through a real ConfigFile in user://, because "resets visibly changed" means
## across relaunches and an in-memory counter would satisfy every other assertion here.
func test_shift_count_survives_a_reload() -> String:
	var path: String = "user://test_ledger_roundtrip.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var writer: Ledger = Ledger.new(path)
	writer.load_ledger()
	writer.record_shift()
	writer.record_shift()

	var reader: Ledger = Ledger.new(path)
	reader.load_ledger()
	var err: String = _T.assert_eq(reader.shifts, 2, "two shifts were remembered")
	if err != "":
		return err
	err = _T.assert_eq(reader.plaque(), Ledger.name_after(2), "and the plaque reflects them")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return err

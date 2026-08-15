extends RefCounted

## The HUD, asserted with zero frames pumped.
##
## The assertion that earns its keep here is the withheld order: an unread order must not
## show the previous order's numbers. That is a one-line mistake to make, it looks completely
## correct on screen — the card is full of plausible text — and it quietly deletes the
## resource axis, because a player who can coast on a stale reading never has to look at
## anybody.

var _T


func _hud_scene() -> PackedScene:
	var hud: ShiftHud = ShiftHud.new()
	hud.name = "ShiftHud"
	var packed: PackedScene = PackedScene.new()
	packed.pack(hud)
	hud.free()
	return packed


func test_hud_fills_the_viewport() -> String:
	var hud: ShiftHud = await _T.instantiate_ui(_hud_scene(), Vector2i(1920, 1080))
	if hud == null:
		return "instantiate_ui returned null"
	var err: String = _T.assert_eq(hud.layout_size(), Vector2(1920, 1080), "the HUD covers 1080p")
	_T.free_ui(hud)
	return err


## Two resolutions, because a HUD positioned from hard-coded 1920s passes the first and
## fails the second — and the failure only shows up on somebody else's monitor.
func test_hud_fills_a_smaller_viewport_too() -> String:
	var hud: ShiftHud = await _T.instantiate_ui(_hud_scene(), Vector2i(1280, 720))
	if hud == null:
		return "instantiate_ui returned null"
	var err: String = _T.assert_eq(hud.layout_size(), Vector2(1280, 720), "the HUD covers 720p")
	_T.free_ui(hud)
	return err


func test_an_unread_order_is_withheld_not_stale() -> String:
	var hud: ShiftHud = await _T.instantiate_ui(_hud_scene(), Vector2i(1920, 1080))
	if hud == null:
		return "instantiate_ui returned null"

	var order: Order = Order.new(1, 2, 45.0, 2.5)
	hud.show_order(order, true, 0)
	var err: String = _T.assert_true(
		hud.order_text().contains("45"), "a read order shows its numbers"
	)
	if err == "":
		# The same order, now un-known — an amendment landing mid-fill.
		hud.show_order(order, false, 0)
		err = _T.assert_eq(
			hud.order_text(), ShiftHud.WITHHELD, "an unread order shows the withheld line"
		)
	if err == "":
		err = _T.assert_false(
			hud.order_text().contains("45"), "and never the numbers it used to show"
		)
	_T.free_ui(hud)
	return err


func test_order_card_reports_revision_and_progress() -> String:
	var hud: ShiftHud = await _T.instantiate_ui(_hud_scene(), Vector2i(1920, 1080))
	if hud == null:
		return "instantiate_ui returned null"
	var order: Order = Order.new(0, 0, 30.0, 4.0)
	order.revision = 3
	hud.show_order(order, true, 4)
	var err: String = _T.assert_true(
		hud.revision_text().contains("3"), "the revision number is on the card"
	)
	if err == "":
		err = _T.assert_true(
			hud.progress_text().contains("4"), "so is how many orders are filed"
		)
	_T.free_ui(hud)
	return err


## Set, not tweened. If this ever routes through a tween the value will be empty headlessly
## and lag the simulation in play — the meter tracks a number that moves every frame.
func test_goodwill_meter_updates_with_no_frames_pumped() -> String:
	var hud: ShiftHud = await _T.instantiate_ui(_hud_scene(), Vector2i(1920, 1080))
	if hud == null:
		return "instantiate_ui returned null"
	hud.set_goodwill(Shift.GOODWILL_MAX * 0.5)
	var err: String = _T.assert_float_eq(hud.goodwill_ratio(), 0.5, 0.001, "the bar is half full")
	if err == "":
		err = _T.assert_eq(hud.goodwill_text(), "50", "and the number agrees with the bar")
	_T.free_ui(hud)
	return err


func test_empty_goodwill_reads_zero() -> String:
	var hud: ShiftHud = await _T.instantiate_ui(_hud_scene(), Vector2i(1920, 1080))
	if hud == null:
		return "instantiate_ui returned null"
	hud.set_goodwill(0.0)
	var err: String = _T.assert_float_eq(hud.goodwill_ratio(), 0.0, 0.001, "the bar is empty")
	_T.free_ui(hud)
	return err


## A game built from a nonsense brief has a verb set nobody can guess, so the controls have
## to be on screen. Asserting they exist stops a later layout tidy-up from quietly dropping
## the one piece of UI the player cannot play without.
func test_controls_are_on_screen() -> String:
	var hud: ShiftHud = await _T.instantiate_ui(_hud_scene(), Vector2i(1920, 1080))
	if hud == null:
		return "instantiate_ui returned null"
	var err: String = _T.assert_gte(hud.legend_count(), 6, "every verb is listed on screen")
	_T.free_ui(hud)
	return err


func test_standing_in_for_shows_the_principal() -> String:
	var hud: ShiftHud = await _T.instantiate_ui(_hud_scene(), Vector2i(1920, 1080))
	if hud == null:
		return "instantiate_ui returned null"
	hud.set_standing_in_for(Ledger.name_after(2))
	var err: String = _T.assert_eq(
		hud.standing_in_for(), Ledger.name_after(2), "the HUD carries the eroded name"
	)
	_T.free_ui(hud)
	return err

class_name ShiftHud
extends Control

## The paperwork layer.
##
## Built in code off UiTheme, so re-skinning the game is still one block in one file. It is
## hand-written rather than scaffolded from the kit's GameHud because none of the pieces
## here are the kit's pieces — there is no crosshair, no reward card and no tool bar, and
## the one readout that matters (an order you may not have read yet) has a state the kit's
## stat pills cannot express.
##
## Everything is readable back through the accessors at the bottom. Tests assert on those
## rather than walking the private node tree, so renaming a label fails a rename and not a
## dozen unrelated assertions.

const CARD_WIDTH: float = 760.0
const CARD_HEIGHT: float = 116.0
const BLOCK_WIDTH: float = 400.0
const METER_HEIGHT: float = 16.0
const LEGEND_HEIGHT: float = 46.0

## Redacted order text. Not a blank and not a guess — the building tells you plainly that it
## is withholding, which is the deadpan register the tone line asks for.
const WITHHELD: String = "WITHHELD - CONSULT SUPERVISOR"

var _clock: Label = null
var _standing: Label = null
var _order: Label = null
var _order_kicker: Label = null
var _revision: Label = null
var _progress: Label = null
var _goodwill_fill: Control = null
var _goodwill_value: Label = null
var _notice: Label = null

var _scale: float = 1.0
var _built: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _built:
		_build()
	_fit()
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_fit):
		viewport.size_changed.connect(_fit)


func _fit() -> void:
	# Host and root are the same node: this Control carries its own scale. See UiTheme.fit.
	_scale = UiTheme.fit(self, self)


func _build() -> void:
	_built = true
	_build_standing()
	_build_order_card()
	_build_goodwill()
	_build_notice()
	_build_legend()


## Top left: whose shift this is. The perspective axis, stated once, in the corner, in the
## smallest type on screen — an institution does not make a point of it either.
func _build_standing() -> void:
	var block: VBoxContainer = VBoxContainer.new()
	block.set_anchors_preset(Control.PRESET_TOP_LEFT)
	block.offset_left = UiTheme.MARGIN
	block.offset_top = UiTheme.MARGIN
	block.offset_right = UiTheme.MARGIN + BLOCK_WIDTH
	block.add_theme_constant_override("separation", 2)
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(block)

	var kicker: Label = UiTheme.make_label("STANDING IN FOR", UiTheme.FS_TINY, UiTheme.TEXT_FAINT, false)
	block.add_child(kicker)

	_standing = UiTheme.make_label(Ledger.PRINCIPAL_NAME, UiTheme.FS_HEADING, UiTheme.TEXT, false)
	block.add_child(_standing)

	var clock_kicker: Label = UiTheme.make_label("SHIFT ENDS 04:00", UiTheme.FS_TINY, UiTheme.TEXT_FAINT, false)
	block.add_child(clock_kicker)

	_clock = UiTheme.make_label("03:00", UiTheme.FS_TITLE, UiTheme.ACCENT, false)
	block.add_child(_clock)


## Top centre, and the largest object in the interface, because it is the thing the whole
## goodwill economy exists to buy.
func _build_order_card() -> void:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.panel_box(UiTheme.CARD_RADIUS))
	# Centre-top, expressed as anchors rather than a position computed from a hard-coded
	# 1920: the offsets below are the only numbers, and they hold at any viewport.
	card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card.offset_left = -CARD_WIDTH * 0.5
	card.offset_right = CARD_WIDTH * 0.5
	card.offset_top = UiTheme.MARGIN
	card.offset_bottom = UiTheme.MARGIN + CARD_HEIGHT
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)

	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(rows)

	var head: HBoxContainer = HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(head)

	_order_kicker = UiTheme.make_label("DISPENSING ORDER", UiTheme.FS_TINY, UiTheme.TEXT_FAINT, false)
	_order_kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_order_kicker)

	_revision = UiTheme.make_label("REVISION 1", UiTheme.FS_TINY, UiTheme.TEXT_FAINT, false)
	_revision.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_revision)

	_order = UiTheme.make_label(WITHHELD, UiTheme.FS_HEADING, UiTheme.TEXT_DIM)
	_order.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(_order)

	var rule: Panel = Panel.new()
	rule.add_theme_stylebox_override("panel", UiTheme.bar_box(UiTheme.with_alpha(UiTheme.ACCENT, 0.25), 0))
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(rule)

	_progress = UiTheme.make_label("ORDERS FILED   0 / %d" % Shift.ORDER_COUNT, UiTheme.FS_SMALL, UiTheme.TEXT_DIM)
	rows.add_child(_progress)


## Top right. A bar rather than a number, because it is spent in continuous seconds of
## eye contact and the player needs to feel it moving while they hold the look.
func _build_goodwill() -> void:
	var block: VBoxContainer = VBoxContainer.new()
	block.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	block.offset_left = -(UiTheme.MARGIN + BLOCK_WIDTH)
	block.offset_right = -UiTheme.MARGIN
	block.offset_top = UiTheme.MARGIN
	block.add_theme_constant_override("separation", 4)
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(block)

	var head: HBoxContainer = HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(head)

	var kicker: Label = UiTheme.make_label("GOODWILL", UiTheme.FS_TINY, UiTheme.TEXT_FAINT, false)
	kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(kicker)

	_goodwill_value = UiTheme.make_label("100", UiTheme.FS_SMALL, UiTheme.TEXT, false)
	_goodwill_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_goodwill_value)

	var track: Panel = Panel.new()
	track.add_theme_stylebox_override("panel", UiTheme.bar_box(UiTheme.with_alpha(UiTheme.TEXT_FAINT, 0.30), 1))
	track.custom_minimum_size = Vector2(BLOCK_WIDTH, METER_HEIGHT)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(track)

	_goodwill_fill = Panel.new()
	_goodwill_fill.add_theme_stylebox_override("panel", UiTheme.bar_box(UiTheme.ACCENT, 1))
	_goodwill_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_goodwill_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(_goodwill_fill)

	var note: Label = UiTheme.make_label(
		"SPENDS WHILE YOUR LAMP IS ON THEM", UiTheme.FS_TINY, UiTheme.TEXT_FAINT, false
	)
	block.add_child(note)


func _build_notice() -> void:
	_notice = UiTheme.make_label("", UiTheme.FS_SMALL, UiTheme.ACCENT)
	_notice.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_notice.offset_left = -CARD_WIDTH * 0.5
	_notice.offset_right = CARD_WIDTH * 0.5
	_notice.offset_top = UiTheme.MARGIN + CARD_HEIGHT + 14.0
	_notice.offset_bottom = UiTheme.MARGIN + CARD_HEIGHT + 44.0
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_notice)


## A game built from a nonsense brief has a nonsense verb set and nobody can guess it, so
## the controls ship on screen — in the wall band under the floor, styled as part of the
## building rather than as a debug overlay.
func _build_legend() -> void:
	var strip: HBoxContainer = HBoxContainer.new()
	strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_left = UiTheme.MARGIN
	strip.offset_right = -UiTheme.MARGIN
	strip.offset_top = -(LEGEND_HEIGHT + 6.0)
	strip.offset_bottom = -6.0
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 26)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)

	for pair: PackedStringArray in _legend_pairs():
		strip.add_child(_legend_item(pair[0], pair[1]))


func _legend_pairs() -> Array[PackedStringArray]:
	return [
		PackedStringArray(["W A S D", "MOVE"]),
		PackedStringArray(["MOUSE", "LAMP"]),
		PackedStringArray(["E", "LIFT / SET DOWN"]),
		PackedStringArray(["HOLD LMB", "DECANT"]),
		PackedStringArray(["F", "SEAL AND FILE"]),
		PackedStringArray(["R", "VOID AT SLUICE"]),
	]


func _legend_item(key: String, action: String) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var cap: PanelContainer = PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UiTheme.key_chip_box())
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap_label: Label = UiTheme.make_label(key, UiTheme.FS_TINY, Color(0.10, 0.13, 0.14), false)
	cap.add_child(cap_label)
	row.add_child(cap)

	row.add_child(UiTheme.make_label(action, UiTheme.FS_TINY, UiTheme.TEXT_DIM, false))
	return row

# --------------------------------------------------------------------------------- setters

func set_standing_in_for(display_name: String) -> void:
	if _standing != null:
		_standing.text = display_name


func set_clock(text: String) -> void:
	if _clock != null:
		_clock.text = text


## `known` is the entire point of this function. An unread order shows the withheld line in
## dimmed type — never the previous order's numbers, which would let the player skip the
## look and coast on a stale reading.
func show_order(order: Order, known: bool, filed_count: int) -> void:
	if _progress != null:
		_progress.text = "ORDERS FILED   %d / %d" % [filed_count, Shift.ORDER_COUNT]
	if _order == null or _revision == null:
		return
	if order == null:
		_order.text = "NO FURTHER ORDERS"
		UiTheme.style_label(_order, UiTheme.FS_HEADING, UiTheme.ACCENT)
		_revision.text = ""
		return
	_revision.text = "REVISION %d" % order.revision
	if known:
		_order.text = order.to_line()
		UiTheme.style_label(_order, UiTheme.FS_HEADING, UiTheme.TEXT)
	else:
		_order.text = WITHHELD
		UiTheme.style_label(_order, UiTheme.FS_HEADING, UiTheme.TEXT_FAINT)


## Set directly rather than tweened. The meter tracks a value that changes every frame the
## lamp is held on somebody, and an eased bar would lag exactly the feedback the player is
## reading to decide when to look away — UiMotion is the right tool for discrete changes and
## the wrong one for a continuously driven readout.
func set_goodwill(value: float) -> void:
	var ratio: float = clampf(value / Shift.GOODWILL_MAX, 0.0, 1.0)
	if _goodwill_fill != null:
		_goodwill_fill.anchor_right = ratio
		var tint: Color = UiTheme.ACCENT if ratio > 0.3 else UiTheme.BAD
		_goodwill_fill.add_theme_stylebox_override("panel", UiTheme.bar_box(tint, 1))
	if _goodwill_value != null:
		_goodwill_value.text = str(int(ceil(value)))


func set_notice(text: String) -> void:
	if _notice != null:
		_notice.text = text

# ------------------------------------------------------------------------------- read-back

func standing_in_for() -> String:
	return "" if _standing == null else _standing.text


func clock_text() -> String:
	return "" if _clock == null else _clock.text


func order_text() -> String:
	return "" if _order == null else _order.text


func revision_text() -> String:
	return "" if _revision == null else _revision.text


func progress_text() -> String:
	return "" if _progress == null else _progress.text


func goodwill_text() -> String:
	return "" if _goodwill_value == null else _goodwill_value.text


func goodwill_ratio() -> float:
	return 0.0 if _goodwill_fill == null else _goodwill_fill.anchor_right


func notice_text() -> String:
	return "" if _notice == null else _notice.text


func legend_count() -> int:
	return _legend_pairs().size()


func layout_size() -> Vector2:
	return size * _scale


func layout_scale() -> float:
	return _scale

class_name Palette
extends RefCounted

## Every colour the world draws with, in one place — the same discipline UiTheme applies to
## the interface, extended to the room. Nothing else in game/ names a colour literal.
##
## Deadpan clinical: a cold dark building, one warm lamp, and three solutions that are the
## only saturated things on screen. The schematic layer is drawn in a single institutional
## cyan because it is a printout, not a view.

# ------------------------------------------------------------------------------ the room

## Outside the building. Not black — the HUD's panels need something to sit against — but
## darker than any floor, so the room reads as the only lit thing in the world.
const VOID: Color = Color(0.035, 0.052, 0.058)

const FLOOR: Color = Color(0.16, 0.21, 0.22)
const FLOOR_GRID: Color = Color(0.24, 0.31, 0.32)
const WALL: Color = Color(0.24, 0.30, 0.31)
const WALL_EDGE: Color = Color(0.40, 0.48, 0.49)
const BENCH: Color = Color(0.24, 0.29, 0.31)
const BENCH_TOP: Color = Color(0.40, 0.47, 0.49)
const SLUICE: Color = Color(0.09, 0.12, 0.13)
const RACK: Color = Color(0.22, 0.27, 0.28)
const RACK_EDGE: Color = Color(0.36, 0.43, 0.44)
## Painted onto the floor and stencilled on the walls. Low contrast on purpose — this is
## signage the building has had for years, not anything the player is meant to act on.
const STENCIL: Color = Color(0.42, 0.46, 0.40, 0.55)
const LANE: Color = Color(0.52, 0.48, 0.30, 0.40)
const CABINET: Color = Color(0.23, 0.28, 0.30)
const CABINET_EDGE: Color = Color(0.38, 0.45, 0.46)

## Ambient. Everything on the world canvas is multiplied by this, so the lamp is what makes
## the room *readable* — but not what makes it visible. Tuned up from a first pass at 0.20,
## which rendered as a black void with a triangle in it: the floor grid vanished, the bench
## vanished, and the beam had nothing to travel across, so the room read as empty rather
## than as dark. The information design never depended on the darkness — a flask's readout
## is gated on `Attention.strength`, not on ambient — so this is free to serve the picture.
const AMBIENT: Color = Color(0.34, 0.39, 0.41)

# ---------------------------------------------------------------------------- the people

## The player sits at the apex of their own cone, which is the one place the lamp does not
## light — so these run bright enough to read against an unlit floor on their own.
const PLAYER_BODY: Color = Color(0.62, 0.78, 0.73)
const PLAYER_HEAD: Color = Color(0.84, 0.92, 0.88)
const PLAYER_BRACKET: Color = Color(0.98, 0.94, 0.78)
## Dark, but not so dark it disappears: you must always be able to place the Principal, or
## the late shift stops being a decision about where to point the lamp and becomes a
## guessing game about where they are.
const PRINCIPAL_COAT: Color = Color(0.27, 0.31, 0.38)
const PRINCIPAL_TRIM: Color = Color(0.55, 0.62, 0.68)
const PRINCIPAL_HEAD: Color = Color(0.70, 0.72, 0.70)
## The clipboard is the brightest object in the room, because it is the thing you are
## being made to look at and the goodwill meter is the price of doing so.
const CLIPBOARD: Color = Color(0.90, 0.91, 0.85)

# --------------------------------------------------------------------------- the vessels

const GLASS: Color = Color(0.62, 0.72, 0.74, 0.30)
const GLASS_EDGE: Color = Color(0.74, 0.84, 0.86)
const GRADUATION: Color = Color(0.86, 0.92, 0.92)
const CARBOY_SHELL: Color = Color(0.30, 0.36, 0.37)
const CONTAMINATED: Color = Color(0.42, 0.35, 0.30)

## SOL-7 / SOL-3 / SOL-1. Amber, cyan, violet — three hues far enough apart to be told
## apart at a glance in a dim room and through a lamp that warms everything it touches.
const SOLUTION_COLORS: PackedColorArray = [
	Color(0.88, 0.63, 0.22),
	Color(0.24, 0.75, 0.86),
	Color(0.62, 0.42, 0.86),
]
const SOLUTION_NAMES: PackedStringArray = [
	"SOL-7 AMBER", "SOL-3 CYAN", "SOL-1 VIOLET",
]
const SOLUTION_CODES: PackedStringArray = ["SOL-7", "SOL-3", "SOL-1"]

# ------------------------------------------------------------------------------ the door

const DOOR_FRAME: Color = Color(0.34, 0.40, 0.41)
const DOOR_LEAF: Color = Color(0.16, 0.20, 0.22)
const DOOR_PLAQUE: Color = Color(0.78, 0.82, 0.80)
const THRESHOLD: Color = Color(0.50, 0.56, 0.55)

# -------------------------------------------------------------------------- the schematic

## Drawn on its own CanvasLayer, so the ambient modulate above never touches it. That is
## the fiction made literal: the schematic is what you know about this room, and knowing
## does not require light.
const SCHEMATIC: Color = Color(0.31, 0.60, 0.62, 0.55)
const SCHEMATIC_DIM: Color = Color(0.26, 0.46, 0.48, 0.34)
const SCHEMATIC_MARK: Color = Color(0.55, 0.84, 0.82, 0.80)


static func solution_color(index: int) -> Color:
	if index < 0 or index >= SOLUTION_COLORS.size():
		return CONTAMINATED
	return SOLUTION_COLORS[index]


static func solution_name(index: int) -> String:
	if index < 0 or index >= SOLUTION_NAMES.size():
		return "UNLISTED"
	return SOLUTION_NAMES[index]


static func solution_code(index: int) -> String:
	if index < 0 or index >= SOLUTION_CODES.size():
		return "?????"
	return SOLUTION_CODES[index]


static func solution_count() -> int:
	return SOLUTION_COLORS.size()

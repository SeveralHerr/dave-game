class_name LightTextures
extends RefCounted

## Light cookies generated at runtime instead of imported.
##
## The kit's argument for vector-drawn icons applies just as well to a flashlight cone: a
## PNG would be an asset dependency, an import step, and — worse here — a second source of
## truth about the cone's angle. This builds the cookie from `Attention.HALF_ANGLE_DEG`, so
## the lit wedge on screen and the wedge that decides whether goodwill is draining cannot
## drift apart. They are the same number.

const CONE_SIZE: int = 256
const CONE_RADIUS: float = 124.0
## Degrees of soft edge feathered outside the hard rule, so the rim is a lamp edge and not a
## stencil. The feather is drawn *outside* the true angle: everything the player can see
## clearly is inside the rule, never the reverse.
const CONE_FEATHER_DEG: float = 4.5

const GLOW_SIZE: int = 128

static var _cone: ImageTexture = null
static var _glow: ImageTexture = null


## World scale to hand a PointLight2D so the cookie's arc lands exactly at Attention.RANGE.
static func cone_scale() -> float:
	return Attention.RANGE / CONE_RADIUS


## A wedge opening along +X, so a light using it aims with `rotation = facing.angle()`.
static func cone() -> ImageTexture:
	if _cone != null:
		return _cone
	var image: Image = Image.create_empty(CONE_SIZE, CONE_SIZE, false, Image.FORMAT_RGBA8)
	var centre: float = float(CONE_SIZE) * 0.5
	for y: int in range(CONE_SIZE):
		for x: int in range(CONE_SIZE):
			var offset: Vector2 = Vector2(float(x) - centre, float(y) - centre)
			var distance: float = offset.length()
			var intensity: float = 0.0
			if distance <= CONE_RADIUS and distance > 0.0:
				var degrees: float = absf(rad_to_deg(offset.angle()))
				var angular: float = 1.0 - clampf(
					(degrees - Attention.HALF_ANGLE_DEG) / CONE_FEATHER_DEG, 0.0, 1.0
				)
				if degrees <= Attention.HALF_ANGLE_DEG:
					angular = 1.0
				# Falls off with distance but never to nothing before the arc: the far end
				# of the cone still has to be readable enough to decant by.
				var radial: float = pow(1.0 - distance / CONE_RADIUS, 0.7)
				# A hotspot at the lamp itself, so the player's own feet are the brightest
				# thing in the beam and the cone reads as cast rather than painted on.
				var hotspot: float = clampf(1.0 - distance / (CONE_RADIUS * 0.18), 0.0, 1.0)
				intensity = clampf(radial * angular + hotspot * 0.35, 0.0, 1.0)
			image.set_pixel(x, y, Color(intensity, intensity, intensity, intensity))
	_cone = ImageTexture.create_from_image(image)
	return _cone


## A small soft disc. The Principal carries one so their silhouette is always faintly
## placeable in the dark — you are never allowed to lose track of *where* they are, only of
## what is written on the clipboard. Hiding their position would make the late shift unfair;
## hiding the clipboard is the whole game.
static func glow() -> ImageTexture:
	if _glow != null:
		return _glow
	var image: Image = Image.create_empty(GLOW_SIZE, GLOW_SIZE, false, Image.FORMAT_RGBA8)
	var centre: float = float(GLOW_SIZE) * 0.5
	for y: int in range(GLOW_SIZE):
		for x: int in range(GLOW_SIZE):
			var distance: float = Vector2(float(x) - centre, float(y) - centre).length()
			var intensity: float = pow(clampf(1.0 - distance / centre, 0.0, 1.0), 2.2)
			image.set_pixel(x, y, Color(intensity, intensity, intensity, intensity))
	_glow = ImageTexture.create_from_image(image)
	return _glow

@tool
extends RefCounted
## The warm glow that traces the outline of a picture: around a work spot while a card that fits
## it is dragged, and around the way out to the other screen (the barn door, the barn) while a
## card for a work spot over there is dragged.

const EMBER := Color(1.0, 0.62, 0.22)

static var _silhouettes := {}   # texture -> white silhouette for the glow


## Draws the glow around `tex` as it is drawn in `rect` on `canvas`. `strength` goes from 0 to 1,
## `reach` is how far out it spreads, in pixels. Draw it first, so the picture sits on top.
static func draw(canvas: CanvasItem, tex: Texture2D, rect: Rect2, strength: float, reach: float) -> void:
	if tex == null or strength <= 0.0:
		return
	var silhouette := silhouette_for(tex)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		canvas.draw_texture_rect(silhouette, Rect2(rect.position + Vector2(cos(a), sin(a)) * reach * 2.4, rect.size),
			false, Color(EMBER, 0.14 * strength))
	for k in 12:
		var a := TAU * k / 12.0
		canvas.draw_texture_rect(silhouette, Rect2(rect.position + Vector2(cos(a), sin(a)) * reach, rect.size),
			false, Color(EMBER, 0.5 * strength))


## The picture in plain white, keeping its outline (shared by everything that glows).
static func silhouette_for(tex: Texture2D) -> Texture2D:
	if not _silhouettes.has(tex):
		var image := tex.get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		var white := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
		white.fill(Color.WHITE)
		var silhouette := Image.create_empty(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
		silhouette.blit_rect_mask(white, image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
		_silhouettes[tex] = ImageTexture.create_from_image(silhouette)
	return _silhouettes[tex]

@tool
extends RefCounted

const EMBER := Color(1.0, 0.62, 0.22)

static var _silhouettes := {}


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

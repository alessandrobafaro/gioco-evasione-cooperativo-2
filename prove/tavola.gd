## Mette delle immagini una accanto all'altra con il nome sotto (le tavole di confronto delle prove).
class_name Tavola
extends RefCounted

const FONDO := Color("#E9E6DF")
const SCRITTE := Color("#2E3238")


## Restituisce la tavola: le immagini larghe [param largo] pixel ciascuna, in fila, con i nomi sotto. Serve un nodo
## della scena per far disegnare la tavola a un SubViewport.
static func componi(immagini: Array, nomi: Array, largo: int, nodo: Node) -> Image:
	var margine := 30
	var alto_scritte := 70
	var alto := 0
	for im: Image in immagini:
		alto = maxi(alto, roundi(im.get_height() * float(largo) / im.get_width()))
	var W := immagini.size() * largo + (immagini.size() + 1) * margine
	var H := margine + alto + alto_scritte
	var sv := SubViewport.new()
	sv.size = Vector2i(W, H)
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var fondo := ColorRect.new()
	fondo.color = FONDO
	fondo.size = Vector2(W, H)
	sv.add_child(fondo)
	for i in immagini.size():
		var im: Image = immagini[i]
		var h := roundi(im.get_height() * float(largo) / im.get_width())
		var x := margine + i * (largo + margine)
		var filo := ColorRect.new()
		filo.color = Color(0.55, 0.55, 0.55)
		filo.position = Vector2(x - 1, margine - 1)
		filo.size = Vector2(largo + 2, h + 2)
		sv.add_child(filo)
		var copia := im.duplicate() as Image
		if copia.get_width() != largo:
			copia.resize(largo, h, Image.INTERPOLATE_LANCZOS)
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(copia)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.position = Vector2(x, margine)
		tr.size = Vector2(largo, h)
		sv.add_child(tr)
		var l := Label.new()
		l.text = nomi[i]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(x, margine + alto)
		l.size = Vector2(largo, alto_scritte)
		l.add_theme_font_size_override("font_size", 28)
		l.add_theme_color_override("font_color", SCRITTE)
		sv.add_child(l)
	nodo.add_child(sv)
	for k in 3:
		await RenderingServer.frame_post_draw
	var out := sv.get_texture().get_image()
	out.convert(Image.FORMAT_RGB8)
	sv.queue_free()
	return out

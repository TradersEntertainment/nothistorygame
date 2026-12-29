extends RefCounted
## DOKU YAZISI: dokuya pişmiş yazının yerine oyunun diline göre karşılığını basar (Props.LABEL_EN). Dokunun kendisi kopyalanır, yazı
## kendi zeminiyle örtülür, karşılığı üstüne yazılır; ışık, kabartma ve doku yerleşimi değişmez. Yalnız çevirisi olan dilde çalışır.
## Kullanım: preload("res://scripts/level/doku_yazi.gd").bas(dugum, malzeme, "renk", [[yazı, Rect2(0–1)], …], zemin, mürekkep)

const DOLU_EN := 0.90      # yazı alanın en çok bu kadarını kaplar (en, boy)
const DOLU_BOY := 0.62
const DAR := 0.80          # harfin eni (dar tabela yazısı)
static var _hazir := {}      # dokunun yolu → WeakRef: kullanan malzeme gidince bellekten düşer


## `ad`: gölgelendiricinin uniform'u ya da "albedo_texture"
static func bas(dugum: Node, m: Material, ad: String, yazilar: Array, zemin: Color, murekkep: Color) -> void:
	if m == null or not TranslationServer.get_locale().begins_with("en") or DisplayServer.get_name() == "headless":
		return
	var asil: Texture2D = (m as ShaderMaterial).get_shader_parameter(ad) if m is ShaderMaterial else m.get(ad)
	if asil == null or not dugum.is_inside_tree():
		return
	var iz := asil.resource_path
	var t: Texture2D = (_hazir[iz] as WeakRef).get_ref() if _hazir.has(iz) else null
	if t == null:
		t = await _yaz(dugum, asil, yazilar, zemin, murekkep)
		if t == null:
			return
		_hazir[iz] = weakref(t)
	if m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter(ad, t)
	else:
		m.set(ad, t)


static func _yaz(dugum: Node, asil: Texture2D, yazilar: Array, zemin: Color, murekkep: Color) -> Texture2D:
	var boy := asil.get_size()
	var sv := SubViewport.new()
	sv.size = Vector2i(boy)
	sv.disable_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r := TextureRect.new()
	r.texture = asil
	r.size = boy
	sv.add_child(r)
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/ui_bold.ttf")
	f.variation_embolden = 0.5
	f.variation_transform = Transform2D(Vector2(DAR, 0), Vector2(0, 1), Vector2.ZERO)
	for y: Array in yazilar:
		var k := Rect2((y[1] as Rect2).position * boy, (y[1] as Rect2).size * boy)
		var p := ColorRect.new()
		p.color = zemin
		p.position = k.position
		p.size = k.size
		sv.add_child(p)
		var soz: String = Props.LABEL_EN.get(y[0], y[0])
		var pt := int(k.size.y * DOLU_BOY / 0.72)      # büyük harfin boyu punto × 0,72
		var en := f.get_string_size(soz, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
		if en > k.size.x * DOLU_EN:
			pt = int(pt * k.size.x * DOLU_EN / en)
		var l := Label.new()
		l.text = soz
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", pt)
		l.add_theme_color_override("font_color", murekkep)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = k.position
		l.size = k.size
		sv.add_child(l)
	dugum.add_child(sv)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(sv):
		return null
	var im := sv.get_texture().get_image()
	sv.queue_free()
	if im == null or im.is_empty():
		return null
	im.convert(Image.FORMAT_RGB8)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

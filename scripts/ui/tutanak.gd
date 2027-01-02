extends RefCounted
## HASAR DOSYASI (ASCI 44, oynanış): Tolga sigortacıdır; oyundaki kazaları tutanağa geçirir. class_name YOK: preload ile kullanılır.
## Bir kaza ilk kez yaşanınca sağdan küçük bir tutanak kayar, daktilo sesiyle yazılır, üstüne damga vurulur ve çekilir. Oyunu
## durdurmaz, tuş istemez. Yalnız yazı (ses yok). Tutanaklar kayda girer; duraklatma menüsünde sayısı, finalde dosyası görünür.
## Metin: i18n UI_TUT_<AD>_S (sigortalı), _H (hasar), _N (sebep), _D (damga)

const LISTE := ["iade", "tavuk", "marti", "patlama", "mutfak", "kopru", "sur1", "sur3", "namlu", "kule", "burun", "merdiven", "ilkatis", "dere", "dron"]
const ANAHTAR := "tutanak"
const MUREKKEP := Color("2a2622")
const DAMGA := Color("b3262d")


static func kayitlar() -> Array:
	return GameState.flags.get(ANAHTAR, [])


static func yaz(ad: String, gecikme := 0.0) -> void:
	var l: Array = kayitlar()
	if ad in l or not (ad in LISTE):
		return
	l = l.duplicate()
	l.append(ad)
	GameState.flags[ANAHTAR] = l
	if GameState.autotest:
		print("TUTANAK %s no=%d" % [ad, l.size()])
	var agac := Engine.get_main_loop() as SceneTree
	var hud := agac.get_first_node_in_group("hud") if agac else null
	if hud:
		_goster(hud, ad, l.size(), gecikme)


static func _yazi(t: String, boy: int, renk: Color, kalin := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_constant_override("outline_size", 0)
	if kalin and ResourceLoader.exists(Hud.FONT_TITLE):
		l.add_theme_font_override("font", load(Hud.FONT_TITLE))
	return l


static func _goster(hud: Node, ad: String, no: int, gecikme: float) -> void:
	var kat := CanvasLayer.new()
	kat.layer = 11
	hud.add_child(kat)
	var U := ad.to_upper()
	var vs := hud.get_viewport().get_visible_rect().size as Vector2
	var k := clampf(vs.y / 900.0, 0.75, 1.6)
	var kart := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("efe4c8")
	sb.set_content_margin_all(int(16 * k))
	sb.set_corner_radius_all(2)
	sb.shadow_size = 12
	sb.shadow_color = Color(0, 0, 0, 0.5)
	kart.add_theme_stylebox_override("panel", sb)
	kart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var en := 330.0 * k
	kart.custom_minimum_size = Vector2(en, 0)
	kat.add_child(kart)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(4 * k))
	kart.add_child(v)
	var bas := _yazi(hud.tr("UI_TUT_BASLIK") % no, int(19 * k), MUREKKEP, true)
	bas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(bas)
	var cizgi := ColorRect.new()
	cizgi.color = Color(0.2, 0.18, 0.15, 0.6)
	cizgi.custom_minimum_size = Vector2(0, 2)
	v.add_child(cizgi)
	var satirlar: Array[Label] = []
	for a: Array in [["UI_TUT_SIGORTALI", "_S"], ["UI_TUT_HASAR", "_H"], ["UI_TUT_SEBEP", "_N"]]:
		var kucuk := _yazi(hud.tr(a[0]), int(12 * k), Color("6e5f49"))
		v.add_child(kucuk)
		var s := _yazi(hud.tr("UI_TUT_%s%s" % [U, a[1]]), int(16 * k), MUREKKEP)
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.custom_minimum_size = Vector2(en - 32.0 * k, 0)
		s.visible_ratio = 0.0
		v.add_child(s)
		satirlar.append(s)
	var bosluk := Control.new()
	bosluk.custom_minimum_size = Vector2(0, 40.0 * k)
	v.add_child(bosluk)
	# Damga: kartın alt köşesinde eğik, kenarı kalın
	var damga := PanelContainer.new()
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(DAMGA, 0.06)
	ds.border_color = DAMGA
	ds.set_border_width_all(maxi(2, int(3 * k)))
	ds.set_corner_radius_all(4)
	ds.content_margin_left = 10.0 * k
	ds.content_margin_right = 10.0 * k
	ds.content_margin_top = 3.0 * k
	ds.content_margin_bottom = 3.0 * k
	damga.add_theme_stylebox_override("panel", ds)
	damga.add_child(_yazi(hud.tr("UI_TUT_%s_D" % U), int(18 * k), DAMGA, true))
	damga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	damga.modulate.a = 0.0
	kat.add_child(damga)
	kart.position = Vector2(vs.x + 40.0, vs.y * 0.3)
	await hud.get_tree().process_frame
	if not is_instance_valid(kart):
		return
	var boy := kart.get_combined_minimum_size()
	kart.size = boy
	kart.pivot_offset = boy * 0.5
	kart.rotation = 0.09
	damga.size = damga.get_combined_minimum_size()
	damga.pivot_offset = damga.size * 0.5
	damga.rotation = -0.14
	var hiz := 0.2 if GameState.autotest else 1.0
	if gecikme > 0.0:
		await hud.get_tree().create_timer(gecikme * hiz, false).timeout
		if not is_instance_valid(kart):
			return
	# Sağda Tarih Defteri sayfası açıksa tutanak soldan gelir (üstüne binip yazısını örtüyordu)
	var sayfa = hud.get("_lore_panel")
	var sol: bool = is_instance_valid(sayfa) and (sayfa as Control).visible
	var x := 34.0 * k if sol else vs.x - en - 34.0 * k
	var dis := -en - 60.0 if sol else vs.x + 60.0
	var y := clampf(vs.y * 0.44 - boy.y * 0.5, vs.y * 0.17, vs.y * 0.6)
	kart.position = Vector2(dis, y)
	damga.position = Vector2(x + en - damga.size.x - 16.0 * k, y + boy.y - damga.size.y - 12.0 * k)
	damga.scale = Vector2.ONE * 2.4
	var tw := kat.create_tween()
	tw.tween_interval(0.01)
	tw.tween_callback(func(): Audio.sfx("paper_tear", -14.0, 1.25))
	tw.tween_property(kart, "position:x", x, 0.45 * hiz).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(kart, "rotation", 0.022, 0.45 * hiz)
	for s in satirlar:
		tw.tween_callback(func(): Audio.sfx("typewriter", -17.0, 1.1))
		tw.tween_property(s, "visible_ratio", 1.0, 0.45 * hiz)
	tw.tween_interval(0.25 * hiz)
	tw.tween_property(damga, "scale", Vector2.ONE, 0.12 * hiz).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(damga, "modulate:a", 0.92, 0.08 * hiz)
	tw.tween_callback(func(): Audio.sfx("stamp", -6.0))
	tw.tween_property(kart, "rotation", 0.035, 0.05 * hiz)
	tw.tween_property(kart, "rotation", 0.022, 0.1 * hiz)
	tw.tween_interval(4.2 * hiz)
	tw.tween_property(kart, "position:x", dis, 0.4 * hiz).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(damga, "position:x", dis + en - damga.size.x - 16.0 * k, 0.4 * hiz).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(kat.queue_free)
	_karartma_bekcisi(hud, kat, tw)


## Ekran kararınca ya da siyah ekranda yazı varken tutanak durur ve görünmez, açılınca kaldığı yerden sürer ("Kadırga fesli adamı
## fark etmedi. Tarihe etkisi: yok." yazısının sonunu örtüyordu)
static func _karartma_bekcisi(hud: Node, kat: CanvasLayer, tw: Tween) -> void:
	while is_instance_valid(hud) and hud.is_inside_tree() and is_instance_valid(kat) and tw.is_valid():
		var kapali: bool = hud.is_faded()
		if kapali == kat.visible:
			kat.visible = not kapali
			if kapali:
				tw.pause()
			else:
				tw.play()
		await hud.get_tree().process_frame


## Finalin dosya sayfası (chapter15._paper satırları); hiç tutanak yoksa boş
static func dosya() -> Array:
	var l := kayitlar()
	if l.is_empty():
		return []
	var tr := func(k: String) -> String: return TranslationServer.translate(k)
	var r: Array = [["UI_TUT_DOSYA", 30, MUREKKEP, "title"], ["UI_TUT_DOSYA_ALT", 15, Color("6a5e4e"), "rule"]]
	for i in l.size():
		var U := String(l[i]).to_upper()
		r.append(["%d. %s · %s" % [i + 1, tr.call("UI_TUT_%s_S" % U), tr.call("UI_TUT_%s_D" % U)], 17, MUREKKEP, ""])
	r.append([tr.call("UI_TUT_TOPLAM") % l.size(), 19, DAMGA, "sign"])
	r.append(["UI_TUT_NOT_3" if l.size() >= 6 else ("UI_TUT_NOT_2" if l.size() >= 3 else "UI_TUT_NOT_1"), 16, Color("6a5e4e"), "sign"])
	return r

extends Node
## Arayüz süslerini gerçek StyleBoxTexture ile üç ayrı boyda gösterir (tema.json'u okur). Açan: C:/oyun/arac/arayuz_pafta.sh tema=osmanli cikti=...
var ayar := {"tema": "osmanli", "kok": "C:/oyun/otr/assets/ui/tema", "cikti": "D:/oyun_gecici/arayuz/pafta.png", "olcek": "1.5", "yazi": "C:/oyun/otr/assets/fonts", "bolum": "1"}
var parca := {}
var v: SubViewport
var fontlar := {}

func _doku(ad: String, olcek: float) -> ImageTexture:
	var g := Image.load_from_file("%s/%s/%s.png" % [ayar.kok, ayar.tema, ad])
	if parca[ad].mipmap: g.generate_mipmaps()   # uzatılan parçada mipmap halka sınırında ince çizgi yapar
	var t := ImageTexture.create_from_image(g); t.set_size_override(Vector2i(Vector2(g.get_size()) / olcek)); return t

## tema.json → StyleBox. tema.gd aynı yolu kullanabilir.
func kutu(ad: String) -> StyleBoxTexture:
	var p: Dictionary = parca[ad]; var o: float = p.olcek; var s := StyleBoxTexture.new(); s.texture = _doku(ad, o)
	for i in 4:
		s.set_texture_margin(i, p.pay[i] / o); s.set_expand_margin(i, p.tasma[i] / o); s.set_content_margin(i, maxf(0, (p.yazi_payi[i] - p.tasma[i]) / o))
	var k := {"tile_fit": StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT, "stretch": StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH}
	s.axis_stretch_horizontal = k[p.uzatma[0]]; s.axis_stretch_vertical = k[p.uzatma[1]]; return s

func koy(ad: String, r: Rect2, yazi := "", boy := 17, renk := "") -> Control:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", kutu(ad)); p.position = r.position; p.custom_minimum_size = r.size; p.size = r.size; p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; v.add_child(p)
	if yazi != "":
		var l := Label.new(); l.text = yazi; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if r.size.x > 90 else TextServer.AUTOWRAP_OFF; l.add_theme_font_override("font", fontlar.yazi); l.add_theme_font_size_override("font_size", boy)
		l.add_theme_color_override("font_color", Color(renk if renk != "" else parca[ad].murekkep)); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if r.size.x <= 90 or ad == "tus": l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_OFF
		p.add_child(l)
	return p

func sus(ad: String, yer: Vector2, olcek := 0.0) -> void:
	var p: Dictionary = parca[ad]; var t := TextureRect.new(); t.texture = _doku(ad, olcek if olcek > 0 else p.olcek); t.position = yer; t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; v.add_child(t)

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.split("=", true, 1)
		if q.size() == 2: ayar[q[0]] = q[1]
	parca = JSON.parse_string(FileAccess.get_file_as_string("%s/%s/tema.json" % [ayar.kok, ayar.tema])).parca
	for a in [["yazi", "ui_regular.ttf"], ["baslik", "title.ttf"]]:
		var f := FontFile.new(); f.load_dynamic_font(ayar.yazi + "/" + a[1]); fontlar[a[0]] = f
	v = SubViewport.new(); var k := float(ayar.olcek); v.size = Vector2i(Vector2(1280, 720) * k); v.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(k, k)); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var z := TextureRect.new(); var g := Gradient.new(); g.colors = PackedColorArray([Color("8a7a5e"), Color("3c3f3a"), Color("1c2126")]); g.offsets = PackedFloat32Array([0, .55, 1]); var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill_to = Vector2(.3, 1); z.texture = gt; z.size = Vector2(1280, 720); z.stretch_mode = TextureRect.STRETCH_SCALE; v.add_child(z)
	var os: bool = ayar.tema == "osmanli"
	if ayar.bolum == "1":
		koy("levha", Rect2(20, 20, 420, 250), "Sabah top sesiyle uyandım. Kampta kimse şaşırmadı; aşçı kazanı karıştırmaya devam etti.")
		koy("levha", Rect2(460, 20, 240, 170), "Küçük kart: iki satırlık bir not.", 15)
		koy("levha", Rect2(720, 20, 540, 130), "Yatay kart: uzun bir cümle buraya sığar mı diye bakıyoruz, satır kırılır.", 16)
		koy("levha_ince", Rect2(260, 610, 760, 84), "Kadri: Tuz az gelmiş, ama belli etme. Padişahın sofrası bu.", 18)
		koy("levha_ince", Rect2(460, 210, 230, 60), "İpucu: eğil, yavaş yürü.", 15)
		koy("levha_ince", Rect2(20, 290, 300, 150), "Orta boy not kâğıdı. Üç satır yazı alır, kenarı bozulmaz, lif görünür.", 15)
		koy("hedef", Rect2(720, 170, 330, 74), "Aşçıbaşını bul, kepçeyi geri ver", 15)
		koy("hedef", Rect2(720, 262, 200, 74), "Kampa dön", 15)
		koy("hedef", Rect2(720, 354, 480, 96), "Uzun hedef: köprüyü geçmeden önce Kadri ile konuş ve kazanın altını yak", 15)
		if os: sus("hedef_muhur", Vector2(992, 176), 3.0)
		else:
			sus("hedef_muhur", Vector2(702, 164)); sus("hedef_muhur", Vector2(702, 256)); sus("hedef_muhur", Vector2(702, 348))
		var uy := [Rect2(340, 300, 360, 78), Rect2(340, 400, 250, 92), Rect2(340, 512, 640, 80)]
		for i in 3:
			var r: Rect2 = uy[i]; koy("uyari", r, ["Nöbetçi seni gördü!", "Dikkat: top!", "Ateş hattındasın, sipere gir. Uzun uyarı böyle durur."][i], 17)
			if os: sus("uyari_alem", Vector2(r.get_center().x - 9, r.position.y - 21))
			else: sus("uyari_kartal", r.position + Vector2(20, 6))
		var x := 20.0
		for h in ["E", "F", "Q", "Shift", "Boşluk"]:
			var en := 41.0 if h.length() == 1 else (74.0 if h == "Shift" else 104.0); koy("tus", Rect2(x, 470, en, 40), h, 16); x += en + 12
	else:
		var a := koy("kapak", Rect2(30, 30, 420, 560)); koy("kapak", Rect2(480, 30, 300, 330), "Devam et\nAyarlar\nAna menü", 18); koy("kapak", Rect2(810, 30, 440, 250), "Yatay kapak", 18)
		if os: sus("kapak_semse", a.position + Vector2(420, 560) / 2 - Vector2(27, 71))
		koy("levha", Rect2(530, 400, 520, 290), "Kapağın içi: başlık ve ayar satırları burada durur.", 17)
	for i in 6: await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(ayar.cikti); print("PISIR pafta ", ayar.cikti); get_tree().quit()

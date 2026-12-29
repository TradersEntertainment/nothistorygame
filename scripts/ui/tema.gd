extends RefCounted
## ARAYÜZ TEMASI (ortak parça): bütün kutu, yazı, tuş ve menü sesleri buradan. Osmanlı yerinde kâğıt, tezhip, çini, deri cilt; Bizans'ta parşömen, mozaik,
## opus sectile, taşlı cilt; Büro'da 1977 kâğıdı; bugünde telefon. Hangi sahnede hangisi: scripts/veri/arayuz_tema.json (asıl: ot/data/arayuz_tema.json).
## Kural ve gerekçe: C:/oyun/log/arayuz/PLAN.md. Elle StyleBoxFlat kurulmaz.
##   const Tema := preload("res://scripts/ui/tema.gd")
##   panel.add_theme_stylebox_override("panel", Tema.kutu("hedef"))      # tema değişince kendiliğinden değişir
##   Tema.boya(etiket, "yazi")                                           # yazı rengi; o da temayı izler
##   Tema.tus(self, Vector2(40, 20), "E")                                # tuş taşı (_draw içinde)
##   Tema.ses("sec")                                                     # gez, sec, geri, ac, kapa, uyari, hedef_yeni, hedef_bitti
##   Tema.sahne(self)  bölüm açılınca (Hud çağırır);  Tema.gec("buro_alarm")  bölümün içinde yer değişince;  Tema.sec("bizans")  elle

const TemaKutu := preload("res://scripts/ui/tema_kutu.gd")
const TABLO := "res://scripts/veri/arayuz_tema.json"
const KOK := "res://assets/ui/tema/"
const SES := "res://assets/audio/sfx/"
## Yazı tipleri tek yerde: yeni tip gelince yalnız bu üç satır değişir
const GOVDE := "res://assets/fonts/ui_regular.ttf"
const KALIN := "res://assets/fonts/ui_bold.ttf"
const BASLIK := "res://assets/fonts/title.ttf"

## rol: [parça, küçültme (1: kendi boyu), yazı payı (ekran birimi: sol, üst, sağ, alt; boş: süsün kendi payı)]
const ROL := {
	"konusma": ["levha_ince", 1.0, []],
	"secim": ["levha_ince", 1.0, []],
	"bildirim": ["levha_ince", 1.25, []],
	"ipucu": ["levha_ince", 1.6, [12, 5, 12, 6]],
	"istem": ["levha_ince", 1.6, [12, 5, 12, 6]],
	"kose": ["levha_ince", 1.6, [12, 12, 12, 12]],      # köşedeki küçük kutu (ayarlarda Tolga'nın lafı)
	"kart": ["levha", 1.0, []],
	"belge": ["levha", 1.0, []],
	"hedef": ["hedef", 1.0, []],
	"uyari": ["uyari", 1.0, []],
	"tus": ["tus", 1.0, []],
	"menu": ["kapak", 1.0, []],
	"menu_astar": ["kapak_ic", 1.0, []],      # açılmış kapağın içi
	"menu_ic": ["levha", 1.0, []],            # sayfa
	"satir": ["", 1.0, [44, 5, 14, 5]],
	"satir_secili": ["satir", 1.0, [44, 5, 14, 5]],
	"satir_duz": ["", 1.0, [8, 5, 14, 5]],            # başında gül olmayan satır
	"satir_duz_secili": ["satir", 1.0, [8, 5, 14, 5]],
	"secim_satir": ["", 1.0, [62, 9, 14, 9]],
	"secim_satir_secili": ["satir", 1.0, [62, 9, 14, 9]],
	"oluk": ["oluk", 1.0, []],
	"dolu": ["dolu", 1.0, []],
}
## Oyun sürerken ekranda duran kutuların zemini yarı saydamdır: arkadaki sahne görünür. Yazı ve süs dolu kalır; menü ve belge saydam değildir
const SAYDAM := 0.78
const SAYDAM_ROL := ["konusma", "secim", "bildirim", "ipucu", "istem", "kose", "hedef", "uyari"]
## Yazı renkleri. kagit: karşıtlığın ölçüldüğü zemin. Gövde yazısı kendi zemininde en az 7:1 (ölçüm: tests/_cevre/tema_bak)
const RENK := {
	"osmanli": {"kagit": "eadcb9", "yazi": "2b1a10", "soluk": "4d3723", "ad": "7b1811", "baslik": "7b1811", "ic_ses": "1c2f5c", "uyari": "fff1cf", "tus": "142a66",
		"kapak": "f6e2b0", "kapak_zemin": "57201f", "altin": "c99a3e", "cizgi": "3a2414"},
	"bizans": {"kagit": "e6d2ab", "yazi": "2a1420", "soluk": "472d39", "ad": "6a1546", "baslik": "6a1546", "ic_ses": "1d2c5a", "uyari": "fbe7b6", "tus": "f6e6c2",
		"kapak": "f6e6c2", "kapak_zemin": "4a1240", "altin": "c49a45", "cizgi": "3a2230"},
	"buro": {"kagit": "e9e4d2", "yazi": "24211c", "soluk": "4a463d", "ad": "861b1a", "baslik": "861b1a", "ic_ses": "22335a", "uyari": "fffaf0", "tus": "f4eedd",
		"kapak": "24190c", "kapak_zemin": "cba462", "altin": "8f9298", "cizgi": "46546a"},
	"simdi": {"kagit": "f7f8fa", "yazi": "1d232b", "soluk": "4a5360", "ad": "0f5670", "baslik": "0f5670", "ic_ses": "2b3a78", "uyari": "ffffff", "tus": "f5f7fa",
		"kapak": "f5f7fa", "kapak_zemin": "1e222a", "altin": "9aa4b1", "cizgi": "c3cad3"},
}
## Temanın kendi sesi yoksa (Büro, bugün, içe aktarılmamış dosya) eski menü sesi: [ad, dB]
const ESKI_SES := {"gez": ["ui_select", -16.0], "sec": ["ui_confirm", -8.0], "geri": ["ui_select", -10.0], "ac": ["menu_open", -8.0], "kapa": ["menu_close", -8.0]}

static var _ad := "osmanli"
static var _parca := {}          # tema → {parça adı: bilgi}
static var _doku := {}           # "tema/parça" → doku
static var _kutu := {}           # rol → TemaKutu (tema değişince içi değişir)
static var _tablo := {}
static var _sahne := ""
static var _ses_var := {}


# ---------------------------------------------------------------- hangi tema

static func simdi() -> String:
	return _ad


## Temayı değiştirir; açık kutular ve boyanmış yazılar o anda yenilenir
static func sec(ad: String) -> void:
	if not RENK.has(ad):
		push_warning("Tema: bilinmeyen tema '%s'" % ad)
		return
	if ad == _ad:
		return
	_ad = ad
	for r: String in _kutu:
		_doldur(_kutu[r], r)
		(_kutu[r] as StyleBox).emit_changed()
	var agac := Engine.get_main_loop() as SceneTree
	if agac != null:
		for n in agac.get_nodes_in_group("tema_boya"):
			_boya(n)


## Düğümün içinde durduğu sahnenin teması (tablodan; koşullu bölümlerde kayda bakar). Tabloda olmayan sahne temayı değiştirmez.
static func sahne(n: Node) -> void:
	var p := n
	while p != null and not _satirlar().has(_dosya_adi(p)):
		p = p.get_parent()
	if p == null and n.is_inside_tree() and n.get_tree().current_scene != null:
		p = n.get_tree().current_scene
	_sahne = _dosya_adi(p) if p != null else ""
	var b: Dictionary = _satirlar().get(_sahne, {})
	if b.is_empty() or str(b.get("tema", "")) == "son_yer":
		return
	var t := str(b.tema)
	for k: Dictionary in b.get("kosul", []):
		if k.has("sonuc") and str(GameState.chapter_outcomes.get(int(k.sonuc), "")).begins_with(str(k.basi)):
			t = k.tema
			break
		if k.has("bayrak") and str(GameState.flags.get(k.bayrak, "")) == str(k.deger):
			t = k.tema
			break
	sec(t)


## Bölümün içinde yer değişti: tablodaki "gecis" satırının adı
static func gec(an: String) -> void:
	for g: Dictionary in (_satirlar().get(_sahne, {}) as Dictionary).get("gecis", []):
		if g.an == an:
			sec(g.tema)
			return
	push_warning("Tema: %s sahnesinde '%s' geçişi yok" % [_sahne, an])


static func _dosya_adi(n: Node) -> String:
	return n.scene_file_path.get_file().get_basename()


static func _satirlar() -> Dictionary:
	if _tablo.is_empty():
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLO)) if FileAccess.file_exists(TABLO) else null
		_tablo = j if j is Dictionary and j.has("bolum") else {"bolum": {}}
	return _tablo.bolum


# ---------------------------------------------------------------- görseller

static func _bilgi(ad: String, tema := "") -> Dictionary:
	var t := _ad if tema == "" else tema
	if not _parca.has(t):
		var yol := KOK + t + ".res"
		var r: Resource = load(yol) if ResourceLoader.exists(yol) else null
		_parca[t] = r.get_meta("parca", {}) if r != null else {}
	return (_parca[t] as Dictionary).get(ad, {})


## Süsün dokusu; yoksa null. Küçük pencerede (720p) resim yarıya iner: doku yarı yarıya atlanarak okunursa ince çizgi pırıldar.
static func resim(ad: String) -> Texture2D:
	var k := _ad + "/" + ad
	if not _doku.has(k):
		var b := _bilgi(ad)
		if b.is_empty():
			_doku[k] = null
		else:
			var g: Image = b.resim
			if float(b.olcek) / _ekran_orani() >= 1.8:
				g = g.duplicate()
				g.clear_mipmaps()
				g.shrink_x2()
			_doku[k] = ImageTexture.create_from_image(g)
	return _doku[k]


static func _ekran_orani() -> float:
	var a := Engine.get_main_loop() as SceneTree
	return maxf(0.5, a.root.get_screen_transform().get_scale().x) if a != null and a.root != null else 1.0


## Süsün ekrandaki boyu (ekran birimi); yoksa sıfır
static func boyu(ad: String) -> Vector2:
	var b := _bilgi(ad)
	return Vector2((b.resim as Image).get_size()) / float(b.olcek) if not b.is_empty() else Vector2.ZERO


## Denetim simgesi (kaydırıcı başı, onay taşı): kendi boyunda doku
static func simge(ad: String, k := 1.0) -> Texture2D:
	var b := _bilgi(ad)
	if b.is_empty():
		return null
	var an := "%s/%s@%.2f" % [_ad, ad, k]      # saklanır: çizim komutu dokuyu tutmaz, bırakılan doku beyaz kare görünür
	if not _doku.has(an):
		var t := ImageTexture.create_from_image(b.resim)
		t.set_size_override(Vector2i((Vector2((b.resim as Image).get_size()) / float(b.olcek) * k).round()))
		_doku[an] = t
	return _doku[an]


# ---------------------------------------------------------------- kutu

## Rolün kutusu (paylaşılır: değiştirme, kopyala)
static func kutu(rol: String) -> StyleBox:
	if not _kutu.has(rol):
		var s := TemaKutu.new()
		_doldur(s, rol)
		_kutu[rol] = s
	return _kutu[rol]


static func _doldur(s: StyleBox, rol: String) -> void:
	var a: Array = ROL.get(rol, ["levha_ince", 1.0, []])
	var ad: String = a[0]
	if ad == "kapak_ic" and _bilgi(ad).is_empty():
		ad = "kapak"
	var b := _bilgi(ad) if ad != "" else {}
	s.doku = null
	s.duz = null
	s.ekler = []
	var yazi: Array = a[2]
	s.set("renk", Color(1, 1, 1, SAYDAM if rol in SAYDAM_ROL else 1.0))
	if not b.is_empty():
		s.doku = resim(ad)
		var kk := float(s.doku.get_width()) / float((b.resim as Image).get_width())      # küçültülmüş dokuda paylar da küçülür
		s.olcek = float(b.olcek) * float(a[1]) * kk
		for i in 4:
			s.pay[i] = float(b.pay[i]) * kk
			s.tasma[i] = float(b.tasma[i]) * kk
		s.yatay = RenderingServer.NINE_PATCH_STRETCH if b.uzatma[0] == "stretch" else RenderingServer.NINE_PATCH_TILE_FIT
		s.dikey = RenderingServer.NINE_PATCH_STRETCH if b.uzatma[1] == "stretch" else RenderingServer.NINE_PATCH_TILE_FIT
		if yazi.is_empty():
			yazi = []
			for i in 4:
				yazi.append(maxf(0.0, (float(b.yazi[i]) - float(b.tasma[i])) / float(b.olcek) / float(a[1])))
	elif ad != "":
		s.duz = _yedek(rol)
		if yazi.is_empty():
			yazi = [18, 14, 18, 14]
	for i in 4:
		s.set_content_margin(i, float(yazi[i]) if not yazi.is_empty() else 0.0)
	# Kutuya bağlı süsler
	match rol:
		"hedef":
			if _ad in ["bizans", "buro"]:      # ipinden sarkan kurşun mühür; Büro'da ataş
				_ek(s, "hedef_muhur", Vector2.ZERO, Vector2(-18, -6) if _ad == "bizans" else Vector2(10, -9))
		"uyari":
			if _ad == "osmanli":
				var al := boyu("uyari_alem")
				_ek(s, "uyari_alem", Vector2(0.5, 0), Vector2(-al.x * 0.5, -al.y + 5.5))
			elif _ad == "bizans":
				_ek(s, "uyari_kartal", Vector2(0, 0.5), Vector2(18, -boyu("uyari_kartal").y * 0.5 - 4.0))
		"satir_secili":
			var g := boyu("satir_gul")
			_ek(s, "satir_gul", Vector2(0, 0.5), Vector2(8, -g.y * 0.5 + 0.5))


static func _ek(s: StyleBox, ad: String, yer: Vector2, kayma: Vector2) -> void:
	var t := resim(ad)
	if t != null:
		s.ekler.append([t, yer, kayma, boyu(ad)])


## Görseli olmayan rol: temanın kâğıt renginde sade kutu (yazılar koyu mürekkep, zemin de açık kalmalı)
static func _yedek(rol: String) -> StyleBox:
	var s := StyleBoxFlat.new()
	var koyu := rol in ["menu", "menu_astar"]
	s.bg_color = renk("kapak_zemin") if koyu else (Color("8a1c18") if rol == "uyari" else (Color("1f2836") if rol == "tus" else renk("kagit")))
	s.border_color = renk("altin")
	s.set_border_width_all(2)
	s.set_corner_radius_all(3)
	return s


# ---------------------------------------------------------------- yazı ve renk

static func yazi(rol := "govde") -> Font:
	return load(BASLIK if rol == "baslik" else (KALIN if rol == "kalin" else GOVDE))


static func renk(rol: String) -> Color:
	return Color(str((RENK[_ad] as Dictionary).get(rol, "2b1a10")))


## Yazıyı temanın mürekkebiyle boyar; tema değişince yeniden boyanır. ad: tema rengi adı (font_color, default_color…).
## Kâğıttaki yazıda gölge ve dış çizgi olmaz (mürekkep kabarmaz).
static func boya(n: Control, rol: String, ad := "font_color") -> void:
	var d: Dictionary = n.get_meta("tema_boya", {})
	d[ad] = rol
	n.set_meta("tema_boya", d)
	n.add_to_group("tema_boya")
	if rol not in ["kapak", "uyari"]:
		n.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		n.add_theme_constant_override("outline_size", 0)
	_boya(n)


static func _boya(n: Node) -> void:
	var d: Dictionary = n.get_meta("tema_boya", {})
	for ad: String in d:
		(n as Control).add_theme_color_override(ad, renk(d[ad]))
	(n as Control).queue_redraw()


static func _isik(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


static func karsitlik(a: Color, b: Color) -> float:
	var x := _isik(a)
	var y := _isik(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)


## Verilen rengi (kişi, hedef işareti) kâğıtta okunacak kadar koyultur; tonu kalır
static func kagitta(c: Color, en_az := 4.5) -> Color:
	var k := renk("kagit")
	c.a = 1.0
	for i in 24:
		if karsitlik(c, k) >= en_az:
			break
		c = Color.from_hsv(c.h, minf(1.0, c.s * 1.06 + 0.01), c.v * 0.92)
	return c


# ---------------------------------------------------------------- tuş taşı ve çizimler

## Tuş taşının boyu (ekran birimi). k: küçültme (1: kendi boyu, 41 birim yüksek)
static func tus_boyu(harf: String, k := 1.0, f: Font = null) -> Vector2:
	var b := _bilgi("tus")
	var boy := _tus_yazi_boyu(harf, k)
	var w := (f if f != null else yazi("kalin")).get_string_size(harf, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	if b.is_empty():
		return Vector2(maxf(38.0 * k, w + 20.0 * k), 38.0 * k)
	var o := float(b.olcek) / k
	var bos := Vector2(float(b.tasma[0]) + float(b.tasma[2]), float(b.tasma[1]) + float(b.tasma[3]))
	var tek := (Vector2(b.en_az[0], b.en_az[1]) - bos) / o
	var yan := (float(b.yazi[0]) + float(b.yazi[2]) - bos.x) / o
	return Vector2(maxf(tek.x, w + yan + 2.0), tek.y)


static func _tus_yazi_boyu(harf: String, k: float) -> int:
	return int(round((20.0 if harf.length() <= 2 else 16.0) * k))


## Tuş taşı: merkeze çizer, boyunu döner. bas 0..1: basılıyken iner ve kararır
static func tus(ci: CanvasItem, merkez: Vector2, harf: String, k := 1.0, bas := 0.0, f: Font = null) -> Vector2:
	if f == null:
		f = yazi("kalin")
	var s := tus_boyu(harf, k, f)
	var r := Rect2((merkez - s * 0.5 + Vector2(0, 1.5 * bas)).round(), s)
	var q := kutu("tus") as TemaKutu
	var o: float = q.olcek
	q.olcek = o / k
	q.renk = Color.WHITE.darkened(0.16 * bas)
	ci.draw_style_box(q, r)
	q.olcek = o
	q.renk = Color.WHITE
	var boy := _tus_yazi_boyu(harf, k)
	ci.draw_string(f, Vector2(r.position.x, r.get_center().y + (f.get_ascent(boy) - f.get_descent(boy)) * 0.5), harf, HORIZONTAL_ALIGNMENT_CENTER, s.x, boy, renk("tus"))
	return s


## Resmin çevresine cetvel: koyu ince, altın, koyu ince çizgi (yazmadaki minyatür çerçevesi)
static func cetvel(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r.grow(-0.5), renk("cizgi"), false, 1.0)
	ci.draw_rect(r.grow(-2.0), renk("altin"), false, 2.0)
	ci.draw_rect(r.grow(-3.5), renk("cizgi"), false, 1.0)


## Söz başındaki durak: altın halkanın içinde konuşanın rengi (adın kendisi mürekkeple yazılır, kişi rengi burada kalır)
static func durak(ci: CanvasItem, c: Vector2, r: float, ic: Color) -> void:
	ci.draw_circle(c, r + 0.8, renk("cizgi"), true, -1.0, true)
	ci.draw_circle(c, r, renk("altin"), true, -1.0, true)
	ci.draw_circle(c, r - 2.0, kagitta(ic, 2.2), true, -1.0, true)


# ---------------------------------------------------------------- hazır giydirme

## Uyarı: sancak (Osmanlı), flama (Bizans). Dönen kutunun ilk çocuğu yazıdır.
static func uyari(metin: String, boy := 26) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", kutu("uyari"))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = metin
	l.add_theme_font_override("font", yazi("kalin"))
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boya(l, "uyari")
	var kose := metin.find("]")
	if not metin.begins_with("[") or kose < 2 or kose > 12:
		p.add_child(l)
		return p
	# "[E] basılı tut…": tuş, yazının başında kendi taşıyla durur
	var harf := metin.substr(1, kose - 1)
	l.text = metin.substr(kose + 1).strip_edges()
	var s := HBoxContainer.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_theme_constant_override("separation", 10)
	var t := Control.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.custom_minimum_size = Vector2(tus_boyu(harf).x, 0)
	t.draw.connect(func() -> void: tus(t, t.size * 0.5, harf))
	s.add_child(t)
	s.add_child(l)
	p.add_child(s)
	return p


## Seçim listesi (hud._choice_box): satırlar tek kâğıtta durur, başlarında tuş taşı, seçilen satır ıslak vurgulu.
## tuslar: her satırın tuşu ("1", "2"…). Kutunun kendi boyu ve satır sırası değişmez.
static func secim_giydir(kap: VBoxContainer, tuslar: Array) -> void:
	kap.add_theme_constant_override("separation", 2)
	var ciz := func() -> void:
		var s := kutu("secim")
		s.draw(kap.get_canvas_item(), Rect2(Vector2.ZERO, kap.size).grow_individual(16, 13, 16, 13))
		for c in kap.get_children():      # satır arası ince çizgi
			if c is Button and c.visible and c.get_index() > 0:
				var y: float = (c as Control).position.y - 1.0
				kap.draw_line(Vector2(14, y), Vector2(kap.size.x - 14, y), Color(renk("altin"), 0.75), 1.0)
	if not kap.has_meta("tema_ciz"):
		kap.set_meta("tema_ciz", true)
		kap.draw.connect(ciz)
		kap.sort_children.connect(kap.queue_redraw)      # satırlar yerleşince çizgiler de yerine gelsin
	var i := 0
	for c in kap.get_children():
		if c is Label and (c as Label).visible:
			c.add_theme_stylebox_override("normal", kutu("satir_duz"))
			boya(c, "baslik")
		elif c is Button and c.visible:
			var b := c as Button
			for d in b.draw.get_connections():
				b.draw.disconnect(d.callable)
			var h := str(tuslar[i]) if i < tuslar.size() else str(i + 1)
			i += 1
			for a: Array in [["normal", "secim_satir"], ["hover", "secim_satir_secili"], ["pressed", "secim_satir_secili"], ["focus", "secim_satir_secili"], ["hover_pressed", "secim_satir_secili"]]:
				b.add_theme_stylebox_override(a[0], kutu(a[1]))
			for ad: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
				boya(b, "yazi", ad)
			b.draw.connect(func() -> void: tus(b, Vector2(32, b.size.y * 0.5), h, 0.92, 1.0 if b.button_pressed else 0.0))
	kap.reset_size()
	kap.queue_redraw()


## Koyu zemin için kurulmuş sayfayı kâğıda çevirir: içindeki yazı, düğme, kaydırıcı ve onay kutuları mürekkep rengine döner.
## Açık renkli yazı mürekkep, soluk yazı açık mürekkep, renkli başlık vurgu rengi olur.
static func kagida(n: Node) -> void:
	for c in n.get_children():
		kagida(c)
	if n is Label:
		if not n.has_meta("tema_boya"):
			boya(n, _kagit_rolu((n as Label).get_theme_color("font_color")))
	elif n is Slider:
		var oluk := kutu("oluk")
		n.add_theme_stylebox_override("slider", oluk)
		n.add_theme_stylebox_override("grabber_area", kutu("dolu"))
		n.add_theme_stylebox_override("grabber_area_highlight", kutu("dolu"))
		for a: Array in [["grabber", 1.0], ["grabber_highlight", 1.12], ["grabber_disabled", 1.0]]:
			var t := simge("kabara", a[1])
			if t != null:
				n.add_theme_icon_override(a[0], t)
	elif n is BaseButton and not n.has_meta("tema_boya"):
		if n is CheckButton:
			for a: Array in [["checked", "kabara"], ["unchecked", "kabara_bos"], ["checked_disabled", "kabara"], ["unchecked_disabled", "kabara_bos"]]:
				var t := simge(a[1])
				if t != null:
					n.add_theme_icon_override(a[0], t)
		if n is Button:
			# Küçük düğmede ve ayar satırında gül yok: yazı satır başındaki öbür yazılarla aynı hizada
			var dar: String = "_duz" if n is CheckButton or n.has_meta("tema_duz") or ((n as Button).custom_minimum_size.x > 0.0 and (n as Button).custom_minimum_size.x <= 240.0) else ""
			for a: Array in [["normal", "satir"], ["hover", "satir_secili"], ["focus", "satir_secili"], ["pressed", "satir_secili"], ["hover_pressed", "satir_secili"], ["disabled", "satir"]]:
				n.add_theme_stylebox_override(a[0], kutu(str(a[1]).replace("satir", "satir" + dar)))
			for ad: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
				boya(n, "yazi", ad)
			n.add_theme_color_override("font_disabled_color", Color(renk("yazi"), 0.45))
	elif n is ScrollBar:
		_kaydirma(n)
	elif n is ScrollContainer:
		_kaydirma((n as ScrollContainer).get_v_scroll_bar())


static func _kaydirma(b: ScrollBar) -> void:
	var yol := StyleBoxFlat.new()
	yol.bg_color = Color(renk("altin"), 0.35)
	yol.content_margin_left = 3
	yol.content_margin_right = 3
	yol.expand_margin_left = -1.5
	yol.expand_margin_right = -1.5
	var baslik := StyleBoxFlat.new()
	baslik.bg_color = Color(renk("soluk"), 0.85)
	baslik.set_corner_radius_all(3)
	b.add_theme_stylebox_override("scroll", yol)
	for a: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		b.add_theme_stylebox_override(a, baslik)


static func _kagit_rolu(c: Color) -> String:
	if c.a < 0.8:
		return "soluk"
	if c.s > 0.42 and c.v > 0.5:
		return "baslik"
	return "yazi"


# ---------------------------------------------------------------- ses

## Menü ve kutu sesi: temanın kendi nesnesi (tespih, mühür, kös / taş, sikke, semantron); yoksa eski ses
static func ses(olay: String, db_ek := 0.0) -> void:
	var ad := "ui_%s_%s" % [_ad, olay]
	if not _ses_var.has(ad):
		_ses_var[ad] = ResourceLoader.exists(SES + ad + "_1.ogg") or ResourceLoader.exists(SES + ad + ".ogg")
	if _ses_var[ad]:
		Audio.efekt(ad, null, db_ek)
	elif ESKI_SES.has(olay):
		Audio.sfx(ESKI_SES[olay][0], ESKI_SES[olay][1] + db_ek)

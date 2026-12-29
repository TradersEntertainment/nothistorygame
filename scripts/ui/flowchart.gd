class_name Flowchart
extends Control
## Bölüm sonu akış şeması (Detroit tarzı, CHAPTERS §9).
## Düğümler: bu oyunda seçilen (dolu), daha önce görülmüş (çerçeve), kilitli (?).
## Zaman Bürosu'nun resmî belgesi gibi görünür.

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
## nodes: [{id, key, pos: Vector2 (0..1 oran), outcome: bool}]
## edges: [[from_id, to_id]]
var nodes: Array = []
var edges: Array = []
var taken: Dictionary = {}      # id -> true (bu oyunda)
var seen: Dictionary = {}       # id -> true (önceki oyunlarda)
var title_text := ""
var footer_lines: Array[String] = []
## "Sırada:" satırı; null: şimdiki sahneden bulunur. Menüde sonradan gösterilen şema (acikdunya/yol.gd) kendi yazısını taşır
var sirada: Variant = null
## Bölümün akış şeridi (assets/art/flow/chN.png): sol üstte antet gibi durur
var strip: Texture2D

const C_BG := Color("efe6cf")
const C_INK := Color("2a2622")
const C_TAKEN := Color("c8262f")
const C_SEEN := Color("7a6f60")
const C_LOCKED := Color("b8ad96")
const NODE_SIZE := Vector2(280, 46)
const KENAR := 24.0      # kâğıdın çift çerçevesi 9 ve 14 px'te: uçtaki kutu üstüne biniyordu (14)


## "Hikmet ↔ Nihat: %d" ham sayı (-2…2) basıyordu: son boşluk, Bölüm 3 ve 5'teki gibi ilişkinin adını alır (iliski_adi).
static func iliski(t: String) -> String:
	var i := t.rfind("%d")
	return t if "%s" in t or i < 0 else t.substr(0, i) + "%s" + t.substr(i + 2)


static func iliski_adi() -> String:
	return TranslationServer.translate({-2: "UI_REL_ENEMY", -1: "UI_REL_COLD", 0: "UI_REL_NEUTRAL", 1: "UI_REL_FRIEND",
		2: "UI_REL_PARTNER"}[clampi(int(GameState.flags.get("hn_rel", 0)), -2, 2)])


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _node_rect(n: Dictionary) -> Rect2:
	var p: Vector2 = n["pos"]
	var center := Vector2(p.x * size.x, p.y * size.y)
	# Düğümler başlığın, "Sırada:" satırının ve alt bilgilerin arasındaki şeride sığar (25O'da ilk kutu "Sırada:" satırının
	# üstüne biniyordu: kırmızı yazı kırmızı kutunun içinde kayboluyordu)
	if _band.y > _band.x:
		center.y = _band_y(center.y)
	# Kenardaki düğüm ekrandan taşmasın (dar pencerede sol/sağ uçtaki kutu yarım kalıyordu)
	var boy := Vector2(_en(n), NODE_SIZE.y)
	center.x = clampf(center.x, boy.x * 0.5 + KENAR, size.x - boy.x * 0.5 - KENAR)
	return Rect2(center - boy * 0.5, boy)


## Kutunun eni: aynı sıradaki (boyca birbirine değen) en yakın iki kutunun arasına sığar (Bölüm 3, 4 ve 11'de kutular
## birbirinin yazısını kesiyordu). Bütün sıra aynı eni alır; yazı G.sigan ile kutuya göre küçülür.
func _en(n: Dictionary) -> float:
	var y := _sira_y(n)
	var xs: Array[float] = []
	for m in nodes:
		if absf(_sira_y(m) - y) < NODE_SIZE.y + 4.0:
			xs.append(clampf((m["pos"] as Vector2).x * size.x, NODE_SIZE.x * 0.5 + KENAR, size.x - NODE_SIZE.x * 0.5 - KENAR))
	xs.sort()
	var en := NODE_SIZE.x
	for i in range(1, xs.size()):
		en = minf(en, xs[i] - xs[i - 1] - 18.0)
	return maxf(en, 120.0)


func _sira_y(n: Dictionary) -> float:
	var y := (n["pos"] as Vector2).y * size.y
	return _band_y(y) if _band.y > _band.x else y


var _band := Vector2.ZERO        # düğüm merkezlerinin sığacağı y aralığı (_draw hesaplar)
var _span := Vector2.ZERO        # düğüm merkezlerinin oranlardan çıkan y aralığı


func _band_y(y: float) -> float:
	if _span.y <= _span.x:
		return clampf(y, _band.x, _band.y)
	var lo := maxf(_span.x, _band.x)
	var hi := minf(_span.y, _band.y)
	return lerpf(lo, maxf(lo, hi), (y - _span.x) / (_span.y - _span.x))


## Alt bilgilerin ilk satırı. Dört satırlık yer var; beşinci satır kâğıdın çerçevesine biniyor, altıncısı ekrandan taşıyordu:
## fazlası kadar yukarıdan başlar, düğümler de o kadar sıkışır
func _alt_bas() -> float:
	var n := 0
	for l in footer_lines:
		n += int(l != "")
	return size.y - 116.0 - 26.0 * maxf(0.0, n - 4)


## Üst sınır: başlık çizgisi (66), kapak şeridi (88) ya da "Sırada:" satırı (92); alt sınır: alt bilgilerin ilk satırı.
func _fit_band(has_next: bool) -> void:
	_band = Vector2.ZERO
	_span = Vector2(INF, -INF)
	for n in nodes:
		var cy: float = (n["pos"] as Vector2).y * size.y
		_span = Vector2(minf(_span.x, cy), maxf(_span.y, cy))
	var top := (104.0 if has_next else (98.0 if strip != null else 78.0)) + NODE_SIZE.y * 0.5
	var bottom := _alt_bas() - 32.0 - NODE_SIZE.y * 0.5
	if bottom > top:
		_band = Vector2(top, bottom)


func _find(id: String) -> Dictionary:
	for n in nodes:
		if n["id"] == id:
			return n
	return {}


func _state(id: String) -> String:
	if taken.has(id):
		return "taken"
	if seen.has(id):
		return "seen"
	return "locked"


## Açılış: yol baştan sona çizilir, geçilen düğümler sırayla oturur, en son damga vurulur (toplam ≈ 1,6 sn; tuş beklemez)
const G := preload("res://scripts/ui/gosterge.gd")
const ACILIS := 1.6
const KIRMIZI := Color("b3262d")
## Şema ekrandayken sıradaki bölüm kuruluyor (Hud.sema_surdur): taraf bayrakları değişir, kâğıttaki yazı değişmesin
func dondur() -> void:
	if sirada == null:
		sirada = BolumSirasi.recap(get_tree().current_scene.scene_file_path if get_tree().current_scene else "", "NEXT")
	title_text = BolumSirasi.fill_number(title_text)
	for i in footer_lines.size():
		footer_lines[i] = BolumSirasi.fill_number(footer_lines[i])


var _t := 0.0
var _damga := false


func _process(delta: float) -> void:
	if _t >= ACILIS + 0.4:
		return
	_t += delta
	if _t >= ACILIS and not _damga:
		_damga = true
		Audio.sfx("stamp", -9.0)
	queue_redraw()


## Verilen yükseklikteki düğümün yerine oturma payı 0..1 (yukarıdakiler önce)
func _pay(y: float) -> float:
	if GameState.autotest:
		return 1.0
	return clampf((_t - 0.15 - clampf(y / maxf(size.y, 1.0), 0.0, 1.0) * 1.25) / 0.28, 0.0, 1.0)


func _zipla(p: float) -> float:
	return 1.0 + sin(p * PI) * 0.09


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var bfont: Font = load(Hud.FONT_TITLE) if ResourceLoader.exists(Hud.FONT_TITLE) else font
	draw_rect(Rect2(Vector2.ZERO, size), C_BG)
	# Kâğıt: ince satır çizgileri, kenarlara doğru koyulan sararma, çift çerçeve
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0, 0, 0, 0.03), 1.0)
		y += 24.0
	for k in 14:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-k * 5.0), Color(0.42, 0.28, 0.1, 0.012 * (14 - k)), false, 10.0)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-9.0), Color(C_INK, 0.55), false, 2.0)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-14.0), Color(C_INK, 0.25), false, 1.0)
	var left := 0.0
	if strip != null:
		var sh := 66.0
		var sw := sh * strip.get_width() / float(strip.get_height())
		var sr := Rect2(Vector2(24, 22), Vector2(sw, sh))
		draw_style_box(_golge(3), sr)
		draw_texture_rect(strip, sr, false)
		draw_rect(sr, C_INK, false, 2.0)
		left = 24.0 + sw + 12.0
	# Başlık: kapak şeridinin altına girmesin; sığmıyorsa şeridin sağındaki alanda ortalanır, gerekirse küçülür
	var baslik := BolumSirasi.fill_number(title_text)
	var fs := 28
	while fs > 17 and bfont.get_string_size(baslik, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 2.0 * left - 40.0:
		fs -= 1
	if bfont.get_string_size(baslik, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= size.x - 2.0 * left - 40.0:
		draw_string(bfont, Vector2(0, 54), baslik, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, C_INK)
	else:
		draw_string(bfont, Vector2(left, 54), baslik, HORIZONTAL_ALIGNMENT_CENTER, size.x - left - 24.0, G.sigan(bfont, baslik, fs, size.x - left - 24.0), C_INK)
	draw_line(Vector2(size.x * 0.2, 67), Vector2(size.x * 0.8, 67), C_INK, 2.0)
	G.elmas(self, Vector2(size.x * 0.5, 67), 5.0, KIRMIZI)
	# Osmanlı tarafı: sıradaki bölümün kısa tanıtımı (başlığın altında; düğümler bunun altından başlar)
	var nxt := String(sirada) if sirada != null else BolumSirasi.recap(get_tree().current_scene.scene_file_path if get_tree().current_scene else "", "NEXT")
	_fit_band(nxt != "")
	if nxt != "":
		var line := tr("UI_RECAP_NEXT_HEAD") + " " + nxt
		draw_string(font, Vector2(20, 94), line, HORIZONTAL_ALIGNMENT_CENTER, size.x - 40.0, G.sigan(font, line, 17, size.x - 60.0), KIRMIZI)

	# Kenarlar: önce geçilmeyenler, üstlerine geçilen yol (çizilerek iner)
	for gecilen: bool in [false, true]:
		for e in edges:
			var a := _find(e[0])
			var b := _find(e[1])
			if a.is_empty() or b.is_empty() or (taken.has(e[0]) and taken.has(e[1])) != gecilen:
				continue
			var ra := _node_rect(a)
			var rb := _node_rect(b)
			var from := Vector2(ra.get_center().x, ra.end.y)
			var to := Vector2(rb.get_center().x, rb.position.y)
			var mid_y := (from.y + to.y) * 0.5
			var pts := PackedVector2Array([from, Vector2(from.x, mid_y), Vector2(to.x, mid_y), to])
			if not gecilen:
				draw_polyline(pts, C_LOCKED, 2.0, true)
				continue
			var p := _pay(rb.position.y)
			if p > 0.0:
				var yol := _kes(pts, p)
				draw_polyline(yol, Color(C_TAKEN, 0.22), 9.0, true)
				draw_polyline(yol, C_TAKEN, 4.0, true)

	# Düğümler
	for n in nodes:
		var r := _node_rect(n)
		var st := _state(n["id"])
		var text: String = GameState.fill_outcomes(tr(n["key"]))
		var son: bool = n.get("outcome", false)
		if son:
			# Numara ekrandaki bölüm numarasından: kuşatmada tarafa göre değişir ("26.1" → Bizans'ta 24.1, Osmanlı'da 30.1)
			text = GameState.display_outcome(String(n["id"])) + " " + text
		# Sonuç düğümünde soldaki yuvarlak işaret yazının ilk harfini örtmesin: yazı işaretin sağından başlar
		var pad := 20.0 if son else 0.0
		var nfs := G.sigan(font, text, 18, r.size.x - pad - 14.0)       # uzun ad kutuya sığmıyorsa küçülür
		var ty := r.size.y * 0.5 + font.get_ascent(nfs) * 0.5 - font.get_descent(nfs) * 0.5
		match st:
			"taken":
				var p := _pay(r.position.y)
				draw_style_box(G.kutu(Color("ddd3bc"), C_LOCKED, 7, 2), r)
				if p > 0.0:
					draw_set_transform(r.get_center() * (1.0 - _zipla(p)), 0.0, Vector2.ONE * _zipla(p))
					draw_style_box(_golge(8), r)
					draw_style_box(G.kutu(Color(C_TAKEN, p), Color(G.ALTIN if son else C_TAKEN.darkened(0.25), p), 7, 3 if son else 2), r)
					_dugum_yaz(font, r, pad, ty, text, nfs, Color(1, 1, 1, p))
					draw_set_transform(Vector2.ZERO)
			"seen":
				draw_style_box(G.kutu(C_BG, C_SEEN, 7, 2), r)
				_dugum_yaz(font, r, pad, ty, text, nfs, Color("5d5346"))
			_:
				draw_style_box(G.kutu(Color("ddd3bc"), C_LOCKED, 7, 2), r)
				draw_string(font, r.position + Vector2(0, 32), "?", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Color("a2967d"))
		if son:
			# Sonuç düğümleri elmas işaretle ayrılır
			G.elmas(self, r.position + Vector2(15, r.size.y * 0.5), 5.0, G.ALTIN if st == "taken" else C_LOCKED)

	# Alt bilgiler
	var fy := _alt_bas()
	for line in footer_lines:
		if line == "":
			continue      # dövüşsüz bölümün karnesi (Grade.finish)
		var ft := BolumSirasi.fill_number(line)
		draw_string(font, Vector2(24, fy), ft, HORIZONTAL_ALIGNMENT_CENTER, size.x - 48.0, G.sigan(font, ft, 18, size.x - 60.0), C_INK)
		fy += 26.0

	# Damga (eğik): sağ altta, düğümlerin ve alt bilgilerin dışında
	var v := 1.0 if GameState.autotest else clampf((_t - ACILIS + 0.12) / 0.16, 0.0, 1.0)
	if v > 0.0:
		var en := _damga_en()
		var olc := lerpf(1.7, 1.0, v * v)
		draw_set_transform(_damga_yeri(en), -0.12, Vector2.ONE * olc)
		var mur := Color(KIRMIZI, 0.8 * v)
		draw_style_box(G.kutu(Color(KIRMIZI, 0.05 * v), mur, 6, 3), Rect2(Vector2(-en * 0.5, -29), Vector2(en, 58)))
		draw_string(bfont, Vector2(-en * 0.5 + 8.0, -3), "ZAMAN BÜROSU", HORIZONTAL_ALIGNMENT_CENTER, en - 16.0, 19, mur)
		var alt := tr("UI_FLOW_STAMP")
		var abo := G.sigan(font, alt, 13, en - 26.0)
		while abo > 7 and font.get_string_size(alt, HORIZONTAL_ALIGNMENT_LEFT, -1, abo).x > en - 16.0:      # dar damgada sonu kesiliyordu
			abo -= 1
		draw_string(font, Vector2(-en * 0.5 + 8.0, 17), alt, HORIZONTAL_ALIGNMENT_CENTER, en - 16.0, abo, mur)
		draw_set_transform(Vector2.ZERO)


## Düğüm yazısı: tek satırda 15 puntodan küçük kalacaksa ortaya en yakın boşluktan iki satıra bölünür (uzun ad hem ufalıyor
## hem sonu kesiliyordu)
func _dugum_yaz(font: Font, r: Rect2, pad: float, ty: float, text: String, nfs: int, renk: Color) -> void:
	var en := r.size.x - pad
	if nfs >= 15 or not text.contains(" "):
		draw_string(font, r.position + Vector2(pad, ty), text, HORIZONTAL_ALIGNMENT_CENTER, en, nfs, renk)
		return
	var ust := text
	var alt := ""
	var enaz := INF
	for i in text.length():
		if text[i] == " ":
			var w := maxf(font.get_string_size(text.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, font.get_string_size(text.substr(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
			if w < enaz:
				enaz = w
				ust = text.left(i)
				alt = text.substr(i + 1)
	var boy := mini(G.sigan(font, ust, 15, en - 14.0), G.sigan(font, alt, 15, en - 14.0))
	var sat := float(boy) + 2.0
	var y0: float = r.size.y * 0.5 + (font.get_ascent(boy) - font.get_descent(boy)) * 0.5 - sat * 0.5
	draw_string(font, r.position + Vector2(pad, y0), ust, HORIZONTAL_ALIGNMENT_CENTER, en, boy, renk)
	draw_string(font, r.position + Vector2(pad, y0 + sat), alt, HORIZONTAL_ALIGNMENT_CENTER, en, boy, renk)


## Damga alt bilgilerin sağındaki boşluğa sığacak kadar daralır (Bölüm 3'te yukarı çıkıp son kutunun üstüne basılıyordu);
## 230'dan dar yerde bir kat yukarı çıkar (_sigmaz)
func _damga_en() -> float:
	var font := ThemeDB.fallback_font
	var yari := 0.0
	for line in footer_lines:
		yari = maxf(yari, font.get_string_size(BolumSirasi.fill_number(line), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x * 0.5)
	var bos := size.x * 0.5 - yari - 52.0
	return 340.0 if bos < 230.0 else minf(340.0, bos)


## Damganın ortası: sağ alttan başlayıp yukarı ve sola doğru, hiçbir kutuya, kapak resmine ve alt bilgiye değmeyen ilk yer
## (Bölüm 1'de "başka bir son var" diyen ? kutusunun üstüne basılıyordu)
func _damga_yeri(en: float) -> Vector2:
	var font := ThemeDB.fallback_font
	var dolu: Array[Rect2] = [Rect2(0, 0, size.x, 76)]
	if strip != null:
		dolu.append(Rect2(24, 22, 66.0 * strip.get_width() / float(strip.get_height()), 66))
	for n in nodes:
		dolu.append(_node_rect(n))
	for e in edges:      # yol çizgilerinin de üstüne basılmasın
		var na := _find(e[0])
		var nb := _find(e[1])
		if na.is_empty() or nb.is_empty():
			continue
		var a := Vector2(_node_rect(na).get_center().x, _node_rect(na).end.y)
		var b := Vector2(_node_rect(nb).get_center().x, _node_rect(nb).position.y)
		var m := (a.y + b.y) * 0.5
		for q: Array in [[a, Vector2(a.x, m)], [Vector2(a.x, m), Vector2(b.x, m)], [Vector2(b.x, m), b]]:
			dolu.append(Rect2(q[0], Vector2.ZERO).expand(q[1]).grow(3.0))
	var fy := _alt_bas()
	for line in footer_lines:
		if line == "":
			continue
		var w := font.get_string_size(BolumSirasi.fill_number(line), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		dolu.append(Rect2(size.x * 0.5 - w * 0.5, fy - 18.0, w, 24))
		fy += 26.0
	var yari := Vector2(en * 0.5 + 6.0, 32.0 + en * 0.06)
	var yy := size.y - 66.0
	while yy > 130.0:
		for x: float in [size.x - en * 0.5 - 34.0, en * 0.5 + 34.0]:
			var r := Rect2(Vector2(x, yy) - yari, yari * 2.0)
			if not dolu.any(func(q: Rect2) -> bool: return q.intersects(r)):
				return Vector2(x, yy)
		yy -= 29.0
	return Vector2(size.x - en * 0.5 - 34.0, size.y - 66.0 - 116.0 * float(_sigmaz(en)))


## Alt bilgi satırları damganın sütununa kadar uzuyorsa damga bir kat yukarı çıkar
func _sigmaz(en: float) -> bool:
	var font := ThemeDB.fallback_font
	for line in footer_lines:
		if font.get_string_size(BolumSirasi.fill_number(line), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x * 0.5 > size.x * 0.5 - en - 50.0:
			return true
	return false


func _golge(boy: int) -> StyleBoxFlat:
	var g := G.kutu(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0), 7, 0)
	g.shadow_color = Color(0.2, 0.12, 0.04, 0.32)
	g.shadow_size = boy
	g.shadow_offset = Vector2(2, 3)
	return g


## Çizginin baştan p (0..1) kadarı
static func _kes(pts: PackedVector2Array, p: float) -> PackedVector2Array:
	var top := 0.0
	for i in pts.size() - 1:
		top += pts[i].distance_to(pts[i + 1])
	var kal := top * p
	var out := PackedVector2Array([pts[0]])
	for i in pts.size() - 1:
		var u := pts[i].distance_to(pts[i + 1])
		if kal <= u:
			out.append(pts[i].lerp(pts[i + 1], kal / maxf(u, 0.001)))
			break
		out.append(pts[i + 1])
		kal -= u
	return out

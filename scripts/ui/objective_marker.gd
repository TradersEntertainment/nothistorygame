class_name ObjectiveMarker
extends Control

## Hedef işaretçisi: hedefin ekrandaki yerinde altın bir baklava ve uzaklık ("12 m").
## Hedef ekranın dışında ya da arkadaysa kenara yapışır ve hedefi gösteren bir oka döner.
## Hedef: Node3D (yerinden izlenir) ya da Vector3. Yakına gelince kaybolur: kişide 4 m, eşya ve yerde 1,2 m (kendi anlar).
## Kurulum: Hud kendi içinde kurar (hud.marker); bölüm hud.set_objective(yazı, hedef) der, yeter.
## Ayar: hide_near (elle uzaklık; HIDE_NEAR kalırsa kendi seçer) · metre · uzak_yazi · set_choices([[hedef, ad], …])
## Yol: ObjectiveMarker.merdivenle(hedef) (merdiveni kendi bulur) · ObjectiveMarker.yol([kapı, dip, hedef]) (elle sıralı)
## Seçimli görevlerde (teklifler, iki yol) her seçenek kendi renginde ayrı bir işaret alır (`choices`): ekrandaysa renkli
## baklava ve adı, dışındaysa kenarda renkli ok; kenarda üst üste binenler yana kayar. Hepsi aynı anda görünür.

## Hedeften bu kadar uzaktaysa uzaklık yazısına "görev geride" eklenir
const FAR_HINT := 250.0
const GOLD := Color("ffd24a")
const EDGE := 46.0
const HIDE_NEAR := 4.0   # hedef bir kişiyken bu kadar yakında (m) işaret gizlenir: yüzüne binmesin
const NESNE_NEAR := 1.2  # hedef eşya, kapı, yer ise (4 m'den küçük odada işaret hiç görünmüyordu: 1, 3, 5, 12b, 17, 34o)
## Seçenek renkleri (altın ana hedefe ayrılmış): birbirinden ve altından ayırt edilir
const CHOICE_COLORS := [Color("4ad8ff"), Color("ff6ad5"), Color("7dff6a"), Color("ff9a3a"), Color("b48aff"), Color("ff5a5a"), Color("f2f2f2")]

static var cubuk := Rect2()          # Nihat'ın güç çubuğunun ekrandaki yeri (NihatPowers yazar; yoksa boş)
var target: Variant = null          # Node3D | Vector3 | Callable (-> Node3D/Vector3/null) | null
## Bu kadar yakında gizlenir (HIDE_NEAR: hedefin kişi olup olmadığına göre kendi seçer); bölüm elle verebilir (34o: kaçışan kalabalıkta hedef insanlar yakında da görünsün)
var hide_near := HIDE_NEAR
var height := 1.6                   # Node3D hedeflerde baklavanın yerden yüksekliği
var _screen := Vector2.ZERO
var _arrow := false
var _angle := 0.0
var _dist := 0.0
var _font: Font
## Seçenekler: [{"target": Node3D|Vector3|Callable, "label": String, "color": Color, "h": float}]
var choices: Array = []
var main_label := ""                # seçenekler varken altın ana hedefin adı (ör. "Otağ Kapısı")
var _items: Array = []              # bu karede çizilecekler: {screen, arrow, angle, dist, color, yazi (yazının saydamlığı), label}
var _zemin := StyleBoxFlat.new()    # seçenek adının koyu zemini


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_zemin.set_corner_radius_all(5)


## Yeni hedef verilince işaret büyükten yerine oturur ve bir halka yayılır: "şimdi oraya" göz ucuyla da görülür
var _yeni_t := 1.0
var _kat_yaz := false
var _kat_son := ""
var _nisanda := false      # görüş daraltılmış: tüfek, yay ya da makine gözde
var metre := true          # bölüm kapatabilir: ufuktaki yön işaretinde uzaklık yazmaz (2: zincir)
var uzak_yazi := true      # bölüm kapatabilir: top nişanında "görev geride" yazmaz (34o)


func set_target(t: Variant, h := 1.6) -> void:
	if t != null and not (typeof(t) == typeof(target) and t == target):
		_yeni_t = 0.0
		_kat_yaz = GameState.autotest
	target = t
	height = h
	queue_redraw()


## Seçenekleri ver: [[hedef, ad], ...] ya da [[hedef, ad, yükseklik], ...]; renkler sırayla. Boş dizi: seçenek yok.
## Döner: her seçeneğin rengi (HUD'daki açıklama satırı için).
func set_choices(list: Array) -> Array:
	choices.clear()
	var cols: Array = []
	for i in list.size():
		var it: Array = list[i]
		var c: Color = CHOICE_COLORS[i % CHOICE_COLORS.size()]
		# İşaretin üstünde kısa ad ("Kadri: Ziyafet" → "Kadri"); tamamı hedef kutusunun altındaki satırda
		var ad := str(it[1]).split(":")[0].strip_edges()
		if ad.contains("(") and not ad.contains(")"):      # "Yaralı Leon (E: omuzla)" → "Yaralı Leon"
			ad = ad.get_slice("(", 0).strip_edges()
		choices.append({"target": it[0], "label": ad, "ad": str(it[1]), "color": c, "h": float(it[2]) if it.size() > 2 else 1.6})
		cols.append(c)
	queue_redraw()
	return cols


## Hedefin dünyadaki yeri (mini harita ve büyük harita): Vector3 ya da null
func target_position() -> Variant:
	return _world_pos()


## Seçeneklerin dünyadaki yerleri ve renkleri (haritalar da aynı renkle işaretler): [[Vector3, Color], ...]
func choice_positions() -> Array:
	var out: Array = []
	if not GameState.settings.get("markers", true):
		return out
	for c: Dictionary in choices:
		var p = _pos_of(c["target"], c["h"])
		if p is Vector3:
			out.append([p, c["color"]])
	return out


func _world_pos() -> Variant:
	return _pos_of(target, height)


const KAT_ESIK := 3.0      # hedef bu kadar aşağıda/yukarıdaysa (m) işaretin yanında ▼/▲

## Hedef başka katta mı: -1 aşağıda, 1 yukarıda, 0 aynı kat. `goz`: bakanın göz yeri (hedefler de göz hizasına yakın verilir).
## Yokuşun ucundaki uzak hedef kat sayılmaz (eğim payı); gökteki hedefte (ay) de ok yok.
static func kat(goz: Vector3, hedef: Vector3) -> int:
	var dy := hedef.y - goz.y
	var flat := Vector2(hedef.x - goz.x, hedef.z - goz.z).length()
	if absf(dy) < maxf(KAT_ESIK, flat * 0.15) or _gokte(goz, hedef):
		return 0
	return 1 if dy > 0.0 else -1


static func _gokte(goz: Vector3, hedef: Vector3) -> bool:
	return hedef.y - goz.y > maxf(20.0, Vector2(hedef.x - goz.x, hedef.z - goz.z).length() * 0.466)      # 25 dereceden yukarıda


## Ana hedefin katı (mini harita): kat() ya da hedef yoksa 0
func hedef_kati() -> int:
	var p = _world_pos()
	var cam := get_viewport().get_camera_3d()
	return kat(cam.global_position, p) if p is Vector3 and cam else 0


## Hedefe giden yol: ara geçitler (merdiven başı, merdiven dibi, kapı) SIRAYLA, son öğe hedefin kendisi. İşaret oyuncunun
## daha geçmediği ilk geçidi gösterir. Kullanım: hud.set_objective(yazi, ObjectiveMarker.yol([bas, dip, kapi, hedef]))
## Öğeler Node3D | Vector3 | Callable; yerler hedefler gibi göz hizasında verilir. Bir geçit yanından geçince (YOL_YAKIN)
## geçilmiş sayılır. Oyuncu geri dönerse geçit yeniden gösterilir, başka yerden indiyse (düştü, atladı) kalanlar atlanır.
## Bir hedef için BİR KEZ çağrılır (her karede çağrılırsa ilerleme sıfırlanır ve halka baştan yayılır).
const YOL_YAKIN := 1.8
const YOL_KAT := 2.4

static func yol(noktalar: Array, yukseklik := 1.6) -> Callable:
	var d := {"i": 0}
	return func() -> Variant:
		var pts: Array = []
		for n in noktalar:
			pts.append(_pos_of(n, yukseklik))
		var hedef = pts.back() if not pts.is_empty() else null
		var tr := Engine.get_main_loop() as SceneTree
		var pl := tr.get_first_node_in_group("player") as Node3D if tr else null
		if hedef == null or pl == null or null in pts:
			return hedef
		d["i"] = _yol_sirasi(pts, int(d["i"]), pl.global_position + Vector3(0, 1.5, 0))
		return pts[d["i"]]


## Hedef merdivenle varılan başka bir kattaysa işaret önce merdivenin dibini (inerken başını) gösterir; tutununca ve o kata
## varınca hedefin kendisini. Merdiveni kendi bulur (Ladder, "ladder" grubu; inmek için `inilir` olmalı), bulamazsa düz hedeftir.
## Kullanım: hud.set_objective(yazi, ObjectiveMarker.merdivenle(hedef)). Yalnız GİDİLECEK hedefe: nişan alınana, fotoğrafı
## çekilene konmaz. (34o: çukurdaki oyuncuya işaret tahta duvarı gösteriyordu, merdiven öbür yandaydı)
const MERDIVEN_UZAK := 20.0      # bundan uzaktaki merdiven aranmaz (m, yatay)
const MERDIVEN_GOZ := 1.3        # işaret merdivenin dibinden (başından) bu kadar yukarıda durur

static func merdivenle(hedef: Variant, yukseklik := 1.6) -> Callable:
	return func() -> Variant:
		var h = _pos_of(hedef, yukseklik)
		var tr := Engine.get_main_loop() as SceneTree
		var pl := tr.get_first_node_in_group("player") as Player if tr else null
		if h == null or pl == null or pl.ladder != null:
			return h
		var l := merdiven_sec(pl.global_position, h, tr.get_nodes_in_group("ladder"))
		if l == null:
			return h
		return (l.global_position if h.y > pl.global_position.y else l.point_at(l.height)) + Vector3(0, MERDIVEN_GOZ, 0)


## `ayak` katından `hedef` (göz hizası) katına götüren en yakın merdiven; aynı kattaysa ya da öylesi yoksa null. Oraya tek merdivenle
## varılmıyorsa arka arkaya çıkılan merdivenlerin ilki (30o: surun dibinden sur yoluna, oradan kulenin tepesine)
static func merdiven_sec(ayak: Vector3, hedef: Vector3, merdivenler: Array, derinlik := 2) -> Ladder:
	var fark := hedef.y - (ayak.y + 1.5)
	if absf(fark) < YOL_KAT:
		return null
	var sec: Ladder = null
	var en := MERDIVEN_UZAK
	for n: Node in merdivenler:
		var l := n as Ladder
		if l == null or not l.is_visible_in_tree() or (fark < 0.0 and not l.inilir):
			continue
		var dip := l.global_position
		var bas := l.point_at(l.height)
		var bu := dip if fark > 0.0 else bas
		var obur := bas if fark > 0.0 else dip
		if absf(bu.y - ayak.y) > 1.5 or absf(obur.y - (hedef.y - 1.0)) > 2.0:
			continue
		var d := Vector2(bu.x - ayak.x, bu.z - ayak.z).length()
		if d < en:
			en = d
			sec = l
	if sec != null or derinlik <= 0:
		return sec
	for n: Node in merdivenler:
		var l := n as Ladder
		if l == null or not l.is_visible_in_tree() or (fark < 0.0 and not l.inilir):
			continue
		var dip := l.global_position
		var bas := l.point_at(l.height)
		var bu := dip if fark > 0.0 else bas
		var obur := bas if fark > 0.0 else dip
		if absf(bu.y - ayak.y) > 1.5 or (hedef.y - 1.0 - obur.y) * signf(fark) < YOL_KAT:      # hedefin katını aşan merdiven ara yol değildir
			continue
		var d := Vector2(bu.x - ayak.x, bu.z - ayak.z).length()
		if d < en and merdiven_sec(obur, hedef, merdivenler, derinlik - 1) != null:
			en = d
			sec = l
	return sec


static func _yol_sirasi(pts: Array, i: int, goz: Vector3) -> int:
	var son := pts.size() - 1
	var ayni := func(a: Vector3, b: Vector3) -> bool: return absf(a.y - b.y) < YOL_KAT
	# Geçilen (ya da ilerideki) geçidin yanında: sıradakine
	for j in range(son - 1, i - 1, -1):
		var p: Vector3 = pts[j]
		if Vector2(p.x - goz.x, p.z - goz.z).length() < YOL_YAKIN and ayni.call(p, goz):
			return j + 1
	# Hedefin katına başka yoldan varan: hedefe giden son kat değişimi geride kaldı
	if not ayni.call(pts[0], pts[son]) and ayni.call(goz, pts[son]):
		var k := son
		while k > 0 and ayni.call(pts[k - 1], pts[son]):
			k -= 1
		return maxi(i, mini(k + 1, son))
	# Geri dönen: üstünde olduğu parçanın katları arasında değil, ya da merdivenin başından uzaklaştı
	if i > 0:
		var a: Vector3 = pts[i - 1]
		var b: Vector3 = pts[i]
		var arada := goz.y > minf(a.y, b.y) - YOL_KAT and goz.y < maxf(a.y, b.y) + YOL_KAT
		var basta: bool = not ayni.call(a, b) and ayni.call(goz, a) and Vector2(a.x - goz.x, a.z - goz.z).length() > 4.0
		if not arada or basta:
			for j in i:
				if ayni.call(pts[j], goz):
					return j
	return i


static func _pos_of(target: Variant, height: float) -> Variant:
	# Silinmiş hedef düğüm: "is" sınaması bile hata verir (mini harita bunu _update'in null denetimi olmadan sorar)
	if typeof(target) == TYPE_OBJECT and not is_instance_valid(target):
		return null
	if target is Callable:
		# Değişen hedef (ör. en yakın kalan ipucu): her karede sorulur; Node3D, Vector3 ya da null döner
		var r = (target as Callable).call() if (target as Callable).is_valid() else null
		if typeof(r) == TYPE_OBJECT and not is_instance_valid(r):
			return null
		if r is Node3D:
			return (r as Node3D).global_position + Vector3(0, height, 0) if is_instance_valid(r) and (r as Node3D).is_inside_tree() else null
		return null if r is Vector3 and not (r as Vector3).is_finite() else r
	if target is Node3D:
		if not is_instance_valid(target) or not (target as Node3D).is_inside_tree():
			return null
		return (target as Node3D).global_position + Vector3(0, height, 0)
	if target is Vector3:      # Vector3.INF "yer yok" demek: sonsuz uzağa işaret ve harita noktası çiziliyordu (32o, 34o, 37o)
		return target if (target as Vector3).is_finite() else null
	return null


func _process(delta: float) -> void:
	var was := visible
	visible = _update()
	if visible:
		_yeni_t = minf(1.0, _yeni_t + delta / 0.7)
	if visible or was:
		queue_redraw()


func _update() -> bool:
	_items.clear()
	if not GameState.settings.get("markers", true) or (target == null and choices.is_empty()):
		return false
	var hud := get_parent() as Hud
	# Konuşma sırasında da gizli: işaret konuşanın yüzüne binmesin. Ayak üstü sözlerde (bark) oyuncu yürürken görünür kalır:
	# görev sırasında sık sık söz söylenen yerlerde (34o kalabalığı) işaret durmadan kaybolup beliriyordu.
	if hud and ((hud.cinematic and not hud.marker_in_cinematic) or hud.is_faded() or (hud.is_talking() and _in_dialogue(hud))):
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	_nisanda = cam.fov < float(GameState.settings.get("fov", 72.0)) * 0.93
	var main := _item(cam, _world_pos(), GOLD, main_label if not choices.is_empty() else "")
	if main:
		_items.append(main)
		_screen = main["screen"]
		_arrow = main["arrow"]
		_angle = main["angle"]
		_dist = main["dist"]
		if _kat_yaz and int(main["kat"]) != 0 and (hud == null or hud._hedef_ham != _kat_son):      # sınama günlüğü: hangi hedef başka katta duruyor (yol() gerekir mi?)
			_kat_yaz = false
			_kat_son = hud._hedef_ham if hud else ""
			print("KATLI HEDEF %s kat=%d uzaklik=%.0f yer=%s ara=%s" % [hud._hedef_ham if hud else "", main["kat"], _dist, (_world_pos() as Vector3).snappedf(0.1), target is Callable])
	for c: Dictionary in choices:
		var it := _item(cam, _pos_of(c["target"], c["h"]), c["color"], c["label"])
		if it:
			_items.append(it)
	_spread()
	if hud:
		_kutulardan_kac(hud)
		_sozden_kac(hud)
	_kenar_diz(hud)
	if hud and hud.is_choosing():
		_secimden_kac(hud)
	return not _items.is_empty()


## Seçim kutusu açıkken (telsiz çağrısı yürürken de gelir) kutunun altına giren işaret çizilmez: adları düğme yazılarının altından görünüyordu
func _secimden_kac(hud: Hud) -> void:
	var z := hud._choice_box.get_global_rect().grow(20.0)
	_items = _items.filter(func(it: Dictionary) -> bool:
		var s: Vector2 = it["screen"]
		var en := _en(it)
		var r := Rect2(s.x - en * 0.5, s.y - 42.0, en, 84.0)
		if it["arrow"]:      # yazı okun iç yanında
			var ic: Vector2 = Vector2(0, it["dik"]) if it.has("dik") else -Vector2.from_angle(it["angle"])
			r = Rect2(s + ic * (26.0 + absf(ic.x) * en * 0.5) - Vector2(en * 0.5, 16.0), Vector2(en, 32.0)).expand(s)
		return not z.intersects(r))


## Konuşma oyuncuyu donduruyorsa işaret gizlenir (konuşanın yüzüne binmesin). Oyuncu serbestken akan konuşmada
## (say_chain: çanta, ipucu tarama, asansöre yürüme) görünür kalır: eskiden replik açıkken de gizleniyordu, oyuncu
## yürüyebildiği hâlde 17-24 sn boyunca nereye gideceğini göremiyordu (ilk 15 dakika incelemesi, v0.99.108).
func _in_dialogue(_hud: Hud) -> bool:
	var p := get_tree().get_first_node_in_group("player") as Player
	return p == null or p.frozen


## Bu hedefte işaret kaç metrede gizlenir. Hedefin yerinde duran biri var mı diye saniyede iki kez bakılır
var _kisi_mi := {}                  # yer (yarım metreye yuvarlı) -> [ne zamana dek geçerli, orada biri var mı]
func _gizlenme(pos: Vector3) -> float:
	if hide_near != HIDE_NEAR:
		return hide_near
	return HIDE_NEAR if _kiside(pos) else NESNE_NEAR


func _kiside(pos: Vector3) -> bool:
	var ad := pos.snappedf(0.5)
	var k: Array = _kisi_mi.get(ad, [-1, false])
	if Time.get_ticks_msec() > int(k[0]):
		if _kisi_mi.size() > 24:
			_kisi_mi.clear()
		k = [Time.get_ticks_msec() + 500, false]
		for g: String in ["persons", "soldiers"]:
			for n: Node in get_tree().get_nodes_in_group(g):
				var d := n as Node3D
				if d != null and d.is_visible_in_tree() and Vector2(d.global_position.x - pos.x, d.global_position.z - pos.z).length() < 0.8 and absf(pos.y - d.global_position.y - 1.2) < 1.6:
					k[1] = true
					break
		_kisi_mi[ad] = k
	return k[1]


## Bir hedefin ekrandaki yeri; ekranın dışındaysa (ya da arkadaysa) kenardaki ok yeri
func _item(cam: Camera3D, p: Variant, col: Color, label: String) -> Dictionary:
	if p == null:
		return {}
	var pos: Vector3 = p
	var flat := Vector2(pos.x - cam.global_position.x, pos.z - cam.global_position.z).length()
	var sinir := _gizlenme(pos)
	if flat < sinir:
		return {}
	var size := get_viewport_rect().size
	var center := size / 2.0
	var behind := cam.is_position_behind(pos)
	var sp := cam.unproject_position(pos)
	if behind:
		sp = center - (sp - center) * 1000.0
	var inner := Rect2(Vector2(EDGE, EDGE), size - Vector2(EDGE, EDGE) * 2.0)
	var arrow := behind or not inner.has_point(sp)
	var ang := 0.0
	if arrow:
		var d := sp - center
		if d.length() < 1.0:
			d = Vector2(0, 1)
		# Kenardaki kesişim noktası
		var k := minf(absf((inner.size.x / 2.0) / d.x) if d.x != 0.0 else INF,
			absf((inner.size.y / 2.0) / d.y) if d.y != 0.0 else INF)
		sp = center + d * k
		ang = d.angle()
	# Yaklaşınca birden kaybolmaz, son iki metrede solar; tam nişangâhın üstündeyse bakılan şeyi örtmez
	var a := clampf((flat - sinir) / 2.0, 0.15, 1.0)
	var yazi := a      # yazı nişangâhta bu kadar sönmez: ufuktaki "130 m" okunmuyordu (2)
	if not arrow:
		var orta := clampf((sp.distance_to(center) - 24.0) / 90.0, 0.0, 1.0)
		a *= lerpf(0.45, 1.0, orta)
		yazi *= lerpf(0.85, 1.0, orta)
	return {"screen": sp, "arrow": arrow, "angle": ang, "dist": cam.global_position.distance_to(pos), "color": Color(col, col.a * a), "yazi": yazi, "label": label, "ana": col == GOLD, "pos": pos,
		"kat": kat(cam.global_position, pos), "gok": _gokte(cam.global_position, pos)}      # gökteki hedef (ay, kuyruklu yıldız)


## Kenardaki ok mini haritanın ve hedef kutusunun altında kalmaz: haritanın soluna, kutunun altına (üst kenardaysa sağına)
func _kutulardan_kac(hud: Hud) -> void:
	for it: Dictionary in _items:
		if not it["arrow"]:
			continue
		var s: Vector2 = it["screen"]
		if hud.minimap and hud.minimap.visible:
			var m := Rect2(hud.minimap.position, hud.minimap.size).grow(26.0)
			if m.has_point(s):
				s.x = m.position.x - 6.0
		if hud._signal_box and hud._signal_box.visible:      # haritanın üstündeki "TELSİZ" yazısı
			var t := hud._signal_box.get_global_rect().grow(14.0)
			if t.has_point(s):
				s.x = t.position.x - 6.0
		if s.y <= EDGE + 1.0 and hud._held_label and hud._held_label.visible and hud._held_label.text != "" and hud._held_label.self_modulate.a > 0.05:      # üst kenarda "Elde: …" satırı okun uzaklık yazısının üstüne biniyordu
			var e := hud._held_label.get_global_rect()
			if s.x > e.position.x - 60.0 and s.x < e.end.x + 20.0:
				s.y = e.end.y + 14.0
		if hud._objective_box and hud._objective_box.visible:
			var k := Rect2(hud._objective_box.position, hud._objective_box.size).grow(26.0)
			if k.has_point(s):
				if s.y <= EDGE + 1.0:
					s.x = k.end.x
				else:
					s.y = k.end.y
		if hud._sub_box and hud._sub_box.visible:      # yürürken akan sözde kutunun üstüne çıkar
			var z := hud._sub_box.get_global_rect().grow(22.0)
			if z.has_point(s):
				s.y = z.position.y - 10.0
		it["screen"] = s
		if it["ana"]:
			_screen = s


## Yürürken akan sözde: işareti altyazı kutusunun altında kalan hedef (yerdeki ipucu) kutunun üstünde aşağı bakan oka döner; yalnız
## adı kutuya giren işaretin adı yukarı geçer. Kutunun üstüne toplananlar üst üste değil, yukarı doğru dizilir. Adı kişinin yüzüne
## binmesin diye kişideki işaretin yazısı da üsttedir (3 garajı: "Leblebi ka", "Fes izi" ile "Koli bandı" birbirinin üstünde)
func _sozden_kac(hud: Hud) -> void:
	for it: Dictionary in _items:
		if not it["arrow"] and it["label"] != "" and _kiside(it["pos"]):
			it["ust"] = true
	if hud._sub_box == null or not hud._sub_box.visible:
		return
	var z := hud._sub_box.get_global_rect().grow(8.0)
	var ust := z.position.y - 14.0
	var konan: Array[Rect2] = []
	for it: Dictionary in _items:
		var s: Vector2 = it["screen"]
		var en := _en(it)
		if not it["arrow"]:
			if z.grow(10.0).has_point(s):
				it["arrow"] = true
				it["angle"] = PI * 0.5
				s.y = ust
			elif not it.get("ust", false) and z.intersects(Rect2(s.x - en * 0.5, s.y + 14.0, en, 28.0)):
				it["ust"] = true
		if it["arrow"] and absf(s.y - ust) < 30.0 and s.x > z.position.x - en * 0.5 and s.x < z.end.x + en * 0.5:
			var r := Rect2(s.x - en * 0.5, s.y - 48.0, en, 60.0)
			for _k in 6:
				var bos := true
				for q in konan:
					if q.intersects(r):
						r.position.y = q.position.y - r.size.y - 2.0
						bos = false
				if bos:
					break
			konan.append(r)
			s.y = r.position.y + 48.0
		it["screen"] = s
		if it["ana"]:
			_screen = s


## İşaretin ekranda kapladığı en: yazısı (kenar okunda okla birlikte)
func _en(it: Dictionary) -> float:
	var t := "%d m" % int(round(float(it["dist"])))
	if it["label"] != "":
		t = str(it["label"]) if it.get("gok", false) else "%s · %s" % [it["label"], t]
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if it["label"] == "" else 16).x
	return maxf(60.0, w + (22.0 if int(it.get("kat", 0)) != 0 else 0.0) + (OK_PAY if it["arrow"] else 0.0))


## Kenarda (ya da ekranda) üst üste binen işaretler (yazılarıyla birlikte) kayar: her renk ayrı okunsun. Ekranda ve
## yan kenarlarda alt alta, üst/alt kenarda yan yana.
func _spread() -> void:
	var size := get_viewport_rect().size
	for i in _items.size():
		for _pass in 8:
			var moved := false
			for j in i:
				var a: Vector2 = _items[i]["screen"]
				var b: Vector2 = _items[j]["screen"]
				var en := (_en(_items[i]) + _en(_items[j])) * 0.5 + 14.0      # yazıların kendi eni (uzun adlı iki işaret üst üste okunmuyordu)
				if absf(a.x - b.x) < en and absf(a.y - b.y) < 48.0:
					var top_edge: bool = _items[i]["arrow"] and (a.y <= EDGE + 1.0 or a.y >= size.y - EDGE - 1.0)
					if top_edge and _items[j]["arrow"]:
						continue      # üst/alt kenardaki oklar: _kenar_diz
					var step := Vector2(en + 10.0, 0) if top_edge else Vector2(0, 52)
					if (a - b).dot(step) < 0.0:
						step = -step
					a = b + step
					a.x = clampf(a.x, EDGE, size.x - EDGE)
					a.y = clampf(a.y, EDGE, size.y - EDGE)
					_items[i]["screen"] = a
					moved = true
			if not moved:
				break


## Üst ve alt kenardaki oklar soldan sağa, yazıları değmeyecek arayla dizilir; tek sıraya sığmazsa biri aşağı biri yukarı iki
## sıra olur. (İkişer ikişer itmek dört hedefte iki komşu arasında gidip geliyordu, yazılar üst üste kalıyordu.)
const SIRA_PAY := 14.0
const YAZI_PAY := 12.0      # yazının ekranın kenarına ve küçük haritaya uzaklığı
const OK_PAY := 52.0        # _en: okun kendi payı
const SIRA_BOY := 52.0

func _kenar_diz(hud: Hud) -> void:
	var size := get_viewport_rect().size
	for alt: bool in [false, true]:
		var kenar := size.y - EDGE if alt else EDGE
		var l: Array = _items.filter(func(it: Dictionary) -> bool: return it["arrow"] and absf((it["screen"] as Vector2).y - kenar) < 30.0)
		if l.size() < 2:
			continue
		for it: Dictionary in l:
			it["dik"] = -1.0 if alt else 1.0      # yazı okun tam üstünde (altında): çapraz kayarsa komşusuna değer
		l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["screen"] as Vector2).x < (b["screen"] as Vector2).x)
		var sag := size.x - YAZI_PAY
		if alt and hud and hud.minimap and hud.minimap.visible:
			sag = minf(sag, hud.minimap.position.x - YAZI_PAY)
		if _sirala(l, YAZI_PAY, sag):
			continue
		for k in 2:
			var s: Array = []
			for i in range(k, l.size(), 2):
				s.append(l[i])
				if k == 1:
					l[i]["screen"] = (l[i]["screen"] as Vector2) + Vector2(0, -SIRA_BOY if alt else SIRA_BOY)
			_sirala(s, YAZI_PAY, sag)
	for it: Dictionary in _items:
		if it["ana"]:
			_screen = it["screen"]


## Soldan sağa dizili işaretleri yerlerinden en az kaydırarak ayırır; sığmazsa false (en iyi dizilişle).
## sol, sag: YAZILARIN sınırı (ok yazısının ortasında: yazının yarısı kadar içeride durur, yoksa küçük haritanın altına giriyordu)
func _sirala(l: Array, sol: float, sag: float) -> bool:
	if l.is_empty():
		return true
	var yari := func(it: Dictionary) -> float: return maxf((_en(it) - OK_PAY) * 0.5, EDGE - YAZI_PAY)
	sol += yari.call(l[0])
	sag -= yari.call(l[-1])
	var x: Array = l.map(func(it: Dictionary) -> float: return clampf((it["screen"] as Vector2).x, sol, sag))
	var ara := func(i: int) -> float: return (_en(l[i]) + _en(l[i - 1])) * 0.5 + SIRA_PAY
	for i in range(1, l.size()):
		x[i] = maxf(x[i], x[i - 1] + ara.call(i))
	x[-1] = minf(x[-1], sag)
	for i in range(l.size() - 1, 0, -1):
		x[i - 1] = minf(x[i - 1], x[i] - ara.call(i))
	for i in l.size():
		l[i]["screen"] = Vector2(maxf(x[i], sol), (l[i]["screen"] as Vector2).y)
	return x[0] >= sol


func _draw() -> void:
	if not visible:
		return
	for it: Dictionary in _items:
		_draw_item(it)


func _draw_item(it: Dictionary) -> void:
	var c: Color = it["color"]
	var sc: Vector2 = it["screen"]
	var ang: float = it["angle"]
	var shadow := Color(0, 0, 0, 0.55 * c.a)
	var bk := 1.0
	if it.get("ana", false) and _yeni_t < 1.0:
		bk = 1.0 + 0.9 * pow(1.0 - _yeni_t, 3.0)
		draw_arc(sc, lerpf(14.0, 58.0, 1.0 - pow(1.0 - _yeni_t, 2.0)), 0, TAU, 40, Color(c, c.a * (1.0 - _yeni_t) * 0.8), 3.0, true)
	if it["arrow"]:
		var pts := PackedVector2Array([Vector2(16, 0), Vector2(-9, -11), Vector2(-4, 0), Vector2(-9, 11)])
		var big := Transform2D(ang, Vector2(1.3, 1.3) * bk, 0.0, sc)
		draw_colored_polygon(big * pts, shadow)
		draw_colored_polygon(big * PackedVector2Array([Vector2(14, 0), Vector2(-8, -9), Vector2(-3, 0), Vector2(-8, 9)]), c)
	else:
		var r := 13.0 * bk
		var dia := PackedVector2Array([sc + Vector2(0, -r), sc + Vector2(r * 0.72, 0), sc + Vector2(0, r), sc + Vector2(-r * 0.72, 0)])
		var big := PackedVector2Array()
		for q in dia:
			big.append(sc + (q - sc) * 1.35)
		draw_colored_polygon(big, shadow)
		draw_colored_polygon(dia, c)
	var dist: float = it["dist"]
	var txt := "%d m" % int(round(dist))
	if it.get("gok", false) or not metre:      # aya yürünmez: uzaklık ve "görev geride" yazmaz, yalnız işaret (ve varsa adı)
		txt = it["label"]
		if txt == "":
			return
	elif it["label"] != "":
		txt = "%s · %s" % [it["label"], txt]
	# Her yer yürünür: görevden çok uzaklaşan oyuncuya yön hatırlatması (ceza yok)
	# Hedef kadrajdaysa yazılmaz: oyuncu zaten ona bakıyor, uzun yazı nişangâhın üstüne biniyordu (34o: 382 m'deki direk)
	elif uzak_yazi and it["arrow"] and dist > FAR_HINT and not GameState.yol_gd().yolda():      # yolda zaten uzağa gidiliyor
		txt += "  · " + tr("UI_MARKER_FAR")
	# Nişan alırken (makine kalkık, tüfek ya da yay gözde) işaretin üstüne bakılıyorsa yazı da çekilir
	if not it["arrow"] and _nisanda and sc.distance_to(get_viewport_rect().size * 0.5) < 90.0:
		return
	var fs := 18 if it["label"] == "" else 16
	var yazi_w := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var kt: int = it.get("kat", 0)
	var w := yazi_w + (22.0 if kt != 0 else 0.0)      # başka kattaki hedefte yazının yanında ▼/▲ ("29 m ▼")
	var tp := sc + Vector2(-w / 2.0, -24.0 if it.get("ust", false) else 36.0)
	if it["arrow"]:
		# Yazı oka binmesin: içeri doğru, yazının o yöndeki yarı boyu kadar açılır (yan kenarda "28 m" okun üstündeydi)
		var ic: Vector2 = Vector2(0, it["dik"]) if it.has("dik") else -Vector2.from_angle(ang)
		tp = sc + ic * (26.0 + absf(ic.x) * w * 0.5 + absf(ic.y) * fs * 0.5) + Vector2(-w / 2.0, fs * 0.36)
	# Yazı ekranın kenarında kesilmesin (kenara yapışan okta uzun "görev geride" ipucu)
	var vw := get_viewport_rect().size.x
	tp.x = clampf(tp.x, 12.0, vw - w - 12.0)
	# Nihat'ın güç çubuğunun üstüne yazılmaz: ad çubuğun üstüne çıkar (3 garaj: "Koli bandı" okunmuyordu)
	if cubuk.has_area() and cubuk.intersects(Rect2(tp.x, tp.y - fs, w, fs + 4.0)):
		tp.y = cubuk.position.y - 8.0
	var ya: float = it.get("yazi", c.a)
	var adli: bool = it["label"] != ""
	var yc := Color(c.lightened(0.6 if adli else 0.25), ya)
	if adli:      # seçeneğin adı yarı saydam koyu zeminde: renkli yazı kumsalın ve kişilerin üstünde okunmuyordu (2: "Zincire yüz")
		_zemin.bg_color = Color(0.07, 0.06, 0.05, 0.62 * ya)
		draw_style_box(_zemin, Rect2(tp.x - 8.0, tp.y - fs - 2.0, w + 16.0, fs + 10.0))
	draw_string_outline(_font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 2 if adli else 5, Color(0, 0, 0, (0.6 if adli else 0.85) * ya))
	draw_string(_font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, yc)
	if kt != 0:
		kat_oku(self, tp + Vector2(yazi_w + 14.0, -fs * 0.36), kt, 8.0, yc, Color(0, 0, 0, 0.75 * ya))


## Küçük dolu üçgen: kt 1 yukarı, -1 aşağı (yazı tipinde ▲▼ olmayabilir, çizilir)
static func kat_oku(ci: CanvasItem, at: Vector2, kt: int, r: float, c: Color, golge: Color) -> void:
	var s := float(kt)
	for g: Array in [[r + 3.0, golge], [r, c]]:
		var q: float = g[0]
		ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -q * s), at + Vector2(q * 0.86, q * 0.6 * s), at + Vector2(-q * 0.86, q * 0.6 * s)]), g[1])


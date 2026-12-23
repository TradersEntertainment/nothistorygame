extends RefCounted
## v2 Haliç suru: Sarayburnu'ndan Ayvansaray'a bütün dilimler, köşe kuleleri, iki kuleli kapılar ve rıhtım P16 taşıyla giydirilir.
## Ölçü eski kurucunun kendisinden okunur (IstMarmaraSur, IstHalicSur, IstHalicKapi): çarpışma, yürüme yolu ve kapı ağızları aynı kalır.
## Eski çizim layers = 0; sur ve kule merdivenleri, istifler ve bayraklar eskisi gibi durur.
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const SEMT := "Haliç suru"
const PARCA := Sur.PARCA
## Kapı yüzü, geçidin gerçek (e, n) yerine göre (GOREV_S2 kapı tablosu); 260 m'den uzakta "tek"
const KAPI := [[-2592.0, 2581.0, "uclu"], [-769.0, 949.0, "mermer"]]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var se := IstSehir.active
	var s := Sur.new(1453)
	var uzak := {}
	for it: Dictionary in se.items:
		var id := String(it["id"])
		var hat := String(it.get("hat", "")) == "halic_suru"
		if not hat and not id in ["halic_petrion", "halic_fener"]:
			continue
		var xf := Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
		if id.begins_with("kose_"):
			_kose(s, it, xf)
		elif id.begins_with("kdolgu_"):
			_dolgu(s, it)
		elif not hat:
			_kapi(s, xf, id)
		elif bool(it.get("mk", false)):
			_kosu(s, xf, float(it["len"]))
		else:
			_modul(s, xf)
		if hat:
			uzak[Vector2i(floori(it["pos"].x / IstSehir.HAT_CELL), floori(it["pos"].z / IstSehir.HAT_CELL))] = true
			_izle(it["holder"])
		else:
			Kur.gizle(id)
	Kur.diz(ebeveyn, s.dizim)
	# en kaba kademe her uzaklıkta durur: 160 m'lik eski uzak sur ağının (HatUzak) yerini tutar
	for c in ebeveyn.get_children():
		if c is GeometryInstance3D and (c as GeometryInstance3D).visibility_range_end > 300.0:
			(c as GeometryInstance3D).visibility_range_end = 0.0
	var karisik := {}
	for it: Dictionary in se.hat_items:
		if String(it.get("hat", "")) != "halic_suru":
			karisik[Vector2i(floori(it["pos"].x / IstSehir.HAT_CELL), floori(it["pos"].z / IstSehir.HAT_CELL))] = true
	for c in se.get_children():
		if c is MeshInstance3D and is_equal_approx((c as MeshInstance3D).visibility_range_begin, IstSehir.HAT_BEGIN):
			var h := Vector2i(floori(c.position.x / IstSehir.HAT_CELL), floori(c.position.z / IstSehir.HAT_CELL))
			if uzak.has(h) and not karisik.has(h):
				Kur.cizimi_kapat(c)
	print("S2SUR modul=%d dugum=%d" % [s.dizim.size(), ebeveyn.get_child_count()])


# ---------------------------------------------------------------- eski çizim

## Dilimin kademeleri akışla (yakın kademe pencere pencere) kurulur: her yeni düğümün eski sur çizimi kapanır
static func _izle(n: Node) -> void:
	if n is VisualInstance3D:
		var p := n.get_parent()
		if not (p is StaticBody3D and not p.has_meta("wall")):           # merdiven, istif: katı ve görünen gövde, kalır
			(n as VisualInstance3D).layers = 0
	if n is MeshInstance3D or n is StaticBody3D and n.has_meta("wall"):
		return
	if not n.child_entered_tree.is_connected(_izle):
		n.child_entered_tree.connect(_izle)
	for c in n.get_children():
		_izle(c)


# ---------------------------------------------------------------- parçalar

## Geçidin iki yüzü ve içi. cer: geçidin ortası, dip; +z deniz. en × boy: çarpışma ağzı; T: sur kalınlığı
static func _gecit(s: Sur, cer: Transform3D, T: float, en: float, tur: String) -> void:
	var o := en / 3.4
	var g := IstGeo.real(cer.origin.x, cer.origin.z)
	var ad := tur
	for k: Array in KAPI:
		if g.distance_to(Vector2(k[0], k[1])) < 260.0 and en > 2.9:
			ad = k[2]
	s.koy("kiyi_kapi_" + ad, Sur.olcekli(Sur.yer(cer, 0, 0, T * 0.5), Vector3(o, 1, 1)), 0.5)
	s.koy("kiyi_kapi_tek", Sur.olcekli(Sur.yer(cer, 0, 0, -T * 0.5, 180.0), Vector3(o, 1, 1)), 0.5)
	s.koy("kiyi_gecit", Sur.olcekli(Sur.yer(cer, 0, 0, T * 0.5), Vector3(o, 1, T / 7.0)), 0.5)
	for x: float in [-1.64, 1.64]:
		s.koy("kiyi_kanat", Sur.olcekli(Sur.yer(cer, x * o, 0.0, T * 0.5 - 0.72, 90.0), Vector3(1, 1, 1)), 0.5)


static func _yari(tur: String, en: float) -> float:
	return (5.35 if tur == "uclu" else 2.65) * en / 3.4


## Dilim boyunca zemin (dünya): temelin inmesi gereken derinlik (yerel, ≤ 0)
static func _alt(cer: Transform3D, en: float) -> float:
	var y := INF
	for k in 5:
		var p := cer * Vector3(en * (k / 4.0 - 0.5), 0, 0.6)
		y = minf(y, IstGeo.h(p.x, p.z))
	return clampf(y - cer.origin.y, -3.0, 0.0)


## Zemin yüzün dibinden bu kadar alçaksa araya temel sırası girer; yosunlu dip taşı o zaman temelin kendisidir
const TEMEL := -0.25

static func _dipli(cer: Transform3D, en: float) -> bool:
	return _alt(cer, en) >= TEMEL


## Yüzün temel sırası (zemin alçalan yerde) ve su çizgisinde midye bandı
static func _temel(s: Sur, cer: Transform3D, en: float) -> void:
	var a := _alt(cer, en)
	if a < TEMEL:
		s.yuz(cer * Transform3D(Basis.IDENTITY, Vector3(0, a - 0.15, 0)), en, 0.15 - a)
	else:
		s.etek(cer, en, 0.0)
	var p := cer * Vector3(0, 0, 1.0)
	if IstGeo.su(p.x, p.z):
		var n := maxi(1, roundi(en / 6.0))
		for i in n:
			s.koy("kiyi_midye60", Sur.olcekli(Sur.yer(cer, -en * 0.5 + (i + 0.5) * en / n, -cer.origin.y, 0.02), Vector3(en / n / 6.0, 1, 1)))


## Parametreli deniz suru dilimi (IstMarmaraSur.build_run): deniz +z
static func _kosu(s: Sur, xf: Transform3D, L: float) -> void:
	var d := IstMarmaraSur.dims(1.0)
	var H: float = d["H"]
	var T: float = d["T"]
	var TW: float = d["TW"]
	var P: float = d["PROJ"]
	var xs := IstMarmaraSur.tower_xs(L, 1.0)
	var kapi := IstMarmaraSur.gate_xs(L, 1.0, {})
	var st := IstMarmaraSur.stair_pos(L, 1.0)
	var agiz := Vector2(float(st["x_top"]) - 3.0 * IstMarmaraSur.RUN - 0.8, float(st["x_top"]))
	var kenar: Array = [-L * 0.5]
	for x: float in xs:
		kenar.append_array([x - TW * 0.5, x + TW * 0.5])
		var on := xf * Transform3D(Basis.IDENTITY, Vector3(x, 0, T * 0.5 + P))
		s.kule(xf * Transform3D(Basis.IDENTITY, Vector3(x, 0, P * 0.5)), TW, T + P, d["TH"], {"silme": H - 0.1, "dip": _dipli(on, TW)})
		_temel(s, on, TW)
	kenar.append(L * 0.5)
	for gx: float in kapi:
		_gecit(s, xf * Transform3D(Basis.IDENTITY, Vector3(gx, 0, 0)), T, IstMarmaraSur.GATE_W, "tek")
	_perde(s, xf, kenar, kapi, H, T, agiz, IstMarmaraSur.GATE_W, d["NST"] * 0.5)


## Kuleler arası perde: iki yüz, yürüme yolu, deniz dişleri, şehir korkuluğu (merdiven ağzı ve kule basamakları açık)
static func _perde(s: Sur, xf: Transform3D, kenar: Array, kapi: Array, H: float, T: float, agiz: Vector2, kw: float, basamak: float) -> void:
	for i in range(0, kenar.size(), 2):
		var a: float = kenar[i]
		var b: float = kenar[i + 1]
		var en := b - a
		if en < 0.4:
			continue
		var m := (a + b) * 0.5
		var on := xf * Transform3D(Basis.IDENTITY, Vector3(m, 0, T * 0.5))
		var arka := Sur.yer(xf, m, 0, -T * 0.5, 180.0)
		var bo: Array = []
		var ba: Array = []
		for gx: float in kapi:
			if gx > a and gx < b:
				var y := _yari("tek", kw)
				bo.append([gx - m - y, gx - m + y, 0.0, 6.0])
				ba.append([m - gx - y, m - gx + y, 0.0, 6.0])
		s.yuz(on, en, H, {"bosluk": bo, "dip": not bo.is_empty() or _dipli(on, en)})
		s.yuz(arka, en, H, {"bosluk": ba})
		if bo.is_empty():
			_temel(s, on, en)
			s.etek(arka, en, 0.0)
		s.silme(on, en, H - 0.1)
		s.ust(on, en, H, T)
		s.dis(on, en, H)
		# şehir korkuluğu: kule basamaklarının ve merdiven ağzının dışında kalan parçalar
		var p: Array = [[a + (basamak if i > 0 else 0.0), b - (basamak if i + 2 < kenar.size() else 0.0)]]
		var q: Array = []
		for v: Array in p:
			if agiz.y > v[0] and agiz.x < v[1]:
				q.append([v[0], agiz.x])
				q.append([agiz.y, v[1]])
			else:
				q.append(v)
		for v: Array in q:
			if float(v[1]) - float(v[0]) > 0.8:
				s.dis(Sur.yer(xf, (v[0] + v[1]) * 0.5, 0, -T * 0.5, 180.0), float(v[1]) - float(v[0]), H, 0.5)


## Haliç modülü (IstHalicSur): deniz −z; burada 180° çevrilir. İki kapı, dört kule, rıhtım
static func _modul(s: Sur, xf0: Transform3D) -> void:
	var xf := Sur.yer(xf0, 0, 0, 0, 180.0)
	var d := IstHalicSur.dims(1.0)
	var L: float = d["L"]
	var H: float = d["H"]
	var T: float = d["T"]
	var kenar: Array = [-L * 0.5]
	for x: float in IstHalicSur.tower_xs(L):                       # simetrik dizi: x → −x aynı kümeyi verir
		kenar.append_array([x - float(d["TW"]) * 0.5, x + float(d["TW"]) * 0.5])
		s.kule(xf * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), d["TW"], d["TD"], H + float(d["TH"]), {"silme": H - 0.1})
	kenar.append(L * 0.5)
	_gecit(s, xf, T, 3.0, "tek")
	_gecit(s, xf * Transform3D(Basis.IDENTITY, Vector3(L * 0.29, 0, 0)), T, 2.4, "tek")
	_perde(s, xf, kenar, [0.0, L * 0.29], H, T, Vector2(-L * 0.29 - 1.0, -L * 0.29 + 1.0), 3.0, 0.0)
	_rihtim(s, Sur.yer(xf, 0, IstHalicSur.QUAY_Y - 0.4, T * 0.5 + IstHalicSur.QUAY_W), L + 8.0)


## Rıhtım: cer ön kenarın ortası, +z deniz; üst yüz y 0,4 (parçanın kendi kotu)
static func _rihtim(s: Sur, cer: Transform3D, en: float) -> void:
	var n := maxi(1, roundi(en / 6.0))
	for i in n:
		var x := -en * 0.5 + (i + 0.5) * en / n
		s.koy("kiyi_rihtim60_" + ["a", "b", "c", "d"][s.r.randi() % 4], Sur.olcekli(Sur.yer(cer, x, 0, 0), Vector3(en / n / 6.0, 1, 1)))
		s.koy("kiyi_midye60", Sur.olcekli(Sur.yer(cer, x, -cer.origin.y, 0.02), Vector3(en / n / 6.0, 1, 1)))
		if i % 2 == 0:
			s.koy("kiyi_baba_" + ("a" if i % 4 == 0 else "b"), Sur.yer(cer, x + 1.1, 0.4, -0.45, s.r.randf_range(-20, 20)))
		else:
			s.koy("kiyi_halka", Sur.yer(cer, x, 0.1, 0.0))


## Petrion ve Fener kapısı (IstHalicKapi): 17,4 × 7 × 12 kütle, 12 m'lik iki sur kolu; deniz −z
static func _kapi(s: Sur, xf0: Transform3D, id: String) -> void:
	var xf := Sur.yer(xf0, 0, 0, 0, 180.0)
	var d := IstHalicKapi.dims(1.0)
	var W := 3.4 + 2.0 * float(d["TW"])
	var D: float = d["TD"]
	var H: float = d["H"]
	s.kule(xf, W, D, H, {"silme": 8.9, "bosluk": {"on": [[-2.65, 2.65, 0.0, 6.0]], "arka": [[-2.65, 2.65, 0.0, 6.0]]}})
	_gecit(s, xf, D, 3.4, "tek")
	for y: float in [-1.0, 1.0]:
		var c := xf * Transform3D(Basis.IDENTITY, Vector3(y * (W * 0.5 + 6.0), 0, 0))
		_perde(s, c, [-6.0, 6.0], [], d["wall_H"], 2.8, Vector2(99, 99), 3.4, 0.0)
	if id == "halic_fener":
		s.koy("kiyi_fener_basi", Sur.yer(xf, W * 0.25, H, 0), 0.5)


## Köşe kulesi (IstSurKule.kose): sekizgen, sz × sz, tepesi yürüme yolu hizasında; yürüme yönlerinde korkuluk açık
static func _kose(s: Sur, it: Dictionary, xf: Transform3D) -> void:
	var sz := 8.4 if bool(it.get("mk", true)) else 8.0
	sz = float(it["r"])
	var walk := float(it["walk"]) - float(it["pos"].y)
	var h := sz * 0.5 + 0.12
	var c := sz * 0.29
	var pl := IstSehir._sade(IstGeo.yol("halic_suru"))
	var p2 := Vector2(it["pos"].x, it["pos"].z)
	var en := 0
	for i in pl.size():
		if pl[i].distance_to(p2) < pl[en].distance_to(p2):
			en = i
	var yon: Array = []
	if en > 0:
		yon.append((pl[en - 1] - pl[en]).normalized())
	if en < pl.size() - 1:
		yon.append((pl[en + 1] - pl[en]).normalized())
	for i in 8:
		var a := TAU * i / 8.0
		var n := Vector2(sin(a), cos(a))
		var duz := i % 2 == 0
		var uz := h if duz else (h * 2.0 - c) / sqrt(2.0)
		var kn := (h - c) * 2.0 if duz else c * sqrt(2.0)
		var cer := xf * Transform3D(Basis(Vector3.UP, a), Vector3(n.x * uz, 0, n.y * uz))
		s.yuz(cer, kn, walk, {"dip": _dipli(cer, kn)})
		_temel(s, cer, kn)
		s.silme(cer, kn, walk - 0.1)
		if yon.all(func(y: Vector2) -> bool: return n.dot(y) <= 0.45):
			s.dis(cer, kn, walk)
	s.ust(Sur.yer(xf, 0, 0, h - c), h * 2.0, walk + 0.01, (h - c) * 2.0)
	for y: float in [-1.0, 1.0]:
		s.ust(Sur.yer(xf, 0, 0, h if y > 0 else -(h - c)), (h - c) * 2.0 + c * 0.7, walk, c)


## Dilimler arası dolgu (kulesiz köşe): hattın kendisini izleyen iki yüz ve yürüme yolu
static func _dolgu(s: Sur, it: Dictionary) -> void:
	var pl := IstSehir._sade(IstGeo.yol("halic_suru"))
	var ss: Vector2 = it["kd_s"]
	if ss.y - ss.x < 0.6:
		return
	var L: Array = [ss.x]
	var acc := 0.0
	for i in range(1, pl.size() - 1):
		acc += pl[i - 1].distance_to(pl[i])
		if acc > ss.x + 0.5 and acc < ss.y - 0.5:
			L.append(acc)
	L.append(ss.y)
	var y0: float = it["pos"].y
	var boy := float(it["walk"]) - y0
	for i in L.size() - 1:
		var a: Vector2 = IstSehir._hat_nokta(pl, L[i] + 0.01)["p"]
		var b: Vector2 = IstSehir._hat_nokta(pl, L[i + 1] - 0.01)["p"]
		var m := (a + b) * 0.5
		var o := IstSehir._out((b - a).normalized(), m, "halic_suru")
		var xf := Transform3D(Basis(Vector3.UP, atan2(o.x, o.y)), Vector3(m.x, y0, m.y))
		_perde(s, xf, [-a.distance_to(b) * 0.5, a.distance_to(b) * 0.5], [], boy, 3.4, Vector2(9999, 9999), 3.4, 0.0)

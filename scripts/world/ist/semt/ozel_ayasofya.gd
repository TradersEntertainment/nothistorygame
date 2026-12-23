extends RefCounted
## SEMT özel kurucusu: Ayasofya çevresi ve Patrikhane + Ayasofya önündeki meydan (yazan: S1 kol B-c).
## Eski çizim (meydan_aya, meydan_aya_cevre) gizlenir, çarpışması durur; yeni yüzler o çarpışma yüzlerine oturur.
## Kol B-c'nin öbür kurucuları (augustaion, akropolis, mangana, arkadianai, chalkoprateia) buradaki ortak ağ kurucusunu kullanır:
##   Ag     köşe köşe ağ, kitin malzemesiyle (SARTNAME §9.2 köşe verisi): taş örgü, kemer, sütun, kubbe, kiremit dam
##   Diz    kit parçalarını biriktirip semt_kur.gd'nin dizicisine verir
##   carp   yalnız --semt-arsa açıkken yeni çarpışma kutusu

const SEMT := "Ayasofya çevresi"
const PARCA := ["saray_avlu24", "saray_avlu24_uc", "saray_sutun30_a", "carsi_revak_sutun_b"]

const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Profil := preload("res://scripts/world/ist/semt/semt_profil.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")

# kitin katmanları (SARTNAME §3.1, katman_palet.json)
const KIREC := [0, 1, 2]
const MOLOZ := 3
const MERMER := 4
const TUGLA := 5
const HARC := 7
const DOSEME := 8
const SIVA := 10
const KERPIC := 13
const TAHTA := 14
const KIRIS := 15
const YANIK := 16
const KIREMIT := 17
const TOPRAK := 18
const CAMUR := 19
const DEMIR := 21
const KUMAS := 22


# ================================================================ ortak yardımcılar

static func arsa() -> bool:
	return Bayrak.arsa_acik()


## Çizilen zeminin yüksekliği (arazi + sokak dokusu); çarpışma arazinindir, aradaki fark en çok birkaç cm
static func zy(x: float, z: float) -> float:
	var d := IstMahalleDoku.aktif
	if d != null and is_instance_valid(d) and d.get("_yh24") != null and not (d.get("_yh24") as PackedFloat32Array).is_empty():
		return d._zy(x, z)
	return IstGeo.h(x, z) + 0.06


static func yer(x: float, z: float, yaw := 0.0, dy := 0.0, olcek := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * olcek), Vector3(x, IstGeo.h(x, z) + dy, z))


## Ayak izinin en alçak noktasına oturan yer (yarı en hx, yarı boy hz)
static func yer_min(x: float, z: float, yaw: float, hx: float, hz: float, dy := 0.0, olcek := 1.0) -> Transform3D:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var y := IstGeo.h(x, z)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var w := b * Vector3(q.x * hx, 0, q.y * hz)
		y = minf(y, IstGeo.h(x + w.x, z + w.z))
	return Transform3D(b.scaled(Vector3.ONE * olcek), Vector3(x, y + dy, z))


## Zemine yatık döşeme parçası: dokuz noktadan düzlem, hiçbir noktada çizilen zeminin altına inmez
static func yatik(x: float, z: float, yaw: float, hx: float, hz: float, pay := 0.012) -> Transform3D:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var ort := 0.0
	var gu := 0.0
	var gv := 0.0
	var ys: Array = []
	for i in 3:
		for j in 3:
			var w := b * Vector3((i - 1) * hx, 0, (j - 1) * hz)
			var y := zy(x + w.x, z + w.z)
			ys.append([i - 1, j - 1, y])
			ort += y / 9.0
			gu += y * (i - 1) / (6.0 * hx)
			gv += y * (j - 1) / (6.0 * hz)
	var kald := 0.0
	for q: Array in ys:
		kald = maxf(kald, float(q[2]) - (ort + gu * float(q[0]) * hx + gv * float(q[1]) * hz))
	var ux := (b * Vector3(1, gu, 0)).normalized()
	var uz := (b * Vector3(0, gv, 1)).normalized()
	var uy := uz.cross(ux).normalized()
	return Transform3D(Basis(ux, uy, ux.cross(uy).normalized()), Vector3(x, ort + kald + pay, z))


## Yeni katı nesnenin çarpışması: yalnız --semt-arsa ile (xf: kutunun merkezi)
static func carp(kok: Node3D, xf: Transform3D, boy: Vector3) -> void:
	if not arsa():
		return
	var g := kok.get_node_or_null("Carp") as StaticBody3D
	if g == null:
		g = StaticBody3D.new()
		g.name = "Carp"
		kok.add_child(g)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = boy
	cs.shape = bs
	cs.transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	g.add_child(cs)


static func carp_silindir(kok: Node3D, p: Vector3, r: float, h: float) -> void:
	if not arsa():
		return
	carp(kok, Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.5, 0)), Vector3(r * 1.8, h, r * 1.8))


## Kit parçalarını biriktirir, bitir() ile semt_kur.gd'nin kademeli dizicisine verir
class Diz extends RefCounted:
	var l: Array = []
	var semt := ""

	func _init(s := "") -> void:
		semt = s

	func ekle(parca: String, xf: Transform3D, ton := 0.0, k := 0) -> void:
		if Kit.var_mi(parca):
			l.append([{"id": "", "semt": semt, "parca": parca, "k": k, "ton": ton, "olcek": xf.basis.x.length()}, xf])

	func bitir(kok: Node3D) -> void:
		var once := kok.get_child_count()
		if not l.is_empty():
			Kur.diz(kok, l)
		l = []
		# uzak çizim payı: küçük eşya 70 m'de, ağaç olmayan öbürleri 240 m'de biter (yükün çoğu uzaktaki semtlerden geliyordu)
		for i in range(once, kok.get_child_count()):
			var mi := kok.get_child(i) as MultiMeshInstance3D
			if mi == null or mi.multimesh == null or mi.multimesh.mesh == null or String(mi.name).contains("_k0"):
				continue
			var b := mi.multimesh.mesh.get_aabb().size
			var boy := maxf(b.x, maxf(b.y, b.z))
			var son := 70.0 if boy < 1.7 else (240.0 if boy < 4.0 else 0.0)
			if son > 0.0:
				mi.visibility_range_end = son + mi.get_aabb().size.length() * 0.5
				mi.visibility_range_end_margin = 6.0


## Ağ kurucu: kitin tek malzemesiyle (katman numarası köşede). Bütün ölçüler metre, çizim yerel +z'ye bakar.
class Ag extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var cu := PackedFloat32Array()
	var ix := PackedInt32Array()
	var x := Transform3D.IDENTITY          # etkin çerçeve
	var g := RandomNumberGenerator.new()      # yerleşim (taş eni, sıra boyu, katman)
	var gi := RandomNumberGenerator.new()     # ince oynama (doku kayması, pah)
	var kaba := false                         # uzak ağ: pahsız taş
	var kat := 0
	var pal := 0
	var ton := 0.5
	var kir := 0.0
	var ao := 1.0

	func _init(tohum := 1453) -> void:
		g.seed = tohum
		gi.seed = tohum + 1

	func boya(k: int, p := 0, t := 0.5, ki := 0.0) -> Ag:
		kat = k
		pal = p
		ton = t
		kir = ki
		return self

	func _k(p: Vector3, nn: Vector3, u: Vector2, a := 1.0) -> void:
		var w := (x.basis * nn).normalized()
		v.append(x * p)
		n.append(w)
		uv.append(u)
		c.append(Color((0.5 + 0.5 * w.y) * a * ao, (0.5 - 0.5 * w.y) * a * ao, clampf(kir, 0.0, 1.0), clampf(ton, 0.0, 1.0)))
		cu.append(float(kat + 32 * pal))

	## Dörtgen: a sol alt, b sağ alt, c sağ üst, d sol üst (önden bakınca)
	func dort(pa: Vector3, pb: Vector3, pc: Vector3, pd: Vector3, a_alt := 1.0, a_ust := 1.0) -> void:
		var nn := (pb - pa).cross(pd - pa)
		if nn.length_squared() < 1e-10:
			nn = (pc - pb).cross(pd - pb)
		nn = nn.normalized()
		var o := Vector2(gi.randf(), gi.randf())
		var en := (pb - pa).length() * 0.5
		var boy := (pd - pa).length() * 0.5
		var eu := (pb - pa).normalized()
		var i := v.size()
		_k(pa, nn, o, a_alt)
		_k(pb, nn, o + Vector2(en, 0), a_alt)
		_k(pc, nn, o + Vector2((pc - pa).dot(eu) * 0.5, -boy), a_ust)
		_k(pd, nn, o + Vector2((pd - pa).dot(eu) * 0.5, -boy), a_ust)
		for q in [0, 3, 2, 0, 2, 1]:
			ix.append(i + q)

	## Pahlı taş yüzü: dış halka tabanda, iç yüz cik kadar önde; pahın normali yumuşak döner
	func yastik(o: Vector3, eu: Vector3, ev: Vector3, w: float, h: float, cik := 0.022, pah := 0.02) -> void:
		if kaba:
			dort(o + eu.cross(ev) * cik, o + eu * w + eu.cross(ev) * cik, o + eu * w + ev * h + eu.cross(ev) * cik, o + ev * h + eu.cross(ev) * cik)
			return
		var nn := eu.cross(ev)
		var pw := minf(pah, w * 0.3)
		var ph := minf(pah, h * 0.3)
		var u0 := Vector2(gi.randf(), gi.randf())
		var i := v.size()
		var j := cik * 0.35
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			_k(o + eu * (q.x * w) + ev * (q.y * h), (nn + eu * (q.x * 2.0 - 1.0) * 0.9 + ev * (q.y * 2.0 - 1.0) * 0.9), u0 + Vector2(q.x * w, -q.y * h) * 0.5, 0.62)
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var px := pw if q.x < 0.5 else w - pw
			var py := ph if q.y < 0.5 else h - ph
			_k(o + eu * (px + gi.randf_range(-0.4, 0.4) * pw) + ev * (py + gi.randf_range(-0.4, 0.4) * ph) + nn * (cik + gi.randf_range(-j, j)), nn + eu * (q.x - 0.5) * 0.16 + ev * (q.y - 0.5) * 0.16, u0 + Vector2(px, -py) * 0.5)
		for q in [4, 7, 6, 4, 6, 5, 0, 4, 5, 0, 5, 1, 1, 5, 6, 1, 6, 2, 2, 6, 7, 2, 7, 3, 3, 7, 4, 3, 4, 0]:
			ix.append(i + q)

	## Kutu biçimli taş (merkez taban): beş ya da altı pahlı yüz
	func tas(xf: Transform3D, b: Vector3, pah := 0.03, alt := false) -> void:
		var es := x
		x = x * xf
		var hx := b.x * 0.5
		var hz := b.z * 0.5
		var c0 := pah * 0.6
		var y0 := 0.0
		yastik(Vector3(-hx, y0, hz - c0), Vector3.RIGHT, Vector3.UP, b.x, b.y, c0, pah)
		yastik(Vector3(hx, y0, -hz + c0), Vector3.LEFT, Vector3.UP, b.x, b.y, c0, pah)
		yastik(Vector3(hx - c0, y0, hz), Vector3.FORWARD, Vector3.UP, b.z, b.y, c0, pah)
		yastik(Vector3(-hx + c0, y0, -hz), Vector3.BACK, Vector3.UP, b.z, b.y, c0, pah)
		yastik(Vector3(-hx, b.y - c0, hz), Vector3.RIGHT, Vector3.FORWARD, b.x, b.z, c0, pah)
		if alt:
			yastik(Vector3(-hx, c0, -hz), Vector3.RIGHT, Vector3.BACK, b.x, b.z, c0, pah)
		x = es

	## Torna: profil [Vector2(yarıçap, y)…] aşağıdan yukarı; a0–a1 radyan (tam tur varsayılan)
	func torna(profil: Array, kenar := 14, xf := Transform3D.IDENTITY, a0 := 0.0, a1 := TAU, uv_r := 0.0) -> void:
		var es := x
		x = x * xf
		var cevre := 0.0
		for s in profil.size() - 1:
			var p: Vector2 = profil[s]
			var q: Vector2 = profil[s + 1]
			var d := (q - p)
			var L := d.length()
			if L < 0.0005:
				continue
			var nr := Vector2(d.y, -d.x) / L
			var i := v.size()
			var rr := uv_r if uv_r > 0.0 else maxf(p.x, q.x)
			var ou := float(s) * 0.37
			for k in kenar + 1:
				var a := lerpf(a0, a1, float(k) / kenar)
				var e := Vector3(sin(a), 0, cos(a))
				var nn := e * nr.x + Vector3.UP * nr.y
				_k(e * p.x + Vector3.UP * p.y, nn, Vector2(ou + a * rr * 0.5, -cevre * 0.5), 0.9)
				_k(e * q.x + Vector3.UP * q.y, nn, Vector2(ou + a * rr * 0.5, -(cevre + L) * 0.5), 1.0)
			for k in kenar:
				var o := i + k * 2
				for w in [0, 1, 3, 0, 3, 2]:
					ix.append(o + w)
			cevre += L
		x = es

	## Gövde: hafif şişkin mermer sütun, altlık ve başlıkla; kirik > 0 ise o yükseklikte eğri kırık
	func sutun(xf: Transform3D, r: float, h: float, kirik := false, altlik := true, baslik := true) -> void:
		var y0 := 0.0
		if altlik:
			tas(xf, Vector3(r * 2.9, r * 0.55, r * 2.9), 0.025)
			torna([Vector2(r * 1.4, r * 0.5), Vector2(r * 1.45, r * 0.68), Vector2(r * 1.32, r * 0.85), Vector2(r * 1.14, r * 0.95), Vector2(r * 1.2, r * 1.1), Vector2(r * 1.03, r * 1.25)], 14, xf)
			y0 = r * 1.2
		if kirik:
			_kirik(xf, r, y0, h)
			return
		var yb := h - (r * 1.9 if baslik else 0.0)
		torna([Vector2(r, y0), Vector2(r * 1.01, lerpf(y0, yb, 0.35)), Vector2(r * 0.9, yb - r * 0.18), Vector2(r * 1.0, yb - r * 0.1), Vector2(r * 1.0, yb)], 14, xf)
		if baslik:
			torna([Vector2(r * 0.92, yb), Vector2(r * 1.02, yb + r * 0.5), Vector2(r * 1.35, yb + r * 1.25), Vector2(r * 1.6, yb + r * 1.5)], 8, xf * Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3.ZERO))
			tas(xf * Transform3D(Basis.IDENTITY, Vector3(0, yb + r * 1.4, 0)), Vector3(r * 2.7, r * 0.5, r * 2.7), 0.02, true)

	func _kirik(xf: Transform3D, r: float, y0: float, h: float) -> void:
		var es := x
		x = x * xf
		var kn := 14
		var i := v.size()
		var tep: Array = []
		var f := g.randf() * TAU
		for k in kn + 1:
			var a := TAU * k / kn
			var e := Vector3(sin(a), 0, cos(a))
			var hh := h - r * (0.55 + 0.5 * sin(a + f) + 0.28 * sin(a * 3.0 + f * 2.0))
			if k == kn:
				hh = (tep[0] as Vector3).y
			tep.append(e * r * 0.98 + Vector3.UP * hh)
			_k(e * r + Vector3.UP * y0, e, Vector2(a * r * 0.5, 0), 0.8)
			_k(tep[k], e, Vector2(a * r * 0.5, -(hh - y0) * 0.5))
		for k in kn:
			var o := i + k * 2
			for w in [0, 1, 3, 0, 3, 2]:
				ix.append(o + w)
		# kırık yüz: ortası çukur, taze (açık) taş
		var t0 := ton
		ton = minf(1.0, ton + 0.18)
		var m := Vector3(0, h - r * 0.75, 0)
		i = v.size()
		_k(m, Vector3.UP, Vector2.ZERO, 0.85)
		for k in kn + 1:
			var q: Vector3 = tep[k]
			_k(q, (Vector3.UP + Vector3(q.x, 0, q.z).normalized() * 0.4), Vector2(q.x, q.z) * 0.5)
		for k in kn:
			ix.append(i)
			ix.append(i + 2 + k)
			ix.append(i + 1 + k)
		ton = t0
		x = es

	## Devrik sütun parçası: ekseni yerel x, zeminde
	func tambur(xf: Transform3D, r: float, L: float) -> void:
		var b := Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))
		var t := xf * Transform3D(b, Vector3(-L * 0.5, r * 0.9, 0))
		torna([Vector2(0.02, 0.0), Vector2(r * 0.97, 0.0), Vector2(r, 0.04), Vector2(r * 0.97, L - 0.05), Vector2(r * 0.9, L), Vector2(0.02, L - 0.03)], 12, t)

	# -------------------------------------------------- duvar örgüsü

	## Taş sıraları ve tuğla kuşaklarıyla örülmüş yüz: yerel x 0…w, y y0…ust(x), yüz z 0. s alanları:
	##   tas [katman], sira [h0, h1], en [e0, e1], tugla: kaç taş sırasında bir kuşak (0 yok), tugla_n, delik [{x, y0, s, r}],
	##   kir Callable(x, y), pal, ton, pah, kemer_t (kemer halkası kalınlığı), siva 0–1 (sıvalı oran)
	func orgu(w: float, ust: Variant, s := {}, y0 := 0.0) -> void:
		var tl: Array = s.get("tas", [0, 1, 2, 0])
		var sh: Array = s.get("sira", [0.26, 0.36])
		var se: Array = s.get("en", [0.32, 0.72])
		var tg := int(s.get("tugla", 0))
		var tn := int(s.get("tugla_n", 3))
		var dl: Array = s.get("delik", [])
		var kt := float(s.get("kemer_t", 0.42))
		var kf: Variant = s.get("kir", 0.0)
		var pah := float(s.get("pah", 0.022))
		var p0 := int(s.get("pal", 0))
		var t0 := float(s.get("ton", 0.5))
		var duz := bool(s.get("duz", false))
		var siva := float(s.get("siva", 0.0))
		var enust := 0.0
		if ust is Callable:
			var t := 0.0
			while t <= w:
				enust = maxf(enust, float(ust.call(t)))
				t += 0.25
		else:
			enust = float(ust)
		var y := y0
		var sno := 0
		var kf0 := g.randf() * 9.0
		while y < enust - 0.04:
			var kusak := tg > 0 and sno % (tg + 1) == tg
			var h := (0.092 * tn) if kusak else g.randf_range(sh[0], sh[1])
			h = minf(h, enust - y)
			if enust - y - h < 0.1:
				h = enust - y
			var araliklar := [[0.0, w]]
			for d: Dictionary in dl:
				araliklar = _cikar(araliklar, d, y, y + h, kt)
			for ar: Array in araliklar:
				var x0: float = ar[0]
				var x1: float = ar[1]
				if x1 - x0 < 0.04:
					continue
				var xx := x0
				while xx < x1 - 0.01:
					var e: float = g.randf_range(se[0], se[1]) if not kusak else minf(1.6, x1 - xx)
					if x1 - xx - e < float(se[0]) * 0.6:
						e = x1 - xx
					var xm := xx + e * 0.5
					var tp := float(ust.call(xm)) if ust is Callable else enust
					if y + h * 0.6 <= tp:
						kir = float(kf.call(xm, y + h * 0.5)) if kf is Callable else float(kf)
						# derz zemini
						var kk := kat
						boya(HARC, 0, 0.42 + g.randf() * 0.1, kir)
						dort(Vector3(xx, y, -pah), Vector3(xx + e, y, -pah), Vector3(xx + e, y + h, -pah), Vector3(xx, y + h, -pah), 0.75, 0.75)
						if kusak:
							var bh := h / tn
							for r in tn:
								var bx := xx - (0.0 if r % 2 == 0 else 0.0)
								var ilk := 0.17 if r % 2 == 1 else 0.34
								while bx < xx + e - 0.02:
									var bw := minf(ilk + g.randf_range(-0.03, 0.03), xx + e - bx)
									ilk = 0.34
									boya(5 if g.randf() < 0.6 else 6, 0, 0.36 + g.randf() * 0.3, kir)
									var a0 := Vector3(bx + 0.008, y + r * bh + 0.017, -0.004)
									dort(a0, a0 + Vector3(bw - 0.016, 0, 0), a0 + Vector3(bw - 0.016, bh - 0.034, 0), a0 + Vector3(0, bh - 0.034, 0))
									bx += bw
						else:
							var kirpi := sin(xm * 0.7 + kf0) + sin(y * 1.1 + kf0 * 2.0 + xm * 0.35)
							if siva > 0.0 and kirpi * 0.25 + 0.5 < siva:
								boya(12, 5 + int(kf0) % 6, 0.45 + g.randf() * 0.06, kir)
								dort(Vector3(xx, y, 0.0), Vector3(xx + e, y, 0.0), Vector3(xx + e, y + h, 0.0), Vector3(xx, y + h, 0.0))
							else:
								boya(tl[g.randi() % tl.size()], p0, t0 + g.randf_range(-0.14, 0.14), kir)
								var gp := g.randf_range(0.007, 0.013)
								if duz:
									dort(Vector3(xx + gp, y + gp, 0), Vector3(xx + e - gp, y + gp, 0), Vector3(xx + e - gp, y + h - gp, 0), Vector3(xx + gp, y + h - gp, 0))
								else:
									yastik(Vector3(xx + gp, y + gp, -pah), Vector3.RIGHT, Vector3.UP, e - gp * 2.0, h - gp * 2.0, pah + g.randf_range(-0.006, 0.004), pah)
						kat = kk
					xx += e
			y += h
			sno += 1

	static func _yari(d: Dictionary, y: float, kt: float) -> float:
		var y0 := float(d.get("y0", 0.0))
		var s := float(d["s"])
		var r := float(d["r"])
		if y < y0 - 0.001:
			return 0.0
		if bool(d.get("lento", false)):
			return r if y < s else 0.0
		if y <= s:
			return r
		var R := r + kt
		var q := R * R - (y - s) * (y - s)
		return sqrt(q) if q > 0.0 else 0.0

	static func _cikar(l: Array, d: Dictionary, ya: float, yb: float, kt: float) -> Array:
		var ust_ := 0.0 if bool(d.get("lento", false)) else kt
		# sıra ucu kemer halkasının altına girer (halka taşın 2–3 cm önünde), ama açıklığa taşmaz
		var hw := maxf(minf(_yari(d, ya, ust_), _yari(d, yb, ust_)), maxf(_yari(d, ya, 0.0), _yari(d, yb, 0.0)))
		if ya < float(d.get("y0", 0.0)) and yb > float(d.get("y0", 0.0)) + 0.05:
			hw = float(d["r"])
		if hw <= 0.0:
			return l
		var a := float(d["x"]) - hw
		var b := float(d["x"]) + hw
		var o: Array = []
		for p: Array in l:
			if b <= p[0] or a >= p[1]:
				o.append(p)
				continue
			if a > p[0]:
				o.append([p[0], a])
			if b < p[1]:
				o.append([b, p[1]])
		return o

	## Kemer halkası ve içi: deliğin x, s, r'si; T duvar kalınlığı (yüz z 0, arka z −T). iki: arka halka da çizilsin
	func kemer(d: Dictionary, T: float, s := {}) -> void:
		var r := float(d["r"])
		var sy := float(d["s"])
		var cx := float(d["x"])
		var y0 := float(d.get("y0", 0.0))
		var kt := float(s.get("kemer_t", 0.42))
		var kf: Variant = s.get("kir", 0.0)
		var m := int(s.get("kemer_n", maxi(9, int(PI * (r + kt * 0.5) / (0.115 if not kaba else 0.34))) | 1))
		var tl: Array = s.get("kemer_tas", [5, 6])
		var ark := bool(s.get("iki", true))
		var sovk: Array = s.get("sove", [0, 1])
		if bool(d.get("lento", false)):
			m = 0
		for i in m:
			var pay := 0.19 * PI / m if not kaba else 0.0
			var a := PI * i / m + pay
			var b := PI * (i + 1) / m - pay
			var ca := Vector3(-cos(a), sin(a), 0)
			var cb := Vector3(-cos(b), sin(b), 0)
			var o := Vector3(cx, sy, 0)
			kir = float(kf.call(cx, sy + r)) if kf is Callable else float(kf)
			boya(tl[i % tl.size()], 0, 0.38 + g.randf() * 0.24, kir)
			var on := g.randf_range(0.014, 0.028)
			# ön yüz (radyal V)
			_ters(o + ca * r, o + cb * r, o + cb * (r + kt), o + ca * (r + kt), on)
			if ark:
				var z := Vector3(0, 0, -T - on)
				dort(o + cb * r + z, o + ca * r + z, o + ca * (r + kt) + z, o + cb * (r + kt) + z)
			# kemer karnı
			kir = minf(1.0, kir + 0.12)
			dort(o + ca * r + Vector3(0, 0, -T), o + ca * r, o + cb * r, o + cb * r + Vector3(0, 0, -T), 0.7, 0.55)
		# derz zemini: halkanın arkası
		boya(HARC, 0, 0.5, kir * 0.7)
		var dn := mini(m, 24)
		for i in dn:
			var a := PI * i / dn
			var b := PI * (i + 1) / dn
			var ca := Vector3(-cos(a), sin(a), 0)
			var cb := Vector3(-cos(b), sin(b), 0)
			var o := Vector3(cx, sy, 0.007)
			_ters(o + ca * r, o + cb * r, o + cb * (r + kt), o + ca * (r + kt), 0.0)
			if ark:
				o.z = -T - 0.007
				dort(o + cb * r, o + ca * r, o + ca * (r + kt), o + cb * (r + kt))
			# halkanın sırtı: üstündeki duvar yıkılmışsa kemer boş durmaz
			o.z = 0.0
			dort(o + ca * (r + kt), o + cb * (r + kt), o + cb * (r + kt) + Vector3(0, 0, -T), o + ca * (r + kt) + Vector3(0, 0, -T), 0.9, 0.9)
		# söveler (iç yanaklar)
		for yan: float in [-1.0, 1.0]:
			var yy := y0
			while yy < sy - 0.02:
				var hh := minf(g.randf_range(0.3, 0.5), sy - yy)
				if sy - yy - hh < 0.12:
					hh = sy - yy
				kir = float(kf.call(cx + yan * r, yy)) if kf is Callable else float(kf)
				boya(sovk[g.randi() % sovk.size()], 0, 0.42 + g.randf() * 0.16, kir)
				if yan < 0.0:
					yastik(Vector3(cx - r - 0.012, yy + 0.006, 0.0), Vector3(0, 0, -1), Vector3.UP, T, hh - 0.012, 0.012, 0.02)
				else:
					yastik(Vector3(cx + r + 0.012, yy + 0.006, -T), Vector3(0, 0, 1), Vector3.UP, T, hh - 0.012, 0.012, 0.02)
				yy += hh

	## Pencere eşiği ve deliğin arkasındaki karanlık (oda görünmesin diye sırt yüzü)
	func esik(d: Dictionary, T: float, arka := true, kat_ := YANIK, pal_ := 0) -> void:
		var r := float(d["r"])
		var cx := float(d["x"])
		var y0 := float(d.get("y0", 0.0))
		if y0 > 0.05:
			boya(MERMER, 0, 0.45 + g.randf() * 0.1, 0.25)
			tas(Transform3D(Basis.IDENTITY, Vector3(cx, y0 - 0.32, -T * 0.5)), Vector3(r * 2.0 + 0.3, 0.32, T + 0.08), 0.025)
		if arka:
			boya(kat_, pal_, 0.4, 0.5)
			var a0 := ao
			ao = 0.45
			var ust := float(d["s"]) + (0.0 if bool(d.get("lento", false)) else r)
			dort(Vector3(cx - r - 0.1, y0 - 0.05, -T), Vector3(cx + r + 0.1, y0 - 0.05, -T), Vector3(cx + r + 0.1, ust + 0.05, -T), Vector3(cx - r - 0.1, ust + 0.05, -T))
			ao = a0

	func _ters(pa: Vector3, pb: Vector3, pc: Vector3, pd: Vector3, on: float) -> void:
		# a iç-sol, b iç-sağ, c dış-sağ, d dış-sol; +z'ye bakan yüz
		var z := Vector3(0, 0, on)
		dort(pa + z, pb + z, pc + z, pd + z)

	## Tam duvar: iki yüz, iki uç, üstte harpuşta ya da kırık tepe. xf: sol alt köşe, x boyunca, orta kalınlık z 0
	func duvar(xf: Transform3D, w: float, ust: Variant, T: float, s := {}) -> void:
		var es := x
		x = es * xf * Transform3D(Basis.IDENTITY, Vector3(0, 0, T * 0.5))
		orgu(w, ust, s)
		for d: Dictionary in s.get("delik", []):
			kemer(d, T, s)
		x = es * xf * Transform3D(Basis(Vector3.UP, PI), Vector3(w, 0, -T * 0.5))
		var s2 := s.duplicate()
		var dl: Array = []
		for d: Dictionary in s.get("delik", []):
			var q := d.duplicate()
			q["x"] = w - float(d["x"])
			dl.append(q)
		s2["delik"] = dl
		if s.get("kir", 0.0) is Callable:
			var kf: Callable = s["kir"]
			s2["kir"] = func(a: float, b: float) -> float: return kf.call(w - a, b)
		orgu(w, (func(a: float) -> float: return float(ust.call(w - a))) if ust is Callable else ust, s2)
		var u0 := float(ust.call(0.05)) if ust is Callable else float(ust)
		var u1 := float(ust.call(w - 0.05)) if ust is Callable else float(ust)
		var su := s.duplicate()
		su["delik"] = []
		su["kir"] = 0.2
		x = es * xf * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0, -T * 0.5))
		orgu(T, u0, su)
		x = es * xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(w, 0, T * 0.5))
		orgu(T, u1, su)
		x = es
		var tepe := String(s.get("tepe", "kirik" if ust is Callable else "harpusta"))
		var a := 0.0
		while a < w - 0.02:
			var e := g.randf_range(0.35, 0.6) if tepe == "kirik" else g.randf_range(0.7, 1.1)
			if w - a - e < 0.3:
				e = w - a
			var hh := float(ust.call(a + e * 0.5)) if ust is Callable else float(ust)
			if hh > 0.1:
				if tepe == "kirik":
					boya(s.get("tas", [0, 1, 2])[g.randi() % (s.get("tas", [0, 1, 2]) as Array).size()], int(s.get("pal", 0)), 0.5 + g.randf_range(-0.1, 0.14), 0.25)
					var q := g.randi() % 3
					var tz: float = T * float([1.0, 0.7, 0.55][q])
					tas(xf * Transform3D(Basis(Vector3.UP, g.randf_range(-0.06, 0.06)), Vector3(a + e * 0.5, hh - 0.14, [0.0, T * 0.15, -T * 0.2][q])), Vector3(e - 0.02, 0.18 + g.randf() * 0.16, tz), 0.03)
				elif tepe == "harpusta":
					boya(int(s.get("tepe_kat", 2)), 22 if int(s.get("tepe_kat", 2)) == 17 else 0, 0.5 + g.randf_range(-0.08, 0.1), 0.28)
					tas(xf * Transform3D(Basis.IDENTITY, Vector3(a + e * 0.5, hh - 0.02, 0)), Vector3(e - 0.012, 0.16, T + 0.12), 0.03, true)
			a += e

	## Kiremit dam yüzeyi: yerel x 0…w boyunca olukları z yönünde akan eğik düzlem. alt kenar (0, y0, z0) → üst kenar (0, y1, z1)
	func kiremit(w: float, y0: float, z0: float, y1: float, z1: float, p := 21, sik := 0.3) -> void:
		var egri := Vector3(0, y1 - y0, z1 - z0)
		var L := egri.length()
		var ek := egri / L
		var nr := Vector3.RIGHT.cross(ek)
		if nr.y < 0.0:
			nr = -nr
		var yon := 1.0 if Vector3.RIGHT.cross(ek).y > 0.0 else -1.0
		var sira := maxi(1, int(L / 0.55))
		var kn := maxi(1, int(w / sik))
		var dx := w / kn
		boya(KIREMIT, p, 0.35, 0.3)
		var t0 := Vector3(0, y0, z0)
		if yon > 0.0:
			dort(t0, t0 + Vector3(w, 0, 0), t0 + Vector3(w, 0, 0) + egri, t0 + egri, 0.6, 0.6)
		else:
			dort(t0 + Vector3(w, 0, 0), t0, t0 + egri, t0 + Vector3(w, 0, 0) + egri, 0.6, 0.6)
		for r in sira:
			var a := t0 + ek * (L * r / sira)
			var b := t0 + ek * (L * (r + 1) / sira + 0.05)
			for k in kn:
				boya(KIREMIT, 21 + (p - 21 + g.randi() % 3) % 6, 0.5 + g.randf_range(-0.2, 0.2), 0.12 + g.randf() * 0.12)
				var x0 := dx * (k + 0.18)
				var x1 := dx * (k + 0.82)
				var xm := (x0 + x1) * 0.5
				var h0 := 0.085
				var h1 := 0.06
				var i := v.size()
				for q: Array in [[x0, 0.0, -0.85], [xm - dx * 0.14, 1.0, -0.3], [xm + dx * 0.14, 1.0, 0.3], [x1, 0.0, 0.85]]:
					var nn: Vector3 = nr + Vector3.RIGHT * float(q[2])
					_k(a + Vector3(q[0], 0, 0) + nr * (0.012 + h0 * float(q[1])), nn, Vector2(float(q[0]) * 0.5, 0), 0.95)
					_k(b + Vector3(q[0], 0, 0) + nr * (0.004 + h1 * float(q[1])), nn, Vector2(float(q[0]) * 0.5, -0.27), 0.85)
				for m in 3:
					var o := i + m * 2
					for t in ([0, 1, 3, 0, 3, 2] if yon > 0.0 else [0, 3, 1, 0, 2, 3]):
						ix.append(o + t)
				# saçak ucu
				if r == 0:
					var u := a + nr * 0.012
					var ua := u + Vector3(x0, 0, 0)
					var ub := u + Vector3(xm - dx * 0.14, 0, 0) + nr * h0
					var uc := u + Vector3(xm + dx * 0.14, 0, 0) + nr * h0
					var ud := u + Vector3(x1, 0, 0)
					if yon > 0.0:
						dort(ua, ud, uc, ub, 0.5, 0.5)
					else:
						dort(ud, ua, ub, uc, 0.5, 0.5)

	func bitir(kok: Node3D, ad: String, son := 0.0, golge := true, yer_ := Vector3.ZERO) -> MeshInstance3D:
		if v.is_empty():
			return null
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_CUSTOM0] = cu
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.surface_set_material(0, Kit.malzeme("ist3d", "kit"))
		var mi := MeshInstance3D.new()
		mi.name = ad
		mi.mesh = m
		mi.position = yer_
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if son > 0.0:
			mi.visibility_range_end = son
			mi.visibility_range_end_margin = 8.0
		for q: String in ["no_walk", "no_bake", "birlik_yok"]:
			mi.set_meta(q, true)
		kok.add_child(mi)
		return mi


## Ağ işleri: üretim iş parçacıklarında, yüklemede bir kez; kur() bitmeden hepsi sahnededir. Her iş yakında pahlı, uzakta düz taşlı
## iki ağ üretir (aynı tohum, aynı taşlar); düz: true ise tek ağ.
class Is extends RefCounted:
	var l: Array = []

	func ekle(ad: String, yap: Callable, xf := Transform3D.IDENTITY, yakin := 40.0, son := 0.0, golge := true) -> void:
		var t := l.size() * 7919 + ad.hash() % 9973
		if yakin > 0.0:
			l.append({"ad": ad + "_k0", "yap": yap, "xf": xf, "bas": 0.0, "son": yakin, "golge": golge, "kaba": false, "t": t})
			l.append({"ad": ad + "_k1", "yap": yap, "xf": xf, "bas": yakin, "son": son, "golge": golge, "kaba": true, "t": t})
		else:
			l.append({"ad": ad, "yap": yap, "xf": xf, "bas": 0.0, "son": son, "golge": golge, "kaba": false, "t": t})

	func _bir(i: int) -> void:
		var d: Dictionary = l[i]
		var a := Ag.new(d["t"])
		a.kaba = d["kaba"]
		(d["yap"] as Callable).call(a)
		d["ag"] = a

	func kos(kok: Node3D) -> void:
		if l.is_empty():
			return
		var id := WorkerThreadPool.add_group_task(_bir, l.size(), -1, true, "semt_c")
		WorkerThreadPool.wait_for_group_task_completion(id)
		for d: Dictionary in l:
			var a: Ag = d["ag"]
			if a == null or a.v.is_empty():
				continue
			var mi := a.bitir(kok, d["ad"], 0.0, d["golge"])
			mi.transform = d["xf"]
			var r := mi.mesh.get_aabb().size.length() * 0.5
			if float(d["bas"]) > 0.0:
				mi.visibility_range_begin = float(d["bas"]) + r
				if d["golge"] and kok.has_node(NodePath(String(d["ad"]).trim_suffix("_k1") + "_k0")):
					# yakındaki pahlı ağın gölgesini düz taşlı eşi düşürür: gölge geçişi altıda bire iner
					(kok.get_node(NodePath(String(d["ad"]).trim_suffix("_k1") + "_k0")) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					var g := mi.duplicate() as MeshInstance3D
					g.name = String(d["ad"]).trim_suffix("_k1") + "_golge"
					g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
					g.visibility_range_begin = 0.0
					g.visibility_range_end = float(d["bas"]) + r
					kok.add_child(g)
			if float(d["son"]) > 0.0:
				mi.visibility_range_end = float(d["son"]) + r
		l = []


# ================================================================ semt kaplamaları (oyunun kendi verisinden)

## Noktanın semti bu adlardan biri mi (deniz suru dibi, bostan gibi türemiş adlar köküne sayılır)
static var _ad := {}             # 6 m'lik kare → [mahalle adı, kökü]

static func semtte(x: float, z: float, adlar: Array) -> bool:
	var k := Vector2i(floori(x / 6.0), floori(z / 6.0))
	if not _ad.has(k):
		var ad := String(IstGeo.mahalle((k.x + 0.5) * 6.0, (k.y + 0.5) * 6.0).get("ad", ""))
		_ad[k] = [ad, String(Bayrak.kok(ad)[0])]
	var a: Array = _ad[k]
	return a[0] in adlar or a[1] in adlar


static func _sokak() -> IstSokak:
	var m := IstMahalleDoku.aktif
	return m.sk if m != null and is_instance_valid(m) else null


## Avlu duvarları: mahalle_doku.gd'nin duvar kutularının (40 cm) her yanına 7 cm örgü yüz; çarpışma aynı kalır
static func duvar_kapla(i: Is, adlar: Array, stil: Dictionary) -> int:
	var m := IstMahalleDoku.aktif
	if m == null or not is_instance_valid(m):
		return 0
	var gr := {}
	for ck: Vector2i in m._duvar_cells:
		for bx: Array in m._duvar_cells[ck]["boxes"]:
			var b: Vector3 = bx[1]
			var x: Transform3D = bx[0]
			if absf(b.z - 0.4) > 0.001 or b.y < 1.4 or not semtte(x.origin.x, x.origin.z, adlar):
				continue
			var g := Vector2i(floori(x.origin.x / 20.0), floori(x.origin.z / 20.0))
			if not gr.has(g):
				gr[g] = []
			gr[g].append(bx)
	var n := 0
	for g: Vector2i in gr:
		var l: Array = gr[g]
		var o: Vector3 = (l[0][0] as Transform3D).origin
		n += l.size()
		i.ekle("avlu_%d_%d" % [g.x, g.y], func(ag: Ag) -> void:
			for bx: Array in l:
				var b: Vector3 = bx[1]
				var x: Transform3D = bx[0]
				var t := Transform3D(x.basis, x.origin - o) * Transform3D(Basis.IDENTITY, Vector3(-b.x * 0.5 - 0.03, -b.y * 0.5, 0))
				ag.duvar(t, b.x + 0.06, b.y - 0.02, 0.54, stil), Transform3D(Basis.IDENTITY, o), 28.0, 150.0)
	return n


## Ot ve küçük bitki serpintisi: 32 m'lik hücrede parça başına tek çoklu ağ. Ot zaten 50 üçgen (k0); eşya k1 (60 üçgen)
static func serp(kok: Node3D, parca: String, l: Array, son := 60.0) -> void:
	if l.is_empty() or not Kit.var_mi(parca):
		return
	var ag := Kit.ag(parca, 1 if parca.begins_with("esya") else 0)
	var h := {}
	for x: Transform3D in l:
		var k := Vector2i(floori(x.origin.x / 32.0), floori(x.origin.z / 32.0))
		if not h.has(k):
			h[k] = []
		h[k].append(x)
	for k: Vector2i in h:
		var o := Vector3(k.x * 32.0 + 16.0, (h[k][0] as Transform3D).origin.y, k.y * 32.0 + 16.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = ag
		mm.instance_count = h[k].size()
		for q in h[k].size():
			var x: Transform3D = h[k][q]
			mm.set_instance_transform(q, Transform3D(x.basis, x.origin - o))
			mm.set_instance_color(q, Color.WHITE)
			mm.set_instance_custom_data(q, Color(0.3 + 0.4 * absf(sin(x.origin.x * 7.0 + x.origin.z * 3.0)), 0, 0, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.name = "%s_%d_%d" % [parca, k.x, k.y]
		mi.position = o
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = son + 12.0
		mi.visibility_range_end_margin = 6.0
		for a: String in ["no_walk", "no_bake", "birlik_yok"]:
			mi.set_meta(a, true)
		kok.add_child(mi)


## Yol modüllerini şehrin sokak döşemesine (semt_yol.gd) katar: aynı karede tek ağ, ek çizim yok. l: [[parça, dönüşüm]]
static func yola_kat(kok: Node3D, l: Array) -> void:
	if l.is_empty():
		return
	var m := IstMahalleDoku.aktif
	var y: Node3D = m.get("_semt_yol") if m != null and is_instance_valid(m) else null
	if y == null:
		y = (load("res://scripts/world/ist/semt/semt_yol.gd") as GDScript).new()
		y.name = "MeydanYol"
		y.set("_yer", zy)
		kok.add_child(y)
	var ad := {}
	for q: Array in l:
		var x: Transform3D = q[1]
		var c := x * Vector3(0.0 if String(q[0]).ends_with("gobek") else 2.5, 0, 0)
		y.call("_ekle", q[0], x, Vector2(c.x, c.z))
		ad[q[0]] = true
	for a: String in ad:
		for k in 3:
			y.call("_dizi_al", a, k)


## Alana ot serper: yol, ev ve avlu dışı; oran öbek öbek değişir
static func cayir(kok: Node3D, r: Rect2, adlar: Array, tur: Array, adim: float, sik := 0.6, tohum := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var l := {}
	var x := r.position.x
	while x < r.end.x:
		var z := r.position.y
		while z < r.end.y:
			var p := Vector2(x + rng.randf() * adim, z + rng.randf() * adim)
			z += adim
			var ob := 0.5 + 0.25 * sin(p.x * 0.31 + p.y * 0.12) + 0.25 * sin(p.y * 0.27 - p.x * 0.17 + 1.3)
			if rng.randf() > sik * (0.35 + ob):
				continue
			if occ(p.x, p.y) != 0 or not semtte(p.x, p.y, adlar):
				continue
			var t: String = tur[int(rng.randf() * rng.randf() * tur.size())]
			if not l.has(t):
				l[t] = []
			l[t].append(yer(p.x, p.y, rng.randf() * 360.0, 0.01, rng.randf_range(0.7, 1.35)))
		x += adim
	for t: String in l:
		serp(kok, t, l[t], 62.0)


## Mahalle dokusunun pişirilmiş öğe ağından ("Oge_*/Ag") verilen dairelerdeki üçgenleri eler: çizim gider, "OgeCarpisma" ve sıra
## aynı kalır. Doku hücreleri sonradan ve her kademe değişiminde yeniden kurulduğundan yarım saniyede bir bakar.
class OgeSil extends Node:
	var daire: Array = []            # [Vector2, yarıçap]
	var _h := {}                     # hücre → daireler
	var _gor := {}                   # hücre → son işlenen düğümün kimliği
	var _s := 0.0

	func ekle(p: Vector2, r: float) -> void:
		for dx in [-1, 1]:
			for dz in [-1, 1]:
				var k := Vector2i(floori((p.x + dx * r) / 64.0), floori((p.y + dz * r) / 64.0))
				if not _h.has(k):
					_h[k] = []
				if not [p, r] in _h[k]:
					_h[k].append([p, r])

	func _process(dt: float) -> void:
		_s -= dt
		if _s > 0.0:
			return
		_s = 0.35
		var m := IstMahalleDoku.aktif
		if m == null or not is_instance_valid(m):
			return
		for k: Vector2i in _h:
			if not m._cells.has(k):
				continue
			var nd: Variant = m._cells[k]["node"]
			if nd == null or not is_instance_valid(nd) or int(_gor.get(k, 0)) == (nd as Node).get_instance_id():
				continue
			_gor[k] = (nd as Node).get_instance_id()
			for mi: Node in (nd as Node).get_children():
				if mi is MeshInstance3D and String(mi.name) == "Ag" and (mi as MeshInstance3D).mesh is ArrayMesh:      # ağaç ağları kalır
					var ag := (mi as MeshInstance3D).mesh as ArrayMesh
					var gx := (mi as MeshInstance3D).global_transform
					(mi as MeshInstance3D).mesh = _ele(ag, gx, _h[k])

	static func _ele(ag: ArrayMesh, gx: Transform3D, dl: Array) -> ArrayMesh:
		var o := ArrayMesh.new()
		var degisti := false
		for s in ag.get_surface_count():
			var a := ag.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ic := PackedByteArray()
			ic.resize(v.size())
			var say := 0
			for i in v.size():
				var w := gx * v[i]
				for d: Array in dl:
					if Vector2(w.x, w.z).distance_squared_to(d[0]) < float(d[1]) * float(d[1]):
						ic[i] = 1
						say += 1
						break
			if say > 0:
				degisti = true
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
				var y := PackedInt32Array()
				for t in range(0, ix.size() - 2, 3):
					if ic[ix[t]] == 0 or ic[ix[t + 1]] == 0 or ic[ix[t + 2]] == 0:
						y.append(ix[t])
						y.append(ix[t + 1])
						y.append(ix[t + 2])
				if y.is_empty():
					continue
				a[Mesh.ARRAY_INDEX] = y
			o.add_surface_from_arrays(ag.surface_get_primitive_type(s), a, [], {}, ag.surface_get_format(s))
			o.surface_set_material(o.get_surface_count() - 1, ag.surface_get_material(s))
		return o if degisti else ag


# ================================================================ eski sokak takımları (mahalle_doku öğeleri)

## Öğenin çarpışma kutularına oturan kit karşılığı: [parça, x, z, dönüş°, ölçek (sayı ya da Vector3)]. Yerler çarpışmanın ölçülmüş yeridir
const OGE := {
	"asma_cardagi": [2.6, [["avlu_cardak28_a", 0, 0, 0, Vector3(1.18, 1.03, 1.5)]]],
	"camasir_ipi": [2.6, [["avlu_ip34_a", 0, 0, 0, Vector3(0.945, 1.05, 1)]]],
	"kuyu": [1.5, [["su_kuyu_b", 0, 0, 0, Vector3(0.74, 1.0, 0.74)]]],
	"kumes": [1.5, [["avlu_kumes13_a", 0, 0, 0, Vector3(1.0, 0.98, 1.05)]]],
	"odun_yigini": [1.9, []],
	"mumcu": [4.2, [["carsi_tezgah20_b", 0, -0.36, 0, 1.0]]],
	"set_ayin_alayi": [8.4, [["esya_mesale_ayak", -1.92, 0.6, 0, 0.72], ["esya_mesale_ayak", 1.92, 0.6, 90, 0.72], ["dini_adak_diregi", -0.3, 2.4, 0, 1.0],
		["esya_sandik", 0, 3.6, 4, Vector3(0.88, 0.95, 1.05)], ["dini_mezar_a", 0, -4.08, 0, Vector3(1.1, 1.65, 0.9)], ["esya_mesale_ayak", -6.48, -0.6, 30, 1.18],
		["esya_mesale_ayak", 6.48, -0.6, 200, 1.18], ["esya_masa_kaba", 0, -1.2, 0, Vector3(0.86, 1.02, 1.3)], ["esya_bez_kirmizi", 0, -1.2, 0, 1.0]]],
	"set_manastir_avlusu": [9.4, [["dini_simandron", -6.0, -4.8, 0, Vector3(0.714, 1.04, 0.5)], ["dini_adak_diregi", 4.02, -1.2, 0, 1.0], ["dini_mezar_a", -3.84, 3.6, 0, Vector3(1.1, 1.65, 0.9)],
		["esya_bank_kalas", 4.32, 2.88, 0, Vector3(1.07, 1.0, 1.5)], ["dini_mezar_c", -6.0, 3.6, 6, Vector3(0.95, 1.15, 0.8)], ["dini_mezar_d", -5.04, 4.08, -8, Vector3(1.0, 1.15, 0.7)],
		["dini_lahit_a", 6.24, -5.76, 0, Vector3(0.87, 0.72, 0.72)], ["dini_ikon_nisi", 0, -6.7, 0, Vector3(0.95, 1.55, 1.7)], ["esya_saksi_b", 3.36, 4.8, 0, 1.15],
		["esya_mesale_ayak", 2.64, -3.84, 0, 0.72], ["esya_temel_c", -2.64, 5.28, 20, 0.74], ["su_yalak_a", 7.2, 1.2, 90, Vector3(0.5, 1.4, 0.95)]]],
	"set_pazar_kosesi": [11.6, [["carsi_tezgah20_a", -4.8, -4.44, 0, 1.0], ["carsi_tezgah20_d", 3.48, -4.44, 0, 1.0], ["esya_masa_kaba", 5.52, -4.08, 0, Vector3(0.86, 1.08, 0.85)],
		["esya_amfora_a", -8.88, -3.66, 15, Vector3(0.95, 0.95, 0.9)], ["esya_kup_dik", -10.2, -3.6, 0, 1.3], ["esya_kufe", -7.56, -3.0, 0, Vector3(1.05, 1.35, 1.0)],
		["esya_sepet_a", 0, -1.92, 0, 1.1], ["esya_sepet_b", 0.66, -1.92, 60, 1.1], ["esya_cuval_a", -1.62, -1.56, 0, Vector3(1.4, 1.4, 0.7)], ["esya_araba_el", 8.4, -1.2, 90, 0.8],
		["esya_tabela_diregi", 9.34, -4.2, 0, 0.78], ["esya_bank_kalas", -7.2, 3.0, 0, Vector3(1.07, 1.0, 1.5)], ["esya_sandik", 6.0, 2.4, 0, Vector3(1.05, 1.5, 1.15)],
		["esya_sandik", 9.6, 3.14, 0, Vector3(0.85, 0.9, 1.6)], ["esya_kasa_a", 9.6, 2.14, 10, 1.3]]],
}


## Kendi semtlerimdeki eski çizimli öğeler (tente, mum sehpası, ayin sancağı, kuyu…): çizimi süzülür, aynı yere kit karşılığı konur.
## Çarpışma kutuları oyunun kendisinindir ve yerinde durur
static func _oge_yenile(kok: Node3D, m: Node, adlar: Array) -> void:
	var s := OgeSil.new()
	s.name = "OgeSilS1c"
	var d := Diz.new()
	var i := Is.new()
	for ck: Vector2i in m._cells:
		for o: Dictionary in m._cells[ck]["oge"]:
			var c: Vector2 = o["c"]
			var tur := String(o["tur"])
			if not OGE.has(tur) or not semtte(c.x, c.y, adlar):
				continue
			s.ekle(c, float(OGE[tur][0]))
			var yaw := rad_to_deg(float(o.get("yaw", 0.0)))
			var h := yer(c.x, c.y, yaw, -0.03)
			var ton := 0.35 + 0.3 * absf(sin(c.x * 3.1 + c.y))
			for q: Array in OGE[tur][1]:
				var w := h * Vector3(q[1], 0, q[2])
				var x := yer(w.x, w.z, yaw + float(q[3]))
				if String(q[0]) == "esya_bez_kirmizi":
					x.origin.y = h.origin.y + 0.8
				x.basis = x.basis * Basis.from_scale(q[4] if q[4] is Vector3 else Vector3.ONE * float(q[4]))
				d.ekle(q[0], x, ton)
			var ad := "%s_%d_%d" % [tur, int(c.x), int(c.y)]
			match tur:
				"odun_yigini":
					i.ekle(ad, func(g: Ag) -> void: _odun(g), h, 0.0, 110.0)
				"mumcu":
					i.ekle(ad, func(g: Ag) -> void:
						_tente(g, Vector3(-1.6, 0, 0.2), 38 if c.x > 0.0 else 29)
						_mumluk(g, Vector3(1.6, 0, 0.4)), h, 0.0, 110.0)
				"set_pazar_kosesi":
					i.ekle(ad, func(g: Ag) -> void:
						_tente(g, Vector3(-4.8, 0, -4.08), 35)
						_tente(g, Vector3(4.2, 0, -4.08), 29), h, 0.0, 110.0)
				"set_ayin_alayi":
					for sx: float in [-1.0, 1.0]:
						d.ekle("esya_sancak_paleolog", h * Transform3D(Basis.IDENTITY.scaled(Vector3(0.92, 0.92, 1.0)), Vector3(3.6 * sx, 2.5, -2.33)), ton)
					i.ekle(ad, func(g: Ag) -> void:
						for sx: float in [-1.0, 1.0]:
							_sancak_diregi(g, Vector3(3.6 * sx, 0, -2.4))
							_mumluk(g, Vector3(5.04 * sx, 0, 1.44))
						for k in 3:
							_ikona(g, Vector3(-0.42 + k * 0.42, 0.8, -1.42 - 0.04 * (k % 2)), Basis(Vector3.UP, 0.12 * (1 - k)) * Basis(Vector3.RIGHT, -0.18), k, 0.8), h, 0.0, 110.0)
				"set_manastir_avlusu":
					i.ekle(ad, func(g: Ag) -> void:
						_havuz(g)
						_mumluk(g, Vector3(4.2, 0, -3.6)), h, 0.0, 110.0)
	kok.add_child(s)
	d.bitir(kok)
	i.kos(kok)


## Dört direkli bez tente (2,8 × 2,2 m; direkler çarpışma direklerinin yerinde), bezi sarkar
static func _tente(g: Ag, o: Vector3, pal: int) -> void:
	for sx: float in [-1.4, 1.4]:
		for sz: float in [-1.1, 1.1]:
			g.boya(KIRIS, 0, 0.45, 0.3)
			g.torna([Vector2(0.055, -0.4), Vector2(0.05, 1.1), Vector2(0.042, 2.36 if sz < 0.0 else 2.16), Vector2(0.002, 2.4 if sz < 0.0 else 2.2)], 7, Transform3D(Basis.IDENTITY, o + Vector3(sx, 0, sz)))
	for sz: float in [-1.1, 1.1]:
		g.boya(KIRIS, 0, 0.4, 0.3)
		g.tas(Transform3D(Basis.IDENTITY, o + Vector3(0, 2.24 if sz < 0.0 else 2.04, sz)), Vector3(2.95, 0.07, 0.07), 0.012)
	var f := func(u: float, v: float) -> Vector3:
		return o + Vector3(-1.5 + 3.0 * u, 2.33 - 0.2 * v - 0.17 * sin(PI * v) * (0.55 + 0.45 * sin(PI * u)) - 0.02 * sin(u * 19.0), -1.2 + 2.4 * v)
	for a in 8:
		for b in 5:
			g.boya(22, pal, 0.56 if a % 2 == 0 else 0.4, 0.16)
			var u0 := a / 8.0
			var u1 := (a + 1) / 8.0
			var v0 := b / 5.0
			var v1 := (b + 1) / 5.0
			g.dort(f.call(u0, v1), f.call(u1, v1), f.call(u1, v0), f.call(u0, v0))
			g.dort(f.call(u0, v0) - Vector3(0, 0.006, 0), f.call(u1, v0) - Vector3(0, 0.006, 0), f.call(u1, v1) - Vector3(0, 0.006, 0), f.call(u0, v1) - Vector3(0, 0.006, 0), 0.75, 0.75)
		# ön saçak: dilimli etek
		var p0: Vector3 = f.call(a / 8.0, 1.0)
		var p1: Vector3 = f.call((a + 1) / 8.0, 1.0)
		var e := Vector3(0, -0.2, 0.03)
		g.dort(p0 + e * 0.8, p1 + e * 0.8, p1, p0)
		g.dort(p1 + e * 0.8, p0 + e * 0.8, p0, p1, 0.8, 0.8)


## Mum sehpası: kum teknesi, demir ayaklar, sıra sıra ince mumlar (çarpışması 0,7 × 0,5 m)
static func _mumluk(g: Ag, o: Vector3) -> void:
	for sx: float in [-0.3, 0.3]:
		for sz: float in [-0.19, 0.19]:
			g.boya(21, 0, 0.35, 0.4)
			g.tas(Transform3D(Basis.IDENTITY, o + Vector3(sx, -0.1, sz)), Vector3(0.035, 0.86, 0.035), 0.004)
	g.boya(21, 0, 0.35, 0.4)
	g.tas(Transform3D(Basis.IDENTITY, o + Vector3(0, 0.14, 0)), Vector3(0.62, 0.025, 0.4), 0.004, true)
	g.boya(21, 36, 0.4, 0.35)
	g.tas(Transform3D(Basis.IDENTITY, o + Vector3(0, 0.74, 0)), Vector3(0.7, 0.11, 0.48), 0.01, true)
	for k in 17:
		var p := o + Vector3(-0.29 + 0.0365 * k, 0.83, 0.15 * sin(k * 2.4))
		var hh := 0.14 + 0.15 * absf(sin(k * 1.7))
		g.boya(12, 50, 0.75, 0.0)
		g.torna([Vector2(0.011, 0.0), Vector2(0.008, hh), Vector2(0.001, hh + 0.02)], 5, Transform3D(Basis.IDENTITY, p))


## Ayin sancağı direği: ince direk, çapraz kol, haç tepelik
static func _sancak_diregi(g: Ag, o: Vector3) -> void:
	g.boya(KIRIS, 0, 0.45, 0.2)
	g.torna([Vector2(0.034, -0.35), Vector2(0.03, 1.4), Vector2(0.024, 2.86), Vector2(0.001, 2.88)], 8, Transform3D(Basis.IDENTITY, o))
	g.boya(KIRIS, 0, 0.4, 0.2)
	g.tas(Transform3D(Basis.IDENTITY, o + Vector3(0, 2.66, 0.04)), Vector3(1.24, 0.04, 0.04), 0.008, true)
	g.boya(21, 40, 0.62, 0.1)
	g.tas(Transform3D(Basis.IDENTITY, o + Vector3(0, 2.86, 0)), Vector3(0.03, 0.26, 0.03), 0.005)
	g.tas(Transform3D(Basis.IDENTITY, o + Vector3(0, 3.0, 0)), Vector3(0.17, 0.03, 0.03), 0.005, true)


## İkona tahtası: koyu çerçeve, yaldız zemin, giysi ve hale. b: yerel dönüş (yüz +z)
static func _ikona(a: Ag, o: Vector3, b: Basis, m: int, k := 1.0) -> void:
	a.boya(TAHTA, 18, 0.4, 0.2)
	a.tas(Transform3D(b, o), Vector3(0.4, 0.52, 0.045) * k, 0.012)
	a.boya(SIVA, [40, 35, 40, 28][m % 4], 0.62, 0.05)
	a.yastik(b * Vector3(-0.155, 0.05, 0.026) * k + o, b * Vector3.RIGHT, b * Vector3.UP, 0.31 * k, 0.42 * k, 0.004, 0.004)
	a.boya(SIVA, [44, 46, 45, 44][m % 4], 0.42, 0.1)
	a.yastik(b * Vector3(-0.095, 0.05, 0.031) * k + o, b * Vector3.RIGHT, b * Vector3.UP, 0.19 * k, 0.2 * k, 0.004, 0.006)
	a.boya(SIVA, 28, 0.5, 0.05)
	a.torna([Vector2(0.0, 0.0), Vector2(0.062 * k, 0.0)], 10, Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5), b * Vector3(0, 0.33, 0.037) * k + o))


## İstif odun: iki kazık arasında yarma ve yuvarlak kütükler (2,0 × 1,2 × 0,9 m)
static func _odun(g: Ag) -> void:
	for sx: float in [-0.98, 0.98]:
		for sz: float in [-0.25, 0.25]:
			g.boya(KIRIS, 0, 0.45, 0.3)
			g.torna([Vector2(0.04, -0.3), Vector2(0.035, 1.3), Vector2(0.002, 1.31)], 6, Transform3D(Basis.IDENTITY, Vector3(sx, 0, sz)))
	var y := 0.09
	var s := 0
	while y < 1.12:
		var x := -0.86 + 0.08 * (s % 2)
		while x < 0.88:
			var r := g.g.randf_range(0.07, 0.105)
			var L := g.g.randf_range(0.76, 0.92)
			var t := Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, g.g.randf() * TAU), Vector3(x + r * 0.4, y, -L * 0.5 + g.g.randf_range(-0.03, 0.03)))
			g.boya(KIRIS, 0, g.g.randf_range(0.3, 0.6), 0.22)
			g.torna([Vector2(r, 0.0), Vector2(r * 0.94, L)], 7, t)
			g.boya(TAHTA, 0, g.g.randf_range(0.5, 0.75), 0.1)
			g.torna([Vector2(r * 0.94, L), Vector2(0.001, L + 0.004)], 7, t)
			g.torna([Vector2(0.001, -0.004), Vector2(r, 0.0)], 7, t)
			x += r * 1.95
		y += 0.165
		s += 1


## Avlu havuzu: mermer korkuluk taşları, içinde koyu su (2,4 × 2,4 × 0,8 m)
static func _havuz(g: Ag) -> void:
	for q in 4:
		var b := Basis(Vector3.UP, q * PI * 0.5)
		for m in 2:
			g.boya(MERMER, 0, 0.5 + 0.08 * m, 0.3)
			g.tas(Transform3D(b, b * Vector3(-0.6 + 1.2 * m, -0.2, 1.06)), Vector3(1.19, 0.92, 0.26), 0.03)
			g.boya(MERMER, 0, 0.56, 0.2)
			g.tas(Transform3D(b, b * Vector3(-0.6 + 1.2 * m, 0.7, 1.05)), Vector3(1.19, 0.11, 0.34), 0.03, true)
	g.boya(19, 33, 0.22, 0.3)
	g.dort(Vector3(-1.0, 0.56, 1.0), Vector3(1.0, 0.56, 1.0), Vector3(1.0, 0.56, -1.0), Vector3(-1.0, 0.56, -1.0))


# ================================================================ eski düz bitkiler

## Blok içindeki düz yeşil tarh, çalı ve parsel kutuları 192 m'lik ortak ağlardadır (mahalle_doku.gd _tarhlar): kendi semtlerimin
## üçgenleri süzülür, yerine kitin tarhı ve çalısı gelir. Ağaçları omurga yeniler (semt_bitki.gd). Çarpışması yoktu. Yüklemede bir kez.
const BITKI := {"Ayasofya çevresi": ["bostan_tarh60_marul", "esya_cali_a"], "Ayasofya meydanı": ["", "esya_ot_b"], "Augustaion": ["bostan_tarh60_lahana", "esya_cali_b"],
	"Akropolis bahçeleri": ["", "esya_cali_b"], "Mangana": ["", "esya_cali_a"], "Arkadianai": ["bostan_tarh60_marul", "esya_cali_b"], "Chalkoprateia": ["esya_komur_b", "esya_ot_c"]}
const ES := {"Milion ve Khalke": "Augustaion", "Hodegon ve Ahırkapı": "Arkadianai"}      # profil satırı ortak mahalleler
static var _bitki := 0

static func bitki_yenile(kok: Node3D) -> void:
	var m := IstMahalleDoku.aktif
	if m == null or not is_instance_valid(m) or m.sk == null or _bitki == m.get_instance_id():
		return
	_bitki = m.get_instance_id()
	var adlar: Array = BITKI.keys().filter(func(a: String) -> bool: return Bayrak.acik(a))
	for e: String in ES:
		if ES[e] in adlar:
			adlar.append(e)
	var hucre := {}                                          # 192 m'lik hücreler: semtlerin değdiği
	for i in range(-2, 2):
		for j in range(-3, 2):
			hucre[Vector2i(i, j)] = true
	var d := Diz.new()
	# ortak ağlar
	var isler: Array = []
	for n: Node in m.get_children():
		var mi := n as MeshInstance3D
		if mi == null or not mi.mesh is ArrayMesh or mi.mesh.get_surface_count() != 1:
			continue
		if mi.material_override == IstMahalleDoku._tarh_mat() and hucre.has(Vector2i(floori(mi.position.x / 192.0), floori(mi.position.z / 192.0))):
			isler.append([mi, mi.mesh.surface_get_arrays(0), mi.position])
	var mu := Mutex.new()
	var ele := func(q: int) -> void:
		var a: Array = isler[q][1]
		var o: Vector3 = isler[q][2]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			ix = a[Mesh.ARRAY_INDEX]
		var var_ := not ix.is_empty()
		var kal := PackedInt32Array()
		var ob := {}                                          # 1 m kare → sil
		var n := (ix.size() if var_ else v.size())
		for i in range(0, n, 3):
			var i0 := ix[i] if var_ else i
			var p := v[i0]
			var k := Vector2i(floori(p.x + o.x), floori(p.z + o.z))
			if not ob.has(k):
				mu.lock()
				var sil := semtte(k.x + 0.5, k.y + 0.5, adlar)
				mu.unlock()
				ob[k] = sil
			if not ob[k]:
				kal.append(i0)
				kal.append(ix[i + 1] if var_ else i + 1)
				kal.append(ix[i + 2] if var_ else i + 2)
		isler[q].append(kal if kal.size() < n else null)
	if not isler.is_empty():
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(ele, isler.size(), -1, true, "semt_bitki"))
	for q: Array in isler:
		if q[3] == null:
			continue
		var mi: MeshInstance3D = q[0]
		if (q[3] as PackedInt32Array).is_empty():
			mi.mesh = null
			continue
		var a: Array = q[1]
		a[Mesh.ARRAY_INDEX] = q[3]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(0, (mi.mesh as ArrayMesh).surface_get_material(0))
		mi.mesh = am
	# tarhların yeri: aynı 6 m'lik ızgara (mahalle_doku.gd, blok içi boşluklar)
	var sk: IstSokak = m.sk
	var ot := {}
	for j in range(1, sk.nz - 1, 3):
		var z := sk.cell_c(1, j).y
		if z < -420.0 or z > 200.0:
			continue
		for i in range(1, sk.nx - 1, 3):
			var c := sk.cell_c(i, j)
			if c.x < -270.0 or c.x > 230.0 or sk.occ[j * sk.nx + i] != 0 or not semtte(c.x, c.y, adlar):
				continue
			var bos := true
			for e: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
				bos = bos and sk.occ[(j + e.y) * sk.nx + i + e.x] == 0
			if not bos:
				continue
			var h := IstMahalleDoku._hs(float(i), float(j), 3)
			c += Vector2(IstMahalleDoku._hs(float(i), float(j), 5) - 0.5, IstMahalleDoku._hs(float(i), float(j), 6) - 0.5) * 1.6
			if h < 0.42 or h > 0.62 or yakin_ozel(c):
				continue
			var ad := String(IstGeo.mahalle(c.x, c.y).get("ad", ""))
			var kk := String(Bayrak.kok(ad)[0])
			var b: Array = BITKI.get(ES.get(kk, kk), ["", "esya_ot_b"])
			if h < 0.52:
				if b[0] != "":
					var t := yatik(c.x, c.y, rad_to_deg(h * 23.0), 1.7, 1.6, 0.0)
					t.basis = t.basis * Basis.from_scale(Vector3(0.56, 0.8, 0.52) if String(b[0]).begins_with("bostan") else Vector3.ONE)
					d.ekle(b[0], t, 0.45)
				continue
			if not ot.has(b[1]):
				ot[b[1]] = []
			for e in 3:
				var w := c + Vector2((e - 1) * 0.9, (e % 2) * 0.6).rotated(h * 23.0)
				ot[b[1]].append(yer(w.x, w.y, h * 9000.0 + e * 77.0, 0.0, 1.0 + 0.35 * sin(h * 900.0 + e)))
	for t: String in ot:
		serp(kok, t, ot[t], 90.0)
	d.bitir(kok)
	_oge_yenile(kok, m, adlar)


## Kendi kurduğum yapıların yakını: tarh ve çalı konmaz
static var dolu: Array = []            # [Vector2, yarıçap]

static func yakin_ozel(c: Vector2) -> bool:
	return dolu.any(func(q: Array) -> bool: return c.distance_to(q[0]) < float(q[1]))


## Harap meydan döşemesi: Mese'nin plak modülü (5 × 2,5 m) şaşırtmalı sıralarla. Yer yer sökülmüş: boşluk gürültü alanından gelir,
## kenarı kırık modül ve dökük taşla dağılır, içinde toprak ve ot görünür. A: yerel çerçeve (yalnız dönüş ve kök); r: yerel dikdörtgen.
## kot: sabit yükseklik (null: çizilen zemine yatık). bos: boş kalan pay
static func dose(kok: Node3D, A: Transform3D, r: Rect2, uygun: Callable, bos: float, kot: Variant, tohum: int) -> void:
	var yaw := rad_to_deg(A.basis.get_euler().y)
	var fn := FastNoiseLite.new()
	fn.seed = tohum
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.026                    # iri, az sayıda öbek: meydan tek döşeme okunsun
	fn.fractal_octaves = 2
	var g := RandomNumberGenerator.new()
	g.seed = tohum
	var l: Array = []
	var ns := PackedFloat32Array()
	var j := 0
	var z := r.position.y + 1.25
	while z < r.end.y - 1.0:
		var x := r.position.x + (2.5 if j % 2 == 0 else 5.0)
		if j % 2 == 1:
			l.append([Vector2(r.position.x + 1.25, z), 0.5])
		while x < r.end.x - 1.0:
			l.append([Vector2(x, z), 1.0 if x + 2.5 <= r.end.x + 0.05 else 0.5])
			x += 5.0
		z += 2.5
		j += 1
	var k: Array = []
	for q: Array in l:
		var p: Vector2 = q[0]
		if float(q[1]) < 1.0 and p.x > r.position.x + 2.0:
			p.x = r.end.x - 1.25
		var w := A * Vector3(p.x, 0, p.y)
		if not uygun.call(w.x, w.z):
			continue
		var n := fn.get_noise_2d(p.x, p.y)
		ns.append(n)
		k.append([p, w, float(q[1]), n])
	if k.is_empty():
		return
	ns.sort()
	var es := ns[int((ns.size() - 1) * bos)]
	var es2 := ns[int((ns.size() - 1) * minf(1.0, bos * 1.3 + 0.03))]
	# kopuk ada kalmasın: yarım plaklık karelerde bağlı öbekler; 16 plaktan küçüğü dizilmez
	var kare := {}
	for q: Array in k:
		if float(q[3]) >= es:
			for e: float in ([-1.25, 1.25] if float(q[2]) > 0.9 else [0.0]):
				kare[Vector2i(floori((q[0].x + e - r.position.x) / 2.5), floori((q[0].y - r.position.y) / 2.5))] = -1
	var obek: Array = []
	for b: Vector2i in kare:
		if int(kare[b]) >= 0:
			continue
		var sira: Array = [b]
		kare[b] = obek.size()
		var n := 0
		while n < sira.size():
			for e: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var c: Vector2i = sira[n] + e
				if kare.has(c) and int(kare[c]) < 0:
					kare[c] = obek.size()
					sira.append(c)
			n += 1
		obek.append(sira.size())
	var yl: Array = []
	for q: Array in k:
		var n: float = q[3]
		if n < es or int(obek[kare[Vector2i(floori((q[0].x + (1.25 if float(q[2]) > 0.9 else 0.0) - r.position.x) / 2.5), floori((q[0].y - r.position.y) / 2.5))]]) < 32:
			continue
		var kirik := n < es2 or g.randf() < 0.025
		var ad: String = (["yol_mese25_kr1", "yol_mese25_kr2"] if kirik else ["yol_mese25_a", "yol_mese25_b", "yol_mese25_c", "yol_mese25_d"])[g.randi() % (2 if kirik else 4)]
		var w: Vector3 = q[1]
		var t: Transform3D
		var ters := 180.0 if g.randf() < 0.5 else 0.0
		if kot == null:
			t = yatik(w.x, w.z, yaw + ters, 2.5 * float(q[2]), 1.25, 0.03)
		else:
			t = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw + ters)), Vector3(w.x, kot, w.z))
		t.basis = t.basis * Basis.from_scale(Vector3(float(q[2]), 1, 1))
		t.origin -= t.basis.x * 2.5
		yl.append([ad, t])
	yola_kat(kok, yl)
	# boşlukların içi ve kenarı: ot, kopmuş plak kırığı, çakıl
	var ot := {"ot_c_a": [], "ot_kuru_a": [], "ot_a_a": [], "esya_ot_b": [], "esya_tas_d": [], "esya_tas_e": [], "esya_tas_f": [], "esya_tas_a": []}
	for m in int(r.size.x * r.size.y * 0.5):
		var p := Vector2(r.position.x + g.randf() * r.size.x, r.position.y + g.randf() * r.size.y)
		var n := fn.get_noise_2d(p.x, p.y)
		var ic := n < es
		if g.randf() > (0.75 if ic else (0.45 if n < es2 else 0.14)):
			continue
		var w := A * Vector3(p.x, 0, p.y)
		if not uygun.call(w.x, w.z):
			continue
		var tas := g.randf() < (0.3 if ic else 0.02)
		var ad: String = ["esya_tas_d", "esya_tas_e", "esya_tas_f", "esya_tas_a"][g.randi() % 4] if tas else ["ot_c_a", "ot_kuru_a", "ot_a_a", "esya_ot_b"][mini(3, int(g.randf() * 4.0))]
		var olc := g.randf_range(0.8, 1.5) if tas or ad.begins_with("esya") else (g.randf_range(0.5, 1.0) if ic else g.randf_range(0.25, 0.45))
		var t := yer(w.x, w.z, g.randf() * 360.0, 0.0, olc)
		t.origin.y = zy(w.x, w.z) + 0.005 if ic or kot == null else float(kot) + 0.004
		ot[ad].append(t)
	for ad: String in ot:
		serp(kok, ad, ot[ad], 48.0)


## Basamaklı yokuş: kitin yokuş modülü (5 m'de 0,72 m) yol boyunca iki şerit, alçak uçtan yükseğe; çarpışma arazinin kendisi
static func yokus(kok: Node3D, yol: Array, w: float) -> void:
	var yl: Array = []
	var boy := 0.0
	for i in yol.size() - 1:
		boy += (yol[i] as Vector2).distance_to(yol[i + 1])
	var n := maxi(1, roundi(boy / 5.0))
	var nk: Array = []
	for k in n + 1:
		var u := boy * k / n
		var i := 0
		while i < yol.size() - 2 and u > (yol[i] as Vector2).distance_to(yol[i + 1]):
			u -= (yol[i] as Vector2).distance_to(yol[i + 1])
			i += 1
		nk.append((yol[i] as Vector2).lerp(yol[i + 1], clampf(u / (yol[i] as Vector2).distance_to(yol[i + 1]), 0.0, 1.0)))
	for k in n:
		var a: Vector2 = nk[k]
		var b: Vector2 = nk[k + 1]
		if zy(a.x, a.y) > zy(b.x, b.y):
			var c := a
			a = b
			b = c
		var yn := (b - a).normalized()
		var yan := Vector2(-yn.y, yn.x)
		for s: float in [-0.25, 0.25]:
			var pa := a + yan * w * s
			var pb := b + yan * w * s
			var ya := zy(pa.x, pa.y)
			var fark := zy(pb.x, pb.y) - ya
			var ol := clampf(fark / 0.72, 0.35, 1.4)
			yl.append([["yol_yokus25_a", "yol_yokus25_b", "yol_yokus25_c"][(k * 2 + int(s > 0.0)) % 3], Transform3D(Basis(Vector3(pb.x - pa.x, fark - 0.72 * ol, pb.y - pa.y) / 5.0, Vector3.UP * ol, Vector3(yan.x, 0, yan.y) * w * 0.5 / 2.5), Vector3(pa.x, ya + 0.02, pa.y))])
	yola_kat(kok, yl)


## Kuru taş set / bahçe duvarı dizisi: kitin 6 m'lik parçaları, her biri kendi yerinde zemine oturur; çarpışması arsa ile
static func kuru_duvar(kok: Node3D, d: Diz, noktalar: Array, parca: Array, kat := 1.0) -> void:
	if not arsa():
		return
	var n := 0
	for q: Array in noktalar:
		# [x, z, dönüş°]
		var b := Basis(Vector3.UP, deg_to_rad(q[2]))
		var u := b * Vector3(3.0, 0, 0)
		var ha := IstGeo.h(q[0] - u.x, q[1] - u.z)
		var hb := IstGeo.h(q[0] + u.x, q[1] + u.z)
		var ex := Vector3(u.x * 2.0, hb - ha, u.z * 2.0) / 6.0
		var x := Transform3D(Basis(ex, Vector3.UP * kat, b.z), Vector3(q[0], (ha + hb) * 0.5 - 0.06, q[1]))
		d.ekle(parca[n % parca.size()], x, 0.35 + 0.3 * absf(sin(float(q[0]) * 1.7 + float(q[1]))))
		carp(kok, Transform3D(Basis(ex.normalized(), b.z.cross(ex).normalized(), b.z), x.origin + Vector3(0, 0.55 * kat, 0)), Vector3(6.1, 1.25 * kat, 0.75))
		n += 1


## Kitin evi: kökü cephe önündeki zemine, altına taş kaide (yamaçta en alçak köşeye iner); kutusu yalnız arsa ile
static func ev(kok: Node3D, d: Diz, i: Is, parca: String, x: float, z: float, yaw: float, en: float, on: float, arka: float, h: float, ton := 0.5) -> void:
	if not arsa():
		return
	var t := yer(x, z, yaw)
	var f := t * Vector3(0, 0, on)
	var y := IstGeo.h(f.x, f.z) + 0.07
	t.origin.y = y
	var lo := y
	for a: float in [-1.0, 0.0, 1.0]:
		for b: float in [-arka, 0.0, on]:
			var q := t * Vector3(a * en, 0, b)
			lo = minf(lo, IstGeo.h(q.x, q.z))
	d.ekle(parca, t, ton)
	carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5 - (y - lo) * 0.5, (on - arka) * 0.5)), Vector3(en * 2.0, h + y - lo, on + arka))
	var dr := y - lo + 0.35
	if dr < 0.5:
		return
	i.ekle("kaide_%d_%d" % [int(x), int(z)], func(g: Ag) -> void:
		var s := {"tas": [0, 3, 1], "sira": [0.26, 0.38], "en": [0.4, 0.9], "kir": 0.32}
		for q: Array in [[0.0, Vector3(-en, -dr, on), en * 2.0], [PI, Vector3(en, -dr, -arka), en * 2.0], [PI * 0.5, Vector3(en, -dr, on), on + arka], [-PI * 0.5, Vector3(-en, -dr, -arka), on + arka]]:
			var es := g.x
			g.x = es * Transform3D(Basis(Vector3.UP, q[0]), q[1] + Basis(Vector3.UP, q[0]) * Vector3(0, 0, 0.03))
			g.orgu(q[2], dr, s)
			g.x = es, t, 30.0, 150.0)


## Doku bahçesinin (parlak yeşil tarh kutuları) yerine: aynı gövde çarpışmalarının yerinde kitin ağaçları
static func bahce(d: Diz, id: String, p: Vector3, gv: Array, agaclar: Array, tarh: Array) -> void:
	Kur.gizle(id)
	for k in gv.size():
		var g: Vector2 = gv[k]
		var q := Vector2(p.x + g.x, p.z + g.y)
		d.ekle(agaclar[k % agaclar.size()], yer(q.x, q.y, k * 133.0 + p.x, -0.05, 0.92 - 0.12 * k), 0.4 + 0.2 * k)
	for t: Array in tarh:
		# [parça, dx, dz, dönüş]
		d.ekle(t[0], yatik(p.x + float(t[1]), p.z + float(t[2]), t[3], 2.6, 2.6, 0.02) * Transform3D(Basis.IDENTITY.scaled(Vector3(0.86, 1.0, 0.86)), Vector3.ZERO), 0.5)


# ================================================================ Ayasofya çevresi

## Ayasofya'nın yerel çerçevesi (sehir.gd: +z batı/narteks, −z doğu/apsis, +x güney, −x kuzey)
static func aya_xf() -> Transform3D:
	for it: Dictionary in (IstSehir.active.get("items") if IstSehir.active != null else []):
		if String(it["id"]) == "ayasofya":
			return Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
	return Transform3D(Basis(Vector3.UP, -1.79768912955416), Vector3(0, 12.01, 0))


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	cevre(ebeveyn)
	if Bayrak.acik("Ayasofya meydanı"):
		meydan(ebeveyn)


static func cevre(kok: Node3D) -> void:
	var A := aya_xf()
	var d := Diz.new(SEMT)
	var i := Is.new()
	Kur.gizle("meydan_aya_cevre")
	var rng := RandomNumberGenerator.new()
	rng.seed = 537
	_doseme(kok, A)
	_atrium(kok, d, i, A)
	_vaftizhane(i, A)
	_hazine(i, A)
	_patrikhane(kok, d, i, A)
	_avlu(kok, d, i, A)
	_esnaf(kok, d, i, A, rng)
	duvar_kapla(i, [SEMT], {"tugla": 6, "tugla_n": 2, "tas": [0, 2, 3], "siva": 0.5, "kir": 0.22})
	d.bitir(kok)
	i.kos(kok)


## Yıpranmış mermer plak: Ayasofya eksenine dizili; gövdenin, atriumun iç göbeğinin ve öbür eserlerin altı boş bırakılır
static func _doseme(kok: Node3D, A: Transform3D) -> void:
	var ek: Array = []
	for it: Dictionary in (IstSehir.active.get("items") if IstSehir.active != null else []):
		var id := String(it["id"])
		var R := {"milion": 6.0, "khalke": 11.5, "zeuksippos": 14.0, "aya_irini": 19.0}
		if R.has(id):
			ek.append([Vector2(it["pos"].x, it["pos"].z), R[id]])
	var Ai := A.affine_inverse()
	var uygun := func(x: float, z: float) -> bool:
		if not doseli(x, z) or (x < -62.0 and absf(z) < 27.0) or (absf(x + 50.2) < 15.5 and absf(z - 46.9) < 21.8):
			return false
		var q := Ai * Vector3(x, 0, z)
		if (absf(q.x) < 19.5 and q.z > -29.0 and q.z < 27.0) or (q.x > 34.5 and q.x < 43.5 and q.z > -23.0 and q.z < 11.0):
			return false
		for e: Array in ek:
			if Vector2(x, z).distance_to(e[0]) < float(e[1]):
				return false
		return true
	dose(kok, A, Rect2(-75, -105, 150, 180), uygun, 0.13, null, 9)


## Döşeli alan: Ayasofya, Patrikhane ve kuzey düzlüğü; ev, sokak ve yamaç dışarıda
static func doseli(x: float, z: float) -> bool:
	if Vector2(x, z).length() > 66.0 and not (x > -62.0 and x < 48.0 and z > -98.0 and z < 0.0):
		return false
	for q: Vector2 in [Vector2.ZERO, Vector2(2.0, 0), Vector2(-2.0, 0), Vector2(0, 2.0), Vector2(0, -2.0)]:
		if occ(x + q.x, z + q.y) not in [0, 3]:
			return false
	return occ(x, z) == 3 or not sehirde()


## Yol, meydan ve avlu hücresini şehrin kendi sokak döşemesi örter; eserin ayrılmış alanı (3) buranın işidir
static func sehirde() -> bool:
	var m := IstMahalleDoku.aktif
	return m != null and is_instance_valid(m) and m.sk != null


## Sokak verisinin hücre türü (1 yol, 2 ev payı, 3 yasak, 4 su/dış, 5 meydan, 6 avlu); şehir kurulu değilse 0
static func occ(x: float, z: float) -> int:
	var m := IstMahalleDoku.aktif
	if m == null or not is_instance_valid(m) or m.sk == null:
		return 0
	return m.sk.cell(x, z)


const Y0 := 0.14        # avlu tabanı (yerel): çizilen zeminin hemen üstü


static func _atrium(kok: Node3D, d: Diz, i: Is, A: Transform3D) -> void:
	var tugla := {"tugla": 7, "tugla_n": 4, "siva": 0.5, "sira": [0.28, 0.4], "en": [0.45, 0.95], "kir": func(_x: float, y: float) -> float: return 0.34 - 0.05 * y if y < 4.0 else 0.2 + 0.05 * y}
	# güney ve batı duvarı sağlam, kuzey duvarı yıkık (yarım kalmış revak)
	i.ekle("atrium_guney", func(a: Ag) -> void:
		a.duvar(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(22.4, Y0, 38.0)), 25.8, 6.3, 0.8, tugla), A, 34.0)
	i.ekle("atrium_bati", func(a: Ag) -> void:
		var kapi := tugla.duplicate()
		a.duvar(Transform3D(Basis(Vector3.UP, PI), Vector3(22.0, Y0, 63.4)), 17.5, 6.3, 0.8, tugla)
		kapi["kir"] = 0.25
		a.duvar(Transform3D(Basis(Vector3.UP, PI), Vector3(-4.5, Y0, 63.4)), 17.5, (func(x: float) -> float: return 6.3 if x < 7.0 else maxf(3.3, 6.3 - (x - 7.0) * 0.55 + sin(x * 2.3) * 0.35)), 0.8, kapi), A, 34.0)
	i.ekle("atrium_kuzey", func(a: Ag) -> void:
		var y := tugla.duplicate()
		y["siva"] = 0.12
		a.duvar(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-22.4, Y0, 38.0)), 25.8, (func(x: float) -> float: return 3.2 + 1.5 * absf(sin(x * 0.21 + 0.6)) + 0.5 * sin(x * 1.7) + (1.6 if x < 4.0 else 0.0)), 0.8, y), A, 34.0)
	# revak: güney kanadı on göz, batı kanadının güney yarısı beş göz, kuzey yarısı iki göz
	var gun := A * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(22.0, Y0, 38.6))
	_revak(kok, d, gun, 10)
	_revak(kok, d, A * Transform3D(Basis(Vector3.UP, PI), Vector3(18.4, Y0, 63.0)), 5)
	_revak(kok, d, A * Transform3D(Basis(Vector3.UP, PI), Vector3(-5.0, Y0, 63.0)), 2)
	# kuzey kanadı: yalnız sütunlar; kimi ayakta, kimi kırık, kimi yerde
	i.ekle("atrium_sutun", func(a: Ag) -> void:
		var boy := [3.62, 3.62, 1.5, 3.62, 0.9, 2.3, 0.7, 1.7]
		for k in boy.size():
			var p := Vector3(-19.0, Y0, 39.6 + k * 3.0)
			a.boya(MERMER, 0, 0.5 + a.g.randf_range(-0.1, 0.12), 0.18)
			a.sutun(Transform3D(Basis(Vector3.UP, k * 0.7), p), 0.3, boy[k], boy[k] < 3.0)
		a.boya(MERMER, 0, 0.52, 0.22)
		a.tambur(Transform3D(Basis(Vector3.UP, 0.5), Vector3(-15.6, Y0, 46.2)), 0.29, 2.1)
		a.tambur(Transform3D(Basis(Vector3.UP, -0.9), Vector3(-16.6, Y0, 52.6)), 0.29, 1.4)
		a.tas(Transform3D(Basis(Vector3.UP, 0.8) * Basis(Vector3.RIGHT, 0.2), Vector3(-14.9, Y0 - 0.05, 53.9)), Vector3(0.8, 0.42, 0.8), 0.06)
		for k in 14:
			a.boya([0, 2, 3, 5][k % 4], 0, 0.5, 0.25)
			a.tas(Transform3D(Basis(Vector3.UP, a.g.randf() * TAU), Vector3(-20.6 + a.g.randf() * 1.6, Y0 - 0.06, 44.0 + a.g.randf() * 17.0)), Vector3(0.3 + a.g.randf() * 0.3, 0.16 + a.g.randf() * 0.18, 0.25 + a.g.randf() * 0.2), 0.05)
		, A, 30.0, 160.0)
	for k in 8:
		carp(kok, A * Transform3D(Basis.IDENTITY, Vector3(-19.0, Y0 + 1.0, 39.6 + k * 3.0)), Vector3(0.66, 2.0, 0.66))
	carp(kok, A * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-15.6, Y0 + 0.28, 46.2)), Vector3(2.1, 0.56, 0.56))
	carp(kok, A * Transform3D(Basis(Vector3.UP, -0.9), Vector3(-16.6, Y0 + 0.28, 52.6)), Vector3(1.4, 0.56, 0.56))
	# propylon: iki ayak, tuğla kemer, kiremit çatı
	i.ekle("propylon", func(a: Ag) -> void:
		var dl := {"x": 4.5, "s": 4.7, "r": 2.5}
		a.duvar(Transform3D(Basis.IDENTITY, Vector3(-4.5, Y0, 63.4)), 9.0, 8.9, 3.0, {"tugla": 6, "tugla_n": 4, "siva": 0.35, "sira": [0.34, 0.46], "en": [0.5, 1.0], "delik": [dl], "kemer_t": 0.62, "sove": [4, 4], "kir": func(_x: float, y: float) -> float: return 0.18 + 0.03 * y})
		a.boya(MERMER, 0, 0.5, 0.2)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				a.tas(Transform3D(Basis.IDENTITY, Vector3(sx * 3.4, Y0 + 4.5, 63.4 + sz * 1.42)), Vector3(2.3, 0.26, 0.42), 0.04, true)
		_besik(a, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, Y0 + 9.0, 63.4)), 3.7, 9.6, 2.0), A, 40.0)
	# phiale: sekizgen mermer havuz, sekiz ince sütun, kurşun kubbecik
	i.ekle("phiale", func(a: Ag) -> void:
		var o := Vector3(0, Y0, 51.0)
		a.boya(MERMER, 0, 0.48, 0.12)
		a.torna([Vector2(3.42, 0), Vector2(3.42, 0.14), Vector2(3.18, 0.17), Vector2(3.14, 0.72), Vector2(3.26, 0.78), Vector2(3.26, 0.9), Vector2(2.9, 0.9), Vector2(2.86, 0.62)], 8, Transform3D(Basis.IDENTITY, o))
		a.boya(YANIK, 39, 0.75, 0.1)
		a.torna([Vector2(2.9, 0.64), Vector2(0.02, 0.64)], 8, Transform3D(Basis.IDENTITY, o))
		a.boya(MERMER, 0, 0.5, 0.1)
		a.torna([Vector2(0.42, 0.6), Vector2(0.3, 0.8), Vector2(0.2, 1.35), Vector2(0.55, 1.5), Vector2(0.62, 1.62), Vector2(0.5, 1.6), Vector2(0.02, 1.58)], 12, Transform3D(Basis.IDENTITY, o))
		for k in 8:
			var e := Vector3(sin(TAU * k / 8.0), 0, cos(TAU * k / 8.0))
			a.boya(MERMER, 0, 0.44 + 0.03 * (k % 4), 0.12)
			a.sutun(Transform3D(Basis(Vector3.UP, TAU * k / 8.0), o + e * 2.95 + Vector3(0, 0.9, 0)), 0.15, 2.7)
		a.boya(MERMER, 0, 0.46, 0.16)
		a.torna([Vector2(2.7, 3.6), Vector2(3.3, 3.6), Vector2(3.3, 3.9), Vector2(3.5, 4.02), Vector2(3.5, 4.12)], 8, Transform3D(Basis.IDENTITY, o))
		_kursun(a, Transform3D(Basis.IDENTITY, o + Vector3(0, 4.1, 0)), 3.45, 1.7, 8), A, 40.0)
	carp(kok, A * Transform3D(Basis.IDENTITY, Vector3(0, Y0 + 0.45, 51.0)), Vector3(5.2, 0.9, 5.2))
	carp(kok, A * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, Y0 + 0.45, 51.0)), Vector3(5.2, 0.9, 5.2))


## Kitin saray revağı: göz başına bir dam dilimi ve bir sütun, iki uçta kapanış
static func _revak(kok: Node3D, d: Diz, xf: Transform3D, goz: int) -> void:
	for k in goz:
		d.ekle("saray_avlu24", xf * Transform3D(Basis.IDENTITY, Vector3(k * 2.4, 0, 0)), 0.42 + 0.05 * (k % 3))
	for k in goz + 1:
		d.ekle("saray_sutun30_" + ("a" if k % 3 else "b"), xf * Transform3D(Basis.IDENTITY, Vector3(k * 2.4, 0, 3.0)), 0.4 + 0.08 * (k % 4))
		carp(kok, xf * Transform3D(Basis.IDENTITY, Vector3(k * 2.4, 1.2, 3.0)), Vector3(0.62, 2.4, 0.62))
	d.ekle("saray_avlu24_uc", xf)
	d.ekle("saray_avlu24_uc", xf * Transform3D(Basis.IDENTITY, Vector3(goz * 2.4, 0, 0)))


## Beşik çatı: mahya yerel x boyunca, boy (x) × derinlik (z), merkez taban
static func _besik(a: Ag, xf: Transform3D, der: float, boy: float, h: float, p := 21) -> void:
	var es := a.x
	a.x = es * xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	var w := boy
	a.x = a.x * Transform3D(Basis.IDENTITY, Vector3(-w * 0.5, 0, 0))
	a.kiremit(w, -0.12, der * 0.5 + 0.25, h, 0.0, p)
	a.x = a.x * Transform3D(Basis(Vector3.UP, PI), Vector3(w, 0, 0))
	a.kiremit(w, -0.12, der * 0.5 + 0.25, h, 0.0, p)
	# mahya kiremitleri ve iki alınlık
	for k in int(w / 0.5):
		a.boya(KIREMIT, 21 + k % 5, 0.5, 0.15)
		a.torna([Vector2(0.13, 0), Vector2(0.1, 0.54)], 6, Transform3D(Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), Vector3(k * w / int(w / 0.5), h + 0.03, 0)))
	for u: float in [0.0, 1.0]:
		var e2 := a.x
		a.x = a.x * Transform3D(Basis(Vector3.UP, PI * 0.5 if u > 0.5 else -PI * 0.5), Vector3(w * u + (0.0 if u > 0.5 else 0.0), 0, 0))
		a.boya(5, 0, 0.45, 0.25)
		var hd := der * 0.5
		a.dort(Vector3(-hd, -0.1, -0.18), Vector3(hd, -0.1, -0.18), Vector3(0.01, h - 0.05, -0.18), Vector3(-0.01, h - 0.05, -0.18))
		a.x = e2
	a.x = es


## Kurşun örtü: yarım elips kubbe, dilim dilim ek yeri kabarık
static func _kursun(a: Ag, xf: Transform3D, r: float, h: float, dilim: int) -> void:
	a.boya(11, 39, 0.42, 0.12)
	var pr: Array = [Vector2(r + 0.12, -0.06), Vector2(r + 0.12, 0.05)]
	for k in 9:
		var t := PI * 0.5 * k / 8.0
		pr.append(Vector2(maxf(0.02, cos(t) * r), 0.05 + sin(t) * h))
	a.torna(pr, maxi(16, dilim * 2), xf)
	for k in dilim:
		var t := Transform3D(Basis(Vector3.UP, TAU * k / dilim), Vector3.ZERO)
		a.boya(11, 39, 0.3, 0.2)
		for m in 7:
			var t0 := PI * 0.5 * m / 7.4
			var t1 := PI * 0.5 * (m + 1) / 7.4
			var p0 := Vector3(0, 0.05 + sin(t0) * h, cos(t0) * r)
			var p1 := Vector3(0, 0.05 + sin(t1) * h, cos(t1) * r)
			var es := a.x
			a.x = es * xf * t
			var o := (Vector3(0, p0.y / (h * h), p0.z / (r * r))).normalized() * 0.07
			a.dort(p0 + Vector3(-0.06, 0, 0) - o * 0.3, p0 + o, p1 + o, p1 + Vector3(-0.06, 0, 0) - o * 0.3)
			a.dort(p0 + o, p0 + Vector3(0.06, 0, 0) - o * 0.3, p1 + Vector3(0.06, 0, 0) - o * 0.3, p1 + o)
			a.x = es


## Düzgün çokgen kule: R köşe yarıçapı; yuz: yüz numarası → delik listesi
static func _cokgen(a: Ag, o: Vector3, R: float, nn: int, h: float, s: Dictionary, yuz: Callable, T := 0.5, ilk := 0.0) -> void:
	var ap := R * cos(PI / nn)
	var w := 2.0 * R * sin(PI / nn)
	for k in nn:
		var am := ilk + TAU * (k + 0.5) / nn
		var es := a.x
		a.x = es * Transform3D(Basis(Vector3.UP, am), o + Vector3(sin(am), 0, cos(am)) * ap) * Transform3D(Basis.IDENTITY, Vector3(-w * 0.5, 0, 0))
		var s2 := s.duplicate()
		var dl: Array = yuz.call(k)
		s2["delik"] = dl
		s2["iki"] = false
		a.orgu(w, h, s2)
		for d: Dictionary in dl:
			a.kemer(d, T, s2)
			a.esik(d, T)
		a.x = es


static func _vaftizhane(i: Is, A: Transform3D) -> void:
	i.ekle("vaftizhane", func(a: Ag) -> void:
		var o := Vector3(35.0, IstGeo.h((A * Vector3(35, 0, 30)).x, (A * Vector3(35, 0, 30)).z) - A.origin.y - 0.1, 30.0)
		var s := {"tugla": 6, "tugla_n": 5, "sira": [0.3, 0.4], "en": [0.4, 0.9], "kemer_t": 0.4, "siva": 0.6, "kir": func(_x: float, y: float) -> float: return clampf(0.4 - 0.1 * y, 0.12, 0.4)}
		_cokgen(a, o, 5.92, 8, 8.0, s, func(k: int) -> Array: return [{"x": 2.265, "y0": 4.3, "s": 5.7, "r": 0.62}] if k != 5 else [{"x": 2.265, "s": 2.3, "r": 0.85}], 0.6)
		a.boya(MERMER, 0, 0.42, 0.3)
		a.torna([Vector2(5.9, 7.95), Vector2(6.25, 8.1), Vector2(6.25, 8.3), Vector2(5.6, 8.35)], 8, Transform3D(Basis.IDENTITY, o))
		a.boya(5, 0, 0.45, 0.2)
		_cokgen(a, o + Vector3(0, 8.3, 0), 4.3, 8, 1.9, {"tugla": 1, "tugla_n": 6, "sira": [0.3, 0.36], "kir": 0.2, "kemer_t": 0.25}, func(_k: int) -> Array: return [{"x": 1.645, "y0": 0.5, "s": 1.1, "r": 0.32}], 0.3)
		_kursun(a, Transform3D(Basis(Vector3.UP, PI / 8.0), o + Vector3(0, 10.2, 0)), 4.35, 2.9, 8), A, 45.0)


## Skeuophylakion (hazine kulesi): yuvarlak tuğla gövde, basık kurşun külah
static func _hazine(i: Is, A: Transform3D) -> void:
	i.ekle("hazine", func(a: Ag) -> void:
		var w := A * Vector3(-37, 0, -30)
		var o := Vector3(-37.0, IstGeo.h(w.x, w.z) - A.origin.y - 0.1, -30.0)
		_cokgen(a, o, 6.66, 14, 10.0, {"tugla": 7, "tugla_n": 5, "sira": [0.32, 0.42], "en": [0.5, 1.0], "kemer_t": 0.4, "siva": 0.42, "kir": func(_x: float, y: float) -> float: return clampf(0.42 - 0.08 * y, 0.14, 0.42)},
			func(k: int) -> Array: return [{"x": 1.48, "y0": 6.4, "s": 7.7, "r": 0.5}, {"x": 1.48, "y0": 1.0, "s": 2.6, "r": 0.62}] if k % 2 == 0 else [], 0.55)
		a.boya(MERMER, 0, 0.42, 0.3)
		a.torna([Vector2(6.6, 9.95), Vector2(7.0, 10.1), Vector2(7.0, 10.3), Vector2(6.4, 10.34)], 14, Transform3D(Basis.IDENTITY, o))
		_kursun(a, Transform3D(Basis.IDENTITY, o + Vector3(0, 10.25, 0)), 6.9, 2.6, 14), A, 45.0)


## Patrikhane: iki kat, kireçli açık sıva altından tuğla ve taş, zemin katı kemerli; arka yüz (güney) pencereli
static func _patrikhane(kok: Node3D, d: Diz, i: Is, A: Transform3D) -> void:
	var yy := 0.1
	var s := {"tugla": 6, "tugla_n": 3, "sira": [0.3, 0.4], "en": [0.45, 0.95], "siva": 0.8, "kemer_t": 0.36, "iki": false, "kir": func(_x: float, y: float) -> float: return clampf(0.42 - 0.12 * y, 0.08, 0.42)}
	var alt: Array = []
	var ust: Array = []
	for k in 9:
		alt.append({"x": 2.4 + k * 3.9, "s": 2.7, "r": 1.25})
		ust.append({"x": 2.4 + k * 3.9, "y0": 5.5, "s": 6.9, "r": 0.52})
	i.ekle("patrikhane_bati", func(a: Ag) -> void:
		a.x = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(34.5, yy, -24.0))
		var s2 := s.duplicate()
		s2["delik"] = alt + ust
		a.orgu(36.0, 9.1, s2)
		for q: Dictionary in alt:
			a.kemer(q, 1.1, s2)
			a.esik(q, 1.1, true, 12, 8)
			# kemer altında kapı kanadı ya da örülmüş göz
			if int(q["x"]) % 3 == 0:
				a.boya(TAHTA, 19, 0.45, 0.3)
				for t in 5:
					a.yastik(Vector3(float(q["x"]) - 0.78 + t * 0.31, 0.02, -1.06), Vector3.RIGHT, Vector3.UP, 0.3, 2.5, 0.04, 0.012)
		for q: Dictionary in ust:
			a.kemer(q, 0.5, s2)
			a.esik(q, 0.5)
		a.boya(MERMER, 0, 0.5, 0.2)
		for k in 24:
			a.tas(Transform3D(Basis.IDENTITY, Vector3(0.75 + k * 1.5, 4.55, 0.02)), Vector3(1.48, 0.2, 0.24), 0.03, true), A, 40.0)
	i.ekle("patrikhane_dogu", func(a: Ag) -> void:
		a.x = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(43.5, yy, 12.0))
		var s2 := s.duplicate()
		s2["delik"] = ust
		a.orgu(36.0, 9.1, s2)
		for q: Dictionary in ust:
			a.kemer(q, 0.5, s2)
			a.esik(q, 0.5)
		a.x = Transform3D(Basis(Vector3.UP, PI), Vector3(43.5, yy, -24.0))
		var uc := s.duplicate()
		uc["delik"] = [{"x": 4.5, "y0": 5.5, "s": 6.9, "r": 0.52}]
		a.orgu(9.0, 9.1, uc)
		a.kemer(uc["delik"][0], 0.5, uc)
		a.esik(uc["delik"][0], 0.5)
		a.x = Transform3D(Basis.IDENTITY, Vector3(34.5, yy, 12.0))
		a.orgu(9.0, 9.1, uc)
		a.kemer(uc["delik"][0], 0.5, uc)
		a.esik(uc["delik"][0], 0.5), A, 40.0)
	i.ekle("patrikhane_cati", func(a: Ag) -> void:
		_besik(a, Transform3D(Basis.IDENTITY, Vector3(39.0, yy + 9.25, -6.0)), 9.4, 36.6, 2.5, 22), A, 0.0)
	# Patrikhane avlusunun servileri (gövdeleri katı)
	for p: Vector2 in [Vector2(29.5, 14.0), Vector2(30.5, 20.0), Vector2(49.0, -20.0), Vector2(49.5, -9.0), Vector2(49.0, 3.0), Vector2(48.5, 14.0)]:
		agac(kok, d, "servi_a" if int(p.y) % 2 == 0 else "servi_b", A * Vector3(p.x, 0, p.y), p.y * 20.0, 0.85 + 0.02 * absf(p.y), 0.24)


## Ağaç: kit ağacı, gövdesi katı (yalnız --semt-arsa ile dizilir)
static func agac(kok: Node3D, d: Diz, ad: String, p: Vector3, yaw: float, olcek := 1.0, r := 0.22) -> void:
	if not arsa():
		return
	d.ekle(ad, yer(p.x, p.z, yaw, -0.05, olcek), 0.35 + absf(sin(p.x * 3.1 + p.z)) * 0.4)
	carp(kok, Transform3D(Basis.IDENTITY, Vector3(p.x, IstGeo.h(p.x, p.z) + 1.2, p.z)), Vector3(r * 2.0, 2.4, r * 2.0))


## Kuzey avlu duvarı, kapı ayakları, güneydoğu duvarı: eski çarpışma kutularının yüzünde (kalınlık 0,8 m)
static func _avlu(_kok: Node3D, _d: Diz, i: Is, A: Transform3D) -> void:
	var par := [[Vector2(-28.0, 30.0), Vector2(-54.0, 30.0)], [Vector2(-54.0, 30.0), Vector2(-54.0, 4.0)], [Vector2(-54.0, -6.0), Vector2(-54.0, -20.0)], [Vector2(-28.0, -38.0), Vector2(-46.0, -46.0)]]
	for k in par.size():
		var p: Vector2 = par[k][0]
		var q: Vector2 = par[k][1]
		i.ekle("avlu_duvari_%d" % k, func(a: Ag) -> void:
			var L := p.distance_to(q)
			var n := maxi(1, int(L / 8.0))
			var yaw := atan2(-(q.y - p.y), q.x - p.x)
			for m in n:
				var b := p.lerp(q, float(m) / n)
				var o := p.lerp(q, (m + 0.5) / n)
				var w := A * Vector3(o.x, 0, o.y)
				var y := IstGeo.h(w.x, w.z) - A.origin.y - 0.15
				a.duvar(Transform3D(Basis(Vector3.UP, yaw), Vector3(b.x, y, b.y)), L / n + 0.02, 3.5 + 0.25 * sin(m * 2.1 + k), 0.8, {"tugla": 7, "tugla_n": 3, "tas": [0, 2, 3, 0], "siva": 0.45, "tepe_kat": 2, "kir": func(_x: float, yk: float) -> float: return 0.42 - 0.08 * yk}), A, 32.0)
	i.ekle("avlu_kapisi", func(a: Ag) -> void:
		for z: float in [4.0, -6.0]:
			var w := A * Vector3(-54, 0, z)
			var y := IstGeo.h(w.x, w.z) - A.origin.y - 0.1
			for k in 7:
				a.boya([MERMER, 0, 1][k % 3], 0, 0.45 + a.g.randf() * 0.14, 0.2)
				a.tas(Transform3D(Basis(Vector3.UP, a.g.randf_range(-0.02, 0.02)), Vector3(-54.0, y + k * 0.62, z)), Vector3(1.4 - 0.02 * (k % 2), 0.61, 1.4 - 0.02 * ((k + 1) % 2)), 0.04, true)
			a.boya(MERMER, 0, 0.55, 0.2)
			a.tas(Transform3D(Basis.IDENTITY, Vector3(-54.0, y + 4.32, z)), Vector3(1.7, 0.26, 1.7), 0.05, true), A, 40.0)
	i.ekle("khalke_duvari", func(a: Ag) -> void:
		var p := Vector2(29.0, -30.0)
		var q := Vector2(45.0, -34.0)
		var L := p.distance_to(q)
		var dn := (q - p) / L
		var yan := Vector2(-dn.y, dn.x) * -1.0
		var b := p + yan * -0.4
		a.duvar(Transform3D(Basis(Vector3.UP, atan2(-dn.y, dn.x)), Vector3(36.9 - dn.x * L * 0.5, -1.0, -32.39 - dn.y * L * 0.5)), L, (func(x: float) -> float: return 6.2 - 1.2 * absf(sin(x * 0.5)) - 0.12 * x), 0.8, {"tugla": 3, "tugla_n": 4, "siva": 0.2, "kir": 0.24})
		b = b, A, 34.0)


## Mumcu ve ikonacı sıraları: narteksin iki yanı, kuzey avlu duvarının dış yüzü; dilenci oturağı, mezar taşı, kuşatma yığını
static func _esnaf(kok: Node3D, d: Diz, i: Is, A: Transform3D, rng: RandomNumberGenerator) -> void:
	if not arsa():
		return
	# kuzey avlu duvarına yapışık barakalar (duvar yüzü yerel x −54,4; dışa −x)
	var sira: Array = []
	for k in 5:
		sira.append([A * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-54.42, 0, 27.0 - k * 4.1)), k])
	for k in 3:
		sira.append([A * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-54.42, 0, -8.6 - k * 4.1)), k + 5])
	# atriumun batı duvarının dış yüzü (meydana bakan)
	for k in 3:
		sira.append([A * Transform3D(Basis.IDENTITY, Vector3(8.0 + k * 4.3, 0, 63.82)), k + 8])
	for r: Array in sira:
		var t: Transform3D = r[0]
		t.origin.y = IstGeo.h(t.origin.x, t.origin.z)
		_baraka(kok, d, i, t, int(r[1]), rng)


## Tek baraka: iki direk, tahta ya da bez saçak, tezgâh, asılı mum ya da ikona. Yerel: duvar z 0, +z sokak, x ortada
static func _baraka(kok: Node3D, d: Diz, i: Is, t: Transform3D, k: int, rng: RandomNumberGenerator) -> void:
	var on := t * Vector3(0, 0, 1.2)
	var y := minf(t.origin.y, IstGeo.h(on.x, on.z))
	t.origin.y = y + 0.03
	var tur := k % 3
	d.ekle(["carsi_tente24_d", "carsi_tente24_c", "carsi_tente24_b"][tur], t * Transform3D(Basis.IDENTITY.scaled(Vector3(1.25, 1.0, 1.15)), Vector3.ZERO), rng.randf_range(0.3, 0.7))
	d.ekle(["carsi_tezgah20_c", "carsi_tezgah20_d"][k % 2], t * Transform3D(Basis.IDENTITY, Vector3(-0.2, 0, 0.62)), rng.randf_range(0.3, 0.7))
	carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(-0.2, 0.5, 0.98)), Vector3(2.04, 1.0, 0.72))
	for m in 3:
		d.ekle("carsi_asili_mum", t * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), Vector3(-0.85 + m * 0.75, 2.24, 0.75)), rng.randf_range(0.4, 0.8))
	if tur != 1:
		d.ekle("dini_ikon_nisi", t * Transform3D(Basis.IDENTITY, Vector3(0.9, 1.0, 0.0)), 0.5)
	i.ekle("ikona_%d" % k, func(a: Ag) -> void:
		# tezgâhın arkasında dizili ikona tahtaları (altın yaldız zemin, koyu çerçeve)
		for m in 4:
			_ikona(a, Vector3(-0.95 + m * 0.5, 1.02, 0.1), Basis(Vector3.RIGHT, -0.16), m)
		for sx: float in [-1.0, 1.0]:
			a.boya(KIRIS, 0, 0.5, 0.25)
			a.tas(Transform3D(Basis(Vector3.UP, 0.1 * sx), Vector3(sx * 1.45, 0, 1.45)), Vector3(0.11, 2.2, 0.11), 0.02)
		, t, 0.0, 70.0)
	for sx: float in [-1.0, 1.0]:
		carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(sx * 1.45, 1.1, 1.45)), Vector3(0.12, 2.2, 0.12))


# ================================================================ Ayasofya önündeki meydan

const MEYDAN := Rect2(-118.0, -25.0, 55.0, 50.0)

static func meydan(kok: Node3D) -> void:
	Kur.gizle("meydan_aya")
	var d := Diz.new("Ayasofya meydanı")
	var i := Is.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 532
	var y := IstGeo.h(-90.5, 0.0) + 0.1
	dose(kok, Transform3D.IDENTITY, MEYDAN, func(_x: float, _z: float) -> bool: return true, 0.14, y, 10)
	# kenar taşı
	for a in 11:
		for s: float in [-1.0, 1.0]:
			d.ekle("yol_meydan_kenar", Transform3D(Basis(Vector3.UP, 0.0 if s < 0.0 else PI), Vector3(MEYDAN.position.x + a * 5.0 + (0.0 if s < 0.0 else 5.0), y - 0.004, s * 25.45)), 0.45)
	for b in 10:
		d.ekle("yol_meydan_kenar", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(MEYDAN.position.x - 0.45, y - 0.004, MEYDAN.position.y + b * 5.0 + 5.0)), 0.45)
	if arsa():
		# kuzey kenarı: eski çeşmenin yerinde kitin çeşmesi, mermer sekiler; doğuda, propylona inen yolun iki yanında kırık sütun dizisi
		d.ekle("su_cesme_a", Transform3D(Basis.IDENTITY, Vector3(-109.0, y, -23.6)), 0.5)
		carp(kok, Transform3D(Basis.IDENTITY, Vector3(-109.0, y + 1.2, -23.3)), Vector3(2.4, 2.4, 1.5))
		i.ekle("meydan_tas", func(a: Ag) -> void:
			for k in 4:
				_seki(a, Transform3D(Basis.IDENTITY, Vector3(-100.0 + k * 9.0, y, -24.0)), 2.6)
			var boy := [2.4, 0.9, 3.5, 1.6]
			for k in 4:
				a.boya(MERMER, 0, 0.46 + 0.05 * (k % 3), 0.16)
				a.sutun(Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(-66.2, y, [-20.5, -14.5, 21.0, 15.0][k])), 0.34, boy[k], true)
			a.tambur(Transform3D(Basis(Vector3.UP, 1.1), Vector3(-68.9, y, -17.6)), 0.33, 2.2), Transform3D.IDENTITY, 35.0, 180.0)
		for k in 4:
			carp(kok, Transform3D(Basis.IDENTITY, Vector3(-100.0 + k * 9.0, y + 0.24, -24.0)), Vector3(2.6, 0.48, 0.6))
			carp(kok, Transform3D(Basis.IDENTITY, Vector3(-66.2, y + 0.9, [-20.5, -14.5, 21.0, 15.0][k])), Vector3(0.9, 1.8, 0.9))
		carp(kok, Transform3D(Basis(Vector3.UP, 1.1), Vector3(-68.9, y + 0.3, -17.6)), Vector3(2.2, 0.6, 0.62))
	d.bitir(kok)
	i.kos(kok)


## Mermer seki: iki ayak, kalın plak
static func _seki(a: Ag, t: Transform3D, w: float) -> void:
	for sx: float in [-1.0, 1.0]:
		a.boya(MERMER, 0, 0.42, 0.3)
		a.tas(t * Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.5 - 0.3), 0, 0)), Vector3(0.3, 0.34, 0.48), 0.04)
	a.boya(MERMER, 0, 0.54, 0.14)
	a.tas(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.33, 0)), Vector3(w, 0.15, 0.6), 0.035, true)

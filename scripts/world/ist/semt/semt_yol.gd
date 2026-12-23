extends Node3D
## Şehrin sokak döşemesi (şehir dalgası, yazan S1): P15'in yol modülleri v2 sokaklarının eksenine dizilir. class_name YOK.
##
## Yalnız görünüş, yalnız --semt açık olan mahallede. Çarpışma, yürüme yüzeyi ve sokak verisi değişmez; tohum sokak ve modül
## sırasından gelir, oyunun RNG'sine dokunulmaz.
##   Oturma: her modül dört köşesinin zemin yüksekliğine düzlemle oturur (boyuna ve enine eğim). Derzler zemin boyasının altına
##   iner: aradan toprak görünür. Kavşakta modülü hücrenin sahibi olan sokak döşer (IstSokak.rid), ikinci sokak binmez.
##   Kademe: k0 16 m'lik kareler (KD0), k1 48 m'lik (KD1), k2 144 m'lik (KD2). Her kare tek ağdır (tek çizim); alt kademesi
##   kurulu kareyi üst kademe çizmez. Birleştirme dizi işlemidir (yerel kod), ana iş parçacığında bir karede bir ağ.
##   Tür: semt profilinin "zemin" ağırlıkları (plak, kirik_plak, doseme, basamak; toprak ve camur döşenmez), yoksa SIRADAN.
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Profil := preload("res://scripts/world/ist/semt/semt_profil.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const MOD := 5.0
const KARE := [16.0, 48.0, 144.0]
const KD := [26.0, 110.0, 430.0]
const KALDIR := 0.018               # modülün sıfırı zemin boyasının bu kadar üstünde

const PARCA := {"plak": ["yol_mese25_a", "yol_mese25_b", "yol_mese25_c", "yol_mese25_d"], "kirik_plak": ["yol_mese25_kr1", "yol_mese25_kr2", "yol_mese25_kr1", "yol_mese25_b"],
	"doseme": ["yol_ara25_a", "yol_ara25_b", "yol_ara25_c"], "basamak": ["yol_yokus25_a", "yol_yokus25_b", "yol_yokus25_c"]}
## Profilde "zemin" yoksa: sokak türüne göre
const SIRADAN := {"mese": {"plak": 5.0, "kirik_plak": 4.0, "toprak": 1.0}, "yol": {"doseme": 5.0, "kirik_plak": 1.0, "toprak": 4.0},
	"sokak": {"doseme": 3.0, "toprak": 7.0}, "basamak": {"basamak": 8.0, "toprak": 2.0}, "savunma": {"toprak": 1.0}}

var _yer: Callable                   # (x, z) → zemin boyasının y'si
var _alt := [{}, {}, {}]             # kademe → {Vector2i kare: [[parça, Transform3D]]}
var _dug := [{}, {}, {}]             # kademe → {Vector2i kare: MeshInstance3D}
var _eksik := {}                     # yeniden kurulacak üst kareler: Vector3i(kademe, x, z)
var _t := 0.0
var _mat: Material
static var _dizi := {}               # "parça|kademe" → yüzey dizisi (sırasız üçgen)


## Döşeme kitinin bütün parçaları kurulu mu (biri eksikse eski boya durur)
static var _hazir := -1
static func hazir() -> bool:
	if _hazir < 0:
		_hazir = 1
		for t: String in PARCA:
			for a: String in PARCA[t]:
				if not Kit.var_mi(a):
					print("SEMTYOL EKSIK ", a)
					_hazir = 0
	return _hazir == 1


static func kur(ust: Node3D, sk: IstSokak, yer: Callable) -> Node3D:
	if not Bayrak.var_mi() or not hazir():
		return null
	var y: Node3D = (load("res://scripts/world/ist/semt/semt_yol.gd") as GDScript).new()
	y.name = "SemtYol"
	y._yer = yer
	ust.add_child(y)
	y._dizim(sk)
	return y


# ---------------------------------------------------------------- dizim

func _dizim(sk: IstSokak) -> void:
	var t0 := Time.get_ticks_msec()
	var n := 0
	var bin := 0
	for si in sk.streets.size():
		if (si & 63) == 0:
			LoadingScreen.nabiz("semt_yol")
		var s: Dictionary = sk.streets[si]
		var pts: PackedVector2Array = s["pts"]
		if pts.size() < 2 or not _acik(pts, String(s["tur"])):
			continue
		var e := _yumusat(pts)
		var boy := 0.0
		for i in e.size() - 1:
			boy += e[i].distance_to(e[i + 1])
		var m := maxi(1, roundi(boy / MOD))
		var nk := _bol(e, m, boy)
		var w := float(s["w"])
		var ser := maxi(1, roundi(w / 2.5))
		var tur := String(s["tur"])
		for i in m:
			var a := nk[i]
			var b := nk[i + 1]
			var c := (a + b) * 0.5
			if not _sahip(sk, si, c):
				bin += 1
				continue
			var t := _tur(tur, c, si, i)
			if t == "":
				continue
			var d := (b - a).normalized()
			var yan := Vector2(-d.y, d.x)
			# dönemeçte dış kenar açılmasın: modül, komşu açının yarısı kadar uzar
			var d0 := (nk[i] - nk[maxi(i - 1, 0)]).normalized() if i > 0 else d
			var d1 := (nk[mini(i + 2, m)] - b).normalized() if i < m - 1 else d
			var uz0 := minf(absf(d0.cross(d)) * 0.25 * w, 0.8)
			var uz1 := minf(absf(d.cross(d1)) * 0.25 * w, 0.8)
			var pa := a - d * uz0
			var pb := b + d * uz1
			for j in ser:
				var z := (j - (ser - 1) * 0.5) * w / ser
				var kr := _hs(si, i * 7 + j, 3)
				var sec: Array = PARCA[t]
				var ad: String = sec[int(_hs(si, i * 11 + j, 5) * sec.size()) % sec.size()]
				# ara sokağın oluğu ortada: iki şerit sırt sırta; plak ve basamakta yön basamağın çıkışına göre
				var ters := (j * 2 >= ser) if t == "doseme" else (kr < 0.5 if t != "basamak" else false)
				var xf := _otur(pa, pb, yan, z, w / ser, ters, t == "basamak")
				_ekle(ad, xf, c + yan * z)
				n += 1
	for q: Dictionary in sk.zemin_ek:
		n += _meydan(sk, q)
	if n > 0:                                  # diziler yüklemede açılır: ilk karede takılma olmasın
		for t: String in PARCA:
			for ad: String in PARCA[t]:
				for k in 3:
					_dizi_al(ad, k)
	print("SEMTYOL modul=%d binen=%d kare=%d/%d/%d ms=%d" % [n, bin, _alt[0].size(), _alt[1].size(), _alt[2].size(), Time.get_ticks_msec() - t0])


## Döşeli meydan diski (forum, kapı önü, mahalle meydanı): sokağa ait olmayan hücreler düz sıra plakla dolar
const MEYDAN := {"plak": 5.0, "kirik_plak": 5.0, "toprak": 2.0}

func _meydan(sk: IstSokak, q: Dictionary) -> int:
	var c: Vector2 = q["c"]
	var r := float(q["r"])
	if r < 5.0 or Profil.yerde(c.x, c.y).is_empty():
		return 0
	var to := int(hash(Vector2i(roundi(c.x * 10.0), roundi(c.y * 10.0))) % 100000)
	# sıralar en yakın sokağın yönünü alır (yoksa kararlı bir açı)
	var yon := Vector2.RIGHT.rotated(_hs(to, 0, 9) * PI)
	for a: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		var u := c + Vector2(a) * (r + 2.0)
		var i := int((u.x - sk.x0) / IstSokak.G)
		var j := int((u.y - sk.z0) / IstSokak.G)
		if i >= 0 and j >= 0 and i < sk.nx and j < sk.nz and sk.occ[j * sk.nx + i] == 1 and sk.rid[j * sk.nx + i] >= 0:
			var ps: PackedVector2Array = sk.streets[sk.rid[j * sk.nx + i]]["pts"]
			var en := INF
			for k in ps.size() - 1:
				var m := (ps[k] + ps[k + 1]) * 0.5
				if m.distance_to(u) < en:
					en = m.distance_to(u)
					yon = (ps[k + 1] - ps[k]).normalized()
			break
	var yan := Vector2(-yon.y, yon.x)
	var n := 0
	for i in range(-ceili(r / MOD), ceili(r / MOD) + 1):
		for j in range(-ceili(r / 2.5), ceili(r / 2.5) + 1):
			var o := c + yon * (i * MOD + (2.5 if j & 1 else 0.0)) + yan * (j * 2.5)
			if o.distance_to(c) > r - 1.6 or not _bos_mu(sk, o, yon, yan):
				continue
			var p: Dictionary = Profil.yerde(o.x, o.y).get("zemin", MEYDAN)
			var t := String(Profil.cek(p, _hs(to, floori(i * 0.5) * 97 + floori(j * 0.34), 7)))
			if not t in ["plak", "kirik_plak", "doseme"]:
				continue
			var sec: Array = PARCA[t]
			_ekle(sec[int(_hs(to, i * 131 + j, 5) * sec.size()) % sec.size()], _otur(o - yon * 2.5, o + yon * 2.5, yan, 0.0, 2.5, _hs(to, i * 131 + j, 3) < 0.5, false), o)
			n += 1
	return n


static func _bos_mu(sk: IstSokak, o: Vector2, yon: Vector2, yan: Vector2) -> bool:
	for a: Vector2 in [Vector2.ZERO, yon * 1.9, -yon * 1.9, yan * 0.9, -yan * 0.9]:
		var i := int((o.x + a.x - sk.x0) / IstSokak.G)
		var j := int((o.y + a.y - sk.z0) / IstSokak.G)
		if i < 0 or j < 0 or i >= sk.nx or j >= sk.nz:
			return false
		var k := j * sk.nx + i
		if not sk.occ[k] in [0, 1, 5, 6] or (sk.occ[k] == 1 and sk.rid[k] >= 0):
			return false
	return true


## Sokağın bir ucu bile açık semtte ise gez (modül modül yine sorulur)
func _acik(pts: PackedVector2Array, tur: String) -> bool:
	if tur == "savunma":
		return false
	for i in range(0, pts.size(), 3):
		if not Profil.yerde(pts[i].x, pts[i].y).is_empty():
			return true
	return not Profil.yerde(pts[-1].x, pts[-1].y).is_empty()


## O noktanın döşemesi; "" = döşenmez. Öbek: aynı sokakta 15–20 m boyunca tek karar (kırık dökük yama yama durur)
func _tur(tur: String, c: Vector2, si: int, i: int) -> String:
	var p := Profil.yerde(c.x, c.y)
	if p.is_empty():
		return ""
	var z: Dictionary = p.get("zemin", {})
	if z.is_empty():
		z = SIRADAN.get(tur, {})
	if z.is_empty():
		return ""
	var t := String(Profil.cek(z, _hs(si, i / 3 if _hs(si, i, 1) > 0.25 else i / 3 + 1, 7)))
	if tur == "basamak" and t in ["doseme", "plak", "kirik_plak"]:
		t = "basamak"
	return t if PARCA.has(t) else ""


## Kavşak: modülün ortası ve iki yanı bu sokağın hücresinde mi
static func _sahip(sk: IstSokak, si: int, c: Vector2) -> bool:
	var i := int((c.x - sk.x0) / IstSokak.G)
	var j := int((c.y - sk.z0) / IstSokak.G)
	if i < 0 or j < 0 or i >= sk.nx or j >= sk.nz:
		return false
	var r: int = sk.rid[j * sk.nx + i]
	return r == si or r < 0


## İki tur köşe kesme (Chaikin): 14 m'de bir kırılan eksen kıvrıma döner; uçlar yerinde kalır
static func _yumusat(p: PackedVector2Array) -> PackedVector2Array:
	var q := p
	for _k in 2:
		if q.size() < 3:
			return q
		var o := PackedVector2Array([q[0]])
		for i in q.size() - 1:
			if i > 0:
				o.append(q[i].lerp(q[i + 1], 0.25))
			if i < q.size() - 2:
				o.append(q[i].lerp(q[i + 1], 0.75))
		o.append(q[-1])
		q = o
	return q


static func _bol(e: PackedVector2Array, m: int, boy: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	var i := 0
	var on := 0.0
	for k in m + 1:
		var u := boy * k / m
		while i < e.size() - 2 and on + e[i].distance_to(e[i + 1]) < u:
			on += e[i].distance_to(e[i + 1])
			i += 1
		o.append(e[i].lerp(e[i + 1], clampf((u - on) / maxf(e[i].distance_to(e[i + 1]), 1e-4), 0.0, 1.0)))
	return o


## Modülün düzlemi: dört köşe zemini. x boyu a → b, z eni yan; basamak hep yokuş yukarı döner
func _otur(a: Vector2, b: Vector2, yan: Vector2, z: float, en: float, ters: bool, basamak: bool) -> Transform3D:
	var h := en * 0.5
	var y00: float = _yer.call(a.x + yan.x * (z - h), a.y + yan.y * (z - h))
	var y01: float = _yer.call(a.x + yan.x * (z + h), a.y + yan.y * (z + h))
	var y10: float = _yer.call(b.x + yan.x * (z - h), b.y + yan.y * (z - h))
	var y11: float = _yer.call(b.x + yan.x * (z + h), b.y + yan.y * (z + h))
	var ya := (y00 + y01) * 0.5
	var yb := (y10 + y11) * 0.5
	var ey := ((y01 - y00) + (y11 - y10)) * 0.5
	var bx := Vector3(b.x - a.x, yb - ya, b.y - a.y)
	var bz := Vector3(yan.x * en, ey, yan.y * en)
	var o := Vector3(a.x + yan.x * z, ya + KALDIR, a.y + yan.y * z)
	if basamak:
		ters = yb < ya
		var fark := absf(yb - ya)
		var dik := 0.72                                          # modülün kendi yükselişi (4 × 0,18 m)
		var ol := clampf(fark / dik, 0.35, 1.5)
		if ters:
			o += bx
			bx = -bx
			bz = -bz
		bx.y -= 0.0
		# basamağın yükselişi zeminin eğiminden düşülür: ucu iki ucuyla aynı yere basar
		return Transform3D(Basis(Vector3(bx.x, fark - dik * ol, bx.z) / MOD, Vector3.UP * ol, bz / 2.5), o)
	if ters:
		return Transform3D(Basis(-bx / MOD, Vector3.UP, -bz / 2.5), o + bx)
	return Transform3D(Basis(bx / MOD, Vector3.UP, bz / 2.5), o)


func _ekle(ad: String, xf: Transform3D, c: Vector2) -> void:
	for k in 3:
		var q := Vector2i(floori(c.x / KARE[k]), floori(c.y / KARE[k]))
		if not _alt[k].has(q):
			_alt[k][q] = []
		_alt[k][q].append([ad, xf, Vector2i(floori(c.x / KARE[maxi(k - 1, 0)]), floori(c.y / KARE[maxi(k - 1, 0)]))])


static func _hs(a: int, b: int, t: int) -> float:
	return float(hash(Vector3i(a, b, t)) % 9973) / 9973.0


# ---------------------------------------------------------------- akış

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 and _eksik.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := to_local(cam.global_position)
	var p := Vector2(cp.x, cp.z)
	var t0 := Time.get_ticks_usec()
	var butce := maxi(IstDunya.butce_us / 3, 1200)
	if _t <= 0.0:
		_t = 0.2
		_planla(p, cp.y)
	while not _eksik.is_empty() and Time.get_ticks_usec() - t0 < butce:
		var en = null
		for q: Vector3i in _eksik:
			if en == null or _eksik[q] < _eksik[en]:
				en = q
		_eksik.erase(en)
		_kare_kur(en.x, Vector2i(en.y, en.z))


## Bekleyen iş (kare sondaları akışın bitmesini bekler)
func bekleyen() -> int:
	return _eksik.size() + (1 if _t > 0.19 else 0)


func _uzak(k: int, q: Vector2i, p: Vector2) -> float:
	var b: float = KARE[k]
	var r := Rect2(Vector2(q) * b, Vector2(b, b))
	return p.distance_to(p.clamp(r.position, r.end))


func _planla(p: Vector2, y: float) -> void:
	for k in 3:
		var b: float = KARE[k]
		var kd: float = KD[k]
		if k == 0 and _alt[0].size() > 0:                     # yüksekten bakışta en yakın kademe gereksiz
			var yy := y - float(_yer.call(p.x, p.y))
			kd = 0.0 if yy > kd else sqrt(kd * kd - maxf(yy, 0.0) * maxf(yy, 0.0))
		for q: Vector2i in _dug[k].keys():
			if _uzak(k, q, p) > kd * 1.15 + 2.0:
				(_dug[k][q] as Node).queue_free()
				_dug[k].erase(q)
				_eksik.erase(Vector3i(k, q.x, q.y))
				_ust_yenile(k, q, p)
		if kd <= 0.0:
			continue
		var n := ceili(kd / b)
		var o := Vector2i(floori(p.x / b), floori(p.y / b))
		for i in range(-n, n + 1):
			for j in range(-n, n + 1):
				var q := o + Vector2i(i, j)
				if _alt[k].has(q) and not _dug[k].has(q) and _uzak(k, q, p) <= kd:
					_eksik[Vector3i(k, q.x, q.y)] = _uzak(k, q, p) + k * 40.0


## Alt kademesi kurulan ya da kalkan karenin üst karesi yeniden kurulur
func _ust_yenile(k: int, q: Vector2i, p: Vector2) -> void:
	if k == 2:
		return
	var c := (Vector2(q) + Vector2(0.5, 0.5)) * float(KARE[k])
	var u := Vector2i(floori(c.x / KARE[k + 1]), floori(c.y / KARE[k + 1]))
	if _dug[k + 1].has(u):
		_eksik[Vector3i(k + 1, u.x, u.y)] = _uzak(k + 1, u, p)


func _kare_kur(k: int, q: Vector2i) -> void:
	var cen := Vector3((q.x + 0.5) * KARE[k], 0.0, (q.y + 0.5) * KARE[k])
	var top := []
	for e: Array in _alt[k].get(q, []):
		if k > 0 and _dug[k - 1].has(e[2]):
			continue
		var d := _dizi_al(e[0], k)
		if d.is_empty():
			continue
		if top.is_empty():
			cen.y = (e[1] as Transform3D).origin.y
			top.resize(Mesh.ARRAY_MAX)
			for i in Mesh.ARRAY_MAX:
				if d[i] != null:
					top[i] = d[i].duplicate()
					top[i].clear()
		var xf: Transform3D = e[1]
		var nb := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
		xf.origin -= cen
		for i in Mesh.ARRAY_MAX:
			if top[i] == null:
				continue
			if i == Mesh.ARRAY_VERTEX:
				top[i].append_array(xf * (d[i] as PackedVector3Array))
			elif i == Mesh.ARRAY_NORMAL:
				top[i].append_array(nb * (d[i] as PackedVector3Array))
			else:
				top[i].append_array(d[i])
	var var_ti: bool = _dug[k].has(q)
	var mi: MeshInstance3D = _dug[k][q] if var_ti else MeshInstance3D.new()
	if top.is_empty():
		mi.mesh = null
	else:
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, top, [], {}, _bicim)
		mi.mesh = am
	if not var_ti:
		if _mat == null:
			_mat = Kit.ag("yol_ara25_a", 0).surface_get_material(0)
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		mi.name = "Yol%d_%d_%d" % [k, q.x, q.y]
		_dug[k][q] = mi
		add_child(mi)
	mi.position = cen
	if not var_ti:
		var cam := to_local(get_viewport().get_camera_3d().global_position)
		_ust_yenile(k, q, Vector2(cam.x, cam.z))


static var _bicim := 0

## Parçanın yüzey dizisi, sırası açılmış (birleştirme yalnız ekleme olsun). Tanjantlar atılır: gölgelendirici kullanmıyorsa boşuna taşınmaz
static func _dizi_al(ad: String, k: int) -> Array:
	var a := "%s|%d" % [ad, k]
	if _dizi.has(a):
		return _dizi[a]
	var m: Mesh = Kit.ag(ad, k)
	var o := []
	if m != null and m.get_surface_count() > 0:
		var s := m.surface_get_arrays(0)
		var ix: PackedInt32Array = s[Mesh.ARRAY_INDEX] if s[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		o.resize(Mesh.ARRAY_MAX)
		var vn: int = (s[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if _bicim == 0:
			for c in 4:
				_bicim |= (m.surface_get_format(0) as int) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
		for i in Mesh.ARRAY_MAX:
			if s[i] == null or i == Mesh.ARRAY_INDEX or i == Mesh.ARRAY_TANGENT:
				continue
			if ix.is_empty():
				o[i] = s[i]
				continue
			var kay = s[i]
			var ad_: int = kay.size() / vn
			var h = kay.duplicate()
			h.resize(ix.size() * ad_)
			for q in ix.size():
				for r in ad_:
					h[q * ad_ + r] = kay[ix[q] * ad_ + r]
			o[i] = h
	_dizi[a] = o
	return o

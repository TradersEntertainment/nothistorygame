extends Node3D
## BİRLİK GÖRÜNÜŞÜ: çekirdekteki kayıtları (birlik_cekirdek.gd) figürlerle çizer; her asker kendi hareketinde, hareketler karışarak geçer.
##   const Gorunus := preload("res://scripts/kum/birlik_gorunus.gd")
##   var g := Gorunus.kur(dugum, cekirdek)      # her benzetim adımından sonra g.adimla(kamera) (iş parçacığında olur), sonra g.yaz();
##   g.ara = 0..1                               # her karede: iki benzetim anı arası (ara değer gölgelendiricide)
## Askerin modeli, silahı ve sancağın rengi tür verisinden gelir (birlik_veri/*.json "gorunus"). Yakın basamak tam ağdır; uzaktaki
## aynı köşelerin seyreltilmişidir ve aynı kemiklerle oynar: basamak değişince poz da yer de değişmez.

const Figur := preload("res://scripts/kum/birlik_figur.gd")
const Veri := preload("res://scripts/kum/birlik_veri.gd")
const C := preload("res://scripts/kum/birlik_cekirdek.gd")

const BASAMAK := [10.0, 26.0, 62.0]      # m: ayrıntı basamaklarının uzaklığı
const SATIR := 20
const KARIS := 0.5                       # her adımda (0,1 sn) yeni harekete geçiş payı
const ESYA := {"bow": "yay", "sword": "kilic", "sword_shield": "kilic_kalkan", "spear": "mizrak", "spear_shield": "mizrak_kalkan", "": ""}
const SANCAK_YEDEK := 6                  # sancağı yerden alacaklar için boş yer

enum { K_DUR, K_DUR2, K_YURU, K_KOS, K_HUCUM, K_KAC, K_NISAN, K_ATES, K_DOLDUR, K_HAZIR, K_SAVUN, K_VUR_A, K_VUR_B, K_COMEL, K_IRKIL, K_SEVIN, K_SOLUK, K_OL_A, K_OL_B, K_OL_C, K_IS }
const ADLAR := ["dur", "dur2", "yuru", "kos", "hucum", "kac", "nisan", "ates", "doldur", "hazir", "savun", "vur_a", "vur_b", "comel", "irkil", "sevin", "soluk", "ol_a", "ol_b", "ol_c", "is"]
const HEMEN := [K_ATES, K_VUR_A, K_VUR_B, K_IRKIL, K_OL_A, K_OL_B, K_OL_C]      # süren geçişi beklemez


## Bir figürün dört basamaklı çizimi
class Grup:
	var f: Figur.F
	var mm: Array[MultiMesh] = []
	var at: Array[MultiMesh] = []      # atlı figürde at: aynı satırlar
	var buf: Array[PackedFloat32Array] = []
	var say := PackedInt32Array([0, 0, 0, 0])
	var yer := 0
	var no := PackedInt32Array()       # K_* -> gölgelendiricideki klip
	var sn := PackedFloat32Array()
	var yol := PackedFloat32Array()
	var vurus := PackedFloat32Array()


var c: C
var ara := 1.0:
	set(v):
		ara = v
		for g in gruplar:
			_ara_yaz(g.f.malz, v)
			if g.f.at != null:
				_ara_yaz(g.f.at.malz, v)
var gruplar: Array[Grup] = []
var _grup_no := {}
var _boyler := PackedFloat32Array()
var _uzak := PackedInt32Array()      # askerin grupları: uzak silahıyla, yakın silahıyla
var _yakin := PackedInt32Array()
var _simdi := PackedInt32Array()
var _ka := PackedInt32Array()        # klip A ve B, evreleri, karışım
var _kb := PackedInt32Array()
var _a0 := PackedFloat32Array()
var _a1 := PackedFloat32Array()
var _b0 := PackedFloat32Array()
var _b1 := PackedFloat32Array()
var _bd := PackedFloat32Array()
var _w0 := PackedFloat32Array()
var _w1 := PackedFloat32Array()
var _ilk := PackedFloat32Array()     # hâlin baştaki süresi
var _eski := PackedInt32Array()
var _dolu := PackedFloat32Array()
var _y := PackedFloat32Array()
var _ton := PackedFloat32Array()
var _cesit := PackedInt32Array()
var _ol := PackedInt32Array()
var _durgun := false
var _sancaklar: Array = []           # [asker, kumaş düğümü]
var _toplar: Array = []              # [birim, top no, düğüm, gövde (geri teper)]


static func kur(host: Node3D, cekirdek: C) -> Node3D:
	var g = new()
	g.name = "BirlikGorunus"
	g.c = cekirdek
	g.top_level = true
	g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # satırlar ara değerini kendi taşır
	host.add_child(g)
	g.global_transform = Transform3D.IDENTITY
	for b in cekirdek.birimler:
		g.birim_ekle(b)
	return g


## Birliğin kullanacağı figür tanımları (önceden pişirmek için): [uzak silahlı…, yakın silahlı…, sancaklı]
static func tanimlar(tur: Dictionary, cesit := 0) -> Array:
	var gr: Dictionary = tur.get("gorunus", {})
	var o := []
	var ml := Veri.modeller(tur)
	if cesit > 0:
		ml = ml.slice(0, cesit)
	else:
		ml = ml + cavuslar(tur)      # çavuşun kendi giyimi (sıradaki yeri: erlerden sonra, sancaktan önce)
	var atlar: Array = gr.get("at", [])
	for m: String in ml:
		if not atlar.is_empty():
			for a: Dictionary in atlar:
				o.append([{"model": m, "silah": _silah(gr, "yakin_esya"), "at": a}])
			continue
		var u := _silah(gr, "uzak_esya")
		var y := _silah(gr, "yakin_esya")
		o.append([{"model": m, "silah": u if u != "" else y}, {"model": m, "silah": y if y != "" else u}])
	if not ml.is_empty():
		o.append([{"model": str(ml[0]), "silah": "sancak"}.merged({"at": atlar[0]} if not atlar.is_empty() else {})])
	return o


## Çavuşun modeli (tür verisi gorunus.cavus; dosyası yoksa ya da yazılmamışsa boş: er gibi giyinir)
static func cavuslar(tur: Dictionary) -> Array:
	return Veri.modeller({"gorunus": {"model": (tur.get("gorunus", {}) as Dictionary).get("cavus", [])}}, false).slice(0, 1)


static func _silah(gr: Dictionary, alan: String) -> String:
	var e := str(gr.get(alan, ""))
	if e == "handgun":
		return "tufek:" + str(gr.get("tufek", "fitilli_tufek")) + ("+sungu" if bool(gr.get("sungu", false)) else "")
	return ESYA.get(e, "")


func birim_ekle(b: C.Birim) -> void:
	var tl := tanimlar(b.tur, int(b.get_meta("cesit", 0)))
	if tl.size() < 2:
		push_error("BIRLIK gorunus modeli yok: %s" % b.tur.get("kimlik", ""))
		return
	var mn := tl.size() - 1
	var at_say := maxi(1, (((b.tur.get("gorunus", {}) as Dictionary).get("at", [])) as Array).size())
	var cv := at_say if int(b.get_meta("cesit", 0)) == 0 and not cavuslar(b.tur).is_empty() else 0
	var ern := maxi(1, mn - cv)      # erlerin tanım sayısı
	var say := {}
	var cift := []
	for q: Array in tl:
		var u := _grup(q[0])
		cift.append([u, _grup(q[1]) if q.size() > 1 and q[1] != q[0] else u])
	var dizi := RandomNumberGenerator.new()
	dizi.seed = b.no * 977 + 13
	var n := c.n
	for a: Variant in [_uzak, _yakin, _simdi, _ka, _kb, _eski, _cesit, _ol, _a0, _a1, _b0, _b1, _bd, _w0, _w1, _ilk, _dolu, _y, _ton, _boyler]:
		a.resize(n)
	for i in b.askerler:
		var m := mn if i == b.sancak else dizi.randi() % ern
		if i == b.cavus and cv > 0:
			m = ern
		_uzak[i] = cift[m][0]
		_yakin[i] = cift[m][1]
		_simdi[i] = _uzak[i]
		say[_uzak[i]] = int(say.get(_uzak[i], 0)) + 1
		if _yakin[i] != _uzak[i]:
			say[_yakin[i]] = int(say.get(_yakin[i], 0)) + 1
		_cesit[i] = dizi.randi() % 1000
		_ton[i] = dizi.randf_range(0.9, 1.06)
		_boyler[i] = dizi.randf_range(0.06, 0.94)
		var ka := K_DUR2 if _cesit[i] % 5 < 2 else K_DUR
		_ka[i] = ka
		_kb[i] = ka
		_a0[i] = dizi.randf()
		_a1[i] = _a0[i]
		_b0[i] = 0.0
		_b1[i] = 0.0
		_bd[i] = 0.0
		_w0[i] = 1.0
		_w1[i] = 1.0
		_eski[i] = c.durum[i]
		_dolu[i] = maxf(c.dolu[i], 0.1)
		_y[i] = c.alan.yukseklik(c.poz[i])
		_ol[i] = K_OL_B
	for k: int in say:
		_buyut(gruplar[k], int(say[k]))
	if b.sancak >= 0:
		_buyut(gruplar[cift[mn][0]], SANCAK_YEDEK)
		_sancak_ver(b, b.sancak)
	for k in b.toplar.size():
		_top_kur(b, k)


## Topçunun topu gerçek düğümdür (birkaç tane): modeli tür verisinden ("top": {"model"}), yoksa ortak küçük top
func _top_kur(b: C.Birim, k: int) -> void:
	var kok := Node3D.new()
	kok.name = "Top"
	add_child(kok)
	var g := Node3D.new()
	kok.add_child(g)
	var ad := str(b.top_veri.get("model", ""))
	if ad.begins_with("esya/") and EsyaModel.var_mi(ad):
		Props.cyl(g, 0.1, 1.0, Vector3.ZERO, Color("3a3a40"))      # modelin yerini alacağı parça (degistir siler)
		var m := EsyaModel.degistir(g, ad, {"e": [Vector3.RIGHT, Vector3.UP]})      # eksen verilir: modelin kendi duruşu bozulmaz
		if m != null:
			m.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(b.top_veri.get("model_yon", 0.0)))), Vector3.ZERO)
	else:
		if ad.begins_with("esya/"):
			Veri.uyar("top modeli bekleniyor: %s yerine küçük top" % ad)
		load("res://scripts/combat/top_isi.gd").kucuk_top(g, Vector3.ZERO, 180.0)
	_toplar.append([b, k, kok, g])


func _toplari_yaz(xf := Transform3D.IDENTITY, yer := Callable()) -> void:
	for t: Array in _toplar:
		var b: C.Birim = t[0]
		var q: Dictionary = b.toplar[t[1]]
		var w := xf * Vector3((q["poz"] as Vector2).x, 0, (q["poz"] as Vector2).y)
		w.y = yer.call(w) if yer.is_valid() else c.alan.yukseklik(q["poz"])
		(t[2] as Node3D).global_transform = Transform3D(Basis(Vector3.UP, float(q["yon"]) + atan2(xf.basis.z.x, xf.basis.z.z)), w)


## Top atışı: geri teper, yerine itilir. Döner: namlu ağzı (dünya)
func top_atis(no: int, k: int) -> Vector3:
	for t: Array in _toplar:
		if (t[0] as C.Birim).no == no and t[1] == k:
			var g: Node3D = t[3]
			var tw := g.create_tween()
			tw.tween_property(g, "position:z", -0.55, 0.12).set_ease(Tween.EASE_OUT)
			tw.tween_property(g, "position:z", 0.0, 2.6).set_delay(0.8)
			var mz := g.find_child("Muzzle", true, false) as Node3D
			return mz.global_position if mz != null else g.to_global(Vector3(0, 1.0, 1.5))
	return Vector3.INF


func _grup(tanim: Dictionary) -> int:
	var key := JSON.stringify(tanim)
	if _grup_no.has(key):
		return _grup_no[key]
	var g := Grup.new()
	g.f = Figur.al(tanim)
	if g.f == null:
		return 0
	for ad: String in ADLAR:
		var q: Array = g.f.klip.get(ad, g.f.klip["dur"])
		g.no.append(int(g.f.klip_no.get(ad, g.f.klip_no["dur"])))
		g.sn.append(maxf(float(q[3]), 0.05))
		g.yol.append(float(q[4]))
		g.vurus.append(float(q[5]))
	for l in 4:
		g.mm.append(_cizim(g.f, l))
		g.buf.append(PackedFloat32Array())
		if g.f.at != null:
			g.at.append(_cizim(g.f.at, l))
	gruplar.append(g)
	_grup_no[key] = gruplar.size() - 1
	return gruplar.size() - 1


func _cizim(f: Figur.F, l: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = f.aglar[l]
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.material_override = f.malz
	mi.set_meta("no_walk", true)
	add_child(mi)
	return m


func _buyut(g: Grup, ek: int) -> void:
	g.yer += ek
	var r: Rect2 = c.alan.kutu()
	var kt := AABB(Vector3(r.position.x, -30, r.position.y), Vector3(r.size.x, 120, r.size.y))
	for m: MultiMesh in g.mm + g.at:
		m.instance_count = g.yer
		m.visible_instance_count = 0
		m.custom_aabb = kt
	for l in 4:
		g.buf[l].resize(g.yer * SATIR)


## Benzetimin bir adımından sonra: her askerin hareketi ve satırı. Sahneye dokunmaz (iş parçacığında çalışabilir)
func adimla(kam := Vector3.INF, ileri := Vector3.ZERO) -> void:
	for g in gruplar:
		g.say.fill(0)
	var DT := C.DT
	for e: Array in c.olaylar:
		if e[0] == "oldu":
			# Önden vurulan sırtüstü, arkadan vurulan yüzüstü düşer; üçte biri dizlerinin üstüne yığılır
			var i := int(e[1])
			_ol[i] = K_OL_A if _cesit[i] % 3 == 0 else (K_OL_B if absf(angle_difference(c.yon[i], float(e[2]))) > PI * 0.5 else K_OL_C)
	for b in c.birimler:
		if b.askerler.is_empty() or b.askerler[-1] >= _ka.size():
			continue
		var yakin_dov := b.durum == C.B_HUCUM or b.temas > 0
		for i in b.askerler:
			var d := c.durum[i]
			var p := c.poz[i]
			var o := c.onceki[i]
			var v := p.distance_to(o) / DT
			var yeni_hal := d != _eski[i]
			if yeni_hal or ((d == C.VUR or d == C.COMEL or d == C.IRKIL) and c.sure[i] > _ilk[i]):
				_ilk[i] = maxf(c.sure[i] + DT, 0.1)
				_eski[i] = d
			if c.dolu[i] > _dolu[i] or c.dolu[i] <= 0.0:
				_dolu[i] = maxf(c.dolu[i], 0.1)
			# --- silah: uzak ya da yakın
			var gi := _simdi[i]
			if _uzak[i] != _yakin[i]:
				if yakin_dov or d == C.VUR or d == C.SAVUN:
					gi = _yakin[i]
				elif d == C.NISAN or d == C.ATES or (d == C.DUR and b.durum == C.B_ATES):
					gi = _uzak[i]
				_simdi[i] = gi
			var g := gruplar[gi]
			# --- hareket
			var k := K_DUR
			match d:
				C.DUR:
					if v > 0.35:
						k = K_YURU
					elif yakin_dov:
						k = K_SAVUN
					elif not b.toplar.is_empty():
						k = K_IS if _cesit[i] % 3 != 2 and _top_isi(b, p) else K_DUR
					elif c.dolu[i] > 0.0 and c.mermi[i] != 0 and b.uzak and not b.u_yururken:
						k = K_DOLDUR
					else:
						k = K_DUR2 if _cesit[i] % 5 < 2 else K_DUR
				C.YURU:
					if v < 0.3:
						k = K_SAVUN if yakin_dov else K_DUR
					elif b.durum == C.B_HUCUM and v > 2.0:
						k = K_HUCUM
					else:
						k = K_YURU if v < 2.1 else K_KOS
				C.NISAN: k = K_NISAN
				C.ATES: k = K_ATES
				C.VUR when b.binek: k = K_VUR_B if v > 2.0 else K_VUR_A
				C.VUR: k = K_VUR_A if (_cesit[i] + c.tik / 40) % 2 == 0 else K_VUR_B
				C.SAVUN: k = K_SAVUN
				C.COMEL: k = K_COMEL
				C.IRKIL: k = K_IRKIL
				C.KAC: k = K_KAC if v > 1.0 else K_SOLUK
				C.SEVIN: k = K_SEVIN
				C.SOLUK: k = K_SOLUK
				C.OLU: k = _ol[i]
			if d == C.VUR and not yeni_hal and (_ka[i] == K_VUR_A or _ka[i] == K_VUR_B) and c.sure[i] + DT < _ilk[i]:
				k = _ka[i]      # aynı vuruş sürüyor
			var ka := _ka[i]
			if k != ka and (_w1[i] >= 0.99 or k in HEMEN or yeni_hal):
				_kb[i] = ka
				_b1[i] = _a1[i]
				_bd[i] = _a1[i] - _a0[i]
				_w1[i] = 0.0
				_ka[i] = k
				ka = k
				# Döngüler: yürüyüşten koşuya geçerken adım evresi sürer; başkası rastgele yerden başlar
				if k <= K_KAC and not (k >= K_YURU and _kb[i] >= K_YURU and _kb[i] <= K_KAC) or k in [K_SAVUN, K_SEVIN, K_SOLUK, K_IS]:
					_a1[i] = float((_cesit[i] * 7 + c.tik) % 100) * 0.01
				elif k > K_KAC:
					_a1[i] = 0.0
			_w0[i] = _w1[i]
			_w1[i] = minf(1.0, _w1[i] + (1.0 if k == K_ATES else KARIS))
			var a0 := _a1[i]
			var a1 := a0
			match ka:
				K_YURU, K_KOS, K_HUCUM, K_KAC:
					a0 = fposmod(a0, 1.0)
					var ge := (p - o).dot(Vector2(sin(c.yon[i]), cos(c.yon[i])))
					a1 = a0 + v * DT / maxf(g.yol[ka], 0.2) * (-1.0 if ge < -0.02 * v else 1.0)
					if a1 < 0.0:
						a0 += 1.0
						a1 += 1.0
				K_DUR, K_DUR2, K_SAVUN, K_SEVIN, K_SOLUK, K_IS:
					a0 = fposmod(a0, 1.0)
					a1 = a0 + DT / g.sn[ka]
				K_DOLDUR:
					a1 = clampf(1.0 - c.dolu[i] / _dolu[i], a0, 1.0)
				K_VUR_A, K_VUR_B:
					var u := clampf(1.0 - c.sure[i] / _ilk[i], 0.0, 1.0)
					var vs := g.vurus[ka]
					a1 = maxf(a0, u * 2.0 * vs if u < 0.5 else vs + (u - 0.5) * 2.0 * (1.0 - vs))
				K_COMEL, K_IRKIL:
					a1 = maxf(a0, clampf(1.0 - c.sure[i] / _ilk[i], 0.0, 1.0))
				_:
					a1 = minf(1.0, a0 + DT / g.sn[ka])
			_a0[i] = a0
			_a1[i] = a1
			_b0[i] = _b1[i]
			_b1[i] += _bd[i]
			if _b0[i] > 4.0:
				_b0[i] -= 4.0
				_b1[i] -= 4.0
			# --- satır
			var y0 := _y[i]
			var y1 := y0 if p == o else c.alan.yukseklik(p)
			_y[i] = y1
			_satir(g, i, o, p, y0, y1, c.yon_once[i], c.yon[i], kam, ileri)


## Askerin başındaki top dolduruluyor mu
func _top_isi(b: C.Birim, p: Vector2) -> bool:
	for t: Dictionary in b.toplar:
		if (t["poz"] as Vector2).distance_squared_to(p) < 16.0:
			return float(t["dolu"]) > 0.0
	return false


func _satir(g: Grup, i: int, o: Vector2, p: Vector2, y0: float, y1: float, yon0: float, yon1: float, kam: Vector3, ileri: Vector3) -> void:
	var l := 0
	if kam != Vector3.INF:
		var f := Vector3(p.x, y1 + 1.0, p.y) - kam
		var u := f.length()
		l = 0 if u < BASAMAK[0] else (1 if u < BASAMAK[1] else (2 if u < BASAMAK[2] else 3))
		if u > 7.0 and f.dot(ileri) < -0.35 * u:
			l = 3      # arkada: yalnız gölgesi görünür
	var s := g.say[l]
	if s >= g.yer:
		return
	g.say[l] = s + 1
	var q := s * SATIR
	var bf := g.buf[l]
	var t := _ton[i]
	bf[q] = o.x
	bf[q + 1] = p.x
	bf[q + 2] = o.y
	bf[q + 3] = p.y
	bf[q + 4] = y0
	bf[q + 5] = y1
	bf[q + 6] = yon0
	bf[q + 7] = yon0 + angle_difference(yon0, yon1)
	bf[q + 8] = g.no[_ka[i]]
	bf[q + 9] = _a0[i]
	bf[q + 10] = _a1[i]
	bf[q + 11] = g.no[_kb[i]] + _boyler[i]
	bf[q + 12] = t
	bf[q + 13] = t
	bf[q + 14] = t
	bf[q + 15] = 1.0
	bf[q + 16] = _b0[i]
	bf[q + 17] = _b1[i]
	bf[q + 18] = _w0[i]
	bf[q + 19] = _w1[i]


## Satırları ekran kartına gönderir (ana iş parçacığı)
func yaz() -> void:
	for g in gruplar:
		for l in 4:
			var s := g.say[l]
			for m: MultiMesh in ([g.mm[l], g.at[l]] if not g.at.is_empty() else [g.mm[l]]):
				if s > 0:
					m.buffer = g.buf[l]
				m.visible_instance_count = s
	if _toplar.size() > 0 and not _durgun:
		_toplari_yaz()
	for s: Array in _sancaklar:
		var i: int = s[0]
		s[4] = [c.onceki[i], c.poz[i], c.yon_once[i], c.yon[i], s[4][5] if s[4] != null else _y[i], _y[i], _ka[i], _a0[i], _a1[i], _kb[i], _b0[i], _b1[i], _w0[i], _w1[i], Figur.BOY_EN_AZ + _boyler[i] * Figur.BOY_PAY]


static func _ara_yaz(m: ShaderMaterial, v: float) -> void:
	while m != null:
		m.set_shader_parameter("b_ara", v)
		m = m.next_pass as ShaderMaterial


## Benzetimin görünüşle ilgili olayları (ana iş parçacığı)
func olay(o: Array) -> void:
	match str(o[0]):
		"sancak":
			var b: C.Birim = c.birimler[int(o[1])]
			if int(o[3]) >= 0:
				_sancak_ver(b, int(o[3]))


## Sancak (yeni) taşıyıcının eline geçer; kumaş dalgalanan ayrı düğümdür
func _sancak_ver(b: C.Birim, i: int) -> void:
	var tl := tanimlar(b.tur, int(b.get_meta("cesit", 0)))
	var gi := _grup(tl[-1][0])
	var g := gruplar[gi]
	_uzak[i] = gi
	_yakin[i] = gi
	_simdi[i] = gi
	var kumas: MeshInstance3D = null
	for s: Array in _sancaklar:
		if s[2] == b.no:
			kumas = s[1]
			_sancaklar.erase(s)
			break
	if kumas == null:
		var renk := Color(str((b.tur.get("gorunus", {}) as Dictionary).get("sancak_renk", "#7a2a24")))
		if b.has_meta("renk"):
			renk = b.get_meta("renk")
		var KUMAS: GDScript = load("res://scripts/world/ist/kumas.gd")
		kumas = KUMAS.bayrak(self, Vector3.ZERO, Vector3(1.0, 0, -0.35), 1.15, 0.8, renk, [], 10, "Sancak", 0.0, false, true)
	_sancaklar.append([i, kumas, b.no, g, null])


## Her karede: sancak kumaşları gönderin ucunda (yaz() anındaki kayıttan; benzetim o sırada ilerliyor olabilir)
func _process(_dt: float) -> void:
	for s: Array in _sancaklar:
		var g: Grup = s[3]
		var gd: Array = g.f.bayrak
		(s[1] as Node3D).visible = not gd.is_empty() and s[4] != null
		if not (s[1] as Node3D).visible:
			continue
		var h: Array = s[4]
		var x := _gonder(g, gd, h[6], lerpf(h[7], h[8], ara))
		var w := lerpf(h[12], h[13], ara)
		if w < 0.999:
			x = _gonder(g, gd, h[9], lerpf(h[10], h[11], ara)).interpolate_with(x, w)
		var p := (h[0] as Vector2).lerp(h[1], ara)
		var dn := Basis(Vector3.UP, lerp_angle(h[2], h[3], ara)).scaled(Vector3.ONE * float(h[14]))
		(s[1] as Node3D).global_transform = Transform3D(dn, Vector3(p.x, lerpf(h[4], h[5], ara), p.y)) * x


func _gonder(g: Grup, gd: Array, k: int, faz: float) -> Transform3D:
	var q: Array = g.f.klip.get(ADLAR[k], g.f.klip["dur"])
	var s := float(q[0]) + (fposmod(faz, 1.0) if q[2] else clampf(faz, 0.0, 1.0)) * float(int(q[1]) - 1)
	var a := clampi(int(s), 0, gd.size() - 1)
	return (gd[a] as Transform3D).interpolate_with(gd[mini(a + 1, gd.size() - 1)], s - floorf(s))


## Askerin elindeki namlunun ağzı (dünya)
func agiz(i: int) -> Vector3:
	var g := gruplar[_simdi[i]]
	return Vector3(c.poz[i].x, _y[i], c.poz[i].y) + Basis(Vector3.UP, c.yon[i]) * g.f.agiz


func asker_yeri(i: int) -> Vector3:
	return Vector3(c.poz[i].x, _y[i], c.poz[i].y)


## Durağan diziliş (kum havuzu): birlik xf'e taşınır, herkes kendi evresinde dikilir. yer: Callable(Vector3) -> zemin y'si
var _son_xf := Transform3D.IDENTITY

## Durgun görünüşte bakan yaklaştı/uzaklaştı: ayrıntı basamakları yenilenir (yerler aynı)
func kademe(kam: Vector3) -> void:
	if _durgun:
		dondur(_son_xf, Callable(), kam)


func dondur(xf: Transform3D, yer: Callable, kam := Vector3.INF) -> void:
	for g in gruplar:
		g.say.fill(0)
	_durgun = true
	_son_xf = xf
	if yer.is_valid():
		_toplari_yaz(xf, yer)
	var yaw := atan2(xf.basis.z.x, xf.basis.z.z)
	var kt := AABB(xf.origin, Vector3.ZERO)
	for i in _ka.size():
		var w := xf * Vector3(c.poz[i].x, 0, c.poz[i].y)
		var y: float = yer.call(w) if yer.is_valid() else _y[i]
		_y[i] = y
		_ka[i] = K_DUR2 if _cesit[i] % 5 < 2 else K_DUR
		_w0[i] = 1.0
		_w1[i] = 1.0
		_satir(gruplar[_simdi[i]], i, Vector2(w.x, w.z), Vector2(w.x, w.z), y, y, c.yon[i] + yaw, c.yon[i] + yaw, kam, Vector3.ZERO)
		kt = kt.expand(Vector3(w.x, y, w.z))
	for s: Array in _sancaklar:
		s[4] = null
	for g in gruplar:
		for m: MultiMesh in g.mm + g.at:
			m.custom_aabb = kt.grow(4.0)
	yaz()
	for s: Array in _sancaklar:
		var w := xf * Vector3(c.poz[s[0]].x, 0, c.poz[s[0]].y)
		s[4][0] = Vector2(w.x, w.z)
		s[4][1] = s[4][0]
		s[4][2] = c.yon[s[0]] + yaw
		s[4][3] = s[4][2]

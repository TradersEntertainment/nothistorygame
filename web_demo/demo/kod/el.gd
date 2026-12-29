class_name El
extends Node3D
## EL: birinci şahıs kollar ve tutulan eşya. Kameranın çocuğudur; bütün yerler kameranın yerelinde metredir (−z ileri).
##   al("gulle") · birak() · egim: testinin eğilmesi 0..1 · it(v): anlık itiş · dunya = Transform3D: eşya kamerayla değil dünyadaki o
##   duruşla durur (namluya sürülen gülle, tokmak, sarılan bant); eller onu izler. null: yeniden elde.
##   al("kos"): boş eller; koşarken kollar sırayla gelir gider. uzat 0..1: iki el öne açılır (iter) · ver = Vector3: sağ el dünyadaki o ele uzanır.
## Tutuş elle dizilmez: TUT tablosunda eşyanın neresinden tutulduğu yazılır, el ve bilek oradan hesaplanır (_kavra).
##   sag / sol: n: tutulan nokta (eşyanın yereli) · e: tutulan çubuğun yönü (yoksa avuç yüzeye yaslanır) · s: elin sırtının baktığı yön ·
##   d: dirseğin yeri (kameranın yereli) · k: parmak kıvrımı (0 açık, −85 yumruk) · b: baş parmak kıvrımı.  sol: "ayna" sağın aynısı.

static var TUT := {
	"barut": {"glb": "barut_torbasi", "olcek": Vector3(0.44, 0.46, 0.44), "yer": Vector3(0.0, -0.40, -0.68), "don": Vector3(6, 20, 0),
		"sag": {"n": Vector3(0.16, -0.10, 0.02), "s": Vector3(0.85, -0.5, 0.1), "d": Vector3(0.34, -0.62, -0.10), "k": -34.0}, "sol": "ayna"},
	"gulle": {"glb": "gulle", "olcek": Vector3(0.74, 0.74, 0.74), "yer": Vector3(0.0, -0.53, -0.90), "don": Vector3.ZERO,
		"sag": {"n": Vector3(0.335, 0.075, 0.160), "s": Vector3(0.88, 0.20, 0.43), "d": Vector3(0.56, -0.66, -0.14), "k": -24.0}, "sol": "ayna"},
	"tokmak": {"glb": "tokmak", "olcek": Vector3(1.25, 1.25, 0.95), "yer": Vector3(0.24, -0.34, -1.35), "don": Vector3.ZERO, "bas": true,
		"sag": {"n": Vector3(0, 0, 0.40), "e": Vector3(0, 0, 1), "s": Vector3(0.85, 0.5, 0), "d": Vector3(0.66, -0.62, -0.30), "k": -78.0},
		"sol": {"n": Vector3(0, 0, 0.06), "e": Vector3(0, 0, 1), "s": Vector3(-0.85, 0.5, 0), "d": Vector3(-0.60, -0.66, -0.40), "k": -78.0}},
	"testi": {"glb": "testi", "olcek": Vector3(0.40, 0.44, 0.40), "yer": Vector3(0.02, -0.36, -0.64), "don": Vector3.ZERO, "cevir": 90.0,
		"dok_yer": Vector3(0.17, 0.02, -0.80), "dok_don": Vector3(-66, 44, 0),      # yan tutulur: dudağı da akan yağ da görünür
		"dok_sag": {"n": Vector3(0.02, -0.185, 0.02), "s": Vector3(0.15, -1.0, 0.25), "d": Vector3(0.52, -0.62, -0.16), "k": -26.0},      # dökerken sağ el testinin dibini kaldırır
		"sag": {"n": Vector3(0.190, 0.075, 0), "e": Vector3(0, 1, 0), "s": Vector3(1, 0, 0.15), "d": Vector3(0.40, -0.60, -0.12), "k": -66.0}, "sol": "ayna"},
	"bant": {"glb": "", "olcek": Vector3.ONE, "yer": Vector3(0.205, -0.055, -0.46), "don": Vector3(62, 0, -18),
		"sag": {"n": Vector3(0.056, 0.0, 0.062), "s": Vector3(0.66, 0.25, 0.70), "d": Vector3(0.42, -0.50, -0.05), "k": -50.0}},
	"kos": {"bos": true, "glb": "", "olcek": Vector3.ONE, "yer": Vector3.ZERO, "don": Vector3.ZERO, "sag": {"n": Vector3.ZERO, "k": -66.0}, "sol": "ayna"},
}

const TESTI_AGZI := Vector3(0, 0.150, -0.140)      # testinin ön dudağı (kendi yerelinde)
const AVUC := Vector3(0.0, -0.034, -0.088)        # avuçtaki çubuğun ekseni (elin yereli)
const AYA := Vector3(0.0, -0.020, -0.082)         # avucun yüzeye değen yeri
const KOL := "res://pismis/kol_ince.scn"           # alet/kol_ince.gd: 50 binlik kolun 12 bin üçgenlik hâli
const YEN := Vector2(-0.011, -0.012)               # kolun kesik ucunun ortası
const YEN_BAS := 0.560                             # yenin başladığı ve bittiği yer (elin yereli, z)
const YEN_SON := 1.25
const YEN_RENK := Color(0.078, 0.083, 0.070)
const BILEK := 48.0                                # bilek en çok bu kadar bükülür (derece)

var tutulan := ""
var egim := 0.0
var dunya: Variant = null
var _esya := {}
var _yerde := {}
var _sag: Node3D
var _sol: Node3D
var _gor := 0.0
var _iniyor := false
var _son := Transform3D.IDENTITY      # eşya elden çıkarken elin kameradaki yeri: eller oradan geri çekilir
var _sakli := false
var _faz := 0.0
var _itme := Vector3.ZERO
var uzat := 0.0                       # boş eller: 1 iki el öne açık
var ver: Variant = null               # boş eller: sağ elin tutacağı dünya noktası
var _uz := 0.0
var _vr := 0.0
var _parmak := 0


func kur() -> void:
	_sag = _kol(false)
	_sol = _kol(true)
	for k: String in TUT:
		var t: Dictionary = TUT[k]
		var n: Node3D
		if t.get("bos", false):
			n = Node3D.new()
		elif t["glb"] == "":      # koli bandı rulosu: Tolga'nın kendi eşyası
			n = _rulo()
		else:
			n = Malzeme.esya(t["glb"], t["olcek"], Color.WHITE, false)
			(n.get_child(0) as Node3D).rotation.y = deg_to_rad(float(t.get("cevir", 0.0)))      # testi: kulplar iki yana gelsin
			if t.get("bas", false):
				n.add_child(_tokmak_basi())
		n.visible = false
		add_child(n)
		_esya[k] = n
	_goster("")


## Gri koli bandı: içi karton, dışı parlak bant
func _rulo() -> Node3D:
	var o := Orgu.new()
	var N := 28
	for i in N:
		var a := i / float(N) * TAU
		var b := (i + 1) / float(N) * TAU
		var p := Vector3(cos(a), 0, sin(a))
		var q := Vector3(cos(b), 0, sin(b))
		var y := Vector3(0, 0.050, 0)
		var kr := Color(0.36, 0.26, 0.16)
		var gr := Color(0.40, 0.41, 0.43)
		o.dort(q * 0.084 - y, p * 0.084 - y, p * 0.084 + y, q * 0.084 + y, gr)
		o.dort(p * 0.045 - y, q * 0.045 - y, q * 0.045 + y, p * 0.045 + y, kr)
		for j in 2:      # iki yan yüz: bant katları, içte karton halka
			var ys := y if j == 0 else -y
			for h in 9:      # katların arası ince koyu çizgi
				var r0 := 0.050 + 0.034 * h / 9.0
				var r1 := 0.050 + 0.034 * (h + 1) / 9.0
				o.dort(p * r0 + ys, q * r0 + ys, q * r1 + ys, p * r1 + ys, gr * (0.84 if h % 2 else 0.70) * (0.94 + 0.06 * sin(a * 3.0 + h)), Color(-1, 0, 0), j == 0)
			o.dort(p * 0.045 + ys, q * 0.045 + ys, q * 0.050 + ys, p * 0.050 + ys, kr, Color(-1, 0, 0), j == 0)
	var n := Node3D.new()
	var mi := o.dugum(Malzeme.duz(Color(1.4, 1.4, 1.4)))
	n.add_child(mi)
	return n


## Büyük topun tokmağının başı: namlunun içini dolduran, demir çemberli ahşap tomruk (−z ucunda)
func _tokmak_basi() -> MeshInstance3D:
	var o := Orgu.new()
	var N := 30
	var R := 0.285
	var ah := Color(0.300, 0.205, 0.125)
	var de := Color(0.085, 0.082, 0.080)
	for i in N:
		var a := i / float(N) * TAU
		var b := (i + 1) / float(N) * TAU
		var p := Vector3(cos(a), sin(a), 0)
		var q := Vector3(cos(b), sin(b), 0)
		var k := 0.84 + 0.30 * fposmod(sin(floorf(i / 2.0) * 12.9) * 43.7, 1.0)      # damar: tahta tahta ton
		for s: Array in [[-1.24, -1.16, R, ah * k], [-1.16, -1.10, R + 0.008, de], [-1.10, -1.02, R, ah * k]]:
			o.dort(p * s[2] + Vector3(0, 0, s[1]), q * s[2] + Vector3(0, 0, s[1]), q * s[2] + Vector3(0, 0, s[0]), p * s[2] + Vector3(0, 0, s[0]), s[3], Color(-1, 0, 0), true)
		for h in 4:      # iki yüz: yıl halkaları
			var r0 := R * h / 4.0
			var r1 := R * (h + 1) / 4.0
			for z: Array in [[-1.02, false], [-1.24, true]]:
				var v := Vector3(0, 0, z[0])
				o.dort(p * r0 + v, p * r1 + v, q * r1 + v, q * r0 + v, ah * ((0.62 if h % 2 else 0.55) if h < 3 else 0.74), Color(-1, 0, 0), z[1])
	var mi := o.dugum(Malzeme.duz(Color.WHITE))
	return mi


func _kol(ayna: bool) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.set_meta("ayna", ayna)
	if not ResourceLoader.exists(KOL):
		return n
	var g := (load(KOL) as PackedScene).instantiate() as Node3D
	for m in Malzeme.giydir(g, Color(1.0, 1.0, 1.0), 1.0, false, 1.0):
		m.extra_cull_margin = 1.0
	n.add_child(g)
	var yen := _yen()
	n.add_child(yen)
	n.set_meta("yen", yen)
	n.set_meta("sk", g.find_children("*", "Skeleton3D", true, false)[0])
	return n


## Ceketin kolu dirsekten geriye uzar: uzanan kolun kesik ucu ekranda görünmesin
func _yen() -> MeshInstance3D:
	var o := Orgu.new()
	var N := 16
	var uc := [[YEN_BAS, 0.0585, 0.0], [0.64, 0.063, 0.0], [0.90, 0.076, -0.01], [YEN_SON, 0.090, -0.02]]      # [z, yarıçap, y kayması]
	for j in uc.size() - 1:
		for i in N:
			var a := i / float(N) * TAU
			var b := (i + 1) / float(N) * TAU
			var p := func(u: float, q: Array) -> Vector3: return Vector3(YEN.x + cos(u) * q[1], YEN.y + q[2] + sin(u) * q[1], q[0])
			o.dort(p.call(a, uc[j]), p.call(b, uc[j]), p.call(b, uc[j + 1]), p.call(a, uc[j + 1]), YEN_RENK)
	for i in o.v.size():
		o.n[i] = Vector3(o.v[i].x - YEN.x, o.v[i].y - YEN.y, 0).normalized()      # yuvarlak dursun
	return o.dugum(Malzeme.duz(Color.WHITE))


## Bütün parmakları aynı açıyla kıvırır (0 açık, −85 yumruk)
func _kivir(n: Node3D, c: float, bas := INF) -> void:
	var sk := n.get_meta("sk", null) as Skeleton3D
	if sk == null:
		return
	var i := 0
	for p: String in ["Isaret", "Orta", "Yuzuk", "Serce"]:
		for k: Array in [["1", 0.9], ["2", 0.95], ["3", 0.6]]:
			_don(sk, p + k[0], Vector3(c * k[1] * (1.0 + 0.03 * i), 0, 0))
		i += 1
	var b := c if bas == INF else bas
	_don(sk, "Bas2", Vector3(b * 0.45, 0, 0))
	_don(sk, "Bas3", Vector3(b * 0.5, 0, 0))


func _don(sk: Skeleton3D, ad: String, d: Vector3) -> void:
	var b := sk.find_bone(ad)
	if b >= 0:
		sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion.from_euler(d * (PI / 180.0)))


## Eli eşyanın verilen yerine oturtur. t: eşyanın duruşu (bu düğümün yerelinde), g: tutuş. El çubuğa dik gelir, kol dirseğe gider;
## aradaki açıyı bilek büker (en çok BILEK), kalanını kol verir.
func _kavra(n: Node3D, t: Transform3D, g: Dictionary) -> void:
	var p := t * (g["n"] as Vector3)
	var kol := ((g["d"] as Vector3) - position - p).normalized()      # dirsek kamerada sabit
	var s := (t.basis * (g["s"] as Vector3)).normalized()
	var y: Vector3
	var z: Vector3
	if g.has("e"):      # çubuk: el yerelinin x ekseni çubuk boyunca
		var x := (t.basis * (g["e"] as Vector3)).normalized()
		z = (kol - x * kol.dot(x)).normalized()
		y = z.cross(x)
		if y.dot(s) < 0.0:
			x = -x
			y = -y
	else:
		y = s
		z = (kol - y * kol.dot(y)).normalized()
	var h := Basis(y.cross(z), y, z)
	var aci := z.angle_to(kol)
	var kb := h
	if aci > 0.001:      # kolun duruşu: eli bileğin izin verdiği kadar bırakıp dirseğe dön
		var ek := z.cross(kol).normalized()
		kb = Basis(ek, minf(aci, deg_to_rad(BILEK))) * h
	var o := p - h * (AVUC if g.has("e") else AYA)
	var ayna: bool = n.get_meta("ayna")
	n.transform = Transform3D(kb * Basis.from_scale(Vector3(-1, 1, 1)) if ayna else kb, o)
	var yen := n.get_meta("yen", null) as Node3D
	if yen:      # kol ne kadar uzanırsa uzansın yenin ucu dirseğin (ekranın dışının) gerisinde biter
		var uz := maxf(1.0, (((g["d"] as Vector3) - position - p).length() + 0.25 - YEN_BAS) / (YEN_SON - YEN_BAS))
		yen.scale.z = uz
		yen.position.z = YEN_BAS * (1.0 - uz)
	var sk := n.get_meta("sk", null) as Skeleton3D
	if sk:
		var f := kb.inverse() * h
		if ayna:      # aynada x ters: dönmenin y ve z payı da ters
			var m := Basis.from_scale(Vector3(-1, 1, 1))
			f = m * f * m
		sk.set_bone_pose_rotation(sk.find_bone("El"), f.get_rotation_quaternion())


static func _aynala(g: Dictionary) -> Dictionary:
	var r := g.duplicate()
	for k: String in ["n", "e", "s", "d"]:
		if g.has(k):
			r[k] = (g[k] as Vector3) * Vector3(-1, 1, 1)
	return r


## Yerdeki eşya (tanım "esyalar"): {"ad", "yer", "don"}; eline alınca yerdeki kalkar, bırakınca döner
func yere(q: Dictionary, s: Saha) -> void:
	var t: Dictionary = TUT[q["ad"]]
	var n := Malzeme.esya(t["glb"], t["olcek"])
	s.add_child(n)
	n.position = s.yer(Tanim.v3(q["yer"]))
	n.rotation_degrees = Tanim.v3(q.get("don", [0, 0, 0]))
	if not q.get("kalir", false):
		_yerde[q["ad"]] = n


## yerden false: başkasının elinden alınır, yerdeki eşya yerinde kalır
func al(k: String, yerden := true) -> void:
	tutulan = k
	dunya = null
	egim = 0.0
	if yerden and _yerde.has(k):
		(_yerde[k] as Node3D).visible = false
	_gor = 0.0
	_iniyor = false
	_sakli = false
	uzat = 0.0
	ver = null
	_uz = 0.0
	_vr = 0.0
	_parmak = 0
	_goster(k)


func birak() -> void:
	geri(tutulan)
	tutulan = ""
	dunya = null
	_goster("")


## Eşya elden çıktı (namluya girdi): eller aşağı iner, sonra kaybolur
func cek() -> void:
	if tutulan != "":
		geri(tutulan)
		(_esya[tutulan] as Node3D).visible = false
		_son = (_esya[tutulan] as Node3D).transform
		dunya = null
		_iniyor = true


## Eşya görünür kalır, eller çekilir (namlunun arkasından geçen rulo gibi)
func sakla(x: bool) -> void:
	_sakli = x


## Yerdeki eşya yerine döner
func geri(k: String) -> void:
	if _yerde.has(k):
		(_yerde[k] as Node3D).visible = true


func it(v: Vector3) -> void:
	_itme = v


func esya(k: String) -> Node3D:
	return _esya[k]


## Testinin dudağı (dünya)
func agiz() -> Vector3:
	return (_esya["testi"] as Node3D).global_transform * TESTI_AGZI


func _goster(k: String) -> void:
	for e: String in _esya:
		(_esya[e] as Node3D).visible = e == k
	_sag.visible = k != ""
	_sol.visible = k != "" and TUT[k].has("sol")
	if k == "":
		return
	var t: Dictionary = TUT[k]
	_kivir(_sag, t["sag"]["k"], t["sag"].get("b", INF))
	if _sol.visible:
		var g: Dictionary = t["sag"] if t["sol"] is String else t["sol"]
		_kivir(_sol, g["k"], g.get("b", INF))
	yuruyus(0.0, 0.0)


func yuruyus(hiz: float, dt: float) -> void:
	_faz += hiz * dt * 1.9
	_gor = move_toward(_gor, 0.0 if _iniyor else 1.0, dt * (4.5 if _iniyor else 3.6))
	if tutulan == "":
		return
	if _iniyor and _gor <= 0.0:
		_iniyor = false
		birak()
		return
	var g := 1.0 - _gor
	var s := clampf(hiz / 3.0, 0.0, 1.0)
	_itme = _itme.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * dt))
	position = Vector3(sin(_faz) * 0.012 * s, -absf(cos(_faz)) * 0.014 * s - g * g * 0.5, 0) + _itme
	var q: Dictionary = TUT[tutulan]
	if q.get("bos", false):
		_bos_eller(s, dt)
		return
	var t: Transform3D
	if _iniyor:      # kol uzanmış kalmaz: dirsekten bükülüp gövdeye döner
		t = Transform3D(_son.basis, _son.origin.lerp(Vector3(_son.origin.x * 0.6, -0.42, -0.62), smoothstep(0.0, 0.85, g)))
	elif dunya is Transform3D:
		t = global_transform.affine_inverse() * (dunya as Transform3D)
	else:
		t = Transform3D(Basis.from_euler((q["don"] as Vector3) * (PI / 180.0)), q["yer"])
		if q.has("dok_yer"):
			var e := smoothstep(0.0, 1.0, egim)
			t = t.interpolate_with(Transform3D(Basis.from_euler((q["dok_don"] as Vector3) * (PI / 180.0)), q["dok_yer"]), e)
			# baş eğilince testi gövdeyle kalır: dudağı hep namlunun üstündedir
			var kam := get_parent() as Node3D
			t = Transform3D(Basis(Vector3.RIGHT, clampf(-kam.global_rotation.x, -0.5, 0.6) * 0.75 * e), Vector3.ZERO) * t
	(_esya[tutulan] as Node3D).transform = t
	_sag.visible = not _sakli
	_kavra(_sag, t, q["sag"])
	if q.has("dok_sag"):      # dökerken tutuş değişir: el kulptan dibe geçer
		var w := smoothstep(0.15, 0.85, egim)
		var a := 2 if w > 0.5 else 1
		if a != _parmak:
			_parmak = a
			_kivir(_sag, (q["dok_sag"] if a == 2 else q["sag"])["k"])
		if w > 0.0:
			var x := _sag.transform
			_kavra(_sag, t, q["dok_sag"])
			_sag.transform = x.interpolate_with(_sag.transform, w)
	if _sol.visible:
		_kavra(_sol, t, _aynala(q["sag"]) if q["sol"] is String else q["sol"])


## Boş eller. Koşuda yumruklar sırayla göğüs önüne gelir, geri çekilir (ayak vuruşuyla aynı evre); dururken ekranın altında kalır
func _bos_eller(s: float, dt: float) -> void:
	_uz = lerpf(_uz, uzat, 1.0 - exp(-12.0 * dt))
	_vr = lerpf(_vr, 1.0 if ver is Vector3 else 0.0, 1.0 - exp(-9.0 * dt))
	for i in 2:
		var y := 1.0 if i == 0 else -1.0
		var n := _sag if i == 0 else _sol
		var f := sin(_faz) * y      # +1: el önde
		var p := Vector3(0.30, -0.50, -0.42).lerp(Vector3(0.262 - 0.070 * f, -0.315 + 0.085 * f, -0.50 - 0.13 * f), s)
		var sirt := Vector3(0.92, 0.30, 0.10)
		var dir := Vector3(0.36, -0.52 - 0.05 * f, -0.16 + 0.12 * f)
		var u := smoothstep(0.0, 1.0, _uz)
		p = p.lerp(Vector3(0.175, -0.165, -0.66), u)
		sirt = sirt.lerp(Vector3(0.10, 0.30, 0.95), u)
		dir = dir.lerp(Vector3(0.40, -0.62, -0.10), u)
		p.x *= y
		sirt.x *= y
		dir.x *= y
		if i == 0 and _vr > 0.01 and ver is Vector3:
			var h := to_local(ver as Vector3) + position
			h = h.normalized() * clampf(h.length(), 0.35, 0.78)
			p = p.lerp(h, _vr)
			sirt = sirt.lerp(Vector3(0.75, 0.62, 0.1), _vr)
			dir = dir.lerp(Vector3(0.36, -0.60, -0.10), _vr)
		_kavra(n, Transform3D(Basis.IDENTITY, p), {"n": Vector3.ZERO, "s": sirt.normalized(), "d": dir})
	_sag.visible = not _sakli
	_sol.visible = not _sakli
	var a := 2 if _vr > 0.4 else 1 if _uz > 0.4 else 0
	if a != _parmak:
		_parmak = a
		_kivir(_sag, [-66.0, -12.0, -38.0][a])
		_kivir(_sol, [-66.0, -12.0, -66.0][a])

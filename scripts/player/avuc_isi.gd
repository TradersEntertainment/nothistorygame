extends Node
## Ne yapar: oyuncunun iki elini eşyaya göre yerleştirir. "avuc": küçük eşya sol avuçta yatar, sağ başparmak ve işaret parmağı anahtarını ya
##   da tepesini kıstırıp bilekten çevirir (saat, pusula, mühür). "yuk": yatık yük iki avucun üstünde, başparmaklar yanda (torba, bohça, somun).
## Nasıl kurulur: tek satır, Player üzerinden: player.avucta_cevir(esya, tutma, kistirma, aci) ya da player.iki_kolla(esya). Bırakmak: release_both().
## Ayarları: eşyanın "avuc_isi" metası ya da ESYA satırı (model adı → tutma noktaları); kol modeline göre parmaklar KOL tablosunda.
##
## Duruşlar dört kol modelinin derisinde ölçüldü (oyuncunun gözünden, kuyruksuz çizimle). Parmaklar yükün kendi kutusuna göre kapanır; kol
## omuzdan bileğe uzanır, avucun dönüşünü bilek alır. Yeni eşya için kod yazılmaz: ESYA'ya bir satır ya da eşyaya meta yeter

const SagTut := preload("res://scripts/player/sag_tut.gd")

const OMUZ := Vector3(0.2, -0.45, 0.12)      # sağ omuz (kameranın yereli); sol omuz aynası
const KOL_BOYU := 0.88                       # omuzdan bileğe en çok (m)
const GECIS := 0.28                          # el eşyaya bu sürede varır, bırakınca bu sürede ayrılır (sn)

## Kol modeli → avuç uzayında (sağ el; parmaklar -Z, el sırtı +Y, başparmak -X) duruşlar.
##   ic: yük altındaki avuç derisinin y'si · avuc: eşya yatan sol avuç {parmak, bas, y: eşyanın sırtının değdiği yer}
##   kistir: sağ kıstırma {isaret, ara: işaret parmağının yana açılışı, bas, o: iki parmak ucunun ortası}
const KOL := {
	"kol_nihat": {"ic": -0.026,
		"avuc": {"parmak": [[-14, -46], [-14, -48], [-16, -50], [-20, -56]], "bas": [-15, -10, 0, 0], "y": -0.022},
		"kistir": {"isaret": [-40, -38], "ara": 6, "bas": [-27, -29, -12, -11], "o": Vector3(-0.0253, -0.0662, -0.1087)}},
	"kol_tolga": {"ic": -0.031,
		"avuc": {"parmak": [[-12, -42], [-12, -46], [-16, -50], [-22, -54]], "bas": [-25, -20, 0, 0], "y": -0.027},
		"kistir": {"isaret": [-44, -46], "ara": 6, "bas": [-33, -21, -11, -11], "o": Vector3(-0.0285, -0.0704, -0.1171)}},
	"kol_tolga_pijama": {"ic": -0.027,
		"avuc": {"parmak": [[-14, -34], [-14, -32], [-18, -38], [-26, -46]], "bas": [-25, -20, 0, 0], "y": -0.032},
		"kistir": {"isaret": [-50, -44], "ara": 4, "bas": [-46, -27, -6, -15], "o": Vector3(-0.0281, -0.0504, -0.0746)}},
	"kol_hikmet": {"ic": -0.034,
		"avuc": {"parmak": [[-12, -42], [-12, -46], [-16, -50], [-24, -46]], "bas": [-35, 0, -30, 0], "y": -0.032},
		"kistir": {"isaret": [-42, -42], "ara": 4, "bas": [-42, -16, -12, -11], "o": Vector3(-0.043, -0.0636, -0.0998)}},
}

## Avuçta: eşya avucun neresinde (avuç uzayı x, z), parmaklar eşyanın sağından yukarı kaç derece uzanır
const AVUC := {"x": 0.002, "z": -0.085, "yon": 42.0, "ara": [2, 0, -2, -4]}
## Kıstırma: elin eşyanın yüzünde geldiği yön, parmak ucunun yüze eğimi, bileğin bakana yatması (derece); kalan üç parmak kıvrık
const KISTIR := {"yon": 40.0, "egim": 25.0, "yatis": 30.0, "parmak": [[-66, -58], [-74, -64], [-80, -64]], "ara": [1, -1, -3]}
const KISTIR_D := Vector3(0, -0.94, 0.34)      # avuç uzayında: parmak uçlarının baktığı yön
const KISTIR_N := Vector3(0, 0.34, 0.94)       # işaretten başparmağa
## Çevirme: bir tutuşta kaç derece, bilek kaç derece döner (ortadan iki yana), tutuşun ne kadarı çevirme (kalanında parmaklar açılıp geri gelir)
const CEVIR := {"adim": 60.0, "bilek": 24.0, "pay": 0.68, "ac": 9.0, "kalk": 0.007}

## Yük: dar (gülle, boyuna tutulan torba) ve geniş (bohça, somun, tepsi) duruş. x: ellerin ortadan uzaklığı (geniş yükte kenardan içeri pay),
## z: yükün avuçta değdiği yer, ice / kalk / don: parmakların içe dönmesi, ucunun kalkması, avucun birbirine bakması (derece), oy: yakına kayma
const YUK := {
	"dar": {"x": 0.045, "z": -0.065, "ice": 20.0, "kalk": 14.0, "don": -38.0, "oy": 0.2},      # bakana doğru uzanan torba, kese
	"genis": {"x": 0.045, "z": -0.065, "ice": 16.0, "kalk": 14.0, "don": 0.0, "oy": 0.2},
	"yan": {"x": 0.0, "z": -0.075, "ice": 30.0, "kalk": 10.0, "don": -72.0, "oy": -0.18},      # dik duran testi, küp: iki yanından
	"enine": {"x": 0.065, "z": -0.095, "ice": 12.0, "kalk": 48.0, "don": 12.0, "oy": 0.0},
}
const DAR := 0.08           # yarım eni bundan dar yük "dar" tutulur (m)
const TOP_DON := [0.06, 0.2, -26.0, -60.0]      # yuvarlak yük büyüdükçe avuçlar yanlara çıkar: yarıçap (en az, en çok) → don
const YUK_ARA := [3, 0, -3, -6]
const EN_ACIK := 0.24       # eller ortadan en çok bu kadar açılır (m)

## Eşya (model ya da düğüm adı) → tutma noktaları (eşyanın yereli, m).
##   tutma: avuca değen yer (sırtı) · yuz: bakana dönük yüzün yönü · ust: eşyanın üst yönü · kistirma: iki parmağın tuttuğu yer
const ESYA := {
	# kistir_yon: kıstıran elin eşyanın yüzünde geldiği yön (derece; 0 sağ, 90 üst; yoksa KISTIR) · bilek: çevirirken bileğin dönüşü (yoksa CEVIR)
	"fr_saat": {"tutma": Vector3(0, 0, -0.009), "yuz": Vector3(0, 0, 1), "ust": Vector3(0, 1, 0), "kistirma": Vector3(0.0118, -0.0092, 0.022), "kistir_yon": 24.0, "bilek": 16.0},      # anahtar sağ altta; el sağdan gelir: kadran açık, bilek en çok 47° bükülür (eksiye inince ön kol soldan gelip bileği kırıyordu)
}

var oyuncu: Player
var esya: Node3D
var kip := ""               # "avuc" | "yuk"
var veri := {}
var aci := 0.0              # istenen dönüş (derece, saat yönü +)
var _w := 0.0
var _t := 0.0
var _bitti := false
var _uygun := {}            # elin yükü kavrayan hesabı (kol modeli değişince yenilenir)
var _durus := ""             # eller yerleşince değişmez
var _sarildi := false        # bu karede bir elin hesabı yapıldı
static var _bellek := {}     # aynı yük aynı duruşta yeniden ele alınınca hesap tekrarlanmaz
var _son := [null, null]    # bırakınca ellerin durduğu yer: [sol, sağ]


## Bu eşyayı tutan parça (varsa o, yoksa yeni). Eski eşyanın eli hemen bırakılır
static func al(p: Player, it: Node3D) -> Node:
	var eski: Node = p.get_node_or_null("AvucIsi")
	if eski != null and eski.esya == it and not eski._bitti:
		return eski
	if eski != null:
		eski._alet(true)
		eski.name = "AvucIsiEski"
		eski.queue_free()
	var n: Node = (load("res://scripts/player/avuc_isi.gd") as GDScript).new()
	n.name = "AvucIsi"
	n.oyuncu = p
	n.esya = it
	p.add_child(n)
	return n


func _init() -> void:
	process_priority = 50      # Player'ın kendi el yürütmesinden sonra, HandRig'in kemik yazmasından (100) önce


## Eşya sol avuçta. kistirma INF: sağ el karışmaz. Dönüş: eşyanın çevrilen parçasının gösterilecek açısı (derece); parmaklar yeniden
## tutarken parça durur, tutunca döner
func avuc(tutma: Vector3, kistirma: Vector3, istenen: float) -> float:
	if kip != "avuc":
		kip = "avuc"
		veri = _esya_verisi()
		_basla()
	if tutma != Vector3.INF:
		veri["tutma"] = tutma
	if kistirma != Vector3.INF:
		veri["kistirma"] = kistirma
	aci = istenen
	return _kademe()[0]


## Yük iki avucun üstünde. ayar: YUK satırındaki alanlardan değişecekler, "duruş" (dar | genis | enine), "kutu" (AABB, eşyanın yereli)
func yuk(ayar: Dictionary) -> void:
	kip = "yuk"
	veri = _esya_verisi()
	veri.merge(ayar, true)
	_uygun.clear()
	_basla()


## Player'ın iki elli tutuşu başlar (alet cebe girer, kolluk uzar; release_both bırakır). Kol modeli yoksa eller buradaki noktalarda kalır
func _basla() -> void:
	var b := SagTut.kutu(esya)
	var c := b.get_center()
	var yan := Vector3(b.size.x * 0.4, 0, 0)
	var alt := Vector3(c.x, b.position.y - 0.03, c.z)
	oyuncu.avuclarla(alt - yan, alt + yan, esya)


## Parça hâlâ eşyayı tutuyor mu: Player başka bir şeyi iki elle tutmaya başladıysa ya da bıraktıysa biter
func _surer() -> bool:
	return is_instance_valid(esya) and esya.is_inside_tree() and oyuncu._both_r != Vector3.INF and oyuncu._both_target != null \
			and oyuncu._both_target.get_ref() == esya


func _esya_verisi() -> Dictionary:
	if esya.has_meta("avuc_isi"):
		return (esya.get_meta("avuc_isi") as Dictionary).duplicate()
	for ad: String in ESYA:
		if String(esya.name).begins_with(ad) or String(esya.get_meta("model", "")).ends_with(ad):
			return (ESYA[ad] as Dictionary).duplicate()
	return {}


## [gösterilen açı, bileğin açısı, parmakların açılması 0..1]
func _kademe() -> Array:
	var t: float = CEVIR["adim"]
	var n := floorf(aci / t)
	var u := aci / t - n
	var pay: float = CEVIR["pay"]
	var b: float = veri.get("bilek", CEVIR["bilek"])
	if u < pay:
		var s := smoothstep(0.0, 1.0, u / pay)
		return [(n + s) * t, lerpf(-b, b, s), 0.0]
	var g := (u - pay) / (1.0 - pay)
	return [(n + 1.0) * t, lerpf(b, -b, smoothstep(0.0, 1.0, g)), sin(g * PI)]


func _kol(r: HandRig) -> Dictionary:
	return KOL.get(HandRig.EL_KOLU.get(r.kol, r.kol), {})


func _process(delta: float) -> void:
	if not is_instance_valid(oyuncu) or oyuncu.camera == null:
		queue_free()
		return
	if not _bitti and not _surer():
		_bitti = true
		var baska := oyuncu._both_r != Vector3.INF      # eller başka işe geçti: hemen bırak
		if baska:
			_sifirla(true)
			queue_free()
			return
		_alet(false)      # kumanda, tarayıcı: el yerine dönerken açık avucun üstünde yüzüyordu, dönünce görünür
	_t += delta
	_w = move_toward(_w, 0.0 if _bitti else 1.0, delta / GECIS)
	if _bitti and _w <= 0.0:
		_sifirla()
		queue_free()
		return
	var l: HandRig = oyuncu.free_rig
	var r: HandRig = oyuncu.rig
	if l == null or r == null or not l.model_mi() or not r.model_mi() or _kol(l).is_empty() or _kol(r).is_empty():
		return      # kol modeli yok: Player'ın eski yumruk tutuşu kalır
	if not _bitti:
		var X := oyuncu.camera.global_transform.affine_inverse() * esya.global_transform
		_son = _avuc_yeri(X, l, r) if kip == "avuc" else _yuk_yeri(X, l, r)
	if _bitti:
		r.pose(r.grip)      # parmaklar kendi tutuşuna döner (yük bırakılınca açık kalıyorlardı)
	var k := smoothstep(0.0, 1.0, _w)
	_koy(l, oyuncu.free_hand, _son[0], k)
	_koy(r, oyuncu.hand, _son[1], k)


func _sifirla(baska := false) -> void:
	_alet(true)
	if is_instance_valid(oyuncu) and oyuncu.free_rig != null and oyuncu.free_rig.palm != null:
		oyuncu.free_rig.palm.rotation = Vector3.ZERO
		if not baska:
			oyuncu.free_rig.curl(-15.0)
			if oyuncu.rig != null and oyuncu.rig.palm != null:
				oyuncu.rig.pose(oyuncu.rig.grip)


func _alet(gorunsun: bool) -> void:
	if is_instance_valid(oyuncu) and oyuncu.rig != null and oyuncu.rig.socket != null:
		oyuncu.rig.socket.visible = gorunsun


# ---------------------------------------------------------------- duruşlar (hepsi kameranın yerelinde)

static func _dik(v: Vector3, n: Vector3) -> Vector3:
	return (v - n * v.dot(n)).normalized()


## Verilmeyen tutma noktaları eşyanın kutusundan: en ince ekseni yüzü, bakana dönük yanı ön
func _tamamla(X: Transform3D) -> void:
	if veri.has("tutma") and veri.has("yuz") and veri.has("ust"):
		return
	var b := SagTut.kutu(esya)
	var i := b.get_shortest_axis_index()
	var y := Vector3.ZERO
	y[i] = 1.0
	if (X.basis * y).z < 0.0:
		y = -y
	var u := Vector3.ZERO
	u[(i + 1) % 3 if absf((X.basis.orthonormalized()[(i + 1) % 3] as Vector3).y) > absf((X.basis.orthonormalized()[(i + 2) % 3] as Vector3).y) else (i + 2) % 3] = 1.0
	if (X.basis * u).y < 0.0:
		u = -u
	veri.merge({"yuz": y, "ust": u, "tutma": b.get_center() - y * b.size[i] * 0.5})


func _avuc_yeri(X: Transform3D, l: HandRig, r: HandRig) -> Array:
	_tamamla(X)
	var N := (X.basis * (veri["yuz"] as Vector3)).normalized()
	var Y := _dik(X.basis * (veri["ust"] as Vector3), N)
	var S := Y.cross(N)      # eşyanın sağı
	var a := deg_to_rad(float(veri.get("yon", AVUC["yon"])))
	var f := S * cos(a) + Y * sin(a)
	var b := Y * cos(a) - S * sin(a)
	var kl := _kol(l)["avuc"] as Dictionary
	var sol := {"P": Basis(-b, -N, -f), "pel": Vector3(AVUC["x"], kl["y"], AVUC["z"]), "hedef": X * (veri["tutma"] as Vector3), "sol": true,
		"parmak": kl["parmak"], "ara": AVUC["ara"], "bas": kl["bas"]}
	if not veri.has("kistirma"):
		return [sol, {"indir": true}]      # sağ elin işi yok: kadrajdan iner
	var q := _kademe()
	var ks := _kol(r)["kistir"] as Dictionary
	var y := deg_to_rad(float(veri.get("kistir_yon", KISTIR["yon"])) - float(q[1]))      # saat yönü: bilek eksi yöne döner
	var e := deg_to_rad(float(KISTIR["egim"]))
	var g := S * cos(y) + Y * sin(y)
	var d := -(g * cos(e) + N * sin(e))
	var n := _dik(S * sin(y) - Y * cos(y), d).rotated(d, deg_to_rad(float(KISTIR["yatis"])))
	var P := Basis(n.cross(d), n, d) * Basis(KISTIR_N.cross(KISTIR_D), KISTIR_N, KISTIR_D).orthonormalized().transposed()
	var ac: float = float(q[2])
	var pr: Array = [[float(ks["isaret"][0]) + CEVIR["ac"] * ac, float(ks["isaret"][1]) + CEVIR["ac"] * ac]]
	pr.append_array(KISTIR["parmak"])
	var ar: Array = [ks["ara"]]
	ar.append_array(KISTIR["ara"])
	var bs: Array = (ks["bas"] as Array).duplicate()
	bs[2] = float(bs[2]) + CEVIR["ac"] * ac
	bs[3] = float(bs[3]) + CEVIR["ac"] * ac
	return [sol, {"P": P.orthonormalized(), "pel": ks["o"], "hedef": X * (veri["kistirma"] as Vector3) + N * (float(CEVIR["kalk"]) * ac),
		"sol": false, "parmak": pr, "ara": ar, "bas": bs}]


func _yuk_yeri(X: Transform3D, l: HandRig, r: HandRig) -> Array:
	_sarildi = false
	return [_yuk_eli(X, l, true), _yuk_eli(X, r, false)]


## Bir elin yükün altındaki yeri: yükün ağırlık çizgisinden avucun baktığı yöne yüzeye kadar
func _yuk_eli(X: Transform3D, rg: HandRig, sol: bool) -> Variant:
	var kb: AABB = veri["kutu"] if veri.has("kutu") else SagTut.kutu(esya)
	var olc := X.basis.get_scale()
	var h := kb.size * 0.5 * olc
	var R := X.basis.orthonormalized()
	var m := X * kb.get_center()
	# Yükün en uzun ekseni; kesiti yuvarlaksa boru gibi sarılır
	var u := h.max_axis_index()
	var h1 := h[(u + 1) % 3]
	var h2 := h[(u + 2) % 3]
	var boru: bool = veri.get("boru", absf(h1 - h2) < 0.18 * maxf(h1, h2))
	var ek: Vector3 = R[u]
	var en := absf(R.x.x) * h.x + absf(R.y.x) * h.y + absf(R.z.x) * h.z      # ekranda yarım en
	if boru:
		en = lerpf(minf(h1, h2), h[u], ek.x * ek.x)
	var top := h[u] < minf(h1, h2) * 1.25      # gülle, dolu kese: her yönden yuvarlak
	var ds := "dar"
	if boru and not top:
		ds = "yan" if absf(ek.y) > 0.7 else ("enine" if absf(ek.x) > 0.6 else "dar")
	elif not top and en > DAR:
		ds = "genis"
	if _t > 0.6 and _durus != "":      # yük elde eğilse de (testi dökerken) eller yer değiştirmez
		ds = _durus
	_durus = ds
	ds = String(veri.get("durus", ds))
	var D := (YUK[ds] as Dictionary).duplicate()
	if top:
		D["don"] = remap(clampf(minf(h1, h2), TOP_DON[0], TOP_DON[1]), TOP_DON[0], TOP_DON[1], TOP_DON[2], TOP_DON[3])
	D.merge(veri, true)
	var s := -1.0 if sol else 1.0
	var x: float = D["x"] if ds in ["dar", "yan"] else clampf(en - float(D["x"]), 0.05, EN_ACIK)
	var P := _yuk_cercevesi(-s, D)
	var n := P.y      # el sırtının baktığı yön (yükten dışarı)
	var rr := minf(h1, h2)
	var hed: Vector3
	if top:
		hed = m + n * rr + Vector3(s * x * minf(1.0, 0.06 / rr), 0, 0)
	elif boru:
		var nd := _dik(n, ek)
		var oy: float = float(D["oy"]) * h[u]
		# "yan": karnına (eşyanın kendi ekseninde aşağı); öbürlerinde bakana doğru
		var q := ek * (oy * signf((X.basis * Vector3.UP).dot(ek))) if ds == "yan" else Vector3(s * x, 0, oy * absf(ek.z))
		hed = m + ek * clampf(q.dot(ek), -h[u] * 0.85, h[u] * 0.85) + nd * rr
	else:
		var q := Vector3(s * x, 0, float(D["oy"]) * 0.1)
		var t := 0.0
		while t < 0.6 and _icinde(R, h, q + n * t):
			t += 0.004
		hed = m + q + n * t
	var pel := Vector3(0, _kol(rg)["ic"], D["z"])
	# Parmakların hesabı bir kez; yük elde başka yöne dönerse (yerine oturunca) yenilenir
	var an := "%s%d" % [rg.kol, int(sol)]
	var qr := R.get_rotation_quaternion()
	if not _uygun.has(an) or (_t - float(_uygun[an][3]) > 0.25 and (_uygun[an][2] as Quaternion).angle_to(qr) > 0.12):
		var A := P.transposed()
		var c := A * (m - hed) + pel
		var bel := "%s %s %s %s" % [an, h.snappedf(0.004), (A * R).get_rotation_quaternion().get_euler().snappedf(0.05), c.snappedf(0.004)]
		if not _bellek.has(bel):
			if _sarildi:      # karede tek el hesaplanır (15-25 ms): öbürü sonraki karede
				return null if not _uygun.has(an) else _uygun[an][4]
			_sarildi = true
			if _bellek.size() > 60:
				_bellek.clear()
			_bellek[bel] = _sar(rg, {"R": A * R, "c": c, "h": Vector3(rr, rr, rr) if top else h, "u": u, "boru": boru or top, "r": rr})
		_uygun[an] = (_bellek[bel] as Array) + [qr, _t, null]
	var pz: Array = _uygun[an]
	pz[4] = {"P": P, "pel": pel, "hedef": hed, "sol": sol, "parmak": pz[0], "ara": YUK_ARA, "bas": pz[1]}
	return pz[4]


static func _yuk_cercevesi(s: float, D: Dictionary) -> Basis:
	var a := deg_to_rad(float(D["ice"]))
	var k := deg_to_rad(float(D["kalk"]))
	var f := Vector3(s * sin(a), 0, -cos(a)).rotated(Vector3.RIGHT, k)
	var b := Vector3.DOWN.rotated(Vector3.RIGHT, k)
	var x := b.cross(-f) * (-1.0 if s > 0.0 else 1.0)
	return Basis(Vector3.BACK, deg_to_rad(float(D["don"])) * s) * Basis(x, b, -f)


static func _icinde(R: Basis, h: Vector3, q: Vector3) -> bool:
	var y := R.transposed() * q
	return absf(y.x) < h.x and absf(y.y) < h.y and absf(y.z) < h.z


# ---------------------------------------------------------------- parmaklar yükü sarar (avuç uzayında kemik zinciri)

const _PARMAK_R := [0.0088, 0.0078, 0.0062]      # boğumların yarıçapı
const _BAS_R := [0.0115, 0.0105, 0.0072]
const _UC := {"Isaret": 0.013, "Orta": 0.014, "Yuzuk": 0.012, "Serce": 0.011, "Bas": 0.014}
const _GIR := 0.0015                             # deri yüke bu kadar yaslanır


static func _uzak(S: Dictionary, p: Vector3) -> float:
	var q: Vector3 = (S["R"] as Basis).transposed() * (p - (S["c"] as Vector3))
	var h: Vector3 = S["h"]
	if S["boru"]:
		var u: int = S["u"]
		var r: float = S["r"]
		var a := maxf(absf(q[u]) - (h[u] - r), 0.0)
		q[u] = a
		return q.length() - r
	var d := q.abs() - h
	return minf(maxf(d.x, maxf(d.y, d.z)), 0.0) + d.max(Vector3.ZERO).length()


static func _zincir(rg: HandRig, ad: String, q1: Quaternion, u2: float, u3: float) -> Array:
	var a := Transform3D(Basis((rg._rest[ad + "1"] as Quaternion) * q1), rg._rest_p[ad + "1"])
	var b := a * Transform3D(Basis((rg._rest[ad + "2"] as Quaternion) * Quaternion(Vector3.RIGHT, u2)), rg._rest_p[ad + "2"])
	var c := b * Transform3D(Basis((rg._rest[ad + "3"] as Quaternion) * Quaternion(Vector3.RIGHT, u3)), rg._rest_p[ad + "3"])
	return [a.origin, b.origin, c.origin, c.origin - c.basis.z * float(_UC[ad])]


static func _bosluk(S: Dictionary, z: Array, rr: Array) -> Array:
	var o: Array = []
	for i in 3:
		var en := INF
		for j in 4:
			en = minf(en, _uzak(S, (z[i] as Vector3).lerp(z[i + 1], j / 3.0)) - float(rr[i]))
		o.append(en)
	return o


## [[kök, uç] ×4, başparmak]: yüke gömülmeyen, ona en yakın duruş
static func _sar(rg: HandRig, S: Dictionary) -> Array:
	var par: Array = []
	for i in 4:
		var ad: String = HandRig.PARMAK_AD[i]
		var iyi := INF
		var sec: Array = [-6, -10]
		for k in 9:
			for m in 9:
				var kok := 6.0 - 9.0 * k
				var uc := -8.0 - 9.0 * m
				var b := _bosluk(S, _zincir(rg, ad, Quaternion.from_euler(Vector3(deg_to_rad(kok), deg_to_rad(float(YUK_ARA[i])), 0)),
					deg_to_rad(uc), deg_to_rad(uc * HandRig.UC_ORAN)), _PARMAK_R)
				if minf(b[0], minf(b[1], b[2])) < -_GIR:
					continue
				var puan: float = 0.3 * b[0] + b[1] + b[2]
				if puan < iyi:
					iyi = puan
					sec = [kok, uc]
		par.append(sec)
	# Başparmak yükün yanından yukarı uzanır (dışa ve biraz avucun üstüne)
	var en_iyi := INF
	var bas: Array = [20, 10, -10, -10]
	for y in [26, 12, -2, -16]:
		for o in [22, 6, -10, -26, -42]:
			for t in [0, -18, -36]:
				for v in [0, -20]:
					var q := HandRig._N0.inverse() * Quaternion.from_euler(Vector3(deg_to_rad(-20.0 + o), deg_to_rad(10.0 + y), deg_to_rad(-30)))
					var z := _zincir(rg, "Bas", q, deg_to_rad(t), deg_to_rad(v))
					var b := _bosluk(S, z, _BAS_R)
					if minf(b[1], b[2]) < -_GIR:
						continue
					var puan: float = b[1] + b[2] + 0.0004 * absf(y - 12) + 0.0002 * absf(o + 10)
					if puan < en_iyi:
						en_iyi = puan
						bas = [y, o, t, v]
	return [par, bas]


# ---------------------------------------------------------------- el düğümlerine yazma

func _koy(rg: HandRig, el: Node3D, d: Variant, k: float) -> void:
	if d == null or el == null or not el.visible or rg.palm == null:
		return
	if d.has("indir"):
		el.position = el.position.lerp(Vector3(0.28, -0.85, -0.3), k)
		return
	var P: Basis = d["P"]
	var sol: bool = d["sol"]
	var w: Vector3 = (d["hedef"] as Vector3) - P * (d["pel"] as Vector3)
	var om := Vector3(-OMUZ.x, OMUZ.y, OMUZ.z) if sol else OMUZ
	w = om + (w - om).limit_length(KOL_BOYU)      # yerdeki eşyaya uzanırken kol uzamaz
	var z := (om - w).normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT
	var B := Basis(x, z.cross(x).normalized(), z)
	var S := Basis.from_scale(Vector3(-1, 1, 1)) if sol else Basis.IDENTITY
	var h := Transform3D(B * S, w) * rg.transform.affine_inverse()
	el.position = el.position.lerp(h.origin, k)
	el.quaternion = el.quaternion.slerp(h.basis.get_rotation_quaternion(), k)
	rg.palm.quaternion = rg.palm.quaternion.slerp((S * B.transposed() * P).get_rotation_quaternion(), k)
	for i in 4:
		var f: Array = d["parmak"][i]
		_don(rg.fingers[i][0], Vector3(f[0], d["ara"][i], 0), k)
		_don(rg.fingers[i][1], Vector3(f[1], 0, 0), k)
	var t: Array = d["bas"]
	_don(rg.thumb[0], Vector3(-20.0 + t[1], 10.0 + t[0], -30), k)
	_don(rg.thumb[1], Vector3(t[2], 0, 0), k)
	_don(rg.thumb[2], Vector3(t[3], 0, 0), k)


static func _don(n: Node3D, derece: Vector3, k: float) -> void:
	n.rotation_degrees = n.rotation_degrees.lerp(derece, k)

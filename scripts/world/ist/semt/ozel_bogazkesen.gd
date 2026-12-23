extends RefCounted
## BOĞAZKESEN 1452 (Bölüm 33o, scripts/level/bogaz.gd) — yalnız GÖRÜNÜŞ (class_name YOK, preload ile).
## · Eski set her zamanki gibi kurulur; çarpışması, düğümleri, rastgele sayı sırası aynı kalır. Yenisi gelen çizimin `layers`ı 0 olur
##   (`visible = false` yok: WorldWalk görünmeyenin çarpışmasını da kapatır). Yeni düğüm "no_walk" taşır, çarpışması yoktur.
## · Oynayan parça (kalas, merdiven, çıkrık, tambur, asılı taş, top) kendi düğümünün altında yeni ağını taşır; merdiven 2'ye çocuk
##   EKLENMEZ (bölüm çocuklarını sırayla gezip rastgele sayı çeker), ağları yerinde değişir.
## · Hisarın duvarı kendi biçimiyle durur, yalnız yüzü kitin taşıdır; P17-A (Rumeli Hisarı) gelince `_hisar` değişir.
## · Kaynak: kit parçaları (ozel_s3.k()), gök-su-zemin assets/models/g/halic. Biri eksikse hiçbir şey konmaz, eski çizim kalır.
const DUNYA := "yok"                  # şehir kancası çağırmaz: Boğazkesen kendi sahnesinden (bogaz.gd) kurulur
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const GUN := preload("res://scripts/world/ist/ist3d_gun.gd")
const HALIC := "res://assets/models/g/halic/"
const KAYNAK := ["gok/ist_gok.gd", "gok/su.gdshader", "gok/su_dalga.png", "gok/su_leke.png", "zemin/arazi3d.gd", "zemin/zemin3d.gdshader",
	"zemin/zemin3d_renk.webp", "zemin/zemin3d_normal.jpg", "zemin/zemin3d_makro_a.webp", "zemin/zemin3d_makro_b.webp"]
const GEREK := ["uskudar_yelkenli", "galata_yuk_a", "galata_yuk_b", "galata_vinc", "galata_tekne", "galata_sur_kule", "galata_sur_dilim", "p11_kadirga", "p11_fusta", "p11_kayik",
	"p11_sal", "p11_Kagni", "p11_KalasIstifi", "p11_FiciIstifi", "p11_Tezgah", "p11_HalatKangali", "p11_HasirSepet", "p11_HendekTopragi", "p11_Ocak",
	"ev_9_sira", "ev_44_sira", "ev_50_sira"]
const GEREK_BITKI := ["kutuk", "cinar", "servi", "fistik_cami", "defne", "defne_cali", "cali", "ihlamur", "ot_a", "ot_b", "ot_kuru"]
## Şablon kuşakları (P12/P14 duzen.py): [malzeme, v üst, v alt, boy m]; yatay 8 m = U 1
const BANT := {"kesme": ["p12_a", 0.70751953, 0.9921875, 2.27734375], "moloz": ["p12_b", 0.70166016, 0.9921875, 2.32421875], "ahsap": ["p12_c", 0.67382813, 0.74902344, 0.6015625],
	"kereste": ["p12_c", 0.67382813, 0.74902344, 0.6015625]}
const TAS_GOZ := [[30, 1562, 300, 1668], [320, 1562, 600, 1668], [620, 1562, 890, 1668], [930, 1562, 1180, 1668], [1190, 1562, 1430, 1668], [1466, 1562, 1700, 1668], [1710, 1562, 1950, 1668], [180, 1562, 450, 1668]]      # p12_c: kireçtaşı kuşağı, derzsiz
const HALAT_GOZ := [1762, 1982, 2030, 2034]          # p14_v: bükümlü halat
const DEMIR_GOZ := [1956, 1336, 2036, 1484]          # p14_v: kara demir
const UC_GOZ := [16, 1395, 700, 1420]                # p12_c: tahta (fıçı kapağı, flanş)
## Malzeme türleri: [kit malzemesi, ton, doygunluk]. Taze ocak taşı eski surdan açık ve tek renge yakındır; Anadolu Hisarı'nın 58 yıllık taşı koyu.
const TUR := {"tas": ["p12_a", Vector3(1.58, 1.50, 1.34), 0.50], "tas_h": ["p12_c", Vector3(1.22, 1.16, 1.03), 0.85], "kirik": ["p12_c", Vector3(0.62, 0.58, 0.50), 0.85], "moloz": ["p12_b", Vector3(1.22, 1.17, 1.07), 0.55], "moloz_kaya": ["p12_c", Vector3(0.60, 0.59, 0.55), 0.6],
	"kereste": ["p12_c", Vector3(2.65, 2.35, 1.95), 1.0], "direk": ["p12_c", Vector3(1.75, 1.50, 1.20), 1.0], "ip": ["p14_v", Vector3(1.0, 1.0, 1.0), 0.9],
	"demir": ["p14_v", Vector3(1.0, 1.0, 1.0), 0.8], "tunc": ["p14_v", Vector3(3.4, 2.5, 1.45), 1.0]}
const GUNES := {"gunduz": Vector2(-44, 34), "ikindi": Vector2(-18, 160)}      # 33o'nun ekseninde +z doğu, +x güney: ağustosta kuşluk (kulenin deniz yüzü yan ışıkta), kasımda alçak ikindi
const ASYA_Z := 520.0
const RIHTIM := 52.0                                # taş rıhtımın yarı boyu; ötesi doğal kıyı (çarpışma eskisi gibi düz)

static var vekil: GDScript = null                   # sınama aracı verir (docs/_kanit_semt/s3/arac/bogazkesen/set.gd): kaynak(yol), KIT
static var _mal := {}
static var _ton := []                               # [kitin malzemesi, bizim tonlu kopya]
static var _p1 := FastNoiseLite.new()


static func _hazir() -> bool:
	if vekil != null:
		S3.kit = load(vekil.get_script_constant_map()["KIT"])
	if vekil == null:
		for y: String in KAYNAK:
			if not ResourceLoader.exists(HALIC + y):
				push_error("SEMT EKSIK halic/" + y)
				return false
	return S3.k() != null and S3.tam(GEREK.map(_ad) + GEREK_BITKI.map(func(b: String) -> String: return S3.bitki(b)))


## Parçanın kitteki adı: P11 parçası kitte "p11/<ad>", "<ad>" ya da "p11_<ad>" olabilir
static func _ad(ad: String) -> String:
	if ad.begins_with("p11_"):
		for q: String in ["p11/" + ad.trim_prefix("p11_"), ad.trim_prefix("p11_")]:
			if S3.k() != null and S3.k().call("var_mi", q):
				return q
	return ad


## Kurulumda gereken bütün dosyalar: gök, su, zemin ve kit parçaları (semt_kit.gd surum() kaydından)
static func _kaynaklar() -> Array:
	var o: Array = KAYNAK.map(func(y: String) -> String: return HALIC + y)
	for y: String in ["gok/ist_gok.gdshader", "gok/gok_bulut.png", "gok/gok_bulut_yan.png", "gok/gok_tul.png"]:
		o.append(HALIC + y)
	if _imza("surum") < 0:
		return o
	var kayit: Dictionary = S3.k().call("surum")
	var kok: String = S3.k().get_script_constant_map().get("KOK", "")
	var mal: Dictionary = kayit.get("malzeme", {})
	for ad: String in ["p12_a", "p12_b", "p12_c", "p12_d", "p14_h", "p14_u", "p14_v", "bitki"]:
		if mal.has(ad):
			o.append(kok + String(mal[ad]["golgelendirici"]))
			for d: String in mal[ad]["doku"].values():
				o.append(kok + d)
	var paket: Dictionary = kayit.get("paket", {})
	for ad: String in GEREK.map(_ad) + BITKI.map(func(q: Array) -> String: return S3.bitki(q[1], q[2])):
		for p: String in paket:
			if (paket[p]["parca"] as Dictionary).has(ad.trim_prefix(p + "/")):
				for d: String in (paket[p]["parca"][ad.trim_prefix(p + "/")]["dosya"] as Dictionary).values():
					o.append(kok + p + "/" + d)
				break
	return o


static func _kay(yol: String) -> Resource:
	return load(HALIC + yol) if ResourceLoader.exists(HALIC + yol) else vekil.call("kaynak", yol) as Resource


## bogaz.gd _ready() sonunda, semt bayrağı ("Rumeli Hisarı") açıkken çağrılır; bolum "33o". Kaynak eksikse hiçbir şey yapmaz.
static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	if not _hazir():
		return
	var s := Is.new()
	s.name = "BogazkesenYeni"
	s.b = ebeveyn
	s.set_meta("no_walk", true)
	s.set_meta("no_bake", true)
	ebeveyn.add_child(s)
	if ebeveyn.get_parent() != null:
		ebeveyn.get_parent().child_entered_tree.connect(s.yeni)
	_p1.seed = 1452
	_p1.frequency = 0.02
	_p1.fractal_octaves = 4
	s.on_yukle(_kaynaklar())
	_sirala(s)
	# Kapak resmi 0,8 sn sonra çekilir (--shots) ve sınama aracı hemen çeker: orada kurulum tek seferde biter
	if String(GameState.shots_dir) != "" or ebeveyn.has_meta("hemen"):
		s.bitir()


## bogaz.gd make_november() sonunda çağrılır
static func kasim(ebeveyn: Node3D) -> void:
	var s := ebeveyn.get_node_or_null("BogazkesenYeni") as Is
	if s != null:
		s.kip = "ikindi"
		if s.oldu:
			_isik(s)


## Kurulum sırası: ağır hesap iş parçacığında, ana parçacıkta kare başına en çok ~4 ms iş
class Is extends Node3D:
	var b: Node3D
	var kip := "gunduz"
	var kuyruk: Array = []
	var d := {}                      # iş parçacığı sonuçları
	var gorev := {}                  # ad → görev no
	var eski: Array = []             # gizlenecek eski çizimler
	var su: Array = []
	var zemin: Array = []
	var oldu := false
	var en_uzun := 0.0
	var en_uzun_ad := ""
	var agir: Array = []             # 4 ms'yi aşan işler (ölçü)
	var yuk: Array = []              # iş parçacığında yüklenen kaynakların yolu; hepsi gelmeden kuyruk başlamaz
	var tut: Array = []              # yüklenenler: kurucu load() dediğinde önbellekten gelir

	func on_yukle(yollar: Array) -> void:
		for y: String in yollar:
			if not y in yuk and ResourceLoader.exists(y) and ResourceLoader.load_threaded_request(y) == OK:
				yuk.append(y)

	func yuklendi(beklet: bool) -> bool:
		while not yuk.is_empty():
			if not beklet and ResourceLoader.load_threaded_get_status(yuk[0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			tut.append(ResourceLoader.load_threaded_get(yuk.pop_front()))
		return true

	func is_ver(ad: String, f: Callable) -> void:
		gorev[ad] = WorkerThreadPool.add_task(func() -> void: d[ad] = f.call())

	func bekle(ad: String) -> bool:
		if not gorev.has(ad):
			return true
		if not WorkerThreadPool.is_task_completed(gorev[ad]):
			return false
		WorkerThreadPool.wait_for_task_completion(gorev[ad])
		gorev.erase(ad)
		return true

	## ad: beklenecek hesap ("" = yok), f: ana parçacıkta yapılacak iş
	func ekle(ad: String, f: Callable) -> void:
		kuyruk.append([ad, f])

	func _process(_dt: float) -> void:
		if not yuklendi(false):
			return
		var t0 := Time.get_ticks_usec()
		while not kuyruk.is_empty():
			if kuyruk[0][0] != "" and not bekle(kuyruk[0][0]):
				return
			var t := Time.get_ticks_usec()
			(kuyruk[0][1] as Callable).call()
			var ms := (Time.get_ticks_usec() - t) * 0.001
			if ms > en_uzun:
				en_uzun = ms
				en_uzun_ad = String((kuyruk[0][1] as Callable).get_method()) + " " + String(kuyruk[0][0])
			if ms > 4.0:
				agir.append("%s %s %.1f" % [(kuyruk[0][1] as Callable).get_method(), str((kuyruk[0][1] as Callable).get_bound_arguments().slice(1)).left(60), ms])
			kuyruk.pop_front()
			if Time.get_ticks_usec() - t0 > 3500:
				return
		tut.clear()
		set_process(false)

	func bitir() -> void:
		yuklendi(true)
		while not kuyruk.is_empty():
			if kuyruk[0][0] != "" and not bekle(kuyruk[0][0]):
				OS.delay_msec(1)
				continue
			(kuyruk[0][1] as Callable).call()
			kuyruk.pop_front()
		set_process(false)

	## Bölüme sonradan giren düğüm (yeni taş): çocukları konduktan sonra bakılır
	func yeni(n: Node) -> void:
		if oldu and n is Node3D:
			await get_tree().process_frame
			if is_instance_valid(n) and is_inside_tree():
				load("res://scripts/world/ist/semt/ozel_bogazkesen.gd")._tas_giydir(n)

	func _exit_tree() -> void:
		yuklendi(true)
		for ad: String in gorev:
			WorkerThreadPool.wait_for_task_completion(gorev[ad])
		gorev.clear()


# ================================================================ ağ

## Şablon atlaslı yüzey toplayıcı: UV yatay 8 m; UV2 = metre / 16 (büyük leke); renk: R örtme, G su izi, B dip kiri, A 0 (deniz izi 0,04 tuz, 0,08 ıslak)
class Ag:
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var T := PackedFloat32Array()
	var U := PackedVector2Array()
	var W := PackedVector2Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()

	func kose(p: Vector3, n: Vector3, t: Vector3, w: float, u: Vector2, l: Vector2, c: Color) -> void:
		P.append(p)
		N.append(n)
		T.append_array([t.x, t.y, t.z, w])
		U.append(u)
		W.append(l)
		C.append(c)

	## p: sol alt, sağ alt, sağ üst, sol üst (dışarıdan bakınca); u: dört köşenin atlas yeri; c: dört renk ya da tek
	func dort(p: Array, u: Array, c: Array, n := Vector3.ZERO, ls := Vector2.ZERO) -> void:
		var e1: Vector3 = p[1] - p[0]
		var e2: Vector3 = p[3] - p[0]
		if n == Vector3.ZERO:
			n = e1.cross(e2).normalized()
		var du: Vector2 = u[1] - u[0]
		var dv: Vector2 = u[3] - u[0]
		var t := (e1 * dv.y - e2 * du.y) * signf(du.x * dv.y - du.y * dv.x)      # +U yönü
		var y := (e1 * dv.x - e2 * du.x) * signf(du.x * dv.y - du.y * dv.x)      # −V (resmin yukarısı) yönü
		t = (t - n * t.dot(n)).normalized()
		var w := 1.0 if n.cross(t).dot(y) >= 0.0 else -1.0
		var o := P.size()
		var l0 := Vector2.ZERO
		for i in 4:
			var q: Vector3 = p[i]
			var l := Vector2(q.x + q.z, q.y) / 16.0 + ls if absf(n.y) < 0.7 else Vector2(q.x, q.z) / 16.0 + ls
			if i == 0:                       # UV2.x −4…4 içinde kalmalı: 8'in katı kitte "duvar yönü" damgasıdır, güneşi keser
				l0 = l.floor()
			kose(q, n, t, w, u[i], l - l0, c[i] if c.size() > 1 else c[0])
		I.append_array([o, o + 2, o + 1, o, o + 3, o + 2])

	## Malzeme verilmezse çağıran ana parçacıkta takar (ağ iş parçacığında kurulabilsin)
	func ag(m: Material = null) -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = P
		a[Mesh.ARRAY_NORMAL] = N
		a[Mesh.ARRAY_TANGENT] = T
		a[Mesh.ARRAY_TEX_UV] = U
		a[Mesh.ARRAY_TEX_UV2] = W
		a[Mesh.ARRAY_COLOR] = C
		a[Mesh.ARRAY_INDEX] = I
		var r := ArrayMesh.new()
		if not P.is_empty():
			r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			if m != null:
				r.surface_set_material(0, m)
		return r


static func _bv(bant: String, m: float) -> float:          # kuşağın m yüksekliğinin v'si (0 alt, boy üst)
	var q: Array = BANT[bant]
	return lerpf(q[2], q[1], clampf(m / float(q[3]), 0.0, 1.0))


static func _t(p: Vector3, yaw := 0.0, olcek := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * olcek), p)


## Örgü yüz: hat boyunca (dışarıdan soldan sağa) y0(t)…y1 arası; sıralar dünyanın y'siyle ortak, her kuşak kendi kaymasıyla (yineleme okunmaz)
static func _yuz(a: Ag, hat: PackedVector2Array, nor: PackedVector3Array, y0: float, y1: float, bant: String, tohum: int, yer: Callable = Callable(), ref := 0.0, islak := false) -> void:
	var boy: float = BANT[bant][3]
	var s := PackedFloat32Array([0.0])
	for i in range(1, hat.size()):
		s.append(s[i - 1] + hat[i].distance_to(hat[i - 1]))
	var k0 := floori((y0 - ref) / boy)
	var k1 := ceili((y1 - ref) / boy - 1e-4)
	for k in range(k0, k1):
		var ya := maxf(y0, ref + k * boy)
		var yb := minf(y1, ref + (k + 1) * boy)
		if yb - ya < 0.01:
			continue
		var kay := fposmod(sin((k + 3) * 12.9898 + tohum * 4.137) * 437.585, 1.0)
		var va := _bv(bant, ya - ref - k * boy)
		var vb := _bv(bant, yb - ref - k * boy)
		for i in hat.size() - 1:
			var o := a.P.size()
			for j in 2:
				for y: float in [ya, yb]:
					var h := hat[i + j]
					var g := y0 if not yer.is_valid() else float(yer.call(h.x, h.y))
					var u := y - g
					var c := Color(lerpf(0.60, 0.94, smoothstep(-0.2, 2.6, u)), 0.10 + 0.22 * smoothstep(3.0, 0.0, y1 - y), 0.55 * smoothstep(1.3, 0.0, u), 0.0)
					if islak:
						c.a = 0.080 if y < 0.25 else (0.044 if y < 0.75 else 0.0)
					var n := nor[mini(i + j, nor.size() - 1)] if nor.size() == hat.size() else nor[i]
					a.kose(Vector3(h.x, y, h.y), n, Vector3.UP.cross(n), 1.0, Vector2(s[i + j] / 8.0 + kay, va if y == ya else vb), Vector2((s[i + j] - s[s.size() - 1] * 0.5) / 16.0 + fposmod(tohum * 0.331, 0.6) - 0.3, y / 16.0), c)
			a.I.append_array([o, o + 3, o + 2, o, o + 1, o + 3])


## Yatık yüz (döşeme): x'te dilimli, z'de kuşak boyunda; kutu yereli
static func _ust(a: Ag, xf: Transform3D, x0: float, x1: float, z0: float, z1: float, bant: String, tohum: int, ort := 0.9) -> void:
	var boy: float = BANT[bant][3]
	var n := maxi(1, ceili((z1 - z0) / boy))
	for k in n:
		var za := z1 - k * boy
		var zb := maxf(z0, za - boy)
		var u0 := fposmod(sin((k + tohum) * 78.233) * 437.5, 1.0)
		var p := [xf * Vector3(x0, 0, za), xf * Vector3(x1, 0, za), xf * Vector3(x1, 0, zb), xf * Vector3(x0, 0, zb)]
		var u := [Vector2(u0, _bv(bant, 0)), Vector2(u0 + (x1 - x0) / 8.0, _bv(bant, 0)), Vector2(u0 + (x1 - x0) / 8.0, _bv(bant, za - zb)), Vector2(u0, _bv(bant, za - zb))]
		a.dort(p, u, [Color(ort, 0.1, 0.25, 0)])


## Eski kutunun yerine aynı ölçüde örgülü kutu; `sirt` > 0: üstü hafif sırtlı (mazgal dişi yağmur tutmaz)
static func _orgu_kutu(a: Ag, xf: Transform3D, b: Vector3, tohum: int, ref: float, yer := Callable(), sirt := 0.0, bant := "kesme") -> void:
	var h := b * 0.5
	var y0 := xf.origin.y - h.y
	var y1 := xf.origin.y + h.y
	var K := [Vector3(-h.x, 0, h.z), Vector3(h.x, 0, h.z), Vector3(h.x, 0, -h.z), Vector3(-h.x, 0, -h.z)]
	for i in 4:
		var p: Vector3 = xf * (K[i] as Vector3)
		var q: Vector3 = xf * (K[(i + 1) % 4] as Vector3)
		var hat := PackedVector2Array()
		var m := maxi(1, roundi(p.distance_to(q) / 3.0))
		for j in m + 1:
			var r := p.lerp(q, float(j) / m)
			hat.append(Vector2(r.x, r.z))
		var n := (q - p).cross(Vector3.UP).normalized()
		var nor := PackedVector3Array()
		for j in m + 1:
			nor.append(n)
		_yuz(a, hat, nor, y0, y1, bant, tohum * 4 + i, yer, ref)
	var ust := Transform3D(xf.basis, xf * Vector3(0, h.y, 0))
	if sirt <= 0.0:
		_ust(a, ust, -h.x, h.x, -h.z, h.z, bant, tohum)
		return
	var g := 0.05                      # sırtlı kapak taşı: dört yana hafif taşar
	for i in 4:
		var p: Vector3 = ust * ((K[i] as Vector3) * Vector3(1 + g / h.x, 0, 1 + g / h.z))
		var q: Vector3 = ust * ((K[(i + 1) % 4] as Vector3) * Vector3(1 + g / h.x, 0, 1 + g / h.z))
		var t := ust * Vector3(0, sirt, 0)
		var pk: float = _bv(bant, 0.60)
		var u0 := fposmod(tohum * 0.137 + i * 0.21, 1.0)
		a.dort([p, q, q.lerp(t, 0.92), p.lerp(t, 0.92)], [Vector2(u0, pk), Vector2(u0 + p.distance_to(q) / 8.0, pk), Vector2(u0 + p.distance_to(q) / 8.0, _bv(bant, 0.60 + h.x)), Vector2(u0, _bv(bant, 0.60 + h.x))], [Color(0.96, 0.05, 0.1, 0)])


static func _goz_uv(r: Array, ters: int) -> Array:
	var a := Vector2(r[0], r[3]) / 2048.0
	var b := Vector2(r[2], r[1]) / 2048.0
	var u := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
	match posmod(ters, 4):               # aynı göz dört yönde kullanılır: damar yan yana taşlarda tekrar etmez
		1:
			return [u[1], u[0], u[3], u[2]]
		2:
			return [u[3], u[2], u[1], u[0]]
		3:
			return [u[2], u[3], u[0], u[1]]
	return u


## Yontma blok (tek taş): kenarları pahlı, köşeleri bir santim oynak; altı yok (yere ya da taşa oturur)
static func _blok(a: Ag, xf: Transform3D, b: Vector3, no: int, ort := 0.92) -> void:
	var h := b * 0.5
	var kisa := minf(b.x, minf(b.y, b.z))
	var pah := clampf(kisa * 0.055, 0.008, 0.03)
	var oyn := minf(kisa * 0.025, 0.012)
	const K := [Vector3(-1, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]
	const EKSEN := [2, 0, 2, 0]
	# köşenin, normali `ek` ekseninde olan yüzdeki yeri (öbür iki eksende pah kadar içeride; dipte pah yok)
	var kos := func(k: int, ust: bool, ek: int) -> Vector3:
		var s: Vector3 = K[k] + Vector3(0, 1.0 if ust else -1.0, 0)
		var c := s * h
		for q in 3:
			if q != ek and (q != 1 or ust):
				c[q] -= s[q] * pah
		var n := no * 7.1 + k * 3.7 + (11.0 if ust else 0.0)
		return xf * (c + Vector3(sin(n), sin(n * 1.7) if ust else 0.0, sin(n * 2.3)) * oyn)
	var ls := Vector2(no * 0.37, no * 0.19)
	var goz := func(i: int) -> Array: return _goz_uv(TAS_GOZ[(no * 3 + i * 5) % TAS_GOZ.size()], no + i)
	var g0: Array = TAS_GOZ[no % TAS_GOZ.size()]
	var kenar := _goz_uv([g0[0] + 40, g0[1] + 40, g0[0] + 90, g0[1] + 60], 0)
	var cu := Color(ort, 0.05, 0.08, 0)
	var cd := Color(0.62 * ort, 0.05, 0.3, 0)
	var ck := Color(minf(ort + 0.05, 1.0), 0.0, 0.04, 0)
	for i in 4:
		var m := (i + 1) % 4
		var e: int = EKSEN[i]
		var f: int = EKSEN[m]
		a.dort([kos.call(i, false, e), kos.call(m, false, e), kos.call(m, true, e), kos.call(i, true, e)], goz.call(i), [cd, cd, cu, cu], Vector3.ZERO, ls)
		a.dort([kos.call(m, false, e), kos.call(m, false, f), kos.call(m, true, f), kos.call(m, true, e)], kenar, [cd, cd, ck, ck], Vector3.ZERO, ls)
		a.dort([kos.call(i, true, e), kos.call(m, true, e), kos.call(m, true, 1), kos.call(i, true, 1)], kenar, [ck], Vector3.ZERO, ls)
		var p0: Vector3 = kos.call(m, true, e)
		var p1: Vector3 = kos.call(m, true, f)
		var p2: Vector3 = kos.call(m, true, 1)
		var n := (p1 - p0).cross(p2 - p0).normalized()
		var o := a.P.size()
		for q: Vector3 in [p0, p2, p1]:
			a.kose(q, n, (p1 - p0).normalized(), 1.0, kenar[0], Vector2(0.1, 0.1), ck)
		a.I.append_array([o, o + 1, o + 2])
	a.dort([kos.call(0, true, 1), kos.call(1, true, 1), kos.call(2, true, 1), kos.call(3, true, 1)], goz.call(4), [cu], Vector3.ZERO, ls)


## Yuvarlak direk a→b: lif boyunca U, çevrede tek kalasın yüzü (ek yeri okunmaz)
static func _direk(g: Ag, p: Vector3, q: Vector3, r0: float, r1: float, no: int, seg := 7, bant := "ahsap", uc := true) -> void:
	var y := (q - p).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var L := p.distance_to(q)
	var tahta := (no % 4) / 4.0
	var bv: float = BANT[bant][3]
	var va := _bv(bant, (tahta + 0.03) * bv)
	var vb := _bv(bant, (tahta + 0.22) * bv)
	var u0 := fposmod(no * 0.317, 1.0)
	var m := maxi(1, ceili(L / (1.3 if r0 > 0.05 else 3.0)))      # ince gövde düz boru değildir: halka halka hafif eğri ve boğumlu
	var egri := func(k: int) -> Vector3: return Vector3.ZERO if k == 0 or k == m else (x * sin(no * 1.3 + k * 1.7) + z * cos(no * 2.1 + k * 2.3)) * r0 * 0.20
	for i in m:
		var ta := float(i) / m
		var tb := float(i + 1) / m
		var o := g.P.size()
		for j in seg + 1:
			var w := TAU * j / seg
			var n := x * cos(w) + z * sin(w)
			var v := lerpf(va, vb, absf(1.0 - 2.0 * float(j) / seg))
			var bit := (1.0 if j * 2 < seg else -1.0)
			for t: float in [ta, tb]:
				var hk := i if t == ta else i + 1
				var c: Vector3 = p.lerp(q, t) + egri.call(hk) + n * lerpf(r0, r1, t) * (1.0 + 0.07 * sin(no * 3.1 + hk * 2.3))
				g.kose(c, n, y, bit, Vector2(u0 + t * L / 8.0, v), Vector2(t * L / 16.0 + fposmod(no * 0.194, 1.0), w * r0 / 16.0 + fposmod(no * 0.317, 1.0)), Color(0.90 if n.y > -0.5 else 0.66, 0.05, 0.05, 0))
		for j in seg:
			var e := o + j * 2
			g.I.append_array([e, e + 2, e + 1, e + 1, e + 2, e + 3])
	if uc:
		for s in 2:
			var c := p if s == 0 else q
			var n := -y if s == 0 else y
			var r := r0 if s == 0 else r1
			var o := g.P.size()
			g.kose(c, n, x, 1.0, Vector2(u0, lerpf(va, vb, 0.5)), Vector2.ZERO, Color(0.8, 0, 0, 0))
			for j in seg + 1:
				var w := TAU * j / seg
				g.kose(c + (x * cos(w) + z * sin(w)) * r, n, x, 1.0, Vector2(u0 + 0.004 * cos(w), lerpf(va, vb, 0.5 + 0.4 * sin(w))), Vector2.ZERO, Color(0.8, 0, 0, 0))
			for j in seg:
				g.I.append_array([o, o + 2 + j, o + 1 + j] if s == 0 else [o, o + 1 + j, o + 2 + j])


## Kalas: xf'in x'i boyunca uzanan tahta (boy b.x), yüzleri tek tahtadan
static func _kalas(g: Ag, xf: Transform3D, b: Vector3, no: int, bant := "kereste") -> void:
	var h := b * 0.5
	var bv: float = BANT[bant][3]
	var th := (no * 7 % 4) / 4.0
	var va := _bv(bant, (th + 0.012) * bv)
	var vb := _bv(bant, (th + 0.238) * bv)
	var u0 := fposmod(no * 0.273 + 0.11, 1.0)
	var u1 := u0 + b.x / 8.0
	var q := PackedVector3Array()
	for i in 8:
		q.append(xf * (Vector3([-1, 1, 1, -1][i % 4], -1 if i < 4 else 1, [1, 1, -1, -1][i % 4]) * h))
	var ton := 0.86 + 0.10 * fposmod(no * 0.618, 1.0)
	var uz := [Vector2(u0, va), Vector2(u1, va), Vector2(u1, vb), Vector2(u0, vb)]
	var vk := lerpf(va, vb, clampf(b.y / maxf(b.z, 0.01), 0.1, 1.0))
	var ke := [Vector2(u0, va), Vector2(u1, va), Vector2(u1, vk), Vector2(u0, vk)]
	var l := Vector2(no * 0.31, no * 0.17)
	g.dort([q[4], q[5], q[6], q[7]], uz, [Color(ton, 0.05, 0.1, 0)], Vector3.ZERO, l)
	g.dort([q[3], q[2], q[1], q[0]], uz, [Color(ton * 0.62, 0.05, 0.1, 0)], Vector3.ZERO, l)
	g.dort([q[0], q[1], q[5], q[4]], ke, [Color(ton * 0.9, 0.05, 0.1, 0)], Vector3.ZERO, l)
	g.dort([q[2], q[3], q[7], q[6]], ke, [Color(ton * 0.9, 0.05, 0.1, 0)], Vector3.ZERO, l)
	var uc := [Vector2(u0, va), Vector2(u0 + 0.006, va), Vector2(u0 + 0.006, vk), Vector2(u0, vk)]
	g.dort([q[1], q[2], q[6], q[5]], uc, [Color(ton * 0.75, 0, 0.1, 0)], Vector3.ZERO, l)
	g.dort([q[3], q[0], q[4], q[7]], uc, [Color(ton * 0.75, 0, 0.1, 0)], Vector3.ZERO, l)


## Dönel (kova, fıçı, sarım): prof [(r, y)…], U çevrede; goz: atlas gözü (piksel) ya da bant
static func _torna(g: Ag, xf: Transform3D, prof: Array, seg: int, goz: Array, tur_u := 1.0, ort := 0.9) -> void:
	var L := 0.0
	for i in prof.size() - 1:
		L += (prof[i] as Vector2).distance_to(prof[i + 1])
	var l := 0.0
	for i in prof.size() - 1:
		var a: Vector2 = prof[i]
		var b: Vector2 = prof[i + 1]
		var l1 := l + a.distance_to(b)
		var d := (b - a).normalized()
		var o := g.P.size()
		for j in seg + 1:
			var w := TAU * j / seg
			var n := (xf.basis * Vector3(cos(w) * d.y, -d.x, sin(w) * d.y)).normalized()
			var t := (xf.basis * Vector3(sin(w), 0, -cos(w))).normalized()
			var u := 1.0 - fposmod(float(j) / seg * tur_u, 1.0001)
			for k in 2:
				var q := a if k == 0 else b
				g.kose(xf * Vector3(cos(w) * q.x, q.y, sin(w) * q.x), n, t, 1.0, Vector2(lerpf(goz[0], goz[2], u), lerpf(goz[3], goz[1], (l if k == 0 else l1) / L)) / 2048.0, Vector2(j * 0.1, q.y) / 16.0, Color(ort, 0.05, 0.08, 0))
		for j in seg:
			var e := o + j * 2
			g.I.append_array([e, e + 2, e + 1, e + 1, e + 2, e + 3])
		l = l1


## Kırık taş: küre, dokuz düzlemle yontulur; yüzler düz
static func _kaya(tohum: int) -> Ag:
	var r := RandomNumberGenerator.new()
	r.seed = 900 + tohum
	var D := []
	for i in 9:
		D.append([Vector3(r.randf_range(-1, 1), r.randf_range(-0.8, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(0.42, 0.70)])
	D.append([Vector3.DOWN, 0.35])
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 9
	sm.rings = 5
	var ar := sm.get_mesh_arrays()
	var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var K: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
	var f := func(p: Vector3) -> Vector3:
		var u := 1.0
		for q: Array in D:
			var e := p.dot(q[0])
			if e > 0.01:
				u = minf(u, float(q[1]) / e)
		return p * u * Vector3(1.0, 0.75, 0.85)
	var a := Ag.new()
	for i in range(0, K.size(), 3):
		var p0: Vector3 = f.call(V[K[i]])
		var p1: Vector3 = f.call(V[K[i + 1]])
		var p2: Vector3 = f.call(V[K[i + 2]])
		var n := (p2 - p0).cross(p1 - p0)
		if n.length() < 1e-5:
			continue
		n = n.normalized()
		var R: Array = TAS_GOZ[(tohum * 3 + int(n.x * 2.0 + 5.0) + int(n.z * 2.0 + 5.0)) % TAS_GOZ.size()]
		var t := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := t.cross(n)
		var o := a.P.size()
		for p: Vector3 in [p0, p1, p2]:
			var u := Vector2(clampf(p.dot(t) * 0.5 + 0.5, 0, 1), clampf(0.5 - p.dot(y) * 0.5, 0, 1))
			a.kose(p, n, t, 1.0, Vector2(lerpf(R[0], R[2], u.x), lerpf(R[1], R[3], u.y)) / 2048.0, Vector2(p.x + p.z, p.y) / 16.0 + Vector2(tohum * 0.21, 0), Color(lerpf(0.55, 0.95, smoothstep(-0.3, 0.3, p.y)), 0.05, 0.25 * smoothstep(0.1, -0.3, p.y), 0))
		a.I.append_array([o, o + 1, o + 2])
	return a


# ================================================================ malzeme ve ışık

## Kitin malzemesi: yükleyicinin malzeme(ad)'ı varsa ondan, yoksa bir parçanın yüzeyinden (yüzey sırası = ek["atlas"])
static func _kit_mal(ad: String) -> Material:
	if _mal.has(ad):
		return _mal[ad]
	var k := S3.k()
	var n := _imza("malzeme")
	if n > 0:
		_mal[ad] = k.call("malzeme", "p12", ad) if n > 1 else k.call("malzeme", ad)
		return _mal[ad]
	return null


## Yükleyicinin işlevi kaç değişken alıyor (yoksa -1): semt_kit.gd malzeme(aile, yüzey), isik(kip, ortam, güneş)
static func _imza(islev: String) -> int:
	for f: Dictionary in S3.k().get_script_method_list():
		if f["name"] == islev:
			return (f["args"] as Array).size()
	return -1


## Kit gölgelendiricisinin tonlu kopyası (aynı doku, aynı ışık): resmin rengi `ton` ile çarpılır, `doy` ile durulur. Çapa satırı bulunmazsa kitinki.
static func _tonlu(ad: String, ton: Vector3, doy: float) -> Material:
	var an := "%s|%s|%.2f" % [ad, ton, doy]
	if _mal.has(an):
		return _mal[an]
	var m := _kit_mal(ad) as ShaderMaterial
	if m == null:
		return _kit_mal(ad)
	# p14_h ve p14_v'nin gölgelendiricisi p12'ninkiyle aynı metindir (fark yalnız kesikli ağda): tek gölgelendirici derlenir
	var k := ((_kit_mal("p12_a") if ad in ["p14_h", "p14_v"] else m) as ShaderMaterial).shader.code
	var re := RegEx.create_from_string("#include \"([^\"]+)\"")
	for i in 4:
		var e := re.search(k)
		if e == null:
			break
		k = k.replace(e.get_string(), (load(e.get_string(1)) as ShaderInclude).code)
	const CAPA := "vec3 a = dog(rk.rgb);"
	if not k.contains(CAPA):
		_mal[an] = m
		return m
	var ad_kod := "kod|" + k.md5_text()      # aynı metin tek gölgelendirici: bir kez derlenir
	if not _mal.has(ad_kod):
		k = k.replace(CAPA, CAPA + "\n	a = mix(vec3(dot(a, vec3(0.30, 0.59, 0.11))), a, bk_doy) * bk_ton;")
		k = k.insert(k.find("uniform "), "uniform vec3 bk_ton = vec3(1.0);\nuniform float bk_doy = 1.0;\n")
		var sh := Shader.new()
		sh.code = k
		_mal[ad_kod] = sh
	var y := ShaderMaterial.new()
	y.shader = _mal[ad_kod]
	y.set_shader_parameter("bk_ton", ton)
	y.set_shader_parameter("bk_doy", doy)
	_mal[an] = y
	_ton.append([m, y])
	_esle(m, y)
	return y


static func _esle(m: ShaderMaterial, y: ShaderMaterial) -> void:
	for u: Dictionary in m.shader.get_shader_uniform_list():
		var v: Variant = m.get_shader_parameter(u["name"])
		if v != null:
			y.set_shader_parameter(u["name"], v)


static func _m(tur: String) -> Material:
	return _tonlu(TUR[tur][0], TUR[tur][1], TUR[tur][2])


## Bölümün güneşi, göğü, pusu: GUN satırı. Kişi için motorun güneşi KISI satırında kalır, parçalar kendi payını kitten alır.
static func _isik(s: Is) -> void:
	var g: Dictionary = GUN.GUN[s.kip]
	var ks: Array = GUN.KISI[s.kip]
	var sun: DirectionalLight3D = s.b.get("sun")
	var we: WorldEnvironment = s.b.get("env")
	var e := we.environment
	var gok := _kay("gok/ist_gok.gd") as GDScript
	e.set_meta("kendi_tonu", true)
	sun.rotation_degrees = Vector3(GUNES[s.kip].x, GUNES[s.kip].y, 0)
	sun.light_color = ks[0]
	sun.light_energy = ks[1]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_split_1 = 0.10
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.22                # 0,10 ile yatık taş ve kalasta çapraz tarama izi kalıyordu
	sun.shadow_normal_bias = 3.0
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = g["poz"]
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = ks[2]
	e.ambient_light_energy = ks[3]
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_density = 0.00050 if s.kip == "gunduz" else 0.00065
	e.fog_light_color = gok.call("sis_renk", s.kip)
	e.fog_sky_affect = 0.0
	e.fog_aerial_perspective = 0.0
	e.fog_sun_scatter = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.glow_hdr_threshold = 0.95
	e.glow_bloom = 0.03
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.08
	var gm: ShaderMaterial = gok.call("kur", e, s.kip, sun)
	gm.set_shader_parameter("disk", 1.0)
	gm.set_shader_parameter("yumusak", 0.3)
	for m: ShaderMaterial in s.su:
		gok.call("su", m, s.kip, sun)
	if _imza("isik") > 1:
		S3.k().call("isik", s.kip, e, sun)
	elif _imza("isik") == 1:
		S3.k().call("isik", s.kip)
	for ad: String in ["p12_a", "p12_b", "p12_c", "p12_d", "p12_h", "p14_h", "p14_u", "p14_v"]:      # güneşin yönü bölümün kendisininki
		if _kit_mal(ad) is ShaderMaterial:
			(_kit_mal(ad) as ShaderMaterial).set_shader_parameter("gun_yon", sun.global_basis.z.normalized())
	for q: Array in _ton:
		_esle(q[0], q[1])
	var kat := GUN.gunes_carpan(s.kip)
	for m: ShaderMaterial in s.zemin:
		m.set_shader_parameter("gunes", Basis.from_euler(Vector3(deg_to_rad(GUNES[s.kip].x), deg_to_rad(GUNES[s.kip].y), 0)).z)
		m.set_shader_parameter("gok", g["gok_ust"])
		m.set_shader_parameter("ufuk", g["gok_ufuk"])
		m.set_shader_parameter("zemin", g["yer_sekme"])
		m.set_shader_parameter("poz", g["poz"])
		m.set_shader_parameter("gunes_kat", (kat.x + kat.y + kat.z) / 3.0)


static func _zemin_mal(cali: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _kay("zemin/zemin3d.gdshader")
	for q: Array in [["d_renk", "zemin3d_renk.webp"], ["d_normal", "zemin3d_normal.jpg"], ["makro_a", "zemin3d_makro_a.webp"], ["makro_b", "zemin3d_makro_b.webp"]]:
		m.set_shader_parameter(q[0], _kay("zemin/" + q[1]))
	for k: String in ["doku_var", "doku_yeni", "makro_var", "son", "golgeli", "isik_var"]:
		m.set_shader_parameter(k, 1.0)
	m.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
	var renk := {"c_ot": "5b6b2e", "c_ot2": "4a5a25", "c_kuru": "77704a", "c_toprak": "6a5439", "c_camur": "4a3a29", "c_cakil": "7f7666", "c_kum": "b3a182", "c_kaya": "8a8374"}
	for k: String in renk:
		m.set_shader_parameter(k, Color(renk[k]))
	m.set_shader_parameter("kuruluk", 0.34)
	m.set_shader_parameter("cignenme", 0.12)
	m.set_shader_parameter("ipucu_guc", 0.8)
	m.set_shader_parameter("cali", cali)
	m.set_shader_parameter("su_y", 0.0)
	m.set_shader_parameter("kiyi_duz", 1.0)
	return m


# ================================================================ sıra

static func _sirala(s: Is) -> void:
	s.visible = false                    # yalnız yeni kök: hepsi hazır olunca bir karede açılır, eski çizim o an çekilir
	var K := _kutular(s.b)
	var oyn := {"boy": s.b.get("ladder1").get("height"), "m2": (s.b.get("ladder2") as Node3D).get_children().filter(_silindir).map(func(c: MeshInstance3D) -> Vector2: return Vector2((c.mesh as CylinderMesh).bottom_radius, (c.mesh as CylinderMesh).height))}
	s.is_ver("rumeli", func() -> Array: return _rumeli_hesap().map(_arazi_ag))
	s.is_ver("asya", func() -> Array: return _asya_hesap().map(_arazi_ag))
	s.is_ver("su", _su_ag.bind(Vector2(360, 181.5), 2.0))
	s.is_ver("asinma", _asinma_hesap)
	s.is_ver("hisar", func() -> Dictionary: return _pisir(_hisar_hesap(K)))
	s.is_ver("iskele", func() -> Dictionary: return _pisir(_iskele_hesap()))
	s.is_ver("rihtim", func() -> Dictionary: return _pisir(_rihtim_hesap()))
	s.is_ver("serpme", _serpme_hesap)
	s.is_ver("bitki", _bitki_hesap)
	s.is_ver("oynar", _oynar_hesap.bind(oyn))
	s.ekle("", _su_mal.bind(s))
	for i in 4:
		s.ekle("su", _su_kur.bind(s, i))
	s.ekle("asinma", _zemin_kur.bind(s))
	for i in 5:
		s.ekle("rumeli", _arazi_koy.bind(s, "rumeli", i))
	for i in 3:
		s.ekle("asya", _arazi_koy.bind(s, "asya", i))
	for tur: String in TUR:
		s.ekle("", _m.bind(tur))
	for ad: String in ["hisar", "iskele", "rihtim"]:
		for i in ORGU.size():
			s.ekle(ad, _orgu_koy.bind(s, ad, i))
	for i in 6:
		s.ekle("serpme", _serpme_koy.bind(s, i))
	for q: Array in _esya_listesi():
		for k in 3:                          # kademe kademe: kitin sahnesini kurmak bir kareye üç kez binmesin
			s.ekle("", _parca.bindv([s] + q + ([] if q.size() > 4 else [true]) + [1.0, k]))
	for i in BITKI.size():
		s.ekle("bitki", _bitki_koy.bind(s, i))
	for i in 8:
		s.ekle("", _eski_ordu.bind(s, i))
	for i in 15:
		s.ekle("", _anadolu_hisari.bind(s, i))
	for i in 14:
		s.ekle("", _evler.bind(s, i))
	s.ekle("oynar", _oynar_koy.bind(s))
	s.ekle("", _isik.bind(s))
	s.ekle("", _bitti.bind(s))


## Hesabın sonucu iş parçacığında ağa çevrilir (malzeme sonra, ana parçacıkta)
static func _pisir(d: Dictionary) -> Dictionary:
	var o := {}
	for k: String in d:
		if not (d[k] as Ag).P.is_empty():
			o[k] = (d[k] as Ag).ag()
	return o


static func _silindir(c: Node) -> bool:
	return c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh


static func _bitti(s: Is) -> void:
	_gizle(s)
	S3.isaretle(s)
	s.visible = true
	s.oldu = true
	for n: Node in s.b.get_parent().get_children() if s.b.get_parent() != null else []:
		_tas_giydir(n)


## Bölümün kendi koyduğu taşlar (çıkrıkla kaldırılan taş, ustaların yonttuğu blok): düğüm ve kutu yerinde kalır, üstüne taşın ağı gelir
static func _tas_giydir(n: Node) -> void:
	if not is_instance_valid(n) or not n is Node3D or n is Person:
		return
	for q: Node in [n] + n.get_children():
		if not q is MeshInstance3D or not (q as MeshInstance3D).mesh is BoxMesh or q.has_meta("bk_giyindi"):
			continue
		var b: Vector3 = ((q as MeshInstance3D).mesh as BoxMesh).size
		if q.has_meta("stone") or b.is_equal_approx(Vector3(0.7, 0.62, 0.5)):
			q.set_meta("bk_giyindi", true)
			var a := Ag.new()
			_blok(a, Transform3D.IDENTITY, b, 31 + int(b.x * 40.0), 0.95)
			_dugum(q, a.ag(_m("tas_h")))
			(q as MeshInstance3D).layers = 0


## Eski setin çizimi: kişiler, ışık ve yeni düğümler dışındaki her görünen parça katmandan çıkar
static func _gizle(s: Is) -> void:
	var yigin: Array = s.b.get_children()
	while not yigin.is_empty():
		var n: Node = yigin.pop_back()
		if n is Person or n == s or n.has_meta("bk_yeni") or n is Light3D:
			continue
		if n is VisualInstance3D and not n.has_meta("bk_yerinde"):
			(n as VisualInstance3D).layers = 0
		yigin.append_array(n.get_children())


## Eski setin kutuları (mazgal, perde…): yerleri buradan okunur, yeni yüz aynı yere oturur
static func _kutular(b: Node3D) -> Array:
	var o: Array = []
	for c: Node in b.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
			o.append([(c as MeshInstance3D).transform, ((c as MeshInstance3D).mesh as BoxMesh).size])
	return o


static func _dugum(ana: Node3D, m: Mesh, xf := Transform3D.IDENTITY, golge := true, ad := "BK") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = m
	mi.transform = xf
	mi.set_meta("bk_yeni", true)
	S3.isaretle(mi)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ana.add_child(mi)
	return mi


## Kitin parçası, üç kademe (s0, s1: geçiş uzaklığı m); ton < 1: koyu, eski taş
static func _parca(ana: Node3D, ad: String, xf: Transform3D, s0 := 24.0, s1 := 110.0, golge := true, ton := 1.0, yalniz := -1) -> void:
	var r := [0.0, s0, s1, 0.0]
	for i in 3 if yalniz < 0 else [yalniz]:
		if s0 <= 0.0 and i == 0:
			continue
		var m: Mesh = S3.k().call("ag", _ad(ad), i)
		if m == null:
			continue
		var mi := _dugum(ana, m, xf, golge and i < 2, "%s_k%d" % [ad.replace("#", "_"), i])
		mi.visibility_range_begin = r[i] if s0 > 0.0 or i > 1 else 0.0
		mi.visibility_range_end = r[i + 1]
		if ton < 1.0:
			for y in m.get_surface_count():
				mi.set_surface_override_material(y, _koyu(m.surface_get_material(y), ton))


static func _koyu(m: Material, ton: float) -> Material:
	for ad: String in ["p12_a", "p12_b", "p12_c", "p14_h", "p14_u"]:
		if _kit_mal(ad) == m:
			return _tonlu(ad, Vector3(1.0, 0.97, 0.90) * ton, 0.72)
	return m


# ================================================================ su ve zemin

static func _su_mal(s: Is) -> void:
	var m := ShaderMaterial.new()
	m.shader = _kay("gok/su.gdshader")
	m.set_shader_parameter("dalga_doku", _kay("gok/su_dalga.png"))
	m.set_shader_parameter("leke_doku", _kay("gok/su_leke.png"))
	for q: Array in [["foam_width", 0.0], ["wave_height", 0.16], ["kiyi_kopuk", 0.9], ["berraklik", 1.1], ["orta_dalga", 0.5], ["kiyi_boy", 3.0]]:
		m.set_shader_parameter(q[0], q[1])
	m.set_shader_parameter("flow", Vector2(0.35, 0.0))      # Boğaz akıntısı güneye (+x)
	m.render_priority = -10
	var u: ShaderMaterial = m.duplicate()
	for k: String in ["wave_height", "ripple"]:
		u.set_shader_parameter(k, 0.0)
	s.su = [m, u]


static func _su_ag(boy: Vector2, adim: float) -> PlaneMesh:
	var pm := PlaneMesh.new()
	pm.size = boy
	if adim > 0.0:
		pm.subdivide_width = int(boy.x / adim)
		pm.subdivide_depth = int(boy.y / adim)
	pm.get_aabb()                        # ağ şimdi kurulur (iş parçacığında), ilk çizimde değil
	return pm


static func _su_kur(s: Is, i: int) -> void:
	var q: Array = [[Rect2(-180, -1.5, 360, 181.5), 2.0], [Rect2(-2800, -1.5, 2624, 1100), 0.0], [Rect2(176, -1.5, 2624, 1100), 0.0], [Rect2(-180, 176, 360, 924), 0.0]][i]
	var r: Rect2 = q[0]
	var pm := _su_ag(r.size, q[1]) if i > 0 else s.d["su"] as PlaneMesh
	var mi := _dugum(s, pm, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, 0.0 if i == 0 else -0.12, r.get_center().y)), false, "Su3D")
	mi.material_override = s.su[0 if i == 0 else 1]


static func _eski_y(x: float, z: float) -> float:
	return Bogaz.ground_y(x, minf(z, -16.2))


static func _kivrim(x: float) -> float:            # iki kıyı uzakta birbirine doğru kıvrılır: Boğaz'ın ucu açık denize değil tepelere bakar
	return smoothstep(650.0, 2100.0, absf(x))


## Görünen Rumeli zemini. |x| ≤ 260, z ≤ −15: eski yamaç ağının üçgenleri birebir (yürünen yüzey); rıhtım düzü y 1
static func rumeli_y(x: float, z: float) -> float:
	var t := z + 0.5
	if t > 0.0:
		return -3.0 if absf(x) < RIHTIM else lerpf(1.0, -2.8, smoothstep(0.0, 3.6, t + 0.5 * sin(x * 0.7) * smoothstep(0.0, 1.0, t)))
	if z >= -15.0:
		return Bogaz.QUAY_Y
	if absf(x) <= 260.0 and z >= -260.0:
		return LowPoly.surface_y(x, z, -260.0, 260.0, -260.0, -15.0, 52, 30, _eski_y)
	var w := smoothstep(260.0, 480.0, absf(x))
	var h := _eski_y(x, z) + (18.0 * _p1.get_noise_2d(x * 0.28, z * 0.28) + 9.0) * w * smoothstep(-20.0, -140.0, z)
	return h + (34.0 + 30.0 * _p1.get_noise_2d(x * 0.12 + 90.0, z * 0.12)) * smoothstep(-262.0, -760.0, z)


static func _cizgiler(q: Array) -> PackedFloat32Array:      # [başlangıç, [son, adım], [son, adım]…]
	var o := PackedFloat32Array([q[0]])
	for i in range(1, q.size()):
		var a := o[o.size() - 1]
		var n := roundi((float(q[i][0]) - a) / float(q[i][1]))
		for j in n:
			o.append(lerpf(a, q[i][0], float(j + 1) / n))
	return o


## Düzgün olmayan ızgara: yer(x, z) → konum, nor(x, z) → normal, renk(x, z, y) → ipucu
static func _izgara(xs: PackedFloat32Array, zs: PackedFloat32Array, yer: Callable, nor: Callable, renk: Callable) -> Array:
	var P := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var G := PackedFloat32Array()
	for z in zs:
		for x in xs:
			var p: Vector3 = yer.call(x, z)
			var n: Vector3 = nor.call(x, z)
			P.append(p)
			N.append(n)
			C.append(renk.call(x, z, p.y))
			U.append(Vector2(clampf(_p1.get_noise_2d(p.x * 0.9, p.z * 0.9) * 1.1, -0.6, 0.8) * smoothstep(0.02, 0.14, 1.0 - n.y), 0.0))
			G.append_array([-n.x / n.y, -n.z / n.y, 1.0])
	var I := PackedInt32Array()
	var w := xs.size()
	for j in zs.size() - 1:
		for i in w - 1:
			var a := j * w + i
			I.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])      # köşegen eski ağınkiyle aynı yönde
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = P
	ar[Mesh.ARRAY_NORMAL] = N
	ar[Mesh.ARRAY_COLOR] = C
	ar[Mesh.ARRAY_TEX_UV2] = U
	ar[Mesh.ARRAY_CUSTOM0] = G
	ar[Mesh.ARRAY_INDEX] = I
	return ar


static func _egim(f: Callable, x: float, z: float, e: float) -> Vector3:
	return Vector3(float(f.call(x - e, z)) - float(f.call(x + e, z)), 2.0 * e, float(f.call(x, z - e)) - float(f.call(x, z + e))).normalized()


## Kesilmiş, çiğnenmiş yamaç: 1 şantiye toprağı … 0 el değmemiş ot
static func _ciplak(x: float, z: float) -> float:
	var g := _p1.get_noise_2d(x * 1.6, z * 1.6)
	var yan := smoothstep(170.0, 70.0, absf(x) + 40.0 * g)
	return clampf(yan * smoothstep(-135.0, -70.0, z + 30.0 * g) * (0.86 + 0.5 * g), 0.0, 1.0)


static func _rumeli_hesap() -> Array:
	var duz := func(x: float, z: float) -> float:       # normal için yumuşak yüzey: eski ağın 10 m'lik kırıkları ışıkta okunmasın
		if z > -15.0:
			return Bogaz.QUAY_Y if z < -0.5 else rumeli_y(x, z)
		return (_eski_y(x, z) if absf(x) <= 260.0 and z >= -260.0 else rumeli_y(x, z)) + 1.1 * _p1.get_noise_2d(x * 1.7, z * 1.7) * smoothstep(-15.0, -26.0, z)
	var yer := func(x: float, z: float) -> Vector3: return Vector3(x, rumeli_y(x, z), z + 190.0 * _kivrim(x))
	var nor := func(x: float, z: float) -> Vector3: return _egim(duz, x, z, 0.6 if absf(x) < 240.0 else 5.0)
	var renk := func(x: float, z: float, y: float) -> Color:
		var g := _p1.get_noise_2d(x * 0.8 + 40.0, z * 0.8)
		var c := Color("4c5c36").lerp(Color("63633f"), clampf(0.55 + 1.3 * g, 0.0, 1.0))
		c = c.lerp(Color("58462f").lerp(Color("66543a"), clampf(0.5 + 1.8 * g, 0.0, 1.0)), smoothstep(0.25, 0.75, _ciplak(x, z)) * 0.92)
		if z > -16.0:
			c = Color("62533f").lerp(Color("6f6352"), clampf(0.5 + 1.5 * g, 0.0, 1.0)) if absf(x) < 90.0 else c.lerp(Color("6f624a"), smoothstep(-9.0, -2.0, z))
		return c.lerp(Color("8f8878"), smoothstep(0.6, 0.1, y))
	var o := []
	var zi := _cizgiler([-262.0, [-134.0, 8.0], [-70.0, 4.0], [-15.0, 2.5], [-0.5, 1.45], [1.5, 0.5], [4.5, 1.0]])
	for q: Array in [[-262.0, [-120.0, 7.0]], [-120.0, [0.0, 2.5]], [0.0, [120.0, 2.5]], [120.0, [262.0, 7.0]]]:
		o.append(_izgara(_cizgiler(q), zi, yer, nor, renk))
	# Uzak: iki yanda kıvrılan kıyı ve sırtlar, hisarın ardı
	var zu := _cizgiler([-900.0, [-262.0, 40.0], [-60.0, 14.0], [-0.5, 5.0], [6.5, 2.0]])
	o.append(_birlestir([_izgara(_cizgiler([-2700.0, [-600.0, 42.0], [-262.0, 16.0]]), zu, yer, nor, renk),
		_izgara(_cizgiler([262.0, [600.0, 16.0], [2700.0, 42.0]]), zu, yer, nor, renk), _izgara(_cizgiler([-262.0, [262.0, 26.0]]), _cizgiler([-900.0, [-262.0, 40.0]]), yer, nor, renk)]))
	return o


static func _birlestir(L: Array) -> Array:
	var r: Array = L[0]
	for i in range(1, L.size()):
		var a: Array = L[i]
		var n: int = (r[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0]:
			r[k] = r[k] + a[k]
		var I: PackedInt32Array = r[Mesh.ARRAY_INDEX]
		for q in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
			I.append(q + n)
		r[Mesh.ARRAY_INDEX] = I
	return r


## Asya yakası: dar düzlük, Göksu ağzı ve çayırı (x 15…110), arkada ağaçlı sırtlar
static func asya_y(x: float, z: float) -> float:
	var a := smoothstep(50.0, 130.0, absf(x + 40.0))
	var d := z - ASYA_Z + (9.0 * sin(x * 0.013 + 0.7) + 5.0 * sin(x * 0.037)) * a
	if d < 0.0:
		return maxf(d * 0.30, -6.0)
	var g := _p1.get_noise_2d(x * 0.22, z * 0.22)
	var h := 2.4 * smoothstep(0.0, 16.0, d) + 66.0 * smoothstep(24.0, 330.0, d) * (0.80 + 0.22 * sin(x * 0.009 + 1.1) + 0.55 * g) + 26.0 * smoothstep(300.0, 640.0, d)
	h *= 1.0 - 0.86 * exp(-pow((x - 48.0) / 62.0, 2.0)) * (1.0 - smoothstep(190.0, 520.0, d))
	h += 4.0 * _p1.get_noise_2d(x * 0.9, z * 0.9) * smoothstep(40.0, 160.0, d)
	return lerpf(h, -1.6, smoothstep(9.0, 5.0, absf(x - 14.0 - 9.0 * sin(d * 0.024))) * (1.0 - smoothstep(180.0, 260.0, d)))


static func _asya_hesap() -> Array:
	var puruz := func(q: float, w: float) -> float: return asya_y(q, w) + 7.0 * _p1.get_noise_2d(q * 0.7, w * 0.7) * smoothstep(550.0, 700.0, w)
	var yer := func(x: float, z: float) -> Vector3: return Vector3(x, asya_y(x, z), z - 210.0 * _kivrim(x))
	var nor := func(x: float, z: float) -> Vector3: return _egim(puruz, x, z, 5.0)
	var renk := func(x: float, z: float, y: float) -> Color:
		var g := _p1.get_noise_2d(x * 0.35 + 7.0, z * 0.35)
		var c := Color("425631").lerp(Color("5c5e39"), clampf(0.35 + 1.6 * g, 0.0, 1.0))
		c = c.lerp(Color("5f7a3c"), exp(-pow((x - 60.0) / 48.0, 2.0)) * smoothstep(640.0, 560.0, z))      # Göksu çayırı
		return c.lerp(Color("7d735e"), smoothstep(1.3, 0.3, y))
	var zi := _cizgiler([512.0, [532.0, 3.0], [600.0, 7.0], [860.0, 13.0], [1240.0, 38.0]])
	var zu := _cizgiler([512.0, [536.0, 6.0], [620.0, 14.0], [1240.0, 40.0]])
	return [_izgara(_cizgiler([-430.0, [0.0, 10.0]]), zi, yer, nor, renk), _izgara(_cizgiler([0.0, [40.0, 4.0], [430.0, 10.0]]), zi, yer, nor, renk),
		_birlestir([_izgara(_cizgiler([-2700.0, [-430.0, 38.0]]), zu, yer, nor, renk), _izgara(_cizgiler([430.0, [2700.0, 38.0]]), zu, yer, nor, renk)])]


static func _arazi_ag(a: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


static func _arazi_koy(s: Is, ad: String, i: int) -> void:
	var m: ArrayMesh = s.d[ad][i]
	m.surface_set_material(0, s.zemin[0] if ad == "rumeli" and i < 4 else s.zemin[1])
	_dugum(s, m, Transform3D.IDENTITY, false, "Zemin_%s_%d" % [ad, i])


## Yıpranma maskesi: R yol, G çamur; araba yolu, rıhtım düzü, harç teknesinin ve tamburun çevresi
const MASKE := Rect2(-130, -130, 260, 132)
static func _asinma_hesap() -> Image:
	var w := int(MASKE.size.x * 2)
	var h := int(MASKE.size.y * 2)
	var B := PackedByteArray()
	B.resize(w * h * 4)
	var r := RandomNumberGenerator.new()
	r.seed = 1452
	var L: Array = []                    # [x, z, yarıçap, kanal, güç]
	for yol: Array in [[[Vector2(-54, -8), Vector2(54, -8)], 4.6, 0.85], [[Vector2(-16, -15), Vector2(-30, -24), Vector2(-44, -30), Vector2(-60, -46), Vector2(-72, -48)], 2.6, 0.9],
			[[Vector2(13, -15), Vector2(26, -24), Vector2(44, -34), Vector2(62, -50), Vector2(76, -54)], 2.6, 0.9], [[Vector2(-54, -8), Vector2(-90, -14), Vector2(-128, -20)], 2.0, 0.8], [[Vector2(54, -8), Vector2(92, -13), Vector2(128, -18)], 2.0, 0.8]]:
		var N: Array = yol[0]
		for k in N.size() - 1:
			var u: float = (N[k] as Vector2).distance_to(N[k + 1])
			for i in int(u):
				var p: Vector2 = (N[k] as Vector2).lerp(N[k + 1], i / u)
				L.append([p.x + r.randf_range(-0.5, 0.5), p.y + r.randf_range(-0.6, 0.6), float(yol[1]) * r.randf_range(0.8, 1.15), 0, yol[2]])
	for q: Array in [[-6.0, -8.0, 1.9, 0.42], [4.0, -14.0, 2.4, 0.35], [-4.0, -17.0, 2.0, 0.35], [-28.0, -12.0, 2.4, 0.4], [-20.0, -6.0, 2.0, 0.35], [32.0, -7.0, 3.6, 0.35]]:
		for i in 5:
			L.append([q[0] + r.randf_range(-1.2, 1.2), q[1] + r.randf_range(-1, 1), float(q[2]) * r.randf_range(0.5, 1.0), 1, q[3]])
	for q: Array in L:
		var ci := (float(q[0]) - MASKE.position.x) * 2.0
		var cj := (float(q[1]) - MASKE.position.y) * 2.0
		var y := float(q[2]) * 2.0
		for j in range(maxi(0, int(cj - y)), mini(h, int(cj + y) + 1)):
			for i in range(maxi(0, int(ci - y)), mini(w, int(ci + y) + 1)):
				var d := Vector2(i - ci, j - cj).length() / y
				if d < 1.0:
					var o := (j * w + i) * 4 + int(q[3])
					B[o] = maxi(B[o], int(255.0 * float(q[4]) * (1.0 - d * d)))
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, B)


static func _zemin_kur(s: Is) -> void:
	var y := _zemin_mal(0.0)
	y.set_shader_parameter("asinma", ImageTexture.create_from_image(s.d["asinma"]))
	y.set_shader_parameter("asinma_alan", Vector4(MASKE.position.x, MASKE.position.y, MASKE.size.x, MASKE.size.y))
	y.set_shader_parameter("asinma_acik", 1.0)
	s.zemin = [y, _zemin_mal(0.8)]


# ================================================================ hisar, iskele, rıhtım (hesap iş parçacığında)

const ORGU := ["tas", "tas_h", "moloz", "kereste", "direk", "ip"]
static func _orgu_koy(s: Is, ad: String, i: int) -> void:
	var a: ArrayMesh = (s.d[ad] as Dictionary).get(ORGU[i])
	if a != null:
		a.surface_set_material(0, _m(ORGU[i]))
		_dugum(s, a, Transform3D.IDENTITY, true, "%s_%s" % [ad, ORGU[i]])


static func _halka(a: Ag, c: Vector3, r: float, seg: int, y0: float, y1: float, tohum: int) -> void:
	var hat := PackedVector2Array()
	var nor := PackedVector3Array()
	for i in seg + 1:
		var w := TAU * i / seg + 0.03
		hat.append(Vector2(c.x + sin(w) * r, c.z + cos(w) * r))
		nor.append(Vector3(sin(w), 0, cos(w)))
	_yuz(a, hat, nor, y0, y1, "kesme", tohum, _eski_y)


static func _hisar_hesap(K: Array) -> Dictionary:
	var a := Ag.new()
	var h := Ag.new()
	var mo := Ag.new()
	var T := Bogaz.TOWER
	_halka(a, T, Bogaz.TOWER_R, 44, -0.5, Bogaz.TOP_Y, 3)
	# Kulenin üstü: taş döşeme, iki metrelik şeritler dairenin kirişiyle biter
	for k in 9:
		var za := Bogaz.TOWER_R - k * 2.0
		var zb := za - 2.0
		var xa := maxf(0.02, sqrt(maxf(0.0, 81.0 - za * za)))
		var xb := maxf(0.02, sqrt(maxf(0.0, 81.0 - zb * zb)))
		var y := Bogaz.TOP_Y
		var P := [T + Vector3(-xa, y, za), T + Vector3(xa, y, za), T + Vector3(xb, y, zb), T + Vector3(-xb, y, zb)]
		var u := []
		for i in 4:
			u.append(Vector2((P[i] as Vector3).x / 8.0 + k * 0.37, _bv("kesme", 0.0 if i < 2 else 2.0)))
		a.dort(P, u, [Color(0.86, 0.1, 0.35, 0)], Vector3.UP)
	# Eski kutular: mazgal dişi, taş sırası, perde dilimleri ve dişleri aynı yerde
	var no := 0
	for q: Array in K:
		var xf: Transform3D = q[0]
		var b: Vector3 = q[1]
		no += 1
		if b.is_equal_approx(Vector3(1.3, 1.2, 0.9)):
			_orgu_kutu(a, xf, b, no, Bogaz.TOP_Y, func(_x: float, _z: float) -> float: return Bogaz.TOP_Y - 0.6, 0.16)
		elif b.is_equal_approx(Vector3(7.0, 0.3, 1.0)):
			for i in 9:      # yuvanın altındaki sıra: dokuz yontma taş
				_blok(h, xf * _t(Vector3(-3.11 + i * 0.778, 0, 0)), Vector3(0.765, 0.3, 1.0), no + i, 0.9)
		elif is_equal_approx(b.x, 3.0) and b.y > 5.0:
			_orgu_kutu(a, xf, b, no, 0.0, _eski_y)
		elif b.is_equal_approx(Vector3(3.2, 1.1, 1.0)):
			var ref := xf.origin.y - 0.55
			_orgu_kutu(a, xf, b, no, ref, func(_x: float, _z: float) -> float: return ref - 0.8, 0.2)
	# Zağanos ve Saruca kuleleri: gövde eski ölçüde, üstünde yarım kalmış sıralar
	for q: Array in [[Vector3(78.0, 0, -66.0), 7.5, 22.0, 11], [Vector3(-76.0, 0, -60.0), 7.0, 20.0, 12]]:
		var c: Vector3 = q[0]
		var r: float = q[1]
		var gy := Bogaz.ground_y(c.x, c.z)
		var ust: float = gy + float(q[2]) - 1.0
		_halka(a, c, r, 34, gy - 3.0, ust, q[3])
		_ust(mo, _t(Vector3(c.x, ust, c.z)), -r * 0.86, r * 0.86, -r * 0.5, r * 0.5, "moloz", 5, 0.7)
		var n := 30
		for i in n:
			var w := TAU * (i + 0.5) / n
			var yk := 0.29 * roundf(4.2 + 3.6 * sin(w + 1.2) + 1.3 * sin(w * 3.0) + 0.8 * sin(i * 12.9))
			if yk < 0.25:
				continue
			_orgu_kutu(a, Transform3D(Basis(Vector3.UP, w), Vector3(c.x + sin(w) * (r - 0.85), ust + yk * 0.5, c.z + cos(w) * (r - 0.85))), Vector3(TAU * r / n + 0.12, yk, 1.7),
				40 + i, ust, func(_x: float, _z: float) -> float: return ust - 2.0)
	return {"tas": a, "tas_h": h, "moloz": mo}


## Bağ: direklerin kesiştiği yerde halat sarımı
static func _bag(g: Ag, p: Vector3, eksen: Vector3, r := 0.13) -> void:
	var y := eksen.normalized()
	var x := y.cross(Vector3(0.3, 0.2, 0.9)).normalized()
	_torna(g, Transform3D(Basis(x, y, x.cross(y)), p), [Vector2(r * 0.86, -0.11), Vector2(r, -0.08), Vector2(r, 0.08), Vector2(r * 0.86, 0.11)], 8, HALAT_GOZ, 1.0, 0.85)


static func _iskele_hesap() -> Dictionary:
	var g := Ag.new()          # direk
	var k := Ag.new()          # kereste
	var ip := Ag.new()
	var tas := Ag.new()
	var z0 := -23.4
	var z1 := -19.4
	var no := 0
	var Q := Bogaz.QUAY_Y
	for x: float in [-10.0, -6.0, -2.0, 2.0]:
		for z: float in [z0 + 0.2, z1]:
			no += 1
			_direk(g, Vector3(x, Q - 0.3, z), Vector3(x + 0.05 * sin(no * 2.1), Bogaz.WALK_Y + 1.2 + 0.35 * fposmod(no * 0.37, 1.0), z + 0.03 * sin(no * 4.0)), 0.115, 0.075, no, 9)
	var y := Q + 1.2
	while y < Bogaz.WALK_Y:
		no += 1
		var e := 0.05 * sin(no * 1.7)
		_direk(g, Vector3(-10.4 - 0.3 * fposmod(no * 0.31, 1.0), y + e, z1 + 0.13), Vector3(2.35 + 0.3 * fposmod(no * 0.47, 1.0), y - e, z1 + 0.13), 0.062, 0.045, no, 7)
		_direk(g, Vector3(-10.13, y + 0.07, z0 - 0.1), Vector3(-10.13, y + 0.07 + e, z1 + 0.35), 0.055, 0.045, no + 40, 7)
		for x: float in [-10.0, -6.0, -2.0, 2.0]:
			_bag(ip, Vector3(x, y, z1 + 0.05), Vector3(0.75, 1, 0) if int(no + x) % 2 == 0 else Vector3(-0.75, 1, 0), 0.155)
		y += 1.2
	# Çapraz bağlar: merdivenlerin ve tırmanma yüzünün önü boş
	for q: Array in [[Vector3(-9.9, 1.2, -19.55), Vector3(-6.05, 5.6, -19.55)], [Vector3(1.9, 1.2, -19.55), Vector3(-1.95, 5.6, -19.55)], [Vector3(-1.95, 8.2, -19.55), Vector3(1.9, 13.6, -19.55)],
			[Vector3(2.1, 1.3, -19.3), Vector3(2.1, 5.7, -23.3)], [Vector3(2.1, 13.8, -19.3), Vector3(2.1, 8.0, -23.3)]]:
		no += 1
		_direk(g, q[0], q[1], 0.055, 0.045, no, 7)
	# Döşeme altı enine direkler: kulenin yüzüne saplanır (iskele deliği)
	for i in 7:
		var x := -9.8 + i * 1.95
		var yuz := Bogaz.TOWER.z + sqrt(maxf(0.0, 81.0 - x * x)) if absf(x) < 8.9 else z0 - 1.2
		_direk(g, Vector3(x, Bogaz.DECK2_Y - 0.29, z1 + 0.45), Vector3(x, Bogaz.DECK2_Y - 0.29, minf(yuz, z0) - 0.1), 0.07, 0.06, 70 + i, 7)
		if i % 2 == 0:
			_direk(g, Vector3(x, 3.5, z1 + 0.4), Vector3(x, 3.5, minf(yuz, z0) - 0.1), 0.06, 0.05, 80 + i, 7)
	# 2. kat döşemesi: üst yüz eski kutunun üstünde (y DECK2_Y)
	var kn := 13
	for i in kn:
		var en := (z1 - z0) / kn
		var ek: float = -4.0 + [1.1, -1.4, 0.3, 2.0, -0.5][i % 5]
		for p: Array in [[-10.2, ek], [ek, 2.2]]:
			no += 1
			var boy: float = p[1] - p[0]
			_kalas(k, Transform3D(Basis(Vector3.UP, 0.004 * sin(no * 3.0)), Vector3((float(p[0]) + float(p[1])) * 0.5 + 0.02 * sin(no * 5.0), Bogaz.DECK2_Y - 0.032 - 0.010 * fposmod(no * 0.37, 1.0), z0 + (i + 0.5) * en)), Vector3(boy - 0.02, 0.055, en - 0.014), no)
	# Serbest tırmanma yüzünün dikmeleri
	for i in 3:
		_direk(g, Vector3(Bogaz.CLIMB_X - 0.6 + i * 0.6, Bogaz.DECK2_Y, z0 + 0.4), Vector3(Bogaz.CLIMB_X - 0.6 + i * 0.6, Bogaz.WALK_Y, z0 + 0.4), 0.08, 0.065, 90 + i, 8)
	for i in 5:
		_bag(ip, Vector3(Bogaz.CLIMB_X - 0.6 + (i % 3) * 0.6, Bogaz.DECK2_Y + 1.1 + i * 1.6, z0 + 0.4), Vector3.UP, 0.105)
	# Yürüme yolunun taşıyıcıları
	for q: Array in [[0.6, 0.085, 101], [-0.5, 0.075, 102]]:
		_direk(g, Vector3(-10.4, Bogaz.WALK_Y - 0.25, Bogaz.WALK_Z + float(q[0])), Vector3(2.4, Bogaz.WALK_Y - 0.25, Bogaz.WALK_Z + float(q[0])), q[1], 0.07, q[2], 8)
	# 2. katta harç karan işçinin kovası; rıhtımdaki harç teknesi
	_kova(k, ip, _t(Vector3(0.95, Bogaz.DECK2_Y, z0 + 0.65)), 0.27, 0.6)
	_tekne(k, tas, Vector3(-6.0, Q, -8.0), Vector3(2.2, 0.40, 1.2))
	# Çıkrık direği (kule tepesi): ayağında iki takoz; gergi ipi için eskisinden 1,9 m uzun
	_direk(g, Vector3(0, Bogaz.TOP_Y - 0.1, -26.0), Vector3(0, Bogaz.ARM_PIVOT.y + 1.9, -26.0), 0.235, 0.17, 7, 12)
	for sx: float in [-1.0, 1.0]:
		_kalas(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * 0.36, Bogaz.TOP_Y + 0.11, -26.5)), Vector3(2.6, 0.22, 0.24), 210 + int(sx))
	for i in 3:
		_bag(ip, Vector3(0, Bogaz.ARM_PIVOT.y + 1.25 + i * 0.2, -26.0), Vector3.UP, 0.215)
	# Tamburun sehpaları: eski iki yan kutunun yerinde çatma ayak
	for sx: float in [-1.0, 1.0]:
		var c := Bogaz.DRUM + Vector3(sx * 0.95, 0, 0)
		for sz: float in [-1.0, 1.0]:
			_direk(g, c + Vector3(0, -0.02, sz * 0.52), c + Vector3(0, 1.42, -sz * 0.16), 0.085, 0.075, 300 + int(sx * 2 + sz), 8)
		_kalas(k, Transform3D(Basis(Vector3.UP, PI * 0.5), c + Vector3(0, 0.12, 0)), Vector3(1.5, 0.2, 0.22), 311 + int(sx))
		_kalas(k, Transform3D(Basis(Vector3.UP, PI * 0.5), c + Vector3(0, 0.74, 0)), Vector3(0.62, 0.16, 0.2), 317 + int(sx))
	# Rakip kulelerin iskelesi: eskinin yerinde, yuvarlak dikme ve üç tahtalı katlar
	for q: Array in [[Vector3(78.0, 0, -66.0), 7.5, 22.0], [Vector3(-76.0, 0, -60.0), 7.0, 20.0]]:
		var c: Vector3 = q[0]
		var gy := Bogaz.ground_y(c.x, c.z)
		var h: float = q[2]
		var zz: float = c.z + float(q[1]) + 1.0
		for x: float in [-4.0, 0.0, 4.0]:
			for dz: float in [-0.5, 0.75]:
				no += 1
				_direk(g, Vector3(c.x + x, Bogaz.ground_y(c.x + x, zz) - 0.3, zz + dz), Vector3(c.x + x + 0.1 * sin(no), gy + h * 0.8 + 1.0 + 0.5 * sin(no * 3.0), zz + dz), 0.10, 0.075, no, 6)
		for yy in range(3, int(h * 0.8), 3):
			for i in 3:
				no += 1
				_kalas(k, _t(Vector3(c.x + 0.15 * sin(no), gy + yy, zz - 0.35 + i * 0.42)), Vector3(9.2, 0.06, 0.40), no)
			_direk(g, Vector3(c.x - 4.6, gy + yy + 1.0, zz + 0.85), Vector3(c.x + 4.6, gy + yy + 1.0, zz + 0.85), 0.05, 0.045, no + 1, 6)
			_direk(g, Vector3(c.x - 4.6, gy + yy - 0.09, zz + 0.85), Vector3(c.x + 4.6, gy + yy - 0.09, zz + 0.85), 0.055, 0.05, no + 2, 6)
		_direk(g, Vector3(c.x - 4.0, gy + 0.6, zz + 0.9), Vector3(c.x, gy + 5.6, zz + 0.9), 0.05, 0.045, no + 3, 6)
		_direk(g, Vector3(c.x + 4.0, gy + 6.2, zz + 0.9), Vector3(c.x, gy + 11.4, zz + 0.9), 0.05, 0.045, no + 4, 6)
		_direk(g, Vector3(c.x, gy + h - 1.2, c.z + float(q[1]) - 4.6), Vector3(c.x, gy + h + 3.6, c.z + float(q[1]) - 4.6), 0.17, 0.13, no + 5, 8)
		_direk(g, Vector3(c.x, gy + h + 2.2, c.z + float(q[1]) - 5.2), Vector3(c.x, gy + h + 2.9, c.z + float(q[1]) + 2.4), 0.14, 0.10, no + 6, 8)
	# Perde duvarın önünde üç kısa iskele (örgü sürüyor)
	for q: Array in [[Vector3(-26, 0, -39.0), -21.4], [Vector3(-47, 0, -47.6), -21.4], [Vector3(35, 0, -43.4), 24.0]]:
		_kucuk_iskele(g, k, ip, q[0], q[1], no)
		no += 40
	return {"direk": g, "kereste": k, "ip": ip, "tas_h": tas}


static func _kucuk_iskele(g: Ag, k: Ag, ip: Ag, c: Vector3, yaw: float, no: int) -> void:
	var B := Basis(Vector3.UP, deg_to_rad(yaw))
	var x := B * Vector3.RIGHT
	var z := B * Vector3.BACK
	var ust := Bogaz.ground_y(c.x, c.z) + 6.6
	for i in 4:
		for j in 2:
			var p := c + x * (-4.2 + i * 2.8) + z * (0.6 + j * 1.3)
			_direk(g, Vector3(p.x, _eski_y(p.x, p.z) - 0.3, p.z), Vector3(p.x + 0.06 * sin(i * 3.0 + j), ust + 1.1 + 0.4 * sin(i * 5.0 + j * 2.0), p.z), 0.095, 0.07, no + i * 2 + j, 7)
			_bag(ip, Vector3(p.x, ust - 0.1, p.z), Vector3.UP + x * 0.6, 0.13)
			_bag(ip, Vector3(p.x, ust - 3.1, p.z), Vector3.UP + x * 0.6, 0.13)
	for kat in 2:
		var y := ust - kat * 3.0
		for j in 2:
			var a := c + x * -4.8 + z * (0.72 + j * 1.3)
			var b := c + x * 4.8 + z * (0.72 + j * 1.3)
			_direk(g, Vector3(a.x, y - 0.12, a.z), Vector3(b.x, y - 0.08, b.z), 0.062, 0.05, no + 10 + kat * 2 + j, 7)
		for j in 4:
			var m := c + z * (0.62 + j * 0.36) + x * (0.3 * sin(no + j * 2.0 + kat))
			_kalas(k, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw + 0.6 * sin(j * 3.0))), Vector3(m.x, y - 0.01 * j, m.z)), Vector3(9.4 - 0.5 * fposmod(j * 0.61, 1.0), 0.06, 0.33), no + 20 + kat * 4 + j)
	var p0 := c + x * -4.2 + z * 1.95
	var p1 := c + x * 1.4 + z * 1.95
	_direk(g, Vector3(p0.x, _eski_y(p0.x, p0.z), p0.z), Vector3(p1.x, ust, p1.z), 0.05, 0.045, no + 33, 7)


## Kova ve fıçı: dik tahtalar, iki halat çember
static func _kova(k: Ag, ip: Ag, xf: Transform3D, r: float, h: float) -> void:
	var n := 11
	for i in n:
		var w := TAU * i / n
		var d := Vector3(cos(w), 0, sin(w))
		_kalas(k, xf * Transform3D(Basis(Vector3.UP, d, Vector3.UP.cross(d)), Vector3(d.x * r, h * 0.5, d.z * r)), Vector3(h, 0.03, TAU * r / n + 0.012), i * 3 + 1)
	for y: float in [0.16, 0.80]:
		_torna(ip, xf, [Vector2(r + 0.015, h * y - 0.022), Vector2(r + 0.028, h * y - 0.018), Vector2(r + 0.028, h * y + 0.018), Vector2(r + 0.015, h * y + 0.022)], 12, HALAT_GOZ, 1.0, 0.8)


## Harç teknesi: dört yanı tahta, içi harç
static func _tekne(k: Ag, tas: Ag, c: Vector3, b: Vector3) -> void:
	for sz: float in [-1.0, 1.0]:
		for i in 2:
			_kalas(k, _t(c + Vector3(0, 0.10 + i * 0.2, sz * (b.z * 0.5 - 0.03))), Vector3(b.x + 0.16, 0.195, 0.06), 400 + i * 3 + int(sz))
	for sx: float in [-1.0, 1.0]:
		for i in 2:
			_kalas(k, _t(c + Vector3(sx * (b.x * 0.5 - 0.03), 0.10 + i * 0.2, 0), 90.0), Vector3(b.z - 0.1, 0.195, 0.06), 410 + i * 3 + int(sx))
	for i in 6:
		var x0 := c.x - b.x * 0.5 + 0.05 + (b.x - 0.1) * i / 6.0
		var x1 := x0 + (b.x - 0.1) / 6.0
		var ya := c.y + 0.33 + 0.05 * sin(i * 1.9)
		var yb := c.y + 0.33 + 0.05 * sin((i + 1) * 1.9)
		tas.dort([Vector3(x0, ya, c.z + 0.55), Vector3(x1, yb, c.z + 0.55), Vector3(x1, yb + 0.03, c.z - 0.55), Vector3(x0, ya - 0.02, c.z - 0.55)], _goz_uv(TAS_GOZ[3], i), [Color(0.97, 0, 0, 0)])


static func _rihtim_hesap() -> Dictionary:
	var a := Ag.new()
	var h := Ag.new()
	var k := Ag.new()
	var ip := Ag.new()
	var r := RandomNumberGenerator.new()
	r.seed = 77
	# Deniz yüzü: kesme taş, su çizgisi ıslak; üstte kenar taşı (üst yüzü çarpışmanın y 1'inde)
	var hat := PackedVector2Array()
	var nor := PackedVector3Array()
	for i in 27:
		hat.append(Vector2(-RIHTIM + i * 4.0, -0.52))
		nor.append(Vector3(0, 0, 1))
	_yuz(a, hat, nor, -3.0, 0.74, "kesme", 9, Callable(), -0.62, true)
	for sx: float in [-1.0, 1.0]:      # rıhtımın iki ucu
		var u := PackedVector2Array([Vector2(sx * RIHTIM, -0.52), Vector2(sx * RIHTIM, -4.5)])
		if sx < 0.0:
			u.reverse()
		_yuz(a, u, PackedVector3Array([Vector3(sx, 0, 0), Vector3(sx, 0, 0)]), -3.0, 0.8, "kesme", 10, Callable(), -0.62, true)
	var x := -RIHTIM
	var no := 0
	while x < RIHTIM:
		no += 1
		var w := r.randf_range(0.95, 1.75)
		var d := r.randf_range(0.62, 0.86)
		_blok(h, _t(Vector3(x + w * 0.5, 0.855, -0.45 - d * 0.5 + r.randf_range(-0.03, 0.03)), r.randf_range(-0.6, 0.6)), Vector3(w - 0.025, 0.29, d), no, 0.93)
		x += w
	# Bağlama babaları (eskinin yerinde): kazık baş, halat sarılı
	for i in 6:
		var p := Vector3(-40.0 + i * 18.0, 0, -1.2)
		_direk(k, p + Vector3(0, 0.7, 0), p + Vector3(0, 1.72, 0), 0.20, 0.17, 500 + i, 10, "kereste")
		for j in 3:
			_bag(ip, p + Vector3(0, 1.22 + j * 0.07, 0), Vector3(0.05 * j, 1, 0), 0.225)
	# Yontma taş yığınları (eskinin yerinde: 1,1 × 1,8 × 0,8): sırası oynak bloklar, yanında tek tük
	for i in 5:
		var p := Vector3(-14.0 + i * 3.2, 1.0, -12.0 + (i % 2) * 1.6)
		for j in 3:
			no += 2
			var bol := 0.42 + 0.16 * r.randf()
			var e := r.randf_range(-0.05, 0.05)
			_blok(h, _t(p + Vector3(-0.55 + 1.1 * bol * 0.5 + e, 0.3 + j * 0.6, 0), r.randf_range(-3, 3)), Vector3(1.1 * bol - 0.02, 0.585, 0.8 - 0.05 * j), no, 0.94)
			_blok(h, _t(p + Vector3(0.55 - 1.1 * (1.0 - bol) * 0.5 + e, 0.3 + j * 0.6, 0), r.randf_range(-3, 3)), Vector3(1.1 * (1.0 - bol) - 0.02, 0.585, 0.8 - 0.05 * j), no + 1, 0.94)
		no += 1
		_blok(h, _t(p + Vector3(0.95, 0.16, r.randf_range(-0.3, 0.4)), r.randf_range(-40, 40)), Vector3(0.55, 0.32, 0.42), no, 0.92)
	# Ocaktan gelen blokların sırası (vincin yanı)
	for i in 16:
		no += 1
		var p := Vector3(-19.2 - (i % 6) * 1.35, 1.0, -4.2 - int(i / 6.0) * 1.1)
		_blok(h, _t(p + Vector3(r.randf_range(-0.12, 0.12), 0.29, r.randf_range(-0.12, 0.12)), r.randf_range(-7, 7)), Vector3(r.randf_range(0.8, 1.15), 0.58, r.randf_range(0.6, 0.8)), no, 0.94)
		if i % 6 < 4 and i < 12:
			no += 1
			_blok(h, _t(p + Vector3(r.randf_range(-0.2, 0.2), 0.86, r.randf_range(-0.1, 0.1)), r.randf_range(-12, 12)), Vector3(r.randf_range(0.7, 1.0), 0.55, r.randf_range(0.55, 0.7)), no, 0.94)
	# Büyük topun yatağı (eski toprak setin yerinde, üstü y 1,4): kütük çerçeve, kalas döşeme
	var c := Bogaz.BIG_GUN + Vector3(0, 0, 1.02)
	for i in 20:
		_kalas(k, _t(c + Vector3(-4.5 + (i + 0.5) * 0.45, 0.352 - 0.008 * (i % 3), 0), 90.0 + 0.3 * sin(i * 2.0)), Vector3(7.0 + 0.12 * sin(i * 3.7), 0.09, 0.436), 520 + i)
	for sz: float in [-1.0, 1.0]:
		_direk(k, c + Vector3(-4.6, 0.15, sz * 3.25), c + Vector3(4.6, 0.15, sz * 3.25), 0.155, 0.145, 560 + int(sz), 10, "kereste")
	for i in 5:
		_direk(k, c + Vector3(-4.4 + i * 2.2, 0.14, -3.55), c + Vector3(-4.4 + i * 2.2, 0.14, 3.55), 0.15, 0.14, 565 + i, 9, "kereste")
	# Taş gülleler ve barut fıçıları (eskinin yerinde)
	var kure := []
	for i in 9:
		var w := PI * i / 8.0
		kure.append(Vector2(maxf(0.01, sin(w) * 0.32), -cos(w) * 0.32))
	var gul := [Vector3(-0.66, 0, 0), Vector3(0, 0, 0), Vector3(0.66, 0, 0), Vector3(-0.33, 0, 0.57), Vector3(0.33, 0, 0.57), Vector3(0, 0.53, 0.20)]
	for i in 6:
		_torna(h, Transform3D(Basis(Vector3.RIGHT, i * 1.3), Bogaz.BIG_GUN + Vector3(-2.6, 0.71, 2.8) + gul[i]), kure, 14, TAS_GOZ[i], 1.0, 0.86)
	for i in 3:
		var p := Bogaz.SMALL_GUN + Vector3(-3.0, 0, 1.0 + i * 0.8)
		_kova(k, ip, _t(p, i * 40.0), 0.30, 0.8)
		_torna(k, _t(p), [Vector2(0.30, 0.755), Vector2(0.01, 0.76)], 11, UC_GOZ, 1.0, 0.9)
	return {"tas": a, "tas_h": h, "kereste": k, "ip": ip}


# ================================================================ serpme: moloz öbekleri, yontu kırığı, kıyı kayaları

const YOL_BOS := [[-6.5, -6.0, 1.6], [-6.0, -10.0, 1.2], [-4.0, -18.0, 1.4], [4.0, -14.5, 2.2], [9.5, -9.5, 2.0], [10.0, -3.0, 1.8], [18.0, -4.0, 2.4], [32.0, -7.0, 5.5], [26.0, -3.0, 1.6], [-14.0, -9.0, 1.4]]

static func _bosta(x: float, z: float) -> bool:
	for q: Array in YOL_BOS:
		if Vector2(x - float(q[0]), z - float(q[1])).length() < float(q[2]):
			return false
	return true


static func _serpme_hesap() -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 1451
	var ag := []
	var xf := [[], [], [], [], [], []]
	for i in 6:
		var a := _kaya(i)
		if i == 5:                       # kıyı kayası: dibi ıslak
			for j in a.C.size():
				a.C[j].a = 0.08 if a.P[j].y < 0.05 else (0.044 if a.P[j].y < 0.3 else 0.0)
		ag.append(a)
	var koy := func(k: int, x: float, y: float, z: float, b: float) -> void:
		var B := Basis.from_euler(Vector3(r.randf_range(-0.5, 0.5), r.randf() * TAU, r.randf_range(-0.5, 0.5)))
		(xf[k] as Array).append(Transform3D(B.scaled(Vector3(b * r.randf_range(0.8, 1.25), b * r.randf_range(0.7, 1.05), b)), Vector3(x, y, z)))
	# Moloz öbekleri: yamacın dibinde, rıhtımın arkasında; iri olanlar altta
	for q: Array in [[-34.0, -17.4, 2.3, 1.15], [-37.6, -17.0, 1.5, 0.7], [24.5, -17.6, 2.4, 1.25], [21.0, -17.2, 1.4, 0.6], [47.0, -17.8, 2.6, 1.2], [-52.0, -18.0, 2.4, 1.0], [-15.0, -18.4, 1.5, 0.7], [14.0, -18.6, 1.7, 0.8]]:
		var n := int(46.0 * float(q[2]))
		for i in n:
			var u := sqrt(r.randf()) if i > n / 6 else r.randf() * 0.6
			var w := r.randf() * TAU
			var x: float = q[0] + cos(w) * u * float(q[2])
			var z: float = q[1] + sin(w) * u * float(q[2]) * 0.8
			var b := lerpf(0.36, 0.14, float(i) / n) * r.randf_range(0.75, 1.2)
			koy.call(i % 5, x, rumeli_y(x, z) + float(q[3]) * (1.0 - u) * (0.75 + 0.25 * float(i) / n) - 0.05, z, b)
	# Duvar ve kule diplerinde yontu artığı; yamaçta iri taş
	for i in 520:
		var x := r.randf_range(-92.0, 92.0)
		var z := -17.0 - pow(r.randf(), 1.3) * 62.0
		if absf(x) < 11.0 and z < -19.0 or r.randf() > 0.35 + 0.65 * smoothstep(-0.1, 0.3, _p1.get_noise_2d(x * 3.0, z * 3.0)):
			continue
		var b := 0.07 + 0.30 * pow(r.randf(), 3.0)
		koy.call(i % 5, x, rumeli_y(x, z) + b * 0.12, z, b)
	# Rıhtımda yontu kırığı: taş yığınlarının ve blok sırasının çevresinde sık, yolda seyrek
	for i in 900:
		var x := r.randf_range(-50.0, 48.0)
		var z := r.randf_range(-15.6, -1.4)
		var s := maxf(exp(-pow((x + 8.0) / 7.0, 2.0) - pow((z + 12.0) / 2.6, 2.0)), exp(-pow((x + 22.5) / 5.0, 2.0) - pow((z + 5.5) / 2.2, 2.0)))
		s = maxf(s, 0.10 + 0.25 * smoothstep(-13.0, -15.5, z))
		if r.randf() > s or not _bosta(x, z):
			continue
		var b := 0.022 + 0.085 * pow(r.randf(), 2.5)
		koy.call(i % 5, x, 1.0 + b * 0.15, z, b)
	# Doğal kıyı (|x| > rıhtım): su çizgisinde kaya, çakıl
	for i in 620:
		var x := (RIHTIM + 0.8 + pow(r.randf(), 1.6) * 190.0) * (1.0 if i % 2 == 0 else -1.0)
		var z := r.randf_range(0.4, 3.4)
		var b := 0.10 + 0.62 * pow(r.randf(), 3.4)
		koy.call(5, x, rumeli_y(x, z) + b * 0.1, z, b)
	var o := {}
	for i in 6:
		o[i] = [(ag[i] as Ag).ag(), _tampon(xf[i], [])]
	return o


## MultiMesh tamponu (dönüşüm 12 + renk 4 + özel 4): iş parçacığında hazırlanır
static func _tampon(X: Array, ton: Array) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(X.size() * 20)
	for i in X.size():
		var t: Transform3D = X[i]
		var o := i * 20
		for k in 3:
			b[o + k * 4] = t.basis.x[k]
			b[o + k * 4 + 1] = t.basis.y[k]
			b[o + k * 4 + 2] = t.basis.z[k]
			b[o + k * 4 + 3] = t.origin[k]
		for k in 4:
			b[o + 12 + k] = 1.0
		b[o + 16] = ton[i] if i < ton.size() else 0.5
	return b


static func _coklu(s: Node3D, ad: String, m: Mesh, B: PackedFloat32Array, golge: bool, son := 0.0) -> void:
	if m == null or B.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = B.size() / 20
	mm.buffer = B
	var mi := MultiMeshInstance3D.new()
	mi.name = ad
	mi.multimesh = mm
	mi.visibility_range_end = son
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(mi)


static func _serpme_koy(s: Is, i: int) -> void:
	var q: Array = s.d["serpme"][i]
	(q[0] as ArrayMesh).surface_set_material(0, _m("kirik" if i < 5 else "moloz_kaya"))
	_coklu(s, "Tas_%d" % i, q[0], q[1], true)


# ================================================================ bitki

## [ad, tür, çeşit, kademe, gölge]
const BITKI := [["kutuk0", "kutuk", 0, 1, true], ["kutuk1", "kutuk", 1, 1, true], ["kutuk2", "kutuk", 2, 1, true], ["ot0", "ot_a", 0, 1, false], ["ot1", "ot_kuru", 0, 1, false], ["ot2", "ot_b", 0, 1, false],
	["cali0", "cali", 0, 1, true], ["cali1", "defne_cali", 0, 1, true], ["cinar", "cinar", 0, 2, false], ["cinar_b", "cinar", 1, 2, false], ["cam", "fistik_cami", 0, 2, false], ["defne", "defne", 0, 2, false],
	["servi", "servi", 0, 2, false], ["ihlamur", "ihlamur", 0, 2, false]]

static func _bitki_koy(s: Is, i: int) -> void:
	var q: Array = BITKI[i]
	if (s.d["bitki"] as Dictionary).has(q[0]):
		_coklu(s, "Bitki_" + String(q[0]), S3.k().call("ag", S3.bitki(q[1], q[2]), q[3]), s.d["bitki"][q[0]], q[4])


static func _bitki_hesap() -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 1450
	var X := {}
	var T := {}
	var koy := func(ad: String, x: float, y: float, z: float, b: float) -> void:
		if not X.has(ad):
			X[ad] = []
			T[ad] = []
		(X[ad] as Array).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(b * r.randf_range(0.88, 1.14), b, b * r.randf_range(0.88, 1.14))), Vector3(x, y, z)))
		(T[ad] as Array).append(clampf(0.5 + 0.8 * _p1.get_noise_2d(x * 0.6, z * 0.6) + r.randf_range(-0.12, 0.12), 0.22, 0.78))
	var duvarda := func(x: float, z: float) -> bool:       # perde duvarların, kulelerin üstüne bitki gelmez
		for q: Array in [[Vector2(9, -34), Vector2(70, -60)], [Vector2(-9, -34), Vector2(-70, -58)]]:
			if Geometry2D.get_closest_point_to_segment(Vector2(x, z), q[0], q[1]).distance_to(Vector2(x, z)) < 3.0:
				return true
		return Vector2(x, z + 32.0).length() < 14.0 or Vector2(x - 78.0, z + 66.0).length() < 11.0 or Vector2(x + 76.0, z + 60.0).length() < 11.0
	# Kesilmiş yamaç: kütükler
	for i in 150:
		var x := r.randf_range(-125.0, 125.0)
		var z := -19.0 - r.randf() * 100.0
		if duvarda.call(x, z) or r.randf() > 0.45 + 0.5 * _ciplak(x, z):
			continue
		koy.call("kutuk%d" % (i % 3), x, rumeli_y(x, z) - 0.02, z, r.randf_range(0.8, 1.45))
	# Ot: çıplak yerde tek tük, kenarda sık
	for i in 9000:
		var x := r.randf_range(-150.0, 150.0)
		var z := -16.2 - pow(r.randf(), 1.25) * 105.0
		var g := _p1.get_noise_2d(x * 2.4 + 9.0, z * 2.4)
		if r.randf() > (1.0 - 0.80 * _ciplak(x, z)) * smoothstep(-0.25, 0.25, g) or duvarda.call(x, z):
			continue
		koy.call("ot%d" % (1 if g + r.randf_range(-0.3, 0.3) > 0.05 else (i % 2) * 2), x, rumeli_y(x, z) - 0.01, z, r.randf_range(0.8, 1.9))
	for i in 420:                             # rıhtımın iki yanı: kıyı otu
		var x := (RIHTIM + 2.0 + r.randf() * 120.0) * (1.0 if i % 2 == 0 else -1.0)
		var z := r.randf_range(-15.5, -1.0)
		koy.call("ot%d" % (i % 3), x, rumeli_y(x, z) - 0.01, z, r.randf_range(0.8, 1.7))
	for i in 520:                             # çalı: kesimin kenarı ve üst yamaç
		var x := r.randf_range(-190.0, 190.0)
		var z := -17.0 - r.randf() * 130.0
		if r.randf() < _ciplak(x, z) * 1.25 + 0.06 or duvarda.call(x, z):
			continue
		koy.call("cali%d" % (i % 2), x, rumeli_y(x, z) - 0.05, z, r.randf_range(0.55, 1.25))
	# Ağaç: kesilmemiş kanatlar ve sırt
	var TUR_A := ["cinar", "cinar_b", "ihlamur", "cinar", "defne", "ihlamur", "cinar_b", "ihlamur", "cam", "servi"]
	var BOY_A := {"cinar": 0.78, "cinar_b": 0.74, "ihlamur": 0.9, "cam": 0.9, "defne": 1.5, "servi": 0.9}
	for i in 1700:
		var x := r.randf_range(110.0, 420.0) if i < 700 else 400.0 + pow(r.randf(), 1.5) * 1900.0
		if r.randf() < 0.5:
			x = -x
		var z := -6.0 - pow(r.randf(), 1.2) * (220.0 if i < 700 else 520.0)
		if absf(x) < 175.0 and z > -110.0 and r.randf() < 0.75 or r.randf() > 0.30 + 0.9 * smoothstep(-0.2, 0.2, _p1.get_noise_2d(x * 0.9, z * 0.9)):
			continue
		var ad: String = TUR_A[r.randi() % TUR_A.size()]
		koy.call(ad, x, rumeli_y(x, z) - 0.2, z + 190.0 * _kivrim(x), float(BOY_A[ad]) * r.randf_range(0.7, 1.2))
	for i in 420:                             # hisarın ardındaki sırt
		var x := r.randf_range(-250.0, 250.0)
		var z := -132.0 - r.randf() * 260.0
		if r.randf() > smoothstep(-0.25, 0.15, _p1.get_noise_2d(x * 1.1, z * 1.1)):
			continue
		var ad: String = TUR_A[r.randi() % TUR_A.size()]
		koy.call(ad, x, rumeli_y(x, z) - 0.2, z, float(BOY_A[ad]) * r.randf_range(0.7, 1.2))
	# Anadolu yakası: orman öbekleri, çayır ve hisar çevresi açık, dere boyunda çınar
	for i in 5200:
		var x := r.randf_range(-460.0, 460.0) if i < 3000 else (420.0 + pow(r.randf(), 1.4) * 1900.0) * (1.0 if i % 2 == 0 else -1.0)
		var z := ASYA_Z + 14.0 + pow(r.randf(), 1.35) * 420.0
		var y := asya_y(x, z)
		if y < 1.6 or Vector2(x + 40.0, z - 530.0).length() < 52.0 or r.randf() > 0.16 + 1.0 * smoothstep(-0.12, 0.16, _p1.get_noise_2d(x * 0.55, z * 0.55)) or absf(x - 60.0) < 62.0 and z < 640.0 and r.randf() < 0.93:
			continue
		var ad: String = TUR_A[r.randi() % TUR_A.size()]
		koy.call(ad, x, y - 0.2, z - 210.0 * _kivrim(x), float(BOY_A[ad]) * r.randf_range(0.7, 1.25))
	for i in 34:
		var z := ASYA_Z + 22.0 + i * 7.0
		var x := 14.0 + 9.0 * sin((z - ASYA_Z) * 0.024) + (13.0 if i % 2 == 0 else -13.0) + r.randf_range(-2, 2)
		koy.call("cinar", x, asya_y(x, z) - 0.2, z, r.randf_range(0.6, 0.95))
	var o := {}
	for ad: String in X:
		o[ad] = _tampon(X[ad], T[ad])
	return o


# ================================================================ eşya

## [parça, dönüşüm, kademe 0 sınırı, kademe 1 sınırı, gölge]
static func _esya_listesi() -> Array:
	var Q := Bogaz.QUAY_Y
	var yer := func(x: float, z: float) -> float: return rumeli_y(x, z)
	var o := []
	for q: Array in [["p11_Kagni", -20.5, Q, -9.6, 74.0], ["p11_Kagni#1", 41.5, Q, -10.4, -98.0], ["p11_KalasIstifi", -18.5, Q, -14.5, 88.0], ["p11_KalasIstifi", -23.2, Q, -14.4, 93.0], ["p11_KalasIstifi", 14.6, Q, -14.8, 90.0],
			["p11_FiciIstifi", 10.8, Q, -14.9, 4.0], ["p11_Ocak#1", -29.0, Q, -12.6, 30.0], ["p11_HalatKangali", 7.2, Q, -13.0, 0.0], ["p11_HalatKangali", -21.6, Q, -2.1, 40.0], ["p11_Tezgah", -17.2, Q, -7.0, 12.0],
			["p11_HasirSepet", -12.4, Q, -14.8, 25.0], ["p11_HasirSepet", 13.2, Q, -12.9, 200.0], ["galata_yuk_a", -31.0, Q, -3.6, 8.0], ["galata_yuk_b", -41.0, Q, -4.4, -14.0], ["galata_vinc", -25.6, Q, -1.7, 0.0],
			["galata_tekne", -36.0, 0.0, 2.9, 90.0], ["p11_sal", -20.0, 0.0, 2.2, 3.0], ["p11_sal#1", -14.2, 0.0, 2.6, -8.0], ["p11_kayik", 44.0, 0.0, 1.7, 184.0], ["p11_kayik#1", 51.6, 0.0, 2.1, 6.0], ["p11_kayik#2", -48.0, 0.0, 1.6, -5.0]]:
		o.append([q[0], _t(Vector3(q[1], q[2], q[3]), q[4], 0.55 if q[0] == "p11_HasirSepet" else 1.0), 26.0, 90.0])
	# Hisarın gemileri: kadırgalar kıyıya bağlı, mavnalar taş getirir
	for q: Array in [["p11_kadirga", -84.0, 11.0, 4.0], ["p11_kadirga#1", 96.0, 13.0, -5.0], ["p11_fusta", 128.0, 11.0, 176.0]]:
		o.append([q[0], _t(Vector3(q[1], 0.0, q[2]), q[3]), 45.0, 230.0])
	# Boğaz'dan geçenler ve karşı kıyının kayıkları (bölümün gemi yolları z 2…80 ve 120…220 boş)
	for q: Array in [["uskudar_yelkenli", -168.0, 318.0, 62.0], ["uskudar_yelkenli", 150.0, 372.0, 118.0], ["galata_tekne", -78.0, 268.0, 74.0], ["galata_tekne", 66.0, 505.0, 96.0], ["galata_tekne", -128.0, 502.0, 84.0],
			["p11_kayik", -10.0, 508.0, 80.0], ["p11_kayik#1", 2.0, 503.0, 12.0], ["p11_kayik", 26.0, 509.0, 95.0], ["p11_kayik#1", -62.0, 507.0, 170.0], ["p11_kayik#2", 41.0, 508.0, 78.0], ["p11_kayik#1", 34.0, 300.0, 20.0]]:
		o.append([q[0], _t(Vector3(q[1], 0.0, q[2]), q[3]), 0.0, 600.0, false])
	# Duvar diplerine atılmış temel toprağı
	for q: Array in [[-30.0, -39.6, -21.0], [-44.0, -45.0, -24.0], [27.0, -38.6, 24.0], [47.0, -46.0, 20.0], [-60.0, -47.0, 10.0], [66.0, -53.0, -8.0]]:
		o.append(["p11_HendekTopragi", _t(Vector3(q[0], float(yer.call(q[0], q[1])) - 0.15, q[1]), q[2], 1.15), 26.0, 90.0])
	return o


## Yamaçtaki eski ordugâh ve ağaç kümeleri: aynı yerlere kitin çadırı ve ağacı (kitte çadır yoksa eski çadır kalır)
static func _eski_ordu(s: Is, i: int) -> void:
	var L := s.b.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D and n.has_meta("xforms"))
	if i >= L.size():
		return
	var n: MultiMeshInstance3D = L[i]
	var X: Array = n.get_meta("xforms")
	var kutu := n.multimesh.mesh.get_aabb()
	if X.is_empty():
		return
	if kutu.size.y > 5.0:
		var tur := "servi" if kutu.size.x < 2.6 else "cinar"
		var m: Mesh = S3.k().call("ag", S3.bitki(tur), 1)
		var o: Array = []
		var t: Array = []
		for k in X.size():
			var x: Transform3D = X[k]
			o.append(Transform3D(x.basis.scaled(Vector3.ONE * kutu.size.y * 1.3 / m.get_aabb().end.y), Vector3(x.origin.x, rumeli_y(x.origin.x, x.origin.z) - 0.15, x.origin.z)))
			t.append(0.3 + 0.4 * fposmod(k * 0.618, 1.0))
		_coklu(s, "Ordu_" + tur + str(i), m, _tampon(o, t), true)
		return
	var cadir: String = ["p11_koni", "p11_can", "p11_catma", "p11_buyuk"][0 if kutu.size.y < 3.6 and kutu.size.y > 3.0 else (1 if kutu.size.y < 4.0 and kutu.size.y > 3.0 else (2 if kutu.size.y < 2.0 and kutu.size.z > 2.5 else 3))]
	if (cadir == "p11_buyuk" and kutu.size.x < 5.0) or not S3.k().call("var_mi", _ad(cadir)):
		n.set_meta("bk_yerinde", true)       # uzak kişi, at, duman: yerinde kalır
		return
	var m: Mesh = S3.k().call("ag", _ad(cadir), 1)
	var o: Array = []
	for x: Transform3D in X:
		o.append(Transform3D(x.basis.scaled(Vector3.ONE * kutu.size.y / m.get_aabb().size.y), x.origin + Vector3(0, 0.05, 0)))
	_coklu(s, "Ordu_" + cadir + str(i), m, _tampon(o, []), true)


# ================================================================ Anadolu yakası

## Anadolu Hisarı (1394): kare iç kule, alçak dış sur, köşe kuleleri; koyu, eski taş (P17-C gelince o)
static func _anadolu_hisari(s: Is, i: int) -> void:
	const K := 0.95
	var g := Vector3(-40.0, maxf(asya_y(-40.0, 533.0), 0.6), 536.0)
	if i == 0:
		_parca(s, "galata_sur_kule", _t(g + Vector3(0, -1.0, 2.0), 0.0, 1.75), 0.0, 800.0, false, K)
	elif i < 5:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var sz := -1.0 if i < 3 else 1.0
		_parca(s, "galata_sur_kule", _t(g + Vector3(sx * 24.0, -1.2, sz * 16.0), 0.0 if sz < 0.0 else 180.0, 0.92), 0.0, 800.0, false, K)
	elif i < 11:
		var sz := -1.0 if i < 8 else 1.0
		_parca(s, "galata_sur_dilim", _t(g + Vector3(((i - 5) % 3 - 1) * 16.0, -1.0, sz * 16.0), 0.0 if sz < 0.0 else 180.0, 1.23), 0.0, 800.0, false, K)
	else:
		var sx := -1.0 if i < 13 else 1.0
		_parca(s, "galata_sur_dilim", _t(g + Vector3(sx * 24.0, -1.0, ((i - 11) % 2 - 0.5) * 16.0), -90.0 * sx, 1.23), 0.0, 800.0, false, K)


## Göksu ağzındaki köy: on dört ev, dere boyunda iki sıra (eski prizma evlerin yeri)
static func _evler(s: Is, i: int) -> void:
	var x := 34.0 + (i % 7) * 13.0 + 3.5 * sin(i * 12.9)
	var z := 538.0 + float(i / 7) * 17.0 + 3.0 * sin(i * 7.7)
	_parca(s, GEREK[GEREK.size() - 3 + i % 3], _t(Vector3(x, asya_y(x, z) - 0.25, z), 180.0 + 14.0 * sin(i * 5.1)), 0.0, 800.0, false)


# ================================================================ oynayan parçalar: yeni ağ eski düğümün altında

## [hedef, tür, ağ] listesi; hedef _oynar_koy'da düğüme çözülür
static func _oynar_hesap(oyn: Dictionary) -> Array:
	var o: Array = []
	_oynar_kalas(o)
	_oynar_merdiven(o, oyn["boy"], oyn["m2"])
	_oynar_cikrik(o)
	_oynar_top(o, "small_gun", 0.22, 2.0)
	_oynar_top(o, "big_gun", 0.55, 4.2)
	for q: Array in o:
		q[2] = (q[2] as Ag).ag()
	return o


static func _oynar_koy(s: Is) -> void:
	var m2 := (s.b.get("ladder2") as Node3D).get_children().filter(_silindir)
	for q: Array in s.d["oynar"]:
		var h: String = q[0]
		var m: ArrayMesh = q[2]
		m.surface_set_material(0, _m(q[1]))
		if h.begins_with("m2/"):             # merdiven 2: çocuk eklenmez, silindirin ağı yerinde değişir
			var c: MeshInstance3D = m2[int(h.get_slice("/", 1))]
			c.mesh = m
			c.material_override = null
			c.set_meta("bk_yerinde", true)
			for a: Node in c.get_children():
				if a is VisualInstance3D:
					(a as VisualInstance3D).layers = 0
			continue
		var n: Node = null
		match h.get_slice("/", 0):
			"plank":
				n = s.b.get("planks")[int(h.get_slice("/", 1))]
			"merdiven":
				n = (s.b.get("ladder1") as Node3D).get_child(0)
			"arm":
				n = s.b.get("arm")
			"drum":
				n = s.b.get_node("Drum")
			"asili":
				n = s.b.get("rival_stones")[int(h.get_slice("/", 1))][0]
			_:
				n = s.b.get(h.get_slice("/", 0))
				if h.ends_with("/Pivot"):
					n = n.get_node("Pivot")
		_dugum(n, m)


static func _oynar_kalas(o: Array) -> void:
	for i in 6:
		var g := Ag.new()
		for j in 6:
			var no: int = 700 + i * 6 + j
			_kalas(g, Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.02 * sin(no * 2.3)), Vector3(-0.817 + j * 0.3267, 0.046 - 0.010 * fposmod(no * 0.37, 1.0), 0.04 * sin(no * 5.0))), Vector3(1.42 + 0.1 * sin(no * 1.7), 0.062, 0.312), no)
		o.append(["plank/%d" % i, "kereste", g])


static func _oynar_merdiven(o: Array, boy: float, m2: Array) -> void:
	var g := Ag.new()
	var ip := Ag.new()
	for sx: float in [-1.0, 1.0]:
		_direk(g, Vector3(sx * 0.41, 0, 0), Vector3(sx * 0.38, boy + 0.12, 0), 0.052, 0.040, 640 + int(sx), 8)
	for k in int(boy / Ladder.RUNG):
		var y := 0.3 + k * Ladder.RUNG
		_direk(g, Vector3(-0.47, y + 0.008 * sin(k * 3.0), 0.03), Vector3(0.47, y - 0.008 * sin(k * 5.0), 0.03), 0.026, 0.024, 650 + k, 6)
		for sx: float in [-1.0, 1.0]:
			_bag(ip, Vector3(sx * 0.40, y, 0.005), Vector3(0.6 * sx, 1, 0), 0.058)
	o.append(["merdiven", "direk", g])
	o.append(["merdiven", "ip", ip])
	for i in m2.size():
		var q: Vector2 = m2[i]
		var a := Ag.new()
		_direk(a, Vector3(0, -q.y * 0.5, 0), Vector3(0, q.y * 0.5, 0), q.x * 1.02, q.x * 0.84, 660 + i, 8)
		o.append(["m2/%d" % i, "direk", a])


static func _oynar_cikrik(o: Array) -> void:
	var L := Bogaz.ARM_PIVOT.distance_to(Bogaz.ARM_TIP)
	var g := Ag.new()
	var ip := Ag.new()
	var d := Ag.new()
	_direk(g, Vector3(0, 0, -1.2), Vector3(0, 0, L + 0.25), 0.17, 0.115, 720, 10)
	_direk(g, Vector3(0, -1.05, 0.18), Vector3(0, -0.14, 1.55), 0.08, 0.07, 721, 8)                # payanda
	for z: float in [L - 0.12, L + 0.12]:
		_bag(ip, Vector3(0, 0, z), Vector3(0, 0, 1), 0.135)
	for sx: float in [-1.0, 1.0]:                                                                 # makaranın yanakları
		_kalas(g, Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), Vector3(sx * 0.10, -0.24, L)), Vector3(0.62, 0.045, 0.22), 722 + int(sx), "ahsap")
	var mak := Transform3D(Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)), Vector3(0, -0.3, L))
	_torna(d, mak, [Vector2(0.01, -0.07), Vector2(0.30, -0.07), Vector2(0.24, -0.02), Vector2(0.24, 0.02), Vector2(0.30, 0.07), Vector2(0.01, 0.07)], 18, DEMIR_GOZ, 1.0, 0.9)
	for q: Array in [[Vector3(0, 1.72, 0.0), Vector3(0, 0.08, L - 0.3)], [Vector3(0, 1.72, 0.0), Vector3(0, 0.05, -1.1)], [Vector3(0, 1.62, 0.0), Vector3(0, 0.12, L * 0.55)]]:
		_halat(ip, q[0], q[1], 0.026)
	o.append_array([["arm", "direk", g], ["arm", "ip", ip], ["arm", "demir", d]])
	# Tambur: çıtalı göbek, iki flanş, sarılı halat, dört kol
	var t := Ag.new()
	var h := Ag.new()
	for i in 14:
		var w := TAU * i / 14.0
		var n := Vector3(0, cos(w), sin(w))
		_kalas(t, Transform3D(Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n)), n * 0.47), Vector3(1.56, 0.07, 0.225), 730 + i)
	var ek := Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))
	for sx: float in [-1.0, 1.0]:
		_torna(t, Transform3D(ek, Vector3(sx * 0.76, 0, 0)), [Vector2(0.01, -0.04), Vector2(0.60, -0.04), Vector2(0.60, 0.04), Vector2(0.01, 0.04)], 20, UC_GOZ, 1.0, 0.85)
	for i in 11:
		_torna(h, Transform3D(Basis(Vector3.RIGHT, i * 0.7) * ek, Vector3(-0.27 + i * 0.054, 0, 0)), [Vector2(0.505, -0.027), Vector2(0.545, -0.018), Vector2(0.555, 0.0), Vector2(0.545, 0.018), Vector2(0.505, 0.027)], 20, HALAT_GOZ, 6.0, 0.85)
	for k in 4:
		var n := Vector3(0, cos(k * PI * 0.25), sin(k * PI * 0.25))
		_direk(t, Vector3(0.9, 0, 0) - n, Vector3(0.9, 0, 0) + n, 0.042, 0.042, 750 + k, 8, "kereste")
	_direk(t, Vector3(-1.12, 0, 0), Vector3(1.12, 0, 0), 0.10, 0.10, 755, 10, "kereste")
	o.append_array([["drum", "kereste", t], ["drum", "ip", h]])
	# Rakip kulelerin asılı taşları
	for no in 2:
		var a := Ag.new()
		var hh := Ag.new()
		_blok(a, Transform3D.IDENTITY, Vector3(1.0, 0.6, 0.7), 760 + no, 0.94)
		_halat(hh, Vector3(0, 0.28, 0), Vector3(0, 4.3, 0), 0.03)
		_halat(hh, Vector3(-0.51, -0.31, 0), Vector3(0, 0.75, 0), 0.02)
		_halat(hh, Vector3(0.51, -0.31, 0), Vector3(0, 0.75, 0), 0.02)
		o.append_array([["asili/%d" % no, "tas_h", a], ["asili/%d" % no, "ip", hh]])


static func _halat(g: Ag, p: Vector3, q: Vector3, r: float) -> void:
	var y := (q - p).normalized()
	var x := y.cross(Vector3(0.31, 0.17, 0.93)).normalized()
	var L := p.distance_to(q)
	var n := maxi(1, roundi(L / 1.1))
	for i in n:
		_torna(g, Transform3D(Basis(x, y, x.cross(y)), p + y * L * i / n), [Vector2(r, 0), Vector2(r, L / n)], 6, [1762, 1982, 1800, 2034], 1.0, 0.9)


## Top: kundak kalın kirişler, namlu çemberli döküm (ağzı Pivot'un −Z'sinde, Muzzle'la aynı yerde)
static func _oynar_top(o: Array, ad: String, r: float, L: float) -> void:
	var g := Ag.new()
	var no := 780 + int(L * 10.0)
	var buyuk := r > 0.4
	var c := Vector3(0, 0, L * 0.15)
	for j in 2:                         # iki kat boyuna kiriş
		for i in 3:
			no += 1
			_kalas(g, Transform3D(Basis(Vector3.UP, PI * 0.5), c + Vector3((i - 1) * r * 1.32, r * (0.40 + j * 0.80), 0.03 * sin(no * 3.0))), Vector3(L * 0.9, r * 0.785, r * 1.28), no)
	for z: float in [-0.36, 0.0, 0.36]:   # enine bağlar
		no += 1
		_kalas(g, _t(c + Vector3(0, r * 1.62, z * L)), Vector3(r * 4.15, r * 0.16, r * 0.55), no)
	for sx: float in [-1.0, 1.0]:         # namluyu tutan yanaklar ve takozlar
		no += 1
		_kalas(g, Transform3D(Basis(Vector3.UP, PI * 0.5), c + Vector3(sx * r * 1.42, r * 2.02, 0)), Vector3(L * 0.84, r * 0.66, r * 0.52), no)
		for z: float in [-0.30, 0.05, 0.36]:
			no += 1
			_direk(g, c + Vector3(sx * r * 1.86, 0.0, z * L), c + Vector3(sx * r * 1.86, r * 2.45, z * L), r * 0.17, r * 0.15, no, 8, "kereste")
	o.append([ad, "kereste", g])
	var n := Ag.new()
	var prof: Array = [Vector2(0.01, -0.06), Vector2(0.62, -0.055), Vector2(0.80, -0.02), Vector2(0.80, 0.0)]
	# barut gövdesi dar, gülle gövdesi geniş (1452 dökümü); çemberler
	for q: Array in [[0.0, 0.34, 0.78, 4], [0.36, 0.98, 1.0, 5]]:
		var a: float = q[0]
		var b: float = q[1]
		var m: int = q[3]
		for i in m + 1:
			var y := lerpf(a, b, float(i) / m)
			var e: float = q[2]
			prof.append_array([Vector2(e, y - 0.012 if i > 0 else y), Vector2(e + 0.10, y - 0.008 if i > 0 else y), Vector2(e + 0.10, minf(y + 0.012, 0.98)), Vector2(e, minf(y + 0.016, 0.98))])
	prof.append_array([Vector2(0.96, 0.98), Vector2(0.62, 0.98), Vector2(0.60, 0.80), Vector2(0.01, 0.78)])
	var P: Array = []
	for q: Vector2 in prof:
		P.append(Vector2(q.x * r, q.y * L))
	_torna(n, Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3.ZERO), P, 26, DEMIR_GOZ, 2.0 if buyuk else 1.0, 0.95)
	o.append([ad + "/Pivot", "tunc", n])

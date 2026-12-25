extends Node3D
## ESKİ DÜNYANIN YEDİ KARA KAPISI (World1453.LAND_GATES). Kapının hâli bölümün gününden gelir:
##   6 Nisan 1453 … 29 Mayıs şafağı: KAPALI. İki surda da demir kuşaklı kanatlar sürgülü ve katı; arkaları taşla örülmüş, toprakla
##   beslenmiş, payandalı; hendekteki köprü yıkılmış (Doukas, Barbaro: kapılar örüldü, köprüler kesildi).
##   Kuşatmadan önce ve fetihten sonra: AÇIK. Kanatlar içeri yaslı, hendekten toprak dolguyla geçilir.
## Kuran: EskiSur.kur. Bölümlerin ve yolların kullandığı (const KaraKapi := preload("res://scripts/world/ist/eski_kapi.gd")):
##   iste("romanos", true)        dünya kurulmadan önce: bu bölümde o kapı şu hâlde kurulsun (bir kurulumluk)
##   bul(tree, "romanos")         kurulu kapı düğümü (yoksa null) → .acik · .ac(canli) · .kapat(canli) · degisti(acik)
##   GECEN                        kapısından gerçekten yürünen bölümler (kendi dosyalarına dokunmadan)

const Moloz := preload("res://scripts/level/moloz.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Kule := preload("res://scripts/world/ist/sur_kule.gd")
const TAKVIM := "res://scripts/acikdunya/gok_takvimi.gd"
const BU := "res://scripts/world/ist/eski_kapi.gd"
const GRUP := "kara_kapisi"

## LAND_GATES sırasıyla (EskiSur.dilimler ve IstSurlar.OPTS kimlikleri)
const AD := ["kharisios", "pempton", "romanos", "rhegion", "pege", "ksylokerkos", "altin_kapi"]
## Kuşatma: [ay * 100 + gün + saat / 24]; Sultan 6 Nisan'da ovaya kondu, surlar 29 Mayıs şafağında düştü
const BAS := 406.0
const SON := 529.25
const FETIH := ["38o", "39o", "31o", "27"]
## Bölümün ortasında düşen şehir: o bölgenin dünyası fetihten sonra kurulur (26: öğleden sonra Ayasofya)
const FETIH_BOLGE := {"26": ["byz_aya"]}
## Kapıdan geçen bölümler: 8y şafakta beyaz havluyla Romanos'tan çıkar (yalnız `--eski-dunya` ile bu surdadır; v2'de SurHub açar)
const GECEN := {"8y": ["romanos"]}

const KAL := 0.28              # kanat kalınlığı
const TAS := [Color("8b7f6a"), Color("7d725f"), Color("968a74"), Color("736958"), Color("857157")]

signal degisti(p_acik: bool)

static var kusatma := false    # kurulu eski dünyanın günü kuşatmanın içinde mi
static var _istek := {}        # ad → bool (sıradaki kurulum için)
static var _durum := {}        # ad → bool (kurulan dünya)
static var _kanat_ag := {}
static var _cephe_ag := {}

var ad := ""
var acik := false
var _o := {}
var _mentese: Array = []       # [düğüm, yan (±1), kapalı x'i]
var _toplu: Array = []         # kapalı ve duran kanatların tek ağı (sur başına bir)
var _sade: Array = []           # kaba dilim için kurulan kemer ve tavan
var _arka: Node3D
var _kopru: Node3D
var _tw: Tween


# ---------------------------------------------------------------- kural

## Bölümün gününde kuşatma sürüyor mu. Bölümü bilinmeyen sahne (deneme, menü): hayır.
static func kusatma_mi(bolum: String, bolge := "") -> bool:
	if bolum in FETIH or bolge in (FETIH_BOLGE.get(bolum, []) as Array):
		return false
	var tk := load(TAKVIM) as GDScript
	if tk == null:
		return false
	var v: Array = (tk.get_script_constant_map().get("BOLUM", {}) as Dictionary).get(bolum, [])
	if v.is_empty():
		return false
	var t := float(v[1]) * 100.0 + float(v[0]) + float(v[2]) / 24.0
	return t >= BAS and t < SON


static func iste(kapi: String, p_acik := true) -> void:
	_istek[kapi] = p_acik


## Dünya kurulurken bir kez: yedi kapının hâli
static func hazirla(bolge: String) -> Dictionary:
	var b := IstBaglama.sahne_bolumu()
	var kapali := kusatma_mi(b, bolge)
	kusatma = kapali
	var ort := OS.get_environment("KARA_KAPI")      # deneme: "acik" | "kapali" | "yok"
	_durum = {}
	for a: String in AD:
		_durum[a] = bool(_istek.get(a, not kapali or a in (GECEN.get(b, []) as Array)))
		if ort != "":
			_durum[a] = ort != "kapali"
	_istek = {}
	return _durum


static func acik_kurulsun(kapi: String) -> bool:
	return bool(_durum.get(kapi, true))


static func bul(tree: SceneTree, kapi: String) -> Node3D:
	for n in tree.get_nodes_in_group(GRUP):
		if n.get("ad") == kapi and not n.is_queued_for_deletion():
			return n
	return null


# ---------------------------------------------------------------- kurulum

## o: gw (açıklık), zi0, zi1, zo0, zo1 (iki surun yüzleri, dünya z), hi, ho (sur boyları), gi, gd (iç ve dış açıklığın tavanı),
##    ic (iç kapı burada mı), zm0, zm1, md (hendek), dar (iki sur arasında duvarlı koridor: Romanos), sade (kemer ve tavan da kurulsun)
static func kur(ebeveyn: Node3D, kapi: String, x: float, o: Dictionary) -> Node3D:
	if OS.get_environment("KARA_KAPI") == "yok":      # deneme: eski hâl (kanatsız açıklık)
		return null
	var k: Node3D = (load(BU) as GDScript).new()
	k.name = "KaraKapisi_" + kapi
	k.set("ad", kapi)
	k.set("_o", o)
	k.set("acik", acik_kurulsun(kapi))
	k.position.x = x
	ebeveyn.add_child(k)
	return k


func _ready() -> void:
	add_to_group(GRUP)
	var gw := float(_o["gw"])
	var d := [[float(_o["zo0"]) + 0.45, float(_o["gd"]) - 0.12]]
	if bool(_o.get("ic", true)):
		d.append([float(_o["zi0"]) + 0.45, float(_o["gi"]) - 0.12])
	for q: Array in d:
		for sx: float in [-1.0, 1.0]:
			var m := Node3D.new()
			m.name = "Mentese"
			m.position = Vector3(sx * gw * 0.5, 0.0, float(q[0]) + KAL * 0.5)
			add_child(m)
			_kati(m, Vector3(gw * 0.5, float(q[1]), KAL), Vector3(-sx * gw * 0.25, float(q[1]) * 0.5, 0.0))
			_mentese.append([m, sx, m.position.x, float(q[1])])
		var t := _kanatlar(gw, float(q[1]), 0.0)
		t.position.z = float(q[0]) + KAL * 0.5
		add_child(t)
		_toplu.append(t)
	if bool(_o.get("sade", false)):
		_cephe()
	if not acik:
		_arka_kur()
	_yerlestir(1.0 if acik else 0.0)


## Kalemin uzak (lod 1) dilimi kapıyı düz delik bırakır; oraya yürüyen oyuncuya yakın dilimin kemeri, kalas tavanı ve eşik taşları
## (IstSurlarKapi.build'in lod 0 ölçüleri). Aynı ölçüdeki kapılar ağı paylaşır.
func _cephe() -> void:
	var gw := float(_o["gw"])
	var gh := float(_o["gi"])
	var r := gw * 0.5
	var kimlik := "%.2f|%.2f" % [gw, gh]
	if not _cephe_ag.has(kimlik):
		var tas = Kule.Ag.new()
		var tahta = Kule.Ag.new()
		var c := IstSurlarKapi.C_BRICK
		for q: Array in [[float(_o["zi0"]), float(_o["zi1"]), float(_o["hi"])], [float(_o["zo0"]), float(_o["zo1"]), float(_o["ho"])]]:
			var ky := minf(gh, float(q[2]) - r - 0.95)      # kemerin sırtı dendanın altında kalır
			IstSurlarKapi.arch_ag(tas, 0.0, ky, r, float(q[0]) + 0.02, -1.0, c)
			IstSurlarKapi.arch_ag(tas, 0.0, ky, r, float(q[1]) - 0.02, 1.0, c)
			for zk: float in [float(q[0]), float(q[1])]:
				var ex := -r
				var ei := 0
				while ex < r - 0.05:
					var eb := minf([0.86, 1.12, 0.74, 0.98][(ei + int(zk > 5.0)) % 4], r - ex)
					tas.kutu(Vector3(ex + eb * 0.5, -0.5, zk - 0.24), Vector3.RIGHT, Vector3.BACK, eb - 0.012,
						0.515 + 0.008 * (ei % 2) - 0.012 * sin(PI * (ex + eb * 0.5 + r) / gw), 0.46 + 0.02 * (ei % 3), Color("a39a86").darkened(0.05 * ((ei * 3) % 4)))
					ex += eb
					ei += 1
			var zt: float = float(q[0]) + 0.02
			var ti := 0
			while zt < float(q[1]) - 0.05:
				var tb := minf(0.26 + 0.03 * (ti % 3), float(q[1]) - 0.02 - zt)
				tahta.kutu(Vector3(0, gh - 0.07 - 0.006 * (ti % 2), zt), Vector3.RIGHT, Vector3.BACK, gw - 0.01, 0.06, tb - 0.012, Color(0.36, 0.29, 0.22).darkened(0.08 * ((ti * 5) % 4)), true)
				zt += tb
				ti += 1
		_cephe_ag[kimlik] = [(tas.st as SurfaceTool).commit(), (tahta.st as SurfaceTool).commit()]
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.name = ["Tas_KapiKemer", "Ahsap_KapiTavan"][i]
		mi.mesh = _cephe_ag[kimlik][i]
		mi.material_override = IstSurlarKapi.kemer_mat() if i == 0 else IstSurlarKapi.kanat_mat()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 220.0
		mi.set_meta("no_walk", true)
		add_child(mi)
		_sade.append(mi)


## Dilim ayrıntılı kurulunca kemer ve tavan ondan gelir (EskiSur.Yakin)
func sade_goster(on: bool) -> void:
	for mi: MeshInstance3D in _sade:
		mi.visible = on


static func _kati(ebeveyn: Node3D, boy: Vector3, yer: Vector3) -> void:
	var b := StaticBody3D.new()
	b.set_meta("no_climb", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = boy
	cs.shape = bs
	b.add_child(cs)
	b.position = yer
	ebeveyn.add_child(b)


## İki kanat tek ağda (yan 0) ya da tek kanat (yan ±1, menteşesi x 0'da). Demir kuşaklar dışa (+z, ovaya) bakar.
static func _kanatlar(gw: float, hk: float, yan: float) -> Node3D:
	var kimlik := "%.2f|%.2f|%d" % [gw, hk, int(yan)]
	if not _kanat_ag.has(kimlik):
		var tahta = Kule.Ag.new()
		var demir = Kule.Ag.new()
		var w := gw * 0.5
		if yan == 0.0:
			IstSurlarKapi.kanat_ag(tahta, demir, -w, -0.012, hk, -KAL * 0.5, KAL, hk * 3.0)
			IstSurlarKapi.kanat_ag(tahta, demir, 0.012, w, hk, -KAL * 0.5, KAL, hk * 3.0 + 7.0)
			# bini pervazı: iki kanadın arasından gün ışığı sızmaz (iki yüzde)
			tahta.kutu(Vector3(0, 0, -KAL * 0.5 - 0.05), Vector3.RIGHT, Vector3.BACK, 0.17, hk - 0.02, 0.055, Color(0.35, 0.29, 0.235))
			tahta.kutu(Vector3(0, 0, KAL * 0.5 - 0.005), Vector3.RIGHT, Vector3.BACK, 0.14, hk - 0.02, 0.045, Color(0.33, 0.27, 0.22))
		else:      # y ekseninde yarım dönecek: menteşeden ortaya doğru uzanan kanat ters yanda kurulur
			IstSurlarKapi.kanat_ag(tahta, demir, minf(yan * w, 0.0), maxf(yan * w, 0.0), hk, -KAL * 0.5, KAL, hk * 3.0 + yan * 7.0)
		_kanat_ag[kimlik] = [(tahta.st as SurfaceTool).commit(), (demir.st as SurfaceTool).commit()]
	var n := Node3D.new()
	n.rotation.y = PI
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.name = ["Ahsap_KapiKanat", "Demir_KapiKusak"][i]
		mi.mesh = _kanat_ag[kimlik][i]
		mi.material_override = IstSurlarKapi.kanat_mat() if i == 0 else Props.mat(IstSurlarKapi.C_IRON, 0.0, false, "")
		mi.set_meta("no_walk", true)
		if i == 1:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 170.0
		n.add_child(mi)
	return n


## Kapalı kapının ardı: dış kapıda tavana yakın kuru taş örgü, önünde toprak set, payandalar ve çift sürgü; iç kapıda alçak örgü,
## sürgü, payanda. Yalnız şehir yanından görünür.
func _arka_kur() -> void:
	if _arka != null:
		return
	_arka = Node3D.new()
	_arka.name = "KapiArkasi"
	add_child(_arka)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453 + ad.hash() % 997
	var gw := float(_o["gw"])
	var taslar: Array = []
	var direk: Array = []
	var d := [[float(_o["zo0"]), float(_o["gd"]), minf(2.5, float(_o["gd"]) - 1.4), true]]
	if bool(_o.get("ic", true)):
		d.append([float(_o["zi0"]), float(_o["gi"]), 1.15, false])
	for q: Array in d:
		var z0: float = q[0]                 # surun şehir yüzü; kanat 0,45 m içeride
		var h: float = q[2]
		var y := 0.0
		var alt: Array = [Vector2(-gw, gw)]      # alttaki sıranın dolu yerleri: taş boşluğun üstüne konmaz
		while y < h:
			var by := rng.randf_range(0.27, 0.38)
			var x := -gw * 0.5 + 0.04
			var sira: Array = []
			while x < gw * 0.5 - 0.12:
				var bx := minf(rng.randf_range(0.46, 0.92), gw * 0.5 - 0.04 - x)
				# Üst sıra eksik ve kırıklı: aceleyle örülmüş
				if (y + by < h - 0.3 or rng.randf() > 0.45) and _tutar(alt, x + bx * 0.2) and _tutar(alt, x + bx * 0.8):
					sira.append(Vector2(x, x + bx))
					taslar.append([Vector3(x + bx * 0.5, y, z0 - 0.02 + rng.randf_range(-0.05, 0.05)), Vector3(bx - 0.03, by - 0.015, rng.randf_range(0.62, 0.78)),
						rng.randf_range(-3.0, 3.0), (TAS[rng.randi() % TAS.size()] as Color).darkened(rng.randf() * 0.14)])
				x += bx
			alt = sira
			y += by
		# Sürgüler: iki kalın kiriş, uçları kapının yan duvarındaki yuvalarda
		for sy: float in [float(q[1]) * 0.42, float(q[1]) * 0.76]:
			direk.append([Vector3(-gw * 0.5 - 0.25, sy, z0 + 0.3), Vector3(gw * 0.5 + 0.25, sy + rng.randf_range(-0.03, 0.03), z0 + 0.3), 0.13])
		# Payandalar: yerden kanadın üst sürgüsüne
		for px: float in ([-2.3, -0.8, 0.9, 2.4] if bool(q[3]) else [-1.9, 1.8]):
			var dx := px + rng.randf_range(-0.15, 0.15)
			direk.append([Vector3(dx + rng.randf_range(-0.3, 0.3), -0.05, z0 - rng.randf_range(3.3, 3.9)), Vector3(dx, float(q[1]) * 0.76 - 0.12, z0 + 0.14), 0.12])
		if bool(q[3]):
			var en := 3.6 if bool(_o.get("dar", false)) else 5.2
			Moloz.toprak_set(_arka, en, 1.25, 1.5, Vector3(0, -0.05, z0 - 1.35), Color("6e5a40"), rng.randi() % 900)
	Moloz.blok(_arka, taslar, "Tas_KapiOrgu")
	Mutfak.direkler(_arka, direk, Color("6f5236"), 7)
	for q: Array in d:      # örgü ve toprak set katı: şehir yanından gelen içine girmez
		_kati(_arka, Vector3(gw, float(q[2]), 0.72), Vector3(0, float(q[2]) * 0.5, float(q[0]) - 0.02))
		if bool(q[3]):
			_kati(_arka, Vector3(3.6 if bool(_o.get("dar", false)) else 5.2, 0.9, 1.9), Vector3(0, 0.45, float(q[0]) - 1.3))
	for g: Node in _arka.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = 150.0
		g.set_meta("no_walk", true)


static func _tutar(alt: Array, x: float) -> bool:
	for a: Vector2 in alt:
		if x > a.x - 0.02 and x < a.y + 0.02:
			return true
	return false


# ---------------------------------------------------------------- açma, kapama

## Kanatlar açılır; arkadaki örgü kalkar; köprüsü yıkıksa hendeğe kalas köprü atılır (beyaz bayraklı elçi, heyet).
func ac(canli := true) -> void:
	_cevir(true, canli)


func kapat(canli := true) -> void:
	_cevir(false, canli)


func _cevir(p_acik: bool, canli: bool) -> void:
	if acik == p_acik:
		return
	acik = p_acik
	_durum[ad] = acik
	if acik and _arka != null:
		_arka.queue_free()
		_arka = null
		_kopru_kur()
	if _tw != null:
		_tw.kill()
	if canli and is_inside_tree():
		Audio.sfx("wood_creak", -3.0, 0.62)
		_tw = create_tween()
		_tw.tween_method(_yerlestir, 0.0 if acik else 1.0, 1.0 if acik else 0.0, 2.6).set_trans(Tween.TRANS_SINE)
		if not acik:
			_tw.tween_callback(_arka_kur)
	else:
		_yerlestir(1.0 if acik else 0.0)
		if not acik:
			_arka_kur()
	degisti.emit(acik)


## 0 kapalı, 1 açık. Kapalı ve dururken iki kanat tek ağdır; kımıldayınca menteşeli kanatlar görünür.
func _yerlestir(t: float) -> void:
	for l: Array in _mentese:
		var m: Node3D = l[0]
		var sx: float = l[1]
		if t > 0.0 and m.get_child_count() < 2:
			m.add_child(_kanatlar(float(_o["gw"]), float(l[3]), sx))
		if m.get_child_count() > 1:
			(m.get_child(1) as Node3D).visible = t > 0.0
		m.rotation.y = -sx * deg_to_rad(88.0) * t
		m.position.x = float(l[2]) - sx * 0.17 * t      # açılan kanat duvarın içine gömülmesin
	for n: Node3D in _toplu:
		n.visible = t <= 0.0


func _kopru_kur() -> void:
	if _kopru != null or not _o.has("zm0"):
		return
	_kopru = Node3D.new()
	_kopru.name = "KapiKalasKopru"
	add_child(_kopru)
	var za := float(_o["zm0"]) - 1.1
	var zb := float(_o["zm1"]) + 1.1
	var l: Array = []
	var z := za
	var i := 0
	while z < zb:
		l.append([Mutfak.kalas_xf(Vector3(3.0 + 0.12 * (i % 3), 0.06, 0.27), Vector3(0.03 * (i % 2), 0.045, z + 0.14), Vector3(0, 0.6 * (i % 3 - 1), 0)), Color("8f6f4a").darkened(0.05 * (i * 7 % 5))])
		z += 0.285
		i += 1
	Mutfak.kalaslar(_kopru, l)
	var dl: Array = []
	for sx: float in [-1.15, 0.0, 1.15]:
		dl.append([Vector3(sx, -0.1, za), Vector3(sx, -0.1, zb), 0.12])
	var zo := (za + zb) * 0.5
	for sx: float in [-1.0, 1.0]:      # ortada hendek dibine inen sehpa
		dl.append([Vector3(sx * 1.5, -float(_o.get("md", 6.0)), zo), Vector3(sx * 1.0, -0.2, zo), 0.13])
	dl.append([Vector3(-1.5, -0.24, zo), Vector3(1.5, -0.24, zo), 0.12])
	Mutfak.direkler(_kopru, dl, Color("6f5236"), 11)
	_kati(_kopru, Vector3(3.0, 0.14, zb - za), Vector3(0, 0.005, zo))
	for g: Node in _kopru.find_children("*", "GeometryInstance3D", true, false):
		g.set_meta("no_walk", true)

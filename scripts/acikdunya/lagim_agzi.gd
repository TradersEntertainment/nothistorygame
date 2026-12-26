extends Node3D
## LAĞIM KUYUSUNUN AĞZI (açık dünya: 30O → 21O ve 9 → 10L yolları). 10L ve 21O oyuncuyu kuyunun dibinde başlatır
## (level/lagim_model.gd kuyu: 2,5 × uz m, 6,3 m derin, arka duvarda merdiven, x 0,62'de küfenin halatı); bu parça aynı kuyunun
## yukarıdaki ağzıdır: aynı eksenler, merdiven ve halat aynı yerde. Yerel eksenler: z 0 … uz kuyu, −z surlar, +z ordugâh.
##   var agiz := LagimAgzi.kur(self, Transform3D(...), {"gece": false, "istem": "lagim_in"})
##   var agiz := LagimAgzi.alanda(self, alan, "9>10l", {...})      # alan: SiegeField; hazır yer (YER)
## ayar: uz (3: 10L, 4: 21O), gece, kisi (true: beş kişi çalışır), istem (E ile inilecek yerin interact kimliği; "" = yok),
##   zemin (Callable(x, z) → y, ebeveyn yerelinde), calis (true: çıkrık döner)
## Yerler (dünya): inis() merdivenin başı, bakis() kuyunun içi, durak("dragan" / "pasa") boş ayak yerleri.
## Arazi ağı delinmez: çerçevenin içindeki yüzey, bakışın kuyu duvarına, merdivene, halata ve küfeye nereden vurduğunu hesaplar
## (gerçek 6,3 m derinlik; eğilip bakınca dibi görünür).

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Siper := preload("res://scripts/level/siper.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const DOKU := "res://assets/art/desen/lagim.webp"

## Hazır yerler (SiegeField yereli: x, z; hepsi Osmanlı siperinin (z 112) ordugâh yanında, yürüyenlerin yolunun gerisinde).
## 9>10l: büyük topun batısı, Mesoteikhion karşısı. 30o>21o ve 21o>22o: Blakherna önü, −630 geçidinin yanı.
const YER := {
	"9>10l": [Vector2(50.0, 121.5), 3.0],
	"30o>21o": [Vector2(-610.0, 121.5), 4.0],
	"21o>22o": [Vector2(-610.0, 121.5), 4.0],
}
const DIP := 6.3           # kuyunun derinliği
const EN := 1.10           # ağzın yarı eni
const EK_Y := 1.25         # çıkrık ekseninin yüksekliği
const KUFE_UST := 0.66     # küfenin yukarıda durduğu yer (ortası)
const KOL_R := 0.27
const AHSAP := Color("7a5a3a")
const HALAT := Color("b09a6c")

var uz := 3.0
var gece := false
var calis := true
var _zc := 1.75            # çıkrığın z'si (kuyu(): 1,75 + ek/2)
var _y0 := Callable()
var _tb: Transform3D
var _m: ShaderMaterial
var _cikrik: Node3D
var _halat: MeshInstance3D
var _kufe: Node3D
var _kufe_top: Node3D
var _kollar: Array[Person] = []
var _tasiyan: Person
var _evre := "asagi"
var _t := 0.0
var _ky := -3.0
var _yol: Array = []
var _yol_i := 0
var _ses := 0.0
var _yuk: Node3D


static func kur(ebeveyn: Node3D, yer: Transform3D, ayar := {}) -> Node3D:
	var n: Node3D = load("res://scripts/acikdunya/lagim_agzi.gd").new()
	n.name = "LagimKuyusu"
	n.transform = yer
	n._tb = yer
	n.uz = float(ayar.get("uz", 3.0))
	n.gece = bool(ayar.get("gece", false))
	n.calis = bool(ayar.get("calis", true))
	n._y0 = ayar.get("zemin", Callable())
	ebeveyn.add_child(n)
	n._kur(ayar)
	return n


## SiegeField'deki hazır yer. ebeveyn: sahne kökü (alan taşınırsa ağız onunla gitmesin)
static func alanda(ebeveyn: Node3D, alan: Node3D, id: String, ayar := {}) -> Node3D:
	var y: Array = YER[id]
	var q := _bos_yer(alan, y[0], float(ayar.get("uz", y[1])))
	var ofs: Transform3D = ebeveyn.global_transform.affine_inverse() * alan.global_transform
	var a := ayar.duplicate()
	if not a.has("uz"):
		a["uz"] = y[1]
	a["zemin"] = func(x: float, z: float) -> float:
		var l := ofs.affine_inverse() * Vector3(x, 0, z)
		return (ofs * Vector3(l.x, SiegeField.surf(l.x, l.z), l.z)).y
	return kur(ebeveyn, ofs * Transform3D(Basis.IDENTITY, Vector3(q.x, SiegeField.surf(q.x, q.y), q.y)), a)


## Alanın bölükleri ve ateşleri her bölümde başka yere düşer: ağız, istenen yere en yakın boş yere konur, ovanın küçük
## kümeleri kalkar. ALAN: ağzın kapladığı yer (yerel x, z)
const ALAN := Rect2(-9.2, -4.4, 20.2, 15.4)

static func _bos_yer(alan: Node3D, q: Vector2, u: float) -> Vector2:
	var dolu: Array = alan.get("_ova_dolu") if alan.get("_ova_dolu") is Array else []
	var en := Vector2(ALAN.position.x, ALAN.position.y)
	var boy := ALAN.size + Vector2(0, u - 3.0)
	for dz: float in [0.0, 4.0, 8.0]:
		for k in 21:
			var c := q + Vector2(2.0 * ((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0), dz)
			var r := Rect2(c + en, boy)
			var olur := true
			for g: float in SiegeField.GAPS:
				if g > r.position.x - 5.5 and g < r.end.x + 5.5:
					olur = false
			for d: Array in dolu:
				var o: Vector3 = d[0]
				if r.grow(float(d[1])).has_point(Vector2(o.x, o.z)):
					olur = false
					break
			if olur:
				preload("res://scripts/level/ova_yolu.gd").ac(alan, r)
				return c
	return q


# ---------------------------------------------------------------- yerler

func inis() -> Vector3:
	return to_global(_p(-0.69, uz + 0.62))


func bakis() -> Vector3:
	return to_global(Vector3(-0.35, -1.2, uz * 0.5))


func durak(ad: String) -> Vector3:
	return to_global({"dragan": _p(-1.95, uz + 0.75), "pasa": _p(-2.7, uz + 1.9)}.get(ad, _p(-0.69, uz + 2.4)))


## Yereldeki noktanın zemini (ova dalgalı: eşya gömülmesin, havada kalmasın)
func _p(x: float, z: float, y := 0.0) -> Vector3:
	if not _y0.is_valid():
		return Vector3(x, y, z)
	var w := _tb * Vector3(x, 0, z)
	return Vector3(x, float(_y0.call(w.x, w.z)) - _tb.origin.y + y, z)


# ---------------------------------------------------------------- kuruluş

func _kur(ayar: Dictionary) -> void:
	_zc = 1.75 + (uz - 3.0) * 0.5
	_agiz()
	_cerceve()
	_cikrik_kur()
	_cevre()
	if bool(ayar.get("kisi", true)):
		_kisiler()
	if gece:
		Night.torch(self, _p(-2.05, -0.25), 2.3, true)
		Night.torch(self, _p(5.0, uz + 3.0), 2.2, false)
	var ist := str(ayar.get("istem", ""))
	if ist != "":
		Props.interactable(self, ist, Vector3(1.1, 1.5, 0.8), Vector3(-0.69, 0.75, uz + 0.05))
	_sinir()
	set_process(true)


## Kuyuya düşülmez: ağzın çevresinde bel hizası sınır. Döşemeye rampadan çıkılır, aşağı oradan bakılır; döşemeden
## sıçrayanın aşacağı yanlar (sağ, ön, döşemenin kıyısı) baş hizasında
func _sinir() -> void:
	var zd := _zc + 0.50      # döşemenin kuyu yanı
	for q: Array in [[-EN - 0.11, 0.0, 0.14, uz], [EN + 0.11, 0.0, 0.14, uz], [0.0, 0.0, EN * 2.0 + 0.3, 0.14], [-0.72, uz, 1.05, 0.14],
			[0.52, zd, 1.55, 0.10], [-0.24, (zd + uz) * 0.5, 0.10, uz - zd]]:
		var dik: bool = float(q[3]) > 0.5
		var boy := 1.15 if float(q[0]) < -1.0 or (float(q[1]) == 0.0 and not dik) else 1.95
		Mutfak.kati(self, Vector3(q[2], boy, q[3]), Vector3(q[0], boy * 0.5 - 0.025, float(q[1]) + (float(q[3]) * 0.5 if dik and float(q[1]) == 0.0 else 0.0)))
	Mutfak.kati(self, Vector3(1.62, 0.36, uz + 0.16 - zd), Vector3(0.54, 0.205, (zd + uz + 0.16) * 0.5))


## Çerçevenin içi: bakış ışınını kuyunun kutusuyla kesen yüzey
func _agiz() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector3 in [Vector3(-EN, 0.05, 0.1), Vector3(EN, 0.05, 0.1), Vector3(EN, 0.05, uz - 0.1), Vector3(-EN, 0.05, 0.1), Vector3(EN, 0.05, uz - 0.1), Vector3(-EN, 0.05, uz - 0.1)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(q)
	var mi := MeshInstance3D.new()
	mi.name = "KuyuIci"
	mi.mesh = st.commit()
	var sh := Shader.new()
	sh.code = KOD
	_m = ShaderMaterial.new()
	_m.shader = sh
	_m.set_shader_parameter("doku", load(DOKU))
	_m.set_shader_parameter("en", EN)
	_m.set_shader_parameter("uz", uz)
	_m.set_shader_parameter("dip", DIP)
	_m.set_shader_parameter("gun", 0.05 if gece else 1.0)
	_m.set_shader_parameter("mesale", 1.0 if gece else 0.0)
	_m.set_shader_parameter("ip", Vector2(0.62, _zc + 0.13))
	_m.set_shader_parameter("kufe", _ky)
	mi.material_override = _m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	mi.set_meta("no_walk", true)
	add_child(mi)


## Ağzın kütük çerçevesi, köşe kazıkları, küfenin alındığı döşeme ve rampası, dışarı çıkan merdiven başı
func _cerceve() -> void:
	var d: Array = []
	for s: float in [-1.0, 1.0]:
		d.append([Vector3(s * (EN + 0.11), 0.10, -0.32), Vector3(s * (EN + 0.11), 0.11, uz + 0.30), 0.12, 0, AHSAP])
	for z: float in [0.0, uz]:
		d.append([Vector3(-EN, 0.07, z), Vector3(EN, 0.075, z), 0.105, 0, AHSAP.darkened(0.08)])      # alt sıra: ağızla zemin arası kapalı
		d.append([Vector3(-EN - 0.38, 0.26, z), Vector3(EN + 0.40, 0.25, z), 0.10, 0, AHSAP.lightened(0.05)])
	for x: float in [-EN - 0.30, EN + 0.30]:
		for z: float in [-0.16, uz + 0.16]:
			d.append([Vector3(x, -0.3, z), Vector3(x + 0.01, 0.40, z), 0.05, 0.12, AHSAP.darkened(0.12)])
	d.append([Vector3(-0.27, 0.27, _zc + 0.52), Vector3(EN + 0.34, 0.27, _zc + 0.52), 0.075, 0, AHSAP])      # döşemenin ön kirişi
	d.append([Vector3(-0.24, 0.13, _zc + 0.42), Vector3(-0.24, 0.13, uz + 0.1), 0.07, 0, AHSAP])
	# merdiven başı: kuyudaki merdivenin sürdüğü doğru
	for x: float in [-0.92, -0.46]:
		d.append([Vector3(x, -0.05, uz - 0.302), Vector3(x + 0.01, 1.12, uz - 0.268), 0.032, 0, Color("8a6844")])
	for k in 3:
		var y := 0.17 + k * 0.34
		d.append([Vector3(-0.96, y, uz - 0.30 + 0.0286 * y), Vector3(-0.42, y + 0.01, uz - 0.30 + 0.0286 * y), 0.019, 0, Color("9a7850")])
	Mutfak.direkler(self, d, AHSAP, 17)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var l: Array = []
	var z0 := _zc + 0.46
	for k in 6:      # döşeme
		var x := -0.17 + k * 0.232
		l.append([Vector3(0.215, 0.045, uz + 0.16 - z0 + r.randf() * 0.05), Vector3(x, 0.365, (z0 + uz + 0.16) * 0.5), AHSAP.lightened(0.08).darkened(r.randf() * 0.28), Vector3(0, r.randf_range(-0.8, 0.8), 0)])
	var za := uz + 0.19
	var zb := uz + 1.80
	var ya := 0.355
	var yb := _p(0.62, zb).y + 0.015
	for k in 3:      # rampa
		l.append([Vector3(0.25, 0.045, za - zb).abs() + Vector3(0, 0, 0.03 + r.randf() * 0.1), Vector3(0.36 + k * 0.262, (ya + yb) * 0.5, (za + zb) * 0.5), AHSAP.darkened(0.05 + r.randf() * 0.25), Vector3(rad_to_deg(atan2(ya - yb, zb - za)), 0, 0)])
	for k in 3:      # rampanın kaymaz çıtaları
		var t := 0.24 + k * 0.28
		l.append([Vector3(0.78, 0.028, 0.045), Vector3(0.62, lerpf(ya, yb, t) + 0.034, lerpf(za, zb, t)), AHSAP.darkened(0.3), Vector3(rad_to_deg(atan2(ya - yb, zb - za)), 0, 0)])
	Mutfak.kalaslar(self, l)
	var rk := Mutfak.kati(self, Vector3(0.82, 0.05, zb - za), Vector3(0.62, (ya + yb) * 0.5, (za + zb) * 0.5))
	rk.rotation.x = atan2(ya - yb, zb - za)


## Yatay çıkrık: iki çatal direk, kütük tambur, iki uçta kol; halat x 0,62'den iner
func _cikrik_kur() -> void:
	var d: Array = []
	for s: float in [-1.0, 1.0]:
		var x := s * 1.44
		var y := _p(x, _zc).y
		d.append([Vector3(x, y - 0.25, _zc), Vector3(x, EK_Y - 0.10, _zc), 0.085, 0, AHSAP.darkened(0.05)])
		for t: float in [-1.0, 1.0]:      # çatalın iki kolu, payandalar
			d.append([Vector3(x, EK_Y - 0.17, _zc + t * 0.02), Vector3(x + 0.01, EK_Y + 0.13, _zc + t * 0.17), 0.045, 0, AHSAP])
			d.append([_p(x, _zc + t * 0.72, -0.12), Vector3(x, 0.86, _zc + t * 0.05), 0.048, 0, AHSAP.darkened(0.1)])
	Mutfak.direkler(self, d, AHSAP, 23)
	_cikrik = Node3D.new()
	_cikrik.name = "Cikrik"
	_cikrik.position = Vector3(0, EK_Y, _zc)
	add_child(_cikrik)
	var c: Array = [[Vector3(-1.78, 0, 0), Vector3(1.78, 0, 0), 0.10, 0, Color("8a6844")]]
	for s: float in [-1.0, 1.0]:
		var k := s      # kollar karşılıklı: biri yukarıdayken öteki aşağıda
		c.append([Vector3(s * 1.68, -k * 0.13, 0), Vector3(s * 1.68, k * (KOL_R + 0.05), 0), 0.034, 0, Color("9a7850")])
		c.append([Vector3(s * 1.63, k * KOL_R, 0), Vector3(s * 2.24, k * KOL_R, 0), 0.024, 0, Color("a8845a")])
	Mutfak.direkler(_cikrik, c, AHSAP, 29)
	var sar := Node3D.new()      # tambura sarılı halat (rope_wrap y ekseninde sarar)
	sar.rotation.z = PI * 0.5
	_cikrik.add_child(sar)
	Stage.rope_wrap(sar, Vector3(0, -0.60, 0), 0.115, 0.0, 0.42, 13.0, 0.026, HALAT)
	_halat = Props.cyl(self, 0.013, 1.0, Vector3.ZERO, HALAT, Vector3.ZERO, 7)
	_halat.name = "KuyuHalati"
	_halat.set_meta("no_bake", true)
	_kufe = Node3D.new()
	_kufe.name = "HalatKufesi"
	add_child(_kufe)
	Props.cyl(_kufe, 0.22, 0.26, Vector3.ZERO, Color("9a7a48"), Vector3.ZERO, 12, 0.27)
	var tm := MeshInstance3D.new()
	tm.mesh = Person._toprak_agi()
	tm.name = "Toprak"
	_kufe.add_child(tm)
	EsyaModel.yuk(_kufe, "earth")
	_kufe_top = _kufe.find_child("Toprak", true, false)
	for k in 3:      # askı ipleri
		var a := k * TAU / 3.0 + 0.4
		Stage.rope(_kufe, Vector3(cos(a) * 0.22, 0.10, sin(a) * 0.22), Vector3(0, 0.40, 0), 0.0, 0.009, HALAT, 2)
	_halat_ciz()


func _halat_ciz() -> void:
	var ust := Vector3(0.62, EK_Y, _zc + 0.125)
	var alt := Vector3(0.62, 0.04, _zc + 0.13)
	var kp := Vector3(0.62, _ky, _zc + 0.13)
	if _kufe.visible and _evre in ["al", "ver"]:
		kp = _kufe.position
	else:
		_kufe.position = kp
	if kp.y + 0.40 > alt.y:
		alt = kp + Vector3(0, 0.40, 0)
	var b := alt - ust
	var y := -b.normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	_halat.transform = Transform3D(Basis(x, y * maxf(b.length(), 0.01), x.cross(y)), (ust + alt) * 0.5)
	_m.set_shader_parameter("kufe", kp.y)
	if _kufe_top:
		_m.set_shader_parameter("dolu", 1.0 if _kufe_top.visible else 0.0)


## Hafriyat, saz çitler, dikme ve kalas yığını, aletler, boş küfeler
func _cevre() -> void:
	_yigin(_p(7.0, 0.3), Vector3(3.1, 1.6, 2.7), 31)
	_yigin(_p(-6.4, -1.9), Vector3(2.3, 0.95, 1.6), 44)
	_yigin(_p(2.05, -0.5), Vector3(0.8, 0.3, 0.6), 12)
	# küfeden dökülen toprak: taşıyanın yolu boyunca yumuşak kenarlı leke ve ufalanmış kesek
	var lk: Array = []
	for q: Vector3 in [Vector3(0.9, uz + 2.5, 0.75), Vector3(1.7, uz + 2.0, 0.55), Vector3(2.7, uz + 1.4, 0.85), Vector3(3.5, uz + 0.3, 0.6), Vector3(4.1, 2.5, 0.95), Vector3(-0.8, uz + 0.9, 0.5), Vector3(-1.9, 1.2, 0.55), Vector3(1.8, 1.5, 0.6)]:
		lk.append([_p(q.x, q.y), q.z])
		_kesek(_p(q.x, q.y), q.z * 0.6, int(26 * q.z), int(q.x * 10.0) + 40)
	preload("res://scripts/level/savas_alani.gd").lekeler(self, lk, Color("5f4c35").srgb_to_linear(), 9)
	Mutfak.kati(self, Vector3(4.2, 1.5, 3.7), _p(7.0, 0.3, 0.45))
	Mutfak.kati(self, Vector3(3.0, 0.9, 2.0), _p(-6.4, -1.9, 0.2))
	# saz çitler: işi surdan gizler
	var i := 0
	for q: Array in [[-3.55, -1.25, 9.0], [-1.25, -1.45, -2.0], [1.05, -1.4, 3.0], [3.35, -1.2, -8.0]]:
		var c := Siper.cit(self, _p(q[0], q[1]), 2.25, 1.72, 61 + i, true)
		c.rotation.y = deg_to_rad(q[2])
		Mutfak.kati(self, Vector3(2.2, 1.9, 0.2), _p(q[0], q[1], 0.85), q[2])
		i += 1
	# dikme yığını ve kalaslar (galerinin direkleri)
	var d: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for k in 9:
		var kat := 0 if k < 4 else (1 if k < 7 else 2)
		var sira: int = k - [0, 4, 7][kat]
		var z: float = 3.9 + (sira - (3 - kat) * 0.5) * 0.19
		var y := 0.085 + kat * 0.155
		var o := r.randf_range(-0.12, 0.12)
		d.append([_p(-5.9 + o, z, y), _p(-3.75 + o, z, y), 0.085, 0, Color("8a6844").darkened(r.randf() * 0.2)])
	# yontulan dikme: iki takozun üstünde
	for x: float in [-5.35, -4.05]:
		d.append([_p(x, 1.05, 0.13), _p(x, 1.75, 0.13), 0.13, 0, AHSAP.darkened(0.15)])
	d.append([_p(-6.0, 1.42, 0.345), _p(-3.5, 1.38, 0.345), 0.095, 0, Color("a8845a")])
	Mutfak.direkler(self, d, AHSAP, 41)
	Mutfak.kati(self, Vector3(2.4, 0.5, 0.95), _p(-4.8, 3.9, 0.24))
	Mutfak.kati(self, Vector3(2.5, 0.5, 0.5), _p(-4.75, 1.4, 0.22))
	var l: Array = []
	for k in 7:
		l.append([Vector3(2.3 - r.randf() * 0.2, 0.05, 0.22), _p(-4.9 + r.randf_range(-0.06, 0.06), 5.05 + (k % 3) * 0.235 + (k / 3) * 0.05, 0.03 + (k / 3) * 0.054), AHSAP.lightened(0.1).darkened(r.randf() * 0.3), Vector3(0, r.randf_range(-2.0, 2.0), 0)])
	Mutfak.kalaslar(self, l)
	# yonga: yontulan dikmenin altında
	var yn: Array = []
	for k in 26:
		yn.append([Vector3(r.randf_range(0.05, 0.13), 0.008, r.randf_range(0.02, 0.045)), _p(-4.75 + r.randfn(0.0, 0.5), 1.75 + r.randfn(0.0, 0.28), 0.012), Color("d0ad78").darkened(r.randf() * 0.25), Vector3(r.randf_range(-12, 12), r.randf() * 360.0, 0)])
	Mutfak.kalaslar(self, yn)
	# boş küfeler, aletler, su
	var sx: Array = []
	for q: Array in [[3.55, 5.35, 0.0, 0.0], [4.15, 5.6, 0.0, 50.0], [3.8, 5.95, 0.0, 110.0]]:
		sx.append(Transform3D(Basis(Vector3.UP, deg_to_rad(q[3])) * Basis.from_scale(Vector3(0.54, 0.46, 0.54)), _p(q[0], q[1], q[2])))
	for q: Transform3D in sx:
		Mutfak.esya(self, "esya_sepet", q.origin, Vector3(0.54, 0.46, 0.54), rad_to_deg(q.basis.get_euler().y))
	Mutfak.toprak_kufe(self, _p(4.45, 3.3), Vector3(0.54, 0.46, 0.54), 15.0, Color("6a543a"), 21)
	preload("res://scripts/level/tahta_kurek.gd").dayali(self, _p(-3.36, 3.85), 90.0, -41.0)      # kütük yığınına yaslı
	GModel.koy(self, "lagim_su_kovasi", _p(-1.95, uz + 0.28), 40.0, {"uyum": "boy", "boy": 0.42, "kat": "ahsap"})
	Stage.rope_coil(self, _p(-2.45, uz - 0.35, 0.02), 0.27, 4.0, 0.026, HALAT)


## Yere saçılmış ufak kesekler: merkez çevresinde sık, kenarda seyrek
func _kesek(m: Vector3, r: float, adet: int, tohum: int) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var xf: Array = []
	var rk: Array = []
	for i in adet:
		var q := _p(m.x + rn.randfn(0.0, r * 0.7), m.z + rn.randfn(0.0, r * 0.7))
		var b := rn.randf_range(0.010, 0.026) * (1.7 if rn.randf() < 0.1 else 1.0)
		xf.append(Transform3D(Basis.from_euler(Vector3(rn.randf() * 0.7, rn.randf() * TAU, rn.randf() * 0.7)) * Basis.from_scale(Vector3(b * rn.randf_range(1.0, 1.5), b * 0.7, b)), q + Vector3(0, b * 0.25, 0)))
		rk.append(Color("5c4a33").lightened(rn.randf() * 0.12).darkened(rn.randf() * 0.25))
	Scenery.scatter(self, Moloz.taslar()[2], xf, rk, Moloz.tas_mat()).set_meta("no_walk", true)


## Kürekle atılmış toprak (chapter9._hafriyat ile aynı yol): şev açısıyla iner, eteği düzensiz, kesekler dibe yuvarlanmış
func _yigin(pos: Vector3, boy: Vector3, tohum: int) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 0.55
	var renk := Color("6e593d")
	var yuk := func(x: float, z: float) -> float:
		var a := atan2(z, x)
		var etek := 0.86 + 0.24 * nz.get_noise_2d(cos(a) * 2.2 + 7.0, sin(a) * 2.2)
		var u := Vector2(x, z).length() / etek
		var h := pow(maxf(0.0, 1.0 - u), 1.12) * (1.0 - 0.18 * exp(-u * u * 40.0))
		h += (nz.get_noise_2d(x * 5.0, z * 5.0) * 0.09 + nz.get_noise_2d(x * 15.0 + 40.0, z * 15.0) * 0.045) * smoothstep(1.05, 0.6, u)
		return h * boy.y - 0.05 * smoothstep(0.8, 1.05, u) - 0.03
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 34
	for j in N + 1:
		for i in N + 1:
			var x := (float(i) / N * 2.0 - 1.0) * 1.12
			var z := (float(j) / N * 2.0 - 1.0) * 1.12
			var y: float = yuk.call(x, z)
			var nem := nz.get_noise_2d(x * 9.0, z * 9.0 + 20.0)
			st.set_color(renk.lightened(maxf(0.0, nem) * 0.28).darkened(maxf(0.0, -nem) * 0.35 + 0.12 * smoothstep(0.35, 0.0, y / boy.y)))
			var yy := _p(pos.x + x * boy.x, pos.z + z * boy.z).y - pos.y
			st.add_vertex(Vector3(x * boy.x, y + yy, z * boy.z))
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			for t: int in [a, a + 1, a + N + 2, a, a + N + 2, a + N + 1]:
				st.add_index(t)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Hafriyat"
	mi.mesh = st.commit()
	mi.material_override = Moloz.toprak_mat(renk)
	mi.position = pos
	mi.set_meta("no_walk", true)
	add_child(mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	for t in 2:      # iki ayrı kesek ağı; irileri dipte
		var xf: Array = []
		var rk: Array = []
		for i in int(34 * boy.x):
			var a := rng.randf() * TAU
			var u := lerpf(0.2, 1.12, pow(rng.randf(), 0.6))
			var b := rng.randf_range(0.018, 0.045) * (1.0 + 0.8 * u * u) * (1.6 if rng.randf() < 0.08 else 1.0)
			var q := Vector3(cos(a) * u, 0, sin(a) * u)
			var h := maxf(yuk.call(q.x, q.z), -0.01) + b * 0.1
			var g := _p(pos.x + q.x * boy.x, pos.z + q.z * boy.z)
			xf.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)) * Basis.from_scale(Vector3(b * rng.randf_range(0.9, 1.4), b * rng.randf_range(0.6, 0.9), b)), g + Vector3(0, h, 0)))
			rk.append(Color("5c4a33").lightened(rng.randf() * 0.15).darkened(rng.randf() * 0.3))
		Scenery.scatter(self, Moloz.taslar()[t * 2], xf, rk, Moloz.tas_mat()).set_meta("no_walk", true)


# ---------------------------------------------------------------- çalışanlar

func _isci(tip: String, renk: Color, basl: String, p: Vector3, yaw: float) -> Person:
	var k := Person.new({"coat": renk, "pants": Color("3a3028"), "hat": basl, "mustache": true, "skin": Color("c98f68")})
	k.set_meta("no_talk", true)
	k.set_meta("gderi_tip", tip)
	k.position = p
	k.rotation.y = deg_to_rad(yaw)
	add_child(k)
	return k


func _kisiler() -> void:
	# iki kişi çıkrığın kollarında (biri öne, öteki arkaya bakar)
	for s: float in [-1.0, 1.0]:
		var k := _isci("osm_azap" if s < 0.0 else "osm_isci", Color("7a4a34") if s < 0.0 else Color("6a5a44"), "azap" if s < 0.0 else "turban",
				_p(s * 1.98, _zc - s * 0.60), 180.0 if s < 0.0 else 0.0)
		k.set_meta("elbos", true)
		_kollar.append(k)
		Stage.grip_hold(k, _cikrik, [Vector3(s * 1.82, s * KOL_R, 0), Vector3(s * 2.14, s * KOL_R, 0)], -1.0, 0.12, {"eksen": Vector3.RIGHT, "r": 0.024})
	# küfeyi alıp yığına taşıyan
	_tasiyan = _isci("osm_isci", Color("4a5a3a"), "turban", Vector3(0.62, 0.39, uz - 0.28), 180.0)
	_tasiyan.set_meta("climber", true)      # döşemede ve rampada: yüksekliğini _yuru verir (yoksa zemine indirilir)
	# dikme yontan
	var y := _isci("osm_isci", Color("6b5a3c"), "turban", _p(-4.72, 2.02), 180.0)
	y.set_activity("chop")
	y.give_tool("axe")
	y.is_hedefi(to_global(_p(-4.72, 1.42, 0.44)))
	# nöbetçi: ağza ordugâh yanından gelen yolun başında
	var n := _isci("osm_asker", Color("8a2b22"), "bork", _p(-2.95, uz + 3.1), 8.0)
	n.equip("spear")


## Taşıyanın yolu: döşeme → rampa → yığının dibi
func _rota(don: bool) -> Array:
	var y: Array = [Vector3(0.62, 0.39, uz - 0.28), Vector3(0.62, 0.39, uz + 0.12), _p(0.62, uz + 1.85), _p(2.5, uz + 1.75), _p(4.0, 2.35)]
	if don:
		y.reverse()
	return y


func _yuru(delta: float) -> bool:      # true: vardı
	if _yol_i >= _yol.size():
		return true
	var h: Vector3 = _yol[_yol_i]
	var d := h - _tasiyan.position
	var du := Vector3(d.x, 0, d.z)
	var cam := get_viewport().get_camera_3d()
	if cam:      # oyuncu önündeyse bekler
		var c := to_local(cam.global_position) - _tasiyan.position
		c.y = 0.0
		if c.length() < 1.15 and c.dot(du) > 0.0:
			return false
	if du.length() > 0.02:
		_tasiyan.rotation.y = lerp_angle(_tasiyan.rotation.y, atan2(du.x, du.z), minf(1.0, delta * 6.0))
		if absf(angle_difference(_tasiyan.rotation.y, atan2(du.x, du.z))) > 1.1:      # önce döner
			return false
	_tasiyan.position = _tasiyan.position.move_toward(h, delta * 1.05)
	if _tasiyan.position.distance_to(h) < 0.03:
		_yol_i += 1
	return _yol_i >= _yol.size()


func _don(yaw: float, delta: float) -> bool:
	_tasiyan.rotation.y = lerp_angle(_tasiyan.rotation.y, yaw, minf(1.0, delta * 6.0))
	return absf(angle_difference(_tasiyan.rotation.y, yaw)) < 0.04


func _cevir(dy: float) -> void:
	_ky += dy
	_cikrik.rotation.x -= dy / 0.128      # halat tamburun arkasından iner


func _gec(e: String) -> void:
	_evre = e
	_t = 0.0


func _process(delta: float) -> void:
	if not calis or _cikrik == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(global_position) > 90.0:      # görülmeyen uzaklıkta iş durur
		return
	delta = minf(delta, 0.05)
	_t += delta
	var el := Vector3(0.62, 0.39 + 1.02, uz - 0.28 - 0.52)      # taşıyanın kucağındaki yükün yeri
	match _evre:
		"asagi":
			_cevir(-minf(0.62 * smoothstep(0.0, 1.0, _t), 0.62) * delta)
			_gicir(delta, 1.1)
			if _ky < -DIP + 0.35:
				_gec("dolar")
		"dolar":
			if _t > 4.0:
				if _kufe_top:
					_kufe_top.visible = true
				_gec("yukari")
		"yukari":
			_cevir(minf(0.40 * smoothstep(0.0, 1.2, _t), maxf(0.12, (KUFE_UST - _ky) * 1.6)) * delta)
			_gicir(delta, 0.8)
			if _ky >= KUFE_UST:
				_gec("al" if _tasiyan else "bekle")
				if _tasiyan:
					Stage.grip_hold(_tasiyan, _kufe, [Vector3(-0.25, 0.02, 0), Vector3(0.25, 0.02, 0)], 1.35, 0.2)
		"bekle":
			if _t > 5.0:
				if _kufe_top:
					_kufe_top.visible = false
				_gec("asagi")
		"al":
			_kufe.position = Vector3(0.62, _ky, _zc + 0.13).lerp(el, smoothstep(0.25, 1.35, _t))
			if _t >= 1.4:
				_kufe.visible = false
				_tasiyan.carry("earth")
				_yuk = _tasiyan._carried
				_yol = _rota(false)
				_yol_i = 1
				_gec("gider")
		"gider":
			if _yuru(delta) and _don(atan2(3.0, -2.05), delta):
				_gec("doker")
		"doker":
			var k := smoothstep(0.1, 0.7, _t) * (1.0 - smoothstep(1.2, 1.7, _t))
			if is_instance_valid(_yuk):
				_yuk.rotation.x = k * 1.75
				var tp := _yuk.find_child("Toprak", true, false) as Node3D
				if tp and tp.visible and _t > 0.55:
					tp.visible = false
					Vfx.dust(self, _tasiyan.position + _tasiyan.basis * Vector3(0, 0.45, 0.8), 0.35)
			if _t > 1.8:
				_yol = _rota(true)
				_yol_i = 1
				_gec("doner")
		"doner":
			if _yuru(delta) and _don(PI, delta):
				var b := _tasiyan.drop_carry()
				if b:
					b.queue_free()
				_kufe.position = el
				_kufe.visible = true
				if _kufe_top:
					_kufe_top.visible = false
				Stage.grip_hold(_tasiyan, _kufe, [Vector3(-0.25, 0.02, 0), Vector3(0.25, 0.02, 0)], 1.0, 0.2)
				_gec("ver")
		"ver":
			_kufe.position = el.lerp(Vector3(0.62, _ky, _zc + 0.13), smoothstep(0.0, 1.0, _t))
			if _t >= 1.1:
				_gec("asagi")
	_halat_ciz()


func _gicir(delta: float, perde: float) -> void:
	_ses -= delta
	if _ses <= 0.0 and not GameState.autotest:
		_ses = randf_range(1.6, 2.6)
		Audio.sfx_at("cark", _cikrik, -9.0, lerpf(1.0, perde * randf_range(0.9, 1.1), 0.35))


const KOD := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D doku : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float en = 1.1;
uniform float uz = 3.0;
uniform float dip = 6.3;
uniform float gun = 1.0;
uniform float mesale = 0.0;
uniform float kufe = -3.0;
uniform float dolu = 0.0;
uniform vec2 ip = vec2(0.62, 1.88);
varying vec3 v_p;
varying vec3 v_c;

float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void vertex() {
	v_p = VERTEX;
	v_c = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

// dik silindir: c (x, z), r, y0..y1; dönen: t (yoksa 1e9)
float silindir(vec3 o, vec3 d, vec2 c, float r, float y0, float y1) {
	vec2 p = o.xz - c;
	float a = dot(d.xz, d.xz);
	float b = dot(p, d.xz);
	float k = dot(p, p) - r * r;
	float s = b * b - a * k;
	if (s < 0.0 || a < 1e-6) return 1e9;
	float t = (-b - sqrt(s)) / a;
	float y = o.y + d.y * t;
	return (t > 0.0 && y > y0 && y < y1) ? t : 1e9;
}

// toprak: üç ölçekli doku (level/lagim_model.gd ile aynı desen)
vec3 toprak(vec2 uv) {
	vec4 a = texture(doku, uv * 0.42);
	vec4 b = texture(doku, uv * 0.13 + vec2(0.31, 0.17));
	float ton = clamp((a.r - 0.5) * 1.5 + 0.5 + (b.r - 0.5) * 0.9, 0.0, 1.0);
	return mix(vec3(0.085, 0.056, 0.034), vec3(0.30, 0.215, 0.135), ton) * mix(0.5, 1.05, a.b);
}

vec3 agac(vec2 uv, float n) {
	float g = texture(doku, vec2(uv.x * 0.16 + n * 0.37, uv.y * 1.9)).r;
	return mix(vec3(0.100, 0.073, 0.050), vec3(0.275, 0.212, 0.152), clamp(g * 1.2 - 0.1, 0.0, 1.0)) * (0.8 + 0.35 * h1(n));
}

void fragment() {
	vec3 o = v_p;
	vec3 d = normalize(v_p - v_c);
	if (d.y > -0.02) { d.y = -0.02; d = normalize(d); }
	float z0 = 0.1;
	float z1 = uz - 0.1;
	float tx = ((d.x > 0.0 ? en : -en) - o.x) / (abs(d.x) < 1e-5 ? 1e-5 : d.x);
	float tz = ((d.z > 0.0 ? z1 : z0) - o.z) / (abs(d.z) < 1e-5 ? 1e-5 : d.z);
	float ty = (-dip - o.y) / d.y;
	float t = min(min(tx, tz), ty);
	vec3 p = o + d * t;
	float der = -p.y;
	vec3 c;
	float yon = 1.0;                              // duvarın göğe ve güneşe göre payı
	if (t == ty) {
		c = toprak(p.xz * 1.3) * 0.9;
	} else {
		bool yan = t == tx;
		float u = yan ? p.z : p.x;
		float uc = yan ? min(p.z - z0, z1 - p.z) : en - abs(p.x);
		c = toprak(vec2(u, p.y));
		yon = yan ? (d.x > 0.0 ? 1.12 : 0.78) : (d.z > 0.0 ? 1.0 : 0.72);
		// ilk 1,5 m yatay kaplama tahtası
		float bn = floor(der / 0.215);
		float bf = fract(der / 0.215);
		if (der < 1.5) {
			c = agac(vec2(u, der), bn + (yan ? 7.0 : 0.0) + (d.x > 0.0 ? 3.0 : 0.0));
			c *= smoothstep(0.0, 0.07, bf) * smoothstep(1.0, 0.95, bf);
		}
		// metrede bir çember
		float ck = mod(der + 0.02, 0.92);
		if (ck < 0.15) {
			c = agac(vec2(u, ck), floor(der / 0.92) + 20.0) * 1.12 * (0.7 + 0.5 * smoothstep(0.15, 0.0, ck));
		} else {
			c *= mix(0.45, 1.0, smoothstep(0.15, 0.34, ck));      // çemberin gölgesi
		}
		// köşe dikmesi
		if (uc < 0.15) {
			float q = uc / 0.15;
			c = agac(vec2(der, uc), 40.0 + (d.x > 0.0 ? 1.0 : 0.0)) * (0.45 + 0.75 * sqrt(max(0.0, 1.0 - (q * 2.0 - 1.0) * (q * 2.0 - 1.0))));
		} else {
			c *= mix(0.55, 1.0, smoothstep(0.15, 0.42, uc));
		}
	}
	// merdiven: arka duvara yaslı düzlem
	float b = 0.0286;
	float tm = (uz - 0.302 + b * o.y - o.z) / (d.z - b * d.y);
	if (tm > 0.0 && tm < t) {
		vec3 q = o + d * tm;
		float ry = min(abs(q.x + 0.92), abs(q.x + 0.46));
		float rf = fract((-q.y + 0.17) / 0.34) * 0.34;
		float bas = min(rf, 0.34 - rf);
		if (ry < 0.032 && q.y > -dip) {
			c = agac(vec2(q.y, q.x), 60.0) * 1.35 * (0.45 + 0.7 * sqrt(1.0 - ry * ry / 0.00103));
			t = tm; der = -q.y; p = q; yon = 1.0;
		} else if (bas < 0.018 && q.x > -0.96 && q.x < -0.42 && q.y > -dip) {
			c = agac(vec2(q.x, q.y), 61.0 + floor(q.y / 0.34)) * 1.35 * (0.45 + 0.7 * sqrt(1.0 - bas * bas / 0.000325));
			t = tm; der = -q.y; p = q; yon = 1.0;
		} else if (q.x > -1.02 && q.x < -0.36 && t == tz) {
			c *= 0.72;                                     // merdivenin gölgesi
		}
	}
	// halat ve küfe
	float ti = silindir(o, d, ip, 0.0135, kufe + 0.10, 0.2);
	if (ti < t) {
		t = ti; p = o + d * ti; der = -p.y; yon = 1.0;
		c = vec3(0.42, 0.33, 0.19) * (0.7 + 0.3 * sin(p.y * 210.0));
	}
	float tk = silindir(o, d, ip, 0.25, kufe - 0.14, kufe + 0.13);
	float tu = (kufe + 0.13 - o.y) / d.y;
	vec3 pu = o + d * tu;
	float ru = length(pu.xz - ip);
	if (tu > 0.0 && tu < t && ru < 0.25) {
		t = tu; p = pu; der = -p.y; yon = 1.0;
		c = ru > 0.225 ? vec3(0.34, 0.24, 0.12) : (dolu > 0.5 ? toprak(p.xz * 2.4) * 1.15 : vec3(0.10, 0.07, 0.04));
	} else if (tk < t) {
		t = tk; p = o + d * tk; der = -p.y; yon = 0.8;
		float a = atan(p.z - ip.y, p.x - ip.x);
		c = vec3(0.36, 0.25, 0.13) * (0.62 + 0.38 * sin(a * 26.0 + step(0.5, fract(p.y * 11.0)) * 3.14)) * (0.75 + 0.25 * sin(p.y * 138.0));
	}
	// ışık: gün yukarıdan iner; dipte lağımcının kandili
	float gk = exp(-max(der, 0.0) * 0.50) * yon * gun;
	vec3 l = vec3(1.0, 0.97, 0.90) * gk * 1.35 + vec3(0.55, 0.68, 0.85) * gun * 0.05;
	l += vec3(1.0, 0.50, 0.21) * mesale * 0.75 * exp(-max(der, 0.0) * 0.85) * (yon > 1.05 ? 1.3 : 0.55);      // ağzın yanındaki meşale
	vec3 kp = vec3(-0.15, -dip + 0.75, 0.35);
	float kd = dot(p - kp, p - kp);
	l += vec3(1.0, 0.52, 0.20) * 1.9 / (0.35 + kd * 1.1);
	ALBEDO = c * l;
}
"""

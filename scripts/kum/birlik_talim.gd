extends Node
## TÜFEK TALİMİ: bir kişinin tüfekle bütün işi (bekle, hazır ol, nişan, ateş, tutukluk, su boşaltma, doldurma).
##   const Talim := preload("res://scripts/kum/birlik_talim.gd")
##   var t := Talim.tak(kisi, "fr_tufek", {"tohum": 3}); t.yap("hazir"); t.yap("nisan"); t.ates("ates" | "ciliz" | "cit")
## Tüfek kişinin çocuğudur; elleri GDeri ("tufek" metası: dipçik, kabza, ön kundak) ya da bebekte Rig.reach kavratır.
## Pozlar aşağıdaki POZ tablosunda: yeni duruş eklemek bir satırdır. Kişi atıcının ANATOMİK sağ omzundan atar.

const Veri := preload("res://scripts/kum/birlik_veri.gd")

## Yerel ölçüler: omzu 1,36 m'de olan kişi için. dip: dipçiğin yeri (x: tüfeğin durduğu yana, y: yukarı, z: öne), yon: namlu,
## kabza/on: ellerin tüfek boyundaki yeri (oran; 0 dipçik, 1 ağız), govde/bas: dönüş (tüfek yanına +), egil: öne eğilme,
## yat: başın tüfeğe yatması (yanak kundakta) · bak: başın öne eğikliği, bacak: [öndeki, arkadaki], omuz: 1 → dipçik modelin omzuna dayanır
const POZ := {
	"capraz":  {"dip": Vector3(0.27, 0.74, 0.17), "yon": Vector3(-0.50, 0.85, 0.13), "kabza": 0.25, "on": 0.50, "govde": 0.0, "bas": 0.0, "egil": 0.0, "bak": 0.0, "bacak": Vector2(0.04, -0.04), "omuz": 0.0},
	"dayali":  {"dip": Vector3(0.17, 0.03, 0.29), "yon": Vector3(-0.05, 0.99, 0.04), "kabza": 0.66, "on": 0.77, "govde": 0.0, "bas": 0.0, "egil": 0.03, "bak": 0.0, "bacak": Vector2(0.09, -0.05), "omuz": 0.0},
	# Otururken ya da çömelmişken: dipçik iki ayağın arasında yerde, alt el kucakta, üst el çenenin altında; dirsekler gövdeye yakın ("dayali" ayakta içindir)
	"kucak":   {"dip": Vector3(0.03, 0.03, 0.44), "yon": Vector3(0.10, 0.975, -0.20), "kabza": 0.44, "on": 0.59, "govde": 0.0, "bas": 0.0, "egil": 0.06, "bak": 0.05, "bacak": Vector2(0.09, -0.05), "omuz": 0.0},
	"hazir":   {"dip": Vector3(0.11, 0.80, 0.23), "yon": Vector3(-0.03, 0.99, 0.08), "kabza": 0.24, "on": 0.42, "govde": 0.15, "bas": -0.12, "egil": 0.0, "bak": 0.0, "bacak": Vector2(-0.06, 0.08), "omuz": 0.0},
	"nisan":   {"dip": Vector3(0.18, 1.34, 0.10), "yon": Vector3(0.0, 0.0, 1.0), "kabza": 0.24, "on": 0.55, "govde": 0.62, "bas": -0.58, "egil": 0.05, "bak": 0.13, "bacak": Vector2(-0.16, 0.2), "omuz": 1.0, "yat": 0.2},
	# Tutukluk: tüfek göğüs hizasında çapraz, göz çakmakta · bosalt: aynı hizada namlu hafif aşağı, silkelenir · ufle: çakmak ağza kalkar. Namlu yere çevrilmez; kabzadaki el gövdenin 0,30 m önünde (kaputa girmesin)
	"bak":     {"dip": Vector3(0.28, 1.02, 0.07), "yon": Vector3(-0.60, 0.26, 0.76), "kabza": 0.25, "on": 0.52, "govde": 0.12, "bas": 0.1, "egil": 0.08, "bak": 0.42, "bacak": Vector2(-0.05, 0.07), "omuz": 0.0},
	"bosalt":  {"dip": Vector3(0.28, 1.24, 0.10), "yon": Vector3(-0.74, -0.16, 0.65), "kabza": 0.24, "on": 0.50, "govde": 0.1, "bas": 0.05, "egil": 0.10, "bak": 0.34, "bacak": Vector2(-0.08, 0.1), "omuz": 0.0},
	"ufle":    {"dip": Vector3(0.27, 1.33, 0.05), "yon": Vector3(-0.68, 0.14, 0.72), "kabza": 0.24, "on": 0.50, "govde": 0.05, "bas": 0.05, "egil": 0.10, "bak": 0.24, "bacak": Vector2(-0.05, 0.08), "omuz": 0.0},
	"sungu":   {"dip": Vector3(0.20, 1.02, -0.10), "yon": Vector3(-0.10, 0.16, 0.98), "kabza": 0.25, "on": 0.54, "govde": 0.5, "bas": -0.45, "egil": 0.1, "bak": 0.0, "bacak": Vector2(-0.34, 0.3), "omuz": 0.0},
	"sungu_geri": {"dip": Vector3(0.24, 1.05, -0.27), "yon": Vector3(-0.08, 0.10, 0.99), "kabza": 0.25, "on": 0.52, "govde": 0.72, "bas": -0.65, "egil": 0.04, "bak": 0.0, "bacak": Vector2(-0.26, 0.24), "omuz": 0.0},
	"sungu_it": {"dip": Vector3(0.12, 1.20, 0.22), "yon": Vector3(-0.04, 0.05, 1.0), "kabza": 0.25, "on": 0.50, "govde": 0.12, "bas": -0.1, "egil": 0.24, "bak": -0.1, "bacak": Vector2(-0.52, 0.42), "omuz": 0.0},
	"doldur":  {"dip": Vector3(-0.04, 0.03, 0.33), "yon": Vector3(0.05, 0.985, 0.10), "kabza": 1.04, "on": 0.70, "govde": 0.05, "bas": 0.0, "egil": 0.07, "bak": 0.2, "bacak": Vector2(0.07, -0.05), "omuz": 0.0},
}
## Kişiden kişiye fark (tohumdan; en çok): gövde, baş, eğilme (rad), dipçiğin yeri (m), namlunun yönü. Safta herkes aynı kalıptan çıkmasın
const HUY := {"govde": 0.087, "bas": 0.08, "egil": 0.035, "bak": 0.05, "dip": Vector3(0.02, 0.035, 0.02), "yon": Vector3(0.05, 0.05, 0.0), "bacak": Vector2(0.05, 0.05)}
const YAN := -1.0                 # tüfeğin durduğu yan: kişinin anatomik sağı -X
const OMUZ_Y := 1.36
const TEPME := 0.075              # tepme (m)
const UC_PAY := 0.14              # namlunun ya da süngünün ucu yerden en az bu kadar yukarıda (m)
const SUNGU_BOY := 0.45           # süngünün namludan taşan boyu (m)

signal atti(sonuc: String, agiz: Vector3, yon: Vector3)

var kisi: Node3D
var silah: Node3D
var tanim := {}
var bekleme := "capraz"           # "tut" denince alınan duruş (kişiden kişiye)
var faz := ""
var hedef := Vector3.INF          # nişan alınan nokta (dünya); yoksa dümdüz ileri
var izle := 0.0                   # 0..1: omuzda değilken de (süngü) namlu hedefe döner
var bakis := Vector3.INF          # başın baktığı nokta (dünya); yoksa işine bakar
var doldurma := 0.0               # 0..1: doldurmanın neresinde
var sure_doldur := 7.0
var _rng := RandomNumberGenerator.new()
var _huy := {}
var _an := {}                     # şimdiki poz
var _ilk := {}
var _son := {}
var _t := 0.0
var _sure := 0.4
var _saat := 0.0
var _tep := 0.0                   # tepme 1 → 0
var _salla := 0.0                 # su boşaltırken sallama
var _boy := 0.0                   # tüfeğin boyu (m, dünya)
var _dip := 0.0                   # dipçiğin tüfek düğümündeki z'si
var _agiz := Vector3.ZERO
var _olc := 1.0
var _harbi: Node3D
var _harbi_yuva := Vector3.INF     # modelin kendi harbisi: kundaktaki yeri (işi yokken orada durur)
var _kilitli := false
var sungulu := false               # süngü takılı (silah verisinde "sungu" modeli varsa)
var yuruyor := false              # gövdeyi ve bacakları Rig yürütür; talim yalnız tüfeği, kolları ve başı tutar


static func tak(p_kisi: Node3D, silah_adi: String, ayar := {}) -> Node:
	var t := new()
	t.name = "Talim"
	t.kisi = p_kisi
	t._rng.seed = int(ayar.get("tohum", 1))
	t.bekleme = str(ayar.get("bekleme", "dayali" if t._rng.randf() < 0.4 else "capraz"))
	t.sure_doldur = float(ayar.get("doldur_sn", 7.0))
	t._saat = t._rng.randf() * 40.0
	t.sungulu = bool(ayar.get("sungu", false))
	if bool(ayar.get("huy", true)):
		for k: String in HUY:
			var m: Variant = HUY[k]
			if m is Vector3:
				t._huy[k] = Vector3(t._rng.randf_range(-m.x, m.x), t._rng.randf_range(-m.y, m.y), t._rng.randf_range(-m.z, m.z))
			elif m is Vector2:
				t._huy[k] = Vector2(t._rng.randf_range(-m.x, m.x), t._rng.randf_range(-m.y, m.y))
			else:
				t._huy[k] = t._rng.randf_range(-float(m), float(m))
	t._silah_kur(silah_adi)
	p_kisi.add_child(t)
	return t


func _silah_kur(ad: String) -> void:
	tanim = Veri.silah(ad)
	silah = Node3D.new()
	silah.name = "Handgun"
	kisi.add_child(silah)
	silah.position = Vector3(YAN * 0.15, 1.36, 0.0)
	var model := str(tanim.get("model", ""))
	if model != "" and EsyaModel.var_mi(model):
		_boy = float(tanim.get("boy", 1.5))
		var kl: Array = tanim.get("kalin", [0.055, 0.16])
		var ek: Dictionary = tanim.get("eksen", {})
		var o := {"y": str(ek.get("y", "merkez")), "kutu": AABB(Vector3(-float(kl[0]) * 0.5, -float(kl[1]) * 0.5, 0.0), Vector3(float(kl[0]), float(kl[1]), _boy))}
		if ek.has("e"):
			o["e"] = [_v3(ek["e"][0]), _v3(ek["e"][1])]
		if ek.has("k"):
			o["k"] = _v3(ek["k"])
		Props.cyl(silah, 0.01, _boy, Vector3(0, 0, _boy * 0.5), Color("3a3a40"), Vector3(90, 0, 0), 6, 0.0)      # modelin oturacağı eksen (degistir siler)
		if bool(tanim.get("gercek", false)):
			o["e"] = [Vector3.RIGHT, Vector3.UP]      # eksen verilir: model kendi duruşunda kalır (verilmezse en uzun eksene çevriliyor, ters geliyordu)
		var gm := EsyaModel.degistir(silah, model, o)
		if gm != null and bool(tanim.get("gercek", false)):
			gm.transform = Transform3D.IDENTITY      # model gerçek metrede ve kökeni dipçikte: olduğu gibi durur
		var sg := str(tanim.get("sungu", ""))
		if sungulu and sg != "" and EsyaModel.var_mi(sg):
			var sn := Node3D.new()
			sn.name = "Sungu"
			silah.add_child(sn)
			Props.cyl(sn, 0.01, 0.4, Vector3(0, 0, _boy + 0.2), Color("8c8f96"), Vector3(90, 0, 0), 6, 0.0)
			var sm := EsyaModel.degistir(sn, sg, {"e": [Vector3.RIGHT, Vector3.UP]})
			if sm != null:
				sm.transform = Transform3D.IDENTITY
	else:
		if model != "":
			Veri.uyar("silah modeli bekleniyor: %s yerine %s" % [model, tanim.get("yedek", "")])
			_olc = float(tanim.get("yedek_olcek", 1.0))
			tanim = Veri.silah(str(tanim.get("yedek", "fitilli_tufek"))).merged({"fitil": tanim.get("fitil", false), "harbi": float(tanim.get("harbi", 1.0)) / _olc}, true)
		Blades.tufek(silah, 0.0)
		silah.scale = Vector3.ONE * _olc
		_boy = float(tanim.get("boy", 1.15)) * _olc
		if not bool(tanim.get("fitil", true)) and silah.has_node("Fitil"):
			(silah.get_node("Fitil") as Node3D).visible = false
	_agiz = Vector3(0, float(tanim.get("agiz_y", 0.03)), float(tanim.get("agiz", 1.15)))
	silah.set_meta("tufek", [0.0, _tutus(0.24), _tutus(0.55)])
	silah.set_meta("tufek_x", YAN * 0.15)
	# Harbi: yalnız doldururken namludan çıkar
	_harbi = silah.find_child("Harbi", true, false) as Node3D
	if _harbi != null:
		_harbi_yuva = _harbi.position
	if _harbi == null:
		_harbi = Node3D.new()
		_harbi.name = "Harbi"
		silah.add_child(_harbi)
		var hb := float(tanim.get("harbi", 0.8))
		Props.cyl(_harbi, 0.0045, hb, Vector3(0, 0, -hb * 0.5), Color("8c8f96"), Vector3(90, 0, 0), 8, 0.0)
	_harbi.visible = _harbi_yuva != Vector3.INF


static func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _ready() -> void:
	kisi.set_meta("no_yield", true)
	kisi.set_meta("armed", true)
	_kilit(true)
	yap("tut", 0.0)


func _exit_tree() -> void:
	_kilit(false)


## Kollar ve gövde talimde: Rig dokunmaz
func _kilit(ac: bool) -> void:
	var r: Rig = kisi.get("rig")
	if r != null and ac != _kilitli:
		_kilitli = ac
		r.lock = maxi(0, r.lock + (1 if ac else -1))


## Yürüyecek ya da çömelecek: gövde ve bacaklar Rig'e geçer, talim yalnız tüfeği, kolları ve başı tutar. false: geri alır
func yuru(ac: bool) -> void:
	yuruyor = ac
	_kilit(not ac)


## Duruşa geç: "tut" | "hazir" | "nisan" | "bak" | "bosalt" | "ufle" | "doldur" (ya da POZ'daki ad). sn: geçiş süresi
func yap(ad: String, sn := 0.45) -> void:
	faz = ad
	_ilk = _an.duplicate()
	_son = (POZ.get(bekleme if ad == "tut" else ad, POZ["capraz"]) as Dictionary).duplicate()
	_son["yat"] = float(_son.get("yat", 0.0))
	if ad != "doldur":      # doldururken el ağızda: ölçüsü şaşmaz
		for k: String in _huy:
			if not (k == "dip" and (_son["dip"] as Vector3).y < 0.3):      # yere dayalı dipçik yerde kalır
				_son[k] += _huy[k]
	_t = 0.0
	_sure = maxf(sn, 0.001)
	if ad == "doldur":
		doldurma = 0.0
	if _ilk.is_empty():
		_an = _son.duplicate()
		_ilk = _an.duplicate()


## Tetik. sonuc: "ates" (tam), "ciliz" (ıslak barut), "cit" (ateş almadı)
func ates(sonuc := "ates") -> void:
	_tep = {"ates": 1.0, "ciliz": 0.3, "cit": 0.1}.get(sonuc, 1.0)
	atti.emit(sonuc, agiz(), yon())


func agiz() -> Vector3:
	return silah.global_transform * _agiz


func yon() -> Vector3:
	return silah.global_basis.z.normalized()


## Tüfeğin en ileri ucu: namlu ya da süngü (dünya)
func uc() -> Vector3:
	return silah.global_position + yon() * _uzunluk()


func _uzunluk() -> float:
	return _boy + (SUNGU_BOY if sungulu and silah.has_node("Sungu") else 0.0)


## Falya / çakmak tavası (parlamanın yeri)
func tava() -> Vector3:
	return silah.global_transform * Vector3(0, 0.04, float(tanim.get("tava", 0.3 * _boy / _olc)))


func sallan(sn: float) -> void:
	_salla = sn


func _process(delta: float) -> void:
	if kisi == null or not is_instance_valid(silah) or not kisi.is_inside_tree():
		return
	_saat += delta
	_t = minf(_t + delta, _sure)
	var k := smoothstep(0.0, 1.0, _t / _sure)
	for a: String in _son:
		_an[a] = lerp(_ilk.get(a, _son[a]), _son[a], k)
	_tep = move_toward(_tep, 0.0, delta * (9.0 if _tep > 0.55 else 2.4))
	_salla = maxf(0.0, _salla - delta)
	if faz == "doldur":
		doldurma = minf(1.0, doldurma + delta / sure_doldur)
	_uygula()


## POZ'daki oran -> tüfeğin yereli (m): 0,24 silahın kabzası, 0,55 ön kundağı (ölçüleri silah verisinden), 1 ağzı
func _tutus(o: float) -> float:
	var b := _boy / _olc
	var k := float(tanim.get("kabza", 0.24 * b))
	var f := float(tanim.get("on", 0.55 * b))
	if o < 0.24:
		return k * o / 0.24
	return lerpf(k, f, (o - 0.24) / 0.31) if o < 0.55 else lerpf(f, b, (o - 0.55) / 0.45)


## Şimdiki pozu kişiye ve tüfeğe yazar
func _uygula() -> void:
	var r: Rig = kisi.get("rig")
	if r == null or r.body == null:
		return
	var s := YAN
	var omuz: float = _an["omuz"]
	# Nefes ve ağırlık değiştirme: herkesin saati ayrı
	var nefes := sin(_saat * 1.7) * 0.012
	var yalpa := sin(_saat * 0.43) * 0.5 + sin(_saat * 0.29 + 1.3) * 0.5
	var tep := _tep * _tep * (3.0 - 2.0 * _tep)
	var g_yaw: float = float(_an["govde"]) * s + yalpa * 0.035
	if not yuruyor:
		r.body.rotation = Vector3(float(_an["egil"]) + nefes - tep * 0.07, g_yaw, yalpa * 0.012)
	var bas_y: float = float(_an["bas"]) * s
	var bas_x: float = _an["bak"]
	if bakis != Vector3.INF and omuz < 0.5:
		var y := kisi.global_transform.affine_inverse() * bakis - Vector3(0, 1.55, 0)
		bas_y = clampf(atan2(y.x, y.z) - g_yaw, -1.1, 1.1)
		bas_x = clampf(-atan2(y.y, Vector2(y.x, y.z).length()), -0.35, 0.6)
	elif omuz < 0.5 and (faz == "tut" or faz == "hazir"):
		bas_y += sin(_saat * 0.37 + 0.7) * 0.22 + sin(_saat * 0.21) * 0.16
	if r.head:
		r.head.rotation = r.head.rotation.lerp(Vector3(bas_x + nefes * 0.5, bas_y, float(_an.get("yat", 0.0)) * s * -1.0), 0.18 if bakis != Vector3.INF or omuz < 0.5 else 0.5)
	var bc: Vector2 = _an["bacak"]
	if r.leg_l and r.leg_r and not yuruyor:
		# Tüfeğin ters yanındaki bacak öndedir
		r.leg_l.rotation.x = bc.y if s < 0.0 else bc.x
		r.leg_r.rotation.x = bc.x if s < 0.0 else bc.y
	# --- tüfeğin yeri
	var kx := kisi.global_transform
	var om := _omuz_bilgi(kx)
	var olc: float = om[2]
	var d: Vector3 = (_an["yon"] as Vector3)
	d = Vector3(d.x * s, d.y, d.z)
	var bz := (kx.basis * d).normalized()
	if omuz > 0.01 and hedef != Vector3.INF:
		var h := (hedef - (om[0] as Vector3)).normalized()
		if h.dot(kx.basis.z.normalized()) > 0.55:
			bz = bz.slerp(h, omuz).normalized() if bz.dot(h) < 0.9999 else h
	elif izle > 0.01 and hedef != Vector3.INF:
		var hs := (hedef - kx * (Vector3((_an["dip"] as Vector3).x * s, (_an["dip"] as Vector3).y, (_an["dip"] as Vector3).z) * olc)).normalized()
		if hs.dot(kx.basis.z.normalized()) > 0.55 and bz.dot(hs) < 0.9999:
			bz = bz.slerp(hs, izle * (1.0 - omuz)).normalized()
	bz = (bz + kx.basis.y.normalized() * (tep * 0.09) + kx.basis.x.normalized() * (yalpa * 0.006 * omuz) + kx.basis.y.normalized() * (nefes * 0.35 * omuz)).normalized()
	if _salla > 0.0:
		bz = (bz + kx.basis.z.normalized() * sin(_saat * 19.0) * 0.09).normalized()
	var by := (Vector3.UP - bz * bz.y)
	by = by.normalized() if by.length() > 0.03 else -kx.basis.z.normalized()
	if faz == "doldur" or d.y > 0.9:      # dik tüfekte üst yüz kişiye bakar
		by = by.lerp((-kx.basis.z - bz * (-kx.basis.z).dot(bz)).normalized(), 0.8).normalized()
		by = (by - bz * by.dot(bz)).normalized()
	var dp: Vector3 = _an["dip"]
	var dip_w := kx * (Vector3(dp.x * s, dp.y, dp.z) * olc)
	var kol: float = om[1]
	var omz: Vector3 = om[0]
	var ox := kx.basis.x.normalized() * s
	dip_w = dip_w.lerp(omz - ox * 0.07 * kol + by * 0.045 * kol + bz * 0.12 * kol, omuz)
	dip_w -= bz * (tep * TEPME)
	# Uç yere girmez: çok inerse namlu o kadar kalkar (duruştan duruşa geçerken de)
	var boy := _uzunluk()
	var en_az := kx.origin.y + UC_PAY
	if dip_w.y + bz.y * boy < en_az and dip_w.y > en_az - boy * 0.9:
		var y := clampf((en_az - dip_w.y) / boy, -0.95, 0.95)
		var yat := Vector3(bz.x, 0, bz.z)
		yat = yat.normalized() if yat.length() > 0.02 else kx.basis.z.normalized()
		bz = yat * sqrt(1.0 - y * y) + Vector3(0, y, 0)
		by = by - bz * by.dot(bz)
		by = by.normalized() if by.length() > 0.03 else -kx.basis.z.normalized()
	silah.global_transform = Transform3D(Basis(by.cross(bz) * _olc, by * _olc, bz * _olc), dip_w)
	# GDeri bu karede dipçiği kendisi omza taşımasın: yerini talim verir
	silah.set_meta("tufek_t", Engine.get_process_frames())
	# --- eller
	var b2 := _boy / _olc
	var kab: float = _tutus(_an["kabza"])
	var on: float = _tutus(_an["on"])
	_harbi.visible = _harbi_yuva != Vector3.INF
	if _harbi.visible:
		_harbi.position = _harbi_yuva
	if faz == "doldur" and _t >= _sure:
		var hb := float(tanim.get("harbi", 0.8))
		var f := doldurma
		var c := 0.06                                   # barut dökerken el ağızda
		if f > 0.22:
			# Harbi üç kez iner kalkar
			var v := (f - 0.22) / 0.72
			c = 0.05 + (hb * 0.55) * (0.5 + 0.5 * cos(clampf(v, 0.0, 1.0) * TAU * 3.0))
			if v < 1.0:      # kendi harbimizin üst ucu, modelinkinin alt ucu düğümün yeridir
				_harbi.visible = true
				_harbi.position = _agiz + Vector3(0, 0, c - (hb if _harbi_yuva != Vector3.INF else 0.0))
		kab = b2 + c
	silah.set_meta("tufek", [0.0, kab, on])
	if kisi.get_node_or_null("GDeri") == null:      # modelsiz kişi: bebeğin kolları
		var yan_r := s > 0.0
		var p1 := silah.global_transform * Vector3(0, 0, kab)
		var p2 := silah.global_transform * Vector3(0, 0, on)
		var alt := kx.basis.y.normalized() * -1.0
		if r.arm_r and r.arm_l:
			Rig.reach(r.arm_r, r.elbow_r, p1 if yan_r else p2, alt + kx.basis.x.normalized() * 0.6)
			Rig.reach(r.arm_l, r.elbow_l, p2 if yan_r else p1, alt - kx.basis.x.normalized() * 0.6)


## [omuz başı (dünya), kol boyu (m), boy oranı]: model giyiliyse modelin omzu
func _omuz_bilgi(kx: Transform3D) -> Array:
	var g := kisi.get_node_or_null("GDeri")
	if g != null and g.get("model") != null and g.get("skel") != null:
		var z_l: Variant = g.get("_zincir")
		var gx: Transform3D = (g.get("skel") as Skeleton3D).global_transform
		var ox := kx.basis.x.normalized() * YAN
		var en := -INF
		var out := []
		if z_l is Array:
			for q: Dictionary in z_l:
				if q.get("tur", "") == "kol":
					var p: Vector3 = gx * (q["s"] as Vector3)
					if p.dot(ox) > en:
						en = p.dot(ox)
						out = [p, (float(q["a"]) + float(q["b"])) * gx.basis.get_scale().x, 1.0]
		if not out.is_empty():
			out[2] = clampf((kx.affine_inverse() * (out[0] as Vector3)).y / OMUZ_Y, 0.8, 1.15)
			return out
	return [kx * Vector3(YAN * 0.24, 1.3, 0.0), 0.56, 1.0]

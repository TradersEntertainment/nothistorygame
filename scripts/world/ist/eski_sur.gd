extends RefCounted
## G23 — ESKİ DÜNYANIN KARA SURLARI YENİ KALEMLE (class_name YOK):
##   const EskiSur := preload("res://scripts/world/ist/eski_sur.gd")
##
## Eski dünya (World1453.build → SiegeField `world`, `fill_center`) kara surlarını kutu yerine İstanbul v2'nin sur kalemiyle
## (IstSurlar._run_ic: tuğla hatıllı taş, gerçek kule biçimleri, mazgallar, sur yolu, hendek kıyıları) kurar.
## Eski dünyanın sur hattı DÜZ: x sur boyunca (−578 Blakherna köşe kulesi … 700 Marmara), +z ova. Kalemin yereli dönüşsüz
## oturur: kesim z 0 → dünya z ZC (iç surun şehir yüzü −3,8 = SurHub hizası, K1), y 0 → dünya y 0 (dy 0).
## Kesit: iç sur, peribolos, dış sur sözleşme ölçüsünde; teras ve hendek seçmeli enle (hendeğin uzak yakası z 36: ova
## ve ölü bölge oradan başlar). Kapılar (LAND_GATES) kalemin kapı dilimleri (K2: ≥ 7 m); kanatları, arkalarındaki örgü ve hâlleri
## eski_kapi.gd: kuşatmada kapalı ve köprüsü yıkık, önce ve sonra açık ve hendeği dolgu geçitli.
## Ayrıntı düzeyi: bölümün kendi oynanış alanına (keep_own) 300 m'ye kadar lod 0, ötesi lod 1 (pişmiş, kutu değil; K4).
## Çarpışma: kalemin gövdeleri (her dilimde, lod'dan bağımsız); görünen ağ `no_walk` (WorldWalk ikinci kez katılaştırmaz).

const SurDoku := preload("res://scripts/world/ist/sur_doku.gd")
const OTURTMA := preload("res://scripts/world/ist/sur_oturtma.gd")
const ZEMIN := preload("res://scripts/world/ist/sur_zemin.gd")
const EskiSurS := preload("res://scripts/world/ist/eski_sur.gd")
const EskiKapi := preload("res://scripts/world/ist/eski_kapi.gd")
const OTAG := preload("res://scripts/world/ist/sur_oturtma_ag.gd")
const Kayit := preload("res://scripts/level/kurulu_kayit.gd")
const SOKAK := preload("res://scripts/world/ist/sokak.gd")
const AgIs := preload("res://scripts/level/ag_is.gd")
const KUMAS := preload("res://scripts/world/ist/kumas.gd")
const MUT := preload("res://scripts/level/mutfak.gd")

const K := 1.0
## Kesim z 0'ın dünya z'si (iç surun şehir yüzü zi0 = −2,5 → −3,8)
const ZC := -1.3
const X0 := -578.0            # Blakherna köşe kulesinin ortası (Blachernae yerel x 62)
const X1 := 700.0             # Marmara
const PTW := 7.0              # teras (sözleşme 10; dış kulenin önünde 1,2 m geçit kalır)
const MW := 9.3               # hendek eni: uzak yaka + kıyı örtüsü z 36,0'da biter
## Sur yolları (dünya)
const DIS_YOL_Y := 8.5
const DIS_YOL_Z := 17.5
const IC_YOL_Y := 12.0
const IC_YOL_Z := -1.3
## Ayrıntı eşiği (oynanış alanından)
const LOD0_M := 120.0
## Lykos açıklığı (K5: WallRear.STOCKADE x 1…19)
const LYKOS := Vector2(1.0, 19.0)

## Son kurulumun dünya bilgisi (savunan, sancak, WallRear sur işleri sorgular)
static var _ic_kule: Array = []        # [x, en]
static var _dis_kule: Array = []       # x
static var _kesik_dis: Array = []      # dış sur yolunda yürünmeyen aralıklar [a, b]
static var _kesik_ic: Array = []
static var olcum := {}


## Bu SiegeField'de yeni kalem mi (K6: `--eskisur` çıplak ya da bölüm listede → kutu; LandWalls'ın alanı → kutu)
static func istek(f: SiegeField) -> bool:
	if not f.world or not f.fill_center or f.region_name == "landwalls" or f.region_name == "":
		return false
	if "--eski-kalem" in OS.get_cmdline_user_args():
		return false
	return not SurSet.eski_istendi(IstBaglama.sahne_bolumu())


## Hat dilimleri (dünya x): kapı dilimleri kapının ortasında; aralar ~110 m sur dilimi
static func dilimler(lykos: bool) -> Array:
	var kapilar := {-460.0: ["kharisios", 60.0], -230.0: ["pempton", 60.0], 37.0: ["romanos", 76.0], 170.0: ["rhegion", 60.0],
		340.0: ["pege", 60.0], 520.0: ["ksylokerkos", 60.0], 650.0: ["altin_kapi", 100.0]}
	var out: Array = []
	var x := X0
	var keys: Array = kapilar.keys()
	keys.sort()
	var fi := 0
	for g: float in keys:
		var id: String = kapilar[g][0]
		var L: float = kapilar[g][1]
		var ga := g - L * 0.5
		if ga > x + 1.0:
			var n := maxi(1, roundi((ga - x) / 110.0))
			var st := (ga - x) / n
			for i in n:
				out.append({"x0": x + st * i, "x1": x + st * (i + 1), "id": "", "tohum": 1453 + 7 * fi})
				fi += 1
		out.append({"x0": ga, "x1": g + L * 0.5, "id": id, "tohum": 1000 + id.hash() % 997})
		x = g + L * 0.5
	if x < X1 - 1.0:
		out.append({"x0": x, "x1": X1, "id": "", "tohum": 1453 + 7 * fi})
	for i in out.size():
		var dl: Dictionary = out[i]
		var o: Dictionary
		if String(dl["id"]) == "":
			o = {"ad": "SurDilimi"}
		else:
			o = (IstSurlar.OPTS[String(dl["id"])] as Dictionary).duplicate()
			# K2: açıklık ≥ 7 m; kanatları kalem değil EskiKapi kurar (bölümün gününe göre kapalı ya da açık). Açık kapının önünde
			# hendek dolgu geçitle geçilir, kapalının köprüsü yıkıktır
			o["kapali"] = false
			o["mermer"] = false
			o["gw"] = maxf(float(o.get("gw", 0.0)), 7.0)
			o["gh"] = maxf(float(o.get("gh", 3.6)), 4.4)
			o["kanat_disarida"] = true
			o["kapi_dolgu"] = EskiKapi.acik_kurulsun(String(dl["id"]))
			o["kopru_ayak"] = 2.4
			o["hendek"] = true
		o["ptw"] = PTW
		o["mw"] = MW
		o["uc_dolgu"] = [i == 0, i == out.size() - 1]
		var xc := (float(dl["x0"]) + float(dl["x1"])) * 0.5
		if lykos and float(dl["x0"]) < LYKOS.x and float(dl["x1"]) > LYKOS.y:
			var gx := (LYKOS.x + LYKOS.y) * 0.5 - xc
			o["gedik"] = [gx]
			o["gedik_sade"] = [gx]
			o["gedik_w"] = LYKOS.y - LYKOS.x
		dl["o"] = o
		dl["L"] = float(dl["x1"]) - float(dl["x0"])
		dl["xc"] = xc
	return out


static func _rect_mesafe(a: Rect2, b: Rect2) -> float:
	var dx := maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0)
	var dz := maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0)
	return sqrt(dx * dx + dz * dz)


## Bölümün keep'i dışında kalan oynanabilir kamera alanları (dünya): 43o drone surun Romanos kesiminde alçak uçar
## (WALLS_AT, dünya (10, 13); İŞ 2: drone'da görünen kesim tam ayrıntı)
const EK_ALAN := {"43o": [Rect2(0.0, -137.0, 40.0, 300.0)]}


static func lod_sec(f: SiegeField, x0: float, x1: float) -> int:
	var r := Rect2(x0, -6.0, x1 - x0, 42.0)
	var dmin := INF
	for k: Rect2 in f.keep_own:
		dmin = minf(dmin, _rect_mesafe(k, r))
	# ek alan: yalnız kesişen dilimler (drone'un alçaldığı kesim)
	for k: Rect2 in EK_ALAN.get(IstBaglama.sahne_bolumu(), []):
		if k.intersects(r):
			return 0
	return 0 if dmin <= LOD0_M else 1


static func kur(f: SiegeField) -> Node3D:
	var t0 := Time.get_ticks_usec()
	_ic_kule.clear()
	_dis_kule.clear()
	_kesik_dis.clear()
	_kesik_ic.clear()
	var kok := Node3D.new()
	kok.name = "EskiSur"
	kok.set_meta("no_walk", true)        # görünen ağ katılaştırılmaz: çarpışma kalemin gövdeleri
	f.add_child(kok)
	var lykos := WallRear.stockade_on(f)
	EskiKapi.hazirla(f.region_name)
	var dl := dilimler(lykos)
	var say := [0, 0]
	var kuyruk: Array = []
	var uzak: Array = []
	for i in dl.size():
		var d: Dictionary = dl[i]
		d["i"] = i
		d["lod"] = lod_sec(f, float(d["x0"]), float(d["x1"]))
	for yakin: bool in [true, false]:      # yakın dilimler yükleme bitmeden gerekli: önce onlar okunur
		for d: Dictionary in dl:
			if (int(d["lod"]) == 0) == yakin:
				_kayit_oku(kok, d)
	for i in dl.size():
		var d: Dictionary = dl[i]
		say[int(d["lod"])] += 1
		_kayit(d, int(d["lod"]))        # sur yolu ve kule sorguları kurulumdan bağımsız (yerleşimden)
		if String(d["id"]) != "":
			_kapi(kok, d)
		if int(d["lod"]) >= 1:
			uzak.append(d)
		if int(d["lod"]) >= 1 and d.has("oku"):
			kuyruk.append(d)
		else:                             # yakın dilim, ya da kaydı olmayan (yalnız ilk açılış): yüklemede, oyun sürerken örülmez
			dilim_kur(kok, d)
	_izole(func() -> void: _uclar(kok, f))
	if lykos:
		_kesik_dis.append([LYKOS.x - 1.0, LYKOS.y + 1.0])
	# Uzak (lod 1) dilimler yüklemeden sonra kayıttan, karede en çok SERIM_US (akış); oynanış alanına yakından uzağa. Çarpışma
	# kalemin gövdelerinde (WorldWalk'a bağlı değil).
	if not uzak.is_empty():
		kuyruk.sort_custom(func(p, q): return absf(float(p["xc"]) - _yakin_x(f)) < absf(float(q["xc"]) - _yakin_x(f)))
		var ak := Akis.new()
		ak.name = "EskiSurAkis"
		ak.kok = kok
		ak.kuyruk = kuyruk
		kok.add_child(ak)
		var yk := Yakin.new()
		yk.name = "EskiSurYakin"
		yk.kok = kok
		yk.liste = uzak
		kok.add_child(yk)
	olcum = {"dilim": dl.size(), "lod0": say[0], "lod1": say[1], "ms": (Time.get_ticks_usec() - t0) / 1000.0}
	print("ESKISUR region=%s bolum=%s dilim=%d lod0=%d lod1=%d akis=%d lykos=%s ms=%.0f" % [f.region_name, IstBaglama.sahne_bolumu(),
		dl.size(), say[0], say[1], kuyruk.size(), str(lykos), olcum["ms"]])
	return kok


## Kapının kanatları (dilim sonradan aksa da kapı baştan yerinde ve katı)
static func _kapi(kok: Node3D, d: Dictionary) -> void:
	var m := IstSurlar.dims(K)
	var o: Dictionary = d["o"]
	var gi := float(o["gh"])
	EskiKapi.kur(kok, String(d["id"]), float(d["xc"]), {"gw": float(o["gw"]), "zi0": float(m["zi0"]) + ZC, "zi1": float(m["zi1"]) + ZC,
		"zo0": float(m["zo0"]) + ZC, "zo1": float(m["zo1"]) + ZC, "hi": float(m["HW"]), "ho": float(m["OH"]), "sade": int(d["lod"]) >= 1,
		"gi": gi, "gd": gi, "dar": bool(o.get("koridor", false)), "zm0": float(m["zo1"]) + PTW + ZC, "zm1": float(m["zo1"]) + PTW + MW + ZC,
		"md": float(m["MD"])})


## Oynanış alanının ortası (x): akış sırası
static func _yakin_x(f: SiegeField) -> float:
	if f.keep_own.is_empty():
		return 0.0
	return (f.keep_own[0] as Rect2).get_center().x


## Ortak statikler (v2 sızıntısı, D6) iş boyunca boş/sabit, sonra geri
static func _izole(is_: Callable) -> void:
	var s_kusak := OTURTMA.kusak.duplicate()
	var s_kizg: Dictionary = OTURTMA._kizg.duplicate()
	var s_bant := OTURTMA.bantlar.duplicate()
	var s_bizg: Dictionary = OTURTMA._bizg.duplicate()
	var s_dy := OTURTMA.dy_kayit.duplicate()
	var s_gedik := IstSurlar.gedik_dunya.duplicate()
	var s_pen := IstSurlar.pencere
	var s_carp := IstSurlar.carp_only
	var s_bake := IstSurlar.bake
	var s_v2 := IstSehir.v2
	var s_xfv := ZEMIN.xf_var
	OTURTMA.kusak.clear()
	OTURTMA._kizg.clear()
	OTURTMA.bantlar.clear()
	OTURTMA._bizg.clear()
	OTURTMA.dy_kayit.clear()
	IstSurlar.pencere = Vector2(-1e9, 1e9)
	IstSurlar.carp_only = false
	IstSurlar.bake = true
	ZEMIN.xf_var = false
	is_.call()
	OTURTMA.kusak = s_kusak
	OTURTMA._kizg = s_kizg
	OTURTMA.bantlar = s_bant
	OTURTMA._bizg = s_bizg
	OTURTMA.dy_kayit = s_dy
	IstSurlar.gedik_dunya = s_gedik
	IstSurlar.pencere = s_pen
	IstSurlar.carp_only = s_carp
	IstSurlar.bake = s_bake
	IstSehir.v2 = s_v2
	ZEMIN.xf_var = s_xfv


# ---------------------------------------------------------------- dilimin kaydı (level/kurulu_kayit.gd)

const SERIM_US := 1200      # µs: oyun sürerken bir karede dilim sermeye ayrılan en çok süre
## Dilimin biçimini belirleyen betikler: biri değişince kayıt kendiliğinden yenilenir
const KALEM := ["res://scripts/world/ist/surlar.gd", "res://scripts/world/ist/sur_kule.gd", "res://scripts/world/ist/sur_kit.gd", "res://scripts/world/ist/sur_zemin.gd",
	"res://scripts/world/ist/sur_oturtma.gd", "res://scripts/world/ist/sur_oturtma_ag.gd", "res://scripts/world/ist/surlar_kapi.gd", "res://scripts/world/ist/surlar_ayrinti.gd",
	"res://scripts/world/ist/sur_gorunus.gd", "res://scripts/world/ist/ayrinti_model.gd", "res://scripts/world/ist/geo.gd", "res://scripts/world/ist/marmara_kit.gd",
	"res://scripts/world/ist/eski_sur.gd", "res://scripts/level/props.gd", "res://scripts/level/mutfak.gd", "res://scripts/level/ahsap_ag.gd",
	"res://scripts/level/agac_kume.gd", "res://scripts/level/kurulu_kayit.gd"]


## Dilim ağlarının kodla üretilen ortak malzemeleri (kayda adları yazılır). Kalem gibi v2 zemin diliyle çağrılır
static func _adlar() -> Dictionary:
	var gor := load("res://scripts/world/ist/sur_gorunus.gd") as GDScript
	var h := {"etek": OTAG.etek_malzeme, "bant": OTAG._bant_malzeme, "zemin": ZEMIN._mat, "kaya": gor.kaya_tas_mat, "iz": IstSurlarAyrinti._iz_mat,
		"kemer": IstSurlarKapi.kemer_mat, "kanat": IstSurlarKapi.kanat_mat, "kanat_doku": IstSurlarKapi.damar_doku, "kesme": IstSurlar._kesme_tas_mat, "gulle": IstSurlarAyrinti._gulle_mat,
		"yarik": IstSurlar.KULE._yarik_mat, "fici": IstSurlarAyrinti._fici_mat, "ot": IstSurlarAyrinti._ot_mat,
		"cali": OTAG.KUME.mat, "bitki": (load("res://scripts/level/bitki_kit.gd") as GDScript).mat, "kumas": KUMAS.mat, "kumas_l": KUMAS.mat.bind(false),
		"kutuk": (load("res://scripts/level/slipway.gd") as GDScript)._kutuk_malzeme, "kutuk_doku": (load("res://scripts/level/slipway.gd") as GDScript)._kutuk_doku_uret,
		"agac": Props.agac_doku, "ahsap": Props.kalas_doku, "damar": MUT.damar_mat, "damar_doku": func() -> Resource: return MUT.damar_mat().albedo_texture, "kalas": _kalas_mat,
		"toprak": func() -> Resource: return Props.toprak_mat(Color.WHITE).albedo_texture}
	for a: String in h:
		var c: Callable = h[a]
		h[a] = func() -> Resource:
			var s := IstSehir.v2
			IstSehir.v2 = true
			var m: Resource = c.call()
			IstSehir.v2 = s
			return m
	return h


static func _kalas_mat() -> Material:
	if MUT._kalas_mat == null:      # ilk kalas ağıyla doğuyor
		var n := Node3D.new()
		MUT.kalaslar(n, [[Transform3D.IDENTITY, Color.WHITE]])
		n.free()
	return MUT._kalas_mat


static func _imza(kok: Node3D, d: Dictionary, pen := Vector2.ZERO) -> String:
	var xf := kok.global_transform
	return SOKAK.onbellek_imza(KALEM + [[d["L"], d["lod"], d["tohum"], d["o"], d["xc"], K, ZC, pen,
		IstSurlar.sehir_alt, IstGeo.OX, IstGeo.OZ, hash(IstGeo._duz), hash(IstGeo._yama), xf.origin.snappedf(0.001), xf.basis.x.snappedf(0.00001), xf.basis.z.snappedf(0.00001)]])


## Kayıt varsa iş parçacığında okunmaya başlar; yoksa false
static func _kayit_oku(kok: Node3D, d: Dictionary) -> bool:
	if d.has("oku"):
		return true
	d["imza"] = _imza(kok, d)
	if OS.has_environment("SUR_KAYITSIZ") or not Kayit.var_mi(KAYIT_AD, d["imza"]):
		return false
	d["oku"] = Kayit.Okuma.new(KAYIT_AD, d["imza"], int(d["lod"]) == 0)
	return true


const KAYIT_AD := "surdilim"
const PENCERE_AD := "surpencere"


## Ayrıntılı dilimin bir penceresi: kaydı varsa karede en çok SERIM_US sürede serilir, yoksa bir kez örülür ve kaydı yazılır
class Pencere extends RefCounted:
	var _host: Node3D
	var _d: Dictionary
	var _pen: Vector2
	var _im: String
	var _oku: Kayit.Okuma
	var _s: Kayit.Serim

	func _init(host: Node3D, d: Dictionary, pen: Vector2) -> void:
		_host = host
		_d = d
		_pen = pen
		_im = EskiSurS._imza(host.get_parent(), d, pen)
		if not OS.has_environment("SUR_KAYITSIZ") and Kayit.var_mi(PENCERE_AD, _im):
			_oku = Kayit.Okuma.new(PENCERE_AD, _im)

	func adim() -> bool:
		if _oku != null:
			if not _oku.hazir():
				return false
			var k := _oku.kayit()
			_oku = null
			if not k.is_empty():
				var w := Node3D.new()
				_host.add_child(w)
				_s = Kayit.Serim.new(k, w, EskiSurS._adlar())
				return false
		if _s != null:
			if not _s.adim(SERIM_US):
				return false
			EskiSurS._yurunmez(_s.kok)
			SurDoku.uygula(_s.kok, 0)
			IstSurlar._levha_zemin_v2(_s.kok)
			return true
		EskiSurS.pencere_kur(_host, _d, _pen, _im)
		return true


## Kayıttan serim: bitince (Serim.adim → true) _serim_bitti çağrılır. Kayıt okunamadıysa null
static func _serim_ac(kok: Node3D, d: Dictionary) -> Kayit.Serim:
	var k: Dictionary = (d["oku"] as Kayit.Okuma).kayit()
	d.erase("oku")
	if k.is_empty():
		return null
	return Kayit.Serim.new(k, _host(kok, d, false), _adlar())


static func _host(kok: Node3D, d: Dictionary, gorunur := true) -> Node3D:
	var host := Node3D.new()
	host.name = "Dilim_%02d" % int(d["i"])
	host.position = Vector3(float(d["xc"]), 0.0, ZC)
	host.visible = gorunur
	kok.add_child(host)
	d["host"] = host
	return host


static func _serim_bitti(d: Dictionary, r: Node3D) -> void:
	_yurunmez(r)
	SurDoku.uygula(r, 0)
	IstSurlar._levha_zemin_v2(r)
	(d["host"] as Node3D).visible = true


## Çarpışma kalemin gövdelerinde: WorldWalk ağdan gövde çıkarmasın (tarifle yeniden kurulan kazan, merdiven parçaları da)
static func _yurunmez(r: Node3D) -> void:
	for c in r.find_children("*", "GeometryInstance3D", true, false):
		(c as Node).set_meta("no_walk", true)


## Tek dilim (kesim yereli kalem, dünya yerine), hemen: kaydı varsa ondan, yoksa örülür ve kaydı yazılır
static func dilim_kur(kok: Node3D, d: Dictionary) -> void:
	if _kayit_oku(kok, d):
		var s := _serim_ac(kok, d)
		if s != null:
			s.adim()
			_serim_bitti(d, s.kok)
			return
	_izole(func() -> void: _dilim_ic(kok, d))


static func _dilim_ic(kok: Node3D, d: Dictionary) -> void:
	LoadingScreen.nabiz("eskisur")
	var i := int(d["i"])
	var lod := int(d["lod"])
	var host := _host(kok, d)
	var g := host.global_position
	OTURTMA.dy_kayit.append([Vector2(g.x, g.z), 0.0])
	var ta := Time.get_ticks_usec()
	var s_v2 := IstSehir.v2
	IstSehir.v2 = true
	AgIs.ac()
	var r := IstSurlar._run_ic(host, float(d["L"]), K, lod, int(d["tohum"]), d["o"])
	AgIs.kapat()
	IstSehir.v2 = s_v2
	if r == null:
		return
	var tb := Time.get_ticks_usec()
	if lod >= 1:
		Props.bake_static(r, [r])
	_yurunmez(r)
	if d.has("imza") and not OS.has_environment("SUR_KAYITSIZ"):
		var k := Kayit.al(r, _adlar())
		if k.is_empty():
			print("ESKISUR kayit olmadi dilim=%d lod=%d %s" % [i, lod, Kayit.neden])
		Kayit.yaz(KAYIT_AD, d["imza"], k)
	var tc := Time.get_ticks_usec()
	_serim_bitti(d, r)
	if OS.get_environment("ESKISUR_PROF") != "":
		print("ESKISUR_D %d lod=%d L=%.0f run=%.0f bake=%.0f son=%.0f geo=%d" % [i, lod, float(d["L"]), (tb - ta) / 1000.0,
			(tc - tb) / 1000.0, (Time.get_ticks_usec() - tc) / 1000.0, r.find_children("*", "GeometryInstance3D", true, false).size()])


## Kaba dilim, oyuncu dibine gelince ayrıntılı kurulur (oyuncu sur boyunca yürüyebilir; düzey eskiden yüklemede bir kez, bölümün
## kendi alanına göre seçiliyordu). Kurulum 7 m'lik pencerelerle kare kare; bitene dek kaba dilim yerinde durur. Oyuncu
## uzaklaşınca kaba dilim geri gelir.
class Yakin extends Node:
	const YAKIN_M := 90.0
	const UZAK_M := 150.0
	const PENCERE_M := 7.0
	var kok: Node3D
	var liste: Array = []
	var _is: Dictionary = {}
	var _t := 0.0

	func _process(dt: float) -> void:
		if not _is.is_empty():
			_adim()
			return
		_t += dt
		if _t < 0.4:
			return
		_t = 0.0
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl == null:
			return
		var yp := kok.to_local(pl.global_position)      # hattın kendi çerçevesi: ordugâhta dünya 418 m ötede ve dönük
		var p := Vector2(yp.x, yp.z)
		var en := YAKIN_M
		for d: Dictionary in liste:
			if not d.has("host") or not (d["host"] as Node3D).visible:
				continue                     # kaba dilim daha akışta
			var u := EskiSurS._rect_mesafe(Rect2(p, Vector2.ZERO), Rect2(float(d["x0"]), -6.0, float(d["x1"]) - float(d["x0"]), 42.0))
			if d.has("kaba"):
				if u > UZAK_M:
					(d["host"] as Node).queue_free()
					d["host"] = d["kaba"]
					d.erase("kaba")
					kok.add_child(d["host"])
					EskiSurS._kapi_sade(kok, d, true)
			elif u < en:
				en = u
				_is = {"d": d, "i": 0}

	func _adim() -> void:
		var d: Dictionary = _is["d"]
		var L := float(d["L"])
		var n := maxi(1, ceili(L / PENCERE_M))
		var i := int(_is["i"])
		if not _is.has("h"):
			var h := Node3D.new()
			h.name = "DilimYakin_%02d" % int(d["i"])
			h.position = Vector3(float(d["xc"]), 0.0, EskiSurS.ZC)
			h.visible = false
			kok.add_child(h)
			_is["h"] = h
		var pen := Vector2(-1e9 if i == 0 else -L * 0.5 + L * i / n, 1e9 if i == n - 1 else -L * 0.5 + L * (i + 1) / n)
		if not _is.has("p"):
			_is["p"] = EskiSurS.Pencere.new(_is["h"], d, pen)
		if not (_is["p"] as EskiSurS.Pencere).adim():
			return
		_is.erase("p")
		_is["i"] = i + 1
		if i + 1 < n:
			return
		var eski: Node = d["host"]
		kok.remove_child(eski)
		d["kaba"] = eski
		d["host"] = _is["h"]
		(_is["h"] as Node3D).visible = true
		EskiSurS._kapi_sade(kok, d, false)
		_is = {}

	## Ağaç dışındaki kaba dilimler sur gerçekten silinirken gider (bölümden bölüme taşınan dünyada ağaçtan çıkış yetmez)
	func _notification(ne: int) -> void:
		if ne != NOTIFICATION_PREDELETE:
			return
		for d: Dictionary in liste:
			if d.has("kaba") and is_instance_valid(d["kaba"]):
				(d["kaba"] as Node).free()
				d.erase("kaba")


## Ayrıntılı dilim kendi kemerini ve tavanını getirir: kapının kaba dilim için kurduğu gizlenir
static func _kapi_sade(kok: Node3D, d: Dictionary, sade: bool) -> void:
	var k := kok.get_node_or_null("KaraKapisi_" + String(d["id"])) if String(d["id"]) != "" else null
	if k != null:
		k.call("sade_goster", sade)


## Dilimin [pen.x, pen.y) aralığı, ayrıntılı (lod 0)
static func pencere_kur(host: Node3D, d: Dictionary, pen: Vector2, imza := "") -> void:
	_izole(func() -> void:
		var w := Node3D.new()
		host.add_child(w)
		OTURTMA.dy_kayit.append([Vector2(host.global_position.x, host.global_position.z), 0.0])
		IstSurlar.pencere = pen
		IstMk.pencere = pen
		var s_v2 := IstSehir.v2
		IstSehir.v2 = true
		var r := IstSurlar._run_ic(w, float(d["L"]), K, 0, int(d["tohum"]), d["o"])
		IstSehir.v2 = s_v2
		IstMk.pencere = Vector2(-1e9, 1e9)
		if r == null:
			return
		Props.bake_static(r, [r])
		for c in r.find_children("*", "GeometryInstance3D", true, false):
			(c as Node).set_meta("no_walk", true)
		if imza != "":
			var k := Kayit.al(r, _adlar())
			Kayit.yaz(PENCERE_AD, imza, k)
		SurDoku.uygula(r, 0)
		IstSurlar._levha_zemin_v2(r))


## Akış: kaydı iş parçacığında okunan dilimler karede en çok SERIM_US sürede serilir; bitene dek dilim görünmez
class Akis extends Node:
	var kok: Node3D
	var kuyruk: Array = []
	var _t0 := 0
	var _s: Kayit.Serim
	var _en := 0

	func _ready() -> void:
		_t0 = Time.get_ticks_msec()

	func _process(_dt: float) -> void:
		if kuyruk.is_empty():
			print("ESKISUR akis bitti ms=%d en_uzun_adim_ms=%.1f" % [Time.get_ticks_msec() - _t0, _en / 1000.0])
			queue_free()
			return
		var d: Dictionary = kuyruk[0]
		var t := Time.get_ticks_usec()
		if _s == null:
			if not (d["oku"] as Kayit.Okuma).hazir():
				return
			_s = EskiSurS._serim_ac(kok, d)
			if _s == null:                # bozuk kayıt: örülür
				kuyruk.pop_front()
				EskiSurS.dilim_kur(kok, d)
		elif _s.adim(EskiSurS.SERIM_US):
			kuyruk.pop_front()
			EskiSurS._serim_bitti(d, _s.kok)
			_s = null
		_en = maxi(_en, Time.get_ticks_usec() - t)

	## tamamı hemen (testler, kare araçları)
	func bitir() -> void:
		while not kuyruk.is_empty():
			var d: Dictionary = kuyruk.pop_front()
			if _s != null:
				_s.adim()
				EskiSurS._serim_bitti(d, _s.kok)
				_s = null
			else:
				EskiSurS.dilim_kur(kok, d)


## Hattın iki ucu (K: uçlar açıkta kalmaz). Kuzey: dış sur, Blakherna köşe kulesinin önünden (z 6,8) dış surun ova
## yüzüne kadar bir dönüş duvarıyla kapanır. Güney (Marmara): iç surun ucunda köşe kulesi, peribolos ve dış sur dönüş
## duvarıyla kapanır. Aynı kalem (_s gövde + korkuluk, kule kalemi), aynı gölgelendirici; çarpışma gövdeleri.
static func _uclar(kok: Node3D, f: SiegeField) -> void:
	var d := IstSurlar.dims(K)
	var OT: float = d["OT"]
	var OH: float = d["OH"]
	var zo1: float = d["zo1"]
	var zi1: float = d["zi1"]
	var stone := IstSurlar.C_STONE.darkened(0.04)
	for uc in 2:
		var x := X0 if uc == 0 else X1
		var lod := lod_sec(f, x - 40.0, x + 40.0)
		var h := Node3D.new()
		h.name = "Uc_%s" % ["Kuzey", "Guney"][uc]
		h.position = Vector3(x, 0.0, ZC)
		kok.add_child(h)
		var mer: Array = []
		var xa := 0.0 if uc == 0 else -OT
		var xb := OT if uc == 0 else 0.0
		# kuzeyde Blakherna köşe kulesinin ön yüzü (dünya z 6,8) → yerel; güneyde iç surun peribolos yüzü
		var za := (6.6 - ZC) if uc == 0 else zi1
		IstSurlar._s(h, Vector3(xa, -1.0, za), Vector3(xb, OH, zo1), stone, "ashlar", lod, true)
		IstSurlar._parapet_z(h, za + 0.5, zo1, xa + IstSurlar.PARAPET_T * 0.5, OH, stone.darkened(0.03), 0 if lod == 0 else 1, mer)
		IstSurlar._parapet_z(h, za + 0.5, zo1, xb - IstSurlar.PARAPET_T * 0.5, OH, stone.darkened(0.03), 0 if lod == 0 else 1, mer)
		if uc == 1:
			IstSurlar._inner_tower(h, d, {"x": -4.5, "w": 9.0, "p": float(d["TP"])}, lod, mer, {"tohum_k": 7}, 1)
		if mer.size() > 0:
			IstSurlar.KULE.disler_ag(h, mer, stone.darkened(0.06), 1453 + uc)
		Props.bake_static(h, [h])
		SurDoku.uygula(h, 0)
		for c in h.find_children("*", "GeometryInstance3D", true, false):
			(c as Node).set_meta("no_walk", true)


## Dilimin kule ve kesik aralıklarını dünya x'inde kaydeder (sur yolu sorguları)
static func _kayit(dl: Dictionary, _lod: int) -> void:
	var o: Dictionary = dl["o"]
	var L: float = dl["L"]
	var xc: float = dl["xc"]
	var lay := IstSurlar._layout(L, K, int(dl["tohum"]), o)
	var d: Dictionary = lay["d"]
	for tw in lay["itx"]:
		_ic_kule.append([xc + float(tw["x"]), float(tw["w"])])
	var gedikler: Array = o.get("gedik", [])
	var gwg := float(o.get("gedik_w", IstSurlar.GEDIK_W))
	var otw := float(d["OTW"])
	var lt := ceili(float(d["OTH"] - d["OH"]) / IstSurlar.STEP_RISE) * 0.42
	for ox in lay["otx"]:
		var yakin := false
		for gx in gedikler:
			if absf(float(gx) - float(ox)) < gwg * 0.5 + otw * 0.5 + 1.0:
				yakin = true
		if yakin:
			continue
		_dis_kule.append(xc + float(ox))
		_kesik_dis.append([xc + float(ox) - otw * 0.5 - lt, xc + float(ox) + otw * 0.5 + lt])
	var gw: float = lay["gw"]
	if gw > 0.0:
		_kesik_dis.append([xc - gw * 0.5 - 1.0, xc + gw * 0.5 + 1.0])
	if lay.has("out_x1"):
		_kesik_dis.append([xc + float(lay["out_x1"]) - 1.0, xc + float(lay["out_x1"]) + 1.5])
	for tw in lay["itx"]:
		_kesik_ic.append([xc + float(tw["x"]) - float(tw["w"]) * 0.5, xc + float(tw["x"]) + float(tw["w"]) * 0.5])
	for gx in gedikler:
		_kesik_dis.append([xc + float(gx) - gwg * 0.5 - 1.0, xc + float(gx) + gwg * 0.5 + 1.0])


static func _bos(liste: Array, x: float, pay: float) -> bool:
	if x < X0 + 3.0 + pay or x > X1 - 3.0 - pay:
		return false
	for k: Array in liste:
		if x > float(k[0]) - pay and x < float(k[1]) + pay:
			return false
	return true


## Dış sur yolunda x boş mu (dış kule ve tepe basamakları, kapı, merdiven sahanlığı, gedik dışı)
static func dis_yol_bos(x: float, pay := 0.5) -> bool:
	return _bos(_kesik_dis, x, pay)


## İç sur yolunda x boş mu (iç kuleler dışı)
static func ic_yol_bos(x: float, pay := 0.5) -> bool:
	return _bos(_kesik_ic, x, pay)


## sx yanındaki (x ≥ 0: +1, x < 0: −1) k. iç kulenin tepesi (merkezden uzaklaşan sırayla); yoksa null
static func sancak_yeri(sx: float, k: int) -> Variant:
	var xs: Array = []
	for t: Array in _ic_kule:
		var x := float(t[0])
		if (sx > 0.0 and x >= 0.0) or (sx < 0.0 and x < 0.0):
			xs.append(x)
	xs.sort_custom(func(a, b): return absf(a) < absf(b))
	if k >= xs.size():
		return null
	var d := IstSurlar.dims(K)
	# kule tepesinin ortası (kule yerelde −T/2 … T/2 + TP; tepe döşemesi HT)
	var zc := ZC + (float(d["T"]) * 0.5 + float(d["TP"]) - float(d["T"]) * 0.5) * 0.5
	return Vector3(float(xs[k]), float(d["HT"]), zc)


static func dis_kuleler() -> Array:
	return _dis_kule.duplicate()

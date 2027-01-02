class_name IstSehir
extends Node3D
## İstanbul 1453 şehir kurucusu (docs/ISTANBUL_PLAN.md §6; arayüz docs/_ajan/gorev/_istanbul_ortak.md).
##
## 1. Parçalar: scripts/world/ist/<ad>*.gd modüllerinin catalog() kayıtları gerçek konumdan (Ayasofya 0,0; doğu/kuzey
##    metre) CityGeo.real_to_world ile dünyaya düşer; yön, dönüşümün o noktadaki kuzey yönünden; ölçek k (YER tablosu).
##    Her kayıt bir tutucu düğüm: uzakta lod 2 (siluet), yaklaşınca lod 1, yakında lod 0 (tam ayrıntı + çarpışma).
##    Kurma zaman dilimli (kare başına BUDGET_US), yeni katman kurulmadan eskisi gizlenmez (delik/birden belirme yok),
##    uzaklaşınca ince katman boşaltılır (kurma ve boşaltma eşikleri arasında HYST payı).
## 2. Evler: CityPlan'ın ev listesi (CityHouses'ın yerine) mektup bölümünün ev diliyle (IstEvler): hücre başına
##    örnek × katman MultiMesh; çarpışma oyuncunun çevresindeki hücrelerde (akışla).
## 3. Bölümlerin oynanış alanları (SiegeField.keep: bölge dikdörtgenleri ve FAR_REGIONS) boş kalır.
##
## Bağlantı: World1453.build → IstSehir.attach(f); CityHouses.build → IstSehir.houses(...) (ikisi de tek satır ekleme).

const DIR := "res://scripts/world/ist/"
const ESER := preload("res://scripts/world/ist/sehir_eser.gd")
const SURDOKU := preload("res://scripts/world/ist/sur_doku.gd")
const SURKULE := preload("res://scripts/world/ist/sur_kule.gd")
const OTURTMA := preload("res://scripts/world/ist/sur_oturtma.gd")
const SELF := ["sehir", "evler"]
## Uzaklık eşikleri (parçanın yarıçapı eklenir): lod 0 < R0, lod 1 < R1, ötesi lod 2
const R0 := 90.0
const R1 := 520.0
const HYST := 25.0
const BUDGET_US := 6000
## Türe göre oyun ölçeği (yapının kütlesi; insan ölçüsü k'den bağımsız). Dünya gerçeğin ≈ 1/3,5'i (CityGeo): anıtlar
## yarı ölçekte (tanınır ve yürünür), sıradan yapılar tam boy.
const K_TUR := {"anit": 0.5, "kilise": 0.5, "kapi": 0.6, "sur": 0.5, "liman": 0.5, "ev": 1.0, "ayrinti": 1.0, "bitki": 1.0}
## Yerleştirme tablosu: kimlik → düzeltme. "k": ölçek, "lm": World1453.LANDMARKS anahtarına oturt (yan görev işareti ve
## eski konumla aynı yer), "dx"/"dz": dünya metresi kaydırma, "yaw": derece (dünya yönüne ek), "skip": kurma,
## "old": yerine geçtiği eski kaba yapı (Landmarks1453 anahtarı; yeni kurulunca eskisi kurulmaz)
static var YER := {
	# hipodrom (wip/ist-hipodrom): yan görev işaretleri ve bölümlerin anıt yerleri World1453.LANDMARKS'ta. Ayasofya
	# çevresi haritada sıkışık (gerçek 480 m → dünya 95 m): küçük anıtlar Ayasofya'nın, Hipodrom'un ve Augustaion'un
	# arasındaki boşluklara elle oturtuldu (gerçek sırayla: Milion ve Zeuksippos Augustaion ile Hipodrom arasında,
	# Khalke ve Nea sarayın önünde, Küçük Ayasofya Marmara'ya doğru).
	"hipodrom": {"lm": "hippodrome", "yaw_abs": 0.0, "quest": false},
	"buyuk_saray": {"lm": "great_palace"},
	"aya_irini": {"lm": "aya_irini"},
	"augustaion": {"lm": "augustaion"},
	"milion": {"x": -515.0, "z": -1405.0},
	"zeuksippos": {"x": -522.0, "z": -1352.0},
	"khalke": {"x": -511.0, "z": -1538.0},
	"nea": {"x": -508.0, "z": -1602.0},
	# forumlar (wip/ist-forumlar): modülün konumları araştırma dizininden 100–700 m sapıyordu (Arkadius ve Myrelaion
	# suya düşüyordu). Dizinde olanlar dizinden; olmayanlar bilinen yerinden (enlem/boylam, kestirim). Mese dilimi
	# CityPlan'ın Mese'sine hizalanmadan konmaz (sokağı kapatırdı).
	"mese": {"skip": true},
	# forum döşemeleri meydanda (CityPlan meydanı, CityLife sivilleri yürür): döşeme yüzeyi arazi hizasına iner
	# Konstantin: modülün sütun kaidesi eski sütunun (ByzCity.COLUMN) kaidesinden geniş, CityLife devriyesinin meydan yoluna
	# taşıyor (city_check: devriye "evin içinde"); bu turda eskisi kalır
	"konstantin": {"lm": "column", "quest": false, "skip": true, "dy": -1.0},
	"tauri": {"lm": "forum_tauri", "dy": -0.5},
	"arkadius": {"e": -3419.0, "n": -678.0},       # Cerrahpaşa 41,0025 / 28,9395 (dizindeki n −956 kıyıya düşüyordu)
	"myrelaion": {"e": -1890.0, "n": -400.0},
	"markianos": {"e": -2243.0, "n": 902.0},
	"philadelphion": {"e": -1739.0, "n": 545.0},
	"kapitolion": {"e": -1800.0, "n": 480.0},
	"anemodoulion": {"e": -1700.0, "n": 330.0},
	"amastrianon": {"e": -2370.0, "n": 100.0},
	"bovis": {"e": -2705.0, "n": -11.0},
	# halic (wip/ist-halic): haritada Haliç kıyısı x −700'de düz bir çizgi; mahalleler kıyı surunun hemen içine, yerel +z
	# şehre (dünya +x) bakacak biçimde, gerçek sırayla (batıdan doğuya) dizildi. Kıyı suru, Eugenios/zincir, Petrion ve
	# Fener kapıları HornWorld'de duruyor (G6: kıyı suru değişimi sonraki tur): modülünkiler şimdilik kurulmaz.
	"halic_yahudi": {"x": -694.0, "z": -790.0, "yaw_abs": PI * 0.5},
	"halic_venedik": {"x": -694.0, "z": -905.0, "yaw_abs": PI * 0.5},
	"halic_balik": {"x": -694.0, "z": -1040.0, "yaw_abs": PI * 0.5},
	"halic_pisa_amalfi": {"x": -694.0, "z": -1180.0, "yaw_abs": PI * 0.5},
	"halic_neorion": {"x": -694.0, "z": -1290.0, "yaw_abs": PI * 0.5},
	"halic_iskele": {"x": -694.0, "z": -1370.0, "yaw_abs": PI * 0.5},
	"halic_ceneviz": {"x": -694.0, "z": -1452.0, "yaw_abs": PI * 0.5},
	# kemer (wip/ist-kemer): Bozdoğan modülü 970 m × k; haritadaki kemer (HornWorld) 156 m, uçları Havariyun ile üçüncü
	# tepe arasında: sığmıyor, bu turda HornWorld'ünki kalır. Aspar k 0,5 (gerçek 152 m).
	"bozdogan": {"skip": true},
	"havariyun": {"lm": "apostles", "quest": false},
	"pantokrator": {"lm": "pantokrator"},
	"aspar": {"k": 0.5},
	# kuzeybati (wip/ist-kuzeybati): Tekfur ve Anemas Blakherna surlarının üstünde (bölümün kendi surları ve sarayı
	# durur), bu turda kurulmaz. Aetios k 0,5.
	"khora": {"lm": "khora"},
	"pammakaristos": {"lm": "pammakaristos"},
	"tekfur": {"skip": true},
	"anemas": {"skip": true},
	"aetios": {"k": 0.5},
	# guneybati (wip/ist-guneybati): Studios eski yerinde; Altın Kapı kara surlarının parçası (surlar modülüyle birlikte)
	"studios": {"lm": "studios"},
	"altinkapi": {"skip": true},
	# Lykos köprüsü: haritada Lykos deresi yok; lod 1 çarpışması tutucunun dışına düşüyor (hub'da VISAUDIT), kurulmaz
	"kopru": {"skip": true},
	"halic_sur": {"skip": true},
	"halic_eugenios": {"skip": true},
	"halic_petrion": {"skip": true},
	"halic_fener": {"skip": true},
}

## Eski kaba yapının (Landmarks1453 anahtarı) yerini alan kimlikler: yeni kurulunca eskisi kurulmaz (çifte yapı yok)
const REPLACES := {
	"hipodrom": "hippodrome", "buyuk_saray": "great_palace", "aya_irini": "aya_irini", "augustaion": "augustaion",
	"konstantin": "forum_constantine", "tauri": "forum_tauri",
	"halic_venedik": "quay_venice", "havariyun": "apostles", "pantokrator": "pantokrator", "khora": "khora",
	"pammakaristos": "pammakaristos", "studios": "studios", "arkadius": "forum_arcadii", "halic_pisa_amalfi": "quay_amalfi", "halic_ceneviz": "quay_genoa",
}
## Modülün bütünü bu turda kurulmaz (gerekçe raporda): galata → GalataView (HornWorld) ile aynı yerde çifte şehir olurdu
## surlar → kara surları ve kapıları SiegeField/LandWalls'ta (bölümlerin oynanış alanı; P02 sur şeridi göçüyle değişir)
const MOD_SKIP := ["galata", "galata_kule", "galata_ortak", "galata_sur", "galata_yapi", "surlar", "surlar_kapi", "surlar_ayrinti"]


static func _skipped(id: String, mod: String, region: String) -> bool:
	if mod in MOD_SKIP:
		return true
	var fix: Dictionary = YER.get(id, {})
	return fix.get("skip", false) or region in (fix.get("skip_regions", []) as Array)


## Landmarks1453.build için: yeni parçası şehre yerleşen eski anahtarlar
static func replaced(region := "") -> Array:
	var out: Array = []
	if not enabled:
		return out
	for e: Dictionary in catalog_all():
		if REPLACES.has(e["id"]) and not _skipped(String(e["id"]), String(e["mod"]), region):
			out.append(REPLACES[e["id"]])
	return out

static var active: IstSehir
static var KITS := {}                    # konumsuz kit öğeleri: kimlik → betik (bitki, ayrıntı)
static var _ids := {}
static var _catalog: Array = []          # [{id, mod, data}]
static var _scanned := false

var field: Node3D
var keep: Array = []
var items: Array = []                    # {id, script, pos, yaw, k, r, have: [Node3D x3], want, data}
var _queue: Array = []
var _cells0: Array = []                  # ev hücreleri: {c: Vector3, mm: [MultiMeshInstance3D], col: StaticBody3D, list: []}
var _last_cam := Vector3.INF
var _t := 0.0
var stats := {"kur_ms_max": 0.0, "kur_n": 0}
var _cost := {}                          # "mod/lod" → son kurma süresi (ms)


# ---------------------------------------------------------------- modüller

## scripts/world/ist altındaki modüller (evler ve sehir hariç) ve kayıtları. Bir kez taranır.
static func catalog_all() -> Array:
	if _scanned:
		return _catalog
	_scanned = true
	var names: Array = []
	var d := DirAccess.open(DIR)
	if d == null:
		return _catalog
	for f in d.get_files():
		var nm := f.trim_suffix(".remap")
		if not nm.ends_with(".gd"):
			continue
		var base := nm.trim_suffix(".gd")
		if base in SELF or base in names:
			continue
		names.append(base)
	names.sort()
	for base: String in names:
		LoadingScreen.nabiz("sehir_katalog_yukle")
		var scr := load(DIR + base + ".gd") as GDScript
		if scr == null:
			continue
		var methods := {}
		for m: Dictionary in scr.get_script_method_list():
			methods[m["name"]] = true
		if not methods.has("catalog"):
			continue
		var cat = scr.call("catalog")
		if not (cat is Array):
			continue
		for e in cat:
			if not (e is Dictionary) or not e.has("id"):
				continue
			var fn := "build_" + String(e["id"])
			if not methods.has(fn) or _ids.has(e["id"]):
				continue
			# Konumsuz kitaplık öğeleri (bitki, ayrıntı: dogu/kuzey 0) yerleşmez; mahalle dokusunda kullanılır (KITS)
			var tur := String(e.get("tur", ""))
			if e.get("yama", false) or (tur in ["bitki", "ayrinti"] and float(e.get("dogu_m", 0.0)) == 0.0 and float(e.get("kuzey_m", 0.0)) == 0.0):
				KITS[String(e["id"])] = scr
				continue
			_ids[e["id"]] = true
			_catalog.append({"id": e["id"], "mod": base, "script": scr, "data": e,
				"perch_fn": "perches_" + String(e["id"]) if methods.has("perches_" + String(e["id"])) else ""})
	return _catalog


## Kaydın dünyadaki yeri: {pos: Vector3, yaw: float (radyan, yerel −z'nin dünya yönü), k, r}
static func place_of(e: Dictionary) -> Dictionary:
	var data: Dictionary = e["data"]
	var id := String(e["id"])
	var fix: Dictionary = YER.get(id, {})
	var real := Vector2(float(data.get("dogu_m", 0.0)), float(data.get("kuzey_m", 0.0)))
	if fix.has("e"):
		real = Vector2(float(fix["e"]), float(fix["n"]))
	var w := CityGeo.real_to_world(real)
	var brg := deg_to_rad(float(data.get("yon_derece", 0.0)))
	var dirr := Vector2(sin(brg), cos(brg))
	var dw := CityGeo.real_to_world(real + dirr * 20.0) - w
	if fix.has("lm") and World1453.LANDMARKS.has(fix["lm"]):
		var lm: Vector3 = World1453.LANDMARKS[fix["lm"]]
		w = Vector2(lm.x, lm.z)
	if fix.has("x"):
		w = Vector2(float(fix["x"]), float(fix["z"]))
	w += Vector2(float(fix.get("dx", 0.0)), float(fix.get("dz", 0.0)))
	var yaw := atan2(-dw.x, -dw.y) + deg_to_rad(float(fix.get("yaw", 0.0)))
	if fix.has("yaw_abs"):
		yaw = float(fix["yaw_abs"])
	var k := float(fix.get("k", K_TUR.get(String(data.get("tur", "anit")), 0.5)))
	var s: Vector3 = data.get("gercek_olcu", Vector3(20, 10, 20))
	var r := maxf(s.x, s.z) * k * 0.5
	# Taban: küçük yapıda dört köşenin ve ortanın en alçağı (yamaçta havada kalmaz; yukarı yanı zemine gömülür); büyük
	# yapıda (r > 25 m) ortanca (kıyıya taşan bir köşe bütün yapıyı denize indirmesin)
	var hs: Array = []
	var u := Vector2(cos(-yaw), sin(-yaw))
	for o: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var q := w + Vector2(u.x * o.x * s.x * k * 0.45 - u.y * o.y * s.z * k * 0.45, u.y * o.x * s.x * k * 0.45 + u.x * o.y * s.z * k * 0.45)
		hs.append(World1453.surface_h(q.x, q.y))
	hs.sort()
	var y: float = hs[2] if r > 25.0 else hs[0]
	return {"pos": Vector3(w.x, y - 0.03 + float(fix.get("dy", 0.0)), w.y), "yaw": yaw, "k": k, "r": r}


# ---------------------------------------------------------------- kurulum

## Dünyaya bağlar (World1453.build): f dünyanın SiegeField'i (yerel = dünya koordinatı)
static func attach(f: Node3D) -> IstSehir:
	if not enabled:
		return null
	var s := IstSehir.new()
	s.name = "IstSehir"
	s.field = f
	s.keep = (f.get("keep") as Array).duplicate() if f.get("keep") != null else []
	f.add_child(s)
	s._place_all()
	LoadingScreen.nabiz("sehir1_doku")
	s._doku()
	active = s
	return s


func _region() -> String:
	return String(field.get("region_name")) if field and field.get("region_name") != null else ""


func _blocked(p: Vector3, r: float) -> bool:
	for kr: Rect2 in keep:
		if kr.grow(r * 0.7).has_point(Vector2(p.x, p.z)):
			return true
	return false


func _place_all() -> void:
	var t0 := Time.get_ticks_usec()
	for e: Dictionary in catalog_all():
		LoadingScreen.nabiz("sehir1_yer")
		var id := String(e["id"])
		var fix: Dictionary = YER.get(id, {})
		if _skipped(id, String(e["mod"]), _region()):
			continue
		var pl := place_of(e)
		var p: Vector3 = pl["pos"]
		var tur := String((e["data"] as Dictionary).get("tur", ""))
		if World1453.is_water(p.x, p.z) and tur != "liman" and not fix.get("water_ok", false):
			continue
		if _blocked(p, float(pl["r"])):
			continue
		var holder := Node3D.new()
		holder.name = "Ist_" + id
		holder.position = p
		holder.rotation.y = float(pl["yaw"])
		holder.set_meta("ist_id", id)
		add_child(holder)
		var it := {"id": id, "script": e["script"], "pos": p, "yaw": pl["yaw"], "k": pl["k"], "r": pl["r"],
			"have": [null, null, null], "holder": holder, "data": e["data"], "mod": e["mod"]}
		items.append(it)
		# Uzak siluet hemen (ucuz): her yerden bakınca şehir boşluksuz
		_build(it, 2)
		_perch_pad(it)
	print("ISTSEHIR yer=%d kur_ms=%.1f" % [items.size(), (Time.get_ticks_usec() - t0) / 1000.0])


const DEPO := preload("res://scripts/world/ist/v2_depo.gd")
const OGE := preload("res://scripts/world/ist/oge_kayit.gd")
func _build(it: Dictionary, lod: int, bol := false) -> void:
	LoadingScreen.nabiz("sehir_289")
	if it["have"][lod] != null:
		return
	# Açık dünya P7: giden şehrin aynı öğesi pişmiş hâlde depodaysa yalnız yerine takılır (v2_depo.gd)
	DEPO.imza(it)
	var dpo := DEPO.al(it, lod)
	if dpo != null:
		dpo.set_meta("depo", true)
		(it["holder"] as Node3D).add_child(dpo)
		it["have"][lod] = dpo
		_show(it)
		return
	if v2 and lod == 2:
		OGE.iste(it, 2, true)      # uzak katman: anıt yerleştirilirken (arazisi o andaki hâliyle imzada)
	if it.has("kayit"):
		var kn := OGE.ser(it, lod)
		if kn != null:
			it["have"][lod] = kn
			_show(it)
			return
	if lod == 0 and it.has("pis_n"):
		_pis(it)
		return
	if lod == 0 and (it.has("sub") or (bol and v2 and _pencereli(it))):
		_pencere_is(it)
		return
	# Ön-pişirilmiş katman (v2: açılışta kurulmuş, ağaçtan ayrık bekler): yalnız ağaca bağlanır
	if it.has("pre") and it["pre"][lod] != null:
		var t1 := Time.get_ticks_usec()
		var pn: Node3D = it["pre"][lod]
		it["pre"][lod] = null
		(it["holder"] as Node3D).add_child(pn)
		it["have"][lod] = pn
		_show(it)
		var bms := (Time.get_ticks_usec() - t1) / 1000.0
		stats["bagla_ms_max"] = maxf(float(stats.get("bagla_ms_max", 0.0)), bms)
		_cost["%s/%d" % [String(it.get("mod", "")), lod]] = bms
		return
	var n := Node3D.new()
	n.name = "L%d" % lod
	(it["holder"] as Node3D).add_child(n)
	var t0 := Time.get_ticks_usec()
	if it.has("make"):
		(it["make"] as Callable).call(n, lod)
	else:
		if v2:
			n.set_meta("zemin", _yama_yer(it["pos"], float(it["yaw"])))      # düzlüğün dışına taşan parça kendi yerinin zeminine oturur
		if it.has("gm"):
			# G24: gövde G-model (aşağıda, paletten ve kurşundan SONRA); kurucunun yerine zemin eteği
			_gm_etek(n, it, lod)
		elif it.has("gm_parca"):
			# G24: bileşik anıt: kurucu, değişen parçası olmadan (modülün govdesiz bayrağı yalnız bu çağrıda)
			_gm_govdesiz(String(it["id"]), true)
			(it["script"] as GDScript).call("build_" + String(it["id"]), n, float(it["k"]), lod)
			_gm_govdesiz(String(it["id"]), false)
		else:
			(it["script"] as GDScript).call("build_" + String(it["id"]), n, float(it["k"]), lod)
		if v2 and MANASTIR.has(String(it["id"])):
			var mv: Vector2 = MANASTIR[String(it["id"])]
			ESER.manastir(n, lod, mv.x, mv.y, String(it["id"]).hash())
	LoadingScreen.nabiz("sehir_kur")
	if v2 and lod <= 1:
		_temel(n, it)
	if v2 and not it.has("hat") and String(it.get("mod", "")) != "doku":
		_kursun(n)
	if v2 and _paletli(it):
		# ÇEVRE-4: eser paleti (kalite notu 21; sehir_eser.gd başındaki tablo)
		stats["palet_n"] = int(stats.get("palet_n", 0)) + ESER.palet(n)
	if it.has("gm"):
		# G24: model kurşun ve palet geçişlerinden sonra eklenir (dokusu kararmasın; DÜZELTME 3); pişirmeye girmez
		GModel.kur(n, String((it["gm"] as Dictionary)["ad"]), it["gm_hedef"], lod)
		LoadingScreen.nabiz("sehir_gmodel")
	elif it.has("gm_parca"):
		for pr: Array in it["gm_parca"]:
			GModel.kur(n, String(pr[0]), pr[1], lod)
			LoadingScreen.nabiz("sehir_gmodel")
	if v2 and lod == 0 and it.has("glen"):
		var hw0 := float(IstSurlar.dims(K_SUR)["HW"])
		_kapi_gecit(n, hw0 - 0.35, hw0 + 0.35)
	elif v2 and lod == 0 and it.has("hat") and it.has("len"):
		_kapi_gecit_hat(it, n)
	var t_kur := Time.get_ticks_usec()
	if bol and v2 and lod == 0:
		# Zaman dilimi (kalite notu 8 / görev 7): yakın katmanın kurulması ve pişirilmesi iki ayrı iş (ayrı karelerde)
		n.visible = false
		it["pis_n"] = n
		var kms := (Time.get_ticks_usec() - t0) / 1000.0
		_cost["%s/0" % String(it.get("mod", ""))] = kms
		_yavas_say(it, "0k", kms, 0.0)
		return
	if lod > 0:
		_bake_lod(n, lod >= 2)
		LoadingScreen.nabiz("sehir_pis")
		if v2:
			_cizgisiz(n)
		for c in n.find_children("*", "GeometryInstance3D", true, false):
			c.set_meta("no_walk", true)
		# Orta/uzak katmanın çarpışması yok: gizliyken de fizikte duran kaba kütleler (dolu kule bloğu, kapısız
		# gövde) lod 0'ın kapılarını ve yürüme yollarını kapatıyordu (sur üstü yürüyüş sınamasında bulundu)
		if v2:
			for c in n.find_children("*", "CollisionObject3D", true, false):
				c.get_parent().remove_child(c)
				c.free()
	elif v2:
		# v2 yakın katman: görüntü doku başına pişirilir (çizim sayısı), çarpışma gövdeleri olduğu gibi kalır
		_bake_lod(n, false)
	_sur_tas(it, n)
	# Süre: kurma + pişirme (tek işin toplamı; ISTYAVAS)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var pis_ms := (Time.get_ticks_usec() - t_kur) / 1000.0
	stats["kur_ms_max"] = maxf(stats["kur_ms_max"], ms)
	stats["kur_n"] += 1
	_cost["%s/%d" % [String(it.get("mod", "")), lod]] = ms
	_yavas_say(it, str(lod), ms, pis_ms)
	it["have"][lod] = n
	_show(it)
	if v2 and lod == 2:
		OGE.yaz(it, 2, n)


## Yamaçta temel: kurucular yapıyı düz yere kurar; arazi yapının bir köşesinde alçalınca duvar, kule ve basamağın altı boş
## kalıyor, yanından geçen öbür yanı görüyordu (deniz surunun kuleleri suyun 1 m üstünde duruyordu). Yere basan her kutunun
## altına aynı malzemeyle, toprağın içine kadar inen temel eklenir. İçinden geçilen boşluklara dokunmaz: döşeme altı 2 m'den
## yüksekse (köprü, tonoz) boş kalır.
const TEMELSIZ := ["gemiler", "hayat", "doku"]

func _temel(n: Node3D, it: Dictionary) -> void:
	var id := String(it["id"])
	if String(it.get("mod", "")) in TEMELSIZ or id.begins_with("hub_") or id == "kopru":
		return
	var t0 := Time.get_ticks_usec()
	var hx := (it["holder"] as Node3D).transform
	var ek: Array = []
	for c in n.find_children("*", "StaticBody3D", true, false):
		if c.get_child_count() < 2 or not (c.get_child(0) is MeshInstance3D):
			continue
		var cs := c.get_child(1) as CollisionShape3D
		if cs == null or not (cs.shape is BoxShape3D):
			continue
		var s: Vector3 = (cs.shape as BoxShape3D).size
		var dar := minf(s.x, s.z)
		if s.x * s.z < (12.0 if s.y < 0.25 else 0.5) or dar < 0.3:
			continue
		var b := c as StaticBody3D
		var x := b.transform
		var q := b.get_parent()
		while q != null and q != n:
			if q is Node3D:
				x = (q as Node3D).transform * x
			q = q.get_parent()
		var dip := x.origin.y - s.y * 0.5
		if dip > 0.12 or dip < -9.0 or x.basis.y.y < 0.99:
			continue
		x = hx * x
		var dus := 0.0
		var nx := ceili(s.x / 14.0)
		var nz := ceili(s.z / 14.0)
		for i in nx + 1:
			for j in nz + 1:
				if i > 0 and i < nx and j > 0 and j < nz:
					continue
				var w := x * Vector3((float(i) / nx - 0.5) * s.x * 0.97, -s.y * 0.5, (float(j) / nz - 0.5) * s.z * 0.97)
				dus = maxf(dus, w.y - IstGeo.h(w.x, w.z))
		if dus < 0.3 or dus > (2.0 if s.y < 1.5 and dar > 1.5 else 6.0) or (dip < -2.5 and (s.y < 3.0 or dus < 1.0)):
			continue
		if s.y < 3.0 and IstGeo.su(x.origin.x, x.origin.z):      # su üstünde kayık ve iskele: dalganın çukuru kadar
			if s.x * s.z < 12.0:
				continue
			dus = minf(dus, 0.9)
		ek.append([b, s, dus])
	for e: Array in ek:
		var b := e[0] as StaticBody3D
		var s: Vector3 = e[1]
		var boy := float(e[2]) + 0.4
		var t := Props.solid(b.get_parent() as Node3D, Vector3(s.x - 0.03, boy, s.z - 0.03), Vector3.ZERO, Color.WHITE)
		t.transform = b.transform * Transform3D(Basis(), Vector3(0, -(s.y + boy) * 0.5 + 0.02, 0))
		(t.get_child(0) as MeshInstance3D).material_override = (b.get_child(0) as MeshInstance3D).material_override
		for mt: StringName in b.get_meta_list():
			t.set_meta(mt, b.get_meta(mt))
	stats["temel_n"] = int(stats.get("temel_n", 0)) + ek.size()
	stats["temel_ms_max"] = maxf(float(stats.get("temel_ms_max", 0.0)), (Time.get_ticks_usec() - t0) / 1000.0)
	stats["temel_ms"] = float(stats.get("temel_ms", 0.0)) + (Time.get_ticks_usec() - t0) / 1000.0


## Eser paletine giren öğeler: surlar, sur kapıları (SUR-4), ordugâh, gemiler, yaşam ve hub (bölümün kendi şehri) hariç
const PALETSIZ := ["surlar", "surlar_kapi", "surlar_ayrinti", "marmara_sur", "marmara_kit", "halic_sur", "galata_sur",
	"ordugah", "gemiler", "hayat"]

func _paletli(it: Dictionary) -> bool:
	if it.has("hat") or it.has("glen") or it.get("tek", false):
		return false
	var mod := String(it.get("mod", ""))
	if String(it.get("id", "")) in ["hub_sehir", "hub_saray", "zincir"]:
		return false
	for p: String in PALETSIZ:
		if mod.begins_with(p):
			return false
	return true


## İkinci iş: bekleyen yakın katmanın pişirilmesi ve gösterilmesi
func _pis(it: Dictionary) -> void:
	var n: Node3D = it["pis_n"]
	it.erase("pis_n")
	if not is_instance_valid(n):
		return
	var t0 := Time.get_ticks_usec()
	_bake_lod(n, false)
	_sur_tas(it, n)
	n.visible = true
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	_cost["%s/0" % String(it.get("mod", ""))] = ms
	_yavas_say(it, "0p", ms, ms)
	it["have"][0] = n
	_show(it)


## Pencereyle (kurucunun x penceresi) kurulan uzun sur dilimleri: kara suru (IstSurlar) ve deniz surları (IstMk)
const PENCERE_M := 7.0

func _pencereli(it: Dictionary) -> bool:
	if not it.has("hat") or not it.has("len"):
		return false
	var kur := String(HAT.get(String(it["hat"]), {}).get("kur", ""))
	return kur == "kara" or it.get("mk", false)


## Yakın katmanın bir penceresi (kur + pişir); hepsi bitince katman görünür olur
func _pencere_is(it: Dictionary) -> void:
	var L := float(it["len"])
	var N := maxi(1, ceili(L / PENCERE_M))
	if not it.has("sub"):
		var n0 := Node3D.new()
		n0.name = "L0"
		n0.visible = false
		(it["holder"] as Node3D).add_child(n0)
		it["sub"] = {"n": n0, "i": 0, "N": N}
	var sb: Dictionary = it["sub"]
	var i := int(sb["i"])
	var t0 := Time.get_ticks_usec()
	var x0 := -1e9 if i == 0 else -L * 0.5 + L * i / N
	var x1 := 1e9 if i == N - 1 else -L * 0.5 + L * (i + 1) / N
	var w := Node3D.new()
	w.name = "W%d" % i
	(sb["n"] as Node3D).add_child(w)
	IstSurlar.pencere = Vector2(x0, x1)
	IstMk.pencere = Vector2(x0, x1)
	(it["make"] as Callable).call(w, 0)
	IstSurlar.pencere = Vector2(-1e9, 1e9)
	IstMk.pencere = Vector2(-1e9, 1e9)
	_temel(w, it)
	_kapi_gecit_hat(it, w)
	_bake_lod(w, false)
	_sur_tas(it, w)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	_cost["%s/0" % String(it.get("mod", ""))] = ms
	_yavas_say(it, "0w", ms, 0.0)
	if ms > float(stats.get("pencere_ms", 0.0)):
		stats["pencere_ms"] = ms
		stats["pencere_en"] = "%s i=%d/%d" % [String(it["id"]), i, N]
	sb["i"] = i + 1
	if i + 1 >= N:
		it.erase("sub")
		(sb["n"] as Node3D).visible = true
		it["have"][0] = sb["n"]
		_show(it)


func _yavas_say(it: Dictionary, lk: String, ms: float, pis_ms: float) -> void:
	stats["kur_ms_max"] = maxf(stats["kur_ms_max"], ms)
	if ms <= 6.0:
		return
	if not stats.has("yavas"):
		stats["yavas"] = {}
	var mk := String(it["mod"])
	if mk == "v2":
		mk = String(it["id"]).get_slice("_", 0)
	elif mk == "doku":
		mk = "doku_" + String(it["id"]).get_slice("_", 1)
	var key := "%s/%s" % [mk, lk]
	stats["yavas"][key] = maxf(float(stats["yavas"].get(key, 0.0)), ms)
	if not stats.has("yavas_pis"):
		stats["yavas_pis"] = {}
	stats["yavas_pis"][key] = maxf(float(stats["yavas_pis"].get(key, 0.0)), pis_ms)


## SUR-4: sur dilimlerinin, köşe kulelerinin ve sur kapılarının "ashlar" desenli yüzeyleri pişirmeden sonra sur taşı
## gölgelendiricisine çevrilir (sur_doku.gd: opus mixtum; deniz surları kaba-gri, Galata kesme taş)
const SUR_MOD := ["surlar", "surlar_kapi", "marmara_sur", "halic_sur", "halic_kapi", "galata_sur"]

func _sur_tas(it: Dictionary, n: Node3D) -> void:
	if not v2 or n == null:
		return
	var hat := String(it.get("hat", it.get("kapi_hat", "")))
	if hat == "" and not String(it.get("mod", "")) in SUR_MOD:
		return
	if hat == "" and String(it.get("mod", "")) == "galata_sur":
		hat = "galata_suru"
	elif hat == "" and String(it.get("mod", "")).begins_with("halic"):
		hat = "halic_suru"
	stats["sur_tas_n"] = int(stats.get("sur_tas_n", 0)) + SURDOKU.uygula(n, SURDOKU.tur_of(hat))


## Deniz surları: yürüme yolu kule tepelerine basamakla çıkar; kule tepe korkuluğu yolu enine kesiyordu
func _kapi_gecit_hat(it: Dictionary, n: Node3D) -> void:
	var kur := String(HAT.get(String(it["hat"]), {}).get("kur", ""))
	if not kur in ["marmara", "halic"]:
		return
	var dm := IstMarmaraSur.dims(K_SUR)
	var hh := float(dm["H"])
	var top := float(dm["TH"])
	if kur == "halic" and absf(float(it["len"]) - float(IstHalicSur.dims(K_SUR)["L"])) < 0.05:
		hh = float(IstHalicSur.dims(K_SUR)["H"])
		top = hh + float(IstHalicSur.dims(K_SUR)["TH"])
	var lo_y := float(it["walk"]) - float(it["pos"].y) - hh
	_kapi_gecit(n, hh + lo_y - 0.35, top + lo_y + 0.35)


## Kurşun kubbe ve çatılar (kalite notu 3; docs/ISTANBUL_GORUNUS.md: mat kurşun gri #6E7276): parçaların açık mavi-gri
## kurşun tonları güneş ve gök ışığında açık maviye kaçıyor, ufukta ev çatılarının arasında kayboluyordu. Mavimsi açık griler
## koyu kurşuna çevrilir, hafif metal parıltı (silüette seçilsin). Malzeme önbellekli (pişirmede tek yüzeyde birleşir).
static var _kursun_mat := {}
const KURSUN := Color("6a7078")          # ŞEHİR-3: #4C525A toon ışıkta lacivert-siyah görünüyordu (Khora, Pammakaristos)

func _kursun(n: Node3D) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si)
			if not (m is StandardMaterial3D):
				continue
			var sm := m as StandardMaterial3D
			if sm.vertex_color_use_as_albedo or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled:
				continue
			var col := sm.albedo_color
			if not (col.b >= col.r + 0.02 and col.s < 0.3 and col.get_luminance() > 0.38 and col.get_luminance() < 0.8):
				continue
			var key := sm.get_instance_id()
			if not _kursun_mat.has(key):
				var d := sm.duplicate() as StandardMaterial3D
				d.albedo_color = KURSUN.lerp(col, 0.1)
				d.rim_enabled = false
				d.metallic = 0.15
				d.metallic_specular = 0.5
				d.roughness = 0.55
				_kursun_mat[key] = d
			stats["kursun_n"] = int(stats.get("kursun_n", 0)) + 1
			# material_override yüzey başına malzemeden önce gelir
			if mi.material_override == m:
				mi.material_override = _kursun_mat[key]
			else:
				mi.set_surface_override_material(si, _kursun_mat[key])


## Kalite notu 16 (tam tepeden ve uzaktan siyah düz yüzeyler) — KÖK NEDEN: Props/Dressing malzemelerinin dış çizgi
## geçişi (next_pass: siyah, CULL_FRONT, grow, derinlik yazmaz). Uzakta (≥ 300 m) derinlik ara belleğinin çözünürlüğü
## ince levhanın (forum döşemesi 0,1 m, sarnıç tabanı, çatı levhası) üst yüzüyle büyütülmüş alt yüzünü ayıramaz:
## arka yüzlerin siyah çizgi kopyası üst yüzün önüne geçer (düz kenarlı yarım kara alanlar; yakında yok). Orta ve uzak
## katmanda dış çizgi zaten piksel altıdır: bu katmanların malzemelerinden söküldü (malzeme önbellekli).
static var _cizgisiz_mat := {}

static func _cizgisiz_of(m: Material) -> Material:
	if m == null:
		return m
	var vc := m is BaseMaterial3D and (m as BaseMaterial3D).vertex_color_use_as_albedo and not (m as BaseMaterial3D).vertex_color_is_srgb
	if m.next_pass == null and not vc:
		return m
	var key := m.get_instance_id()
	if not _cizgisiz_mat.has(key):
		var d := m.duplicate() as Material
		d.next_pass = null
		if vc:
			# pişmiş köşe rengi sRGB (albedo_color'dan): doğrusal sayılınca uzak katman yakınından açık görünüyordu
			(d as BaseMaterial3D).vertex_color_is_srgb = true
		_cizgisiz_mat[key] = d
	return _cizgisiz_mat[key]


static func _cizgisiz(n: Node) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		var gi := c as GeometryInstance3D
		if gi.material_override != null:
			gi.material_override = _cizgisiz_of(gi.material_override)
		var mesh: Mesh = null
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
			if mesh != null:
				for si in mesh.get_surface_count():
					var om := (gi as MeshInstance3D).get_surface_override_material(si)
					var sm := om if om != null else mesh.surface_get_material(si)
					if sm != null and _cizgisiz_of(sm) != sm:
						(gi as MeshInstance3D).set_surface_override_material(si, _cizgisiz_of(sm))
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh and (gi as MultiMeshInstance3D).multimesh.mesh:
			mesh = (gi as MultiMeshInstance3D).multimesh.mesh
			if gi.material_override == null:
				for si in mesh.get_surface_count():
					var sm := mesh.surface_get_material(si)
					if sm != null and sm.next_pass != null:
						# MultiMesh paylaşılan ağ: yüzey malzemesi yerine örnek başına geçersiz kılma (tek yüzeyli ağlarda)
						if mesh.get_surface_count() == 1:
							gi.material_override = _cizgisiz_of(sm)


## Uzak/orta katmanın ilkel parçaları tek ağa pişirilir (World1453.bake: doku başına bir yüzey; uzakta tek yüzey):
## yüzlerce çizim yerine bir iki. Çarpışma gövdeleri ve MultiMesh'ler olduğu gibi kalır.
func _bake_lod(n: Node3D, flat: bool) -> void:
	LoadingScreen.nabiz("sehir_592")
	var list: Array = []
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh != null and mi.visible and _bakeable(mi, n):
			list.append(mi)
	if list.size() < 3:
		return
	var holder := Node3D.new()
	var mi := World1453.bake(list, n, Transform3D.IDENTITY, holder, "Pismis", 0.05 if flat else 0.03, 0, flat, null, false, not (flat and v2), World1453.erteli)    # v2 uzak katmanı _yukari_normal'da yeniden dizilir: uzaklık ağı kalmaz
	holder.remove_child(mi)
	holder.free()
	if mi.mesh == null:
		mi.free()
		return
	for c: MeshInstance3D in list:
		c.get_parent().remove_child(c)
		c.queue_free()
	if v2:
		mi.lod_bias = 128.0
		if flat:
			# Uzak katman: gölge düşürmez (tam tepeden ve uzaktan forum döşemesi, sarnıç tabanı, çatı levhası gölge
			# haritasının kaba çözünürlüğünde simsiyah kalıyordu); yatay yüzlerin normali yukarı
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.mesh = _yukari_normal(mi.mesh)
	n.add_child(mi)


static func _yukari_normal(m: Mesh) -> Mesh:
	if m == null:
		return m
	var am := ArrayMesh.new()
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns = arr[Mesh.ARRAY_NORMAL]
		if not (ns is PackedVector3Array) or (ns as PackedVector3Array).size() != vs.size():
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			am.surface_set_material(si, m.surface_get_material(si))
			continue
		var nn: PackedVector3Array = ns
		var ia = arr[Mesh.ARRAY_INDEX]
		var idx: PackedInt32Array = ia if ia is PackedInt32Array else PackedInt32Array()
		var cnt := idx.size() if idx.size() > 0 else vs.size()
		for t in range(0, cnt - 2, 3):
			var a: int = idx[t] if idx.size() > 0 else t
			var b: int = idx[t + 1] if idx.size() > 0 else t + 1
			var c: int = idx[t + 2] if idx.size() > 0 else t + 2
			var fnrm := (vs[b] - vs[a]).cross(vs[c] - vs[a])
			var L := fnrm.length()
			if L < 1e-6:
				continue
			fnrm /= L
			if absf(fnrm.y) > 0.7:
				var up := fnrm if fnrm.y > 0.0 else -fnrm
				for v: int in [a, b, c]:
					if nn[v].y < 0.3:
						nn[v] = up
		arr[Mesh.ARRAY_NORMAL] = nn
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(si, m.surface_get_material(si))
	return am


## Pişiriciye girecek parça: gölgelendiricili, saydam, ışıklı, gizli ya da insan (Person) altındaki parçalar kalır
static func _bakeable(mi: MeshInstance3D, top: Node) -> bool:
	var cur: Node = mi
	while cur != null and cur != top:
		if cur is Person or (cur is Node3D and not (cur as Node3D).visible):
			return false
		# G24: G-model hiçbir katmanda pişmez (World1453.bake dokuyu ortalama renge indirir; DÜZELTME 1)
		if cur.has_meta("gmodel"):
			return false
		cur = cur.get_parent()
	for si in mi.mesh.get_surface_count():
		var m := mi.get_active_material(si)
		if m is ShaderMaterial:
			return false
		if m is BaseMaterial3D:
			var bm := m as BaseMaterial3D
			if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and bm.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				return false
			if bm.emission_enabled and bm.emission_energy_multiplier > 0.5:
				return false
			# Zaten köşe renkli pişmiş ağ (parçanın kendi Props.bake_static'i): World1453.bake köşe rengini malzemenin
			# beyaz albedo'suyla ezerdi (ŞEHİR-3: kara surlarında gri gürültü dokulu toprak şeritleri bembeyaz çıkıyordu)
			if bm.vertex_color_use_as_albedo:
				return false
	return true


## En ince kurulu katman görünür, ötekiler gizli (kurulmadan önce eskisi gizlenmez)
func _show(it: Dictionary) -> void:
	var want := int(it.get("want", 2))
	var best := -1
	for l in range(want, 3):
		if it["have"][l] != null:
			best = l
			break
	if best < 0:
		for l in range(want - 1, -1, -1):
			if it["have"][l] != null:
				best = l
				break
	for l in 3:
		var n: Node3D = it["have"][l]
		if n != null:
			n.visible = l == best
			# Çarpışma yalnız lod 0'da (görünmezken de dursun: üstünde duran oyuncu düşmesin, ama yalnız yakında kurulu)


func _cam_pos() -> Vector3:
	var vp := get_viewport()
	if vp == null:
		return Vector3.INF
	var cam := vp.get_camera_3d()
	if cam == null:
		return Vector3.INF
	return to_local(cam.global_position)


func _enter_tree() -> void:
	add_to_group("kurulum_akisi")


func _process(delta: float) -> void:
	var cp := _cam_pos()
	if cp == Vector3.INF:
		return
	_t -= delta
	if _t <= 0.0 or cp.distance_to(_last_cam) > 12.0:
		_t = 0.25
		_last_cam = cp
		_plan(cp)
	_sira_ilerle(BUDGET_US)


## Yükleme perdesi kalkmadan (GameState._akis_bitir): oyuncunun çevresindeki yakın katmanlar perde altında kurulur, en çok AKIS_MS (kalanı
## eskisi gibi oyunda akar). Perde kalkınca kurulurken 12b ilk 4 saniye saniyede 8 kareye düşüyordu; ilk çizimleri de Isitma'ya yetişmiyordu
const AKIS_MS := 3000

func akis_bitir() -> void:
	var cp := _cam_pos()
	if cp == Vector3.INF:
		return
	var son := Time.get_ticks_msec() + AKIS_MS
	_last_cam = cp
	_plan(cp)
	while not _queue.is_empty() and Time.get_ticks_msec() < son:
		LoadingScreen.nabiz("sehir")
		if _sira_ilerle(50000) > 0:
			Bekle.bosalt()
			OS.delay_usec(300)


## Sıradaki işler bütçe dolana dek; döner: ağı daha iş parçacığında birleşen hücre sayısı
func _sira_ilerle(butce: int) -> int:
	var t0 := Time.get_ticks_usec()
	var bekleyen: Array = []      # ağı iş parçacığında birleşen hücreler: sıradaki yerleri korunur
	while not _queue.is_empty() and Time.get_ticks_usec() - t0 < butce:
		var job: Array = _queue.front()
		# Ağır iş (önceki ölçümü bütçenin kalanını aşan) karenin başına ertelenir: aynı karede ikinci iş olmaz
		if Time.get_ticks_usec() - t0 > 0 and job[0] == "item":
			var key := "%s/%d" % [String(job[1]["mod"]), int(job[2])]
			if int(job[2]) == 0 and (job[1] as Dictionary).has("sub") and Time.get_ticks_usec() - t0 > 300:
				break
			if float(_cost.get(key, 0.0)) * 1000.0 > butce - (Time.get_ticks_usec() - t0) and Time.get_ticks_usec() - t0 > 300:
				break
		_queue.pop_front()
		if v2 and (job[0] == "cell" or job[0] == "ara") and not _on_hazir(job[1], 0 if job[0] == "cell" else 1):
			bekleyen.append(job)
			continue
		if job[0] == "item":
			var it: Dictionary = job[1]
			if int(it["want"]) <= int(job[2]):
				_build(it, int(job[2]), true)
				# pencereli/iki işli yakın katman: kalan iş bir sonraki karede (sıranın başında)
				if int(job[2]) == 0 and (it.has("sub") or it.has("pis_n")):
					_queue.push_front(job)
					break
		elif job[0] == "cell":
			_cell_up(job[1], true)
			# çarpışma bir sonraki karede (sıranın başında)
			if (job[1] as Dictionary).get("col_bekle", false):
				_queue.push_front(["cellcol", job[1]])
				break
		elif job[0] == "cellcol":
			_cell_col(job[1])
		elif job[0] == "ara":
			_ara_kur(job[1])
	if not bekleyen.is_empty():
		_queue = bekleyen + _queue
	elif _queue.is_empty() and _on_acik.is_empty():
		BIRLES.birak()
	return bekleyen.size()


## Hücrenin birleşik ağı (yakın: 0, ara: 1) iş parçacığında hazırlanır; hazırsa true. Eskiden ağ, hücre kurulurken ana iş parçacığında
## toplanıyordu: bölüm açıldıktan sonraki ilk saniyelerde her kareye 30-60 ms biniyordu
const BIRLES := preload("res://scripts/world/ist/ag_birlestir.gd")
const Bekle := preload("res://scripts/veri/bekle.gd")
const ON_EN := 8                  # aynı anda en çok bu kadar hücre hazırlanır
var _on_acik: Array = []

func _on_hazir(c: Dictionary, lod: int) -> bool:
	if (c["up"] and lod == 0) or (lod == 1 and (c.has("ara") or not c.has("orta") or (_orta[c["orta"]]["mi"] as Array).is_empty())):
		return true
	_on_acik = _on_acik.filter(func(b: BIRLES) -> bool: return not b.bitti())
	var on: Dictionary = c.get_or_add("on", {})
	if not on.has(lod):
		if _on_acik.size() >= ON_EN:
			return false
		var b := _birles(c["groups"], lod, c["c"])
		on[lod] = b
		b.basla()
		_on_acik.append(b)
	return (on[lod] as BIRLES).bitti()


func _on_al(c: Dictionary, lod: int) -> BIRLES:
	var on: Dictionary = c.get("on", {})
	var b: BIRLES = on.get(lod)
	on.erase(lod)
	return b


func _plan(cp: Vector3) -> void:
	_queue.clear()
	var jobs: Array = []
	for it: Dictionary in items:
		if it.get("tek", false):
			continue
		var p: Vector3 = it["pos"]
		var d := Vector3(p.x - cp.x, (p.y - cp.y) * 1.3, p.z - cp.z).length() - float(it["r"])
		var r1 := float(it.get("r1", R1))
		var want := 0 if d < R0 else (1 if d < r1 else 2)
		it["want"] = want
		# Boşalt: payın ötesindeki ince katmanlar (yarım kalmış yakın katman da)
		if d > R0 + HYST and want > 0:
			for kk: String in ["pis_n", "sub"]:
				if it.has(kk):
					var pn0 = it[kk] if kk == "pis_n" else it[kk]["n"]
					it.erase(kk)
					if is_instance_valid(pn0):
						(pn0 as Node).queue_free()
		for l in 2:
			var lim := R0 if l == 0 else r1
			if it["have"][l] != null and d > lim + HYST and want > l:
				if it.has("pre"):
					# ön-pişirilmiş: ağaçtan ayrılır, bellekte bekler (yeniden yaklaşınca kurulmaz, bağlanır)
					var on: Node3D = it["have"][l]
					on.get_parent().remove_child(on)
					it["pre"][l] = on
				else:
					(it["have"][l] as Node3D).queue_free()
				it["have"][l] = null
		if want == 2 and it.get("no2", false):
			_show(it)
			continue
		if it["have"][want] == null:
			jobs.append([d, ["item", it, want]])
			if want == 0 and it["have"][1] == null:
				jobs.append([d - 0.1, ["item", it, 1]])
		_show(it)
	for c: Dictionary in _cells0:
		var cc: Vector3 = c["c"]
		var d := Vector2(cc.x - cp.x, cc.z - cp.z).length() + maxf(0.0, cp.y - cc.y - 20.0) * 1.5
		if d < 150.0 and not c["up"]:
			jobs.append([d, ["cell", c]])
		elif c.get("col_bekle", false):
			jobs.append([d - 1000.0, ["cellcol", c]])
		elif d > 210.0 and c["up"]:
			_cell_down(c)
		if d > 360.0:
			c.erase("on")              # hazırlanıp kullanılmamış ağ
	for o: Dictionary in _orta.values():
		var oc: Vector3 = o["c"]
		var d := Vector2(oc.x - cp.x, oc.z - cp.z).length() + maxf(0.0, cp.y - oc.y - 20.0) * 1.5
		if d < ORTA_BAS + 80.0:
			for c: Dictionary in o["alt"]:
				if not c.has("ara"):
					jobs.append([d - 40.0, ["ara", c]])
		elif d > ORTA_BAS + 170.0:
			_orta_kapa(o)
	jobs.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for j: Array in jobs:
		_queue.append(j[1])


# ---------------------------------------------------------------- evler (CityHouses'ın yerine)

const CELL0 := 48.0
const CELL1 := 144.0
const CELL2 := 432.0          # 3 × CELL1 = 9 × CELL0: katman hücreleri iç içe oturur (ORTA_BAS notu)
const NEAR := 70.0
const MID := 430.0
static var houses_on := true
## Bütün İstanbul 1453 katmanını kapatır (ÖNCE kareleri ve karşılaştırma için)
static var enabled := false            # eski dünyada (World1453) KAPALI: v2 kendi girişinden (attach_v2) açar

## CityHouses.build'in yerine: aynı ev listesi (CityPlan), aynı yerler, mektup bölümünün ev dili. true dönerse
## CityHouses kendi evlerini kurmaz.
static func houses(parent: Node3D, list: Array, surf: Callable, free: Callable, nd: Dressing) -> bool:
	if not houses_on or not enabled:
		return false
	var host: IstSehir = null
	for c in parent.get_children():
		if c is IstSehir:
			host = c
	if host == null:
		host = IstSehir.new()
		host.name = "IstEvler"
		parent.add_child(host)
	var sf: Node = parent
	while sf != null and not (sf is SiegeField):
		sf = sf.get_parent()
	var region := String(sf.get("region_name")) if sf else ""
	var foot := footprints(region)
	var free2 := func(x: float, z: float, m: float) -> bool:
		for fp: Vector3 in foot:
			if Vector2(x - fp.x, z - fp.z).length() < fp.y + m:
				return false
		return free.call(x, z, m)
	host._houses(list, surf, free2, nd)
	return true


## Parçaların tabanları (dünya x, yarıçap, z): evler ve doku bunlara girmez
static func footprints(region: String) -> Array:
	var out: Array = []
	for e: Dictionary in catalog_all():
		if _skipped(String(e["id"]), String(e["mod"]), region):
			continue
		var pl := place_of(e)
		var p: Vector3 = pl["pos"]
		out.append(Vector3(p.x, float(pl["r"]) + 2.0, p.z))
	return out


func _houses(list: Array, surf: Callable, free: Callable, nd: Dressing) -> void:
	var t0 := Time.get_ticks_usec()
	var g0 := {}           # Vector2i hücre → {"v|tip": [xf]}
	var g1 := {}
	var g2 := {}
	var n := 0
	for h: Dictionary in list:
		var c: Vector2 = h["c"]
		var v: int = int(h.get("v", 0)) % IstEvler.variant_count()
		var dm := IstEvler.dims(v)
		var r := maxf(dm.x, dm.z) * 0.5
		if not free.call(c.x, c.y, r + 2.0):
			continue
		var away: Vector2 = h["away"]
		var yaw := atan2(-away.x, -away.y)            # yerel +z (cephe) sokağa
		var st := LowPoly.seat(c.x, c.y, r * 0.85, r * 0.85, surf)
		var y := st.x - 0.02
		# Yamaçta evin altında taş kaide: gövde zemine kadar iner (havada kalmaz)
		var tip := "dukkan" if (hash(Vector2i(int(c.x), int(c.y))) % 5 < 2 and dm.x >= 6.0) else "sira"
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, y, c.y))
		var key := "ev|%d|%s" % [v, tip]
		for pair: Array in [[g0, CELL0], [g1, CELL1], [g2, CELL2]]:
			var g: Dictionary = pair[0]
			var ck := Vector2i(floori(c.x / pair[1]), floori(c.y / pair[1]))
			if not g.has(ck):
				g[ck] = {}
			if not g[ck].has(key):
				g[ck][key] = []
			g[ck][key].append(xf)
		if st.y > 0.3:
			_plinth(xf, dm, st.y)
		if n % 4 == 0:
			var f := c - away * (dm.z * 0.5 + 0.08)
			nd.at(Vector3(f.x, y + 2.3, f.y), yaw).glow(Vector3(0.1, 0.45, 0.32), Vector3.ZERO, Color("ffc870"))
		n += 1
	nd.at(Vector3.ZERO)
	# Uzak (lod 2) ve orta (lod 1): hemen; yakın (lod 0): ağı yaklaşınca pişirilir
	_layers(g0, g1, g2)
	LoadingScreen.nabiz("sehir1_katman")
	print("ISTEVLER ev=%d hucre=%d kur_ms=%.1f" % [n, _cells0.size(), (Time.get_ticks_usec() - t0) / 1000.0])
	# Başlangıçta oyuncunun yakınındaki hücreler eşzamanlı (yükleme: bölge merkezi)
	var rp := Vector3.ZERO
	var sf := get_parent()
	while sf != null and not (sf is SiegeField):
		sf = sf.get_parent()
	if sf is SiegeField:
		rp = (sf as Node3D).transform.affine_inverse().origin
	var ilk: Array = _cells0.filter(func(c: Dictionary) -> bool: return Vector2(c["c"].x - rp.x, c["c"].z - rp.z).length() < 110.0)
	if v2:
		for c: Dictionary in ilk:
			var b := _birles(c["groups"], 0, c["c"])
			c["on"] = {0: b}
			b.basla()
	for c: Dictionary in ilk:
		LoadingScreen.nabiz("sehir1_hucre")
		_cell_up(c)
	LoadingScreen.nabiz("sehir1_hucre_son")


## Hücre grupları → katmanlar: uzak ve orta MultiMesh hemen, yakın hücreler akışla (_cell_up)
func _layers(g0: Dictionary, g1: Dictionary, g2: Dictionary) -> void:
	for ck: Vector2i in g2:
		for key: String in g2[ck]:
			var m2 := _mesh_for(key, 2)
			if m2:
				_mm(m2, g2[ck][key]).visibility_range_begin = MID
	for ck: Vector2i in g1:
		for key: String in g1[ck]:
			var mm := _mm(_mesh_for(key, 1), g1[ck][key])
			mm.visibility_range_begin = NEAR
			mm.visibility_range_end = MID if key.begins_with("ev|") else MID * 0.75
	for ck: Vector2i in g0:
		var cx := (ck.x + 0.5) * CELL0
		var cz := (ck.y + 0.5) * CELL0
		var cell := {"c": Vector3(cx, _hh(cx, cz), cz), "groups": g0[ck], "mm": [], "col": null, "up": false}
		_cells0.append(cell)


## Grup anahtarı: "ev|örnek|tip" ya da "ag|tür" (IstBitki ağacı)
func _mesh_for(key: String, lod: int) -> Mesh:
	LoadingScreen.nabiz("sehir_923")
	var p := key.split("|")
	if key == "kaide":
		if _kaide_mesh == null:
			_kaide_mesh = _unit_box(Color("d8ccb8"), "ashlar")
		return _kaide_mesh
	if key == "tas":
		if lod >= 2:
			return null
		if _tas_mesh == null:
			_tas_mesh = _unit_box(Color("b8ae9c"), "flagstone")
		return _tas_mesh
	if p[0] == "ev":
		return IstEvModel.uzak_ag(int(p[1]), p[2], lod)          # G29: model evin uzak ağı modelin rengine boyanır
	if p.size() > 1 and KITS.has(p[1]):
		LoadingScreen.nabiz("sehir_agac")
		var tm: Mesh = (KITS[p[1]] as GDScript).call("tree_mesh", p[1], lod)
		LoadingScreen.nabiz("sehir_agac_son")
		return tm
	return null


func _shapes_for(key: String) -> Array:
	var p := key.split("|")
	if p[0] == "ev":
		return IstEvler.shapes(int(p[1]), p[2])
	var cy := CylinderShape3D.new()
	cy.radius = 0.25
	cy.height = 2.0
	return [[cy, Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0))]]


## Yamaçta evin altındaki taş kaide (yalnız eğimli yerde)
func _plinth(xf: Transform3D, dm: Vector3, drop: float) -> void:
	var b := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(dm.x, drop + 0.4, dm.z)
	b.mesh = bm
	b.transform = xf * Transform3D(Basis.IDENTITY, Vector3(0, -(drop + 0.4) * 0.5 + 0.2, 0))
	b.material_override = Props.mat(Color("d8ccb8"), 0.0, false, "ashlar")
	b.visibility_range_end = MID
	add_child(b)


func _mm(m: Mesh, xfs: Array) -> MultiMeshInstance3D:
	var c := Vector3.ZERO
	for x: Transform3D in xfs:
		c += x.origin
	c /= xfs.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = xfs.size()
	var local: Array = []
	for i in xfs.size():
		var lx := Transform3D((xfs[i] as Transform3D).basis, (xfs[i] as Transform3D).origin - c)
		local.append(lx)
		mm.set_instance_transform(i, lx)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = c
	mi.set_meta("no_walk", true)
	mi.set_meta("xforms", local)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Yakın hücre: tam ayrıntılı ev ağı (MultiMesh) ve evlerin çarpışması
func _cell_up(c: Dictionary, bol := false) -> void:
	if c["up"]:
		return
	c["up"] = true
	var t0 := Time.get_ticks_usec()
	if v2:
		# v2: evler, kaideler ve sokak taşları hücre başına tek ağ (malzeme başına bir yüzey); ağaçlar MultiMesh
		var mi := _merge_groups(c["groups"], 0, c["c"], false, _on_al(c, 0))
		if mi:
			mi.visibility_range_end = NEAR
			c["mm"].append(mi)
			if IstEvModel.etkin == false:
				_kutu(mi, c["c"], CELL0)
	for key: String in c["groups"]:
		if not (v2 and (_mergeable(key) or IstEvModel.model_mi(key))):          # G29: model evler ev_model.gd'nin MultiMesh'inde
			var mm := _mm(_mesh_for(key, 0), c["groups"][key])
			mm.visibility_range_end = NEAR
			c["mm"].append(mm)
			if c.has("orta"):
				_kutu(mm, c["c"], CELL0)
	if c.has("orta"):
		for n: GeometryInstance3D in c["mm"]:
			n.visible = _orta[c["orta"]]["hazir"]
		for n: GeometryInstance3D in c.get("ara", []):
			n.visibility_range_begin = NEAR
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	_hucre_say("ev_gorsel", ms)
	if v2 and bol:
		# çarpışma ayrı işte (sonraki kare; ŞEHİR-3 zaman dilimi): _plan bekleyen hücreyi öne alır
		c["col_bekle"] = true
	else:
		LoadingScreen.nabiz("sehir_hucre_carp")
		_cell_col(c)


## Hücrenin ev/kaide/taş çarpışması: gövde şekiller eklendikten SONRA ağaca bağlanır (ağaçtaki gövdeye her şekil
## eklenişi fizik sunucusunu güncelliyordu)
func _cell_col(c: Dictionary) -> void:
	c.erase("col_bekle")
	if not c["up"] or c["col"] != null:
		return
	var t0 := Time.get_ticks_usec()
	var body := StaticBody3D.new()
	body.name = "EvCarpisma"
	for key: String in c["groups"]:
		if key == "kaide" or key == "tas":
			for xf: Transform3D in c["groups"][key]:
				var bcs := CollisionShape3D.new()
				var bb := BoxShape3D.new()
				bb.size = xf.basis.get_scale()
				bcs.shape = bb
				bcs.transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
				body.add_child(bcs)
			continue
		var shp := _shapes_for(key)
		for xf: Transform3D in c["groups"][key]:
			for s: Array in shp:
				var cs := CollisionShape3D.new()
				cs.shape = s[0]
				cs.transform = xf * (s[1] as Transform3D)
				body.add_child(cs)
	add_child(body)
	c["col"] = body
	_hucre_say("ev_carpisma", (Time.get_ticks_usec() - t0) / 1000.0)


func _hucre_say(k: String, ms: float) -> void:
	stats["kur_ms_max"] = maxf(stats["kur_ms_max"], ms)
	if v2 and ms > 6.0:
		if not stats.has("yavas"):
			stats["yavas"] = {}
		stats["yavas"][k] = maxf(float(stats["yavas"].get(k, 0.0)), ms)


func _cell_down(c: Dictionary) -> void:
	if not c["up"]:
		return
	c["up"] = false
	for mm: Node in c["mm"]:
		mm.queue_free()
	c["mm"] = []
	for n: GeometryInstance3D in c.get("ara", []):
		n.visibility_range_begin = 0.01
	if c["col"] != null:
		(c["col"] as Node).queue_free()
		c["col"] = null


# ---------------------------------------------------------------- mahalle dokusu

const DOKU_CELL := 26.0
## Sık mahalleler (ISTANBUL_PLAN §2, dünya dikdörtgenleri): çarşı, Haliç iskeleleri, Ayasofya çevresi, hub, Petrion
const SIK := [Rect2(-700, -1500, 100, 650), Rect2(-520, -1360, 280, 380), Rect2(-700, -1720, 300, 360),
	Rect2(-140, -330, 320, 326), Rect2(-700, -820, 180, 440), Rect2(-420, -900, 220, 280)]
const AGAC_SIK := ["erguvan", "badem", "kiraz", "incir", "nar", "servi", "defne", "dut"]
const AGAC_SEYREK := ["zeytin", "servi", "cinar", "badem", "erguvan", "incir", "dut"]
const YAMA := ["bostan", "bag", "bugday", "cayir", "bahce"]

## Anıtların, CityPlan evlerinin ve sokaklarının arasındaki boş hücreler mahalle karakterine göre dolar: sık yerde
## bitişik sıra evler (aralık 0), seyrek yerde bostan, bağ, tarla, harabe, ağaç kümeleri (Nisan 1453: şehrin çoğu seyrek).
func _doku() -> void:
	if not houses_on:
		return
	var t0 := Time.get_ticks_usec()
	var occ := {}
	for h: Dictionary in CityPlan.houses_in(-INF, INF):
		var c: Vector2 = h["c"]
		occ[Vector2i(floori(c.x / 16.0), floori(c.y / 16.0))] = true
	for it: Dictionary in items:
		var p: Vector3 = it["pos"]
		var r := float(it["r"]) + 8.0
		for i in range(floori((p.x - r) / 16.0), floori((p.x + r) / 16.0) + 1):
			for j in range(floori((p.z - r) / 16.0), floori((p.z + r) / 16.0) + 1):
				occ[Vector2i(i, j)] = true
	var g0 := {}
	var g1 := {}
	var g2 := {}
	var nh := 0
	var nt := 0
	var np := 0
	var free_fn := Callable(field, "_free") if field and field.has_method("_free") else Callable()
	for i in range(floori(-700.0 / DOKU_CELL), ceili(700.0 / DOKU_CELL)):
		for j in range(floori(-1720.0 / DOKU_CELL), 0):
			var c := Vector2((i + 0.5) * DOKU_CELL, (j + 0.5) * DOKU_CELL)
			if not World1453.in_city(c.x, c.y, 14.0):
				continue
			var ok := true
			for a in range(-1, 2):
				for b in range(-1, 2):
					if occ.has(Vector2i(floori(c.x / 16.0) + a, floori(c.y / 16.0) + b)):
						ok = false
			if WallRear.in_band(c.x, c.y, 10.0) or WallRear.in_serit(c.x, c.y, 10.0) or _blocked(Vector3(c.x, 0, c.y), 14.0) or (free_fn.is_valid() and not free_fn.call(c.x, c.y, 10.0, true)):
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(Vector2i(i, j)) ^ 1453
			if not ok or CityPlan.blocked(c.x, c.y, 13.0):
				# Sokak evlerinin arkasındaki adanın içi: bahçe ağaçları (ev ve yama konmaz: kapalı cep olmasın)
				if CityPlan.blocked(c.x, c.y, 4.0):
					continue
				for k in rng.randi_range(1, 3):
					var tp := Vector2(c.x + rng.randf_range(-9, 9), c.y + rng.randf_range(-9, 9))
					if CityPlan.blocked(tp.x, tp.y, 2.5) or _blocked(Vector3(tp.x, 0, tp.y), 2.0):
						continue
					_add(g0, g1, g2, "ag|" + String(AGAC_SIK[rng.randi() % AGAC_SIK.size()]), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(tp.x, World1453.surface_h(tp.x, tp.y) - 0.05, tp.y)))
					nt += 1
				continue
			var sik := false
			for r: Rect2 in SIK:
				if r.has_point(c):
					sik = true
			var roll := rng.randf()
			var hs := [World1453.surface_h(c.x - 10, c.y - 10), World1453.surface_h(c.x + 10, c.y - 10),
				World1453.surface_h(c.x - 10, c.y + 10), World1453.surface_h(c.x + 10, c.y + 10)]
			var lo: float = hs.min()
			var slope: float = hs.max() - lo
			if (sik and roll < 0.75) or (not sik and roll < 0.22):
				# Bitişik sıra evler: ortak duvar (aralık 0); cephe bir yana, arkası avlu/bahçe
				var yaw := rng.randi_range(0, 3) * PI * 0.5
				var bas := Basis(Vector3.UP, yaw)
				var n := rng.randi_range(2, 4) if sik else rng.randi_range(1, 2)
				var vs: Array = []
				var total := 0.0
				for k in n:
					var v := rng.randi_range(0, IstEvler.variant_count() - 1)
					vs.append(v)
					total += IstEvler.dims(v).x
				var x := -total * 0.5
				for v: int in vs:
					var dm := IstEvler.dims(v)
					var lp := bas * Vector3(x + dm.x * 0.5, 0, -dm.z * 0.5 + 4.0)
					x += dm.x
					var y := INF
					for o: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
						var q := Vector3(c.x, 0, c.y) + lp + bas * (o * Vector3(dm.x * 0.5, 0, dm.z * 0.5))
						y = minf(y, World1453.surface_h(q.x, q.z))
					var tip := "dukkan" if (sik and rng.randf() < 0.35 and dm.x >= 6.0) else "sira"
					var xf := Transform3D(bas, Vector3(c.x + lp.x, y - 0.03, c.y + lp.z))
					_add(g0, g1, g2, "ev|%d|%s" % [v, tip], xf)
					nh += 1
				# avluda bir iki ağaç
				for k in rng.randi_range(0, 2):
					var tp := Vector3(c.x, 0, c.y) + bas * Vector3(rng.randf_range(-total * 0.4, total * 0.4), 0, -9.0 - rng.randf() * 3.0)
					_add(g0, g1, g2, "ag|" + AGAC_SIK[rng.randi() % AGAC_SIK.size()], Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(tp.x, World1453.surface_h(tp.x, tp.z) - 0.05, tp.z)))
					nt += 1
			elif roll < (0.9 if sik else 0.62) and slope < 1.2 and KITS.has(YAMA[0]):
				# Bostan / bağ / tarla yaması (kendi kenar duvarı ve öğeleriyle), köşesinde ağaç
				var tur: String = YAMA[rng.randi() % YAMA.size()]
				var alan := Vector2(rng.randf_range(16.0, 24.0), rng.randf_range(16.0, 24.0))
				var it := {"id": "yama_%s_%d_%d" % [tur, i, j], "pos": Vector3(c.x, lo + 0.02, c.y), "yaw": 0.0, "k": 1.0,
					"r": alan.length() * 0.5, "have": [null, null, null], "data": {"tur": "bitki"}, "mod": "doku"}
				var scr: GDScript = KITS[tur] if KITS.has(tur) else KITS[YAMA[0]]
				var tohum := i * 31 + j
				var yer := _yama_yer(it["pos"], 0.0)
				it["make"] = func(n: Node3D, lod: int) -> void: scr.call("build_patch_" + tur, n, alan, 1.0, lod, tohum, yer)
				_item(it)
				np += 1
			elif roll < (0.95 if sik else 0.78):
				# Harabe (yıkık ev), çevresinde ot ve ağaç
				var it := {"id": "harabe_%d_%d" % [i, j], "pos": Vector3(c.x, lo - 0.03, c.y), "yaw": rng.randi_range(0, 3) * PI * 0.5,
					"k": 1.0, "r": 6.0, "have": [null, null, null], "data": {"tur": "ev"}, "mod": "doku"}
				var tohum := i * 17 + j
				it["make"] = func(n: Node3D, lod: int) -> void: IstEvler.build_harabe(n, 1.0, lod, tohum)
				_item(it)
				np += 1
			# Ağaç kümesi (her boş hücrede birkaç; seyrek yerde daha çok)
			var list: Array = AGAC_SIK if sik else AGAC_SEYREK
			for k in rng.randi_range(1, 2 if sik else 5):
				var tp := Vector2(c.x + rng.randf_range(-13, 13), c.y + rng.randf_range(-13, 13))
				if CityPlan.blocked(tp.x, tp.y, 2.0):
					continue
				_add(g0, g1, g2, "ag|" + String(list[rng.randi() % list.size()]), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(tp.x, World1453.surface_h(tp.x, tp.y) - 0.05, tp.y)))
				nt += 1
	_layers(g0, g1, g2)
	print("ISTDOKU ev=%d agac=%d yama=%d hucre=%d kur_ms=%.1f" % [nh, nt, np, _cells0.size(), (Time.get_ticks_usec() - t0) / 1000.0])


func _add(g0: Dictionary, g1: Dictionary, g2: Dictionary, key: String, xf: Transform3D) -> void:
	if key.begins_with("ag|") and not KITS.has(key.substr(3)):
		return
	for pair: Array in [[g0, CELL0], [g1, CELL1], [g2, CELL2]]:
		var g: Dictionary = pair[0]
		var ck := Vector2i(floori(xf.origin.x / pair[1]), floori(xf.origin.z / pair[1]))
		if not g.has(ck):
			g[ck] = {}
		if not g[ck].has(key):
			g[ck][key] = []
		g[ck][key].append(xf)


## Dokunun tekil öğesi (yama, harabe): anıtlar gibi akışla kurulur (uzakta lod 2)
func _item(it: Dictionary) -> void:
	var holder := Node3D.new()
	holder.name = String(it["id"])
	holder.position = it["pos"]
	holder.rotation.y = float(it["yaw"])
	add_child(holder)
	it["holder"] = holder
	items.append(it)
	if IstBaglama.atlanabilir_mi(it):
		IstBaglama.sil_atlanan += 1            # G19: _temizle siler; ağı kurulmaz
	else:
		_build(it, 2)


# ---------------------------------------------------------------- Nihat'ın yan görevi

## catalog() kayıtlarında "gorev": true olan eserler: [KİMLİK, dünya bakış noktası (field yereli), yarıçap]
func quest_marks() -> Array:
	var out: Array = []
	for it: Dictionary in items:
		var d: Dictionary = it["data"]
		if not d.get("gorev", false) or not (YER.get(it["id"], {}) as Dictionary).get("quest", true):
			continue
		var s: Vector3 = d.get("gercek_olcu", Vector3(20, 20, 20))
		var h := it["holder"] as Node3D
		out.append([String(it["id"]).to_upper(), h.transform * Vector3(0, s.y * float(it["k"]) + 8.0, 0), float(d.get("bakis_r", 30.0))])
	return out


## Yan görev eserinin konma noktası her uzaklıkta katıdır (lod 0 kurulmadan Nihat konabilsin): noktanın altında ince,
## görünmez bir kapak (yapının kendi tepesinin içinde kalır)
func _perch_pad(it: Dictionary) -> void:
	if not (it["data"] as Dictionary).get("gorev", false):
		return
	var p := Vector3.INF
	if it.has("gm"):
		# G24: model gövdenin konma noktası görsel yüzeyinde (holder yereline çevrilir). Kurucunun noktası sorulmaz: Havariyun ve
		# Pantokrator'da bütün kilise en ayrıntılı hâliyle bir kez daha kurulup atılıyordu
		p = (it["holder"] as Node3D).transform.affine_inverse() * _gm_konma(it)
	else:
		p = _perch_local(it)
		if p != Vector3.INF and (it["holder"] as Node3D).has_meta("ist_teras"):
			p.y += IstHalicKit.zem(it["holder"], p.x, p.z)
	if p == Vector3.INF:
		return
	var body := StaticBody3D.new()
	body.name = "Konma_" + String(it["id"])
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.4, 0.3, 1.4)
	cs.shape = bs
	body.add_child(cs)
	body.position = (it["holder"] as Node3D).transform * p - Vector3(0, 0.15, 0)
	add_child(body)
	it["perch"] = (it["holder"] as Node3D).transform * p


func _perch_local(it: Dictionary) -> Vector3:
	if not it.has("script"):
		return Vector3.INF
	var fn := "perches_" + String(it["id"])
	var scr := it["script"] as GDScript
	var has := false
	for m: Dictionary in scr.get_script_method_list():
		if m["name"] == fn:
			has = true
			break
	if not has:
		return Vector3.INF
	var pts = scr.call(fn, float(it["k"]))
	if not (pts is Array) or (pts as Array).is_empty():
		return Vector3.INF
	var p0 = pts[0]
	if p0 is Array and (p0 as Array).size() > 0:
		p0 = p0[0]
	return p0 if p0 is Vector3 else Vector3.INF


## Parçaların konma noktaları (perches_<id>): [ad, nokta (field yereli), yarıçap]; nokta lod 0'ın çarpışmalı yüzeyinde
## (Nihat yaklaşınca lod 0 kurulur)
func perch_marks() -> Array:
	var out: Array = []
	for it: Dictionary in items:
		if it.has("perch"):
			out.append(["ist_" + String(it["id"]), it["perch"], 4.0])
	return out


# ================================================================ İSTANBUL v2 (yeni dünya; docs/_ajan/gorev/_ist2_ortak.md)
#
# Gerçek koordinat (Ayasofya 0,0) → IstGeo.w(e, n) (yarı ölçek, bükmesiz). Anıtlar k = 0,5; evler ve sokaklar 1:1.
# Eski dünyaya (World1453, CityPlan, CityGeo) bağlı hiçbir şey kullanılmaz; yükseklik IstGeo.h.

static var v2 := false
static var sokak: IstSokak
## Ölçekler (ikinci tur SON AYAR, docs/_ajan/gorev/_ist2_ortak.md): dünya IstGeo.S (tek sabit; bütün konumlar IstGeo'dan
## türer); ünlü eserler ve yan görev eserleri k = 0,75; öteki anıt ve kiliseler 0,6; çok yer kaplayanlar 0,45–0,5;
## surların ve sur kapılarının kesiti 1:1 (k = 1,0; uzunluk hat boyunca S ile); Ayasofya: var olan model × 1,5.
const K_UNLU := 0.75
const K_OTEKI := 0.6
const K_SUR := 1.0
const AYA_K := 1.5
const K2 := K_OTEKI
## Ünlü eserler (k = 0,75); ayrıca catalog() kaydında "gorev": true olan her eser ve kapı türündeki her kayıt
## Manastır avlusuyla kurulan kiliseler (ŞEHİR-3; "küçük ve yalın" kusuru): kimlik → avlunun yarı eni/boyu (yerel m)
const MANASTIR := {"khora": Vector2(22.0, 24.0), "pammakaristos": Vector2(23.0, 24.0)}
const UNLU := ["konstantin", "arkadius", "iustinianus", "havariyun", "pantokrator", "khora", "pammakaristos", "studios",
	"aya_irini", "tekfur", "galata_kulesi", "tauri", "sergios", "theodosius", "markianos", "halic_eugenios"]
## Gerçek yerinden hiç kaymayanlar (silüetin çapaları; öbürleri bunların çevresinden itilir)
const SABIT_UNLU := ["galata_kulesi", "hipodrom", "konstantin", "havariyun", "pantokrator", "khora", "tekfur", "studios"]
## Çok yer kaplayanlar: kimlik → k (Hipodrom, Büyük Saray harabesi, limanlar, açık sarnıç bostanları, forum meydanları)
const GENIS := {"augustaion": 0.45, "zeuksippos": 0.5, "konstantin": 0.6, "tauri": 0.6, "hipodrom": 0.45, "buyuk_saray": 0.34, "bukoleon": 0.5, "kontoskalion": 0.45, "langa": 0.45, "sophia": 0.45,
	"aetios": 0.45, "aspar": 0.45, "mokios": 0.45, "philadelphion": 0.5, "kapitolion": 0.5, "amastrianon": 0.5, "bovis": 0.5,
	"myrelaion": 0.55, "anemodoulion": 0.5, "halic_neorion": 0.5, "halic_iskele": 0.5}


## Kaydın v2 ölçeği (YER2'deki "k" önceliklidir)
static func _k2(id: String, data: Dictionary) -> float:
	var fix: Dictionary = YER2.get(id, {})
	if fix.has("k"):
		return float(fix["k"])
	var tur := String(data.get("tur", ""))
	if fix.has("hat") and tur in ["kapi", "sur"]:
		return K_SUR
	if GENIS.has(id):
		return float(GENIS[id])
	if tur == "liman":
		return 0.5
	if id in UNLU or data.get("gorev", false) or tur == "kapi":
		return K_UNLU
	if tur in ["ev", "ayrinti", "bitki"]:
		return 1.0
	return K_OTEKI
## v2 orta katman yarıçapı (yarıçap eklenir): uzak siluetten orta katmana geçiş
const R1_V2 := 300.0
## v2'de kayıttan kurulmayan modüller: kiliseler tip örnekleridir (konumları kestirim; mahalle dokusunda kullanılır)
const MOD_SKIP2 := ["kiliseler", "kiliseler_kilise", "kiliseler_harabe", "kiliseler_manastir", "kiliseler_ortak"]
## Uzun hatlarla kurulanlar: tek kayıt olarak kurulmaz
const HAT_IDS := ["sur", "msur", "halic_sur", "mese", "bozdogan", "mesoteikhion"]

## v2 yer tablosu (gerçek doğu/kuzey metre). Modül dosyalarına dokunulmaz; sapmalar burada düzeltilir (gerekçe raporda,
## parça adıyla). "kiyi": kıyı suruna göre içeri oturt (dünya metresi), "hat": surun üstüne oturt ve yönünü surdan al,
## "skip": kurma (gerekçe yanında), "yon": yönü değiştir (derece).
static var YER2 := {
	# forumlar: dizindeki yerler (ISTANBUL_YERLER.csv) ve bilinen enlem/boylamlar (kestirim)
	"konstantin": {"e": -756.0, "n": -11.0},
	"tauri": {"e": -1554.0, "n": 211.0},
	"arkadius": {"e": -3419.0, "n": -678.0},       # Cerrahpaşa 41,0025 / 28,9395 (dizindeki n −956 kıyıya düşüyordu)
	"myrelaion": {"e": -1890.0, "n": -400.0},
	"philadelphion": {"e": -1739.0, "n": 545.0},
	"kapitolion": {"e": -1800.0, "n": 470.0},
	"anemodoulion": {"e": -1660.0, "n": 300.0},
	"amastrianon": {"e": -2370.0, "n": 100.0},
	"bovis": {"e": -2705.0, "n": -11.0},
	"markianos": {"e": -2560.0, "n": 900.0},
	# hipodrom: Hipodrom ve Milion, Küçük Ayasofya dizinden / enlem-boylamdan
	"hipodrom": {"e": -400.0, "n": -300.0},
	"milion": {"e": -250.0, "n": -25.0},
	"sergios": {"e": -487.0, "n": -657.0},
	"aya_irini": {"e": 70.0, "n": 95.0},
	# kemer: Fatih (Havariyun), Zeyrek (Pantokrator), Saraçhane (Polyeuktos), Fenari İsa (Lips), Vefa, Eski İmaret, Gül,
	# Aspar (Sultan Selim çukurbostanı)
	"havariyun": {"e": -2540.0, "n": 1210.0},
	"pantokrator": {"e": -2024.0, "n": 1414.0},
	"polyeuktos": {"e": -2285.0, "n": 801.0},
	"lips": {"e": -2957.0, "n": 1013.0},
	"vefa": {"e": -1571.0, "n": 880.0},
	"pantepoptes": {"e": -2075.0, "n": 1670.0},
	"gul": {"e": -2145.0, "n": 2103.0},            # kıyı düzeyinin üstü (tabanı 1,6 m'deydi: düzlenmiyor, yamaca gömülüyordu)
	"aspar": {"e": -2705.0, "n": 1915.0},
	# kuzeybati: Tekfur, Anemas, Ayazma (Blakhernai Meryem), Aetios (Karagümrük)
	"tekfur": {"e": -3335.0, "n": 2827.0},
	"anemas": {"e": -3170.0, "n": 3360.0},          # Blakherna Sarayı avlusuyla çakışmasın (ŞEHİR-3)
	"blakhernai_kilise": {"e": -3170.0, "n": 3220.0},
	"aetios": {"e": -3420.0, "n": 1880.0},
	"kaligaria": {"e": -2980.0, "n": 2760.0},
	# guneybati: Studios (İmrahor) dizinden, Andreas (Koca Mustafa Paşa), Mokios (Altımermer), Samatya
	"studios": {"e": -4368.0, "n": -1345.0},       # İmrahor 40,9965 / 28,9282 (dizindeki n −1790 deniz surunun dibi)
	"andreas": {"e": -3940.0, "n": -570.0},
	"mokios": {"e": -3600.0, "n": -450.0},
	# Samatya: deniz surunun ardındaki düzlük, Studios'un doğusu (eski yer surun dibi, −2,7 m: evler suda ve yamaçtaydı)
	"psamathia": {"e": -4246.0, "n": -1058.0},
	"peribleptos": {"e": -3044.0, "n": -604.0},    # sırttaki düzlük (kıyıda suya düşüyordu)
	"bag": {"e": -3997.0, "n": -734.0},            # aynı sırt (yamaçta 10 m kot farkı üstündeydi)
	"kayalar": {"e": -3000.0, "n": -880.0, "deniz": true, "dy": -0.6},    # surun dışında, sığ suda (surun dibindeydi)
	"diomedes": {"e": -4600.0, "n": -1450.0},
	"altinkapi": {"skip": true},                  # surlar/altin_kapi ile aynı yer: çifte yapı olurdu (surlarınki seçildi)
	"kopru": {"skip": true},                      # Lykos deresi çizilmiyor: kuru toprakta köprü olurdu (eski dünyada da yok)
	"degirmen": {"e": -3350.0, "n": -650.0},
	# marmara: Kadırga (Kontoskalion), Langa, Mermer Kule (kara surunun deniz ucu), Ahırkapı
	"kontoskalion": {"e": -941.0, "n": -650.0, "kiyi": "marmara_suru", "ic": -31.0},      # kuzey rıhtımı kıyı dolgusuna değer
	"langa": {"e": -2540.0, "n": -700.0, "kiyi": "marmara_suru"},
	"mermerkule": {"hat": "kara_suru", "uc": 0, "yon": -10.3},      # iki surun kuleye girdiği yönlerin ortası (ilk kenar 6,7 m'lik büküntü)
	"ahirkapi": {"e": -94.5, "n": -683.6, "hat": "marmara_suru", "glen": 23.6},      # deniz surunun kendi kapısı (surun içinde ikinci bir sur duruyordu)
	"sophia": {"kiyi": "marmara_suru"},
	# sarayın deniz cephesi surun üstünde: Aslan Kapısı kendi kapısıdır (cephe surun 24 m içinde, karaya bakıyordu)
	"bukoleon": {"e": -302.9, "n": -763.0, "hat": "marmara_suru", "glen": 38.4, "k": 0.6},
	# Yenikapı'nın iki yanı: kayıkhane surun dışında, kapının rıhtımına bitişik; balıkçı evleri ve ağ sehpaları kapının içinde
	"kayikhane": {"e": -2436.7, "n": -822.1, "kiyi": "marmara_suru", "ic": -6.7, "deniz": true, "dy": 0.58, "dis": 13.0},
	"balikci": {"e": -2455.3, "n": -823.0, "kiyi": "marmara_suru", "ic": 18.5},
	"agsehpa": {"e": -2529.5, "n": -826.6, "kiyi": "marmara_suru", "ic": 13.0},
	# halic: modülün konumları Sarayburnu'nda kümelenmişti (doğu −520…470); gerçek sırayla kıyı boyunca (kestirim)
	"halic_yahudi": {"e": -1240.0, "n": 957.0, "kiyi": "halic_suru"},      # Venedik ambarıyla iç içeydi: 16 m batıya
	"halic_iskele": {"e": -1025.0, "n": 900.0, "kiyi": "halic_suru"},
	"halic_venedik": {"e": -857.0, "n": 935.0, "kiyi": "halic_suru"},
	"halic_balik": {"e": -731.0, "n": 913.0, "kiyi": "halic_suru"},
	"halic_pisa_amalfi": {"e": -605.0, "n": 840.0, "kiyi": "halic_suru"},
	"halic_neorion": {"e": -479.0, "n": 801.0, "kiyi": "halic_suru"},
	"halic_ceneviz": {"e": -353.0, "n": 760.0, "kiyi": "halic_suru"},
	"halic_eugenios": {"e": -150.0, "n": 790.0, "kiyi": "halic_suru", "ic": 4.0},   # kule kıyıda, zincir ucu suda
	"halic_petrion": {"e": -2270.0, "n": 2215.0, "hat": "halic_suru", "glen": 16.8},      # Fener'in 50 m doğusu (iki kapı 15 m arayla iç içeydi)
	"halic_fener": {"e": -2436.5, "n": 2439.5, "hat": "halic_suru", "glen": 16.8},      # dizindeki Fener Kapısı'nın yeri (49 m ötede ikinci kapıydı)
	"ayvansaray_iskele": {"kiyi": "halic_suru", "ic": -11.2},      # rıhtım su kenarında (toprağa gömülüydü)
	# surlar: kapılar dizindeki yerlerinden, kara surunun üstüne oturur
	"altin_kapi": {"e": -4797.0, "n": -1679.0, "hat": "kara_suru"},
	"ksylokerkos": {"e": -5000.0, "n": -1520.0, "hat": "kara_suru"},
	"pege": {"e": -5251.0, "n": -1401.0, "hat": "kara_suru"},
	"rhegion": {"e": -4873.0, "n": -512.0, "hat": "kara_suru"},
	"romanos": {"e": -4621.0, "n": 823.0, "hat": "kara_suru"},
	"pempton": {"e": -3906.0, "n": 1601.0, "hat": "kara_suru"},
	"kharisios": {"e": -3545.0, "n": 2413.0, "hat": "kara_suru"},
	"kerkoporta": {"e": -3300.0, "n": 2650.0, "hat": "blakherna_suru"},
	# galata
	"galata_sur": {"hat": "galata_suru", "glen": -1.0},      # kesim boyu ve yürüme yolu IstGalataSur.boy / yol
	"galata_loca": {"e": -464.0, "n": 1661.0},     # Palazzo'nun yanındaki düzlük (surun üstünde ve yarısı sudaydı)
	"galata_ambar": {"e": -397.0, "n": 1686.0},    # surun içi (1 m ötesinde, yarısı sudaydı)
	"galata_rihtim": {"e": -435.0, "n": 1503.0},   # rıhtım kıyıya değer (arada 20 m su vardı); zincirin Galata ucunun doğusu
	"galata_tersane": {"e": -977.0, "n": 1886.0, "yon": -135.0, "duz": true},    # surun batısındaki alçak kıyı, kıç denize (sur yapım hâlindeki teknenin ortasından geçiyordu)
}

## Uzun hatların yapı türleri: kurucu, yürüme yolu yüksekliği, en çok dilim boyu
const HAT := {
	"kara_suru": {"kur": "kara", "max": 110.0},
	"blakherna_suru": {"kur": "blakherna", "max": 120.0},
	"marmara_suru": {"kur": "marmara", "max": 120.0},
	"halic_suru": {"kur": "halic", "max": 120.0},
	"galata_suru": {"kur": "marmara", "max": 90.0},
}

const DENIZ_HAT := ["halic_suru", "marmara_suru", "galata_suru"]
const KAPI_DILIM := 12.0

var gece := false
var hat_items: Array = []         # sur dilimleri (denetim)
var quest2: Dictionary = {}       # ilk dokuz eserin v2 yerleri: KİMLİK → {p: Vector3, r, perch}


## Deniz surlarının kapıları kapalı mı: kuşatma sürerken (6 Nisan – 29 Mayıs şafağı) kanatlar kapalı, yalnız küçük kapı aralık;
## fetihten sonraki bölümlerde ve bölümü bilinmeyen sahnede (önizleme, gezi) açık
static func kapilar_kapali() -> bool:
	var b := IstBaglama.sahne_bolumu()
	if b in ["38o", "39o", "31o", "27"]:
		return false
	var v: Array = preload("res://scripts/acikdunya/gok_takvimi.gd").satir(b)
	if v.is_empty():
		return false
	var t := float(v[1]) * 100.0 + float(v[0]) + float(v[2]) / 24.0
	return t >= 406.0 and t < 529.25


static func _hh(x: float, z: float) -> float:
	return IstGeo.h(x, z) if v2 else World1453.surface_h(x, z)


## Yeni dünyaya bağlar (IstDunya.build çağırır). dunya: dünyanın kökü (yerel = dünya koordinatı).
static func attach_v2(dunya: Node3D, gece_ := false) -> void:
	v2 = true
	enabled = true
	var s := IstSehir.new()
	s.name = "IstSehir"
	s.gece = gece_
	dunya.add_child(s)
	active = s
	# G24: G-model bayrağı (GMODEL=0 / --gmodel=0) yerleştirmeden önce okunur
	GModel.acik()
	GModel.gece = gece_
	var t0 := Time.get_ticks_msec()
	s._place_v2()
	LoadingScreen.nabiz("place_v2")
	var t1 := Time.get_ticks_msec()
	s._hatlar_v2()
	LoadingScreen.nabiz("hatlar_v2")
	s._hat_far_commit()
	LoadingScreen.nabiz("hat_far_commit")
	s._basamak_ag()
	LoadingScreen.nabiz("basamak_ag")
	var t2 := Time.get_ticks_msec()
	s._sehir_dokusu_v2()
	LoadingScreen.nabiz("sehir_dokusu_v2")
	var t3 := Time.get_ticks_msec()
	s._on_pisir()
	LoadingScreen.nabiz("on_pisir")
	var t4 := Time.get_ticks_msec()
	print("ISTONPISIR ms=%d adet=%d kursun=%d" % [t4 - t3, s.stats.get("on_pisir_n", 0), s.stats.get("kursun_n", 0)])
	print(GModel.ozet(int(s.stats.get("gm_eslenen", 0))) + " kimlik=" + ",".join(s.stats.get("gm_ids", [])))
	t3 = t4
	s._parcalar_bagla(dunya, gece_)
	for r: Rect2 in s.oyun_alanlari():
		var rc := IstGeo.real(r.get_center().x, r.get_center().y)
		print("ISTOYUN alan dunya_merkez=(%.0f, %.0f) boyut=%s gercek=(%.0f, %.0f)" % [r.get_center().x, r.get_center().y, r.size, rc.x, rc.y])
	print("ISTSEHIR2 yer=%d hat=%d kur_ms=%d hat_ms=%d doku_ms=%d parca_ms=%d" % [s.items.size(), s.hat_items.size(), t1 - t0, t2 - t1, t3 - t2, Time.get_ticks_msec() - t3])


## Ön-pişirme (kalite notu 8: tek iş ≤ 6 ms): anıtların (modül kayıtları ve Mese dilimleri) orta katmanı (lod 1) açılışta
## kurulur (gizli bekler); yakın katmanı (lod 0) açılışta kurulup ölçülür: kurulumu ON_PISIR_MS'yi aşanlarınki ağaçtan ayrık
## bellekte bekler (yaklaşınca yalnız ağaca bağlanır), ötekiler boşaltılır (akışta kurulur; zaten ucuz).
static var on_pisirme := true
const ON_PISIR_MS := 4.0

static func _hat_mi(it: Dictionary) -> bool:
	return it.has("hat") or String(it["id"]).begins_with("kose_")


static func _on_pisir_mi(it: Dictionary) -> bool:
	var id := String(it["id"])
	return _hat_mi(it) or String(it.get("mod", "")) != "v2" or id.begins_with("mese_") or id in ["ayasofya", "blakherna", "bozdogan", "zincir", "hub_sehir", "hub_saray", "meydan_aya_cevre"]


func _on_pisir() -> void:
	if not on_pisirme:
		return
	var n := 0
	World1453.erteli = true            # açık dünya P7: köşe birleştirme ve uzaklık ağları iş parçacıklarında
	var yakinlar: Array = []           # [öğe, yakın katman, kurma ms, ilk iş, son iş]
	# diskte kaydı olan katmanlar iş parçacıklarında okunur, aşağıda sırası gelince serilir (oge_kayit.gd)
	OGE.hazirla()
	for it: Dictionary in items:
		LoadingScreen.nabiz("on_pisir")
		if _on_pisir_mi(it) and not IstBaglama.atlanabilir_mi(it):
			OGE.iste(it, 1)
			if not _hat_mi(it):
				OGE.iste(it, 0)
	var yeni: Array = []               # kaydı olmayan: [öğe, katman no, katman]
	for it: Dictionary in items:
		LoadingScreen.nabiz("on_pisir")
		if not _on_pisir_mi(it):
			continue
		var hat := _hat_mi(it)
		var h := it["holder"] as Node3D
		if IstBaglama.atlanabilir_mi(it):
			# G19: _temizle siler (aynı ölçüt): ağ kurulmaz, kayıt durumu aynı
			IstBaglama.sil_atlanan += 1
			it["pre"] = [null, null, null]
			it["want"] = 2
			_show(it)
			continue
		var kv := OGE.say["serilen"] as int
		var tk := Time.get_ticks_usec()
		_build(it, 1)
		OGE.sure(it, 1, kv, (Time.get_ticks_usec() - tk) / 1000.0)
		if OGE.say["serilen"] == kv:
			yeni.append([it, 1, it["have"][1]])
		if hat:
			# sur dilimi: orta katman açılışta (lod 0 akışta: dilim başına ön-pişirme bellek açısından çok pahalı)
			it["pre"] = [null, null, null]
			it["want"] = 2
			_show(it)
			continue
		var t0 := Time.get_ticks_usec()
		var is0 := World1453.ertele_sira()
		kv = OGE.say["serilen"]
		_build(it, 0)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var l0: Node3D = it["have"][0]
		OGE.sure(it, 0, kv, ms)
		if OGE.say["serilen"] == kv:
			yeni.append([it, 0, l0])
		else:
			ms = INF                   # kayıttan gelen katman bekletilir (yeniden kurmak pahalı)
		it["have"][0] = null
		it["pre"] = [null, null, null]
		h.remove_child(l0)
		it["pre"][0] = l0
		yakinlar.append([it, l0, ms, is0, World1453.ertele_sira()])
		it["want"] = 2
		_show(it)
	var sure := World1453.ertele_bitir()
	for y: Array in yeni:
		LoadingScreen.nabiz("on_pisir")
		OGE.yaz(y[0], y[1], y[2])
	for it: Dictionary in items:
		it.erase("kayit")
	OGE.yazdir()
	for y: Array in yakinlar:
		var ms: float = y[2]
		for i in range(y[3], y[4]):
			ms += sure[i] / 1000.0
		if ms > ON_PISIR_MS or (y[1] as Node).has_meta("depo"):
			n += 1
		else:
			y[0]["pre"][0] = null      # ucuz: yaklaşınca akışta kurulur
			(y[1] as Node).free()
	stats["on_pisir_n"] = n
	# Isınma: ev hücrelerindeki her örneğin yakın ağı (IstEvler.mesh lod 0) açılışta üretilir (ilk hücre 60–90 ms sürüyordu)
	var anahtar := {}
	for c: Dictionary in _cells0:
		for key: String in c["groups"]:
			anahtar[key] = true
	IstEvler.hazirla(anahtar.keys().filter(func(k: String) -> bool: return not IstEvModel.model_mi(k)), [0])
	for key: String in anahtar:
		LoadingScreen.nabiz("on_pisir")
		if not IstEvModel.model_mi(key):             # G29: model evin yakın prosedürel ağı çizilmez (ön yükleme hazirla'da)
			_mesh_for(key, 0)
	stats["isin_ev_n"] = anahtar.size()
	# Isınma: her sur kurucusunun yakın katmanı bir kez (desen dokuları, paylaşılan ağlar ve malzemeler önbelleğe girer;
	# oyunda ilk dilimin ilk penceresi bunları üretirken 40–70 ms sürüyordu). Kurulan atılır.
	var isin := {}
	for it: Dictionary in hat_items:
		LoadingScreen.nabiz("on_pisir")
		var kur := String(HAT.get(String(it.get("hat", "")), {}).get("kur", ""))
		if kur == "" or isin.has(kur) or not it.has("len"):
			continue
		isin[kur] = true
		var tmp := Node3D.new()
		add_child(tmp)
		(it["make"] as Callable).call(tmp, 0)
		_bake_lod(tmp, false)
		tmp.free()
	# açılıştaki ölçümler oyun içi "yavaş iş" sayılmaz
	stats.erase("yavas")
	stats["kur_ms_max"] = 0.0


## İkinci turun yeni parçaları (dalları birleştirilmişse): Osmanlı ordugâhı (sur dışı), gemiler (su), yaşam katmanı
## (insan/hayvan/duman/gece ışıkları; sokak ağını IstSehir.sokak'tan okur, bu yüzden dokudan SONRA). Dosyası yoksa atlanır.
const PARCA_V2 := [["ordugah", "IstOrdugah"], ["gemiler", "IstGemiler"], ["hayat", "IstHayat"]]
static var parcalar_acik := true
var parca_durum := {}

func _parcalar_bagla(dunya: Node3D, gece_: bool) -> void:
	if not parcalar_acik:
		return
	for pr: Array in PARCA_V2:
		var path := DIR + String(pr[0]) + ".gd"
		if not ResourceLoader.exists(path):
			parca_durum[pr[1]] = "yok"
			continue
		var scr := load(path) as GDScript
		if scr == null:
			parca_durum[pr[1]] = "yuklenemedi"
			continue
		var t0 := Time.get_ticks_msec()
		LoadingScreen.nabiz("parca_" + String(pr[0]))
		scr.call("attach", dunya, gece_)
		LoadingScreen.nabiz("parca_" + String(pr[0]))
		parca_durum[pr[1]] = "%d ms" % (Time.get_ticks_msec() - t0)
	print("ISTPARCA ", parca_durum)


## Kaydın v2'deki yeri: {pos, yaw, k, r} ya da {} (kurulmaz)
func _place2_of(e: Dictionary) -> Dictionary:
	var data: Dictionary = e["data"]
	var id := String(e["id"])
	var fix: Dictionary = YER2.get(id, {})
	if fix.get("skip", false):
		return {}
	var real := Vector2(float(data.get("dogu_m", 0.0)), float(data.get("kuzey_m", 0.0)))
	if fix.has("e"):
		real = Vector2(float(fix["e"]), float(fix["n"]))
	var w := IstGeo.w2(real.x, real.y)
	var yaw := -deg_to_rad(float(fix.get("yon", data.get("yon_derece", 0.0))))
	var k := _k2(id, data)
	var s: Vector3 = data.get("gercek_olcu", Vector3(20, 10, 20))
	var r := maxf(s.x, s.z) * k * 0.5
	if fix.has("hat"):
		var pl := _sade(IstGeo.yol(String(fix["hat"])))
		if pl.size() >= 2:
			var sn := _snap(pl, w) if not fix.has("uc") else {"p": pl[0], "d": (pl[1] - pl[0]).normalized()}
			w = sn["p"]
			var d: Vector2 = sn["d"]
			if not fix.has("uc"):
				yaw = _yaw_x(d, w, String(fix["hat"]))
			if String(e["mod"]).begins_with("halic") or id == "galata_sur":
				yaw += PI            # Haliç kapıları: deniz −z; Galata kapısı: hendek ve kır −z
	elif fix.has("kiyi"):
		var pl := IstGeo.yol(String(fix["kiyi"]))
		if pl.size() >= 2:
			var sn := _snap(pl, w)
			var d: Vector2 = sn["d"]
			var o := _out(d, sn["p"], String(fix["kiyi"]))
			var tur := String(data.get("tur", ""))
			# liman suyun kenarına (sur dışı rıhtım), ötekiler surun içine (yarıçap + 10 m)
			var ic := -(r * 0.6) if tur == "liman" else r + 10.0
			if fix.has("ic"):
				ic = float(fix["ic"])
			w = sn["p"] - o * ic
			yaw = atan2(o.x, o.y)               # Marmara parçaları: yerel +z denize
			if String(e["mod"]).begins_with("halic") or String(e["mod"]).begins_with("kuzeybati"):
				yaw = atan2(-o.x, -o.y)         # Haliç parçaları: yerel −z denize, +z şehre
	# Suya düştüyse en yakın karaya (liman hariç)
	if String(data.get("tur", "")) != "liman" and not fix.has("deniz") and IstGeo.su(w.x, w.y):
		w = _to_land(w)
	var y := _taban_y(w, yaw, s, k, r, String(data.get("tur", "")))
	if fix.has("deniz"):
		y = 0.0
	elif String(fix.get("hat", "")) in DENIZ_HAT:
		y = maxf(IstGeo.h(w.x, w.y), 0.5)       # kapının eşiği sur çizgisindeki zeminde (en alçak köşe suyun içindeydi)
	return {"pos": Vector3(w.x, y - 0.03 + float(fix.get("dy", 0.0)), w.y), "yaw": yaw, "k": k, "r": r,
		"sabit": fix.has("hat") or fix.has("kiyi"), "w0": w}


## Taban yüksekliği: küçük yapıda dört köşe + ortanın en alçağı, büyükte (r > 25 m) ortanca
static func _taban_y(w: Vector2, yaw: float, s: Vector3, k: float, r: float, tur: String) -> float:
	var hs: Array = []
	var u := Vector2(cos(-yaw), sin(-yaw))
	for o: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var q := w + Vector2(u.x * o.x * s.x * k * 0.45 - u.y * o.y * s.z * k * 0.45, u.y * o.x * s.x * k * 0.45 + u.x * o.y * s.z * k * 0.45)
		hs.append(IstGeo.h(q.x, q.y))
	hs.sort()
	var y: float = hs[2] if r > 25.0 else hs[0]
	if tur == "liman":
		y = maxf(y, 0.0)
	return y


## Çakışma çözümü (S küçülünce eserler birbirine yaklaşır): taban daireleri (yarıçap + PAY) kesişen iki eser, merkezlerini
## birleştiren doğru boyunca itilir (gerçek komşuluk sırası korunur: kimse komşusunun öbür yanına geçmez). Öncelik: yan görev /
## ünlü eserler (2) > öteki anıtlar (1); öncelik farkında yalnız düşük olan kayar; eşitte ikisi yarı yarıya. Hatta/kıyıya
## oturanlar (surlar, kapılar, limanlar), Ayasofya, Blakherna Sarayı ve oyun alanları SABİT engeldir. Kayan eser denize,
## sur dışına ya da sur bandına düşerse o adım geri alınır. Hiçbir eser atılmaz; kalan çakışmalar raporlanır.
const CAKISMA_PAY := 5.0
var cakisma_rapor: Array = []

func _coz_cakisma(c: Array) -> void:
	var n := c.size()
	for it in 80:
		var moved := false
		for i in n:
			var A: Dictionary = c[i]
			for j in range(i + 1, n):
				var B: Dictionary = c[j]
				if (A["sabit"] and B["sabit"]) or A.get("cozme", false) or B.get("cozme", false):
					continue
				var pa: Vector2 = A["w"]
				var pb: Vector2 = B["w"]
				var need := float(A["r"]) + float(B["r"]) + CAKISMA_PAY
				var d := pa.distance_to(pb)
				if d >= need:
					continue
				var dir := (pb - pa) / d if d > 0.01 else Vector2.from_angle(float(i * 7 + j))
				var gap := (need - d) * 0.55 + 0.5
				var wa := 0.5
				var wb := 0.5
				if A["sabit"] or int(A["prio"]) > int(B["prio"]):
					wa = 0.0
					wb = 1.0
				elif B["sabit"] or int(B["prio"]) > int(A["prio"]):
					wa = 1.0
					wb = 0.0
				if wa > 0.0 and not _kaydir(A, pa - dir * gap * wa):
					wb = 1.0
				if wb > 0.0 and not _kaydir(B, pb + dir * gap * wb) and wa == 0.0 and not A["sabit"]:
					_kaydir(A, pa - dir * gap)
				moved = true
		if not moved:
			break
	cakisma_rapor.clear()
	for i in n:
		var A: Dictionary = c[i]
		var sh := (A["w"] as Vector2).distance_to(A["w0"])
		if sh > 1.0:
			cakisma_rapor.append("%s kaydi=%.0f m" % [A["id"], sh])
		for j in range(i + 1, n):
			var B: Dictionary = c[j]
			if A.get("cozme", false) or B.get("cozme", false):
				continue
			if (A["w"] as Vector2).distance_to(B["w"]) < float(A["r"]) + float(B["r"]) - 2.0:
				# iki sabit parça (kıyı mahalleleri) da yazılır: Venedik ambarı ile Yahudi evi yıllarca iç içe kaldı
				cakisma_rapor.append("%s %s~%s" % ["SABIT" if A["sabit"] and B["sabit"] else "KALAN", A["id"], B["id"]])


## Kapı koşusunun yürüme yolunu enine kesen alçak korkuluklar (kapı kulesinin tepe çevresi yürüme yolu hizasında kalıyor):
## yürüme yolu şeridinde (yerel z ±2) bu korkuluklar kaldırılır, üstündeki mazgallar da (sur üstünde kesintisiz yürüyüş)
func _kapi_gecit(n: Node3D, ymin: float, ymax: float) -> void:
	var gone: Array = []
	for b in n.find_children("*", "StaticBody3D", true, false):
		var body := b as StaticBody3D
		for cs in body.get_children():
			if not (cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D):
				continue
			var sz := ((cs as CollisionShape3D).shape as BoxShape3D).size
			var root := n
			var lp := root.global_transform.affine_inverse() * (cs as Node3D).global_position if root.is_inside_tree() else body.position
			var bot := lp.y - sz.y * 0.5
			# korkuluk: tabanı bant içinde VE tepesi bandın üstünde (yürüme yolunun/kule tepesinin üstüne çıkan duvarcık).
			# Kule merdiveninin basamakları da ince, enine ve tabanı yürüme yolunda: tepeleri kule tepesini aşmaz, kalır
			# (ŞEHİR-3: önce ilk altı basamak siliniyordu, oyuncu yedinci basamağın dibinde kalıyordu)
			if sz.x < 0.7 and sz.y < 1.8 and sz.z > 2.0 and bot > ymin and bot < ymax and bot + sz.y > ymax and absf(lp.z) < sz.z * 0.5 - 0.6:
				gone.append(Rect2(lp.x - 0.6, lp.z - sz.z * 0.5, 1.2, sz.z))
				body.get_parent().remove_child(body)
				body.free()
				break
	if gone.is_empty():
		return
	for m in n.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi := m as MultiMeshInstance3D
		var mm := mmi.multimesh
		if mm == null:
			continue
		var keep: Array = []
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			var lp2 := t.origin
			var hit := false
			for r: Rect2 in gone:
				if r.has_point(Vector2(lp2.x, lp2.z)) and lp2.y > ymin and lp2.y < ymax + 2.5:
					hit = true
			if not hit:
				keep.append(t)
		if keep.size() != mm.instance_count:
			var nm := MultiMesh.new()
			nm.transform_format = MultiMesh.TRANSFORM_3D
			nm.mesh = mm.mesh
			nm.instance_count = keep.size()
			for i in keep.size():
				nm.set_instance_transform(i, keep[i])
			mmi.multimesh = nm
	stats["kapi_gecit"] = int(stats.get("kapi_gecit", 0)) + gone.size()


## Hatta oturan kayıtlar (kapılar, kuleler) hat boyunca sıralanır: kapı koşusu GATE_L (modülün 150 m'si yerine), ardışık
## iki kaydın aralıkları üst üste binmez (sıra korunur: gerekirse bir sonraki ileri itilir), hattın uçlarından pay bırakılır.
const GATE_L := 60.0

func _hat_dizi(c: Array) -> void:
	var by_line := {}
	for A: Dictionary in c:
		if not A.has("e"):
			continue
		var fix: Dictionary = YER2.get(String(A["id"]), {})
		if not fix.has("hat"):
			continue
		if String(A["tur"]) == "sur":
			A["cozme"] = true
			continue
		var ad := String(fix["hat"])
		var pl := _sade(IstGeo.yol(ad))
		if pl.size() < 2:
			continue
		var sn := _snap(pl, A["w"])
		var g := float(A["r"]) * 1.4
		if String((A["e"] as Dictionary)["mod"]) == "surlar" and IstSurlar.OPTS.has(String(A["id"])):
			g = minf(GATE_L, IstSurlar._gate_len(String(A["id"]), K_SUR))
			A["glen"] = g
		A["s"] = float(sn["s"])
		A["g"] = g
		if not by_line.has(ad):
			by_line[ad] = [pl, []]
		by_line[ad][1].append(A)
	for ad: String in by_line:
		var pl: PackedVector2Array = by_line[ad][0]
		var list: Array = by_line[ad][1]
		var tot := 0.0
		for i in pl.size() - 1:
			tot += pl[i].distance_to(pl[i + 1])
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["s"]) < float(b["s"]))
		var prev_end := 4.0
		for A: Dictionary in list:
			var g := float(A["g"])
			var fix: Dictionary = YER2.get(String(A["id"]), {})
			if fix.has("uc"):
				prev_end = maxf(prev_end, float(A["s"]) + g * 0.5 + 6.0)
				continue
			var s0 := float(A["s"])
			var sv := clampf(maxf(s0, prev_end + g * 0.5 + 6.0), g * 0.5 + 10.0, tot - g * 0.5 - 10.0)
			prev_end = sv + g * 0.5
			if absf(sv - s0) > 0.5:
				var q := _hat_s(pl, sv)
				var d: Vector2 = q[1]
				A["w"] = q[0]
				var yaw := _yaw_x(d, q[0], ad)
				if String((A["e"] as Dictionary)["mod"]).begins_with("halic"):
					yaw += PI
				A["yaw"] = yaw
				print("ISTHATKAY %s %.0f m" % [A["id"], sv - s0])
		var sira: Array = []
		for A: Dictionary in list:
			sira.append(String(A["id"]))
		print("ISTHATDIZI %s %s" % [ad, ",".join(sira)])


## Çizginin yay boyu sv'deki noktası ve yönü: [Vector2, Vector2]
static func _hat_s(pl: PackedVector2Array, sv: float) -> Array:
	var acc := 0.0
	for i in pl.size() - 1:
		var L := pl[i].distance_to(pl[i + 1])
		if acc + L >= sv or i == pl.size() - 2:
			var t := clampf((sv - acc) / L, 0.0, 1.0)
			return [pl[i].lerp(pl[i + 1], t), (pl[i + 1] - pl[i]) / L]
		acc += L
	return [pl[0], Vector2.RIGHT]


func _kaydir(A: Dictionary, q: Vector2) -> bool:
	if A["sabit"]:
		return false
	if String(A["tur"]) != "liman" and (IstGeo.su(q.x, q.y) or not (IstGeo.sehir_ici(q.x, q.y) or IstGeo.galata_ici(q.x, q.y))):
		return false
	var r := float(A["r"])
	for ad: String in ["kara_suru", "blakherna_suru", "marmara_suru", "halic_suru"]:
		var pl := IstGeo.yol(ad)
		if pl.size() >= 2 and IstGeo.cizgi_uzak(q, pl) < r * 0.8 + (14.0 if ad == "kara_suru" else 8.0):
			if IstGeo.cizgi_uzak(q, pl) < IstGeo.cizgi_uzak(A["w"], pl):
				return false
	# kayma payı: gerçek yerinden en çok yarıçapın 1,6 katı + 40 m
	if q.distance_to(A["w0"]) > r * 1.6 + 40.0:
		return false
	A["w"] = q
	return true


static func _snap(pl: PackedVector2Array, p: Vector2) -> Dictionary:
	var best := {}
	var bd := INF
	var acc := 0.0
	for i in pl.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, pl[i], pl[i + 1])
		if q.distance_to(p) < bd:
			bd = q.distance_to(p)
			best = {"p": q, "d": (pl[i + 1] - pl[i]).normalized(), "s": acc + pl[i].distance_to(q), "i": i}
		acc += pl[i].distance_to(pl[i + 1])
	return best


## Hattın dış yanı (şehir dışı) birim normali
static func _out(d: Vector2, p: Vector2, ad: String) -> Vector2:
	var o := Vector2(-d.y, d.x)
	var inside := IstGeo.galata_ici(p.x + o.x * 20.0, p.y + o.y * 20.0) if ad == "galata_suru" else IstGeo.sehir_ici(p.x + o.x * 20.0, p.y + o.y * 20.0)
	return -o if inside else o


## Yerel +x hat boyunca, yerel +z dışarı bakacak yaw
static func _yaw_x(d: Vector2, p: Vector2, ad: String) -> float:
	var o := _out(d, p, ad)
	var dd := Vector2(o.y, -o.x)          # o = (−dd.y, dd.x) olacak biçimde hat yönü
	return atan2(-dd.y, dd.x)


static func _to_land(w: Vector2) -> Vector2:
	for r in range(1, 40):
		for k in 16:
			var q := w + Vector2.from_angle(k * TAU / 16.0) * r * 8.0
			if not IstGeo.su(q.x, q.y) and IstGeo.h(q.x, q.y) > 0.6:
				return q
	return w


## Yamaçtaki mahallenin basamakları: her yapının altı kendi doğal yüksekliğinde düzlenir (yükseklikler hiçbiri düzlenmeden okunur).
## Döner: sokak dokusundaki yeri [merkez, yarı en, yarı boy] (IstSokak damgası)
static func _terasla(scr: GDScript, id: String, k: float, x: Transform3D) -> Array:
	var kayit: Array = []
	for t: Array in scr.call("teras", id, k):
		var c := x * Vector3(t[0], 0, t[1])
		var q := x * Vector3(t[3], 0, t[4]) if t.size() > 4 else c
		kayit.append([Vector2(c.x, c.z), float(t[2]), maxf(IstGeo.h(q.x, q.z), 1.2)])
	for d: Array in kayit:
		IstGeo.duzle(d[0], d[1], d[2], maxf(3.0, float(d[1]) * 0.45))
	var r: Rect2 = scr.call("damga", id, k)
	var m := x * Vector3(r.get_center().x, 0, r.get_center().y)
	return [Vector2(m.x, m.z), r.size.x * 0.5, r.size.y * 0.5]


func _place_v2() -> void:
	OGE.hazirla()
	# Ayasofya: bölümün kendi dış kabuğu (ByzCity.aya_exterior + Ayasofya kabuğu), kubbe (0,0)'da
	var aw := IstGeo.w2(0, 0)
	var ay := IstGeo.h(aw.x, aw.y)
	IstGeo.duzle(aw, 34.0 * AYA_K, ay)
	# G24: gövde G-model (eşlemede "ayasofya"); ölçek ×AYA_K ve −103° dönüş korunur, model kendi kutusundan oturur
	_v2_ek = _gm_aya_ek()
	var ait := _v2_item("ayasofya", Vector3(aw.x, ay - 0.05, aw.y), -deg_to_rad(103.0), 40.0 * AYA_K, _make_aya)
	ait["k"] = AYA_K
	if ait.has("gm_ust_yerel"):
		ait["ust"] = (ait["holder"] as Node3D).transform * ((ait["gm_ust_yerel"] as Array)[0] as Vector3)
		ait["tepe"] = (ait["holder"] as Node3D).transform * ((ait["gm_ust_yerel"] as Array)[1] as Vector3)
	ait["data"] = {"gercek_olcu": Vector3(54, 40, 54), "gorev": true}
	# Kubbenin tepesindeki haçın 3,5 m yanı (kurşun kubbe yüzeyi; model × AYA_K): her uzaklıkta katı konma kapağı
	var ap := (ait["holder"] as Node3D).transform * (Vector3(3.5, 19.5 + 11.1 * 0.42 * sqrt(1.0 - pow(3.5 / 11.1, 2.0)), 0) * AYA_K)
	if ait.has("gm"):
		# G24: model kubbesinin görsel yüzeyi (aşağı ışın; GModel.konma)
		ap = _gm_konma(ait)
	_pad(ap, "Konma_ayasofya")
	ait["perch_aya"] = ap
	LoadingScreen.nabiz("sehir_aya")
	# Blakherna Sarayı: Blachernae.shell_parts ("palace"), Blakherna suruna yaslı
	var bl := IstGeo.w2(-3402.0, 3436.0)
	var bpl := IstGeo.yol("blakherna_suru")
	var byaw := 0.0
	var bin := Vector2.ZERO
	if bpl.size() >= 2:
		var sn := _snap(bpl, bl)
		var o := _out(sn["d"], sn["p"], "blakherna_suru")
		bin = -o
		bl = (sn["p"] as Vector2) - o * 2.0
		byaw = _yaw_x(sn["d"], sn["p"], "blakherna_suru")
	var bit := _v2_item("blakherna", Vector3(bl.x, IstGeo.h(bl.x, bl.y) - 0.05, bl.y), byaw, 46.0, _make_blakherna)
	bit["girdi"] = []
	# konma noktası: saray çatısının mahyası (katı kapak; ŞEHİR-3)
	var bpp: Vector3 = (bit["holder"] as Node3D).transform * Vector3(0, 20.0, -21.0)
	_pad(bpp, "Konma_blakherna")
	bit["perch"] = bpp
	LoadingScreen.nabiz("sehir_blakherna")
	quest2["BLAKHERNA"] = {"p": Vector3(bl.x, IstGeo.h(bl.x, bl.y) + 26.0, bl.y), "r": 34.0}
	var cand: Array = []
	# Sabit engeller: Ayasofya, Blakherna Sarayı, oyun alanları (hub alanı Romanos'tan sonra eklenir)
	cand.append({"id": "ayasofya", "w": aw, "w0": aw, "r": 40.0 * AYA_K * 0.8, "sabit": true, "prio": 3, "tur": "anit"})
	# saray + avlu sura yaslı, şehre doğru 44 m: engel dairesi gövdenin ortasında
	cand.append({"id": "blakherna", "w": bl + bin * 22.0, "w0": bl + bin * 22.0, "r": 27.0, "sabit": true, "prio": 3, "tur": "anit"})
	var mr := _meydan_rect()
	cand.append({"id": "oyun_meydan", "w": mr.get_center(), "w0": mr.get_center(), "r": mr.size.length() * 0.42, "sabit": true, "prio": 3, "tur": ""})
	for e: Dictionary in catalog_all():
		LoadingScreen.nabiz("sehir_katalog")
		var id := String(e["id"])
		var mod := String(e["mod"])
		if mod in MOD_SKIP2 or id in HAT_IDS or mod.begins_with("ordugah") or mod.begins_with("gemiler") or mod.begins_with("hayat"):
			# ordugâh, gemiler, hayat kendi attach'ıyla kurulur (kayıttan da kurulursa çifte yapı olur)
			continue
		var pl := _place2_of(e)
		if pl.is_empty():
			continue
		var data: Dictionary = e["data"]
		var tur := String(data.get("tur", ""))
		pl["id"] = id
		pl["e"] = e
		pl["tur"] = tur
		pl["w"] = Vector2((pl["pos"] as Vector3).x, (pl["pos"] as Vector3).z)
		if MANASTIR.has(id):
			pl["r"] = (MANASTIR[id] as Vector2).length() + 1.0
		pl["prio"] = 3 if id in SABIT_UNLU else (2 if (id in UNLU or data.get("gorev", false) or tur == "kapi") else 1)
		# Hub (Romanos'un iç yanı) sabit engel
		if id == "romanos":
			var inn := -Vector2(sin(float(pl["yaw"])), cos(float(pl["yaw"])))
			var hc: Vector2 = pl["w"] + inn * 75.0
			cand.append({"id": "oyun_hub", "w": hc, "w0": hc, "r": 55.0, "sabit": true, "prio": 3, "tur": ""})
		cand.append(pl)
	LoadingScreen.nabiz("sehir_aday")
	_hat_dizi(cand)
	LoadingScreen.nabiz("sehir_hatdizi")
	_coz_cakisma(cand)
	LoadingScreen.nabiz("sehir_cakisma")
	print("ISTCAKISMA ", " · ".join(cakisma_rapor))
	var genis_duz: Array = []
	for pl: Dictionary in cand:
		LoadingScreen.nabiz("sehir_1937")
		if not pl.has("e"):
			continue
		var e: Dictionary = pl["e"]
		var id := String(e["id"])
		var mod := String(e["mod"])
		var data: Dictionary = e["data"]
		var tur2 := String(data.get("tur", ""))
		var wq: Vector2 = pl["w"]
		var genis := Vector2.ZERO
		if mod == "forumlar":
			genis = IstForumlar.taban_yari(id, float(pl["k"]))
		var buyuk := false                     # geniş düzlenen bir meydanın kenarına düşen yapı: tabanı yeni zeminden alınır
		for bd: Vector3 in genis_duz:
			buyuk = buyuk or Vector2(bd.x, bd.y).distance_to(wq) < bd.z
		if wq.distance_to(pl["w0"]) > 0.5 or buyuk:
			var y := _taban_y(wq, float(pl["yaw"]), data.get("gercek_olcu", Vector3(20, 10, 20)), float(pl["k"]), float(pl["r"]), String(pl["tur"]))
			pl["pos"] = Vector3(wq.x, y - 0.03, wq.y)
		var p: Vector3 = pl["pos"]
		# Yapının tabanı düzlenir (arazi ağı bu kayıtlardan sonra kurulur; IstGeo.duzle)
		# (kıyıdaki alçak yapılar düzlenmez: taban deniz düzeyine yakınsa arazi göl gibi suya iner)
		var fx2: Dictionary = YER2.get(id, {})
		var teras: Array = []
		if id in ((e["script"] as GDScript).get_script_constant_map().get("TERASLI", []) as Array):
			teras = _terasla(e["script"], id, float(pl["k"]), Transform3D(Basis(Vector3.UP, float(pl["yaw"])), p))
		elif float(pl["r"]) <= 130.0 and (p.y > 2.0 or fx2.get("duz", false)) and tur2 != "liman" and not fx2.has("hat") and (not fx2.has("kiyi") or tur2 in ["ev", "bitki", "ayrinti"]):
			var dr := float(pl["r"]) * 0.85
			if genis != Vector2.ZERO:
				IstGeo.duzle(Vector2(p.x, p.z), genis.length() + 0.5, p.y + 0.03, 8.0)
				genis_duz.append(Vector3(p.x, p.z, genis.length() + 8.5))
			elif not fx2.has("kiyi"):
				IstGeo.duzle(Vector2(p.x, p.z), dr, p.y + 0.03)
			else:
				# kıyı parçası (Langa bostanları, balıkçı evleri): uzun kenar boyunca üç daire; düzlük ve geçişi deniz surunun dibine değmez
				var go2: Vector3 = data.get("gercek_olcu", Vector3(20, 10, 20)) * float(pl["k"]) * 0.5
				var kis := minf(go2.x, go2.z)
				var gec := clampf(kis * 0.4, 4.0, 14.0)
				dr = minf(kis * 1.12, IstGeo.cizgi_uzak(Vector2(p.x, p.z), IstGeo.yol(String(fx2["kiyi"]))) - gec - 4.0)
				var uz := Vector2(cos(float(pl["yaw"])), -sin(float(pl["yaw"]))) if go2.x > go2.z else Vector2(sin(float(pl["yaw"])), cos(float(pl["yaw"])))
				if dr > 2.0:
					for t: float in [-1.0, 1.0, 0.0]:
						var dc := Vector2(p.x, p.z) + uz * t * (maxf(go2.x, go2.z) - kis)
						IstGeo.duzle(dc, dr, p.y + 0.03, gec)
		var holder := Node3D.new()
		holder.name = "Ist_" + id
		holder.position = p
		holder.rotation.y = float(pl["yaw"])
		holder.set_meta("ist_id", id)
		add_child(holder)
		var it := {"id": id, "script": e["script"], "pos": p, "yaw": pl["yaw"], "k": pl["k"], "r": pl["r"],
			"have": [null, null, null], "holder": holder, "data": e["data"], "mod": mod, "r1": R1_V2}
		if not teras.is_empty():
			holder.set_meta("ist_teras", true)          # kurucu her yapıyı kendi basamağına oturtur (IstHalicKit.oturt)
			it["damga"] = teras
		elif genis != Vector2.ZERO:
			it["damga"] = [Vector2(p.x, p.z), genis.x + 2.0, genis.y + 2.0]
		if MANASTIR.has(id):
			# manastır avlusu evlerin taban damgasına girsin (IstSokak gercek_olcu × k'den damgalar)
			var mv: Vector2 = MANASTIR[id]
			var dd: Dictionary = (e["data"] as Dictionary).duplicate()
			var go: Vector3 = dd.get("gercek_olcu", Vector3(30, 20, 30))
			dd["gercek_olcu"] = Vector3(mv.x * 2.0 / float(pl["k"]), go.y, mv.y * 2.0 / float(pl["k"]))
			it["data"] = dd
		if pl.has("glen"):
			# Sur kapısı: modülün kapı koşusu kısaltılmış boyla (komşu kapılarla üst üste binmesin; kesit 1:1). Taban,
			# sur dilimleri gibi hat boyunca yedi örneğin ortancası (hendek yanına taşan örnekler kapıyı gömmesin/alçaltmasın)
			var gl := float(pl["glen"])
			var gd := Vector2(cos(-float(pl["yaw"])), sin(-float(pl["yaw"])))
			var ghs: Array = []
			for q in 7:
				var gq := Vector2(p.x, p.z) + gd * gl * (q / 6.0 - 0.5)
				ghs.append(IstGeo.h(gq.x, gq.y))
			ghs.sort()
			p.y = maxf(float(ghs[3]), OTURTMA.Y_MIN if String((YER2[id] as Dictionary).get("hat", "")) == "kara_suru" else -0.6) - 0.05
			holder.position = p
			it["pos"] = p
			var o: Dictionary = (IstSurlar.OPTS[id] as Dictionary).duplicate()
			o["rampa_sig"] = true
			var sd := 1000 + id.hash() % 997
			it["make"] = func(nd: Node3D, lod: int) -> void: IstSurlar._run(nd, gl, K_SUR, lod, sd, o)
			it["girdi"] = [gl, sd, o]
			it["glen"] = gl
			it["r"] = gl * 0.5 + 4.0
			it["walk"] = p.y + float(IstSurlar.dims(K_SUR)["HW"])
			var ad_h := String((YER2[id] as Dictionary)["hat"])
			var hpl := _sade(IstGeo.yol(ad_h))
			var hs := _snap(hpl, Vector2(p.x, p.z))
			var hd: Vector2 = hs["d"]
			it["s0"] = float(hs["s"]) - gl * 0.5
			it["s1"] = float(hs["s"]) + gl * 0.5
			it["a2"] = Vector2(p.x, p.z) - hd * gl * 0.5
			it["b2"] = Vector2(p.x, p.z) + hd * gl * 0.5
			it["kapi_hat"] = ad_h
		_gm_hazirla(it)
		items.append(it)
		if IstBaglama.atlanabilir_mi(it):
			IstBaglama.sil_atlanan += 1        # G19: _temizle siler; ağı kurulmaz
		else:
			_build(it, 2)
		_perch_pad(it)

	# Ayasofya meydanı oyun alanı: döşeme, kenar taşı, çınarlar, tezgâhlar, çeşme (orta alan boş; ŞEHİR-3)
	var mr2 := _meydan_rect()
	var mc := mr2.get_center()
	var my := IstGeo.h(mc.x, mc.y)
	IstGeo.duzle(mc, mr2.size.length() * 0.5, my, 6.0)
	_v2_item("meydan_aya", Vector3(mc.x, my - 0.02, mc.y), 0.0, mr2.size.length() * 0.5,
		func(nd: Node3D, lod: int) -> void: ESER.meydan(nd, lod, mr2.size.x, mr2.size.y))
	# ÇEVRE-4: Ayasofya'nın dört yanı (atrium, vaftizhane, skeuophylakion, patrikhane, Khalke revakı, kuzey avlu duvarı,
	# döşeme; sehir_eser.gd aya_cevre). Kimlik "meydan_" ile başlar: DOKU'nun taban damgası onu ev engeli saymaz.
	var axf := Transform3D(Basis(Vector3.UP, float(ait["yaw"])), ait["pos"])
	var ainv := axf.affine_inverse()
	var bos: Array = []
	for o: Dictionary in items:
		LoadingScreen.nabiz("sehir_2016")
		var oid := String(o["id"])
		if oid == "ayasofya" or oid.begins_with("doku_") or oid.begins_with("mese_") or o.has("hat"):
			continue
		var op: Vector3 = o["pos"]
		var lo := ainv * op
		if Vector2(lo.x, lo.z).length() > 140.0:
			continue
		var orr := float(o["r"]) * (0.55 if oid == "meydan_aya" else 0.7)
		bos.append([Vector2(lo.x, lo.z), orr])
	var apy: Vector3 = ait["pos"]
	var ayh := func(x: float, z: float) -> float:
		var w := axf * Vector3(x, 0, z)
		return maxf(IstGeo.h(w.x, w.z), apy.y - 2.0) - apy.y
	_v2_item("meydan_aya_cevre", apy, float(ait["yaw"]), 70.0,
		func(nd: Node3D, lod: int) -> void: ESER.aya_cevre(nd, lod, ayh, bos))["girdi"] = bos
	# Hub (mektup bölümünün şehri): zemini düzlenir (arazi ağı sonra kurulur)
	var hx := hub_xf()
	if hx != Transform3D():
		var hc := hx * Vector3(0, 0, -10)
		# bölümün kaldırımı (üstü yerel y 0) arazinin üstünde kalsın: arazi 12 cm aşağıda düzlenir
		IstGeo.duzle(Vector2(hc.x, hc.z), 48.0, hx.origin.y - 0.12, 10.0)
		IstGeo.plaka_ekle(Vector2(hc.x, hc.z), 48.0, hx.origin.y - 0.12)
		# Hub şehri tek katmanlı öğe (kendi uzaklık katmanları var); BAĞLAMA bölümde (7b) alanı temizlerken kalkar
		if IstBaglama._sil_acik:
			print("ISTBAGLAMA sil_hub place=%s olcut=%s ayni=%s" % [hx.origin, IstBaglama._sil_hub, hx.origin.is_equal_approx(IstBaglama._sil_hub)])
		# G22: hub bölünmüş (yeni surda): sur parçası (hub_sehir) + ~430 m içeride iç mahalle (hub_saray: saray avlusu,
		# kançılarya, meydan). İç mahallenin zemini kendi yüksekliğinde düzlenir (ikinci YAMA değil: IstGeo.duzle; hub'da ve
		# uzak bölümlerde aynı arazi). Hub'ın düzlemesi (yukarıda) bilerek aynı: sur kesiminin oturduğu zemin değişmesin.
		_hub_bol = load("res://scripts/world/ist/sur_set_hub.gd").uzak_yeni() and not ("--saray-eski" in OS.get_cmdline_user_args())
		_hub_parca_birak()
		_v2_item("hub_sehir", hx.origin, 0.0, 50.0, _make_hub)
		if _hub_bol:
			var so := ByzCity.saray_ofs_v2()
			var sc := hx * (so + Vector3(ByzCity.IC_RECT.get_center().x, 0.0, ByzCity.IC_RECT.get_center().y))
			IstGeo.duzle(Vector2(sc.x, sc.z), 50.0, hx.origin.y + so.y - 0.12, 14.0)
			IstGeo.plaka_ekle(Vector2(sc.x, sc.z), 50.0, hx.origin.y + so.y - 0.12)
			var it := _v2_item("hub_saray", hx * so, 0.0, 50.0, _make_hub_saray)
			(it["holder"] as Node3D).transform = hx * Transform3D(Basis.IDENTITY, so)
			it["yaw"] = hx.basis.get_euler().y


## Tek katmanlı öğe: kurucusu bir kez (açılışta) çalışır, kendi uzaklık katmanlarını ve çarpışmasını kendisi kurar
## (ByzCity.far_hub); akış ona lod 0/1 kurmaz, pişirmez, çarpışmasını sökmez.
func _v2_item_tek(id: String, p: Vector3, r: float, make: Callable) -> Dictionary:
	var holder := Node3D.new()
	holder.name = "Ist_" + id
	holder.position = p
	add_child(holder)
	var it := {"id": id, "pos": p, "yaw": 0.0, "k": 1.0, "r": r, "have": [null, null, null], "holder": holder,
		"data": {}, "mod": "v2", "make": make, "r1": R1_V2, "tek": true, "want": 2}
	items.append(it)
	var n := Node3D.new()
	n.name = "L2"
	holder.add_child(n)
	make.call(n, 2)
	it["have"][2] = n
	return it


func _pad(p: Vector3, nm: String) -> void:
	var body := StaticBody3D.new()
	body.name = nm
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.4, 0.3, 1.4)
	cs.shape = bs
	body.add_child(cs)
	body.position = p - Vector3(0, 0.15, 0)
	add_child(body)


## Sur dilimlerinin uzak katmanı: 160 m'lik parçalarda tek ağ (dilim başına çizim yerine); parçanın merkezine 360 m'den
## yakınken gizlenir, dilimin kendi orta katmanı 420 m'de kurulur
const HAT_CELL := 160.0
const HAT_BEGIN := 200.0
var _hat_far := {}             # Vector3i (hücre x, z, taş türü) → SurfaceTool
var _hat_mat: Material

func _hat_far_add(it: Dictionary) -> void:
	LoadingScreen.nabiz("sehir_2082")
	var tmp := Node3D.new()
	# SUR-4: toprak setin eteği araziye insin (uzak katman ağacın dışında kurulur)
	SURZEMIN.xf_dunya = Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
	SURZEMIN.xf_var = true
	(it["make"] as Callable).call(tmp, 2)
	SURZEMIN.xf_var = false
	var list: Array = []
	for c in tmp.find_children("*", "MeshInstance3D", true, false):
		list.append(c)
	if list.is_empty():
		tmp.free()
		return
	var holder := Node3D.new()
	var mi := World1453.bake(list, tmp, Transform3D.IDENTITY, holder, "HatUzak", 0.05, 0, true, null, false, false)
	var p: Vector3 = it["pos"]
	# SUR-4: hücre + taş türü (kara / deniz / Galata ayrı malzemeyle)
	var ck := Vector3i(floori(p.x / HAT_CELL), floori(p.z / HAT_CELL), SURDOKU.tur_of(String(it.get("hat", ""))))
	var cen := Vector3((ck.x + 0.5) * HAT_CELL, 0, (ck.y + 0.5) * HAT_CELL)
	if mi.mesh != null:
		if not _hat_far.has(ck):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_hat_far[ck] = st
		var xf := Transform3D(Basis(Vector3.UP, float(it["yaw"])), p - cen)
		for si in mi.mesh.get_surface_count():
			(_hat_far[ck] as SurfaceTool).append_from(mi.mesh, si, xf)
		# mazgal dişleri (uzak silüet; kalite notu 11)
		stats["mazgal_uzak"] = int(stats.get("mazgal_uzak", 0)) + ESER.mazgal(_hat_far[ck], mi.mesh, xf, 6.0)
		if _hat_mat == null:
			_hat_mat = mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)
	holder.free()
	tmp.free()


## Uzak sur ağı: düz pişirmede renk = taban rengi × dokunun ortalaması; kesme taş dokusu koyu olduğundan sur uzakta
## kahverengiye kaçıyordu (dışarıdan bakışta "alçak kahverengi çit"). Köşe renkleri açılır (kireçtaşı krem).
static func _acik(m: Mesh, f: float) -> Mesh:
	if m == null or m.get_surface_count() == 0:
		return m
	var am := ArrayMesh.new()
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		var cols = arr[Mesh.ARRAY_COLOR]
		if cols is PackedColorArray:
			var pc: PackedColorArray = cols
			var krem := Color("d2c3a3")
			for i in pc.size():
				var c := pc[i]
				if c.get_luminance() < 0.5:
					# SUR-4: toprak (peribolos, teras, set, hendek tabanı) açılmaz: uzakta bembeyaz şerit okunuyordu
					continue
				if c.r > c.b + 0.18 and c.r > c.g + 0.1:
					# tuğla şeritleri ve kiremit: kızıl kalır, biraz açılır
					pc[i] = Color(minf(c.r * f, 1.0), minf(c.g * f, 1.0), minf(c.b * f, 1.0), c.a)
				else:
					# kesme taş, toprak, kule gövdesi: kireçtaşı kremi (parlaklık farkı korunur)
					var l := clampf(0.72 + c.get_luminance() * 0.55, 0.72, 1.1)
					pc[i] = Color(minf(krem.r * l, 1.0), minf(krem.g * l, 1.0), minf(krem.b * l, 1.0), c.a)
			arr[Mesh.ARRAY_COLOR] = pc
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(si, m.surface_get_material(si))
	return am


func _hat_far_commit() -> void:
	for ck: Vector3i in _hat_far:
		LoadingScreen.nabiz("sehir_2149")
		var mi := MeshInstance3D.new()
		mi.mesh = _acik(( _hat_far[ck] as SurfaceTool).commit(), 1.3)
		# sur taşı (yakınla aynı desen; SUR-4)
		mi.material_override = ESER.sur_uzak_mat(ck.z)
		mi.position = Vector3((ck.x + 0.5) * HAT_CELL, 0, (ck.y + 0.5) * HAT_CELL)
		mi.visibility_range_begin = HAT_BEGIN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		add_child(mi)
	_hat_far.clear()


# ---------------------------------------------------------------- G24: G-model gövdeler (scripts/world/gmodel*.gd)

## Eşlemesi olan öğe: gövdesi G-model olur (kurucu çağrılmaz; zemin eteği + model). Tepe noktası (yan görev işareti,
## uçuş formu) modelden (köşe gezmesi yok; DÜZELTME 12).
func _gm_hazirla(it: Dictionary) -> void:
	if not v2 or not GModel.acik():
		return
	var id := String(it["id"])
	var pl: Array = GModelEsleme.parcalar(id)
	if not pl.is_empty():
		var out: Array = []
		for pr: Dictionary in pl:
			var ad0 := String(pr["ad"])
			if not GModel.var_mi(ad0) or GModel.kutu(ad0) == AABB():
				print("GMODEL yuklenemedi id=%s ad=%s" % [id, ad0])
				return
			out.append([ad0, _gm_parca_hedef(id, String(pr["parca"]), float(it["k"]))])
		it["gm_parca"] = out
		stats["gm_eslenen"] = int(stats.get("gm_eslenen", 0)) + out.size()
		if not stats.has("gm_ids"):
			stats["gm_ids"] = []
		for pr: Array in out:
			(stats["gm_ids"] as Array).append(id + "/" + String(pr[0]))
		return
	var e: Dictionary = GModelEsleme.kayit(id)
	if e.is_empty() or e.has("parca"):
		return
	var ad := String(e["ad"])
	if not GModel.var_mi(ad) or GModel.kutu(ad) == AABB():
		print("GMODEL yuklenemedi id=%s ad=%s" % [id, ad])
		return
	var h := GModelEsleme.hedef(id)
	it["gm"] = e
	it["gm_hedef"] = h
	var u: Array = GModel.ust(ad, h)
	var hx := (it["holder"] as Node3D).transform
	it["ust"] = hx * (u[0] as Vector3)
	it["tepe"] = hx * (u[1] as Vector3)
	stats["gm_eslenen"] = int(stats.get("gm_eslenen", 0)) + 1
	if not stats.has("gm_ids"):
		stats["gm_ids"] = []
	(stats["gm_ids"] as Array).append(id)


## Bileşik anıt parçasının hedefi (tutucu yereli): yeri ve boyu modülün kendi ölçülerinden (bugünkü parçanın tabanı ve
## tepesi; parça kaidesiyle birlikte değişir)
func _gm_parca_hedef(id: String, parca: String, k: float) -> Dictionary:
	match parca:
		"konstantin":
			var kk := maxf(k * 1.6, 0.95)
			var o := {"kaide_w": 7.0, "kaide_h": 6.5, "govde_r": 1.6, "govde_h": 27.0, "tambur": 8, "renk": Color.WHITE,
				"cember": true, "baslik": "hac", "kaide_renk": Color.WHITE, "merdiven_yon": Vector3(0, 0, 1)}
			var tmp := Node3D.new()
			var r: Dictionary = IstForumlar.Y.sutun(tmp, Vector3(0, 0.1, 0), kk, o, 2)
			tmp.free()
			return {"uyum": "boy", "boy": float(r["ust"]) - 0.1, "ofs": Vector3(0, 0.1, 0), "on": "-z"}
		"tauri":
			# tak: _tauri'deki g düğümü (−wx·0,95, 0,1, 0; 90° dönük); orta kemerin tepesi
			var wx := 60.0 * k
			var ac := maxf(8.0 * k, 3.6)
			var yay := maxf(8.0 * k, 3.4)
			var ust := yay + ac * 0.5 + maxf(3.0 * k, 2.0)
			return {"uyum": "boy", "boy": ust + 0.4, "ofs": Vector3(-wx * 0.95, 0.1, 0), "on": "-z"}
		"augustaion":
			var cp := IstHipoAug._col_params(k)
			var top := 0.18 + 1.2 + 3.6 + float(cp["h"]) + 1.7 + 2.3
			return {"uyum": "boy", "boy": top - 0.18, "ofs": Vector3(0, 0.18, 0), "on": "-z"}
		"dikili_tas":
			var z := IstHipodrom._spina_z(k)
			var oh := 19.6 * k + 4.0
			return {"uyum": "boy", "boy": 4.5 + oh + 0.9 - 1.0, "ofs": Vector3(0, 1.0, float(z["obelisk"])), "on": "-z"}
		"yilanli_sutun":
			var z := IstHipodrom._spina_z(k)
			var sh := maxf(8.0 * k + 3.0, 6.5)
			return {"uyum": "boy", "boy": 1.7 + sh + 0.4 - 1.0, "ofs": Vector3(0, 1.0, float(z["yilanli"])), "on": "-z"}
		"tekfur":
			# G26b: saray gövdesi (kurucuda 20 × 11 m, 17 m + çatı 2,2; cephe +z). `tekfur3` revaklı cephesi +x → on "-x"
			# (cephe +z); boyu gövde + çatı. Arkası sur kesitinin önünde (z ≥ −5,5·k), merdiven kulesinden (x 10·k) 2 m ayrık:
			# kule tarafının tersine kayar.
			var b := (17.0 + 2.2) * k
			var hd := {"uyum": "boy", "boy": b, "on": "-x"}
			var ab := GModel.donusum("tekfur3", hd) * GModel.kutu("tekfur3")
			hd["ofs"] = Vector3(minf(0.0, 10.0 * k - 2.0 - ab.end.x), 0.0, maxf(0.0, -5.5 * k + 0.3 - ab.position.z))
			return hd
		"orme_dikili":
			var z := IstHipodrom._spina_z(k)
			var mh := 32.0 * k * 0.55 + 4.0
			return {"uyum": "boy", "boy": 2.6 + mh + 0.8 - 1.0, "ofs": Vector3(0, 1.0, float(z["orme"])), "on": "-z"}
	return {}


## Bileşik anıtın modülüne gövdesiz bayrağı (yalnız kurucu çağrısının süresince)
func _gm_govdesiz(id: String, ac: bool) -> void:
	var d := {}
	if ac:
		for pr: Dictionary in GModelEsleme.parcalar(id):
			d[String(pr["parca"])] = true
	match id:
		"konstantin", "tauri": IstForumlar.govdesiz = d
		"augustaion": IstHipoAug.govdesiz = d
		"hipodrom": IstHipodrom.govdesiz = d
		"tekfur": IstKbSaray.govdesiz = d


## Modelin konma noktası (alan yereli): görsel yüzeyinde (GModel.konma)
func _gm_konma(it: Dictionary) -> Vector3:
	var e: Dictionary = it["gm"]
	return (it["holder"] as Node3D).transform * GModel.konma(String(e["ad"]), it["gm_hedef"])


## Zemin eteği: modelin ayak izinin `etek` m dışına taşan alçak taş döşeme (eski kurucuların mermer/taş tabanının
## yerine; yamaçta modelin altı boş kalmaz). Üstü yerel y 0,12; 0,55 m kalın (arazinin içine iner).
func _gm_etek(n: Node3D, it: Dictionary, lod: int) -> void:
	var e: Dictionary = it["gm"]
	var pay := float(e.get("etek", 1.2))
	if pay <= 0.0:
		return
	var ad := String(e["ad"])
	var ab := GModel.donusum(ad, it["gm_hedef"]) * GModel.kutu(ad)
	var hh := 0.55
	var sz := Vector3(ab.size.x + pay * 2.0, hh, ab.size.z + pay * 2.0)
	# yamaçta kaide en alçak köşede toprağa iner (altı boş bir levha gibi havada duruyordu)
	var hx := (it["holder"] as Node3D).transform
	var oc := ab.get_center()
	var dus := func(x: float, z: float) -> float:
		var w := hx * Vector3(x, 0, z)
		return 0.12 - (IstGeo.h(w.x, w.z) - hx.origin.y)
	for i in 7:
		for j in 7:
			if i in [0, 6] or j in [0, 6]:
				hh = maxf(hh, float(dus.call(oc.x + (i / 6.0 - 0.5) * sz.x, oc.z + (j / 6.0 - 0.5) * sz.z)) + 0.35)
	hh = minf(hh, 9.0)
	sz.y = hh
	var pos := Vector3(oc.x, 0.12 - hh * 0.5, oc.z)
	if lod == 0:
		# alçak yanların ortasında taş basamak: kaideye oradan da çıkılır
		for yn: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			var kx := oc.x + yn.x * sz.x * 0.5
			var kz := oc.z + yn.y * sz.z * 0.5
			var d := float(dus.call(kx + yn.x * 0.6, kz + yn.y * 0.6))
			var bn := ceili(d / 0.28) - 1
			if d < 0.4 or d > 2.6:
				continue
			for i in bn:
				var bh := 0.12 - (i + 1) * d / (bn + 1)
				var dp := (i + 1) * 0.36
				var bb := Vector3(3.0 if yn.x == 0.0 else 0.36, bh + d + 0.4, 3.0 if yn.x != 0.0 else 0.36)
				Props.set_pattern(Props.solid(n, bb, Vector3(kx + yn.x * (dp - 0.18), bh - bb.y * 0.5, kz + yn.y * (dp - 0.18)), ESER.P_DOSEME), ESER.P_DOSEME.darkened(0.06), "flagstone")
	if lod == 0:
		var b := Props.solid(n, sz, pos, ESER.P_DOSEME)
		b.name = "GModelEtek"
		Props.set_pattern(b, ESER.P_DOSEME, "flagstone")
	else:
		var m := Props.box(n, sz, pos, ESER.P_DOSEME.darkened(0.15))
		m.name = "GModelEtek"


func _v2_item(id: String, p: Vector3, yaw: float, r: float, make: Callable, data := {}, far_merge := false) -> Dictionary:
	var holder := Node3D.new()
	holder.name = "Ist_" + id
	holder.position = p
	holder.rotation.y = yaw
	add_child(holder)
	var it := {"id": id, "pos": p, "yaw": yaw, "k": K2, "r": r, "have": [null, null, null], "holder": holder,
		"data": data, "mod": "v2", "make": make, "r1": R1_V2}
	if not _v2_ek.is_empty():
		it.merge(_v2_ek, true)
		_v2_ek = {}
	items.append(it)
	if far_merge:
		it["no2"] = true
		it["r1"] = HAT_BEGIN + HAT_CELL * 0.75 - r
		_hat_far_add(it)
	elif IstBaglama.atlanabilir_mi(it):
		IstBaglama.sil_atlanan += 1            # G19: _temizle siler; ağı kurulmaz
	else:
		_build(it, 2)
	return it


## G24: Ayasofya gövdesi G-model ("ayasofya", 1453 hâli, minaresiz): öğe sözlüğüne eklenecek gm alanları ({} kapalı)
var _v2_ek := {}

func _gm_aya_ek() -> Dictionary:
	if not v2 or not GModel.acik():
		return {}
	var e: Dictionary = GModelEsleme.kayit("ayasofya")
	if e.is_empty() or not GModel.var_mi(String(e["ad"])) or GModel.kutu(String(e["ad"])) == AABB():
		return {}
	var h := GModelEsleme.hedef("ayasofya")
	stats["gm_eslenen"] = int(stats.get("gm_eslenen", 0)) + 1
	if not stats.has("gm_ids"):
		stats["gm_ids"] = []
	(stats["gm_ids"] as Array).append("ayasofya")
	var u: Array = GModel.ust(String(e["ad"]), h)
	return {"gm": e, "gm_hedef": h, "gm_ust_yerel": u}


func _make_aya(n: Node3D, lod: int) -> void:
	var it_aya: Dictionary = {}
	for o: Dictionary in items:
		if String(o["id"]) == "ayasofya":
			it_aya = o
			break
	if it_aya.has("gm"):
		# G24: gövde G-model (_build kurşun ve paletten sonra ekler); burada kurulacak bir şey yok. Kabuk (iç mekân)
		# bölümünkü (ByzCity.aya_exterior + Ayasofya kabuğu): bölüm kendi Ayasofya'sını kurar (baglama.gd).
		return
	# Var olan model × AYA_K (taban ~54 m, kubbe tepesi ~40 m); kapı ve basamak da büyür (anıtsal kapı: kabul)
	var sc := Node3D.new()
	sc.scale = Vector3.ONE * AYA_K
	n.add_child(sc)
	var off := Node3D.new()
	off.position = -ByzCity.AYA
	sc.add_child(off)
	ByzCity.aya_exterior(off)
	LoadingScreen.nabiz("sehir_aya_dis")
	if lod >= 2:
		# Uzak katmanda iç kabuk kurulmaz: gövdenin üstü (kubbeler arası kurşun çatı) yukarıdan boş görünüyordu
		Props.box(sc, Vector3(33.0, 0.4, 33.0), Vector3(0, 16.3, 0), Color("6c737c"))
	if lod <= 1:
		var inner := Node3D.new()
		inner.position = ByzCity.AYA
		off.add_child(inner)
		Ayasofya._shell_walls(inner)
		Ayasofya._narthex(inner)
		Ayasofya._apse(inner)
		Ayasofya._domes(inner)


## Hub şehri: mektup bölümünün kurucuları (ByzCity "walls": zemin, cadde ve evleri, kançılarya, iç sur ve Romanos kemeri,
## saray avlusu, kubbeli kiliseler, dolgu evler) — ByzCity.far_hub'ın kurduğu parçaların aynısı; ama şehrin katmanlı
## pişirmesiyle (ByzCity.far_hub'daki World1453.bake köşe renkli parçaların rengini silip bembeyaz bırakıyordu, ŞEHİR-3).
## Kişiler, yazılar atılır; ışıklar yalnız yakın katmanda.
## G22: hub bölünmüş mü (yeni surda; `--saray-eski` değil) ve katman başına bir kez kurulan iki parça: TEK ByzCity aynı
## kurucu sırasıyla kurulur (genel RNG ve Props önbellekleri bugünkü gibi tüketilsin), çocukları iki tutucuya dağıtılır;
## hangi öğe önce kurulursa ikisini kurar, öbürü hazır parçasını alır.
var _hub_bol := false
var _hub_parca := {}

func _make_hub(n: Node3D, lod: int) -> void:
	var t0 := Time.get_ticks_msec()
	if _hub_bol:
		_hub_parca_al(n, lod, "sur")
		stats["hub_ms"] = Time.get_ticks_msec() - t0
		return
	var c := ByzCity.new()
	c.part = "walls"
	# TAŞIMA-12: yeni surda uzak hub kesimin gerçek yerinde (SurHub.hub_v2; IstBaglama.donusum, hub_xf) ve kutu iç sur,
	# kuleler, Romanos kemeri KURULMAZ: sur v2'nin kendi kara suru dilimleri (Romanos kapı dilimi dahil); döşeme iç surun
	# şehir yüzünde biter, Giustiniani'nin iskelesi aynı yerde. `--eskisur` (ya da `--eskisur=hub`) eski kutu sur.
	var yeni: bool = load("res://scripts/world/ist/sur_set_hub.gd").uzak_yeni()
	c.sur_yeni = yeni
	c._build_ground()
	c._build_street()
	c._build_chancery()
	if yeni:
		c._build_giust_yeri(34.0)
	else:
		c._build_walls()
	c._build_palace()
	c._build_small_skyline()
	c._build_fill()
	for ch in c.get_children():
		c.remove_child(ch)
		n.add_child(ch)
	c.free()
	_hub_ayikla(n, lod)
	# TUR-6: _hub_palet(n) denendi: karelerde turuncu çatı/pastel küme değişmedi (renk başka yoldan geliyor; bulunamadı) ve
	# kopya malzeme/ağlar çizim çağrısı ekliyordu → kapalı (rapor: F kısmen)
	stats["hub_ms"] = Time.get_ticks_msec() - t0


func _make_hub_saray(n: Node3D, lod: int) -> void:
	var t0 := Time.get_ticks_msec()
	_hub_parca_al(n, lod, "saray")
	stats["hub_saray_ms"] = Time.get_ticks_msec() - t0


func _hub_parca_al(n: Node3D, lod: int, ad: String) -> void:
	if not _hub_parca.has(lod) or not (_hub_parca[lod] as Dictionary).has(ad):
		_hub_parca_birak(lod)
		_hub_parca[lod] = _hub_bolunmus_kur(lod)
	var tut: Node3D = (_hub_parca[lod] as Dictionary)[ad]
	(_hub_parca[lod] as Dictionary).erase(ad)
	for ch in tut.get_children():
		tut.remove_child(ch)
		n.add_child(ch)
	tut.free()
	if (_hub_parca[lod] as Dictionary).is_empty():
		_hub_parca.erase(lod)


## Alınmamış yarı (öbür öğe o katmanda hiç kurulmadıysa ya da katman ikinci kez kurulunca) ağaç dışında durur: şehirle
## birlikte kendiliğinden silinmez, her şehir kuruluşunda bellekte kalıyordu. lod < 0: hepsi
func _hub_parca_birak(lod := -1) -> void:
	for l: int in _hub_parca.keys():
		if lod >= 0 and l != lod:
			continue
		for t: Variant in (_hub_parca[l] as Dictionary).values():
			if is_instance_valid(t):
				(t as Node).free()
		_hub_parca.erase(l)


func _notification(ne: int) -> void:
	if ne == NOTIFICATION_PREDELETE:
		_hub_parca_birak()


## Bölünmüş hub'ın iki parçası (sur: hub yereli; saray: saray_kok yereli = hub yereli) ayrık tutucularda
func _hub_bolunmus_kur(lod: int) -> Dictionary:
	var c := ByzCity.new()
	c.part = "walls"
	c.sur_yeni = true
	c.bolunmus = true
	c.bol_karar = true
	c._v2 = true
	c._saray_kok_kur()
	# far_hub / ByzCity._kur_bolunmus ile aynı sıra; yeni surda kutu iç sur, kuleler, Romanos kemeri kurulmaz
	c._k = c.saray_kok
	c._build_ground()
	c._build_street()
	c._build_chancery()
	c._k = c
	c._build_ground()
	c._build_giust_yeri(34.0)
	c._build_nobet()
	c._k = c.saray_kok
	c._build_palace()
	c._k = c
	c._build_small_skyline()
	c._build_fill()
	var sur := Node3D.new()
	var saray := Node3D.new()
	var sk := c.saray_kok
	c.remove_child(sk)
	for ch in sk.get_children():
		sk.remove_child(ch)
		saray.add_child(ch)
	sk.free()
	for ch in c.get_children():
		c.remove_child(ch)
		sur.add_child(ch)
	c.free()
	_hub_ayikla(sur, lod)
	_hub_ayikla(saray, lod)
	return {"sur": sur, "saray": saray}


## Uzak hub'da kişiler, yazılar, etkileşim alanları atılır; ışıklar yalnız yakın katmanda
func _hub_ayikla(n: Node3D, lod: int) -> void:
	for x in n.find_children("*", "", true, false):
		if not is_instance_valid(x):
			continue
		if x is Person or x is Label3D or x is Area3D or (x is Light3D and lod > 0):
			x.get_parent().remove_child(x)
			x.free()


## TUR-6: hub şehrinin (yayındaki bölümün kurucuları) pastel duvarları ve parlak turuncu çatıları havadan "oyuncak" küme
## okunuyordu (hava_05). Yalnız v2'deki kopyasında malzeme renkleri v2 paletine çekilir (kaynak malzeme değişmez: kopya).
## Turuncu çatı → soluk kiremit; pembe/sarı/açık pastel sıva → kireç/aşı/gül sıva; çok doygun her şey yarı doygunluğa.
static var _hub_mat := {}
const HUB_KIREMIT := Color("9a5a44")
const HUB_SIVA := [Color("cbbea4"), Color("b99467"), Color("b48c7a")]

static func _hub_renk(c: Color) -> Color:
	if c.s > 0.45 and c.h > 0.015 and c.h < 0.11 and c.v > 0.45:
		return c.lerp(HUB_KIREMIT, 0.75)
	if c.v > 0.62 and c.s > 0.12:
		var hedef: Color = HUB_SIVA[0]
		if c.h > 0.9 or c.h < 0.03:
			hedef = HUB_SIVA[2]
		elif c.h > 0.08 and c.h < 0.17:
			hedef = HUB_SIVA[1]
		return c.lerp(hedef, 0.65)
	if c.s > 0.5:
		return Color.from_hsv(c.h, c.s * 0.6, c.v * 0.92, c.a)
	return c


static func _hub_palet(n: Node) -> void:
	for x in n.find_children("*", "GeometryInstance3D", true, false):
		var gi := x as GeometryInstance3D
		if gi.material_override is StandardMaterial3D:
			gi.material_override = _hub_kopya(gi.material_override as StandardMaterial3D)
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh is ArrayMesh:
			_hub_kose(gi as MeshInstance3D)
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			var mi := gi as MeshInstance3D
			for si in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(si)
				if m == null:
					m = mi.mesh.surface_get_material(si)
				if m is StandardMaterial3D:
					mi.set_surface_override_material(si, _hub_kopya(m as StandardMaterial3D))


## Köşe renkli ağlar (LowPoly çatı/duvar): renkler aynı eşlemeden geçer (ağın kopyası; kaynak ağ paylaşılıyorsa bozulmaz)
static var _hub_ag := {}
static func _hub_kose(mi: MeshInstance3D) -> void:
	var am := mi.mesh as ArrayMesh
	var id := am.get_instance_id()
	if _hub_ag.has(id):
		mi.mesh = _hub_ag[id]
		return
	var yeni := ArrayMesh.new()
	var degisti := false
	for si in am.get_surface_count():
		var arr := am.surface_get_arrays(si)
		var cols = arr[Mesh.ARRAY_COLOR]
		if cols is PackedColorArray and (cols as PackedColorArray).size() > 0:
			var pc := cols as PackedColorArray
			for i in pc.size():
				var c2 := _hub_renk(pc[i])
				if c2 != pc[i]:
					pc[i] = c2
					degisti = true
			arr[Mesh.ARRAY_COLOR] = pc
		yeni.add_surface_from_arrays(am.surface_get_primitive_type(si), arr)
		yeni.surface_set_material(si, am.surface_get_material(si))
	_hub_ag[id] = yeni if degisti else am
	if degisti:
		mi.mesh = yeni


static func _hub_kopya(m: StandardMaterial3D) -> StandardMaterial3D:
	var id := m.get_instance_id()
	if _hub_mat.has(id):
		return _hub_mat[id]
	var yeni := _hub_renk(m.albedo_color)
	if yeni == m.albedo_color:
		_hub_mat[id] = m
		return m
	var d := m.duplicate() as StandardMaterial3D
	d.albedo_color = yeni
	_hub_mat[id] = d
	return d


func _make_blakherna(n: Node3D, lod: int) -> void:
	# Blakherna Sarayı (ŞEHİR-3): bölümün düz kutu kabuğu yerine saray gibi kurulur (Tekfur Sarayı dili: üç kat, kemerli
	# pencere sıraları, revak, balkon, kırma çatı, yan kuleler, şehir yanında avlu): scripts/world/ist/sehir_eser.gd
	ESER.palace(n, lod, gece)


# ---------------------------------------------------------------- uzun hatlar

## Polyline'ı sadeleştir: < 7° kırıkları birleştir (köşe kulesi sayısı azalsın)
static func _sade(pl: PackedVector2Array) -> PackedVector2Array:
	if pl.size() < 3:
		return pl
	var out := PackedVector2Array([pl[0]])
	var last := pl[0]
	for i in range(1, pl.size() - 1):
		var a := (pl[i] - last).normalized()
		var b := (pl[i + 1] - pl[i]).normalized()
		if absf(a.angle_to(b)) > deg_to_rad(7.0) or last.distance_to(pl[i]) > 260.0:
			out.append(pl[i])
			last = pl[i]
	out.append(pl[pl.size() - 1])
	return out


func _hatlar_v2() -> void:
	# Kapı aralıkları: hattın üstüne oturan kayıtlar (yay boyu ± yarım genişlik)
	var gaps := {}
	for it: Dictionary in items:
		LoadingScreen.nabiz("sehir_2352")
		var fix: Dictionary = YER2.get(String(it["id"]), {})
		if fix.has("hat"):
			var ad := String(fix["hat"])
			if not gaps.has(ad):
				gaps[ad] = []
			var g := float(it["r"]) * 1.4
			if it.has("glen"):
				g = float(it["glen"])
			elif fix.has("glen"):
				# deniz surunun modül kapıları (Petrion, Fener, Ahırkapı, Bukoleon, Galata): hat burada kesilir, yürüme yolu ve kavuşma
				# dolguları kapıyı da görür
				var gal := String(it["id"]) == "galata_sur"
				g = IstGalataSur.boy(float(it["k"])) - 0.6 if gal else float(fix["glen"])
				var hp := _sade(IstGeo.yol(ad))
				var hs := _snap(hp, Vector2(it["pos"].x, it["pos"].z))
				it["s0"] = float(hs["s"]) - g * 0.5
				it["s1"] = float(hs["s"]) + g * 0.5
				it["a2"] = (hs["p"] as Vector2) - (hs["d"] as Vector2) * g * 0.5
				it["b2"] = (hs["p"] as Vector2) + (hs["d"] as Vector2) * g * 0.5
				it["walk"] = float(it["pos"].y) + (IstGalataSur.yol(float(it["k"])).x if gal else float(MODUL_YOL[String(it["id"])]))
				it["kapi_hat"] = ad
			elif String(it["mod"]) == "surlar":
				g = IstSurlar._gate_len(String(it["id"]), float(it["k"]))
			else:
				# SUR-4 (süreklilik): modül parçaları (Galata kapısı, Haliç kapıları, Mermer Kule) yarıçaplarının 1,4 katı
				# kesiyordu; parçanın sur gövdesi bundan kısa: iki yanda 10–40 m'lik boşluk kalıyordu (Galata'da 80 m).
				# Kesik parçanın gerçek gövdesine indirilir (dilim uçları parçanın içine biraz girer: boşluk kalmaz).
				g = float(it["r"]) * 0.8
			gaps[ad].append([Vector2(it["pos"].x, it["pos"].z), g])
	var seed := 0
	for ad: String in HAT:
		LoadingScreen.nabiz("sehir_2373")
		var pl := _sade(IstGeo.yol(ad))
		if pl.size() < 2:
			continue
		var cfg: Dictionary = HAT[ad]
		var cuts: Array = []
		for g: Array in gaps.get(ad, []):
			var sn := _snap(pl, g[0])
			cuts.append([float(sn["s"]) - float(g[1]) * 0.5, float(sn["s"]) + float(g[1]) * 0.5])
		var kapilar := _deniz_kapilari(ad, pl, cuts)
		for kp: Dictionary in kapilar:
			cuts.append([float(kp["s"]) - KAPI_DILIM * 0.5, float(kp["s"]) + KAPI_DILIM * 0.5])
		# Deniz surlarında kule ve merdiven dilim başına değil hat boyunca dizilir (kısa dilimde kule bütün yeri kaplıyor, merdiven
		# komşu dilime taşıyordu): son = son kulenin ve son merdivenin yay boyu; engel = surun dışına kurulan yapılar
		var son := {"kule": -INF, "mer": -60.0, "engel": _dis_engel(ad, pl)}
		# Köşe kuleleri: hangi köşede (kapı koşusunun içine ya da önceki köşeye 15 m'den yakın düşen kurulmaz; ŞEHİR-3:
		# Altın Kapı kümesinde kapının yürüme yolunu 11 m'lik dolu kule kesiyordu). Kulesiz köşede dilimler uç uca biter.
		var kose_var := {}
		var sv := 0.0
		var son_kose := -INF
		for i in range(1, pl.size() - 1):
			sv += pl[i - 1].distance_to(pl[i])
			var kapida := false
			for c: Array in cuts:
				if sv > float(c[0]) - 6.0 and sv < float(c[1]) + 6.0:
					kapida = true
			if not kapida and sv - son_kose > 15.0:
				kose_var[i] = true
				son_kose = sv
		var s_acc := 0.0
		for i in pl.size() - 1:
			var a := pl[i]
			var b := pl[i + 1]
			var L := a.distance_to(b)
			var d := (b - a) / L
			var corner := 4.5 if kose_var.has(i) else 0.0
			if kose_var.has(i):
				son["kule"] = s_acc
			for kp: Dictionary in kapilar:
				if float(kp["s"]) >= s_acc and float(kp["s"]) < s_acc + L:
					seed += 1
					var kq := a + d * (float(kp["s"]) - s_acc)
					var kc := _hat_piece(ad, String(cfg["kur"]), kq, d, KAPI_DILIM, seed, kp["o"])
					kc["s0"] = float(kp["s"]) - KAPI_DILIM * 0.5
					kc["s1"] = float(kp["s"]) + KAPI_DILIM * 0.5
					kc["a2"] = kq - d * KAPI_DILIM * 0.5
					kc["b2"] = kq + d * KAPI_DILIM * 0.5
			var end_c := 4.5 if kose_var.has(i + 1) else 0.0
			# Bu kenarın kapılarla bölünmüş aralıkları
			var iv: Array = [[corner, L - end_c]]
			for c: Array in cuts:
				var c0 := float(c[0]) - s_acc
				var c1 := float(c[1]) - s_acc
				var nv: Array = []
				for v: Array in iv:
					if c1 <= v[0] or c0 >= v[1]:
						nv.append(v)
					else:
						if c0 > v[0]:
							nv.append([v[0], c0])
						if c1 < v[1]:
							nv.append([c1, v[1]])
				iv = nv
			for v: Array in iv:
				var span := float(v[1]) - float(v[0])
				if span < 6.0:
					continue
				var n := maxi(1, int(ceil(span / float(cfg["max"]))))
				# Eğimde kısa dilim: dilim boyunca 1,6 m'den fazla düşü olmasın
				var dh := absf(IstGeo.h(a.x + d.x * v[0], a.y + d.y * v[0]) - IstGeo.h(a.x + d.x * v[1], a.y + d.y * v[1]))
				# (ŞEHİR-3: en kısa dilim 30 → 12 m; Galata/Haliç yamacında dilimler arası 4–9 m'lik basamak kalıyordu)
				# (kara surunda kısa dilim kule kapılarını ve köşe sayısını artırıp yürüyüşü bozuyordu: kara 30 m'de kalır)
				n = maxi(n, mini(int(ceil(dh / 1.4)), int(span / (30.0 if String(cfg["kur"]) == "kara" else 12.0))))
				var lens: Array = []
				var hl := float(IstHalicSur.dims(K_SUR)["L"])
				if String(cfg["kur"]) == "halic" and dh < 2.5 and span >= hl:
					# Haliç: modülün 80 m'lik parçaları (kapı, rıhtım) + kalanı parametreli deniz suru
					var kk := int(span / hl)
					var rem := span - kk * hl
					if rem > 0.05 and rem < 8.0:
						kk -= 1
						rem += hl
					for q in kk:
						lens.append(hl)
					if rem > 0.05:
						lens.insert(kk / 2, rem)
				else:
					for q in n:
						lens.append(span / n)
				var s0 := float(v[0])
				for pl_len: float in lens:
					var mid := a + d * (s0 + pl_len * 0.5)
					seed += 1
					var pc := _hat_piece(ad, String(cfg["kur"]), mid, d, pl_len, seed, _dilim_duzen(s_acc + s0, pl_len, s_acc + L if kose_var.has(i + 1) else INF, son))
					pc["s0"] = s_acc + s0
					pc["s1"] = s_acc + s0 + pl_len
					pc["a2"] = a + d * s0
					pc["b2"] = a + d * (s0 + pl_len)
					s0 += pl_len
			# Köşe kulesi (iç köşe ve dış köşedeki kopukluğu örter; tepesi yürüme yolu hizasında). Kapı koşusunun içine
			# ya da bir önceki köşeye 15 m'den yakın düşen kurulmaz (ŞEHİR-3: Altın Kapı kümesinde kapının yürüme yolunu
			# 11 m'lik dolu kule kesiyordu)
			if kose_var.has(i):
				var kc := _kose(ad, String(cfg["kur"]), a, _son_walk(ad, s_acc - 4.5))
				kc["s0"] = s_acc - 4.5
				kc["s1"] = s_acc + 4.5
				kc["a2"] = a - (a - pl[i - 1]).normalized() * 4.5
				kc["b2"] = a + d * 4.5
			s_acc += L
		_basamaklar(ad, String(cfg["kur"]))
		_kose_dolgu(ad, String(cfg["kur"]))
		if ad == "kara_suru":
			# OTURTMA: sur kuşağının arazisi tek kaynaktan (düzlük kayıtları), hendek bandında arazi ağı kesilir
			# (SUR-4'ün hendek oyması _hendek_oy yerine; dış kademe kaydı dilimlerin kendi kurulumunca okunur)
			OTURTMA.temizle()
			var alan := OTURTMA.kur(self, ad)
			var dn := get_parent()
			if dn != null and dn.has_method("yenile"):
				dn.call("yenile", alan)
			if dn != null and dn.has_method("kusak_maskele"):
				dn.call("kusak_maskele")
			_ates_alani(pl)
	# Bozdoğan (iki tepe arası, altından Mese kolu geçer)
	var bz := IstGeo.yol("bozdogan")
	if bz.size() >= 2:
		var a := bz[0]
		var b := bz[bz.size() - 1]
		var L := a.distance_to(b)
		var mid := (a + b) * 0.5
		var d := (b - a) / L
		var lo := INF
		for k in 9:
			var q := a.lerp(b, k / 8.0)
			lo = minf(lo, IstGeo.h(q.x, q.y))
		var brg := atan2(d.x, -d.y)
		var uz := L / K_UNLU
		var it := _v2_item("bozdogan", Vector3(mid.x, lo - 0.1, mid.y), -brg, L * 0.5,
			func(n: Node3D, lod: int) -> void: IstKemerSu.build_bozdogan(n, K_UNLU, lod, uz))
		it["girdi"] = [uz]
		it["data"] = {"gorev": true}
		hat_items.append(it)
		quest2["BOZDOGAN"] = {"p": Vector3(mid.x, lo + float(IstKemerSu.params(K_UNLU, uz)["hmax"]) + 9.0, mid.y), "r": 34.0}
	# Mese revaklı dilimleri: forumların arasında, ana Mese boyunca
	var mese := IstGeo.yol("mese")
	if mese.size() >= 2:
		for i in mese.size() - 1:
			var a := mese[i]
			var b := mese[i + 1]
			var L := a.distance_to(b)
			var d := (b - a) / L
			var n := maxi(1, int(L / 70.0))
			for k in n:
				var mid := a + d * ((k + 0.5) * L / n)
				# dilimin hiçbir yeri bir anıtın (forum, sütun…) tabanına girmesin: beş noktada sına
				var hit := false
				for t in 5:
					if _near_item(a + d * ((k + t / 4.0) * L / n), 4.0):
						hit = true
				if hit:
					continue
				# çarşı düz bir döşeme: arazi dilim boyunca ortasının düzeyine getirilir, iki ucu cadde boyunca yumuşar (yokuşta bir
				# ucu toprağa gömülü, öbürü havadaydı)
				var hl := IstGeo.h(mid.x, mid.y)
				var ln := L / n - 2.0
				var nd2 := maxi(2, ceili(ln / 10.0))
				for t in nd2 + 1:
					IstGeo.duzle(mid + d * lerpf(-ln * 0.5 + 8.0, ln * 0.5 - 8.0, float(t) / nd2), 14.0, hl, 7.0)
				var it := _v2_item("mese_%d_%d" % [i, k], Vector3(mid.x, hl - 0.03, mid.y), -atan2(d.x, -d.y), ln * 0.5,
					func(nd: Node3D, lod: int) -> void: IstForumlar.build_mese(nd, ln, K2, lod))
				var mo := IstForumlar.mese_olcu(K2)
				it["girdi"] = [ln]
				it["yan_damga"] = []
				for s: float in [-1.0, 1.0]:
					(it["yan_damga"] as Array).append([mid + Vector2(-d.y, d.x) * s * (mo.x + (mo.y + mo.z) * 0.5), (mo.y + mo.z) * 0.5 + 0.3, ln * 0.5 + 2.0])
				hat_items.append(it)
	# Zincir: Eugenios'tan Galata'ya yüzen kütükler üstünde (halic_eugenios kulesi kıyıda)
	var zc := IstGeo.yol("zincir")
	if zc.size() >= 2:
		var a := zc[0]
		for q: Dictionary in items:
			if String(q["id"]) == "halic_eugenios":
				# tek zincir: başı Eugenios Kulesi'nin rıhtımının önünde (kulenin kendi zinciri denizde bitiyor, bu da kuleden 82 m ötede başlıyordu)
				var zbas := Transform3D(Basis(Vector3.UP, float(q["yaw"])), q["pos"]) * Vector3(0, 0, IstHalicZincir.zincir_basi(float(q["k"])))
				a = Vector2(zbas.x, zbas.z)
		var b := zc[zc.size() - 1]
		var mid := (a + b) * 0.5
		var d := (b - a).normalized()
		var L := a.distance_to(b)
		var it := _v2_item("zincir", Vector3(mid.x, 0.0, mid.y), -atan2(d.x, -d.y), L * 0.5, _make_zincir.bind(L))
		it["girdi"] = [L]
		quest2["ZINCIR"] = {"p": Vector3(mid.x, 8.0, mid.y), "r": 45.0}
		hat_items.append(it)


## Tolga'nın şehir bölümlerinin v2'de oturacağı alanlar (dünya dikdörtgenleri): hub (6b, 7b, 10h, 12b, 23, 24) Romanos
## Kapısı'nın iç yanında, kapıdan Mese koluna giden cadde yönünde; Ayasofya meydanı (24, 25, 26, 31o) Ayasofya'nın batısında.
var _oyun: Array = []

func oyun_alanlari() -> Array:
	if not _oyun.is_empty():
		return _oyun
	# G22: yeni surda hub bölünmüş: sur parçası (hub_v2'de) + Ayasofya meydanı + iç mahalle (SONDA: hub_xf ar[0]'ı hub sayar)
	var shub = load("res://scripts/world/ist/sur_set_hub.gd")
	if shub.uzak_yeni() and not ("--saray-eski" in OS.get_cmdline_user_args()):
		_oyun = [IstBaglama._rect_xf(shub.hub_v2(), ByzCity.SUR_RECT.grow(2.0)), _meydan_rect(), saray_alani()]
		return _oyun
	for it: Dictionary in items:
		if String(it["id"]) == "romanos":
			var p: Vector3 = it["pos"]
			var h := it["holder"] as Node3D
			# kapının yerel −z'si şehir (surlar: dış yüz +z)
			var inn := (h.transform.basis * Vector3(0, 0, -1)).normalized()
			var c := Vector2(p.x, p.z) + Vector2(inn.x, inn.z) * 75.0
			_oyun.append(Rect2(c - Vector2(45, 45), Vector2(90, 90)))
	_oyun.append(_meydan_rect())
	return _oyun


## G22: iç mahallenin (saray avlusu, kançılarya, meydan) oyun alanı: dünya dikdörtgeni (hub_v2 · (IC_RECT + SARAY_OFS))
static func saray_alani() -> Rect2:
	var shub = load("res://scripts/world/ist/sur_set_hub.gd")
	var o: Vector3 = shub.SARAY_OFS
	return IstBaglama._rect_xf(shub.hub_v2(), Rect2(ByzCity.IC_RECT.position + Vector2(o.x, o.z), ByzCity.IC_RECT.size).grow(2.0))


## Hub'ın (Romanos Kapısı'nın iç yanı; Bölüm 6b, 7b, 10h, 12b, 23, 24) ByzCity "walls" parçasının yerel → dünya dönüşümü.
## BAĞLAMA ile aynı kural (IstBaglama: v2 yalnız ötelenir, dönmez): bölümün çapası (ByzCity yerel HUB_ORTA = (−4, −13))
## oyun alanının ortasında; eksenler dünya eksenleri. Uçuşta görülen hub ile bölümde oynanan hub aynı yerde ve aynı.
const HUB_ORTA := Vector2(-4.0, -13.0)
var _hub_xf := Transform3D()

func hub_xf() -> Transform3D:
	if _hub_xf != Transform3D():
		return _hub_xf
	# TAŞIMA-12: yeni surda hub kesimin gerçek yerinde (oynanan hub ile aynı: SurHub.hub_v2)
	var shub = load("res://scripts/world/ist/sur_set_hub.gd")
	if shub.uzak_yeni():
		_hub_xf = shub.hub_v2()
		return _hub_xf
	var ar := oyun_alanlari()
	if ar.size() < 2:
		return _hub_xf
	var c: Vector2 = (ar[0] as Rect2).get_center()
	var o := Vector3(c.x - HUB_ORTA.x, 0.0, c.y - HUB_ORTA.y)
	var g := o + Vector3(0, 0, -10)
	o.y = IstGeo.h(g.x, g.z)
	_hub_xf = Transform3D(Basis.IDENTITY, o)
	return _hub_xf


## Ayasofya meydanı oyun alanı (24, 25, 26, 31o): Ayasofya'nın batısında (narteks önü), 55 × 50 m
static func _meydan_rect() -> Rect2:
	var aw := IstGeo.w2(0, 0)
	return Rect2(aw + Vector2(-42.0 * AYA_K - 55.0, -25), Vector2(55, 50))


func _near_item(p: Vector2, pad: float) -> bool:
	for it: Dictionary in items:
		if String(it["mod"]) == "v2":
			continue
		var q: Vector3 = it["pos"]
		if Vector2(q.x, q.z).distance_to(p) < float(it["r"]) + pad:
			return true
	return false


## SUR-4 (madde 1, süreklilik): ardışık iki dilimin (ya da dilim–kapı koşusunun) kavuştuğu yerde hat kırılıyorsa dış yanda
## kama biçimli boşluk kalıyordu (iç surda köşe kulesi örter; dış sur, parateikhion, hendek duvarları ve set açık kalıyordu;
## köşe kulesinin kurulmadığı köşelerde iç sur da). Her kavuşmada kesitin her şeridi için iki uç arasını kapatan dörtgen
## prizma (yakın/orta/uzak katmanda; yakında çarpışmalı). Şeritler yerel kesitten (IstSurlar.dims) ya da deniz suru kalınlığından.
var kose_dolgu_n := 0

func _kose_dolgu(ad: String, kur: String) -> void:
	var list: Array = []
	for it: Dictionary in hat_items + items:
		var on := String(it.get("hat", "")) == ad or String(it.get("kapi_hat", "")) == ad
		if on and it.has("s0") and it.has("a2") and not String(it["id"]).begins_with("kose_") and not list.has(it):
			list.append(it)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["s0"]) < float(b["s0"]))
	var bands: Array = []           # [z0, z1, alt (tabandan), üst (tabandan, "walk" = yürüme yolu), renk, desen]
	match kur:
		"kara":
			var d := IstSurlar.dims(K_SUR)
			var MD := float(d["MD"])
			# OTURTMA: toprak şeritleri (peribolos, teras) arazinin 0,12 m altında: zemin arazinin kendisi (tek yer); şerit
			# yalnız kırpma dikişinin arkasını kapatır. Duvar şeritleri temel payıyla 3 m aşağı iner.
			bands = [[float(d["zi0"]), float(d["zi1"]), -3.5, "walk", Color("cdbd9e"), "ashlar"],
				[float(d["zi1"]), float(d["zo0"]), -3.0, -0.12, IstSurlar.C_EARTH, "dirt"],
				[float(d["zo0"]), float(d["zo1"]), -3.5, float(d["OH"]), Color("c5b597"), "ashlar"],
				[float(d["zo1"]), float(d["zm0"]) - 1.8, -4.0, -0.12, Color("857158"), "dirt"],
				[float(d["zm0"]) - 1.8, float(d["zm0"]) - 0.9, -1.0, 1.6, Color("b5a585"), "ashlar"],
				# OTURTMA: hendek şeritleri (dik prizma, düz tek renk taban) görünen yüz değil: üstlerinde dilimlerle aynı
				# hendek kesiti (harpuşta, taş örgü yüz, çamur taban) kurulur; prizmalar kesitin altında yalnız arka dolgu
				[float(d["zm0"]) - 0.9, float(d["zm0"]), -MD - 0.4, -0.35, Color("a89878"), "ashlar"],
				[float(d["zm0"]), float(d["zm1"]), -MD - 1.2, -MD - 0.4, SURZEMIN.CAMUR, "dirt"],
				[float(d["zm1"]), float(d["zm1"]) + 0.9, -MD - 0.4, -0.35, Color("a89878"), "ashlar"]]
		"blakherna":
			bands = [[-0.5, 4.6, -3.0, "walk", Color("cdbd9e"), "ashlar"]]
		_:
			# iki yarım şerit: aralıksız köşede bütün şeridin kaması papyon biçiminde çapraz çıkıyor, alanı sıfır sayılıp hiç
			# kurulmuyordu (surda boydan boya yarık, içinden gök görünüyordu)
			var T := _walk_w(kur) + 0.9
			bands = [[-T * 0.5, 0.0, -3.0, "walk", Color("c8bca4"), "ashlar"], [0.0, T * 0.5, -3.0, "walk", Color("c8bca4"), "ashlar"]]
	for i in list.size() - 1:
		var A: Dictionary = list[i]
		var B: Dictionary = list[i + 1]
		var gap := float(B["s0"]) - float(A["s1"])
		# (kısa kenarlarda iki köşe kulesi arası < 6 m'lik aralığa dilim kurulmuyordu: 26 m'ye kadar olan aralık da doldurulur)
		if gap > 30.0 or gap < -2.0:
			continue
		var pa: Vector2 = A["b2"]
		var pb: Vector2 = B["a2"]
		var da: Vector2 = ((A["b2"] as Vector2) - (A["a2"] as Vector2)).normalized()
		var db: Vector2 = ((B["b2"] as Vector2) - (B["a2"] as Vector2)).normalized()
		var bend := absf(da.angle_to(db))
		if bend < deg_to_rad(1.5) and pa.distance_to(pb) < 0.3:
			continue
		var oa := _out(da, pa, ad)
		var ob := _out(db, pb, ad)
		var ya := float(A["pos"].y)
		var yb := float(B["pos"].y)
		var y0 := minf(ya, yb)
		var wtop := maxf(float(A.get("walk", ya + _walk_h(kur))), float(B.get("walk", yb + _walk_h(kur))))
		var top_off := maxf(ya, yb) - y0
		var cen := (pa + pb) * 0.5
		var polys: Array = []
		var dya := ya + _dis_dy(A) - y0 if kur == "kara" else 0.0
		var dyb := yb + _dis_dy(B) - y0 if kur == "kara" else 0.0
		var bi := 0
		# Şerit: iki uç arasında hattın kendisini izler (kırık noktalarında gönye); aralık yoksa (kulesiz köşe) tek kama
		var sA := float(A["s1"])
		var sB := float(B["s0"])
		var izp: Array = [[pa, oa]]
		if sB - sA > 0.5:
			var hp := _sade(IstGeo.yol(ad))
			var acc := 0.0
			var ss: Array = []
			var nn := int(ceil((sB - sA) / 2.5))
			for k in range(1, nn):
				ss.append(sA + (sB - sA) * k / nn)
			for vi in range(1, hp.size() - 1):
				acc += hp[vi - 1].distance_to(hp[vi])
				if acc > sA + 0.3 and acc < sB - 0.3:
					ss.append(acc)
			ss.sort()
			for sv: float in ss:
				var qd := _hat_nokta(hp, sv)
				izp.append([qd["p"], _out(qd["d"], qd["p"], ad) * float(qd["m"])])
		izp.append([pb, ob])
		var qs: Array = []
		for bd: Array in bands:
			var z0 := float(bd[0])
			var z1 := float(bd[1])
			var ql: Array = []
			# aralıksız köşenin iç yanında dilimler iç içe: oradaki yarım şerit duvar üstüyle aynı düzlemde titrerdi
			if izp.size() == 2 and kur != "kara" and maxf((pb + ob * z0 - pa - oa * z0).dot(da), (pb + ob * z1 - pa - oa * z1).dot(da)) < 0.02:
				qs.append(ql)
				continue
			for k in izp.size() - 1:
				var P0: Vector2 = izp[k][0]
				var N0: Vector2 = izp[k][1]
				var P1: Vector2 = izp[k + 1][0]
				var N1: Vector2 = izp[k + 1][1]
				ql.append(PackedVector2Array([P0 + N0 * z0 - cen, P0 + N0 * z1 - cen, P1 + N1 * z1 - cen, P1 + N1 * z0 - cen]))
			qs.append(ql)
		for bd: Array in bands:
			var q: Array = qs[bi]
			var yb0 := float(bd[2])
			var yt: float = (wtop - y0) if bd[3] is String else float(bd[3]) + top_off
			if kur == "kara" and bi >= 3:
				# dış bölge kademesi (parateikhion, hendek): iki ucun ortası
				yb0 += minf(dya, dyb)
				# OTURTMA: toprak ve hendek şeritleri ALÇAK ucun düzeyinde (yüksek uçta alçak dilimin terasında arazinin
				# üstüne çıkan levha oluyordu); alçak duvar (parateikhion) yüksek uçta
				yt = float(bd[3]) + (maxf(dya, dyb) if bi == 4 else minf(dya, dyb))
			elif kur == "kara" and bi == 1:
				yt = float(bd[3])
			elif kur == "kara" and bi == 2:
				yb0 = minf(minf(dya, dyb), 0.0) - 0.5
			polys.append([q, yb0, yt, bd[4], bd[5]])
			bi += 1
		var hk_y := (minf(dya, dyb) + maxf(dya, dyb)) * 0.5
		var hk_iz := izp.duplicate()
		var hk_cen := cen
		var hk_t := i * 7 + 3
		var mk := func(n: Node3D, lod: int) -> void:
			for pq: Array in polys:
				for qq: PackedVector2Array in pq[0]:
					_prizma(n, qq, float(pq[1]), float(pq[2]), pq[3], String(pq[4]), lod)
			if kur == "kara" and lod <= 1:
				_kose_hendek(n, hk_iz, hk_cen, hk_y, lod, hk_t)
		var it := _v2_item("kdolgu_%s_%d" % [ad, i], Vector3(cen.x, y0, cen.y), 0.0, maxf(pa.distance_to(pb), 6.0) + 30.0, mk, {}, true)
		it["girdi"] = [kur, polys, hk_iz, hk_cen, hk_y, hk_t]
		it["hat"] = ad
		it["walk"] = wtop
		it["kd_s"] = Vector2(float(A["s1"]), float(B["s0"]))
		hat_items.append(it)
		kose_dolgu_n += 1


## OTURTMA: köşe dolgusunda hendek kesiti (dilimlerinkiyle aynı: SURZEMIN.hendek_kesit) — izp alt parçaları boyunca
func _kose_hendek(n: Node3D, izp: Array, cen: Vector2, y: float, lod: int, tohum: int) -> void:
	var d := IstSurlar.dims(K_SUR)
	var zm0 := float(d["zm0"])
	var zm1 := float(d["zm1"])
	# TUR-9: kırık noktasında iki alt parçanın arasındaki kama dış yakada r·θ (r ≈ zm1 + 0,9 ≈ 45 m: 5°'lik kırıkta ~4 m)
	# açılıyordu; sabit 0,6 m'lik gönye payı kapatmıyordu → c5'te karşı kıyıda koyu ÜÇGEN ÇENTİK. Pay kırık açısından.
	var exs: Array = []
	for k in izp.size() - 1:
		var q0: Vector2 = izp[k][0]
		var q1: Vector2 = izp[k + 1][0]
		exs.append((q1 - q0).normalized() if q0.distance_to(q1) >= 0.05 else Vector2.ZERO)
	# uçlarda komşu dilimin yönü (uç noktanın dış normaline dik): dilim ile ilk/son alt parça arasındaki kırık
	var dik := func(nv: Vector2, ref: Vector2) -> Vector2:
		var t := Vector2(-nv.y, nv.x).normalized()
		return t if t.dot(ref) >= 0.0 else -t
	var ex_bas: Vector2 = dik.call(izp[0][1], exs[0]) if exs.size() > 0 and exs[0] != Vector2.ZERO else Vector2.ZERO
	var ex_son: Vector2 = dik.call(izp[izp.size() - 1][1], exs[exs.size() - 1]) if exs.size() > 0 and exs[exs.size() - 1] != Vector2.ZERO else Vector2.ZERO
	var r_dis := zm1 + 0.9
	for k in izp.size() - 1:
		var P0: Vector2 = izp[k][0]
		var P1: Vector2 = izp[k + 1][0]
		var L := P0.distance_to(P1)
		if L < 0.05:
			continue
		var ex := (P1 - P0) / L
		var N: Vector2 = (izp[k][1] as Vector2).normalized()
		var ez := (N - ex * N.dot(ex)).normalized()
		var nd := Node3D.new()
		nd.transform = Transform3D(Basis(Vector3(ex.x, 0, ex.y), Vector3.UP, Vector3(ez.x, 0, ez.y)), Vector3(P0.x - cen.x, y, P0.y - cen.y))
		n.add_child(nd)
		# alt parçanın iki ucunda gönye payı (komşu parçayla aradaki kama kapanır): 0,6 m + dış yarıçap × tan(kırık/2)
		var pa := 0.6
		var pb := 0.6
		var e_on: Vector2 = exs[k - 1] if k > 0 else ex_bas
		var e_ar: Vector2 = exs[k + 1] if k + 1 < exs.size() else ex_son
		if e_on != Vector2.ZERO:
			pa += r_dis * tan(minf(absf(e_on.angle_to(ex)), 0.6) * 0.5)
		if e_ar != Vector2.ZERO:
			pb += r_dis * tan(minf(absf(ex.angle_to(e_ar)), 0.6) * 0.5)
		SURZEMIN.hendek_kesit(nd, -pa, L + pb, zm0 - 0.9, zm1 + 0.9, float(d["MD"]), lod, tohum + k)


## Hat üstünde yay boyu sv'deki nokta, yön ve gönye çarpanı (kırık noktasında dış öteleme 1/cos(yarım açı))
static func _hat_nokta(pl: PackedVector2Array, sv: float) -> Dictionary:
	var acc := 0.0
	for i in pl.size() - 1:
		var l := pl[i].distance_to(pl[i + 1])
		if acc + l >= sv or i == pl.size() - 2:
			var d := (pl[i + 1] - pl[i]) / maxf(l, 0.001)
			var t := sv - acc
			if t > l - 0.35 and i < pl.size() - 2:
				var d2 := (pl[i + 2] - pl[i + 1]).normalized()
				var dm := (d + d2).normalized()
				return {"p": pl[i + 1], "d": dm, "m": 1.0 / maxf(dm.dot(d), 0.5)}
			return {"p": pl[i] + d * clampf(t, 0.0, l), "d": d, "m": 1.0}
		acc += l
	return {"p": pl[0], "d": Vector2.RIGHT, "m": 1.0}


## Dörtgen taban (yerel x,z; dışbükey sırayla) üstünde dik prizma: alt y0, üst y1. lod 0: çarpışmalı.
static func _prizma(n: Node3D, q: PackedVector2Array, y0: float, y1: float, col: Color, pat: String, lod: int) -> void:
	if y1 - y0 < 0.05:
		return
	# alan sıfıra yakınsa (iki uç aynı yerde) kurma
	var area := 0.0
	for i in q.size():
		var a := q[i]
		var b := q[(i + 1) % q.size()]
		area += a.x * b.y - b.x * a.y
	if absf(area) < 0.05:
		return
	if area < 0.0:
		q = PackedVector2Array([q[0], q[3], q[2], q[1]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Array = []
	var bot: Array = []
	for v: Vector2 in q:
		top.append(Vector3(v.x, y1, v.y))
		bot.append(Vector3(v.x, y0, v.y))
	var mid := Vector3.ZERO
	for v: Vector3 in top + bot:
		mid += v
	mid /= 8.0
	var tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		# dışa bakan normal; Godot ön yüzü saat yönünde: (b−a)×(c−a) içe bakmalı
		var nr := (b - a).cross(c - a).normalized()
		var fc := (a + b + c) / 3.0
		if nr.dot(fc - mid) > 0.0:
			var t := b
			b = c
			c = t
		else:
			nr = -nr
		for v: Vector3 in [a, b, c]:
			st.set_normal(nr)
			st.add_vertex(v)
	tri.call(top[0], top[1], top[2])
	tri.call(top[0], top[2], top[3])
	tri.call(bot[0], bot[2], bot[1])
	tri.call(bot[0], bot[3], bot[2])
	for i in 4:
		var j := (i + 1) % 4
		tri.call(bot[i], top[i], top[j])
		tri.call(bot[i], top[j], bot[j])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Props.mat(col, 0.0, false, pat if lod <= 1 else ("ashlar_far" if pat == "ashlar" else ""))
	n.add_child(mi)
	if lod == 0:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cv := ConvexPolygonShape3D.new()
		cv.points = PackedVector3Array(top + bot)
		cs.shape = cv
		body.add_child(cs)
		n.add_child(body)


## SUR-4 (madde 3): hendeğin içini arazi dolduruyordu (arazi hendeği oymuyor: dilim tabanı medyan yükseklikte, hendek
## tabanı 6 m aşağıda; yamaçta hendek ağzına kadar çimen, taş duvarlar çimenden çıkan kenar taşı gibi). Her dilimin ve kapı
## koşusunun hendek şeridi boyunca 7 m'de bir düzlük kaydı (IstGeo.duzle): arazi hendek tabanının hemen altına iner (ya da
## aşağıdaysa tabana yükselir); arazi ağı o şeritte yenilenir.
var hendek_oy_n := 0

## Dilimin/kapı koşusunun dış bölge kademesi (IstSurlar.dis_dy; kara suru dışında 0)
func _dis_dy(it: Dictionary) -> float:
	var L := float(it.get("len", it.get("glen", 0.0)))
	if L <= 0.0:
		return 0.0
	var h := it["holder"] as Node3D
	var xf := h.global_transform if h.is_inside_tree() else Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"])
	return IstSurlar.dis_dy(xf, L, K_SUR)


func _hendek_oy(ad: String) -> void:
	var d := IstSurlar.dims(K_SUR)
	var zc := (float(d["zm0"]) + float(d["zm1"])) * 0.5
	var r := (float(d["zm1"]) - float(d["zm0"])) * 0.5 - 1.2
	var MD := float(d["MD"])
	var alan := Rect2()
	for it: Dictionary in hat_items + items:
		var on := String(it.get("hat", "")) == ad or String(it.get("kapi_hat", "")) == ad
		if not on or not it.has("a2") or String(it["id"]).begins_with("kose_") or String(it["id"]).begins_with("kdolgu_"):
			continue
		if String(it["id"]) in ["kaligaria", "kerkoporta"]:
			continue
		var a: Vector2 = it["a2"]
		var b: Vector2 = it["b2"]
		var L := a.distance_to(b)
		if L < 1.0:
			continue
		var dv := (b - a) / L
		var o := _out(dv, (a + b) * 0.5, ad)
		var y := float(it["pos"].y) + _dis_dy(it) - MD - 0.2
		var n := maxi(1, int(ceil(L / 7.0)))
		for k in n + 1:
			var q := a + dv * (L * k / n) + o * zc
			IstGeo.duzle(q, r, y, 3.0)
			hendek_oy_n += 1
			alan = Rect2(q, Vector2.ZERO) if alan.size == Vector2.ZERO and alan.position == Vector2.ZERO else alan.expand(q)
	var dn := get_parent()
	if dn != null and dn.has_method("yenile") and hendek_oy_n > 0:
		dn.call("yenile", alan.grow(20.0))


## SUR-4: kara surunun dışında hendekten sonraki "ateş alanı" (çiğnenmiş toprak, gülle çukurları, döküntü; ağaçsız):
## sur_zemin.gd. Hattan zm1 + 12 m'de (hendek + toprak set) başlar; ORDUGÂH-4 ile sınır hendekten 60 m.
const SURZEMIN := preload("res://scripts/world/ist/sur_zemin.gd")

func _ates_alani(pl: PackedVector2Array) -> void:
	var t0 := Time.get_ticks_usec()
	var kp: Array = []
	for it: Dictionary in items:
		if String(it.get("kapi_hat", "")) == "kara_suru":
			kp.append(Vector2(it["pos"].x, it["pos"].z))
	var dm := IstSurlar.dims(K_SUR)
	var bas := float(dm["zm1"]) + 7.0
	var n := SURZEMIN.ates_alani(self, pl, func(d: Vector2, p: Vector2) -> Vector2: return _out(d, p, "kara_suru"), bas, kp)
	stats["ates_alani"] = n.get_meta("say", {})
	stats["ates_alani_ms"] = (Time.get_ticks_usec() - t0) / 1000.0


## SUR-5 (D): Mesoteikhion (Lykos vadisi; IstSurlar.catalog "mesoteikhion" noktası) çevresinde üç top gediği: dilimin
## yerel x'leri (yaw: dilimin dönüşü; yerel +x = Basis(UP, yaw) * X). Dilim ucuna 9 m'den yakın gedik atlanır.
var _gedik_nok: Array = []

func _gedik_x(mid: Vector2, yaw: float, L: float) -> Array:
	if _gedik_nok.is_empty():
		# hat üstünde Romanos kapısına en yakın noktadan güneye 110, 215, 330 m (kapı koşusunun dışında)
		var pl := _sade(IstGeo.yol("kara_suru"))
		var rmw := IstGeo.w2(-4939.29, 1113.20)
		var acc := 0.0
		var best := 0.0
		var bd := INF
		for i in pl.size() - 1:
			var l := pl[i].distance_to(pl[i + 1])
			var k := 0.0
			while k <= l:
				var q := pl[i].lerp(pl[i + 1], k / maxf(l, 0.001))
				if q.distance_to(rmw) < bd:
					bd = q.distance_to(rmw)
					best = acc + k
				k += 2.0
			acc += l
		# hat yönü Marmara'dan Haliç'e: güney = küçük yay boyu
		for ds: float in [110.0, 215.0, 330.0]:
			_gedik_nok.append(_hat_nokta(pl, best - ds)["p"])
	var ex := Vector2(cos(yaw), -sin(yaw))
	var ez := Vector2(sin(yaw), cos(yaw))
	var out: Array = []
	for q: Vector2 in _gedik_nok:
		var lx := (q - mid).dot(ex)
		var lz := (q - mid).dot(ez)
		if absf(lz) < 15.0 and absf(lx) < L * 0.5 - 9.0:
			out.append(lx)
	return out


## Hat dilimi: kur türüne göre parçanın parametreli kurucusu
## Deniz surunun kapıları (dizin: IstGeo.yerler): [{s, o: IstMarmaraSur.build_run seçenekleri}]. Modülüyle kurulan kapı (cuts)
## atlanır. Kapı parçası düz bir kenarın içinde durmalı; dizindeki yer buna uymuyorsa yay boyu en yakın uygun yere kayar.
const MODUL_YOL := {"halic_petrion": 12.0, "halic_fener": 12.0, "ahirkapi": 12.0, "bukoleon": 10.2}

func _deniz_kapilari(ad: String, pl: PackedVector2Array, cuts: Array) -> Array:
	var out: Array = []
	if not ad in ["halic_suru", "marmara_suru"]:
		return out
	var kapali := kapilar_kapali()
	for y: Dictionary in IstGeo.yerler():
		if String(y["tur"]) != "kapi":
			continue
		var hp := Vector2(y["w"].x, y["w"].z)
		var sn := _snap(pl, hp)
		if (sn["p"] as Vector2).distance_to(hp) > 1.5:
			continue                                 # başka surun kapısı
		var s := float(sn["s"])
		var acc := 0.0
		var en := INF
		var yer := s
		for i in pl.size() - 1:
			var L := pl[i].distance_to(pl[i + 1])
			if L >= KAPI_DILIM + 9.4:
				var q := acc + clampf(s - acc, 4.6 + KAPI_DILIM * 0.5, L - 4.6 - KAPI_DILIM * 0.5)
				if absf(q - s) < en:
					en = absf(q - s)
					yer = q
			acc += L
		var dolu := en > 40.0
		for c: Array in cuts:
			if yer > float(c[0]) - 14.0 and yer < float(c[1]) + 14.0:
				dolu = true
		for k: Dictionary in out:
			if absf(float(k["s"]) - yer) < 24.0:
				dolu = true
		if dolu:
			continue
		out.append({"s": yer, "o": {"kapi": [0.0], "kuleler": [], "merdiven": false, "sandik": false, "kapali": kapali, "tohum": out.size() * 3 + ad.length(), "onu": true}})
	return out


## Surun dışına kurulan yapıların (YER2 "dis": yarı en) kapladığı yay aralıkları: oraya deniz kulesi konmaz
func _dis_engel(ad: String, pl: PackedVector2Array) -> Array:
	var out: Array = []
	for it: Dictionary in items:
		var fix: Dictionary = YER2.get(String(it["id"]), {})
		if fix.has("dis") and String(fix.get("kiyi", "")) == ad:
			var sn := _snap(pl, Vector2(it["pos"].x, it["pos"].z))
			out.append([float(sn["s"]) - float(fix["dis"]), float(sn["s"]) + float(fix["dis"])])
	return out


## Dilimin kuleleri ve merdiveni, yay boyu olarak ({"kule_s": [...], "mer_s": s}). Kule: bir öncekinden (köşe kulesi dahil) 50–58 m
## sonra, basamaklarıyla birlikte dilimin içine sığıyorsa. Merdiven: en çok 90 m'de bir, kule ayağı olmayan 17,6 m'lik düzlükte.
func _dilim_duzen(s0: float, L: float, kose: float, son: Dictionary) -> Dictionary:
	var dm := IstMarmaraSur.dims(K_SUR)
	var S := float(dm["S"])
	var yari := float(dm["TW"]) * 0.5 + float(dm["NST"]) * 0.5 + 0.1
	var s1 := s0 + L
	var ks: Array = []
	var c := maxf(float(son["kule"]) + S - 8.0, s0 + yari)
	while c <= minf(s1 - yari, kose - 24.0):
		var atla := false
		for e: Array in son["engel"]:
			if c > float(e[0]) - yari and c < float(e[1]) + yari:
				c = float(e[1]) + yari + 0.1
				atla = true
		if atla:
			continue
		ks.append(c)
		son["kule"] = c
		c += S
	var o := {"kule_s": ks}
	if s0 + L * 0.5 - float(son["mer"]) > 60.0:
		var kenar: Array = [s0 + 0.3]
		for k: float in ks:
			kenar.append(k - yari)
			kenar.append(k + yari)
		kenar.append(s1 - 0.3)
		var en := 17.6
		for i in range(0, kenar.size(), 2):
			var bos := float(kenar[i + 1]) - float(kenar[i])
			var m := (float(kenar[i + 1]) + float(kenar[i])) * 0.5
			if bos >= en and m - float(son["mer"]) >= 90.0:
				en = bos
				o["mer_s"] = m
		if o.has("mer_s"):
			son["mer"] = o["mer_s"]
	o["s0"] = s0
	return o


func _hat_piece(ad: String, kur: String, mid: Vector2, d: Vector2, L: float, seed: int, duzen := {}) -> Dictionary:
	var yaw := _yaw_x(d, mid, ad)
	# Taban: hat boyunca örneklerin ortancası (kıyıda bir ucu denize, bir ucu yamaca düşen dilim gömülmesin); ortancanın
	# altında kalan yer taş temelle (dilim boyu, sur kalınlığı) doldurulur
	var hs: Array = []
	for k in 7:
		var q := mid + d * L * (k / 6.0 - 0.5)
		hs.append(IstGeo.h(q.x, q.y))
	hs.sort()
	# OTURTMA: kara surunda taban deniz düzeyine inmez (Lykos vadisi: sur dibi kıyı/ıslak zemin gibi boyanıyordu)
	var lo := maxf(float(hs[3]), OTURTMA.Y_MIN if kur == "kara" else -0.6)
	var dip := maxf(float(hs[0]), -2.5)
	var make: Callable
	var o := {}
	if kur in ["marmara", "halic"] and not duzen.is_empty():
		o = _sur_secenek(ad, mid, d, L, lo, seed, duzen)
	match kur:
		"kara":
			# SUR-5 (D): Mesoteikhion gedikleri bu dilime düşüyorsa yerel x'leri
			var gk := _gedik_x(mid, yaw, L)
			make = func(n: Node3D, lod: int) -> void: IstSurlar._run(n, L, K_SUR, lod, 1453 + seed, {"ad": "SurDilimi", "gedik": gk, "rampa_sig": true})
		"blakherna":
			make = func(n: Node3D, lod: int) -> void: _blakherna_wall(n, L, lod)
		"halic":
			# Haliç suru: modülün 80 m'lik parçası (deniz −z) sığıyorsa; değilse parametreli deniz suru
			if absf(L - float(IstHalicSur.dims(K_SUR)["L"])) < 0.05:
				yaw += PI
				make = func(n: Node3D, lod: int) -> void: IstHalicSur.build(n, K_SUR, lod)
			else:
				kur = "marmara"
				make = _deniz_dilim.bind(L, o)
		_:
			make = _deniz_dilim.bind(L, o)
	if lo - dip > 0.3:
		var inner := make
		var tk := _walk_w(kur) + 1.6
		var drop := lo - dip + 0.4
		make = func(n: Node3D, lod: int) -> void:
			inner.call(n, lod)
			if not IstSurlar._ic(0.0) or not IstMk._ic(0.0):
				return
			var fy := -drop * 0.5 + 0.05
			if lod == 0:
				Props.set_pattern(Props.solid(n, Vector3(L, drop, tk), Vector3(0, fy, 0), Color.WHITE), Color("b8a888"), "ashlar")
			else:
				Props.box(n, Vector3(L, drop, tk), Vector3(0, fy, 0), Color("b8a888"))
	var pos := Vector3(mid.x, lo - 0.05, mid.y)
	if kur == "blakherna":
		# Blakherna kabuğunun suru yerel z 0…4,6'da (dış yüz +z): sur ekseni hatta otursun
		var bo := _out(d, mid, ad)
		pos -= Vector3(bo.x, 0, bo.y) * 2.3
	var it := _v2_item("%s_%d" % [ad, seed], pos, yaw, L * 0.5 + 6.0, make, {}, true)
	it["girdi"] = [kur, d, L, seed, o, lo, dip, _gedik_x(mid, yaw, L) if kur == "kara" else []]
	it["mk"] = kur == "marmara"
	it["hat"] = ad
	it["len"] = L
	it["walk"] = lo - 0.05 + _walk_h(kur)
	hat_items.append(it)
	return it


static func _deniz_dilim(n: Node3D, lod: int, L: float, o: Dictionary) -> void:
	IstMarmaraSur.build_run(n, L, K_SUR, lod, o)
	if o.get("onu", false) and lod < 2:
		IstMarmaraSur.kapi_onu(n, float(IstMarmaraSur.dims(K_SUR)["T"]), lod, int(o["tohum"]), o.get("liman", false))


## Dilimin yay boyu düzeninden kurucu seçenekleri: kule ve merdiven yerleri yerel x'e çevrilir, merdivenin dibi zemine oturur
func _sur_secenek(ad: String, mid: Vector2, d: Vector2, L: float, lo: float, seed: int, duzen: Dictionary) -> Dictionary:
	var dis := _out(d, mid, ad)
	if duzen.has("kapi"):
		var ko := duzen.duplicate()
		# kurulu bir limanın içine mi açılıyor (Kontoskalion, Sophia, Haliç iskeleleri): iskele ve kayık konmaz
		var kq := mid + dis * 9.0
		for it: Dictionary in items:
			if String((it["data"] as Dictionary).get("tur", "")) == "liman" and Vector2(it["pos"].x, it["pos"].z).distance_to(kq) < float(it["r"]) + 2.0:
				ko["liman"] = true
		return ko
	var ex := Vector2(dis.y, -dis.x)                     # yerel +x (IstSehir._yaw_x)
	var yon := signf(ex.dot(d))
	var sm := float(duzen["s0"]) + L * 0.5
	var o := {"kuleler": [], "merdiven": false, "tohum": seed, "sandik": L > 20.0 and seed % 3 == 0}
	for k: float in duzen["kule_s"]:
		(o["kuleler"] as Array).append((k - sm) * yon)
	(o["kuleler"] as Array).sort()
	if duzen.has("mer_s"):
		var mx := (float(duzen["mer_s"]) - sm) * yon
		var zc := float(IstMarmaraSur.dims(K_SUR)["T"]) * 0.5 + 0.85
		var hs: Array = []
		for k in 8:
			var q := mid + ex * (mx - 8.8 + k * 2.5) - dis * zc
			hs.append(IstGeo.h(q.x, q.y) - (lo - 0.05))
		o["merdiven"] = true
		o["sandik"] = false
		o["stair_mid"] = mx
		o["stair_y"] = clampf(float(hs[0]) - 0.04, -2.0, 4.0)
		o["temel"] = float(hs.min()) - 0.3
	return o


## Blakherna suru dilimi: Blachernae.shell_parts("wall") 120 m'lik; L'ye göre x ekseninde ölçeklenmez, kırpılır.
## TUR-9: ÇARPIŞMA eskisiyle aynı kutular (aynı konum ve boy: kabuğun katı parçaları, görünen kutu ağı yok); GÖRÜNÜŞ sur
## kuşağının (Mesoteikhion) kalemiyle: dipte şevli ve kaideli gövde (temeli zemine gömülü), sur taşı gölgelendiricisi
## (blok + tuğla hatıl; ayrı tuğla şerit kutuları kalktı), yürüme yolunun dış kenarında korkuluk + mazgal dişleri
## (KULE.disler_ag: diş diş boy farkı, yer yer eksik), kuleler Mesoteikhion iç kulesi (KULE.ic_kule: pahlı plan, şev,
## silme, ok yarıkları, tepe korkuluğu ve dişleri; kendi çarpışması atılır), sur dibinde döküntü. Ölçü aynı: gövde
## WALL_H, kule WALL_H + 5, dişlerin tepesi WALK_Y + 1,1; x aralığı dilimle kırpılır.
func _blakherna_wall(n: Node3D, L: float, lod: int) -> void:
	var hx := L * 0.5
	# 1) çarpışma: kabuğun katı kutuları (eskisi Props.solid: aynı gövde + kutu şekli; görünen kutu ağı artık yok)
	var emit := func(kind: String, size: Vector3, pos: Vector3, _col: Color, _pattern: String, solid: bool, _tag: String) -> void:
		if absf(pos.x) - size.x * 0.5 > L * 0.5:
			return
		var sz := size
		var p := pos
		if size.x > L:
			sz.x = L
			p.x = 0.0
		if solid and lod == 0 and kind == "box":
			var body := StaticBody3D.new()
			body.name = "BlakhernaKati"
			body.position = p
			n.add_child(body)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = sz
			cs.shape = bs
			body.add_child(cs)
	Blachernae.shell_parts(emit, "wall")
	# 2) görünüş: ortak Blakherna kalemi (TAŞIMA-9: scripts/world/ist/blak_set.gd; Bölüm 30/30o ile aynı ressam). Tur 9'un
	# kalemi aynen oraya taşındı (aynı tohumlar); tek fark korkuluğun ince taş örgüsü (TUR-11 kuralı, köşe alfası 0,9).
	load("res://scripts/world/ist/blak_set.gd").sur(n, -hx, hx, lod, {"tohum_L": L, "korkuluk": true})


static func _walk_h(kur: String) -> float:
	match kur:
		"kara": return float(IstSurlar.dims(K_SUR)["HW"])
		"blakherna": return Blachernae.WALK_Y
		"halic": return float(IstHalicSur.dims(K_SUR)["H"])
	return float(IstMarmaraSur.dims(K_SUR)["H"])


static func _walk_w(kur: String) -> float:
	match kur:
		"kara": return float(IstSurlar.dims(K_SUR)["T"]) - 1.0
		"blakherna": return 3.4
		"halic": return float(IstHalicSur.dims(K_SUR)["T"]) - 0.9
	return float(IstMarmaraSur.dims(K_SUR)["T"]) - 0.9


## Sur üstü yürüyüş: ardışık iki öğenin (dilim/köşe kulesi) yürüme yolları arasında > 0,35 m fark varsa alçak olanın
## ucuna 0,30 m'lik taş basamaklar (tek MultiMesh + tek çarpışma gövdesi; uzakta çizilmez)
var _bas_xf: Array = []
var _bas_body: StaticBody3D

func _basamaklar(ad: String, kur: String) -> void:
	var list: Array = []
	for it: Dictionary in hat_items + items:
		if (String(it.get("hat", "")) == ad or String(it.get("kapi_hat", "")) == ad) and it.has("s0") and it.has("walk") and not list.has(it):
			list.append(it)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["s0"]) < float(b["s0"]))
	if _bas_body == null:
		_bas_body = StaticBody3D.new()
		_bas_body.name = "SurBasamak"
		add_child(_bas_body)
	var ww := _walk_w(kur)
	for i in list.size() - 1:
		var A: Dictionary = list[i]
		var B: Dictionary = list[i + 1]
		if float(B["s0"]) - float(A["s1"]) > 1.5:
			continue
		var ya := float(A["walk"])
		var yb := float(B["walk"])
		var dh := absf(yb - ya)
		if dh < 0.35:
			continue
		var lowA := ya < yb
		var J: Vector2 = A["b2"] if lowA else B["a2"]
		var dir: Vector2 = ((A["b2"] as Vector2) - (A["a2"] as Vector2)).normalized()
		if not lowA:
			dir = ((B["a2"] as Vector2) - (B["b2"] as Vector2)).normalized()
		var y0 := minf(ya, yb)
		var n := int(ceil(dh / 0.3))
		for k in n:
			var top := y0 + (k + 1) * dh / n
			# basma 0,6 m (oyuncunun basamak yoklaması 0,5 m ileriye bakar: daha dar basamakta takılıyordu)
			var c := J - dir * ((n - k - 0.5) * 0.6)
			var hgt := top - y0 + 0.05
			var bas := Basis(Vector3.UP, atan2(-dir.y, dir.x))
			var xf := Transform3D(bas * Basis.from_scale(Vector3(0.61, hgt, ww)), Vector3(c.x, y0 - 0.05 + hgt * 0.5, c.y))
			_bas_xf.append(xf)
		# Çarpışma: basma ortalarından geçen tek rampa (ŞEHİR-3: kutu basamakların önünde takılma/düşme)
		var a3 := J - dir * (n * 0.6)
		var b3 := J - dir * 0.3
		var A3 := Vector3(a3.x, y0 + dh / n * 0.5, a3.y)
		var B3 := Vector3(b3.x, y0 + dh, b3.y)
		var rb := Basis.looking_at((B3 - A3).normalized(), Vector3.UP)
		var rcs := CollisionShape3D.new()
		var rbs := BoxShape3D.new()
		rbs.size = Vector3(ww, 0.3, A3.distance_to(B3))
		rcs.shape = rbs
		rcs.transform = Transform3D(rb, (A3 + B3) * 0.5 - rb.y * 0.15)
		_bas_body.add_child(rcs)


func _basamak_ag() -> void:
	if _bas_xf.is_empty():
		return
	var mm := _mm(_unit_box(Color("cdbd9e"), "ashlar"), _bas_xf)
	mm.visibility_range_end = 260.0


## Köşe kulesi: iki dilimin birleştiği yerde dolu kule; tepesi yürüme yolu hizasında (yürüyüş kesilmez)
## Hattın son kurulan diliminin yürüme yolu yüksekliği (yoksa NAN)
func _son_walk(ad: String, s_max := INF) -> float:
	# kapı koşuları da (ŞEHİR-3: köşe kulesi kapıyı görmüyor, eski bir dilimin yüksekliğini alıyordu: 4–8 m'lik basamak)
	var best := -INF
	var w := NAN
	for it: Dictionary in hat_items + items:
		var on_hat := String(it.get("hat", "")) == ad or String(it.get("kapi_hat", "")) == ad
		if on_hat and it.has("s1") and it.has("walk") and float(it["s1"]) <= s_max + 0.5 and float(it["s1"]) > best:
			best = float(it["s1"])
			w = float(it.get("walk", NAN))
	return w


func _kose(ad: String, kur: String, p: Vector2, walk_y := NAN) -> Dictionary:
	var walk := 6.65
	var sz := 9.0
	match kur:
		"kara":
			walk = float(IstSurlar.dims(K_SUR)["HW"])
			sz = float(IstSurlar.dims(K_SUR)["T"]) + 6.0
		"blakherna":
			walk = Blachernae.WALK_Y
			sz = 9.0
		"halic":
			walk = float(IstHalicSur.dims(K_SUR)["H"])
			sz = float(IstHalicSur.dims(K_SUR)["T"]) + 5.0
		_:
			walk = float(IstMarmaraSur.dims(K_SUR)["H"])
			sz = float(IstMarmaraSur.dims(K_SUR)["T"]) + 5.0
	var lo := INF
	for o: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
		lo = minf(lo, IstGeo.h(p.x + o.x * sz * 0.4, p.y + o.y * sz * 0.4))
	lo = maxf(lo, -0.6)
	# Köşe kulesinin tepesi önceki dilimin yürüme yoluyla aynı hizada (köşede basamak olmasın); temel zemine iner
	var dip := 0.0
	if not is_nan(walk_y):
		var nlo := walk_y + 0.05 - walk
		dip = maxf(0.0, nlo - lo) + 0.3
		lo = nlo
	# SUR-5: köşe kulesi kutu değil (kalite notu 32): sekizgen plan, kaide, şev, silme; yürüme yolunun girip çıktığı
	# yönlerde korkuluk açık, öteki kenarlarda mazgallı korkuluk (eskiden yerde duran dokusuz BEYAZ KÜP dişler: kara_03_ust)
	var yonler: Array = []
	var pl := _sade(IstGeo.yol(ad))
	var en := 0
	var ed := INF
	for i in pl.size():
		var dd := pl[i].distance_to(p)
		if dd < ed:
			ed = dd
			en = i
	if en > 0:
		yonler.append((pl[en - 1] - pl[en]).normalized())
	if en < pl.size() - 1:
		yonler.append((pl[en + 1] - pl[en]).normalized())
	var make := func(n: Node3D, lod: int) -> void:
		SURKULE.kose(n, sz, walk, dip, lod, yonler, hash(ad) % 1000 + int(absf(p.x)))
	var it := _v2_item("kose_%s_%d" % [ad, hat_items.size()], Vector3(p.x, lo - 0.05, p.y), 0.0, sz, make, {}, true)
	it["girdi"] = [sz, walk, dip, yonler, p]
	it["hat"] = ad
	it["walk"] = lo - 0.05 + walk
	hat_items.append(it)
	return it


func _make_zincir(n: Node3D, lod: int, L: float) -> void:
	# Yüzen kütükler (ahşap şamandıra) ve aralarında demir zincir; uçta Galata'nın Kastellion kulesi tarafına bağlanır
	var nlog := int(L / 6.0)
	for i in nlog:
		var z := -L * 0.5 + (i + 0.5) * L / nlog
		if lod >= 2 and i % 3 != 0:
			continue
		Props.cyl(n, 0.45, 4.6, Vector3(0, 0.15, z), Color("6a4a2e"), Vector3(0, 0, 90), 8 if lod == 0 else 5)
	# Galata ucu: kıyıda küçük kule (Kastellion), denize bakan yüzünde halka; zincir oradan suya iner (ucu boşta bitiyordu)
	var HK := IstHalicKit
	var zt := -L * 0.5 - 2.0
	var tas := Color("bfae90")
	HK.slab(n, -3.2, 3.2, zt - 3.2, zt + 3.2, -3.0, 9.0, tas, "ashlar" if lod < 2 else "")
	if lod < 2:
		HK.slab(n, -3.5, 3.5, zt - 3.5, zt + 3.5, 9.0, 9.3, tas.darkened(0.08), "ashlar")
		for s: float in [-1.0, 1.0]:
			HK.slab(n, -3.5, 3.5, zt + s * 3.3 - 0.2, zt + s * 3.3 + 0.2, 9.3, 10.2, tas, "ashlar")
			HK.slab(n, s * 3.3 - 0.2, s * 3.3 + 0.2, zt - 3.1, zt + 3.1, 9.3, 10.2, tas, "ashlar")
			HK.merlons(n, -3.5, 3.5, zt + s * 3.3, 10.2, tas)
	if lod == 0:
		for y: float in [2.4, 5.6, 8.2]:
			Props.box(n, Vector3(6.46, 0.3, 6.46), Vector3(0, y, zt), HK.BRICK)
		Props.box(n, Vector3(0.5, 0.5, 0.5), Vector3(0, 3.1, zt + 3.4), Color("2e3034"))
		Props.ring(n, 0.2, 0.34, Vector3(0, 3.1, zt + 3.7), HK.IRON, Vector3(90, 0, 0))
		var hk: Array = [Vector3(0, 3.0, zt + 3.75), Vector3(0, 0.55, zt + 9.0), Vector3(0, 0.55, L * 0.5)]
		HK.multi(n, IstHalicZincir.halka_ag(), IstHalicZincir.halkalar(hk), HK.IRON)
	if lod == 0:
		var body := StaticBody3D.new()
		n.add_child(body)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.0, 0.8, L)
		cs.shape = bs
		cs.position = Vector3(0, 0.3, 0)
		body.add_child(cs)


# ---------------------------------------------------------------- sokaklar, evler, doku

func _sehir_dokusu_v2() -> void:
	var foot: Array = []
	for it: Dictionary in items:
		LoadingScreen.nabiz("sehir_3200")
		var p: Vector3 = it["pos"]
		if it.has("hat"):
			continue
		var rr := float(it["r"]) + 4.0
		if String(it["id"]) == "ahirkapi":
			rr = 5.0                          # surun kendi parçası: yolu kesmesin
		if String(it["id"]).begins_with("mese_"):
			rr = float(it["r"]) * 0.3
		foot.append(Vector3(p.x, rr, p.z))
	# Bölümlerin oynanış alanları (ayrı pakette bağlanacak): BOŞ bırakılır (ev/ağaç/doku yok)
	for a: Rect2 in oyun_alanlari():
		var c := a.get_center()
		foot.append(Vector3(c.x, a.size.length() * 0.5, c.y))
	var bands: Array = []
	# Sur bandı (yarı genişlik): surun iç yüzü + 5 m savunma yolu (kalite notu 0b: evler surun iç yüzüne yaslı, arada
	# 4–6 m yol); kesit 1:1 olduğundan sur kalınlığından türer. Dış yan şehir dışıdır (sokak orada kurmaz).
	for ad: String in HAT:
		var kur := String(HAT[ad]["kur"])
		var hw := _walk_w(kur) * 0.5 + 0.6 + 5.0
		if ad == "blakherna_suru":
			hw = 10.0
		bands.append([IstGeo.yol(ad), hw])
	bands.append([IstGeo.yol("bozdogan"), 6.0])
	var gates: Array = []
	for it: Dictionary in items:
		var fix: Dictionary = YER2.get(String(it["id"]), {})
		var tur := String((it["data"] as Dictionary).get("tur", ""))
		if tur == "kapi" and fix.has("hat"):
			var p: Vector3 = it["pos"]
			var hat := String(fix["hat"])
			gates.append([Vector2(p.x, p.z), {"halic_suru": "halic", "marmara_suru": "marmara"}.get(hat, "kara")])
	# Dizindeki deniz kapıları (Haliç ve Marmara): yokuş başları
	for y: Dictionary in IstGeo.yerler():
		if String(y["tur"]) != "kapi":
			continue
		var w: Vector3 = y["w"]
		var hp := Vector2(w.x, w.z)
		for ad: String in ["halic_suru", "marmara_suru"]:
			var pl := IstGeo.yol(ad)
			if pl.size() < 2:
				continue
			var sn := _snap(pl, hp)
			# Deniz kapıları tabloda sur çizgisinin üstünde (en çok 0,2 m). Kara kapıları (Altınkapı 4,6 m, Belgratkapı 82 m) deniz
			# suruna bağlanmaz: beş balıkçı iskelesi Mermer Kule'nin dibinde iç içe duruyordu. 10 m içinde ikinci kapı eklenmez.
			if (sn["p"] as Vector2).distance_to(hp) < 1.0:
				var var_mi := false
				for g: Array in gates:
					if (g[0] as Vector2).distance_to(sn["p"]) < 10.0:
						var_mi = true
				if not var_mi:
					gates.append([sn["p"], "halic" if ad == "halic_suru" else "marmara"])
	sokak = IstSokak.new()
	sokak.build(foot, bands, gates)
	print("ISTSOKAK ", sokak.stats)
	var g0 := {}
	var g1 := {}
	var g2 := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var n := 0
	for h: Dictionary in sokak.houses:
		LoadingScreen.nabiz("sehir_3253")
		var v := int(h["v"])
		var dm := IstEvler.dims(v)
		var c: Vector2 = h["c"]
		var yaw := float(h["yaw"])
		var fr: Vector2 = h["on"]
		var yf := IstGeo.h(fr.x, fr.y)
		var lo := yf
		var bas := Basis(Vector3.UP, yaw)
		for o: Vector3 in [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(-0.5, 0, 0.5), Vector3(0.5, 0, 0.5)]:
			var q := Vector3(c.x, 0, c.y) + bas * (o * Vector3(dm.x, 0, dm.z))
			lo = minf(lo, IstGeo.h(q.x, q.z))
		var y := yf - 0.04
		var xf := Transform3D(bas, Vector3(c.x, y, c.y))
		_add(g0, g1, g2, "ev|%d|%s" % [v, String(h["tip"])], xf)
		var pn: Array = pencereler(v, String(h["tip"])) if (n * 7 + v) % 5 < 2 else []
		if not pn.is_empty():
			# gece: evin sokak pencerelerinden biri yanar (camın 6 cm önünde)
			var pw: Vector3 = pn[(n * 13) % pn.size()]
			var wp := xf * (pw + Vector3(0, 0, 0.06))
			var ck := Vector2i(floori(wp.x / CELL2), floori(wp.z / CELL2))
			if not _isik.has(ck):
				_isik[ck] = []
			_isik[ck].append(Transform3D(bas, wp))
			IstEvModel.isik_kaydet(ck, _isik[ck].size() - 1, v, String(h["tip"]), xf, pw.x, pw.y)
		if y - lo > 0.15:
			var drop := y - lo + 0.3
			_add(g0, g1, g2, "kaide", Transform3D(bas * Basis.from_scale(Vector3(dm.x, drop, dm.z)), Vector3(c.x, y - drop * 0.5 + 0.02, c.y)))
		n += 1
	# ÇATI ROTASI (IstCati): kalas köprüler, merdivenler, bakış kuleleri, saman — evlerle aynı katmanlarda, yakında çarpışmalı
	for pc: Array in sokak.cati_parca:
		LoadingScreen.nabiz("sehir_3282")
		_add(g0, g1, g2, String(pc[0]), pc[1])
	# Sokak taşları ve basamaklar (yamaçta) — uzakta çizilmez
	for st: Dictionary in sokak.streets:
		LoadingScreen.nabiz("sehir_3286")
		if String(st["tur"]) != "basamak":
			continue
		var pl: PackedVector2Array = st["pts"]
		for i in pl.size() - 1:
			var a := pl[i]
			var b := pl[i + 1]
			var ha := IstGeo.h(a.x, a.y)
			var hb := IstGeo.h(b.x, b.y)
			var L := a.distance_to(b)
			var ns := int(absf(hb - ha) / 0.3)
			if ns < 2:
				continue
			var d := (b - a) / L
			var yaw := atan2(-d.x, -d.y)
			for k in ns:
				var t := (k + 0.5) / ns
				var q := a.lerp(b, t)
				var hy := lerpf(ha, hb, t)
				_add(g0, g1, g2, "tas", Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(float(st["w"]) - 0.4, 0.3, L / ns + 0.05)), Vector3(q.x, hy - 0.12, q.y)))
	# Doku: bostan/bağ/tarla yamaları, harabe, mahalle kiliseleri, ağaçlık, bahçe
	var np := 0
	var dikili: Array[Vector2] = []      # bu geçişte dikilen ağaçlar: iki ağaç iç içe girmesin (servi çamın içinden çıkıyordu)
	for o: Dictionary in sokak.oge:
		if String(o["tur"]) in ["meyve_agaci", "zeytin_agaci"]:
			dikili.append(o["c"])
	var ara := func(tp: Vector2, m: float) -> bool:
		for q: Vector2 in dikili:
			if q.distance_squared_to(tp) < m * m:
				return false
		dikili.append(tp)
		return true
	var far: Array = []
	var n_dk0 := int((sokak.dolgu.get("taban", {}) as Dictionary).get("doku", sokak.doku.size()))
	for dk: Dictionary in sokak.doku:
		LoadingScreen.nabiz("sehir_3310")
		var tur := String(dk["tur"])
		var c: Vector2 = dk["c"]
		var alan: Vector2 = dk["alan"]
		var tohum := int(dk["tohum"])
		var hs := [IstGeo.h(c.x - alan.x * 0.4, c.y - alan.y * 0.4), IstGeo.h(c.x + alan.x * 0.4, c.y - alan.y * 0.4),
			IstGeo.h(c.x - alan.x * 0.4, c.y + alan.y * 0.4), IstGeo.h(c.x + alan.x * 0.4, c.y + alan.y * 0.4), IstGeo.h(c.x, c.y)]
		var lo: float = hs.min()
		var id := "doku_%s_%d" % [tur, np]
		np += 1
		if tur == "agaclik":
			for k in rng.randi_range(4, 10):
				var tp := c + Vector2(rng.randf_range(-alan.x * 0.45, alan.x * 0.45), rng.randf_range(-alan.y * 0.45, alan.y * 0.45))
				var ak := "ag|" + String(AGAC_SEYREK[rng.randi() % AGAC_SEYREK.size()])
				var ar := rng.randf() * TAU
				if IstCati.bos_mu(tp) and ara.call(tp, 3.0):          # çatı mahallesinin evlerinin içinde/dibinde ağaç yok (rng sırası aynı)
					_add(g0, g1, g2, ak, Transform3D(Basis(Vector3.UP, ar), Vector3(tp.x, IstGeo.h(tp.x, tp.y) - 0.05, tp.y)))
			continue
		var it := {"id": id, "pos": Vector3(c.x, lo + 0.02, c.y), "yaw": float(dk["yaw"]), "k": 1.0, "r": alan.length() * 0.5,
			"have": [null, null, null], "data": {"tur": "bitki"}, "mod": "doku"}
		it["girdi"] = [tur, alan, tohum]
		if tur in ["bostan", "bag", "bugday", "cayir", "bahce"] and KITS.has(tur):
			var scr: GDScript = KITS[tur]
			var yer := _yama_yer(it["pos"], float(dk["yaw"]))
			it["make"] = func(nd: Node3D, lod: int) -> void: scr.call("build_patch_" + tur, nd, alan, 1.0, lod, tohum, yer)
		elif tur == "harabe":
			it["pos"] = Vector3(c.x, lo - 0.03, c.y)
			it["make"] = func(nd: Node3D, lod: int) -> void: IstEvler.build_harabe(nd, 1.0, lod, tohum)
		elif tur.begins_with("harabe_") or tur in ["kilise_kucuk", "sapel", "kilise_orta", "harap_kilise"]:
			var kk := 0.75 if tur == "kilise_orta" else 1.0
			if tur == "harap_kilise":
				kk = clampf(minf(alan.x, alan.y) / 22.0, 0.75, 1.0)     # G21: yamaya sığsın (en küçük 9 × 16 m)
			it["data"] = {"tur": "kilise"}
			var temel := 0.0
			var yer := Callable()
			if KILISE_YARI.has(tur):
				var o := _kapi_oturt(c, float(dk["yaw"]), (KILISE_YARI[tur] as Vector2) * kk)
				it["pos"] = Vector3(c.x, o.x, c.y)
				temel = o.y
				yer = _yama_yer(it["pos"], float(dk["yaw"]))
			(it["girdi"] as Array).append_array([kk, temel])
			it["make"] = func(nd: Node3D, lod: int) -> void:
				nd.set_meta("tohum", tohum)
				if temel > 0.0:
					nd.set_meta("temel", temel)
					nd.set_meta("yer", yer)
				IstKiliseler.build(tur, nd, kk, lod)
		else:
			continue
		# bahçe/bostan kenarında birkaç ağaç
		var dk_bos := IstCati.bos_mu(c, minf(alan.x, alan.y) * 0.5)
		for k in rng.randi_range(1, 3):
			var tp := c + Vector2((alan.x * 0.5 + 1.5) * (1 if rng.randf() < 0.5 else -1), rng.randf_range(-alan.y * 0.4, alan.y * 0.4))
			# G22b: eski yamalar dolgudan önceki ızgaraya göre (rng sırası aynı); dolgunun yamaları güncele göre
			if (sokak.cell_taban(tp.x, tp.y) if np <= n_dk0 else sokak.cell(tp.x, tp.y)) in [0, 5]:
				var ak := "ag|" + String(AGAC_SIK[rng.randi() % AGAC_SIK.size()])
				var ar := rng.randf() * TAU
				if IstCati.bos_mu(tp) and ara.call(tp, 4.4):
					_add(g0, g1, g2, ak, Transform3D(Basis(Vector3.UP, ar), Vector3(tp.x, IstGeo.h(tp.x, tp.y) - 0.05, tp.y)))
		if not dk_bos:
			continue                            # çatı mahallesinin evleriyle çakışan doku öğesi kurulmaz
		_item_lazy(it)
		far.append([tur, c, alan, float(dk["yaw"]), lo, float((it["pos"] as Vector3).y) - lo])
	# Meydan: kuyu ya da çeşme ve çevresinde pazar köşesi
	var nm := 0
	for m: Dictionary in sokak.meydan:
		LoadingScreen.nabiz("sehir_3360")
		var c: Vector2 = m["c"]
		var tohum := int(m["tohum"])
		var it := {"id": "meydan_%d" % nm, "pos": Vector3(c.x, IstGeo.h(c.x, c.y) - 0.02, c.y), "yaw": float(m["yaw"]), "k": 1.0, "r": 7.0,
			"have": [null, null, null], "data": {"tur": "ayrinti"}, "mod": "doku"}
		var which := "set_kuyu_basi" if tohum % 2 == 0 else "cesme"
		it["girdi"] = [which]
		it["make"] = func(nd: Node3D, lod: int) -> void:
			if lod >= 2:
				return
			Ayrinti.build(which, nd, 1.0, lod)
		if IstCati.bos_mu(c, 3.0):
			_item_lazy(it)
		nm += 1
	_layers2(g0, g1, g2)
	_far_doku(far)
	_isiklar()
	print("ISTEVLER2 ev=%d doku=%d meydan=%d hucre=%d" % [n, np, nm, _cells0.size()])


## Mahalle kiliselerinin tabanı (k = 1): yarı genişlik, ortadan ön yüze
const KILISE_YARI := {"kilise_kucuk": Vector2(5.0, 7.45), "sapel": Vector2(2.4, 5.5), "kilise_orta": Vector2(7.5, 10.7), "harap_kilise": Vector2(5.5, 9.0)}

## Yapı en alçak köşeye değil kapısının önündeki yere oturur; alçak yanda duvarı aşağı uzar. Eskiden dik sokakta kilisenin
## kapısı kemerine kadar toprağa gömülüyordu. Döner: (taban y, temel boyu)
static func _kapi_oturt(c: Vector2, yaw: float, yari: Vector2) -> Vector2:
	var b := Basis(Vector3.UP, yaw)
	var kapi := -INF
	for o: Vector2 in [Vector2(-1.0, 0.4), Vector2(1.0, 0.4), Vector2(0, 1.3), Vector2(0, 0.2)]:
		var p := b * Vector3(o.x, 0, yari.y + o.y)
		kapi = maxf(kapi, IstGeo.h(c.x + p.x, c.y + p.z))
	var lo := INF
	for i in 5:
		for j in 5:
			var p := b * Vector3((i - 2) * 0.5 * (yari.x + 0.3), 0, (j - 2) * 0.5 * (yari.y + 0.3))
			lo = minf(lo, IstGeo.h(c.x + p.x, c.y + p.z))
	return Vector2(kapi + 0.02, maxf(kapi - lo, 0.0) + 0.5)


## Dokunun tekil öğesi (v2): uzakta kurulmaz (uzak görünüşü hücre başına birleşik ağda: _far_doku), 310 m'de orta katman
## Bostan, bağ, tarla, bahçe yamasının altındaki arazi, yamanın kendi yerelinde (IstBitkiYama.Zem)
static func _yama_yer(pos: Vector3, yaw: float) -> Callable:
	var x := Transform3D(Basis(Vector3.UP, yaw), pos)
	return func(a: float, b: float) -> float:
		var w := x * Vector3(a, 0, b)
		return IstGeo.h(w.x, w.z) - pos.y


func _item_lazy(it: Dictionary) -> void:
	var holder := Node3D.new()
	holder.name = String(it["id"])
	holder.position = it["pos"]
	holder.rotation.y = float(it["yaw"])
	add_child(holder)
	it["holder"] = holder
	it["no2"] = true
	it["r1"] = 210.0
	items.append(it)


const FAR_DOKU_CELL := 144.0
const FAR_DOKU_BEGIN := 115.0
const DOKU_RENK := {"bostan": Color("7a7a3a"), "bag": Color("4a6a2a"), "bugday": Color("b8b060"), "cayir": Color("7a9a4a"),
	"bahce": Color("5a8a3a")}

## Doku öğelerinin uzak görünüşü: 144 m hücre başına tek ağ (yama: zemine yatık renkli dörtgen; kilise: gövde + çatı;
## harabe: alçak taş kütle). Hücrenin merkezine 200 m'den yakınken gizlenir (öğeler 310 m'de orta katmana geçer).
func _far_doku(far: Array) -> void:
	_far_doku_cells(far, FAR_DOKU_CELL, FAR_DOKU_BEGIN, _far_doku_cells(far, CELL2, MID, {}))


## ust: bir üst boyun ağları (hücre → ağ): bu ağlar yalnız üstleri yakın diye gizlenince çizilir (ORTA_BAS notu)
func _far_doku_cells(far: Array, size: float, begin: float, ust: Dictionary) -> Dictionary:
	var ret := {}
	var cells := {}
	for f: Array in far:
		LoadingScreen.nabiz("sehir_3407")
		var c: Vector2 = f[1]
		var ck := Vector2i(floori(c.x / size), floori(c.y / size))
		if not cells.has(ck):
			cells[ck] = []
		cells[ck].append(f)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	for ck: Vector2i in cells:
		LoadingScreen.nabiz("sehir_3418")
		var cen := Vector3((ck.x + 0.5) * size, 0, (ck.y + 0.5) * size)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for f: Array in cells[ck]:
			var tur := String(f[0])
			var c: Vector2 = f[1]
			var alan: Vector2 = f[2]
			var bas := Basis(Vector3.UP, float(f[3]))
			var lo := float(f[4])
			if DOKU_RENK.has(tur):
				var q: Array = []
				for o: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
					var lp := bas * Vector3(o.x * alan.x, 0, o.y * alan.y)
					var wx := c.x + lp.x
					var wz := c.y + lp.z
					q.append(Vector3(wx, IstGeo.h(wx, wz) + 0.25, wz) - cen)
				st.set_color(DOKU_RENK[tur])
				st.set_normal(Vector3.UP)
				for idx in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(q[idx])
			else:
				var sz := Vector3(6, 2.0, 8)
				var col := Color("cfc2a6")
				if tur == "kilise_kucuk":
					sz = Vector3(10, 9, 15)
					col = Color("c88a6a")
				elif tur == "sapel":
					sz = Vector3(5, 5.5, 10)
					col = Color("c88a6a")
				elif tur == "kilise_orta":
					sz = Vector3(13, 12, 20)
					col = Color("c88a6a")
				elif tur == "harap_kilise":
					sz = Vector3(11, 3.5, 18)          # G21: harap kilisenin uzak kütlesi (alçak yıkık duvarlar)
				if KILISE_YARI.has(tur) and f.size() > 5:
					sz.y += maxf(float(f[5]), 0.0)       # taban kapı önünde: uzak kütlenin tepesi de o kadar yukarıda
				if tur in ["kilise_kucuk", "sapel", "kilise_orta"]:
					_uzak_kilise(st, Vector3(c.x, lo, c.y) - cen, bas, sz)
				else:
					_box_st(st, Vector3(c.x, lo, c.y) - cen, bas, sz, col)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.position = cen
		_kutu(mi, Vector3(cen.x, _hh(cen.x, cen.z), cen.z), size)
		mi.visibility_range_begin = begin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		add_child(mi)
		ret[ck] = mi
		var u = ust.get(Vector2i(floori(ck.x / 3.0), floori(ck.y / 3.0)))
		if u != null:
			mi.visibility_parent = mi.get_path_to(u)
	return ret


## Uzak kilise kütlesi (apsis −z, kapı +z): haç planlı tuğla gövde, kiremit beşik çatılar, sekizgen kasnak, kurşun kubbe, apsis.
## Gerçek kilisenin içinde kalacak kadar dar: yakın katmanla birlikte çizildiğinde dışarı taşmaz. (Düz somon rengi bir kutuydu:
## ufukta dev bir karton koli gibi duruyordu.)
static func _uzak_kilise(st: SurfaceTool, o: Vector3, bas: Basis, sz: Vector3) -> void:
	var w := sz.x * 0.9
	var d := sz.z * 0.9
	var h := sz.y * 0.96
	var tas := Color("9c7b68")
	var kir := Color("8f5a46")
	var kur := Color("6f7880")
	var dort := func(a: Vector3, b: Vector3, c: Vector3, e: Vector3, col: Color) -> void:      # dışarıdan saat yönü
		st.set_color(col)
		st.set_normal(bas * ((b - a).cross(c - a).normalized() * -1.0))
		for v: Vector3 in [a, b, c, a, c, e]:
			st.add_vertex(o + bas * v)
	var besik := func(en: float, boy: float, y0: float, y1: float, yan: bool) -> void:      # yan: mahya x boyunca
		var p := func(x: float, y: float, z: float) -> Vector3: return Vector3(z, y, -x) if yan else Vector3(x, y, z)
		var x := en * 0.5 + 0.15
		var z := boy * 0.5 + 0.15
		dort.call(p.call(x, y0, -z), p.call(x, y0, z), p.call(0, y1, z), p.call(0, y1, -z), kir)
		dort.call(p.call(-x, y0, z), p.call(-x, y0, -z), p.call(0, y1, -z), p.call(0, y1, z), kir.lightened(0.05))
		dort.call(p.call(-x, y0, z), p.call(0, y1, z), p.call(0, y1, z), p.call(x, y0, z), tas)
		dort.call(p.call(x, y0, -z), p.call(0, y1, -z), p.call(0, y1, -z), p.call(-x, y0, -z), tas)
	_box_st(st, o - bas.y * 0.4, bas, Vector3(w, h * 0.46 + 0.4, d), tas.darkened(0.05))
	_box_st(st, o + bas.y * (h * 0.46), bas, Vector3(w + 0.2, 0.18, d + 0.2), kir.darkened(0.08))
	_box_st(st, o, bas, Vector3(w * 0.46, h * 0.6, d * 0.98), tas)
	_box_st(st, o, bas, Vector3(w * 0.99, h * 0.6, d * 0.34), tas)
	besik.call(w * 0.46, d * 0.98, h * 0.6, h * 0.72, false)
	besik.call(d * 0.34, w * 0.99, h * 0.6, h * 0.72, true)
	var r := minf(w * 0.24, d * 0.2)
	var halka := [[h * 0.62, r, tas.lightened(0.04)], [h * 0.84, r, kur], [h * 0.93, r * 0.78, kur], [h, r * 0.08, kur]]
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		for k in 3:
			var q0 := Vector3(cos(a), 0, sin(a))
			var q1 := Vector3(cos(b), 0, sin(b))
			dort.call(q0 * float(halka[k][1]) + Vector3.UP * float(halka[k][0]), q1 * float(halka[k][1]) + Vector3.UP * float(halka[k][0]),
				q1 * float(halka[k + 1][1]) + Vector3.UP * float(halka[k + 1][0]), q0 * float(halka[k + 1][1]) + Vector3.UP * float(halka[k + 1][0]), halka[k][2])
	for i in 5:      # apsis: yarım silindir, koni dam
		var a := PI + PI * i / 5.0
		var b := PI + PI * (i + 1) / 5.0
		var m := Vector3(0, 0, -d * 0.47)
		var q0 := m + Vector3(cos(a), 0, sin(a)) * w * 0.2
		var q1 := m + Vector3(cos(b), 0, sin(b)) * w * 0.2
		dort.call(q0 - Vector3.UP * 0.4, q1 - Vector3.UP * 0.4, q1 + Vector3.UP * h * 0.42, q0 + Vector3.UP * h * 0.42, tas)
		dort.call(q0 + Vector3.UP * h * 0.42, q1 + Vector3.UP * h * 0.42, m + Vector3.UP * h * 0.54, m + Vector3.UP * h * 0.54, kir)


static func _box_st(st: SurfaceTool, base: Vector3, bas: Basis, sz: Vector3, col: Color) -> void:
	st.set_color(col)
	var h := sz * 0.5
	var c := [Vector3(-h.x, 0, -h.z), Vector3(h.x, 0, -h.z), Vector3(h.x, 0, h.z), Vector3(-h.x, 0, h.z),
		Vector3(-h.x, sz.y, -h.z), Vector3(h.x, sz.y, -h.z), Vector3(h.x, sz.y, h.z), Vector3(-h.x, sz.y, h.z)]
	for f: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7]]:
		var a: Vector3 = base + bas * c[f[0]]
		var b: Vector3 = base + bas * c[f[1]]
		var cc: Vector3 = base + bas * c[f[2]]
		var d: Vector3 = base + bas * c[f[3]]
		st.set_normal((b - a).cross(d - a).normalized() * -1.0)
		for v: Vector3 in [a, b, cc, a, cc, d]:      # ön yüz (saat yönü) dışa
			st.add_vertex(v)


## Ev ve ağaç katmanlarının uzaklık basamakları. Motor uzaklığı ağın kutusunun ORTASINDAN ölçer: boyu farklı iki hücre aynı
## uzaklıkta değişince arada hiç çizilmeyen ya da iki kez çizilen mahalle kalıyordu (yürürken 140 m içinin ortalama %11,5'i boştu;
## 430 m'de aynısı yüzlerce metrelik kuşakta oluyordu). Hücreler artık iç içe (48 × 3 = 144, × 3 = 432) ve zincirli:
##   uzak 432 — MID — orta 144 — ORTA_BAS — ara 48 (orta ağın aynısı) — NEAR — yakın 48
## Her katman bir üstünün görünürlük çocuğu (visibility_parent): yalnız üstü "fazla yakın" diye gizlenince çizilir. Ara ile yakın
## aynı kutuyla (_kutu) ölçülür. Ara katman gezerken kurulur; hücrenin dokuz arası da hazır olmadan orta ağ gizlenmez.
const ORTA_BAS := 150.0        # ≥ NEAR + 68 (144 m hücrenin ortasından en uzak 48 m hücrenin ortası) + yükseklik payı
const AGAC_ORTA := 215.0       # ayrıntılı ağaçtan az yüzlü ağaca geçiş (uzakta da ağaç var: tepeden bakınca şehir çıplak kalmaz)
var _orta := {}                # 144 m hücre → {"c", "mi": [orta ağlar], "alt": [ev hücreleri], "hazir": bool}


## Ağın ölçüm ve kırpma kutusu: hücrenin sabit kutusu (aynı hücrenin bütün katmanları aynı uzaklıkta ölçülsün)
static func _kutu(gi: GeometryInstance3D, c: Vector3, boy: float) -> void:
	var y := 30.0 + boy * 0.2
	gi.custom_aabb = AABB(Vector3(c.x - boy * 0.5 - 10.0, c.y - y, c.z - boy * 0.5 - 10.0) - gi.position, Vector3(boy + 20.0, y * 2.0, boy + 20.0))


## 48 m'lik hücrenin ara katmanı: orta katmanın (lod 1) o hücreye düşen parçası
func _ara_kur(c: Dictionary) -> void:
	if c.has("ara") or not c.has("orta"):
		return
	var o: Dictionary = _orta[c["orta"]]
	var l: Array = []
	c["ara"] = l
	if not (o["mi"] as Array).is_empty():
		var mi := _merge_groups(c["groups"], 1, c["c"], false, _on_al(c, 1))
		if mi:
			l.append(mi)
		for key: String in c["groups"]:
			if _mergeable(key) or IstEvModel.model_mi(key):
				continue
			var m1 := _mesh_for(key, 1)
			if m1:
				l.append(_mm(m1, c["groups"][key]))
		for n: GeometryInstance3D in l:
			_cizgisiz(n)
			_kutu(n, c["c"], CELL0)
			n.visibility_range_begin = NEAR if c["up"] else 0.01
			n.visibility_parent = n.get_path_to(o["mi"][0])
			n.visible = o["hazir"]
	for a: Dictionary in o["alt"]:
		if not a.has("ara"):
			return
	o["hazir"] = true
	for m: GeometryInstance3D in o["mi"]:
		m.visibility_range_begin = ORTA_BAS
	_alt_goster(o)


func _orta_kapa(o: Dictionary) -> void:
	if o["hazir"]:
		o["hazir"] = false
		for m: GeometryInstance3D in o["mi"]:
			m.visibility_range_begin = 0.01
		_alt_goster(o)
	for a: Dictionary in o["alt"]:
		for n: Node in a.get("ara", []):
			n.queue_free()
		a.erase("ara")


func _alt_goster(o: Dictionary) -> void:
	for a: Dictionary in o["alt"]:
		for n: GeometryInstance3D in (a["mm"] as Array) + (a.get("ara", []) as Array):
			n.visible = o["hazir"]


## v2 katmanları: uzak (lod 2) hücre başına TEK ağ (bütün ev örnekleri birleşik), orta MultiMesh, yakın akışla
func _layers2(g0: Dictionary, g1: Dictionary, g2: Dictionary) -> void:
	var evler := {}
	for ck: Vector2i in g1:
		evler.merge(g1[ck])
	IstEvler.hazirla(evler.keys(), [1, 2])   # açık dünya P7: eksik ev ağları toplu (iş parçacıkları)
	IstEvModel.hazirla(g1, _isik)            # G29: ev3 model eşlemesi (ya hep ya hiç) + gece pencere levhaları modele
	var uzak := {}
	# Hücrelerin birleşik ağları iş parçacıklarında birlikte hazırlanır, aşağıda sırası gelince takılır
	var on := {}
	for ck: Vector2i in g2:
		var oc := Vector3((ck.x + 0.5) * CELL2, 0, (ck.y + 0.5) * CELL2)
		on[[2, ck]] = _birles(g2[ck], 2, oc, true)
		var ev := BIRLES.new()                   # uzak evler ve kaideler: tek malzeme, tek yüzey
		on[[0, ck]] = ev
		for key: String in g2[ck]:
			LoadingScreen.nabiz("sehir_3488")
			var m2 := _mesh_for(key, 2) if key.begins_with("ev|") or key == "kaide" else null
			for si in (m2.get_surface_count() if m2 else 0):
				ev.ekle("", null, m2, si, _otele(g2[ck][key], oc))
	for ck: Vector2i in g1:
		var oc := Vector3((ck.x + 0.5) * CELL1, 0, (ck.y + 0.5) * CELL1)
		on[[1, ck]] = _birles(g1[ck], 1, oc)
		on[[12, ck]] = _birles(g1[ck], 2, oc, true)
	for b: BIRLES in on.values():
		b.basla()
	for ck: Vector2i in g2:
		LoadingScreen.nabiz("sehir_3481")
		var uc := Vector3((ck.x + 0.5) * CELL2, 0, (ck.y + 0.5) * CELL2)
		var ua := _merge_groups(g2[ck], 2, uc, true, on[[2, ck]])
		if ua:
			_cizgisiz(ua)
			_kutu(ua, Vector3(uc.x, _hh(uc.x, uc.z), uc.z), CELL2)
			ua.visibility_range_begin = MID
			uzak[ck] = ua
		var ev: BIRLES = on[[0, ck]]
		if ev.bos():
			continue
		var mat: Material = null
		for key: String in g2[ck]:
			if mat == null and (key.begins_with("ev|") or key == "kaide"):
				var m2 := _mesh_for(key, 2)
				mat = m2.surface_get_material(0) if m2 else null
		var cen := uc
		var mi := MeshInstance3D.new()
		mi.mesh = ev.ag()
		if mat:
			mi.material_override = _cizgisiz_of(mat)
		mi.position = cen
		_kutu(mi, Vector3(cen.x, _hh(cen.x, cen.z), cen.z), CELL2)
		mi.visibility_range_begin = MID
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		add_child(mi)
		uzak[ck] = mi
	for ck: Vector2i in g1:
		LoadingScreen.nabiz("sehir_3513")
		# Evler ve kaideler: hücre başına tek ağ (malzeme başına bir yüzey); ağaçlar MultiMesh
		var cen := Vector3((ck.x + 0.5) * CELL1, 0, (ck.y + 0.5) * CELL1)
		var kc := Vector3(cen.x, _hh(cen.x, cen.z), cen.z)
		var ust: GeometryInstance3D = uzak.get(Vector2i(floori(ck.x / 3.0), floori(ck.y / 3.0)))
		var orta: Array = []
		_orta[ck] = {"c": kc, "mi": orta, "alt": [], "hazir": false}
		for key: String in g1[ck]:
			LoadingScreen.nabiz("sehir_3517")
			if _mergeable(key) or IstEvModel.model_mi(key):
				continue
			var m1 := _mesh_for(key, 1)
			if m1 == null:
				continue
			var mm := _mm(m1, g1[ck][key])
			mm.visibility_range_end = AGAC_ORTA
			_cizgisiz(mm)
			orta.append(mm)
		var mi := _merge_groups(g1[ck], 1, cen, false, on[[1, ck]])
		if mi:
			_cizgisiz(mi)
			orta.append(mi)
		for n: GeometryInstance3D in orta:
			n.visibility_range_begin = 0.01
		var ua := _merge_groups(g1[ck], 2, cen, true, on[[12, ck]])
		if ua:
			_cizgisiz(ua)
			ua.visibility_range_begin = AGAC_ORTA
		for n: GeometryInstance3D in orta + ([ua] if ua else []):
			_kutu(n, kc, CELL1)
			if ust:
				n.visibility_parent = n.get_path_to(ust)
			elif n.visibility_range_end <= 0.0:
				n.visibility_range_end = MID
	IstEvModel.katmanlar(self, g1, MID)      # G29: model evler (64 m hücre MultiMesh, 0–200 m) + prosedürel orta (200 m–MID)
	for ck: Vector2i in g0:
		LoadingScreen.nabiz("sehir_3533")
		var cx := (ck.x + 0.5) * CELL0
		var cz := (ck.y + 0.5) * CELL0
		var ok := Vector2i(floori(ck.x / 3.0), floori(ck.y / 3.0))
		var hc := {"c": Vector3(cx, _hh(cx, cz), cz), "groups": g0[ck], "mm": [], "col": null, "up": false, "orta": ok}
		(_orta[ok]["alt"] as Array).append(hc)
		_cells0.append(hc)


static func _mergeable(key: String) -> bool:
	return (key.begins_with("ev|") and not IstEvModel.model_mi(key)) or key == "kaide" or key == "tas"      # G29: model ev birleşmez


## Grupların (ev, kaide, taş; agac: yalnız ağaçlar) örneklerini tek ağa toplar: malzeme başına bir yüzey. cen: ağın dünya konumu.
## b: önceden (iş parçacığında) hazırlanmışı
func _merge_groups(groups: Dictionary, lod: int, cen: Vector3, agac := false, b: BIRLES = null) -> MeshInstance3D:
	if b == null:
		b = _birles(groups, lod, cen, agac)
	if b.bos():
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = b.ag()
	mi.position = cen
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if lod > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.set_meta("no_walk", true)
	add_child(mi)
	return mi


static func _otele(l: Array, cen: Vector3) -> Array:
	return l.map(func(xf: Transform3D) -> Transform3D: return Transform3D(xf.basis, xf.origin - cen))


func _birles(groups: Dictionary, lod: int, cen: Vector3, agac := false) -> BIRLES:
	var b := BIRLES.new()
	for key: String in groups:
		LoadingScreen.nabiz("sehir_3547")
		if not (key.begins_with("ag|") if agac else _mergeable(key)):
			continue
		var m := _mesh_for(key, lod)
		if m == null:
			continue
		var yer := _otele(groups[key], cen)
		for si in m.get_surface_count():
			var sm: Material = m.surface_get_material(si)
			if sm == null and m is PrimitiveMesh:
				sm = (m as PrimitiveMesh).material
			# Aynı doku ve ölçekteki malzemeler (her ev örneğinin pişiricisi kendi kopyasını üretir) tek yüzeyde
			b.ekle(_mat_key(sm), sm, m, si, yer)
	return b


static var _mkeys := {}

static func _mat_key(m: Material) -> String:
	if m == null:
		return "null"
	var kim := m.get_instance_id()      # malzemenin kendisi anahtar olunca (dokularıyla) bellekte kalıyordu
	if _mkeys.has(kim):
		return _mkeys[kim]
	var k := str(m.get_instance_id())
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		k = "%s|%s|%s|%s|%s|%s" % [bm.albedo_texture.get_rid() if bm.albedo_texture else "-", bm.uv1_scale, bm.uv1_triplanar,
			bm.vertex_color_use_as_albedo, bm.albedo_color if not bm.vertex_color_use_as_albedo else Color.WHITE, bm.next_pass != null]
	_mkeys[kim] = k
	return k


var _isik := {}

## Evin sokak pencereleri (IstEvler.cephe_pencereleri): aynı çeşit ve tür için bir kez hesaplanır. Uzaktan görünen ışıklar da
## (hayat_uzak_isik.gd) buradan okur: uzakta yanan pencere yaklaşınca aynı yerde yanar
static var _pencere := {}

static func pencereler(v: int, tip: String) -> Array:
	var k := "%d|%s" % [v, tip]
	if not _pencere.has(k):
		_pencere[k] = IstEvler.cephe_pencereleri(v, tip)
	return _pencere[k]


## Gece pencere ışıkları: 432 m hücre başına tek MultiMesh (ışıklı, gölgesiz; 900 m'ye kadar). Şehir hangi saatte kurulursa
## kurulsun hazırdır; "UzakIsiklar" adlı düğümü günün akışı (acikdunya/gun_cevre.gd) akşam açar, sabah kapar
func _isiklar() -> void:
	if _isik.is_empty():
		return
	var kok := Node3D.new()
	kok.name = "UzakIsiklar"
	kok.visible = gece
	add_child(kok)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.8, 1.1, 0.04)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ffc070")
	m.emission_enabled = true
	m.emission = Color("ffb050")
	m.emission_energy_multiplier = 2.0
	bm.material = m
	for ck: Vector2i in _isik:
		var mm := _mm(bm, _isik[ck])
		mm.reparent(kok, false)
		mm.visibility_range_end = 900.0
	_isik.clear()


static var _kaide_mesh: Mesh
static var _tas_mesh: Mesh

static func _unit_box(col: Color, pat: String) -> Mesh:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	bm.material = Props.mat(col, 0.0, false, pat)
	return bm


# ---------------------------------------------------------------- Nihat'ın yan görevi (v2)

const ILK_DOKUZ := ["AYASOFYA", "HIPODROM", "KONSTANTIN", "HAVARIYUN", "BOZDOGAN", "ZINCIR", "GALATA", "BLAKHERNA", "SURLAR"]
const DOKUZ_ID := {"HIPODROM": "hipodrom", "KONSTANTIN": "konstantin", "HAVARIYUN": "havariyun", "GALATA": "galata_kulesi",
	"SURLAR": "romanos"}

## World1453.flight_data ile aynı biçim: landmarks [[KİMLİK, dünya noktası, yarıçap]], forms [[n, nokta]], perches
## [[ad, nokta, yarıçap]]. İlk dokuz aynı kimlik ve sırayla (v2'deki yerlerinde); ardından "gorev": true olan yeni eserler.
## İşaret: eserin kurulmuş ağının EN YÜKSEK kümesinin (tepedeki 3 m) tam üstünde + 8 m (kubbe haçı, sütun başı, kule külahı).
## Formlar (Z-9 kâğıtları, eski haritadaki on ikinin v2 karşılığı): o eserlerin tepe yüzeyinde (+0,6 m).
static func flight_data_v2(world: Node3D = null) -> Dictionary:
	var s := active
	if s == null:
		return {"landmarks": [], "forms": [], "perches": []}
	var g := func(p: Vector3) -> Vector3:
		return s.to_global(p) if s.is_inside_tree() else p
	var by := {}
	for it: Dictionary in s.items:
		by[String(it["id"])] = it
	var landmarks: Array = []
	var used := {}
	for q: String in ILK_DOKUZ:
		var p := Vector3.INF
		var r := 36.0
		if q == "AYASOFYA" and by.has("ayasofya"):
			p = s._ust_nokta(by["ayasofya"]) + Vector3(0, 6.0, 0)
			r = 60.0
		elif q == "ZINCIR" and s.quest2.has(q):
			p = s.quest2[q]["p"]
			r = float(s.quest2[q]["r"])
		elif q == "BOZDOGAN" and by.has("bozdogan"):
			p = s._ust_nokta(by["bozdogan"]) + Vector3(0, 9.0, 0)
			r = 34.0
		elif q == "BLAKHERNA" and by.has("blakherna"):
			p = s._ust_nokta(by["blakherna"]) + Vector3(0, 8.0, 0)
			r = 34.0
		elif DOKUZ_ID.has(q) and by.has(DOKUZ_ID[q]):
			var it: Dictionary = by[DOKUZ_ID[q]]
			p = s._ust_nokta(it) + Vector3(0, 8.0, 0)
			r = maxf(float((it["data"] as Dictionary).get("bakis_r", 36.0)), float(it["r"]) * 0.8)
			used[DOKUZ_ID[q]] = true
		elif s.quest2.has(q):
			p = s.quest2[q]["p"]
			r = float(s.quest2[q]["r"])
		landmarks.append([q, g.call(p), r])
	for it: Dictionary in s.items:
		var d: Dictionary = it["data"]
		if not d.get("gorev", false) or used.has(it["id"]) or String(it["id"]) in ["bozdogan", "ayasofya", "blakherna"]:
			continue
		landmarks.append([String(it["id"]).to_upper(), g.call(s._ust_nokta(it) + Vector3(0, 8.0, 0)),
			maxf(float(d.get("bakis_r", 30.0)), float(it["r"]) * 0.7)])
	var forms: Array = []
	var fe := ["ayasofya", "konstantin", "galata_kulesi", "hipodrom", "bozdogan", "havariyun", "blakherna", "halic_eugenios",
		"san_domenico", "", "romanos", ""]
	for i in fe.size():
		var p := Vector3.INF
		if i == 0 and by.has("ayasofya"):
			# kubbe yüzeyindeki konma kapağının 1 m yanı (katı)
			p = (by["ayasofya"]["perch_aya"] as Vector3) + Vector3(0.0, 0.5, 0.0)
		elif fe[i] != "" and by.has(fe[i]):
			var it: Dictionary = by[fe[i]]
			# Konma noktası varsa (çarpışmalı yüzey, ISTKONMA ile sınanır) onun üstü; yoksa en yüksek köşenin üstüne
			# katı bir konma kapağı konur (ŞEHİR-3: Bozdoğan/Blakherna formu görsel bir parçanın ucunda havada kalıyordu)
			if not it.has("perch"):
				# G24: G-model gövdede kapak modelin görsel yüzeyinde (kubbe/çatı; haç ucunda havada değil)
				var tp: Vector3 = s._gm_konma(it) if it.has("gm") else s._tepe_nokta(it, 0.3)
				s._pad(tp, "Konma_form_" + String(fe[i]))
				it["perch"] = tp
			p = (it["perch"] as Vector3) + Vector3(0, 0.6, 0)
		elif i == 9:
			# Kız Kulesi (IstDunya._kiz_kulesi, ölçek 0,75): kâğıt avluda, kulenin batı yanında; ada ortası kulenin dolu gövdesiydi
			var kq := IstGeo.w(2005.0, 1390.0)
			p = Vector3(kq.x - 6.8, maxf(IstGeo.h(kq.x, kq.z), 0.3) + 0.15 + 0.6, kq.z)
		elif i == 11:
			# Üsküdar sırtı: zemin
			var u := IstGeo.w2(2900.0, 1900.0)
			p = Vector3(u.x, IstGeo.h(u.x, u.y) + 0.6, u.y)
		if p != Vector3.INF:
			if i == 9 or i == 11:
				# karşı kıyı: arazi çarpışması yalnız oyuncunun çevresinde akıyor; formun altında katı kapak
				if not s.has_node("Konma_form_%d" % i):
					s._pad(p - Vector3(0, 0.6, 0), "Konma_form_%d" % i)
			forms.append([i + 1, g.call(p)])
	var perches: Array = []
	if by.has("ayasofya"):
		perches.append(["aya", g.call(by["ayasofya"]["perch_aya"]), 5.0])
	for q: Array in s.perch_marks():
		perches.append([q[0], g.call(q[1]), q[2]])
	return {"landmarks": landmarks, "forms": forms, "perches": perches}


## Eserin tepe noktası (alan yereli): kurulu en ayrıntılı katmanın (lod 1, yoksa lod 2, yoksa ön-pişmiş lod 0) köşe
## noktalarından en yüksek 3 m'lik kümenin ortası (x, z) ve tepesi (y) + dy. Önbellekli.
func _ust_nokta(it: Dictionary, dy := 0.0) -> Vector3:
	if it.has("ust"):
		return (it["ust"] as Vector3) + Vector3(0, dy, 0)
	var holder := it["holder"] as Node3D
	var layer: Node3D = null
	for l: int in [1, 0, 2]:
		if it["have"][l] != null:
			layer = it["have"][l]
			break
		if it.has("pre") and it["pre"][l] != null:
			layer = it["pre"][l]
			break
	var top := -INF
	var tepe := Vector3(0, 10.0, 0)
	var pts: Array = []
	if layer != null:
		for c in layer.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null:
				continue
			# katmanın yereli → holder yereli
			var xf := Transform3D.IDENTITY
			var cur: Node = mi
			while cur != null and cur != layer:
				xf = (cur as Node3D).transform * xf
				cur = cur.get_parent()
			xf = layer.transform * xf
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
				if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
					continue
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for v in vs:
					var w := xf * v
					if w.y > top - 3.0:
						pts.append(w)
						if w.y > top:
							top = w.y
							tepe = w
	var loc := Vector3(0, 10.0, 0)
	if not pts.is_empty():
		var acc := Vector3.ZERO
		var n := 0
		for w: Vector3 in pts:
			if w.y > top - 3.0:
				acc += Vector3(w.x, 0, w.z)
				n += 1
		loc = Vector3(acc.x / n, top, acc.z / n)
	var r: Vector3 = holder.transform * loc
	it["ust"] = r
	it["tepe"] = holder.transform * tepe
	return r + Vector3(0, dy, 0)


## Eserin en yüksek köşe noktası (alan yereli) + dy: formlar (kâğıt) gerçek bir yüzeyin üstünde dursun
func _tepe_nokta(it: Dictionary, dy := 0.0) -> Vector3:
	_ust_nokta(it)
	return (it["tepe"] as Vector3) + Vector3(0, dy, 0)


## Eserin yan görev işareti: kaydın "bakis" noktası (yerel) varsa ondan, yoksa tepesinin 8 m üstü
static func _bakis_of(it: Dictionary) -> Vector3:
	var d: Dictionary = it["data"]
	var h := it["holder"] as Node3D
	if d.has("bakis"):
		var b: Vector3 = d["bakis"]
		return h.transform * b
	var sz: Vector3 = d.get("gercek_olcu", Vector3(20, 20, 20))
	return h.transform * Vector3(0, sz.y * float(it["k"]) + 8.0, 0)

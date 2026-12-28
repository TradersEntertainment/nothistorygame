extends Vista
## GÖZCÜ NOKTASI: yüksek yere çıkıp E'ye basınca kamera ufku dolaşır, büyük haritada çevre açılır, yapılar ve yan görevler
## işaretlenir, Tolga var olan bir sözünü söyler; sonra aşağıdaki saman arabasına atlanır ya da halattan kayılır.
## Var olan Vista'nın (6b seyir noktaları) açık dünya hâli: aynı istem ve martılar; iz bölümde değil kayıtta (flags) tutulur.
## Arayüz:
##   const Gozcu := preload("res://scripts/acikdunya/gozcu_noktasi.gd")
##   Gozcu.kur(sahne, {"donem": "kusatma", "gece": false}) -> Array      sahnede kurulu yapılardan noktaları çıkarır ve koyar
##   Gozcu.acik(id) / acilanlar() / toplam() / ad(id) / daireler() / isaretler(agac)     harita ve başka parçalar için
##   signal bakildi(id) / indi(id, tur)      tur: "saman" | "ip"
## Büyük harita katmanı: gozcu_harita.gd (ekle). Kare işi yok: düğüm başına seyrek bir Timer (uzakta 1 sn, yakında 0,15 sn).

const Bekle := preload("res://scripts/veri/bekle.gd")

signal bakildi(yer: String)
signal indi(yer: String, tur: String)

const ONEK := "gozcu:"
const BAYRAK := "gozcu_"
const SOZ_IZ := "gozcu_soz"          # bu oyunda söylenmiş seyir sözleri (aynı söz iki yerde söylenmesin)
const ETKI := 2.4                     # tepede E'nin çıktığı yarıçap
const KENAR_ETKI := 1.5
const YAKIN := 46.0                   # bu uzaklıkta zemin doğrulanır ve iniş hazırlanır
const DUSUS_EN_AZ := 4.0
const DUSUS_EN_COK := 45.0
const TUR_SN := 12.0
const SAMAN_UST := 1.5

## yapi: Landmarks1453 anahtarı; r: haritada açılan yarıçap (dünya m); yedek: metin henüz yoksa var olan anahtar;
## en: gerçek (doğu, kuzey) metre (Landmarks1453'te olmayan yerlerin v2 haritadaki yeri)
const YERLER := {
	"ayasofya": {"ad": "LM_AYASOFYA_NAME", "yapi": "ayasofya", "r": 340.0},
	"galata": {"ad": "LM_GALATA_TOWER_NAME", "yapi": "galata_tower", "r": 340.0},
	"konstantin": {"ad": "LM_FORUM_CONSTANTINE_NAME", "yapi": "forum_constantine", "r": 260.0},
	"bozdogan": {"ad": "LM_AQUEDUCT_NAME", "yapi": "aqueduct", "r": 330.0},
	"sur_altinkapi": {"ad": "LM_GOLDEN_GATE_NAME", "yapi": "golden_gate", "r": 330.0},
	"sur_rhegion": {"ad": "GOZCU_SUR_RHEGION", "yedek": "UI_MAP_LANDWALLS", "yapi": "", "r": 330.0, "en": Vector2(-4873.0, -512.0)},
	"sur_romanos": {"ad": "GOZCU_SUR_ROMANOS", "yedek": "UI_MAP_LANDWALLS", "yapi": "", "r": 340.0, "en": Vector2(-4837.0, 889.0)},
	"sur_kharisios": {"ad": "GOZCU_SUR_KHARISIOS", "yedek": "UI_MAP_LANDWALLS", "yapi": "", "r": 340.0, "en": Vector2(-3545.0, 2413.0)},
	"otag": {"ad": "GOZCU_OTAG", "yedek": "UI_MAP_CAMP", "yapi": "", "r": 340.0, "en": Vector2(-4789.0, 1101.0)},
	"rumeli": {"ad": "GOZCU_RUMELI", "yedek": "UI_MAP_BOSPHORUS", "yapi": "", "r": 430.0, "en": Vector2(500.0, 3000.0)},
}
const SUR_KAPI := {"altin_kapi": "sur_altinkapi", "rhegion": "sur_rhegion", "romanos": "sur_romanos", "kharisios": "sur_kharisios"}

## Tolga'nın var olan SESLİ sözleri: [anahtar, dönem ("" her zaman), vakit ("" | "gece" | "gun"), yer türü ("" | "ust": ancak
## yüksekteyken doğru söz)]. İlk uyan ve bu oyunda söylenmemiş olan söylenir; hiçbiri uymazsa susar.
const SOZ := {
	"ayasofya": [["D_AYA_TOP_AFTER", "fetih", "", "cati"], ["D_AYA_TOP", "kusatma", "", "cati"], ["D6B_T_VISTA_2", "", "", "kosk"],
		["D6B_T_VISTA_1", "", "", ""]],
	"galata": [["D_GAL_TOP", "", "", "kule"], ["D6B_T_VISTA_1", "", "", ""], ["D6B_T_VISTA_2", "", "", ""]],
	"konstantin": [["D6B_T_VISTA_2", "", "", ""]],
	"bozdogan": [["D30O_T_DONTLOOK", "", "", "ust"], ["D6B_T_VISTA_2", "", "", ""]],
	"sur_romanos": [["D6B_T_VISTA_3", "once", "gun", ""], ["D38O_T_TOP", "", "gece", "ust"], ["D30O_T_DONTLOOK", "", "", "ust"]],
	"sur_rhegion": [["D6B_T_VISTA_3", "once", "gun", ""], ["D38O_T_TOP", "", "gece", "ust"], ["D30O_T_DONTLOOK", "", "", "ust"]],
	"sur_altinkapi": [["D6B_T_VISTA_3", "once", "gun", ""], ["D38O_T_TOP", "", "gece", "ust"], ["D30O_T_DONTLOOK", "", "", "ust"]],
	"sur_kharisios": [["D6B_T_VISTA_3", "once", "gun", ""], ["D38O_T_TOP", "", "gece", "ust"], ["D30O_T_DONTLOOK", "", "", "ust"]],
	"otag": [["D24O_T_MOON", "kusatma", "gece", ""], ["D30O_T_DONTLOOK", "", "", "ust"]],
	"rumeli": [["D33O_T_04", "", "", "bogaz"], ["D6B_T_VISTA_1", "", "", ""]],
}
## Bölümün kendi tetiği sözü söyledi mi (ByzCity çatı tetiği, Galata gözetleme katı): aynı söz üst üste gelmesin
const SEVIYE_SOZU := {"D_AYA_TOP": "climbed_ayasofya", "D_AYA_TOP_AFTER": "climbed_ayasofya", "D_GAL_TOP": "climbed_galata"}
## Yan görev kişisi ve olayı → Quests kimliği (haritadaki ad için)
const ISLER := {"ev:council": "council", "ev:envoy": "envoy", "ev:column": "column", "npc:calligrapher": "calligraphy", "npc:kid": "cat"}

var yer := ""
var kayit := {}                  # noktalar() satırı
var secenek := {}
var kenar := Vector3.INF         # iniş noktası (tepede, ayak)
var inis := {}                   # {"tur", "yer", "kenar", "cik"}
var _alan_t: Timer
var _yakin := false
var _oturdu := false
var _sinandi := 0
var _bagli := false
var _istemim := ""
var _atla := false
var _araniyor := false          # iniş yeri aranıyor (kare kare)
var _yuzler := {}                # arama sürerken okunan ağların üçgenleri (Mesh → köşeler)


# ------------------------------------------------------------------ kayıt ve bilgi

static func acik(id_: String) -> bool:
	return bool(GameState.flags.get(BAYRAK + id_, false))


static func acilanlar() -> Array[String]:
	var out: Array[String] = []
	for k: String in YERLER:
		if acik(k):
			out.append(k)
	return out


static func toplam() -> int:
	return YERLER.size()


## Yerin adı. Yeni anahtar metin tablosunda yoksa en yakın var olan ad (kara surları, ordugâh, Boğaz)
static func ad(id_: String) -> String:
	var y: Dictionary = YERLER.get(id_, {})
	var k := String(y.get("ad", ""))
	var t := TranslationServer.translate(k)
	return String(t) if String(t) != k or not y.has("yedek") else String(TranslationServer.translate(y["yedek"]))


## Yerin harita dünyasındaki (x, z)'si; sahnede kurulu olması gerekmez. Bu dünyada yoksa Vector2.INF
static func harita_yeri(id_: String) -> Vector2:
	var y: Dictionary = YERLER.get(id_, {})
	var lm := String(y.get("yapi", ""))
	if MapView.v2:
		if id_ == "rumeli":
			return _rumeli_v2()
		if id_ == "otag":
			for it: Dictionary in IstOrdugah.plan():
				if String(it.get("id", "")) == "otag":
					return it["pos"]
		if MapView.V2_LL.has(lm):
			var ll: Vector2 = MapView.V2_LL[lm]
			var p := IstGeo.ll(ll.x, ll.y)
			return Vector2(p.x, p.z)
		return IstGeo.w2((y["en"] as Vector2).x, (y["en"] as Vector2).y) if y.has("en") else Vector2.INF
	if id_ == "otag":
		var o := World1453.region("camp") * CampDay.OTAG_POS
		return Vector2(o.x, o.z)
	for l: Dictionary in Landmarks1453.all():
		if String(l["key"]) == lm:
			var p: Vector3 = l["pos"]
			return Vector2(p.x, p.z)
	return Vector2.INF


## Haritada açılmış daireler: [[dünya (x, z), yarıçap (m), kimlik]]
static func daireler() -> Array:
	var out: Array = []
	for k in acilanlar():
		var p := harita_yeri(k)
		if p != Vector2.INF:
			out.append([p, float(YERLER[k]["r"]), k])
	return out


## Açılmış dairelerin içindeki işaretler: [{"tur": "yapi"|"is", "anahtar", "ad", "p": dünya (x, z), "y": sahne yüksekliği}]
## "is": o an sahnede duran yan görev kişileri ve olayları (etkileşim işaretlerinden). Yalnız çağrılınca hesaplanır.
static func isaretler(agac: SceneTree, dd: Array = []) -> Array:
	var out: Array = []
	if dd.is_empty():
		dd = daireler()
	var f := MapView.field(agac)
	if f == null or dd.is_empty():
		return out
	for m: Dictionary in MapView.landmarks():
		var p := MapView.pixel_world(m["px"])
		if _dairede(p, dd):
			out.append({"tur": "yapi", "anahtar": String(m["key"]), "ad": String(TranslationServer.translate(m["name_key"])), "p": p, "gorulen": bool(m["seen"])})
	var var_mi := {}
	for g in agac.root.find_children("*", "CollisionObject3D", true, false):
		if not g.has_meta("interact_id"):
			continue
		var kim := String(g.get_meta("interact_id"))
		if var_mi.has(kim) or not (kim.begins_with("ev:") or kim.begins_with("npc:") or kim.begins_with("mg:")) or kim == "npc:crowd":
			continue
		var p := MapView.to_world(f, (g as Node3D).global_position)
		if not _dairede(p, dd):
			continue
		var_mi[kim] = true
		var q := String(ISLER.get(kim, ""))
		out.append({"tur": "is", "anahtar": kim, "ad": String(TranslationServer.translate(Quests.title_key(q))) if q != "" else "", "p": p,
			"gorulen": q != "" and Quests.is_done(q)})
	return out


static func _dairede(p: Vector2, dd: Array) -> bool:
	for d: Array in dd:
		if p.distance_to(d[0]) <= float(d[1]):
			return true
	return false


# ------------------------------------------------------------------ yerler: kurulu yapılardan (kod ölçüleri, elle konum yok)

## Sahnede KURULU yapılardan nokta satırları: {"id", "tepe" (ayak), "dip" (çıkışın başladığı yer), "yol" [ara noktalar],
## "cikis": "rampa"|"basamak"|"yamac"|"dip", "tur": söz türü, "orta" (kameranın dolaştığı eksen), "yor", "bak"}; hepsi sahne
## (global) koordinatında. "ic": surlarda şehir yanı; iniş yalnız o yana kurulur (iki sur arasında kapalı kalınmaz). "dip" çıkışı: o yapının tepesine bugün çıkış yok, bakış yapının dibinden başlar.
static func noktalar(sahne: Node) -> Array:
	var out: Array = []
	var yigin: Array = [[sahne, 0]]
	while not yigin.is_empty():
		var c: Array = yigin.pop_back()
		var n: Node = c[0]
		if n is ByzCity:
			_v1_ayasofya(n as ByzCity, out)
		elif n is Galata:
			_v1_galata(n as Node3D, out)
		elif n is CampDay and not IstBaglama.aktif():
			_v1_otag(n as Node3D, out)
		elif n is Bogaz:
			_v1_rumeli(n as Node3D, out)
		elif int(c[1]) < 4 and not (n is CanvasItem) and not (n is CanvasLayer) and not (n is SiegeField) and not (n is Person):
			for k in n.get_children():
				yigin.append([k, int(c[1]) + 1])
	if IstSehir.v2 and is_instance_valid(IstSehir.active) and IstSehir.active.is_inside_tree():
		_v2(IstSehir.active, out)
	return out


static func _satir(out: Array, d: Dictionary, x: Transform3D) -> void:
	for o: Dictionary in out:
		if o["id"] == d["id"]:
			return
	var yol: Array = []
	for p: Vector3 in d.get("yol", []):
		yol.append(x * p)
	d["yol"] = yol
	for k: String in ["tepe", "dip", "orta", "bak"]:
		d[k] = x * (d[k] as Vector3)
	if d.has("ic"):
		d["ic"] = (x.basis * (d["ic"] as Vector3)).normalized()
	out.append(d)


## Eski dünya: Ayasofya'nın çatısı (güneybatı kulesinin iç rampası) ve Konstantin Sütunu'nun dibi (sütuna çıkış yok)
static func _v1_ayasofya(b: ByzCity, out: Array) -> void:
	if b.part == "walls":
		return
	var a := ByzCity.AYA
	var c := a + Vector3(-12.5, 0, 12.5)
	var r := ByzCity.ROOF_Y
	_satir(out, {"id": "ayasofya", "tur": "cati", "cikis": "rampa", "dip": c + Vector3(0, 0, 7.0),
		"yol": [c + Vector3(0, 0, 3.4), c + Vector3(0, r, -2.6), a + Vector3(-12.5, r, 6.0)], "tepe": a + Vector3(-14.0, r, 5.3),
		"orta": a + Vector3(0, 30.0, 0), "yor": 15.0, "bak": a + Vector3(-90, 8, 20)}, b.global_transform)
	var s := Vector3(-22, 0, -52)
	_satir(out, {"id": "konstantin", "tur": "dip", "cikis": "dip", "dip": s + Vector3(-4.4, 0, -5.2), "tepe": s + Vector3(-4.4, 0, -5.2),
		"orta": s + Vector3(0, ByzCity.COLUMN_TOP + 3.0, 0), "yor": 3.5, "bak": a + Vector3(0, 20, 0)}, b.global_transform)


## Eski dünya: Galata Kulesi'nin gözetleme katı (duvar içi rampa, üst katlarda ahşap merdiven)
static func _v1_galata(g: Node3D, out: Array) -> void:
	var t := Galata.TOWER
	var a := 1.9
	_satir(out, {"id": "galata", "tur": "kule", "cikis": "rampa", "dip": Vector3(t.x + 10.8, 0.0, t.z + 11.0),
		"yol": [Vector3(t.x + 10.8, Galata.TW_DOOR_Y, t.z), t + Vector3(Galata.TW_R, Galata.TW_DOOR_Y, 0)],
		"tepe": t + Vector3(0, Galata.TW_TOP_Y, 0), "orta": t + Vector3(0, Galata.TW_TOP_Y + 1.6, 0), "yor": 9.0,
		"bak": t + Vector3(sin(a) * 90.0, 6.0, cos(a) * 90.0)}, g.global_transform)


## Eski dünya: otağ meydanı düzdür ve otağ kumaştır (tırmanılmaz): bakış otağın yan boşluğundan yükselir
static func _v1_otag(c: Node3D, out: Array) -> void:
	var o := CampDay.OTAG_POS
	var p := o + Vector3(-18.5, 0, 3.0)
	p.y = CampDay.height(p.x, p.z)
	_satir(out, {"id": "otag", "tur": "dip", "cikis": "dip", "dip": p, "tepe": p, "orta": o + Vector3(0, 15.0, 0), "yor": 6.0,
		"bak": o + Vector3(0, 4, 120)}, c.global_transform)


## Boğazkesen şantiyesi (1452, 33o): surların doğusundan dolanan açık yamaç; hisarı, rıhtımı ve Boğaz'ı birlikte görür
static func _v1_rumeli(b: Node3D, out: Array) -> void:
	var w: Array = [Vector3(62, 0, -12), Vector3(98, 0, -30), Vector3(100, 0, -84)]
	for i in w.size():
		w[i].y = Bogaz.ground_y(w[i].x, w[i].z)
	var p: Vector3 = w[2]
	_satir(out, {"id": "rumeli", "tur": "bogaz", "cikis": "yamac", "dip": w[0], "yol": [w[1]], "tepe": p, "orta": p + Vector3(0, 9.0, 0), "yor": 3.0,
		"bak": Vector3(20, 2, 60)}, b.global_transform)


## İstanbul v2: yerler IstSehir'in kurduğu öğelerden, çıkışlar modüllerin climbs_* verisinden
static func _v2(s: IstSehir, out: Array) -> void:
	var dunya: Node3D = s.get_parent() as Node3D
	var g := s.global_transform
	var gd := dunya.global_transform if dunya else g
	for it: Dictionary in s.items:
		var id_ := String(it["id"])
		var h: Node3D = it["holder"] as Node3D if is_instance_valid(it["holder"]) else null
		if not is_instance_valid(h) or not h.is_inside_tree():
			continue
		if SUR_KAPI.has(id_):
			_v2_kapi(it, h, String(SUR_KAPI[id_]), id_, out)
		elif id_ == "bozdogan":
			_v2_kemer(it, h, gd * _v3(IstGeo.w2(0, 0)), out)
		elif id_ == "galata_sur":
			_v2_galata(it, h, out)
		elif id_ == "konstantin":
			var y0 := 0.2
			var ust: Vector3 = s._ust_nokta(it)
			var m := h.global_transform * Vector3(0, y0, 8.5)
			_satir(out, {"id": "konstantin", "tur": "dip", "cikis": "dip", "dip": m, "tepe": m, "orta": g * (ust + Vector3(0, 3.0, 0)), "yor": 3.5,
				"bak": gd * _v3(IstGeo.w2(0, 0), 14.0)}, Transform3D.IDENTITY)
	# Ayasofya'nın kendisine v2'de çıkış yok: Yerebatan–Hipodrom damlarındaki bakış köşkü (IstCati, merdivenli)
	var ro: Array = IstCati.rotalar() if IstCati.acik() else []
	if ro.size() > 1:
		var w: Array = ro[1]["wps"]
		var i := 0
		for k in w.size():
			if (w[k] as Vector3).y > (w[i] as Vector3).y:
				i = k
		var t: Vector3 = w[i]
		_satir(out, {"id": "ayasofya", "tur": "kosk", "cikis": "basamak", "dip": ro[1]["bas"], "yol": w.slice(0, i), "tepe": t,
			"orta": t + Vector3(0, 5.6, 0), "yor": 4.5, "bak": _v3(IstGeo.w2(0, 0), 12.0)}, gd)
	# Otağın ahşap gözcü kulesi (IstOrdugah planı)
	for it: Dictionary in IstOrdugah.plan():
		if String(it.get("id", "")) != "otag":
			continue
		var p2: Vector2 = it["pos"]
		var x := gd * Transform3D(Basis(Vector3.UP, float(it.get("yaw", 0.0))), Vector3(p2.x, float(it.get("y", IstGeo.h(p2.x, p2.y))), p2.y))
		var kk := float(it.get("k", 0.5))
		var cl: Array = IstOrdugah.climbs_otag(kk)
		var pr: Vector3 = IstOrdugah.perches_otag(kk)[1]
		_satir(out, {"id": "otag", "tur": "ust", "cikis": "basamak", "dip": cl[0][0], "yol": [cl[0][1]], "tepe": pr,
			"orta": pr + Vector3(0, 6.0, 0), "yor": 3.5, "bak": Vector3(0, 6, 120)}, x)
		break
	# Boğaz'a ve Haliç'e bakan Rumeli sırtı (Galata'nın ardı): arazi, yürünerek çıkılır
	var rp := _rumeli_v2()
	if rp != Vector2.INF:
		var t := _v3(rp)
		var d := _v3(rp + Vector2(0, 60.0))
		_satir(out, {"id": "rumeli", "tur": "ust", "cikis": "yamac", "dip": d, "tepe": t, "orta": t + Vector3(0, 9.0, 0), "yor": 3.0,
			"bak": _v3(IstGeo.w2(600.0, 600.0), 10.0)}, gd)


static func _v3(p: Vector2, dy := 0.0) -> Vector3:
	return Vector3(p.x, IstGeo.h(p.x, p.y) + dy, p.y)


## Sur kapısının iç merdiveni: şehir yanından sur yoluna (IstSurlar.climbs_<kapı>: ilk iki satır)
static func _v2_kapi(it: Dictionary, h: Node3D, id_: String, kapi: String, out: Array) -> void:
	var cl: Array = IstSurlar._climbs_id(kapi, float(it["k"]))
	if cl.size() < 2:
		return
	var ust: Vector3 = cl[1][1]
	_satir(out, {"id": id_, "tur": "ust", "cikis": "basamak", "dip": cl[0][0], "yol": [cl[0][1]], "tepe": ust + Vector3(0, 0, 0.6),
		"orta": ust + Vector3(0, 11.0, 0), "yor": 4.0, "bak": Vector3(ust.x, 0, 200), "ic": Vector3(0, 0, -1)}, h.global_transform)


## Bozdoğan: iki uçta taş merdiven, üstte su yolu; bakış yeri şehre yakın uçtan dörtte bir içeride
static func _v2_kemer(it: Dictionary, h: Node3D, orta_sehir: Vector3, out: Array) -> void:
	var k := IstSehir.K_UNLU
	var p := IstKemerSu.params(k, float(it["r"]) * 2.0 / k)
	var L: float = p["L"]
	var en := INF
	var e := 1.0
	for s: float in [-1.0, 1.0]:
		var u := (h.global_transform * Vector3(0, 0, -s * L * 0.5)).distance_to(orta_sehir)
		if u < en:
			en = u
			e = s
	var ty := IstKemerSu.deck_top(p, 0.0)
	var n := int(ceil(ty / 0.28))
	var z := IstKemer.DECK_Z(p)
	var x_uc := e * (L * 0.5 + 0.3 + 0.5 * n + 0.8)
	var x_ust := e * (L * 0.5 - 0.4)
	var x_b := e * L * 0.25
	# yerel eksen: kemer x'i → holder −z'si (kök 90° dönük)
	_satir(out, {"id": "bozdogan", "tur": "ust", "cikis": "basamak", "dip": Vector3(0, 0, -x_uc),
		"yol": [Vector3(0, ty + 0.05, -x_ust), Vector3(z, IstKemerSu.top_at_x(p, x_ust * 0.98), -x_ust * 0.98)],
		"tepe": Vector3(z, IstKemerSu.top_at_x(p, x_b) + 0.05, -x_b), "orta": Vector3(z, IstKemerSu.top_at_x(p, x_b) + 6.0, -x_b), "yor": 2.5,
		"bak": Vector3(120, 0, -x_b)}, h.global_transform)


## Galata: v2'de kulenin gövdesine çıkış yok; hemen yanındaki Ceneviz surunun yürüme yolu (iç merdivenli)
static func _v2_galata(it: Dictionary, h: Node3D, out: Array) -> void:
	var cl: Array = IstGalata.climbs_galata_sur(float(it["k"]))
	if cl.is_empty():
		return
	var u: Vector3 = cl[0][1]
	var t := Vector3(u.x, u.y, 0.1)
	_satir(out, {"id": "galata", "tur": "ust", "cikis": "basamak", "dip": cl[0][0], "yol": [u], "tepe": t,
		"orta": t + Vector3(0, 12.0, 0), "yor": 4.0, "bak": Vector3(u.x, 0, 160), "ic": Vector3(0, 0, signf((cl[0][0] as Vector3).z - t.z))}, h.global_transform)


static var _rumeli := {}

## Galata'nın ardındaki sırtın karadaki en yüksek yeri (IstGeo yükseklik verisi, haritanın içinde)
static func _rumeli_v2() -> Vector2:
	var key := Vector3(IstGeo.OX, IstGeo.OZ, IstGeo.surum)
	if _rumeli.get("key") == key:
		return _rumeli["p"]
	var en := -INF
	var p := Vector2.INF
	for i in 24:
		for j in 15:
			var q := IstGeo.w2(-300.0 + i * 100.0, 2000.0 + j * 100.0)
			if IstGeo.su(q.x, q.y) or not MapView.inside(q):
				continue
			var y := IstGeo.h(q.x, q.y)
			if y > en:
				en = y
				p = q
	_rumeli = {"key": key, "p": p}
	return p


# ------------------------------------------------------------------ kurulum

## Sahnedeki bütün gözcü noktalarını kurar. sec: {"donem": "once"|"kusatma"|"fetih", "gece": bool, "yalniz": [kimlikler]};
## dönem ve gece verilmezse bölümden çıkarılır. Dönen: kurulan düğümler.
static func kur(sahne: Node3D, sec := {}) -> Array:
	var s: Dictionary = sec.duplicate()
	if not s.has("donem"):
		var b := CityLife.chapter_of(sahne)
		s["donem"] = "fetih" if b in CityLife.CONQUEST else ("once" if b in ["6", "33o"] else "kusatma")
	if not s.has("gece"):
		s["gece"] = IstBaglama.gece
	var out: Array = []
	var ben: GDScript = load("res://scripts/acikdunya/gozcu_noktasi.gd")
	for k: Dictionary in noktalar(sahne):
		if s.has("yalniz") and not (k["id"] in s["yalniz"]):
			continue
		var v = ben.new()
		v.yer = k["id"]
		v.kayit = k
		v.secenek = s
		v.name = "Gozcu_" + String(k["id"])
		sahne.add_child(v)
		v.global_position = k["tepe"]
		v._basla()
		out.append(v)
	return out


func _basla() -> void:
	id = "vista_" + BAYRAK + yer        # Vista'nın kendi kimliği: başka seyir noktasıyla karışmaz
	done = acik(yer)
	set_process(false)                   # Vista'nın kare işi yok; denetim Timer'dan
	_build()
	_alan_t = Timer.new()
	_alan_t.process_callback = Timer.TIMER_PROCESS_PHYSICS
	_alan_t.wait_time = 1.0
	_alan_t.timeout.connect(_tik)
	add_child(_alan_t)
	_alan_t.start(randf_range(0.4, 1.0))


## Uzaktan görünen iz: noktanın üstünde dönen martılar (dönüşü gölgelendirici yapar). Taş haç yok: ordugâhta yanlış olurdu.
func _build() -> void:
	_birds = Node3D.new()
	add_child(_birds)
	_birds.global_position = (kayit["orta"] as Vector3) + Vector3(0, 3.0, 0)
	var suru := Gulls.flock_mm(_birds, Vector3.ZERO, 6, 5.0, 1.5, 11 + yer.hash() % 97)
	suru.visibility_range_end = 420.0
	_birds.visible = not done


func _oyuncu() -> bool:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if not is_instance_valid(_hud):
		_hud = get_tree().get_first_node_in_group("hud") as Hud
	return is_instance_valid(_player) and is_instance_valid(_hud) and _player.is_inside_tree()


func _tik() -> void:
	if _busy or not _oyuncu():
		return
	var d := _player.global_position - global_position
	var y := Vector2(d.x, d.z).length() < YAKIN
	if y != _yakin:
		_yakin = y
		_alan_t.start(0.15 if y else 1.0)
	if not y or _player.hand_style != "tolga":
		_odak("")
		return
	_baglan()
	if not _oturdu:
		_otur()
		return
	if inis.is_empty() and not _araniyor and String(kayit["cikis"]) in ["basamak", "rampa"]:
		_inis_ara()
	d = _player.global_position - global_position
	if not done and Vector2(d.x, d.z).length() < ETKI and absf(d.y) < 1.4:
		_odak(ONEK + yer)
	elif done and String(inis.get("tur", "")) != "" and _player.global_position.distance_to(kenar) < KENAR_ETKI:
		_odak(ONEK + yer + ":in")
	else:
		_odak("")


func _baglan() -> void:
	if _bagli:
		return
	_bagli = true
	_player.interacted.connect(_etkilesim)
	_player.focus_changed.connect(_odak_degisti)


## Oyuncunun bölge odağı: boşsa ya da bizimse yazılır (başka parçanın odağı ezilmez)
func _odak(k: String) -> void:
	var z := _player.zone_focus
	if z == k:
		return
	if z == "" or z.begins_with(ONEK + yer):
		_player.zone_focus = k


func _odak_degisti(k: String) -> void:
	if k == ONEK + yer:
		_hud.set_prompt(tr("UI_VISTA_PROMPT"))
		_istemim = _hud.prompt_text()
	elif k == ONEK + yer + ":in":
		var ip := String(inis.get("tur", "")) == "ip"
		_hud.set_prompt(_metin("UI_GOZCU_IP" if ip else "UI_GOZCU_ATLA", "UI_PROMPT35O_GRAB" if ip else "UI_ACT_JUMP"))
		_istemim = _hud.prompt_text()
	elif _istemim != "":
		if _hud.prompt_text() == _istemim:
			_hud.set_prompt("")
		_istemim = ""


## Yeni metin tabloya girmediyse var olan en yakın istem ("E: ipe tutun"; atlama için "E: Zıpla")
static func _metin(k: String, yedek: String) -> String:
	var t := String(TranslationServer.translate(k))
	if t != k:
		return t
	t = String(TranslationServer.translate(yedek))
	return t if ":" in t else "%s: %s" % [GameState.key_name("interact"), t]


func _etkilesim(k: String) -> void:
	if _busy:
		return
	if k == ONEK + yer:
		bak()
	elif k == ONEK + yer + ":in":
		in_asagi()


# ------------------------------------------------------------------ zemin

func _isin(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	if is_instance_valid(_player):
		q.exclude = [_player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q)


## Tepe noktası gerçek (katı) yüzeye oturur; altında zemin yokken istem çıkmaz (havada nokta olmaz)
func _otur() -> void:
	var t: Vector3 = kayit["tepe"]
	var pay := 6.0 if String(kayit["cikis"]) in ["dip", "yamac"] else 1.4
	var h := _isin(t + Vector3(0, minf(pay, 1.4), 0), t - Vector3(0, pay, 0))
	_sinandi += 1
	if h.is_empty() or (h["normal"] as Vector3).y < 0.7:
		if _sinandi == 40:               # yapının çarpışması geç kurulabilir (v2 akışı): seyrek denemeye geçer
			_alan_t.start(1.0)
		elif _sinandi == 100:
			push_warning("GOZCU %s: tepede zemin yok (%s)" % [yer, t])
			_birds.visible = false
		return
	global_position = h["position"]
	kayit["tepe"] = h["position"]
	_oturdu = true
	_birds.visible = not done
	_alan_t.start(0.15)


## İniş yeri: önce saman arabası (tepenin yanında, 4–45 m aşağıda, boş ve düz zemin), yoksa halat. Bir kez aranır; ışınlar
## karelere bölünür. Işınla uygun çıkan yerler yakından uzağa sınanır: araba sığıyor mu, görünen ağ da boş mu.
func _inis_ara() -> void:
	inis = {"tur": ""}
	_araniyor = true
	var t: Vector3 = kayit["tepe"]
	var bul := await _saman_ara(t)
	if bul.is_empty() and is_inside_tree():
		bul = await _ip_ara(t)
	_yuzler.clear()
	_araniyor = false
	if bul.is_empty() or not is_inside_tree():
		return
	inis = bul
	kenar = inis["kenar"]
	if String(inis["tur"]) == "saman":
		_saman_kur()
	else:
		_ip_kur()


func _saman_ara(t: Vector3) -> Dictionary:
	var tercih := ((kayit["dip"] as Vector3) - t)
	tercih.y = 0.0
	var aday: Array = []             # [puan, yer, kenar, yön]
	for i in 16:
		var a := TAU * i / 16.0
		var y := Vector3(sin(a), 0, cos(a))
		var kn := _kenar_bul(t, y)
		if kn != Vector3.INF:
			for d: float in [2.6, 3.4, 4.4, 5.6]:
				var r := _yere(kn, y, d)
				if not r.is_empty():
					aday.append([d + kn.distance_to(t) * 0.35 - (1.5 if y.dot(tercih.normalized()) > 0.3 else 0.0), r["p"], kn, y])
		if i % 2 == 1:
			await get_tree().physics_frame
			if not is_inside_tree() or not is_instance_valid(_player):
				return {}
	aday.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
	for c: Array in aday:
		if _bos_mu(c[1], c[3]):
			var bos := await _gorunen_bos(c[1], c[2], c[3])
			if not is_inside_tree():
				return {}
			if bos:
				return {"tur": "saman", "yer": c[1], "kenar": c[2], "yon": c[3]}
		await get_tree().physics_frame
		if not is_inside_tree():
			return {}
	return {}


## Tepeden y yönüne yürünebilen son nokta (yüzey kesilene ya da korkuluğa gelene kadar)
func _kenar_bul(t: Vector3, y: Vector3) -> Vector3:
	var son := t
	for k in range(1, 14):
		var p := t + y * (0.4 * k)
		var h := _isin(p + Vector3(0, 1.3, 0), p - Vector3(0, 0.6, 0))
		if h.is_empty():
			return son
		if absf((h["position"] as Vector3).y - son.y) > 0.4:
			return son if (h["position"] as Vector3).y < son.y + 1.45 else Vector3.INF      # alçak korkuluk aşılır, duvar aşılmaz
		son = Vector3(p.x, (h["position"] as Vector3).y, p.z)
	return Vector3.INF                 # 5,2 m'de kenar yok: atlanacak yer değil


## Kenardan d ötede yer: aradaki yay boş, düşüş 4–45 m, zemin düz. {} uygun değil
func _yere(kn: Vector3, y: Vector3, d: float) -> Dictionary:
	var ust := kn + Vector3(0, 1.7, 0)
	var uc := ust + y * d
	if not _isin(ust, uc).is_empty() or not _isin(kn + Vector3(0, 1.25, 0), uc - Vector3(0, 0.45, 0)).is_empty():
		return {}
	var h := _isin(uc, uc - Vector3(0, DUSUS_EN_COK + 2.0, 0))
	if h.is_empty():
		return {}
	var p: Vector3 = h["position"]
	if (h["normal"] as Vector3).y < 0.9 or kn.y - p.y < DUSUS_EN_AZ or kn.y - p.y > DUSUS_EN_COK or not _yer_mi(p):
		return {}
	return {"p": p}


## Zemin mi (dam, saçak, su değil; surda şehir yanı): v2'de arazinin yüksekliğiyle, eski sahnelerde çıkışın dibiyle karşılaştırılır
func _yer_mi(p: Vector3) -> bool:
	var dip: Vector3 = kayit["dip"]
	if kayit.has("ic") and (p - (kayit["tepe"] as Vector3)).dot(kayit["ic"]) < 1.5:
		return false
	if IstSehir.v2 and is_instance_valid(IstSehir.active) and yer != "rumeli":
		var q := (IstSehir.active.get_parent() as Node3D).global_transform.affine_inverse() * p
		return absf(IstGeo.h(q.x, q.z) - q.y) < 0.9 and not IstGeo.su(q.x, q.z)
	return absf(p.y - dip.y) < 1.2


## Araba sığar mı: 1,5 m yarıçapta engel yok, dört köşede aynı kot
func _bos_mu(p: Vector3, y: Vector3) -> bool:
	var sh := SphereShape3D.new()
	sh.radius = 1.45
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.75, 0))
	q.collision_mask = 1
	if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
		return false
	var yan := Vector3(y.z, 0, -y.x)
	for o: Vector3 in [y * 1.3, -y * 1.3, yan * 1.3, -yan * 1.3]:
		var h := _isin(p + o + Vector3(0, 1.0, 0), p + o - Vector3(0, 1.0, 0))
		if h.is_empty() or absf((h["position"] as Vector3).y - p.y) > 0.3:
			return false
	return true


## Atlanan boşlukta ve arabanın yerinde GÖRÜNEN yapı da olmasın: bazı v2 yapılarının görünen ağı çarpışmasından taşar
## (kemer altı, saçak); çarpışma ışını orayı boş sanır. Yalnız o boşluğa değen ağlara bakılır: üçgenleri kare başına bir ağ
## okunur, kesişim ayrı iş parçacığında aranır. dugumler: denemede sahne yerine bakılacak ağlar.
func _gorunen_bos(p: Vector3, kn: Vector3, y: Vector3, dugumler: Array = []) -> bool:
	var ust := kn.y + 2.2
	var yan := Vector3(y.z, 0, -y.x)
	var isin := PackedVector3Array()             # ikişer ikişer: baş, son
	for o: Vector3 in [Vector3.ZERO, y * 1.1, -y * 1.1, yan * 1.1, -yan * 1.1]:
		isin.append_array([Vector3(p.x + o.x, ust, p.z + o.z), p + o + Vector3(0, 0.7, 0)])
	isin.append_array([kn + Vector3(0, 1.6, 0), Vector3(p.x, kn.y + 1.6, p.z)])
	for o: Vector3 in [y, yan]:
		isin.append_array([p + o * 1.9 + Vector3(0, 0.8, 0), p - o * 1.9 + Vector3(0, 0.8, 0)])
	var kutu := _kutu(isin)
	if dugumler.is_empty():
		for oid in RenderingServer.instances_cull_aabb(kutu, get_world_3d().scenario):
			dugumler.append(instance_from_id(oid))
	var parca: Array = []                      # [üçgen köşeleri, ışınlar (ağın yerelinde)]
	for n in dugumler:
		if not is_instance_valid(n) or not (n is GeometryInstance3D) or not (n as Node3D).is_visible_in_tree() \
				or (n as GeometryInstance3D).visibility_range_begin > 0.0:
			continue
		var x0 := (n as Node3D).global_transform
		var yerler: Array = []
		var m: Mesh
		if n is MeshInstance3D and (n as MeshInstance3D).skin == null:
			m = (n as MeshInstance3D).mesh
			yerler.append(x0)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			var mm := (n as MultiMeshInstance3D).multimesh
			if mm.mesh == null or mm.transform_format != MultiMesh.TRANSFORM_3D or mm.instance_count > 4000:
				continue
			m = mm.mesh
			var mk := m.get_aabb()
			for i in (mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count):
				var x := x0 * mm.get_instance_transform(i)
				if (x * mk).intersects(kutu):
					yerler.append(x)
		if m == null or yerler.is_empty() or _kose(m) > 240000:
			continue
		if not _yuzler.has(m):
			_yuzler[m] = m.get_faces()
			await get_tree().process_frame
			if not is_inside_tree():
				return false
		for x: Transform3D in yerler:
			parca.append([_yuzler[m], x.affine_inverse() * isin])
	if parca.is_empty():
		return true
	var cevap := [false]
	var is_ := WorkerThreadPool.add_task(_kesisir.bind(parca, cevap))
	while not WorkerThreadPool.is_task_completed(is_):
		await get_tree().process_frame
	Bekle.gorev(is_)
	return not cevap[0]


static func _kutu(nk: PackedVector3Array) -> AABB:
	var k := AABB(nk[0], Vector3.ZERO)
	for n in nk:
		k = k.expand(n)
	return k


## İş parçacığında: ışınlardan biri üçgenlerden birini kesiyor mu (yalnız düz veri okur, sahneye dokunmaz)
static func _kesisir(parca: Array, cevap: Array) -> void:
	for q: Array in parca:
		var v: PackedVector3Array = q[0]
		var isin: PackedVector3Array = q[1]
		var k := _kutu(isin)
		var lo := k.position
		var hi := k.end
		for i in range(0, v.size() - 2, 3):
			var a := v[i]
			var b := v[i + 1]
			var c := v[i + 2]
			if (a.y < lo.y and b.y < lo.y and c.y < lo.y) or (a.y > hi.y and b.y > hi.y and c.y > hi.y) \
					or (a.x < lo.x and b.x < lo.x and c.x < lo.x) or (a.x > hi.x and b.x > hi.x and c.x > hi.x) \
					or (a.z < lo.z and b.z < lo.z and c.z < lo.z) or (a.z > hi.z and b.z > hi.z and c.z > hi.z):
				continue
			for j in range(0, isin.size(), 2):
				if Geometry3D.segment_intersects_triangle(isin[j], isin[j + 1], a, b, c) != null:
					cevap[0] = true
					return


static func _kose(m: Mesh) -> int:
	var n := 0
	if m is ArrayMesh:
		for i in m.get_surface_count():
			n += maxi((m as ArrayMesh).surface_get_array_index_len(i), (m as ArrayMesh).surface_get_array_len(i))
	return n


func _ip_ara(t: Vector3) -> Dictionary:
	for i in 16:
		var a := TAU * i / 16.0
		var y := Vector3(sin(a), 0, cos(a))
		var kn := _kenar_bul(t, y)
		if kn != Vector3.INF:
			for d: float in [9.0, 13.0, 18.0, 24.0]:
				var ust := kn + Vector3(0, 1.8, 0)
				if not _isin(ust, ust + y * d).is_empty():
					break
				var h := _isin(ust + y * d, ust + y * d - Vector3(0, DUSUS_EN_COK, 0))
				if h.is_empty() or not _yer_mi(h["position"]):
					continue
				var p: Vector3 = h["position"]
				if kn.y - p.y < DUSUS_EN_AZ or kn.y - p.y > d * 1.3 or not _bos_mu(p, y):
					continue
				if not _isin(kn + Vector3(0, 0.5, 0) + y * 0.8, p + Vector3(0, 0.8, 0)).is_empty() or not _isin(ust + y * 0.4, p + Vector3(0, 1.6, 0)).is_empty():
					continue
				var bos := await _gorunen_bos(p, kn, y)
				if not is_inside_tree():
					return {}
				if bos:
					return {"tur": "ip", "yer": p, "kenar": kn, "yon": y}
		if i % 2 == 1:
			await get_tree().physics_frame
			if not is_inside_tree():
				return {}
	return {}


# ------------------------------------------------------------------ bakış

## Ufuk turu: kamera oyuncunun gözünden yükselip yapının çevresinde bir tam tur atar; geçtiği yapıların adı belirir.
## E ya da zıpla turu kısaltır. "Kamera hareketi" ayarı kapalıysa yükselmeden yarım dönüş.
func bak() -> void:
	if _busy or done or not _oyuncu():
		return
	_busy = true
	_atla = false
	var p := _player
	var donuk := p.frozen
	p.frozen = true
	p.velocity = Vector3.ZERO
	_odak("")
	_hud.set_prompt("")
	_hud.set_cinematic(true)
	var goz := p.camera
	var kam := Camera3D.new()
	kam.fov = goz.fov
	kam.near = goz.near
	kam.far = goz.far
	kam.cull_mask = goz.cull_mask
	kam.attributes = goz.attributes
	kam.environment = goz.environment
	add_child(kam)
	kam.global_transform = goz.global_transform
	kam.make_current()
	Audio.sfx("esinti", -13.5, 0.90)
	var sakin := not bool(GameState.settings.get("hareket_kamera", true))
	var orta: Vector3 = kayit["orta"]
	var yor := float(kayit["yor"])
	if sakin:
		orta = goz.global_position + Vector3(0, 0.6, 0)
		yor = 0.4
	var a0 := _baslangic(goz.global_position, orta, yor)
	var bas := goz.global_transform
	var gorunur := p.visible
	p.visible = false                    # elleri ve elindeki eşya havada asılı görünmesin
	var ilk := _tur_yeri(orta, yor, a0)
	var hizli := GameState.autotest and not GameState.pace
	var k0 := 0.05 if hizli else 1.0
	var tw := create_tween()
	var sure := clampf(bas.origin.distance_to(ilk.origin) / 9.0, 1.5, 3.2)
	tw.tween_method(_ucur.bind(kam, bas, ilk), 0.0, 1.0, sure * k0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	if not is_instance_valid(kam) or not is_inside_tree():
		return
	var soz := _soz_sec()
	if soz != "":
		_hud.bark("SPK_TOLGA", soz, 4.5)
		var iz: Array = GameState.flags.get(SOZ_IZ, [])
		iz.append(soz)
		GameState.flags[SOZ_IZ] = iz
	# Açılış turun başında yazılır: tur kısaltılsa da harita açılmış olur
	_ac()
	var et := Etiket.new()
	et.kam = kam
	et.font = _hud.get("_title_font")
	et.liste = _etiketler()
	_hud.add_child(et)
	if _hud.get("_fade") is Node:
		_hud.move_child(et, (_hud.get("_fade") as Node).get_index())
	var tur := deg_to_rad(150.0) if sakin else TAU
	var tt := create_tween()
	tt.tween_method(_dondur.bind(kam, orta, yor, a0, tur), 0.0, 1.0, (7.0 if sakin else TUR_SN) * k0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var t0 := Time.get_ticks_msec()
	while tt.is_running() and is_inside_tree():
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > 900 and not get_tree().paused and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")):
			tt.kill()
			break
	if not is_inside_tree():
		return
	et.queue_free()
	var son := kam.global_transform
	var tb := create_tween()
	tb.tween_method(_ucur.bind(kam, son, bas), 0.0, 1.0, clampf(son.origin.distance_to(bas.origin) / 14.0, 0.9, 2.0) * k0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tb.finished
	if not is_inside_tree() or not is_instance_valid(p):
		return
	goz.make_current()
	p.visible = gorunur
	kam.queue_free()
	p.frozen = donuk
	_hud.set_cinematic(false)
	Audio.stinger("banner", -10.0)
	_hud._toast("%s · %s" % [tr("UI_VISTA_FOUND") % [acilanlar().size(), toplam()], ad(yer)], Color("ffd070"), 3.2)
	_busy = false
	seen.emit(id)
	bakildi.emit(yer)


func _ucur(k: float, kam: Camera3D, a: Transform3D, b: Transform3D) -> void:
	# Önce yükselir, sonra yana süzülür: yapının içinden geçmez
	var o := a.origin.lerp(b.origin, k)
	o.y = lerpf(a.origin.y, b.origin.y, ease(k, 0.6) if b.origin.y > a.origin.y else ease(k, 1.7))
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), k)
	kam.global_transform = Transform3D(Basis(q), o)


func _dondur(k: float, kam: Camera3D, orta: Vector3, yor: float, a0: float, tur: float) -> void:
	kam.global_transform = _tur_yeri(orta, yor, a0 - tur * k)


static func _tur_yeri(orta: Vector3, yor: float, a: float) -> Transform3D:
	var y := Vector3(sin(a), 0, cos(a))
	return Transform3D(Basis.looking_at((y + Vector3(0, -0.13, 0)).normalized(), Vector3.UP), orta + y * yor)


## Turun başı: asıl manzaraya en yakın, gözden bakınca önü açık yön
func _baslangic(goz: Vector3, orta: Vector3, yor: float) -> float:
	var b: Vector3 = (kayit["bak"] as Vector3) - orta
	var ist := atan2(b.x, b.z)
	if yor > 5.0:                    # yapının çevresinde geniş tur: oyuncunun durduğu yandan başlar
		var g := goz - orta
		if Vector2(g.x, g.z).length() > 1.0:
			ist = atan2(g.x, g.z)
	if String(kayit["tur"]) == "kule":           # gözetleme katının 12 kemerinden birinin ortasından çıkar (Galata: çift dilimler)
		return (roundf(ist / (TAU / 12.0) - 0.25) + 0.25) * TAU / 12.0
	for s: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9, 2.5, -2.5, PI]:
		if _isin(goz, _tur_yeri(orta, yor, ist + s).origin).is_empty():
			return ist + s
	return ist


## Yere, döneme, vakte ve yapıya uyan ilk söylenmemiş söz ("" yok)
func _soz_sec() -> String:
	var iz: Array = GameState.flags.get(SOZ_IZ, [])
	var tur := String(kayit["tur"])
	for s: Array in SOZ.get(yer, []):
		var k := String(s[0])
		if k in iz or (s[1] != "" and s[1] != secenek["donem"]) or (s[2] != "" and (s[2] == "gece") != bool(secenek["gece"])):
			continue
		var y := String(s[3])
		if y != "" and y != tur and not (y == "ust" and tur in ["cati", "kosk", "kule", "ust"]):
			continue
		if SEVIYE_SOZU.has(k) and bool(GameState.flags.get(SEVIYE_SOZU[k], false)):
			continue
		return k
	return ""


## Nokta açılır: kayıt, keşif defteri (yalnız üstünde durulan yapı; uzaktakiler haritada yalnız işaretlenir, Şehrin Gezgini
## başarımı eskisi gibi yanına gidince sayar), gerçekten tırmanılan yapının var olan görev bayrağı
func _ac() -> void:
	done = true
	_birds.visible = false
	GameState.flags[BAYRAK + yer] = true
	GameState.bump_stat(BAYRAK + yer, 1, true)
	if String(YERLER[yer]["yapi"]) != "":
		GameState.discover(String(YERLER[yer]["yapi"]))
	match String(kayit["tur"]):
		"cati": GameState.flags["climbed_ayasofya"] = true
		"kule": GameState.flags["climbed_galata"] = true


## Turda adı beliren yerler: bu noktanın dairesindeki yapılar, yan görevler ve öbür gözcü noktaları
func _etiketler() -> Array:
	var f := MapView.field(get_tree())
	var out: Array = []
	if f == null:
		return out
	var ben := MapView.to_world(f, global_position)
	var dd := [[ben, float(YERLER[yer]["r"]), yer]]
	for m: Dictionary in isaretler(get_tree(), dd):
		var p: Vector2 = m["p"]
		if String(m["ad"]) == "" or p.distance_to(ben) < 25.0 or m["anahtar"] == YERLER[yer]["yapi"]:
			continue
		out.append({"p": f.global_transform * Vector3(p.x, _yuk(p) + (16.0 if m["tur"] == "yapi" else 3.0), p.y), "ad": m["ad"], "tur": m["tur"], "a": 0.0})
	for n in get_tree().root.find_children("Gozcu_*", "Node3D", true, false):
		if n != self and n.get("yer") is String and not acik(n.get("yer")):
			out.append({"p": (n.get("kayit")["orta"] as Vector3), "ad": ad(n.get("yer")), "tur": "gozcu", "a": 0.0})
	return out


static func _yuk(p: Vector2) -> float:
	return IstGeo.h(p.x, p.y) if MapView.v2 else World1453.surface_h(p.x, p.y)


## Turda ekranda beliren adlar: kameranın önünden geçen yerin üstünde ince çizgi, simge ve ad
class Etiket extends Control:
	var kam: Camera3D
	var font: Font
	var liste: Array = []

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if font == null:
			font = ThemeDB.fallback_font

	func _process(dt: float) -> void:
		if not is_instance_valid(kam):
			return
		var ileri := -kam.global_basis.z
		for m: Dictionary in liste:
			var d := ((m["p"] as Vector3) - kam.global_position)
			var on := Vector3(d.x, 0, d.z).normalized().dot(Vector3(ileri.x, 0, ileri.z).normalized()) > 0.86
			if on and float(m["a"]) == 0.0:
				Audio.sfx("ui_select", -20.0, 1.2)
			m["a"] = move_toward(float(m["a"]), 1.0 if on else 0.0, dt * (2.5 if on else 1.6))
			if on:
				m["a"] = maxf(float(m["a"]), 0.01)
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(kam):
			return
		var satir: Array = []
		var gor: Array = liste.filter(func(m: Dictionary) -> bool: return float(m["a"]) > 0.02 and not kam.is_position_behind(m["p"]))
		gor.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return kam.global_position.distance_squared_to(x["p"]) < kam.global_position.distance_squared_to(y["p"]))
		for m: Dictionary in gor:
			var s := kam.unproject_position(m["p"])
			var fs := 19 if m["tur"] != "is" else 17
			var w := font.get_string_size(m["ad"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var r := Rect2(s.x - w * 0.5 - 8.0, s.y - 62.0, w + 16.0, fs + 8.0)
			for tur in 6:                       # üst üste binen ad bir sıra yukarı çıkar
				var carpti := false
				for o: Rect2 in satir:
					if o.intersects(r):
						carpti = true
				if not carpti:
					break
				r.position.y -= fs + 12.0
			if r.position.y < 40.0:
				continue
			satir.append(r)
			var a := float(m["a"])
			var renk: Color = {"yapi": Color("f4e8c8"), "is": Color("ffd24a"), "gozcu": Color("9fd8ff")}[m["tur"]]
			draw_line(Vector2(s.x, r.end.y), s, Color(renk, 0.55 * a), 1.5, true)
			draw_circle(s, 3.5, Color(renk, a))
			var o2 := r.position + Vector2(8.0, fs + 1.0)
			draw_string_outline(font, o2, m["ad"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.05, 0.04, 0.03, 0.75 * a))
			draw_string(font, o2, m["ad"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(renk, a))


# ------------------------------------------------------------------ iniş

## Saman arabası: kağnı ve üstünde ot yığını (arabanın kasasına oturur), yanında döküntü ot. Üstü yumuşak iner (Traversal'ın
## "soft_landing" işareti): E'siz, kendi atlayan da samana düşer.
func _saman_kur() -> void:
	var y: Vector3 = inis["yon"]
	var n := Node3D.new()
	n.name = "SamanArabasi"
	add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, atan2(y.x, y.z) + PI * 0.5), inis["yer"])
	var araba := GModel.koy(n, "kagni2", Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.9, "gd": true, "gece": bool(secenek["gece"])}))
	var alt := 0.62 if araba != null else -0.05
	var h1 := {"ayak": Vector2(1.9, 2.4), "boy": SAMAN_UST - alt, "kat": "bitki", "gd": true, "gece": bool(secenek["gece"])}
	if GModel.koy(n, "saman_yigini2", Vector3(0, alt, -0.1), 8.0, h1) == null:
		Props.ball(n, 1.0, Vector3(0, alt + 0.3, 0), Color("c9a851"), Vector3(1.0, 0.9, 1.25), 12)
	GModel.koy(n, "saman_yigini2", Vector3(1.35, -0.04, 0.5), 70.0, {"ayak": Vector2(1.3, 1.1), "boy": 0.34, "kat": "bitki", "gd": true, "gece": bool(secenek["gece"])})
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.8, SAMAN_UST - 0.15, 2.3)
	cs.shape = bs
	b.position = Vector3(0, (SAMAN_UST - 0.15) * 0.5, -0.1)
	b.add_child(cs)
	b.set_meta("soft_landing", true)
	b.set_meta("no_climb", true)
	n.add_child(b)
	# Arabadan iniş yanı: yapıdan uzak olan
	var cik: Vector3 = (inis["yer"] as Vector3) + y * 2.1
	if not _isin((inis["yer"] as Vector3) + Vector3(0, 2.0, 0), cik + Vector3(0, 1.0, 0)).is_empty():
		cik = (inis["yer"] as Vector3) + Vector3(y.z, 0, -y.x) * 2.2
	inis["cik"] = cik


## Halat: tepede ve yerde meşe kazık, aralarında gergin halat; uçları kazığa sarılı (havada ip yok)
func _ip_kur() -> void:
	var MU := preload("res://scripts/level/mutfak.gd")
	var y: Vector3 = inis["yon"]
	var a: Vector3 = (inis["kenar"] as Vector3) - y * 0.35
	var b: Vector3 = (inis["yer"] as Vector3) + y * 0.9
	var n := Node3D.new()
	n.name = "InisHalati"
	n.top_level = true
	add_child(n)
	n.global_transform = Transform3D.IDENTITY
	MU.direkler(n, [[a - Vector3(0, 0.1, 0), a + Vector3(0, 2.15, 0), 0.085], [b - Vector3(0, 0.5, 0), b + Vector3(0, 1.15, 0) + y * 0.2, 0.1]], Color("54422f"), 77)
	var ua := a + Vector3(0, 2.0, 0)
	var ub := b + Vector3(0, 0.95, 0)
	Stage.rope(n, ua, ub, 0.12, 0.02)
	Stage.rope_wrap(n, a, 0.1, 1.94, 2.06, 3.0, 0.02)
	Stage.rope_wrap(n, b, 0.115, 0.88, 1.02, 3.0, 0.02)
	inis["ip"] = [ua, ub]
	inis["cik"] = inis["yer"]


## İniş (E): samana atlar ya da halattan kayar; kontrol yerde geri gelir
func in_asagi() -> void:
	if _busy or not _oyuncu() or String(inis.get("tur", "")) == "":
		return
	_busy = true
	var p := _player
	var donuk := p.frozen
	var sabit := p.pinned
	_odak("")
	_hud.set_prompt("")
	p.velocity = Vector3.ZERO
	p.frozen = true
	p.pinned = true          # konumu biz veririz (fizik yer çekimi uygulamaz)
	var tur := String(inis["tur"])
	if tur == "saman":
		await _atlayis(p)
	else:
		await _kayis(p)
	if not is_inside_tree() or not is_instance_valid(p):
		return
	p.global_position = (inis["cik"] as Vector3) + Vector3(0, 0.06, 0)
	p.velocity = Vector3.ZERO
	p.pinned = sabit
	p.frozen = donuk
	_busy = false
	indi.emit(yer, tur)


func _atlayis(p: Player) -> void:
	var a := p.global_position
	var b: Vector3 = (inis["yer"] as Vector3) + Vector3(0, SAMAN_UST - 0.45, 0)
	var h := maxf(a.y - b.y, 1.0)
	var sure := clampf(sqrt(2.0 * h / 9.8) + 0.45, 0.9, 2.6)
	var hiz := 0.1 if GameState.autotest and not GameState.pace else 1.0
	p.face(b)
	p.camera.rotation.x = deg_to_rad(-12.0)
	Audio.sfx("cloth", -10.0, 0.9)
	p.dusus_hissi(sure, false)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var q := a.lerp(b, k)
		q.y = a.y + 1.35 * sin(minf(k / 0.45, 1.0) * PI) * 0.5 - h * pow(maxf(k - 0.12, 0.0) / 0.88, 2.0)
		p.global_position = q
		p.camera.rotation.x = deg_to_rad(lerpf(-12.0, -68.0, smoothstep(0.05, 0.4, k)) + 48.0 * smoothstep(0.8, 1.0, k)), 0.0, 1.0, sure * hiz)
	await tw.finished
	if not is_inside_tree():
		return
	Audio.sfx("bez", 3.5, 0.90)
	Audio.sfx("inis", -22.0, 0.93)
	p.shake(0.25)
	_ot_sac(b + Vector3(0, 0.4, 0))
	# Samana gömülüp yaylanır, sonra kenardan iner
	var t2 := create_tween()
	t2.tween_property(p, "global_position:y", b.y - 0.35, 0.16 * hiz).set_ease(Tween.EASE_OUT)
	t2.tween_property(p, "global_position:y", b.y + 0.2, 0.3 * hiz).set_trans(Tween.TRANS_SINE)
	t2.tween_property(p, "global_position:y", b.y, 0.25 * hiz).set_trans(Tween.TRANS_SINE)
	t2.parallel().tween_property(p.camera, "rotation:x", 0.0, 0.5 * hiz)
	var iz: Array = GameState.flags.get(SOZ_IZ, [])
	if not "D_CLIMB_LEAP" in iz:
		iz.append("D_CLIMB_LEAP")
		GameState.flags[SOZ_IZ] = iz
		_hud.bark("SPK_TOLGA", "D_CLIMB_LEAP", 3.5)
	await t2.finished
	if not is_inside_tree():
		return
	var c: Vector3 = (inis["cik"] as Vector3) + Vector3(0, 0.06, 0)
	var o := p.global_position
	var t3 := create_tween()
	t3.tween_method(func(k: float) -> void:
		var q := o.lerp(c, k)
		q.y = lerpf(o.y, c.y, k * k) + 0.25 * sin(k * PI)
		p.global_position = q, 0.0, 1.0, 0.5 * hiz)
	await t3.finished
	if is_inside_tree():
		Audio.sfx("footstep_grass_2", -8.0)


func _kayis(p: Player) -> void:
	var ua: Vector3 = inis["ip"][0]
	var ub: Vector3 = inis["ip"][1]
	var a := p.global_position
	var y: Vector3 = inis["yon"]
	var bas := ua - Vector3(0, 1.95, 0) + y * 0.75
	var son: Vector3 = inis["yer"]
	var L := ua.distance_to(ub)
	var hiz := 0.1 if GameState.autotest and not GameState.pace else 1.0
	p.face(son + Vector3(0, 1.0, 0))
	p.camera.rotation.x = deg_to_rad(-18.0)
	p.stow_hands(true)
	var tut := func(q: Vector3) -> void:
		# Eller halatın üstünde: başın önündeki iki nokta, kameranın yerelinde
		var c := p.camera.global_transform.affine_inverse()
		var ip := (ub - ua).normalized()
		var t0 := clampf((q - ua).dot(ip) + 0.25, 0.3, L - 0.4)
		var eks := c.basis * ip
		p.iki_tut(c * (ua + ip * t0), eks, c * (ua + ip * (t0 + 0.22)), eks, 0.017)
	var tw := create_tween()
	tw.tween_property(p, "global_position", bas, 0.45 * hiz).from(a).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if not is_inside_tree():
		return
	Audio.sfx("ip_sur", -2.5, 1.14)
	p.dusus_hissi(L / 7.0, false)
	var t2 := create_tween()
	t2.tween_method(func(k: float) -> void:
		var q := bas.lerp(son + Vector3(0, 0.1, 0), k)
		q.y -= 0.12 * sin(k * PI)
		p.global_position = q
		tut.call(q + Vector3(0, 1.95, 0)), 0.0, 1.0, L / 7.0 * hiz).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await t2.finished
	if not is_inside_tree():
		return
	p.release_both()
	p.stow_hands(false)
	Audio.sfx("inis", -19.5)
	p.shake(0.2)


## Düşüşte havalanan ot: kısa, tek seferlik (yassı ot sapları; kutu değil)
func _ot_sac(at: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.explosiveness = 0.95
	c.amount = 26
	c.lifetime = 1.3
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.6
	c.direction = Vector3.UP
	c.spread = 65.0
	c.initial_velocity_min = 1.4
	c.initial_velocity_max = 3.4
	c.gravity = Vector3(0, -5.0, 0)
	c.angular_velocity_min = -260.0
	c.angular_velocity_max = 260.0
	c.angle_max = 180.0
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.16)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("c8a955")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	c.mesh = q
	c.emitting = false      # yeri verilmeden ilk patlama (0,0,0)'dan çıkmasın
	add_child(c)
	c.global_position = at
	c.emitting = true
	get_tree().create_timer(2.0, false).timeout.connect(c.queue_free)


func _exit_tree() -> void:
	if is_instance_valid(_player) and _player.zone_focus.begins_with(ONEK + yer):
		_player.zone_focus = ""

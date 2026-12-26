extends RefCounted
## KUM VARLIKLARI — SUR: sur, çift kara suru, kule, kapı, gedik, hendek, siper/çit. Oyunun kurucularını (IstMarmaraSur, IstSurlar,
## SurGedigi, Siper, GModel) sarar. Çizgi kayıtları iki uçla konur (kök A ucunda, yerel +X öteki uca), arası tam sayı parçayla dolar.
## Kurulum: KumKatalog.kur(host, "sur", {"_boy": 60.0, "boyut": "orta", "kapi": "acik"})  ·  dış yüz: çizilirken sağ taraf ("dis": "sag")
## Ayarlar: tanim() tablosu. "_boy" çizgi boyu (m), "_zemin" Callable(x, z) → y (kökün yereli); belge yazmaz, KumSahne verir.

const MSur := preload("res://scripts/world/ist/marmara_sur.gd")
const SurDoku := preload("res://scripts/world/ist/sur_doku.gd")
const Gedik := preload("res://scripts/level/sur_gedigi.gd")
const Siper := preload("res://scripts/level/siper.gd")
const Zemin := preload("res://scripts/level/zemin.gd")

## Boy adı → kütle ölçeği (IstSurlar/IstMarmaraSur k). k 1 = gerçek ölçü (iç sur 12 m)
const OLCEK := {"kucuk": 0.5, "orta": 0.7, "buyuk": 1.0}
## Siper türü → [GModel adı ya da "" (örme çit), parça boyu m, yükseklik m]
const SIPER := {"orme": ["", 2.4, 1.3], "cit": ["", 2.4, 0.95], "sepet": ["ordugah_sepet_siper", 3.0, 1.35], "kazik": ["ordugah_kazik_siper", 3.0, 1.9],
	"perde": ["sur_ahsap_perde", 4.0, 2.6], "stauroma": ["sur_stockade", 4.0, 2.4]}
const GEDIK_BOY := {"kucuk": 3.4, "orta": 4.55, "buyuk": 5.6}


static func tanim() -> Array:
	var K := KumKatalog
	var boyut := K._sec(["kucuk", "orta", "buyuk"], "orta")
	var dis := K._sec(["sag", "sol"], "sag")
	return [
		K._r("sur", "Sur (çizgi)", "Wall (line)", "sur", "", Vector2(30, 6), "taş gövde, kule, merdiven kutuları",
			{"modul": "varlik_sur", "cizgi": true, "cizgi_adim": 1.0, "cizgi_min": 14.0, "onizleme": Vector2(9.0, 5.0), "lod": [0], "olcek_kilit": true,
			"yerlesme": {"zemine_otur": false}, "donem": ["1453"],
			"ayarlar": {"boyut": boyut, "kapi": K._sec(["yok", "acik", "kapali"], "yok"), "merdiven": K._sec([true, false], true), "dis": dis},
			"not": "Tek sıra sur. İki uca kule gelir, kuleler eşit aralıkla dağılır; içten taş merdivenle çıkılır."}),
		K._r("sur_kara", "Kara suru (çift, hendekli)", "Land walls (double)", "sur", "", Vector2(60, 50), "IstSurlar kutuları",
			{"modul": "varlik_sur", "cizgi": true, "cizgi_adim": 2.0, "cizgi_min": 46.0, "onizleme": Vector2(12.0, 30.0), "lod": [0], "olcek_kilit": true,
			"yerlesme": {"zemine_otur": false}, "donem": ["1453"],
			"ayarlar": {"boyut": boyut, "kapi": K._sec(["yok", "acik", "kapali"], "yok"), "gedik": K._sec(["yok", "orta"], "yok"),
				"hendek": K._sec([true, false], true), "dis": dis},
			"not": "İç sur, peribolos, dış sur, teras ve hendek (IstSurlar). Çizgi iç surun hattıdır; hendek dış yandadır."}),
		K._r("kule", "Sur kulesi", "Wall tower", "sur", "", Vector2(9, 9), "kule kutuları",
			{"modul": "varlik_sur", "lod": [0], "olcek_kilit": true, "yerlesme": {"zemine_otur": false}, "donem": ["1453"], "ayarlar": {"boyut": boyut}}),
		K._r("kapi", "Sur kapısı", "Gate", "sur", "", Vector2(24, 8), "iki kule, kemer",
			{"modul": "varlik_sur", "lod": [0], "olcek_kilit": true, "yerlesme": {"zemine_otur": false}, "donem": ["1453"],
			"ayarlar": {"boyut": boyut, "kapi": K._sec(["acik", "kapali"], "acik")}}),
		K._r("gedik", "Gedik (çizgi)", "Breach (line)", "sur", "", Vector2(18, 8), "moloz yamacı",
			{"modul": "varlik_sur", "cizgi": true, "cizgi_adim": 1.0, "cizgi_min": 8.0, "onizleme": Vector2(4.0, 8.0), "lod": [0], "olcek_kilit": true,
			"yerlesme": {"zemine_otur": false}, "donem": ["1453"], "ayarlar": {"boyut": boyut, "dis": dis},
			"not": "Yıkık surun ağzı: iki sur ucu arasına çizilir."}),
		K._r("hendek", "Hendek (çizgi)", "Ditch (line)", "sur", "", Vector2(20, 8), "arazi oyulur",
			{"modul": "varlik_sur", "cizgi": true, "cizgi_adim": 1.0, "cizgi_min": 4.0, "onizleme": Vector2(0.4, 6.0), "lod": [0], "olcek_kilit": true,
			"yerlesme": {"zemine_otur": false}, "ayarlar": {"en": K._sayi(2.0, 24.0, 0.5, 6.0), "derinlik": K._sayi(0.5, 6.0, 0.25, 2.0)},
			"not": "Zemini kazar: kendi ağı yoktur, toprağın kendisi iner."}),
		K._r("siper", "Siper / çit (çizgi)", "Palisade / fence (line)", "sur", "", Vector2(6, 1), "parça kutuları",
			{"modul": "varlik_sur", "cizgi": true, "cizgi_adim": 0.0, "cizgi_min": 2.0, "onizleme": Vector2(1.6, 0.6), "zemin_bagli": true, "lod": [0], "olcek_kilit": true,
			"yerlesme": {"zemine_otur": false}, "ayarlar": {"tur": K._sec(["orme", "cit", "sepet", "kazik", "perde", "stauroma"], "orme"), "dis": dis},
			"not": "Parçalar her biri kendi yerinde zemine basar."}),
	]


## Çizginin oturduğu arazi: düzleme ve oyuk (yerel x, z; kök A ucunda). {"duz": [{c, yari, pay}], "oyuk": [{c, yari, derinlik, sev}]}
static func arazi(kimlik: String, a: Dictionary, boy: float) -> Dictionary:
	var k: float = OLCEK.get(String(a.get("boyut", "orta")), 0.7)
	var s := -1.0 if String(a.get("dis", "sag")) == "sol" else 1.0
	match kimlik:
		"sur", "gedik":
			var d := MSur.dims(k)
			return {"duz": [{"c": Vector2(boy * 0.5, 0), "yari": Vector2(boy * 0.5 + 1.0, float(d["T"]) * 0.5 + float(d["PROJ"]) + 2.5), "pay": 9.0}]}
		"kule", "kapi":
			var d := MSur.dims(k)
			return {"duz": [{"c": Vector2.ZERO, "yari": Vector2(_kapi_boy(k) * 0.5 if kimlik == "kapi" else float(d["TW"]), float(d["T"]) * 0.5 + float(d["PROJ"]) + 3.0), "pay": 9.0}]}
		"sur_kara":
			var d := IstSurlar.dims(k)
			var z0 := float(d["zi0"]) - 7.0
			var z1 := float(d["zm1"]) + 6.0
			var out := {"duz": [{"c": Vector2(boy * 0.5, (z0 + z1) * 0.5 * s), "yari": Vector2(boy * 0.5 + 1.0, (z1 - z0) * 0.5), "pay": 14.0}]}
			if a.get("hendek", true):
				var m := IstSurlar.moat_strip(k)
				out["oyuk"] = [{"c": Vector2(boy * 0.5, (float(m["z0"]) + float(m["z1"])) * 0.5 * s), "yari": Vector2(boy * 0.5, (float(m["z1"]) - float(m["z0"])) * 0.5 - 0.05),
					"derinlik": float(m["derinlik"]) + 0.8, "sev": 0.8, "uc": 0.5}]
			return out
		"hendek":
			var en := float(a.get("en", 6.0))
			var der := float(a.get("derinlik", 2.0))
			return {"oyuk": [{"c": Vector2(boy * 0.5, 0), "yari": Vector2(boy * 0.5, en * 0.5), "derinlik": der, "sev": minf(en * 0.42, der * 0.9), "uc": minf(der * 1.6, boy * 0.4), "toprak": true}]}
	return {}


static func kur(g: Node3D, kimlik: String, a: Dictionary, tohum: int, lod: int) -> void:
	var k: float = OLCEK.get(String(a.get("boyut", "orta")), 0.7)
	var boy := maxf(float(a.get("_boy", KumKatalog.kayit(kimlik).get("ayak_izi", Vector2(20, 5)).x)), 1.0)
	var ters := String(a.get("dis", "sag")) == "sol"
	match kimlik:
		"sur":
			_sur(_orta(g, boy, ters), boy, k, a, tohum, lod)
			SurDoku.uygula(g, 1)          # oyundaki sur taşı: dünya konumundan çizilir, tekrar etmez
		"kule":
			var d := MSur.dims(k)
			MSur.build_run(g, float(d["TW"]) + 1.2, k, lod, {"kuleler": [0.0], "kapi": [], "merdiven": false, "uc_kes": true, "basamak_siper": true, "tohum": tohum % 97})
			SurDoku.uygula(g, 1)
		"kapi":
			var L := _kapi_boy(k)
			var x := L * 0.5 - float(MSur.dims(k)["TW"]) * 0.5 - 0.3
			MSur.build_run(g, L, k, lod, {"kuleler": [-x, x], "kapi": [0.0], "kapali": String(a.get("kapi", "acik")) == "kapali", "merdiven": false, "uc_kes": true, "basamak_siper": true, "tohum": tohum % 97})
			SurDoku.uygula(g, 1)
		"sur_kara": _sur_kara(_orta(g, boy, ters), boy, k, a, tohum, lod)
		"gedik":
			Gedik.kur(_orta(g, boy, ters), Transform3D(Basis(), Vector3(0, 0, float(MSur.dims(k)["T"]) * 0.5)), {"en": boy, "boy": float(GEDIK_BOY.get(String(a.get("boyut", "orta")), 4.55)), "kati": true, "tohum": tohum})
		"siper": _siper(g, boy, a, tohum, ters)
		"hendek":
			var en := float(a.get("en", 6.0))
			g.set_meta("kum_kutu", AABB(Vector3(0, -float(a.get("derinlik", 2.0)), -en * 0.5), Vector3(boy, float(a.get("derinlik", 2.0)) + 0.3, en)))


static func _kapi_boy(k: float) -> float:
	return MSur.GATE_W + 2.0 * float(MSur.dims(k)["TW"]) + 3.0


static func _orta(g: Node3D, boy: float, ters: bool) -> Node3D:
	var n := Node3D.new()
	n.name = "SurOyun_kum"          # IstSurlar bu adın altında oyundaki görünüşünü (sur taşı gölgelendiricisi) giyer
	n.position.x = boy * 0.5
	if ters:
		n.rotation.y = PI
	g.add_child(n)
	return n


## Kuleler iki uçta ve arada eşit aralıklı; kapı orta aralıkta, merdiven kapısız ilk aralıkta
static func _sur(g: Node3D, L: float, k: float, a: Dictionary, tohum: int, lod: int) -> void:
	var d := MSur.dims(k)
	var tw := float(d["TW"])
	var acik := L - tw - 0.4
	var n := maxi(1, roundi(acik / (float(d["S"]) * 0.8)))
	var xs: Array = []
	for i in n + 1:
		xs.append(-acik * 0.5 + acik * float(i) / n)
	var kapi: Array = []
	var ka := n / 2
	if String(a.get("kapi", "yok")) != "yok" and acik / n > MSur.GATE_W + tw + 1.0:
		kapi.append((float(xs[ka]) + float(xs[ka + 1])) * 0.5)
	var o := {"kuleler": xs, "kapi": kapi, "kapali": String(a.get("kapi", "yok")) == "kapali", "tohum": tohum % 97, "merdiven": false, "uc_kes": true, "basamak_siper": true}
	if a.get("merdiven", true):
		var basamak := int(ceil(float(d["H"]) / MSur.RISE)) * MSur.RUN
		for i in n:
			if (kapi.is_empty() or i != ka) and acik / n > basamak + 2.0:
				o["merdiven"] = true
				o["stair_mid"] = (float(xs[i]) + float(xs[i + 1])) * 0.5
				break
	MSur.build_run(g, L, k, lod, o)


static func _sur_kara(g: Node3D, L: float, k: float, a: Dictionary, tohum: int, lod: int) -> void:
	var o := {"hendek": bool(a.get("hendek", true))}
	var kapi := String(a.get("kapi", "yok"))
	if kapi != "yok":
		o["gw"] = 4.0
		o["gh"] = 4.2
		o["kapali"] = kapi == "kapali"
	if String(a.get("gedik", "yok")) != "yok":
		o["gedik"] = [0.0 if kapi == "yok" else L * 0.25]
	IstSurlar._run(g, L, k, lod, tohum % 9973, o)


static func _siper(g: Node3D, boy: float, a: Dictionary, tohum: int, ters: bool) -> void:
	var s: Array = SIPER.get(String(a.get("tur", "orme")), SIPER["orme"])
	var n := maxi(1, roundi(boy / float(s[1])))
	var w := boy / n
	var zemin: Callable = a.get("_zemin", Callable())
	for i in n:
		var x := (i + 0.5) * w
		var y := float(zemin.call(x, 0.0)) if zemin.is_valid() else 0.0
		var p := Node3D.new()
		p.name = "Parca%d" % i
		g.add_child(p)
		# Parça yamaca yatar: iki ucunun yüksekliği arasındaki eğim
		var e := 0.0
		if zemin.is_valid():
			e = atan2(float(zemin.call(x + w * 0.5, 0.0)) - float(zemin.call(x - w * 0.5, 0.0)), w)
		p.transform = Transform3D(Basis(Vector3.BACK, e), Vector3(x, y, 0))
		if ters:
			p.rotate_object_local(Vector3.UP, PI)
		if String(s[0]) == "":
			Siper.cit(p, Vector3.ZERO, w + 0.06, float(s[2]), 1 + (tohum + i * 7) % 5, String(a.get("tur", "")) == "orme")
		else:
			var ad := String(s[0])
			var ab := GModel.kutu(ad)
			var on := "-z" if ab.size.x >= ab.size.z else "+x"
			var olc := w / maxf(maxf(ab.size.x, ab.size.z), 0.01)
			GModel.koy(p, ad, Vector3.ZERO, 0.0, {"uyum": "olcek", "olcek": olc, "on": on, "gomme": 0.05})
		KumKatalog._kutu(p, Vector3(w, float(s[2]), 0.35), Vector3(0, float(s[2]) * 0.5, 0))

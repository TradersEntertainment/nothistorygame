extends RefCounted
## KUM VARLIKLARI — CANLI: kişi (kadronun bütün modelleri), rolüyle asker, iş yeri, oba, ova kümesi (at sırası, kağnı…), kedi, köpek.
## Kurulum: KumKatalog.kur(host, "kisi", {"model": "kadri", "is": "stir", "esya": "kepce"})  ·  konunca yaşar: işini yapar, bakınır.
## Ayarlar: tanim(). Model listesi kadro tablosundan, roller dönem paketinden okunur. bakis / grup / gez KumSahne'de bağlanır.

const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const DurusKit := preload("res://scripts/npc/durus_kit.gd")
const Donem := preload("res://scripts/kum/donem.gd")
const Okcu := preload("res://scripts/npc/archer_loop.gd")
const Mizrakci := preload("res://scripts/npc/spear_loop.gd")
const Yedek := preload("res://scripts/npc/reserve_loop.gd")
const Kopek := preload("res://scripts/level/kopek.gd")
const Kedi := preload("res://scripts/npc/kedi_ikili.gd")
const TALIM := "res://scripts/kum/birlik_talim.gd"
const EFEKT := "res://scripts/kum/birlik_efekt.gd"
const OvaYolu := preload("res://scripts/level/ova_yolu.gd")

## Ayakta duruş ve işler (Person.set_activity); DurusKit.ADLAR arkasına eklenir
const ISLER := ["", "hands_behind", "arms_folded", "clap", "doze", "sit_ground", "stir", "hammer", "write", "paint", "whittle", "chop", "dig", "sweep", "saw",
	"read_ground", "hold_paper"]
## Eşya adı → [Person işlevi, tür]
const ESYA := {"": [], "mizrak": ["equip", "spear"], "mizrak_kalkan": ["equip", "spear_shield"], "yay": ["equip", "bow"], "balta": ["equip", "axe"], "bayrak": ["equip", "flag"],
	"asa": ["equip", "staff"], "mesale": ["equip", "torch"], "kandil": ["equip", "lamp"], "hac": ["equip", "cross"], "kazma": ["equip", "pick"],
	"sandik": ["carry", "crate"], "sepet": ["carry", "basket"], "cuval": ["carry", "sack"], "tepsi": ["carry", "tray"], "fici": ["carry", "barrel"], "kalas": ["carry", "plank"],
	"toprak": ["carry", "earth"], "cekic": ["give_tool", "hammer"], "tokmak": ["give_tool", "mallet"], "kepce": ["give_tool", "ladle"], "kurek": ["give_tool", "shovel"],
	"supurge": ["give_tool", "broom"], "kova": ["give_tool", "bucket"], "bicak": ["give_tool", "knife"], "harbi": ["give_tool", "rammer"]}
const KUME := ["at", "odun", "dinlenen", "kagni", "katir", "erzak"]
const OBA := ["yeniceri", "anadolu", "rumeli", "zaganos", "basibozuk", "hizmet"]
const KEDI_RENK := {"turuncu": Color("d8843a"), "gri": Color("8a8a8a"), "siyah": Color("2c2a2a"), "beyaz": Color("e8e2d6")}


static func modeller() -> Array:
	var l: Array = Esleme.katalog().keys().filter(func(m: Variant) -> bool: return Esleme.var_mi(String(m)))
	l.sort()
	return l


static func isler() -> Array:
	return ISLER + DurusKit.ADLAR.keys()


static func tanim() -> Array:
	var K := KumKatalog
	var m := modeller()
	var roller := Donem.hepsi("roller")
	var rl: Array = roller.keys()
	var canli := {"modul": "varlik_canli", "lod": [0], "olcek_kilit": true, "canli": true, "yerlesme": {"zemine_otur": false}}
	var kisi := canli.duplicate(true)
	kisi["ayarlar"] = {"model": K._liste(m, "osm_sarikli_sivil", "kadro"), "is": K._sec(isler(), ""), "esya": K._sec(ESYA.keys(), ""),
		"bakis": K._ref("nokta"), "grup": K._metin(""), "gez": K._ref("nokta")}
	kisi["not"] = "bakis: baktığı nokta ya da varlık adı. grup: aynı grup adını taşıyanlar aralarında konuşur. gez: yürüyüp geldiği nokta."
	var asker := canli.duplicate(true)
	asker["ayarlar"] = {"rol": K._liste(rl, "osm_nobetci" if rl.has("osm_nobetci") else (rl[0] if not rl.is_empty() else ""), "roller"), "sakin": K._sec([true, false], true),
		"bakis": K._ref("nokta"), "grup": K._metin(""), "gez": K._ref("nokta")}
	asker["not"] = "Rol dönem paketinde tanımlı (model, silah, boştaki davranış). sakin: hayır ise okçu atar, mızrakçı dürter."
	var is_yeri := canli.duplicate(true)
	is_yeri["ayarlar"] = {"is": K._sec(Stage.STATION_KINDS, "stir_pot")}
	is_yeri["not"] = "Hazır iş yeri: kişi, aleti ve işlediği nesne birlikte (Stage.station)."
	var kume := canli.duplicate(true)
	kume["ayarlar"] = {"tur": K._sec(KUME, "at")}
	kume["zemin_bagli"] = true
	var oba := canli.duplicate(true)
	oba["ayarlar"] = {"tur": K._sec(OBA, "rumeli"), "en": K._sayi(30.0, 90.0, 5.0, 45.0), "derin": K._sayi(30.0, 90.0, 5.0, 40.0)}
	oba["duz_pay"] = 6.0
	var kopek := canli.duplicate(true)
	kopek["ayarlar"] = {"boy": K._sayi(0.45, 0.95, 0.05, 0.74)}
	var kedi := canli.duplicate(true)
	kedi["ayarlar"] = {"renk": K._sec(KEDI_RENK.keys(), "turuncu"), "otur": K._sec([true, false], true)}
	return [
		K._r("kisi", "Kişi", "Person", "kisi", "", Vector2(0.7, 0.7), "kişinin kendi gövdesi", kisi),
		K._r("asker_canli", "Asker (canlı)", "Soldier (live)", "asker", "", Vector2(0.7, 0.7), "kişinin kendi gövdesi", asker),
		K._r("is_yeri", "İş yeri", "Work station", "kisi", "", Vector2(2.0, 2.0), "nesnenin gövdesi", is_yeri),
		K._r("kume", "Yol kenarı kümesi", "Roadside group", "canli", "", Vector2(6.0, 6.0), "hayvan kutuları", kume),
		K._r("cadir_oba", "Çadır obası", "Tent camp", "yapi", "", Vector2(45.0, 40.0), "çadır kutuları", oba),
		K._r("kopek", "Köpek", "Dog", "canli", "", Vector2(0.6, 1.0), "yok", kopek),
		K._r("kedi", "Kedi", "Cat", "canli", "", Vector2(0.4, 0.5), "yok", kedi),
	]


static func arazi(kimlik: String, a: Dictionary, _boy: float) -> Dictionary:
	if kimlik == "cadir_oba":
		return {"duz": [{"c": Vector2.ZERO, "yari": Vector2(float(a.get("en", 45.0)), float(a.get("derin", 40.0))) * 0.5, "pay": 8.0}]}
	if kimlik == "is_yeri":
		return {"duz": [{"c": Vector2.ZERO, "yari": Vector2(2.0, 2.0), "pay": 2.5}]}
	return {}


static func kur(g: Node3D, kimlik: String, a: Dictionary, tohum: int, lod: int) -> void:
	var zemin: Callable = a.get("_zemin", Callable())
	var gy := func(x: float, z: float) -> float: return float(zemin.call(x, z)) if zemin.is_valid() else 0.0
	match kimlik:
		"kisi":
			var p := kisi_yap(g, String(a.get("model", "")), tohum)
			p.set_meta("no_talk", true)      # konuşması senaryodan gelir; "yoldan geçen" sohbeti açılmaz
			_is_ver(p, String(a.get("is", "")))
			_esya_ver(p, String(a.get("esya", "")), tohum)
		"asker_canli": _asker(g, a, tohum)
		"is_yeri":
			var ist := Stage.station(g, String(a.get("is", "stir_pot")), g.global_position if g.is_inside_tree() else Vector3.ZERO, g.global_basis.z if g.is_inside_tree() else Vector3.BACK, {"seed": tohum})
			ist.transform = Transform3D.IDENTITY
		"kume": OvaYolu.kume(g, String(a.get("tur", "at")), Vector2.ZERO, 0.0, tohum % 997 + 1, gy)
		"cadir_oba":
			var e := float(a.get("en", 45.0)) * 0.5
			var d := float(a.get("derin", 40.0)) * 0.5
			IstOrdugahOba.build(g, PackedVector2Array([Vector2(-e, -d), Vector2(e, -d), Vector2(e, d), Vector2(-e, d)]), String(a.get("tur", "rumeli")), 1.0, lod, tohum % 997 + 1)
		"kopek":
			var kb := float(a.get("boy", 0.74))
			Kopek.kur(g, Vector3.ZERO, 0.0, kb, tohum)
			g.set_meta("kum_kutu", AABB(Vector3(-0.25, 0, -kb * 0.75), Vector3(0.5, kb * 1.1, kb * 1.5)))
		"kedi":
			var k := Kedi.yeni(0.26, KEDI_RENK.get(String(a.get("renk", "turuncu")), Color("d8843a")), bool(a.get("otur", true)))
			if k:
				g.add_child(k)


## Kadro modeliyle canlı kişi (bölümlerin de kullandığı yol: gderi_model metası add_child'dan önce)
static func kisi_yap(g: Node3D, model: String, tohum: int) -> Person:
	var p := Person.new({"n": tohum % 1000})
	if model != "":
		if not Esleme.var_mi(model):
			push_error("KUMREF model=%s" % model)
			print("KUMREF model=%s" % model)
		p.set_meta("gderi_model", model)
	p.name = "Kisi"
	g.add_child(p)
	return p


static func _is_ver(p: Person, is_: String) -> void:
	if is_ != "":
		p.set_activity(is_)


static func _esya_ver(p: Person, esya: String, tohum: int) -> void:
	var e: Array = ESYA.get(esya, [])
	if e.is_empty():
		return
	if String(e[0]) == "equip":
		p.equip(String(e[1]), Garrison.COATS[tohum % Garrison.COATS.size()])
	else:
		p.call(String(e[0]), String(e[1]))


## Rolün hazır modelleri: listede olup daha gelmemiş model atlanır, gelince kendiliğinden katılır
static func rol_modelleri(rol: Dictionary) -> Array:
	return (rol.get("model", []) as Array).filter(func(m: Variant) -> bool: return Esleme.var_mi(String(m)))


## Tüfekli er: silah ve bütün tutuşlar birliğin talim parçasından (scripts/kum/birlik_talim.gd). sakin değilse doldurup nişan alır, atar
static func _tufek_ver(p: Person, rol: Dictionary, tohum: int, sakin: bool) -> void:
	if not ResourceLoader.exists(TALIM):
		return
	var t: Node = load(TALIM).call("tak", p, String(rol["tufek"]), _tufek_ayari(rol, tohum))
	if not sakin and t != null:
		_tufek_dongu.call_deferred(t)


## Rolün "durus" listesi (birlik_talim POZ adları) askerlere karışık dağılır: sırada herkes aynı durmaz
static func _tufek_ayari(rol: Dictionary, tohum: int) -> Dictionary:
	var a := {"tohum": tohum, "sungu": bool(rol.get("sungu", false))}
	var dl: Array = rol.get("durus", [])
	if not dl.is_empty():
		a["bekleme"] = String(dl[absi(hash(tohum * 7919 + 13)) % dl.size()])
	return a


static func _tufek_dongu(t: Node) -> void:
	for ad: Array in [["tut", 0.0], ["hazir", 1.2], ["nisan", 1.6], ["ates", 1.4], ["doldur", 7.5]]:
		if not is_instance_valid(t) or not t.is_inside_tree():
			return
		if ad[0] == "ates":
			t.call("ates", "ates")
			load(EFEKT).call("namlu", t.get_tree().current_scene, t.call("agiz"), t.call("yon"), {"tava": t.call("tava")})
		else:
			t.call("yap", ad[0])
		var sn := float(ad[1]) if ad[0] != "tut" else randf_range(2.0, 6.0)
		await t.get_tree().create_timer(sn, false).timeout
	if is_instance_valid(t) and t.is_inside_tree():
		_tufek_dongu(t)


static func _asker(g: Node3D, a: Dictionary, tohum: int) -> void:
	var rol: Dictionary = Donem.hepsi("roller").get(String(a.get("rol", "")), {})
	if rol.is_empty():
		push_error("KUMREF rol=%s" % a.get("rol", ""))
		print("KUMREF rol=%s" % a.get("rol", ""))
	var ml := rol_modelleri(rol)
	var p := kisi_yap(g, String(ml[tohum % ml.size()]) if not ml.is_empty() else "", tohum)
	p.set_meta("no_talk", true)
	p.set_meta("taraf", String(rol.get("taraf", "")))
	var silah := String(rol.get("silah", ""))
	if silah != "":
		p.equip(silah, Garrison.COATS[(tohum + 2) % Garrison.COATS.size()])
	if String(rol.get("alet", "")) != "":
		p.give_tool(String(rol["alet"]))
	if String(rol.get("tufek", "")) != "":
		_tufek_ver(p, rol, tohum, bool(a.get("sakin", true)))
		return
	var sakin: bool = a.get("sakin", true)
	match String(rol.get("dongu", "")):
		"okcu":
			var o := Okcu.new()
			o.sakin = sakin
			p.add_child(o)
		"nobet":
			if sakin:
				var y := Yedek.new()
				y.wall = true
				y.group = {"phase": "idle", "t": 0.0, "dur": 1e12, "at": -100.0}      # tehlike yok: çökmez, mızrağını doğrultmaz; dik tutar, bakınır
				p.add_child(y)
			else:
				p.add_child(Mizrakci.new())
		"is":
			_is_ver(p, String(rol.get("is", "")))

extends RefCounted
## KUM VARLIKLARI — ATEŞ, IŞIK, SAVAŞ: kamp ateşi, kazan, meşale, yangın, duman, ışık; toplar ve mürettebatı; suda tekne.
## Kurulum: KumKatalog.kur(host, "ates", {"tur": "kazan"})  ·  "top_murettebat": iki topçu doldurur, atar (oyuncusuz döngü, YanTop)
## Ayarlar: tanim(). Tekne su düzeyinde yüzer (kayıtta "suda": true, KumSahne koyar).

const Mutfak := preload("res://scripts/level/mutfak.gd")
const YanTop := preload("res://scripts/combat/yan_top.gd")
const Canli := preload("res://scripts/kum/varlik_canli.gd")
const Donem := preload("res://scripts/kum/donem.gd")
const MUTFAK := preload("res://scripts/level/mutfak.gd")
## Tekne → [GModel, boy (m, en uzun), su kesimi m]
const TEKNE := {"kayik": ["kayik", 5.5, 0.28], "kadirga": ["kadirga", 38.0, 0.9], "karaka": ["karaka", 32.0, 1.6]}
## Top → [ağız yüksekliği, ağız uzaklığı, menzil m]
const TOP := {"kucuk": [0.7, 1.36, 60.0], "buyuk": [0.72, 2.7, 110.0], "sahra12": [1.055, 1.18, 400.0]}
## Tekerlekli sahra topunun modeli (parçaları adlı: Govde, TekerSol, TekerSag, Namlu; ağız +Z, gerçek ölçü)
const SAHRA := "esya_fr_top_12lik"


static func tanim() -> Array:
	var K := KumKatalog
	var o := {"modul": "varlik_ates", "lod": [0], "olcek_kilit": true, "canli": true, "yerlesme": {"zemine_otur": false}}
	var ates := o.duplicate(true)
	ates["ayarlar"] = {"tur": K._sec(["kamp", "kazan"], "kamp"), "boyut": K._sayi(0.6, 1.8, 0.1, 1.0)}
	var mesale := o.duplicate(true)
	mesale["ayarlar"] = {"boy": K._sayi(1.6, 3.2, 0.1, 2.2)}
	var yangin := o.duplicate(true)
	yangin["ayarlar"] = {"boyut": K._sayi(0.5, 3.0, 0.25, 1.0)}
	var duman := o.duplicate(true)
	duman["ayarlar"] = {"tur": K._sec(["ince", "kalin"], "ince"), "boyut": K._sayi(0.5, 3.0, 0.25, 1.0)}
	var isik := o.duplicate(true)
	isik["ayarlar"] = {"renk": K._sec(["sicak", "soguk"], "sicak"), "guc": K._sayi(0.5, 6.0, 0.5, 2.0), "yukseklik": K._sayi(0.5, 8.0, 0.5, 2.5)}
	isik["not"] = "Görünmez ışık kaynağı: pencere, kapı ağzı, dolunay parlaması için."
	var tekip := o.duplicate(true)
	tekip["ayarlar"] = {"top": K._sec(TOP.keys(), "kucuk"), "rol": K._liste(Donem.hepsi("roller").keys(), "osm_topcu", "roller"), "ates": K._sec([true, false], true),
		"hedef": K._ref("nokta"), "menzil": K._sayi(30.0, 200.0, 10.0, 80.0)}
	tekip["not"] = "Mürettebat doldurur, geri çekilir, atar. hedef boşsa önündeki menzil uzaklığına atar."
	var tekne := o.duplicate(true)
	tekne["canli"] = false
	tekne["suda"] = true
	tekne["ayarlar"] = {"tur": K._sec(TEKNE.keys(), "kayik")}
	tekne["not"] = "Su düzeyinde yüzer: zemini kıyı olan sahnede suya koy."
	var odun := {"modul": "varlik_ates", "lod": [0], "ayarlar": {"tur": K._sec(["kucak", "istif"], "kucak")}, "not": "Kucak: elde taşınır (senaryoda al / birak). İstif: ocak yanına."}
	return [
		K._r("ates", "Ateş / kazan", "Fire / cauldron", "ates", "", Vector2(1.6, 1.6), "taş halka silindiri", ates),
		K._r("mesale", "Meşale direği", "Torch post", "ates", "", Vector2(0.4, 0.4), "direk", mesale),
		K._r("yangin", "Yangın", "Blaze", "ates", "", Vector2(2.0, 2.0), "yok", yangin),
		K._r("duman", "Duman", "Smoke", "ates", "", Vector2(1.5, 1.5), "yok", duman),
		K._r("isik", "Işık", "Light", "ates", "", Vector2(0.5, 0.5), "yok", isik),
		K._r("top_murettebat", "Top ve mürettebatı", "Cannon and crew", "savas", "", Vector2(5.0, 6.0), "kundak kutusu", tekip),
		K._r("odun", "Odun", "Firewood", "esya", "", Vector2(0.6, 0.6), "odun kutusu", odun),
		K._r("tekne", "Kayık / gemi", "Boat / ship", "su", "", Vector2(3.0, 6.0), "GModel dışbükey gövde", tekne),
	]


static func arazi(kimlik: String, _a: Dictionary, _boy: float) -> Dictionary:
	if kimlik == "top_murettebat":
		return {"duz": [{"c": Vector2(0, -0.5), "yari": Vector2(3.0, 4.0), "pay": 3.0}]}
	return {}


static func kur(g: Node3D, kimlik: String, a: Dictionary, tohum: int, lod: int) -> void:
	var b := float(a.get("boyut", 1.0))
	match kimlik:
		"ates":
			if String(a.get("tur", "kamp")) == "kazan":
				_kazan(g, b)
				g.set_meta("kum_kutu", AABB(Vector3(-0.75, 0, -0.75) * b, Vector3(1.5, 1.2, 1.5) * b))
			else:
				Night.campfire(g, Vector3.ZERO, b)
				Vfx.smoke_wisp(g, Vector3(0, 0.9 * b, 0), 3.0 * b)
				g.set_meta("kum_kutu", AABB(Vector3(-0.8, 0, -0.8) * b, Vector3(1.6, 1.7, 1.6) * b))
		"mesale":
			Night.torch(g, Vector3.ZERO, float(a.get("boy", 2.2)))
			g.set_meta("kum_kutu", AABB(Vector3(-0.25, 0, -0.25), Vector3(0.5, float(a.get("boy", 2.2)) + 0.4, 0.5)))
		"yangin":
			Vfx.fire(g, Vector3.ZERO, b, Vector3(0.4, 0, 0.1))
			g.set_meta("kum_kutu", AABB(Vector3(-0.8, 0, -0.8) * b, Vector3(1.6, 2.2, 1.6) * b))
		"duman":
			if String(a.get("tur", "ince")) == "ince":
				Vfx.smoke_wisp(g, Vector3.ZERO, 3.0 * b)
			else:
				Vfx.smolder(g, Vector3.ZERO, b, true, true)
			g.set_meta("kum_kutu", AABB(Vector3(-0.6, 0, -0.6) * b, Vector3(1.2, 2.5, 1.2) * b))
		"isik":
			var l := OmniLight3D.new()
			l.position.y = float(a.get("yukseklik", 2.5))
			l.light_color = Color("ffb060") if String(a.get("renk", "sicak")) == "sicak" else Color("a8c0ff")
			l.light_energy = float(a.get("guc", 2.0))
			l.omni_range = 4.0 + 3.0 * float(a.get("guc", 2.0))
			g.add_child(l)
			g.set_meta("kum_kutu", AABB(Vector3(-0.25, l.position.y - 0.25, -0.25), Vector3.ONE * 0.5))
		"odun":
			var ob := Vector3(0.46, 0.34, 0.5) if String(a.get("tur", "kucak")) == "kucak" else Vector3(1.9, 0.9, 0.7)
			MUTFAK.odun_istifi(g, ob, tohum % 97 + 1)
			if ob.x > 1.0:
				MUTFAK.kati(g, ob, Vector3(0, ob.y * 0.5, 0))
		"top_murettebat": _top_ekibi(g, a, tohum)
		"tekne":
			var t: Array = TEKNE.get(String(a.get("tur", "kayik")), TEKNE["kayik"])
			var ab := GModel.kutu(String(t[0]))
			GModel.koy(g, String(t[0]), Vector3.ZERO, 0.0, {"uyum": "olcek", "olcek": float(t[1]) / maxf(maxf(ab.size.x, ab.size.z), 0.01), "gomme": float(t[2]), "kabuk": false}, lod)


## Ocakta pişen kazan: aşçı sahnelerinin ortak parçası (Mutfak.kazan: sacayağı, içi dolu çorba, dibini yalayan alçak alev) + taş halka, ışık, gövde
static func _kazan(g: Node3D, b: float) -> void:
	if Mutfak.kazan(g, Vector3.ZERO, 0.95 * b, 0.0, {"ayak": 0.34 * b}) == null:
		Night.campfire(g, Vector3.ZERO, b)
		GModel.koy(g, "kazan", Vector3(0, 0.42 * b, 0), 0.0, {"uyum": "boy", "boy": 0.8 * b, "gomme": 0.0})
		return
	Mutfak.ocak_taslari(g, 0.66 * b, 10, 1)
	Mutfak.kati(g, Vector3(1.0, 1.04, 1.0) * b, Vector3(0, 0.52 * b, 0)).set_meta("no_climb", true)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 0.35 * b, 0)      # alevin içinde: çevreyi alttan aydınlatır
	l.light_color = Color("ff9a40")
	l.light_energy = 1.8 * b
	l.omni_range = 7.0 * b
	l.set_meta("base", l.light_energy)
	g.add_child(l)
	Vfx.steam(g, Vector3(0, 1.1 * b, 0), true)


## Kundak ve namlu (yerel −Z ağız; bütün oyunun küçük topuyla aynı düğüm düzeni: Pivot, Muzzle). Döner: [kök, pivot]
static func top_yap(g: Node3D, tur := "kucuk") -> Array:
	var t := Node3D.new()
	t.name = "top"
	g.add_child(t)
	var pv := Node3D.new()
	pv.name = "Pivot"
	pv.position = Vector3(0, float((TOP[tur] as Array)[0]), 0.2 if tur == "kucuk" else 0.0)
	t.add_child(pv)
	var mz := Node3D.new()
	mz.name = "Muzzle"
	mz.position = Vector3(0, 0, -float((TOP[tur] as Array)[1]))
	pv.add_child(mz)
	if tur == "sahra12":
		var m := EsyaModel._sahne(SAHRA).instantiate() as Node3D
		m.name = "GModel"
		m.rotation.y = PI
		t.add_child(m)
		EsyaModel._malzeme(m, SAHRA)
		var nl := m.find_child("Namlu", true, false) as Node3D
		if nl:                       # namlu Pivot'a geçer: nişanda kalkar, geri tepmede kayar
			var xf := m.transform * nl.transform
			pv.position = xf.origin
			nl.get_parent().remove_child(nl)
			nl.owner = null
			pv.add_child(nl)
			nl.transform = Transform3D(xf.basis, Vector3.ZERO)
		KumKatalog._kutu(g, Vector3(1.9, 1.35, 1.6), Vector3(0, 0.68, 0))
		KumKatalog._kutu(g, Vector3(0.5, 0.6, 1.7), Vector3(0, 0.3, 1.5))
	elif tur == "kucuk":
		# EsyaModel modeli eski parçaların kutusuna oturtur: ölçü kutuları verilir, model gelince kalkar
		var olcu := [_olcu(t, AABB(Vector3(-0.55, 0, -0.7), Vector3(1.1, 0.6, 1.8))), _olcu(pv, AABB(Vector3(-0.25, -0.25, -1.34), Vector3(0.5, 0.5, 1.84)))]
		EsyaModel.top_kucuk(t, pv)
		for m: Node in olcu:
			if is_instance_valid(m) and m.get_parent() != null:
				m.get_parent().remove_child(m)
				m.queue_free()
		KumKatalog._kutu(g, Vector3(1.1, 0.95, 2.6), Vector3(0, 0.48, -0.2))
	else:
		var d := Dressing.new()
		d.esya_c("esya_bombard_namlu", Vector3(0, 0.62, -0.2), Vector3(1.55, 1.55, 5.4), Basis(Vector3.UP, PI), {"duz": true})
		d.esya_c("esya_bombard_kizak", Vector3(0, 0.02, 0.2), Vector3(5.6, 1.3, 2.3), Basis(Vector3.UP, -PI * 0.5), {"duz": true})
		d.build(t)
		KumKatalog._kutu(g, Vector3(2.0, 1.4, 5.6), Vector3(0, 0.7, 0))
	return [t, pv]


static func _olcu(n: Node3D, ab: AABB) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = ab.size
	m.mesh = b
	m.position = ab.get_center()
	n.add_child(m)
	return m


static func _top_ekibi(g: Node3D, a: Dictionary, tohum: int) -> void:
	var tur := String(a.get("top", "kucuk"))
	var t := top_yap(g, tur)
	# YanTop namlunun +Z'sini ağız sayar; bu topun ağzı −Z
	var nm := Node3D.new()
	nm.name = "Agiz"
	nm.rotation.y = PI
	(t[1] as Node3D).add_child(nm)
	var rol: Dictionary = Donem.hepsi("roller").get(String(a.get("rol", "")), {})
	var ml := Canli.rol_modelleri(rol)
	var adam: Array = []
	for i in 2:
		var kap := Node3D.new()
		kap.name = "Topcu%d" % i
		g.add_child(kap)
		var p := Canli.kisi_yap(kap, String(ml[(tohum + i) % ml.size()]) if not ml.is_empty() else "", tohum + i * 17)
		p.set_meta("no_talk", true)
		p.position = Vector3(1.4 if i == 0 else -1.3, 0, -0.6 if i == 0 else 1.5)
		p.rotation.y = -PI * 0.5 if i == 0 else PI * 0.5
		adam.append(p)
	g.set_meta("top_kurulum", {"kok": t[0], "namlu": nm, "adam": adam, "agiz": float((TOP[tur] as Array)[1]), "menzil": float(a.get("menzil", 80.0)), "ates": bool(a.get("ates", true)),
		"atis_is": String(rol.get("atis_is", "crouch"))})      # dönem rolü: 1815 topçusu çömelmez, kenarda ayakta durur


## KumSahne yerleştirme bitince çağırır (dünya yerleri belli olunca): atış döngüsü başlar. hedef: Callable → Vector3 ya da boş
static func top_baslat(g: Node3D, hedef: Callable, zemin: Callable) -> Node:
	var k: Dictionary = g.get_meta("top_kurulum", {})
	if k.is_empty() or not bool(k["ates"]):
		return null
	var nm: Node3D = k["namlu"]
	var rng := RandomNumberGenerator.new()
	var h := hedef
	if not h.is_valid():
		h = func() -> Vector3:
			var y := nm.global_position + nm.global_basis.z * float(k["menzil"]) * rng.randf_range(0.85, 1.15) + nm.global_basis.x * rng.randf_range(-6.0, 6.0)
			y.y = float(zemin.call(y.x, y.z)) if zemin.is_valid() else 0.0
			return y
	var o := {"agiz": float(k["agiz"]), "hedef": h, "bekle": Vector2(7.0, 13.0), "atis_is": k["atis_is"], "cekil_sn": 1.5}
	if zemin.is_valid():
		o["zemin"] = zemin
	return YanTop.tak(k["kok"], nm, k["adam"], o)

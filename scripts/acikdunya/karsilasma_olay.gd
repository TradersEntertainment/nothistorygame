extends RefCounted
## YOL KARŞILAŞMALARININ OLAYLARI (karsilasma.gd kullanır): tablo, kişilerin kurulması, olayın adımları, istem ve etkileşim.
## Sözler yalnız sesi hazır repliklerden; sessiz olay el hareketi, eşya ve ortam sesiyle anlatılır. Fetihten sonra şaka yok.
## Yeni olay: TABLO'ya satır + kur() dalı + tik() dalı (gerekirse istem/etkilesim). Yerel +Z yola (gelen oyuncuya) bakar.

const MU := preload("res://scripts/level/mutfak.gd")

## r: boş ve düz olması gereken yarıçap · yol: yürüyenlerin en kısa yolu (m) · gece false: yalnız gündüz · tur: aynı tür art arda gelmez
const TABLO := {
	"keci": {"tur": "hayvan", "yer": ["BYZ", "GAL", "CAMP"], "donem": ["pre", "siege"], "r": 4.6, "gece": false},
	"araba": {"tur": "yardim", "yer": ["BYZ", "GAL", "CAMP"], "donem": ["pre", "siege", "conq"], "r": 2.8, "model": ["el_arabasi"], "esya": ["esya_barut_torbasi", "esya_tas"]},
	"satici": {"tur": "soz", "yer": ["BYZ", "GAL", "CAMP"], "donem": ["siege"], "r": 1.9, "gece": false, "model": ["kazan"], "esya": ["esya_sepet", "esya/el/esya_testi", "esya_toprak_comlek", "esya_fici"]},
	"devriye": {"tur": "yuruyen", "yer": ["BYZ", "CAMP"], "donem": ["siege", "conq"], "r": 1.5, "yol": 24.0},
	"top": {"tur": "top", "yer": ["BYZ", "CAMP"], "donem": ["siege"], "r": 1.8, "esya": ["esya/el/esya_testi"]},
	"cocuk": {"tur": "cocuk", "yer": ["BYZ"], "donem": ["siege"], "r": 2.2, "gece": false},
	"balikci": {"tur": "soz", "yer": ["BYZ"], "donem": ["siege"], "r": 1.3, "gece": false},
	"dervis": {"tur": "soz", "yer": ["CAMP"], "donem": ["siege"], "r": 1.4},
	"kedi": {"tur": "cocuk", "yer": ["BYZ"], "donem": ["siege"], "r": 1.4, "gece": false},
	"hamal": {"tur": "yardim", "yer": ["BYZ", "GAL"], "donem": ["siege"], "r": 1.8, "esya": ["esya_sepet", "esya/el/esya_elma"]},
	"hattat": {"tur": "yan", "yer": ["CAMP"], "donem": ["siege"], "r": 2.0, "gece": false, "tolga": true, "model": ["edirne_yazi_masasi"]},
	# Tellalın tek sözü 31o'nun (30 Mayıs) fermanı: 39o'da (29 Mayıs akşamı) bir gün erken duyuluyordu
	"tellal": {"tur": "yuruyen", "yer": ["BYZ"], "donem": ["conq"], "bolum": ["31o"], "r": 1.6, "yol": 16.0, "gece": false},
	"ulak": {"tur": "yuruyen", "yer": ["CAMP"], "donem": ["siege"], "r": 2.0, "yol": 32.0, "gece": false},
}
## Olayın kişilerinin giydiği gövdeler [Osmanlı, Bizans]: önden okunur (karsilasma.gd _onden)
const KADRO := {
	"keci": [["osm_sarikli_sivil"], ["biz_erkek3"]], "araba": [["osmanli_isci"], ["hamal2"]], "satici": [["asker_yeniceri_mavi"], ["balikci", "biz_erkek3"]],
	"devriye": [["asker_yeniceri_mavi"], ["biz_mizrakci2", "biz_muhafiz2"]], "cocuk": [[], ["biz_cocuk", "biz_kadin3"]], "balikci": [[], ["balikci"]],
	"dervis": [["dervis"], []], "kedi": [[], ["biz_cocuk"]], "hamal": [[], ["hamal2"]], "hattat": [["osm_ulema"], []],
	"tellal": [["osm_sarikli_sivil", "osmanli_isci"], []], "ulak": [["asker_yeniceri_kirmizi"], []],
}
const AKCE := {"keci": 3, "araba": 4, "hamal": 2, "top": 2}


class Olay extends RefCounted:
	var ad := ""
	var kok: Node3D
	var pl: Player
	var c := {}                  # bağlam: bolum, donem, yer, gece, tolga, fes
	var r := 2.0
	var hat := PackedVector3Array()
	var adim: Array = []         # kurulum adımları (kareye yayılır)
	var kare := 0
	var hazir := false
	var zorla := false           # cagir ile kuruldu: görünürken de belirir
	var bekler := 0.0            # hazır olduğu hâlde oyuncu baktığı için beklediği süre
	var fark := false            # oyuncu gördü
	var yakin := false           # oyuncu bir kez yaklaştı
	var yuru := 0.0              # olay dururken oyuncunun yürüdüğü süre
	var bitti := false
	var faz := ""
	var ft := 0.0                # bu fazda geçen süre
	var t := 0.0
	var yt := 0.0
	var ek: Array = []           # kökün dışındaki düğümler
	var govde: Array = []        # canlılar (uzaklık ve görünürlük bunlardan ölçülür)
	var sozler: Array = []
	var dendi: Array = []        # söylenenler (deneme okur)
	var v := {}

	func gec(f: String) -> void:
		faz = f
		ft = 0.0

	func uzak(n: Node3D) -> float:
		return n.global_position.distance_to(pl.global_position)

	## Kurucu işlevler bu nesneyi tutuyor: döngü kalmasın
	func birak() -> void:
		adim.clear()
		sozler.clear()
		ek.clear()
		govde.clear()
		v.clear()


static func uygun(ad: String, c: Dictionary, agac: SceneTree) -> bool:
	var t: Dictionary = TABLO[ad]
	if not c["yer"] in (t["yer"] as Array) or not c["donem"] in (t["donem"] as Array) or (bool(c["gece"]) and not bool(t.get("gece", true))):
		return false
	if t.has("bolum") and not c["bolum"] in (t["bolum"] as Array):
		return false
	if bool(t.get("tolga", false)) and not bool(c["tolga"]):
		return false
	if ad == "hattat":      # sahnenin kendi hattatı varsa ikincisi olmaz; ders bitmişse de
		return not GameState.flags.get("calligraphy", false) and not agac.get_nodes_in_group("interact_govde").any(func(n: Node) -> bool: return n.get_meta("interact_id", "") == "npc:calligrapher")
	return true


# ---------------------------------------------------------------- kişiler

const TIP := {
	"osm_esnaf": {"rol": "VENDO", "p": {"coat": "7a5a34", "pants": "4a3a2a", "hat": "turban", "mustache": true, "beard": true, "skin": "c89070"}},
	"osm_isci": {"rol": "WORKER", "p": {"coat": "6a5a44", "pants": "4a4034", "hat": "turban", "mustache": true, "skin": "c48a66"}},
	"osm_dervis": {"rol": "DERV", "p": {"coat": "7a6a50", "pants": "4a4038", "robe": "7a6a50", "hat": "turban", "beard": true, "hair": "9a948a", "skin": "d0a07a"}},
	"osm_ulema": {"rol": "", "p": {"coat": "3a4a6a", "pants": "2a2a30", "robe": "3a4a6a", "hat": "turban", "beard": true, "hair": "5a5a5a"}},
	"biz_sivil": {"rol": "TOWNB", "p": {"coat": "7a4a34", "pants": "4a3a2c", "mustache": true, "hair": "3a2a1e"}},
	"biz_balikci": {"rol": "FISHER", "p": {"coat": "56687a", "pants": "4a4238", "beard": true, "hair": "6a625a"}},
	"hamal": {"rol": "PORTER", "p": {"coat": "8a7458", "pants": "5a4a38", "mustache": true, "hair": "2a211a"}},
	"kadin": {"rol": "WOMB", "tip": "biz_sivil", "p": {"coat": "7a4648", "pants": "4a3a30", "skirt": true, "hat": "scarf", "scarf": "e0d6c0"}},
	"biz_cocuk": {"rol": "CHILDB", "boy": 0.62, "p": {"coat": "6a7a4a", "pants": "5a4636", "child": true, "hair": "5a3c22"}},
	"biz_asker": {"rol": "BYZSOL", "sil": "spear", "p": {"coat": "6a2f2a", "pants": "3a2a22", "hat": "helm", "beard": true}},
	"yeniceri": {"rol": "JAN", "asker": "bork", "sil": "spear", "renk": "2f5fa8"},
	"azap": {"rol": "AZAP", "asker": "azap", "sil": "", "renk": "7a4a30"},
	"tellal": {"rol": "", "tip": "osm_esnaf", "spk": "SPK_HERALD", "p": {"coat": "b3262d", "pants": "e8e0d0", "hat": "turban", "beard": true, "mustache": true, "skin": "d9a07a"}},
	"ulak": {"rol": "OSMSOL", "tip": "osm_asker", "p": {"coat": "3a5a8a", "pants": "3a2c22", "hat": "bork", "mustache": true, "skin": "c89070"}},
}

static func _kisi(tur: String, n := 0, renk := "") -> Node3D:
	var t: Dictionary = TIP[tur]
	var k: Node3D
	if t.has("asker"):
		k = Soldier.new(Color(renk if renk != "" else String(t["renk"])), "stand", t["asker"])
	else:
		var p: Dictionary = (t["p"] as Dictionary).duplicate()
		for a in ["coat", "pants", "robe", "hair", "skin", "scarf"]:
			if p.has(a):
				p[a] = Color(String(p[a]))
		if renk != "":
			p["coat"] = Color(renk)
			if p.has("robe"):
				p["robe"] = Color(renk)
		p["n"] = 7300 + n
		k = Person.new(p)
		k.set_meta("gderi_tip", t.get("tip", tur))
	k.set_meta("no_chat", true)
	k.set_meta("karsilasma", true)
	if t.has("spk"):
		k.set_meta("spk", t["spk"])
	elif String(t["rol"]) != "":
		k.set_meta("street_role", t["rol"])
	k.scale = Vector3.ONE * float(t.get("boy", 1.0))
	return k


## Kişiyi kökün yerel (x, z) noktasına, zemine koyar; aci derece (0: yola bakar)
static func _koy(m: Node3D, o: Olay, tur: String, x: float, z: float, aci := 0.0, n := 0, renk := "") -> Node3D:
	var k := _kisi(tur, n, renk)
	# Yeri ve yönü ağaca girmeden önce: Soldier ilk karede 0'dan geldiği yöne dönüyordu
	k.rotation.y = o.kok.rotation.y + deg_to_rad(aci)
	m.ekle(o, k, o.kok.to_global(Vector3(x, m.yerel_y(o.kok, x, z), z)))
	if TIP[tur].get("sil", "") != "":
		k.equip(TIP[tur]["sil"])
	o.govde.append(k)
	return k


static func _alan(o: Olay, ust: Node3D, ad: String, boy: Vector3, yer: Vector3) -> StaticBody3D:
	var b := Props.interactable(ust, m_kimlik(ad), boy, yer)
	if ad in ["keci", "araba", "topla", "testi"]:      # yardım: söz sürerken de E işin
		Props.is_yap(b)
	elif ad in ["cocuk", "dervish"]:      # leblebi vermek iş, konuşmak söz; avuç sınırlı
		Props.is_yap(b, Props.sinirli_is(_kutudaki(o), func() -> bool: return _verir(o, ad)))
	o.v["alan_" + ad] = b
	return b


static func m_kimlik(ad: String) -> String:
	return ad + ":krs"


static func _alan_sil(o: Olay, ad: String) -> void:
	var b = o.v.get("alan_" + ad)
	if is_instance_valid(b):
		(b as Node).queue_free()
	o.v.erase("alan_" + ad)


## Bir adım yürür (zemine basar); varınca true. Person yönünü kendi çevirir, öbürleri burada
static func _yuru(m: Node3D, k: Node3D, hedef: Vector3, hiz: float, dt: float, dur := 0.2) -> bool:
	var to := Vector3(hedef.x - k.global_position.x, 0, hedef.z - k.global_position.z)
	var l := to.length()
	if l < dur:
		return true
	var p := k.global_position + to / l * minf(l, hiz * dt)
	p.y = lerpf(k.global_position.y, m.zemin(p), clampf(dt * 9.0, 0.0, 1.0))
	k.global_position = p
	if not k is Person:
		_don(k, hedef, dt)
	return false


## Yerel açıyla döner: global_rotation yazmak ölçeği (çocuk 0,62) siler
static func _don(k: Node3D, p: Vector3, dt: float) -> void:
	var to := p - k.global_position
	if Vector2(to.x, to.z).length() > 0.05:
		var ust := (k.get_parent() as Node3D).global_rotation.y
		k.rotation.y = lerp_angle(k.rotation.y, atan2(to.x, to.z) - ust, clampf(dt * 6.5, 0.0, 1.0))


## Kırık çizgide s metre sonraki nokta
static func hatta(h: PackedVector3Array, s: float) -> Vector3:
	for i in range(1, h.size()):
		var l := h[i - 1].distance_to(h[i])
		if s <= l:
			return h[i - 1].lerp(h[i], s / maxf(l, 0.001))
		s -= l
	return h[h.size() - 1]


static func hat_boyu(h: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, h.size()):
		l += h[i - 1].distance_to(h[i])
	return l


static func _jest(k: Node3D, ne: String) -> void:
	if is_instance_valid(k) and k.has_method("emote"):
		k.emote(ne)


static func _osm(o: Olay) -> bool:
	return o.c["yer"] == "CAMP" or o.c["donem"] == "pre"


# ---------------------------------------------------------------- kurulum: adım adım (her adım en çok bir gövde)

static func kur(ad: String, m: Node3D, o: Olay) -> Array:
	var osm := _osm(o)
	var v := o.v
	match ad:
		"keci":
			o.faz = "kos"
			return [func(): _keci_kur(m, o),
				func(): v["sahip"] = _koy(m, o, "osm_esnaf" if osm else "biz_sivil", 0.6, -3.4, 0.0, 1)]
		"araba":
			o.faz = "batik"
			return [func(): _araba_kur(m, o), func():
				v["sahip"] = _koy(m, o, "osm_isci" if osm else "hamal", ARABA_ADAM, 0.0, -90.0, 2, "6b5a3c")
				Stage.grip_hold(v["sahip"], v["araba"], ARABA_KOL, -1.0, ARABA_EGIL, {"eksen": Vector3(0.86, -0.5, 0), "r": 0.034})]
		"satici":
			o.faz = "kavga"
			if o.c["yer"] == "CAMP":
				return [func(): v["a"] = _koy(m, o, "azap", -0.95, 0.0, 90.0), func(): v["b"] = _koy(m, o, "yeniceri", 0.95, 0.0, -90.0),
					func(): _kazan_kur(m, o)]
			var gal: bool = o.c["yer"] == "GAL"
			return [func():
				v["a"] = _koy(m, o, "biz_sivil" if gal else "biz_balikci", -0.85, 0.0, 90.0, 3, "5a3a4a" if gal else "")
				if not gal:
					(v["a"] as Node3D).carry("basket")
					_balik_yigini((v["a"] as Node3D).get("_carried"), Vector3(0, 0.07, 0), 0.18, 3)
				_kose(m, o, -1.35, -0.75, 2 if gal else 0), func():
				v["b"] = _koy(m, o, "biz_sivil", 0.85, 0.0, -90.0, 4, "4a5a6a")
				_kose(m, o, 1.35, -0.7, 1)
				if gal:
					o.v["b"].set_meta("street_role", "GAL")
					o.v["a"].set_meta("street_role", "GAL")]
		"devriye":
			o.faz = "yuru"
			var tip := "yeniceri" if o.c["yer"] == "CAMP" or o.c["donem"] == "conq" else "biz_asker"
			v["boy"] = hat_boyu(o.hat)
			v["s"] = 0.0
			v["yon"] = 1.0
			v["er"] = []
			var l: Array = []
			for i in 3:
				l.append(func():
					var k := _kisi(tip, 10 + i, "" if tip == "yeniceri" else ["6a2f2a", "5a3a2c", "6a4a30"][i])
					o.govde.append(k)
					m.ekle(o, k, _er_yeri(o, i))
					if o.c["gece"] and i == 0:
						if k is Soldier:
							_mesale(k)      # Soldier'da fener dalı yok: yeniçerinin eli boş kalıyordu
						else:
							k.equip("fanari")
					else:
						k.equip("spear_shield" if tip == "biz_asker" and i == 0 else "spear")
					(v["er"] as Array).append(k))
			return l
		"top":
			o.faz = "bekle"
			if osm:
				return [func(): v["a"] = _koy(m, o, "azap", -0.5, 0.0, 30.0), func(): v["b"] = _koy(m, o, "osm_isci", 0.6, -0.1, -40.0, 5)]
			return [func(): v["a"] = _koy(m, o, "biz_sivil", 0.0, -0.45, 0.0, 6, "8a6a3c"), func(): _testi_kur(m, o)]
		"cocuk":
			o.faz = "agla"
			return [func():
				v["c"] = _koy(m, o, "biz_cocuk", 0.0, 0.2, 0.0, 7)
				(v["c"] as Node3D).set_activity("sit_ground")
				_alan(o, o.kok, "cocuk", Vector3(1.1, 1.5, 1.1), o.kok.to_local((v["c"] as Node3D).global_position) + Vector3(0, 0.75, 0)),
				func(): v["ana"] = _koy(m, o, "kadin", 1.7, -1.3, -30.0, 8)]
		"balikci":
			o.faz = "sat"
			return [func():
				v["a"] = _koy(m, o, "biz_balikci", 0.0, 0.0, 0.0, 9)
				(v["a"] as Node3D).carry("basket")
				_balik_yigini((v["a"] as Node3D).get("_carried"), Vector3(0, 0.07, 0), 0.18, 5)
				_alan(o, o.kok, "fishmonger", Vector3(1.2, 1.9, 1.2), o.kok.to_local((v["a"] as Node3D).global_position) + Vector3(0, 0.95, 0))]
		"dervis":
			o.faz = "otur"
			return [func():
				v["a"] = _koy(m, o, "osm_dervis", 0.0, 0.0, 0.0, 11)
				(v["a"] as Node3D).set_activity("sit_ground")
				_alan(o, o.kok, "dervish", Vector3(1.2, 1.5, 1.2), o.kok.to_local((v["a"] as Node3D).global_position) + Vector3(0, 0.75, 0)),
				func(): if o.c["gece"]: Night.campfire(o.kok, Vector3(0.98, m.yerel_y(o.kok, 0.98, 0.5), 0.5), 0.5)]      # gece karanlıkta oturmaz
		"kedi":
			o.faz = "ara"
			return [func(): v["c"] = _koy(m, o, "biz_cocuk", 0.0, 0.0, 0.0, 12, "8a5a3a"), func(): _kedi_kur(m, o)]
		"hamal":
			o.faz = "dokuldu"
			return [func():
				v["a"] = _koy(m, o, "hamal", 0.0, -0.75, 0.0, 13)
				_jest(v["a"], "facepalm"), func(): _sepet_kur(m, o)]
		"hattat":
			o.faz = "yaz"
			return [func(): _hattat_kur(m, o), func():
				v["a"] = _koy(m, o, "osm_ulema", 0.0, 0.0, 0.0, 14)
				(v["a"] as Node3D).set_activity("write")
				Props.interactable(o.kok, "npc:calligrapher", Vector3(1.2, 2.0, 1.4), o.kok.to_local((v["a"] as Node3D).global_position) + Vector3(0, 1.0, 0.3))]
		"tellal":
			o.faz = "yuru"
			v["boy"] = hat_boyu(o.hat)
			v["s"] = 0.0
			v["yon"] = 1.0
			v["er"] = []
			return [func():
				var k := _kisi("tellal", 15)
				m.ekle(o, k, o.hat[0])
				(v["er"] as Array).append(k)
				o.govde.append(k), func():
				var k := _kisi("osm_isci", 16, "8a2b22")
				m.ekle(o, k, _er_yeri(o, 1))
				DrumBeat.attach(k)
				(v["er"] as Array).append(k)
				o.govde.append(k)]
		"ulak":
			o.faz = "yuru"
			v["boy"] = hat_boyu(o.hat)
			v["s"] = 0.0
			v["yon"] = 1.0
			return [func():
				var h := Horse.new(Color("6a4a30"), Color("3a4a6a"))
				m.ekle(o, h, o.hat[0])
				h.global_rotation.y = atan2(o.hat[1].x - o.hat[0].x, o.hat[1].z - o.hat[0].z)
				v["at"] = h
				o.govde.append(h), func(): (v["at"] as Horse).mount(_kisi("ulak", 17) as Person)]
	return []


static func _keci_kur(m: Node3D, o: Olay) -> void:
	var g := Goat.new()
	var p := o.kok.global_position
	g.bounds = Rect2(p.x - o.r, p.z - o.r, o.r * 2.0, o.r * 2.0)
	g.zemin = func(x: float, z: float) -> float: return m.zemin(Vector3(x, p.y + 0.3, z))
	g.chase = o.pl
	m.ekle(o, g, p + Vector3(1.2, 0, 0.6))
	o.v["keci"] = g
	o.govde.append(g)
	_alan(o, g, "keci", Vector3(1.0, 1.1, 1.3), Vector3(0, 0.5, 0))


const ARABA_ADAM := 0.96        # sahibinin arabaya uzaklığı (kolların arasında, ucunda durur)
const ARABA_ACI := 25.0         # kollar kalkıkken kasanın eğimi: 19 derecede uçlar 65 cm'de kalıyor, el kola yetişmiyordu
const ARABA_EGIL := 0.28        # iterken öne eğilmesi (radyan)
const ARABA_KOL: Array = [Vector3(0.82, 0.335, -0.265), Vector3(0.82, 0.335, 0.265)]      # modelin kol sapı (arabanın yereli)

## Kasa eğilince dingil de iner: tekerleğin zeminde kalması için gereken yükseklik (dingil x -0,31, yarıçap 0,365)
static func _teker_y(aci: float) -> float:
	var a := deg_to_rad(aci)
	return 0.31 * sin(a) + 0.365 * (1.0 - cos(a))


## El arabası: bir tekerleği çukurda, önünde taş; sahibi kollarından tutmuş itiyor. Çuvalların biri yere düşmüş
static func _araba_kur(m: Node3D, o: Olay) -> void:
	var a := Node3D.new()
	a.name = "Araba"
	o.kok.add_child(a)
	a.position = Vector3(0, m.yerel_y(o.kok, -0.3, 0) + _teker_y(ARABA_ACI) - 0.05, 0)      # yola bakan tekerlek 10 cm çukurda, öteki yerde
	a.rotation_degrees = Vector3(6.0, 0, ARABA_ACI)
	o.v["araba"] = a
	o.v["ay"] = a.position.y
	GModel.koy(a, "el_arabasi", Vector3.ZERO, 0.0, {"uyum": "boy", "boy": 1.1, "gomme": 0.0, "kat": "ahsap", "doygunluk": 0.5, "ton": Color(0.9, 0.84, 0.76)})
	MU.kati(a, Vector3(1.25, 0.95, 1.05), Vector3(-0.32, 0.55, 0))
	MU.esya(o.kok, "esya_barut_torbasi", Vector3(-0.15, m.yerel_y(o.kok, -0.15, 1.12) - 0.02, 1.12), Vector3(0.52, 0.4, 0.44), 35.0, {"doygunluk": 0.45, "ton": Color(0.95, 0.88, 0.74)})
	o.v["tas"] = MU.esya(o.kok, "esya_tas", Vector3(-0.86, m.yerel_y(o.kok, -0.86, 0.5) - 0.05, 0.5), Vector3(0.26, 0.2, 0.24), 20.0, {})
	_alan(o, a, "araba", Vector3(2.2, 1.6, 1.6), Vector3(-0.1, 0.7, 0.1))


static func _kazan_kur(m: Node3D, o: Olay) -> void:
	var y: float = m.yerel_y(o.kok, 0.0, -0.75)
	GModel.koy(o.kok, "kazan", Vector3(0, y, -0.75), 20.0, {"uyum": "boy", "boy": 0.62, "gomme": 0.01, "kat": "metal"})
	MU.kati(o.kok, Vector3(0.62, 0.6, 0.62), Vector3(0, y + 0.3, -0.75))
	_alan(o, o.kok, "konus", Vector3(2.6, 1.9, 1.3), Vector3(0, y + 0.95, 0.05))


## Gece devriyesinin önündeki yeniçeri: elde meşale, ucunda alev, gölgesiz ışık (30o'daki muhafız gibi)
static func _mesale(k: Node3D) -> void:
	k.equip("torch")
	var uc := k.find_child("TorchTip", true, false) as Node3D
	if uc:
		Flame.add(uc, Vector3.ZERO, 0.2, 0.38, 0.9)
	var l := OmniLight3D.new()
	l.light_color = Color("ff9a40")
	l.light_energy = 1.6
	l.omni_range = 7.0
	k.add_child(l)
	l.position = Vector3(0, 2.4, 0.3)


## Sepetin içi: ıslak yosun üstünde yan yana uskumru (p sepetin içindeki yatak, r iç yarıçap)
static func _balik_yigini(ust: Node3D, p: Vector3, r: float, tohum: int) -> void:
	if ust == null:
		return
	var b := MU.Boya.new()
	b.torna(Transform3D(Basis(), p), [Vector2(r, -0.03), Vector2(r * 0.93, 0.0), Vector2(r * 0.45, 0.014), Vector2(0.0, 0.017)],
		func(_t: float, _a: float, g: float) -> Color: return Color("39412a").lerp(Color("5c6138"), clampf(0.4 + g, 0.0, 1.0)), 13, 0.05)
	for i in 9:
		var kat := i / 5
		var x := (i % 5 - 2.0) * 0.36 if kat == 0 else (i - 5 - 1.5) * 0.4
		MU.balik(b, p + Vector3(x * r, 0.012 + kat * 0.024, 0.02 * sin(i * 4.1 + tohum)), (PI if i % 3 == 1 else 0.0) + 0.3 * sin(i * 1.9 + tohum), r * 3.2)
	b.kur(ust, "Balik")


## Satıcının malı ayağının dibinde. 0: balık sepeti, 1: testi ve çömlek, 2: şarap fıçısı ve testi
static func _kose(m: Node3D, o: Olay, x: float, z: float, tur: int) -> void:
	var y: float = m.yerel_y(o.kok, x, z)
	if tur == 0:
		MU.esya(o.kok, "esya_sepet", Vector3(x, y, z), Vector3(0.5, 0.3, 0.5), 15.0)
		_balik_yigini(o.kok, Vector3(x, y + 0.1, z), 0.17, 1)
	elif tur == 2:
		MU.esya(o.kok, "esya_fici", Vector3(x, y, z), Vector3(0.44, 0.56, 0.44), 25.0)
		MU.kati(o.kok, Vector3(0.4, 0.56, 0.4), Vector3(x, y + 0.28, z))
		MU.esya(o.kok, "esya/el/esya_testi", Vector3(x - 0.05, m.yerel_y(o.kok, x - 0.05, z + 0.42), z + 0.42), Vector3(0.24, 0.4, 0.24), 70.0)
	else:
		MU.esya(o.kok, "esya/el/esya_testi", Vector3(x, y, z), Vector3(0.24, 0.4, 0.24), 40.0)
		MU.esya(o.kok, "esya_toprak_comlek", Vector3(x + 0.05, m.yerel_y(o.kok, x + 0.05, z + 0.36), z + 0.36), Vector3(0.28, 0.27, 0.28), 10.0)
		_alan(o, o.kok, "konus", Vector3(2.6, 1.9, 1.3), Vector3(0, y + 0.95, 0.05))


static func _testi_kur(m: Node3D, o: Olay) -> void:
	for i in 3:
		var x: float = [-0.55, -0.85, 0.5][i]
		var z: float = [0.1, -0.2, 0.15][i]
		var n := Node3D.new()
		o.kok.add_child(n)
		n.position = Vector3(x, m.yerel_y(o.kok, x, z), z)
		MU.esya(n, "esya/el/esya_testi", Vector3.ZERO, Vector3(0.24, 0.4, 0.24) * [1.0, 0.86, 1.0][i], 50.0 * i)
		o.v["t%d" % i] = n


static func _sepet_kur(m: Node3D, o: Olay) -> void:
	var s := Node3D.new()
	s.name = "Sepet"
	o.kok.add_child(s)
	var ic := MU.esya(s, "esya_sepet", Vector3(0, -0.15, 0), Vector3(0.5, 0.3, 0.5), 0.0)
	if ic == null:
		return
	s.position = Vector3(0.05, m.yerel_y(o.kok, 0.05, 0.2) + 0.235, 0.2)      # yan yatmış, ağzı yana: kenarı yere değer
	s.rotation_degrees = Vector3(96.0, 68.0, 0)
	o.v["sepet"] = s
	var el: Array = []
	for i in 5:
		var x: float = [0.42, 0.62, 0.95, 0.5, 0.78][i]
		var z: float = [0.34, 0.12, 0.42, 0.72, 0.8][i]
		var e := MU.esya(o.kok, "esya/el/esya_elma", Vector3(x, m.yerel_y(o.kok, x, z) - 0.004, z), Vector3.ONE * 0.085, i * 80.0, {"egim": Vector3(24.0 * (i % 3), 0, 14.0)})
		if e:
			el.append(e)
	o.v["elma"] = el
	_alan(o, o.kok, "topla", Vector3(1.8, 0.9, 1.5), Vector3(0.4, s.position.y + 0.1, 0.45))


## Kayıp kedi: çocuğun çevresinde, görüş hattının biraz dışında bir köşede oturur; oyuncu yaklaşınca peşine takılır
static func _kedi_kur(m: Node3D, o: Olay) -> void:
	var yer := Vector3.INF
	for k in 16:
		var a := randf() * TAU
		var q: Vector3 = m._uygun_yer(o.kok.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(8.0, 14.0), 0.35)
		if q.is_finite() and q.distance_to(o.pl.global_position) > 6.0:
			yer = q
			break
	if not yer.is_finite():
		yer = o.kok.to_global(Vector3(-1.6, 0, -2.2))
		yer.y = m.zemin(yer)
	var n := Node3D.new()
	n.name = "Kedi"
	var ikili: Node3D = preload("res://scripts/npc/kedi_ikili.gd").yeni(0.26, Color("d8843a"), true)
	if ikili:
		ikili.ayakta.kendi_hizi = true
		n.add_child(ikili)
	m.ekle(o, n, yer)
	n.rotation.y = randf() * TAU
	o.v.merge({"kedi": n, "ikili": ikili})
	o.govde.append(n)


static func _hattat_kur(m: Node3D, o: Olay) -> void:
	var y: float = m.yerel_y(o.kok, 0.0, 0.7)
	var yz := GModel.koy(o.kok, "edirne_yazi_masasi", Vector3(0, y, 0.74), 90.0, {"ayak": Vector2(9.0, 0.98), "kat": "ahsap"})
	MU.kati(o.kok, Vector3(1.0, 0.35, 0.5), Vector3(0, y + 0.17, 0.74))
	if yz:
		var u: float = MU.ust_y(yz)
		MU.esya(o.kok, "esya/el/esya_not_yapragi", Vector3(-0.08, y + u + 0.002, 0.74), Vector3(0.22, 0.008, 0.31), 6.0, {"e": MU.YATIK})
		GModel.koy(o.kok, "edirne_divit_hokka", Vector3(0.29, y + u, 0.72), 70.0, {"gomme": 0.0, "boy": 0.1, "kat": "metal"})


# ---------------------------------------------------------------- adımlar

static func tik(m: Node3D, o: Olay, dt: float) -> void:
	if o.v.get("istek", false):
		_istek(m, o)
	match o.ad:
		"keci": _t_keci(m, o, dt)
		"araba": _t_araba(m, o, dt)
		"satici": _t_satici(m, o, dt)
		"devriye", "tellal", "ulak": _t_yuruyen(m, o, dt)
		"top": _t_top(m, o, dt)
		"cocuk":
			_t_cocuk(m, o, dt)
			_soz_istemi(m, o)
		"kedi": _t_kedi(m, o, dt)
		"hamal": _t_hamal(m, o, dt)
		"balikci": _t_tek(m, o, dt)
		"dervis":
			_t_tek(m, o, dt)
			_soz_istemi(m, o)
		"hattat":
			if not o.bitti and GameState.flags.get("calligraphy", false):
				m.tamam(o, "yardim")


## Aralıklı el hareketi (kişi konuşmuyorken): saniyede bir değil, seyrek
static func _ara_jest(o: Olay, k: Node3D, liste: Array, en := 4.0, cok := 7.0) -> void:
	var a := "j%d" % k.get_instance_id()
	if o.t >= float(o.v.get(a, 0.8)):
		o.v[a] = o.t + randf_range(en, cok)
		_jest(k, liste[randi() % liste.size()])


static func _t_keci(m: Node3D, o: Olay, dt: float) -> void:
	var g: Goat = o.v["keci"]
	var s: Node3D = o.v["sahip"]
	match o.faz:
		"kos":
			s.look_target = g
			_ara_jest(o, s, ["wave", "facepalm", "point"], 3.5, 6.0)
			if o.uzak(g) < 6.0:
				o.v["kovala"] = float(o.v.get("kovala", 0.0)) + dt
				if float(o.v["kovala"]) > 9.0 and not o.v.has("kacti"):
					o.v["kacti"] = true
					m.soz(o, null, "", "D6A_T_GOAT_MISS")
		"tut":
			if o.ft > 0.5 and _yuru(m, s, g.global_position + (s.global_position - g.global_position).normalized() * 0.95, 2.4, dt, 0.25):
				s.look_target = o.pl
				_jest(s, "bow")
				m.ver(o, "akce", AKCE["keci"])
				m.tamam(o, "yardim")
				o.v["git"] = m.kacis(g.global_position)
				o.gec("git")
		"git":
			if o.ft > 5.5:      # sahibi önde, keçi yanında uzaklaşır
				s.look_target = null
				if not _yuru(m, s, o.v["git"], 1.15, dt, 0.5):
					var y: Vector3 = (o.v["git"] - s.global_position).normalized()
					_yuru(m, g, s.global_position - y * 0.5 + y.cross(Vector3.UP) * 0.75, 1.5, dt, 0.12)


static func _t_araba(m: Node3D, o: Olay, dt: float) -> void:
	var a: Node3D = o.v["araba"]
	var s: Node3D = o.v["sahip"]
	match o.faz:
		"batik":
			var it: float = o.v.get("it", 0.0)
			var tutuyor: bool = o.pl.focus_id == m_kimlik("araba") and Input.is_action_pressed("interact") and not o.pl.frozen
			if tutuyor or o.v.get("deneme", false):
				it += dt / 2.6
				o.v["ses"] = float(o.v.get("ses", 0.0)) - dt
				if float(o.v["ses"]) <= 0.0:
					o.v["ses"] = 1.1
					Audio.sfx_at("wood_creak", a, -4.0)
					Audio.sfx_at("zorlan", s, -3.0)
			else:
				it = maxf(0.0, it - dt * 0.5)
				if o.uzak(s) < 12.0 and not o.v.has("cagri"):      # zorlanışı duyulur
					o.v["cagri"] = true
					Audio.sfx_at("zorlan", s, 0.0)
			if tutuyor or it > 0.0 or o.v.get("cubuk", false):
				m._hud.set_red_progress(it, m.yazi("UI_KRS_CUBUK", " "))
				o.v["cubuk"] = it > 0.0
			o.v["it"] = it
			# Yüklendikçe tekerlek yerinden oynar, bırakınca geri oturur
			var zor := it if tutuyor else maxf(0.0, sin(o.t * 1.2) - 0.35) * 0.7      # adam kendi de ara ara yüklenir
			a.rotation_degrees = Vector3(6.0 - 2.5 * it, 0, ARABA_ACI + sin(o.t * 8.0) * 1.3 * zor)
			if it >= 1.0:
				m._hud.set_red_progress(0.0)
				o.v["cubuk"] = false
				_alan_sil(o, "araba")
				Audio.sfx_at("agir_otur", a, -1.0)
				Vfx.dust(m, o.kok.to_global(Vector3(-0.4, 0.1, 0.45)), 0.4)
				o.v["son"] = m.yerel_y(o.kok, -1.5, 0.0)
				var tas := o.v["tas"] as Node3D
				if tas:      # tekerlek önündeki taşı yana savurur (içinden geçmesin)
					var yan := Vector3(-1.15, 0, 1.0)
					yan.y = m.yerel_y(o.kok, yan.x, yan.z) + tas.position.y - m.yerel_y(o.kok, tas.position.x, tas.position.z)
					tas.create_tween().tween_property(tas, "position", yan, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				o.gec("cikti")
		"cikti":
			var k := smoothstep(0.0, 1.8, o.ft)
			var kol := 1.0 - smoothstep(1.9, 2.3, o.ft)      # sonunda kolları yere indirir
			a.position = Vector3(-1.5 * k, lerpf(o.v["ay"], float(o.v["son"]) + _teker_y(ARABA_ACI * kol), k), 0)
			a.rotation_degrees = Vector3(3.5 * (1.0 - k), 0, ARABA_ACI * kol)
			if o.ft < 1.9:
				var yer := o.kok.to_global(Vector3(a.position.x + ARABA_ADAM, 0, 0))
				s.global_position = Vector3(yer.x, s.global_position.y, yer.z)
			elif not o.v.has("birakti"):
				o.v["birakti"] = true
				Stage.grip_release(s)
			if o.ft > 2.5:
				s.look_target = o.pl
				_jest(s, "bow" if o.c["donem"] == "conq" else "cheer")
				if o.c["donem"] != "conq":      # fetihten sonra halk susar
					s.set_meta("street_role", "VENDO" if _osm(o) else "VENDB")
					m.soz(o, s, s.get_meta("street_role"), "DST_VENDO_IDLE_4" if _osm(o) else "DST_VENDB_IDLE_4", 0.9)
				m.ver(o, "akce", AKCE["araba"])
				m.tamam(o, "yardim")
				o.gec("bitti")


static func _t_satici(m: Node3D, o: Olay, dt: float) -> void:
	var a: Node3D = o.v["a"]
	var b: Node3D = o.v["b"]
	if o.faz != "kavga":
		if o.ft > 3.0:
			_ara_jest(o, b, ["nod", "laugh"], 7.0, 12.0)
		return
	if o.uzak(a) < 26.0:
		_ara_jest(o, a, ["point", "stamp", "arms_cross"] if a is Person and not a.get("_carried") else ["nod"], 3.0, 5.0)
		_ara_jest(o, b, ["stamp", "shrug", "point", "arms_cross"], 3.2, 5.5)
	if o.uzak(a) < 12.0 and o.sozler.is_empty() and o.t > float(o.v.get("soz", 0.0)):
		var l: Array
		match o.c["yer"]:
			"CAMP": l = [[a, "AZAP", "DST_AZAP_IDLE_3", ""], [b, "JAN", "DST_JAN_IDLE_1", ""]]
			"GAL": l = [[a, "GAL", "NPC_CROWD_GAL_6", ""], [b, "GAL", "NPC_CROWD_GAL_5", ""]]
			# İki satıcı birbirinin sesini bastırmaya çalışır
			_: l = [[a, "FISHER", "CL_BARK_FISH", "SPK_FISHMONGER"], [b, "VENDB", "CL_BARK_POTS", "SPK_TOWNSMAN"]]
		var i := int(o.v.get("sira", 0))
		if i < 2 or o.c["yer"] == "BYZ" and i < 4:
			var s: Array = l[i % 2]
			m.soz(o, s[0], s[1], s[2], 0.0, s[3])
			o.v["sira"] = i + 1
			o.v["soz"] = o.t + 2.2


## Devriye, tellal ve davulcusu, atlı ulak: yol boyunca gider, uçta döner
static func _er_yeri(o: Olay, i: int) -> Vector3:
	var yon: float = o.v["yon"]
	var s := clampf(float(o.v["s"]) - yon * 1.45 * ceili(i * 0.5) - yon * 0.25 * i, 0.0, o.v["boy"])
	var p := hatta(o.hat, s)
	var ile := hatta(o.hat, clampf(s + yon * 0.8, 0.0, o.v["boy"])) - p
	ile.y = 0.0
	if ile.length() < 0.05:
		return p
	return p + ile.normalized().cross(Vector3.UP) * ([0.0, 0.62, -0.62][i] as float)


static func _t_yuruyen(m: Node3D, o: Olay, dt: float) -> void:
	var at: Horse = o.v.get("at")
	var er: Array = [at] if at else o.v["er"]
	var bas: Node3D = er[0]
	var pl := o.pl
	var d := o.uzak(bas)
	if o.faz == "dur":      # yolu kesen oyuncunun önünde durur
		for k: Node3D in er:
			_don(k, pl.global_position, dt)
		if o.ft > 6.5 or (o.ft > 1.5 and d > 3.4):
			o.gec("yuru")
		return
	var hiz := 5.4 if at else (0.95 if o.ad == "tellal" else 1.25)
	var once: float = o.v["s"]
	o.v["s"] = clampf(once + float(o.v["yon"]) * hiz * dt, 0.0, o.v["boy"])
	if at:
		at.speed = hiz
	if once == float(o.v["s"]):      # yolun ucu: biraz durur, geri döner
		if at:
			at.speed = 0.0
		if o.ft > 3.0:
			o.v["yon"] = -float(o.v["yon"])
			o.gec("yuru")
		if not o.bitti and o.fark:      # oyuncu görmeden biten yürüyüş sayılmaz: döner, yine geçer
			m.tamam(o, "gecti")
	else:
		o.ft = 0.0
	for i in er.size():
		_yuru(m, er[i], _er_yeri(o, i), hiz * 1.35, dt, 0.06)
	if at:
		o.v["toz"] = float(o.v.get("toz", 0.0)) - dt
		if float(o.v["toz"]) <= 0.0 and at.speed > 0.0 and d < 40.0:
			o.v["toz"] = 0.45
			Vfx.dust(m, at.global_position - at.global_transform.basis.z * 0.9 + Vector3(0, 0.05, 0), 0.3)
		return
	var yakin := d < 9.0
	if o.ad == "tellal":
		if d < 16.0 and not o.v.has("dedi"):
			o.v["dedi"] = true
			m.soz(o, bas, "", "D31O_HR_01", 0.0, "SPK_HERALD")
		return
	if yakin and not o.v.has("dedi"):
		o.v["dedi"] = true
		var yen: bool = bas is Soldier
		var k := "CL_BARK_J_MOVE" if yen else ("CL_BARK_CURFEW" if o.c["gece"] else "CL_BARK_MOVE")
		if o.c["donem"] == "conq":
			k = "CL_BARK_J_QUARTER"
		m.soz(o, bas, "JAN" if yen else "BYZSOL", k, 0.0, "SPK_JANISSARY" if yen else "SPK_PATROL")
	# Oyuncu tam önlerinde duruyorsa
	if d < 2.1 and not o.v.has("kesti"):
		var ile := hatta(o.hat, clampf(float(o.v["s"]) + float(o.v["yon"]) * 1.0, 0.0, o.v["boy"])) - bas.global_position
		if ile.normalized().dot((pl.global_position - bas.global_position).normalized()) > 0.6:
			o.v["kesti"] = true
			var yen: bool = bas is Soldier
			var fesli: bool = m._hud.tolga_wears_fez() and o.c["tolga"]
			if fesli and o.c["donem"] != "conq":
				m.soz(o, bas, "JAN" if yen else "BYZSOL", "DST_JAN_FEZ_1" if yen else "DST_BYZSOL_FEZ_%d" % (1 + randi() % 3))
			else:
				m.soz(o, bas, "JAN" if yen else "BYZSOL", "CL_BARK_J_HALT" if yen else "CL_BARK_HALT", 0.0, "SPK_JANISSARY" if yen else "SPK_PATROL")
			_jest(bas, "point")
			o.gec("dur")


static func _t_top(m: Node3D, o: Olay, _dt: float) -> void:
	var a: Node3D = o.v["a"]
	match o.faz:
		"bekle":
			if o.uzak(a) < 15.0 and not m._hud.line_open:
				Audio.sfx("top_uzak", -4.0, 0.90)
				Audio.sfx("rumble", -14.0)
				o.pl.shake(0.16)
				# Yakındaki herkes sese döner
				for g in ["persons", "soldiers"]:
					for n in m.get_tree().get_nodes_in_group(g):
						if (n is Soldier or n is Person and (n as Person).activity == "") and (n as Node3D).global_position.distance_to(a.global_position) < 20.0 and not n.has_meta("spk"):
							Crowd.sonra(n, randf() * 0.4, _jest.bind(n, "surprise"))
				o.gec("sarsti")
		"sarsti":
			if o.v.has("t0") and not o.v.has("dustu") and o.ft > 0.35:
				o.v["dustu"] = true
				# Testi devrilir, yola yuvarlanır
				var t: Node3D = o.v["t0"]
				var h := Vector3(-0.35, 0, 1.25)
				h.y = m.yerel_y(o.kok, h.x, h.z) + 0.115
				var tw := t.create_tween()
				tw.tween_property(t, "rotation", Vector3(PI * 0.5, 0.35, 0), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.parallel().tween_property(t, "position:y", h.y, 0.28)
				tw.tween_callback(func(): Audio.sfx_at("land_pot", t, -2.0))
				tw.tween_property(t, "position", h, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_callback(func(): _alan(o, o.kok, "testi", Vector3(0.8, 0.7, 0.8), h + Vector3(0, 0.2, 0)))
			if o.ft > 1.5:
				a.look_target = o.pl
				if o.c["yer"] == "CAMP":
					var b: Node3D = o.v["b"]
					b.look_target = o.pl
					m.soz(o, b, "OSMSOL", "NPC_CROWD_CAMP_2")
					m.tamam(o, "gecti")
				else:
					_jest(a, "facepalm")
					m.soz(o, a, "TOWNB", "NPC_CROWD_BYZ_8", 0.4)
				o.gec("sonra")
		"ver":
			if o.ft > 1.0:
				_jest(a, "bow")
				m.soz(o, a, "TOWNB", "DST_VENDB_IDLE_4", 0.2, "SPK_TOWNSMAN")
				m.ver(o, "akce", AKCE["top"])
				m.tamam(o, "yardim")
				o.gec("sonra2")


static func _t_cocuk(m: Node3D, o: Olay, dt: float) -> void:
	var c: Node3D = o.v["c"]
	var ana: Node3D = o.v["ana"]
	match o.faz:
		"agla":
			c.look_target = o.pl if o.uzak(c) < 7.0 else null
			_ara_jest(o, c, ["tearful"], 3.4, 4.4)
			_ara_jest(o, ana, ["sigh", "shrug"], 6.0, 9.0)
			if o.uzak(c) < 8.0 and not o.v.has("dedi"):
				o.v["dedi"] = true
				m.soz(o, c, "CHILDB", "DST_CHILDB_IDLE_1", 0.6)
			# Oyuncu yanında zıplarsa çocuk güler, o da zıplar
			if o.uzak(c) < 6.0 and not o.pl.is_on_floor() and o.pl.velocity.y > 1.0:
				_sevin(m, o)
		"zipla":
			var y0: float = o.v["y0"]
			c.position.y = y0 + (absf(sin(o.ft * 5.2)) * 0.2 if o.ft < 2.42 else 0.0)
			_don(c, o.pl.global_position, dt)
			if o.ft > 3.4:
				m.soz(o, ana, "WOMB", "DST_WOMB_IDLE_2", 0.6)
				ana.look_target = o.pl
				_jest(ana, "laugh")
				m.ver(o, "gonul", 1)
				m.tamam(o, "yardim")
				o.gec("bitti")
		"bitti":
			_ara_jest(o, c, ["laugh", "wave"], 6.0, 10.0)


static func _sevin(m: Node3D, o: Olay) -> void:
	var c: Node3D = o.v["c"]
	_alan_sil(o, "cocuk")
	c.set_activity("")
	o.v["y0"] = c.position.y
	_jest.call_deferred(c, "cheer")      # Player eşya gösterirken rastgele bir jest veriyor: bizimki ondan sonra
	o.sozler.clear()
	m.soz(o, c, "CHILDB", "DST_CHILD_COPY_1", 0.5)
	o.gec("zipla")


static func _t_kedi(m: Node3D, o: Olay, dt: float) -> void:
	var c: Node3D = o.v["c"]
	var k: Node3D = o.v["kedi"]
	var yurur := false
	match o.faz:
		"ara":
			c.look_target = o.pl if o.uzak(c) < 7.0 else null
			if o.uzak(c) >= 7.0:
				_ara_jest(o, c, ["think", "shrug"], 4.0, 6.0)
			if o.uzak(c) < 7.5 and not o.v.has("dedi"):
				o.v["dedi"] = true
				m.soz(o, c, "CHILDB", "DST_CHILDB_IDLE_4")
			if o.uzak(k) < 1.9:
				Audio.sfx("ui_confirm", -10.0, 1.6)
				o.gec("pesinde")
		"pesinde":
			var h := o.pl.global_position + o.pl.global_transform.basis.z * 1.0 + o.pl.global_transform.basis.x * 0.5
			if k.global_position.distance_to(c.global_position) < 4.0:
				o.gec("evde")
			elif o.uzak(k) < 25.0:
				yurur = not _yuru(m, k, h, 4.4 if o.uzak(k) > 2.0 else 2.0, dt, 0.5)
		"evde":
			var h := c.to_global(Vector3(0.75, 0, 0.6))
			yurur = not _yuru(m, k, h, 1.8, dt, 0.15)
			if not yurur and not o.bitti:
				c.look_target = k
				o.v["y0"] = c.position.y
				_jest(c, "cheer")
				m.soz(o, c, "CHILDB", "DST_CHILD_COPY_1", 0.6)
				m.ver(o, "gonul", 1)
				m.tamam(o, "yardim")
				o.v["zipla"] = o.t
			if o.v.has("zipla") and o.t - float(o.v["zipla"]) < 2.42:
				c.position.y = float(o.v["y0"]) + absf(sin((o.t - float(o.v["zipla"])) * 5.2)) * 0.18
	if o.v["ikili"]:
		o.v["ikili"].otursun = not yurur


static func _t_hamal(m: Node3D, o: Olay, dt: float) -> void:
	var a: Node3D = o.v["a"]
	match o.faz:
		"dokuldu":
			if o.uzak(a) < 9.0:
				a.look_target = o.pl
				if not o.v.has("dedi"):
					o.v["dedi"] = true
					m.soz(o, a, "PORTER", "DST_ODD_BUMP_B_2")
			_ara_jest(o, a, ["facepalm", "sigh", "shrug"], 5.0, 8.0)
		"topla":
			var el: Array = o.v["elma"]
			var i := int(o.ft / 0.38)
			if i > int(o.v.get("alinan", 0)):
				o.v["alinan"] = i
				if i <= el.size():
					(el[i - 1] as Node3D).visible = false
					Audio.sfx_at("cloth", o.v["sepet"], -8.0)
			if i > el.size():
				(o.v["sepet"] as Node3D).visible = false
				a.carry("basket")
				var yk = a.get("_carried")
				if yk is Node3D:      # toplanan elmalar sepette görünür
					for q: Vector3 in [Vector3(-0.07, 0.0, -0.05), Vector3(0.08, 0.0, -0.03), Vector3(0.0, 0.0, 0.08), Vector3(0.01, 0.06, -0.01)]:
						MU.esya(yk, "esya/el/esya_elma", q, Vector3.ONE * 0.085, q.x * 900.0)
				_jest(a, "nod")
				m.soz(o, a, "PORTER", "DST_PORTER_IDLE_4", 0.3)
				m.ver(o, "akce", AKCE["hamal"])
				m.tamam(o, "yardim")
				o.v["git"] = m.kacis(a.global_position)
				o.gec("git")
		"git":
			if o.ft > 8.0:
				a.look_target = null
				_yuru(m, a, o.v["git"], 1.05, dt, 0.4)


static func _t_tek(m: Node3D, o: Olay, _dt: float) -> void:
	var a: Node3D = o.v["a"]
	var d := o.uzak(a)
	a.look_target = o.pl if d < 5.5 else null
	if o.ad == "balikci" and d < 13.0 and not o.v.has("dedi"):
		o.v["dedi"] = true
		m.soz(o, a, "FISHER", "CL_BARK_FISH", 0.0, "SPK_FISHMONGER")


# ---------------------------------------------------------------- istem ve etkileşim

static func _leblebi() -> bool:
	return GameState.has_item("chickpeas")


## E şu an leblebi verir mi (çocuğa hemen, dervişe ilk sözden sonra)
static func _verir(o: Olay, ad: String) -> bool:
	if not o.c["tolga"] or not _leblebi():
		return false
	return ad == "cocuk" or (o.ad == "dervis" and o.v.has("konustu") and not o.v.has("verdi"))


static func _kutudaki(o: Olay) -> Node3D:
	return o.v.get("c", o.v.get("a"))


## Avuç sınırlı: kişinin kendi sözü sürerken basılan E leblebiyi vermez, istemi de susunca çıkar
static func _soyluyor(m: Node3D, o: Olay) -> bool:
	return m._hud.tus.sozu_suruyor(_kutudaki(o)) or (o.ad == "dervis" and not o.sozler.is_empty())


static func _ver_istemi(m: Node3D, o: Olay) -> String:
	return "" if _soyluyor(m, o) else "E · " + TranslationServer.translate("UI_C21_LEB")


## Kişi söze başlayınca ve susunca bakılan şeyin istemi yenilenir
static func _soz_istemi(m: Node3D, o: Olay) -> void:
	var s := _soyluyor(m, o)
	if s != bool(o.v.get("soyluyor", false)):
		o.v["soyluyor"] = s
		m._odak(m._pl.focus_id)


static func istem(m: Node3D, o: Olay, ad: String) -> String:
	var yardim := "E · " + TranslationServer.translate("UI_CH11_HELP")
	match ad:
		"keci":
			return GameState.tr_pad("UI_PROMPT6_GOAT")
		"araba":
			return m.yazi("UI_KRS_ARABA", yardim)
		"topla", "testi":
			return m.yazi("UI_KRS_TOPLA", yardim)
		"cocuk":
			if _verir(o, ad):
				return _ver_istemi(m, o)
			return m.yazi("UI_KRS_COCUK", _konus("CHILDB"))
		"konus", "dervish", "fishmonger":
			if _verir(o, ad):
				return _ver_istemi(m, o)
			if o.ad == "satici":
				return m.yazi("UI_KRS_BARISTIR", _konus({"CAMP": "AZAP", "GAL": "GAL"}.get(o.c["yer"], "VENDB")))
			return _konus("FISHER" if o.ad == "balikci" else "DERV")
	return ""


static func _konus(rol: String) -> String:
	return GameState.tr_pad("UI_PROMPT_TALK_TO") % TranslationServer.translate(SideEvents.role_label(rol))


static func etkilesim(m: Node3D, o: Olay, ad: String) -> void:
	match ad:
		"keci":
			var g: Goat = o.v["keci"]
			g.caught = true
			g.goturulen = true
			_alan_sil(o, "keci")
			Audio.sfx_at("goat", g, -4.0)
			o.pl.shake(0.12)
			o.sozler.clear()
			m.soz(o, null, "", "D6A_T_GOAT", 0.3)
			o.gec("tut")
		"testi":
			_alan_sil(o, "testi")
			var t: Node3D = o.v["t0"]
			var yer: Vector3 = (o.v["t1"] as Node3D).position + Vector3(0.36, 0, 0.12)
			yer.y = m.yerel_y(o.kok, yer.x, yer.z)
			var tw := t.create_tween()
			tw.tween_property(t, "position", yer + Vector3(0, 0.35, 0.1), 0.45).set_trans(Tween.TRANS_SINE)
			tw.parallel().tween_property(t, "rotation", Vector3.ZERO, 0.45)
			tw.tween_property(t, "position", yer, 0.22)
			tw.tween_callback(func(): Audio.sfx_at("land_pot", t, -9.0))
			o.gec("ver")
		"topla":
			_alan_sil(o, "topla")
			o.gec("topla")
		"cocuk":
			if _verir(o, ad):
				if not _soyluyor(m, o):
					_cocuk_leblebi(m, o)
			else:
				_sevin(m, o)
		"konus", "dervish", "fishmonger":
			_konustu(m, o)


static func _cocuk_leblebi(m: Node3D, o: Olay) -> void:
	GameState.spend("chickpeas", "krs_cocuk")
	_gorev(m, "kid")
	_sevin(m, o)


## Kişi konuşurken basılan E: susunca, oyuncu hâlâ yanındaysa yerine getirilir
static func _istek(m: Node3D, o: Olay) -> void:
	if o.uzak(o.v["a"]) > 4.0:
		o.v["istek"] = false
	elif o.sozler.is_empty() and not o.pl.frozen and not m._hud.street_busy():
		_konustu(m, o)


static func _konustu(m: Node3D, o: Olay) -> void:
	var a: Node3D = o.v["a"]
	var n := int(o.v.get("konustu", 0))
	if _verir(o, "dervish"):
		o.v["istek"] = false
		if not _soyluyor(m, o):
			o.v["konustu"] = n + 1
			_dervis_leblebi(m, o)
			m._hud.show_reaction("dervish", "chickpeas")
		return
	if not o.sozler.is_empty() or m._hud.street_busy():
		o.v["istek"] = not m._hud.line_open      # kişi hâlâ konuşuyor: basış yutulmaz, susunca işlenir (_istek)
		return
	o.v["istek"] = false
	o.v["konustu"] = n + 1
	match o.ad:
		"satici":
			if n > 0:
				return
			var b: Node3D = o.v["b"]
			_alan_sil(o, "konus")
			o.gec("baris")
			a.look_target = o.pl
			b.look_target = o.pl
			m.soz(o, null, "", "DST_T_REPLY_5" if o.c["yer"] == "BYZ" else ("DST_T_REPLY_4" if o.c["yer"] == "CAMP" else "DST_T_REPLY_2"))
			if o.c["yer"] == "BYZ":
				m.soz(o, b, "VENDB", "DST_CIVB_AGAIN_2", 0.5)
				m.soz(o, a, "FISHER", "DST_FISHER_IDLE_3", 0.7)      # balıkçı balıkçı kalır (adı ve sesi)
			_jest(b, "shrug")
			m.ver(o, "ikram", 1)
			m.tamam(o, "yardim")
		"balikci":
			m.soz(o, a, "FISHER", ["DST_FISHER_IDLE_4", "DST_FISHER_IDLE_1", "DST_FISHER_IDLE_5", "DST_FISHER_IDLE_3"][n % 4])
			m.tamam(o, "konustu")
		"dervis":
			m.soz(o, a, "DERV", "DST_DERV_FEZ_1" if n == 0 and o.c["fes"] else "DST_DERV_IDLE_%d" % (1 + (n + randi() % 2 * 2) % 4))
			if n > 0:
				m.tamam(o, "konustu")


static func _dervis_leblebi(m: Node3D, o: Olay) -> void:
	o.v["verdi"] = true
	o.v["istek"] = false
	GameState.spend("chickpeas", "krs_dervis")
	_gorev(m, "dervish")
	m.ver(o, "gonul", 1)
	m.tamam(o, "yardim")


## Yan görev ("herkese leblebi"): ilerlediyse Hud her zamanki bildirimi gösterir
static func _gorev(m: Node3D, kim: String) -> void:
	var s := Quests.progress(kim, "chickpeas")
	if s != "":
		m._hud.quest_update("chickpeas", kim, s == "done")


## Elde tutulan eşya gösterildi: leblebi çocuğa ya da dervişe E ile vermek gibidir. true: karşılığı olayın içinde verildi, genel söz
## söylenmesin. Dervişle balıkçının sözünü ("dervish:krs", "fishmonger:krs" kimliğinden), yan görevi ve selfie'yi Player kendi yürütür
static func esya(m: Node3D, o: Olay, ne: String) -> bool:
	if ne != "chickpeas" or not _leblebi():
		return false
	if o.ad == "cocuk" and o.faz == "agla":
		_cocuk_leblebi(m, o)
		return true
	if o.ad == "dervis" and not o.v.has("verdi"):
		o.v["konustu"] = maxi(1, int(o.v.get("konustu", 0)))
		_dervis_leblebi(m, o)
	return false

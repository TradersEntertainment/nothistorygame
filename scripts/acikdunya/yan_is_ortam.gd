extends RefCounted
## Yan iş noktalarının canlı ortamı (yan_is.gd kullanır): kazıklı ip halka, saman hedefler, kazan, top, tezgâh; çevrede
## seyirci, usta, davulcu. adimlar(yi, tur, o) kurulum adımlarını Callable listesi olarak verir: yan_is her karede birini
## çalıştırır, takılma olmaz. Oyun başlayınca yolu açması gerekenler (hedef, okçu, sıradaki asker) yi.yer_acan'a yazılır.
## Buradaki bir yer değişirse yan_is_yer.gd AYAK tablosu da değişir (boş yer onunla aranır).

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Talim := preload("res://scripts/level/talim_model.gd")
const OkDongusu := preload("res://scripts/npc/archer_loop.gd")
const KepceDaldir := preload("res://scripts/npc/kepce_daldir.gd")
const KAZAN := {"cap": 1.2, "ayak": 0.28}      # aşevinin kazanı: ağzı 1,17 m'de (1,45 m'deyken aşçının kolu yüzüne çıkıyordu)

const HIZIR := {"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": false, "skin": Color("d8a07a")}
const LEON := {"coat": Color("5a6a7a"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": false}
const USTA_O := {"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": true, "skin": Color("c89070")}
const USTA_B := {"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": true}
const OSM := [
	[{"coat": Color("6a4a3a"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true}, "osm_azap"],
	[{"coat": Color("3a6b3a"), "pants": Color("d8d0c0"), "hat": "azap", "beard": true}, "osm_azap"],
	[{"coat": Color("c98a3a"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": true}, "osm_yeniceri"],
	[{"coat": Color("8a2b22"), "pants": Color("d8d0c0"), "hat": "turban", "mustache": true}, "osm_azap"],
	[{"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "turban", "beard": true}, "osm_azap"],
	[{"coat": Color("6a5a3a"), "pants": Color("d8d0c0"), "hat": "azap"}, "osm_azap"],
]
const BIZ := [
	[{"coat": Color("4a3a2e"), "pants": Color("4a3a2a"), "hat": "none", "mustache": true, "beard": true}, "biz_erkek"],
	[{"coat": Color("8a8e96"), "pants": Color("2a2a30"), "hat": "helm", "beard": true}, "biz_asker"],
	[{"coat": Color("6a5a48"), "pants": Color("2a2a30"), "hat": "none", "beard": true}, "biz_erkek"],
	[{"coat": Color("3a4a6a"), "pants": Color("3a2a22"), "hat": "helm"}, "biz_asker"],
	[{"coat": Color("d8d0c0"), "pants": Color("4a3a2a"), "hat": "none", "mustache": true}, "biz_erkek"],
	[{"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true}, "biz_asker"],
]
const AGAC := Color("7a5a3a")
const HALKA := 4.6                       # ip halkanın yarıçapı (TrainingYard.RING_R)
const TOP_HEDEF := Vector3(0, 0, -55)    # top talimi: hedef yığın (yerel)


## Vurulabilir saman hedef (tüfek): kurşunu yiyince geriye yaslanır; kur() yeniden diker.
class Hedef extends Node3D:
	func shot(_from: Vector3) -> void:
		Audio.sfx_at("ok_tahta", self, -2.5)
		Vfx.dust(get_parent(), global_position + Vector3(0, 1.1, 0), 0.35)
		create_tween().tween_property(self, "rotation:x", deg_to_rad(-72.0), 0.4).set_ease(Tween.EASE_IN)

	func kur() -> void:
		rotation.x = 0.0
		if has_meta("gun_down"):
			remove_meta("gun_down")


# ---------------------------------------------------------------- yardımcılar

## (x, z) yerelinin zemini, yerel konum olarak. Çadır tepesine değil zemine: ışın baş hizasının biraz üstünden iner.
static func yer(k: Node3D, x: float, z: float, y := 0.0) -> Vector3:
	var g := k.global_transform * Vector3(x, 0, z)
	var h := k.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
		g + Vector3(0, 2.2, 0), g - Vector3(0, 7.0, 0), 1))
	return Vector3(x, (k.to_local(h["position"]).y if not h.is_empty() else 0.0) + y, z)


## Yerinde kişi. bak: baktığı yer (yerel). is_: "sit" (kütükte) ya da Rig işi ("sohbet_dinle", "stir"…)
static func adam(yi: Node3D, o: Node3D, bilgi: Array, p: Vector3, bak: Vector3, is_ := "", seyirci := true, spk := "") -> Person:
	var k := Person.new(bilgi[0])
	k.set_meta("no_talk", true)
	if spk != "":
		k.set_meta("spk", spk)
	else:
		k.set_meta("gderi_tip", bilgi[1])
	k.position = p
	o.add_child(k)
	k.face_toward(o.to_global(bak))
	if is_ == "sit" or is_ == "stir":
		k.set_activity(is_)
	elif is_ != "" and k.rig:
		k.rig.activity = is_
	if seyirci:
		yi.seyirci.append(k)
	return k


static func _halk(yi: Node3D, i: int) -> Array:
	var l: Array = BIZ if yi.taraf == "B" else OSM
	return l[i % l.size()]


## Kütükte oturan iki kişi (kütük z boyunca, sahneye yan)
static func _oturan(yi: Node3D, o: Node3D, x: float, z: float, bak: Vector3, i: int) -> void:
	var p := yer(o, x, z)
	Talim.sira(o, p, 2.1)
	for s in 2:
		adam(yi, o, _halk(yi, i + s), p + Vector3(0, 0, -0.5 + s * 1.0), bak, "sit")


## Davulcu: Osmanlı'da mehter davulu. Bizans tarafında davul yerine bir seyirci daha durur.
static func _davulcu(yi: Node3D, o: Node3D, x: float, z: float, bak: Vector3) -> void:
	if yi.taraf == "B":
		adam(yi, o, _halk(yi, 5), yer(o, x, z), bak, "sohbet_dinle")
		return
	var d := adam(yi, o, [{"coat": Color("8a2b22"), "pants": Color("2f3f6a"), "hat": "turban", "mustache": true}, "osm_azap"],
		yer(o, x, z), bak, "", false)
	yi.davul = DrumBeat.attach(d)


static func _grup(o: Node3D, ad: String) -> Node3D:
	var k := Node3D.new()
	k.name = ad
	o.add_child(k)
	return k


# ---------------------------------------------------------------- türler

static func adimlar(yi: Node3D, tur: String, o: Node3D) -> Array[Callable]:
	match tur:
		"okculuk": return _okculuk(yi, o)
		"kazan": return _kazan(yi, o)
		"kilic": return _kilic(yi, o)
		"top": return _top(yi, o)
		"tufek": return _tufek(yi, o)
		"pazarlik": return _pazarlik(yi, o)
	return []


## Atış −Z yönüne. Mini oyun kendi hedefini (0, −5,5)'e asar: boştaki iki hedef ve okçu o sırada yer açar.
static func _okculuk(yi: Node3D, o: Node3D) -> Array[Callable]:
	return [
		func() -> void:
			var a := yer(o, -2.5, 2.2)
			var b := yer(o, 2.5, 2.2)
			Mutfak.direkler(o, [[a - Vector3(0, 0.1, 0), a + Vector3(-0.02, 0.2, 0), 0.03, true], [b - Vector3(0, 0.1, 0), b + Vector3(0.02, 0.2, 0), 0.03, true]], AGAC, 31)
			Stage.rope(o, a + Vector3(0, 0.12, 0), b + Vector3(0, 0.12, 0), 0.06, 0.012, Color("cdbb90"))
			_yay_sehpasi(o, yer(o, 2.8, 2.6))
			_ok_sepeti(o, yer(o, -2.6, 2.6)),
		func() -> void:
			var h := _grup(o, "BosHedefler")
			yi.yer_acan.append(h)
			for i in 2:
				Talim.hedef(h, yer(o, -1.7 + i * 2.6, -5.3 - i * 0.5), 3 + i),
		func() -> void: Talim.yigin(o, yer(o, 0.0, -9.0), 3.0, 0.9, 2.1, 7),
		func() -> void:
			var k := adam(yi, o, [_halk(yi, 3)[0], "osm_azap" if yi.taraf != "B" else "biz_okcu"], yer(o, -1.7, 2.6), Vector3(-1.7, 0, -5.3), "", false)
			k.equip("bow")
			var d := OkDongusu.new()
			d.hedef = o.to_global(yer(o, -1.7, -5.2, 1.12))
			k.add_child(d)
			yi.yer_acan.append(k),
		func() -> void: _oturan(yi, o, -5.8, 1.0, Vector3(0, 0, -4.0), 0),
		func() -> void:
			adam(yi, o, _halk(yi, 2), yer(o, 5.3, 0.2), Vector3(5.6, 0, 1.4), "sohbet_el")
			adam(yi, o, _halk(yi, 4), yer(o, 5.6, 1.4), Vector3(5.3, 0, 0.2), "sohbet_dinle"),
		func() -> void: _davulcu(yi, o, -4.6, 4.2, Vector3(0, 0, -2)),
	]


static func _yay_sehpasi(o: Node3D, s: Vector3) -> void:
	var l: Array = []
	for sx: float in [-0.66, 0.66]:
		for sz: float in [-0.24, 0.24]:
			l.append([s + Vector3(sx, -0.03, sz), s + Vector3(sx, 1.42, -sz * 0.12), 0.032])
	l.append([s + Vector3(-0.82, 1.36, 0), s + Vector3(0.82, 1.38, 0), 0.034])
	l.append([s + Vector3(-0.7, 0.42, 0.17), s + Vector3(0.7, 0.42, 0.17), 0.024])
	Mutfak.direkler(o, l, Color("6e5238"), 32)
	var yay: Array = []
	for i in 4:      # yaylar kirişinden çıtaya asılı
		var p := s + Vector3(-0.48 + i * 0.32, 0.86, 0.1)
		var b := Basis(Vector3.UP, 0.25 - 0.16 * i)
		yay.append(Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(0.11, 0.29, 1.12)), p))
		Stage.rope(o, p + b * Vector3(0, 0.55, -0.13), p + b * Vector3(0, -0.55, -0.13), 0.0, 0.0035, Color("d8ceb0"))
	Mutfak.coklu(o, "silah/silah_yay", yay, {"duz": true})


static func _ok_sepeti(o: Node3D, p: Vector3) -> void:
	Mutfak.esya(o, "esya_sepet", p, Vector3(0.4, 0.42, 0.4), 30.0)
	var ok: Array = []
	for i in 11:
		var u := i * 2.4
		var r := 0.03 * sqrt(float(i))
		ok.append(Mutfak.direk(p + Vector3(cos(u) * r, 0.05, sin(u) * r), p + Vector3(cos(u) * r * 2.4, 0.84 + 0.02 * (i % 3), sin(u) * r * 2.4), 0.022, u))
	Mutfak.coklu(o, "esya_ok", ok)
	Mutfak.esya(o, "silah/silah_sadak", p + Vector3(0.36, 0.0, 0.16), Vector3(0.2, 0.6, 0.16), 20.0, {"ana": "y", "egim": Vector3(-12, 0, 0)})


## Kazan ortada. Mini oyun Kadri'yi, çırakları ve bekleyen askerleri kendi getirir: buradakiler o sırada çekilir.
static func _kazan(yi: Node3D, o: Node3D) -> Array[Callable]:
	var kazan := [Vector3.ZERO]      # kazan kurulunca yeri (sonradan sorulursa ışın kazanın üstüne değer)
	return [
		func() -> void:
			var p := yer(o, 0, 0)
			kazan[0] = p
			var cap: float = KAZAN["cap"]
			var agiz: float = KAZAN["ayak"] + cap * 0.74
			if Mutfak.kazan(o, p, cap, 20.0, KAZAN) == null:
				Props.solid_model(Props.model(o, "cauldron", p, 20.0, cap / 1.18))
			Mutfak.kati(o, Vector3(cap * 0.95, agiz, cap * 0.95), p + Vector3(0, agiz * 0.5, 0)),
		func() -> void:
			for q: Vector3 in [Vector3(-3.6, 0, -1.6), Vector3(-4.3, 0, -1.2), Vector3(-3.9, 0, -2.4)]:
				Mutfak.fici(o, yer(o, q.x, q.z), q.x * 90.0)
			Mutfak.cuval(o, yer(o, -4.6, 0.0), Vector3(0.55, 0.62, 0.5), 25.0)
			Mutfak.cuval(o, yer(o, -4.9, 0.6), Vector3(0.5, 0.55, 0.48), 80.0),
		func() -> void:
			# Kepçe kazanın ağzına dayalı, el göğüs hizasında
			var p: Vector3 = kazan[0]
			var d := KepceDaldir.durak(p, Vector3.FORWARD, KAZAN)
			var c := adam(yi, o, [{"coat": Color("9a8a6a"), "pants": Color("5a4a38"), "hat": "none", "mustache": true}, "osm_isci"],
				yer(o, d.x, d.z), Vector3.ZERO, "", false)
			var k := KepceDaldir.kur(o, p, Vector3.FORWARD, KAZAN)
			KepceDaldir.karistir(k, c)
			yi.yer_acan.append_array([c, k]),
		func() -> void:
			for i in 3:      # çorba sırası
				var k := adam(yi, o, _halk(yi, i), yer(o, 1.9 + i * 0.85, 1.0 + i * 0.5), Vector3.ZERO, ["sohbet_dinle", "sohbet_el", "sohbet_dinle"][i])
				yi.yer_acan.append(k),
		func() -> void: _oturan(yi, o, -5.4, 2.4, Vector3(0, 0, 0), 3),
	]


## Kazıklı ip halka; ortada talim arkadaşı, çevrede seyirci, usta ve davulcu. Giriş +Z.
static func _kilic(yi: Node3D, o: Node3D) -> Array[Callable]:
	return [
		func() -> void:
			var n := 10
			var p: Array[Vector3] = []
			for i in n:
				var a := TAU * i / n + PI * 0.5 + TAU / n * 0.5
				p.append(yer(o, cos(a) * HALKA, sin(a) * HALKA))
			for i in n:
				_cit(o, Talim.kazik(p[i], o, 90 + i), p[i], p[i] + Vector3(0, 1.12, 0))
				var b := p[(i + 1) % n]
				if (p[i].z + b.z) * 0.5 > HALKA * 0.85:
					continue
				var u := Vector3(0, 0.88, 0)
				_cit(o, Talim.ip(p[i] + u, b + u, o), p[i] + u, b + u)
				yi.ip_hatti.append([Vector2(p[i].x, p[i].z), Vector2(b.x, b.z)]),
		func() -> void:
			var r := Duelist.new(LEON if yi.taraf == "B" else HIZIR, "spathion" if yi.taraf == "B" else "kilij", 0.4, true)
			r.name_key = "SPK_LEON" if yi.taraf == "B" else "SPK_HIZIR_TAG"
			r.body.set_meta("spk", "SPK_LEON" if yi.taraf == "B" else "SPK_AZAP")
			r.drill = true
			r.practice = true
			r.max_hp = 99999.0
			r.hp = r.max_hp
			r.position = yer(o, 0.0, -0.9)
			r.set_meta("ev", r.position)
			o.add_child(r)
			TrainingYard.woodify(r.sword)
			yi.rakip = r,
		func() -> void:
			var u := adam(yi, o, [USTA_B if yi.taraf == "B" else USTA_O, "biz_asker" if yi.taraf == "B" else "osm_yeniceri"],
				yer(o, 3.0, -HALKA - 0.7), Vector3.ZERO)
			if yi.taraf != "B":
				u.set_meta("spk", "SPK_AZAPBASI"),
		func() -> void: _oturan(yi, o, -HALKA - 1.5, -1.2, Vector3.ZERO, 0),
		func() -> void:
			adam(yi, o, _halk(yi, 2), yer(o, HALKA + 1.0, 0.4), Vector3.ZERO, "sohbet_dinle")
			adam(yi, o, _halk(yi, 5), yer(o, HALKA + 0.9, 1.5), Vector3.ZERO),
		func() -> void:
			adam(yi, o, _halk(yi, 4), yer(o, HALKA + 1.5, -1.6), Vector3.ZERO, "sohbet_el")
			_davulcu(yi, o, -HALKA - 0.6, 3.0, Vector3.ZERO),
	]


static func _cit(o: Node3D, n: Node3D, a: Vector3, b: Vector3) -> void:
	n.add_to_group("cam_fence")
	n.set_meta("seg_a", a)
	n.set_meta("seg_b", b)
	if n.get_parent() == null:
		o.add_child(n)


## Kundaklı küçük top −Z'ye bakar; hedef saman yığını ve fıçılar. Malzemeleri (barut, tapa, gülle) oyun başında ekip getirir.
static func _top(yi: Node3D, o: Node3D) -> Array[Callable]:
	return [
		func() -> void:
			var g: Node3D = load("res://scripts/combat/top_isi.gd").kucuk_top(o, yer(o, 0, 0), 0.0, false)
			Mutfak.kati(o, Vector3(0.9, 1.0, 1.7), g.position + Vector3(0, 0.5, 0.1))
			yi.top = g,
		func() -> void:
			var h := yer(o, yi.top_hedef.x, yi.top_hedef.z)
			yi.top_hedef.y = h.y
			Talim.yigin(o, h, 2.6, 1.6, 2.6, 11)
			for i in 3:
				var q := yer(o, h.x - 1.4 + i * 1.3, h.z + 2.2 - 0.3 * (i % 2))
				Mutfak.fici(o, q, i * 70.0, 1.15),
		func() -> void:
			for i in 9:      # gülle yığını: altı, üç
				var kat := 0 if i < 6 else 1
				var s: int = [0, 0, 0, 1, 1, 2, 0, 0, 1][i]
				var t: int = [0, 1, 2, 0, 1, 0, 0, 1, 0][i]
				var q := yer(o, -3.6 + (t + s * 0.5 + kat * 0.5) * 0.23, 3.0 + (s + kat * 0.33) * 0.2)
				Mutfak.esya(o, "esya_gulle", q + Vector3(0, kat * 0.18, 0), Vector3.ONE * 0.22, i * 50.0)
			Mutfak.fici(o, yer(o, -4.4, 3.4), 20.0),
		func() -> void:
			var u := adam(yi, o, [{"coat": Color("8a2b22"), "pants": Color("3a2a1e"), "robe": Color("8a2b22"), "hat": "turban", "beard": true, "mustache": true}, "osm_esnaf"] if yi.taraf != "B" \
				else [USTA_B, "biz_asker"], yer(o, 2.9, 4.0), Vector3(0, 0, -6))
			u.set_meta("usta", true),
		func() -> void: _oturan(yi, o, -5.6, 5.4, Vector3(0, 0, -20), 1),
		func() -> void:
			adam(yi, o, _halk(yi, 0), yer(o, 4.3, 5.4), Vector3(0, 0, -20), "sohbet_dinle")
			adam(yi, o, _halk(yi, 3), yer(o, 5.2, 4.9), Vector3(0, 0, -20), "sohbet_el")
			_davulcu(yi, o, -3.0, 6.6, Vector3(0, 0, -10)),
	]


## Tüfek alanı: alçak atış korkuluğu, 14–30 m'de beş saman hedef, arkada kurşun tutan saman seti.
static func _tufek(yi: Node3D, o: Node3D) -> Array[Callable]:
	return [
		func() -> void:
			var l: Array = []
			for i in 4:
				var p := yer(o, -2.7 + i * 1.8, 1.5)
				l.append([p - Vector3(0, 0.2, 0), p + Vector3(0, 0.82, 0), 0.05])
			l.append([yer(o, -2.9, 1.5, 0.78), yer(o, 2.9, 1.5, 0.80), 0.045])
			Mutfak.direkler(o, l, Color("6e5238"), 21)
			Mutfak.kati(o, Vector3(5.8, 0.9, 0.14), yer(o, 0, 1.5, 0.45)),
		func() -> void:
			for i in 5:
				var h := Hedef.new()
				h.position = yer(o, [-4.2, 3.4, -1.2, 5.6, 1.4][i], [-13.0, -15.5, -19.0, -23.0, -28.0][i])
				o.add_child(h)
				Talim.hedef(h, Vector3.ZERO, 5 + i)
				yi.hedefler.append(h),
		func() -> void:
			for i in 3:
				Talim.yigin(o, yer(o, -5.2 + i * 5.2, -32.0 - (i % 2)), 3.1, 1.1, 2.4, 20 + i),
		func() -> void:
			GModel.koy(o, "ordugah_tezgah", yer(o, 3.9, 2.6), 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 0.9}))
			Mutfak.fici(o, yer(o, 5.3, 2.5), 60.0)
			adam(yi, o, _halk(yi, 2), yer(o, 2.1, 2.9), Vector3(3.9, 0, 4.6)),      # usta: tezgâhın solunda, atıcıya dönük, hattın dışında
		func() -> void: _oturan(yi, o, -4.9, 3.6, Vector3(0, 0, -18), 0),
		func() -> void: _davulcu(yi, o, -2.9, 5.6, Vector3(0, 0, -10)),
	]


## Tezgâh ve satıcı. Mini oyun satıcının kopyasını aynı yere koyar: buradaki o sırada çekilir. Müşteri +Z yanında.
static func _pazarlik(yi: Node3D, o: Node3D) -> Array[Callable]:
	return [
		func() -> void:
			var k := _grup(o, "Tezgah")
			k.position = yer(o, -0.75, -0.55)
			if yi.satici == "urban":
				GModel.koy(k, "ordugah_tezgah", Vector3.ZERO, 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.0, "gomme": 0.0}))      # ayağı yerde: üstü 0,74 (6 cm gömülünce gülleler havada kalıyordu)
				for i in 7:
					var r := 0.15 + 0.035 * ((i * 2) % 3)
					Mutfak.esya(k, "esya_gulle", Vector3(-0.6 + (i % 4) * 0.27 + 0.13 * float(i / 4), 0.735, 0.12 - 0.26 * float(i / 4)), Vector3.ONE * r, i * 70.0)
				Mutfak.golgelik(k, Vector3(0, 0, -0.1), Vector2(2.4, 1.7), Color("8a3a2a"), 1.0, 4)
			else:
				Mutfak.tezgah_kur(k, Color("2f5a6a"), "kap", 4)
				for i in 3:
					Mutfak.fici(k, Vector3(-2.0 - 0.1 * (i % 2), 0, -0.7 + i * 0.75), i * 60.0)
			Mutfak.kati(o, Vector3(2.0, 0.8, 0.8), k.position + Vector3(0, 0.4, 0)),
		func() -> void:
			# Satıcının kendisi bölümde yoksa tezgâhın başında odur (oyun da onu bulur, E'de adam değişmez); varsa yerine
			# bakan bir esnaf durur, oyunda satıcı tezgâhına gelir
			var k: String = MiniGameHaggle.M[yi.satici]["spk"]
			var kendisi: bool = yi._hud != null and yi._hud.find_speaker(k) == null
			var s := adam(yi, o, [{"coat": Color("7a5a38"), "pants": Color("3a2a1e"), "hat": "turban", "mustache": true, "beard": true}, "osm_esnaf"],
				yer(o, 1.35, 0.0), Vector3(1.35, 0, 3.0), "", false, k if kendisi else "")
			if not kendisi:
				yi.yer_acan.append(s),
		func() -> void:
			adam(yi, o, _halk(yi, 1), yer(o, -2.4, 2.6), Vector3(-1.3, 0, 3.1), "sohbet_el")
			adam(yi, o, _halk(yi, 3), yer(o, -1.3, 3.1), Vector3(-2.4, 0, 2.6), "sohbet_dinle"),
	]

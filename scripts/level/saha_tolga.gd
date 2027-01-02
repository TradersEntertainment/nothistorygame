extends RefCounted
## Bölüm 7: Nihat'ın aradığı Tolga, bölüm boyunca işinin başında. Eskiden yalnız doğru rapordan sonra, ekran kararınca beliriyordu;
## elinde iş de yoktu. Hologramın elindeki eşya ve hareketi de burada: sözde ne anlatılıyorsa onu yapar. class_name YOK: preload ile.

const Mutfak := preload("res://scripts/level/mutfak.gd")

## Yol -> [yeri, baktığı yer]. İzden 9-12 m ötede, tanıkların önünden görünmez: mutfakta taş ocağın arkası, Tercüman çadırının ardı,
## fırının ağzı, pazar tezgâhlarının arkası
const YER := {
	"kitchen": [Vector3(-14.9, 0, -13.55), Vector3(-14.9, 0, -11.7)],
	"tent": [Vector3(16.8, 0, -12.2), Vector3(13.6, 0, -13.4)],
	"artillery": [Vector3(-6.7, 0, -24.2), Vector3(-8.2, 0, -22.7)],
	"market": [Vector3(-6.0, 0, 20.4), Vector3(-7.4, 0, 21.0)],
}


static func kur(kok: Node3D, loc: String, kilik: Dictionary, ek: String) -> Person:
	var yer: Vector3 = YER[loc][0]
	var bak: Vector3 = YER[loc][1]
	yer.y = CampDay.height(yer.x, yer.z)
	bak.y = CampDay.height(bak.x, bak.z)
	var t := Person.new(kilik)
	t.position = yer
	t.rotation.y = atan2(bak.x - yer.x, bak.z - yer.z)
	t.set_meta("spk", "SPK_TOLGA")
	t.set_meta("no_talk", true)
	t.set_meta("no_rally", true)
	kok.add_child(t)
	t.remove_from_group("persons")      # rapora dek tanık sayılmaz, kalabalık ona dönmez
	var on := (bak - yer).normalized()
	match loc:
		"kitchen":      # ocaktaki tencereyi karıştırır
			# Önünde yerde, ağzı bel hizasında açık kazan (kepçe omuz hizasındaki kapalı tencerenin yanında havayı karıştırıyordu)
			var kz := yer + on * 0.8
			if Mutfak.kazan(kok, kz, 0.72, 35.0, {"ayak": 0.26, "icerik": Color("b98a4a")}) != null:
				Mutfak.kati(kok, Vector3(0.7, 0.8, 0.7), kz + Vector3(0, 0.4, 0))
			t.give_tool("ladle", {"activity": "stir"})
			_ruzgarlik(kok)
		"tent":      # kütükte oturur, elinde Lütfi'ye gösterdiği şey
			if GModel.koy(kok, "edirne_kutuk_tabure", yer - on * 0.1, 25.0, {"ayak": Vector2(0.5, 0.5), "boy": 0.43, "kat": "ahsap"}) == null:
				Props.cyl(kok, 0.25, 0.43, yer - on * 0.1 + Vector3(0, 0.215, 0), Color("8a6440"), Vector3.ZERO, 10)
			t.set_activity("otur_tabure")      # "sit" kütüğün önünde, yerden bir karış yukarıda çömelmiş gibi bırakıyordu
			# Eşya, oturuş yerine geldikten sonra eline verilir: aynı anda verilince tutuş kilidi oturuşu başlatmıyor, kütüğün
			# içinde ayakta duruyordu
			kok.get_tree().create_timer(1.4, false).timeout.connect(func() -> void:
				if not is_instance_valid(t):
					return
				if ek == "":
					t.hold_item(Items.open_book(), true)
				else:
					t.hold_item(Items.build(ek.trim_prefix("_").to_lower()), false, false))
		"artillery":      # fırına kömür atar, kulakları pamuklu
			var y := yer + on * 1.0
			var r := RandomNumberGenerator.new()
			r.seed = 77
			for i in 26:
				var a := r.randf() * TAU
				var u := sqrt(r.randf()) * 0.42
				Props.ball(kok, r.randf_range(0.05, 0.085), y + Vector3(cos(a) * u, 0.04 + 0.16 * (1.0 - u / 0.42), sin(a) * u), Color("1c1a19").lightened(r.randf() * 0.06), Vector3(1.0, 0.8, 1.1), 5)
			t.give_tool("shovel", {"activity": "dig"})
		"market":      # müşterisine poliçeyi gösterir
			var m := Person.new({"coat": Color("6a4a5a"), "pants": Color("3a2a1e"), "robe": Color("6a4a5a"), "hat": "turban", "mustache": true, "beard": true})
			m.set_meta("gderi_tip", "osm_isci")
			m.set_meta("no_talk", true)
			m.position = yer + on * 1.35
			m.rotation.y = t.rotation.y + PI
			kok.add_child(m)
			t.hold_item(Handover.card_model("sigorta") if ek == "kart" else _police(), false, false)
			m.look_target = t
	return t


## Mutfağın arkasındaki rüzgârlık: tentenin arka kirişinden sarkan yelken bezi. Kadri "yamağım yok" derken Tolga tam onun arkasında,
## ortada karıştırıyordu: tezgâhtan görünmez, arkaya dolaşan görür
static func _ruzgarlik(kok: Node3D) -> void:
	var c := Vector3(-13.0, 0, -8.0)
	var z := c.z - 2.0
	Mutfak.kati(kok, Vector3(3.0, 2.5, 0.12), Vector3(-14.4, 1.35, z))
	for i in 3:
		var x := -15.4 + i * 1.0
		load("res://scripts/level/camasir.gd").asili(kok, Vector3(x, 3.1, z), 1.06, 2.75, Color("c9b894").darkened(0.05 * (i % 2)), 3)


static func _police() -> Node3D:
	var n := Node3D.new()
	Props.box(n, Vector3(0.21, 0.29, 0.004), Vector3.ZERO, Color("f4f1ea"))
	Props.box(n, Vector3(0.21, 0.035, 0.005), Vector3(0, 0.12, 0), Color("1f4f8a"))
	for k in 7:
		Props.box(n, Vector3(0.15, 0.004, 0.005), Vector3(-0.01, 0.07 - k * 0.025, 0), Color("8a8f98"))
	Props.strip_outlines(n)
	return n


## Pazarda müşteriye anlatırken ara sıra el hareketi; öbürlerinin işi kendi kendine sürer
static func isle(t: Person, loc: String, sayac: int) -> void:
	if loc == "market" and is_instance_valid(t) and not t.talking:
		t.emote(["point", "shrug", "nod"][sayac % 3])


## Oyuncu onu gerçekten görüyor mu: kadrajın ortasına yakın, arada katı bir şey yok
static func gorunur(player: Player, t: Person, uzak: float, oturan: bool) -> bool:
	var goz := player.camera.global_position
	var bas := t.global_position + Vector3(0, 1.05 if oturan else 1.5, 0)
	var d := bas - goz
	if d.length() > uzak or (-player.camera.global_transform.basis.z).dot(d.normalized()) < cos(deg_to_rad(20.0)):
		return false
	var sp := player.get_world_3d().direct_space_state
	for dy: float in [0.0, -0.45]:
		var q := PhysicsRayQueryParameters3D.create(goz, bas + Vector3(0, dy, 0))
		q.exclude = [player.get_rid()]
		var h := sp.intersect_ray(q)
		if not h.is_empty() and (h["position"] as Vector3).distance_to(bas + Vector3(0, dy, 0)) > 0.7:
			return false
	return true


## Hologramın elindeki eşya ve hareketi (sözün anlattığı): [model, hareket]
static func holo_isi(loc: String, ek: String, kanit: bool) -> Array:
	match loc:
		"kitchen":
			if kanit:
				return [Items.build("lighter"), "yak"] if ek == "_FIRE" else [Items.build("chickpeas"), "dok"]
		"tent":
			if ek == "_THERMOS" or ek == "_COLOGNE":
				return [Items.build(ek.trim_prefix("_").to_lower()), "dok"]
			return [Items.open_book(), "salla"]
		"artillery":
			return {"_LIGHTER": [Items.build("lighter"), "yak"], "_PHONE": [Items.build("phone"), "goster"], "_CUBE": [Items.build("cube"), "cevir"]}.get(ek, [Items.build("tape"), "sar"])
		"market":
			return [_police(), "goster"]
		"outside":
			var b := Node3D.new()      # sırığa bağlı havlu, elden tutulur
			var p: Node3D = load("res://scripts/chapter8y_towel.gd").pole_model(0.05)
			b.add_child(p)
			return [b, "salla"]
	return []


## Eşyanın hareketi: döker, sallar, sarar, yakar, gösterir
static func oynat(holo: Person, m: Node3D, tur: String) -> void:
	if not is_instance_valid(m) or tur == "cevir":
		return
	var tw := holo.create_tween().set_loops(2).set_trans(Tween.TRANS_SINE)
	match tur:
		"dok":
			tw.tween_property(m, "rotation:x", 1.9, 0.45)
			tw.tween_property(m, "rotation:x", 2.1, 0.5)
			tw.tween_property(m, "rotation:x", 0.0, 0.4)
		"salla":
			for i in 2:
				tw.tween_property(m, "rotation:z", 0.42, 0.28)
				tw.tween_property(m, "rotation:z", -0.42, 0.4)
			tw.tween_property(m, "rotation:z", 0.0, 0.2)
		"sar":
			for i in 8:
				var a := (i + 1) * TAU / 4.0
				tw.tween_property(m, "position", Vector3(sin(a) * 0.09, cos(a) * 0.09, 0.0), 0.17).set_trans(Tween.TRANS_LINEAR)
			tw.tween_property(m, "position", Vector3.ZERO, 0.15)
		"yak":
			tw.tween_property(m, "position:z", 0.14, 0.4)
			tw.tween_property(m, "position:y", -0.08, 0.3)
			tw.tween_property(m, "position", Vector3.ZERO, 0.5)
		_:
			tw.tween_property(m, "position:z", 0.12, 0.4)
			tw.tween_interval(0.6)
			tw.tween_property(m, "position:z", 0.0, 0.4)

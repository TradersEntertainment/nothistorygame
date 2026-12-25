extends RefCounted
## Galata rıhtımının kıyısı (Bölüm 10g): kuruyan balık ağı, ağ yığını başında çalışan denizci, gemiye binecek denk ve
## sandıklar, halat kangalları, balık sepetleri, çapa, amforalar, martılar. Eskiden tezgâhlarla su arası bomboş taştı.
## Kıyı şeridi z −1,2…1,1; yürüyüş yolu (z < −1,5) ve iskele önü (x 14…24) açık kalır. class_name yok, preload ile.

const Mutfak := preload("res://scripts/level/mutfak.gd")


static func kur(g: Node3D) -> void:
	if not Mutfak.acik():
		return
	var D: GDScript = load("res://scripts/level/donanma.gd")
	var k := Node3D.new()
	k.name = "RihtimKiyisi"
	g.add_child(k)
	# Kuruyan ağ: iki çatal ayak arasında sırık
	var a := Vector3(-4.0, 1.82, 0.72)
	var b := Vector3(-0.5, 1.86, 0.62)      # x 0'daki rıhtım babasına değmesin
	var ay: Array = []
	for u: Vector3 in [a, b]:
		for s: float in [-1.0, 1.0]:
			ay.append([Vector3(u.x + 0.03 * s, 0.0, u.z + 0.36 * s), Vector3(u.x - 0.02 * s, u.y + 0.16, u.z - 0.06 * s), 0.036])
	Mutfak.direkler(k, ay, Color("6e5236"), 91)
	D.call("balik_agi", k, a, b, 1.25, 3)
	for u: Vector3 in [a, b]:
		Mutfak.kati(k, Vector3(0.2, 1.8, 0.8), Vector3(u.x, 0.9, u.z))
	# Ağın başında oturan denizci: ağ mekiği yontuyor; yanında ağ yığını ve sepet
	D.call("ag_yigini", k, Vector3(1.75, 0.0, 0.35), Vector3(1.15, 0.42, 0.8), 5)
	var o := Vector3(0.95, 0, -0.35)
	Mutfak.sandik(k, o + Vector3(0, 0, -0.03), Vector3(0.62, 0.36, 0.42), 6.0)
	var de := Person.new({"coat": Color("4a5a6a"), "pants": Color("3a3a3a"), "hat": "none", "mustache": true, "skin": Color("c89070")})
	de.set_meta("gderi_tip", "venedik_denizci")
	de.set_meta("no_chat", true)
	de.set_meta("no_yield", true)
	de.position = o
	de.rotation.y = PI - 0.35
	k.add_child(de)
	de.set_activity("whittle")
	D.call("balik_sepeti", k, Vector3(-11.9, 0, -0.35), 2)
	D.call("balik_sepeti", k, Vector3(-11.25, 0, 0.05), 5)
	# Gemiye binecek yük: denkler, çuvallar, sandık
	D.call("balya_yigini", k, Vector3(11.6, 0, 0.35), 2, 2, 1, Color("c9b48c"))
	D.call("balya_yigini", k, Vector3(11.3, 0.5, 0.5), 1, 1, 1, Color("b89a78"))
	Mutfak.kati(k, Vector3(2.0, 0.55, 1.2), Vector3(11.6, 0.27, 0.35))
	Mutfak.kati(k, Vector3(1.0, 0.5, 0.6), Vector3(11.3, 0.75, 0.5))
	Mutfak.sandik(k, Vector3(10.22, 0, 0.45), Vector3(0.7, 0.5, 0.52), -4.0)
	Mutfak.cuval(k, Vector3(12.95, 0, -0.35), Vector3(0.6, 0.62, 0.5), 25.0)
	Mutfak.cuval(k, Vector3(10.35, 0, -0.45), Vector3(0.56, 0.52, 0.5), 80.0, Color(0.84, 0.74, 0.6))
	# Yükü taşıyan hamal, denklerin başında sayan tayfa: yüz yüze (limanda yük taşıyan kimse yoktu)
	var kisi: Array = [
		[{"coat": Color("8a6a4a"), "pants": Color("3a2a1e"), "hat": "none", "mustache": true, "skin": Color("c89070")}, "venedik_denizci", Vector3(12.2, 0, -1.75), Vector3(10.7, 0, -1.2), "sack"],
		[{"coat": Color("5a6a4a"), "pants": Color("3a3a3a"), "hat": "turban", "beard": true}, "osm_isci", Vector3(10.75, 0, -1.3), Vector3(12.2, 0, -1.75), ""]]
	for q: Array in kisi:
		var p := Person.new(q[0])
		p.set_meta("gderi_tip", q[1])
		p.set_meta("no_chat", true)
		p.set_meta("no_yield", true)
		p.position = q[2]
		p.rotation.y = atan2((q[3] as Vector3).x - (q[2] as Vector3).x, (q[3] as Vector3).z - (q[2] as Vector3).z)
		k.add_child(p)
		if q[4] != "":
			p.carry(q[4])
		else:
			p.set_activity("sohbet_el")
	# Taş hep aynı kuruluktaydı: kıyıya vuran suyun ıslağı, küplerden sızan yağ, çuvaldan dökülen tahıl
	var is_: Array = []
	var rn := RandomNumberGenerator.new()
	rn.seed = 10
	for i in 26:
		var x := -26.0 + i * 2.1 + rn.randf_range(-0.7, 0.7)
		is_.append([Vector3(x, 0.006 + i * 0.0002, rn.randf_range(0.55, 1.0)), Vector2(rn.randf_range(1.6, 3.4), rn.randf_range(0.7, 1.5)), Color(0.11, 0.1, 0.09, rn.randf_range(0.34, 0.55)), rn.randf_range(-0.2, 0.2)])
	for u: Vector3 in [Vector3(-3.0, 0, 0.7), Vector3(-1.6, 0, 0.75), Vector3(-11.6, 0, -0.2), Vector3(1.75, 0, 0.3)]:      # ağın ve sepetin damlattığı su
		is_.append([u + Vector3(0, 0.012, 0), Vector2(1.7, 1.1), Color(0.1, 0.09, 0.08, 0.5), rn.randf() * 3.0])
	is_.append([Vector3(9.35, 0.012, -0.72), Vector2(0.9, 0.7), Color(0.16, 0.09, 0.05, 0.5), 0.4])
	load("res://scripts/level/karadan_kit.gd").lekeler(k, is_)
	Mutfak.tane_dokuntu(k, Vector3(10.4, 0.004, -0.86), 0.34, 0.035, Color("c9a860"), 12)
	# Amforalar denklere yaslı; yerde çapa; babaların dibinde halat
	var Gemi: GDScript = load("res://scripts/level/gemi.gd")
	var ag: RefCounted = Gemi.get("Ag").new()
	for i in 4:
		D.call("amfora", ag, Vector3(8.28 + i * 0.42, 0.06, 0.32 - 0.02 * (i % 2)), i * 1.3, 0.92 + 0.05 * (i % 3), [Color("b5794c"), Color("a86e48"), Color("bd8a5e")][i % 3], 3.0)
	D.call("amfora", ag, Vector3(9.35, 0.2, -0.72), -1.15, 0.94, Color("a86e48"), 90.0)      # biri samanın üstünde yatık
	# Sivri dipli küp kendi kendine durmaz: belinden tutan iki sıra ray, aralarında bölme çıtası, dibinde kalas ve saman
	var sh: Array = []
	for z: float in [0.05, 0.6]:
		sh.append([Vector3(7.98, 0.46, z), Vector3(9.84, 0.46, z), 0.034])
		sh.append([Vector3(8.0, 0.12, z), Vector3(9.82, 0.12, z), 0.028])
		for x: float in [8.04, 9.78]:
			sh.append([Vector3(x, 0, z), Vector3(x, 0.62, z), 0.04])
	for i in 5:
		sh.append([Vector3(8.07 + i * 0.42, 0.49, 0.0), Vector3(8.07 + i * 0.42, 0.49, 0.65), 0.022])
	Mutfak.direkler(k, sh, Color("6e5438"), 92)
	Mutfak.esya(k, "esya_kalas", Vector3(8.91, 0.0, 0.32), Vector3(1.7, 0.06, 0.3), 0.0, {"ana": "", "ton": Color(0.72, 0.6, 0.48)})
	Mutfak.kati(k, Vector3(1.9, 0.9, 0.6), Vector3(8.9, 0.45, 0.32))
	Nature.ground_detail(k, Rect2(8.0, -1.1, 2.0, 1.75), "straw", 34.0, 93, func(_x: float, _z: float) -> float: return 0.005)
	D.call("capa", ag, Transform3D(Basis(Vector3.UP, 1.9), Vector3(5.2, -0.02, 0.1)), 0.9)
	Gemi.call("_koy", k, ag, Gemi.call("_iki_yuz"), "RihtimYuku")
	for q: Array in [[Vector3(6.75, 0, -0.05), 0.34, 4, 1.0], [Vector3(-7.2, 0, 0.75), 0.3, 3, 2.6], [Vector3(25.1, 0, 0.35), 0.38, 5, 0.3], [Vector3(-24.9, 0, 0.45), 0.32, 4, 4.0]]:
		D.call("kangal", k, q[0], q[1], q[2], 0.04, Color("b09466"), q[3])
	preload("res://scripts/level/kus_suru.gd").kur(k, [Vector3(3.6, 0, 0.3), Vector3(4.2, 0, -0.35), Vector3(-5.4, 0, 0.2), Vector3(-10.4, 0, -0.1)], {"tur": "marti", "seed": 6, "kacis": Vector3(0, 0, 1)})

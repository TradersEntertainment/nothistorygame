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
	Mutfak.sandik(k, Vector3(9.75, 0, 0.45), Vector3(0.95, 0.56, 0.6), -8.0)
	Mutfak.cuval(k, Vector3(12.95, 0, -0.35), Vector3(0.6, 0.62, 0.5), 25.0)
	Mutfak.cuval(k, Vector3(10.35, 0, -0.45), Vector3(0.56, 0.52, 0.5), 80.0, Color(0.84, 0.74, 0.6))
	# Amforalar denklere yaslı; yerde çapa; babaların dibinde halat
	var Gemi: GDScript = load("res://scripts/level/gemi.gd")
	var ag: RefCounted = Gemi.get("Ag").new()
	for i in 4:
		D.call("amfora", ag, Vector3(8.35 + i * 0.36, 0.0, 0.3 - 0.05 * (i % 2)), i * 1.3, 0.92 + 0.05 * (i % 3), [Color("b5794c"), Color("a86e48"), Color("bd8a5e")][i % 3], 9.0)
	Mutfak.direkler(k, [[Vector3(8.1, 0.62, 0.52), Vector3(9.72, 0.62, 0.52), 0.035], [Vector3(8.16, 0, 0.56), Vector3(8.16, 0.72, 0.54), 0.04],
		[Vector3(9.2, 0, 0.6), Vector3(9.2, 0.72, 0.54), 0.04]], Color("5f4830"), 92)
	D.call("capa", ag, Transform3D(Basis(Vector3.UP, 1.9), Vector3(5.2, -0.02, 0.1)), 0.9)
	Gemi.call("_koy", k, ag, Gemi.call("_iki_yuz"), "RihtimYuku")
	for q: Array in [[Vector3(6.75, 0, -0.05), 0.34, 4, 1.0], [Vector3(-7.2, 0, 0.75), 0.3, 3, 2.6], [Vector3(25.1, 0, 0.35), 0.38, 5, 0.3], [Vector3(-24.9, 0, 0.45), 0.32, 4, 4.0]]:
		D.call("kangal", k, q[0], q[1], q[2], 0.04, Color("b09466"), q[3])
	preload("res://scripts/level/kus_suru.gd").kur(k, [Vector3(3.6, 0, 0.3), Vector3(4.2, 0, -0.35), Vector3(-5.4, 0, 0.2), Vector3(-10.4, 0, -0.1)], {"tur": "marti", "seed": 6, "kacis": Vector3(0, 0, 1)})

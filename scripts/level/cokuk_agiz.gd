extends RefCounted
## ÇÖKÜK AĞIZ: çatısı inmiş ya da yanmış yapının kapısını, penceresini, cumbasını yanık kirişler, moloz ve dumanla kapatır;
## içerisi seçilmez, içeri girilmez.
## Kurulum:  CokukAgiz.kur(host, Transform3D yer, {"en": 2.0, "boy": 2.4})      # yer: eşiğin ortası, yerel x ağzın eni, +z dışarısı
## Ayarlar:  VARSAYILAN tablosu.

const Kir := preload("res://scripts/level/kir_esya.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const VARSAYILAN := {
	"en": 2.0, "boy": 2.4,
	"yigin": 0.55,         # molozun boyu (ağzın boyuna oran)
	"derin": 1.1,          # molozun içeri uzandığı yarı derinlik (m)
	"tas": 70, "kalin": 0.15,
	"kiris_renk": Color("241d19"), "moloz_renk": Color("4b4038"),
	"duman": 0.7,          # 0: tütmez
	"kati": true, "tohum": 7,
}
## Çapraz düşmüş kirişler: iki ucu ağza oranla (x −0,5…0,5 · y 0…1), z metre
const KIRIS := [
	[Vector3(-0.47, 0.02, 0.08), Vector3(0.3, 0.93, -0.3)], [Vector3(0.46, 0.05, 0.02), Vector3(-0.24, 0.82, -0.4)],
	[Vector3(-0.2, 0.3, 0.12), Vector3(0.47, 0.56, -0.12)], [Vector3(-0.47, 0.64, -0.12), Vector3(0.45, 0.75, -0.24)],
	[Vector3(-0.36, 0.34, -0.42), Vector3(-0.28, 0.99, -0.3)], [Vector3(0.12, 0.4, -0.5), Vector3(0.42, 0.98, -0.34)],
	[Vector3(-0.44, 0.86, -0.34), Vector3(0.2, 0.62, -0.5)],
]


static func kur(host: Node3D, yer: Transform3D, ayar := {}) -> Node3D:
	var a := VARSAYILAN.merged(ayar, true)
	var en: float = a["en"]
	var boy: float = a["boy"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a["tohum"])
	var kok := Node3D.new()
	kok.name = "CokukAgiz"
	kok.transform = yer
	host.add_child(kok)
	# Moloz: ortada yüksek, iki yanda alçalan üç tümsek; taşı ve tuğlası tümseğin yüzünde
	var h: float = boy * float(a["yigin"])
	var dip: float = a["derin"]
	var tum: Array = [[Vector3(0, 0, -dip * 0.62), Vector2(en * 0.6, dip), h, rng.randf_range(-0.2, 0.2), a["moloz_renk"]],
		[Vector3(-en * 0.24, 0, -dip * 0.3), Vector2(en * 0.34, dip * 0.62), h * 0.62, 0.3, (a["moloz_renk"] as Color).lightened(0.05)],
		[Vector3(en * 0.27, 0, -dip * 0.34), Vector2(en * 0.3, dip * 0.6), h * 0.5, -0.4, (a["moloz_renk"] as Color).darkened(0.08)]]
	Kir.tumsekler(kok, tum, int(a["tohum"]))
	var ser: Array = []
	for k in int(a["tas"]):
		var t: Array = tum[k % 3]
		var r: Vector2 = t[1]
		var ac := rng.randf() * TAU
		var u := sqrt(rng.randf()) * 0.9
		var p: Vector3 = (t[0] as Vector3) + Vector3(cos(ac) * u * r.x, 0, sin(ac) * u * r.y)
		if absf(p.x) < en * 0.48:
			ser.append([p + Vector3(0, Kir.tumsek_h(u) * float(t[2]), 0), rng.randf_range(0.07, 0.24), k % 3 != 0])
	Moloz.serp(kok, ser, rng, "Agiz_Moloz")
	var kl: Array = []
	for q: Array in KIRIS:
		var p0 := Vector3((q[0] as Vector3).x * en, (q[0] as Vector3).y * boy, (q[0] as Vector3).z)
		var p1 := Vector3((q[1] as Vector3).x * en, (q[1] as Vector3).y * boy, (q[1] as Vector3).z)
		var x := (p1 - p0).normalized()
		var z := x.cross(Vector3.UP).normalized()
		var kal: float = float(a["kalin"]) * rng.randf_range(0.8, 1.15)
		kl.append([Transform3D(Basis(x * p0.distance_to(p1), z.cross(x) * kal, z * kal * 0.85), (p0 + p1) * 0.5),
			(a["kiris_renk"] as Color).lightened(rng.randf() * 0.06)])
	Mutfak.kalaslar(kok, kl)
	if float(a["duman"]) > 0.0:
		Vfx.smolder(kok, Vector3(0, boy * 0.7, -0.35), float(a["duman"]), true, true)
	if a["kati"]:
		Mutfak.kati(kok, Vector3(en, boy, 0.5), Vector3(0, boy * 0.5, -0.3)).set_meta("no_climb", true)
	return kok

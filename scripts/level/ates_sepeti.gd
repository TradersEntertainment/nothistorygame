extends RefCounted
## AtesSepeti: duvardan çıkan demir kola zincirle asılı ateş sepeti (sur, kule, avlu, iskele gece ışığı); alevi ve ışığı hazır.
## Kurulum: AtesSepeti.kur(parent, Vector3(kolun ucu), inis_m, {ayar}) -> OmniLight3D (kökü: isik.get_parent())
##   Kol duvardan ucuna uzanır; sepet ucundan inis_m aşağıda sallanır. Işıkta "base" meta'sı var: titretme listesine eklenebilir.
## Ayarlar: disa (duvardan dışarı yatay yön), kol (kol boyu, m), demir, odun, isik (renkler), enerji, menzil, alev (boy çarpanı)

const AYAR := {"disa": Vector3(0, 0, 1), "kol": 1.25, "demir": Color("2c2a2a"), "odun": Color("3a2a1c"), "isik": Color("ff9a40"),
	"enerji": 2.2, "menzil": 6.5, "alev": 1.0}
const ASKI := 0.62                                             # zincirin bağlandığı halka, sepetin dibinden (m)
const CEMBER := [[0.3, 0.21], [0.16, 0.19], [0.03, 0.14]]      # yükseklik, yarıçap
const CUBUK := 8
const ODUN := 5


static func kur(parent: Node3D, uc: Vector3, inis: float, ayar := {}) -> OmniLight3D:
	var a := AYAR.merged(ayar, true)
	var demir: Color = a["demir"]
	# Kolun ve payandanın çerçevesi: yerel +z duvardan dışarı
	var d: Vector3 = (a["disa"] as Vector3).normalized()
	var kol := Node3D.new()
	parent.add_child(kol)
	kol.transform = Transform3D(Basis(Vector3.UP.cross(d), Vector3.UP, d), uc)
	var boy := float(a["kol"])
	Props.cyl(kol, 0.03, boy, Vector3(0, 0, 0.07 - boy * 0.5), demir, Vector3(90, 0, 0), 6)
	Props.cyl(kol, 0.022, boy * 0.64, Vector3(0, -boy * 0.24, 0.07 - boy * 0.5), demir, Vector3(-52, 0, 0), 6)
	Stage.chain(kol, Vector3(0, -0.02, 0), Vector3(0, ASKI - inis, 0), 0.0, 0.07, demir, 0.2)
	var k := Node3D.new()
	k.name = "AtesSepeti"
	kol.add_child(k)
	k.position = Vector3(0, -inis, 0)
	for i in 3:      # üç askı halkaya iner
		var t := TAU * i / 3.0
		_cubuk(k, Vector3(cos(t) * 0.2, 0.3, sin(t) * 0.2), Vector3(0, ASKI, 0), 0.008, demir)
	for h: Array in CEMBER:
		var tm := TorusMesh.new()
		tm.inner_radius = float(h[1]) - 0.012
		tm.outer_radius = float(h[1]) + 0.012
		tm.rings = 16
		tm.ring_segments = 5
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = Props.mat(demir)
		k.add_child(mi)
		mi.position.y = float(h[0])
	for i in CUBUK:
		var t := TAU * i / float(CUBUK)
		_cubuk(k, Vector3(cos(t) * 0.13, 0.0, sin(t) * 0.13), Vector3(cos(t) * 0.21, 0.32, sin(t) * 0.21), 0.009, demir)
	for i in ODUN:
		var t := TAU * i / float(ODUN) + 0.4
		Props.cyl(k, 0.028, 0.34, Vector3(cos(t) * 0.06, 0.16, sin(t) * 0.06), a["odun"], Vector3(18.0 * sin(t), 0, -18.0 * cos(t)), 6)
	Flame.add(k, Vector3(0, 0.2, 0), 0.42 * float(a["alev"]), 0.7 * float(a["alev"]))
	var l := OmniLight3D.new()
	l.light_color = a["isik"]
	l.light_energy = float(a["enerji"])
	l.omni_range = float(a["menzil"])
	l.set_meta("base", l.light_energy)
	k.add_child(l)
	l.position = Vector3(0, 0.55, 0.15)
	return l


static func _cubuk(k: Node3D, p: Vector3, q: Vector3, r: float, renk: Color) -> void:
	var c := Props.cyl(k, r, p.distance_to(q), (p + q) * 0.5, renk, Vector3.ZERO, 5)
	c.quaternion = Quaternion(Vector3.UP, (q - p).normalized())

extends RefCounted
## İp sargısı: ağaca sıkı sarılmış, sarımları birbirine değen ip; iki ağacın kesiştiği yerde çapraz dolanan bağ; düğüm ve sarkan iki uç.
## Kur: IpSargi.kur(host, yer) → yer: sargının ortası (Vector3 ya da Array; dizide hepsi tek ağ olur)
##      IpSargi.capraz(host, yer) → kesişen iki ağacın köşelerinden geçen iki çapraz dolam · IpSargi.dugum(host, yer) → düğüm ve uçları
## Ayar: r (sarılan ağacın yarıçapı) · eksen (ağacın yönü) · sarim (kaç dolam) · ip (ipin yarıçapı) · renk · faz (rad)
##       kiris (çaprazda öbür ağacın yönü × yarı kalınlığı) · on (düğümün baktığı yön) · uc (sarkan uçların boyu, 0: uçsuz)

const AYAR := {"r": 0.06, "eksen": Vector3.UP, "sarim": 4, "ip": 0.011, "renk": Color("a88f62"), "faz": 0.0,
	"kiris": Vector3(0.05, 0, 0), "on": Vector3.BACK, "uc": 0.16}
const ADIM := 12                       # bir dolamdaki nokta
const SIKI := 0.92                     # sarımlar birbirine yaslanır (ipin çapının payı)


static func kur(host: Node3D, yer: Variant, ayar := {}) -> MeshInstance3D:
	var o := _ayar(ayar)
	var hat: Array = []
	for p: Vector3 in (yer if yer is Array else [yer]):
		hat.append(_bant(p, o))
	return _ag(host, hat, o, "IpSargi")


static func capraz(host: Node3D, yer: Variant, ayar := {}) -> MeshInstance3D:
	var o := _ayar(ayar)
	var hat: Array = []
	for p: Vector3 in (yer if yer is Array else [yer]):
		for y: float in [-1.0, 1.0]:
			for k in 2:
				hat.append(_dolam(p, o, y, k))
	return _ag(host, hat, o, "IpCapraz")


static func dugum(host: Node3D, yer: Vector3, ayar := {}) -> MeshInstance3D:
	var o := _ayar(ayar)
	var ip: float = o["ip"]
	var on: Vector3 = (o["on"] as Vector3).normalized()
	var yan := Vector3.UP.cross(on).normalized()
	var c := yer + on * (float(o["r"]) + ip * 2.6)
	var hat: Array = [[]]
	for i in 33:      # üç yapraklı düğüm: ip kendi altından geçer
		var t := TAU * i / 32.0
		(hat[0] as Array).append(c + yan * (sin(t) + 2.0 * sin(2.0 * t)) * ip * 0.95 + Vector3.UP * (cos(t) - 2.0 * cos(2.0 * t)) * ip * 0.8 - on * sin(3.0 * t) * ip * 0.9)
	var uc: float = o["uc"]
	if uc > 0.0:
		for s: float in [-1.0, 1.0]:
			var u := uc * (1.0 if s > 0.0 else 0.72)
			hat.append([c + yan * s * ip, c + yan * s * ip * 2.6 + on * ip * 1.2, c + yan * s * ip * 3.4 + on * ip * 0.9 - Vector3.UP * u * 0.4, c + yan * s * ip * 2.8 + on * ip * 0.2 - Vector3.UP * u])
	return _ag(host, hat, o, "IpDugum")


static func _ayar(ayar: Dictionary) -> Dictionary:
	var o := AYAR.duplicate()
	o.merge(ayar, true)
	return o


## Ağacın çevresinde sıkı yay; iki ucu sarımların altına girer
static func _bant(p: Vector3, o: Dictionary) -> Array:
	var e: Vector3 = (o["eksen"] as Vector3).normalized()
	var u := e.cross(Vector3.RIGHT if absf(e.x) < 0.7 else Vector3.UP).normalized()
	var w := e.cross(u)
	var ip: float = o["ip"]
	var rr: float = float(o["r"]) + ip * 0.8
	var n := int(o["sarim"]) * ADIM
	var boy := int(o["sarim"]) * ip * 2.0 * SIKI
	var ps: Array = []
	for i in n + 1:
		var a := float(o["faz"]) + TAU * i / ADIM
		var ic := ip * 0.9 if i == 0 or i == n else 0.0
		ps.append(p + (u * cos(a) + w * sin(a)) * (rr - ic) + e * (boy * (float(i) / n - 0.5) + sin(a * 2.0 + i) * ip * 0.06))
	return ps


## Kesişen iki ağacı köşeden köşeye dolanan halka; k: yan yana kaçıncı dolam
static func _dolam(p: Vector3, o: Dictionary, y: float, k: int) -> Array:
	var e: Vector3 = (o["eksen"] as Vector3).normalized()
	var kr: Vector3 = o["kiris"]
	var x := kr.normalized()
	var on := x.cross(e).normalized()
	var ip: float = o["ip"]
	var r: float = o["r"]
	var d := x * r * y + e * kr.length()
	var bo := d.length() + ip
	d = d.normalized()
	var yana := on.cross(d) * ip * 1.9 * (k - 0.5)
	var ps: Array = []
	for i in ADIM * 2 + 1:
		var t := TAU * i / (ADIM * 2.0)
		var c := cos(t)
		var s := sin(t)
		# yuvarlak köşeli dolam: ip ağacın önünde ve arkasında düz gider
		ps.append(p + d * signf(c) * pow(absf(c), 0.7) * bo + on * signf(s) * pow(absf(s), 0.7) * (r + ip * (0.9 + 0.8 * float(y > 0.0))) + yana)
	return ps


static func _ag(host: Node3D, hat: Array, o: Dictionary, ad: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	for ps: Array in hat:
		st.append_from(Stage.rope_mesh(ps, float(o["ip"]), o["renk"]), 0, Transform3D.IDENTITY)
	var m := MeshInstance3D.new()
	m.name = ad
	m.mesh = st.commit()
	m.material_override = Stage.rope_material()
	m.set_meta("no_walk", true)
	host.add_child(m)
	return m

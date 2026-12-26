extends Node3D
## KUM HAVASI: saate göre güneş, gök, gece; bulut, sis, yağmur. Belgedeki "hava" ayarından kurulur; ayar boşsa KumOva'nın eski göğü.
## Kurulum: KumHava.kur(host, {"saat": 18.5, "hava": "acik", "sis": 0.0}, zemin) → {"gunes", "ortam", "hava"}
## Ayarlar: saat 0–24 (gece: 20.5'ten sonra, 5.2'den önce), hava: acik | bulutlu | sisli | yagmurlu, sis 0–1. zemin: Callable(x, z) → y

const Yagmur := preload("res://scripts/level/yagmur.gd")
const HAVALAR := ["acik", "bulutlu", "sisli", "yagmurlu"]
const VARSAYILAN := {"saat": 13.0, "hava": "acik", "sis": 0.0}
const GECE := Vector2(5.2, 20.5)
## saat → [gök tepesi, ufuk, güneş rengi, güneş gücü, ortam gücü, güneşin yüksekliği (derece), yönü (derece)]
const GUN := [
	[5.2, Color("4a5a8a"), Color("f0a878"), Color("ff9e58"), 0.8, 0.55, 5.0, 82.0],
	[7.0, Color("5a86c0"), Color("ecc8a0"), Color("ffc890"), 1.1, 0.75, 16.0, 62.0],
	[10.0, Color("4f86c6"), Color("cfd6d8"), Color("ffe6bd"), 1.2, 0.85, 40.0, 25.0],
	[13.0, Color("4a84c8"), Color("cfd8dc"), Color("fff0d4"), 1.25, 0.88, 56.0, -20.0],
	[16.5, Color("5088c2"), Color("dcd2b8"), Color("ffdca8"), 1.2, 0.82, 34.0, -52.0],
	[18.8, Color("5a70a4"), Color("f0b47c"), Color("ffb468"), 1.1, 0.68, 13.0, -70.0],
	[20.5, Color("3c4878"), Color("d87a5c"), Color("ff8a50"), 0.7, 0.5, 4.0, -80.0]]

var _damla: CPUParticles3D
var _sicra: CPUParticles3D
var _zemin := Callable()


static func gece_mi(saat: float) -> bool:
	return saat < GECE.x or saat > GECE.y


static func kur(host: Node3D, p := {}, zemin := Callable()) -> Dictionary:
	if p.is_empty():
		return KumOva.gok(host)
	var a := VARSAYILAN.duplicate()
	a.merge(p, true)
	var saat := float(a["saat"])
	var hava := String(a["hava"])
	if not HAVALAR.has(hava):
		push_error("KUMREF hava=%s" % hava)
		print("KUMREF hava=%s" % hava)
	var n: Node3D = load("res://scripts/kum/hava.gd").new()
	n.name = "KumHava"
	n.set("_zemin", zemin)
	host.add_child(n)
	var gunes: DirectionalLight3D
	var we: WorldEnvironment
	if gece_mi(saat):
		gunes = Night.environment(n, 0.006)
		for c in n.get_children():
			if c is WorldEnvironment:
				we = c
	else:
		var g := KumOva.gok(n)
		gunes = g["gunes"]
		we = g["ortam"]
		_gunduz(we.environment, gunes, saat)
	_bulut(we.environment, gunes, hava, float(a["sis"]), gece_mi(saat))
	if hava == "yagmurlu":
		n.call("_yagdir")
	return {"gunes": gunes, "ortam": we, "hava": n}


static func _gunduz(e: Environment, g: DirectionalLight3D, saat: float) -> void:
	var i := 0
	while i < GUN.size() - 2 and saat > float((GUN[i + 1] as Array)[0]):
		i += 1
	var a: Array = GUN[i]
	var b: Array = GUN[i + 1]
	var t := clampf((saat - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = (a[1] as Color).lerp(b[1], t)
	sm.sky_horizon_color = (a[2] as Color).lerp(b[2], t)
	sm.ground_horizon_color = sm.sky_horizon_color.lerp(Color("a99f80"), 0.6)
	g.light_color = (a[3] as Color).lerp(b[3], t)
	g.light_energy = lerpf(a[4], b[4], t)
	e.ambient_light_energy = lerpf(a[5], b[5], t)
	g.rotation_degrees = Vector3(-lerpf(a[6], b[6], t), lerpf(a[7], b[7], t), 0)


static func _bulut(e: Environment, g: DirectionalLight3D, hava: String, sis: float, gece: bool) -> void:
	var kapali := hava in ["bulutlu", "yagmurlu", "sisli"]
	if kapali and e.sky and e.sky.sky_material is ProceduralSkyMaterial:
		var sm := e.sky.sky_material as ProceduralSkyMaterial
		var gri := Color("2a3040") if gece else Color("a4acb4") if hava != "yagmurlu" else Color("7c858e")
		sm.sky_top_color = sm.sky_top_color.lerp(gri.darkened(0.15), 0.85)
		sm.sky_horizon_color = sm.sky_horizon_color.lerp(gri.lightened(0.12), 0.8)
		g.light_energy *= 0.35
		g.light_color = g.light_color.lerp(Color("dfe6ec"), 0.7)
		if not gece:
			e.ambient_light_energy *= 1.12
	var y := sis * 0.02 + (0.018 if hava == "sisli" else 0.004 if hava == "yagmurlu" else 0.0)
	if y > 0.0:
		e.fog_enabled = true
		e.fog_density = y + (e.fog_density if gece else 0.0)
		e.fog_light_color = Color("1e2638") if gece else Color("b4bcc2")
		e.fog_sky_affect = 0.0 if gece else clampf(sis + (0.6 if hava == "sisli" else 0.2), 0.0, 0.85)


## Yağmur kameranın çevresinde yağar; sıçramalar zeminde
func _yagdir() -> void:
	_damla = _tane(2200, Vector3(16, 1, 16), 1.0, -40.0)
	Yagmur.giydir(_damla, "damla", Color(0.80, 0.86, 0.95))
	_sicra = _tane(420, Vector3(11, 0.01, 11), 0.28, 0.0)
	Yagmur.giydir(_sicra, "sicrama", Color(0.86, 0.90, 0.97))


func _tane(n: int, kutu: Vector3, omur: float, g: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = omur
	p.preprocess = omur
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = kutu
	p.direction = Vector3(0.06, -1, 0.03)
	p.spread = 2.0
	p.gravity = Vector3(0, g, 0)
	p.initial_velocity_min = 9.0 if g < 0.0 else 0.0
	p.initial_velocity_max = 12.0 if g < 0.0 else 0.0
	p.color = Color(0.8, 0.86, 0.95, 0.55)
	add_child(p)
	return p


func _process(_d: float) -> void:
	if _damla == null:
		return
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var q := c.global_position - c.global_basis.z * 6.0
	var y := float(_zemin.call(q.x, q.z)) if _zemin.is_valid() else 0.0
	_damla.global_position = Vector3(q.x, maxf(c.global_position.y, y) + 11.0, q.z)
	_sicra.global_position = Vector3(q.x, y + 0.03, q.z)

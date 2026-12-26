extends RefCounted
## KOYU SIÇRAMA: çorba, çamur, harç, zift gibi koyu sıvıya düşen şeyin kaldırdığı iri, ağır damlalar ve ağızdan taşan halka.
## (Vfx.splash su içindir: damlası 1 cm ve saydam, 5 metreden görünmez.) Bir kez patlar, kendini kaldırır.
## Kurulum:  KoyuSicrama.kur(host, Vector3 yüzey, {"renk": Color("b8752e"), "en": 0.5})   # host yereli
## Ayarlar:  "renk" · "en" sıvının yarıçapı (m) · "guc" 1.0 (yükseklik; 1: yaklaşık 1,2 m) · "damla" 0.022 (m) · "sayi" 46

const VARSAYILAN := {"renk": Color("b8752e"), "en": 0.4, "guc": 1.0, "damla": 0.022, "sayi": 46}

static func kur(host: Node3D, yuzey: Vector3, ayar := {}) -> void:
	var a := VARSAYILAN.duplicate()
	a.merge(ayar, true)
	var renk: Color = a["renk"]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.35
	var hiz := sqrt(float(a["guc"])) * 4.9
	# [adet, damla boyu, hız payı en az-en çok, açılma, ömür]: ortadan yükselen sütun, sonra kenardan taşan halka
	for t: Array in [[int(a["sayi"]), 1.0, Vector2(0.45, 1.0), 20.0, 1.1], [int(a["sayi"]) / 2, 1.5, Vector2(0.3, 0.5), 62.0, 0.8]]:
		var top := SphereMesh.new()
		top.radius = float(a["damla"]) * float(t[1])
		top.height = top.radius * 2.0
		top.radial_segments = 8
		top.rings = 5
		top.material = mat
		var p := CPUParticles3D.new()
		p.position = yuzey
		p.amount = maxi(int(t[0]), 1)
		p.mesh = top
		p.one_shot = true
		p.explosiveness = 0.94
		p.lifetime = t[4]
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = float(a["en"]) * 0.35
		p.direction = Vector3.UP
		p.spread = t[3]
		p.initial_velocity_min = hiz * (t[2] as Vector2).x
		p.initial_velocity_max = hiz * (t[2] as Vector2).y
		p.gravity = Vector3(0, -9.8, 0)
		p.scale_amount_min = 0.45
		p.scale_amount_max = 1.5
		var tonlar := Gradient.new()
		tonlar.colors = PackedColorArray([renk.darkened(0.25), renk.lightened(0.15)])
		p.color_initial_ramp = tonlar
		host.add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)

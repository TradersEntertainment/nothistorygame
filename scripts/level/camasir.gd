extends RefCounted
## ASCI 44: ipte asılı çamaşır. class_name YOK: preload ile kullanılır.
## Çamaşır her yerde düz dikdörtgen levhaydı; gömlek, şalvar, peştamal ve çarşaf biçiminde, kırışık ve hafif savrulan bez olur.
## Birim ağ: üst kenarı y = 0 (ipte), aşağı doğru; eni yaklaşık 1, boyu yaklaşık 1. Yüzü ±Z

const TUR := ["gomlek", "bez", "salvar", "carsaf"]
static var _dizi := {}
static var _ag := {}


## Bezin sınır çizgisi: t 0..1 (üstten alta) → o yükseklikte [x0, x1] aralıkları
static func _aralik(tur: int, t: float) -> Array:
	match tur:
		0:                                                   # gömlek: kol ağzı aşağı sarkık
			if t < 0.3:
				return [[-0.5 - t * 0.1, 0.5 + t * 0.1]] if t < 0.24 or t > 1.0 else [[-0.53, 0.53]]
			return [[-0.27 - (t - 0.3) * 0.1, 0.27 + (t - 0.3) * 0.1]]
		2:                                                   # şalvar: bel ipte, iki paça
			if t < 0.42:
				return [[-0.3 - t * 0.28, 0.3 + t * 0.28]]
			var s := (t - 0.42) / 0.58
			return [[-0.42 - s * 0.03, -0.02 - s * 0.05], [0.02 + s * 0.05, 0.42 + s * 0.03]]      # bol paça (dar paça kot gibi duruyordu)
	return [[-0.5, 0.5]]


static func dizi(tur: int, cesit: int) -> Array:
	var key := tur * 10 + cesit
	if _dizi.has(key):
		return _dizi[key]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var renk := PackedColorArray()                           # kıvrım dibi, dikişli kenar, gömlek yakası ve şeridi (çarpan)
	var f0 := cesit * 2.1
	var sar := 0.05 if tur != 3 else 0.09                    # iki mandal arasında sarkma
	var dal := func(x: float, y: float) -> Vector3:
		var a := -y                                           # aşağı indikçe savrulur
		var z := sin(x * 9.0 + f0) * 0.035 * (0.35 + a) + sin(x * 19.0 + f0 * 1.7 + a * 2.0) * 0.014 * (0.4 + a) + a * a * 0.07 * sin(f0 + 0.8)
		z += 0.034 * (1.0 - 2.0 * absf(sin(x * 6.6 + f0 * 0.9 + a * 0.5))) * (0.30 + 0.85 * a)      # ipten dökülen keskin kıvrımlar
		var ust := -absf(sin((x + 0.5) * PI * 2.0)) * sar * (1.0 - a)
		return Vector3(x + sin(a * 3.0 + f0) * 0.012, y + ust + sin(x * 7.0 + f0) * 0.018 * a, z)
	var norm := func(x: float, y: float) -> Vector3:
		var dx: Vector3 = (dal.call(x + 0.012, y) as Vector3) - (dal.call(x - 0.012, y) as Vector3)
		var dy: Vector3 = (dal.call(x, y + 0.012) as Vector3) - (dal.call(x, y - 0.012) as Vector3)
		return dx.cross(dy).normalized()
	var ton := func(x: float, y: float, on: float) -> Color:
		var a := -y
		var k := 0.90 - 0.13 * on * sin(x * 13.2 + f0 * 1.8 + a) * (0.35 + 0.65 * a)
		if a > 0.93 or (tur != 2 and tur != 0 and absf(x) > 0.465):
			k *= 0.80                                         # kıvrılıp dikilmiş kenar
		if tur == 0:
			if a < 0.09 and absf(x) < 0.13:
				k *= 0.55                                      # yaka açıklığı
			elif absf(absf(x) - 0.135) < 0.028 and a < 0.93:
				k *= 0.66                                      # omuzdan eteğe inen dokuma şerit
			elif absf(x) > 0.47:
				k *= 0.66                                      # kol ağzı
		return Color(k, k * 0.99, k * 0.97)
	var R := 13
	for j in R:
		var t0 := float(j) / R
		var t1 := float(j + 1) / R
		var a0 := _aralik(tur, t0 + 0.0001)
		var a1 := _aralik(tur, t1 - 0.0001)
		if a1.size() > a0.size():                             # belden iki paçaya geçen sıra: üstteki tek aralık ikiye bölünür (sağ paça kopuktu)
			var orta := (float(a0[0][0]) + float(a0[0][1])) * 0.5
			a0 = [[a0[0][0], orta], [orta, a0[0][1]]]
		for p in mini(a0.size(), a1.size()):
			var C := 18 if a0.size() == 1 else 7
			for i in C:
				var u0 := float(i) / C
				var u1 := float(i + 1) / C
				var xy := [Vector2(lerpf(a0[p][0], a0[p][1], u0), -t0), Vector2(lerpf(a0[p][0], a0[p][1], u1), -t0),
					Vector2(lerpf(a1[p][0], a1[p][1], u1), -t1), Vector2(lerpf(a1[p][0], a1[p][1], u0), -t1)]
				var q := []
				var qn := []
				for e: Vector2 in xy:
					q.append(dal.call(e.x, e.y))
					qn.append(norm.call(e.x, e.y))
				for ui: Array in [[0, 1, 2], [0, 2, 3]]:      # ön yüz saat yönü (+Z'den bakınca)
					var uc := [q[ui[0]], q[ui[1]], q[ui[2]]]
					var nn: Vector3 = ((uc[2] - uc[0]) as Vector3).cross(uc[1] - uc[0])
					if nn.length_squared() < 1e-12:
						continue
					var n0: Vector3 = qn[ui[0]]
					var n1: Vector3 = qn[ui[1]]
					var n2: Vector3 = qn[ui[2]]
					v.append_array(PackedVector3Array([uc[0], uc[1], uc[2], uc[0], uc[2], uc[1]]))
					n.append_array(PackedVector3Array([n0, n1, n2, -n0, -n2, -n1]))
					for on: Array in [[1.0, 0, 1, 2], [-1.0, 0, 2, 1]]:
						for h in 3:
							var e: Vector2 = xy[ui[on[h + 1]]]
							renk.append(ton.call(e.x, e.y, on[0]))
	_dizi[key] = [v, n, renk]
	return _dizi[key]


static var _bez := {}

## Kaba dokuma bez; güneş arkadan sızar
static func bez(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _bez.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c.r * 1.22, c.g * 1.22, c.b * 1.22)
		m.albedo_texture = load("res://scripts/level/mutfak.gd").bez_doku()
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.95
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.vertex_color_use_as_albedo = true
		m.roughness = 1.0
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.backlight_enabled = true
		m.backlight = Color(c.r * 0.35, c.g * 0.35, c.b * 0.35)
		_bez[key] = m
	return _bez[key]


## Tek çamaşır (Props dünyası). pos: ipteki orta nokta; yaw derece (0: yüzü ±Z)
static func asili(parent: Node3D, pos: Vector3, en: float, boy: float, c: Color, tur := 0, yaw := 0.0) -> MeshInstance3D:
	var ce := posmod(hash(Vector3i(pos * 10.0)), 3)
	var key := tur * 10 + ce
	if not _ag.has(key):
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var dz := dizi(tur, ce)
		a[Mesh.ARRAY_VERTEX] = dz[0]
		a[Mesh.ARRAY_NORMAL] = dz[1]
		a[Mesh.ARRAY_COLOR] = dz[2]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_ag[key] = m
	var mi := MeshInstance3D.new()
	mi.name = "Camasir"
	mi.mesh = _ag[key]
	mi.material_override = bez(c if tur != 2 else Color("9a8a6e").lerp(c, 0.18))      # şalvar ve iç donu boyasız keten
	parent.add_child(mi)
	mi.position = pos
	mi.rotation_degrees.y = yaw
	mi.scale = Vector3(en, boy, 1.0)
	return mi

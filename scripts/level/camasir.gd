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
			return [[-0.42 + s * 0.06, -0.02 - s * 0.14], [0.02 + s * 0.14, 0.42 - s * 0.06]]
	return [[-0.5, 0.5]]


static func dizi(tur: int, cesit: int) -> Array:
	var key := tur * 10 + cesit
	if _dizi.has(key):
		return _dizi[key]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var f0 := cesit * 2.1
	var sar := 0.05 if tur != 3 else 0.09                    # iki mandal arasında sarkma
	var dal := func(x: float, y: float) -> Vector3:
		var a := -y                                           # aşağı indikçe savrulur
		var z := sin(x * 9.0 + f0) * 0.035 * (0.35 + a) + sin(x * 19.0 + f0 * 1.7 + a * 2.0) * 0.014 * (0.4 + a) + a * a * 0.07 * sin(f0 + 0.8)
		var ust := -absf(sin((x + 0.5) * PI * 2.0)) * sar * (1.0 - a)
		return Vector3(x + sin(a * 3.0 + f0) * 0.012, y + ust + sin(x * 7.0 + f0) * 0.018 * a, z)
	var R := 10
	for j in R:
		var t0 := float(j) / R
		var t1 := float(j + 1) / R
		var a0 := _aralik(tur, t0 + 0.0001)
		var a1 := _aralik(tur, t1 - 0.0001)
		for p in mini(a0.size(), a1.size()):
			var C := 10 if a0.size() == 1 else 5
			for i in C:
				var u0 := float(i) / C
				var u1 := float(i + 1) / C
				var q0: Vector3 = dal.call(lerpf(a0[p][0], a0[p][1], u0), -t0)
				var q1: Vector3 = dal.call(lerpf(a0[p][0], a0[p][1], u1), -t0)
				var q2: Vector3 = dal.call(lerpf(a1[p][0], a1[p][1], u1), -t1)
				var q3: Vector3 = dal.call(lerpf(a1[p][0], a1[p][1], u0), -t1)
				for uc: Array in [[q0, q1, q2], [q0, q2, q3]]:      # ön yüz saat yönü (+Z'den bakınca)
					var nn: Vector3 = ((uc[2] - uc[0]) as Vector3).cross(uc[1] - uc[0])
					if nn.length_squared() < 1e-12:
						continue
					nn = nn.normalized()
					v.append_array(PackedVector3Array([uc[0], uc[1], uc[2], uc[0], uc[2], uc[1]]))
					n.append_array(PackedVector3Array([nn, nn, nn, -nn, -nn, -nn]))
	_dizi[key] = [v, n]
	return _dizi[key]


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
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_ag[key] = m
	var mi := MeshInstance3D.new()
	mi.name = "Camasir"
	mi.mesh = _ag[key]
	mi.material_override = Props.mat(c, 0.0, false, "", false)
	parent.add_child(mi)
	mi.position = pos
	mi.rotation_degrees.y = yaw
	mi.scale = Vector3(en, boy, 1.0)
	return mi

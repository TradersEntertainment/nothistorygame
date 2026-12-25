extends RefCounted
## Kapının şehir yanındaki görünen zemin (yalnız görünüş, çarpışmasız): çiğnenmiş toprak örtü + ortasında kenarı toprağa
## karışan aşınmış taş yol, iki tekerlek izi, batmış kenar taşları. Eskiden kapının önünde düz kahverengi levha ve levhanın
## 12 cm'lik kenarı (yerde bej çizgi) görünüyordu. class_name YOK: preload ile kullanılır.

const DOKU := preload("res://scripts/world/ist/mahalle_doku.gd")
const OTAG := preload("res://scripts/world/ist/sur_oturtma_ag.gd")
const MOLOZ := preload("res://scripts/level/moloz.gd")


static func _g(x: float, z: float) -> float:
	return sin(x * 0.83 + z * 0.37) * 0.5 + sin(x * 0.31 - z * 0.91 + 1.7) * 0.3 + sin(x * 1.9 + z * 1.3 + 0.6) * 0.2


## Yolun ortası (hafif kıvrımlı)
static func _orta(z: float, z0: float) -> float:
	var t := z0 - z
	return 0.55 * sin(t * 0.13) * smoothstep(3.0, 14.0, t)


## z0: kapı yüzü (şehir −z yönünde), boy: yolun uzunluğu, yari: örtünün yarı eni, en: taş yolun eni, y: basılan zemin
static func kur(parent: Node3D, z0: float, boy: float, yari: float, en: float, y: float) -> void:
	var xs := PackedFloat32Array()
	var x := -yari
	while x < yari + 0.01:
		xs.append(x)
		x += 0.32 if absf(x + 0.16) < 2.9 else 1.0
	var nz := int(boy / 0.8)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yk := func(px: float, pz: float) -> float:
		var u := px - _orta(pz, z0)
		var iz := maxf(exp(-pow((absf(u) - 0.78) / 0.17, 2.0)), 0.0)
		var kenar := smoothstep(yari - 2.6, yari, absf(px) + 0.5 * _g(px, pz)) + smoothstep(boy - 4.0, boy, z0 - pz)
		return y - 0.012 + 0.012 * _g(px * 1.7, pz * 1.7) - 0.02 * iz - 0.3 * clampf(kenar, 0.0, 1.0)
	for j in nz + 1:
		var z := z0 + 0.1 - boy * j / nz
		for i in xs.size():
			var px := xs[i]
			var u := px - _orta(z, z0)
			var iz := exp(-pow((absf(u) - 0.78) / 0.24, 2.0))
			var ort := exp(-pow(u / 3.2, 2.0))
			var c := Color("7d6a50").lerp(Color("94805f"), 0.5 + 0.5 * _g(px * 0.7 + 3.0, z * 0.7)).darkened(0.28 * iz + 0.05)
			c.a = lerpf(0.62, 0.08, ort)      # zemin_v2: 1 − çıplaklık (yolda ezik toprak, kenarda yer yer ot)
			st.set_color(c)
			var e := 0.25
			st.set_normal(Vector3(yk.call(px - e, z) - yk.call(px + e, z), 2.0 * e, yk.call(px, z - e) - yk.call(px, z + e)).normalized())
			st.add_vertex(Vector3(px, yk.call(px, z), z))
	var w := xs.size()
	for j in nz:
		for i in w - 1:
			var a := j * w + i
			for q: int in [a, a + w, a + 1, a + 1, a + w, a + w + 1]:
				st.add_index(q)
	_ekle(parent, st, OTAG.etek_malzeme(), "Toprak_KapiOnu")
	# taş yol: kenarı köşe alfasıyla erir (IstMahalleDoku'nun döşeme malzemesi)
	var ts := SurfaceTool.new()
	ts.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kol := [-1.0, -0.72, -0.42, -0.14, 0.14, 0.42, 0.72, 1.0]
	for j in nz + 1:
		var z := z0 + 0.1 - (boy - 5.0) * j / nz
		for k: float in kol:
			var px := _orta(z, z0) + k * en * 0.5 * (1.0 + 0.08 * _g(k * 3.0, z * 0.6))
			var iz := exp(-pow((absf(k * en * 0.5) - 0.78) / 0.3, 2.0))
			var c := Color("857a66").darkened(0.2 * iz + 0.1 * (0.5 + 0.5 * _g(px, z * 1.4)))
			c.a = clampf(1.15 - 0.95 * pow(absf(k), 3.0), 0.0, 1.0) * (1.0 - 0.75 * smoothstep(boy - 13.0, boy - 5.0, z0 - z))
			ts.set_color(c)
			ts.set_normal(Vector3(k * 0.05, 1.0, 0.0).normalized())
			ts.add_vertex(Vector3(px, y + 0.018 - 0.022 * k * k - 0.012 * iz, z))
	var tw := kol.size()
	for j in nz:
		for i in tw - 1:
			var a := j * tw + i
			for q: int in [a, a + tw, a + 1, a + 1, a + tw, a + tw + 1]:
				ts.add_index(q)
	var tm: ShaderMaterial = DOKU.tas_malzeme(true)
	var tg := Shader.new()      # taş kenara doğru toprağa gömülür (kesik kâğıt gibi bitmesin), ortada da tozlu
	tg.code = tm.shader.code.replace("derz * 0.16 + kiyi * 0.34", "derz * 0.3 + 0.03 + kiyi * 0.62")
	tm.shader = tg
	tm.set_shader_parameter("toprak", Color("6f5c45"))
	_ekle(parent, ts, tm, "Tas_KapiYolu")
	# kenar taşları: aralıklı, kimi batmış, kimi devrik
	var rn := RandomNumberGenerator.new()
	rn.seed = 1453
	var tl: Array = []
	for s: float in [-1.0, 1.0]:
		var z := z0 - 1.6
		while z > z0 - boy + 8.0:
			var L := rn.randf_range(0.45, 0.95)
			if rn.randf() < 0.68:
				var bat := rn.randf_range(0.0, 0.05)
				tl.append([Vector3(_orta(z, z0) + s * (en * 0.5 + rn.randf_range(-0.05, 0.12)), y - 0.24 + bat, z - L * 0.5), Vector3(rn.randf_range(0.2, 0.28), 0.24, L - 0.03),
					rn.randf_range(-7.0, 7.0), Color("7c7260").darkened(rn.randf_range(0.0, 0.24))])
			z -= L + (rn.randf_range(0.0, 0.05) if rn.randf() < 0.8 else rn.randf_range(0.4, 1.4))
	MOLOZ.blok(parent, tl, "Tas_KapiYoluKenar")


static func _ekle(parent: Node3D, st: SurfaceTool, mat: Material, ad: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	parent.add_child(mi)

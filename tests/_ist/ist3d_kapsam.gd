extends "res://tests/_ist/ist3d_kare.gd"
## IST3DKAPSAM (ŞARTNAME §11.3): kit dışındaki her görünen ağ mor çizilir; altı karede mor piksel 0 olmalı. İzinli istisna (§10 kapsam
## tablosunun son satırı): gök, z > 18,5 ve |x| > 30 ötesindeki arazi, kişiler ve ellerindeki eşya. Onlar gri çizilir, SAYILMAZ ama yazılır.
##   xvfb-run … res://tests/_ist/ist3d_kapsam.tscn -- --ist3d=cadde [--ist3d-ara] [shots=KLASÖR]
## Komşu eski kule (kara_suru_16; merkezi bölgenin dışında) bölgeye 2,1 m taşar: x > 27,9. Kesilse içi açık görünürdü, o kara dalgasında yenilenecek;
## camgöbeği çizilir, `komsu=` diye ayrı yazılır, mor sayılmaz ama saklanmaz da.
## Satır: IST3DKAPSAM ad=… mor=N pay=%… · IST3DKAPSAM OZET PASS|FAIL

const MOR := Color(1, 0, 1)
static var _mor: ShaderMaterial
static var _gri: StandardMaterial3D
static var _siyah: StandardMaterial3D


## Kit ve kişi dışındaki her görünür ağı boyar: bölge kutusunda (|x| ≤ 30, z ≤ 18,5) mor, ötesinde gri. Dönen: boyanan düğüm sayısı
## Kit düz siyaha çekilir, parıltı, renk düzeltmesi ve sis kapanır: mor yalnız kit dışı ağdan gelebilir (pembe sıva mor sayılmaz).
static func boya(kok: Node) -> int:
	if _mor == null:
		_mor = ShaderMaterial.new()
		_mor.shader = Shader.new()
		_mor.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, fog_disabled;\nvarying vec3 w;\nvoid vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment() { bool ic = abs(w.x) <= 30.0 && w.z <= 18.5; ALBEDO = !ic ? vec3(0.35) : w.x > 27.9 ? vec3(0.0, 1.0, 1.0) : vec3(1.0, 0.0, 1.0); }\n"
		_gri = StandardMaterial3D.new()
		_gri.albedo_color = Color(0.5, 0.5, 0.5)
		_siyah = StandardMaterial3D.new()
		_siyah.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_siyah.albedo_color = Color.BLACK
		_siyah.disable_fog = true
		_siyah.cull_mode = BaseMaterial3D.CULL_DISABLED
	for we: WorldEnvironment in kok.get_tree().root.find_children("*", "WorldEnvironment", true, false):
		we.environment.glow_enabled = false
		we.environment.adjustment_enabled = false
		we.environment.fog_enabled = false
	for m: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("ist3d"):
			m.material_override = _siyah
	for m: MultiMeshInstance3D in kok.find_children("Ist3dAtes*", "MultiMeshInstance3D", true, false):
		m.visible = false                                    # duman arkasındaki moru örtmesin
	var n := 0
	for d in _hepsi(kok, []):
		(d as GeometryInstance3D).material_override = _mor
		(d as GeometryInstance3D).material_overlay = null
		n += 1
	return n


static func _hepsi(n: Node, out: Array) -> Array:
	if n.has_meta("ist3d") or n is Person or n is CharacterBody3D or n is Skeleton3D or n is Soldier or n is CanvasLayer or n is Camera3D:
		return out
	if n is GeometryInstance3D and not n is Label3D and n.name != "Yildiz":
		out.append(n)
	for c in n.get_children(true):
		_hepsi(c, out)
	return out


## Karede (çizginin sıkıştırmasından önce, ham görüntüde) mor piksel. Glow ve renk düzeltmesi moru kaydırır: ton eşiğiyle sayılır
static func say(im: Image, komsu := false) -> int:
	var b := im.duplicate() as Image
	b.convert(Image.FORMAT_RGB8)
	var d := b.get_data()
	var n := 0
	for i in range(0, d.size(), 3):
		if d[i + 2] > 150 and (d[i] < 90 and d[i + 1] > 150 if komsu else d[i] > 150 and d[i + 1] < 90):
			n += 1
	return n


## Mor öbeklerin sahibi: öbek başına bir ışın, kit dışı (mor boyalı) ağların üçgenlerinde. Yalnız teşhis satırı yazar.
func kimler(im: Image) -> void:
	var gorulen: Array[Vector2] = []
	var yuz := {}
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.r < 0.59 or c.b < 0.59 or c.g > 0.35:
				continue
			var p := Vector2(x, y)
			if gorulen.any(func(q: Vector2): return q.distance_to(p) < 60.0) or gorulen.size() >= 10:
				continue
			gorulen.append(p)
			var kim := "?"
			for a in 9:                                                    # ince çatlak: pikselin dokuz noktası
				kim = _kim(p + Vector2(0.2 + 0.3 * (a % 3), 0.2 + 0.3 * (a / 3)), im, yuz)
				if kim.begins_with("İÇ"):
					break
			print("IST3DKAPSAM kim piksel=%d,%d %s" % [x, y, kim])


func _kim(p: Vector2, im: Image, yuz: Dictionary) -> String:
	var o := cam.global_position
	var d := cam.project_ray_normal(p * get_viewport().get_visible_rect().size / Vector2(im.get_size()))
	var en := INF
	var kim := "?"
	for n: Node in _hepsi(ch, []):
		var L: Array = []
		var m: Mesh = null
		if n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree():
			m = (n as MeshInstance3D).mesh
			L = [(n as Node3D).global_transform]
		elif n is MultiMeshInstance3D and (n as Node3D).is_visible_in_tree() and (n as MultiMeshInstance3D).multimesh != null:
			var mm := (n as MultiMeshInstance3D).multimesh
			m = mm.mesh
			for i in (mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count):
				L.append((n as Node3D).global_transform * mm.get_instance_transform(i))
		if m == null:
			continue
		for t: Transform3D in L:
			var g := t.affine_inverse()
			var lo := g * o
			var ld := g.basis * d
			if absf(t.basis.determinant()) < 1e-9 or m.get_aabb().grow(0.02).intersects_ray(lo, ld) == null:
				continue
			if not yuz.has(m):
				yuz[m] = m.get_faces()
			var f: PackedVector3Array = yuz[m]
			for i in range(0, f.size() - 2, 3):
				var h: Variant = Geometry3D.ray_intersects_triangle(lo, ld, f[i], f[i + 1], f[i + 2])
				if h != null:
					var w: Vector3 = t * (h as Vector3)
					if w.distance_to(o) < en and w.distance_to(o) > 0.06:
						en = w.distance_to(o)
						kim = "%s %s yer=%.2v üçgen=%.2v|%.2v|%.2v" % ["İÇ" if absf(w.x) <= 30.0 and w.z <= 18.5 else "dış", ch.get_path_to(n), w, t * f[i], t * f[i + 1], t * f[i + 2]]
	return kim


func _surus() -> void:
	RenderingServer.render_loop_enabled = false        # yalnız ölçülen kareler çizilir (_cek açıp kapar); akış sürer
	await _kur31()
	var durum := String(((load("res://scripts/world/ist/ist3d.gd") as Script).get("kurulu") as Dictionary).get("cadde", "kapalı"))
	if not durum.begins_with("IST3D KUR"):
		print("IST3DKAPSAM OZET FAIL kit kurulmadı: ", durum)
		get_tree().quit(1)
		return
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED        # yumuşatmada kenar pikselinin konumu üçgenin dışına taşar (yandan görünen yüzde 18,6 m → 18,4 m)
	print("IST3DKAPSAM boyanan=%d" % boya(ch))
	var kotu := 0
	for k: int in kamlar:
		var b: Array = KAMERA[k]
		_kamera(b[1], b[2])
		await _bekle(1.0)
		boya(ch)                    # akışla sonradan gelenler
		await _bekle(0.4)
		await _cek("mor_" + String(b[0]))
		var im := get_viewport().get_texture().get_image()
		var m := say(im)
		if k <= 6:
			kotu += m
		print("IST3DKAPSAM ad=%s mor=%d pay=%%%.2f komsu=%d%s" % [b[0], m, m / 20736.0, say(im, true), "" if k <= 6 else " (puanlanmaz)"])
		if m > 0:
			kimler(im)
	print("IST3DKAPSAM OZET %s mor=%d" % ["PASS" if kotu == 0 else "FAIL", kotu])
	get_tree().quit()

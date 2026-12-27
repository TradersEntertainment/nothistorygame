extends Node3D
## Kurucuların ağlarını dosyaya döker (oyunsuz çizim için): her dosya köşe, normal, renk, parça no
const YOL := "D:/oyun_gecici/mini_deniz/dok/"

func _ready() -> void:
	var DON = load("res://scripts/level/donanma.gd")
	var a := _yeni("zincir")
	DON.zincir_hatti(a, Vector3(0, 0.25, 0), Vector3(48, 0.25, 0), 8, func(_k: int) -> bool: return true)
	_dok(a, "zincir")
	var k := _yeni("cinar")
	load("res://scripts/level/saray_kosk.gd").cinar(k, Vector3.ZERO, 11.0, 0.0, 0)
	_dok(k, "cinar")
	var c := _yeni("cit")
	load("res://scripts/level/saray_kosk.gd").cit(c, Vector3.ZERO, Vector3(4.0, 0.75, 0.8), 1)
	_dok(c, "cit")
	var m := _yeni("minare")
	var p := EdirnePalace.new()
	p._minare_iskelesi(m)
	_dok(m, "minare")
	p.free()
	print("DOK bitti")
	get_tree().quit()


func _yeni(ad: String) -> Node3D:
	var n := Node3D.new()
	n.name = ad
	add_child(n)
	return n


func _dok(k: Node3D, ad: String) -> void:
	var f := FileAccess.open(YOL + ad + ".bin", FileAccess.WRITE)
	var kt := k.global_transform.affine_inverse()
	var say := 0
	var no := 0
	for n in k.find_children("*", "GeometryInstance3D", true, false):
		var xs: Array = []
		var ms: Mesh = null
		var rk: Array = []
		if n is MultiMeshInstance3D:
			var mm := (n as MultiMeshInstance3D).multimesh
			ms = mm.mesh
			for i in mm.instance_count:
				xs.append(kt * n.global_transform * mm.get_instance_transform(i))
				rk.append(mm.get_instance_color(i) if mm.use_colors else Color.WHITE)
		elif n is MeshInstance3D:
			ms = (n as MeshInstance3D).mesh
			xs.append(kt * n.global_transform)
			rk.append(Color.WHITE)
		if ms == null:
			continue
		for s in ms.get_surface_count():
			var ar := ms.surface_get_arrays(s)
			if ar.is_empty() or ar[0] == null or (ar[0] as PackedVector3Array).is_empty():
				print("DOK bos ", ad, " ", n.name, " ", s)
				continue
			var v: PackedVector3Array = ar[0]
			var nn: PackedVector3Array = ar[1] if ar[1] != null else PackedVector3Array()
			var cc: PackedColorArray = ar[3] if ar[3] != null else PackedColorArray()
			var ix: PackedInt32Array = ar[12] if ar[12] != null else PackedInt32Array()
			if ix.is_empty():
				ix = PackedInt32Array(range(v.size()))
			print("DOK ", ad, " ", n.name, " yuz=", ix.size() / 3 * xs.size(), " kutu=", ms.get_aabb())
			for q in xs.size():
				var x: Transform3D = xs[q]
				var vv := x * v
				var buf := PackedFloat32Array()
				buf.resize(ix.size() * 10)
				var o := 0
				for i in ix:
					var w := vv[i]
					var d := (x.basis * (nn[i] if i < nn.size() else Vector3.UP)).normalized()
					var r: Color = (cc[i] if i < cc.size() else Color(0.7, 0.66, 0.55)) * (rk[q] as Color)
					buf[o] = w.x; buf[o + 1] = w.y; buf[o + 2] = w.z
					buf[o + 3] = d.x; buf[o + 4] = d.y; buf[o + 5] = d.z
					buf[o + 6] = r.r; buf[o + 7] = r.g; buf[o + 8] = r.b; buf[o + 9] = no
					o += 10
				f.store_buffer(buf.to_byte_array())
				say += ix.size() / 3
		no += 1
	f.close()
	print("DOK ", ad, " toplam=", say)

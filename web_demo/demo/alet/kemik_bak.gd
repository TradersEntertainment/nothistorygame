extends SceneTree
## Pişmiş kişinin kemikleri: hangi numara gövdenin neresinde (klip_ekle.gd'ye kol ve el numarası bulmak için).
##   godot --headless --path <demo> -s alet/kemik_bak.gd -- azap_b dur 0.0
func _init() -> void:
	var ar := OS.get_cmdline_user_args()
	var d: Dictionary = load("res://pismis/kisi/%s.res" % ar[0]).get_meta("figur")
	var q: Array = d["klip"][ar[1]]
	var im: Image = (d["kemik"] as ImageTexture).get_image()
	var sr := int(q[0]) + int(float(ar[2]) * (int(q[1]) - 1))
	var ag: Array = (d["aglar"][0] as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = ag[Mesh.ARRAY_VERTEX]
	var c: PackedFloat32Array = ag[Mesh.ARRAY_CUSTOM0]
	var t := {}
	for i in v.size():
		var k := int(c[i * 2]) & 255
		var m := satir(im, k, sr)
		if not t.has(k):
			t[k] = [0, Vector3.ZERO, Vector3.INF, -Vector3.INF, Vector3.ZERO]
		var p := m * v[i]
		t[k] = [t[k][0] + 1, t[k][1] + p, (t[k][2] as Vector3).min(p), (t[k][3] as Vector3).max(p), t[k][4] + v[i]]
	var l := t.keys()
	l.sort()
	print("KLIP ", ar[1], q, " doku=", im.get_size(), " bicim=", im.get_format())
	for k: int in l:
		var n: int = t[k][0]
		print("KEMIK %d n=%d orta=%.2v az=%.2v cok=%.2v dinlenme=%.2v" % [k, n, t[k][1] / n, t[k][2], t[k][3], t[k][4] / n])
	quit()


static func satir(im: Image, k: int, r: int) -> Transform3D:
	var a := im.get_pixel(k * 3, r)
	var b := im.get_pixel(k * 3 + 1, r)
	var c := im.get_pixel(k * 3 + 2, r)
	return Transform3D(Basis(Vector3(a.r, b.r, c.r), Vector3(a.g, b.g, c.g), Vector3(a.b, b.b, c.b)), Vector3(a.a, b.a, c.a))

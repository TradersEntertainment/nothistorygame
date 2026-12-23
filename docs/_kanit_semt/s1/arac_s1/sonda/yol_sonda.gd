extends Node3D
func _ready() -> void:
	_kos.call_deferred()
func _kos() -> void:
	var c := IstGeo.w2(-760, 0)
	var d := IstDunya.build(self, false, Vector3(c.x, 40, c.y))
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	d.izle = cam
	var y: Node = d.find_child("SemtYol", true, false)
	print("YOLSONDA var=", y != null)
	if y == null:
		get_tree().quit()
		return
	var en := [0, 0, 0]
	var top := [0, 0, 0]
	var say := [0, 0, 0]
	for r: Array in [[-760.0, 0.0], [-1500.0, 200.0], [-4440.0, 1420.0], [-520.0, -260.0], [-2600.0, 900.0]]:
		var p := IstGeo.w2(r[0], r[1])
		cam.position = Vector3(p.x, IstGeo.h(p.x, p.y) + 1.65, p.y)
		y._t = 0.0
		y._planla(p, cam.position.y)
		var kuy: int = y._eksik.size()
		while not y._eksik.is_empty():
			var q: Vector3i = y._eksik.keys()[0]
			for a: Vector3i in y._eksik:
				if y._eksik[a] < y._eksik[q]: q = a
			y._eksik.erase(q)
			var t0 := Time.get_ticks_usec()
			y._kare_kur(q.x, Vector2i(q.y, q.z))
			var u := Time.get_ticks_usec() - t0
			en[q.x] = maxi(en[q.x], u); top[q.x] += u; say[q.x] += 1
		var uc := [0, 0, 0]
		var ciz := 0
		for k in 3:
			for q in y._dug[k]:
				var m: Mesh = y._dug[k][q].mesh
				if m != null:
					uc[k] += m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() / 3
					ciz += 1
		print("YOLSONDA %s kuyruk=%d cizim=%d ucgen=%s" % [r, kuy, ciz, uc])
	print("YOLSONDA en_us=%s ort_us=%s say=%s" % [en, [top[0] / maxi(1, say[0]), top[1] / maxi(1, say[1]), top[2] / maxi(1, say[2])], say])
	get_tree().quit()

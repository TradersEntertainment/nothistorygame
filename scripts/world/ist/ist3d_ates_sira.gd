extends MultiMeshInstance3D
## IST3D ateşinin saydam sırası (P6): uzaktaki sütunun dumanı önce çizilir, alevler ve kıvılcımlar en son. Sütunlar durduğu için sıra ancak kamera
## yer değiştirince bozulur; öyleyse örnek belleği yeniden dizilir (≈ 400 örnek, 8.000 sayı).
var duman: Array = []
var ust: Array = []
var _sira := []
var _t := 0.0


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.25
	var c := get_viewport().get_camera_3d()
	if c != null:
		diz(to_local(c.global_position))


func diz(goz: Vector3, ilk := false) -> void:
	var s := []
	for L: Array in [duman, ust]:
		var d := range(L.size())
		d.sort_custom(func(a, b): return (L[a][0] - goz).length_squared() > (L[b][0] - goz).length_squared())
		s.append(d)
	if s == _sira and not ilk:
		return
	_sira = s
	var b := PackedFloat32Array()
	for k in 2:
		for i: int in s[k]:
			b.append_array([duman, ust][k][i][1])
	if multimesh.instance_count != b.size() / 20:
		multimesh.instance_count = b.size() / 20
	multimesh.buffer = b

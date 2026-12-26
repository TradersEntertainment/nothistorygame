extends Node
## 37o gedik ağzının ölçüsü: her z'de iki yana ışın (açıklık), zemin yüksekliği. Kullanım: kapak.sh 37o --kod
var ch: Node3D

func _ready() -> void:
	var uz := ch.get_world_3d().direct_space_state
	var ray := func(a: Vector3, b: Vector3) -> Vector3:
		var q := PhysicsRayQueryParameters3D.create(a, b, 1)
		var h := uz.intersect_ray(q)
		return h["position"] if not h.is_empty() else Vector3.INF
	for iz in 15:
		var z := 11.0 + iz * 0.5
		var y0: float = ch._floor_y(0.0, z)
		var s := ""
		for dy: float in [0.4, 1.0, 1.8, 2.6]:
			var o := Vector3(0, y0 + dy, z)
			var l: Vector3 = ray.call(o, o + Vector3(-7, 0, 0))
			var r: Vector3 = ray.call(o, o + Vector3(7, 0, 0))
			s += "  +%.1f:[%.2f %.2f]" % [dy, l.x if l != Vector3.INF else -99.0, r.x if r != Vector3.INF else 99.0]
		var zs := ""
		for ix in 11:
			zs += " %.2f" % ch._floor_y(-5.0 + ix, z)
		print("Z37 z=%.1f y0=%.2f%s | zemin x-5..5:%s" % [z, y0, s, zs])
	for x: float in [-9.0, -7.0, -6.0, -5.0, -4.6, 4.6, 5.0, 6.0, 7.0, 9.0]:
		print("Z37 yol x=%.1f bos=%s y=%.2f" % [x, ch.sur.dis_yol_bos(x), ch._floor_y(x, 15.6)])

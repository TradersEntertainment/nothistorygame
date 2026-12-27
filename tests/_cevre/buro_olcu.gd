extends Node3D
## Surun önündeki ölçüler (kare noktası seçmek için). bassiz.sh ile
func _ready() -> void:
	for b: String in ["26", "26o", "32o"]:
		var sur := SurSet.sec(b)
		print("OLCU %s ofs=%s ova_y=%.2f hendek=%.1f..%.1f ova_ofs=%s dis_sur=%.1f teras=%.2f yol_y=%.2f yol_z=%.1f set_ofs=%s" % [b, sur.ofs, sur.ova_y(), sur.hendek_z0(), sur.hendek_z1(), sur.ova_ofs(), sur.dis_sur_z1(), sur.teras_y(), sur.dis_yol_y(), sur.dis_yol_z(), sur.ofs])
		if b != "26":
			continue
		SurSet.etkin = sur
		var a := Assault.new()
		a.sur = sur
		a.keep = Rect2(-40.0, -10.0, 80.0, 36.0 + sur.ova_ofs().z)
		a.live_span = 30.0
		add_child(a)
		await a.build()
		print("TOP %s" % [a.gun_spots])
		for n in a.find_children("YanikYigin*", "", true, false):
			var g: Vector3 = (n as Node3D).global_position
			print("YIGIN %s zemin=%.2f" % [g.snapped(Vector3.ONE * 0.1), sur.zemin_y(g.x, g.z)])
		var i := 0
		for bl in a._bloklar:
			i += 1
			if i % 5 == 0:
				print("BLOK ", bl)
		var p: Vector3 = a._ova.to_global(a._army_pts[0])
		print("ASKER0 %s" % p)
	print("DERS %s boy=%s FLOOR_H=%s" % [EdirnePalace.DERS, EdirnePalace.DERS_SIZE, EdirnePalace.FLOOR_H])
	get_tree().quit()

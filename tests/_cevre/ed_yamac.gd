extends Node3D
## Marmara yamacı ve uzak kıyı surları (horn_world.gd): başsız kurulum, yükseklik ve süre. bassiz.sh res://tests/_cevre/ed_yamac.tscn [bölge]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var b: String = a[0] if a.size() > 0 else "slipway"
	var t := Time.get_ticks_msec()
	var w := World1453.build(self, b, [Rect2(-60, -160, 120, 170)], false)
	print("YAMAC kuruldu ms=%d bolge=%s cocuk=%d" % [Time.get_ticks_msec() - t, b, w.get_child_count()])
	for i in 6:
		await get_tree().process_frame
	var hw := w.find_children("*", "HornWorld", true, false)
	print("YAMAC horn=%d kose=%d" % [hw.size(), HornWorld._my_y.size()])
	var kotu := 0
	var dis := 0.0
	for i in range(8, 530):
		for k in 9:
			var p := HornWorld._my_nok(i * 4.0, HornWorld.MY_W[k])
			var y := HornWorld._yamac_y(p.x, p.y + 0.001)
			var q := HornWorld._my_nok(i * 4.0 + 4.0, HornWorld.MY_W[k])
			var y2 := HornWorld._yamac_y(q.x, q.y + 0.001)
			if is_finite(y) and is_finite(y2):
				dis = maxf(dis, absf(y - y2))
		var o := HornWorld._my_nok(i * 4.0, 2.0)
		if HornWorld._yamac_y(o.x, o.y) < HornWorld._kiyi_kaba(o.x, o.y):
			kotu += 1
	print("YAMAC en buyuk boyuna basamak=%.2f ortmeyen istasyon=%d" % [dis, kotu])
	for i in range(0, 536, 30):
		var s := PackedStringArray()
		for wv: float in [1.5, 6.0, 12.0, 20.0, 30.0, 41.0]:
			var o := HornWorld._my_nok(i * 4.0 + 1.0, wv)
			s.append("%.1f/%.1f" % [HornWorld._kiyi_kaba(o.x, o.y), HornWorld.kiyi_surf(o.x, o.y)])
		print("YAMAC t=%d  %s" % [i * 4, "  ".join(s)])
	var n := 0
	for m: MeshInstance3D in w.find_children("MarmaraYamaci*", "MeshInstance3D", true, false):
		n += 1
	print("YAMAC parca=%d" % n)
	var bh := w.find_child("SurArkasiBahce", true, false)
	if bh:
		var say := {}
		var uc := 0
		for c in bh.get_children():
			var ad := String(c.name).rstrip("0123456789")
			say[ad] = int(say.get(ad, 0)) + 1
			if c is MeshInstance3D:
				uc += (c as MeshInstance3D).mesh.surface_get_array_index_len(0) / 3
		print("YAMAC bahce cocuk=%d ag ucgen=%d %s" % [bh.get_child_count(), uc, str(say)])
	get_tree().quit()

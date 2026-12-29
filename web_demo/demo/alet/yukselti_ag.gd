extends SceneTree
## YÜKSELTİYİ GÖRÜNEN AĞDAN DÜZELTİR: oyunun ızgarası basit çarpışma kutularından gelir; hendek dolgusu orada görünenden genişti ve gedikten
## dökülen taşlar havada kalıyordu. Hendek şeridindeki her ızgara noktası pişmiş ağın üst yüzüne indirilir (yalnız iner, hiç yükselmez).
## yap.sh her yapımda koşar (1 sn; düzelmiş ızgarada bir şey değiştirmez). Tek başına: godot --headless --path C:/oyun/web/demo -s alet/yukselti_ag.gd
const YER := "res://pismis/"

func _init() -> void:
	for ad in DirAccess.get_files_at("res://tanim"):
		var t: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tanim/" + ad)) if ad.ends_with(".json") else null
		if t is Dictionary and t.has("saha") and (t["saha"] as Dictionary).get("sur", {}).has("hendek_z"):
			_duzelt(t["saha"]["sur"])
	quit()


func _duzelt(s: Dictionary) -> void:
	var y: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(YER + "yukselti.json"))
	var b := FileAccess.get_file_as_bytes(YER + "yukselti.bin")
	var en := int(y["en"])
	var boy := int(y["boy"])
	var ad: float = y["adim"]
	var j0 := int(ceil((float(s["hendek_z"][0]) - 0.5 - float(y["z0"])) / ad))
	var j1 := int(floor((float(s["hendek_z"][1]) - float(y["z0"])) / ad))
	var n := 0
	var ortak := _ust(["sur", "ova"], y, j0, j1, {})
	for k in int(y["kat"]):
		var h := _ust(["gedik_%d" % k], y, j0, j1, ortak)
		for j in range(j0, j1 + 1):
			for i in en:
				var o := ((k * boy + j) * en + i) * 2
				var yeni: float = h.get(j * en + i, NAN)
				if not is_nan(yeni) and yeni < b.decode_half(o) - 0.12:
					b.encode_half(o, yeni)
					n += 1
	FileAccess.open(YER + "yukselti.bin", FileAccess.WRITE).store_buffer(b)
	print("YUKSELTI AG: %d nokta indi" % n)


## Izgara noktalarının üstündeki en yüksek yüz (-2,9 m üstü zemin değildir: korkuluk, kazık)
func _ust(liste: Array, y: Dictionary, j0: int, j1: int, bas: Dictionary) -> Dictionary:
	var h := bas.duplicate()
	var en := int(y["en"])
	var a: float = y["adim"]
	var x0: float = y["x0"]
	var z0: float = y["z0"]
	for ad: String in liste:
		if not ResourceLoader.exists(YER + ad + ".scn"):
			continue
		var kok := (load(YER + ad + ".scn") as PackedScene).instantiate()
		for mi: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
			if mi.name.contains("kesik"):
				continue      # ot ve kesik yapraklar
			for u in mi.mesh.get_surface_count():
				var d := mi.mesh.surface_get_arrays(u)
				var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX]
				for t in range(0, ix.size(), 3):
					var p := v[ix[t]]
					var q := v[ix[t + 1]]
					var r := v[ix[t + 2]]
					var ja := maxi(j0, int(ceil((minf(p.z, minf(q.z, r.z)) - z0) / a)))
					var jb := mini(j1, int(floor((maxf(p.z, maxf(q.z, r.z)) - z0) / a)))
					if ja > jb:
						continue
					var ia := maxi(0, int(ceil((minf(p.x, minf(q.x, r.x)) - x0) / a)))
					var ib := mini(en - 1, int(floor((maxf(p.x, maxf(q.x, r.x)) - x0) / a)))
					var al := (q.x - p.x) * (r.z - p.z) - (r.x - p.x) * (q.z - p.z)
					if absf(al) < 0.00001:
						continue
					for j in range(ja, jb + 1):
						for i in range(ia, ib + 1):
							var x := x0 + i * a
							var z := z0 + j * a
							var m := ((q.x - x) * (r.z - z) - (r.x - x) * (q.z - z)) / al
							var o := ((r.x - x) * (p.z - z) - (p.x - x) * (r.z - z)) / al
							if m < 0.0 or o < 0.0 or m + o > 1.0:
								continue
							var hh := m * p.y + o * q.y + (1.0 - m - o) * r.y
							var c := j * en + i
							if hh < -2.9 and hh > float(h.get(c, -99.0)):
								h[c] = hh
		kok.free()
	return h

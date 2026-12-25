extends Node
## Kalabalık ağının sadeleşme basamakları: dokusuz ve dokulu üretimin üçgen sayıları yan yana
const P := preload("res://scripts/npc/g_deri_pisir.gd")
func _ready() -> void:
	await get_tree().process_frame
	var l := [["kirmizi", func(): return Crowd.ottoman(Color("b3262d"), "bork", "spear", "")], ["kir_otur", func(): return Crowd.ottoman(Color("b3262d"), "bork", "", "sit_ground")],
		["azap", func(): return Crowd.ottoman(Color("8a6a4a"), "turban", "spear", "")], ["bizans", func(): return Crowd.byzantine(Color("5a4a7a"), "spear", "")],
		["isci", func(): return Crowd.civilian(Color("7a5a3a"), "turban", "", "osm_isci")]]
	for e: Array in l:
		var t := Time.get_ticks_msec()
		var m: ArrayMesh = (e[1] as Callable).call()
		var a := m.surface_get_arrays(0)
		var t1 := Time.get_ticks_msec()
		var s := "ORDLOD %s %s kose=%d tam=%d pis=%dms" % [e[0], m.get_meta("gderi", "-"), (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, t1 - t]
		for ad: String in ["lod_dizinleri", "lod_dizinleri_uv", "lod_dizinleri_kisi"]:
			var t2 := Time.get_ticks_msec()
			var d: Dictionary = P.lod_dizinleri(a) if ad == "lod_dizinleri" else (P.lod_dizinleri_uv(a) if ad == "lod_dizinleri_uv" else P.lod_dizinleri_kisi(a))
			s += "\n   %s %dms: " % [ad, Time.get_ticks_msec() - t2]
			for k in d:
				s += "%.4f=%d  " % [float(k), (d[k] as PackedInt32Array).size() / 3]
		print(s)
	get_tree().quit()

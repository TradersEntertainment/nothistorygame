extends Node3D
## KADRO İÇE AKTARILMIŞ AĞ (ekransız): GLB'nin oyuna girdiği köşe sırası, UV ve üçgenleri → <out>/<ad>.ilk.bin (int32 köşe, int32 dizin; yer, UV, dizin). astar_sec.py köşeyi bununla tanır.
## bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kadro_ilk.tscn --out=<klasör> [--kim=a,b]
func _ready() -> void:
	var out := ""
	var kim := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--kim="): kim = a.substr(6).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	if kim.is_empty():
		for f in DirAccess.get_files_at("res://assets/models/g/kadro"):
			if f.ends_with(".glb.import"):
				kim.append(f.get_slice(".", 0))
	var n := 0
	for ad in kim:
		var ps := load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene
		if ps == null:
			print("KADROILK yok ", ad)
			continue
		var kok := ps.instantiate()
		for c in kok.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null or mi.skin == null:
				continue
			var ar := mi.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
			var f := FileAccess.open("%s/%s.ilk.bin" % [out, ad], FileAccess.WRITE)
			f.store_32(v.size())
			f.store_32(ix.size())
			f.store_buffer(v.to_byte_array())
			f.store_buffer((ar[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array())
			f.store_buffer(ix.to_byte_array())
			n += 1
			break
		kok.free()
	print("KADROILK BITTI ", n)
	OS.kill(OS.get_process_id())

extends SceneTree
## Geniş arazi ızgarası (ufuk sırtları için): godot --headless --path . -s docs/_kanit_semt/s3/arac/siluet/dok_genis.gd -- KLASÖR  → genis.f32 (50 m; x −4200..4200, z −3850..3850)
func _init() -> void:
	var a := PackedFloat32Array()
	for j in 155:
		for i in 169:
			var x := -4200.0 + i * 50.0
			var z := -3850.0 + j * 50.0
			a.append(IstGeo.h_ham(x, z))
	FileAccess.open(OS.get_cmdline_user_args()[0].path_join("genis.f32"), FileAccess.WRITE).store_buffer(a.to_byte_array())
	print("GENIS ", a.size())
	quit(0)

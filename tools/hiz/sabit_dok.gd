extends SceneTree
## HIZ 44: betik sabitlerini çeviriciye döker. Kullanım:
##   godot --headless --path . --script res://tools/hiz/sabit_dok.gd -- cikti=/tam/yol.json res://a.gd res://b.gd ...
## Sayı/vektör türleri var_to_bytes onaltılığıyla (bit bit), betik ve kaynaklar yoluyla, gerisi yalnız tür adıyla yazılır.


func _initialize() -> void:
	var cik := {}
	var yol := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("cikti="):
			yol = a.substr(6)
			continue
		var s: Variant = load(a)
		if not (s is GDScript):
			printerr("SABITDOK yüklenemedi: ", a)
			continue
		var d := {}
		var m: Dictionary = (s as GDScript).get_script_constant_map()
		for k: Variant in m:
			var v: Variant = m[k]
			var t := typeof(v)
			if v is GDScript:
				d[str(k)] = ["betik", (v as GDScript).resource_path]
			elif v is Object:
				d[str(k)] = ["nesne", (v as Object).get_class()]
			elif t in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2, TYPE_VECTOR3, TYPE_QUATERNION, TYPE_BASIS,
					TYPE_TRANSFORM3D, TYPE_COLOR, TYPE_VECTOR2I, TYPE_VECTOR3I]:
				d[str(k)] = [type_string(t), var_to_bytes(v).hex_encode()]
			elif t == TYPE_ARRAY and (v as Array).is_typed():
				d[str(k)] = ["Array", type_string((v as Array).get_typed_builtin())]
			else:
				d[str(k)] = [type_string(t), ""]
		cik[a] = d
	var f := FileAccess.open(yol, FileAccess.WRITE)
	f.store_string(JSON.stringify(cik))
	f.close()
	print("SABITDOK ", cik.size(), " betik")
	quit()

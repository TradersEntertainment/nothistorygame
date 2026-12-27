extends Node
## kumas_yer.tscn -- --b=26o [--sn=60]: sahnede "instance uniform" kullanan ağ sayısı (motorun sınırı 256). Görünen ve gizli ayrı yazılır.
var _bak := {}

func _ready() -> void:
	var b := "26o"
	var sn := 60.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--b="): b = a.trim_prefix("--b=")
		elif a.begins_with("--sn="): sn = float(a.trim_prefix("--sn="))
	var t := get_tree()
	await t.process_frame
	t.current_scene = null      # yoksa sahne değişirken bu düğüm de silinir, sayım hiç yazılmaz
	t.change_scene_to_file("res://scenes/chapter%s.tscn" % b)
	for i in 4:
		var bas := Time.get_ticks_msec()
		while Time.get_ticks_msec() - bas < sn * 250.0:
			await t.process_frame
		_say(b)
	t.quit()

func _var_mi(m: Material) -> bool:
	while m != null:
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			var s := (m as ShaderMaterial).shader
			if not _bak.has(s):
				_bak[s] = "instance uniform" in s.code or "giysi_kumas.gdshaderinc" in s.code
			if _bak[s]:
				return true
		m = m.next_pass
	return false

func _say(b: String) -> void:
	var g := 0
	var z := 0
	var kim := {}
	var bir := 0      # gizlenirken yerini bırakan eski giysi ağları (G_DERI._kumas_birak): düzeltme olmasa bunlar da sayılırdı
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi.has_meta("kumas_mat"): bir += 1
		var v := _var_mi(gi.material_override) or _var_mi(gi.material_overlay)
		if not v and gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
			var mi := gi as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				v = v or _var_mi(mi.get_surface_override_material(i)) or _var_mi(mi.mesh.surface_get_material(i))
		if not v:
			continue
		if gi.is_visible_in_tree(): g += 1
		else: z += 1
		var k := "kumas" if gi.has_meta("kumas_baked") else String(gi.name).rstrip("0123456789")
		kim[k] = int(kim.get(k, 0)) + 1
	print("KUMAS_YER %s gorunen=%d gizli=%d toplam=%d (birakilan %d, duzeltmesiz %d) sinir=256 %s" % [b, g, z, g + z, bir, g + z + bir, kim])

extends SceneTree
## ELDEKİNİN UCU: pişmiş kişinin (.res) elindeki eşyanın en üst köşesini her kemik satırı için bulur, dosyaya "uc" olarak yazar (meşalenin alevi oraya konur).
## Pişirirken "uc" istenmediyse sonradan eklemek için. Ekran dışı pencereyle koşulur:
##   godot --path <proje> --rendering-driver opengl3 --position -6000,-1430 -s res://alet/uc_ekle.gd -- C:/…/azap_mesale.res

func _init() -> void:
	await process_frame
	for y in OS.get_cmdline_user_args():
		var r: Resource = load(y)
		var d: Dictionary = r.get_meta("figur")
		var a: Array = (d["aglar"][0] as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var c = a[Mesh.ARRAY_CUSTOM0]
		var im: Image = (d["kemik"] as Texture2D).get_image()
		var adim: int = c.size() / v.size()
		var yer := func(s: int, i: int) -> Vector3:
			var b: int = (int(c[i * adim]) & 255) * 3
			var h := Vector4(v[i].x, v[i].y, v[i].z, 1.0)
			var o := []
			for k in 3:
				var q := im.get_pixel(b + k, s)
				o.append(Vector4(q.r, q.g, q.b, q.a).dot(h))
			return Vector3(o[0], o[1], o[2])
		var en := -1
		for i in v.size():
			if u[i].x < -0.5 and (en < 0 or yer.call(0, i).y > yer.call(0, en).y):      # eşyanın dokusu yok: UV eksi
				en = i
		if en < 0:
			print("UC YOK ", y)
			continue
		var l := PackedVector3Array()
		for s in im.get_height():
			l.append(yer.call(s, en))
		d["uc"] = l
		r.set_meta("figur", d)
		print("UC YAZILDI %s satir=%d ilk=%s kayit=%d" % [y, l.size(), l[0], ResourceSaver.save(r, y, ResourceSaver.FLAG_COMPRESS)])
	quit()

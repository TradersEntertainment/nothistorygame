extends RefCounted
## Kadro kişilerine oyunun içinden, oyuncunun göz hizasından yakın bakış. kapak.sh --kod=C:/oyun/ot/tests/_cevre/kadro_oyun.gd (ya da --tur satırında "kod")
## --kisi=kanuni,hasan : aranan kadro adları (açık bölümde olanlar çekilir)   --ky=<klasör> : <bolum>_<ad>_{on,yan,arka,bas}.jpg   --kac=1 : aynı addan en çok kaç kişi
## Bitince "KADROOYUN BITTI <bolum> <kare>" yazar; --son=<bolum> verilen bölüm bitince oyun kapanır (kuyruk beklemesin).
## --cagir=13:_wrong_year_scene : o bölümde kişilerden önce bölümün kendi sahne işlevi çağrılır (1977 düğünü gibi ortada kurulan sahne)

func kos(ch: Node, pl: Node) -> void:
	var t := ch.get_tree()
	var a := {}
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	var kim := String(a.get("kisi", "")).split(",", false)
	var y := String(a.get("ky", "C:/oyun/kare/kapak"))
	if FileAccess.file_exists(y.path_join("kisi.txt")):      # bilet kuyruktayken listeye ad eklemek için (virgüllü)
		kim.append_array(FileAccess.get_file_as_string(y.path_join("kisi.txt")).strip_edges().split(",", false))
	DirAccess.make_dir_recursive_absolute(y)
	var b := ch.scene_file_path.get_file().get_basename().trim_prefix("chapter")
	var c := Camera3D.new()
	c.far = 3000.0
	c.near = 0.05
	if pl and pl.get("camera"):
		c.cull_mask = pl.camera.cull_mask
		c.attributes = pl.camera.attributes
	t.root.add_child(c)
	if pl:
		pl.set("frozen", true)
		pl.visible = false
		pl.set("collision_layer", 0)
		pl.set("collision_mask", 0)
	var say := {}
	var kac := 0
	var pp: Vector3 = pl.global_position if pl else Vector3.ZERO
	for cg in String(a.get("cagir", "")).split(",", false):
		if cg.get_slice(":", 0) == b and ch.has_method(cg.get_slice(":", 1)):
			ch.call(cg.get_slice(":", 1))
			await t.create_timer(9.0).timeout
	var ks: Array = t.root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return (n is Person or n is Soldier) and (n as Node3D).is_visible_in_tree() and _ad(n) in kim)
	ks.sort_custom(func(p: Node3D, q: Node3D) -> bool: return p.global_position.distance_squared_to(pp) < q.global_position.distance_squared_to(pp))
	for k: Node3D in ks:
		var ad := _ad(k)
		if int(say.get(ad, 0)) >= int(a.get("kac", "1")):
			continue
		say[ad] = int(say.get(ad, 0)) + 1
		# [ad, açı, uzaklık, kamera yüksekliği, bakılan yükseklik, fov]
		for g: Array in [["on", 0.35, 2.3, 1.62, 0.95, 58.0], ["yan", 1.5, 1.25, 1.65, 1.5, 48.0], ["arka", 2.85, 2.3, 1.62, 0.95, 58.0], ["bas", 2.5, 1.05, 1.7, 1.55, 46.0]]:
			if not is_instance_valid(k):
				break
			var kp := k.global_position
			var ac := float(g[1])
			var en := -1.0
			for d: float in [0.0, 0.3, -0.7, 0.6, -1.0]:      # duvar, eşya araya girmesin
				var yon := k.global_basis.z.normalized().rotated(Vector3.UP, float(g[1]) + d)
				var u := _bos(k, pl, kp + Vector3(0, float(g[4]), 0), kp + yon * float(g[2]) + Vector3(0, float(g[3]), 0))
				if u > en + 0.05:
					en = u
					ac = float(g[1]) + d
				if u >= 0.99:
					break
			var yn := k.global_basis.z.normalized().rotated(Vector3.UP, ac)
			var bak := kp + Vector3(0, float(g[4]), 0)
			c.global_position = bak.lerp(kp + yn * float(g[2]) + Vector3(0, float(g[3]), 0), maxf(0.3, en * 0.95))
			c.look_at(bak)
			c.fov = float(g[5])
			c.current = true
			if pl:
				pl.global_position = c.global_position - Vector3(0, 1.6, 0)
			for e in t.root.find_children("*", "CanvasLayer", true, false):
				(e as CanvasLayer).visible = false
			for i in 14:
				await t.process_frame
				if is_instance_valid(k):      # yürüyen kişi kameradan çıkmasın
					var ky := k.global_position - kp
					kp += ky
					c.global_position += ky
					if pl:
						pl.global_position += ky
			c.current = true
			await RenderingServer.frame_post_draw
			c.get_viewport().get_texture().get_image().save_jpg(y.path_join("%s_%s%s_%s.jpg" % [b, ad, "" if int(say[ad]) == 1 else str(say[ad]), g[0]]), 0.92)
			kac += 1
	print("KADROOYUN BITTI %s %d kare; bulunan: %s" % [b, kac, ", ".join(PackedStringArray(say.keys()))])
	c.queue_free()
	if String(a.get("son", "")) == b:
		OS.kill(OS.get_process_id())


func _ad(k: Node) -> String:
	var g := k.get_node_or_null("GDeri")
	return str(g.get("ad")) if g else ""


## Bakılan yerden kameraya açık yolun oranı (0..1)
func _bos(k: Node3D, pl: Node, x: Vector3, y: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(x, y)
	var ex: Array[RID] = []
	for n in k.find_children("*", "CollisionObject3D", true, false):
		ex.append((n as CollisionObject3D).get_rid())
	if k is CollisionObject3D:
		ex.append((k as CollisionObject3D).get_rid())
	if pl is CollisionObject3D:
		ex.append((pl as CollisionObject3D).get_rid())
	q.exclude = ex
	var r := k.get_world_3d().direct_space_state.intersect_ray(q)
	return 1.0 if r.is_empty() else x.distance_to(r["position"]) / x.distance_to(y)

extends Node
## Yüz galerisi: kişiyi konuşma uzaklığından (1,2 m), oyuncunun görüş açısıyla (72) çeker; yüzü ekran pikseliyle kırpar.
## kapak.sh içinden açılır (bölüm hazır olunca --kod ile eklenir); bölümde olan kişi yerinde, olmayan boş stüdyoda çekilir:
## ET=x bash C:/oyun/arac/kapak.sh 3 --kim=a,b --et=x --kodbekle=600 "--kod=var n = load('res://tests/_cevre/yuz_kare.tscn').instantiate()|n.ch = ch|ch.get_tree().root.add_child(n)"
## [--studyo=a,b: bölümde olsa da stüdyoda çek (görünmeyen yerde oturan)] [--uzak=1.2] [--ac=0;28;-55] [--boy=560] [--tam=1: tam kare de]  → kare/kapak/<et>.jpg
## [--konus=1: kişi konuşurken, ağzı açıkken çek (en çok 5 sn beklenir); --konus=son: yalnız son açıda]
var ch: Node
var _a := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			_a[s.substr(2, i - 2)] = s.substr(i + 1)
	var kim := String(_a.get("kim", "arkeolog_3024")).split(",")
	var kisiler: Array[Node3D] = []
	var c := Camera3D.new()
	c.near = 0.05
	var pl: Node3D = ch.get("player") if ch else null
	if pl and pl.get("camera"):
		c.cull_mask = pl.camera.cull_mask
		c.attributes = pl.camera.attributes
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.22, 0.25)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.94, 0.86)
	env.ambient_light_energy = 0.62
	var d := DirectionalLight3D.new()
	d.rotation_degrees = Vector3(-38, 32, 0)
	d.light_energy = 0.75
	d.visible = false
	add_child(d)
	var studyo: Array[Node3D] = []
	for i in kim.size():
		var bul: Node3D = null
		if ch and not kim[i] in String(_a.get("studyo", "")).split(","):
			for n in ch.find_children("*", "Node3D", true, false):
				if (n is Person or n is Soldier) and n.get_node_or_null("GDeri") and str(n.get_node("GDeri").ad) == kim[i]:
					bul = n
					break
		if bul == null:
			bul = Person.new({})
			bul.set_meta("gderi_model", kim[i])
			add_child(bul)
			bul.global_position = Vector3(i * 4.0, 400, 0)
			studyo.append(bul)
		kisiler.append(bul)
	get_tree().root.add_child.call_deferred(c)
	await get_tree().create_timer(3.0).timeout
	var acl := String(_a.get("ac", "0;28;-55")).split(";")
	var W := int(_a.get("boy", "560"))
	var o := Image.create(W * acl.size(), W * kisiler.size(), false, Image.FORMAT_RGB8)
	c.fov = 72.0
	c.current = true
	for i in kisiler.size():
		var k := kisiler[i]
		for t in 60:      # model iş parçacığında kuruluyor
			if k.get_node_or_null("GDeri") and k.get_node("GDeri").skel:
				break
			await get_tree().create_timer(0.25).timeout
		var g := k.get_node_or_null("GDeri")
		if g == null:
			printerr("YUZKARE model yok ", k.name)
			continue
		var sk: Skeleton3D = g.skel
		var st := k in studyo
		c.environment = env if st else null
		d.visible = st
		var ac_ := 0.0
		for j in acl.size():
			var kon: bool = _a.has("konus") and (_a["konus"] != "son" or j == acl.size() - 1)
			if kon:
				k.set("chatting", true)      # satırsız konuşma: hece salınımı (g_deri_yuz.gd _sohbet)
			var bas := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin + Vector3(0, 0.07, 0)
			var on := k.global_basis.z.normalized().rotated(Vector3.UP, deg_to_rad(float(acl[j])))
			c.global_position = bas + on * float(_a.get("uzak", "1.2")) + Vector3(0, 0.03, 0)
			c.look_at(bas)
			for e in get_tree().root.find_children("*", "CanvasLayer", true, false):
				(e as CanvasLayer).visible = false
			await get_tree().create_timer(0.5 if j == 0 else 0.15).timeout
			var bas_ms := Time.get_ticks_msec()
			while kon and _acik(g) < 0.22 and Time.get_ticks_msec() - bas_ms < 5000:
				await get_tree().process_frame
			for t in 0 if kon else 2:      # kişi kıpırdıyor: çekimden hemen önce yeniden nişanla
				bas = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin + Vector3(0, 0.07, 0)
				on = k.global_basis.z.normalized().rotated(Vector3.UP, deg_to_rad(float(acl[j])))
				c.global_position = bas + on * float(_a.get("uzak", "1.2")) + Vector3(0, 0.03, 0)
				c.look_at(bas)
				await get_tree().process_frame
			c.current = true
			await RenderingServer.frame_post_draw
			ac_ = maxf(ac_, _acik(g))
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			if _a.has("tam") and j == 0:
				im.save_jpg("%s/%s%s_tam.jpg" % [_a.get("out", "C:/oyun/kare/kapak"), String(_a.get("et", "")), str(g.ad)], 0.95)
			o.blit_rect(im, Rect2i((im.get_width() - W) / 2, (im.get_height() - W) / 2, W, W), Vector2i(j * W, i * W))
		if _a.has("konus"):
			k.set("chatting", false)
		printerr("YUZKARE ", g.ad, " studyo" if st else " bolumde", " agiz=%.2f" % ac_ if _a.has("konus") else "")
	o.save_jpg("%s/%s.jpg" % [_a.get("out", "C:/oyun/kare/kapak"), String(_a.get("et", "x"))], 0.96)
	printerr("YUZKARE BITTI")
	OS.kill(OS.get_process_id())


## Ağzın o anki açıklığı (yamalı yüzde karışım şekli, ötekilerde çene ağırlığı); yüzü olmayanda beklenmez
func _acik(g) -> float:
	var y = g._yuz
	if y == null:
		return 1.0
	return float(y._yama_acik) if y._yama else float(y.w["agiz_ac"])

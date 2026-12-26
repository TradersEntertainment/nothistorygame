extends Node
## Sırt galerisi: kişiyi yandan ve arkadan, oyunun hazırladığı son biçimiyle çeker (sırt düz mü, kavisli mi). kapak.sh içinden:
## bash C:/oyun/arac/kadro/sirt/cek.sh <etiket> <ad,ad>   (hangi oyunun kadrosu olursa olsun; kişi listesi yalnız argümandan)
## [--yer=a,b: bölümde kendi yerinde çekilecekler, ötekiler boş stüdyoda] [--ac=90;145;180 (0 ön)] [--otur=a,b: iskemlede] [--bak=0.9: bakılan yükseklik, --uzak=1.2: uzaklık (bilek, etek)] → kare/kapak/<et>.jpg
## [--kemik=R_Forearm: kamera o kemiğe bakar (dirsek, bilek)] [--goz=1.65: kamera oyuncunun göz hizasında] [--bekle=4: kareler arası sn; ac=90;90;90 ile zaman dizisi] [--cagir=bureau._fg_face:dio:6: her kareden önce bölümün işlevi çağrılır (konuşurken çekmek için)] Aynı koşuda başka galeri: --is=<dosya> (yoksa kare/kapak/<et>.is), her satır boşlukla ayrılmış ad=değer (et kim ac bak uzak…; kumas=0: giysi düzeltmesi kapalı; en sona yazın: pelerinlide kemik sayısı değişir, ardından açık çekilen kişi bozulur)
var ch: Node
var _a := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			_a[s.substr(2, i - 2)] = s.substr(i + 1)
	await _galeri()
	var isler := str(_a.get("is", ""))
	if isler == "":
		isler = "C:/oyun/kare/kapak/%s.is" % str(_a.get("et", "sirt"))
	if FileAccess.file_exists(isler):
		for st in FileAccess.get_file_as_string(isler).split("\n", false):
			_a = {"boy": "640"}
			for q in st.strip_edges().split(" ", false):
				_a[q.get_slice("=", 0)] = q.substr(q.find("=") + 1)
			if str(_a.get("kumas", "1")) == "0":
				OS.set_environment("GDERI_KUMAS0", "1")
			await _galeri()
			OS.unset_environment("GDERI_KUMAS0")
	OS.kill(OS.get_process_id())      # kapanışta sürücü çökmesin (yuz_kare.gd ile aynı)


func _galeri() -> void:
	var kim := String(_a.get("kim", "buro_sabri")).split(",")
	var otur := String(_a.get("otur", "")).split(",", false)
	var c := Camera3D.new()
	c.near = 0.05
	c.fov = 42.0
	var pl: Node3D = ch.get("player") if ch else null
	if pl and pl.get("camera"):
		c.cull_mask = pl.camera.cull_mask
		c.attributes = pl.camera.attributes
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.38, 0.4)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.94, 0.86)
	env.ambient_light_energy = 0.5
	var d := DirectionalLight3D.new()
	d.rotation_degrees = Vector3(-38, 100, 0)
	d.light_energy = 0.9
	d.visible = false
	add_child(d)
	var kisiler: Array[Node3D] = []
	var studyo: Array[Node3D] = []
	for i in kim.size() + otur.size():
		var ad := kim[i] if i < kim.size() else otur[i - kim.size()]
		var bul: Node3D = null
		if ch and ad in String(_a.get("yer", "")).split(",") and i < kim.size():
			for n in ch.find_children("*", "Node3D", true, false):
				if (n is Person or n is Soldier) and n.get_node_or_null("GDeri") and str(n.get_node("GDeri").ad) == ad:
					bul = n
					break
		if bul == null:
			bul = Person.new({})
			bul.set_meta("gderi_model", ad)
			add_child(bul)
			bul.global_position = Vector3(i * 6.0, 400, 0)
			studyo.append(bul)
			if i >= kim.size():
				bul.set_activity("sit")
		kisiler.append(bul)
	get_tree().root.add_child.call_deferred(c)
	await get_tree().create_timer(5.0).timeout
	var acl := String(_a.get("ac", "90;145;180")).split(";")
	var W := int(_a.get("boy", "480"))
	var o := Image.create(W * acl.size(), W * kisiler.size(), false, Image.FORMAT_RGB8)
	c.current = true
	for i in kisiler.size():
		var k := kisiler[i]
		for t in 60:      # model iş parçacığında kuruluyor
			if k.get_node_or_null("GDeri") and k.get_node("GDeri").skel:
				break
			await get_tree().create_timer(0.25).timeout
		var st := k in studyo
		c.environment = env if st else null
		d.visible = st
		var on := k.global_basis.z
		on.y = 0.0
		on = on.normalized()
		for j in acl.size():
			var y := on.rotated(Vector3.UP, deg_to_rad(float(acl[j])))
			var h := k.global_position + Vector3.UP * (float(_a.get("bak", "1.12")) if i < kim.size() else 0.8)
			if _a.has("kemik"):
				var sk: Skeleton3D = k.get_node("GDeri").skel
				h = sk.global_transform * sk.get_bone_global_pose(maxi(sk.find_bone(str(_a["kemik"])), 0)).origin
			c.global_position = h + y * float(_a.get("uzak", "1.9")) + Vector3.UP * (0.0 if _a.has("kemik") else 0.12)
			if _a.has("goz"):
				c.global_position.y = k.global_position.y + float(_a["goz"])
			c.look_at(h)
			for e in get_tree().root.find_children("*", "CanvasLayer", true, false):
				(e as CanvasLayer).visible = false
			c.current = true
			if _a.has("cagir") and ch:
				var par := str(_a["cagir"]).split(":")
				var nes: Variant = ch
				for ozellik in par[0].split(".").slice(0, -1):
					nes = nes.get(ozellik) if nes else null
				if nes:
					nes.callv(par[0].get_slice(".", par[0].get_slice_count(".") - 1), Array(par.slice(1)).map(func(x: String) -> Variant: return float(x) if x.is_valid_float() else x))
				else:
					print("SIRT cagir: bulunamadı ", _a["cagir"])
			await get_tree().create_timer(0.4 if j == 0 else float(_a.get("bekle", "0.15"))).timeout
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			var s := mini(im.get_width(), im.get_height())
			im = im.get_region(Rect2i((im.get_width() - s) / 2, (im.get_height() - s) / 2, s, s))
			im.convert(Image.FORMAT_RGB8)
			im.resize(W, W, Image.INTERPOLATE_LANCZOS)
			o.blit_rect(im, Rect2i(0, 0, W, W), Vector2i(j * W, i * W))
	var yol := "C:/oyun/kare/kapak/%s.jpg" % str(_a.get("et", "sirt"))
	o.save_jpg(yol, 0.93)
	print("KAPAK sirt ", yol, " kisi=", kisiler.size(), " studyo=", studyo.size())
	c.queue_free()
	d.queue_free()
	for k in studyo:
		k.queue_free()

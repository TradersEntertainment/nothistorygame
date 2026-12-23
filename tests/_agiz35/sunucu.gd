extends "res://tests/_agizO/cek.gd"
## G35 3. tur ÇEKİM SUNUCUSU: bölüm BİR KEZ yüklenir, aynı replik istenen her sürümle yeniden çekilir (12b, 23, 26'da çekim başına
## ≈ 10 dk yükleme gidiyordu). Kare, kamera, ışık, ses saati ve CSV cek.gd ile aynı yoldan; istekler arasında ağaç duraklatılır,
## böylece sahne (ışık, duruş) istekten isteğe aynı yerden sürer.
## İstek: <istek dizini>/istek.json; bitince istek.json silinir, <çıktı>/bitti.txt yazılır. Alanlar:
##   cikti (dizin), kip ("yakin"|"oyun"), t0, pencere, boy [en, boy], anahtar (boşsa ilk anahtar)
##   betik: true → g_deri_yuz_yama_veri/yama/yol.gd diskten yeniden okunur (gölgelendirici de)
##   glb: <mutlak yol> → ağız yaması bu GLB'nin Agiz35 ağıyla değişir ("-": eski ağız sürümü bu sunucuda yok, ayrı proje)
##   uniform: {ad: sayı ya da [r,g,b]} → yamanın gölgelendirici değerleri
##   cik: true → sunucu kapanır
const YamaS := preload("res://scripts/npc/g_deri_yuz_yama.gd")
const YolS := preload("res://scripts/npc/g_deri_yuz_yol.gd")
const VeriS := preload("res://scripts/npc/g_deri_yuz_yama_veri.gd")
var istek := ""
var _hud: Hud
var _o := {}
var _cek := false            # istek sürüyor
var _ac := false             # 3B açık (replik başladı)
var _al := false
var _say := 0
var _satirlar: PackedStringArray = []
var _t_bas := 0


func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--istek="):
			istek = a.get_slice("=", 1)
	get_tree().root.disable_3d = true
	if not RenderingServer.frame_post_draw.is_connected(_kare_sonu):
		RenderingServer.frame_post_draw.connect(_kare_sonu)


func _ready() -> void:
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		RenderingServer.frame_post_draw.disconnect(_kare_sonu)
		await super._ready()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = HIZ
	await get_tree().create_timer(bekle).timeout
	_hud = get_tree().get_first_node_in_group("hud") as Hud
	var w := 0.0
	while _hud.line_open and w < 20.0:
		await get_tree().process_frame
		w += get_process_delta_time()
	# bölümün kendi akışı bir sonraki sözünde bekler (Hud.say zincir bitene dek sırada): sahne, kamera ve kişi yerinde kalır.
	# O söze dek (geçiş, kart, ışınlanma) akış sürsün: 60 kare = 12 oyun sn'si
	_hud._chain_running += 1
	Engine.max_physics_steps_per_frame = 2
	# Bölüm 12: t5a'daki kadraj aynı kalsın. Fatih oyuncu daha girişteyken konur, sonra oyuncu yerine yürür (4,5 m; geç konursa
	# 2,6 m'de çıkıyor ve ölçü öncekiyle kıyaslanamıyor)
	if bolum == "12":
		_oyun_kam = get_viewport().get_camera_3d()
		_kisi = await _yarat(_hud)
	for i in 60:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	_oyun_kam = get_viewport().get_camera_3d()
	_kam = Camera3D.new()
	_kam.fov = 40.0
	_kam.far = 12.0
	get_tree().root.add_child(_kam)
	_kisi = _hud.find_speaker(spk)
	if _kisi == null or not is_instance_valid(_kisi) or str(_kisi.get_meta("spk", "")) != spk:
		_kisi = await _yarat(_hud)
	print("SUNUCU hazir bolum=%s kisi=%s sn=%d" % [bolum, _kisi, Time.get_ticks_msec() / 1000])
	get_tree().paused = true
	while true:
		var f := istek.path_join("istek.json")
		if not FileAccess.file_exists(f):
			OS.delay_msec(120)
			await get_tree().process_frame
			continue
		_o = JSON.parse_string(FileAccess.get_file_as_string(f))
		DirAccess.remove_absolute(f)
		if _o.get("cik", false):
			break
		_uygula_istek()
		await _replik_cek()
	get_tree().quit()


func _yuzu() -> Object:
	var g = _kisi.get_node_or_null("GDeri") if is_instance_valid(_kisi) else null
	return g._yuz if g else null


func _uygula_istek() -> void:
	var y = _yuzu()
	if y == null or y._yama == null:
		return
	var mi: MeshInstance3D = y._yama
	var mat := mi.get_surface_override_material(0) as ShaderMaterial
	if _o.get("betik", false):
		for b: GDScript in [VeriS, YamaS, YolS]:
			b.source_code = FileAccess.get_file_as_string(b.resource_path)
			var e := b.reload(true)
			if e != OK:
				print("SUNUCU HATA betik ", b.resource_path)
		var sh := Shader.new()
		sh.code = YamaS.Isik.kod((load("res://scripts/npc/g_deri_yuz_yama.gd") as GDScript).get_script_constant_map()["KOD"])          # YamaS.KOD derlemede sabitlenir: yeniden yüklenen kod görünmez
		mat.shader = sh
		YamaS._sh = sh
		y.cene = float(VeriS.ACI.get(y.ad, y.cene))
		y._yama_ar = VeriS.ARALIK.get(y.ad, y._yama_ar)
	var glb: String = _o.get("glb", "")
	if glb != "":
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		st.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
		if doc.append_from_file(glb, st) != OK:
			print("SUNUCU HATA glb ", glb)
			return
		var m: Node = doc.generate_scene(st)
		var yeni := YamaS.dugum(m)
		var g = y.g
		var kk = g._kucuk_k()
		mi.mesh = YamaS.ag(yeni.mesh, yeni.skin, y.skel, (func(v, bo, we, bone_of, mm): g._kucuk_ag(v, bo, we, bone_of, mm, kk)) if kk.min() < 0.999 else null)
		var bm := yeni.mesh.surface_get_material(0) as BaseMaterial3D
		var im := bm.albedo_texture.get_image()
		im.generate_mipmaps()
		mat.set_shader_parameter("texture_albedo", ImageTexture.create_from_image(im))
		mi.set_surface_override_material(0, mat)
		m.free()
	for k: String in _o.get("uniform", {}):
		var v = _o["uniform"][k]
		mat.set_shader_parameter(k, Vector3(v[0], v[1], v[2]) if v is Array else float(v))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	y._yama_im = -1.0
	y._son_imza = -1.0
	var isik = load("res://scripts/level/isik.gd").ornek
	if isik:
		isik._bitti.erase(mat.get_instance_id())
		isik._malz(mat)


func _replik_cek() -> void:
	var y = _yuzu()
	cikti = str(_o["cikti"])
	DirAccess.make_dir_recursive_absolute(cikti)
	for f in DirAccess.get_files_at(cikti):
		if f.begins_with("kare_") or f == "bitti.txt":
			DirAccess.remove_absolute(cikti.path_join(f))
	_kip = str(_o.get("kip", "oyun"))
	if _o.has("boy"):
		get_window().size = Vector2i(int(_o["boy"][0]), int(_o["boy"][1]))
	if _o.get("anahtar", "") != "":
		anahtar = _o["anahtar"]
	_aci = -99.0
	_hud.visible = false
	_hud._fade.color = Color(0, 0, 0, 0)
	if _kip == "yakin":
		_kamera_yerles("yakin")
		_kam.current = true
	else:
		_kam.current = false
		if _oyun_kam and is_instance_valid(_oyun_kam):
			_oyun_kam.current = true
			if bolum == "14":
				_one_koy()
	_say = 0
	_satirlar = ["kare,konum,kaynak,cene,yuvarlak,genis,konusuyor,ax,ay,kx,ky,mw"]
	_t_bas = Time.get_ticks_msec()
	get_tree().paused = false
	var bas := func(k: String) -> void:
		if k == anahtar or k.begins_with(anahtar + "_"):
			_kisi.set("talking", true)
	_hud.line_shown.connect(bas)
	_kisi.set("talking", true)
	await get_tree().create_timer(0.5).timeout
	_cek = true
	Engine.time_scale = HIZ
	_hud.line_shown.connect(func(k2: String) -> void: print("SUNUCU satir %s sahip=%s kisi=%s kon=%s" % [k2, _hud.find_speaker(spk), _kisi, _kisi.get("talking")]), CONNECT_ONE_SHOT)
	Engine.max_physics_steps_per_frame = 2          # hızlı bekleyişte kalabalığın fizik adımları kareyi 12 kat ağırlaştırıyordu
	_hud.say(spk, anahtar, true)
	var k := 0
	var gordu := false          # bu repliğin başı görüldü mü: son_konum kişinin önceki sözünden kalabiliyor (Müfide), satır hemen geçiliyordu
	while _cek and k < 2400:
		# bölümün kendi repliği açıksa ilerleme tuşuyla geçilir (30 oyun sn'si sırada beklemek yerine)
		var ysm = _yuzu()
		gordu = gordu or (_basti() and _hud._voice.playing and ysm != null and float(ysm.son_konum) < float(_o.get("t0", 0.35)))
		if _hud.line_open and (not _basti() or (gordu and not _ac and ysm != null and float(ysm.son_konum) > float(_o.get("t0", 0.35)) + 0.1)):
			if k % 2 == 0:
				_bas(true)
			else:
				_bas(false)
		await get_tree().process_frame
		k += 1
		if k % 40 == 0:
			var yy = _yuzu()
			print("SUNUCU bekle k=%d acik=%s simdiki=%s ses=%s kaynak=%s an=%s" % [k, _hud.line_open, _hud.simdiki.get("anahtar", "-"), _hud._voice.playing,
				yy.son_kaynak if yy else "yuz yok", yy._kz_an if yy else "-"])
	_bas(false)
	_ac = false
	_al = false
	_cek = false
	get_tree().root.disable_3d = true
	_hud.line_shown.disconnect(bas)
	_hud._voice.stop()
	Engine.time_scale = HIZ
	k = 0
	while _hud.line_open and k < 600:
		if k % 2 == 0:
			_bas(true)
		else:
			_bas(false)
		await get_tree().process_frame
		k += 1
	_bas(false)
	Engine.time_scale = 1.0
	_kisi.set("talking", false)
	get_tree().paused = true
	var f := FileAccess.open(cikti.path_join("olcu35_%s.csv" % _kip), FileAccess.WRITE)
	f.store_string("\n".join(_satirlar) + "\n")
	f.close()
	var b := FileAccess.open(cikti.path_join("bitti.txt"), FileAccess.WRITE)
	b.store_string("%d\n" % _say)
	b.close()
	if y != null and y._yama != null:
		var um := y._yama.get_surface_override_material(0) as ShaderMaterial
		print("SUNUCU deger uzak=%s gunduz=%s uzaklik=%.2f" % [um.get_shader_parameter("uzak"), YamaS.gunduz(YamaS.ortam(y._yama)), y._kam_uzak])
	print("SUNUCU cekim %s kare=%d sn=%.1f" % [cikti.get_file(), _say, (Time.get_ticks_msec() - _t_bas) / 1000.0])


## Bölüm 14: kamera kişi konduktan sonra dönüyor, kişi duvarın içinde kalıyordu. Oyuncunun son yerinden, bakışına en yakın ve
## 3,2 m'si açık yöne, aynı 2,6 m'ye konur; oyuncu ona döner
func _one_koy() -> void:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var uzay := pl.get_world_3d().direct_space_state
	var bak := -_oyun_kam.global_basis.z
	var a0 := atan2(bak.x, bak.z)
	var yon := Vector3(sin(a0), 0, cos(a0))
	for i in 36:
		var a := a0 + deg_to_rad(10.0 * float((i + 1) / 2) * (1.0 if i % 2 else -1.0))
		var d := Vector3(sin(a), 0, cos(a))
		var acik := true
		for yan: float in [-0.35, 0.0, 0.35]:
			for h: float in [0.5, 1.1, 1.65]:
				var b := pl.global_position + Vector3(0, h, 0) + d.cross(Vector3.UP) * yan
				var q := PhysicsRayQueryParameters3D.create(b, b + d * 3.2)
				if pl is CollisionObject3D:
					q.exclude = [(pl as CollisionObject3D).get_rid()]
				acik = acik and uzay.intersect_ray(q).is_empty()
		if acik:
			yon = d
			print("SUNUCU bos yon %d derece" % int(rad_to_deg(a - a0)))
			break
	_kisi.global_position = pl.global_position + yon * 2.6
	_kisi.global_rotation = Vector3(0, atan2(-yon.x, -yon.z), 0)
	pl.call("face", _kisi.global_position + Vector3(0, 1.6, 0))


## İlerleme tuşu olay olarak verilir: action_press() aynı karenin önceki dinleyicilerine (açık satırın döngüsü) görünmüyor
func _bas(b: bool) -> void:
	var e := InputEventAction.new()
	e.action = "advance"
	e.pressed = b
	Input.parse_input_event(e)


## istenen satır ekranda mı
func _basti() -> bool:
	var an := str(_hud.simdiki.get("anahtar", ""))
	return an == anahtar or an.begins_with(anahtar + "_")


func _process(_dt: float) -> void:
	_al = false
	if not _cek or not is_instance_valid(_kisi):
		return
	if _kip == "yakin":
		_kamera_yerles("yakin")
	if _basti() and _hud.line_open and _kisi.get("talking") != true:
		_kisi.set("talking", true)      # bölümün kendi akışı kişiyi susturabiliyor (3'te Rıza): söz sürerken konuşan odur
	var y = _yuzu()
	if y == null:
		_cek = false
		return
	if _ac and (not _hud.line_open or not _basti() or not _hud._voice.playing):
		_cek = false                    # replik pencereden kısa: ses bitti
		return
	var an := str(y._kz_an)
	if not (an == anahtar or an.begins_with(anahtar + "_")) or str(y.son_kaynak) != "ses" or not _hud.line_open or not _basti():
		return
	# bölüm aynı repliği az önce kendisi söylediyse konum eski ve sondadır: baştan başlayanı bekle
	if not _ac and float(y.son_konum) > float(_o.get("t0", 0.35)):
		return
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8
	if not _ac:
		_ac = true
		get_tree().root.disable_3d = false
	var kn := float(y.son_konum)
	var t0 := float(_o.get("t0", 0.35))
	var pn := float(_o.get("pencere", 0.95))
	if kn >= t0 - 0.10 and kn <= t0 + pn:
		_al = true
	elif kn > t0 + pn:
		_cek = false


func _kare_sonu() -> void:
	var y = _yuzu()
	if y != null and int(y._son_ms) > 0:
		y._son_ms = Time.get_ticks_msec()          # cek.gd _saat_koru
	if not _al or not _cek:
		return
	var kare := Engine.get_frames_drawn()
	get_viewport().get_texture().get_image().save_png(cikti.path_join("kare_%s_%06d.png" % [_kip, kare]))
	_say += 1
	var sk: Skeleton3D = y.skel
	var kam := get_viewport().get_camera_3d()
	var yer := func(k: String) -> Vector2:
		return kam.unproject_position(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(k)).origin)
	var r: Vector2 = yer.call("Agiz_R")
	var l: Vector2 = yer.call("Agiz_L")
	var a := 0.5 * (r + l)
	var k2: Vector2 = 0.5 * (yer.call("Kas_R") + yer.call("Kas_L"))
	_satirlar.append("%d,%.4f,%s,%.4f,%.4f,%.4f,%d,%.1f,%.1f,%.1f,%.1f,%.2f" % [kare, float(y.son_konum), str(y.son_kaynak), float(y.w["agiz_ac"]),
		float(y.w["agiz_o"]), float(y.w["agiz_e"]), int(_kisi.get("talking") == true), a.x, a.y, k2.x, k2.y, r.distance_to(l)])

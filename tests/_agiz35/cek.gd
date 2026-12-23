extends "res://tests/_agizR/cek_hizli.gd"
## G35 KAYIPSIZ ÇEKİM: tests/_agizO/cek.gd (replik, kamera, CSV aynı) + cek_hizli.gd (satırdan önce 3B kapalı). Fark: şerit
## penceresindeki kareler görünümden doğrudan PNG alınır (kare_<no>.png; --write-movie yalnız ses saatini kare saatine
## bağlamak için açık, AVI atılır). Pencere bitince çekim biter.
## Ek seçenek: --t0=<sn> (şeridin ilk karesi), --pencere=<sn> (varsayılan 0,95)
var _t0 := 0.35
var _pencere := 0.95
var _say := 0
var _al := false
var _once := INF


func _enter_tree() -> void:
	super._enter_tree()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--t0="):
			_t0 = float(a.get_slice("=", 1))
		elif a.begins_with("--pencere="):
			_pencere = float(a.get_slice("=", 1))
	if not RenderingServer.frame_post_draw.is_connected(_kare_sonu):
		RenderingServer.frame_post_draw.connect(_kare_sonu)


func _process(dt: float) -> void:
	super._process(dt)
	_al = false
	if not _kayit or not is_instance_valid(_kisi) or not (_bas_basildi or _sbas >= 0):
		return
	var g = _kisi.get_node_or_null("GDeri")
	var y = g._yuz if g else null
	if y == null:
		return
	var kn := float(y.son_konum)
	if str(y.son_kaynak) in ["ses", "saat"] and kn >= _t0 - 0.10 and kn <= _t0 + _pencere:
		_al = true
	elif _say >= 24 and kn > _t0 + _pencere:
		print("AGIZ33 BAS kip=%s kare=%d (pencere)" % [_kip, 0])
		print("AGIZ35 PENCERE bitti kare=%d" % _say)
		_olc.flush()
		_kayit = false
		get_tree().quit()


## Ölçü satırı ÇİZİMDEN SONRA (olcu35): _process'teki satır (cek.gd) yüzün son_konum'unu yüz o kare güncellenmeden okuyor, bir
## kare geride; şerit etiketi ağzın kendi karesiyle birebir olsun
var _olc35: FileAccess

## Yüz sistemi iki güncelleme arasında duvar saatiyle 500 ms geçerse sıfırlanır (g_deri_yuz.gd _guncelle: duraklatma koruması).
## Yazılım çizicide bir karenin çizimi bundan uzun sürüyor: şekil süzgeci HER karede sıfırdan başlıyordu, şeritte ağız oyunda
## olmayan tek karelik sıçramalarla görünüyordu. Çizim süresi o saate sayılmaz (oyun kare hızında bu dal hiç çalışmaz).
func _saat_koru() -> void:
	if not is_instance_valid(_kisi):
		return
	var g = _kisi.get_node_or_null("GDeri")
	if g and g._yuz and int(g._yuz._son_ms) > 0:
		g._yuz._son_ms = Time.get_ticks_msec()


func _kare_sonu() -> void:
	_saat_koru()
	if not _al or not _kayit or not is_instance_valid(_kisi):
		return
	var kare := Engine.get_frames_drawn()
	var im := get_viewport().get_texture().get_image()
	im.save_png(cikti.path_join("kare_%s_%06d.png" % [_kip, kare]))
	_say += 1
	if _olc35 == null:
		_olc35 = FileAccess.open(cikti.path_join("olcu35_%s.csv" % _kip), FileAccess.WRITE)
		_olc35.store_line("kare,konum,kaynak,cene,yuvarlak,genis,konusuyor,ax,ay,kx,ky,mw")
	var y = _kisi.get_node("GDeri")._yuz
	var sk: Skeleton3D = y.skel
	var kam := get_viewport().get_camera_3d()
	var yer := func(k: String) -> Vector2:
		return kam.unproject_position(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(k)).origin)
	var r: Vector2 = yer.call("Agiz_R")
	var l: Vector2 = yer.call("Agiz_L")
	var a := 0.5 * (r + l)
	var k: Vector2 = 0.5 * (yer.call("Kas_R") + yer.call("Kas_L"))
	_olc35.store_line("%d,%.4f,%s,%.4f,%.4f,%.4f,%d,%.1f,%.1f,%.1f,%.1f,%.2f" % [kare, float(y.son_konum), str(y.son_kaynak),
		float(y.w["agiz_ac"]), float(y.w["agiz_o"]), float(y.w["agiz_e"]), int(_kisi.get("talking") == true), a.x, a.y, k.x, k.y, r.distance_to(l)])
	_olc35.flush()

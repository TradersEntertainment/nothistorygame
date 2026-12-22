extends "res://tests/_agiz33e/cek.gd"
## agizR TANI (yalnız ölçüm aracı; oyun kodu DEĞİŞMEZ): oyun kamerası uzaklığında statik poz kareleri; her DENEMEDE yüz
## malzemesinin (g_deri_yuz.gd uzak ShaderMaterial) tekdüzeleri ve ortamın renk düzeltmesi ÇALIŞMA ANINDA değiştirilir:
## terimler tek tek kapatılıp AYNI kare (aynı poz, aynı kamera, aynı sahne ışığı) çekilir → kızıl lekenin kaynağı ölçülür.
## Kamera: konuşanın önünde (−0,35 rad yandan, cek.gd oyun yerleşimi gibi) --uzak m (varsayılan 2,4), fov 60.
## Kullanım: godot --path . --rendering-driver opengl3 --resolution 1920x1080 res://tests/_agizR/tani.tscn -- --bolum=12b
##   --spk=SPK_EMPEROR --cikti=/mutlak [--uzak=2.4] [--pozlar=ACIK;ORTA;KAPALI] [--denemeler=t0:|t1:agiz_ic_uzak_isik=0]
##   deneme: "ad:anahtar=değer,anahtar=değer"; anahtar malzeme tekdüzesi (sayı ya da "a/b/c" vec3) ya da env.<özellik>
##   (ör. env.adjustment_enabled=0). Her deneme × poz: poz_<deneme>_<poz>.png (ağız ortalı kırpım) + "TANI POZ" satırı.
##   --dondur=1: denemeler boyunca Engine.time_scale = 0 (bekleme/baş/gün ışığı donar: denemeler arası AYNI kare).

var pozlar: PackedStringArray = ["ACIK", "ORTA", "KAPALI"]
var denemeler: PackedStringArray = ["t0:"]
var uzak := 2.4
var dondur := false
var _sabit := {}
var _sabit_acik := false
var _ayar := {}          # bu denemenin malzeme tekdüzeleri
var _ilk := {}           # değiştirilen tekdüzelerin ilk değeri (deneme başında geri yüklenir)
var _env: Environment = null
var _env_ilk := {}


func _ready() -> void:
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		for a in OS.get_cmdline_user_args():
			var kv := a.trim_prefix("--").split("=", true, 1)
			if kv.size() < 2:
				continue
			match kv[0]:
				"bolum": bolum = kv[1]
				"spk": spk = kv[1]
				"cikti": cikti = kv[1]
				"bekle": bekle = float(kv[1])
				"pozlar": pozlar = kv[1].split(";")
				"denemeler": denemeler = kv[1].split("|")
				"uzak": uzak = float(kv[1])
				"dondur": dondur = kv[1] == "1"
		var h: Node = (get_script() as GDScript).new()
		for p in ["bolum", "spk", "cikti", "bekle", "pozlar", "denemeler", "uzak", "dondur"]:
			h.set(p, get(p))
		h.name = "AgizRTani"
		get_tree().root.add_child.call_deferred(h)
		get_tree().change_scene_to_file.call_deferred("res://scenes/chapter%s.tscn" % bolum)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100000
	DirAccess.make_dir_recursive_absolute(cikti)
	Engine.time_scale = HIZ
	await get_tree().create_timer(bekle).timeout
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	var w := 0.0
	while hud and hud.line_open and w < 20.0:
		await get_tree().process_frame
		w += get_process_delta_time()
	Engine.time_scale = 1.0
	hud._fade.color = Color(0, 0, 0, 0)
	hud.visible = false
	_oyun_kam = get_viewport().get_camera_3d()
	_kam = Camera3D.new()
	_kam.far = 60.0
	get_tree().root.add_child(_kam)
	for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		if (we as WorldEnvironment).environment:
			_env = (we as WorldEnvironment).environment
	_kisi = hud.find_speaker(spk)
	if _kisi == null or not is_instance_valid(_kisi) or str(_kisi.get_meta("spk", "")) != spk:
		_kisi = await _yarat(hud)
	if _kisi == null:
		print("TANI HATA konusan yok")
		get_tree().quit()
		return
	var g = _kisi.get_node_or_null("GDeri")
	var y = g._yuz if g else null
	if y == null:
		print("TANI HATA yuz yok")
		get_tree().quit()
		return
	print("TANI KISI model=%s cene_a=%.3f konusma=%.3f env=%s" % [str(g.ad), y.cene_a, y.konusma, str(_env != null)])
	_kamera_yerles("tani")
	_kam.current = true
	if dondur:
		Engine.time_scale = 0.0
	for dn_ in denemeler:
		var dn := String(dn_)
		var dad := dn.get_slice(":", 0)
		_deneme_kur(y, dn.get_slice(":", 1) if ":" in dn else "")
		for pz_ in pozlar:
			var pz := String(pz_)
			var ad := pz
			var p := [0.0, 0.0, 0.0, 0.0, 0.0]
			if "=" in pz:
				ad = pz.get_slice("=", 0)
				var d := pz.get_slice("=", 1).split("/")
				for i in mini(d.size(), 5):
					p[i] = float(d[i])
			else:
				var vi := LipSync.AD.find(pz)
				if vi < 0:
					continue
				var q: Array = LipSync.POZ[vi]
				p = [float(q[0]), float(q[1]), float(q[2]), 1.0 if vi == LipSync.KAPALI else 0.0, 1.0 if vi == LipSync.F else 0.0]
			_sabit = {}
			for k in Yuz.IFADE + Yuz.EK_IFADE:
				_sabit[k] = 0.0
			_sabit["agiz_ac"] = float(p[0]) * y.cene_a / maxf(y.konusma, 0.01)
			_sabit["agiz_o"] = float(p[1]) * y.kose_o
			_sabit["agiz_e"] = float(p[2]) * y.kose_e
			_sabit["agiz_m"] = float(p[3])
			_sabit["agiz_f"] = float(p[4])
			_sabit_acik = true
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var sk: Skeleton3D = y.skel
			var kk := get_viewport().get_camera_3d()
			var pr := kk.unproject_position(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Agiz_R")).origin)
			var pl := kk.unproject_position(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Agiz_L")).origin)
			var ap := 0.5 * (pr + pl)
			# unproject_position görünüm uzayında (1280×720); görüntü gerçek çözünürlükte
			var s := float(im.get_width()) / 1280.0
			var yar := Vector2i(int(90 * s / 1.5), int(60 * s / 1.5))
			var r := Rect2i(int(ap.x * s) - yar.x, int(ap.y * s) - yar.y, 2 * yar.x, 2 * yar.y)
			r = r.intersection(Rect2i(Vector2i.ZERO, im.get_size()))
			im.get_region(r).save_png(cikti.path_join("poz_%s_%s.png" % [dad, ad]))
			if ad == pozlar[0]:
				im.save_png(cikti.path_join("tam_%s_%s.png" % [dad, ad]))
			var kd := kk.global_position.distance_to(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Agiz_R")).origin)
			print("TANI POZ %s %s ax=%.1f ay=%.1f mw=%.2f x0=%d y0=%d s=%.3f uzak=%.3f" % [dad, ad, ap.x * s, ap.y * s,
				pr.distance_to(pl) * s, r.position.x, r.position.y, s, kd])
	print("TANI BITTI")
	get_tree().quit()


var _ilk_sh: Shader = null


func _deneme_kur(y, tanim: String) -> void:
	# önceki denemenin değişikliklerini geri al
	if _ilk_sh:
		for m: ShaderMaterial in y._uzak_malz:
			m.shader = _ilk_sh
	for k in _ilk:
		for m: ShaderMaterial in y._uzak_malz:
			m.set_shader_parameter(k, _ilk[k])
	if _env:
		for k in _env_ilk:
			_env.set(k, _env_ilk[k])
	_ayar = {}
	if tanim == "":
		print("TANI DENEME (taban)")
		return
	for kv_ in tanim.split(","):
		var kv := String(kv_).split("=", true, 1)
		if kv.size() < 2:
			continue
		var k := kv[0]
		if k == "kod":
			# gölgelendirici kodu DENEME dosyasından (oyun kodu değişmeden aday düzeltmeyi ölçmek için; yalnız bu süreçte)
			if y._uzak_malz.is_empty():
				continue
			if _ilk_sh == null:
				_ilk_sh = (y._uzak_malz[0] as ShaderMaterial).shader
			var sh := Shader.new()
			sh.code = FileAccess.get_file_as_string(kv[1])
			for m: ShaderMaterial in y._uzak_malz:
				m.shader = sh
			continue
		var v: Variant = float(kv[1])
		if "/" in kv[1]:
			var c := kv[1].split("/")
			v = Vector2(float(c[0]), float(c[1])) if c.size() == 2 else Vector3(float(c[0]), float(c[1]), float(c[2]))
		if k.begins_with("env."):
			if _env:
				var ek := k.trim_prefix("env.")
				if not _env_ilk.has(ek):
					_env_ilk[ek] = _env.get(ek)
				_env.set(ek, (v > 0.5) if typeof(_env.get(ek)) == TYPE_BOOL else v)
			continue
		if not y._uzak_malz.is_empty() and not _ilk.has(k):
			_ilk[k] = (y._uzak_malz[0] as ShaderMaterial).get_shader_parameter(k)
		_ayar[k] = v
	print("TANI DENEME %s malz=%d kod=%s" % [tanim, y._uzak_malz.size(), str(_ilk_sh != null and (y._uzak_malz.size() > 0 and (y._uzak_malz[0] as ShaderMaterial).shader != _ilk_sh))])


func _kamera_yerles(kip: String) -> void:
	if kip != "tani":
		super._kamera_yerles(kip)
		return
	var rig := _kisi.get("rig") as Rig
	var bas: Vector3 = rig.head.global_position if rig else _kisi.global_position + Vector3(0, 1.6, 0)
	var ileri := _kisi.global_basis.z
	ileri.y = 0.0
	ileri = ileri.normalized()
	_kam.fov = 60.0
	_kam.global_position = bas + ileri.rotated(Vector3.UP, -0.35) * uzak + Vector3(0, 0.05, 0)
	_kam.look_at(bas + Vector3(0, -0.2 * uzak / 2.4, 0), Vector3.UP)


func _process(_dt: float) -> void:
	if not _sabit_acik or not is_instance_valid(_kisi):
		return
	_kamera_yerles("tani")
	var g = _kisi.get_node_or_null("GDeri")
	var y = g._yuz if g else null
	if y == null:
		return
	for k in _sabit:
		y.w[k] = _sabit[k]
	y._uygula()
	y._uzak_yaz()
	for m: ShaderMaterial in y._uzak_malz:
		for k in _ayar:
			m.set_shader_parameter(k, _ayar[k])

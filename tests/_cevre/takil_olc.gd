extends Node
## TAKILMA ÖLÇÜMÜ (arac/takil_olc.sh): oyuncunun yolu, tek oturum. main.tscn → başlık → menüde beklenir → bölümler art arda açılır; her birinde yükleme
## süresi ve perdeden sonraki uzun kareler (betik / çizim / motor payıyla) yazılır.
##   --menusn=20            menüde bekleme (sn); menüdeki uzun kareler de yazılır. -1: menüsüz, doğrudan ilk bölüm
##   --plan=4:_act_end:30,12b   bölüm[:çağrılacak işlev[:işlevden sonra ölçülen sn]]     --sn=20   bölüm açıldıktan sonra ölçülen süre
##   --bayrak=ad:değer,…    GameState.flags     --sonuc=2:2.3   GameState.chapter_outcomes (4'ün şehir yolu)     --esik=60   yazılan en kısa kare (ms)
##   --onden=12b,30o   o bölüm açılmadan önce dosyaları OndenDosya.sessizce ile okunur (bitmesi beklenir; okurken uzun kareler de yazılır)
##   --kare=2,6,12   her adımda bu saniyelerde ekran karesi (ölçüm koşusunda kullanma: kaydetmek takılmadır)   --kare_on=C:/oyun/kare/ajan/takilma/ad
##   --tani=300   çizimi bu ms'yi aşan karede: ilk kez görüşe giren malzeme türleri, ışık ve ortam değişikliği (neyi ısıtamadık)
##   --yigin=person<game_state   bu adla eklenen ilk düğümlerin çağrı yığını (GELISTIRME=1 ile; yayın motorunda yığın yok)
## Çıktı: TAKIL … satırları
var _a := {"menusn": "20", "plan": "5", "sn": "20", "esik": "60", "bayrak": "", "sonuc": "", "onden": "", "kare": "", "yigin": "", "tani": "", "kare_on": "C:/oyun/kare/ajan/takilma/k"}
var _surucu := false
var _on := 0            # önceki _process
var _c0 := 0
var _c1 := 0
var _ad := ""
var _t0 := 0
var _kareler: Array[float] = []
var _uzun: Array[String] = []
var _eklenen := {}
var _sus := true
var _yigin := 0


func _ready() -> void:
	if not _surucu:
		var s: Node = (load("res://tests/_cevre/takil_olc.gd") as GDScript).new()
		s.set("_surucu", true)
		s.name = "TakilOlc"
		s.process_mode = Node.PROCESS_MODE_ALWAYS
		s.process_priority = -2000000
		get_tree().root.add_child.call_deferred(s)
		(func() -> void:
			var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
			get_tree().root.add_child(b)
			get_tree().current_scene = b
			queue_free()).call_deferred()
		return
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--") and "=" in x:
			_a[x.get_slice("=", 0).substr(2)] = x.substr(x.find("=") + 1)
	RenderingServer.frame_pre_draw.connect(func() -> void: _c0 = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _c1 = Time.get_ticks_usec())
	get_tree().node_added.connect(_eklendi)
	_kos()


func _eklendi(n: Node) -> void:
	if _sus:
		return
	# Düğümü ekleyen: en yakın iki betikli ata (kim kuruyor)
	var ad := ""
	var x := n
	var k := 0
	while x != null and k < 2:
		var sc := x.get_script() as Script
		if sc != null:
			ad += ("<" if ad != "" else "") + sc.resource_path.get_file().get_basename()
			k += 1
		x = x.get_parent()
	_eklenen[ad] = int(_eklenen.get(ad, 0)) + 1
	if ad == _a["yigin"] and _yigin < 3:
		_yigin += 1
		print("TAKIL yigin %s\n   %s" % [n.get_path(), "\n   ".join(get_stack().slice(1, 9).map(func(y: Dictionary) -> String: return "%s:%d %s" % [y["source"], y["line"], y["function"]]))])


func _process(_d: float) -> void:
	var t := Time.get_ticks_usec()
	if _on > 0 and not _sus:
		var ms := (t - _on) / 1000.0
		_kareler.append(ms)
		var siyah := _karanlik()      # kart ya da kararma sürüyor: oyuncu takılmayı görmez
		if not siyah:
			_g_fazla += maxf(0.0, ms - 34.0)
			_g_en = maxf(_g_en, ms)
			_g_100 += int(ms > 100.0)
		if ms >= float(_a["esik"]):
			var ek := _eklenen.keys()
			ek.sort_custom(func(x: String, y: String) -> bool: return _eklenen[x] > _eklenen[y])
			_uzun.append("TAKIL   %s%s t=%.1f  %d ms = betik %d + cizim %d + motor %d  %s" % [_ad, " (siyah)" if siyah else "", (_on / 1000.0 - _t0) / 1000.0, ms, maxi(0, _c0 - _on) / 1000,
				maxi(0, _c1 - _c0) / 1000, maxi(0, t - _c1) / 1000, " ".join(ek.slice(0, 4).map(func(x: String) -> String: return "%s:%d" % [x, _eklenen[x]]))])
		if _a["tani"] != "":
			_tani_bak()      # çizilen karenin hâli (betikler bu karede daha çalışmadı)
		if _a["tani"] != "" and _c1 - _c0 > int(_a["tani"]) * 1000:
			print("TAKIL tani %s t=%.1f cizim=%d ms  ortam: %s\n   yeni tur: %s" % [_ad, (_on / 1000.0 - _t0) / 1000.0, (_c1 - _c0) / 1000, _durum_yeni if _durum_yeni != _durum_eski else "ayni", " ".join(_yeni_tur)])
	_eklenen.clear()
	_on = t


# Tanı: bu karede görüşe giren, daha önce hiç görülmemiş malzeme türleri ve ışık/ortam durumu
var _turler := {}
var _tur_bellek := {}
var _dugum_bellek := {}
var _yeni_tur: Array[String] = []
var _durum_eski := ""
var _durum_yeni := ""

func _tani_bak() -> void:
	_yeni_tur.clear()
	_durum_eski = _durum_yeni
	var kok := get_tree().root
	var kam := kok.get_camera_3d()
	if kam == null or kok.disable_3d:
		return
	var isit: GDScript = load("res://scripts/level/%s.gd" % "isitma")
	var isik := 0
	var say := {"omni": 0, "omni_g": 0, "spot": 0, "spot_g": 0, "gunes": 0, "gunes_g": 0}
	for id in RenderingServer.instances_cull_convex(kam.get_frustum(), kok.world_3d.scenario):
		var n := instance_from_id(id)
		if n is Light3D:
			var ad := "gunes" if n is DirectionalLight3D else ("spot" if n is SpotLight3D else "omni")
			say[ad] += 1
			say[ad + "_g"] += int((n as Light3D).shadow_enabled)
		elif n is GeometryInstance3D and not _dugum_bellek.has(id):
			_dugum_bellek[id] = true
			for a: String in isit._turleri(n, _tur_bellek):
				if not _turler.has(a):
					_turler[a] = true
					_yeni_tur.append("%s(%s)" % [n.name, a])
	var gunes := PackedStringArray()
	for l: DirectionalLight3D in kok.find_children("*", "DirectionalLight3D", true, false):
		if l.is_visible_in_tree():
			gunes.append("%s:golge=%s,kip=%d,harman=%s" % [l.name, l.shadow_enabled, l.directional_shadow_mode, l.directional_shadow_blend_splits])
	var e := kam.environment if kam.environment != null else kok.world_3d.environment
	_durum_yeni = "%s | %s | kip=%s yansima=%s ortam=%s | sis=%s parla=%s ayar=%s ton=%s gok=%s kamera=%s msaa=%d" % [say.keys().filter(func(k: String) -> bool: return say[k] > 0), " ".join(gunes), e.fog_mode if e else "-", e.reflected_light_source if e else "-", e.ambient_light_source if e else "-", e.fog_enabled if e else "-", e.glow_enabled if e else "-",
		e.adjustment_enabled if e else "-", e.tonemap_mode if e else "-", e.background_mode if e else "-", kam.get_path().get_name(kam.get_path().get_name_count() - 1), kok.msaa_3d]


var _fade: ColorRect
var _g_fazla := 0.0
var _g_en := 0.0
var _g_100 := 0

func _karanlik() -> bool:
	return is_instance_valid(_fade) and _fade.is_visible_in_tree() and _fade.color.a > 0.9


func _basla(ad: String) -> void:
	_bitir()
	_ad = ad
	_t0 = Time.get_ticks_msec()
	_on = 0
	_sus = false


func _bitir() -> void:
	if _ad == "" or _kareler.is_empty():
		_sus = true
		return
	var k := _kareler.duplicate()
	k.sort()
	var fazla := 0.0      # 34 ms'yi aşan karelerin aşan kısmı: hissedilen takılma
	for x in k:
		fazla += maxf(0.0, x - 34.0)
	print("TAKIL %s kare=%d ort=%.1f p99=%.0f en_uzun=%.0f n100=%d fazla_ms=%.0f  gorunen: en_uzun=%.0f n100=%d fazla_ms=%.0f" % [_ad, k.size(), k[k.size() / 2], k[mini(k.size() - 1, int(k.size() * 0.99))], k[-1],
		k.filter(func(x: float) -> bool: return x > 100.0).size(), fazla, _g_en, _g_100, _g_fazla])
	_g_fazla = 0.0
	_g_en = 0.0
	_g_100 = 0
	var gor := _uzun.filter(func(x: String) -> bool: return not " (siyah) " in x)      # önce oyuncunun gördükleri
	for s: String in gor.slice(0, 40) + _uzun.filter(func(x: String) -> bool: return " (siyah) " in x).slice(0, 12):
		print(s)
	_kareler.clear()
	_uzun.clear()
	_ad = ""
	_sus = true


func _bekle(sn: float) -> void:
	var bas := Time.get_ticks_msec()
	var kare := Array(String(_a["kare"]).split(",", false)).map(func(x: String) -> float: return float(x)) if _ad != "menu" else []
	while Time.get_ticks_msec() < bas + sn * 1000.0:
		await get_tree().process_frame
		if not kare.is_empty() and Time.get_ticks_msec() - bas > kare[0] * 1000.0:
			DirAccess.make_dir_recursive_absolute(String(_a["kare_on"]).get_base_dir())
			get_viewport().get_texture().get_image().save_jpg("%s_%s_%02d.jpg" % [_a["kare_on"], _ad.replace("/", "_"), int(kare[0])], 0.9)
			kare.pop_front()


func _tus(k: Key) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = p
		Input.parse_input_event(e)
		await get_tree().process_frame


func _bellek(ne: String) -> void:
	var m := OS.get_memory_info()
	print("TAKIL bellek %s oyun=%d MB kart=%d MB bos=%d MB" % [ne, int(Performance.get_monitor(Performance.MEMORY_STATIC)) >> 20,
		int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) >> 20, int(m.get("free", 0)) >> 20])


func _kos() -> void:
	await get_tree().process_frame
	var gs := get_node("/root/GameState")
	gs.deneme_kosusu = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if float(_a["menusn"]) >= 0.0:
		var m: Node = null
		var bas := 0
		while m == null and Time.get_ticks_msec() < 200000:
			m = _menu(get_tree().root)
			if m == null and Time.get_ticks_msec() - bas > 700:
				bas = Time.get_ticks_msec()
				await _tus(KEY_ENTER)
			await get_tree().process_frame
		print("TAKIL menu_ms=%d" % Time.get_ticks_msec())
		_basla("menu")
		await _bekle(float(_a["menusn"]))
		_bitir()
		var hz: GDScript = load("res://scripts/veri/hazirlik.gd")
		var od0: GDScript = load("res://scripts/veri/onden_dosya.gd")
		print("TAKIL hazirlik durum=%d sure_ms=%d sahne=%s kalan=%d onden=%d suren=%s" % [hz.durum, hz.sure_ms, hz._sahne, hz._kalan.size(), od0._tut.size(), od0.mesgul()])
		_bellek("menu")
	gs.deneme_kosusu = true
	for adim: String in String(_a["plan"]).split(",", false):
		await _bolum(gs, adim.split(":"))
	print("TAKIL TAMAM")
	get_tree().quit()


func _menu(n: Node) -> Node:
	for x in n.get_children():
		if x.get_script() != null and String((x.get_script() as Script).resource_path).ends_with("game_menu.gd"):
			return x
		var y := _menu(x) if x != self else null
		if y != null:
			return y
	return null


func _bolum(gs: Node, p: PackedStringArray) -> void:
	var b := p[0]
	var no := int(b)
	var bs := "res://scripts/%s.gd" % "bolum_sirasi"      # sabit yol yazılırsa bu dosya derlenirken bütün oyun betikleri yüklenir, menünün arka hazırlığı ölçülmez
	if no in load(bs).ORDER:
		gs.ensure_defaults_for(12)
		gs.flags["siege_side"] = "O" if b.ends_with("o") else "B"
	elif no > 1:
		gs.ensure_defaults_for(no)
	for f in String(_a["bayrak"]).split(",", false):
		gs.flags[f.get_slice(":", 0)] = str_to_var(f.get_slice(":", 1))
	for f in String(_a["sonuc"]).split(",", false):
		gs.chapter_outcomes[int(f.get_slice(":", 0))] = f.get_slice(":", 1)
	if b in String(_a["onden"]).split(",", false):
		var od: GDScript = load("res://scripts/veri/onden_dosya.gd")
		_basla("%s/onden" % b)
		od.sessizce("res://scenes/chapter%s.tscn" % b)
		var t2 := Time.get_ticks_msec()
		while od.mesgul() and Time.get_ticks_msec() - t2 < 60000:
			await get_tree().process_frame
		print("TAKIL onden %s ms=%d dosya=%d" % [b, Time.get_ticks_msec() - t2, od._tut.size()])
		_bitir()
		_bellek("onden " + b)
	var t := Time.get_ticks_msec()
	gs.change_scene("res://scenes/chapter%s.tscn" % b, false)
	await get_tree().process_frame
	var s: Node = null
	while s == null or not s.scene_file_path.ends_with("chapter%s.tscn" % b) or not s.is_node_ready() or gs.changing or gs._loader != null:
		await get_tree().process_frame
		s = get_tree().current_scene
	print("TAKIL bolum=%s yukleme_ms=%d" % [b, Time.get_ticks_msec() - t])
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null:
		hud.menu_kapali = true
		_fade = hud.get("_fade") as ColorRect
	_basla("%s/acilis" % b)
	await _bekle(float(_a["sn"]))
	_bitir()
	_bellek(b)
	if p.size() > 1:
		_basla("%s/%s" % [b, p[1]])
		if p[1] == "@sema":      # bölüm sonu şeması: sıradaki bölümün dosyaları o sırada okunur
			hud.call("show_flowchart", s.call("_make_chart"), true)
		else:
			s.call(p[1])
		await _bekle(float(p[2]) if p.size() > 2 else 30.0)
		_bitir()
		var od1: GDScript = load("res://scripts/veri/onden_dosya.gd")
		print("TAKIL onden_sonra %s/%s okunan=%d suren=%s" % [b, p[1], od1._tut.size(), od1.mesgul()])

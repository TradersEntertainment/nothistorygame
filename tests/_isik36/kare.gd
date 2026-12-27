extends Node
## G36 kanıt kareleri: oyunun kendi akışı (test botu) istenen repliğe gelince durur; AYNI anda, AYNI kamerayla iki kare
## alınır: <ad>_sonra.png (yeni ışık) ve <ad>_once.png (yayındaki görünüş: motorun kendi gölgelendiricileri).
## Kullanım: godot --path . --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 30 res://tests/_isik36/kare.tscn --
##   --chapter=10a --autotest --an=D10A_N_FORM_3,D10A_F_2 --cikti=/dizin [--otur=45] [--yakin] [--tek]
## --otur: replik görününce poz/kamera otursun diye beklenen kare; --yakin: konuşanın önünden ek kare; --tek: yalnız sonra
## --ilk: kare yazmaz; sahnenin İLK çizilen 8 karesinin süresini yazar (gölgelendirici derleme takılması; XDG_DATA_HOME boş bir
## dizine ve MESA_SHADER_CACHE_DISABLE=true verilirse önbelleksiz) ve kapanır.
## GDERI_ISIK0=1 ile koşulunca yalnız <ad>_eski.png yazılır (once karesinin sağlaması).

const Isik := preload("res://scripts/level/isik.gd")
var anlar: PackedStringArray = []
var cikti := ""
var otur := 45
var yakin := false
var tek := false
var etki := false
var ilk := false
var _hud: Hud = null
var _is := ""
var _n := 0
var _mesgul := false


func _ready() -> void:
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		var h: Node = (get_script() as GDScript).new()
		for a in OS.get_cmdline_user_args():
			var kv := a.trim_prefix("--").split("=", true, 1)
			match kv[0]:
				"an": h.anlar = kv[1].split(",", false)
				"cikti": h.cikti = kv[1]
				"otur": h.otur = int(kv[1])
				"yakin": h.yakin = true
				"tek": h.tek = true
				"etki": h.etki = true
				"ilk": h.ilk = true
		h.name = "Isik36Kare"
		h.process_mode = Node.PROCESS_MODE_ALWAYS
		h.process_priority = -1000
		get_tree().root.add_child.call_deferred(h)
		get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
		return
	DirAccess.make_dir_recursive_absolute(cikti)
	get_tree().root.disable_3d = true


func _process(_d: float) -> void:
	var h := get_tree().get_first_node_in_group("hud") as Hud
	if h != _hud:
		_hud = h
		if h:
			h.line_shown.connect(_satir)


func _satir(k: String) -> void:
	print("KARE satir %s" % k)
	if _mesgul or not k in anlar:
		return
	_mesgul = true
	GameState.autotest = false          # replik normal yolda: ilerleme tuşuna dek açık kalır
	GameState.settings["auto_advance"] = false
	_cek.call_deferred(k)


func _cek(k: String) -> void:
	var kok := get_tree().root
	for i in otur:                       # poz ve kamera çizim kapalıyken oturur (yazılım çizicisinde kare saniyeler sürer)
		if i == maxi(otur - 25, 0):
			_tara_bitir()
		await get_tree().process_frame
	kok.disable_3d = false
	get_tree().paused = true
	_dondur(true)
	_hud.visible = false
	var fd: Color = _hud._fade.color
	if ilk:
		var l: Array = []
		for i in 8:
			var t := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			l.append(roundi((Time.get_ticks_usec() - t) / 1000.0))
		print("KARE ilk %s isik=%s ms=%s" % [k, Isik.ornek != null, l])
		get_tree().quit()
		return
	if etki:
		await _etki()
		return
	await _cift(k)
	if yakin:
		var kisi := _hud.find_speaker(str(_hud.simdiki.get("spk", "")))
		if kisi and is_instance_valid(kisi):
			var eski := get_viewport().get_camera_3d()
			var kam := Camera3D.new()
			kok.add_child(kam)
			var rig := kisi.get("rig") as Rig
			var bas: Vector3 = rig.head.global_position if rig else kisi.global_position + Vector3(0, 1.6, 0)
			var ileri := kisi.global_basis.z
			ileri.y = 0.0
			kam.fov = 32.0
			kam.near = 0.05
			kam.global_position = bas + ileri.normalized().rotated(Vector3.UP, 0.35) * 1.7 + Vector3(0, 0.05, 0)
			kam.look_at(bas + Vector3(0, -0.12, 0), Vector3.UP)
			kam.current = true
			await _cift(k + "_yakin")
			kam.queue_free()
			if eski and is_instance_valid(eski):
				eski.current = true
	_hud.visible = true
	print("KARE bitti %s fade=%.2f" % [k, fd.a])
	_n += 1
	if _n >= anlar.size():
		get_tree().quit()
		return
	get_tree().paused = false
	_dondur(false)
	kok.disable_3d = true
	GameState.autotest = true
	_mesgul = false
	var ev := InputEventAction.new()
	ev.action = "advance"
	for i in 40:
		if not _hud.line_open:
			break
		ev.pressed = i % 2 == 0
		Input.parse_input_event(ev)
		await get_tree().process_frame


## Duraklatılmışken kişilerin pozu ilerliyor (yürüyen kişinin kökü durur, kalçası yürür: uzun çekimde gövde metrelerce kayıyordu);
## çekim boyunca durdurulur. Önce ve sonra kareleri de böylece aynı pozda.
var _don: Array = []
func _dondur(d: bool) -> void:
	if d:
		for b: Dictionary in RenderingServer.frame_pre_draw.get_connections():
			var c: Callable = b["callable"]
			if c.get_method() == &"_tum":
				RenderingServer.frame_pre_draw.disconnect(c)
				_don.append(c)
	else:
		for c: Callable in _don:
			RenderingServer.frame_pre_draw.connect(c)
		_don.clear()


## --etki: aynı anda bekler; <cikti>/komut.gd yazılınca (func kos(o) -> void) koşar, siler. Işık ayarını oyunu yeniden açmadan
## denemek için (ayar turu); "cik" adlı dosya görülünce kapanır.
func _etki() -> void:
	var kok := get_tree().root
	var yol := cikti.path_join("komut.gd")
	print("KARE etki hazir t=%.1f" % (Time.get_ticks_msec() / 1000.0))
	kok.disable_3d = true
	while not FileAccess.file_exists(cikti.path_join("cik")):
		if FileAccess.file_exists(yol):
			var sc := GDScript.new()
			sc.source_code = FileAccess.get_file_as_string(yol)
			DirAccess.remove_absolute(yol)
			if sc.reload() == OK:
				kok.disable_3d = false
				await sc.new().kos(self)
				kok.disable_3d = true
			print("KARE komut bitti t=%.1f" % (Time.get_ticks_msec() / 1000.0))
		OS.delay_msec(100)
		await get_tree().process_frame
	get_tree().quit()


## Kare al (N kare bekleyip)
func al(ad: String, n := 2) -> void:
	for i in n:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_yaz(ad)


## Ağaç taraması 90 karelik beklemede yarım kalabiliyordu: oyuncunun birkaç saniye sonra gördüğü kararlı hâl için tamamlanır.
## kare = ilk turun oyunda kaç kare sürdüğü (yeni bölümde pay 4 kat: isik.gd _tara_us)
func _tara_bitir() -> void:
	var I: Node = Isik.ornek
	if I == null or I._temas == null:
		return
	var t := Time.get_ticks_usec()
	var say := 0
	for tur in 3:
		if tur == 1:
			t = Time.get_ticks_usec() - t      # yalnız ilk tur ölçülür
		for id in I._hepsi.keys():
			var n := instance_from_id(id) as Node3D
			if n and n.is_visible_in_tree():
				I._temas.esya._butce = 1
				I._dugum(n)
				say += 1 if tur == 0 else 0
	print("KARE tarama dugum=%d ms=%.1f kare=%d levha=%d" % [say, t / 1000.0, ceili(t / float(I.TARA_US * 4)), I._temas.esya._levha.size()])


## Işık betiğini ve ortak gölgelendirici dosyasını diskten yeniden oku, bütün malzemeleri yeniden bağla
func tazele() -> void:
	var inc := load("res://scripts/shaders/isik.gdshaderinc") as ShaderInclude
	inc.code = FileAccess.get_file_as_string("res://scripts/shaders/isik.gdshaderinc")
	var o: Node = Isik.ornek
	var ad := o.get_parent()
	o.queue_free()
	var sc := GDScript.new()
	sc.source_code = FileAccess.get_file_as_string("res://scripts/level/isik.gd")
	print("KARE tazele ", sc.reload())
	var y: Node = sc.new()
	y.process_mode = Node.PROCESS_MODE_ALWAYS
	y.process_priority = 100000
	ad.add_child(y)
	Isik.ornek = y
	for i in 2:
		await get_tree().process_frame


func _cift(ad: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var o: Node = Isik.ornek
	_yaz(ad + ("_sonra" if o else "_eski"))
	if o:
		print("KARE sayac %s %s" % [ad, o.sayac])
	if o and not tek:
		get_tree().root.disable_3d = true
		await o.onceye_don()
		get_tree().root.disable_3d = false
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_yaz(ad + "_once")
		get_tree().root.disable_3d = true
		o.geri_al()
		for i in 3:
			await get_tree().process_frame
		get_tree().root.disable_3d = false


func _yaz(ad: String) -> void:
	get_viewport().get_texture().get_image().save_png(cikti.path_join(ad + ".png"))
	print("KARE yaz %s t=%.1f" % [ad, Time.get_ticks_msec() / 1000.0])

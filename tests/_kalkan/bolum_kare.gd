extends Node
## Bölümün gerçek oyununda (--autotest botu) kalkanlı kişiler: hâl başına oyuncunun GERÇEK bakışı + aynı anın yakın kameraları.
## xvfb-run … res://tests/_kalkan/bolum_kare.tscn -- --autotest --gderi=1 sahne=res://scenes/chapter41o.tscn kareler=<dizin> ad=41o
##   [haller=IDLE,WINDUP,siper,kos] [adet=2] [bakis=oyuncu,yan,arka,yakin] [bitis=90] [uzak=9] [tur=duello|asker|hepsi] [kareno=120,340] [bas=sn]
## Satır: BOLUMKARE ad i kare sn model hal d(m) aci(oyuncunun bakışından derece) | yalnız çekilen kare çizilir (disable_3d)
const Olcer := preload("res://tests/_kalkan/olcer.gd")
var _kam: Camera3D
var _dir := ""
var _on := ""
var _kare0 := 0
var _say := {}


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(1453)
	_dir = _arg("kareler")
	_on = _arg("ad", "b")
	if _dir != "":
		DirAccess.make_dir_recursive_absolute(_dir)
	var sah := (load(_arg("sahne", "res://scenes/arena.tscn")) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(sah)
	(func(): get_tree().current_scene = sah).call_deferred()
	_kam = Camera3D.new()
	_kam.fov = 36.0
	add_child(_kam)
	var ciz := DisplayServer.get_name() != "headless" and _dir != ""
	var haller := _arg("haller", "").split(",", false)
	var adet := int(_arg("adet", "2"))
	var kareno := Array(_arg("kareno", "").split(",", false)).map(func(x): return int(x))
	var bitis := float(_arg("bitis", "90"))
	var bas := float(_arg("bas", "2"))
	var uzak := float(_arg("uzak", "9"))
	var tur := _arg("tur", "hepsi")
	var aci := float(_arg("aci", "26"))
	var sn := 0.0
	var n := 0
	var son_ka := -99
	get_viewport().disable_3d = ciz
	while sn < bitis:
		await get_tree().process_frame
		sn += get_process_delta_time()
		n += 1
		if not is_instance_valid(sah):
			break
		var sec: Array = []
		if not kareno.is_empty():
			if n in kareno:
				sec = _sec(tur, uzak, 180.0, "")
				if sec.is_empty():
					sec = [null, "yok", 0.0, 0.0]
		elif sn >= bas and n - son_ka >= int(_arg("ara", "12")):
			for h: String in haller:
				if int(_say.get(h, 0)) < adet:
					sec = _sec(tur, uzak, aci, h)
					if not sec.is_empty():
						_say[h] = int(_say.get(h, 0)) + 1
						break
		if sec.is_empty():
			continue
		son_ka = n
		var k: Node3D = sec[0]
		print("BOLUMKARE ad=%s kare=%d sn=%.2f model=%s hal=%s d=%.1f aci=%.0f %s" % [_on, n, sn, k.get_node("GDeri").ad if k else "-", sec[1], sec[2], sec[3], _olc(k)])
		if ciz:
			await _cek(k, "%s_%05d_%s" % [_on, n, sec[1]])
		var bit := kareno.is_empty() and not haller.is_empty()
		for h: String in haller:
			bit = bit and int(_say.get(h, 0)) >= adet
		if bit or (not kareno.is_empty() and n >= kareno.max()):
			break
	print("BOLUMKARE SON kare=%d sn=%.1f %s" % [n, sn, _say])
	get_tree().quit()


func _olc(k: Node3D) -> String:
	if k == null:
		return ""
	var o := Olcer.olc(k.get_node("GDeri"), Olcer.kalkan_dugumu(k.get("rig")), false)
	return "on=%.0f/%.1f gom=%.0f/%.1f" % [o["on"], o["on_d"], o["gom"], o["gom_d"]]


func _hal(k: Node3D) -> String:
	var d = k.get_parent()
	if d is Duelist:
		var an = d.get("anim")
		var s: String = Duelist.St.keys()[d.state]
		if s == "IDLE" and an != null:
			if String(an.clip).begins_with("Sword_Block") or String(an.clip).begins_with("Shield_"):
				return "siper"
			if String(an.clip).begins_with("Walk"):
				return "yuru"
			if String(an.clip).begins_with("Jog") or String(an.clip).begins_with("Sprint"):
				return "kos"
		return s
	var r: Rig = k.get("rig")
	return r.activity if r.activity != "" else ("kos" if r.speed > 2.4 else ("yuru" if r.speed > 0.4 else "dur"))


## Oyuncunun kamerasında (aci derece içinde), uzak m'den yakın, kalkanı kolunda, hâli h olan en yakın kişi
func _sec(tur: String, uzak: float, aci: float, h: String) -> Array:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return []
	var en: Array = []
	for g in get_tree().root.find_children("GDeri", "", true, false):
		var k := g.get_parent() as Node3D
		if k == null or not (k.get("rig") is Rig) or not k.is_visible_in_tree() or not g.giyili():
			continue
		var r: Rig = k.get("rig")
		if not is_instance_valid(r.arm_shield):
			continue
		var du := k.get_parent() is Duelist
		if (tur == "duello" and not du) or (tur == "asker" and du):
			continue
		var p := k.global_position + Vector3(0, 1.1, 0)
		var v := p - kam.global_position
		var a := rad_to_deg((-kam.global_basis.z).angle_to(v.normalized()))
		var hl := _hal(k)
		if v.length() > uzak or a > aci or (h != "" and hl != h):
			continue
		if en.is_empty() or v.length() < float(en[2]):
			en = [k, hl, v.length(), a]
	return en


func _cek(k: Node3D, ad: String) -> void:
	var durdu := get_tree().paused
	var asil := get_viewport().get_camera_3d()
	get_tree().paused = true
	get_viewport().disable_3d = false
	var ust: Array = []      # dış kameralarda arayüz ve oyuncunun kendi elleri gizli
	if _arg("bakis", "yan") != "oyuncu":
		for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
			if (c as CanvasLayer).visible:
				ust.append(c)
		for c in asil.get_children():
			if c is Node3D and (c as Node3D).visible:
				ust.append(c)
	for b in _arg("bakis", "oyuncu,yan,arka,yakin").split(",", false):
		for c in ust:
			c.visible = b == "oyuncu"
		if b == "oyuncu":
			asil.current = true
		elif k == null:
			continue
		else:
			var y := k.global_rotation.y
			var B := Basis(Vector3.UP, y)
			var o := k.global_position
			var hd := o + Vector3(0, 1.08, 0)
			var v: Vector3 = {"on": Vector3(0.5, 1.45, 3.4), "yan": Vector3(-3.3, 1.4, 0.8), "arka": Vector3(-1.5, 1.7, -2.9), "arka2": Vector3(-2.6, 1.6, -1.9), "sag": Vector3(3.3, 1.4, 0.8), "onsol": Vector3(-1.9, 1.45, 2.8),
				"yakin": Vector3(-0.8, 1.75, -0.6), "ust": Vector3(0.45, 2.2, -0.25)}.get(b, Vector3(0.5, 1.4, 3.4))
			_kam.global_position = o + B * v
			if b in ["yakin", "ust"]:
				hd = Olcer.kalkan_dugumu(k.get("rig")).global_position
			_kam.look_at(hd)
			_kam.current = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.save_jpg("%s/%s_%s.jpg" % [_dir, ad, b], 0.93)
	for c in ust:
		c.visible = true
	asil.current = true
	get_viewport().disable_3d = true
	get_tree().paused = durdu

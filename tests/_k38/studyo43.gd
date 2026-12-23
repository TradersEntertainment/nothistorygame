extends Node3D
## G38 (43) stüdyo: tek kişi, düz ova, gündüz; oyunun kendi yollarından kurulan eşya ve hareketle 12 ardışık kare (15 fps),
## açı başına bir 4×3 şerit. Poz ayarı içindir (yakin_dizi gerçek sahnede şerit başına ~1 dk); son yargı oyunun karelerinden.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 560x560 --fixed-fps 60 res://tests/_k38/studyo43.tscn --
##   cik=<dizin> ad=<etiket> kisi=biz_muhafiz|SPK_NIHAT kur=kalkan_biz hiz=4.2 [aci=35,90,-35] [n=12] [bekle=80] [uzak=2.5]
##   [bak=1.05] [an=siper:20] [ol=1 (kavrama ölçümü)]
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const KARE := 480

var _p: Person
var _hiz := 0.0
var _kareler: Array[Image] = []

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _process(dt: float) -> void:
	if _p and _hiz > 0.0:
		_p.global_position += _p.global_basis.z * _hiz * dt

func _ready() -> void:
	GameState.autotest = true
	seed(7)
	KumOva.kur(self)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.fov = 36.0
	get_viewport().disable_3d = true
	for is_ in _arg("is", _arg("kisi") + "+" + _arg("kur") + "+" + _arg("hiz", "0")).split(",", false):
		var b := is_.split("+")
		await _cek(b[0], b[1], float(b[2]), kam)
	get_tree().quit()

func _cek(kisi: String, kur: String, hiz: float, kam: Camera3D) -> void:
	var p := Person.new({"coat": Color("6a5a4a"), "hat": "helm", "beard": true})
	p.set_meta("spk" if kisi.begins_with("SPK_") else "gderi_model", kisi)
	p.set_meta("no_talk", true)
	p.set_meta("no_chat", true)
	add_child(p)
	_p = p
	kam.position = Vector3(0, 1.4, 4)
	for i in 4:
		await get_tree().process_frame
	_kur(p, kur)
	_hiz = hiz
	for i in int(_arg("bekle", "80")):
		await get_tree().process_frame
	var an := _arg("an").split(":")
	var acilar := _arg("aci", "35,90,-35").split(",")
	var n := int(_arg("n", "12"))
	var sut := 4
	var uzak := float(_arg("uzak", "2.6"))
	var atl: Array[Image] = []
	for a in acilar:
		atl.append(Image.create(KARE * sut, KARE * ceili(n / float(sut)), false, Image.FORMAT_RGB8))
	for i in n:
		if an.size() > 1 and i == int(an[1]):
			_kur(p, an[0])
		for q in int(_arg("adim", "4")):
			await get_tree().process_frame
		if _arg("ol") != "":
			_olc(p, i)
		get_viewport().disable_3d = false
		get_tree().paused = true
		for a in acilar.size():
			var y := deg_to_rad(float(acilar[a]))
			var on := p.global_basis.z
			var yan := p.global_basis.x
			kam.global_position = p.global_position + (on * cos(y) + yan * sin(y)) * uzak + Vector3(0, float(_arg("goz", "1.45")), 0)
			kam.look_at(p.global_position + Vector3(0, float(_arg("bak", "1.05")), 0))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(KARE, KARE, Image.INTERPOLATE_LANCZOS)
			atl[a].blit_rect(im, Rect2i(0, 0, KARE, KARE), Vector2i(i % sut, i / sut) * KARE)
		get_tree().paused = false
		get_viewport().disable_3d = true
	for a in acilar.size():
		var yol := _arg("cik", "/tmp").path_join("%s_%s_%s_%s.jpg" % [_arg("ad", "s"), kisi, kur, acilar[a]])
		atl[a].save_jpg(yol, 0.88)
		print("STUDYO ", yol)
	_hiz = 0.0
	p.queue_free()
	await get_tree().process_frame

func _olc(p: Person, i: int) -> void:
	var gd = p.get_node_or_null("GDeri")
	if gd == null:
		return
	for z: Dictionary in gd._zincir:
		if z["tur"] == "kol" and z.has("kv_P"):
			var o: Array = gd.kavrama_olc(z, z.get("kv_gx", gd.skel.global_transform))
			if z.has("s"):
				var gx: Transform3D = gd.skel.global_transform
				var sw := gx * (z["s"] as Vector3)
				var on := p.global_basis.z
				var v: Vector3 = (z["kv_P"] as Vector3) - sw
				var hv: Vector3 = gx * (z.get("kv_H", Vector3.ZERO) as Vector3) - sw
				print("STOLC   %s omuz_y=%.2f erim=%.2f P: on=%.2f yan=%.2f y=%.2f el: on=%.2f yan=%.2f y=%.2f |%.2f| A=%s" % [z["yan"], sw.y - p.global_position.y, (z["a"] + z["b"]) * gx.basis.get_scale().x,
					v.dot(on), v.dot(p.global_basis.x), v.y, hv.dot(on), hv.dot(p.global_basis.x), hv.y, hv.length(), str((z["kv_A"] as Vector3).snappedf(0.01))])
			print("STOLC kare=%d %s tur=%s avuc=%.3f uc=%.3f uzat=%.2f" % [i, z["yan"], str(z.get("kv_tur")), o[0], o[1], float(z.get("uzat", 1.0))])

func _kur(p: Person, kur: String) -> void:
	match kur:
		"bos":
			pass
		"kalkan_biz", "kalkan_osm":
			BattleExtras.arm_shield(p, Color("7a2a24"), kur == "kalkan_osm")
		"ustkalkan":
			BattleExtras.overhead_shield(p, Color("7a2a24"))
		"siper":
			p.set_activity("crouch")
			BattleExtras.kalkan_kaldir(p)
		"kalk":
			p.set_activity("")
			BattleExtras.kalkan_indir(p)
		"mizrak":
			p.equip("spear")
		"mizrak_kalkan":
			p.equip("spear_shield", Color("5a2a24"))
		"konus":
			p.rig.emote("talk")
		"earth", "basket", "sack", "barrel", "plank", "crate", "tray":
			p.carry(kur)
		_:
			if kur.begins_with("esya_"):
				p.equip(kur.substr(5))
			elif kur.begins_with("is_"):
				p.set_activity(kur.substr(3))
			elif kur.begins_with("jest_"):
				p.rig.emote(kur.substr(5))

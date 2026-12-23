extends Node3D
## G38 (43) stüdyo: tek kişi, düz ova, gündüz; oyunun kendi yollarından kurulan eşya ve hareketle 12 ardışık kare (15 fps),
## açı başına bir 4×3 şerit. Poz ayarı içindir (yakin_dizi gerçek sahnede şerit başına ~1 dk); son yargı oyunun karelerinden.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 560x560 --fixed-fps 60 res://tests/_k38/studyo43.tscn --
##   cik=<dizin> ad=<etiket> kisi=biz_muhafiz|SPK_NIHAT kur=kalkan_biz hiz=4.2 [aci=35,90,-35] [n=12] [bekle=80] [uzak=2.5]
##   [bak=1.05] [an=siper:20] [ol=1 (kavrama ölçümü)]
const MizrakHamle := preload("res://scripts/npc/mizrak_hamle.gd")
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

var _mh: MizrakHamle
var _mh_e := 0.6

func _process(dt: float) -> void:
	if _mh and is_instance_valid(_p):
		var sp := _p.find_child("Spear", true, false) as Node3D
		if MizrakHamle.olur(_p, sp):
			_mh.ilerle(dt, true)
			_mh.yaz(_p, sp, _mh_e)
	if _p and _hiz > 0.0:
		_p.global_position += _p.global_basis.z * _hiz * dt

func _ready() -> void:
	GameState.autotest = true
	seed(7)
	KumOva.kur(self)
	if _arg("sap") != "":      # mızrak sapının dokusu yakından
		var sg := Node3D.new()
		add_child(sg)
		preload("res://scripts/combat/blades.gd").mizrak(sg, 0.3, 2.6, 0.022)
		sg.position = Vector3(30, 0, 0)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.fov = 36.0
	if _arg("sap") != "":
		var at := Image.create(KARE * 4, KARE, false, Image.FORMAT_RGB8)
		for i in 4:
			var y := [0.5, 1.2, 1.9, 2.9][i] as float
			kam.global_position = Vector3(30, y, 0.7)
			kam.look_at(Vector3(30, y, 0))
			for q in 3:
				await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(KARE, KARE, Image.INTERPOLATE_LANCZOS)
			at.blit_rect(im, Rect2i(0, 0, KARE, KARE), Vector2i(i * KARE, 0))
		at.save_jpg(_arg("cik", "/tmp").path_join("sap.jpg"), 0.9)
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
			if _arg("bicim") != "":      # kur soz: jestlerin el biçimi elle (0 açık, 1 kesme, 2 cımbız, 3 işaret)
				for j: Array in p.rig._jplan:
					if j.size() > 4:
						j[4] = int(_arg("bicim"))
			_davul_an(p, i)
			await get_tree().process_frame
		if _arg("ol") != "":
			_olc(p, i)
		if _arg("bil") != "":      # elin ön kolla açısı (derece): el ekseni Hand -> Middle1
			var gb = p.get_node_or_null("GDeri")
			for z: Dictionary in gb._zincir:
				if z["tur"] == "kol":
					var kk: Array = z["kem"]
					var yy := (gb.skel.get_bone_name(kk[2]) as String).left(2)
					var o := func(b: int) -> Vector3: return gb.skel.get_bone_global_pose(b).origin
					var m1: int = gb.skel.find_bone(yy + "Middle1")
					print("STBIL %s %s k%d %s %.1f" % [kisi, kur, i, yy, rad_to_deg((o.call(kk[2]) - o.call(kk[1])).angle_to(o.call(m1) - o.call(kk[2])))])
					var gy: Array = gb._goz_yon(yy[0])
					if not gy.is_empty():
						print("STBIL   gorunen %.1f (kemikten el %.0f, onkol %.0f)" % [rad_to_deg((gy[0] as Vector3).angle_to(gy[1])),
								rad_to_deg((gy[0] as Vector3).angle_to(o.call(m1) - o.call(kk[2]))), rad_to_deg((gy[1] as Vector3).angle_to(o.call(kk[2]) - o.call(kk[1])))])
		if _arg("don") != "":      # leğen, omuz çizgisi ve bileklerin öne yeri (gövdeye göre; +: sol önde)
			_don(p, i)
		get_viewport().disable_3d = false
		get_tree().paused = true
		for a in acilar.size():
			var y := deg_to_rad(float(acilar[a]))
			var on := p.global_basis.z
			var yan := p.global_basis.x
			kam.global_position = p.global_position + (on * cos(y) + yan * sin(y)) * uzak + Vector3(0, float(_arg("goz", "1.45")), 0)
			kam.look_at(p.global_position + Vector3(0, float(_arg("bak", "1.05")), 0))
			if _arg("el") != "":      # el=l|r: kamera o ele bakar (uzak: elden uzaklık); dir=1: dirseğe
				var gd = p.get_node("GDeri")
				for z: Dictionary in gd._zincir:
					if z["tur"] == "kol" and z["yan"] == _arg("el"):
						var h: Vector3 = (gd.skel.global_transform * gd.skel.get_bone_global_pose(z["kem"][1 if _arg("dir") != "" else 2])).origin + Vector3(0, 0.05, 0)
						kam.global_position = h + (on * cos(y) + yan * sin(y)) * uzak + Vector3(0, 0.1, 0)
						kam.look_at(h)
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
	_mh = null
	p.queue_free()
	await get_tree().process_frame

## davul_t=0,0.3,0.5: davulcunun çevrimde donacağı anlar (kare başına bir)
func _davul_an(p: Person, i: int) -> void:
	var an := _arg("davul_t").split(",", false)
	if an.is_empty():
		return
	for d in p.get_children():
		if d is DrumBeat:
			(d as DrumBeat)._t = fposmod(float(an[i % an.size()]) - get_process_delta_time(), DrumBeat.CYCLE)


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
		"hamle", "hamle_kalkan", "hamle_duz":
			# G38: surdaki mızraklının dürtüşü (MizrakHamle); an= ile bitirilmez, kendi döngüsü
			p.equip("spear_shield" if kur == "hamle_kalkan" else "spear", Color("5a2a24"))
			_mh = MizrakHamle.new(int(_arg("tohum", "11")))
			_mh_e = 0.05 if kur == "hamle_duz" else 0.6
		"konus":
			p.rig.emote("talk")
		"soz":
			# Uzun konuşma (HUD'suz plan): jestler, gövde katılımı
			p.talking = true
		"tokmak", "balta":
			# 20/22/26: işçi gerçek iş yeriyle (WallFight.is_yeri)
			var alet := "mallet" if kur == "tokmak" else "axe"
			p.set_activity("hammer" if kur == "tokmak" else "chop")
			p.give_tool(alet, {"sap_aci": WallFight.TOKMAK_SAP if kur == "tokmak" else WallFight.BALTA_SAP, "sap_don": WallFight.SAP_DON})
			var n := WallFight.is_yeri(alet)
			add_child(n)
			n.transform = p.transform
			p.is_hedefi(n.global_transform * WallFight.is_ustu(n))
		"nusha":      # 10a imza nüshası (kalem formun üstünde)
			p.rig.hold_item(load("res://scripts/chapter10a.gd")._nusha_model(), false, false)
		"form", "formoku":      # gösterilen / okunan form (12 Nihat, 43o Fatih)
			p.rig.hold_item(Handover.form_model(), kur == "formoku", false)
			p.talking = kur == "formoku"
		"sise":       # 33o: Cenevizlinin uzattığı şarap
			var sis := Node3D.new()
			EsyaModel.k38_el(sis, "sarap_sisesi")
			sis.set_meta("esya_tur", "sise_boyun")
			p.rig.hold_item(sis, false, false)
		"davul":
			DrumBeat.attach(p, Color("c8a070"), false)
		"earth", "basket", "sack", "barrel", "plank", "crate", "tray":
			p.carry(kur)
		_:
			if kur == "balyoz":      # 20o Urban: sapa iki elle yaslanır, baş yerde
				p.give_tool("handspike", {"aim": Vector3(0.1, 0.0, 0.54)})
			elif kur.begins_with("alet_"):
				p.give_tool(kur.substr(5))
			elif kur.begins_with("esya_"):
				p.equip(kur.substr(5))
			elif kur.begins_with("is_"):
				p.set_activity(kur.substr(3))
			elif kur.begins_with("jest_"):
				p.rig.emote(kur.substr(5))


func _don(p: Person, i: int) -> void:
	var gd = p.get_node_or_null("GDeri")
	if gd == null:
		return
	var t: Transform3D = p.global_transform.affine_inverse() * gd.skel.global_transform
	var yer := func(ad: String) -> Vector3: return (t * gd.skel.get_bone_global_pose(gd.skel.find_bone(ad))).origin
	var aci := func(a: String, b: String) -> float:
		var o: Vector3 = yer.call(a) - yer.call(b)
		return rad_to_deg(atan2(o.z, absf(o.x)))
	print("STDON %s i=%d legen=%.1f omuz=%.1f uyluk=%.2f/%.2f bilek=%.2f/%.2f" % [gd.ad, i, aci.call("L_Thigh", "R_Thigh"), aci.call("L_Upperarm", "R_Upperarm"),
		yer.call("L_Calf").z, yer.call("R_Calf").z, yer.call("L_Hand").z, yer.call("R_Hand").z])

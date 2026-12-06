extends Node3D
## G30b stüdyo: don boyaması (öküz/deve/koyun yanında at: aynı ışıkta doku sapması), öküz takımı (boyunduruk, zincir,
## kağnı; dururken ve yürürken girme, baş açısı, halka), yatan hayvanlar (öküz, koyun, deve). Önce|sonra aynı araçla
## (önce: taban ağacında, HAYVAN_TUM=1).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##   res://tests/_hayvan30b/studyo30b.tscn -- kareler=<dizin> mod=boya,takim,yat [onek=sonra_]
## Satırlar: DOKU tur=… sapma=… doygunluk=… ; DOKUORAN tur=… at=… oran=… ; BOYUNDURUK durum=dur|yuru kiris_cm=… kayis_cm=…
##           BASACI tur=okuz durum=… derece=… ; ZINCIR halka_cm=… sarkma_cm=… ; YATIS tur=… bacak_ustte=… en_alt_cm=…
##           bacak_gorunur=… ; STUDYO30B_BITTI

const OLCU := preload("res://tests/_hayvan30b/olcu.gd")

var _kam: Camera3D
var _dir := ""
var _onek := ""


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	_dir = _arg("kareler", "docs/_kanit_hayvan30b/kare/studyo")
	_onek = _arg("onek", "")
	DirAccess.make_dir_recursive_absolute(_dir)
	_kam = Camera3D.new()
	_kam.fov = 45.0
	_kam.far = 500.0
	add_child(_kam)
	for mod: String in _arg("mod", "boya,takim,yat").split(","):
		match mod:
			"boya":
				await _boya()
			"takim":
				await _takim()
			"yat":
				await _yat()
	print("STUDYO30B_BITTI")
	get_tree().quit()


# ---------------------------------------------------------------- boya

func _boya() -> void:
	var kok := Node3D.new()
	add_child(kok)
	var at := Horse.new(Color("6a4a3a"), Color("2a4a6a"))
	kok.add_child(at)
	at.position = Vector3(-3.6, 0, 0)
	var ox := Ox.new(Color("8a5a36"))
	kok.add_child(ox)
	ox.position = Vector3(0, 0, 0)
	var ox2 := Ox.new(Color("c8a878"))
	kok.add_child(ox2)
	ox2.position = Vector3(3.2, 0, 0)
	var hl: Array = []
	for t: Array in [["deve", 1.78, Color("c8a060"), Vector3(-3.0, 0, -5.0)], ["koyun", 0.7, null, Vector3(1.2, 0, -4.2)], ["okuz", 1.48, Color("4a3a2a"), Vector3(4.6, 0, -5.0)]]:
		if not HayvanModel.var_mi(t[0]):
			continue
		var hm := HayvanModel.yeni(t[0], t[1], {"renk": t[2]} if t[2] is Color else {})
		kok.add_child(hm)
		hm.position = t[3]
		hl.append(hm)
	for i in 60:
		await get_tree().process_frame
	# yan: hepsi yandan (+x'ten bakan değil: −z yönünden ışığın yanından)
	for ac: Array in [["yan", Vector3(0.5, 1.5, 11.0), Vector3(0.5, 0.9, -2.0)], ["34", Vector3(8.0, 2.2, 8.0), Vector3(0.0, 0.8, -2.0)]]:
		await _cek("%sboya_%s" % [_onek, ac[0]], ac[1], ac[2])
		var im := get_viewport().get_texture().get_image()
		var at_s := -1.0
		var liste: Array = [["at", at.get("_hm")], ["okuz_8a5a36", ox.get("_hm")], ["okuz_c8a878", ox2.get("_hm")]]
		for hm: HayvanModel in hl:
			liste.append([hm.tur + ("_4a3a2a" if hm.tur == "okuz" else ""), hm])
		for e: Array in liste:
			if e[1] == null:
				print("DOKU kare=%s tur=%s model=YOK" % [ac[0], e[0]])
				continue
			var r := OLCU.govde_rect(_kam, e[1])
			var d: Array = OLCU.doku(im, r)
			if e[0] == "at":
				at_s = d[0]
			print("DOKU kare=%s tur=%s sapma=%.4f doygunluk=%.3f parlaklik=%.3f rect=%s" % [ac[0], e[0], d[0], d[1], d[2], r])
			if e[0] != "at" and at_s > 0.0:
				print("DOKUORAN kare=%s tur=%s at=%.4f oran=%.2f" % [ac[0], e[0], at_s, float(d[0]) / at_s])
	kok.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------- takım

func _takim() -> void:
	var team := Node3D.new()
	team.name = "Takim"
	add_child(team)
	var oxen: Array = []
	for sx: float in [-0.75, 0.75]:
		var o := Ox.new(Color("8a5a36") if sx < 0.0 else Color("6a4a2a"))
		team.add_child(o)
		o.position = Vector3(sx, 0, 0)
		oxen.append(o)
	await get_tree().process_frame
	var hm = oxen[0].get("_hm")
	var by: Node3D = null
	var bn := Vector3(0, 1.5, 0.95)
	if hm != null:
		bn = (hm as HayvanModel).boyunduruk_noktasi()
		by = HayvanModel.boyunduruk(team, 1.5, bn)
	# kağnı arkada (35o gibi): ok ucu boyunduruğa doğru
	var w := Node3D.new()
	team.add_child(w)
	w.position = Vector3(0, 0, -5.0)
	var ab := GModel.kutu("kagni2")
	var s := 1.3 / 0.291
	GModel.kur(w, "kagni2", {"uyum": "olcek", "olcek": s, "on": "-z", "gomme": 0.0, "ofs": Vector3(0, 0, 0.206 * s), "kabuk": true, "kat": "ahsap"}, 0)
	var ok_ucu := Vector3(0, (-0.112 - ab.position.y) * s + 0.1, (ab.end.z + 0.206) * s)
	var zn: Vector3 = team.get_meta("zincir_nokta", Vector3(0, bn.y - 0.12, bn.z))
	var ch := Stage.chain(team, zn, w.position + ok_ucu, 0.45, 0.05, Color("4a4a50"))
	for i in 90:
		await get_tree().process_frame
	await _takim_olc("dur", by, oxen, ch)
	var z0 := Vector3(0, 0, 0)
	await _cek(_onek + "takim_yan", Vector3(6.5, 1.6, 0.2), Vector3(0, 1.1, -1.0))
	await _cek(_onek + "takim_34", Vector3(4.5, 2.0, 4.5), Vector3(0, 1.1, -0.5))
	await _cek(_onek + "takim_on", Vector3(0.4, 1.8, 4.6), Vector3(0, 1.2, 0))
	await _cek(_onek + "takim_ust", Vector3(0.5, 4.8, 1.8), Vector3(0, 1.0, 0.4))
	await _cek(_onek + "takim_yakin", Vector3(2.4, 1.9, 2.2), Vector3(0, 1.35, 0.7))
	# yürürken
	var t := 0.0
	var kareler := [1.0, 1.6, 2.2]
	var ki := 0
	while t < 2.6:
		var dt := 1.0 / 30.0
		team.position.z += 0.7 * dt
		t += dt
		await get_tree().process_frame
		if ki < kareler.size() and t >= kareler[ki]:
			get_tree().paused = false
			await _takim_olc("yuru%d" % ki, by, oxen, ch)
			var p := team.position
			await _cek("%stakim_yuru_%d" % [_onek, ki], p + Vector3(5.5, 1.6, 0.4), p + Vector3(0, 1.2, 0))
			ki += 1
	team.queue_free()
	await get_tree().process_frame


func _takim_olc(durum: String, by: Node3D, oxen: Array, ch: MultiMeshInstance3D) -> void:
	var hms: Array = []
	for o: Node in oxen:
		var hm = o.get("_hm")
		if hm != null:
			hms.append(hm)
	if by != null and not hms.is_empty():
		var g: Dictionary = OLCU.boyunduruk_girme(by, hms)
		print("BOYUNDURUK durum=%s kiris_cm=%.1f kayis_cm=%.1f n=%d" % [durum, g["kiris_cm"], g["kayis_cm"], g["n"]])
	var taban := OLCU.bas_acisi_taban("okuz") if HayvanModel.var_mi("okuz") else 0.0
	for hm: HayvanModel in hms:
		print("BASACI tur=okuz durum=%s derece=%.1f" % [durum, OLCU.bas_acisi(hm) - taban])
	var z: Dictionary = OLCU.zincir(ch)
	print("ZINCIR durum=%s halka_boy_cm=%.1f halka_en_cm=%.1f sarkma_cm=%.1f n=%d" % [durum, z["halka_cm"], z["halka_en_cm"], z["sarkma_cm"], z["n"]])


# ---------------------------------------------------------------- yatış

func _yat() -> void:
	var kok := Node3D.new()
	add_child(kok)
	var ox := Ox.new(Color("8a5a36"))
	kok.add_child(ox)
	ox.position = Vector3(0, 0, 0)
	ox.lie(true)
	var hl: Array = []
	for t: Array in [["koyun", 0.7, Vector3(2.6, 0, 0.6)], ["deve", 1.78, Vector3(-3.6, 0, -0.5)]]:
		if not HayvanModel.var_mi(t[0]):
			continue
		var hm := HayvanModel.yeni(t[0], t[1], {"poz": "yat"})
		kok.add_child(hm)
		hm.position = t[2]
		hm.yat = true
		hl.append(hm)
	for i in 200:
		await get_tree().process_frame
	var oh = ox.get("_hm")
	if oh != null:
		hl.push_front(oh)
	for hm: HayvanModel in hl:
		var y: Dictionary = OLCU.yatis(hm, 0.0)
		print("YATIS tur=%s bacak_ustte=%.1f en_alt_cm=%.1f bacak_gorunur=%.1f n=%d" % [hm.tur, y["bacak_ustte"], y["en_alt_cm"], y["bacak_gorunur"], y["n"]])
	await _cek(_onek + "yat_okuz_yan", Vector3(0.3, 1.2, 4.2), Vector3(0, 0.5, 0))
	await _cek(_onek + "yat_okuz_34", Vector3(3.0, 1.6, 3.0), Vector3(0, 0.45, 0))
	await _cek(_onek + "yat_okuz_on", Vector3(0.0, 1.3, -3.6), Vector3(0, 0.5, 0))
	await _cek(_onek + "yat_koyun_34", Vector3(4.4, 1.0, 2.6), Vector3(2.6, 0.25, 0.6))
	await _cek(_onek + "yat_deve_34", Vector3(-0.5, 1.8, 4.0), Vector3(-3.6, 0.6, -0.5))
	await _cek(_onek + "yat_hepsi", Vector3(0.0, 2.6, 8.0), Vector3(-0.4, 0.5, 0))
	kok.queue_free()
	await get_tree().process_frame


func _cek(ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.global_position = goz
	_kam.look_at(hedef)
	_kam.current = true
	for i in 6:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	if DisplayServer.get_name() == "headless":
		print("HAYVANKARE %s (başsız)" % ad)
		return
	var im := get_viewport().get_texture().get_image()
	im.save_png("%s/%s.png" % [_dir, ad])
	print("HAYVANKARE %s" % ad)

extends "res://tests/_hayvan30c/studyo30c.gd"
## G30d stüdyo (G30c stüdyosu + G30d ölçütleri). Önce|sonra aynı araçla (önce: taban kodu, G30c teslimi).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##   res://tests/_hayvan30d/studyo30d.tscn -- kareler=<dizin> mod=takim,kosum,yat,deve,renk [onek=sonra_]
## Satırlar: ZEGLEN durum=… ad=… zeglen_cap_cm bag_cap_cm cerceve_cm bas_cm kanca_cm bag_yer_cm kiris_boyun_cm ;
##           ONORTO ad=… disari_oran cene_bag_px ; OK30D durum=… ag_n ucduzlem malzeme_ayni sapma_cm kalinlik_oran
##           uc_halka_cm okuz_cm ; KUYRUK … ; KIVRIM kare=… oran ; YATRENK dE ; DEVE30D … ; DEVEPIKSEL kare=… arka_px
##           leke ; RENK30D … ; KOLRENK30D … ; STUDYO30D_BITTI

const O30D := preload("res://tests/_hayvan30d/olcu30d.gd")


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	_dir = _arg("kareler", "docs/_kanit_hayvan30d/kare/studyo")
	_onek = _arg("onek", "")
	DirAccess.make_dir_recursive_absolute(_dir)
	_kam = Camera3D.new()
	_kam.fov = 45.0
	_kam.far = 500.0
	add_child(_kam)
	for mod: String in _arg("mod", "takim,kosum,yat,deve,renk").split(","):
		match mod:
			"takim":
				await _takim30d()
			"kosum":
				await _kosum30d()
			"yat":
				await _yat30d()
			"deve":
				await _deve30d()
			"renk":
				await _renk()
				await _stud()
	print("STUDYO30D_BITTI")
	get_tree().quit()


func _goruntu() -> Image:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


# ---------------------------------------------------------------- takım (boyunduruk, ok)

func _takim30d() -> void:
	var team := Node3D.new()
	team.name = "Takim"
	add_child(team)
	var oxen: Array = []
	var ciftler: Array = []
	for k in 2:
		var cift: Array = []
		for sx: float in [-0.75, 0.75]:
			var o := Ox.new([Color("8a5a36"), Color("6a4a2a"), Color("c8a878"), Color("4a3a2a")][k * 2 + int(sx > 0.0)])
			team.add_child(o)
			o.position = Vector3(sx, 0, k * 2.9)
			oxen.append(o)
			cift.append(o)
		ciftler.append(cift)
	await get_tree().process_frame
	var hm = oxen[0].get("_hm")
	var bn := Vector3(0, 1.5, 0.95)
	var kokler: Array = []
	if hm != null:
		bn = (hm as HayvanModel).boyunduruk_noktasi()
		for k in 2:
			var y := Node3D.new()
			team.add_child(y)
			y.position = Vector3(0, 0, k * 2.9)
			HayvanModel.boyunduruk(y, 1.5, bn)
			kokler.append(y.get_meta("boyunduruk_kok", null))
	var w := Node3D.new()
	team.add_child(w)
	w.position = Vector3(0, 0, -5.0)
	var ab := GModel.kutu("kagni2")
	var s := 1.3 / 0.291
	GModel.kur(w, "kagni2", {"uyum": "olcek", "olcek": s, "on": "-z", "gomme": 0.0, "ofs": Vector3(0, 0, 0.206 * s), "kabuk": true, "kat": "ahsap"}, 0)
	var ok_ucu := Vector3(0, (-0.112 - ab.position.y) * s + 0.1, (ab.end.z + 0.206) * s)
	var ok_node := _ok_uzat(w, ok_ucu, kokler)
	for i in 90:
		await get_tree().process_frame
		if ok_node and not kokler.is_empty() and kokler[0] != null:
			load("res://scripts/level/thrace_road.gd").ok_yonelt(ok_node, w.to_local((kokler[0] as Node3D).global_position + Vector3(0, -0.03, 0)))
	var ch := _zincir_kur(team, w, ok_ucu, kokler, ok_node)
	for i in 10:
		await get_tree().process_frame
	await _takim_olc30c("dur", kokler, ciftler, ch, w, ok_ucu, ok_node)
	_olc30d("dur", kokler, ciftler, w, ok_node)
	await _cek(_onek + "takim_yan", Vector3(7.5, 1.6, 0.0), Vector3(0, 1.0, -0.6))
	await _cek(_onek + "takim_34", Vector3(5.0, 2.2, 5.6), Vector3(0, 1.0, 0.4))
	await _cek(_onek + "takim_on", Vector3(0.4, 1.8, 7.6), Vector3(0, 1.2, 2.9))
	await _cek(_onek + "takim_ust", Vector3(0.6, 6.0, 1.6), Vector3(0, 1.0, 0.8))
	await _cek(_onek + "takim_yakin", Vector3(2.4, 1.9, 2.2), Vector3(0, 1.35, 0.7))
	await _cek(_onek + "takim_kol_on", Vector3(0.0, 1.5, 2.4), Vector3(0, 1.2, 0.6))
	await _cek(_onek + "takim_ok", Vector3(3.2, 1.6, -2.6), Vector3(0, 0.8, -1.4))
	# G30d (DÜZELTME 6): üstten okun iki öküzün arasından geçtiği bakış; yandan alt bağ (kanca)
	await _cek(_onek + "takim_ok_ust", Vector3(0.0, 7.5, -2.0), Vector3(0, 0.6, -1.6))
	await _cek(_onek + "takim_bag_yan", Vector3(3.2, 1.2, 0.9), Vector3(0.75, 1.05, 0.9))
	# önden ortografik (arka çiftin sol öküzü, baş yüksekliği): zeğlen + alt bağın silüet dışı oranı, çene altı bağ pikseli
	if not kokler.is_empty() and kokler[0] != null:
		# ön çift gizlenir (arka çiftin önünde)
		for o: Node3D in ciftler[1]:
			o.visible = false
		(kokler[1] as Node3D).visible = false if kokler.size() > 1 and kokler[1] != null else true
		for e: Array in [[ciftler[0][0], "KayisL"], [ciftler[0][1], "KayisR"]]:
			await _on_orto(e[0], kokler[0], e[1])
		for o: Node3D in ciftler[1]:
			o.visible = true
		if kokler.size() > 1 and kokler[1] != null:
			(kokler[1] as Node3D).visible = true
	var t := 0.0
	var kareler := [1.0, 1.6, 2.2]
	var ki := 0
	while t < 2.6:
		var dt := 1.0 / 30.0
		team.position.z += 0.7 * dt
		t += dt
		await get_tree().process_frame
		if ok_node and not kokler.is_empty() and kokler[0] != null:
			load("res://scripts/level/thrace_road.gd").ok_yonelt(ok_node, w.to_local((kokler[0] as Node3D).global_position + Vector3(0, -0.03, 0)))
		if ch:
			_zincir_yenile(ch, team, w, ok_ucu, kokler, ok_node)
		if ki < kareler.size() and t >= kareler[ki]:
			await _takim_olc30c("yuru%d" % ki, kokler, ciftler, ch, w, ok_ucu, ok_node)
			_olc30d("yuru%d" % ki, kokler, ciftler, w, ok_node)
			var p := team.position
			await _cek("%stakim_yuru_%d" % [_onek, ki], p + Vector3(5.5, 1.6, 0.4), p + Vector3(0, 1.2, 0))
			ki += 1
	team.queue_free()
	if ch:
		ch.queue_free()          # zincir stüdyo kökünde: sonraki karelere girmesin
	await get_tree().process_frame


func _olc30d(durum: String, kokler: Array, ciftler: Array, w: Node3D, ok_node: Node3D) -> void:
	var hms: Array = []
	for c: Array in ciftler:
		for o: Node in c:
			if o.get("_hm") != null:
				hms.append(o.get("_hm"))
	for k in kokler.size():
		var by := kokler[k] as Node3D
		if by == null:
			continue
		for e: Dictionary in O30D.zeglen(by, hms):
			print("ZEGLEN durum=%s cift=%d ad=%s zeglen_cap_cm=%.1f/%.1f derin=%.1f/%.1f bag_cap_cm=%.1f cerceve_cm=%.1f bas_cm=%.1f kanca_cm=%.1f bag_yer_cm=%.1f kiris_boyun_cm=%.1f" % [
				durum, k, e["ad"], e["zeglen_cap_cm"][0], e["zeglen_cap_cm"][1], e["zeglen_derin_cm"][0], e["zeglen_derin_cm"][1], e["bag_cap_cm"], e["cerceve_cm"],
				e["bas_cm"], e["kanca_cm"], e["bag_yer_cm"], e["kiris_boyun_cm"]])
	if ok_node != null and not kokler.is_empty() and kokler[0] != null:
		var o: Dictionary = O30D.ok(ok_node, w, (kokler[0] as Node3D).global_position + Vector3(0, -0.03, 0), hms)
		print("OK30D durum=%s ag_n=%d ucduzlem=%d malzeme_ayni=%s sapma_cm=%.2f kalinlik_oran=%.2f kalinlik_cm=%.1f uc_halka_cm=%.1f okuz_cm=%.1f boy_m=%.2f ayak_atilan=%s" % [
			durum, o.get("ag_n", 0), o.get("ucduzlem", 0), o.get("malzeme_ayni", false), o.get("sapma_cm", -1.0), o.get("kalinlik_oran", -1.0), o.get("kalinlik_cm", -1.0),
			o.get("uc_halka_cm", -1.0), o.get("okuz_cm", -1.0), o.get("boy_m", -1.0), ok_node.get_meta("ayak_atilan", "-")])


## Önden ortografik bakış (öküzün tam önü, baş yüksekliği): K = kayış pikselleri (öküz gizli), X = öküz silüeti (kayış
## gizli); dışarı oranı = |K − X| / |K|; çene altı = önden GÖRÜNEN (öküz önde) alt bağ pikselleri (bağın üst yüzünün
## satırından aşağı, başın sütun aralığında)
func _on_orto(o: Node3D, by: Node3D, ad: String) -> void:
	var hm: HayvanModel = o.get("_hm")
	var ks := by.get_node_or_null(ad) as MeshInstance3D
	if hm == null or ks == null:
		return
	var p := hm.global_position
	var f := hm.global_basis.z.normalized()
	var bn := hm.global_transform * hm.boyunduruk_noktasi()
	_kam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_kam.size = 2.2
	_kam.global_position = Vector3(p.x, bn.y - 0.35, p.z) + f * 6.0
	_kam.look_at(Vector3(p.x, bn.y - 0.35, p.z))
	_kam.current = true
	var A := await _goruntu()
	A.save_png("%s/%sonorto_%s.png" % [_dir, _onek, ad])
	ks.visible = false
	var B := await _goruntu()
	hm.visible = false
	var D := await _goruntu()
	ks.visible = true
	var C := await _goruntu()
	hm.visible = true
	var K := O30D.maske(C, D)
	var X := O30D.maske(B, D)
	var V := O30D.maske(A, B)
	var W := A.get_width()
	var H := A.get_height()
	var nk := 0
	var dis := 0
	for i in K.size():
		if K[i] == 1:
			nk += 1
			if X[i] == 0:
				dis += 1
	# alt bağın üst yüzü: kayışın köşelerinden en alçak 5 cm'lik bandın üstü (dünya y) → satır
	var kp := OLCU.ag_koseler(ks)
	var ymin := INF
	for q in kp:
		ymin = minf(ymin, q.y)
	var sat := int(_kam.unproject_position(Vector3(p.x, ymin + 0.045, p.z)).y * float(H) / get_viewport().get_visible_rect().size.y)
	# başın sütun aralığı: baş zincirine bağlı derili köşelerin (boynuz/kulak dahil değil: başın %80 iç aralığı) izdüşümü
	var bas := {}
	for b: int in hm.O.get("bas", []):
		bas[b] = true
	var xs: Array = []
	var k2 := float(W) / get_viewport().get_visible_rect().size.x
	for e: Array in OLCU.deri_kemik(hm):
		if bas.has(e[1]):
			xs.append(_kam.unproject_position(e[0]).x * k2)
	xs.sort()
	var c0 := W
	var c1 := 0
	if xs.size() > 10:
		c0 = int(xs[int(xs.size() * 0.1)])
		c1 = int(xs[int(xs.size() * 0.9)])
	var cene := 0
	for y in range(clampi(sat, 0, H), H):
		for x in range(c0, c1 + 1):
			if V[y * W + x] == 1:
				cene += 1
	print("ONORTO ad=%s kayis_px=%d disari_px=%d disari_oran=%.3f cene_bag_px=%d bag_satir=%d bas_sutun=%d..%d" % [ad, nk, dis, float(dis) / maxf(nk, 1.0), cene, sat, c0, c1])
	_kam.projection = Camera3D.PROJECTION_PERSPECTIVE


# ---------------------------------------------------------------- koşumlu yatış

func _kosum30d() -> void:
	var team := Node3D.new()
	add_child(team)
	var oxen: Array = []
	for sx: float in [-0.75, 0.75]:
		var o := Ox.new(Color("8a5a36") if sx < 0.0 else Color("c8a878"))
		team.add_child(o)
		o.position = Vector3(sx, 0, 0)
		oxen.append(o)
	await get_tree().process_frame
	var hm = oxen[0].get("_hm")
	if hm != null:
		var bn: Vector3 = (hm as HayvanModel).boyunduruk_noktasi()
		HayvanModel.boyunduruk(team, 1.5, bn)
	for o: Ox in oxen:
		o.lie(true)
	await _bekle_sn(5.0)
	var hms: Array = []
	for o: Ox in oxen:
		if o.get("_hm") != null:
			hms.append(o.get("_hm"))
			_yat_satir("okuz_kosumlu", o.get("_hm"))
	var by := team.get_meta("boyunduruk_kok", null) as Node3D
	if by:
		for k: Dictionary in O30C.kol(by, hms):
			print("KOL durum=yat ad=%s cerceve_oran=%.2f girme_cm=%.1f alt_ok=%s" % [k["ad"], k["cerceve_oran"], k["girme_cm"], k["alt_ok"]])
		for e: Dictionary in O30D.zeglen(by, hms):
			print("ZEGLEN durum=yat ad=%s zeglen_cap_cm=%.1f/%.1f bag_cap_cm=%.1f cerceve_cm=%.1f bas_cm=%.1f kanca_cm=%.1f bag_yer_cm=%.1f kiris_boyun_cm=%.1f" % [
				e["ad"], e["zeglen_cap_cm"][0], e["zeglen_cap_cm"][1], e["bag_cap_cm"], e["cerceve_cm"], e["bas_cm"], e["kanca_cm"], e["bag_yer_cm"], e["kiris_boyun_cm"]])
	await _cek(_onek + "kosum_yat_34", Vector3(3.4, 1.7, 3.4), Vector3(0, 0.6, 0.4))
	await _cek(_onek + "kosum_yat_on", Vector3(0.3, 1.2, 4.4), Vector3(0, 0.6, 0.5))
	await _cek(_onek + "kosum_yat_yan", Vector3(4.6, 1.0, 0.6), Vector3(0, 0.5, 0.4))
	await _kivrim(_onek + "kosum_yat_yan", hms[1] if hms.size() > 1 else null, Vector3(4.6, 1.0, 0.6), Vector3(0, 0.5, 0.4))
	team.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------- yatan öküz (kuyruk, kıvrım, renk)

func _yat30d() -> void:
	var kok := Node3D.new()
	add_child(kok)
	var ox := Ox.new(Color("8a5a36"))
	kok.add_child(ox)
	ox.lie(true)
	# ayaktaki öküz AYNI donda (DÜZELTME 18: aynı karede, aynı ışıkta yan yana)
	var ayak := Ox.new(Color("8a5a36"))
	kok.add_child(ayak)
	ayak.position = Vector3(-2.6, 0, 1.2)
	await _bekle_sn(5.0)
	var oh: HayvanModel = ox.get("_hm")
	if oh != null:
		_yat_satir("okuz", oh)
		var k: Dictionary = O30D.kuyruk(oh, 0.0)
		print("KUYRUK n=%d puskul_cm=%.1f alti=%d aci=%.1f" % [k.get("n", 0), k.get("puskul_cm", -1.0), k.get("alti", -1), k.get("aci", -1.0)])
	await _cek(_onek + "yat_okuz_yan", Vector3(4.4, 1.0, 0.3), Vector3(0, 0.45, 0.1))
	await _cek(_onek + "yat_okuz_34", Vector3(3.2, 1.5, 3.0), Vector3(0, 0.45, 0.2))
	await _cek(_onek + "yat_okuz_arka34", Vector3(-3.0, 1.4, -3.0), Vector3(0, 0.4, 0))
	await _cek(_onek + "yat_okuz_on", Vector3(0.3, 0.9, 4.2), Vector3(0, 0.45, 0.3))
	await _cek(_onek + "yat_okuz_ayakta", Vector3(1.6, 1.4, 6.5), Vector3(-1.2, 0.7, 0.6))
	if oh != null:
		# renk: aynı kare (ayakta), iki öküzün maskeleri ayrı (birini gizleyip fark)
		var bos_hepsi: Image
		var A := await _goruntu()
		oh.visible = false
		var B := await _goruntu()
		var ah: HayvanModel = ayak.get("_hm")
		if ah != null:
			ah.visible = false
			bos_hepsi = await _goruntu()
			ah.visible = true
			var r1: Dictionary = O30D.ort_renk(A, O30D.maske(A, B), false)
			var r2: Dictionary = O30D.ort_renk(B, O30D.maske(B, bos_hepsi), false)
			if int(r1.get("n", 0)) > 0 and int(r2.get("n", 0)) > 0:
				print("YATRENK yatan=%s ayakta=%s dE=%.1f n=%d/%d" % [(r1["renk"] as Color).to_html(false), (r2["renk"] as Color).to_html(false),
					O30C.delta_e(r1["renk"], r2["renk"]), r1["n"], r2["n"]])
		oh.visible = true
		await _kivrim(_onek + "yat_okuz_yan", oh, Vector3(4.4, 1.0, 0.3), Vector3(0, 0.45, 0.1))
		await _kivrim(_onek + "yat_okuz_34", oh, Vector3(3.2, 1.5, 3.0), Vector3(0, 0.45, 0.2))
	kok.queue_free()
	await get_tree().process_frame


## Bacak bandında (yerden 0,45 m altı) iç koyu piksel (L* < 20) oranı: hayvan maskesinin içinde, kenarından 3 piksel içeride
func _kivrim(ad: String, hm: HayvanModel, goz: Vector3, hedef: Vector3) -> void:
	if hm == null:
		return
	await _cek("", goz, hedef)
	var A := await _goruntu()
	var digerleri: Array = []
	for n in get_tree().root.find_children("*", "HayvanModel", true, false):
		if n != hm and (n as Node3D).visible:
			digerleri.append(n)
	for n: Node3D in digerleri:
		n.visible = false
	var A2 := await _goruntu()
	hm.visible = false
	var B := await _goruntu()
	hm.visible = true
	for n: Node3D in digerleri:
		n.visible = true
	var m := O30D.maske(A2, B)
	var H := A.get_height()
	var sat := int(_kam.unproject_position(hm.global_position + Vector3(0, 0.45, 0)).y * float(H) / get_viewport().get_visible_rect().size.y)
	var r: Dictionary = O30D.ic_koyu(A2, m, sat)
	# dış hat ayrımı: hayvanın dış hat malzemesi geçici olarak saf magenta; maskenin içinde (kenardan 3 px içeride) magenta
	# piksel = derinin içinden dışarı taşan ters kabuk (koyu donun kendi koyu pikselleri sayılmaz)
	var eski: Array = []
	for c in hm.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var mt := mi.get_active_material(si)
			if mt and mt.next_pass is ShaderMaterial:
				var np := mt.next_pass as ShaderMaterial
				eski.append([np, np.get_shader_parameter("renk")])
				np.set_shader_parameter("renk", Color(1, 0, 1))
	for n: Node3D in digerleri:
		n.visible = false
	var M := await _goruntu()
	for n: Node3D in digerleri:
		n.visible = true
	for e: Array in eski:
		(e[0] as ShaderMaterial).set_shader_parameter("renk", e[1])
	M.save_png("%s/%stani_kivrim_%s.png" % [_dir, _onek, ad.trim_prefix(_onek)])
	var W := M.get_width()
	var nb := 0
	var nm := 0
	for y in range(maxi(sat, 3), H - 3):
		for x in range(3, W - 3):
			if m[y * W + x] == 0 or m[y * W + x - 3] == 0 or m[y * W + x + 3] == 0 or m[(y - 3) * W + x] == 0 or m[(y + 3) * W + x] == 0:
				continue
			nb += 1
			var c := M.get_pixel(x, y)
			if c.r > 0.8 and c.g < 0.25 and c.b > 0.8:
				nm += 1
	print("KIVRIM kare=%s bant_px=%d koyu_px=%d koyu_oran=%.4f dishat_ic_px=%d oran=%.4f" % [ad, r["n"], r["koyu"], r["oran"], nm, float(nm) / maxf(nb, 1.0)])


# ---------------------------------------------------------------- yatan deve (pişmiş ağ)

func _deve30d() -> void:
	if not HayvanModel.var_mi("deve"):
		return
	var o := HayvanModel.olcum(String(HayvanModel.MODEL["deve"]))
	var H := 1.78
	var s := H / maxf(float(o["cidago"]), 0.01)
	var on_z: float = float(o["on_z"]) * s * signf(float(o["ileri"]))
	var arka_z: float = float(o["arka_z"]) * s * signf(float(o["ileri"]))
	var kb := float(o.get("karin", 0.3)) * s
	var a1: Array = HP._derile("deve", H, "yat")
	var a0: Array = HP._derile("deve", H, "dur")
	for kat: int in [0, 1, 2]:
		var ix: PackedInt32Array = HP._katman_dizin(a1, kat)
		var y: Dictionary = O30C.yatis_ag(a1[Mesh.ARRAY_VERTEX], a0[Mesh.ARRAY_VERTEX], a1[Mesh.ARRAY_NORMAL], ix, on_z, arka_z, H, kb)
		var d: Dictionary = O30D.deve_ag(a1[Mesh.ARRAY_VERTEX], a0[Mesh.ARRAY_VERTEX], ix, kb, (on_z + arka_z) * 0.5)
		print("DEVE30D katman=%d ucgen=%d karin_cm=%.1f toynak_cm=%.1f en_alt_cm=%.1f alt_n=%d ters=%d yoz=%d uzama_en=%.2f uzama_asan=%d ince_kesit=%d dilim=%d" % [kat, ix.size() / 3,
			y["karin_cm"], y["toynak_cm"], y["en_alt_cm"], y["alt_n"], y["ters"], y["yoz"], d["uzama_en"], d["uzama_asan"], d["ince_kesit"], d["dilim"]])
	# kareler: oyundaki pişmiş deve (ordugah_oba: CanliKit.birikim, katman 0, köşe renkli) ve tanı kareleri: arka yüzü
	# parlak magenta (arka yüzü görünen üçgen), bacak köşeleri kırmızı (bacak lekeleri)
	var kok := Node3D.new()
	add_child(kok)
	var CKs = load("res://scripts/world/ist/canli_kit.gd")
	var dm := MeshInstance3D.new()
	dm.mesh = CKs.birikim("deve", 0, {"poz": "yat", "renk": Color("b49a6c"), "H": H}).mesh()
	dm.material_override = CKs.mat()
	kok.add_child(dm)
	var bakis := [["yan", Vector3(4.6, 1.2, 0.3), Vector3(0, 0.55, 0)], ["34", Vector3(3.4, 1.6, 3.4), Vector3(0, 0.55, 0)], ["on", Vector3(0.4, 1.3, 4.8), Vector3(0, 0.6, 0)]]
	for b: Array in bakis:
		await _cek(_onek + "yat_deve_" + String(b[0]), b[1], b[2])
	# tanı: arka yüz magenta
	var tani := ShaderMaterial.new()
	tani.shader = Shader.new()
	tani.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() { ALBEDO = FRONT_FACING ? vec3(0.5) : vec3(1.0, 0.0, 1.0); }\n"
	dm.material_override = tani
	for b: Array in bakis:
		await _cek("", b[1], b[2])
		var im := await _goruntu()
		var n := 0
		for yy in im.get_height():
			for xx in im.get_width():
				var c := im.get_pixel(xx, yy)
				if c.r > 0.9 and c.g < 0.15 and c.b > 0.9:
					n += 1
		im.save_png("%s/%stani_arka_deve_%s.png" % [_dir, _onek, b[0]])
		print("DEVEPIKSEL kare=%s arka_px=%d" % [b[0], n])
	# tanı: bacak (dur pozunda karın çizgisinin altındaki köşeler) kırmızı, gövde gri; bacak lekeleri
	var ix0: PackedInt32Array = HP._katman_dizin(a1, 0)
	var P: PackedVector3Array = a1[Mesh.ARRAY_VERTEX]
	var P0: PackedVector3Array = a0[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in ix0:
		st.set_color(Color(1, 0, 0) if P0[k].y < kb else Color(0.5, 0.5, 0.5))
		st.add_vertex(P[k])
	var lm := StandardMaterial3D.new()
	lm.vertex_color_use_as_albedo = true
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	dm.mesh = st.commit()
	dm.material_override = lm
	for b: Array in bakis:
		await _cek("", b[1], b[2])
		var im := await _goruntu()
		var W := im.get_width()
		var Hh := im.get_height()
		var m := PackedByteArray()
		m.resize(W * Hh)
		for yy in Hh:
			for xx in W:
				var c := im.get_pixel(xx, yy)
				if c.r > 0.85 and c.g < 0.15 and c.b < 0.15:
					m[yy * W + xx] = 1
		im.save_png("%s/%stani_bacak_deve_%s.png" % [_dir, _onek, b[0]])
		print("DEVEPIKSEL kare=%s bacak_leke=%d bacak_px=%d" % [b[0], O30D.leke(m, W, Hh, 40), O30D.say(m)])
	kok.queue_free()
	await get_tree().process_frame

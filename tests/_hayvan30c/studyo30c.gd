extends "res://tests/_hayvan30b/studyo30b.gd"
## G30c stüdyo (G30b stüdyosu + G30c ölçütleri). Önce|sonra aynı araçla (önce: taban ağacı, HAYVAN_TUM YOK).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##   res://tests/_hayvan30c/studyo30c.tscn -- kareler=<dizin> mod=yat,kosum,takim,renk [onek=sonra_]
## Satırlar: YATIS2 tur=… karin_cm toynak_cm sagri_oran kuyruk_cm alt_n ters yoz ; YATISAG tur=deve … ;
##           KOL durum=… ad=… cerceve_oran girme_cm alt_ok ; ZINCIR2 durum=… halka_cm tel_cm sarkma_en_az icte ;
##           RENK tur=… L95 ton S50 gurultu ; KOLRENK dE ; STUDYO30C_BITTI

const O30C := preload("res://tests/_hayvan30c/olcu30c.gd")
const HP := preload("res://scripts/npc/hayvan_pisir.gd")


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	_dir = _arg("kareler", "docs/_kanit_hayvan30c/kare/studyo")
	_onek = _arg("onek", "")
	DirAccess.make_dir_recursive_absolute(_dir)
	_kam = Camera3D.new()
	_kam.fov = 45.0
	_kam.far = 500.0
	add_child(_kam)
	for mod: String in _arg("mod", "yat,kosum,takim,renk").split(","):
		match mod:
			"yat":
				await _yat30c()
			"kosum":
				await _kosum_yat()
			"takim":
				await _takim30c()
			"renk":
				await _renk()
			"deveolc":
				_deve_olc()
			"stud":
				await _stud()
	print("STUDYO30C_BITTI")
	get_tree().quit()


# ---------------------------------------------------------------- yatış (öküz canlı, deve pişmiş)

func _yat30c() -> void:
	var kok := Node3D.new()
	add_child(kok)
	var ox := Ox.new(Color("8a5a36"))
	kok.add_child(ox)
	ox.lie(true)
	# ayaktaki öküz (aynı ölçek karşılaştırması) yanda
	var ayak := Ox.new(Color("6a4a2a"))
	kok.add_child(ayak)
	ayak.position = Vector3(-2.6, 0, 1.2)
	var dm: MeshInstance3D = null
	if HayvanModel.var_mi("deve"):
		var CKs = load("res://scripts/world/ist/canli_kit.gd")
		dm = MeshInstance3D.new()
		dm.mesh = CKs.birikim("deve", 0, {"poz": "yat", "renk": Color("b49a6c"), "H": 1.78}).mesh()
		dm.material_override = CKs.mat()
		dm.name = "DevePismis"
		kok.add_child(dm)
		dm.position = Vector3(-3.6, 0, -2.5)
		_deve_olc()
	await _bekle_sn(5.0)
	var oh = ox.get("_hm")
	if oh != null:
		_yat_satir("okuz", oh)
	if ayak.get("_hm") != null:
		_yat_satir("okuz_ayakta_taban", ayak.get("_hm"))     # ters/yoz tabanı (ayaktaki öküzde de sıfır alanlı üçgen var)
	await _cek(_onek + "yat_okuz_yan", Vector3(4.4, 1.0, 0.3), Vector3(0, 0.45, 0.1))
	await _cek(_onek + "yat_okuz_34", Vector3(3.2, 1.5, 3.0), Vector3(0, 0.45, 0.2))
	await _cek(_onek + "yat_okuz_arka34", Vector3(-3.0, 1.4, -3.0), Vector3(0, 0.4, 0))
	await _cek(_onek + "yat_okuz_on", Vector3(0.3, 0.9, 4.2), Vector3(0, 0.45, 0.3))
	await _cek(_onek + "yat_okuz_ayakta", Vector3(1.6, 1.4, 6.5), Vector3(-1.2, 0.7, 0.6))
	if dm:
		var dp := dm.position
		await _cek(_onek + "yat_deve_yan", dp + Vector3(4.6, 1.2, 0.3), dp + Vector3(0, 0.55, 0))
		await _cek(_onek + "yat_deve_34", dp + Vector3(3.4, 1.6, 3.4), dp + Vector3(0, 0.55, 0))
		await _cek(_onek + "yat_deve_on", dp + Vector3(0.4, 1.3, 4.8), dp + Vector3(0, 0.6, 0))
	kok.queue_free()
	await get_tree().process_frame


func _yat_satir(tur: String, hm: HayvanModel) -> void:
	var y: Dictionary = O30C.yatis2(hm, 0.0)
	print("YATIS2 tur=%s karin_cm=%.1f toynak_cm=%.1f [%s] sagri_oran=%.2f sagri_cm=%.1f kuyruk_cm=%.1f alt_n=%d ters=%d yoz=%d" % [tur, y["karin_cm"],
		y["toynak_cm"], y["toynaklar"], y["sagri_oran"], y["sagri_cm"], y["kuyruk_cm"], y["alt_n"], y["ters"], y["yoz"]])


## Pişmiş deve (ordugâhın yolu: katman 0 ve 1): yat ağı ile aynı sıradaki dur ağı karşılaştırılır
func _deve_olc() -> void:
	var o := HayvanModel.olcum(String(HayvanModel.MODEL["deve"]))
	var H := 1.78
	var s := H / maxf(float(o["cidago"]), 0.01)
	var on_z: float = float(o["on_z"]) * s * signf(float(o["ileri"]))
	var arka_z: float = float(o["arka_z"]) * s * signf(float(o["ileri"]))
	var a1: Array = HP._derile("deve", H, "yat")
	var a0: Array = HP._derile("deve", H, "dur")
	var bz0 := O30C.ucgen_bozuk(a0[Mesh.ARRAY_VERTEX], a0[Mesh.ARRAY_NORMAL], a0[Mesh.ARRAY_INDEX], PackedVector3Array())
	print("YATISAG_TABAN tur=deve poz=dur ters=%d yoz=%d" % [bz0.x, bz0.y])
	for kat: int in [0, 1, 2]:
		var ix: PackedInt32Array = HP._katman_dizin(a1, kat)
		var y: Dictionary = O30C.yatis_ag(a1[Mesh.ARRAY_VERTEX], a0[Mesh.ARRAY_VERTEX], a1[Mesh.ARRAY_NORMAL], ix, on_z, arka_z, H,
			float(o.get("karin", 0.3)) * s)
		print("YATISAG tur=deve katman=%d ucgen=%d karin_cm=%.1f toynak_cm=%.1f sagri_oran=%.2f en_alt_cm=%.1f alt_n=%d ters=%d yoz=%d" % [kat, ix.size() / 3,
			y["karin_cm"], y["toynak_cm"], y["sagri_oran"], y["en_alt_cm"], y["alt_n"], y["ters"], y["yoz"]])


## Gerçek süre bekler (yatış 1,5/sn ile yumuşar: kare sayısı hızlı kare hızında yetmiyordu); sonra sahnedeki bütün
## yatan modellerin yatışı tamamlanana (_yat_k ≥ 0,995) kadar, en çok 40 sn
func _bekle_sn(sn: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sn * 1000.0):
		await get_tree().process_frame
	while Time.get_ticks_msec() - t0 < 40000:
		var tamam := true
		for n in get_tree().root.find_children("*", "HayvanModel", true, false):
			var h := n as HayvanModel
			if h.yat and float(h.get("_yat_k")) < 0.995:
				tamam = false
		if tamam:
			break
		await get_tree().process_frame


# ---------------------------------------------------------------- koşumlu yatan öküz (35o gece konağı)

func _kosum_yat() -> void:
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
			var h: HayvanModel = o.get("_hm")
			print("KOSUMDEBUG hm=%s ox=%s yat_k=%.2f boyunduruklu=%s" % [h.global_position, o.global_position, float(h.get("_yat_k")), h.boyunduruklu])
			_yat_satir("okuz_kosumlu", h)
	var by := team.get_meta("boyunduruk_kok", null) as Node3D
	if by:
		for k: Dictionary in O30C.kol(by, hms):
			print("KOL durum=yat ad=%s cerceve_oran=%.2f girme_cm=%.1f alt_ok=%s" % [k["ad"], k["cerceve_oran"], k["girme_cm"], k["alt_ok"]])
		var ab := AABB()
		var ilk := true
		for p in OLCU.ag_koseler(by):
			ab = AABB(p, Vector3.ZERO) if ilk else ab.expand(p)
			ilk = false
		print("KOSUMYAT boyunduruk_alt_cm=%.1f" % (ab.position.y * 100.0))
	await _cek(_onek + "kosum_yat_34", Vector3(3.4, 1.7, 3.4), Vector3(0, 0.6, 0.4))
	await _cek(_onek + "kosum_yat_on", Vector3(0.3, 1.2, 4.4), Vector3(0, 0.6, 0.5))
	await _cek(_onek + "kosum_yat_yan", Vector3(4.6, 1.0, 0.6), Vector3(0, 0.5, 0.4))
	team.queue_free()
	await get_tree().process_frame


# ---------------------------------------------------------------- takım (boyunduruk, zincir, kağnı oku)

func _takim30c() -> void:
	var team := Node3D.new()
	team.name = "Takim"
	add_child(team)
	var oxen: Array = []
	# iki çift (35o gibi): arka çift z 0, ön çift z +2,9; kağnı arkada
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
	var ch := _zincir_kur(team, w, ok_ucu, kokler, ok_node)
	for i in 10:
		await get_tree().process_frame
	await _takim_olc30c("dur", kokler, ciftler, ch, w, ok_ucu, ok_node)
	await _cek(_onek + "takim_yan", Vector3(7.5, 1.6, 0.0), Vector3(0, 1.0, -0.6))
	await _cek(_onek + "takim_34", Vector3(5.0, 2.2, 5.6), Vector3(0, 1.0, 0.4))
	await _cek(_onek + "takim_on", Vector3(0.4, 1.8, 7.6), Vector3(0, 1.2, 2.9))
	await _cek(_onek + "takim_ust", Vector3(0.6, 6.0, 1.6), Vector3(0, 1.0, 0.8))
	await _cek(_onek + "takim_yakin", Vector3(2.4, 1.9, 2.2), Vector3(0, 1.35, 0.7))
	await _cek(_onek + "takim_kol_on", Vector3(0.0, 1.5, 2.4), Vector3(0, 1.2, 0.6))
	await _cek(_onek + "takim_ok", Vector3(3.2, 1.6, -2.6), Vector3(0, 0.8, -1.4))
	var t := 0.0
	var kareler := [1.0, 1.6, 2.2]
	var ki := 0
	while t < 2.6:
		var dt := 1.0 / 30.0
		team.position.z += 0.7 * dt
		t += dt
		await get_tree().process_frame
		if ch:
			_zincir_yenile(ch, team, w, ok_ucu, kokler, ok_node)
		if ki < kareler.size() and t >= kareler[ki]:
			await _takim_olc30c("yuru%d" % ki, kokler, ciftler, ch, w, ok_ucu, ok_node)
			var p := team.position
			await _cek("%stakim_yuru_%d" % [_onek, ki], p + Vector3(5.5, 1.6, 0.4), p + Vector3(0, 1.2, 0))
			ki += 1
	team.queue_free()
	await get_tree().process_frame


## Kağnı oku boyunduruğa kadar (thrace_road._ok_uzat ile aynı işlev; yoksa null)
func _ok_uzat(w: Node3D, ok_ucu: Vector3, kokler: Array) -> Node3D:
	var tr = load("res://scripts/level/thrace_road.gd")
	if kokler.is_empty() or kokler[0] == null or not tr.has_method("ok_uzat"):
		return null
	return tr.ok_uzat(w, ok_ucu, w.to_local((kokler[0] as Node3D).global_position))


func _zincir_noktalari(team: Node3D, w: Node3D, ok_ucu: Vector3, kokler: Array, ok_node: Node3D) -> Array:
	var a := w.to_global(ok_ucu)
	if ok_node != null and ok_node.has_meta("uc"):
		a = ok_node.to_global(ok_node.get_meta("uc"))
	var uc: Array = [a]
	for k in kokler:
		if k != null:
			uc.append((k as Node3D).global_position + Vector3(0, float((k as Node3D).get_meta("halka_dy", -0.03)), 0))
	# ok boyunduruğa kadar uzandıysa zincir boyunduruktan başlar (oyundaki gibi; sıfır açıklık yok)
	if ok_node != null and uc.size() > 1:
		uc.pop_front()
	return uc


func _zincir_kur(team: Node3D, w: Node3D, ok_ucu: Vector3, kokler: Array, ok_node: Node3D) -> MultiMeshInstance3D:
	# oyundaki 35o zinciriyle aynı (G30c: tel 0,25; önce kodunda Stage.chain tel parametresi yok)
	var ch: MultiMeshInstance3D = Stage.chain(self, Vector3.ZERO, Vector3(0, 0, 1), 0.0, 0.05, Color("4a4a50"), 0.25) if _tel_var() else Stage.chain(self, Vector3.ZERO, Vector3(0, 0, 1), 0.0, 0.05, Color("4a4a50"))
	_zincir_yenile(ch, team, w, ok_ucu, kokler, ok_node)
	return ch


func _tel_var() -> bool:
	for m in (Stage as Script).get_script_method_list():
		if m["name"] == "chain":
			return (m["args"] as Array).size() >= 7
	return false


func _zincir_yenile(ch: MultiMeshInstance3D, team: Node3D, w: Node3D, ok_ucu: Vector3, kokler: Array, ok_node: Node3D) -> void:
	var uc := _zincir_noktalari(team, w, ok_ucu, kokler, ok_node)
	var pts: Array = [uc[0]]
	var tr = load("res://scripts/level/thrace_road.gd")
	var sag := 0.42
	for j in range(1, uc.size()):
		var a: Vector3 = uc[j - 1]
		var b: Vector3 = uc[j]
		var sg: float = tr.zincir_sarkma(a, b) if tr.has_method("zincir_sarkma") else sag
		pts.append_array(Stage.sag_points(a, b, sg, 10).slice(1))
	Stage.chain_to(ch, pts)
	ch.set_meta("uclar", uc)


func _takim_olc30c(durum: String, kokler: Array, ciftler: Array, ch: MultiMeshInstance3D, w: Node3D, ok_ucu: Vector3, ok_node: Node3D) -> void:
	var hms: Array = []
	for c: Array in ciftler:
		for o: Node in c:
			if o.get("_hm") != null:
				hms.append(o.get("_hm"))
	for k in kokler.size():
		var by := kokler[k] as Node3D
		if by == null:
			continue
		var cift: Array = []
		for o: Node in ciftler[k]:
			if o.get("_hm") != null:
				cift.append(o.get("_hm"))
		for e: Dictionary in O30C.kol(by, cift):
			print("KOL durum=%s cift=%d ad=%s cerceve_oran=%.2f girme_cm=%.1f alt_ok=%s kayis_alt=%.3f deri_alt=%.3f" % [durum, k, e["ad"], e["cerceve_oran"],
				e["girme_cm"], e["alt_ok"], e["kayis_alt"], e["deri_alt"]])
		var g: Dictionary = OLCU.boyunduruk_girme(by, cift)
		var ko: Array = OLCU.kiris_oturma(by, cift)
		var gs := ""
		for e: Array in ko:
			gs += " %.1f" % float(e[0])
		print("BOYUNDURUK durum=%s cift=%d kiris_girme_cm=%s kayis_cm=%.1f" % [durum, k, gs, g["kayis_cm"]])
	if ch:
		var z: Dictionary = O30C.zincir2(ch, ch.get_meta("uclar", []), hms)
		var ss := ""
		for v: float in z["sarkma"]:
			ss += " %.3f" % v
		print("ZINCIR2 durum=%s halka_cm=%.1f tel_cm=%.2f sarkma_en_az=%.3f [%s] icte=%d n=%d" % [durum, z["halka_cm"], z["tel_cm"], z["sarkma_en_az"], ss, z["icte"], z["n"]])
	# ok: ok ucunun (uzatılmışsa uzantının) arka boyunduruğa uzaklığı
	if not kokler.is_empty() and kokler[0] != null:
		var a := w.to_global(ok_ucu)
		if ok_node != null and ok_node.has_meta("uc"):
			a = ok_node.to_global(ok_node.get_meta("uc"))
		print("OK durum=%s uc_boyunduruk_m=%.2f uc_y=%.2f" % [durum, a.distance_to((kokler[0] as Node3D).global_position), a.y])
	# kol rengi: boyunduruk malzemesi ile kağnı malzemesi ortalama rengi (GModel.kur çıktısı, malzeme çarpanıyla)
	if not kokler.is_empty() and kokler[0] != null:
		var cy := _ort_renk(kokler[0])
		var ck := _ort_renk(w)
		print("KOLRENK boyunduruk=%s kagni=%s dE=%.1f" % [cy.to_html(false), ck.to_html(false), O30C.delta_e(cy, ck)])


## Düğümün altındaki ağların doku × albedo çarpanı ortalama rengi (sRGB)
func _ort_renk(n: Node) -> Color:
	var top := Vector3.ZERO
	var say := 0.0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var m := mi.get_active_material(si) as BaseMaterial3D
			if m == null:
				continue
			var t := Color.WHITE
			if m.albedo_texture:
				var im := m.albedo_texture.get_image()
				if im:
					im = im.duplicate()
					if im.is_compressed():
						im.decompress()
					im.resize(16, 16, Image.INTERPOLATE_BILINEAR)
					var s := Vector3.ZERO
					for y in 16:
						for x in 16:
							var p := im.get_pixel(x, y)
							s += Vector3(p.r, p.g, p.b)
					s /= 256.0
					t = Color(s.x, s.y, s.z)
			var c2 := Color(t.r * m.albedo_color.r, t.g * m.albedo_color.g, t.b * m.albedo_color.b)
			top += Vector3(c2.r, c2.g, c2.b)
			say += 1.0
	if say == 0.0:
		return Color.BLACK
	return Color(top.x / say, top.y / say, top.z / say)


# ---------------------------------------------------------------- renk (güneşte; maskeli L*, ton, S, gürültü)

func _renk() -> void:
	var liste: Array = [["okuz_8a5a36", "okuz", 1.48, Color("8a5a36")], ["okuz_6a4a2a", "okuz", 1.48, Color("6a4a2a")],
		["okuz_c8a878", "okuz", 1.48, Color("c8a878")], ["okuz_4a3a2a", "okuz", 1.48, Color("4a3a2a")], ["okuz_b89868", "okuz", 1.48, Color("b89868")],
		["okuz_f2e6d0", "okuz", 1.48, Color("f2e6d0")], ["koyun_e8e0d0", "koyun", 0.7, Color("e8e0d0")], ["koyun_esas", "koyun", 0.7, null],
		["deve_c8a060", "deve", 1.78, Color("c8a060")]]
	for e: Array in liste:
		if not HayvanModel.var_mi(e[1]):
			continue
		var kok := Node3D.new()
		add_child(kok)
		var hm := HayvanModel.yeni(e[1], e[2], {"renk": e[3]} if e[3] is Color else {})
		kok.add_child(hm)
		hm.rotation.y = PI * 0.5
		for i in 30:
			await get_tree().process_frame
		get_tree().paused = true
		var goz := Vector3(0.0, 1.2 * e[2] / 1.48 + 0.3, 5.0 * maxf(e[2] / 1.48, 0.6))
		var hedef := Vector3(0.0, e[2] * 0.55, 0.0)
		await _cek("%srenk_%s" % [_onek, e[0]], goz, hedef)
		var im := get_viewport().get_texture().get_image()
		hm.visible = false
		await _cek("", goz, hedef)
		var bos := get_viewport().get_texture().get_image()
		get_tree().paused = false
		var r: Dictionary = O30C.renk_lab(im, bos)
		if int(r.get("n", 0)) > 0:
			print("RENK tur=%s L95=%.1f L50=%.1f ton=%.1f hab=%.1f S50=%.3f S_ort=%.3f gurultu=%.2f n=%d ort=%s" % [e[0], r["L95"], r["L50"], r["ton"], r["hab"], r["S50"], r["S_ort"], r["gurultu"], r["n"], (r["ort"] as Color).to_html(false) if r.has("ort") else "-"])
		kok.queue_free()
		await get_tree().process_frame


# ---------------------------------------------------------------- stüdyo ↔ bölüm (madde 9)

## Bölüm kare aracının yan bakışıyla aynı: öküz (Ox, oyundaki gibi) 5 m yandan, göz 1,6 m; DOKU (govde_rect, olcu.doku)
func _stud() -> void:
	for don: Color in [Color("8a5a36"), Color("6a4a2a"), Color("c8a878"), Color("4a3a2a")]:
		var o := Ox.new(don)
		add_child(o)
		for i in 30:
			await get_tree().process_frame
		var hm: HayvanModel = o.get("_hm")
		if hm == null:
			o.queue_free()
			continue
		var p := o.global_position
		_kam.fov = 60.0
		# iki yandan (stüdyo güneşi bir yanı gölgede bırakır; toon gölgelendirme gölgeli yüzü düzleştirir): bölüm karesinin
		# ışık yönü bölüme göre değişir, karşılaştırma güneşli yanla
		for yan: float in [1.0, -1.0]:
			var goz := p + o.global_basis.x.normalized() * 5.0 * yan + Vector3(0, 1.6, 0)
			await _cek("%sstud_%s_%s" % [_onek, don.to_html(false), "sag" if yan > 0.0 else "sol"], goz, p + Vector3(0, 1.0, 0))
			var im := get_viewport().get_texture().get_image()
			hm.visible = false
			await _cek("", goz, p + Vector3(0, 1.0, 0))
			var bos := get_viewport().get_texture().get_image()
			hm.visible = true
			var d: Array = OLCU.doku_maske(im, bos, 0.2, 0.8, 0.25, 0.6)
			print("STUD renk=%s yan=%s sapma=%.4f doygunluk=%.3f parlaklik=%.3f n=%d uzak=%.1f" % [don.to_html(false), "sag" if yan > 0.0 else "sol", d[0], d[1], d[2], d[3], 5.2])
		o.queue_free()
		await get_tree().process_frame
	_kam.fov = 45.0

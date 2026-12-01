extends Node3D
## G24: v2 şehrinde eşlenen her anıtın yakın karesi (göz hizası ve 3/4 tepeden) ve G-model sondası.
##   GMODEL=0|1 godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/_ist/gmodel24_kare.tscn --
##       shots=KLASÖR [ids=a,b] [gece=1] [sonda=1] [kare=0]
## Kamera öğenin tutucusuna göre: ön yüz (yerel −z) tarafından, gövdenin yarıçapının ~2 katı uzakta.
## Sonda (sonda=1): GMODEL ozet, her eşlenen öğenin lod 0'ı kurulur; ölçümler GMSONDA satırlarında:
##   - konma: konma kapağının üstü ile modelin görsel yüzeyi (aşağı ışın) farkı (ölçüt ±0,3 m)
##   - taban: modelin en alt noktası ile zemin (tutucu yereli y 0) farkı (gömük ≥ 3 cm, havada 0)
##   - pişirme: model düğümü altında "Pismis" ağı yok; malzemeler dokulu (albedo_texture) kalır
##   - birlik: model ağlarında birlik_yok metası (GorselDil kuralı uygulanmadı)

var gece := false
var shots := ""
var ids: Array = []
var sonda := false
var kare := true
var dunya: IstDunya
var cam: Camera3D


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"gece": gece = kv[1] == "1"
			"shots": shots = kv[1]
			"ids": ids = Array(kv[1].split(",", false))
			"sonda": sonda = kv[1] == "1"
			"kare": kare = kv[1] != "0"
	cam = Camera3D.new()
	cam.far = 30000.0
	cam.near = 0.1
	cam.fov = 60.0
	add_child(cam)
	cam.current = true
	var aw := IstGeo.w2(0, 0)
	cam.global_position = Vector3(aw.x, 60.0, aw.y)
	dunya = IstDunya.build(self, gece, cam.global_position) as IstDunya
	IstDunya.butce_us = 250000
	_isle.call_deferred()


func _bekle(sn := 25.0) -> void:
	var t0 := Time.get_ticks_msec()
	for i in 6:
		await get_tree().process_frame
	while Time.get_ticks_msec() - t0 < sn * 1000.0:
		var o := dunya.olcum()
		if o["isler"] == 0:
			break
		await get_tree().process_frame
	for i in 4:
		await get_tree().process_frame


func _isle() -> void:
	var s := IstSehir.active
	if s == null:
		print("GMSONDA HATA sehir_yok")
		get_tree().quit(1)
		return
	var by := {}
	for it: Dictionary in s.items:
		by[String(it["id"])] = it
	if ids.is_empty():
		ids = GModelEsleme.eslenen_ids()
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	var hata := 0
	if sonda:
		# uçuş verisi: form/konma kapakları kurulur (bölümlerdeki gibi)
		IstSehir.flight_data_v2()
	for id: String in ids:
		if not by.has(id):
			print("GMSONDA yok id=%s (v2'de öğe değil)" % id)
			continue
		var it: Dictionary = by[id]
		var h := it["holder"] as Node3D
		var R := maxf(float(it["r"]), 8.0)
		# kamera önce ve sonra AYNI (GMODEL=0'da da eşlemenin model kutusundan)
		var es: Dictionary = GModelEsleme.kayit(id)
		var top := R
		if not es.is_empty() and GModel.var_mi(String(es["ad"])):
			var ab := GModel.donusum(String(es["ad"]), GModelEsleme.hedef(id)) * GModel.kutu(String(es["ad"]))
			R = maxf(maxf(ab.size.x, ab.size.z) * 0.5, 6.0)
			top = ab.end.y
		elif not GModelEsleme.parcalar(id).is_empty():
			R = maxf(float(it["r"]) * 0.6, 10.0)
			top = 25.0
		if kare and shots != "":
			# göz hizası: ön yüzden (yerel −z), biraz yandan
			var D := maxf(R * 2.4, top * 1.25) + 4.0
			var g := h.global_transform * Vector3(D * 0.3, 0, -D)
			var gy := IstGeo.h(g.x, g.z)
			cam.global_position = Vector3(g.x, maxf(gy, 0.0) + 1.7, g.z)
			cam.look_at(h.global_position + Vector3(0, top * 0.45, 0), Vector3.UP)
			await _bekle()
			await _kaydet("yakin_%s_goz" % id)
			# 3/4 tepeden
			var t := h.global_transform * Vector3(D * 0.55, 0, -D * 0.75)
			cam.global_position = Vector3(t.x, h.global_position.y + top * 0.9 + D * 0.55, t.z)
			cam.look_at(h.global_position + Vector3(0, top * 0.35, 0), Vector3.UP)
			await _bekle()
			await _kaydet("yakin_%s_tepe" % id)
		if sonda:
			hata += await _sonda(s, it)
	if sonda:
		print(GModel.ozet(int(s.stats.get("gm_eslenen", 0))))
		print("GMSONDA OZET hata=%d" % hata)
	print("GMKARE bitti")
	get_tree().quit(0)


func _kaydet(ad: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	print("RINFO gmkare %s cizim=%d ucgen=%d" % [ad, dc, pr])
	var img := get_viewport().get_texture().get_image()
	img.save_png(shots.path_join(ad + ".png"))


func _sonda(s: IstSehir, it: Dictionary) -> int:
	var id := String(it["id"])
	if not it.has("gm"):
		print("GMSONDA id=%s gm=yok" % id)
		return 0
	var ad := String(it["gm"]["ad"])
	var hedef: Dictionary = it["gm_hedef"]
	var h := it["holder"] as Node3D
	var hata := 0
	# lod 0 kurulu değilse kur
	if it["have"][0] == null and not (it.has("pre") and it["pre"][0] != null):
		it["want"] = 0
		s._build(it, 0)
	var l0: Node3D = it["have"][0] if it["have"][0] != null else (it["pre"][0] if it.has("pre") else null)
	var gm: Node3D = null
	var pis := 0
	if l0 != null:
		for c in l0.get_children():
			if c.has_meta("gmodel"):
				gm = c
		if gm != null:
			for c in gm.find_children("Pismis*", "", true, false):
				pis += 1
	var dokulu := 0
	var birliksiz := 0
	var ag := 0
	if gm != null:
		for c in gm.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			ag += 1
			if mi.has_meta("birlik_yok"):
				birliksiz += 1
			for si in mi.mesh.get_surface_count():
				var m := mi.get_active_material(si) as BaseMaterial3D
				if m != null and m.albedo_texture != null:
					dokulu += 1
	# taban: modelin en alt noktası (tutucu yereli)
	var mab := GModel.donusum(ad, hedef) * GModel.kutu(ad)
	var taban := mab.position.y
	# konma: holder yereline çevrilmiş kapak noktası; görsel yüzey aşağı ışınla
	# konma kapağı (sahnedeki kapak: it["perch"], ya da Ayasofya perch_aya) ile görsel yüzey farkı
	var fark := 0.0
	var pp: Vector3 = it.get("perch", it.get("perch_aya", Vector3.INF))
	if pp != Vector3.INF:
		var kp: Vector3 = h.transform.affine_inverse() * pp
		var yy := GModel.yuzey_y(ad, hedef, kp.x, kp.z, kp.y + 3.0)
		fark = kp.y - yy
		print("GMKONMA id=%s kapak_y=%.2f yuzey_y=%.2f fark=%.3f %s" % [id, kp.y, yy, fark, "TAMAM" if absf(fark) <= 0.3 else "HATA"])
	var col := 0
	if l0 != null and OS.get_environment("GMSONDA_AGAC") == "1":
		for c in l0.get_children():
			print("GMSONDA agac id=%s %s %s cocuk=%d" % [id, c.name, c.get_class(), c.get_child_count()])
	if l0 != null:
		for c in l0.find_children("GModelCarp", "StaticBody3D", true, false):
			col += (c as StaticBody3D).get_child_count()
	var ok := gm != null and pis == 0 and dokulu > 0 and absf(fark) <= 0.3 and taban <= -0.03 and taban > -1.0 and col > 0
	if not ok:
		hata += 1
	print("GMSONDA id=%s ad=%s model=%s pismis=%d dokulu=%d ag=%d birlik_yok=%d taban=%.3f konma_fark=%.3f carp=%d olcek=%.2f kutu=%.1fx%.1fx%.1f %s" % [
		id, ad, gm != null, pis, dokulu, ag, birliksiz, taban, fark, col, GModel.olcek_of(GModel.donusum(ad, hedef)),
		mab.size.x, mab.size.y, mab.size.z, "TAMAM" if ok else "HATA"])
	return hata

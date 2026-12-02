extends Node3D
## G29 kanıt kareleri ve sondası (v2 şehri; tests/_ist/sehir2_kare.gd kalıbı: IstDunya kurulur, kamera serbest).
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##     res://tests/_ev29/ev_kare.tscn -- --out=KLASÖR [--onek=once_] [--gece] [--yer=x,z] [--sonda]
## Bakışlar (seçilen evin önünden, Ayasofya yolu varsayılan): sokak göz hizası 1,6 m, cephe 0,5 m, köşe başı,
## 70 m tepe, 300 m uzak, 200 m geçiş (lod sınırı).
## Satırlar: EV29KARE ad cizim= ucgen= vram_mb= · EV29SONDA … · EV29ARDISIK … · EV29KARE BITTI
## Önce/sonra: aynı araç; önce EVMODEL=0 (ya da GMODEL=0), sonra varsayılan (ev3 gelince) ya da G29EV_VEKIL=1 (yalnız boru hattı).

var out := "user://ev29_kare"
var onek := ""
var gece := false
var yer := Vector2(-150, 10)         # IstGeo.w2 doğu/kuzey (Ayasofya)
var sonda := false
var renk := false
var evc := Vector2(INF, INF)          # --evc=x,z: bu dünya noktasına en yakın ev (önce/sonra aynı ev)
var cam: Camera3D
var root: Node3D


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--onek="):
			onek = a.substr(7)
		elif a == "--gece":
			gece = true
		elif a == "--sonda":
			sonda = true
		elif a == "--renk":
			renk = true
		elif a.begins_with("--evc="):
			var q := a.substr(6).split(",")
			evc = Vector2(float(q[0]), float(q[1]))
		elif a.begins_with("--yer="):
			var v := a.substr(6).split(",")
			yer = Vector2(float(v[0]), float(v[1]))
	DirAccess.make_dir_recursive_absolute(out)
	root = Node3D.new()
	root.name = "IstV2"
	add_child(root)
	cam = Camera3D.new()
	cam.far = 9000.0
	cam.fov = 62.0
	add_child(cam)
	cam.make_current()
	var t0 := Time.get_ticks_msec()
	var dscr := load("res://scripts/world/ist/dunya.gd")
	dscr.call("build", root, gece, Vector3.ZERO)
	print("EV29KUR ms=%d" % (Time.get_ticks_msec() - t0))
	await _calis()
	print("EV29KARE BITTI")
	get_tree().quit(0)


func _sehir() -> IstSehir:
	return IstSehir.active


## Hedefe en yakın, düz yerde, önü sokak olan ev
func _ev_sec(w: Vector3) -> Dictionary:
	var s := _sehir()
	var en := INF
	var sec := {}
	for h: Dictionary in s.sokak.houses:
		var c: Vector2 = h["c"]
		var d := Vector2(w.x, w.z).distance_to(c)
		var uygun := String(h["tip"]) in ["sira", "dukkan"] and IstEvler.dims(int(h["v"])).y > 5.0
		if evc.x < INF:
			d = evc.distance_to(c)
			uygun = true
		if IstEvModel.etkin and evc.x == INF:
			# model katmanı açıksa (ev3 / vekil) modelli, iki katlı ev
			uygun = IstEvModel.ad_ev(int(h["v"]), String(h["tip"]), Vector3(c.x, 0, c.y)) != "" and IstEvler.dims(int(h["v"])).y > 5.0
		if d < en and uygun:
			en = d
			sec = h
	return sec


func _calis() -> void:
	var s := _sehir()
	if s == null:
		print("EV29KARE HATA sehir yok")
		return
	var w2 := IstGeo.w2(yer.x, yer.y)
	var h := _ev_sec(Vector3(w2.x, 0, w2.y))
	var c: Vector2 = h["c"]
	var on: Vector2 = h["on"]
	var dis := (on - c).normalized()
	var yan := Vector2(-dis.y, dis.x)
	var dm := IstEvler.dims(int(h["v"]))
	var y0 := IstGeo.h(on.x, on.y)
	var ev := Vector3(c.x, y0, c.y)
	print("EV29EV v=%d tip=%s c=(%.1f,%.1f) yaw=%.2f model=%s sinif=%s" % [int(h["v"]), String(h["tip"]), c.x, c.y, float(h["yaw"]), IstEvModel.ad_ev(int(h["v"]), String(h["tip"]), ev), IstEvModel.sinif(int(h["v"]), String(h["tip"]))])
	var sok := on + dis * 4.0
	var g := Vector3(sok.x, IstGeo.h(sok.x, sok.y) + 1.6, sok.y)
	await _shot("sokak_goz", g + Vector3(yan.x, 0, yan.y) * 6.0, ev + Vector3(0, 3.0, 0) - Vector3(yan.x, 0, yan.y) * 4.0)
	var f := on + dis * (dm.z * 0.0 + 0.5 + IstEvler.OVER)
	await _shot("cephe_05m", Vector3(f.x, y0 + 1.6, f.y), Vector3(c.x, y0 + 1.6, c.y))
	var k := on + dis * 3.0 + yan * (dm.x * 0.5 + 3.0)
	await _shot("kose", Vector3(k.x, IstGeo.h(k.x, k.y) + 1.6, k.y), ev + Vector3(0, 2.5, 0))
	await _shot("tepe_70m", ev + Vector3(dis.x * 40.0, 70.0, dis.y * 40.0), ev)
	await _shot("gecis_200m", ev + Vector3(dis.x * 200.0, 40.0, dis.y * 200.0), ev)
	await _shot("uzak_300m", ev + Vector3(dis.x * 300.0, 60.0, dis.y * 300.0), ev)
	if renk:
		await _renk_olc(h, ev, dis, dm)
	if sonda:
		_sonda(h)
	_ardisik()


func _shot(name: String, at: Vector3, look: Vector3, fov := 62.0) -> void:
	cam.fov = fov
	cam.global_position = at
	var up := Vector3.UP if absf((look - at).normalized().y) < 0.98 else Vector3(0, 0, -1)
	cam.look_at(look, up)
	for i in 4:
		await get_tree().process_frame
	var guard := 0
	var s := _sehir()
	while guard < 200 and s and not s._queue.is_empty():
		await get_tree().process_frame
		guard += 1
	for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		var env := (we as WorldEnvironment).environment
		if env and env.fog_enabled:
			env.fog_enabled = false
			env.volumetric_fog_enabled = false
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out.path_join(onek + name + ".jpg"), 0.85)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var vram := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	print("EV29KARE %s%s at=(%.0f,%.0f,%.0f) cizim=%d ucgen=%d vram_mb=%.0f bekleme=%d kur_ms_max=%.1f" % [onek, name, at.x, at.y, at.z, draws, tris, vram / 1048576.0, guard, s.stats["kur_ms_max"] if s else 0.0])


## Renk kuralı (Hedef 5): aynı kameradan (evden 170 m, fov 8°) üç kare: (0) model bandı, (1) aynı hücrelerde model gizli
## ve 200 m ötesinin prosedürel katmanı açık, (2) ikisi de gizli (arka plan). Her temsilin kapsadığı pikseller arka
## plandan farkla bulunur; ortalama renkler kıyaslanır. ΔRGB = kanal başına en büyük fark (0..1), eşik 0,06. Gece de
## aynı (--gece). Model katmanı yoksa ölçülmez.
func _renk_olc(h: Dictionary, ev: Vector3, dis: Vector2, dm: Vector3) -> void:
	var orta := ev + Vector3(0, dm.y * 0.6, 0)
	var at := orta + Vector3(dis.x * 170.0, 42.0, dis.y * 170.0)
	var kokler: Array = []
	for n in get_tree().root.find_children("EvModel_*", "Node3D", true, false):
		kokler.append(n)
	if kokler.is_empty():
		print("EV29RENK model katmani yok (etkin=%s)" % IstEvModel.etkin)
		return
	var imgs: Array = []
	for kip in 3:
		for k: Node in kokler:
			for c in k.get_children():
				if c is MultiMeshInstance3D:
					(c as GeometryInstance3D).visible = kip == 0
				elif c is MeshInstance3D:
					(c as GeometryInstance3D).visible = kip != 2
					(c as GeometryInstance3D).visibility_range_begin = IstEvModel.MODEL_M if kip == 0 else 0.0
		await _shot("renk_%s" % ["model", "prosedurel", "arka"][kip], at, orta, 8.0)
		imgs.append(get_viewport().get_texture().get_image())
	for k: Node in kokler:
		for c in k.get_children():
			(c as GeometryInstance3D).visible = true
			if c is MeshInstance3D:
				(c as GeometryInstance3D).visibility_range_begin = IstEvModel.MODEL_M
	var bg: Image = imgs[2]
	var ort: Array = []
	var say_: Array = []
	for kip in 2:
		var im: Image = imgs[kip]
		var top := Vector3.ZERO
		var n := 0
		for x in range(0, im.get_width(), 2):
			for y in range(0, im.get_height(), 2):
				var c := im.get_pixel(x, y)
				var b := bg.get_pixel(x, y)
				if maxf(absf(c.r - b.r), maxf(absf(c.g - b.g), absf(c.b - b.b))) > 0.03:
					top += Vector3(c.r, c.g, c.b)
					n += 1
		ort.append(top / maxf(n, 1))
		say_.append(n)
	var a: Vector3 = ort[0]
	var b2: Vector3 = ort[1]
	var f := maxf(absf(a.x - b2.x), maxf(absf(a.y - b2.y), absf(a.z - b2.z)))
	print("EV29RENK gece=%s model=(%.3f,%.3f,%.3f) px=%d prosedurel=(%.3f,%.3f,%.3f) px=%d fark=%.3f esik=0.06 %s" % [gece, a.x, a.y, a.z, say_[0], b2.x, b2.y, b2.z, say_[1], f, "TUTAR" if f <= 0.06 else "TUTMAZ"])


## Sonda (Hedef 2): evin çarpışma üstleri (IstEvler.shapes) ile modelin görünen yüzeyi arasındaki fark
func _sonda(h: Dictionary) -> void:
	var v := int(h["v"])
	var tip := String(h["tip"])
	var ad := IstEvModel.ad_ev(v, tip, Vector3((h["c"] as Vector2).x, 0, (h["c"] as Vector2).y))
	if ad == "":
		print("EV29SONDA model yok v=%d tip=%s" % [v, tip])
		return
	print("EV29SONDA ", JSON.stringify(sonda_olc(v, tip, ad)))


## Bir (v, tip) için çarpışma ↔ görünen yüzey farkları (KARARLARIM 2: düz üst ≤ 8 cm, kiremit saçak ±15, sırt ±30,
## cephe ≤ 15). yuz: üçgenler (ev yereli); boşsa modelin (IstEvModel). Cephe ve çıkma: kapıdan kaçınan dört x'te ortanca.
static func sonda_olc(v: int, tip: String, ad: String, yuz := PackedVector3Array(), yuz_ref := PackedVector3Array()) -> Dictionary:
	var f := yuz if not yuz.is_empty() else IstEvModel._yuzler(ad)
	var d := IstEvler.dims(v)
	var p := IstEvler.plan(d.x, d.z, d.y, IstEvler._tohum(v, tip), tip)
	var cati := String(p["cati"])
	var over: float = p["over"]
	var gf: float = p["gf"]
	var r := {"v": v, "tip": tip, "ad": ad, "cati": cati}
	if cati in ["duz", "teras", "mazgal"]:
		var sek := d.y + (0.18 if cati != "mazgal" else 0.2)
		var us: Array = []
		for q: Vector2 in [Vector2(0, 0), Vector2(-0.2 * d.x, -0.2 * d.z), Vector2(0.2 * d.x, 0.1 * d.z)]:
			var u := _ust(f, q.x, q.y)
			if not is_nan(u):
				us.append(u)
		var um := _orta(us)
		r["dam_fark"] = snappedf(um - sek, 0.01) if not is_nan(um) else null
		r["dam_ok"] = not is_nan(um) and absf(um - sek) <= 0.08
	else:
		var z0 := -d.z * 0.5
		var z1 := d.z * 0.5 + over
		var en := -INF
		for k in 21:
			en = maxf(en, _ust(f, 0.0, lerpf(z0, z1, k / 20.0)) if not is_nan(_ust(f, 0.0, lerpf(z0, z1, k / 20.0))) else -INF)
		var sirt := d.y + IstEvler.RISE - 0.1
		r["sirt_fark"] = snappedf(en - sirt, 0.01) if en > -INF else null
		r["sirt_ok"] = en > -INF and absf(en - sirt) <= 0.30
		var sac := _orta([_ust(f, -0.25 * d.x, z1 - 0.05), _ust(f, 0.25 * d.x, z1 - 0.05)])
		r["sacak_fark"] = snappedf(sac - d.y, 0.01) if not is_nan(sac) else null
		# Kiremit saçak çizgisi (KARARLARIM 2, ±15 cm) prosedürel evin GÖRÜNEN saçağına göre: prosedürel kiremit de
		# çarpışma prizmasının (H) 19–27 cm üstünde (kalınlık; tests/_ev29/sonda kalibrasyonu). Ham fark da yazılır.
		var ref := d.y
		if not yuz_ref.is_empty():
			var ps := _orta([_ust(yuz_ref, -0.25 * d.x, z1 - 0.05), _ust(yuz_ref, 0.25 * d.x, z1 - 0.05)])
			if not is_nan(ps):
				ref = ps
		r["sacak_gorunen_fark"] = snappedf(sac - ref, 0.01) if not is_nan(sac) else null
		r["sacak_ok"] = not is_nan(sac) and absf(sac - ref) <= 0.15
	var xs := [-0.4 * d.x, -0.3 * d.x, 0.3 * d.x, 0.4 * d.x]
	var cz := _orta(xs.map(func(x: float) -> float: return _cep(f, x, minf(1.2, gf * 0.4))))
	r["cephe_fark"] = snappedf(cz - d.z * 0.5, 0.01) if not is_nan(cz) else null
	r["cephe_ok"] = not is_nan(cz) and absf(cz - d.z * 0.5) <= 0.15
	# Ekler (sundurma, tente, sandık, dış merdiven basamağı): çarpışma kutusunun üstünde modelin yüzeyi var mı (görünmez
	# platform olmasın). Gövdenin önünde (z > D/2) ya da yanında (|x| > L/2) duran kutular; üst ortasından 0,6 m yukarıdan
	# aşağı ışın. Düz üst ≤ 0,08, merdiven basamağı ±0,05 (KARARLARIM 2).
	var ek_en := 0.0
	var ek_n := 0
	var ek_ok := true
	for sh: Array in IstEvler.shapes(v, tip):
		if not (sh[0] is BoxShape3D):
			continue
		var bx := sh[0] as BoxShape3D
		var o: Vector3 = (sh[1] as Transform3D).origin
		if o.z <= d.z * 0.5 + 0.05 and absf(o.x) <= d.x * 0.5 + 0.05:
			continue
		var top := o.y + bx.size.y * 0.5
		if top < 0.2:
			continue
		var merd := absf(o.x) > d.x * 0.5 and bx.size.x <= 1.05
		var tol := 0.05 if merd else 0.08
		var t := IstEvModel._isin(f, Vector3(o.x, top + 0.6, o.z), Vector3(0, -1, 0))
		var y := top + 0.6 - t if t < INF else -INF
		var fark := y - top
		ek_n += 1
		ek_en = maxf(ek_en, absf(fark)) if y > -INF else 99.0
		if y == -INF or absf(fark) > tol:
			ek_ok = false
	if ek_n > 0:
		r["ek_n"] = ek_n
		r["ek_fark"] = snappedf(ek_en, 0.01)
		r["ek_ok"] = ek_ok
	if d.y > gf + 0.1:
		var yu := gf + (d.y - gf) * 0.5
		var cu := _orta(xs.map(func(x: float) -> float: return _cep(f, x, yu)))
		r["ust_kat_fark"] = snappedf(cu - (d.z * 0.5 + over), 0.01) if not is_nan(cu) else null
		r["ust_kat_ok"] = not is_nan(cu) and absf(cu - (d.z * 0.5 + over)) <= 0.15
	return r


static func _ust(f: PackedVector3Array, x: float, z: float) -> float:
	var t := IstEvModel._isin(f, Vector3(x, 80.0, z), Vector3(0, -1, 0))
	return 80.0 - t if t < INF else NAN


static func _cep(f: PackedVector3Array, x: float, y: float) -> float:
	var t := IstEvModel._isin(f, Vector3(x, y, 60.0), Vector3(0, 0, -1))
	return 60.0 - t if t < INF else NAN


static func _orta(a: Array) -> float:
	var b: Array = []
	for x in a:
		if not is_nan(float(x)):
			b.append(float(x))
	if b.is_empty():
		return NAN
	b.sort()
	return b[b.size() / 2]


## Hedef 4: aynı sokak sırasında ardışık iki evin modeli aynı mı (sokak.houses "sira" alanı)
func _ardisik() -> void:
	var s := _sehir()
	var n := 0
	var ayni := 0
	var onceki := {}
	for h: Dictionary in s.sokak.houses:
		var sira = h.get("sira")
		var c: Vector2 = h["c"]
		var ad := IstEvModel.ad_ev(int(h["v"]), String(h["tip"]), Vector3(c.x, 0, c.y))
		var k := str(sira)
		if onceki.has(k) and ad != "" and (onceki[k] as Array)[0] == ad and c.distance_to((onceki[k] as Array)[1]) < 14.0:
			ayni += 1
		onceki[k] = [ad, c]
		n += 1
	print("EV29ARDISIK ev=%d ardisik_ayni=%d etkin=%s" % [n, ayni, IstEvModel.etkin])

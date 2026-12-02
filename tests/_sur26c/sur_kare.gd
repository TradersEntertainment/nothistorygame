extends Node3D
const SurKit := preload("res://scripts/world/ist/sur_kit.gd")
## G26c: v2 şehrinde sur kesimi kareleri, sondası ve ton ölçümü (SurKit kuleleri).
##   godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/_sur26c/sur_kare.tscn --
##       shots=KLASÖR [hat=marmara_suru] [n=2] [gece=1] [onek=once_] [sonda=1] [ton=1] [kare=0]
## Kesim: s.hat_items içinden `hat` adlı, kulesi olan ilk n dilim (dilim ortası, yerel +x sur boyunca, +z deniz/dış).
## Bakışlar (dilim yereli): deniz/ova göz hizası, kıyı, şehir yanı, sur yolu (kuleye doğru), kule dibi, 70 m tepe, 400 m uzak.
## Sonda (SURKITSONDA satırları): her SurKit kulesinde görünen teras (model üçgenlerine aşağı ışın) ile çarpışma üstü (fizik
## ışını) farkı (≤ 5 cm), gövde yan yüzleri ile çarpışma kutusunun yüzleri farkı (yatay ışın, ≤ 0,15 m), modelin tabanı ile
## yuvanın dibi (havada değil).
## Ton (SURKITTON): aynı karede model kule yüzü ile prosedürel gövde yüzünün ortalama rengi (ΔRGB oranı).

var gece := false
var shots := ""
var hat := "marmara_suru"
var n_dilim := 2
var onek := ""
var sonda := false
var ton := false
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
			"hat": hat = kv[1]
			"n": n_dilim = int(kv[1])
			"onek": onek = kv[1]
			"sonda": sonda = kv[1] == "1"
			"ton": ton = kv[1] == "1"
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


func _kaydet(ad: String) -> void:
	if not kare or shots == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg("%s/%s%s.jpg" % [shots, onek, ad], 0.9)
	var vp := get_viewport()
	print("SURKITKARE %s%s cizim=%d ucgen=%d" % [onek, ad, vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])


func _isle() -> void:
	var s := IstSehir.active
	if s == null:
		print("SURKITKARE HATA sehir_yok")
		get_tree().quit(1)
		return
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	var secilen: Array = []
	for it: Dictionary in s.hat_items:
		if String(it.get("hat", "")) != hat:
			continue
		if float(it.get("len", 0.0)) < 70.0:
			continue
		secilen.append(it)
	# kıyı boyunca dağılsın: eşit aralıklı n dilim
	var al: Array = []
	if secilen.size() > 0:
		for i in n_dilim:
			al.append(secilen[int(float(i + 1) * secilen.size() / float(n_dilim + 1))])
	print("SURKITKARE hat=%s dilim=%d secilen=%d" % [hat, secilen.size(), al.size()])
	var di := 0
	for it: Dictionary in al:
		di += 1
		var h := it["holder"] as Node3D
		var xf: Transform3D = h.global_transform
		var L: float = float(it["len"])
		var walk: float = float(it.get("walk", 12.0)) - xf.origin.y
		# kule x: dilimin kule dizisinden (MarmaraSur kurulumunu beklemeden formül)
		var xs: Array = IstMarmaraSur.tower_xs(L, IstSehir.K_SUR) if hat != "kara_suru" else [0.0]
		var tx: float = float(xs[0]) if xs.size() > 0 else 0.0
		var W := func(p: Vector3) -> Vector3: return xf * p
		var bakislar := [
			["ova", Vector3(tx + 18.0, 1.7, 46.0), Vector3(tx, 9.0, 2.0)],
			["kiyi", Vector3(tx - 12.0, 1.7, 16.0), Vector3(tx, 10.0, 2.0)],
			["sehir", Vector3(tx + 14.0, 1.7, -26.0), Vector3(tx, 10.0, 0.0)],
			["yol", Vector3(tx - 16.0, walk + 1.65, -0.2), Vector3(tx, walk + 1.5, 0.0)],
			["dip", Vector3(tx + 7.0, 1.7, 9.5), Vector3(tx, 13.0, 2.0)],
			["tepe", Vector3(tx - 30.0, 70.0, 40.0), Vector3(tx, 5.0, 0.0)],
			["uzak", Vector3(tx + 60.0, 25.0, 420.0), Vector3(tx, 8.0, 0.0)],
			["uzak2", Vector3(tx + 40.0, 45.0, 300.0), Vector3(tx + 30.0, 8.0, 0.0)],
		]
		var ilk := true
		for b: Array in bakislar:
			var pw: Vector3 = W.call(b[1])
			var hw: Vector3 = W.call(b[2])
			# göz hizası bakışlarda kamera zemine (IstGeo) göre: deniz/kıyıda su üstünde kalır
			if String(b[0]) in ["ova", "kiyi", "sehir", "dip"]:
				pw.y = maxf(IstGeo.h(pw.x, pw.z), 0.0) + 1.7
			cam.global_position = pw
			cam.look_at(hw, Vector3.UP)
			await _bekle(30.0 if ilk else 12.0)
			ilk = false
			cam.look_at(hw, Vector3.UP)
			await _kaydet("d%d_%s" % [di, String(b[0])])
		if sonda:
			cam.global_position = W.call(Vector3(tx, 30.0, 30.0))
			await _bekle(20.0)
			_sonda(h)
		if ton:
			cam.global_position = W.call(Vector3(tx + 10.0, 2.0, 22.0))
			cam.look_at(W.call(Vector3(tx + 4.0, 8.0, 2.0)), Vector3.UP)
			await _bekle(15.0)
			await RenderingServer.frame_post_draw
			_ton_olc(h, tx, xf)
	print(SurKit.ozet())
	print("SURKITKARE BITTI")
	get_tree().quit(0)


## Model kulelerin üçgenleri (dünya): SurKit_ düğümü altındaki MeshInstance3D'ler
func _ucgenler(k: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c in k.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var f := mi.mesh.get_faces()
		var g := mi.global_transform
		for v in f:
			out.append(g * v)
	return out


func _isin(tri: PackedVector3Array, o: Vector3, d: Vector3) -> float:
	var best := INF
	for i in range(0, tri.size() - 2, 3):
		var hp = Geometry3D.ray_intersects_triangle(o, d, tri[i], tri[i + 1], tri[i + 2])
		if hp != null:
			best = minf(best, o.distance_to(hp))
	return best


func _fizik(o: Vector3, d: Vector3, uz: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(o, o + d * uz)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return INF
	return o.distance_to(r["position"])


func _sonda(h: Node3D) -> void:
	var kuleler := h.find_children("SurKit_*", "Node3D", true, false)
	print("SURKITSONDA dilim=%s kule=%d" % [h.name, kuleler.size()])
	for k: Node3D in kuleler:
		var tri := _ucgenler(k)
		if tri.is_empty():
			continue
		var c := k.global_transform.origin
		var ex := k.global_transform.basis.x.normalized()
		var ez := k.global_transform.basis.z.normalized()
		var up := Vector3.UP
		# teras: merkezin çevresinde 5 nokta
		var en_fark := 0.0
		for off: Vector2 in [Vector2.ZERO, Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]:
			var o := c + ex * off.x + ez * off.y + up * 40.0
			var tg := _isin(tri, o, Vector3.DOWN)
			var tf := _fizik(o, Vector3.DOWN, 80.0)
			if tg < INF and tf < INF:
				en_fark = maxf(en_fark, absf(tg - tf))
		# yan yüzler: teras kotunun 3 m altında, dört yönden yatay ışın (gövde yüzü ile çarpışma yüzü)
		var yan_fark := 0.0
		var yt := c.y + 40.0 - _isin(tri, c + up * 40.0, Vector3.DOWN)
		for dv: Vector3 in [ex, -ex, ez, -ez]:
			var o2 := Vector3(c.x, yt - 3.0, c.z) + dv * 25.0
			var tg2 := _isin(tri, o2, -dv)
			var tf2 := _fizik(o2, -dv, 50.0)
			if tg2 < INF and tf2 < INF:
				yan_fark = maxf(yan_fark, absf(tg2 - tf2))
		# taban: modelin en alt noktası ile yuvanın dibi (SurKit tabanı = host y): havada değil
		var alt := INF
		for v in tri:
			alt = minf(alt, v.y)
		var havada := alt - c.y > 0.05
		var ok := en_fark <= 0.05 and yan_fark <= 0.15 and not havada
		print("SURKITSONDA %s kule=%s teras_fark=%.3f yan_fark=%.3f taban=%.3f %s" % ["PASS" if ok else "FAIL", k.name, en_fark, yan_fark, alt - c.y, ""])


## Ton: ekrana izdüşen örnek noktaların (model kule ön yüzü, prosedürel gövde deniz yüzü) çevresindeki 9×9 piksel ortalaması
func _ton_olc(h: Node3D, tx: float, xf: Transform3D) -> void:
	var img := get_viewport().get_texture().get_image()
	# unproject_position görüntü alanı ölçüsünde (proje gerdirme tabanı); kare görüntüsü pencere ölçüsünde
	var oran := Vector2(img.get_width(), img.get_height()) / get_viewport().get_visible_rect().size
	var ort := func(pts: Array) -> Color:
		var acc := Vector3.ZERO
		var n := 0
		for p: Vector3 in pts:
			if cam.is_position_behind(p):
				continue
			var sp := cam.unproject_position(p) * oran
			for dx in range(-4, 5):
				for dy in range(-4, 5):
					var px := int(sp.x) + dx
					var py := int(sp.y) + dy
					if px < 0 or py < 0 or px >= img.get_width() or py >= img.get_height():
						continue
					var c := img.get_pixel(px, py)
					acc += Vector3(c.r, c.g, c.b)
					n += 1
		if n == 0:
			return Color.BLACK
		acc /= float(n)
		return Color(acc.x, acc.y, acc.z)
	var d := IstMarmaraSur.dims(IstSehir.K_SUR)
	var T: float = d["T"]
	var PROJ: float = d["PROJ"]
	var TW: float = d["TW"]
	var kule_pts: Array = []
	var govde_pts: Array = []
	for yy: float in [3.0, 5.0, 7.0, 9.0]:
		for xx: float in [-0.25, 0.0, 0.25]:
			kule_pts.append(xf * Vector3(tx + xx * TW, yy, T * 0.5 + PROJ + 0.05))
			govde_pts.append(xf * Vector3(tx + TW * 0.5 + 4.0 + (xx + 0.25) * 8.0, yy, T * 0.5 + 0.05))
	for k: Node3D in h.find_children("SurKit_*", "Node3D", true, false):
		print("SURKITTON kule_konum yerel=%s beklenen_x=%.2f" % [xf.affine_inverse() * k.global_position, tx])
	var a: Color = ort.call(kule_pts)
	var b: Color = ort.call(govde_pts)
	if shots != "":
		var dbg := img.duplicate() as Image
		for pp: Array in [[kule_pts, Color.RED], [govde_pts, Color.BLUE]]:
			for p: Vector3 in pp[0]:
				if cam.is_position_behind(p):
					continue
				var sp := cam.unproject_position(p) * oran
				for dx in range(-5, 6):
					for dy in [-5, 5]:
						var px := clampi(int(sp.x) + dx, 0, dbg.get_width() - 1)
						var py := clampi(int(sp.y) + dy, 0, dbg.get_height() - 1)
						dbg.set_pixel(px, py, pp[1])
						dbg.set_pixel(clampi(int(sp.x) + dy, 0, dbg.get_width() - 1), clampi(int(sp.y) + dx, 0, dbg.get_height() - 1), pp[1])
		dbg.save_jpg("%s/%ston_%s.jpg" % [shots, onek, "gece" if gece else "gunduz"], 0.9)
	var la := (a.r + a.g + a.b) / 3.0
	var lb := (b.r + b.g + b.b) / 3.0
	var mutlak := maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
	var dr := mutlak / maxf(lb, 1e-3)
	# ölçüt: ΔRGB ≤ %6 (gövdenin parlaklığına göre); gece neredeyse siyah yüzde oran anlamsız: parlaklık < 0,1 ise mutlak ≤ 0,03
	var ok := dr <= 0.06 or (lb < 0.1 and mutlak <= 0.03)
	print("SURKITTON gece=%s kule=%s govde=%s parlaklik_orani=%.3f renk_r=%.3f g=%.3f b=%.3f fark=%.3f mutlak=%.3f %s" % [gece, a.to_html(false), b.to_html(false),
		la / maxf(lb, 1e-3), b.r / maxf(a.r, 1e-3), b.g / maxf(a.g, 1e-3), b.b / maxf(a.b, 1e-3), dr, mutlak, "PASS" if ok else "FAIL"])

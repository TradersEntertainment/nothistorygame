extends "res://tests/_hayvan30/bolum_kare.gd"
## G30b bölüm kareleri: G30'un aracı (bolum_kare) + her yakın hayvan karesinde gövde dokusu ölçüsü (DOKU satırı; aynı
## karede at varsa DOKUORAN) ve isteğe bağlı sınıf süzgeci. Önce|sonra aynı araçla (önce: taban ağacında HAYVAN_TUM=1).
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##     res://tests/_hayvan30b/bolum_kare30b.tscn -- bolum=35o shots=KLASÖR bas=20 [sinif=Ox] [en_cok=3] [onek=sonra_] [uzak=1]
##     [tur=okuz] (yalnız bu türün modelli hayvanları)

const OLCU := preload("res://tests/_hayvan30b/olcu.gd")
var tur_suz := ""
var secim := Vector2.ZERO        # secim=x,y: o pikseldeki ağların listesi (ilk 3/4 karesinden; kim olduğunu bulmak için)


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2 and kv[0] == "tur":
			tur_suz = kv[1]
		if kv.size() == 2 and kv[0] == "secim":
			var f := kv[1].split_floats(",")
			secim = Vector2(f[0], f[1])
	super._ready()


## G30 aracının _tam_boy'u (aynı) + bölüme özel ek kareler
func _tam_boy() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(maxf(bas, 1.0) * 1000.0) or (sinif != "" and _hayvanlar().is_empty() and Time.get_ticks_msec() - t0 < 240000):
		await get_tree().process_frame
	for k in 20:
		await get_tree().process_frame
	var pl: Node3D = ch.get("player")
	# 1. oyuncunun gerçek bakışı (oyunun kamerası)
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	await _kaydet(onek + "oyuncu")
	get_tree().paused = true
	_kam.fov = 60.0
	_kam.make_current()
	var hl := _hayvanlar()
	var ref: Vector3 = pl.global_position if pl else Vector3.ZERO
	hl.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(ref) < b.global_position.distance_to(ref))
	var i := 0
	for h in hl:
		if i >= en_cok:
			break
		if not is_instance_valid(h):
			continue
		var p := (h as Node3D).global_position
		var yan := (h as Node3D).global_basis.x.normalized()
		var on := (h as Node3D).global_basis.z.normalized()
		_kam.global_position = p + yan * 5.0 + Vector3(0, 1.6, 0)
		_kam.look_at(p + Vector3(0, 1.0, 0))
		await _kaydet("%shayvan%d_yan" % [onek, i])
		_kam.global_position = p + (yan + on).normalized() * 4.5 + Vector3(0, 1.6, 0)
		_kam.look_at(p + Vector3(0, 0.9, 0))
		await _kaydet("%shayvan%d_34" % [onek, i])
		if i == 0 and secim != Vector2.ZERO:
			_isin(secim)
		i += 1
	# G30c: bölüm akışı oyuncuyu/hayvanı serbest bırakmış olabilir (24: şehir sahnesi değişiyor)
	if uzak and is_instance_valid(pl):
		var ileri := -(pl.global_basis.z).normalized()
		for d: float in [70.0, 300.0]:
			_kam.global_position = pl.global_position - ileri * d + Vector3(0, 1.6 + d * 0.08, 0)
			_kam.look_at(pl.global_position + Vector3(0, 1.0, 0))
			await _kaydet("%suzak_%d" % [onek, int(d)])
	await _ek_kareler()
	print("HAYVANBOLUMKARE_BITTI n=%d" % hl.size())
	get_tree().quit()



## Pikseldeki ağlar: görünür GeometryInstance3D'lerin dünya kutusunun ekran izdüşümü pikseli kapsıyorsa (uzaklığa göre)
func _sec(px: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	var vs := get_viewport().get_visible_rect().size
	var ts := Vector2(get_viewport().get_texture().get_size())
	var p := px * vs / ts
	var l: Array = []
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var ab := g.global_transform * g.get_aabb()
		if ab.size.length() > 60.0:
			continue
		var r := Rect2()
		var ilk := true
		var arkada := false
		for k in 8:
			var c := ab.get_endpoint(k)
			if cam.is_position_behind(c):
				arkada = true
				break
			var sp := cam.unproject_position(c)
			r = Rect2(sp, Vector2.ZERO) if ilk else r.expand(sp)
			ilk = false
		if arkada or not r.grow(2.0).has_point(p):
			continue
		l.append([cam.global_position.distance_to(ab.get_center()), g])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in l.slice(0, 12):
		var g: GeometryInstance3D = e[1]
		var m = g.get("mesh")
		print("SECIM d=%.1f yol=%s sinif=%s ag=%s kutu=%s meta=%s" % [e[0], g.get_path(), g.get_class(), m.resource_name if m is Resource else "-", g.global_transform * g.get_aabb(), g.get_meta_list()])
		if g is MultiMeshInstance3D:
			var mm := (g as MultiMeshInstance3D).multimesh
			for k in mm.instance_count:
				var xf := g.global_transform * mm.get_instance_transform(k)
				var ia := xf * mm.mesh.get_aabb()
				var r := Rect2()
				var ilk := true
				var ark := false
				for q in 8:
					var c := ia.get_endpoint(q)
					if cam.is_position_behind(c):
						ark = true
						break
					var sp := cam.unproject_position(c)
					r = Rect2(sp, Vector2.ZERO) if ilk else r.expand(sp)
					ilk = false
				if not ark and r.has_point(p):
					print("SECIM_ORNEK mm=%s k=%d/%d ag_kutu=%s yuzey=%d xf=%s parent=%s" % [g.name, k, mm.instance_count, mm.mesh.get_aabb(), mm.mesh.get_surface_count(), xf.origin, g.get_parent().get_path()])


## Pikseldeki ışının çarptığı ağlar (üçgen kesişimi; büyük birleşik ağlar dahil), yakından uzağa
func _isin(px: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	var vs := get_viewport().get_visible_rect().size
	var ts := Vector2(get_viewport().get_texture().get_size())
	var p := px * vs / ts
	var o := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	var l: Array = []
	for n in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var g := n as MeshInstance3D
		if not g.is_visible_in_tree() or g.mesh == null:
			continue
		var ab := g.global_transform * g.get_aabb()
		if not ab.grow(0.5).intersects_ray(o, d):
			continue
		var f := g.mesh.get_faces()
		var inv := g.global_transform.affine_inverse()
		var lo := inv * o
		var ld := (inv.basis * d).normalized()
		var en := INF
		var hp := Vector3.ZERO
		for t in range(0, f.size() - 2, 3):
			var r = Geometry3D.ray_intersects_triangle(lo, ld, f[t], f[t + 1], f[t + 2])
			if r != null:
				var dd := lo.distance_to(r)
				if dd < en:
					en = dd
					hp = r
		if en == INF:
			continue
		hp = g.global_transform * hp
		l.append([o.distance_to(hp), g, hp])
	for n in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
		var mi := n as MultiMeshInstance3D
		if not mi.is_visible_in_tree() or mi.multimesh == null or mi.multimesh.mesh == null:
			continue
		var mm := mi.multimesh
		var f := mm.mesh.get_faces()
		var mab := mm.mesh.get_aabb()
		for k in mm.instance_count:
			var xf := mi.global_transform * mm.get_instance_transform(k)
			if not (xf * mab).grow(0.2).intersects_ray(o, d):
				continue
			var inv := xf.affine_inverse()
			var lo := inv * o
			var ld := (inv.basis * d)
			for t in range(0, f.size() - 2, 3):
				var r = Geometry3D.ray_intersects_triangle(lo, ld, f[t], f[t + 1], f[t + 2])
				if r != null:
					var hp: Vector3 = xf * (r as Vector3)
					l.append([o.distance_to(hp), mi, hp, k])
					break
	# ışın boyunca (20..47 m) 3 m yakınındaki bütün Node3D'ler (ağ düğümü olmayan çiziciler için)
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		var q := n as Node3D
		if not q.is_visible_in_tree() or q is Light3D:
			continue
		var gp := q.global_position
		var tt := (gp - o).dot(d)
		if tt < 20.0 or tt > 47.0:
			continue
		if (o + d * tt).distance_to(gp) < 3.0:
			print("ISINYAKIN t=%.1f sinif=%s yol=%s betik=%s" % [tt, q.get_class(), q.get_path(), q.get_script().resource_path if q.get_script() else "-"])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for e: Array in l.slice(0, 6):
		var g: GeometryInstance3D = e[1]
		var q: Node = g
		var yol := ""
		for k in 6:
			if q == null:
				break
			yol = "%s(%s)/" % [q.name, q.get_script().resource_path.get_file() if q.get_script() else q.get_class()] + yol
			q = q.get_parent()
		var mres = g.get("mesh") if g is MeshInstance3D else (g as MultiMeshInstance3D).multimesh.mesh
		print("ISIN d=%.1f nokta=%s ag=%s ornek=%s yol=%s meta=%s" % [e[0], e[2], mres.resource_name if mres else "-", str(e[3]) if e.size() > 3 else "-", yol, g.get_meta_list()])


## Pikseli boyayan düğüm: bölümün ağacında çocukları tek tek gizleyip pikselin değişip değişmediğine bakar (derinlemesine)
func _gizle_ara(px: Vector2) -> void:
	var ana: Node = ch
	for derin in 8:
		var im0 := get_viewport().get_texture().get_image()
		var c0 := im0.get_pixelv(Vector2i(px))
		var bulunan: Node = null
		for c in ana.get_children():
			if not (c is Node3D) or not (c as Node3D).visible or c is Light3D or c is Camera3D:
				continue
			(c as Node3D).visible = false
			for k in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var c1 := get_viewport().get_texture().get_image().get_pixelv(Vector2i(px))
			(c as Node3D).visible = true
			if absf(c1.r - c0.r) + absf(c1.g - c0.g) + absf(c1.b - c0.b) > 0.08:
				bulunan = c
				break
		for k in 3:
			await get_tree().process_frame
		if bulunan == null:
			print("GIZLEARA son=%s sinif=%s betik=%s" % [ana.get_path(), ana.get_class(), ana.get_script().resource_path if ana.get_script() else "-"])
			return
		print("GIZLEARA derin=%d dugum=%s sinif=%s betik=%s cocuk=%d" % [derin, bulunan.get_path(), bulunan.get_class(),
			bulunan.get_script().resource_path if bulunan.get_script() else "-", bulunan.get_child_count()])
		ana = bulunan


## Bölüme özel ek kareler (hayvan karelerinden sonra, dünya durmuşken): 35o kağnıdaki top ve boyunduruk zinciri,
## yatan kamp öküzleri (gece) için sahibi kareler. HAYVANBOLUMKARE satırıyla aynı (çizim/üçgen).
func _ek_kareler() -> void:
	var lv = ch.get("level") if ch else null
	if bolum == "35o" and lv != null and lv.get("gun") != null:
		var g: Node3D = lv.get("gun")
		var p := g.global_position
		_kam.global_position = p + Vector3(5.5, 2.4, 4.0)
		_kam.look_at(p + Vector3(0, 0.8, 0.5))
		await _kaydet(onek + "kagni_top")
		var w: Array = lv.get("wagons")
		if not w.is_empty():
			var q: Vector3 = (w[0] as Node3D).global_position
			_kam.global_position = q + Vector3(4.2, 1.7, 5.0)
			_kam.look_at(q + Vector3(0, 0.9, 3.2))
			await _kaydet(onek + "kagni_zincir")
		var oks: Array = lv.get("oxen")
		if oks.size() >= 2:
			var a: Vector3 = ((oks[0] as Node3D).global_position + (oks[1] as Node3D).global_position) * 0.5
			_kam.global_position = a + Vector3(3.6, 2.0, 2.4)
			_kam.look_at(a + Vector3(0, 1.3, 0.8))
			await _kaydet(onek + "boyunduruk_yakin")
			_kam.global_position = a + Vector3(4.4, 1.3, -1.0)
			_kam.look_at(a + Vector3(0, 1.0, -0.5))
			await _kaydet(onek + "boyunduruk_yan")


func _hayvanlar() -> Array:
	var out: Array = super._hayvanlar()
	if tur_suz == "":
		return out
	var s: Array = []
	for n: Node3D in out:
		var hm := _hm(n)
		if hm and hm.tur in tur_suz.split(","):
			s.append(n)
	return s


func _hm(n: Node) -> HayvanModel:
	if n is HayvanModel:
		return n
	if n.get_parent() is HayvanModel:
		return n.get_parent()
	for c in n.find_children("*", "HayvanModel", true, false):
		return c
	return null


func _kaydet(ad: String) -> void:
	await super._kaydet(ad)
	# gövde dokusu: karede görünen modelli hayvanlar (kameraya en yakın 3)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var im := get_viewport().get_texture().get_image()
	var hl: Array = []
	for n in get_tree().root.find_children("*", "HayvanModel", true, false):
		var hm := n as HayvanModel
		if not hm.is_visible_in_tree() or cam.is_position_behind(hm.global_position):
			continue
		hl.append(hm)
	hl.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(cam.global_position) < b.global_position.distance_to(cam.global_position))
	var at_s := -1.0
	for hm: HayvanModel in hl.slice(0, 4):
		if hm.tur.begins_with("at") and at_s < 0.0:
			var r0 := OLCU.govde_rect(cam, hm)
			if r0.size.x > 12 and r0.size.y > 8:
				at_s = float(OLCU.doku(im, r0)[0])
	for hm: HayvanModel in hl.slice(0, 4):
		var r := OLCU.govde_rect(cam, hm)
		if r.size.x < 12 or r.size.y < 8:
			continue
		var d: Array = OLCU.doku(im, r)
		print("DOKU kare=%s tur=%s renk=%s sapma=%.4f doygunluk=%.3f parlaklik=%.3f uzak=%.1f" % [ad, hm.tur,
			(hm.renk as Color).to_html(false) if hm.renk is Color else "-", d[0], d[1], d[2], hm.global_position.distance_to(cam.global_position)])
		if at_s > 0.0 and not hm.tur.begins_with("at"):
			print("DOKUORAN kare=%s tur=%s at=%.4f oran=%.2f" % [ad, hm.tur, at_s, float(d[0]) / at_s])

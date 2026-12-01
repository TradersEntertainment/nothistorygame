extends "res://tests/_mekan26/kare.gd"
## G26b kare aracı (G26 kare.gd üstüne): aynı bakış/hedef dili, ek olarak ölçek cetveli olarak bebek (çıplak `Person`, tepe
## ≈ 1,78 m; `--gderi=1` ile model insan) konur. DÜZELTME 32: her bakışın yanında insan.
##   bebek="x,z[,yaw];x2,z2"   dünya x/z; y aşağı ışınla zemin (fizik) bulunur
## Kullanım: xvfb-run … res://tests/_mekan26b/kare.tscn -- bolum=9 shots=KLASÖR bas=25 bakislar="…" bebek="0,-52"
## Satırlar: M26KARE … · M26B_BEBEK konum=… · M26KARE_BITTI

var bebekler := ""
var sis := -1.0        # 0..1: Büro sisinin evresi sabitlenir (mor 0 ↔ camgöbeği 1; DÜZELTME 21 "somon" sınaması)
var bul := ""          # "x,z,r": bu dünya noktasının r m çevresindeki görünür ağların yolu (M26B_BUL; kaynak arama)
var anitlar := ""      # "id:mesafe;id2" → IstSehir öğesinin önünden (yerel +z) göz hizası, 3/4 ve tepeden; yanına bebek


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2 and kv[0] == "bebek":
			bebekler = kv[1]
		elif kv.size() == 2 and kv[0] == "sis":
			sis = float(kv[1])
		elif kv.size() == 2 and kv[0] == "bul":
			bul = kv[1]
		elif kv.size() == 2 and kv[0] == "anit":
			anitlar = kv[1]
	super._ready()
	if anitlar != "":
		bak = "m26"


func _tam_boy() -> void:
	if sis >= 0.0:
		_sis_sabit.call_deferred()
	if anitlar != "":
		await _anit_hazirla()
	if bebekler != "":
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < int(maxf(bas, 1.0) * 1000.0):
			await get_tree().process_frame
		bas = 0.0
		get_tree().paused = true          # otomatik oyun ilerlemesin (bölüm bitip çıkmasın)
		for e in bebekler.split(";", false):
			var v := e.split(",")
			var x := float(v[0])
			var z := float(v[1])
			var y := _zemin(x, z)
			var p := Person.new({"coat": Color("d8d0c0"), "pants": Color("5a5048"), "hat": "none"})
			p.set_meta("no_talk", true)
			get_tree().root.add_child(p)
			p.global_position = Vector3(x, y, z)
			p.rotation.y = deg_to_rad(float(v[2]) if v.size() > 2 else 0.0)
			print("M26B_BEBEK konum=%s" % p.global_position)
		for k in 30:
			await get_tree().process_frame
	if bul != "":
		_bul_yakin()
	await super._tam_boy()


func _bul_yakin() -> void:
	var v := bul.split(",")
	if v.size() == 6:
		# ışın kipi: göz (x,y,z) → hedef (x,y,z); ilk çarpan gövdenin yolu
		var g := Vector3(float(v[0]), float(v[1]), float(v[2]))
		var h := Vector3(float(v[3]), float(v[4]), float(v[5]))
		var vs := get_tree().root.get_world_3d().direct_space_state
		for k in 6:
			var q := PhysicsRayQueryParameters3D.create(g, g + (h - g) * 1.5)
			var hit := vs.intersect_ray(q)
			if hit.is_empty():
				print("M26B_BUL isin bos")
				return
			var cn := hit["collider"] as Node
			print("M26B_BUL isin %s konum=%s" % [cn.get_path(), hit["position"]])
			var up := cn.get_parent()
			if up is MultiMeshInstance3D:
				var mm := (up as MultiMeshInstance3D).multimesh
				print("M26B_BUL  mm adet=%d gorunen=%d ag_kutu=%s ust=%s" % [mm.instance_count, mm.visible_instance_count, mm.mesh.get_aabb(), up.get_parent().get_path()])
				for m in up.get_parent().get_meta_list():
					print("M26B_BUL  meta %s" % m)
			g = (hit["position"] as Vector3) + (h - g).normalized() * 0.05
		return
	var c := Vector2(float(v[0]), float(v[1]))
	var r := float(v[2])
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var noktalar: Array = []
		if gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			var mm := (gi as MultiMeshInstance3D).multimesh
			var nv := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			for i in nv:
				noktalar.append(gi.global_transform * mm.get_instance_transform(i).origin)
		else:
			# birleşmiş (bake) ağlar: dünya kutusu noktayı kapsıyorsa (merkezi uzakta olsa da) yazılır
			var gab := gi.global_transform * gi.get_aabb()
			if gab.size.x < 400.0 and Rect2(gab.position.x - r, gab.position.z - r, gab.size.x + 2.0 * r, gab.size.z + 2.0 * r).has_point(c):
				print("M26B_BUL %s kutu_icinde dunya=%s" % [gi.get_path(), gab])
				continue
			noktalar.append(gi.global_transform * gi.get_aabb().get_center())
		for q: Vector3 in noktalar:
			if Vector2(q.x, q.z).distance_to(c) < r:
				print("M26B_BUL %s konum=%s kutu=%s" % [gi.get_path(), q, gi.get_aabb().size])
				break


func _zemin(x: float, z: float) -> float:
	var w := get_viewport().world_3d
	if w == null:
		return 0.0
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 400.0, z), Vector3(x, -100.0, z))
	var h := w.direct_space_state.intersect_ray(q)
	return float((h.get("position", Vector3.ZERO) as Vector3).y) if not h.is_empty() else 0.0


## Anıt kipi: her anıt için oyuncu önüne ışınlanır, akış (lod 0) yetişsin diye 25 sn beklenir; bakışlar ve bebek eklenir.
func _anit_hazirla() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(maxf(bas, 1.0) * 1000.0):
		await get_tree().process_frame
	bas = 0.0
	var sehir: Node = null
	for n in get_tree().root.find_children("*", "", true, false):
		if n is IstSehir:
			sehir = n
			break
	if sehir == null:
		print("M26B_ANIT sehir_yok")
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	var ek_b: Array = []
	var ek_be: Array = []
	for e in anitlar.split(";", false):
		var p := e.split(":")
		var id := p[0]
		var d := float(p[1]) if p.size() > 1 else 45.0
		var it: Dictionary = {}
		for x: Dictionary in sehir.get("items"):
			if String(x.get("id", "")) == id:
				it = x
				break
		if it.is_empty():
			print("M26B_ANIT yok id=%s" % id)
			continue
		var h := it["holder"] as Node3D
		var o := h.global_position
		var ileri := (h.global_basis * Vector3(0, 0, 1)).normalized()
		ileri.y = 0.0
		ileri = ileri.normalized()
		var yan := ileri.cross(Vector3.UP)
		if pl != null:
			pl.global_position = o + ileri * d + Vector3(0, 2.0, 0)
		get_tree().paused = false
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 25000:
			await get_tree().process_frame
			if pl != null:
				pl.global_position = o + ileri * d + Vector3(0, 2.0, 0)
		get_tree().paused = true
		var g := o + ileri * d
		g.y = _zemin(g.x, g.z) + 1.6
		var g2 := o + (ileri + yan).normalized() * d * 1.1
		g2.y = _zemin(g2.x, g2.z) + 1.6
		var hedef_y := o.y + 8.0
		ek_b.append("%s_goz:%f,%f,%f,%f,%f,%f" % [id, g.x, g.y, g.z, o.x, hedef_y, o.z])
		ek_b.append("%s_uc:%f,%f,%f,%f,%f,%f" % [id, g2.x, g2.y, g2.z, o.x, hedef_y, o.z])
		var gt := o + ileri * d * 0.9 + Vector3(0, d * 0.9, 0)
		ek_b.append("%s_tepe:%f,%f,%f,%f,%f,%f" % [id, gt.x, gt.y, gt.z, o.x, o.y, o.z])
		var b := o + ileri * (d * 0.55) + yan * 1.5
		ek_be.append("%f,%f" % [b.x, b.z])
		print("M26B_ANIT id=%s holder=%s ileri=%s" % [id, o, ileri])
		# yalnız ilk anıt akışla beklenir; ötekiler için de ayrı bekleme (döngü başında)
	hedefler = ";".join(ek_b) + (";" + hedefler if hedefler != "" else "")
	bebekler = ";".join(ek_be) + (";" + bebekler if bebekler != "" else "")


## Büro sisini sabit evrede tutar (dünya durunca _process işlemez; çekimden önce her karede yeniden yazılır)
func _sis_sabit() -> void:
	var env: Environment = null
	while env == null and is_inside_tree():
		for n in get_tree().root.find_children("*", "Node3D", true, false):
			var en = n.get("env_node")
			if en is WorldEnvironment and (en as WorldEnvironment).environment != null:
				env = (en as WorldEnvironment).environment
				break
		if env == null:
			for k in 30:
				await get_tree().process_frame
	print("M26B_SIS evre=%.2f" % sis)
	while is_inside_tree():
		env.fog_light_color = Color("2a2238").lerp(Color("1f3a40"), sis)
		await get_tree().process_frame

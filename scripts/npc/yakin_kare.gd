class_name YakinKare
extends Node
## Sahne içi yakın kare (görsel denetim aracı; yalnız YAKINKARE=<klasör> ortam değişkeniyle). Bir kişi denetlenecek bir
## duruşa girince (ör. gösterilen yaprağı tutarken) bölümün kendi sahnesinde, kendi ışığında kareler alınır: önce oyuncunun
## gerçek karesi, sonra önden 3/4, oyuncunun bakış yönünden ve yandan. Oyuncu kamerası sonra geri gelir. Kişi ve etiket
## başına bir kez. Kareler sahibine gitmeden önce inceleme ajanlarına verilir (0.99.144 kuralı: kareler oyunda görüldüğü
## yerde denetlenir, çimenlik deneme sahnesinde değil).

static var _cekilen := {}

static func iste(kisi: Node3D, etiket: String) -> void:
	if not OS.has_environment("YAKINKARE") or kisi == null or not kisi.is_inside_tree():
		return
	var k := "%d|%s" % [kisi.get_instance_id(), etiket]
	if _cekilen.has(k):
		return
	_cekilen[k] = true
	var n := YakinKare.new()
	kisi.get_tree().root.add_child(n)
	n._cek.call_deferred(kisi, etiket)


func _cek(kisi: Node3D, etiket: String) -> void:
	await get_tree().create_timer(0.35, true, false, true).timeout
	if not is_instance_valid(kisi):
		queue_free()
		return
	var vp := get_viewport()
	var eski := vp.get_camera_3d()
	var sahne := str(get_tree().current_scene.name) if get_tree().current_scene else "sahne"
	var dir := OS.get_environment("YAKINKARE")
	DirAccess.make_dir_recursive_absolute(dir)
	var ad := "%s_%s_%s" % [sahne, str(kisi.get_meta("spk", kisi.name)), etiket]
	# Önce oyuncunun gerçek karesi (hiçbir şey gizlenmeden, kendi kamerası ve ekran yazılarıyla): oyuncu tam olarak bunu görür
	await RenderingServer.frame_post_draw
	var img0 := vp.get_texture().get_image()
	if img0 != null and not img0.is_empty():
		img0.save_png(dir.path_join(ad + "_0oyun.png"))
	# Oyuncunun gölge gövdesi (yalnız gölge için; oyuncu kamerası onu görmez): kamera oyuncunun yanına düşünce düz bir
	# levha gibi görünüyordu (12'de Nihat'ın önünde bej levha)
	var gizli: Array = []
	for g in get_tree().root.find_children("ShadowBody", "Node3D", true, false):
		if (g as Node3D).visible:
			(g as Node3D).visible = false
			gizli.append(g)
	# Oyuncu kamerasına bağlı birinci şahıs eşyaları (gösterilen kâğıt, kol): dünyada kameranın önünde dururlar
	if eski != null:
		for g in eski.get_children():
			if g is Node3D and (g as Node3D).visible:
				(g as Node3D).visible = false
				gizli.append(g)
	# Ekran yazıları (diyalog kutusu eli örtüyordu): yakın karede görünmez, sonra geri gelir
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if (c as CanvasLayer).visible:
			(c as CanvasLayer).visible = false
			gizli.append(c)
	var kam := Camera3D.new()
	kam.fov = 38.0
	kam.near = 0.05
	# Oyuncunun birinci şahıs eşyası (elde tutulan kâğıt, küp) dünyada kameranın önünde durur: o katman görülmez
	kam.cull_mask &= ~(1 << 18)
	get_tree().root.add_child(kam)
	var gb := kisi.global_basis.orthonormalized()
	var ileri := gb.z
	var yan := gb.x
	var hedef := kisi.global_position + Vector3.UP * 1.25
	var acilar := [["on34", ileri * 1.7 + yan * 0.8 + Vector3.UP * 0.3], ["oyuncu", Vector3.INF],
		["yan", yan * 1.6 + ileri * 0.4 + Vector3.UP * 0.2]]
	for i in acilar.size():
		var a: Array = acilar[i]
		if a[1] == Vector3.INF:
			if eski == null:
				continue
			# Oyuncunun bakışı, birinci şahıs eşyası olmadan: oyuncu kamerasının yönünden, kişiye 1,6 m
			var d: Vector3 = (eski.global_position - hedef)
			d.y = 0.0
			kam.look_at_from_position(hedef + d.normalized() * 1.6 + Vector3.UP * 0.3, hedef, Vector3.UP)
		else:
			kam.look_at_from_position(hedef + a[1], hedef, Vector3.UP)
		kam.current = true
		# Player birinci şahıs eşyalarını başka kamera açıkken kendi katmanına 0,25 sn'de bir taşır
		await get_tree().create_timer(0.27, true, false, true).timeout
		for f in 2:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		if img != null and not img.is_empty():
			img.save_png(dir.path_join("%s_%d%s.png" % [ad, i + 1, a[0]]))
	for g in gizli:
		if is_instance_valid(g):
			g.visible = true
	if is_instance_valid(eski):
		eski.current = true
	kam.queue_free()
	queue_free()

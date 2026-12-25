extends Node
## Yol tarifinin kareleri, iki dünyada: 31o'nun caddesi (İstanbul v2), sonra aynı açılışta 9'un ordugâhı (eski dünya).
##   ET=yol_kare SURE=700 bash C:/oyun/arac/kapak.sh 31o --bekle=8 --adet=0 --kodbekle=690 --kod='var n = load("res://tests/_cevre/acik_yol_kare.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)'
## Çıktı: C:/oyun/kare/kapak/yol_*.jpg ve günlükte YOLKARE satırları (yol boyu, çizimin süresi)
const TARIF := preload("res://scripts/acikdunya/yol_tarifi.gd")
const AG := preload("res://scripts/acikdunya/yol_agi.gd")

var ch: Node
var pl: Player
var hud: Hud
var kam: Camera3D
var t: Node


func sn(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func yaz(s: String) -> void:
	print("YOLKARE ", s)


func cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/yol_%s.jpg" % ad, 0.93)
	print("KAPAK yol_%s" % ad)


## Oyuncuyu dünyanın (x, z) noktasına koyar, bakılan noktaya çevirir; zemin akışla gelene kadar tutar
func koy(q: Vector2, bak: Vector2) -> void:
	var alan := MapView.field(get_tree())
	var h := IstGeo.h(q.x, q.y) if MapView.v2 else SiegeField.surf(q.x, q.y)
	pl.frozen = false
	pl.pinned = true
	pl.global_position = alan.to_global(Vector3(q.x, h + 0.3, q.y))
	pl.face(alan.to_global(Vector3(bak.x, h + 1.45, bak.y)))
	await sn(5.0)
	var r := PhysicsRayQueryParameters3D.create(pl.global_position + Vector3(0, 3, 0), pl.global_position - Vector3(0, 12, 0))
	r.exclude = [pl.get_rid()]
	var v := pl.get_world_3d().direct_space_state.intersect_ray(r)
	if v.is_empty():
		yaz("zemin yok %s" % q)
	else:
		pl.global_position = v["position"] + Vector3(0, 0.05, 0)
	pl.pinned = false
	await sn(1.0)


## Yolu bekler; ilk uygun dönemecin sırasını verir (−1 yok)
func donemec(turler: Array) -> int:
	var don: Array = t.get("_don")
	var s := 25.0
	for i in don.size():
		if float(don[i]["s"]) > s and absf(float(don[i]["aci"])) > 45.0 and t.get("_tur")[don[i]["i"]] in turler:
			return i
	return -1


func dunya(ad: String, hedef: Vector2, turler: Array) -> void:
	pl = ch.get("player")
	hud = ch.get("hud")
	var alan := MapView.field(get_tree())
	if alan == null or pl == null:
		yaz("%s: alan yok" % ad)
		return
	pl.frozen = false
	hud.set_fade(0.0)
	hud.clear_card()
	t = TARIF.new()
	ch.add_child(t)
	t.baslat(hud)
	t.taraf("fetih")
	t.yol_hazir.connect(func(b: float, s: float) -> void: yaz("%s yol boy=%d sure=%d" % [ad, b, s]))
	t.saptin.connect(func() -> void: yaz("%s saptin" % ad))
	var y := IstGeo.h(hedef.x, hedef.y) if MapView.v2 else SiegeField.surf(hedef.x, hedef.y)
	t.hedef_ver(alan.to_global(Vector3(hedef.x, y, hedef.y)))
	var bek := 0.0
	while not t.yol_var() and bek < 40.0:
		await sn(0.5)
		bek += 0.5
	yaz("%s bekleme=%.1f dunya=%s oyuncu=%s kalan=%d m" % [ad, bek, t.get("_dunya"), MapView.to_world(alan, pl.global_position).round(), t.kalan_m()])
	if not t.yol_var():
		return
	await sn(1.0)
	await cek(ad + "_1_bas")
	olc(ad)
	var i := donemec(turler)
	yaz("%s donemec=%d / %d" % [ad, i, (t.get("_don") as Array).size()])
	if i >= 0:
		var don: Dictionary = t.get("_don")[i]
		var n: PackedVector2Array = t.yol().duplicate()
		var bs := AG.birikim(n)
		var s: float = don["s"]
		var p: Vector2 = don["p"]
		await koy(AG.boyda(n, bs, s - 15.0), p)
		await sn(2.0)
		var isr: Array = t.get("_isaret")
		var gor: Node3D = null
		for k: Node3D in isr:
			if k.visible:
				gor = k
		yaz("%s isaret=%s yer=%s oyuncu=%s siradaki=%s" % [ad, gor.name if gor else "yok", gor.global_position if gor else Vector3.ZERO, pl.global_position, t.siradaki()])
		if gor:
			pl.face(gor.global_position + Vector3(0, 0.9, 0))
			await sn(0.4)
		await cek(ad + "_2_donemec")
		if gor:
			var g := gor.global_position
			var u := (pl.global_position - g)
			u.y = 0.0
			await dis(ad + "_3_isaret", g + u.normalized() * 2.3 + Vector3(0, 1.25, 0), g + Vector3(0, 0.45, 0), 50.0)
		# dönemecin 5 m önünde, başı ters yanda: ekranın kenarında yön
		await koy(AG.boyda(n, bs, s - 5.0), p - (don["cikis"] as Vector2) * 30.0)
		await sn(1.0)
		yaz("%s yon=%s" % [ad, t.get("_yon_im")])
		await cek(ad + "_4_yon")
	hud.open_world_map()
	await sn(2.0)
	await cek(ad + "_5_harita")
	var w: Variant = hud.get("_world_map")
	if w is WorldMap and is_instance_valid(w):
		(w as WorldMap)._close()
	await sn(0.5)
	t.queue_free()


## Mini harita izinin tek çiziminin süresi (µs)
func olc(ad: String) -> void:
	var m: Control = t.get("_mini")
	var top := [0, 0]
	var f := Callable(t, "_ciz_mini")
	m.draw.disconnect(f)
	var g := func() -> void:
		var a := Time.get_ticks_usec()
		f.call()
		top[0] += Time.get_ticks_usec() - a
		top[1] += 1
	m.draw.connect(g)
	for k in 60:
		m.queue_redraw()
		await get_tree().process_frame
	m.draw.disconnect(g)
	m.draw.connect(f)
	var a := Time.get_ticks_usec()
	for k in 200:
		t.call("_yenile")
	yaz("%s mini cizim ort=%.0f us, kare isi ort=%.1f us" % [ad, float(top[0]) / maxf(top[1], 1), (Time.get_ticks_usec() - a) / 200.0])


func dis(ad: String, c: Vector3, b: Vector3, fov: float) -> void:
	kam.global_position = c
	kam.look_at(b)
	kam.fov = fov
	kam.current = true
	hud.visible = false
	await sn(0.4)
	await cek(ad)
	hud.visible = true
	pl.camera.current = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	kam = Camera3D.new()
	kam.far = 3000.0
	add_child(kam)
	await sn(25.0)                               # ev evresi kurulsun, sokaklar yüklensin
	await dunya("v2", Vector2(-600, -300), [AG.MESE, AG.YOL, AG.SOKAK])
	ch.queue_free()
	await sn(2.0)
	yaz("v2 bitti, 9 aciliyor")
	ch = (load("res://scenes/chapter9.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	await sn(16.0)
	await dunya("eski", Vector2(-694, 250), [AG.ORDUGAH, AG.PATIKA, AG.YOL])
	ch.queue_free()
	await sn(2.0)
	yaz("BITTI, mantik denemesi")
	# Aynı açılışta gerçek oyun sınıflarıyla mantık denemesi (YOLAGI satırları; bitince kendisi kapatır)
	get_tree().root.add_child((load("res://tests/_cevre/acik_yol_agi.tscn") as PackedScene).instantiate())

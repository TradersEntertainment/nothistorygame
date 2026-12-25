extends Node
## Yol tarifinin kareleri, iki dünyada: 31o'nun caddesi (İstanbul v2), sonra aynı açılışta 9'un ordugâhı (eski dünya).
##   ET=yol_kare SURE=700 bash C:/oyun/arac/kapak.sh 31o --bekle=8 --adet=0 --kodbekle=690 --kod='var n = load("res://tests/_cevre/acik_yol_kare.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)'
## Dolu makinede 700 sn ikisine yetmez; yalnız eski dünya: `kapak.sh 9 …` ve kodda `|n.eski = true` (ch'den sonra); meydan dökümü için `|n.dok = true` da
## Çıktı: C:/oyun/kare/kapak/yol_*.jpg ve günlükte YOLKARE satırları (yol boyu, çizimin süresi)
const TARIF := preload("res://scripts/acikdunya/yol_tarifi.gd")
const AG := preload("res://scripts/acikdunya/yol_agi.gd")
const PISIR := preload("res://scripts/acikdunya/yol_pisir.gd")
const KAYNAK := preload("res://scripts/acikdunya/yol_kaynak.gd")
const MINI := "D:/oyun_gecici/mini_yol/veri/"

var ch: Node
var dok := false                # meydanın dolu yerleri yeniden dökülür, ağ bu koşuda onunla pişer (yoksa oyundaki veri)
var eski := false               # açık bölüm zaten 9: v2 yarısı atlanır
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


## Dünyanın (x, z)'si sahnede, görünen zeminin üstünde (ordugâhta CampDay'in arazisi; SiegeField.surf orada bilerek batık)
func yerde(alan: Node3D, q: Vector2) -> Vector3:
	if MapView.v2:
		return alan.to_global(Vector3(q.x, IstGeo.h(q.x, q.y), q.y))
	var g := alan.to_global(Vector3(q.x, 0.0, q.y))
	return Vector3(g.x, CampDay.height(g.x, g.z), g.z)


## Oyuncuyu dünyanın (x, z) noktasına koyar, bakılan noktaya çevirir; zemin akışla gelene kadar tutar
func koy(q: Vector2, bak: Vector2) -> void:
	var alan := MapView.field(get_tree())
	var g := yerde(alan, q)
	pl.frozen = false
	pl.pinned = true
	pl.global_position = g + Vector3(0, 0.3, 0)
	pl.face(yerde(alan, bak) * Vector3(1, 0, 1) + Vector3(0, g.y + 1.45, 0))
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


## Uygun dönemeçlerin sıraları (en çok 5)
func donemecler(turler: Array) -> Array:
	var don: Array = t.get("_don")
	var out: Array = []
	for i in don.size():
		if float(don[i]["s"]) > 25.0 and absf(float(don[i]["aci"])) > 45.0 and t.get("_tur")[don[i]["i"]] in turler:
			out.append(i)
	return out.slice(0, 5)


func bekle_yol() -> float:
	var bek := 0.0
	while bek < 40.0 and (not t.yol_var() or bool(t.get("_kuyruk")) or int(t.get("_is")) >= 0):
		await sn(0.5)
		bek += 0.5
	return bek


func dunya(ad: String, hedef: Vector2, turler: Array, sokak: PackedVector3Array) -> void:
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
	var u0 := Time.get_ticks_usec()
	t.baslat(hud)
	yaz("%s baslat us=%d" % [ad, Time.get_ticks_usec() - u0])
	t.taraf("fetih")
	t.yol_hazir.connect(func(b: float, s: float) -> void: yaz("%s yol boy=%d sure=%d" % [ad, b, s]))
	t.saptin.connect(func() -> void: yaz("%s saptin" % ad))
	if not sokak.is_empty():
		t.yol_ekle(sokak, 6.0)
	var y := IstGeo.h(hedef.x, hedef.y) if MapView.v2 else SiegeField.surf(hedef.x, hedef.y)
	t.hedef_ver(alan.to_global(Vector3(hedef.x, y, hedef.y)))
	var bek: float = await bekle_yol()
	yaz("%s bekleme=%.1f dunya=%s oyuncu=%s kalan=%d m" % [ad, bek, t.get("_dunya"), MapView.to_world(alan, pl.global_position).round(), t.kalan_m()])
	if not t.yol_var():
		return
	await sn(1.0)
	await cek(ad + "_1_bas")
	await ustten(ad + "_0_ustten", alan)
	await olc(ad)
	var don: Array = (t.get("_don") as Array).duplicate(true)
	var n: PackedVector2Array = t.yol().duplicate()
	var bs := AG.birikim(n)
	var l := donemecler(turler)
	yaz("%s donemecler=%s / %d" % [ad, l, don.size()])
	var kac := 0
	for i: int in l:
		var gor := await yaklas(ad, n, bs, don[i], i)
		if gor == null:
			continue
		var g := gor.global_position
		pl.face(g + Vector3(0, 1.0, 0))
		await sn(0.4)
		await cek("%s_2_donemec%d" % [ad, kac])
		var u := pl.global_position - g
		u.y = 0.0
		await dis("%s_3_isaret%d" % [ad, kac], g + u.normalized() * 2.3 + Vector3(0, 1.25, 0), g + Vector3(0, 0.45, 0), 50.0)
		kac += 1
		if kac >= (2 if MapView.v2 else 1):
			break
	# sıradaki dönemecin çıkışı arkada kalsın: ekranın kenarında yön
	var si: Dictionary = t.siradaki()
	if not si.is_empty():
		var dn: Dictionary = (t.get("_don") as Array)[int(t.get("_sira"))]
		var pw := MapView.to_world(alan, pl.global_position)
		var h: Vector2 = (dn["p"] as Vector2) + (dn["cikis"] as Vector2) * 8.0
		var ters := pw + (pw - h).normalized().rotated(0.9) * 10.0
		pl.face(alan.to_global(Vector3(ters.x, alan.to_local(pl.global_position).y + 1.5, ters.y)))
		await sn(0.6)
		yaz("%s yon=%s gorunur=%s siradaki=%s" % [ad, t.get("_yon_im"), (t.get("_yon") as Control).visible, si])
		await cek(ad + "_4_yon")
	# En dik çıkışın dönemeci: 36 m geriden, aşağıdan bakınca işareti duruyor mu
	var dik := -1
	var cik := 0.0
	for i in don.size():
		if float(don[i]["s"]) > 45.0:
			var fark: float = _yuks(don[i]["p"]) - _yuks(AG.boyda(n, bs, float(don[i]["s"]) - 36.0))
			if fark > cik:
				cik = fark
				dik = i
	if dik >= 0:
		yaz("%s en dik cikis: donemec %d, 36 m'de %.1f m" % [ad, dik, cik])
		var gor := await yaklas(ad, n, bs, don[dik], dik, 36.0)
		if gor:
			pl.face(gor.global_position + Vector3(0, 0.6, 0))
			await sn(0.4)
			await cek(ad + "_7_yokus")
		# Geçince arkada kalan işaret kalkar
		await koy(AG.boyda(n, bs, minf(float(don[dik]["s"]) + 16.0, bs[bs.size() - 1] - 8.0)), AG.boyda(n, bs, minf(float(don[dik]["s"]) + 30.0, bs[bs.size() - 1])))
		await bekle_yol()
		await sn(0.5)
		yaz("%s donemec gecildi: isaret=%s" % [ad, _gorunen()])
	# Yolun %88'i: iz oyuncunun okundan başlayıp varışa kadar iniyor mu
	await koy(AG.boyda(n, bs, bs[bs.size() - 1] * 0.88), AG.boyda(n, bs, bs[bs.size() - 1] * 0.88 + 15.0))
	await bekle_yol()
	await sn(0.6)
	yaz("%s sona yakin kalan=%d" % [ad, t.kalan_m()])
	await cek(ad + "_8_son")
	hud.open_world_map()
	await sn(2.0)
	await cek(ad + "_5_harita")
	var w: Variant = hud.get("_world_map")
	if w is WorldMap and is_instance_valid(w):
		(w as WorldMap)._close()
	await sn(0.8)
	# Harita açılıp kapandıktan sonra tarif durdurulur: mini haritada iz kalmaz
	t.dur()
	await sn(0.5)
	yaz("%s dur() sonrasi yol_var=%s isaret=%s" % [ad, t.yol_var(), _gorunen()])
	await cek(ad + "_9_dur")
	t.queue_free()


func _gorunen() -> Node3D:
	for k: Node3D in t.get("_isaret"):
		if k.visible:
			return k
	return null


func _yuks(q: Vector2) -> float:
	return yerde(MapView.field(get_tree()), q).y


## Dönemece yürüyerek yaklaşır gibi: önce 8 m geride durur (zemin yüklensin), sonra kala m'ye gelir. Görünen işaret ya da null
func yaklas(ad: String, n: PackedVector2Array, bs: PackedFloat32Array, d: Dictionary, i: int, kala := 13.0) -> Node3D:
	var s: float = d["s"]
	await koy(AG.boyda(n, bs, s - kala - 8.0), d["p"])
	await bekle_yol()
	await sn(0.5)
	var q := yerde(MapView.field(get_tree()), AG.boyda(n, bs, s - kala))
	pl.global_position = q + Vector3(0, 0.4, 0)
	await sn(1.0)
	var gor := _gorunen()
	yaz("%s %d isaret=%s yer=%s oyuncu=%s siradaki=%s" % [ad, i, gor.name if gor else "yok", gor.global_position if gor else Vector3.ZERO, pl.global_position, t.siradaki()])
	return gor


## Yolun ilk 120 m'si tepeden, kırmızı şeritle (yalnız denemede): evin, tezgâhın içinden geçiyor mu
func ustten(ad: String, alan: Node3D) -> void:
	var n: PackedVector2Array = t.yol()
	var bs := AG.birikim(n)
	var im := ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 0.1, 0.1)
	m.no_depth_test = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, m)
	var y := alan.to_local(pl.global_position).y + 0.4
	var s := 0.0
	var son := minf(120.0, bs[bs.size() - 1] - 2.0)
	while s < son:
		var a := AG.boyda(n, bs, s)
		var b := AG.boyda(n, bs, s + 1.0)
		var yan := (b - a).normalized().orthogonal() * 0.35
		im.surface_add_vertex(alan.to_global(Vector3(a.x + yan.x, y, a.y + yan.y)))
		im.surface_add_vertex(alan.to_global(Vector3(a.x - yan.x, y, a.y - yan.y)))
		s += 1.0
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	add_child(mi)
	var o := AG.boyda(n, bs, 45.0)
	var c := alan.to_global(Vector3(o.x, y + 75.0, o.y))
	await dis(ad, c, c - Vector3(0.0, 75.0, 0.0), 62.0)
	mi.queue_free()


## Mini haritadaki izin tek çiziminin ve her karede yapılan işin süresi (µs)
func olc(ad: String) -> void:
	var m: CanvasItem = t.get("_iz")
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
		t.set("_mini_im", Vector4.INF)
		t.call("_yenile")
	yaz("%s mini cizim (1,5 m'de bir) ort=%.0f us, her kare ort=%.1f us" % [ad, float(top[0]) / maxf(top[1], 1), (Time.get_ticks_usec() - a) / 200.0])


## Ordugâh meydanının dolu yerleri (1 m), oyunun çarpışmasından; ağ bununla yeniden pişirilip bu koşuda kullanılır
func meydan() -> void:
	var alan := MapView.field(get_tree())
	var my := {"x0": -60.0, "z0": 348.0, "n": 180}
	var dolu := PackedByteArray()
	dolu.resize(180 * 180)
	var uzay := (ch.get("player") as Player).get_world_3d().direct_space_state
	var bi := SphereShape3D.new()
	bi.radius = 0.55
	var pr := PhysicsShapeQueryParameters3D.new()
	pr.shape = bi
	pr.exclude = [(ch.get("player") as Player).get_rid()]
	var say := 0
	for j in 180:
		for i in 180:
			var x: float = my["x0"] + i + 0.5
			var z: float = my["z0"] + j + 0.5
			pr.transform = Transform3D(Basis(), yerde(alan, Vector2(x, z)) + Vector3(0, 0.95, 0))
			for k: Dictionary in uzay.intersect_shape(pr, 4):
				var c: Node = k["collider"]
				if c is StaticBody3D and not _kisi_mi(c):
					dolu[j * 180 + i] = 1
					say += 1
					break
		if j % 30 == 0:
			await get_tree().process_frame
	my["dolu"] = dolu
	FileAccess.open(MINI + "meydan.bin", FileAccess.WRITE).store_var(my)
	yaz("meydan dolu=%d / %d" % [say, 180 * 180])
	var fa := FileAccess.open_compressed(MINI + "ham.bin", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var ham: Dictionary = fa.get_var(false)
	ham["eski"]["meydan"] = my
	var t0 := Time.get_ticks_msec()
	var a := AG.new()
	a.kur(PISIR.eski(ham))
	KAYNAK._ag["eski"] = a
	yaz("yeniden pisti ms=%d dugum=%d" % [Time.get_ticks_msec() - t0, a.p.size()])


func _kisi_mi(n: Node) -> bool:
	while n != null:
		if n is Person or n is Soldier or n is CharacterBody3D:
			return true
		n = n.get_parent()
	return false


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
	if not eski:
		await dunya("v2", Vector2(-600, -300), [AG.MESE, AG.YOL, AG.SOKAK], PackedVector3Array([Vector3(0, 0, -5), Vector3(0, 0, -50), Vector3(0, 0, -96)]))
		ch.queue_free()
		await sn(2.0)
		yaz("v2 bitti, 9 aciliyor")
		ch = (load("res://scenes/chapter9.tscn") as PackedScene).instantiate()
		get_tree().root.add_child(ch)
		await sn(16.0)
	if dok:
		await meydan()
	await dunya("eski", Vector2(-694, 250), [AG.ORDUGAH, AG.PATIKA, AG.YOL], PackedVector3Array())
	ch.queue_free()
	await sn(2.0)
	yaz("BITTI, mantik denemesi")
	# Aynı açılışta gerçek oyun sınıflarıyla mantık denemesi (YOLAGI satırları; bitince kendisi kapatır)
	get_tree().root.add_child((load("res://tests/_cevre/acik_yol_agi.tscn") as PackedScene).instantiate())

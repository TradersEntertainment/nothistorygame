extends Node3D
## Büro kapısı ve kişi değişiminin görüntüsüz mantık denemesi: bash arac/bassiz.sh res://tests/_cevre/acik_kapi.tscn
## Düz, eğimli ve basamaklı zeminde oturma; yaklaşınca açılma, kilit, arkadan geçilmezlik, yürüyerek girme, hedefe geçiş.
const KAPI := preload("res://scripts/acikdunya/buro_kapisi.gd")
const KISI := preload("res://scripts/acikdunya/kahraman_degis.gd")
const IC := "res://tests/_cevre/acik_gecis_ic.tscn"
var pl: Player
var hud: Hud
var iyi := 0
var kotu := 0


func bak(ad: String, k: bool, ek := "") -> void:
	if k:
		iyi += 1
	else:
		kotu += 1
	print("KAPIDENE %s %s %s" % ["TAMAM" if k else "KALDI", ad, ek])


func zemin(p: Vector3, b: Vector3, egim := 0.0) -> void:
	var g := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = b
	c.shape = s
	g.add_child(c)
	g.position = p
	g.rotation.x = deg_to_rad(egim)
	add_child(g)


func kos(sn: float, yon: Vector3) -> void:
	pl.face(pl.global_position + yon * 10.0 + Vector3(0, 1.6, 0))
	Input.action_press("move_forward")
	var t := 0.0
	while t < sn:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		pl.frozen = false
	Input.action_release("move_forward")
	await get_tree().physics_frame


func _ready() -> void:
	zemin(Vector3(0, -0.5, 0), Vector3(60, 1, 60))
	zemin(Vector3(100, -0.5, 0), Vector3(40, 1, 40), 6.0)
	hud = Hud.new()
	add_child(hud)
	pl = Player.new()
	add_child(pl)
	hud.set_fade(0.0)
	pl.global_position = Vector3(0, 0.05, 12)
	await get_tree().create_timer(0.3).timeout
	# 1: oturma
	var a := KAPI.kur(self, Transform3D(Basis.IDENTITY, Vector3(100, 0.7, 0)), "")
	for i in 6:
		await get_tree().physics_frame
	var kose := 0.0
	for x: float in [-0.78, 0.78]:
		for z: float in [-0.3, 0.3]:
			kose = maxf(kose, a.zemin(x, z))
	bak("egimde oturdu", absf(kose) < 0.02, "en_yuksek_kose=%.3f y=%.2f" % [kose, a.global_position.y])
	a.queue_free()
	var tp := KAPI.kur(self, Transform3D(Basis.IDENTITY, Vector3(-15, 0, 0)), "", {"toprak": Color("6b5a3c")})
	for i in 6:
		await get_tree().physics_frame
	var isik := tp.find_children("KapiIsigi*", "MeshInstance3D", true, false)
	var tepe := 0.0
	for v: Vector3 in ((isik[0] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array) if not isik.is_empty() else PackedVector3Array():
		tepe = maxf(tepe, v.y)
	bak("toprakli kapi: isik topragin ustunde", tp._yer_m.size() == 2 and tepe > 0.05 and tepe < 0.35, "levha=%d tepe=%.3f" % [tp._yer_m.size(), tepe])
	tp.queue_free()
	# 2: açılma ve kilit
	var say := [0, 0, 0]
	var k := KAPI.kur(self, Transform3D(Basis.IDENTITY, Vector3.ZERO), "", {"degistir": func() -> void: say[0] += 1})
	k.girdi.connect(func(_y: Node) -> void: say[1] += 1)
	k.kapali_denendi.connect(func() -> void: say[2] += 1)
	k.acik = false
	await get_tree().create_timer(0.6).timeout
	bak("uzakta kapali", k.oran < 0.01)
	pl.global_position = Vector3(0, 0.05, 3)
	await kos(1.6, Vector3(0, 0, -1))
	bak("kilitliyken acilmadi", k.oran < 0.01 and say[1] == 0 and say[2] == 1, "oran=%.2f denendi=%d" % [k.oran, say[2]])
	bak("kapali kanat durdurdu", pl.global_position.z > 0.15, "z=%.2f" % pl.global_position.z)
	# 3: arkadan
	pl.global_position = Vector3(0, 0.05, -3)
	k.acik = true
	await get_tree().create_timer(1.2).timeout
	bak("arkadayken acilmadi", k.oran < 0.05, "oran=%.2f" % k.oran)
	k.ac()
	await kos(1.6, Vector3(0, 0, 1))
	bak("arkadan gecilmedi", pl.global_position.z < -0.2 and say[1] == 0, "z=%.2f" % pl.global_position.z)
	# 4: önden yürüyerek
	pl.global_position = Vector3(0.1, 0.05, 6.5)
	await get_tree().create_timer(1.3).timeout
	bak("uzaklasinca kapandi", k.oran < 0.05, "oran=%.2f" % k.oran)
	await kos(3.2, Vector3(0, 0, -1))
	bak("yuruyerek girildi, bir kez", say[0] == 1 and say[1] == 1, "degistir=%d girdi=%d z=%.2f" % [say[0], say[1], pl.global_position.z])
	k.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	bak("kabin de kalkti", get_tree().root.get_node_or_null("BuroKabin") == null)
	# 5: kişi değişimi, sahne aynı
	pl.global_position = Vector3(5, 0.05, 5)
	pl.frozen = false
	KISI.gec("", {"degistir": func() -> void: say[2] += 10})
	await get_tree().create_timer(0.3).timeout
	bak("kisi degisti", say[2] == 11 and KISI.suren() == null and pl.camera.current)
	# 6: yol kısaltması ve gerçek sahne değişimi (son iş)
	bak("bolum kimligi", KAPI.tam_yol("20o") == "res://scenes/chapter20o.tscn" and KAPI.tam_yol(IC) == IC)
	print("KAPIDENE SONUC iyi=%d kotu=%d" % [iyi, kotu])
	get_tree().root.add_child.call_deferred(Son.new())
	await get_tree().process_frame
	KISI.gec(IC)


class Son extends Node:
	func _ready() -> void:
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 20000:
			await get_tree().process_frame
			var s := get_tree().current_scene
			if s != null and s.scene_file_path.ends_with("acik_gecis_ic.tscn"):
				print("KAPIDENE TAMAM hedef sahne acildi")
				get_tree().quit()
				return
		print("KAPIDENE KALDI hedef sahne acilmadi")
		get_tree().quit(1)

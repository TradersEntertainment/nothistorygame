extends Node
## WorldWalk suyunda yüzme, oyuncunun gözünden: kapak.sh <bölüm> --kod="load(\"res://tests/_cevre/su_dunya.gd\").new().kos(ch, pl)"
## Kıyıda kara ile suyun birleştiği yeri dünyanın kendi kuralından bulur, W basılı suya yürütür, kareler alır.
const DIZIN := "C:/oyun/kare/ajan/yuzme/dunya"

var _ch: Node

func kos(ch: Node, pl: Player) -> void:
	_ch = ch
	ch.get_tree().root.add_child(self)
	DirAccess.make_dir_recursive_absolute(DIZIN)
	var ww: Node = get_tree().get_first_node_in_group("world_walk")
	while ww and not ww.get("done"):
		await get_tree().process_frame
	var w: Node3D = ww.get("world")
	var sy: float = ww.get("_sea_y")
	var uz := pl.get_world_3d().direct_space_state
	var ters := w.global_transform.affine_inverse()
	var bas := Vector3.INF
	var yon := Vector3.ZERO
	var o := pl.global_position
	var say := {"sinir": 0, "alanda": 0, "bos": 0, "yuksek": 0, "dik": 0}
	for r in range(10, 900, 4):
		for k in 48:
			var y := Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 48.0)
			var a := o + y * r
			var b := a + y * 6.0
			var wa := ters * a
			var wb := ters * b
			if World1453.is_water(wa.x, wa.z) or not World1453.is_water(wb.x, wb.z):
				continue
			say["sinir"] += 1
			if ww.call("_in_keep", wb):
				say["alanda"] += 1
				continue
			var h := uz.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(a.x, sy + 30.0, a.z), Vector3(a.x, sy - 1.0, a.z)))
			if h.is_empty():
				say["bos"] += 1
				continue
			if (h["position"] as Vector3).y > sy + 2.4:
				say["yuksek"] += 1
				continue
			if (h["normal"] as Vector3).y < 0.7:
				say["dik"] += 1
				continue
			bas = h["position"]
			yon = y
			break
		if bas != Vector3.INF:
			break
	print("SU_DUNYA kiyi=%s yon=%s deniz=%.2f oyuncu=%s elenen=%s" % [bas, yon, sy, o, say])
	if bas == Vector3.INF:
		_bolum2()
		return
	pl.frozen = false
	pl.velocity = Vector3.ZERO
	pl.global_position = bas + Vector3(0, 0.15, 0)
	pl.face(bas + yon * 20.0 + Vector3(0, 1.0, 0))
	await _kare("00_kiyi", 1.0)
	Input.action_press("move_forward")
	var su: Node = null
	for i in 40:
		await get_tree().create_timer(0.25, false).timeout
		su = ww.get("_su")
		if su and su.get("yuzuyor"):
			break
	print("SU_DUNYA yuzuyor=%s yer=%s" % [su != null and su.get("yuzuyor"), pl.global_position])
	await _kare("01_girdi", 0.1)
	await _kare("02_yuzuyor", 1.6)
	Input.action_press("dive")
	await get_tree().process_frame
	await get_tree().physics_frame
	Input.action_release("dive")
	await _kare("03_dalis", 0.8)
	await _kare("04_ciktis", 2.0)
	Input.action_release("move_forward")
	pl.face(bas + Vector3(0, 1.0, 0))
	await _kare("05_kiyiya", 0.6)
	Input.action_press("move_forward")
	for i in 80:
		await get_tree().create_timer(0.25, false).timeout
		pl.face(Vector3(bas.x, pl.camera.global_position.y, bas.z))
		if not su.get("yuzuyor") and not su.get("_cikiyor"):
			break
	Input.action_release("move_forward")
	print("SU_DUNYA cikti=%s yer=%s serbest=%s" % [not su.get("yuzuyor"), pl.global_position, not pl.frozen and not pl.floating and pl.gravity_on])
	await _kare("06_cikti", 0.8)
	_bolum2()


## Aynı koşuda Bölüm 2'nin kareleri (ayrı bilet almasın): chapter2.gd _run_shots, bitince kapanır
func _bolum2() -> void:
	GameState.shots_dir = "C:/oyun/kare/ajan/yuzme/b2"
	if is_instance_valid(_ch):      # eski bölüm kalırsa iki dünya üst üste biner
		_ch.queue_free()
		await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/chapter2.tscn")


func _kare(ad: String, sn: float) -> void:
	await get_tree().create_timer(sn, false).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(DIZIN.path_join(ad + ".jpg"), 0.9)
	print("SU_DUNYA kare %s" % ad)

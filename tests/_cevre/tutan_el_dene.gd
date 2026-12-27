extends Node3D
## Tutan el gecikmesiz mi (Player.tutan_el): iki el, hızla oynayan ve dönen bir çubuğu tutar; yumruğun çubuktaki yeri ölçülür.
## Sonra tutuş 30 cm öteye atlar: el tek karede ışınlanmadan gitmeli. Başsız: bassiz.sh res://tests/_cevre/tutan_el_dene.tscn
const SOL := Vector3(-0.1, 0.12, 0)
const SAG := Vector3(0.1, -0.12, 0)
var pl: Player
var cubuk: Node3D
var _hata := 0


func _de(ad: String, tamam: bool, olcu: String) -> void:
	print("TUTANEL %s %s %s" % [ad, olcu, "tamam" if tamam else "FAIL"])
	if not tamam:
		_hata += 1


func _yol(t: float) -> Transform3D:
	var c := pl.camera.global_transform
	return Transform3D(c.basis * Basis(Vector3(0, 0, 1), 0.5 * sin(t * 3.0)), c * Vector3(0.10 * sin(t * 4.0), -0.17 + 0.05 * sin(t * 5.0), -0.55 + 0.05 * cos(t * 3.0)))


func _fark(nokta: Vector3, sol: bool) -> float:
	return pl.yumruk_yeri(sol).distance_to(cubuk.global_transform * nokta)


func _ready() -> void:
	Props.solid(self, Vector3(20, 0.2, 20), Vector3(0, -0.1, 0), Color.GRAY)
	pl = Player.new()
	add_child(pl)
	cubuk = Node3D.new()
	add_child(cubuk)
	pl.gravity_on = false
	pl.frozen = true
	await get_tree().create_timer(0.5).timeout
	cubuk.global_transform = _yol(0.0)
	pl.hold_both(SOL, SAG, cubuk, Vector3.UP, Vector3.UP, 0.02)
	var t := 0.0
	var en := 0.0
	var top := 0.0
	var n := 0
	var hiz := 0.0
	var son := Vector3.INF
	while t < 4.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		pl.rotation.y += dt * 0.9 * sin(t * 2.0)      # bakış da döner
		cubuk.global_transform = _yol(t)
		await get_tree().process_frame
		t += get_process_delta_time()
		# bu noktada geçen karenin sonu: çubuk o karede durduğu yerde, el de onda olmalı
		if t > 1.0:
			var f := maxf(_fark(SOL, true), _fark(SAG, false))
			en = maxf(en, f)
			top += f
			n += 1
		var y := pl.camera.to_local(cubuk.global_position)
		if son != Vector3.INF:
			hiz = maxf(hiz, y.distance_to(son) / maxf(dt, 0.001))
		son = y
	_de("oynayan cubuk", en < 0.004, "en=%.1f mm ort=%.1f mm hiz=%.2f m/sn" % [en * 1000.0, top / maxi(n, 1) * 1000.0, hiz])
	# kameranın yerelinde verilen tutuş (iki_tut): verildiği an el orada
	en = 0.0
	t = 0.0
	while t < 2.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var l := Vector3(-0.12 + 0.05 * sin(t * 6.0), -0.2 + 0.06 * cos(t * 5.0), -0.55)
		var r := Vector3(0.12 + 0.05 * sin(t * 6.0), -0.2 + 0.06 * sin(t * 5.0), -0.55)
		pl.iki_tut(l, Vector3.UP, r, Vector3.UP, 0.02)
		if t > 0.8:
			en = maxf(en, maxf(pl.camera.to_local(pl.yumruk_yeri(true)).distance_to(l), pl.camera.to_local(pl.yumruk_yeri(false)).distance_to(r)))
	_de("yerel tutus", en < 0.004, "en=%.1f mm" % (en * 1000.0))
	# yeni tutuş 30 cm ötede
	var once := pl.free_hand.position
	pl.iki_tut(Vector3(-0.12, 0.0, -0.55), Vector3.UP, Vector3(0.12, -0.2, -0.55), Vector3.UP, 0.02)
	pl.iki_tut(Vector3(-0.12, -0.3, -0.55), Vector3.UP, Vector3(0.12, -0.2, -0.55), Vector3.UP, 0.02)
	_de("yeni tutus isinlanmaz", pl.free_hand.position.distance_to(once) < 0.12, "ilk kare %.0f mm" % (pl.free_hand.position.distance_to(once) * 1000.0))
	await get_tree().create_timer(0.7).timeout
	_de("yeni tutusa varir", pl.camera.to_local(pl.yumruk_yeri(true)).distance_to(Vector3(-0.12, -0.3, -0.55)) < 0.01, "%.1f mm" % (pl.camera.to_local(pl.yumruk_yeri(true)).distance_to(Vector3(-0.12, -0.3, -0.55)) * 1000.0))
	pl.release_both()
	await get_tree().create_timer(0.6).timeout
	_de("birakinca iner", not pl.free_hand.visible or pl.free_hand.position.y < -0.4, "y=%.2f" % pl.free_hand.position.y)
	print("TUTANEL AUTOTEST ", "PASS" if _hata == 0 else "FAIL")
	get_tree().quit()

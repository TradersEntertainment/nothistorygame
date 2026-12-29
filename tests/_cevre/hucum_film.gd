extends Node
## HÜCUM ANININ FİLMİ (level/hucum_ani.gd): bölümü oyuncunun gözünden, gerçek yürüyüşle çeker; her kareye müziğin yerini, evreyi, kopan dalgayı yazar.
##   kapak.sh 30o --bekle=1 --kodbekle=9999 '--kod=load("res://tests/_cevre/hucum_film.gd").new().basla(ch, pl, {"onek": "C:/oyun/kare/savas30/K4/x", "adim": [...]})'
## adim: sırayla yapılacaklar, her biri [ne, …]:
##   ["bekle", sn] · ["olunca", "ch.phase == \"gir\"", en çok sn] · ["yap", "söz"] · ["yuru", yer(söz), yakınlık, en çok sn, bakış(söz, istenirse)] · ["bak", yer(söz)]
##   ["cek", ad, adet, ara sn, ("yuru": yer) , (bak: yer)] : çekerken yürür · ["bas", eylem, sn] · ["kos", evet]: koşma tuşu basılı yürür
## Her kareye o an oyuncunun gerçekten gördüğü (kadrajda, önü kapalı değil) kalabalık yazılır: koşan, duran, çömelen, 15 m içindeki, en yakın koşan,
## ve ayağı bastığı yerden 30 cm'den çok ayrı olanlar ("havada")
## Sözler Expression'dır: ch, pl, k (kamera) bilinir.
var _ch: Node
var _pl: Node3D
var _o := {}
var _hedef: Variant = null
var _bakis: Variant = null
var _yakin := 1.0
var _t0 := 0
var _top := PackedFloat32Array([0, 0, 0, 0, 0, 0])      # bakış, koşan, duran, çömelen, yakın, havada


func basla(ch: Node, pl: Node3D, o := {}) -> void:
	_ch = ch
	_pl = pl
	_o = o
	process_mode = Node.PROCESS_MODE_ALWAYS
	ch.get_tree().root.add_child(self)
	_t0 = Time.get_ticks_msec()
	# Bölüm bu araçta deneme sahnesinin altında açılır: müzik seçimi (Osmanlı mı, sur içi mi) sahnenin yolundan okunur, gerçek yolu verilir
	if ch.scene_file_path != "" and Audio._scene_path != ch.scene_file_path:
		Audio._scene_path = ch.scene_file_path
		if Audio._int_base == "walls_night":
			Audio.intensity(Audio.intensity_level(), "walls_night")
	if ch.get("hud") != null:
		ch.hud.menu_kapali = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for a: Array in o["adim"]:
		await _adim(a)
	print("FILM bitti")
	get_tree().quit()


func soyle(soz: String) -> Variant:
	var e := Expression.new()
	if e.parse(soz, ["ch", "pl", "k"]) != OK:
		print("FILM soz: ", soz, " ", e.get_error_text())
		return null
	return e.execute([_ch, _pl, get_viewport().get_camera_3d()], self)


func _adim(a: Array) -> void:
	match str(a[0]):
		"bekle":
			await get_tree().create_timer(float(a[1])).timeout
		"olunca":
			var t := 0.0
			while not bool(soyle(a[1])) and t < float(a[2]):
				await get_tree().process_frame
				t += get_process_delta_time()
			print("FILM %.1f olunca %s: %s (%.1f sn)" % [_sn(), a[1], soyle(a[1]), t])
		"yap":
			var r: Variant = soyle(a[1])
			print("FILM %.1f yap %s -> %s" % [_sn(), a[1], r])
		"bak":
			_bakis = soyle(a[1]) if a[1] != "" else null
		"kos":
			if bool(a[1]):
				Input.action_press("sprint")
			else:
				Input.action_release("sprint")
		"bas":
			Input.action_press(a[1])
			await get_tree().create_timer(float(a[2])).timeout
			Input.action_release(a[1])
		"yuru":
			_hedef = soyle(a[1])
			_yakin = float(a[2])
			_bakis = soyle(a[4]) if a.size() > 4 else null
			var t := 0.0
			while _hedef != null and t < float(a[3]):
				await get_tree().process_frame
				t += get_process_delta_time()
			_hedef = null
			print("FILM %.1f yürüdü: %s" % [_sn(), _pl.global_position])
		"cek":
			_hedef = soyle(a[4]) if a.size() > 4 and str(a[4]) != "" else null
			_yakin = 1.0
			_bakis = soyle(a[5]) if a.size() > 5 and str(a[5]) != "" else null
			_top.fill(0.0)
			for i in int(a[2]):
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s_%s_%02d.jpg" % [_o["onek"], a[1], i], 0.88)
				_yaz(a[1], i)
				await get_tree().create_timer(float(a[3])).timeout
			var n := maxf(_top[0], 1.0)
			print("FILM %.1f ORTALAMA %s: kare %d, görünen %.1f (koşan %.1f, duran %.1f, çömelen %.1f), 15 m içinde %.1f, havada toplam %d" % [_sn(), a[1], int(_top[0]),
				(_top[1] + _top[2] + _top[3]) / n, _top[1] / n, _top[2] / n, _top[3] / n, _top[4] / n, int(_top[5])])


func _sn() -> float:
	return (Time.get_ticks_msec() - _t0) / 1000.0


func _yaz(ad: String, i: int) -> void:
	var m: Array = Audio.muzik_yeri()
	var h: Variant = _ch.get("hucum")
	print("FILM %.2f KARE %s_%02d müzik %s %.2f sn düzey %d evre %s oyuncu %s faz %s" % [_sn(), ad, i, m[0], m[1], Audio.intensity_level(),
		h.durum() if h != null and is_instance_valid(h) and h.has_method("durum") else "-", _pl.global_position.snapped(Vector3.ONE * 0.1), _ch.get("phase")])
	print("FILM      GÖRÜNEN %s_%02d %s" % [ad, i, _gor()])


const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")


func _gor() -> String:
	var kam := get_viewport().get_camera_3d()
	var g := kam.global_position
	var uzay := _pl.get_world_3d().direct_space_state
	var s := [0, 0, 0]
	var yakin := 0
	var hav := ""
	var hn := 0
	var en := INF
	for a: Node in get_tree().root.find_children("*", "Node3D", true, false):
		if a.get_script() != KosuAgi or not (a as Node3D).is_visible_in_tree():
			continue
		for i in a.sayi():
			var k = a._kisi[i]
			if k.gizli or k.taze or a.dususuyor(i):
				continue
			var p: Vector3 = a.yer(i)
			var u := p.distance_to(g)
			if u > 90.0 or not kam.is_position_in_frustum(p + Vector3(0, 1.3, 0)):
				continue
			var q := PhysicsRayQueryParameters3D.create(g, p + Vector3(0, 1.4, 0), 1)
			q.exclude = [_pl.get_rid()] if _pl is CollisionObject3D else []
			if not uzay.intersect_ray(q).is_empty():
				continue
			var t := 0 if k.hal in [KosuAgi.KOS, KosuAgi.HUCUM, KosuAgi.KAC, KosuAgi.BAK, KosuAgi.SENDELE] else (2 if k.hal == KosuAgi.COMEL else 1)
			s[t] += 1
			yakin += 1 if u < 15.0 else 0
			if t == 0:
				en = minf(en, u)
			if u < 45.0 and k.ek <= 0.01:
				var y := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.9, 0), p + Vector3(0, -8, 0), 1))
				if not y.is_empty() and absf(p.y - (y["position"] as Vector3).y) > 0.3:
					hn += 1
					hav += " [%d %s %.2f m]" % [i, p.snapped(Vector3.ONE * 0.1), p.y - (y["position"] as Vector3).y]
	for j in 3:
		_top[j + 1] += s[j]
	_top[0] += 1
	_top[4] += yakin
	_top[5] += hn
	return "koşan %d duran %d çömelen %d · 15 m içinde %d · en yakın koşan %s · havada %d%s" % [s[0], s[1], s[2], yakin, "%.1f m" % en if en < INF else "yok", hn, hav.substr(0, 160)]


var _son_us := 0


func _process(delta: float) -> void:
	var us := Time.get_ticks_usec()
	if _son_us > 0 and us - _son_us > 700000:
		print("FILM %.2f DONMA %d ms (betik %.0f ms, fizik %.0f ms)" % [_sn(), (us - _son_us) / 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
	_son_us = us
	if _pl == null or not is_instance_valid(_pl):
		return
	var yon := Vector3.ZERO
	if _hedef is Vector3:
		yon = (_hedef as Vector3) - _pl.global_position
		yon.y = 0.0
		if yon.length() < _yakin:
			_hedef = null
	var ileri := _hedef is Vector3
	if ileri and not Input.is_action_pressed("move_forward"):
		Input.action_press("move_forward")
	elif not ileri and Input.is_action_pressed("move_forward"):
		Input.action_release("move_forward")
	if bool(_pl.get("frozen")):
		return
	# Başını gideceği yere (ya da bakılacak yere) çevirir: bir insanın çevirdiği hızda
	var b: Vector3 = yon
	if _bakis is Vector3 and not ileri:
		b = (_bakis as Vector3) - _pl.camera.global_position
	if Vector2(b.x, b.z).length() > 0.4:
		_pl.rotation.y = lerp_angle(_pl.rotation.y, atan2(-b.x, -b.z), minf(delta * 4.0, 1.0))
		var eg := atan2(b.y, Vector2(b.x, b.z).length()) if _bakis is Vector3 and not ileri else 0.04
		_pl.camera.rotation.x = lerpf(_pl.camera.rotation.x, eg, minf(delta * 4.0, 1.0))

extends RefCounted
# başsız: nef hızla geçilir, rükû anı dökülür (oyuncunun oturduğu yerden ve yandan)
var ch
var pl
var o

var dos: FileAccess

func yaz(s: String) -> void:      # çıkıştaki çökme tamponu yutuyor: iz ayrı dosyaya
	if dos == null:
		dos = FileAccess.open("C:/oyun/log/ekip/fetih2/iz_namaz.txt", FileAccess.WRITE)
	dos.store_line(s)
	dos.flush()
	print(s)

func k(oo, c, p):
	o = oo
	ch = c
	pl = p
	o.gec = true
	o.gec_sn = 0.1
	GameState.chapter_outcomes[39] = "39O.1"
	Engine.time_scale = 14.0
	await o.kadar(func(): return ch.phase == "mats" and not pl.frozen, 400.0)
	yaz("M nef")
	var H = load("res://scripts/level/hasir_model.gd")
	for i in ch.MATS:
		if bool(ch._mat_slots[i][2]) or bool(ch._mat_slots[i][3]):
			continue
		var m = H.serili(2.6, 1.2, i + 1)
		ch._stage.add_child(m)
		m.global_position = (ch._mat_slots[i][0] as Vector3) + Vector3(0, 0.005, 0)
		m.rotation.y = -deg_to_rad(ch.QIBLA_DEG)
		ch._mat_slots[i][4] = m
		ch._serildi(i)
		await o.bekle(2.0)
	await o.kadar(func(): return ch.cam != null and ch.cam.active, 300.0)
	yaz("M kare")
	Engine.time_scale = 2.0
	ch.cam.done = true
	iz()
	pl.set_physics_process(false)      # deneme sahnesinde dış zemin yok: oyuncu düşmesin
	pl.global_position = ch._aya() + Vector3(1.6, 0.05, 14.2)
	await o.kadar(func(): return ch.phase == "otur", 200.0)
	ch._otur_req = true
	yaz("M otur")
	await o.kadar(func(): return ch._kamet, 400.0)
	Engine.time_scale = 0.6
	yaz("M kamet")
	await o.kadar(func(): return ch._alay[1].rig.bel_egim > 1.25 and ch._alay[0].rig.bel_egim > 1.25, 30.0)
	Engine.time_scale = 0.01
	var y := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(34, 40)
	y.mesh = pm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("b8b0a2")
	y.material_override = mt
	ch._stage.add_child(y)
	y.global_position = ch._aya() + Vector3(0, 0.03, 0)
	var g: Vector3 = pl.camera.global_position
	var b: Vector3 = g - pl.camera.global_basis.z * 5.0
	var s: Vector3 = ch._saf_yeri(0, 0.0)
	var DE = load("res://scripts/npc/dize_egil.gd")
	var t0 := Time.get_ticks_usec()
	var sayi := 0
	for sk in [ch._alay[1]] + ch._rows:      # başsızda eller bu karede bizden sonra yazılıyor
		for c2 in sk.get_children():
			if c2.get_script() == DE:
				c2._eller()
				sayi += 1
	yaz("M eller kisi=%d sure=%.2f ms" % [sayi, (Time.get_ticks_usec() - t0) / 1000.0])
	var DK = load("C:/oyun/log/ekip/fetih2/dok2.gd")
	DK.dok(ch._stage, "D:/oyun_gecici/f2bak/namaz.bin", [[[-12.4, 1.0, -66.6], [-13.6, 1.0, -84.0], 62], [[-3.5, 3.4, -78.0], [-13.0, 0.7, -83.5], 50], [[-13.0, 1.7, -78.5], [-14.4, 0.7, -86.0], 60]])
	yaz("M BITTI")
	o.get_tree().quit()

## Alayın yeri, saniyede bir (yerel x, z) ve yürüyüşün bekleyişi
func iz() -> void:
	var u := 0.0
	while not ch._kamet and u < 90.0:
		var y := ""
		for p in ch._alay:
			var d: Vector3 = p.global_position - ch._aya()
			var w = null
			for c in ch._stage.get_children():
				if c is Walker and c.person == p:
					w = c
			y += "  (%.1f, %.1f)%s" % [d.x, d.z, "" if w == null else " bekle=%.1f" % w._wait]
		yaz("M iz %.0f%s pl=%s" % [u, y, (pl.global_position - ch._aya()).snapped(Vector3.ONE * 0.1)])
		await o.bekle(1.0)
		u += 1.0

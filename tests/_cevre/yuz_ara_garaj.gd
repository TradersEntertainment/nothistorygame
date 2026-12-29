extends Node3D
## YÜZ ARASI, garajın içinde (gerçek Bölüm 1 sahnesi, hikâye akmadan): bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yuz_ara_garaj.tscn → YUZARAGARAJ PASS/FAIL

var _kotu := 0


func _ready() -> void:
	GameState.skip_title = true
	var s := GDScript.new()
	s.source_code = "extends \"res://scripts/chapter1.gd\"\nfunc _run() -> void:\n\tpass\n"
	s.reload()
	var ch: Node3D = (load("res://scenes/chapter1.tscn") as PackedScene).instantiate()
	ch.set_script(s)
	add_child(ch)
	for i in 90:
		await get_tree().physics_frame
	var pl: Player = ch.player
	var hk: Node3D = ch.hikmet
	pl.frozen = false
	pl.camera.make_current()
	ch.phase = "explore"
	hk.look_target = pl
	var ya: Node = pl.yuz_ara
	for yer: Vector3 in [Garage.HIKMET_POS, Vector3(0.0, 0, 0.8)]:
		for aci in 4:
			hk.global_position = yer
			pl.global_position = yer + Vector3(0, 0, 0.6).rotated(Vector3.UP, aci * PI / 2.0)
			pl.velocity = Vector3.ZERO
			pl.face(yer + Vector3(0, 1.5, 0))
			ya._bekle.clear()
			ya.ACIK = false
			ya._birak()
			for i in 3:
				await get_tree().physics_frame
			var geri := (hk.global_position - pl.global_position) * Vector3(1, 0, 1)
			var ne := ""
			ya._kisi = hk
			for a: float in ya.YONLER:
				ne += "%d" % int(ya._acik(geri.normalized().rotated(Vector3.UP, a)))
			if not "1" in ne:
				var b: Vector3 = hk.global_position + geri.normalized() * 0.3
				var q := PhysicsShapeQueryParameters3D.new()
				var c := CapsuleShape3D.new()
				c.radius = ya.GOVDE
				c.height = 1.2
				q.shape = c
				q.transform = Transform3D(Basis(), b + Vector3(0, 0.95, 0))
				var l: Array = []
				for h in get_world_3d().direct_space_state.intersect_shape(q, 8):
					l.append((h["collider"] as Node).get_path())
				print("YUZARAGARAJ NEDEN zemin=%s basma=%.2f adim=%s dolu=%d/%d %s" % [Unclip.floor_y(hk, b, 1.0, 1.0), ya._basma, Unclip.blocks_step(hk, hk.global_position, b, ya.KISI_ARA),
					ya._doluluk(hk.global_position), ya._doluluk(b), l])
			ya._kisi = null
			ya.ACIK = true
			for i in 150:
				await get_tree().physics_frame
			var ara := Vector2(hk.global_position.x - pl.global_position.x, hk.global_position.z - pl.global_position.z).length()
			var ok := ara > 0.9 or not "1" in ne
			if not ok:
				_kotu += 1
			print("YUZARAGARAJ %s hikmet=%s yon%d ara=%.2f acik=%s ayakta=%s tur=%d ilgili=%s akt='%s' sira=%d" % ["tamam" if ok else "KOTU", yer, aci, ara, ne, ya._ayakta(hk),
				ya.Dinle.tur(hk, true), ya._oyuncuyla(hk), hk.rig.activity, hk.rig.lock])
	# Yürüyüp gelen kişi (kumanda teslimi): durduğu ara konuşma aralığı olsun
	hk.global_position = Garage.HIKMET_POS
	hk.look_target = null
	pl.global_position = Vector3(0.7, 0, -0.31)
	pl.face(Garage.HIKMET_POS + Vector3(0, 1.4, 0))
	var bitti := [false]
	var isi := func() -> void:
		await ch._hikmet_gel()
		bitti[0] = true
	isi.call()
	var once: Node3D = null
	for i in 900:
		await get_tree().physics_frame
		if once != ya._kisi:
			print("YUZARAGARAJ gelis %d kisi=%s ara=%.2f tur=%d hiz=%.2f sira=%d akt='%s' sn=%.2f yol=%.2f meta=%s" % [i, ya._kisi != null, Vector2(hk.global_position.x - pl.global_position.x, hk.global_position.z - pl.global_position.z).length(),
				ya.Dinle.tur(hk, true), hk.rig.speed, hk.rig.lock, hk.rig.activity, ya._sn, ya._yol, hk.get_meta_list()])
			once = ya._kisi
		if bitti[0]:
			break
	var son := Vector2(hk.global_position.x - pl.global_position.x, hk.global_position.z - pl.global_position.z).length()
	print("YUZARAGARAJ %s gelis ara=%.2f" % ["tamam" if son > 1.05 else "KOTU", son])
	if son <= 1.05:
		_kotu += 1
	print("YUZARAGARAJ ", "PASS" if _kotu == 0 else "FAIL %d" % _kotu)
	get_tree().quit()

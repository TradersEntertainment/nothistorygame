extends Node3D
## Sepet elden çıkınca sağ kolun yolu: el ve dirsek ucu kamera uzayında (kolluk kameranın önünden geçiyor mu)
const Sepet := preload("res://scripts/level/hirdavat_sepet.gd")
var pl: Player

func _ready() -> void:
	GameState.pace = true
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(40, 1, 40)
	cs.shape = b
	yer.add_child(cs)
	yer.position.y = -0.5
	add_child(yer)
	pl = Player.new()
	pl.hand_style = "hikmet"
	add_child(pl)
	pl.frozen = true
	pl.show_remote(true)
	pl.set_holding_remote(true)
	await get_tree().create_timer(1.0).timeout
	yaz("dinlenme")
	var s := Sepet.kur()
	pl.hold_model(s)
	s.transform = Transform3D(Basis.from_euler(Vector3(0.10, 0.16, 0.0)), Vector3(-0.33, -0.475, -0.60))
	Sepet.kulp(s, true)
	await get_tree().create_timer(1.2).timeout
	yaz("sepet elde")
	pl.hand_gesture("reach")      # E: etkileşim jesti
	for i in 9:
		await get_tree().create_timer(0.04).timeout
		yaz("E")
	await get_tree().create_timer(0.8).timeout
	yaz("E sonra")
	for tur in 2:
		if tur == 1:      # raftan alma: sağ el uzanıp döner (chapter8._sag_uzan)
			preload("res://scripts/player/sag_uzan.gd").uzan(pl, pl.camera.to_global(Vector3(0.1, -0.1, -0.8)))
			for i in 9:
				await get_tree().create_timer(0.1).timeout
				yaz("uzan")
			await get_tree().create_timer(0.6).timeout
			yaz("uzandi sonra")
		pl.set_holding_remote(false)
		pl._prop_item = null
		s.reparent(self)
		for i in 10:
			await get_tree().create_timer(0.05).timeout
			yaz("birakti%d" % tur)
		await get_tree().create_timer(0.8).timeout
		yaz("sonra")
		if tur == 0:
			pl.hold_model(s)
			await get_tree().create_timer(1.0).timeout
	var d := preload("res://scripts/level/veresiye.gd").kur(self, Vector3(3, 1.107, 0), null, {"yazi": "KAYIT", "yon": 0.6})
	for i in 5:
		await get_tree().create_timer(2.4).timeout
		var dolu := 0
		for l: Array in d._satirlar:
			for ev: Node3D in l:
				dolu += 1 if ev.visible else 0
		print("DEFTER asama=%s t=%.1f dolu=%d kisi=%s bas=%s" % [d._asama, d._t, dolu, d.kim.global_position.snapped(Vector3.ONE * 0.01), d.kim.rig.head.rotation.snapped(Vector3.ONE * 0.01)])
	get_tree().quit()

func yaz(ad: String) -> void:
	var h := pl.hand
	var u := h.position + h.basis.z.normalized() * 0.45
	print("KOL %s el=%s don=%s dirsek=%s gorunur=%s stow=%d grip=%s kip=%s" % [ad, h.position.snapped(Vector3.ONE * 0.01), h.rotation_degrees.round(), u.snapped(Vector3.ONE * 0.01), h.visible, pl._stow_n, pl.rig.grip, pl._sag_kip])

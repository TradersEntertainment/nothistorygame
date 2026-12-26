extends Node3D
## Oyuncu iki birliğin arasında: düşman ona nişan alır ve vurur, dost birlik dokunmaz; oyuncu da askere vurabilir.
## Ekransız: bash C:/oyun/arac/bassiz.sh res://tests/_cevre/birlik_oyuncu_dene.tscn
const KumBirlik := preload("res://scripts/kum/birlik.gd")
const KumSavas := preload("res://scripts/kum/birlik_savas.gd")

var kusur: Array = []
var can_kaybi := 0.0
var vurus := 0


func _ready() -> void:
	var z := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(300, 1, 300)
	cs.shape = bx
	cs.position.y = -0.5
	z.add_child(cs)
	add_child(z)
	var pl := Player.new()
	pl.position = Vector3(0, 0.05, 0)
	add_child(pl)
	pl.hurt_taken.connect(func(m: float) -> void:
		can_kaybi += m
		vurus += 1)
	await get_tree().physics_frame
	var d := KumBirlik.kur(self, {"tur": "bizans_okcu", "taraf": "b", "sayi": 16, "yer": [0, 0, -38], "yon": 0, "oyuncu": "dusman", "cesit": 1, "durgun": true})
	var a := KumBirlik.kur(self, {"tur": "yeniceri", "taraf": "a", "sayi": 16, "yer": [0, 0, 6], "yon": 180, "oyuncu": "dost", "emir": "tut", "cesit": 1, "durgun": true})
	KumSavas.oynat(self)
	var s: Node = KumSavas.bul(a)
	var bas := {"v": false}
	s.basladi.connect(func() -> void: bas["v"] = true)
	var t := 0.0
	while not bas["v"] and t < 20.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	var nisan := 0.0
	var govde := 0
	t = 0.0
	while t < 40.0 and vurus < 3:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
		pl.global_position = Vector3(0, pl.global_position.y, 0)      # yerinde duruyor
		for n in get_tree().get_nodes_in_group("nisanci"):
			nisan = maxf(nisan, n.bana_nisan())
	printerr("OYUNCU nisan en cok %.2f, vurus %d, can kaybi %.1f, sure %.1f" % [nisan, vurus, can_kaybi, t])
	if nisan < 0.5:
		kusur.append("kimse nisan almadi")
	if vurus == 0:
		kusur.append("oyuncu vurulmadi")
	# Dost birliğin yanına ışınlan: gövdeler katı, vurulan ölür
	var y: Vector3 = a.yeri()
	pl.global_position = y + Vector3(0, 0.05, -3.0)
	await get_tree().create_timer(0.6).timeout
	var g: Node = null
	for q in get_tree().get_nodes_in_group("kum_asker"):
		if q.asker >= 0:
			govde += 1
			g = q
	var once: int = s.sayim()["a"]["olu"]
	if g != null:
		var isin := PhysicsRayQueryParameters3D.create(pl.global_position + Vector3(0, 1.0, 0), g.global_position + Vector3(0, 1.0, 0), 1, [pl.get_rid()])
		var c := get_world_3d().direct_space_state.intersect_ray(isin)
		printerr("OYUNCU isin ", c.get("collider"))
		if c.is_empty() or not c["collider"].has_method("shot"):
			kusur.append("govde isina gorunmedi")
		g.shot(pl.global_position)
	await get_tree().create_timer(0.6).timeout
	var simdi: int = s.sayim()["a"]["olu"]
	printerr("OYUNCU govde %d, dost olu %d -> %d" % [govde, once, simdi])
	if govde == 0 or simdi <= once:
		kusur.append("askere vurulamadi")
	var hd: Array = s.hedefler("b")
	once = s.sayim()["b"]["olu"]
	if hd.is_empty():
		kusur.append("tufege hedef yok")
	else:
		hd[0].shot(pl.global_position)
		if int(s.sayim()["b"]["olu"]) != once + 1:
			kusur.append("tufek hedefi olmedi")
	KumSavas.durdur(self)
	printerr("OYUNCUTEST ", "PASS" if kusur.is_empty() else "FAIL %s" % [kusur])
	get_tree().quit()

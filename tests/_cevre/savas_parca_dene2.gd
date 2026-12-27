extends Node3D
## KarsiAtes, DipKurtar, Omuz bölümsüz ve sursuz sahnede tek satırla çalışır mı (Kum Havuzu şartı):
##   bassiz.sh res://tests/_cevre/savas_parca_dene2.tscn
const KarsiAtes := preload("res://scripts/combat/karsi_ates.gd")
const DipKurtar := preload("res://scripts/player/dip_kurtar.gd")
const Omuz := preload("res://scripts/npc/omuz.gd")

func _kutu(yer: Vector3, boy: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = boy
	s.shape = k
	b.add_child(s)
	add_child(b)
	b.position = yer


func _ready() -> void:
	_kutu(Vector3(0, 4.5, 0), Vector3(40, 1, 40))      # üstü y=5
	_kutu(Vector3(0, -3.5, 40), Vector3(40, 1, 40))      # çukur dibi y=-3
	_kutu(Vector3(0, 6.0, -3), Vector3(6, 2, 0.4))       # siper
	var hud := Hud.new()
	add_child(hud)
	var pl := Player.new()
	add_child(pl)
	pl.global_position = Vector3(0, 5.1, 0)
	await get_tree().create_timer(0.5).timeout
	var iyi := {}
	# 1) Karşı ateş: atan kişi yok, yalnız çağrı; zemin ışından, siper ışından
	var atis := []
	var k: Node3D = KarsiAtes.kur(self, pl, hud, null, {"at": func(y: Vector3, _sn: float) -> void: atis.append(y), "ucus": 0.6})
	var can := pl.hp
	await k.ates()
	iyi["ates"] = atis.size() == 1 and absf(atis[0].y - 5.0) < 0.05 and (GameState.autotest or pl.hp < can)
	iyi["siper"] = k.siperde(Vector3(0, 5, -6)) and not k.siperde(Vector3(0, 5, 3))
	# 2) Yaralıyı sırtla, bırak
	var p := Person.new({"coat": Color("5a4a3a"), "pants": Color("3a2a22"), "n": 44})
	add_child(p)
	p.global_position = Vector3(2, 5, 0)
	var hiz := pl.hiz()
	var y: Node = Omuz.kur(self, pl, p)
	y.kaldir()
	await get_tree().create_timer(1.6).timeout
	iyi["omuz"] = pl.hiz() < hiz and p.global_position.distance_to(pl.global_position) < 1.0
	y.birak()
	await get_tree().create_timer(0.3).timeout
	iyi["birak"] = is_equal_approx(pl.hiz(), hiz) and not is_instance_valid(y)
	# 3) Çukura düşen geri alınır; bitsin() beklemeden dönmez
	var dip: Node = DipKurtar.kur(self, pl, hud, {"dip_y": 0.0, "yer": Vector3(0, 5, 8), "bak": Vector3(0, 6, 0)})
	pl.global_position = Vector3(0, -2.9, 40)
	await get_tree().process_frame
	await get_tree().process_frame
	var basladi: bool = dip.aliniyor
	await dip.bitsin()
	iyi["dip"] = basladi and dip.sayi == 1 and not pl.frozen and pl.global_position.distance_to(Vector3(0, 5, 8)) < 0.5
	print("SAVASPARCA2 %s %s can=%.0f/%.0f" % ["PASS" if iyi.values().all(func(v: bool) -> bool: return v) else "FAIL", iyi, pl.hp, can])
	get_tree().quit()

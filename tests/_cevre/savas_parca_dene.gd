extends Node3D
## Nisanci ve DostTepki bölümsüz, sursuz, oyuncusuz bir sahnede tek satırla çalışır mı (Kum Havuzu şartı):
##   bassiz.sh res://tests/_cevre/savas_parca_dene.tscn
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")

func _ready() -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = Vector3(80, 1, 80)
	s.shape = k
	b.add_child(s)
	add_child(b)
	b.position = Vector3(0, 4.5, 20)      # üstü y=5: kara surlarının hesabı burada 1,45 derdi
	var kisiler: Array[Person] = []
	for i in 3:
		var p := Person.new({"coat": Color("5a4a3a"), "pants": Color("3a2a22"), "n": 40 + i})
		p.set_meta("no_talk", true)
		add_child(p)
		p.global_position = [Vector3(0, 5, 14), Vector3(0, 5, 28), Vector3(3, 5, 28)][i]
		kisiler.append(p)
	var n: Node = Nisanci.tak(kisiler[0], null, {"silah": "yay", "dost": [kisiler[1], kisiler[2]], "bekle": Vector2(0.5, 1.0)})
	for i in [1, 2]:
		DostTepki.tak(kisiler[i], null, {"vurulabilir": true})
	var yer := []
	var atis := [0, 0]
	n.atti.connect(func(_y: Vector3) -> void: atis[0] += 1)
	n.dustu.connect(func(y: Vector3) -> void: yer.append(snappedf(y.y, 0.01)))
	var tepki := 0
	for i in 60 * 14:
		await get_tree().process_frame
		for j in [1, 2]:
			if bool(kisiler[j].get_node("DostTepki").call("mesgul")):
				tepki += 1
		if i == 120:
			n.at_simdi(Vector3(6, 5, 30))
	var iyi: bool = atis[0] >= 2 and not yer.is_empty() and yer.all(func(y: float) -> bool: return y > 4.9 and y < 6.9) and tepki > 0
	print("SAVASPARCA %s atis=%d yerler=%s tepki_kare=%d" % ["PASS" if iyi else "FAIL", atis[0], yer, tepki])
	get_tree().quit()

extends Node
## kapak.sh --tur içinde kapak adayları: turun "kod" alanından çağrılır, kapak_aday'ın kendi aday bulucusuyla adet kare çeker
## ("kod": "var k = load(\"res://tests/_cevre/kapak_tur_aday.gd\").new()|ch.add_child(k)|k.kos(8)", "kodbekle": 30)


func kos(adet: int) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var k := get_tree().current_scene
	var c := Camera3D.new()
	c.far = 3000.0
	get_tree().root.add_child(c)
	k.set("_c", c)
	var sec: Array = []
	for a: Dictionary in k.call("_adaylar"):
		var yeni := true
		for q: Dictionary in sec:
			if (q.c as Vector3).distance_to(a.c) < 1.6 or q.kisi == a.kisi:
				yeni = false
		if yeni:
			sec.append(a)
		if sec.size() >= adet:
			break
	for i in sec.size():
		await k.call("_cek", "a%d" % i, sec[i].c, sec[i].b, sec[i].fov, get_parent(), sec[i])
	print("ADAY %d kare" % sec.size())
	c.queue_free()

extends Node3D
## DİRSEK ÖLÇÜSÜ (npc/dirsek_disi.gd): kadrodaki her model konuşturulur, bütün el hareketleri sırayla zorlanır; dirsek ya da ön kolun giysinin
## içinde kaldığı kareler önce/sonra sayılır. GDERI_DIRSEKOLC=1 ile:  dirsek_olc.tscn -- [--dilim=0/3] [--kim=cengiz,fatih]
const Dd := preload("res://scripts/npc/dirsek_disi.gd")


func _ready() -> void:
	var ad: Array = preload("res://scripts/npc/g_deri_durus_veri.gd").M.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dilim="):
			var d := a.substr(8).split("/")
			ad = ad.filter(func(x) -> bool: return ad.find(x) % int(d[1]) == int(d[0]))
		elif a.begins_with("--kim="):
			ad = Array(a.substr(6).split(","))
	GameState.autotest = true
	seed(5)
	KumOva.kur(self)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(0, 1.5, 7.5), Vector3(0, 1.0, 0))
	for i0 in range(0, ad.size(), 8):
		var g8: Array = []
		for j in range(i0, mini(i0 + 8, ad.size())):
			var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": j * 7 + 3})
			p.set_meta("gderi_model", ad[j])
			p.set_meta("no_chat", true)
			p.position = Vector3((j - i0 - 3.5) * 1.0, 0, 0)
			add_child(p)
			g8.append(p)
		await _bekle(25)
		for p in g8:
			p.talking = true
		for g in Rig.JEST_MODEL.size():
			Rig.KonusGovde.JEST_ZORLA = g
			await _bekle(22)
		Rig.KonusGovde.JEST_ZORLA = -1
		for p in g8:
			p.queue_free()
		await _bekle(2)
	var kotu := 0
	for a: String in Dd.olcum:
		var o: Array = Dd.olcum[a]
		kotu += int(o[2] > o[0] / 20)
		print("DIRSEK %-24s kare=%d once=%d sonra=%d derin %.3f -> %.3f" % [a, o[0], o[1], o[2], o[3], o[4]])
	print("DIRSEK BITTI model=%d kotu=%d" % [Dd.olcum.size(), kotu])
	OS.kill(OS.get_process_id())


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame

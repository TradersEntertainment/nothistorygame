extends Node
## Büro bölümlerinin seçime bağlı yolları (14 tutuklama, 15 işe alınma) kurcala botuyla baştan sona oynansın: bayraklar önce yazılır.
##   bassiz.sh res://tests/_cevre/p3_film.tscn --bolum=14 --bayrak=tolga_arrested:true --sonuc=11:11.1 --uslu --hiz=2 --film=…


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--bayrak":
				for s in v.split(","):
					var d := s.get_slice(":", 1)
					GameState.flags[s.get_slice(":", 0)] = d == "true" if d in ["true", "false"] else (int(d) if d.is_valid_int() else d)
			"--sonuc":
				for s in v.split(","):
					GameState.chapter_outcomes[int(s.get_slice(":", 0))] = s.get_slice(":", 1)
	var r: Node = load("res://tests/_cevre/kurcala.gd").new()
	r.surucu = true
	r.name = "Kurcala"
	get_tree().root.add_child.call_deferred(r)
	r.kos.call_deferred()
	await get_tree().process_frame
	r._e_re.compile("(^|[\\s(\\[])E($|[\\s)\\]·:'’])")      # "E'yi basılı tut": kurcala kesmeyi tanımıyor, istemi okumuyordu

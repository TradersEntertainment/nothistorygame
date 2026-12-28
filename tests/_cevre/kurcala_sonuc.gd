extends Node
## Kurcalayan bot (kurcala.gd), önceki bölümlerin sonucu verilerek: dal bölümleri (6b, 7b) için.
##   bassiz.sh res://tests/_cevre/kurcala_sonuc.tscn --onceki=4:4b.1 --bolum=6 --uslu …      (birden çok: 4:4b.1,6:6b.2)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--onceki="):
			for s: String in a.trim_prefix("--onceki=").split(","):
				GameState.chapter_outcomes[s.get_slice(":", 0).to_int()] = s.get_slice(":", 1)
	var r: Node = load("res://tests/_cevre/kurcala.gd").new()
	r.surucu = true
	r.name = "Kurcala"
	get_tree().root.add_child.call_deferred(r)
	r.kos.call_deferred()

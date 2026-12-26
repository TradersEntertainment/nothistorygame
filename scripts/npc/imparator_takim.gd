extends RefCounted
## İmparator'un Blakherna gecesindeki eşyası (30 ve 30o aynı adam, aynı an): elinde meşale, kemerinde mor kınlı spathion.
##   preload("res://scripts/npc/imparator_takim.gd").tak(emperor)      # add_child'dan sonra

const Ofis := preload("res://scripts/level/ofis.gd")


static func tak(emperor: Person) -> void:
	emperor.equip("torch")
	# mor deri kında spathion: yaldız ağızlık, çamurluk, balçak; kemerden arkaya eğik sarkar
	var o := Ofis.new()
	var y := Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0.235, 0.98, 0.1))
	var yal := Color("c79a45")
	o.kutu(y * Transform3D(Basis(), Vector3(0, -0.38, 0)), Vector3(0.026, 0.74, 0.056), 0.012, Color("4a1f4c"))
	for e: Array in [[-0.03, 0.05], [-0.2, 0.022], [-0.4, 0.022], [-0.73, 0.07]]:
		o.kutu(y * Transform3D(Basis(), Vector3(0, e[0], 0)), Vector3(0.034, e[1], 0.064), 0.01, yal, "parlak")
	o.kutu(y * Transform3D(Basis(), Vector3(0, 0.015, 0)), Vector3(0.03, 0.026, 0.17), 0.01, yal, "parlak")
	o.torna(y, [[0.013, 0.025], [0.016, 0.06], [0.013, 0.12]], Color("2a1a14"), 12)
	o.torna(y, [[0.013, 0.12], [0.026, 0.13], [0.028, 0.15], [0.016, 0.17], [0.0, 0.173]], yal, 14, "parlak")
	o.boru(y * Vector3(0.0, -0.2, 0.03), Vector3(0.17, 1.03, 0.14), 0.006, Color("5a3420"), "mat", 6)
	o.boru(y * Vector3(0.0, -0.03, -0.03), Vector3(0.18, 1.04, 0.0), 0.006, Color("5a3420"), "mat", 6)
	o.kur(emperor)

extends Node3D
## Adım zemini birimi (başsız, birkaç saniye): ad, desen, yöre, meta, bölge ve ata sırası. bassiz.sh res://tests/_cevre/zemin_birim.tscn
const Z := preload("res://scripts/ses/zemin_ses.gd")
const Zemin := preload("res://scripts/level/zemin.gd")


func _ready() -> void:
	await get_tree().physics_frame
	var LW := Node3D.new()
	LW.name = "LandWalls"
	add_child(LW)
	var K := {}
	var kur := func(ad: String, desen: String, ata: Node3D) -> StaticBody3D:
		var b := Props.solid(ata, Vector3(2, 0.4, 2), Vector3(K.size() * 4.0, -0.2, 0), Color.WHITE)
		if desen != "":
			Props.set_pattern(b, Color.WHITE, desen)
		K[ad] = b
		return b
	kur.call("sur_tas", "", LW)
	kur.call("sur_toprak", "dirt", LW)
	Zemin.kutu_zemin(kur.call("hendek", "", LW), Color("4a4234"))
	kur.call("kopru", "wood", LW)
	kur.call("duz", "", self)
	(kur.call("meta", "wood", LW) as Node).set_meta("adim", "carpet")
	var B := {"stone": {"sur_tas": "stone", "sur_toprak": "soft", "hendek": "soft", "kopru": "wood", "duz": "stone", "meta": "carpet"},
		"mud": {"sur_tas": "stone", "sur_toprak": "soft", "hendek": "mud", "kopru": "wood", "duz": "mud", "meta": "carpet"}}
	var hata := 0
	for v: String in B:
		Audio.step_surface = v
		for a: String in K:
			(K[a] as Node).remove_meta("_adim")
			var s := Z.kati(K[a])
			if s != B[v][a]:
				hata += 1
				print("ZEMIN_BIRIM HATA varsayilan=%s %s: %s, beklenen %s" % [v, a, s, B[v][a]])
	var ar := LowPoly.solid(LowPoly.terrain(-5, 5, -5, 5, 4, 4, func(_x: float, _z: float) -> float: return 0.0, func(_x: float, _z: float, _y: float, _s: float) -> Color: return Color.WHITE))
	add_child(ar)
	Zemin.yore("trakya")
	Audio.step_surface = "stone"
	var g := Z.kati(ar.get_child(ar.get_child_count() - 1))
	if g != "grass":
		hata += 1
		print("ZEMIN_BIRIM HATA arazi: ", g)
	print("ZEMIN_BIRIM %s hata=%d" % ["PASS" if hata == 0 else "FAIL", hata])
	get_tree().quit(hata)

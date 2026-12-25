extends Node
func _ready() -> void:
	for ad: String in ["kara_suru", "marmara_suru"]:
		var pl: PackedVector2Array = IstGeo.yol(ad)
		print("SGMK ", ad, " n=", pl.size())
		for i in mini(5, pl.size()):
			print("  ", i, " ", pl[i], " h=", IstGeo.h(pl[i].x, pl[i].y))
		for i in range(maxi(0, pl.size() - 5), pl.size()):
			print("  s", i, " ", pl[i], " h=", IstGeo.h(pl[i].x, pl[i].y))
	var p0: Vector2 = IstGeo.yol("kara_suru")[0]
	for dz in range(-48, 49, 8):
		var l := ""
		for dx in range(-48, 49, 8):
			l += "%6.1f" % IstGeo.h(p0.x + dx, p0.y + dz)
		print("SGMK z%+d " % dz, l)
	print("SGMK md ", preload("res://scripts/world/ist/marmara_kiyi.gd").md(0.5))
	get_tree().quit()

extends SceneTree
func _init() -> void:
	# koy cevresi yukseklik dokumu: 3 m oyun adimi, +-90 m
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	var L := {"uskudar":[2950,1900],"khalkedon":[3760,-2070],"kuzguncuk":[4180,2930],"beylerbeyi":[5360,3930],"kandilli":[6680,7200],"diplokionion":[2180,3710],"ortakoy":[3850,4270],"arnavutkoy":[5230,6490],"haydarpasa":[3500,-1300],"rumeli":[6385,8496],"anadolu":[7340,8170],"pege":[-5120,-250],"psamathia":[-3880,-900],"kontoskalion":[-941,-650],"mokios":[-3600,-450]}
	var o := {}
	for a: String in L:
		var c := IstGeo.w2(L[a][0], L[a][1])
		var R := 240 if a in ["khalkedon", "haydarpasa", "uskudar"] else 180
		var N := R * 2 / 4 + 1
		var h := []
		for j in N:
			for i in N:
				h.append(snappedf(IstGeo.h(c.x - R + i * 4.0, c.y - R + j * 4.0), 0.01))
		o[a] = {"c": [c.x, c.y], "R": R, "N": N, "h": h}
	f.store_string(JSON.stringify(o))
	quit()

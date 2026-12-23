extends SceneTree
func _init() -> void:
	var K := {"kandilli":[[2330.0,-2552.0],[0.325,0.946]],"haydarpasa":[[1237.0,435.0],[0.386,-0.923]],"khalkedon":[[1264.0,660.5],[0.602,0.799]],"kuzguncuk":[[1435.0,-1065.5],[0.583,0.813]],"beylerbeyi":[[1876.0,-1379.5],[0.54,0.842]],"ortakoy":[[1359.5,-1526.5],[-0.225,-0.974]],"arnavutkoy":[[1818.5,-2283.5],[-0.595,-0.804]],"rumeli_hisari":[[2240.0,-2974.0],[-0.998,-0.061]],"anadolu_hisari":[[2549.0,-2864.0],[0.983,0.184]]}
	var G = load("res://scripts/world/ist/geo.gd")
	for a in K:
		var o := Vector2(K[a][0][0] + G.OX, K[a][0][1] + G.OZ)
		var v := Vector2(K[a][1][0], K[a][1][1]).normalized()
		var s := 60.0
		while s > -120.0 and G.h(o.x + v.x * s, o.y + v.y * s) > -0.2: s -= 2.0
		var l := []
		for m in [20, 35, 50, 65]: l.append(snappedf(G.h(o.x + v.x * (s - m), o.y + v.y * (s - m)), 0.1))
		var g := Vector2(K[a][0][0], K[a][0][1]) + v * (s - 50.0)
		var b := Vector2(K[a][0][0], K[a][0][1]) + v * (s + 20.0)
		print("KIYI ", a, " s=", s, " deniz=", l, " goz=[%.1f, %.1f] bak=[%.1f, %.1f]" % [g.x / .35, -g.y / .35, b.x / .35, -b.y / .35], " bak_h=", snappedf(G.h(b.x + G.OX, b.y + G.OZ), .1))
	quit()

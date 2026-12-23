extends Node
const SemtEv := preload("res://scripts/world/ist/semt/semt_ev.gd")
func _ready() -> void:
	SemtEv.hazir()
	var t0 := Time.get_ticks_msec()
	var j = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("EVTUR")))
	var top := 0
	var kot := 0
	var hist := {}
	var kul := {}
	for r: Array in j:
		var v := int(r[0]); var tip := String(r[1]); var n := int(r[3])
		if tip.begins_with("c_"): continue
		var s := SemtEv.sinif(v, tip)
		if s["tip"] in SemtEv.ESKI: continue
		var l := SemtEv.adaylar(v, tip)
		top += n
		var o: Vector3 = l[0][1]
		var b := maxf(maxf(maxf(o.x, 1/o.x), maxf(o.y, 1/o.y)), 1.0)
		var kb := "%.1f" % (floorf(b * 10) / 10)
		hist[kb] = int(hist.get(kb, 0)) + n
		for x in l: kul[x[0]] = int(kul.get(x[0], 0)) + n / l.size()
		if b > 1.3: print("EVKOTU %dx %s %s L%.0f H%.1f D%.0f %s -> %s" % [n, v, tip, s["L"], s["H"], s["D"], s["sundurma"], l])
	print("EVSONDA ev=%d hist=%s ms=%d" % [top, hist, Time.get_ticks_msec() - t0])
	print("EVSONDA kullanim=", kul)
	get_tree().quit()

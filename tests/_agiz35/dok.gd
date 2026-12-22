extends Node
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var c := LipSync.cizelge(a[0])
	var Y = load("res://scripts/npc/g_deri_yuz_yama.gd")
	LipSync.harf_ayir(c, TranslationServer.translate(a[0]))
	var s := ""
	for i in c["t"].size():
		if c["t"][i] > float(a[1]) - 0.1 and c["t"][i] < float(a[2]): s += "%.3f %s%d  " % [c["t"][i], LipSync.AD[c["v"][i]], c["harf"][i]]
	print("CIZ ", s)
	var t := float(a[1])
	while t < float(a[2]):
		var p := LipSync.poz(c, t)
		var o = Y.agirlik(LipSync.paylar(c, t), p.x, LipSync.poz_ek(c, t), LipSync.bicim(c, t))
		var q := ""
		for k in o.size():
			if o[k] > 0.03: q += "%s %.2f " % [Y.Veri.SIRA[k], o[k]]
		print("%.3f cene %.2f yuv %.2f gen %.2f | %s" % [t, p.x, p.y, p.z, q])
		t += 1.0 / 30.0
	get_tree().quit()

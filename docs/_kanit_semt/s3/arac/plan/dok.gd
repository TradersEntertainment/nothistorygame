extends Node
## Semt planı verisi: çarpışma tabanından (semt_carp_once.zst) yakın kutular + IstGeo.h ızgarası → JSON (plan.py çizer)
##   godot --headless --path . res://docs/_kanit_semt/s3/arac/plan/dok.tscn -- kamera=…/kamera.json out=/x.json [yari=70]
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		if s.contains("="):
			a[s.get_slice("=", 0)] = s.substr(s.find("=") + 1)
	var kam: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a["kamera"]))
	var yari := float(a.get("yari", "70"))
	var f := FileAccess.open_compressed("res://docs/_kanit_semt/s1/semt_carp_once.zst", FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var satir := f.get_as_text().split("\n", false)
	var kutu: Array = []
	for s: String in satir:
		var p := s.split("|")
		if p.size() < 5:
			continue
		var o := p[2].split_floats(",")
		kutu.append([o[0] / 1000.0, o[1] / 1000.0, o[2] / 1000.0, p[0], p[1], p[3], p[4]])
	print("PLAN kutu=%d" % kutu.size())
	var out := {}
	for ad: String in kam:
		var k: Dictionary = kam[ad]
		var ort := Vector2.ZERO
		var n := 0
		for g: String in ["g1", "g2"]:
			if k.has(g):
				ort += IstGeo.w2(k[g]["goz"][0], k[g]["goz"][1])
				n += 1
		if n == 0:
			continue
		ort /= n
		var y: Array = []
		for q: Array in kutu:
			if absf(q[0] - ort.x) < yari + 25.0 and absf(q[2] - ort.y) < yari + 25.0:
				y.append(q)
		var h: Array = []
		var ad_say := {}
		for j in range(-int(yari) / 5, int(yari) / 5 + 1):
			for i in range(-int(yari) / 5, int(yari) / 5 + 1):
				var x := ort.x + i * 5.0
				var z := ort.y + j * 5.0
				h.append(snappedf(IstGeo.h(x, z), 0.01))
				var m: String = IstGeo.mahalle(x, z).get("ad", "")
				ad_say[m] = int(ad_say.get(m, 0)) + 1
		out[ad] = {"ort": [ort.x, ort.y], "yari": yari, "kutu": y, "h": h, "ad": ad_say}
	FileAccess.open(a["out"], FileAccess.WRITE).store_string(JSON.stringify(out))
	print("PLAN semt=%d" % out.size())
	get_tree().quit()

extends Node
## G33g ŞERİT KARESİ ZAMANLAMASI (başsız): oyunun LipSync.poz()'u (gerçek çizelge, vizem_tr.res) şerit karelerinin akış
## konumlarında (çekim CSV'si; tests/_agiz33/serit.py kare seçimi: konum ≥ t0 olan ilk kare, sonra her ikinci kare).
## Kullanım: godot --headless --path . res://tests/_agiz33g/zaman.tscn -- ANAHTAR=CSV=BAS=T0 ...
## Satır: ZAMAN <anahtar> t=<konum> vz=<o andaki çizelge vizemi> cene=<x> yuv=<y> gen=<z>


func _ready() -> void:
	TranslationServer.set_locale("tr")
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		if p.size() < 4:
			continue
		var an := p[0]
		var c := LipSync.cizelge(an)
		if c.is_empty():
			print("ZAMAN %s cizelge_yok" % an)
			continue
		var bas := int(p[2])
		var t0 := float(p[3])
		var f := FileAccess.open(p[1], FileAccess.READ)
		var kon := {}
		var sira: Array = []
		f.get_line()
		while not f.eof_reached():
			var s := f.get_csv_line()
			if s.size() < 2 or s[0] == "":
				continue
			var k := int(s[0])
			if k < bas:
				continue
			kon[k] = float(s[1])
			sira.append(k)
		var k0 := -1
		var onceki := INF
		for k in sira:
			if onceki < t0 and t0 <= kon[k]:
				k0 = k
				break
			onceki = kon[k]
		if k0 < 0:
			print("ZAMAN %s k0_yok" % an)
			continue
		var ts: PackedFloat32Array = c["t"]
		var vs: PackedByteArray = c["v"]
		var t_a: float = kon.get(k0, 0.0) - 0.05
		var t_b: float = kon.get(k0 + 22, 9.0) + 0.05
		var seg := ""
		for i in ts.size():
			var son: float = ts[i + 1] if i + 1 < ts.size() else ts[i] + 0.1
			if son >= t_a and ts[i] <= t_b:
				seg += " %.3f-%.3f:%s" % [ts[i], son, LipSync.AD[vs[i]]]
		print("CIZELGE %s%s" % [an, seg])
		for j in 12:
			var k: int = k0 + 2 * j
			var t: float = kon.get(k, -1.0)
			var i := LipSync._bul(c, t)
			var vz: String = LipSync.AD[(c["v"] as PackedByteArray)[i]] if i >= 0 else "-"
			var q := LipSync.poz(c, t)
			print("ZAMAN %s t=%.3f vz=%s cene=%.3f yuv=%.3f gen=%.3f" % [an, t, vz, q.x, q.y, q.z])
	get_tree().quit()

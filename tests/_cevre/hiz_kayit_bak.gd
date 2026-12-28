extends Node
## Kayıt klasörüne bakış (sınama): KUR_KAYIT klasöründeki kayıtlardan ilk katı kutusu KUTU ölçüsünde olanları açar, içini satır satır döker.
## Aynı katmanın iki ayrı koşuda yazılmış kaydını karşılaştırmak için (iki dökümün farkı alınır).
##   KUR_KAYIT=C:/oyun/gecici/kur_sinama4/ KUTU=6,1.2,6 bash arac/bassiz.sh res://tests/_cevre/hiz_kayit_bak.tscn
const Kayit := preload("res://scripts/level/kurulu_kayit.gd")
const OGE := preload("res://scripts/world/ist/oge_kayit.gd")


func _ready() -> void:
	var o := OS.get_environment("KUTU").split_floats(",")
	var kutu := Vector3(o[0], o[1], o[2])
	var ilk := {}      # FARK=1: aynı sıradaki yüzeylerin köşe köşe farkı
	for f in DirAccess.get_files_at(Kayit.DIR):
		if not f.begins_with(OGE.AD + "_") or not f.ends_with(".bin"):
			continue
		var im := f.trim_prefix(OGE.AD + "_").get_slice("_", 0)
		var k: Dictionary = Kayit.Okuma.new(OGE.AD, im, true).kayit()
		var l: Array = k.get("k", [])
		if l.is_empty() or l[0][0] != "oz" or l[0][1] != "BoxShape3D" or not (l[0][2] as Dictionary).values().any(func(v: Variant) -> bool: return v is Array and v.size() == 1 and v[0] is Vector3 and (v[0] as Vector3).is_equal_approx(kutu) or v is Vector3 and (v as Vector3).is_equal_approx(kutu)):
			continue
		print("KAYITBAK %s zaman=%d kaynak=%d dugum=%d" % [im, FileAccess.get_modified_time(Kayit.DIR + f), l.size(), (k["d"] as Array).size()])
		for i in l.size():
			var e: Array = l[i]
			if e[0] == "oz":
				for a: String in e[2]:
					if a == "_surfaces":
						for y: Dictionary in e[2][a]:
							print("BAK %s kaynak %d yuz %s" % [im, i, y.keys().map(func(q: String) -> String: return "%s=%s" % [q, OGE._ozet([y[q]]).left(8)])])
					else:
						print("BAK %s kaynak %d %s %s=%s" % [im, i, e[1], a, str(e[2][a]).left(300)])
			else:
				print("BAK %s kaynak %d %s" % [im, i, str(e).left(300)])
		for i in (k["d"] as Array).size():
			print("BAK %s dugum %d %s" % [im, i, str(k["d"][i]).left(400)])
		if OS.get_environment("FARK") != "":
			for i in l.size():
				if l[i][0] == "oz" and (l[i][2] as Dictionary).has("_surfaces"):
					for j in (l[i][2]["_surfaces"] as Array).size():
						ilk.get_or_add([i, j], []).append([im, l[i][2]["_surfaces"][j]])
	for y: Array in ilk:
		var a: Dictionary = ilk[y][0][1]
		for t: Array in ilk[y].slice(1):
			for q: String in a:
				if q == "material" or not a[q] is PackedByteArray or a[q] == t[1].get(q):
					continue
				var fark := {}
				var adim: int = (a[q] as PackedByteArray).size() / int(a["vertex_count"])
				for b in (a[q] as PackedByteArray).size():
					if a[q][b] != t[1][q][b]:
						fark.get_or_add(b / adim, []).append([b % adim, a[q][b], t[1][q][b]])
				print("KAYITFARK kaynak=%s %s ~ %s %s kose=%d adim=%d bicim=%d farkli_kose=%d ornek=%s" % [y, ilk[y][0][0], t[0], q, a["vertex_count"], adim, a["format"], fark.size(),
					fark.keys().slice(0, 6).map(func(n: int) -> String: return "%d:%s" % [n, fark[n]])])
	print("KAYITBAK bitti")
	get_tree().quit()

extends RefCounted
## ORDUGAH3: 10, 10l ve 10a'nın çekim senaryoları art arda tek koşuda (kuyruk ortak); süre dolunca kalan bölüm sonraki koşuya kalır.
const SIRA := [["10", "ord3_10", {}], ["10a", "ord3_10a", {9: "9.5", 6: "6b.1", 4: "4b.1"}], ["10l", "ord3_10l", {9: "9.7"}]]

func k(o, _ch, _pl) -> void:
	var kok: String = o.yer
	var iste := OS.get_environment("ORD3")
	if iste == "10" and OS.get_environment("ORD3P") == "2":      # kısa parça: kalan sürede 10a da çekilir
		iste = "10,10a,10l"
	# "10,10a": yalnız bu bölümler (ilki --bolum ile açılan olmalı)
	var sira := SIRA.filter(func(s): return iste == "" or s[0] in iste.split(","))
	if iste != "":      # sıra ORD3'teki gibi
		sira.sort_custom(func(a, b): return iste.split(",").find(a[0]) < iste.split(",").find(b[0]))
	for i in sira.size():
		var s: Array = sira[i]
		if i > 0 or str(s[0]) != str(o.ch.get("chapter_no") if o.ch.get("chapter_no") != null else s[0]):
			await o.yeni(s[0], s[2])
		o.yer = kok.path_join("a" + str(s[0]))
		o.n = 0
		DirAccess.make_dir_recursive_absolute(o.yer)
		var g := GDScript.new()
		g.source_code = FileAccess.get_file_as_string("C:/oyun/ot/tests/_cevre/%s.gd" % s[1])
		if g.reload() != OK:
			print("DO SENARYO BOZUK ", s[1])
			continue
		await g.new().k(o, o.ch, o.pl)
		print("DO BOLUM BITTI %s t=%.0f" % [s[0], o.t])

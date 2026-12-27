extends RefCounted
## DOSYA VAR MI (ortak parça): oyunun içindeki (res://) dosya için ResourceLoader.exists ile aynı cevap, ama klasör bir kez listelenip
## akılda tutulur. exists her soruşta diske gidiyor (0,3-0,7 ms): bölüm numarası soran her yazı 27-54 kez sorup 17 ms, Bölümler sayfası
## 1,5 sn tutuyordu. Yalnız sahne, resim, ses gibi oyunla gelen dosyalar için; oyun sırasında yazılan (user://) dosyaya sorulmaz.
##   const DosyaVar := preload("res://scripts/veri/dosya_var.gd")        if DosyaVar.var_mi("res://scenes/chapter17o.tscn"): …

static var _klasor := {}      # klasör → {dosya adı: true}


static func var_mi(yol: String) -> bool:
	var k := yol.get_base_dir()
	if not _klasor.has(k):
		var adlar := {}
		for f in DirAccess.get_files_at(k):      # pakette "a.jpg.import", "b.tscn.remap" diye durur
			adlar[f.trim_suffix(".import").trim_suffix(".remap")] = true
		_klasor[k] = adlar
	return (_klasor[k] as Dictionary).has(yol.get_file())

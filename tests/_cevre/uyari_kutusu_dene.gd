extends Node
## Ekran ortası uyarısının (Hud.set_qte) kutusu ilk kareden doğru boyda mı:  bassiz.sh res://tests/_cevre/uyari_kutusu_dene.tscn
## Oyunun kendi uyarıları sırayla verilir (en uzunları da). Kutu, yazının satır sayısı kadar yüksektir; göründüğü hiçbir karede
## bundan uzun (boş pano) değildir. Uyarılar art arda gelir: kısadan uzuna, uzundan kısaya geçişte de geçerli.


func _ready() -> void:
	var h := Hud.new()
	add_child(h)
	await get_tree().process_frame
	var hata := 0
	for a: String in ["YUKARIDAN TAŞ! Dur! (W'yi bırak / S ile in)", "E", "UI_TRESPASS_CAUGHT", "Dur!", "UI_HINT35O_BEAM", "UI_TRESPASS_WARN"]:
		h.set_qte(tr(a))
		var en := 0.0
		for k in 6:
			if h._qte.modulate.a > 0.0:
				en = maxf(en, h._qte.size.y)
			await get_tree().process_frame
		var q: Label = h._qte
		var satir := q.get_line_count()
		var olmali := maxf(60.0, satir * q.get_line_height() + q.get_theme_stylebox("normal").get_minimum_size().y)
		var tamam: bool = q.modulate.a == 1.0 and absf(q.size.y - olmali) < 14.0 and en > 20.0 and en <= olmali + 14.0
		hata += 0 if tamam else 1
		print("  %s %d satır, boy en çok %.0f, oturunca %.0f, olması gereken %.0f, gen %.0f: %s" % ["tamam" if tamam else "HATA ", satir, en, q.size.y, olmali, q.size.x, a])
	print("UYARIKUTUSU AUTOTEST %s hata=%d" % ["PASS" if hata == 0 else "FAIL", hata])
	get_tree().quit()

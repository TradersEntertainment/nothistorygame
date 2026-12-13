extends SceneTree
## G33: tools/agiz/hizala.py'nin ikili vizem çizelgesini (vizem_<dil>.bin) oyunun yükleyebildiği sıkıştırılmış kaynağa
## çevirir: assets/audio/voice/vizem_<dil>.res (Resource, "vizem" metası = PackedByteArray). Dışa aktarım yalnız
## kaynakları paketler (export_filter = all_resources): düz .bin pakete girmezdi.
## Kullanım: godot --headless --path . --script res://tools/agiz/res_yaz.gd -- /ara/çıktı/dizini


func _init() -> void:
	var kaynak := "/tmp/agiz"
	for a in OS.get_cmdline_user_args():
		kaynak = a
	for dil in ["tr", "en"]:
		var yol := kaynak.path_join("vizem_%s.bin" % dil)
		if not FileAccess.file_exists(yol):
			print("VIZEMRES dil=%s YOK %s" % [dil, yol])
			continue
		var b := FileAccess.get_file_as_bytes(yol)
		var r := Resource.new()
		r.set_meta("vizem", b)
		var hedef := "res://assets/audio/voice/vizem_%s.res" % dil
		var e := ResourceSaver.save(r, hedef, ResourceSaver.FLAG_COMPRESS)
		var t0 := Time.get_ticks_usec()
		var geri := ResourceLoader.load(hedef, "", ResourceLoader.CACHE_MODE_IGNORE) as Resource
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var ayni: bool = geri != null and geri.get_meta("vizem") == b
		print("VIZEMRES dil=%s bayt=%d dosya=%d hata=%d geri_okuma=%s yukleme_ms=%.1f" % [dil, b.size(),
			FileAccess.get_file_as_bytes(hedef).size(), e, str(ayni), ms])
	quit()

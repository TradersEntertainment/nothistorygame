extends SceneTree
## uygula.gd -- <liste.txt> : listedeki her satır "mp3 yolu|mp3str yolu": oyunun içe aktarılmış ses dosyasını tazeler (md5 dosyasıyla), sonra vizem .res
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var n := 0
	var h := 0
	for l in FileAccess.get_file_as_string(a[0]).split("\n", false):
		var p := l.strip_edges().split("|")
		var b := FileAccess.get_file_as_bytes(p[0])
		var s := AudioStreamMP3.new()
		s.data = b
		s.loop = false
		var e := ResourceSaver.save(s, p[1])
		if e != OK or s.get_length() < 0.05:
			h += 1
			print("UYGULA HATA ", e, " ", p[0], " ", s.get_length())
			continue
		var f := FileAccess.open(p[1].get_basename() + ".md5", FileAccess.WRITE)
		f.store_string("source_md5=\"%s\"\ndest_md5=\"%s\"\n\n" % [FileAccess.get_md5(p[0]), FileAccess.get_md5(p[1])])
		n += 1
	print("UYGULA mp3 tamam=%d hata=%d" % [n, h])
	if a.size() > 2:
		var r := Resource.new()
		r.set_meta("vizem", FileAccess.get_file_as_bytes(a[1]))
		print("UYGULA vizem hata=", ResourceSaver.save(r, a[2], ResourceSaver.FLAG_COMPRESS))
	quit()

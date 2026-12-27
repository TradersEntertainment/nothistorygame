extends RefCounted
## ASCI 44: oyun alanının altındaki dünya arazisi bölüm açılırken hazır olsun. IstDunya parçaları önce kaba (48 m hücre)
## kurulur, sonra karelere yayılarak inceltilir: 7. ve 11. bölümde ilk ~20 sn boyunca kaba ağın üçgenleri düz ordugâhın
## yarım metre üstünden geçiyor, oturan askerleri beline kadar gömüyordu. Burada yalnız oyun alanına değen parçalar yükleme
## sırasında, istenecek ayrıntıda kurulur; ötesi eskisi gibi sonradan incelir. GDERI_ISTYER0=1: eskisi.

static func hazirla(yerel: Rect2) -> void:
	if OS.has_environment("GDERI_ISTYER0") or not IstBaglama.aktif():
		return
	var d := IstBaglama.dunya
	if d == null or not is_instance_valid(d):
		return
	var t0 := Time.get_ticks_msec()
	var r := IstBaglama.v2_rect(yerel)
	var c := r.get_center()
	var p := Vector3(c.x, IstBaglama.xf.origin.y, c.y)
	var n := 0
	for k: Vector2i in d._chunks:
		if not d._rect(k).intersects(r):
			continue
		var l: int = d._istenen_lod(k, p, -1)
		if d._chunks[k]["lod"] == l:
			continue
		var job: Dictionary = d._is_baslat(k, l)
		while not d._is_ilerle(job, Time.get_ticks_usec() + 60000):
			LoadingScreen.nabiz("ist_yer")
		n += 1
	print("ISTYER parca=%d ms=%d" % [n, Time.get_ticks_msec() - t0])

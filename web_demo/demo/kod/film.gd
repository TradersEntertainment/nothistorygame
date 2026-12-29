class_name Film
extends RefCounted
## FİLM ŞERİDİ (sınama): bir olaydan sonra arka arkaya kare alır; hareketli işe (yıkılma, dökülme, koşu) yan yana bakmak için.
##   Film.belki(d, "atis1_isabet")      # adreste ?film=atis1_isabet:0.15:16 varsa 0,15 sn arayla 16 kare: <onad>_atis1_isabet_00.jpg …
## Kare almak zaman yer: sayfa "--fixed-fps 30" ile açılırsa her kare 1/30 sn sayılır, şerit gerçek hızı gösterir. Yayında bir şey yapmaz.

static func belki(d: Demo, ad: String) -> void:
	if not KareGonder.acik():
		return
	var p := d.kopru.param("film").split(":")
	if p.size() < 3 or p[0] != ad:
		return
	var ara := p[1].to_float()
	var t := ara
	for i in p[2].to_int():
		while t < ara:
			await d.get_tree().process_frame
			t += d.get_process_delta_time() / maxf(Engine.time_scale, 0.05)
		t -= ara
		await KareGonder.cek(d, "%s_%02d" % [ad, i])

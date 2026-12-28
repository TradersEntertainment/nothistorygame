extends RefCounted
## KARE PAYI (ortak parça): oyun sürerken yapılan uzun arama ya da kurma işini karelere böler; tek karede hepsi birden yapılınca oyun
## takılıyor (26'da sur dibine koşan askere yer aramak tek karede 300 ms'yi buluyordu).
##   const KarePayi := preload("res://scripts/veri/kare_payi.gd")
##   var pay := KarePayi.new()               bir karede en çok 2,5 ms
##   for …:
##       if pay.doldu():
##           await pay.nefes()               sonraki kareye geçer; oyun duraklatılmışsa sürene dek bekler
##           if not is_inside_tree(): return
## İşi yapan kod yalnız sırayı bekler: sonucu ve kuralları değişmez. Bekleme sırasında dünya değişebilir, son denetim (yer boş mu,
## görülüyor mu) kullanmadan hemen önce yinelenir. Görüntüsüz botta da böler: sıra oyundakiyle aynı olsun.

var us := 2500
var _t := 0


func _init(en_cok_us := 2500) -> void:
	us = en_cok_us
	_t = Time.get_ticks_usec()


func doldu() -> bool:
	return Time.get_ticks_usec() - _t > us


func nefes() -> void:
	var agac := Engine.get_main_loop() as SceneTree
	await agac.process_frame
	while agac.paused:
		await agac.process_frame
	_t = Time.get_ticks_usec()

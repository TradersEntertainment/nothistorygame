extends RefCounted
## Bölüm 8y, 4b, 4a ve 9'u oyuncu gibi baştan sona yürür, kare alır; 8y ve 4b'de kapı kapanırken bilerek geri döner.
## Koşu: UZUN=1 SURE=2100 bash C:/oyun/arac/sehir_oyna.sh 8y C:/oyun/ot/tests/_cevre/sehir3_hepsi.gd <etiket>
## Tek bölüm için aynı komuta o bölümün dosyası verilir (sehir3_8y.gd, sehir3_4b.gd…).
const SIRA := [["8y", 560.0], ["4b", 330.0], ["4a", 260.0], ["9_theodoros", 330.0], ["9_kapi", 360.0]]      # dosya, en çok süre (sn)


func _kos(o, yol: String, b: Array) -> void:
	await o.alt(yol)
	b[0] = true


func k(o, _ch, _pl):
	# Koşuda oyun saati ses saatinden hızlı akıyor: sözler gerçeğin 1,5-2 katı sürüyordu
	GameState.settings["voice_speed"] = 1.7
	for a in SIRA:
		var b := [false]
		_kos(o, "res://tests/_cevre/sehir3_%s.gd" % a[0], b)
		await o.kadar(func(): return b[0], a[1])
		if not b[0]:
			print("DO YARIM ", a[0])

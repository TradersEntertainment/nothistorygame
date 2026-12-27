extends "res://tests/_cevre/fetih_oyna.gd"
## fetih_oyna.gd'nin görüntüsüz provası: aynı senaryo, aynı tuşlar; kare yerine adı yazılır. Senaryonun mantığı kuyruğa girmeden denenir:
##   UZUN=1 SURE=600 bassiz.sh res://tests/_cevre/kapak_aday.tscn --bolum=N --bekle=1 --kodbekle=9999 '--kod=load("res://tests/_cevre/fetih_sessiz.gd").new().basla(ch, pl, "senaryo.gd", "klasör")'


func kare(ad: String) -> void:
	n += 1
	if ad != film_ad:
		print("FO KARE %s evre=%s t=%.1f" % [ad, ch.get("phase") if is_instance_valid(ch) else "", t])

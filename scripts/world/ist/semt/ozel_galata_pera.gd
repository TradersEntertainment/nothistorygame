extends RefCounted
## Pera yamacı: çarşı düzlüğünden Haliç'e inen dimdik basamaklı sokak; bitişik evler her adımda bir kat aşağıda, küçük bahçe duvarları, incir, dut, asılı çamaşır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const SEMT := "Galata (Pera)"
const PARCA := ["ceneviz_evi_a", "ceneviz_evi_b", "ceneviz_evi_c", "ceneviz_evi_d", "ev_9_sira", "ev_44_sira", "ev_56_sira", "galata_duvar", "yol_yokus25_a", "yol_ara25_a", "incir_a", "dut_a", "asma_a", "kiyi_dip31_a", "carsi_asili_kumas", "esya_kup_dik", "esya_sepet_a"]
const EV := ["ceneviz_evi_c", "ceneviz_evi_b", "ceneviz_evi_d", "ceneviz_evi_a"]
const YOL := [Vector2(-124.0, -573.6), Vector2(-120.1, -572.9), Vector2(-113.2, -571.8), Vector2(-106.5, -570.1), Vector2(-101.2, -565.0), Vector2(-104.8, -558.8), Vector2(-109.2, -553.3), Vector2(-113.3, -547.6)]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 79)
	_basamak(d, YOL)
	# kuzey yanda beş, güney yanda dört ev: cepheler sokağa, tabanlar kademe kademe
	d.sira([YOL[0], YOL[1], YOL[2], YOL[3]], EV, 1, {"cek": 2.6, "bosluk": [0.0, 0.15], "bas": 3.0})
	d.sira([Vector2(-114.6, -572.0), YOL[3]], EV, -1, {"cek": 2.6, "bosluk": [0.0, 0.15]})
	d.sira([Vector2(-102.4, -563.0), YOL[5], YOL[6], YOL[7]], EV, -1, {"cek": 2.4, "bosluk": [0.0, 0.3], "bas": 1.0})
	d.duvar([Vector2(-98.0, -561.0), Vector2(-103.0, -553.6), Vector2(-107.6, -548.0)], ["galata_duvar"], 6.0)
	d.bitki("incir", -98.2, -556.4)
	d.bitki("dut", -121.6, -560.6, {"olcek": 0.9})
	d.bitki("incir", -100.4, -574.0, {"olcek": 0.8})
	d.bitir(ebeveyn)


## Dimdik sokak: 2,5 m'lik kısa basamaklı karolar (5 m'lik karo bu eğimde taş taşına binerdi)
static func _basamak(d: Diz, P: Array) -> void:
	for i in P.size() - 1:
		var a: Vector2 = P[i]
		var b: Vector2 = P[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 2.4))
		for k in n:
			d.sokak([a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n)], "basamak")

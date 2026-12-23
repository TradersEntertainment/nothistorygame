extends RefCounted
## Pantokrator (Zeyrek): payandalı dev istinat duvarının üstünde teras, yan yana üç kilise (yer kaydında: pantokrator_v2), uzun hastane kanadı,
## taş döşeli teras, çınarlı dik yokuş ve basamaklar; kapıya çakılı bildiri. Yeni duvar ve kanat boş arsadadır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const SEMT := "Pantokrator"
const PARCA := ["kiyi_dip31_a", "kiyi_ust31", "ev_50_sira", "ev_55_sira", "ev_56_sira", "ev_44_sira", "cinar_a", "yol_avlu25", "yol_ara25_a", "yol_yokus25_a", "su_cesme_a", "saray_avlu24", "saray_sutun30_a", "saray_avlu24_uc"]
const EK := {"carp": "ekle"}


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 53)
	d.sokaklar(-708.0, -495.0, 78.0, "ara", {"seyrek": 0.04})
	# kilisenin bugünkü katıdan taşan iki ucu
	d.kati("pantokrator_v2", -726.1, -497.15, 0.0, 12.0, Vector3(5.05, 9.7, 21.0))
	d.kati("pantokrator_v2", -691.4, -497.15, 0.0, 12.0, Vector3(3.55, 9.0, 21.0))
	# teras döşemesi
	d.meydan(-708.0, -472.5, 40.0, 10.0, 0.0, {"seyrek": 0.1})
	d.meydan(-689.0, -496.0, 7.5, 34.0, 0.0, {"seyrek": 0.1})
	d.meydan(-706.0, -514.0, 36.0, 5.0, 0.0, {"seyrek": 0.12})
	# doğu ve kuzey istinat duvarı: payandalar 5 m'de bir
	var D := [Vector2(-671.5, -510.6), Vector2(-671.5, -497.0)]
	var IST := {"carp": "ekle", "kimlik": "Pantokrator_istinat"}
	d.tas_duvar(D, 4.2, 1.0, IST)
	d.tas_duvar([Vector2(-682.0, -521.4), Vector2(-694.0, -528.5)], 4.4, 1.0, IST)
	for v: Array in [[-670.8, -509.6, 0.0], [-670.8, -504.0, 0.0], [-670.8, -498.4, 0.0], [-683.0, -522.4, 59.0], [-688.2, -525.4, 59.0], [-693.2, -528.3, 59.0]]:
		var u := Vector2(sin(deg_to_rad(v[2] + 90.0)), cos(deg_to_rad(v[2] + 90.0)))
		d.tas_duvar([Vector2(v[0], v[1]), Vector2(v[0], v[1]) + u * 1.4], 3.4, 1.2, IST)
	# hastane kanadı: terasın doğu kenarında uzun, kemerli yüzü avluya
	for i in 4:
		d.ev(["ev_50_sira", "ev_55_sira"][i % 2], -679.6, -508.0 + i * 6.05, 270.0, {"carp": "ekle", "kimlik": "Pantokrator_kanat", "olcek": Vector3(1.0, 1.05 if i % 2 == 0 else 0.92, 0.85)})
	for i in 10:
		d.koy("saray_avlu24", -683.55, -508.6 + i * 2.4, 270.0, {"olcek": Vector3(1, 0.62, 0.8), "y": 12.3})
	for i in 11:
		d.koy("saray_sutun30_a", -686.35, -511.0 + i * 2.4, 270.0, {"olcek": Vector3(0.62, 0.62, 0.62), "y": 12.3})
	# çınarlar, çeşme, bildiri tahtası önünde boşluk
	for v: Vector2 in [Vector2(-733.0, -515.0), Vector2(-718.0, -526.5), Vector2(-700.0, -524.0), Vector2(-736.5, -497.0), Vector2(-727.0, -468.0), Vector2(-699.0, -461.5), Vector2(-683.5, -532.5)]:
		d.bitki("cinar", v.x, v.y, {"olcek": 0.9})
	d.koy("su_cesme_a", -729.5, -471.5, 45.0, EK)
	# yokuş: kuzeyden terasa basamak
	d.sokak([Vector2(-705.0, -536.0), Vector2(-699.5, -528.0), Vector2(-697.5, -517.0)], "basamak", {"serit": 2})
	d.serp(["ot_a", "ot_c", "ot_b", "papatya"], -735.0, -506.0, 9.0, 40, 0.8)
	d.serp(["ot_a", "ot_c", "ot_kuru"], -674.0, -520.0, 5.0, 16, 0.7)
	d.serp(["esya_kup_a", "esya_sepet_a", "esya_cuval_a", "esya_tas_d"], -688.0, -484.0, 3.0, 7, 1.0)
	d.bitir(ebeveyn)

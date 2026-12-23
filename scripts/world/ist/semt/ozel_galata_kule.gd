extends RefCounted
## Galata Kulesi'nin dibi: batıdan kuleye çıkan basamaklı yokuş, iki yanında dar yüksek İtalyan evleri; kulenin güneyinde küçük taş meydan, kuyu, tek servi, asma.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const GIZLE := ["meydan_10", "meydan_14", "meydan_17"]          # eski turuncu kuyu ve çeşmeler: yerlerine aynı boyda kit kuyusu
const SEMT := "Galata (Pera)"
const PARCA := ["ceneviz_evi_a", "ceneviz_evi_b", "ceneviz_evi_c", "ceneviz_evi_d", "galata_doseme", "galata_sokak", "galata_duvar", "galata_istinat", "su_kuyu_b", "su_kuyu_c", "servi_a", "asma_a", "yol_yokus25_a", "yol_avlu25", "yol_ara25_a", "kiyi_dip31_a",
	"galata_yuk_b", "esya_kup_dik", "esya_mesale_ayak", "incir_a"]
const EV := ["ceneviz_evi_d", "ceneviz_evi_c", "ceneviz_evi_a", "ceneviz_evi_b"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 67)
	d.sira([Vector2(-212.8, -640.2), Vector2(-207.1, -645.1), Vector2(-199.0, -651.6)], EV, 1, {"cek": 2.9, "bosluk": [0.0, 0.2]})
	d.sira([Vector2(-210.4, -642.3), Vector2(-207.1, -645.1), Vector2(-202.6, -648.8)], EV, -1, {"cek": 2.9, "bosluk": [0.0, 0.2], "en_cok": 1})
	# güneydeki küçük meydan
	d.meydan(-184.5, -647.6, 20.0, 7.5, 0.0, {"seyrek": 0.06})
	d.koy("galata_doseme", -181.0, -645.4, 3.0, {"egik": true, "dy": 0.1})
	d.koy("galata_doseme", -189.5, -650.4, 90.0, {"egik": true, "dy": 0.1})
	d.bitki("servi", -199.6, -642.6, {"olcek": 1.05})
	for q: Array in [["esya_kup_dik", -196.0, -643.9, 0.0], ["esya_kup_dik", -196.8, -643.6, 80.0], ["galata_yuk_b", -170.4, -650.6, 95.0], ["esya_mesale_ayak", -172.8, -654.4, 0.0]]:
		d.koy(q[0], q[1], q[2], q[3])
	# ana sokağın kuzey yarısı: batı yanda iki ev, doğuda Ceneviz evinin güneyinde üç cephe
	d.ev("ceneviz_evi_a", -192.4, -639.6, 90.0)
	d.ev("ceneviz_evi_d", -192.4, -633.4, 90.0)
	d.sira([Vector2(-182.6, -619.0), Vector2(-180.4, -610.8), Vector2(-175.2, -600.1), Vector2(-172.0, -593.4)], EV, 1, {"cek": 3.4, "bosluk": [0.1, 0.4], "en_cok": 3})
	for q: Array in [["su_kuyu_b", -180.9, -647.7, 17.0], ["su_kuyu_c", -204.9, -618.6, 107.0], ["su_kuyu_b", -191.9, -664.1, 17.0]]:
		d.koy(q[0], q[1], q[2], q[3])
	d.bitki("asma", -188.6, -643.6, {"don": 90.0})
	d.bitir(ebeveyn)

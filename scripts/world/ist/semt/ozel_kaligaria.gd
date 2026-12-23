extends RefCounted
## Kaligaria (Eğrikapı içi): sura tırmanan dar sokağın ucunda Tekfur Sarayı'nın üç katlı desenli cephesi; moloz ve ahşap evler, çizmeci tezgâhları
## (ip ip çizme, gergide deri), sur dibinde lağım ağzı ve toprak yığını. Boş arsaya ikinci bir ara sokak açılır (yalnız --semt-arsa).
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const M := preload("res://scripts/world/ist/semt/s2_manastir.gd")
const SEMT := "Kaligaria"
const PARCA := ["saray_cephe25_a", "saray_cephe25_b", "saray_cephe25_c", "saray_cephe25_kapi", "saray_cephe_uc", "saray_govde25", "ev_9_sira", "ev_13_sira", "ev_31_dukkan", "ev_44_sira", "ev_50_sira",
	"ev_55_sira", "ev_56_sira", "carsi_asili_carik", "carsi_tezgah20_b", "carsi_tente24_d", "bostan_gubre", "esya_kiris_a", "yol_ara25_a", "yol_yokus25_a"]
const EV := {"carp": "ekle"}
## Tekfur (kuzeybati_saray.gd): gövdenin ortası, kotu, yönü
const TEKFUR := Vector2(-1167.25, -989.45)
const TY := 13.33
const TDON := -20.0


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 11)
	d.sokaklar(-1160.0, -948.0, 46.0, "ara", {"seyrek": 0.03})
	_saray(d)
	_evler(d)
	_carikci(d)
	_lagim(d)
	d.bitir(ebeveyn)


static func _saray(d: Diz) -> void:
	var kat := ["saray_cephe25_a", "saray_cephe25_kapi", "saray_cephe25_c", "saray_cephe25_b"]
	for i in 4:
		var p := M.w(TEKFUR, TDON, -5.0 + 2.5 * i, 2.9)
		d.koy(kat[i], p.x, p.y, TDON, {"y": TY})
		d.koy("saray_govde25", p.x, p.y, TDON, {"y": TY, "olcek": Vector3(1, 1, 0.8)})
	for s: float in [-1.0, 1.0]:
		var p := M.w(TEKFUR, TDON, 5.0 * s, 2.9)
		d.koy("saray_cephe_uc", p.x, p.y, TDON, {"y": TY})


static func _evler(d: Diz) -> void:
	# sokağın iki yanı: surdan uzak yan dolu, sur yanı seyrek
	var P := [Vector2(-1160.0, -929.0), Vector2(-1160.0, -974.0)]
	d.sira(P, ["ev_55_sira", "ev_9_sira", "ev_44_sira", "ev_13_sira", "ev_31_dukkan", "ev_56_sira"], -1, {"cek": 2.3, "bas": 1.0, "son": 2.0, "atla": [[13.0, 17.2]], "ev": EV})
	d.sira(P, ["ev_50_sira", "ev_9_sira"], 1, {"cek": 2.3, "bas": 9.0, "son": 10.0, "atla": [[17.0, 29.0]], "ev": EV})
	# yeni ara sokak: doğuya, arsanın içine
	var A := [Vector2(-1158.0, -944.1), Vector2(-1140.0, -943.4), Vector2(-1121.0, -938.0)]
	d.sokak(A, "ara", {"serit": 1, "seyrek": 0.06})
	d.sira(A, ["ev_44_sira", "ev_9_sira", "ev_13_sira", "ev_50_sira"], 1, {"cek": 1.7, "bas": 13.0, "son": 6.5, "ev": EV})
	d.sira(A, ["ev_13_sira", "ev_55_sira", "ev_9_sira", "ev_49_firin"], -1, {"cek": 1.7, "bas": 13.0, "ev": EV})


static func _carikci(d: Diz) -> void:
	# sur yanındaki boşlukta çizmeci tezgâhları: tente altında ip ip çizme
	for i in 3:
		var z := -948.5 - i * 3.1
		d.koy("carsi_tente24_d", -1164.4, z, 90.0)
		d.koy("carsi_tezgah20_b", -1164.0, z, 90.0)
		for k in 5:
			d.koy("carsi_asili_carik", -1163.05, z - 0.95 + k * 0.47, 90.0, {"dy": 2.12})
	for z: float in [-951.0, -946.2]:
		d.koy("esya_sepet_a", -1162.6, z, 20.0)
	d.tas_duvar([Vector2(-1165.0, -946.4), Vector2(-1165.0, -957.6)], 2.6, 0.5, {"carp": "ekle"})
	d.serp(["esya_cuval_a", "esya_tahta_b", "esya_kup_a", "esya_tas_d"], -1158.4, -958.0, 1.2, 4, 0.8)


static func _lagim(d: Diz) -> void:
	# Grant'ın karşı lağımı: sarayın dibinde ağız, yanında taşınan toprak
	d.koy("bostan_gubre", -1156.6, -977.5, 30.0, {"olcek": 1.15, "carp": "ekle"})
	d.koy("bostan_gubre", -1153.6, -975.0, 130.0, {"olcek": 0.8, "carp": "ekle"})
	for q: Array in [[-1159.6, -979.6, 80.0], [-1159.0, -978.4, 95.0], [-1157.5, -973.6, 10.0]]:
		d.koy("esya_kiris_a", q[0], q[1], q[2])
	d.koy("esya_araba_a", -1155.2, -971.8, 300.0, {"carp": "ekle"})
	d.serp(["esya_sepet_b", "esya_cuval_c", "esya_tahta_a", "esya_tas_e", "esya_tas_d"], -1157.5, -975.5, 3.2, 12, 0.7)

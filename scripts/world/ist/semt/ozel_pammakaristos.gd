extends RefCounted
## Pammakaristos: setin ucunda iki ayrı kubbe kümesi; işleyen kadınlar manastırı: beyaz badanalı hücre sırası, düzgün taş avlu, asma çardağı, arı kovanları;
## dışarıda erik ve asma setleri, meydanda Petra yedeğinin atları ve arabaları. Kilise yer kaydındadır (yer_s2b: pammakaristos).
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const M := preload("res://scripts/world/ist/semt/s2_manastir.gd")
const SEMT := "Pammakaristos"
const PARCA := ["kiyi_dip31_a", "kiyi_ust31", "yol_avlu25", "servi_a", "asma_a", "ev_13_sira", "ev_50_sira", "bag_kuru60_a", "esya_araba_a", "erik_a", "yol_ara25_a", "su_kuyu_a"]
const C := Vector2(-990.9, -818.3)
const DON := -95.0
const Y := 11.04


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 37)
	M.kur(d, C, DON, Y, {"hucre": ["ev_13_sira"], "ton": 0.72, "seyrek": 0.08, "servi": [[13.6, 20.6], [-13.6, 20.6]]})
	var P := func(x: float, z: float) -> Vector2: return M.w(C, DON, x, z)
	# avlu: kuyu, kovan sırası, asma çardağı
	var p: Vector2 = P.call(9.5, 15.5)
	d.koy("su_kuyu_a", p.x, p.y, DON, {"carp": "ekle"})
	for i in 6:
		p = P.call(-15.6, -14.0 + i * 1.5)
		d.koy("esya_tahta_a", p.x, p.y, DON + 90.0, {"dy": 0.25})
		d.koy("esya_sepet_b", p.x, p.y, 40.0 * i, {"dy": 0.27, "olcek": 1.25, "golge": false})
	for z: float in [-6.0, 0.0, 12.0]:
		p = P.call(15.2, z)
		d.bitki("asma", p.x, p.y, {"don": DON - 90.0})
	# batı ve güney yamacı: kuru duvarlı setlerde erik ve asma
	for q: Array in [[Vector2(-1036.0, -846.0), Vector2(-1026.0, -848.0), Vector2(-1019.0, -851.5)], [Vector2(-1037.0, -812.0), Vector2(-1027.0, -806.5), Vector2(-1020.0, -801.0)],
			[Vector2(-996.0, -787.0), Vector2(-984.0, -788.5), Vector2(-974.0, -787.5)]]:
		d.duvar(q, ["bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_yikik"], 6.0, {"carp": "ekle"})
	for v: Vector2 in [Vector2(-1031, -842), Vector2(-1025, -843.5), Vector2(-1034, -851), Vector2(-1027, -854), Vector2(-1019, -857), Vector2(-1034, -806), Vector2(-1028, -801), Vector2(-1033, -817),
			Vector2(-990, -783), Vector2(-983, -782), Vector2(-976, -782.5), Vector2(-986, -776)]:
		d.bitki("erik", v.x, v.y)
	for v: Vector2 in [Vector2(-1038, -820), Vector2(-1036, -826), Vector2(-1030, -812), Vector2(-994, -781.5), Vector2(-980, -777)]:
		d.bitki("asma", v.x, v.y)
	# yedek kuvvet: kapının önündeki düzlükte ve güney meydanında atlar, arabalar, yem
	d.sokaklar(-1020.0, -815.0, 34.0, "ara", {"seyrek": 0.05})
	d.sokaklar(-1003.0, -778.0, 20.0, "ara", {"seyrek": 0.05})
	for q: Array in [[-1021.5, -811.5, 100.0, "dur", 0], [-1021.8, -808.8, 95.0, "otla", 1], [-1022.0, -806.0, 80.0, "dur", 2], [-1012.0, -783.5, 200.0, "otla", 3], [-1009.4, -782.0, 190.0, "dur", 0]]:
		d.hayvan("at", q[0], q[1], q[2], q[3], q[4])
	d.koy("esya_araba_a", -1019.6, -834.0, 150.0, {"carp": "ekle"})
	d.koy("esya_araba_a", -1012.0, -778.5, 40.0, {"carp": "ekle"})
	d.serp(["esya_cuval_a", "esya_cuval_b", "esya_sepet_a", "esya_kup_a"], -1019.0, -836.5, 2.0, 6, 0.8)
	d.serp(["ot_a", "papatya", "ot_c", "gelincik"], -1031.0, -836.0, 12.0, 50, 0.9)
	d.serp(["ot_a", "papatya", "ot_c", "gelincik"], -985.0, -782.0, 12.0, 50, 0.9)
	d.bitir(ebeveyn)

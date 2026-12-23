extends RefCounted
## HALİÇ UCU (y3): Kydaris ile Barbyses'in buluştuğu sazlık. Beş işaret: kıvrılan iki dere, düz sazlık · tek su değirmeni, kırık köprü ayağı ·
## çamur, ıslak çayır · at ve koyun otlatan çoban · kamış, söğüt, kavak.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kz := preload("res://scripts/world/ist/semt/s2_kuzey.gd")
const SEMT := "Eyüp bağları"
const PARCA := ["kosmidion_kapi", "kosmidion_sur", "bostan_dolap", "ev_13_sira", "uskudar_ek_b", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_ust31", "enkaz_ara19_a", "bag_dalcit30", "zeytin_a", "ihlamur_a", "dut_a", "ot_a_a", "ot_b_a", "ot_d_a", "ot_kuru_a", "cali_a", "papatya_a", "galata_kayik", "rumeli_kalas", "uskudar_kiyi"]
const DERE_A := [Vector2(-1043, -2198), Vector2(-1039, -2212), Vector2(-1046, -2226), Vector2(-1040, -2242), Vector2(-1049, -2258), Vector2(-1044, -2276)]     # Kydaris
const DERE_B := [Vector2(-963, -2158), Vector2(-958, -2172), Vector2(-966, -2186), Vector2(-958, -2200), Vector2(-964, -2216), Vector2(-954, -2232), Vector2(-958, -2250)]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kz.karsi_temizle(ebeveyn, [[-1005, -2195, 95], [-1040, -2250, 50]])
	var d := Kz.diz(SEMT, 71)
	var a_ := PackedVector2Array(DERE_A)
	var b_ := PackedVector2Array(DERE_B)
	Kz.boya(ebeveyn, "UcuZemin", Rect2(-1090, -2290, 175, 165), func(x: float, z: float) -> Array:
		var y := Kz.h(x, z)
		var g := Kz.gur(x, z, 12.0)
		var g2 := Kz.gur(x + 30.0, z, 4.0)
		var cam := (1.0 - smoothstep(0.5, 1.7, y + 0.5 * g)) * smoothstep(-0.9, -0.1, y)
		cam = maxf(cam, maxf(Kz.serit(x, z, a_, 2.0 + 0.8 * g, 2.6), Kz.serit(x, z, b_, 2.0 + 0.8 * g, 2.6)))
		var cay := (1.0 - smoothstep(3.2, 5.4, y + g)) * smoothstep(-0.2, 0.6, y)
		var c := Color("4c6b2c").lerp(Color("6f8038"), 0.5 + 0.5 * g2).lerp(Color("493f2e").lerp(Color("5f5139"), 0.5 + 0.5 * g2), cam)
		return [c, maxf(cam, cay * 0.9)], {"ciplak": 0.2})
	Kz.dere(ebeveyn, a_, 3.4)
	Kz.dere(ebeveyn, b_, 2.8)
	# sazlık: iki dere ağzı, dil kıyısı
	for q: Array in [[[Vector2(-1066, -2190), Vector2(-1056, -2202), Vector2(-1040, -2207), Vector2(-1022, -2202), Vector2(-1012, -2190), Vector2(-1008, -2176)], 4.5, 300], [[Vector2(-1003, -2166), Vector2(-990, -2160), Vector2(-978, -2164), Vector2(-966, -2168), Vector2(-952, -2166), Vector2(-944, -2156)], 4.0, 260],
			[DERE_A, 3.2, 120], [DERE_B, 3.0, 130], [[Vector2(-1072, -2180), Vector2(-1073, -2160), Vector2(-1072, -2135)], 2.4, 80]]:
		Kz.kamis(d, PackedVector2Array(q[0]), q[1], q[2], 4.6, 0.4)
	# değirmen: dilin doğusunda, dere kıyısında; çark, savak kalasları, sundurma
	d.ev("ev_13_sira", -971.5, -2196.0, 95.0, {"kimlik": "Degirmen"})
	d.ev("ev_13_sira", -972.0, -2201.2, 95.0, {"kimlik": "Degirmen"})
	d.koy("uskudar_ek_b", -977.0, -2206.0, 180.0, {"otur": "min"})
	var cy := Kz.h(-960.3, -2197.0)
	Kz.cark(ebeveyn, Vector3(-960.3, cy + 1.95, -2197.0), 0.0, 2.15, 1.2)
	# çarkın odası: evden dereye uzanan taş ayak; savak oluğu
	for z: float in [-2199.6, -2194.4]:
		d.tas_duvar([Vector2(-964.6, z), Vector2(-962.6, z)], 1.7, 0.6, {"kimlik": "Degirmen"})
		Kz.uc(d, Vector2(-962.6, z), Vector2.RIGHT, 1.7, 0.6, "Degirmen")
	for i in 7:
		var p: Vector2 = d._nokta(DERE_B, 27.0 + i * 1.9)
		d.koy("rumeli_kalas", p.x - 3.6, p.y, 95.0, {"dy": 0.9})
	d.duvar([Vector2(-978, -2190), Vector2(-986, -2194), Vector2(-987, -2205), Vector2(-980, -2212)], ["bag_dalcit30"], 3.0)
	# kırık köprü: iki ayak ve kıyı duvarı; batı kolunun üstünde
	for q: Array in [[-1062.0, -2176.0, 4.2, 3.4], [-1050.0, -2174.5, 3.0, 3.6], [-1034.0, -2172.5, 1.5, 3.4], [-1019.0, -2170.5, 2.6, 3.4]]:
		var c := Vector2(q[0], q[1])
		var u := Vector2(cos(0.13), sin(0.13))
		var v := Vector2(-u.y, u.x)
		var e: float = q[3] * 0.5
		var P := [c - u * e * 0.7 - v * 2.4, c + u * e * 0.7 - v * 2.4, c + u * e * 0.7 + v * 2.4, c - u * e * 0.7 + v * 2.4, c - u * e * 0.7 - v * 2.4]
		var dip := minf(Kz.h(c.x, c.y), 0.0) - 0.5
		var bas: int = d.govde.size()
		d.tas_duvar(P, float(q[2]) - dip, 0.7, {"y": dip})
		Kz.suda(d, bas)
		d.koy("enkaz_ara19_a", c.x, c.y, 20.0, {"y": float(q[2]) - 0.1, "olcek": Vector3(1.5, 1.0, 2.2)})
		d.koy("enkaz_ara19_a", c.x + 0.4, c.y + 1.4, 110.0, {"y": float(q[2]) - 0.15, "olcek": Vector3(1.5, 1.0, 1.6)})
	# ayakta kalan tek göz (iki ayağın arasında kırık kemer) ve kıyı ayağının üstünde duvar artığı
	d.koy("kosmidion_kapi", -1042.0, -2173.5, -7.4, {"y": -1.5, "olcek": Vector3(2.0, 1.15, 3.0), "su": true})
	d.koy("kosmidion_sur", -1064.5, -2176.4, 172.6, {"y": 3.2, "olcek": Vector3(0.62, 0.5, 2.2), "su": true})
	d.koy("kosmidion_sur", -1018.0, -2170.3, -7.4, {"y": 1.6, "olcek": Vector3(0.5, 0.45, 2.2), "su": true})
	d.koy("uskudar_kiyi", -1020.0, -2183.0, 200.0, {"olcek": 0.8})
	d.koy("galata_kayik", -1010.5, -2172.5, 30.0, {"dy": 0.28, "carp": "ekle", "su": true})
	# söğüt (dere boyu), kavak sırası
	for p: Array in [[-1050, -2219, 1.5], [-1034, -2224, 1.35], [-1053, -2243, 1.4], [-1033, -2236, 1.3], [-971, -2178, 1.5], [-950, -2192, 1.35], [-970, -2222, 1.45], [-948, -2219, 1.3], [-1000, -2186, 1.4], [-1052, -2266, 1.3]]:
		d.bitki("zeytin", p[0], p[1], {"olcek": p[2]})
	for i in 9:
		d.koy("ihlamur_a" if i % 2 == 0 else "ihlamur_b", -1016.0 + i * 5.2, -2226.0 - 1.4 * i + d.r.randf_range(-0.8, 0.8), i * 47.0, {"olcek": Vector3(0.36, d.r.randf_range(1.25, 1.5), 0.36), "dy": -0.1, "ton": d.r.randf_range(0.5, 0.9)})
	d.serp(["ot_a", "ot_b", "ot_d", "papatya", "ot_b"], -1000.0, -2205.0, 42.0, 420, 0.9)
	d.serp(["cali", "dut", "cali"], -1000.0, -2250.0, 40.0, 16, 5.0)
	Kz.hayvan(ebeveyn, "at", [[-1006, -2208, 60], [-1002, -2211, 100], [-1011, -2213, 320], [-998, -2204, 200]], {"poz": "otla"})
	Kz.hayvan(ebeveyn, "koyun", [[-990, -2214, 30], [-988, -2217, 80], [-993, -2218, 200], [-985, -2214, 310], [-995, -2214, 140], [-983, -2219, 250], [-987, -2221, 10], [-991, -2222, 60], [-997, -2219, 170], [-980, -2216, 90]], {"poz": "otla"})
	d.bitir(ebeveyn)

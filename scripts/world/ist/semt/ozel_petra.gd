extends RefCounted
## Petra: çıplak kaya setlerin üstünde uzun duvarlı büyük manastır; kilise, hastane kanadı, kayaya oyulmuş basamak, setlerde bağ ve badem.
## Kilise (petra_prodromos) yer kaydındadır; duvar ve kanat boş arsadadır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kz := preload("res://scripts/world/ist/semt/s2_kuzey.gd")
const SEMT := "Petra"
const PARCA := ["ev_50_sira", "ev_13_sira", "kiyi_dip31_a", "kiyi_ust31", "kiyi_deniz_kaya50_a", "kiyi_deniz_kaya50_b", "asma_a", "asma_b", "badem_a", "bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_c", "bag_kuru60_yikik", "yol_yokus25_a", "yol_ara25_a"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 23)
	d.sokaklar(-1078.0, -1060.0, 70.0, "ara", {"seyrek": 0.05})
	var ek := {"carp": "ekle", "kimlik": "Petra_duvar"}
	# manastır duvarı: güneyde uzun yüz, doğuda köşe, kuzeyde set
	for q: Array in [[Vector2(-1104.0, -1057.2), Vector2(-1093.4, -1057.2)], [Vector2(-1090.0, -1057.2), Vector2(-1078.5, -1057.2)], [Vector2(-1078.5, -1057.2), Vector2(-1068.8, -1062.0)],
			[Vector2(-1068.8, -1062.0), Vector2(-1068.8, -1086.0)], [Vector2(-1104.0, -1057.2), Vector2(-1104.0, -1086.0)], [Vector2(-1104.0, -1086.0), Vector2(-1068.8, -1086.0)]]:
		d.tas_duvar(q, 2.7, 0.7, ek)
	for x: float in [-1093.6, -1089.8]:
		d.tas_duvar([Vector2(x, -1056.4), Vector2(x, -1058.0)], 4.0, 0.9, ek)
	# hastane kanadı ve hücreler
	for i in 4:
		d.ev(["ev_50_sira", "ev_13_sira"][i % 2], -1100.6 + i * 5.7, -1080.9, 0.0, {"carp": "ekle", "kimlik": "Petra_hastane", "olcek": Vector3(0.95 if i % 2 == 0 else 1.1, 1.0, 0.72)})
	for i in 2:
		d.ev("ev_50_sira", -1099.2, -1063.8 - i * 6.1, 90.0, {"carp": "ekle", "kimlik": "Petra_hucre", "olcek": Vector3(1.0, 0.9, 0.7)})
	d.meydan(-1091.6, -1066.0, 8.0, 15.0, 0.0, {"seyrek": 0.12})
	d.meydan(-1091.6, -1053.6, 10.0, 5.0, 0.0, {"seyrek": 0.1})
	# kuzeydeki kaya setler: üç kademe; dibinde çıplak kaya, üstünde kuru taş duvar, sette alçak asma ve badem
	Kz.boya(ebeveyn, "PetraToprak", Rect2(-1108, -1111, 42, 24), func(x: float, z: float) -> Array:
		var ic := smoothstep(-1106.0, -1103.0, x) * (1.0 - smoothstep(-1071.0, -1068.0, x)) * smoothstep(-1109.0, -1106.5, z) * (1.0 - smoothstep(-1089.5, -1088.0, z))
		var c := Color("8a6a48").lerp(Color("a58a60"), clampf(0.5 + 0.5 * Kz.gur(x, z, 5.0), 0.0, 1.0)).lerp(Color("6f7440"), clampf(0.55 * Kz.gur(x, z, 3.0), 0.0, 0.45))
		return [c, ic * 0.9], {"ciplak": 0.6, "y": 0.1})
	for k in 3:
		var z := -1091.0 - k * 6.0
		var L: Array = []
		for i in 6:
			L.append(Vector2(-1103.0 + i * 6.4 + k * 0.8, z + 0.7 * sin(i * 1.3 + k)))
		d.duvar(L, ["bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_c", "bag_kuru60_a", "bag_kuru60_yikik"], 6.0, {"kimlik": "Petra_kaya", "carp": "ekle"})
		for i in 9:                                           # kaya: duvarın kuzey dibinden taşar, boyları düzensiz
			if (i * 5 + k * 3) % 7 < 5:
				var x := -1102.0 + i * 3.7 + k * 0.8
				d.koy(["kiyi_deniz_kaya50_a", "kiyi_deniz_kaya50_b"][(i + k) % 2], x, z - 0.55 + 0.7 * sin(x * 0.2 + k), 180.0 + d.r.randf_range(-16, 16), {"olcek": Vector3(d.r.randf_range(0.75, 1.25), d.r.randf_range(0.9, 1.7), 0.75), "dy": 0.25, "ton": d.r.randf_range(0.1, 0.45)})
		for s in 2:
			var x := -1100.6 + s * 1.2
			while x < -1072.0:
				if d.r.randf() > 0.12:
					d.koy("asma_a" if d.r.randf() < 0.5 else "asma_b", x, z - 2.9 - s * 1.7, d.r.randf_range(-6, 6), {"olcek": Vector3(0.62, d.r.randf_range(0.44, 0.54), 0.36), "dy": -0.06, "ton": d.r.randf_range(0.25, 0.85)})
				x += 3.55
		d.bitki("badem", -1098.0 + k * 9.0, z - 1.9)
		d.bitki("badem", -1077.0 + k * 1.5, z - 2.2)
	for p: Vector2 in [Vector2(-1066.0, -1078.0), Vector2(-1100.0, -1050.5), Vector2(-1065.6, -1066.0)]:
		d.bitki("badem", p.x, p.y)
	for p: Vector2 in [Vector2(-1096.0, -1060.5), Vector2(-1073.0, -1066.0), Vector2(-1073.0, -1079.0)]:
		d.bitki("servi", p.x, p.y)
	# oyma basamak: doğu duvarının dışından setlere iner
	d.sokak([Vector2(-1066.4, -1060.0), Vector2(-1066.4, -1088.0), Vector2(-1069.0, -1104.0)], "basamak")
	d.serp(["ot_a", "ot_kuru", "papatya", "cali", "ot_c"], -1083.0, -1098.0, 14.0, 60, 0.9)
	d.serp(["ot_a", "ot_kuru", "papatya"], -1098.0, -1051.0, 5.0, 16, 0.8)
	d.bitir(ebeveyn)

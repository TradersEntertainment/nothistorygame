extends RefCounted
## Petra: çıplak kaya setlerin üstünde uzun duvarlı büyük manastır; kilise, hastane kanadı, kayaya oyulmuş basamak, setlerde bağ ve badem.
## Eski küçük kilisenin (petra) çarpışması kalır; yeni duvar ve kanat boş arsadadır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const SEMT := "Petra"
const PARCA := ["kilise_hac", "ev_50_sira", "ev_13_sira", "kiyi_dip31_a", "kiyi_ust31", "kiyi_deniz_kaya50_a", "kiyi_deniz_kaya50_b", "asma_a", "badem_a", "bag_kuru60_a", "yol_yokus25_a", "yol_ara25_a"]
const GIZLE := ["petra"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 23)
	d.sokaklar(-1078.0, -1050.0, 34.0, "ara", {"seyrek": 0.05})
	var ek := {"carp": "ekle"}
	# kilise: eski ayak izinin üstünde
	d.koy("kilise_hac", -1084.0, -1068.2, 270.0, {"olcek": 0.78})
	# manastır duvarı: güneyde uzun yüz, doğuda köşe, kuzeyde set
	for q: Array in [[Vector2(-1104.0, -1057.2), Vector2(-1093.4, -1057.2)], [Vector2(-1090.0, -1057.2), Vector2(-1078.5, -1057.2)], [Vector2(-1078.5, -1057.2), Vector2(-1068.8, -1062.0)],
			[Vector2(-1068.8, -1062.0), Vector2(-1068.8, -1086.0)], [Vector2(-1104.0, -1057.2), Vector2(-1104.0, -1086.0)], [Vector2(-1104.0, -1086.0), Vector2(-1068.8, -1086.0)]]:
		d.tas_duvar(q, 3.4, 0.7, ek)
	for x: float in [-1093.6, -1089.8]:
		d.tas_duvar([Vector2(x, -1056.4), Vector2(x, -1058.0)], 4.6, 0.9, ek)
	# hastane kanadı ve hücreler
	for i in 4:
		d.ev(["ev_50_sira", "ev_13_sira"][i % 2], -1100.6 + i * 5.7, -1081.4, 0.0, {"carp": "ekle", "olcek": Vector3(0.95 if i % 2 == 0 else 1.1, 1.0, 0.72)})
	for i in 2:
		d.ev("ev_50_sira", -1099.6, -1063.4 - i * 6.2, 90.0, {"carp": "ekle", "olcek": Vector3(1.0, 0.9, 0.7)})
	d.meydan(-1091.6, -1066.0, 8.0, 15.0, 0.0, {"seyrek": 0.12})
	d.meydan(-1091.6, -1053.6, 10.0, 5.0, 0.0, {"seyrek": 0.1})
	# kuzeydeki kaya setler: kademe kademe bağ, badem
	for k in 3:
		var z := -1090.4 - k * 5.2
		for i in 5:
			var x := -1093.0 + i * 5.0 + k * 1.6
			d.koy(["kiyi_deniz_kaya50_a", "kiyi_deniz_kaya50_b"][(i + k) % 2], x, z, 180.0 + (i % 3 - 1) * 9.0, {"olcek": Vector3(1.05, 1.0 + 0.25 * ((i * 2 + k) % 3), 0.8), "dy": 0.3, "carp": "ekle"})
			if (i + k) % 4 != 3:
				d.bitki("asma", x + 1.2, z - 3.6, {"don": 0.0, "olcek": 0.8})
			else:
				d.bitki("badem", x + 1.0, z - 3.4)
	for p: Vector2 in [Vector2(-1097.0, -1100.0), Vector2(-1071.5, -1090.5), Vector2(-1066.0, -1078.0), Vector2(-1100.0, -1050.5), Vector2(-1065.6, -1066.0)]:
		d.bitki("badem", p.x, p.y)
	for p: Vector2 in [Vector2(-1096.0, -1060.5), Vector2(-1073.0, -1066.0), Vector2(-1073.0, -1079.0)]:
		d.bitki("servi", p.x, p.y)
	# oyma basamak: doğu duvarının dışından setlere iner
	d.sokak([Vector2(-1066.4, -1060.0), Vector2(-1066.4, -1088.0), Vector2(-1069.0, -1104.0)], "basamak")
	d.serp(["ot_a", "ot_kuru", "papatya", "cali", "ot_c"], -1083.0, -1098.0, 14.0, 60, 0.9)
	d.serp(["ot_a", "ot_kuru", "papatya"], -1098.0, -1051.0, 5.0, 16, 0.8)
	d.bitir(ebeveyn)

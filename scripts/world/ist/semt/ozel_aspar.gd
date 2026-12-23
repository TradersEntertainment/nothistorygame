extends RefCounted
## Aspar sarnıcı: kare çukur (gövdesi kemer.gd): sağlam taş-tuğla duvar içinde meyve bahçesi; ortada tek patika, çiçekte erik, kiraz, badem; bahçıvan kulübeleri
## ve koyun sürüsü. Kenarında harap konak duvarları, rüzgârlı sırtta çınar. Eski çizim gizlenir, çarpışması kalır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const SEMT := "Aspar"
const PARCA := ["kiyi_dip31_a", "kiyi_ust31", "erik_a", "kiraz_a", "badem_a", "ayva_a", "cinar_a", "bostan_kulube", "koy_kerpic", "kiyi_basamak20", "bag_kuru60_yikik", "yol_ara25_a", "bostan_kuyu"]
const GIZLE := ["aspar"]
const C := Vector2(-946.8, -670.2)
const Y := 19.74


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 41)
	var q := {"carp": "yok", "y": Y}
	# duvarın orta çizgisi (4 m kalın, 4,5 m boy): kare çukur
	d.tas_duvar([C + Vector2(-23.8, -36.2), C + Vector2(23.8, -36.2)], 4.5, 4.0, q)
	d.tas_duvar([C + Vector2(-23.8, 36.2), C + Vector2(23.8, 36.2)], 4.5, 4.0, q)
	d.tas_duvar([C + Vector2(-23.8, -38.2), C + Vector2(-23.8, 38.2)], 4.5, 4.0, q)
	d.tas_duvar([C + Vector2(23.8, -38.2), C + Vector2(23.8, 38.2)], 4.5, 4.0, q)
	# iniş (eski basamağın yeri) ve tek patika
	d.koy("kiyi_basamak20", C.x - 10.9, C.y + 27.6, 180.0, {"y": Y + 0.1, "olcek": Vector3(1.05, 1.05, 1.1)})
	d.koy("kiyi_basamak20", C.x - 10.9, C.y + 31.2, 180.0, {"y": Y + 2.3, "olcek": Vector3(1.05, 1.05, 1.1)})
	d.sokak([C + Vector2(-10.9, 26.0), C + Vector2(-6.0, 12.0), C + Vector2(-5.0, -12.0), C + Vector2(-2.0, -33.0)], "toprak", {"serit": 1})
	# meyve sıraları: çiçekte erik ve kiraz, arada ayva
	for i in 7:
		for k in 9:
			var x := -19.0 + i * 5.9 + (k % 2) * 0.8
			var z := -31.0 + k * 7.2
			if absf(x + 5.5 - z * 0.06) < 3.0 or (x > -4.0 and x < 6.0 and absf(z) < 14.0) or (x < -7.0 and z > 22.0):
				continue
			d.bitki(["erik", "badem", "kiraz", "erik", "ayva"][(i * 2 + k) % 5], C.x + x, C.y + z)
	# eski kulübe kutularının yeri
	d.koy("bostan_kulube", C.x + 1.0, C.y - 2.0, 200.0, {"y": Y, "olcek": Vector3(1.05, 1.15, 1.25)})
	d.koy("bostan_kulube", C.x + 0.5, C.y - 10.2, 160.0, {"y": Y, "olcek": Vector3(1.0, 1.15, 1.2)})
	d.koy("bostan_kulube", C.x - 5.4, C.y + 0.6, 90.0, {"y": Y, "olcek": Vector3(1.0, 1.15, 1.2)})
	d.koy("bostan_kuyu", C.x + 4.4, C.y - 8.2, 0.0, {"y": Y})
	d.suru("koyun", C.x + 11.0, C.y + 12.0, 7.0, 13, 40.0)
	d.serp(["ot_a", "ot_c", "papatya", "ot_b", "gelincik"], C.x, C.y, 24.0, 170, 1.0)
	d.serp(["esya_sepet_a", "esya_kup_a", "esya_sepet_b"], C.x + 2.0, C.y + 2.0, 3.0, 5, 0.8)
	# harap konaklar: batıda ve doğuda ayakta kalmış duvarlar
	for v: Array in [[Vector2(-1000.0, -646.0), Vector2(-988.0, -646.0), 5.2], [Vector2(-1000.0, -646.0), Vector2(-1000.0, -655.0), 3.6], [Vector2(-988.0, -646.0), Vector2(-988.0, -651.0), 2.4],
			[Vector2(-932.0, -720.0), Vector2(-921.5, -720.0), 4.6], [Vector2(-921.5, -720.0), Vector2(-921.5, -712.5), 3.0]]:
		d.tas_duvar([v[0], v[1]], v[2], 0.7, {"carp": "ekle"})
	for v: Array in [[-995.0, -652.0, 40.0], [-991.5, -655.5, 100.0], [-927.0, -716.0, 20.0]]:
		d.koy("bag_kuru60_yikik", v[0], v[1], v[2], {"carp": "ekle"})
	for v: Vector2 in [Vector2(-981.5, -655.0), Vector2(-984.0, -662.5), Vector2(-914.0, -690.0), Vector2(-940.0, -714.5)]:
		d.bitki("cinar", v.x, v.y, {"olcek": 0.85})
	d.serp(["ot_kuru", "ot_a", "cali", "gelincik"], -990.0, -654.0, 9.0, 40, 0.9)
	d.sokaklar(C.x, C.y, 52.0, "ara", {"seyrek": 0.06})
	d.bitir(ebeveyn)

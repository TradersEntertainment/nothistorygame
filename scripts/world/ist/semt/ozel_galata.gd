extends RefCounted
## Galata iskelesi: surun önünde taş rıhtım (P14 rıhtımının güvertesiyle bir kotta), denize bakan iki ambar, iki yuvarlak kuleli deniz kapısı,
## ayaklı ahşap vinçler, yanaşık karakalar, balya ve fıçı kümeleri. Bitki yok. Eski loca ve ambar çizimleri kapanır (suyun içindeydiler), katıları surun dibinde kalır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Galata iskelesi"
const PARCA := ["zincir_12m", "galata_rihtim_yuk", "uskudar_cekek", "esya_kup_dik", "kiyi_ust31", "galata_istinat", "galata_ambar", "galata_sur_kapi", "galata_vinc", "galata_tekne", "galata_kayik", "galata_yuk_a", "galata_yuk_b", "kiyi_karaka", "kiyi_karaka_gecit", "kiyi_karaka_palamar",
	"kiyi_baba_b", "kiyi_kog", "galata_doseme", "rumeli_tambur", "kiyi_karaka_yelken_sarili", "kiyi_kog_yelken_sarili", "kiyi_midye60"]
const GIZLE := ["galata_loca", "galata_ambar"]
const Y := 1.2                      # P14 rıhtımının güvertesi
const X0 := -186.0
const X1 := -122.0
const KIYI := -515.3                # rıhtımın güney kenarı; X −184,4…−148,4 arasında P14 rıhtımı öne uzanır


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 41)
	_rihtim(d)
	_yapilar(d)
	_gemiler(d)
	_yukler(d)
	_kastellion(d)
	d.bitir(ebeveyn)


static func _rihtim(d: Diz) -> void:
	var nx := roundi((X1 - X0) / 3.1)
	var w := (X1 - X0) / nx
	for i in nx:
		var x := X0 + (i + 0.5) * w
		for j in 7:
			d.dizim.append([{"id": "rihtim", "semt": SEMT, "parca": "kiyi_ust31", "k": 0, "ton": 0.35 + 0.3 * d.r.randf()},
				Transform3D(Basis(Vector3(w / 3.1, 0, 0), Vector3.UP, Vector3(0, 0, 1.0)), Vector3(x, Y - 0.012 * (d.r.randi() % 2), KIYI - j * 3.1))])
	# kenar duvarı: P14 istinadı suyun içine iner
	for q: Array in [[Vector2(-148.4, KIYI), Vector2(X1, KIYI), 0.0], [Vector2(X1, KIYI), Vector2(X1, KIYI - 21.0), 90.0], [Vector2(X0, KIYI - 21.0), Vector2(X0, KIYI), 270.0], [Vector2(X0, KIYI), Vector2(-184.4, KIYI), 0.0]]:
		var a: Vector2 = q[0]
		var b: Vector2 = q[1]
		var n := maxi(1, roundi(a.distance_to(b) / 6.0))
		for i in n:
			var p := a.lerp(b, (i + 0.5) / n)
			d.koy("galata_istinat", p.x, p.y, q[2], {"y": Y - 3.66, "olcek": Vector3(a.distance_to(b) / n / 6.0, 1, 1), "ton": 0.4})
			d.koy("kiyi_midye60", p.x, p.y, q[2], {"y": 0.0, "olcek": Vector3(a.distance_to(b) / n / 6.0, 1, 1)})
	if Diz.Bayrak.arsa_acik():                        # yeni katı yalnız --semt-arsa ile
		d.govde.append({"id": "galata_rihtim_doseme", "xf": Transform3D(Basis.IDENTITY, Vector3((X0 + X1) * 0.5, Y - 1.5, KIYI - 10.5)), "boy": Vector3(X1 - X0, 3.0, 21.0), "su": true})
	for x: float in [-145.0, -137.0, -129.0]:
		d.koy("kiyi_baba_b", x, KIYI - 0.7, 0.0, {"y": Y, "olcek": 1.3})
	for q: Array in [[-168.0, -517.5, 0.0], [-155.0, -518.0, 4.0], [-155.5, -522.5, 90.0], [-143.5, -520.5, 0.0]]:
		d.koy("galata_doseme", q[0], q[1], q[2], {"y": Y + 0.045})


static func _yapilar(d: Diz) -> void:
	d.koy("galata_ambar", -174.0, -524.6, 0.0, {"y": Y, "carp": "ekle", "su": true})
	d.koy("galata_ambar", -132.5, -523.0, 0.0, {"y": Y, "carp": "ekle", "su": true, "ton": 0.75})
	d.koy("galata_sur_kapi", -154.5, -528.0, 180.0, {"y": Y, "carp": "ekle", "su": true})
	d.koy("galata_vinc", -144.2, KIYI - 1.0, 0.0, {"y": Y, "carp": "ekle", "su": true})
	d.koy("galata_vinc", -172.0, -509.3, 0.0, {"y": Y, "carp": "ekle", "su": true})


static func _gemiler(d: Diz) -> void:
	for q: Array in [["kiyi_karaka", -134.2, -508.2, 90.0, 0.4], ["kiyi_karaka", -131.0, -494.6, 87.0, 0.6]]:
		d.koy(q[0], q[1], q[2], q[3], {"y": 0.0, "ton": q[4]})
		d.koy("kiyi_karaka_yelken_sarili", q[1], q[2], q[3], {"y": 0.0, "ton": q[4]})
	d.koy("galata_tekne", -171.8, -497.6, 2.0, {"y": 0.0})
	d.koy("galata_tekne", -161.0, -498.6, 183.0, {"y": 0.0, "ton": 0.7})
	d.koy("galata_kayik", -181.4, -503.5, 10.0, {"y": 0.0})
	d.koy("galata_kayik", -153.0, -502.0, 160.0, {"y": 0.0, "ton": 0.7})
	d.koy("galata_kayik", -188.6, -519.0, 0.0, {"y": 0.0, "ton": 0.3})


static func _yukler(d: Diz) -> void:
	for q: Array in [["galata_yuk_a", -161.8, -522.8, 20.0], ["galata_yuk_b", -163.2, -519.4, 95.0], ["galata_yuk_a", -147.0, -520.6, 160.0], ["galata_yuk_b", -144.6, -523.6, 10.0], ["galata_yuk_a", -142.4, -526.3, 80.0],
			["galata_yuk_b", -150.8, -517.0, 30.0], ["galata_yuk_a", -137.6, KIYI - 1.6, 4.0], ["galata_yuk_b", -130.0, KIYI - 1.4, 178.0], ["galata_yuk_a", -184.0, -519.5, 90.0], ["galata_yuk_b", -181.0, -517.4, 12.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"y": Y})
	for q: Array in [["rumeli_tambur", -147.0, -516.6, 0.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"y": Y + 0.95})


## Kastellion'un Haliç'e bakan dar taş rıhtımı (hisar yer kaydında: −103, −509; rıhtımı z −503…−497, üstü 0,4): halat, balya, bağlı kayıklar; batısında iskeleye bağlanan taş kol
static func _kastellion(d: Diz) -> void:
	for q: Array in [["galata_yuk_a", -113.6, -501.6, 172.0], ["galata_yuk_b", -92.4, -501.8, 8.0], ["s2_halat", -108.4, -499.0, 0.0], ["s2_halat", -97.6, -498.6, 60.0], ["s2_balya", -110.0, -501.9, 80.0], ["s2_fici", -95.4, -502.0, 0.0],
			["s2_fici", -94.6, -501.4, 50.0], ["esya_kup_dik", -89.6, -501.9, 0.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"y": 0.41})
	d.koy("galata_kayik", -112.0, -495.0, 88.0, {"y": 0.0, "ton": 0.4})
	d.koy("galata_kayik", -92.0, -494.8, 95.0, {"y": 0.0, "ton": 0.8})
	d.koy("kiyi_kog", -76.0, -512.0, 4.0, {"y": 0.0, "ton": 0.6})
	d.koy("kiyi_kog_yelken_sarili", -76.0, -512.0, 4.0, {"y": 0.0, "ton": 0.6})
	for i in 2:                                                   # Galata rıhtımından hisarın batı yüzüne taş kol
		d.koy("galata_istinat", -121.0, -520.0 - i * 5.0, 90.0 + 180.0 * i, {"y": Y - 3.66, "olcek": Vector3(0.9, 1, 1), "ton": 0.4})

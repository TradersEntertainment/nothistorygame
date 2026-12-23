extends RefCounted
## Ayakapı (Hagia Theodosia): hisar gibi yüksek taş setin üstünde kubbeli kilise, dört köşesinde payanda, dışında geniş merdiven; çevresinde kırmızı çiçekli bahçe
## (azizenin yortusunda kilise güllerle donanırdı). Eski yapının (gul) çizimi kalkar, çarpışma kutuları setin ve kilisenin içinde kalır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const SEMT := "Ayakapı"
const PARCA := ["kiyi_yuz31_a", "kiyi_yuz31_b", "kiyi_yuz31_c", "kiyi_yuz31_m", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_kose30_a", "kiyi_kose30_b", "kiyi_silme31", "kiyi_etek31", "kiyi_ust31", "kiyi_dis15_a", "kiyi_dis15_b", "kiyi_dis15_c", "kiyi_kapi_tek", "kiyi_kapi_uclu", "kiyi_kapi_mermer", "kiyi_kapi_orulu", "kiyi_gecit", "kiyi_kanat", "kiyi_rihtim60_a", "kiyi_rihtim60_b", "kiyi_rihtim60_c", "kiyi_rihtim60_d", "kiyi_baba_a", "kiyi_baba_b", "kiyi_halka", "kiyi_fener_basi", "kiyi_basamak20", "kiyi_midye60", "kiyi_camur60", "kiyi_gomulu60", "petrion_kilise", "galata_merdiven", "ev_55_sira", "ev_50_sira", "ev_9_sira", "yol_avlu25", "yol_ara25_a", "gelincik_a", "nar_a", "erguvan_a", "carsi_tezgah20_a", "carsi_tente24_a", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]
const GIZLE := ["gul"]
const M := Vector2(-746.9, -744.1)
const UST := 6.4                # setin üstü


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 2060)
	_taban(d)
	_bahce(d)
	_mahalle(d)
	d.sokaklar(-745.0, -735.0, 48.0, "ara", {"seyrek": 0.04})
	d.bitir(ebeveyn)


static func _taban(d: Diz) -> void:
	var s := Sur.new(529)
	var X := 17.4
	var Z := 17.0
	var y0 := 1.0
	var boy := UST - y0
	var cer := Transform3D(Basis.IDENTITY, Vector3(M.x, y0, M.y))
	for q: Array in [[Vector3(0, 0, Z * 0.5), 0.0, X], [Vector3(X * 0.5, 0, 0), 90.0, Z], [Vector3(0, 0, -Z * 0.5), 180.0, X], [Vector3(-X * 0.5, 0, 0), 270.0, Z]]:
		var c := cer * Transform3D(Basis(Vector3.UP, deg_to_rad(q[1])), q[0])
		s.yuz(c, float(q[2]) - 0.8, boy, {"dip": true})
		s.silme(c, q[2], boy - 0.12)
	s.kose(cer, X * 0.5, Z * 0.5, 0.0, boy)
	s.kose(cer, X * 0.5, -Z * 0.5, 90.0, boy)
	s.kose(cer, -X * 0.5, -Z * 0.5, 180.0, boy)
	s.kose(cer, -X * 0.5, Z * 0.5, 270.0, boy)
	s.ust(cer * Transform3D(Basis.IDENTITY, Vector3(0, 0, Z * 0.5)), X, boy, Z)
	# köşe payandaları: setten iki metre yüksek, hisar burcu gibi
	for q: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0]]:
		s.kule(Transform3D(Basis.IDENTITY, Vector3(M.x + q[0] * (X * 0.5 - 0.4), y0 - 0.4, M.y + q[1] * (Z * 0.5 - 0.4))), 3.4, 3.4, boy + 2.6, {"silme": boy + 0.4})
	d.dizim.append_array(s.dizim)
	d.koy("petrion_kilise", M.x + 0.6, M.y, 270.0, {"y": UST, "ton": 0.35, "olcek": 0.98})
	for q: Array in [["galata_merdiven", M.x - 8.8, M.y + 2.6, 270.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"y": UST - 4.05, "carp": "ekle"})


## Setin dibinde çiçekli bahçe: gelincik tarhı, nar, erguvan, defne; alçak çevre duvarı
static func _bahce(d: Diz) -> void:
	for q: Array in [[-731.0, -752.0], [-730.6, -746.0], [-731.0, -740.0], [-733.4, -734.0], [-741.0, -731.4], [-764.4, -757.0], [-760.6, -731.0]]:
		d.bitki(["erguvan", "nar", "erguvan", "nar"][d.r.randi() % 4], q[0], q[1], {"olcek": 0.85})
	for q: Array in [[-733.0, -748.0, 5.5, 46], [-734.0, -737.0, 5.0, 40], [-746.0, -731.6, 6.0, 40], [-761.0, -753.0, 5.0, 26]]:
		d.serp(["gelincik", "gelincik", "gelincik", "papatya", "ot_a"], q[0], q[1], q[2], q[3], 0.45, {"olcek": 1.25})
	for q: Array in [["servi", -729.6, -756.0], ["servi", -764.8, -731.0], ["defne", -757.4, -732.4], ["defne", -736.0, -755.4]]:
		d.bitki(q[0], q[1], q[2])
	d.tas_duvar([Vector2(-726.6, -755.0), Vector2(-726.4, -741.0), Vector2(-729.0, -731.8), Vector2(-737.4, -727.8)], 1.1, 0.5)


## Önündeki çiçek ve mum satıcıları, kuzey yakasında birkaç ev
static func _mahalle(d: Diz) -> void:
	d.meydan(-761.6, -741.4, 9.0, 12.0, 0.0, {"seyrek": 0.06})
	d.meydan(-751.0, -729.6, 12.0, 6.0, 0.0, {"seyrek": 0.06, "delik": 1.2})
	for q: Array in [[-764.8, -737.4, 90.0, "b"], [-765.0, -741.4, 90.0, "d"]]:
		d.koy("carsi_tezgah20_" + q[3], q[0], q[1], q[2], {"carp": "ekle", "egik": true})
		d.koy("carsi_tente24_a", q[0], q[1], q[2])
		d.koy("carsi_asili_mum", q[0] + 1.1, q[1] - 0.6, q[2], {"dy": 2.0})
		d.koy("carsi_asili_ot", q[0] + 1.1, q[1] + 0.5, q[2], {"dy": 2.05})
	for q: Array in [["ev_50_sira", -711.6, -745.6, 180.0], ["ev_55_sira", -705.6, -744.8, 180.0], ["ev_9_sira", -708.0, -722.4, 225.0], ["ev_50_sira", -715.4, -704.6, 135.0]]:
		d.ev(q[0], q[1], q[2], q[3])
	for q: Array in [["s2_kup_buyuk", -756.8, -733.4], ["esya_sepet_a", -763.2, -735.6], ["esya_sepet_b", -763.4, -743.2], ["s2_yuk_b", -720.8, -745.0]]:
		d.koy(q[0], q[1], q[2], 60.0)
	for q: Array in [["incir", -718.6, -738.4], ["dut", -704.0, -735.0], ["zeytin", -735.0, -704.0], ["asma", -711.0, -739.6]]:
		d.bitki(q[0], q[1], q[2])
	d.serp(["ot_a", "ot_b", "papatya", "gelincik"], -708.0, -736.0, 7.0, 22, 0.8)
	d.serp(["ot_a", "ot_b", "papatya", "ot_c"], -732.0, -704.0, 7.0, 22, 0.8)
	d.hayvan("esek", -759.6, -736.0, 330.0, "dur")
	d.suru("tavuk", -714.0, -738.6, 1.6, 4)

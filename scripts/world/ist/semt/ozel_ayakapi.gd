extends RefCounted
## Ayakapı (Hagia Theodosia): hisar gibi yüksek taş tabanlı kilise yer kaydından gelir (yer_s2b: gul → theodosia; kapısı kuzeyde, sura bakar).
## Bu betik çevresini kurar: kapı önünde taş avlu, dört yanında gül çalıları (azizenin yortusunda kilise güllerle donanırdı), mum ve ot satıcıları,
## sarmaşıklı bahçe duvarı.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Ayakapı"
const PARCA := ["defne_cali_a", "defne_cali_b", "sarmasik_a", "sarmasik_b", "ev_55_sira", "ev_50_sira", "ev_9_sira", "yol_avlu25", "gelincik_a", "nar_a", "carsi_tezgah20_a", "carsi_tente24_a", "carsi_asili_mum", "carsi_asili_ot",
	"galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]
const M := Vector2(-746.9, -744.1)          # kilisenin ortası; gövde x ±6,5, z −8,3 (kapı) … +6,8 (apsis)


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 2060)
	_avlu(d)
	_gulluk(d)
	_mahalle(d)
	d.bitir(ebeveyn)


## Kapı önü ve batı yanı: taş döşeme, mum ve ot satıcıları
static func _avlu(d: Diz) -> void:
	d.meydan(-750.0, -755.6, 18.0, 6.0, 0.0, {"seyrek": 0.06})
	d.meydan(-757.4, -744.6, 6.0, 15.0, 0.0, {"seyrek": 0.08})
	for q: Array in [[-756.9, -757.2, 20.0, "b"], [-756.0, -749.6, 270.0, "d"]]:
		var b := Basis(Vector3.UP, deg_to_rad(q[2]))
		d.koy("carsi_tezgah20_" + q[3], q[0], q[1], q[2], {"carp": "ekle", "egik": true, "kimlik": "Ayakapi_tezgah" + q[3]})
		d.koy("carsi_tente24_a", q[0], q[1], q[2], {"arsa": true})
		for k: Array in [["carsi_asili_mum", -0.6], ["carsi_asili_ot", 0.5]]:
			var w := b * Vector3(k[1], 0, 1.1)
			d.koy(k[0], q[0] + w.x, q[1] + w.z, q[2], {"dy": 2.0, "arsa": true})
	for q: Array in [["s2_kup_buyuk", -741.0, -752.8], ["s2_kup_kucuk", -740.4, -753.3], ["esya_sepet_a", -757.4, -748.0], ["esya_sepet_b", -755.0, -757.6], ["esya_sepet_a", -758.6, -755.4]]:
		d.koy(q[0], q[1], q[2], 60.0)


## Gül bahçesi: doğuda ve güneyde kademeli tarhlar, kapının iki yanında ikişer çalı, duvarda sarmaşık
static func _gulluk(d: Diz) -> void:
	for q: Array in [[-749.6, -753.4, 0.62], [-743.9, -753.4, 0.62], [-752.2, -753.3, 0.7], [-741.9, -754.8, 0.7], [-754.4, -751.6, 0.75], [-754.6, -746.2, 0.7], [-754.6, -742.4, 0.75], [-754.4, -739.0, 0.8]]:
		Kiyi.gul(d, q[0], q[1], q[2])
	for i in 5:
		for k in 3:
			Kiyi.gul(d, -737.6 + 2.7 * k + d.r.randf_range(-0.3, 0.3), -751.0 + 3.1 * i + d.r.randf_range(-0.3, 0.3), 0.72)
	for i in 6:
		Kiyi.gul(d, -752.6 + 2.5 * i + d.r.randf_range(-0.3, 0.3), -734.6 + 0.9 * (i % 2), 0.78)
	for q: Array in [[-763.0, -757.6], [-765.2, -754.8], [-761.6, -754.0], [-764.6, -751.4]]:
		Kiyi.gul(d, q[0], q[1], 0.72)
	for q: Array in [[-733.0, -744.0, 6.0, 34], [-746.0, -732.8, 5.5, 24], [-763.4, -754.6, 4.0, 16]]:
		d.serp(["gelincik", "papatya", "ot_a", "ot_b", "ot_a"], q[0], q[1], q[2], q[3], 0.6)
	for q: Array in [["sarmasik_a", M.x + 6.62, -746.2, 90.0], ["sarmasik_b", M.x + 6.62, -740.6, 90.0], ["sarmasik_b", M.x - 6.62, -741.4, 270.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"otur": "min"})
	for q: Array in [["servi", -758.8, -734.0], ["servi", -731.0, -731.6], ["defne", -729.6, -753.0], ["nar", -741.0, -730.6], ["nar", -757.0, -731.0]]:
		d.bitki(q[0], q[1], q[2])
	d.tas_duvar([Vector2(-727.4, -754.0), Vector2(-727.2, -741.0), Vector2(-729.6, -732.4), Vector2(-737.4, -728.4)], 1.1, 0.5)


## Doğudaki boş arsada birkaç ev
static func _mahalle(d: Diz) -> void:
	for q: Array in [["ev_50_sira", -715.4, -704.6, 135.0]]:
		d.ev(q[0], q[1], q[2], q[3])
	d.koy("s2_yuk_b", -720.8, -745.0, 60.0)
	for q: Array in [["incir", -718.6, -738.4], ["dut", -707.6, -738.0], ["zeytin", -735.0, -704.0]]:
		d.bitki(q[0], q[1], q[2])
	d.serp(["ot_a", "ot_b", "papatya", "gelincik"], -708.0, -736.0, 7.0, 22, 0.8)
	d.serp(["ot_a", "ot_b", "papatya", "ot_c"], -732.0, -704.0, 7.0, 22, 0.8)
	d.hayvan("esek", -760.0, -751.0, 330.0, "dur")
	d.suru("tavuk", -714.0, -738.6, 1.6, 4)

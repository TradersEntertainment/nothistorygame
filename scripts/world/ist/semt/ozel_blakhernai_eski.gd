extends RefCounted
## Blakhernai (bölüm 30 ve 30o, gece): surun ardındaki saray, avlusu ve sur ile saray arası. Sur, kuleler, yürüyüş yolu blak_set'in; çarpışma eski kutuların.
## Eski saray çizimi (BlakSaray) layers = 0 ile kapanır, çarpışması durur.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const B := preload("res://scripts/world/ist/semt/s2_blakhernai.gd")
const SEMT := "Blakhernai"
const DUNYA := "eski"
const BOLUM := ["30", "30o"]
const PARCA := ["saray_cephe25_a", "saray_cephe25_b", "saray_cephe25_c", "saray_cephe25_kapi", "saray_cephe_uc", "saray_govde25", "saray_govde_uc", "saray_avlu24", "saray_avlu24_uc",
	"saray_sutun30_a", "saray_sutun30_b", "saray_set", "saray_kandil", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_yuz31_a", "kiyi_yuz31_b", "kiyi_yuz31_c", "kiyi_yuz31_m", "kiyi_ust31", "kiyi_silme31",
	"kiyi_dis15_a", "kiyi_dis15_b", "kiyi_dis15_c", "kiyi_kose30_a", "kiyi_kose30_b", "kiyi_kapi_tek", "kiyi_gecit", "cati_cumba_konsol", "ev_44_sira", "ev31_sancak_kirmizi", "kiyi_karaka_sancak_venedik",
	"kiyi_karaka_flama_venedik", "carsi_revak_sutun_b", "enkaz_ara19_a", "enkaz_ara19_b", "enkaz_ara19_c", "enkaz_on45_a", "enkaz_kucuk14_a", "enkaz_kucuk14_b", "esya_dokuntu_a", "esya_dokuntu_b",
	"esya_tas_a", "esya_tas_c", "esya_tas_d", "esya_tas_e", "su_kuyu_a", "yol_avlu25",
	"meryem_ayazma", "su_ayazma_kurna", "dini_ikon_nisi", "kiyi_deniz_korkuluk50",
	"servi_a", "servi_b", "nar_a", "incir_a", "defne_cali_a", "defne_cali_b", "cali_a", "ot_a_a", "ot_b_a", "ot_c_a", "ot_d_a", "ot_kuru_a", "papatya_a", "gelincik_a", "kapari_a", "sarmasik_a", "sarmasik_b", "sur_dibi_a", "sur_dibi_b",
	"esya_is_a", "esya_is_b", "esya_is_c", "esya_isdil_a", "esya_isdil_b", "esya_isdil_c", "esya_ok_a", "esya_ok_b", "esya_cuval_a", "esya_sepet_a", "esya_kup_a", "yol_ara25_a", "yol_ara25_b", "yol_ara25_c", "yol_yokus25_a", "yol_yokus25_b", "yol_yokus25_c"]
const KILISE := Vector3(-34.0, 0.0, -34.0)


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var k: Node = ebeveyn
	while k != null and not k is Blachernae:
		k = k.get_parent()
	if k == null:
		return
	var eski := k.get_node_or_null("BlakSaray")
	if eski != null:
		_kapat(eski)
	var d := Diz.bolge(SEMT, "blachernae", 30)
	var s := Sur.new(31)
	var L := Transform3D.IDENTITY
	var N: Transform3D = d.taban
	B.saray(ebeveyn, d, s, L, N)
	B.cokuk_kanat(ebeveyn, d, L, N)
	B.revak(d, L)
	B.avlu(ebeveyn, d, s, L, N, 0.0)
	_sur_ici(ebeveyn, d, L, N)
	if Bayrak.arsa_acik():
		_kilise(ebeveyn, d, N)
	Kur.diz(ebeveyn, s.dizim)
	d.bitir(ebeveyn)


## Eski saray: bugünkü ve kare sonunda birleştirilen (blak_set.birlestir) ağlar
static func _kapat(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).layers = 0
	if not n.child_entered_tree.is_connected(_kapat):
		n.child_entered_tree.connect(_kapat)
	for c in n.get_children():
		_kapat(c)


## Surla saray arası: taş yol, Venedikli nöbet yeri, sancaklar, sur dibi otu
static func _sur_ici(ebeveyn: Node3D, d: Diz, L: Transform3D, N: Transform3D) -> void:
	d.meydan(0.0, -8.2, 30.0, 10.0, 0.0, {"seyrek": 0.16})
	for q: Array in [[6.0, -13.4, 170.0], [9.4, -13.0, 188.0], [-9.0, -13.6, 176.0]]:
		B.dugum(ebeveyn, B.sehpa(), null, N * B._d(q[2], q[0], 0.03, q[1]), "Sehpa")
	for x: float in [-3.4, 3.4]:
		B.sancak(ebeveyn, d, L, N, x, 0.0, -14.4, 20.0, "kiyi_karaka_sancak_venedik", 6.4)
	for q: Array in [["esya_cuval_a", 11.6, -14.2], ["esya_ok_a", 7.6, -11.6], ["esya_ok_b", -7.4, -12.2], ["esya_kup_a", -11.4, -14.4], ["esya_sepet_a", 12.6, -13.6]]:
		d.koy(q[0], q[1], q[2], 37.0 * float(q[1]))
	for q: Array in [[-21.0, -15.0, 1.0], [-24.6, -19.0, 1.1], [21.0, -15.6, 1.0], [24.0, -21.0, 1.1], [20.8, -33.0, 0.95], [-21.0, -41.0, 1.05], [-26.0, -26.0, 0.95], [27.0, -30.0, 1.0]]:
		d.bitki("servi", q[0], q[1], {"olcek": q[2]})
	for i in 14:
		var x := -56.0 + i * 8.0
		if x > -16.0 and x < -4.0:
			continue                                     # taş merdiven
		d.koy("sur_dibi_" + ("a" if i % 2 == 0 else "b"), x, -0.12, 180.0)
	for q: Array in [[-24.0, -8.0, 7.0, 26], [24.0, -8.0, 7.0, 26], [-38.0, -14.0, 7.0, 24], [38.0, -14.0, 7.0, 24], [24.0, -28.0, 6.0, 20], [-25.0, -34.0, 6.0, 20], [0.0, -50.0, 8.0, 22]]:
		d.serp(["ot_a_a", "ot_b_a", "ot_c_a", "ot_kuru_a", "ot_d_a", "cali_a"], q[0], q[1], q[2], q[3], 0.8)


## Yanmış Meryem kilisesinin dört duvarı ve kandilli ayazma: sarayın batısındaki boşlukta
static func _kilise(ebeveyn: Node3D, d: Diz, N: Transform3D) -> void:
	var c := B._d(-90.0, KILISE.x, KILISE.y, KILISE.z)
	B.meryem(ebeveyn, N * c)
	for q: Array in [[-2.5, -3.45, 5.0, 6.8, 9.6], [2.45, -3.45, 4.9, 6.8, 5.0], [-2.5, 3.5, 5.0, 6.8, 7.8], [2.5, 3.2, 5.0, 6.4, 3.9]]:
		d.govde.append({"id": "blak30_meryem_%d" % d.govde.size(), "xf": c * Transform3D(Basis.IDENTITY, Vector3(q[0], float(q[4]) * 0.5, q[1])), "boy": Vector3(q[2], q[4], q[3])})
	B.ayazma(ebeveyn, d, c, N * c, 0.0, false)
	for q: Array in [[8.4, -9.0, 1.05], [-8.6, 9.0, 0.95], [-9.0, -7.0, 1.1]]:
		var w := c * Vector3(q[0], 0, q[1])
		d.bitki("servi", w.x, w.z, {"olcek": q[2]})
	for q: Array in [[8.0, -5.0, 3.0, 12], [-8.0, 0.0, 3.2, 14], [0.0, 11.0, 3.4, 12]]:
		var w := c * Vector3(q[0], 0, q[1])
		d.serp(["ot_a_a", "ot_c_a", "ot_kuru_a", "cali_a"], w.x, w.z, q[2], q[3], 0.5)

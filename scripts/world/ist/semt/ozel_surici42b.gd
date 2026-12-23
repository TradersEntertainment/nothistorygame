extends RefCounted
## SUR İÇİ MEYDANI (Bölüm 42b), özel kurucu (kanca-1a, yazan S1 Kol B): iç surun 20 m gerisindeki talim meydanının çevresi.
## 42b'de şehir hiç kurulmaz (sur_set_sahne.gd); burası kendi küçük kurucusudur: sıkışmış toprak, okçu hedefi ve ardında ok
## tutan toprak set, samanlı köşe, bez barınaklar, meydanın ardında alçak köy damları, tek dut, seyrek ot.
## Bölüm çağırır (KANCA İSTEĞİ P6):
##   preload("res://scripts/world/ist/semt/ozel_surici42b.gd").meydan(self, yard)
## Yerler TrainingYard yerelinde: +z meydanın girişi (şehir yanı), −z iskele ve iç sur. Talim alanının içine (x ±12, z −15…13)
## hiçbir şey konmaz. Katı parça yalnız --semt-arsa=1 ile dizilir.
## `DUNYA` "kendi": SemtKur bu kurucuyu v2 şehrinde çağırmaz.

const O := preload("res://scripts/world/ist/semt/ozel_lykos.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")

const SEMT := "Sur içi meydanı"
const BOLUM := ["42b"]
const DUNYA := "kendi"
const PARCA := ["koy_kerpic", "koy_kerpic_yanik", "koy_samanlik", "koy_ahir", "koy_bagevi", "koy_agsirik", "bag_dalcit30", "bag_kuru60_a", "bag_kuru60_yikik", "dut_a",
	"ot_a_a", "ot_kuru_a", "ot_c_a", "esya_cuval_a", "esya_kup_dik", "esya_araba_a", "esya_sepet_a", "bostan_gubre", "su_kuyu_a", "incir_a", "badem_a", "servi_a", "esya_mesale_ayak"]

## Köy: [parça, x, z, dönüş°, katı, ölçek]
const KOY := [
	["koy_kerpic", -17.5, 27.0, 172.0, true], ["koy_samanlik", -8.2, 29.5, 190.0, true], ["koy_kerpic", 3.4, 31.0, 184.0, true], ["koy_ahir", 17.6, 28.4, 176.0, true],
	["koy_kerpic_yanik", 30.0, 24.0, 205.0, true], ["koy_bagevi", -29.5, 21.0, 150.0, true], ["koy_kerpic", -10.0, 44.0, 200.0, true], ["koy_samanlik", 10.5, 43.0, 160.0, true],
	["koy_kerpic", 25.0, 42.0, 186.0, true], ["koy_bagevi", -26.0, 41.0, 165.0, true], ["koy_kerpic", 40.0, 36.0, 210.0, true], ["koy_kerpic", -41.0, 33.0, 140.0, true],
	["koy_agsirik", 10.6, 22.6, 8.0, true], ["koy_agsirik", 15.6, 23.0, 2.0, true],
	["bag_dalcit30", -13.2, 22.4, 180.0, true], ["bag_dalcit30", -10.1, 22.7, 184.0, true], ["bag_dalcit30", -4.0, 23.8, 176.0, true], ["bag_dalcit30", -1.0, 24.2, 180.0, true],
	["bag_kuru60_a", 24.0, 17.5, 200.0, true], ["bag_kuru60_yikik", 29.6, 14.4, 215.0, true], ["bag_kuru60_a", -22.0, 15.0, 160.0, true], ["bag_kuru60_yikik", -27.4, 11.4, 140.0, true],
	["su_kuyu_a", 8.0, 18.2, 20.0, true], ["bostan_gubre", 24.6, 33.4, 40.0, true], ["esya_araba_a", 17.2, 9.5, 70.0, true, 1.25], ["esya_araba_a", -4.8, 20.2, 205.0, true, 1.25],
	["esya_cuval_a", 14.9, 6.3, 20.0, false, 1.1], ["esya_cuval_a", 15.2, 5.4, 100.0, false, 1.1], ["esya_kup_dik", 14.8, 3.6, 0.0, true, 1.1], ["esya_sepet_a", 15.7, 4.4, 0.0, false, 1.2],
	["esya_mesale_ayak", -14.2, 12.0, 0.0, true], ["esya_mesale_ayak", 14.4, 12.4, 0.0, true]]
const AGAC := [["dut_a", 13.2, 17.4, 0.95], ["incir_a", -21.0, 33.0, 0.9], ["badem_a", 33.0, 32.0, 1.0], ["servi_a", -4.0, 50.0, 1.0], ["badem_a", 2.0, 46.0, 0.9], ["servi_a", 18.0, 52.0, 0.9]]
const BARINAK := [[-15.6, 6.4, 86.0, 0], [-16.4, 0.6, 100.0, 1], [16.6, -3.4, 268.0, 2]]


static func meydan(ust: Node3D, yard: Node3D) -> void:
	if not Bayrak.acik(SEMT) or Kit.eksik(SEMT, PARCA) != "":
		return
	var kok := Node3D.new()
	kok.name = "SemtSurIci"
	ust.add_child(kok)
	kok.global_transform = Transform3D(yard.global_basis.orthonormalized(), yard.global_position)
	toprak(kok)
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	var dizim: Array = []
	var no := 0
	for e: Array in KOY + AGAC.map(func(a: Array) -> Array: return [a[0], a[1], a[2], a[1] * 37.0, false, a[3], "agac"]):
		no += 1
		var kati := bool(e[4])
		var agac := e.size() > 6
		if (kati or agac) and not Bayrak.arsa_acik():
			continue
		var ol := float(e[5]) if e.size() > 5 else 1.0
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(e[3]))).scaled(Vector3.ONE * ol), Vector3(e[1], 0.0, e[2]))
		dizim.append([{"parca": e[0], "semt": SEMT, "k": 0, "id": "surici_%d" % no, "carp": "ekle" if kati else "yok", "olcek": ol, "ton": r.randf_range(0.3, 0.7)}, xf])
		if agac:                                                   # gövde
			O.koy_ag(kok, SEMT, "surici_govde_%d" % no, ArrayMesh.new(), xf, [[0.0, 1.1, 0.0, 0.45, 2.2, 0.45]])
	Kur.diz(kok, dizim)
	for n in BARINAK.size():
		var b: Array = BARINAK[n]
		O.koy_ag(kok, SEMT, "surici_barinak_%d" % n, O.barinak_agi(int(b[3])), Transform3D(Basis(Vector3.UP, deg_to_rad(b[2])), Vector3(b[0], 0.0, b[1])), O.BARINAK_KUTU)
	if Bayrak.arsa_acik():
		O.koy_ag(kok, SEMT, "surici_zirhci", O.zirhci_agi(), Transform3D(Basis(Vector3.UP, deg_to_rad(-70.0)), Vector3(15.4, 0.0, 0.6)), O.ZIRHCI_KUTU)
		O.koy_ag(kok, SEMT, "ok_seti", ok_seti(r), Transform3D(Basis(Vector3.UP, 0.0), Vector3(-10.7, 0.0, -3.4)), [[0.0, 0.7, 0.0, 1.3, 1.4, 6.4]])
	saman(kok, r)
	# seyrek ot: meydanın dışında, köyün dibinde öbek öbek
	var l := {"ot_a_a": [], "ot_kuru_a": [], "ot_c_a": []}
	for i in 900:
		var p := Vector2(r.randf_range(-48.0, 48.0), r.randf_range(-13.0, 52.0))
		if (absf(p.x) < 13.5 and p.y < 21.0) or O.dalga(p.x, p.y, 7.0, 7) < 0.45:
			continue
		var t := r.randf()
		l["ot_a_a" if t < 0.4 else ("ot_kuru_a" if t < 0.75 else "ot_c_a")].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.5, 1.0)), Vector3(p.x, 0.0, p.y)))
	for a: String in l:
		O.serp(kok, SEMT, "surici_" + a, Kit.ag(a, 1), l[a], 60.0, 24.0)
	kok.add_child(Kur.Isik.new())


## Sıkışmış toprak: talim levhasının (TrainingYard._ground) dışında köye dek; levhanın kenarına düzensiz dayanır
static func toprak(kok: Node3D) -> void:
	var g := O.Ag.new()
	var A := 3.0
	var no := {}
	for j in range(-5, 19):
		for i in range(-17, 17):
			if i >= -4 and i < 4 and j >= -5 and j < 4:
				continue
			var ii: PackedInt32Array = []
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				if not no.has(q):
					var p := Vector2(q) * A
					var dis := q.x == -17 or q.x == 17 or q.y == -5 or q.y == 19
					var levha := absi(q.x) <= 4 and q.y <= 4
					if not levha:
						p += Vector2(O.h2(p.x, p.y, 1) - 0.5, O.h2(p.x, p.y, 2) - 0.5) * 1.4
					var t := O.dalga(p.x, p.y, 6.0, 3)
					no[q] = g.p(Vector3(p.x, -0.08 if dis else 0.012 + (0.0 if levha else 0.05 * t), p.y), Vector3.UP, p * 0.5, Color(1.0, 0.12, 0.08, 0.40 + 0.25 * O.dalga(p.x, p.y, 15.0, 4)), O.Ag.kod(18, 0, 0.08 + 0.35 * smoothstep(0.5, 0.85, t)))
				ii.append(no[q])
			g.dortgen(ii[0], ii[1], ii[2], ii[3])
	g.koy(kok, "surici_toprak", SEMT, Vector3.ZERO)


## Hedeflerin ardındaki toprak set (ok tutar): hasırla kaplı ön yüz, tepesinde ot
static func ok_seti(r: RandomNumberGenerator) -> ArrayMesh:
	var g := O.Ag.new()
	var on: PackedInt32Array = []
	for n in 9:
		var z := -3.3 + n * 0.825
		var u := 0.35 + 0.65 * smoothstep(0.0, 0.25, 1.0 - absf(z) / 3.4)
		var bu: PackedInt32Array = []
		for e: Array in [[-0.85, -0.05], [-0.42, 0.75], [-0.10, 1.32], [0.22, 1.30], [0.55, 0.62], [0.95, -0.05]]:
			var y := maxf(-0.05, float(e[1]) * u + r.randf_range(-0.05, 0.05))
			var x := float(e[0]) + r.randf_range(-0.05, 0.05)
			bu.append(g.p(Vector3(x, y, z), Vector3(signf(x + 0.05) * 0.6, 0.8, 0).normalized(), Vector2(z, x + y) * 0.5, Color(0.9, 0.2, 0.1, 0.4 + 0.15 * r.randf()), O.Ag.kod(18, 0, 0.18)))
		if n > 0:
			for k in 5:
				g.dortgen(on[k], on[k + 1], bu[k + 1], bu[k])
		on = bu
	for i in 7:                                                    # sete saplanmış ok
		var p := Vector3(0.62, r.randf_range(0.35, 0.95), r.randf_range(-2.4, 2.4))
		O.direk(g, p - Vector3(0.15, 0, 0), p + Vector3(0.52, r.randf_range(0.02, 0.16), r.randf_range(-0.08, 0.08)), 0.007, 0.007, 3, 14, 20)
	return g.ag()


## Samanlı köşe: halkanın solundaki balyaların çevresine dökülmüş saman, köy yanında ot yığını
static func saman(kok: Node3D, r: RandomNumberGenerator) -> void:
	var g := O.Ag.new()
	for e: Array in [[-6.6, 2.6, 1.5, 1.1], [-7.6, 4.2, 1.0, 0.8], [-2.2, -3.6, 1.6, 1.0], [2.0, -3.4, 1.3, 1.0], [15.8, -0.8, 0.9, 1.3], [-14.6, 3.4, 1.2, 1.6], [-8.4, 25.4, 1.8, 1.1]]:
		O.yaygi(g, Vector3(e[0], 0.02, e[1]), e[2], e[3], 23, 0, r, 0.035, 0.0, 0.55)
	g.koy(kok, "surici_saman", SEMT, Vector3.ZERO, 120.0)

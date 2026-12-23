extends RefCounted
## Açık semtte sokak öğelerinin (kuyu, ağıl, çiftlik, kulübe, pazar köşesi, küçük kilise, avlu ve bahçe duvarı) kaba kutuları yerine
## kit parçası (şehir dalgası, yazan S1). class_name YOK. Yalnız görünüş: öğenin yeri, yönü ve çarpışma kutuları eskisinin aynısıdır.
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Ev := preload("res://scripts/world/ist/semt/semt_ev.gd")
const Bitki := preload("res://scripts/world/ist/semt/semt_bitki.gd")
const Profil := preload("res://scripts/world/ist/semt/semt_profil.gd")

const HUCRE := [32.0, 64.0, 128.0]
const DUVAR_HUCRE := [48.0, 144.0, 400.0]
## [parça, x, z, dönüş (derece)]; pazar tezgâhının önü +z
const TAKIM := {
	"kuyu": [["su_kuyu_a", 0, 0, 0]],
	"el_arabasi": [["esya_araba_el", 0, 0, 90]],
	"odun_yigini": [["zanaat_odun", 0, 0, 0]],
	"tas_yigini": [["esya_temel_c", 0, 0, 0]],
	"saman_yigini": [["saman_yigini_0", 0, 0, 0]],
	"kumes": [["avlu_kumes13_a", 0, 0, 0]],
	"asma_cardagi": [["avlu_cardak28_a", 0, 0, 0]],
	"camasir_ipi": [["camasir_ipi_0", 0, 0, 0]],
	"mumcu": [["zanaat_mumcu", 0, 0, 0]],
	"set_pazar_kosesi": [["carsi_tezgah20_a", -5.2, -2.0, 8], ["carsi_tente24_a", -5.2, -2.05, 8], ["carsi_tezgah20_c", -1.9, -2.4, -4], ["carsi_tente24_c", -1.9, -2.45, -4],
		["carsi_tezgah20_b", 2.0, -2.2, 3], ["carsi_tente24_b", 2.0, -2.25, 3], ["carsi_tezgah20_d", 5.6, -1.4, -24], ["esya_cuval_a", -3.4, -2.4, 40], ["esya_cuval_b", -3.7, -1.8, 0],
		["esya_sepet_a", -0.2, -1.6, 0], ["esya_kufe", 0.3, -2.3, 20], ["esya_kasa_a", 3.8, -1.7, 15], ["esya_kasa_a", 4.0, -2.2, -10], ["esya_amfora_b", 7.4, -0.8, 70], ["esya_araba_el", -7.8, 0.8, 120],
		["esya_kup_dik", 0.4, -3.0, 0], ["esya_sepet_b", -6.8, -1.2, 60]],
	"set_balikci_iskelesi": [["kiyi_agsehpa46_a", -3.6, -2.4, 6], ["kiyi_agsehpa46_b", 2.6, -3.4, -12], ["kiyi_balik_sergi28", -1.2, 0.8, 24], ["kiyi_ag_yigin", 3.0, 0.4, 40], ["esya_kufe", 0.9, 1.0, 0],
		["esya_kufe", 1.4, 0.5, 70], ["kayik_1", 6.0, 0.6, 28], ["esya_sepet_a", -2.9, 1.4, 0], ["halat_kangali_0", 1.9, 2.2, 0], ["esya_kasa_a", -4.4, 0.4, 25], ["su_ficisi_0", -5.0, -0.6, 0]],
	"set_sur_onarim_santiyesi": [["zanaat_onarim_iskele", -3.6, -3.0, 0], ["zanaat_harc_teknesi", 0.8, -1.2, 20], ["esya_temel_a", 3.8, -2.4, 30], ["esya_temel_b", 5.4, 0.2, -50], ["kalas_istifi_0", -5.2, 1.6, 70],
		["esya_kiris_a", 2.0, 2.2, 100], ["zanaat_bicki", -1.6, 2.6, 15], ["esya_araba_el", 4.0, 3.0, -30], ["esya_tas_e", 1.4, 0.8, 0]],
	"set_multeci_cadirlari": [["cadir_catma_0", -4.4, -1.8, 20], ["cadir_catma_1", -1.6, -2.6, -10], ["cadir_catma_2", 1.6, -2.2, 8], ["cadir_catma_1", 4.6, -1.0, -36], ["ocak_1", -0.4, 1.2, 0], ["esya_cuval_c", -3.0, 0.2, 30],
		["esya_sandik", 3.0, 0.4, -20], ["esya_kufe", -5.2, 0.6, 0], ["esya_araba_a", 6.0, 2.6, 70], ["odun_1", 1.4, 1.8, 40], ["su_ficisi_0", -2.0, 2.4, 0]],
	"set_dokumaci_boyaci": [["zanaat_yun", -3.6, -0.6, 10], ["zanaat_debbag", 0.4, -0.8, -6], ["camasir_ipi_0", 3.6, 0.8, 84], ["esya_kup_dik", -1.6, 0.9, 0], ["esya_kup_dik", -1.0, 1.3, 50], ["esya_sepet_a", -5.4, 0.8, 0]],
	"set_meyhane_onu": [["esya_masa_kaba", -2.2, -1.4, 10], ["esya_bank_kalas", -2.1, -0.6, 12], ["esya_bank_kalas", -2.4, -2.2, 8], ["esya_masa_kaba", 1.6, -0.4, -30], ["esya_bank_kalas", 1.9, 0.5, -28], ["esya_tabure_a", 0.7, -1.0, 0],
		["esya_amfora_a", 4.2, -2.6, 0], ["esya_kup_dik", 3.4, -3.0, 0], ["esya_cardak_asma", -2.2, -3.6, 0], ["zanaat_ficici", 5.0, 0.6, -60]],
	"set_firin_onu": [["zanaat_firin", 0, -1.2, 0], ["zanaat_odun", 3.0, -1.0, -8], ["esya_cuval_a", -2.0, -0.4, 30], ["esya_cuval_b", -2.4, -1.0, 0], ["esya_sepet_a", 1.7, 0.2, 0]],
	"set_demirci": [["zanaat_demirci", 0, -1.0, 0], ["esya_komur_b", 2.2, -0.6, 0], ["su_ficisi_0", -2.0, -0.4, 0], ["esya_teker_dik", 2.0, -1.4, 80]],
}
const KILISE := {"kilise_kucuk": ["kilise_hac", 1.0], "sapel": ["kilise_tek", 0.75], "sapel_kucuk": ["kilise_tek", 0.75], "harap_kilise": ["kilise_yikik", 1.0]}
## Tarlanın uzak lekesi (sehir.gd DOKU_RENK karşılığı): nadasın ve ekili toprağın soluk rengi
const TARLA_RENK := {"bostan": Color("6a603f"), "bag": Color("71694a"), "bugday": Color("8f8650")}
const TARH := ["bostan_tarh60_marul", "bostan_tarh60_sogan", "bostan_tarh60_lahana", "bostan_tarh60_kara", "bostan_tarh60_bakla", "bostan_tarh60_dikili"]


static func acik(c: Vector2) -> bool:
	return Ev.hazir_acik() and not Profil.yerde(c.x, c.y).is_empty()


static func _kayit(parca: String, k: int, x: Transform3D, ek := {}) -> Array:
	var r := {"id": "", "semt": "", "parca": parca, "k": k, "ton": 0.1 + 0.8 * float(posmod(hash(Vector2i(roundi(x.origin.x * 10.0), roundi(x.origin.z * 10.0))), 101)) / 100.0}
	r.merge(ek, true)
	return [r, x]


static func _gorunusu_sil(n: Node) -> void:
	for c: Node in n.find_children("*", "GeometryInstance3D", true, false):
		c.get_parent().remove_child(c)
		c.free()


## Kurulmuş öğenin (host) kaba görünüşünü siler, kit karşılığını o listesine [kayıt, dünya konumu] olarak ekler. Karşılığı yoksa dokunmaz
static func cevir(host: Node3D, oge: Dictionary, lod: int, o: Array) -> void:
	var tur := String(oge["tur"])
	var hx := host.transform
	var tohum := int(oge.get("tohum", 0))
	if TAKIM.has(tur):
		for e: Array in TAKIM[tur]:
			if not Kit.var_mi(e[0]):
				return
		_gorunusu_sil(host)
		var az := lod > 0 and (TAKIM[tur] as Array).size() > 3       # uzakta küçük eşya kurulmaz
		for e: Array in TAKIM[tur]:
			var ad := String(e[0])
			if ad == "su_kuyu_a":
				ad = ["su_kuyu_a", "su_kuyu_b"][tohum % 2]
			if az and ad.begins_with("esya_"):
				continue
			o.append(_kayit(ad, lod, _otur(hx, Vector3(e[1], 0, e[2]), deg_to_rad(float(e[3])))))
		return
	match tur:
		"ciftlik":
			_gorunusu_sil(host)
			o.append(_kayit(_ciftlik(tohum), lod, hx, {"siva": Ev.SIVA[tohum % Ev.SIVA.size()]}))
			_agil(host, Transform3D(Basis.IDENTITY, Vector3(9.0, 0, 2.0)), tohum + 1, lod, o)
		"kulube_bag":
			_gorunusu_sil(host)
			o.append(_kayit(_kulube(tohum), lod, hx, {"siva": Ev.SIVA[tohum % Ev.SIVA.size()]}))
		"agil":
			_gorunusu_sil(host)
			_agil(host, Transform3D.IDENTITY, tohum, lod, o)
		"yama_duvar":
			_gorunusu_sil(host)
			_yama(hx, oge, lod, o)
		"sapel_kucuk":
			kilise(host, tur, lod, o, hx)


## Yerdeki parça kendi noktasının zeminine oturur (takım yayık: eğimde havada kalmasın)
static func _otur(hx: Transform3D, p: Vector3, yaw: float) -> Transform3D:
	var q := hx * p
	q.y = IstGeo.h(q.x, q.z) - 0.03
	return Transform3D(hx.basis * Basis(Vector3.UP, yaw), q)


static func _ciftlik(tohum: int) -> String:
	var p := IstEvler.plan(7.0, 6.0, 3.4, tohum, "teras" if tohum % 2 == 0 else "kulube")
	return Ev.uret_ad(7.0, 3.4, 6.0, String(p["cati"]), bool(p["merdiven"]), tohum % 2)


static func _kulube(tohum: int) -> String:
	var p := IstEvler.plan(4.0, 4.0, IstEvler.KULUBE_H, tohum, "kulube")
	return Ev.uret_ad(4.0, IstEvler.KULUBE_H, 4.0, String(p["cati"]), bool(p["merdiven"]), tohum % 2)


## Ağıl: beş kenarlı dal çit (eski çitin yerinde), saman, yalak; sürü eskisinin aynısı (mahalle_doku _agil)
static func _agil(host: Node3D, yer: Transform3D, tohum: int, lod: int, o: Array) -> void:
	var r := 4.5
	var boy := 2.0 * r * sin(PI / 6.0)
	var hx := host.transform * yer
	for i in range(1, 6):
		var a := (i + 0.5) * TAU / 6.0
		_dizi("bag_dalcit30", 3.0, hx * Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(cos(a) * r, 0, sin(a) * r)), boy, lod, o)
	o.append(_kayit("saman_yigini_0", lod, _otur(hx, Vector3(-r - 2.0, 0, 0), 0.6)))
	o.append(_kayit("su_yalak_a", lod, _otur(hx, Vector3(2.6, 0, 2.0), 0.4)))
	for i in 5 + tohum % 5:
		var a := tohum * 0.7 + i * 1.9
		var hv := Node3D.new()
		hv.transform = yer * Transform3D(Basis(Vector3.UP, a * 2.0), Vector3(cos(a) * (1.0 + (i % 3)), 0, sin(a) * (1.0 + (i % 3))))
		host.add_child(hv)
		Ayrinti.build("koyun" if (i + tohum) % 3 != 0 else "keci", hv, 1.0, lod)


## Ortası x'te duran [boy] metrelik düz çit ya da kuru duvar: parçalar en çok %25 gerilerek dizilir, her biri kendi zeminine oturur
static func _dizi(parca: String, birim: float, x: Transform3D, boy: float, lod: int, o: Array) -> void:
	var n := maxi(1, roundi(boy / birim))
	var s := boy / n / birim
	for i in n:
		var y := _otur(x, Vector3((i + 0.5) * boy / n - boy * 0.5, 0, 0), 0.0)
		y.basis = y.basis * Basis.from_scale(Vector3(s, 1.0, 1.0))
		o.append(_kayit(parca, lod, y))


static func _yama(hx: Transform3D, oge: Dictionary, lod: int, o: Array) -> void:
	var al: Vector2 = oge["alan"]
	var cit := String(oge.get("yama", "")) in ["bag", "bugday", "cayir"] or int(oge["tohum"]) % 3 == 0
	for e: Array in [[Vector3(0, 0, -al.y * 0.5 - 0.6), 0.0, al.x], [Vector3(-al.x * 0.5 - 0.6, 0, 0), PI * 0.5, al.y], [Vector3(al.x * 0.5 + 0.6, 0, 0), PI * 0.5, al.y]]:
		var L := float(e[2])
		var n := 2 if L > 14.0 else 1
		for k in n:
			var boy := L / n - (2.0 if n == 2 else 0.0)
			var x := hx * Transform3D(Basis(Vector3.UP, float(e[1])), e[0]) * Transform3D(Basis.IDENTITY, Vector3((k - (n - 1) * 0.5) * (L / n), 0, 0))
			if cit:
				_dizi("bag_dalcit30", 3.0, x, boy, lod, o)
			else:
				_dizi(["bag_kuru60_a", "bag_kuru60_b"][int(oge["tohum"]) % 2], 6.0, x, boy, lod, o)


## Küçük kilise (sokak öğesi ve şehir dokusu): P12'nin kilise_hac / kilise_tek / kilise_yikik ağları eski çarpışmanın ölçüsünde çizildi.
## o verilmezse doğrudan n'in altına kurulur (sehir.gd doku öğesi)
static func kilise(n: Node3D, tur: String, lod: int, o: Variant = null, hx := Transform3D.IDENTITY, k := 1.0) -> bool:
	if not KILISE.has(tur) or not Kit.var_mi(KILISE[tur][0]):
		return false
	var agac: Array = []
	for cs: Node in n.find_children("*", "CollisionShape3D", true, false):      # ağaç gövdesi çarpışması: üstüne P9 ağacı
		if (cs as CollisionShape3D).shape is CylinderShape3D:
			var g := IstMahalleDoku._yerel(cs, n).origin
			agac.append(["servi" if agac.size() % 2 == 0 else "zeytin", hx * Transform3D(Basis(Vector3.UP, g.x), Vector3(g.x, 0, g.z))])
	_gorunusu_sil(n)
	var ol := k / float(KILISE[tur][1])
	var kay := _kayit(KILISE[tur][0], lod, hx * Transform3D(Basis.from_scale(Vector3.ONE * ol), Vector3(0, 0.03, 0)))
	if o is Array:
		(o as Array).append(kay)
		for a: Array in agac:
			(o as Array).append(a)
	else:
		Kur.diz(n, [kay], HUCRE)
		Bitki.diz(n, agac, lod)
	return true


## Meydanın kuyusu ya da çeşmesi (sehir.gd)
static func su(n: Node3D, tur: String, tohum: int, lod: int) -> void:
	_gorunusu_sil(n)
	var ad: String = ["su_kuyu_a", "su_kuyu_b"][tohum / 2 % 2] if tur == "kuyu" else ["su_cesme_a", "su_cesme_c", "su_cesme_b"][tohum / 2 % 3]
	Kur.diz(n, [_kayit(ad, lod, Transform3D.IDENTITY)], HUCRE)


## Bostan yaması P16 tarhlarıyla döşenir (6 × 6 m); bahçe ve çayırın düz boyalı zemini kalkar, bitkisi P9 olarak kalır (dönen false)
static func tarla(n: Node3D, tur: String, alan: Vector2, lod: int, tohum: int) -> bool:
	if tur in ["bahce", "cayir"]:
		for c: Node in n.find_children("zemin_doku*", "MeshInstance3D", true, false):
			c.get_parent().remove_child(c)
			c.free()
	if tur != "bostan":
		return false
	_gorunusu_sil(n)
	var o: Array = []
	var nx := maxi(1, floori(alan.x / 6.2))
	var nz := maxi(1, floori(alan.y / 6.2))
	var g := n.global_transform if n.is_inside_tree() else n.transform
	for j in nz:
		for i in nx:
			var p := Vector3((i + 0.5) * alan.x / nx - alan.x * 0.5, 0, (j + 0.5) * alan.y / nz - alan.y * 0.5)
			var w := g * p
			p.y = IstGeo.h(w.x, w.z) - g.origin.y + 0.02
			o.append(_kayit(TARH[(tohum + i * 2 + j * 3) % TARH.size()], maxi(lod, 1), Transform3D(Basis(Vector3.UP, PI * 0.5 * ((i + j) % 2)), p)))
	Kur.diz(n, o, HUCRE)
	return true


## cevir() listesini kok altına dizer (ağaçlar [tür, konum] olarak aynı listede gelir)
static func diz(kok: Node3D, l: Array, lod: int, hucre := HUCRE) -> void:
	var a: Array = []
	var d: Array = []
	for e: Array in l:
		if e[0] is String:
			a.append(e)
		else:
			d.append(e)
	if not d.is_empty():
		Kur.diz(kok, d, hucre)
	Bitki.diz(kok, a, lod)


# ---------------------------------------------------------------- avlu duvarı (P15 avlu_duvar10/24: 2,5 m parça, 0,4 m kalın, dış yüz +z)

## p → q eksenli duvar; dis: avlunun dışına bakan birim yön; kapi: p'den kapı ortasına uzaklık (< 0 = yok); h: 1,0 ya da 2,4
static func duvar(p: Vector2, q: Vector2, dis: Vector2, kapi: float, h: float, o: Array) -> void:
	if Vector2(-(q - p).y, (q - p).x).dot(dis) < 0.0:
		var t := p
		p = q
		q = t
		kapi = p.distance_to(q) - kapi if kapi >= 0.0 else kapi
	var L := p.distance_to(q)
	var d := (q - p) / L
	var ad := "24" if h > 1.7 else "10"
	var parcalar := [[0.0, L]]
	if kapi >= 0.0:
		parcalar = [[0.0, kapi - 1.25], [kapi + 1.25, L]]
		_duvar_parca("avlu_kapi24_b" if ad == "24" else "avlu_kapi10_a", p + d * (kapi - 1.25), d, dis, 2.5, o)
	for e: Array in parcalar:
		var boy := float(e[1]) - float(e[0])
		if boy < 0.12:
			continue
		var n := maxi(1, roundi(boy / 2.5))
		for i in n:
			var s := p + d * (float(e[0]) + boy * i / n)
			var hh := posmod(hash(Vector2i(floori(s.x / DUVAR_HUCRE[0]), floori(s.y / DUVAR_HUCRE[0]))), 4)      # kare başına tek çeşit: çizim artmaz
			_duvar_parca("avlu_duvar%s_%s" % [ad, "abcd"[hh]], s, d, dis, boy / n, o)


static func _duvar_parca(ad: String, s: Vector2, d: Vector2, dis: Vector2, boy: float, o: Array) -> void:
	var h0 := IstGeo.h(s.x, s.y)
	var h1 := IstGeo.h(s.x + d.x * boy, s.y + d.y * boy)
	var c := s + dis * 0.2
	var y := minf(maxf(h0, h1), minf(h0, h1) + 0.9)          # parçanın 1 m'lik kökü alçak ucu da gömer
	o.append(_kayit(ad, 0, Transform3D(Basis(Vector3(d.x, 0, d.y) * (boy / 2.5), Vector3.UP, Vector3(dis.x, 0, dis.y)), Vector3(c.x, y, c.y)), {"golgesiz": true}))


static func duvar_diz(kok: Node3D, l: Array) -> void:
	if l.is_empty():
		return
	Kur.diz(kok, l, DUVAR_HUCRE)
	Ev.golge_diz(kok, l.map(func(e: Array) -> Array: return [e[0]["parca"], e[1]]))
	print("SEMTDUVAR parca=%d" % l.size())


# ---------------------------------------------------------------- uzak görünüş (mahalle_doku _oge_uzak, > 340 m)

## Öğenin uzak karşılığı; dönen true: eski kaba kutu çizilmesin. Küçük eşya uzaktan görünmez
static func uzak(oge: Dictionary, o: Array) -> bool:
	var tur := String(oge["tur"])
	if tur in ["manastir", "mezarlik"]:
		return false
	var c: Vector2 = oge["c"]
	var hx := Transform3D(Basis(Vector3.UP, float(oge.get("yaw", 0.0))), Vector3(c.x, IstGeo.h(c.x, c.y) - 0.03, c.y))
	var tohum := int(oge.get("tohum", 0))
	match tur:
		"ciftlik":
			o.append(_kayit(_ciftlik(tohum), 2, hx))
		"kulube_bag":
			o.append(_kayit(_kulube(tohum), 2, hx))
		"yama_duvar":
			_yama(hx, oge, 2, o)
		"sapel_kucuk":
			o.append(_kayit("kilise_tek", 2, hx))
		"agac_kumesi":
			for i in 3:
				var p := hx * Vector3((i - 1) * 3.0, 0, (i % 2) * 2.0)
				o.append([["incir", "zeytin", "dut"][(tohum + i) % 3], Transform3D(Basis(Vector3.UP, i * 1.7), Vector3(p.x, IstGeo.h(p.x, p.z), p.z))])
	return true


static func uzak_diz(kok: Node3D, l: Array, bas: float, son: float) -> void:
	if l.is_empty():
		return
	var n := Node3D.new()
	n.name = "SemtOgeUzak"
	kok.add_child(n)
	diz(n, l, 2, [384.0, 384.0, 384.0])
	for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		m.visibility_range_begin = bas
		m.visibility_range_end = son

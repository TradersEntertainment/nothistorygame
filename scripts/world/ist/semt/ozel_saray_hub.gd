extends RefCounted
## SEMT saray mahallesi: hub'ın evleri ve döşemesi (yazan S1 kol B-a). Oyuncunun yürüdüğü 6, 7, 10h, 12b, 13, 23, 24.
##   byz_city.gd _ready, kişiler ve kutular kurulduktan sonra:  load("res://scripts/world/ist/semt/ozel_saray_hub.gd").hub(self)
## Eski kutuların yalnız ÇİZİMİ kapanır (SemtKur.cizimi_kapat); çarpışma, düğüm sırası, rastgele sayı dizisi, kişi, etkileşim ve
## tünekler aynı kalır. Evler eski gövdelerin fizik kutusundan okunur: ev yeri byz_city.gd'de değişirse burada da değişir.
## Saray cephesi, sütunlar, taht, kançılarya, zindan ve konsey F2'nindir: burada hiçbirine dokunulmaz.

const SEMT := "Saray mahallesi"
const BOLUM := ["-"]                 # şehir kurulurken çağrılmaz: hub kendi kancasından kurulur
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Orgu := preload("res://scripts/world/ist/semt/ozel_saray_orgu.gd")
const GEREK := ["ev_44_sira", "ev_55_sira", "ev_56_sira", "yol_avlu25", "yol_avlu25_b", "yol_avlu25_c", "yol_meydan_gobek", "yol_meydan_kenar", "yol_mese25_a", "yol_mese25_b", "yol_mese25_c", "yol_mese25_d",
	"yol_ara25_a", "yol_ara25_b", "yol_ara25_c", "carsi_tezgah20_a", "carsi_tezgah20_b", "carsi_tezgah20_c", "carsi_tezgah20_d", "esya_kup_dik", "kayik_2", "su_cesme_c", "esya_masa_kaba", "esya_tabure_a", "esya_kedi_b", "carsi_revak30_a", "carsi_revak_uc", "carsi_revak_sutun_a", "dini_duvar25_a", "dini_duvar25_b", "servi_a", "servi_b"]


static func kur(_k: Node3D, _bolum: String) -> void:
	pass


static func hub(sehir: ByzCity) -> void:
	if not Bayrak.var_mi() or not Bayrak.acik(SEMT) or not sehir.is_inside_tree() or Kit.eksik(SEMT, GEREK) != "":
		return
	var t0 := Time.get_ticks_msec()
	var yer: Node3D = sehir.saray_kok if sehir.saray_kok != null else sehir
	var kok := Node3D.new()
	kok.name = "SemtSaray"
	kok.set_meta("no_bake", true)
	kok.set_meta("birlik_yok", true)
	yer.add_child(kok)
	kok.tree_exiting.connect(islat.bind(0.0))      # malzeme oturum boyunca ortak: fırtına sonraki bölüme taşınmasın
	var dizim: Array = []
	var golge: Array = []
	if Bayrak.arsa_acik():
		_salon_yeri(yer)
	var ev := _cadde_evleri(yer, dizim, golge)
	var dolgu := _dolgu_evleri(yer, dizim, golge)
	var t1 := Time.get_ticks_msec()
	var zemin: Array = []
	var tas := _doseme(sehir, yer, zemin)
	_zemin_diz(kok, zemin)
	if tas > 0:
		_alt_toprak(kok)
	if ev > 0:
		_cadde_esya(yer, kok, dizim)
	_kilise(yer, kok, dizim, golge)
	_kancilarya(sehir, yer, kok, dizim)
	_kedi(yer, dizim)
	if Bayrak.arsa_acik():
		_resmi_cadde(kok)
	Kur.diz(kok, dizim)
	kok.set_meta("ev_dizim", golge)      # [parça, dönüşüm]: ölçüm aracı için (başsız kipte MultiMesh örnek dönüşümü okunmaz)
	_golgeler(kok, golge)
	_serviler(yer, kok)
	print("SEMTSARAY ev=%d dolgu=%d doseme=%d dugum=%d ev_ms=%d ms=%d" % [ev, dolgu, tas, kok.get_child_count(), t1 - t0, Time.get_ticks_msec() - t0])


## Yağmur (24, ByzCity.set_wet): kitin bütün taşı, sıvası ve kiremidi birlikte ıslanır
static func islat(k: float) -> void:
	if not Bayrak.var_mi() or not Bayrak.acik(SEMT):
		return
	var m := Kit.malzeme("ist3d", "kit") as ShaderMaterial
	if m != null:
		m.set_shader_parameter("islak", 0.75 * k)


static func _kayit(id: String, parca: String, ton := 0.5) -> Dictionary:
	return {"id": id, "semt": SEMT, "parca": parca, "k": 0, "ton": clampf(ton, 0.02, 1.0)}


## Gölgeyi kitin gölge gövdesi atar (98–200 üçgen); ince kademe gölge haritasına girmez
static func _golgeler(kok: Node3D, golge: Array) -> void:
	for c in kok.get_children():
		if c is MultiMeshInstance3D and (String(c.name).begins_with("s1a_ev") or String(c.name).begins_with("s1a_kil") or String(c.name).begins_with("s1a_dini") or String(c.name).begins_with("yol_")):
			(c as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var h := {}
	for g: Array in golge:
		if not h.has(g[0]):
			h[g[0]] = []
		h[g[0]].append(g[1])
	for ad: String in h:
		var m := Orgu.golge_agi(ad)
		if m == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = h[ad].size()
		for i in h[ad].size():
			mm.set_instance_transform(i, h[ad][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "golge_" + ad
		mi.multimesh = mm
		mi.material_override = _golge_mal()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		for a: String in ["no_walk", "no_bake", "birlik_yok"]:
			mi.set_meta(a, true)
		kok.add_child(mi)


static var _gm: StandardMaterial3D

static func _golge_mal() -> StandardMaterial3D:
	if _gm == null:
		_gm = StandardMaterial3D.new()
		_gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _gm


# ---------------------------------------------------------------- cadde evleri (_house)

## [tür, x yönünde ayna yok; ton]: batı 0–3, doğu 0–3 (güneyden kuzeye). Komşu iki ev aynı tür olmaz.
const CADDE := [["ev_55_sira", 0.42, {"kepenk": 31}], ["ev_44_sira", 0.6, {"siva": 12, "ayna": true}], ["ev_56_sira", 0.5, {"siva": 35, "kepenk": 32}], ["ev_44_sira", 0.35, {"siva": 9}],
	["ev_44_sira", 0.5, {"siva": 13}], ["ev_56_sira", 0.62, {"siva": 11, "kepenk": 30, "ayna": true}], ["ev_55_sira", 0.55, {"siva": 8, "kepenk": 32}], ["ev_56_sira", 0.38, {"siva": 10, "kepenk": 31}]]

## _house evleri: "Upper" gövdesi taşıyan düğümler. Kutu 5 (derin) × 5,5 (cadde boyu), üst kat caddeye 0,7 m çıkar, dam h…h+1,8.
static func _cadde_evleri(yer: Node3D, dizim: Array, golge: Array) -> int:
	var n := 0
	for c in yer.get_children():
		var ust := c.get_node_or_null("Upper") as StaticBody3D if c is Node3D else null
		if ust == null:
			continue
		var kutu: BoxShape3D = null
		for s in ust.get_children():
			if s is CollisionShape3D and (s as CollisionShape3D).shape is BoxShape3D:
				kutu = (s as CollisionShape3D).shape
		var p := (c as Node3D).position
		var h := 3.0 + kutu.size.y
		var tur: Array = CADDE[n % CADDE.size()]
		n += 1
		var o := {"en": kutu.size.z, "zon": 2.5, "cik": 0.7, "zar": -2.5, "kat": 3.0, "h": snappedf(h, 0.01), "mahya": 1.8, "sacak": 0.5, "sacak_ar": 0.3}
		o.merge(tur[2])
		var ad := Orgu.uydur(tur[0], o)
		Kur.cizimi_kapat(c)
		var x := Transform3D(Basis(Vector3.UP, -signf(p.x) * PI * 0.5), p)
		dizim.append([_kayit("cadde_%d" % n, ad, tur[1]), x])
		golge.append([ad, x])
	return n


# ---------------------------------------------------------------- dolgu evleri (_build_fill)

## Çeşitler: [tür, {ayna, siva/kepenk/kiremit palet sırası, en üst katın türü}]. Yakın iki ev aynı satırı ve aynı türü almaz.
const DOLGU2 := [
	["ev_55_sira", {"siva": 11, "kepenk": 31}], ["ev_44_sira", {"siva": 35, "kepenk": 32, "ayna": true}],
	["ev_56_sira", {"siva": 9, "kepenk": 33, "kiremit": 23}], ["ev_44_sira", {"siva": 12, "kepenk": 30, "kiremit": 21}],
	["ev_55_sira", {"siva": 40, "kepenk": 30, "ayna": true, "kiremit": 25}], ["ev_56_sira", {"siva": 13, "kepenk": 32, "ayna": true}]]
const DOLGU3 := [
	["ev_56_sira", {"ust": "ev_55_sira", "siva": 11, "kepenk": 31}], ["ev_44_sira", {"siva": 13, "kepenk": 32}],
	["ev_55_sira", {"ust": "ev_56_sira", "siva": 35, "kepenk": 33, "ayna": true, "kiremit": 25}], ["ev_44_sira", {"siva": 9, "kepenk": 31, "ayna": true, "kiremit": 23}],
	["ev_56_sira", {"siva": 36, "kepenk": 30, "ayna": true}], ["ev_55_sira", {"siva": 12, "kepenk": 32, "kiremit": 21}]]

## Tek kutu gövdeli evler ("facade" işaretli, doğrudan kökte). Yüzü, önü en açık yana döner; çizimleri aynı merkezdeki kutular ve damdır.
static func _dolgu_evleri(yer: Node3D, dizim: Array, golge: Array) -> int:
	var ev: Array = []               # [gövde, kutu boyu]
	for c in yer.get_children():
		if c is StaticBody3D and c.has_meta("facade"):
			for s in c.get_children():
				if s is CollisionShape3D and (s as CollisionShape3D).shape is BoxShape3D:
					ev.append([c, ((s as CollisionShape3D).shape as BoxShape3D).size])
	if ev.is_empty():
		return 0
	# çizim: aynı merkezde duran kutu, dam, kubbe; baca merkezin en·0,25 yanında. Cephe süsleri tek "Dressing" düğümünde birleşik
	for c in yer.get_children():
		if not c is Node3D or c is CollisionObject3D or c is Person or String(c.name) == "SemtSaray":
			continue
		var q := (c as Node3D).position
		for e: Array in ev:
			var g := (e[0] as Node3D).position
			var dx := q.x - g.x
			if absf(q.z - g.z) < 0.001 and (absf(dx) < 0.001 or absf(dx - (e[1] as Vector3).x * 0.25) < 0.001):
				Kur.cizimi_kapat(c)
				break
	for c in yer.get_children():
		if String(c.name).contains("Dressing"):
			var genis := false
			for m in c.find_children("*", "MeshInstance3D", true, false):
				var ab := (m as MeshInstance3D).get_aabb().size
				genis = genis or maxf(ab.x, ab.z) > 6.0
			if genis:
				Kur.cizimi_kapat(c)
	var i := 0
	var konan: Array = []            # [yer, çeşit sırası, tür, saçak farkı]
	for e: Array in ev:
		var g := e[0] as StaticBody3D
		var b: Vector3 = e[1]
		var yan := _acik_yan(ev, i)
		var en := b.x if yan % 2 == 0 else b.z
		var der := b.z if yan % 2 == 0 else b.x
		var uc_kat := b.y > 7.45
		var hc := 8.6 if uc_kat else 6.2
		var liste: Array = DOLGU3 if uc_kat else DOLGU2
		var ilk := (i * 5 + int(absf(g.position.x))) % liste.size()
		var sec := ilk
		var en_iyi := -1e9
		for d in liste.size():             # yakındakilerden en farklısı
			var c := (ilk + d) % liste.size()
			var puan := -0.01 * d
			for q: Array in konan:
				var ara := (q[0] as Vector3).distance_to(g.position)
				if ara < 16.0:
					puan -= ((2.0 if q[1] == c + (10 if uc_kat else 0) else 0.0) + (1.0 if q[2] == liste[c][0] else 0.0)) * (16.0 - ara) / 16.0
			if puan > en_iyi:
				en_iyi = puan
				sec = c
		# saçak hizası: yan yana iki ev en az 0,3 m farklı. Yalnız görünüş; kutunun kendisi (yürünmeyen dam) aynı
		var fark := 0.0
		var en_ara := -1.0
		for f: float in [0.0, 0.45, -0.3, 0.7, 0.2]:
			var ara := 9.0
			for q: Array in konan:
				if (q[0] as Vector3).distance_to(g.position) < 9.0:
					ara = minf(ara, absf(b.y + f - float(q[3])))
			if ara > en_ara + 0.05:
				en_ara = ara
				fark = f
			if ara >= 0.3:
				break
		konan.append([g.position, sec + (10 if uc_kat else 0), liste[sec][0], b.y + fark])
		var o := {"en": 5.4, "zon": 2.7, "cik": 0.32, "zar": -2.7, "kat": 3.0 if uc_kat else 2.9, "h": hc, "mahya": 1.55, "sacak": 0.34, "sacak_ar": 0.2, "ek_kat": uc_kat}
		o.merge(liste[sec][1])
		var ad := Orgu.uydur(liste[sec][0], o)
		var x := Transform3D(g.basis * Basis(Vector3.UP, yan * PI * 0.5) * Basis.from_scale(Vector3(en / 5.4, (b.y + fark) / hc, der / 5.4)), g.position)
		dizim.append([_kayit("dolgu_%d" % i, ad, 0.3 + 0.4 * fposmod(sin(i * 12.9) * 43.7, 1.0)), x])
		golge.append([ad, x])
		i += 1
	return i


## Yanlar 0 +z · 1 +x · 2 −z · 3 −x: önünde 1–7 m boyunca başka ev olmayan, oyuncunun yürüdüğü yere (avlu, meydan) en yakın yan
static func _acik_yan(ev: Array, i: int) -> int:
	var g := (ev[i][0] as Node3D).position
	var b: Vector3 = ev[i][1]
	var en := -1e9
	var o := 0
	for y in 4:
		var d := Vector3(0, 0, 1).rotated(Vector3.UP, y * PI * 0.5)
		var yari := (b.z if y % 2 == 0 else b.x) * 0.5
		var puan := 0.0
		for s in 7:
			var p := g + d * (yari + 0.7 + s)
			var dolu := false
			for j in ev.size():
				if j == i:
					continue
				var q := (ev[j][0] as Node3D).position
				var c: Vector3 = ev[j][1]
				if absf(p.x - q.x) < c.x * 0.5 + 0.3 and absf(p.z - q.z) < c.z * 0.5 + 0.3:
					dolu = true
			if dolu or p.x < -45.5 or p.z < -47.5 or p.z > 21.5:
				break
			puan += 1.0
		puan -= 0.02 * (g + d * 4.0).distance_to(Vector3(-20, 0, -12))
		if puan > en:
			en = puan
			o = y
	return o


# ---------------------------------------------------------------- döşeme (_build_ground)

## [x0, z0, x1, z1, taş takımı, boyuna mı]: iç mahallenin dikdörtgenini aralıksız örten bölgeler (hub yereli)
const BOLGE := [
	[-5.0, -12.5, 5.0, 22.0, "mese", true],            # cadde
	[-32.5, -25.0, -15.0, -2.5, "avlu", false],        # taht salonunun altı ve güney sokağı (salonun kendi döşemesi F2'nin)
	[-15.0, -25.0, -5.0, -18.5, "avlu", false],
	[-15.0, -18.5, -5.0, -10.0, "resmi", false],       # KARAR 12: caddenin salon kapısına varan ucu, baştan başa saray taşı
	[-15.0, -10.0, -5.0, -2.5, "avlu", false],
	[-5.0, -27.5, 18.0, -18.5, "avlu", false],         # çeşmeli meydan: göbek taşı çeşmenin altında, güneyinde bordür
	[-5.0, -18.5, -2.5, -13.5, "resmi", true],
	[-2.5, -18.5, 2.5, -13.5, "gobek", false],
	[2.5, -18.5, 18.0, -13.5, "avlu", false],
	[-5.0, -13.5, 18.0, -12.5, "kenar", false],
	[-45.0, -2.5, -5.0, 22.0, "ara", false],
	[5.0, -12.5, 18.0, 22.0, "ara", false],
	[-45.0, -25.0, -32.5, -2.5, "ara", false],
	[-45.0, -48.0, -5.0, -25.0, "avlu", false],
	[-5.0, -48.0, 18.0, -27.5, "avlu", false],
]
const TAKIM := {"mese": ["yol_mese25_a", "yol_mese25_c", "yol_mese25_b", "yol_mese25_d"], "avlu": ["yol_avlu25"], "gobek": ["yol_meydan_gobek"], "kenar": ["yol_meydan_kenar"],
	"ara": ["yol_ara25_a", "yol_ara25_b", "yol_ara25_c"]}


static func _doseme(sehir: ByzCity, yer: Node3D, dizim: Array) -> int:
	if sehir.saray_kok == null:
		return 0
	# eski levha (63 × 70, üstü y 0), ortasındaki oluk kutusu ve iki kenar çıtası: çizimleri kapanır
	for c in yer.get_children():
		if c is StaticBody3D and c.get_child_count() > 0 and c.get_child(0) is MeshInstance3D and absf((c as Node3D).position.y + 0.1) < 0.001:
			if (c.get_child(0) as MeshInstance3D).get_aabb().size.x > 40.0:
				Kur.cizimi_kapat(c)
		elif c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
			var s := ((c as MeshInstance3D).mesh as BoxMesh).size
			if s.x > 60.0 and absf(s.y - 0.1) < 0.001:      # _build_fill'in "uzak zemin" levhası (üstü y −0,02): toprağın çukurlarından beyaz çıkıyordu
				Kur.cizimi_kapat(c)
			if (s.is_equal_approx(Vector3(0.5, 0.02, 34.0))) or (s.is_equal_approx(Vector3(0.35, 0.12, 30.0))):
				Kur.cizimi_kapat(c)
	var n := 0
	for b: Array in BOLGE:
		var boyuna: bool = b[5]
		var lx: float = b[2] - b[0]
		var lz: float = b[3] - b[1]
		var boy := lz if boyuna else lx
		var en := lx if boyuna else lz
		var nb := maxi(1, roundi(boy / 5.0))
		var pe: float = 5.0 if b[4] == "gobek" else (0.9 if b[4] == "kenar" else 2.5)      # taşın kendi eni
		var ne := maxi(1, roundi(en / pe))
		var oe := en / (ne * pe)
		for i in nb:
			for j in ne:
				# avlu: tuğla şeritli sıra ancak her dördüncü sırada (kenarda aşınmış, ortada yol); arası düz kaldırım taşı
				var takim: String = b[4]
				var parca := ""
				if takim == "avlu" and ne > 2 and j != ne - 1 and j % 4 != 0:
					takim = "mese"
				elif takim == "resmi":                  # ortada kapıya giden aşınmış yol, iki yanda bordürlü taş
					parca = "yol_avlu25_b" if j == ne / 2 and ne > 1 else "yol_avlu25_c"
					takim = "avlu"
				elif takim == "avlu":
					parca = "yol_avlu25_c" if (j == 0 or j == ne - 1) else ("yol_avlu25_b" if i % 3 == 1 else "yol_avlu25")
				var t: Array = TAKIM[takim]
				if parca == "":
					parca = t[(i * 3 + j * 2 + (i / 2)) % t.size()]
				# kaldırım taşının iki ucu 16 cm dişlidir: bölgenin başında ve sonunda komşu döşemeye binmez, arada toprak derz kalır
				var pay := 0.17 if takim == "mese" else 0.0
				var ob2 := (boy - 2.0 * pay) / (nb * 5.0)
				var u := pay + i * 5.0 * ob2
				var w := (j + 0.5) * pe * oe
				# yarım dönmüş taş: iki yönü de aynı çerçeveye oturur, desen yinelenmez
				var don: bool = takim in ["avlu", "ara"] and (i * 5 + j * 3) % 4 >= 2
				var bas := Basis.from_scale(Vector3(ob2, 1.0, oe))
				var kok := Vector3(u, 0, w)
				if b[4] == "gobek":                # kökü ortasında
					kok.x += 2.5
				if don:
					bas = Basis(Vector3.UP, PI) * bas
					kok.x += 5.0 * ob2
				if boyuna:                         # yerel x cadde boyunca (+z), yerel z → −x
					bas = Basis(Vector3.UP, -PI * 0.5) * bas
					kok = Vector3(lx - kok.z, 0, kok.x)
				dizim.append([_kayit("yol", parca, 0.35 + 0.3 * fposmod(sin(i * 7.7 + j * 3.1) * 91.7, 1.0)), Transform3D(bas, Vector3(b[0], 0.0, b[1]) + kok)])
				n += 1
	return n


## Taşlar SemtKur.diz'in 16 m'lik hücresinde 195 düğüm ediyordu: 24 m'lik hücre, iki kademe. Kabartma 12 m'den ötede seçilmez
static func _zemin_diz(kok: Node3D, dizim: Array) -> void:
	var h := {}
	for d: Array in dizim:
		var o: Vector3 = (d[1] as Transform3D).origin
		var a := [d[0]["parca"], floori((o.x + 45.0) / 24.0), floori((o.z + 48.0) / 24.0)]
		if not h.has(a):
			h[a] = []
		h[a].append(d)
	for a: Array in h:
		var k1 := Kur._mm(kok, a[0], 1, h[a], null, 12.0 + Kur._yaricap(h[a]), 0.0)
		Kur._mm(kok, a[0], 0, h[a], k1, 0.0, 0.0)


## Döşemenin altı: y −0,055'te toprak (taşın derzinden ve dişinden görünen). Eski iki levhanın yerine; çarpışması yok
static func _alt_toprak(kok: Node3D) -> void:
	var a := Orgu.Parca.new(6)
	for i in 9:
		for j in 10:
			var o := Vector3(-45.0 + i * 7.0, -0.055, -48.0 + j * 7.0)
			a.yuz([o, o + Vector3(7, 0, 0), o + Vector3(7, 0, 7), o + Vector3(0, 0, 7)], [Vector3.UP], Orgu.Parca.kod(18), 0.5, 0.25)
	_ag_koy(kok, "toprak", a).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- caddenin küçük parçaları (_build_street)

const CESME := Vector3(0, 0, -16.0)
const TEZGAH := [[Vector3(-5.0, 0, -15.2), 1.0, "carsi_tezgah20_a", 44], [Vector3(-5.0, 0, -20.5), 1.0, "carsi_tezgah20_d", 42],
	[Vector3(5.0, 0, -19.5), -1.0, "carsi_tezgah20_c", 46], [Vector3(5.0, 0, -21.9), -1.0, "carsi_tezgah20_b", 45]]      # yer, bakış, mal, tente rengi
const TABELA := [Vector3(-3.0, 0, -20.5), Vector3(8.5, 0, -18.5), Vector3(-8.5, 0, -18.5)]


static func _cadde_esya(yer: Node3D, kok: Node3D, dizim: Array) -> void:
	var guv: Array = []
	for c in yer.get_children():
		if not (c is MeshInstance3D or c is StaticBody3D) or c.has_meta("interact_id") or c.has_meta("facade"):
			continue
		var p := (c as Node3D).position
		var kapat := false
		for t: Array in TEZGAH:
			var q: Vector3 = t[0]
			kapat = kapat or (absf(p.x - q.x) < 1.0 and absf(p.z - q.z) < 1.3 and p.y > 0.2)
		if c is MeshInstance3D:
			for q: Vector3 in TABELA:
				kapat = kapat or Vector2(p.x - q.x, p.z - q.z).length() < 0.05
			for z: float in [8.0, 1.0, -6.0]:
				kapat = kapat or (absf(p.z - z) < 0.01 and absf(p.x) < 4.0 and p.y > 4.5 and p.y < 5.4)
			for z: float in [6.5, -0.5, -7.5]:
				kapat = kapat or (absf(p.z - z) < 0.01 and absf(absf(p.x) - 7.0) < 0.01 and p.y > 4.0)
			var r := Vector2(p.x - CESME.x, p.z - CESME.z).length()
			if r < 0.6 and (c as MeshInstance3D).mesh is CylinderMesh:      # havuz, su, sütun, başlık, fıskiye; kenardaki hayvan ve etkileşim durur
				kapat = true
			if r > 2.3 and r < 3.8 and p.y < 0.25 and (c as MeshInstance3D).mesh is SphereMesh:
				if ((c as MeshInstance3D).mesh as SphereMesh).radius > 0.07:
					guv.append(p)
				kapat = true
		if kapat:
			Kur.cizimi_kapat(c)
	var a := Orgu.Parca.new(1204)
	for z: float in [6.5, -0.5, -7.5]:
		for sx: float in [-1.0, 1.0]:
			_gecit(a, sx, z)
	_ag_koy(kok, "gecit", a)
	a = Orgu.Parca.new(1453)
	for i in 3:
		_ip(a, 8.0 - i * 7.0, i)
	_ag_koy(kok, "camasir", a)
	a = Orgu.Parca.new(330)
	for i in TEZGAH.size():
		var t: Array = TEZGAH[i]
		_golgelik(a, t[0], t[1], t[3])
		var p: Vector3 = t[0]
		var f: float = t[1]
		dizim.append([_kayit("tezgah_%d" % i, t[2]), Transform3D(Basis(Vector3.UP, f * PI * 0.5) * Basis.from_scale(Vector3(1.08, 0.94, 1.12)), p - Vector3(f * 0.4, 0, 0))])
		for z: float in [-0.6, 0.5]:
			dizim.append([_kayit("kup_%d" % i, "esya_kup_dik", 0.35 + 0.3 * absf(z)), Transform3D(Basis(Vector3.UP, z * 5.0 + i) * Basis.from_scale(Vector3(0.68, 0.86, 0.68)), p + Vector3(-f * 0.9, 0, z))])
	for q: Vector3 in TABELA:
		a.direk(q, q + Vector3(0, 2.08, 0), 0.055, 0.048, Orgu.Parca.kod(15), 0.45, 0.2)
		for j in 2:
			a.kutu(Transform3D(Basis(Vector3.FORWARD, 0.006 * (j * 2 - 1)), q + Vector3(0, 1.79 + j * 0.222, 0)), Vector3(2.4 - j * 0.05, 0.215, 0.05), Orgu.Parca.kod(14, 28), 0.5 + 0.1 * j, 0.1)
	_kayik(yer, a, dizim)
	var cesme := Orgu.cesme(2.0, 0.70, 2.90)
	if cesme != "":
		dizim.append([_kayit("cesme", cesme, 0.5), Transform3D(Basis(Vector3.UP, PI / 8.0), CESME)])
	_mangala(yer, a, dizim)
	_ag_koy(kok, "tezgah", a)
	a = Orgu.Parca.new(7)
	for i in guv.size():
		_guvercin(a, guv[i], i * 2.399)
	_ag_koy(kok, "guvercin", a, 40.0)


## Niko'nun kuzeninin kayığı: iki sehpanın üstünde; kutusu, etkileşimi ve yazısı eski yerinde
static func _kayik(yer: Node3D, a: Orgu.Parca, dizim: Array) -> void:
	var kb := ByzCity.NIKO_POS + Vector3(2.6, 0, 0.9)
	for c in yer.get_children():
		if c is Person or c is Label3D or c is Area3D or c is CollisionObject3D or not c is Node3D:
			continue
		var p := (c as Node3D).position - kb
		if absf(p.x) < 0.75 and absf(p.z) < 1.3 and p.y > 0.2 and p.y < 1.6 and String(c.name) != "SemtSaray" and not c.has_meta("interact_id"):
			Kur.cizimi_kapat(c)
	dizim.append([_kayit("kayik", "kayik_2", 0.5), Transform3D(Basis.from_scale(Vector3.ONE * 0.68), kb + Vector3(0, 0.755, 0))])
	var ah := Orgu.Parca.kod(14, 19)
	for z: float in [-0.8, 0.8]:
		for s: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				a.direk(kb + Vector3(s * 0.46, 0, z + y * 0.17), kb + Vector3(s * 0.30, 0.56, z + y * 0.03), 0.032, 0.028, ah, 0.45, 0.25, 6)
		a.kutu(Transform3D(Basis(), kb + Vector3(0, 0.575, z)), Vector3(1.02, 0.09, 0.11), ah, 0.5, 0.2)
	a.direk(kb + Vector3(-0.6, 0, 1.2), kb + Vector3(-0.6, 1.62, 1.185), 0.034, 0.028, Orgu.Parca.kod(15), 0.45, 0.2, 7)
	a.kutu(Transform3D(Basis(), kb + Vector3(-0.6, 1.45, 1.2)), Vector3(1.0, 0.3, 0.046), Orgu.Parca.kod(14, 28), 0.55, 0.1)


## Batı kilisesi (_build_skyline: 8 × 7 × 10 kutu, silindir kasnak, top kubbe). Yerine kitin kapalı haç kilisesi: gövdesi kutunun
## yüzlerine oturur, apsisleri doğuya (−x) 1,3 m taşar. Taşan apsis katıdır, onun için yalnız --semt-arsa'da konur; bayrak yoksa eskisi durur.
static func _kilise(yer: Node3D, kok: Node3D, dizim: Array, golge: Array) -> void:
	var p := Vector3(-17.0, 0, 6.0)
	if not Bayrak.arsa_acik() or not Kit.var_mi("kilise_hac"):
		return
	var var_mi := false
	for c in yer.get_children():
		if not c is Node3D or String(c.name) == "SemtSaray" or c is Person:
			continue
		var q := (c as Node3D).position - p
		if Vector2(q.x, q.z).length() < 2.6 and q.y > 3.0:
			var_mi = var_mi or c is StaticBody3D
			Kur.cizimi_kapat(c)
	if not var_mi:
		return
	# yandaki 4,8 m'lik galeri merdiveni sokağın üstüne düşer; eşiğin önündeki dökük döşeme hub taşıyla aynı düzlemde; apsis
	# dibindeki devrik taşların çarpışması yok: üçü bırakılır
	var ad := Orgu.kirp("kilise_hac", [AABB(Vector3(-20, -2, 2.6), Vector3(20 - 5.56, 7.0, 3.6)), AABB(Vector3(-4, -1, 6.58), Vector3(8, 1.05, 4)),
		AABB(Vector3(-7, -1, -4.75), Vector3(7 - 5.56, 1.3, 0.91)), AABB(Vector3(-7, -1, -4.75), Vector3(1.7, 1.3, 0.638)), AABB(Vector3(5.42, -1, -4.8), Vector3(1.0, 1.3, 0.688))])
	var olcek := Vector3(10.0 / 11.0, 0.86, 8.0 / 9.8)
	var x := Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(olcek), p + Vector3(-0.8 * olcek.z, 0, 0))
	dizim.append([_kayit("kilise", ad, 0.5), x])
	golge.append([ad, x])
	var g := StaticBody3D.new()
	g.name = "KiliseApsis"
	g.position = x.origin
	g.rotation.y = PI * 0.5
	kok.add_child(g)
	for b: Array in (Kit.ek("kilise_hac")["carp"] as Array).slice(2, 5) + [[0.0, 0.05, 6.15, 2.6, 0.30, 0.9]]:      # sonuncu: kapı basamağı
		var s := CollisionShape3D.new()
		var k := BoxShape3D.new()
		k.size = Vector3(b[3], b[4], b[5]) * olcek
		s.shape = k
		s.position = Vector3(b[0], b[1], b[2]) * olcek
		g.add_child(s)


# ---------------------------------------------------------------- kançılaryanın dış yüzü (_build_chancery: revak, dam, dış duvar)

## Bugün: yarıçapı değişmeyen beyaz silindirler, düz kiriş, 29 m'lik turuncu üçgen prizma. Yerine 3 m'lik revak gözleri (sütunlar aynı
## yerde), kesme taş duvar yüzü, iki yamaçlı kiremit dam ve kapının üstünde kalkan. Çarpışma, tabela yazısı ve İÇ mekân aynı kalır.
static func _kancilarya(sehir: ByzCity, yer: Node3D, kok: Node3D, dizim: Array) -> void:
	var z0 := ByzCity.HALL_Z0
	var z1 := ByzCity.ROOM_Z1
	var hw := 3.5 * ByzCity.ROOM_W
	var n := 0
	for c in yer.get_children():
		if not c is Node3D or c is Person or c is Label3D or c is Area3D or c is Light3D or c == kok:
			continue
		var p := (c as Node3D).position
		if absf(p.z - (z0 + 1.0)) < 0.01 and absf(p.x) > 2.9 and absf(p.x) < 12.1 and absf(fposmod(p.x, 3.0)) < 0.01:      # sütun, taban, başlık
			Kur.cizimi_kapat(c)
			n += 1
		elif absf(p.x) < 0.01 and (absf(p.y - 5.05) < 0.01 and absf(p.z - z0 - 0.8) < 0.01 or absf(p.y - 6.4) < 0.01 or absf(p.y - 4.0) < 0.01 and absf(p.z - z0 - 0.2) < 0.01):
			Kur.cizimi_kapat(c)                      # kiriş, dam, altın yuvarlak ve ☧, tabela tahtası (yazısı durur)
			n += 1
	if n < 10:
		return
	# --- revak: sütun ekseni duvarın 0,85 m önünde (kitte 2,6): ön 1,1 m olduğu gibi, arkası kısalır
	var kis := func(p: Vector3) -> Array:
		return [Vector3(p.x, p.y, p.z - 1.75), Vector3.ONE] if p.z >= 2.2 else [Vector3(p.x, p.y, 0.02 + p.z * 0.43 / 2.2), Vector3(1, 1, 2.2 / 0.43)]
	var goz := Orgu.bicim("carsi_revak30_a", "kis", kis)
	var uc := Orgu.bicim("carsi_revak_uc", "kis", kis)
	var yuz := z0 + 0.15
	for x: float in [-12.0, -9.0, -6.0, 3.0, 6.0, 9.0]:
		dizim.append([_kayit("kanc_revak", goz, 0.4 + 0.05 * fposmod(x, 4.0)), Transform3D(Basis(), Vector3(x, 0, yuz))])
	for x: float in [-12.0, -3.0, 3.0, 12.0]:
		dizim.append([_kayit("kanc_revak_uc", uc), Transform3D(Basis(), Vector3(x, 0, yuz))])
	for x: float in [-12.0, -9.0, -6.0, -3.0, 3.0, 6.0, 9.0, 12.0]:
		dizim.append([_kayit("kanc_sutun", "carsi_revak_sutun_a", 0.3 + 0.03 * absf(x)), Transform3D(Basis(Vector3.UP, x), Vector3(x, 0, z0 + 1.0))])
	# --- dış duvar yüzü: kitin taş-tuğla duvarının yalnız ön yüzü, eski duvarın 1 cm önünde; boyu 5,2 m'ye uzar, harpuştası dam altında silme olur
	var yz := func(p: Vector3) -> Array:
		if p.z < 0.04:
			return []
		return [Vector3(p.x, p.y * 1.257 if p.y < 3.7 else 4.65 + (p.y - 3.7), maxf(p.z, 0.2) - 0.292), Vector3(1, 0.8, 1)]
	var pa := [Orgu.bicim("dini_duvar25_a", "yuz", yz), Orgu.bicim("dini_duvar25_b", "yuz", yz)]
	var sira := func(bas: Vector3, yon: float, boy: float) -> void:      # bas: dışarıdan bakınca sol alt köşe
		var ad := maxi(1, roundi(boy / 2.5))
		for i in ad:
			dizim.append([_kayit("kanc_duvar", pa[(i + int(yon)) % 2], 0.35 + 0.1 * (i % 4)),
				Transform3D(Basis(Vector3.UP, yon) * Basis.from_scale(Vector3(boy / (ad * 2.5), 1, 1)), bas + Vector3(i * boy / ad, 0, 0).rotated(Vector3.UP, yon))])
	sira.call(Vector3(-hw - 0.15, 0, yuz), 0.0, hw + 0.15 - 1.2)
	sira.call(Vector3(1.2, 0, yuz), 0.0, hw + 0.15 - 1.2)
	sira.call(Vector3(hw + 0.15, 0, yuz), PI * 0.5, z0 - z1 + 0.3)
	sira.call(Vector3(hw + 0.15, 0, z1 - 0.15), PI, hw * 2.0 + 0.3)
	if not sehir.with_cell:                          # Bölüm 6'nın hücresi batı duvarına dayanır
		sira.call(Vector3(-hw - 0.15, 0, z1 - 0.15), -PI * 0.5, z0 - z1 + 0.3)
	# --- kapı sövesi, tabela tahtası, kalkan
	var a := Orgu.Parca.new(77)
	var mer := Orgu.Parca.kod(4, 13)
	var tas := Orgu.Parca.kod(1, 13)
	for s: float in [-1.0, 1.0]:
		a.kutu(Transform3D(Basis(), Vector3(s * 1.33, 1.60, yuz + 0.02)), Vector3(0.27, 3.2, 0.16), mer, 0.45, 0.2, 0.02)
	a.kutu(Transform3D(Basis(), Vector3(0, 3.37, yuz + 0.03)), Vector3(3.1, 0.34, 0.20), mer, 0.5, 0.15, 0.025)
	for r in 3:                                     # sövenin üstü, saçağa dek kesme taş
		for i in 3:
			a.kutu(Transform3D(Basis(), Vector3(-0.83 + i * 0.83, 3.78 + r * 0.475, yuz + 0.004)), Vector3(0.82, 0.465, 0.03), tas, 0.35 + 0.3 * a.r.randf(), 0.2, 0.012)
	a.kutu(Transform3D(Basis(), Vector3(0, 4.0, z0 + 0.2)), Vector3(5.0, 0.7, 0.10), Orgu.Parca.kod(14, 44), 0.42, 0.15, 0.015)
	for s: float in [-1.0, 1.0]:
		a.kutu(Transform3D(Basis(), Vector3(0, 4.0 + s * 0.37, z0 + 0.2)), Vector3(5.12, 0.07, 0.13), Orgu.Parca.kod(14, 19), 0.5, 0.2, 0.01)
	var tep := 6.95
	var yan := 3.35
	var zk := yuz + 0.06
	a.yuz([Vector3(-yan, 5.18, zk), Vector3(yan, 5.18, zk), Vector3(0, tep, zk)], [Vector3.BACK], Orgu.Parca.kod(5, 19), 0.5, 0.15)
	a.kutu(Transform3D(Basis(), Vector3(0, 5.22, zk + 0.05)), Vector3(yan * 2.0 + 0.2, 0.16, 0.24), mer, 0.45, 0.2, 0.02)
	var egim := atan2(tep - 5.18, yan)
	for s: float in [-1.0, 1.0]:
		a.kutu(Transform3D(Basis(Vector3.BACK, -s * egim), Vector3(s * yan * 0.5, (5.18 + tep) * 0.5 + 0.05, zk + 0.06)), Vector3(sqrt(yan * yan + (tep - 5.18) * (tep - 5.18)) + 0.1, 0.16, 0.26), mer, 0.5, 0.2, 0.02)
	a.direk(Vector3(0, 5.92, zk - 0.02), Vector3(0, 5.92, zk + 0.09), 0.50, 0.48, mer, 0.55, 0.1, 24)      # mermer yuvarlakta porfir ☧
	var por := Orgu.Parca.kod(4, 17)
	for s: float in [-38.0, 38.0]:
		a.kutu(Transform3D(Basis(Vector3.BACK, deg_to_rad(s)), Vector3(0, 5.88, zk + 0.10)), Vector3(0.06, 0.62, 0.05), por, 0.4, 0.1, 0.008)
	a.kutu(Transform3D(Basis(), Vector3(0, 5.92, zk + 0.105)), Vector3(0.06, 0.80, 0.05), por, 0.4, 0.1, 0.008)
	for i in 9:                                     # P'nin halkası
		var t := PI * 0.5 - PI * i / 8.0
		a.kutu(Transform3D(Basis(Vector3.BACK, t), Vector3(0.03 + cos(t) * 0.12, 6.19 + sin(t) * 0.11, zk + 0.105)), Vector3(0.05, 0.055, 0.05), por, 0.4, 0.1, 0.006)
	# --- dam: iki yamaç, mahya doğu–batı; yan kalkanlar taş
	var ys := 5.30
	var eg := 0.42
	var zo := yuz + 0.45
	var za := z1 - 0.60
	var zm := (zo + za) * 0.5
	var ym := ys + (zo - zm) * eg
	for s: float in [-1.0, 1.0]:
		a.yuz([Vector3(s * (hw + 0.12), 5.0, z0 + 0.1), Vector3(s * (hw + 0.12), 5.0, z1 - 0.1), Vector3(s * (hw + 0.12), ym - 0.06, zm)], [Vector3(s, 0, 0)], Orgu.Parca.kod(3), 0.5, 0.2)
	a.kutu(Transform3D(Basis(), Vector3(0, ys - 0.07, zo - 0.05)), Vector3(hw * 2.0 + 0.7, 0.10, 0.05), Orgu.Parca.kod(14, 18), 0.4, 0.2)
	# saçak altı: iç tavanın alnını (turuncu döşeme kutusu, y 4,95–5,25; içeriden tavan olduğu için kalır) taş silme örter, silmeden saçağa
	# tahta kaplama ve mertek uçları gider
	for sy: float in [1.0, -1.0]:
		var zd := yuz if sy > 0.0 else z1 - 0.15
		var zs := zo if sy > 0.0 else za
		a.kutu(Transform3D(Basis(), Vector3(0, 5.13, zd + sy * 0.03)), Vector3(hw * 2.0 + 0.36, 0.26, 0.16), Orgu.Parca.kod(2), 0.45, 0.2, 0.02)
		a.kapali = 0.55
		a.kutu(Transform3D(Basis(), Vector3(0, 5.275, (zd + zs) * 0.5)), Vector3(hw * 2.0 + 0.6, 0.03, absf(zs - zd)), Orgu.Parca.kod(14, 18), 0.4, 0.2)
		a.kapali = 0.8
		for i in 47:
			a.kutu(Transform3D(Basis(), Vector3(-hw - 0.02 + i * (hw * 2.0 + 0.04) / 46.0, 5.215, (zd + zs) * 0.5 + sy * 0.05)), Vector3(0.09, 0.10, absf(zs - zd) - 0.06), Orgu.Parca.kod(15, 19), 0.3 + 0.3 * a.r.randf(), 0.2, 0.008)
		a.kapali = 1.0
	var mah := int((hw * 2.0 + 0.7) / 0.42)
	for i in mah:                                   # mahya kiremitleri
		var x := -hw - 0.35 + (i + 0.5) * (hw * 2.0 + 0.7) / mah
		_kiremit(a, Vector3(x - 0.24, ym + 0.03, zm), Vector3(1, 0.03, 0), Vector3.UP, 0.48, 0.13)
	for i in 9:
		_kiremit(a, Vector3(0, tep + 0.10, zk + 0.22 - i * 0.40), Vector3(0, 0.02, -1), Vector3.UP, 0.46, 0.12)
	_ag_koy(kok, "kancilarya", a)
	var l := Vector2(zo - zm, ym - ys).length()
	var ser := Orgu.Parca.new(19)
	_dam_serit(ser, 1.2, l)
	var ba := Basis(Vector3.RIGHT, atan(eg))         # serit düzlemi: x saçak boyu, −z yukarı
	var xs: Array[Transform3D] = []
	var ns := 24
	var e := (hw * 2.0 + 0.7) / (ns * 1.2)
	for i in ns:
		var x := -hw - 0.35 + i * 1.2 * e
		xs.append(Transform3D(ba * Basis.from_scale(Vector3(e, 1, 1)), Vector3(x, ys, zo)))
		xs.append(Transform3D(Basis(Vector3.UP, PI) * ba * Basis.from_scale(Vector3(e, 1, 1)), Vector3(-x, ys, za)))
	_serit_koy(kok, ser, xs, "kanc_dam")
	# kalkanın küçük damı: mahyası öne, iki yamacı yana
	var ser2 := Orgu.Parca.new(23)
	_dam_serit(ser2, 1.2, Vector2(yan + 0.15, (yan + 0.15) * (tep - 5.18) / yan).length())
	xs = []
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var b := Basis(Vector3.UP, s * PI * 0.5) * Basis(Vector3.RIGHT, egim)
			var bas := zk + 0.22 if s > 0.0 else zk + 0.22 - 3.6
			xs.append(Transform3D(b, Vector3(s * (yan + 0.15), 5.18, bas - s * i * 1.2) + Vector3(0, 0.05, 0)))
	_serit_koy(kok, ser2, xs, "kanc_kalkan_dam")


static func _serit_koy(kok: Node3D, ser: Orgu.Parca, xs: Array[Transform3D], ad: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Orgu.bitir(ser)
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(0.35 + 0.3 * fposmod(sin(i * 5.3) * 71.3, 1.0), 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = ad
	mi.multimesh = mm
	for m: String in ["no_walk", "no_bake", "birlik_yok"]:
		mi.set_meta(m, true)
	kok.add_child(mi)


## Alaturka kiremit: yarım boru; o ucunda başlar, d boyunca l metre, tepesi u'ya bakar; öne doğru açılır
static func _kiremit(a: Orgu.Parca, o: Vector3, d: Vector3, u: Vector3, l: float, r: float) -> void:
	d = d.normalized()
	var x := d.cross(u).normalized()
	var y := x.cross(d).normalized()
	var kd := Orgu.Parca.kod(17, [21, 21, 23, 25, 26, 22][a.r.randi() % 6])
	var ton := 0.35 + 0.3 * a.r.randf()
	for i in 4:
		var t0 := PI * i / 4.0
		var t1 := PI * (i + 1) / 4.0
		var n0 := x * cos(t0) + y * sin(t0)
		var n1 := x * cos(t1) + y * sin(t1)
		a.yuz([o + n0 * r, o + n1 * r, o + d * l + n1 * r * 0.82, o + d * l + n0 * r * 0.82], [n0, n1, n1, n0], kd, ton, 0.15)


## Dam şeridi: yerel x 0…en (saçak), −z yukarı, +y dışa. Oluk kiremidi (alt) düz yüz, kapak kiremidi yarım boru
static func _dam_serit(a: Orgu.Parca, en: float, l: float) -> void:
	a.kapali = 0.7
	a.yuz([Vector3(0, 0, 0), Vector3(en, 0, 0), Vector3(en, 0, -l), Vector3(0, 0, -l)], [Vector3.UP], Orgu.Parca.kod(17, 24), 0.4, 0.35)
	a.kapali = 1.0
	var n := int(en / 0.24)
	var m := ceili(l / 0.36)
	for i in n:
		for j in m:
			_kiremit(a, Vector3((i + 0.5) * en / n + a.r.randf_range(-0.008, 0.008), 0.022, 0.05 - j * l / m), Vector3(0, -0.035, -1), Vector3.UP, l / m + 0.06, 0.088)
	# saçak ucunda kiremit ağızlarının ardı: harç
	a.yuz([Vector3(0, -0.05, 0.0), Vector3(en, -0.05, 0.0), Vector3(en, 0.07, 0.0), Vector3(0, 0.07, 0.0)], [Vector3.BACK], Orgu.Parca.kod(7), 0.4, 0.4)


## Avludaki mangala masası (_build_palace'ın düz turuncu kutusu) ve taburesi; kutusu ve etkileşimi aynı yerde
static func _mangala(yer: Node3D, a: Orgu.Parca, dizim: Array) -> void:
	var mt := ByzCity.EMPEROR_POS + Vector3(0.6, 0, 4.2)
	for c in yer.get_children():
		if not c is Node3D or c is Person or c is Label3D or c is Area3D or c is Light3D:
			continue
		var p := (c as Node3D).position - mt
		if absf(p.x) < 0.5 and p.z > -0.2 and p.z < 0.8 and p.y > 0.15 and p.y < 0.85:
			Kur.cizimi_kapat(c)
	dizim.append([_kayit("mangala_masa", "esya_masa_kaba", 0.45), Transform3D(Basis.from_scale(Vector3(0.72, 0.92, 0.88)), mt)])
	dizim.append([_kayit("mangala_tabure", "esya_tabure_a", 0.5), Transform3D(Basis(Vector3.UP, 0.4), mt + Vector3(0, 0, 0.75))])
	var y := 0.745
	a.kutu(Transform3D(Basis(Vector3.UP, 0.03), mt + Vector3(0, y + 0.03, 0)), Vector3(0.95, 0.055, 0.36), Orgu.Parca.kod(14, 18), 0.45, 0.15, 0.012)
	var koyu := Orgu.Parca.kod(16)
	for i in 6:
		for r: float in [-0.085, 0.085]:
			var o := mt + Vector3(-0.30 + i * 0.12, y + 0.057, r)
			a.direk(o, o + Vector3(0, 0.0025, 0), 0.044, 0.042, koyu, 0.4, 0.2, 10)
			for t in a.r.randi_range(2, 4):         # taşlar
				a.kutu(Transform3D(Basis(Vector3.UP, a.r.randf() * 3.0), o + Vector3(a.r.randf_range(-0.022, 0.022), 0.008, a.r.randf_range(-0.022, 0.022))), Vector3(0.017, 0.013, 0.014), Orgu.Parca.kod(4), a.r.randf_range(0.3, 0.7), 0.1, 0.004)
	for s: float in [-1.0, 1.0]:
		a.kutu(Transform3D(Basis(Vector3.UP, 0.03), mt + Vector3(s * 0.415, y + 0.058, 0)), Vector3(0.075, 0.004, 0.27), koyu, 0.4, 0.2, 0.001)


## Çeşmenin kenarında uyuyan kedi (turuncu küreler yerine)
static func _kedi(yer: Node3D, dizim: Array) -> void:
	var o := Vector3(1.9, 0.72, -15.2)
	for c in yer.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).position.distance_to(o) < 0.35:
			Kur.cizimi_kapat(c)
	dizim.append([_kayit("kedi", "esya_kedi_b", 0.5), Transform3D(Basis(Vector3.UP, 2.0) * Basis.from_scale(Vector3.ONE * 1.15), Vector3(1.80, 0.70, -15.22))])


# ---------------------------------------------------------------- KARAR 12: kapalı taht salonunun yeri ve ona varan cadde

## Salonu F2 kurar: iç hacim x −31,5…−16,5 · z −21,8…−6,2, her yana 1,5 m duvar ve saçak payı. Bu alanda ve doğu kapısının 3 m önünde
## şehrin evi, tezgâhı, ağacı durmaz; çevresinde en az 2 m sokak kalır.
const SALON := Rect2(-33.0, -23.3, 18.0, 18.6)
const KAPI_ONU := Rect2(-15.0, -18.5, 3.0, 8.5)
const SOKAK_PAY := 2.0
## Nöbetçilerin yeri (kapının iki yanı; yüzleri caddeye, +x). Kişileri F2 koyar
const NOBET := [Vector3(-14.35, 0, -11.8), Vector3(-14.35, 0, -16.2)]


## Sokak süsünün ve yürüyenlerin giremeyeceği saray dikdörtgeni (byz_city.gd, Dressing "reserved"): salon ve kapının önü.
## Bayrak kapalıyken eski avlu alanı.
static func salon_alani() -> Rect2:
	return Rect2(-34.0, -25.0, 22.5, 22.0) if Bayrak.var_mi() and Bayrak.acik(SEMT) and Bayrak.arsa_acik() else Rect2(-34.0, -25.0, 10.0, 22.0)


static func _salonda(p: Vector2) -> bool:
	return SALON.grow(1.0).has_point(p) or KAPI_ONU.grow(0.8).has_point(p)


## Salona 2 m'den yakın dolgu evi (yalnız (−14,52; −2,19)) çarpışmasıyla birlikte kalkar. Evin yeri _RESERVED'la değil burada çözülür:
## _build_fill'de bir evi atlamak sayı dizisini kaydırır, ondan sonraki bütün evlerin yeri değişir.
static func _salon_yeri(yer: Node3D) -> void:
	for c in yer.get_children():
		if not c is StaticBody3D or not c.has_meta("facade") or c.get_child_count() == 0 or not c.get_child(0) is CollisionShape3D:
			continue
		var b: Vector3 = ((c.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
		var g := (c as Node3D).position
		var ab := (c as Node3D).transform * AABB(-b * 0.5, b)
		if not SALON.grow(SOKAK_PAY).intersects(Rect2(ab.position.x, ab.position.z, ab.size.x, ab.size.z)):
			continue
		for d in yer.get_children():
			if d is Node3D and not d is CollisionObject3D and not d is Person:
				var q := (d as Node3D).position - g
				if absf(q.z) < 0.001 and (absf(q.x) < 0.001 or absf(q.x - b.x * 0.25) < 0.001):
					Kur.cizimi_kapat(d)
		yer.remove_child(c)
		c.queue_free()
		print("SEMTSARAY salon_evi_kalkti=(%.2f; %.2f)" % [g.x, g.z])


## Kapıya varan son 15 m: kuzeyde dört, güneyde (evin batısındaki ara sokağın ağzında) iki servi, mermer çerçeveli taş çukurda; kapının
## iki yanında döşemeye gömülü nöbet taşı. Yollar açık: dizinin iki ucu ve ağaç araları geçilir.
static func _resmi_cadde(kok: Node3D) -> void:
	var a := Orgu.Parca.new(31)
	var mer := Orgu.Parca.kod(4, 13)
	var g := StaticBody3D.new()
	g.name = "ResmiCadde"
	kok.add_child(g)
	var dizim: Array = []
	var yer := [Vector3(-11.1, 0, -19.3), Vector3(-8.7, 0, -19.3), Vector3(-6.3, 0, -19.3), Vector3(-3.9, 0, -19.3), Vector3(-10.7, 0, -12.5), Vector3(-10.7, 0, -9.4)]
	for i in yer.size():
		var o: Vector3 = yer[i]
		for s: float in [-1.0, 1.0]:
			a.kutu(Transform3D(Basis(), o + Vector3(0, 0.05, s * 0.48)), Vector3(1.10, 0.16, 0.14), mer, 0.4 + 0.2 * a.r.randf(), 0.25, 0.015)
			a.kutu(Transform3D(Basis(), o + Vector3(s * 0.48, 0.05, 0)), Vector3(0.14, 0.158, 0.82), mer, 0.4 + 0.2 * a.r.randf(), 0.25, 0.015)
		a.yuz([o + Vector3(-0.42, 0.07, 0.42), o + Vector3(0.42, 0.07, 0.42), o + Vector3(0.42, 0.07, -0.42), o + Vector3(-0.42, 0.07, -0.42)], [Vector3.UP], Orgu.Parca.kod(18), 0.35, 0.3)
		var boy := (6.3 + 0.35 * fposmod(sin(i * 7.1) * 31.7, 1.0)) / 12.4
		dizim.append([_kayit("resmi_servi_%d" % i, "servi_a" if i % 2 == 0 else "servi_b", 0.4 + 0.05 * (i % 3)),
			Transform3D(Basis(Vector3.UP, i * 2.1) * Basis.from_scale(Vector3(boy, boy, boy)), o + Vector3(0, 0.05, 0))])
		var alt := CollisionShape3D.new()
		var kb := BoxShape3D.new()
		kb.size = Vector3(1.10, 0.26, 1.10)
		alt.shape = kb
		alt.position = o
		g.add_child(alt)
		var govde := CollisionShape3D.new()
		var sl := CylinderShape3D.new()
		sl.radius = 0.32
		sl.height = 2.6
		govde.shape = sl
		govde.position = o + Vector3(0, 1.3, 0)
		g.add_child(govde)
	for i in NOBET.size():
		var o: Vector3 = NOBET[i]
		a.kutu(Transform3D(Basis(), o + Vector3(0, -0.012, 0)), Vector3(1.0, 0.05, 1.0), mer, 0.55, 0.12, 0.006)
		a.kutu(Transform3D(Basis(Vector3.UP, PI * 0.25), o + Vector3(0, -0.009, 0)), Vector3(0.56, 0.05, 0.56), Orgu.Parca.kod(4, 17), 0.4, 0.1, 0.004)
		var m := Marker3D.new()
		m.name = "NobetYeri_%d" % i
		m.position = o
		kok.add_child(m)
	_ag_koy(kok, "resmi_cadde", a)
	var k := Node3D.new()
	k.name = "ResmiServi"
	kok.add_child(k)
	Kur.diz(k, dizim)


## Avlunun ve sokakların servileri: ByzCity onları yapılar kurulduktan sonra, iki fizik karesi bekleyip diker; dikilince
## çizimleri kitin servisine döner (yeri, boyu ve gövde çarpışması aynı).
static func _serviler(yer: Node3D, kok: Node3D) -> void:
	for i in 12:
		await kok.get_tree().physics_frame
		if not is_instance_valid(kok) or not kok.is_inside_tree():
			return
		var dizim: Array = []
		for c in yer.get_children():
			if c is MultiMeshInstance3D and c.has_meta("xforms") and not c.has_meta("semt_gizli") and (c as MultiMeshInstance3D).multimesh.mesh == Scenery.cypress_slim_mesh():
				Kur.cizimi_kapat(c)
				if Bayrak.arsa_acik():         # kaldırılan ağacın görünmez gövdesi de kalkar
					for s in c.find_children("*", "CollisionShape3D", true, false):
						var sp: Vector3 = yer.global_transform.affine_inverse() * (s as Node3D).global_position
						if _salonda(Vector2(sp.x, sp.z)):
							s.queue_free()
				for x: Transform3D in c.get_meta("xforms"):
					var yp := Vector2(x.origin.x, x.origin.z)
					if Bayrak.arsa_acik() and _salonda(yp):
						continue
					var n := dizim.size()
					var boy := 6.5 * x.basis.get_scale().y / 12.4
					dizim.append([_kayit("servi_%d" % n, "servi_a" if n % 2 == 0 else "servi_b", 0.35 + 0.1 * (n % 4)),
						Transform3D(Basis(Vector3.UP, n * 2.4) * Basis.from_scale(Vector3(boy * 1.05, boy, boy * 1.05)), x.origin)])
		if not dizim.is_empty():
			var k := Node3D.new()
			k.name = "Serviler"
			kok.add_child(k)
			Kur.diz(k, dizim)
			print("SEMTSARAY servi=%d" % dizim.size())
			return


static func _ag_koy(kok: Node3D, ad: String, a: Orgu.Parca, son := 0.0) -> MeshInstance3D:
	if a.v.is_empty():
		return null
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = Orgu.bitir(a)
	if son > 0.0:
		mi.visibility_range_end = son
	for m: String in ["no_walk", "no_bake", "birlik_yok"]:
		mi.set_meta(m, true)
	kok.add_child(mi)
	return mi


## İki evin arasındaki dar sokağın ağzı: tuğla kemerli kısa tonoz (eski kutu: y 4,3–4,9, sokak 1,5 m)
static func _gecit(a: Orgu.Parca, sx: float, z: float) -> void:
	var tas := Orgu.Parca.kod(3)
	var tug := Orgu.Parca.kod(5, 19)
	var y0 := 3.62
	var rr := 0.752
	for uc: float in [4.86, 9.14]:
		var x := sx * uc
		var d := signf(7.0 - uc) * -sx          # yüzün baktığı yön
		for i in 11:
			var t := PI * (i + 0.5) / 11.0
			var b := Basis(Vector3(1, 0, 0), t - PI * 0.5)
			var m := Transform3D(b, Vector3(x, y0 + sin(t) * (rr + 0.115), z - cos(t) * (rr + 0.115)))
			a.kutu(m, Vector3(0.30, 0.23, PI * (rr + 0.1) / 11.0 * 0.90), tug, 0.35 + 0.3 * a.r.randf(), 0.18, 0.010)
		# kemer omzu ve üstü: kemerin arkasından çatıya kadar moloz örgü
		var xy := x - d * 0.02
		for i in 8:
			var z0 := -0.75 + 1.5 * i / 8.0
			var z1 := z0 + 1.5 / 8.0
			var e0 := y0 + sqrt(maxf(0.0, 0.96 - z0 * z0)) - 0.02
			var e1 := y0 + sqrt(maxf(0.0, 0.96 - z1 * z1)) - 0.02
			a.yuz([Vector3(xy, e0, z + z0), Vector3(xy, e1, z + z1), Vector3(xy, 4.98, z + z1), Vector3(xy, 4.98, z + z0)], [Vector3(d, 0, 0)], tas, 0.5, 0.2)
		for i in 4:
			a.kutu(Transform3D(Basis(Vector3.UP, 0.02 * (i - 1)), Vector3(x, 5.02 + 0.01 * (i % 2), z - 0.565 + i * 0.376)), Vector3(0.42, 0.12, 0.365), Orgu.Parca.kod(1), 0.4 + 0.2 * a.r.randf(), 0.25, 0.018)
	a.yuz([Vector3(sx * 4.8, 4.99, z - 0.76), Vector3(sx * 9.2, 4.99, z - 0.76), Vector3(sx * 9.2, 4.99, z + 0.76), Vector3(sx * 4.8, 4.99, z + 0.76)], [Vector3.UP], Orgu.Parca.kod(18), 0.5, 0.3)
	a.kapali = 0.42
	for i in 10:
		var t0 := PI * i / 10.0
		var t1 := PI * (i + 1) / 10.0
		var q0 := Vector3(0, y0 + sin(t0) * rr, z - cos(t0) * rr)
		var q1 := Vector3(0, y0 + sin(t1) * rr, z - cos(t1) * rr)
		var n0 := Vector3(0, -sin(t0), cos(t0))
		var n1 := Vector3(0, -sin(t1), cos(t1))
		var l := Vector3(sx * 4.75, 0, 0)
		var g := Vector3(sx * 9.25, 0, 0)
		a.yuz([q0 + l, q1 + l, q1 + g, q0 + g], [n0, n1, n1, n0], tug, 0.45, 0.25, [Vector2(0, t0 * rr), Vector2(0, t1 * rr), Vector2(4.5, t1 * rr), Vector2(4.5, t0 * rr)])
	a.kapali = 1.0


## Çamaşır ipi: iki üst katın arasında, ortası y 5,20 (6b'de martının tüneği); üstünde ipe asılı bezler
static func _ip(a: Orgu.Parca, z: float, tohum: int) -> void:
	var y := func(x: float) -> float: return 5.20 + 0.20 * (x / 3.75) * (x / 3.75)
	for i in 10:
		var x0 := -3.75 + 0.75 * i
		a.direk(Vector3(x0, y.call(x0), z), Vector3(x0 + 0.75, y.call(x0 + 0.75), z), 0.011, 0.011, Orgu.Parca.kod(22, 42), 0.4, 0.2, 4)
	var renk := [41, 44, 46, 42, 41, 45]
	for c in 4:
		var en := a.r.randf_range(0.62, 0.95)
		var boy := a.r.randf_range(0.62, 1.05)
		var xo := -2.5 + c * 1.6 + a.r.randf_range(-0.12, 0.12)
		var f := a.r.randf() * TAU
		var pal: int = renk[(tohum * 2 + c) % renk.size()]
		a.kumas(func(s: float, t: float) -> Vector3:
			var x := xo + (s - 0.5) * en * (1.0 - 0.06 * t)
			var asma := 0.035 * absf(sin(s * PI * 3.0))
			return Vector3(x, y.call(x) - asma * (1.0 - t) - boy * t - 0.03 * t * sin(s * 5.0 + f), z + (0.02 + 0.07 * t) * sin(s * 9.0 + f) + 0.05 * t * sin(t * 2.0 + f)),
			7, 5, func(_i: int, _j: int) -> float: return Orgu.Parca.kod(22, pal), 0.42 + 0.16 * a.r.randf(), 0.10)


## Tezgâhın gölgeliği: dört direk (eski yerlerinde), üç mertek ve sarkan çizgili bez. Birincinin bezi y 2,47'de (martının tüneği)
static func _golgelik(a: Orgu.Parca, p: Vector3, f: float, pal: int) -> void:
	var y := func(t: float) -> float: return 2.60 - 0.26 * t
	var ah := Orgu.Parca.kod(14, 20)
	for z: float in [-1.0, 1.0]:
		for t: float in [0.03, 0.594]:
			var x := p.x + f * (-0.5 + 1.6 * t)
			a.direk(Vector3(x, 0, p.z + z), Vector3(x + a.r.randf_range(-0.01, 0.01), (y.call(t) as float) - 0.03, p.z + z), 0.042, 0.034, Orgu.Parca.kod(15), 0.45, 0.2, 7)
	for z: float in [-1.0, 0.0, 1.0]:
		a.direk(Vector3(p.x - f * 0.55, (y.call(0.0) as float) - 0.03, p.z + z), Vector3(p.x + f * 1.12, (y.call(1.02) as float) - 0.03, p.z + z), 0.026, 0.022, ah, 0.5, 0.15, 6)
	for t: float in [0.03, 0.594]:
		var x := p.x + f * (-0.5 + 1.6 * t)
		a.direk(Vector3(x, (y.call(t) as float) - 0.07, p.z - 1.12), Vector3(x, (y.call(t) as float) - 0.07, p.z + 1.12), 0.028, 0.028, ah, 0.45, 0.15, 6)
	a.kumas(func(s: float, t: float) -> Vector3:
		var zz := p.z + (s - 0.5) * 2.64
		var sar := 0.045 * sin(s * TAU) * sin(s * TAU) * sin(clampf(t * 1.25, 0.0, 1.0) * PI)
		if t > 0.8:                               # öne sarkan saçak: 20 cm, ucu dalgalı
			var d := (t - 0.8) / 0.2
			return Vector3(p.x + f * (1.12 + 0.015 * d * sin(s * 31.0)), (y.call(1.0) as float) - d * (0.17 + 0.035 * absf(sin(s * PI * 8.0))), zz)
		return Vector3(p.x + f * (-0.52 + 1.64 * t / 0.8), (y.call(t / 0.8) as float) - sar, zz),
		16, 5, func(i: int, _j: int) -> float: return Orgu.Parca.kod(22, pal if (i / 2) % 2 == 0 else 41), 0.5, 0.14)


## Güvercin: gövde, boyun, baş, gaga, kuyruk (≈120 üçgen)
static func _guvercin(a: Orgu.Parca, p: Vector3, yon: float) -> void:
	var b := Basis(Vector3.UP, yon)
	var o := Vector3(p.x, 0.0, p.z)
	var gov := [[-0.15, 0.075, 0.006], [-0.10, 0.090, 0.030], [-0.02, 0.100, 0.055], [0.05, 0.110, 0.056], [0.10, 0.135, 0.036], [0.125, 0.175, 0.024], [0.145, 0.200, 0.024], [0.170, 0.198, 0.010]]
	for i in gov.size() - 1:
		var g: Array = gov[i]
		var h: Array = gov[i + 1]
		var kd := Orgu.Parca.kod(22, 39 if i < 4 else 46)
		for j in 8:
			var t0 := TAU * j / 8.0
			var t1 := TAU * (j + 1) / 8.0
			var d0 := Vector3(cos(t0), sin(t0), 0)
			var d1 := Vector3(cos(t1), sin(t1), 0)
			a.yuz([o + b * (Vector3(0, g[1], g[0]) + d0 * g[2]), o + b * (Vector3(0, g[1], g[0]) + d1 * g[2]), o + b * (Vector3(0, h[1], h[0]) + d1 * h[2]), o + b * (Vector3(0, h[1], h[0]) + d0 * h[2])],
				[b * d0, b * d1, b * d1, b * d0], kd, 0.45, 0.1)
	a.kutu(Transform3D(b * Basis(Vector3.RIGHT, 0.12), o + b * Vector3(0, 0.078, -0.19)), Vector3(0.055, 0.008, 0.10), Orgu.Parca.kod(22, 43), 0.5, 0.1, 0.002)
	a.kutu(Transform3D(b, o + b * Vector3(0, 0.195, 0.180)), Vector3(0.008, 0.008, 0.026), Orgu.Parca.kod(22, 43), 0.4, 0.1, 0.002)
	for s: float in [-1.0, 1.0]:
		a.direk(o + b * Vector3(s * 0.022, 0.0, 0.015), o + b * Vector3(s * 0.022, 0.065, 0.005), 0.005, 0.005, Orgu.Parca.kod(22, 44), 0.5, 0.1, 4)

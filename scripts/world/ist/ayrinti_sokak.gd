extends RefCounted
## İstanbul v2 DOKU-3: SOKAK EŞYASI katmanı ("milyar parça" duygusu, 1453'e uyarlanmış). class_name yok:
## IstMahalleDoku preload eder. Her evin önüne (cephe dibine, sokağa taşmadan) mahalle türüne göre 0–3 öğe:
## fıçı, sepet, amfora, çuval, odun yığını, el arabası, saksı, tabure, sandık, testi, kütük, kedi, tavuk…; iskelede ağ, halat,
## balık kasası, yelken bezi, balya; sur dibinde taş/tuğla yığını, harç teknesi, gülle, ok sandığı.
## Çizim: her öğe türü Ayrinti kurucusundan BİR KEZ tek ağa pişirilir (Crowd._bake, köşe renkli); oyuncunun çevresinde (140 m)
## 48 m'lik hücrenin bütün öğeleri TEK ağa birleşir (hücre başına bir çizim; çarpışması yalnız büyük eşyada ve yakında, gölgesiz, görünürlük 125 m), kare
## başına bütçeyle akar, 210 m ötesi silinir. (Tür başına MultiMesh denendi: hücre × tür çizimi yerde bütçeyi aşıyordu.)

const MODEL := preload("res://scripts/world/ist/ayrinti_model.gd")
const HUCRE := 48.0
const ORTA := 66.0        # hücre merkezine bu uzaklıktan öte öğeler sınır kutusu (ortalama renk; 10 üçgen)
const UZAK := 125.0       # hücre merkezine uzaklık (hücre yarı köşegeni 34 m: 90 m içindeki öğe hep görünür)

## mahalle türü → [öğe, ağırlık]
const SEC := {
	"carsi": [["amfora", 3], ["sepet", 4], ["cuval", 4], ["fici", 3], ["sandik", 3], ["testi", 3], ["kumas_topu", 2], ["pithos", 1],
		["tabure", 2], ["saksi", 1], ["kedi", 1], ["el_arabasi", 1], ["kase_tezgahi", 1], ["mum_sehpasi", 1]],
	"liman": [["halat_rulo", 4], ["balik_kasasi", 4], ["fici", 3], ["yelken_bezi", 2], ["yun_balyasi", 2], ["sepet", 2], ["cuval", 2],
		["amfora", 2], ["kurek", 1], ["balik_agi", 1], ["kedi", 1], ["sandik", 2]],
	"sik": [["saksi", 4], ["odun_yigini", 2], ["sepet", 3], ["fici", 2], ["tabure", 3], ["testi", 3], ["kutuk_kutugu", 1], ["sandik", 1],
		["el_arabasi", 1], ["kedi", 2], ["tavuk", 2], ["amfora", 1], ["cop", 1], ["kutuk", 1]],
	"seyrek": [["odun_yigini", 3], ["saksi", 2], ["sepet", 2], ["tavuk", 3], ["kutuk_kutugu", 2], ["el_arabasi", 1], ["saman_balyasi", 2],
		["fici", 1], ["kedi", 1], ["ari_kovani", 1], ["testi", 1]],
	"sur_dibi": [["tas_yigini", 2], ["tugla_yigini", 2], ["harc_teknesi", 1], ["gulle_yigini", 2], ["ok_sandigi", 2], ["fici", 2],
		["odun_yigini", 2], ["sepet", 1], ["gabyon", 2], ["kazma_kurek", 1], ["kedi", 1], ["saksi", 1]],
}
const MEYDAN_SEC := {
	"carsi": [["tezgah", 3], ["bank", 2], ["amfora", 2], ["sepet", 2], ["testi", 2], ["kase_tezgahi", 2], ["terazi", 1], ["fici", 1]],
	"liman": [["balik_kasasi", 3], ["halat_rulo", 2], ["bank", 2], ["fici", 2], ["sepet", 2], ["balik_kurutma", 1]],
	"sik": [["bank", 3], ["testi", 2], ["sepet", 2], ["saksi", 2], ["tabure", 2], ["masa", 1], ["kedi", 1], ["amfora", 1]],
	"seyrek": [["bank", 2], ["yalak", 2], ["saman_balyasi", 2], ["testi", 1], ["tavuk", 2], ["sepet", 1]],
	"sur_dibi": [["bank", 2], ["ok_sandigi", 2], ["mizraklik", 1], ["fici", 2], ["mangal", 1], ["tas_yigini", 1]],
}
const ADET := {"carsi": [1, 3], "liman": [1, 3], "sik": [0, 2], "seyrek": [0, 2], "sur_dibi": [0, 2]}

var doku: Node3D
var sk: IstSokak
var stats := {}
var _mesh := {}
var noktalar := {}          # Vector2i(8 m) → PackedVector2Array (denetim: kişi eşyanın içinde mi)
var _hucre := {}            # Vector2i(48 m) → [[öğe, Transform3D]]
## Büyük eşyanın çarpışması (fıçının, odun yığınının içinden geçiliyordu): yalnız oyuncunun hücresi ve sekiz komşusunda
const BUYUK := ["fici", "sandik", "odun_yigini", "tas_yigini", "tugla_yigini", "el_arabasi", "kutuk_kutugu", "tezgah", "kase_tezgahi",
	"masa", "bank", "yalak", "pithos", "saman_balyasi", "yun_balyasi", "gabyon", "gulle_yigini", "ok_sandigi", "harc_teknesi",
	"balik_kasasi", "balik_kurutma", "mizraklik", "ari_kovani"]
var _kati := {}             # Vector2i(48 m) → StaticBody3D
var _sekil := {}            # öğe → BoxShape3D


func _init(doku_: Node3D, sk_: IstSokak) -> void:
	doku = doku_
	sk = sk_


func _tur(p: Vector2) -> String:
	var m := IstGeo.mahalle(p.x, p.y)
	var t := String(m.get("tur", "sik"))
	if t in ["bostan", "harabe", "kir"]:
		return "seyrek"
	return t if SEC.has(t) else "sik"


func _sec(liste: Array, rng: RandomNumberGenerator) -> String:
	var top := 0
	for e: Array in liste:
		top += int(e[1])
	var r := rng.randi_range(0, top - 1)
	for e: Array in liste:
		r -= int(e[1])
		if r < 0:
			return String(e[0])
	return String(liste[0][0])


## Nokta sokakta (yol hücresi) ve çevresi (r) evin/anıtın içine taşmıyor mu
## G22b: eski kayıtlar (dolgudan önceki evler ve meydanlar) dolgudan önceki ızgaraya göre denetlenir (sayı dizisi aynı)
var _taban := false

func _hc(x: float, z: float) -> int:
	return sk.cell_taban(x, z) if _taban else sk.cell(x, z)


func _yer_uygun(p: Vector2, r: float) -> bool:
	if IstGeo.su(p.x, p.y):
		return false
	var c := _hc(p.x, p.y)
	if c != 1 and c != 0 and c != 5 and c != 6:
		return false
	for a in 4:
		var q := p + Vector2.from_angle(a * PI * 0.5) * r
		var cq := _hc(q.x, q.y)
		if cq == 3 or cq == 4:
			return false
	return true


func kur() -> void:
	var t0 := Time.get_ticks_msec()
	# DOKU-4 (yükleme): yerleşim (hücre listeleri, noktalar) diskte; sokak verisi + zemin ızgarası + kod aynıysa
	var dk := doku as IstMahalleDoku
	var imza := IstSokak.onbellek_imza(["res://scripts/world/ist/ayrinti_sokak.gd", "res://scripts/world/ist/mahalle_doku.gd",
		"res://scripts/world/ist/ayrinti_api.gd", sk.ob_imza, dk._yh6 if dk != null else 0])
	var ob = IstSokak.onbellek_oku("sokak_esya", imza) if sk.ob_imza != "" else null
	if ob is Dictionary and ob.has("hucre"):
		_hucre = ob["hucre"]
		noktalar = ob["noktalar"]
		stats = ob["stats"]
		stats["kur_ms"] = Time.get_ticks_msec() - t0
		stats["onbellek"] = "okundu"
		print("ISTDOKU3 sokak_esyasi ", stats)
		return
	_kur_hesapla()
	if sk.ob_imza != "":
		IstSokak.onbellek_yaz("sokak_esya", imza, {"hucre": _hucre, "noktalar": noktalar, "stats": stats})


func _kur_hesapla() -> void:
	var t0 := Time.get_ticks_msec()
	var rng := RandomNumberGenerator.new()
	rng.seed = 145319
	var n := 0
	var tur_say := {}
	# G22b: sur ardı dolgusunun evleri (listenin sonunda, IstSokak.dolgu.taban'dan sonra) meydanlardan SONRA, kendi rng'siyle
	# (eski evlerin ve meydanların eşyası aynı sayı dizisini tüketsin)
	# (IstCati önbellekten sonra çatı rotasının evlerini listenin sonuna ekler: dolgu evleri [n_h0, n_h1) aralığında)
	var n_h0 := int((sk.dolgu.get("taban", {}) as Dictionary).get("houses", sk.houses.size()))
	var n_h1 := n_h0 + int(sk.dolgu.get("ev", 0))
	var n_m0 := int((sk.dolgu.get("taban", {}) as Dictionary).get("meydan", sk.meydan.size()))
	_taban = true
	for hi in sk.houses.size():
		if hi >= n_h0 and hi < n_h1:
			continue
		n += _ev_esya(sk.houses[hi], rng, tur_say)
	# meydan köşe grupları: kuyu/çeşmenin (ŞEHİR kurar, merkezde) çevresinde 3,6–5 m halkada 4–6 öğe
	var nm := 0
	for mi in sk.meydan.size():
		var m: Dictionary = sk.meydan[mi]
		_taban = mi < n_m0
		var c: Vector2 = m["c"]
		var mt := _tur(c)
		var liste: Array = MEYDAN_SEC.get(mt, MEYDAN_SEC["sik"])
		var a0 := rng.randf() * TAU
		for i in rng.randi_range(4, 6):
			var ang := a0 + i * TAU / 6.0 + rng.randf_range(-0.2, 0.2)
			var p := c + Vector2.from_angle(ang) * rng.randf_range(3.6, 5.0)
			if not _yer_uygun(p, 0.3):
				continue
			var id := _sec(liste, rng)
			var y := IstGeo.h(p.x, p.y)
			if IstMahalleDoku.aktif != null and is_instance_valid(IstMahalleDoku.aktif):
				y = maxf(y, IstMahalleDoku.aktif._zy(p.x, p.y))
			_ekle(id, Transform3D(Basis(Vector3.UP, -ang + PI * 0.5 + rng.randf_range(-0.3, 0.3)), Vector3(p.x, y, p.y)))
			nm += 1
			tur_say[id] = int(tur_say.get(id, 0)) + 1
	_taban = false
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 145322
	var n_dolgu := 0
	for h: Dictionary in sk.houses.slice(n_h0, n_h1):
		n_dolgu += _ev_esya(h, rng2, tur_say)
	stats = {"meydan_oge": nm, "oge": n, "dolgu_oge": n_dolgu, "hucre": _hucre.size(), "tur": _mesh.size(), "kur_ms": Time.get_ticks_msec() - t0}
	print("ISTDOKU3 sokak_esyasi ", stats, " ", tur_say)


## Evin cephesindeki sokak eşyası (sayı)
func _ev_esya(h: Dictionary, rng: RandomNumberGenerator, tur_say: Dictionary) -> int:
	var n := 0
	if true:
		var c: Vector2 = h["c"]
		var on: Vector2 = h["on"]
		if not IstGeo.sehir_ici(c.x, c.y) and not IstGeo.galata_ici(c.x, c.y):
			return 0
		var dis := on - c
		if dis.length() < 0.01:
			return 0
		dis = dis.normalized()
		var yan := Vector2(-dis.y, dis.x)
		var dm := IstEvler.dims(int(h["v"]))
		var mt := _tur(on)
		var ad: Array = ADET[mt]
		var tip := String(h.get("tip", ""))
		var k := rng.randi_range(int(ad[0]), int(ad[1]))
		if tip == "harap":
			k = mini(k, 1)
		var kullanilan: Array = []
		for i in k:
			var id := _sec(SEC[mt], rng)
			var bo := _boy(id)
			# cephe boyunca kapıdan uzak (kapı ortada: ±0,9 m boş), duvardan öğenin yarı derinliği + 0,15 m
			var s := rng.randf_range(0.9, maxf(1.0, dm.x * 0.5 - 0.3)) * (1.0 if rng.randf() < 0.5 else -1.0)
			if tip == "dukkan":
				s = signf(s) * maxf(absf(s), dm.x * 0.5 - 0.4)
			var p := on + yan * s + dis * (bo.z * 0.5 + 0.15)
			var cakis := false
			for q: Vector2 in kullanilan:
				if q.distance_to(p) < 0.9:
					cakis = true
			if cakis or not _yer_uygun(p, 0.3):
				continue
			kullanilan.append(p)
			var yaw := atan2(dis.x, dis.y) + (rng.randf_range(-0.4, 0.4) if id != "kedi" else rng.randf() * TAU)
			if id in ["odun_yigini", "tas_yigini", "tugla_yigini", "el_arabasi", "kurek", "kazma_kurek", "balik_agi"]:
				yaw = atan2(yan.x, yan.y)       # duvara yaslı (uzun yanı cepheye paralel)
				p = on + yan * s + dis * (bo.x * 0.0 + bo.z * 0.5 + 0.12)
			var y := IstGeo.h(p.x, p.y)
			if IstMahalleDoku.aktif != null and is_instance_valid(IstMahalleDoku.aktif):
				y = maxf(y, IstMahalleDoku.aktif._zy(p.x, p.y))
			_ekle(id, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y, p.y)))
			n += 1
			tur_say[id] = int(tur_say.get(id, 0)) + 1
	return n


var _boylar := {}
## Denetim: noktaya r'den yakın sokak eşyası var mı
func esya_yakin(p: Vector2, r: float) -> bool:
	var k := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var na = noktalar.get(k + Vector2i(dx, dz))
			if na == null:
				continue
			for q: Vector2 in na:
				if q.distance_to(p) < r:
					return true
	return false


func _boy(id: String) -> Vector3:
	if _boylar.is_empty():
		for pr in Ayrinti._rows():
			_boylar[pr[1][0]] = Vector3(pr[1][2], pr[1][3], pr[1][4])
	return _boylar.get(id, Vector3(0.6, 0.6, 0.6))


func _ekle(id: String, xf: Transform3D) -> void:
	var key := Vector2i(floori(xf.origin.x / HUCRE), floori(xf.origin.z / HUCRE))
	if not _hucre.has(key):
		_hucre[key] = []
	(_hucre[key] as Array).append([id, xf])
	var nk := Vector2i(floori(xf.origin.x / 8.0), floori(xf.origin.z / 8.0))
	var na: PackedVector2Array = noktalar.get(nk, PackedVector2Array())
	na.append(Vector2(xf.origin.x, xf.origin.z))
	noktalar[nk] = na


## Tür ağı: Ayrinti kurucusundan pişmiş, indekssiz açılmış [köşe, normal, renk] (hücre birleştirmesi yalnız append)
func _ag(id: String) -> Array:
	if _mesh.has(id):
		return _mesh[id]
	# kendi pişirme: dokulu malzemede (taş, tuğla, sıva desenleri) albedo × dokunun ortalama rengi (Crowd._bake dokuyu
	# atıyor: taş yığını bembeyaz kalıyordu)
	var root := Node3D.new()
	var tree := Engine.get_main_loop() as SceneTree
	root.visible = false
	tree.root.add_child(root)
	Ayrinti.build(id, root, 0.5, 1)
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var oc := PackedColorArray()
	var inv := root.global_transform.affine_inverse()
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var xf := inv * mi.global_transform
		var nb := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
		for si in mi.mesh.get_surface_count():
			var mat := mi.material_override as StandardMaterial3D
			if mat == null:
				mat = mi.get_surface_override_material(si) as StandardMaterial3D
			if mat == null:
				mat = mi.mesh.surface_get_material(si) as StandardMaterial3D
			if mat != null and (mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.albedo_color.a < 0.99):
				continue
			var tint := Color.WHITE
			var vcol := true
			if mat != null:
				tint = mat.albedo_color
				vcol = mat.vertex_color_use_as_albedo
				if mat.albedo_texture != null:
					var a := World1453._avg(mat.albedo_texture)
					tint = Color(tint.r * a.r, tint.g * a.g, tint.b * a.b)
				if mat.emission_enabled:
					tint = tint.lerp(mat.emission, 0.3)
			var ar := mi.mesh.surface_get_arrays(si)
			# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
			if ar.size() <= Mesh.ARRAY_VERTEX or not (ar[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = ar[Mesh.ARRAY_NORMAL] if ar[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var vc: PackedColorArray = ar[Mesh.ARRAY_COLOR] if ar[Mesh.ARRAY_COLOR] != null and vcol else PackedColorArray()
			var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var n := ix.size() if not ix.is_empty() else v.size()
			for i in n:
				var k := ix[i] if not ix.is_empty() else i
				ov.append(xf * v[k])
				on.append((nb * nr[k]).normalized() if k < nr.size() else Vector3.UP)
				var col := vc[k] if k < vc.size() else Color.WHITE
				oc.append(Color(col.r * tint.r, col.g * tint.g, col.b * tint.b, 1.0))
	tree.root.remove_child(root)
	root.queue_free()
	# uzak hâl: ağın sınır kutusu, ağın ortalama renginde (10 üçgen; alt yüz yok)
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	var ort := Color(0, 0, 0)
	for i in ov.size():
		lo = lo.min(ov[i])
		hi = hi.max(ov[i])
		ort += oc[i]
	if ov.is_empty():
		lo = Vector3.ZERO
		hi = Vector3(0.1, 0.1, 0.1)
	ort = ort / maxf(ov.size(), 1)
	ort.a = 1.0
	var bv := PackedVector3Array()
	var bn := PackedVector3Array()
	var bc := PackedColorArray()
	var c := [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z),
		Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]
	for f: Array in [[4, 7, 6, 5, Vector3.UP], [0, 4, 5, 1, Vector3.FORWARD], [2, 6, 7, 3, Vector3.BACK], [3, 7, 4, 0, Vector3.LEFT], [1, 5, 6, 2, Vector3.RIGHT]]:
		for t: int in [0, 1, 2, 0, 2, 3]:
			bv.append(c[f[t]])
			bn.append(f[4])
			bc.append(ort.darkened(0.12) if f[4] != Vector3.UP else ort)
	_mesh[id] = [ov, on, oc, bv, bn, bc]
	return _mesh[id]


## Akış (IstMahalleDoku._process'ten): YAKIN içindeki hücreler birleştirilip kurulur (kare başına bütçe), SIL ötesi silinir.
const YAKIN := 140.0
const SIL := 210.0
var _kurulu := {}          # Vector2i → MeshInstance3D
var _kuyruk: Array = []
var _son := Vector3(1e9, 0, 1e9)

func bekleyen() -> int:
	return _kuyruk.size()


## SOKAK KEDİSİ: uzaktan pişmiş ağ (hücre başına tek çizim), oyuncu 6 m'ye girince yerine dokulu, canlı kedi geçer
## (canli_hayvan.gd: oturur, yaklaşınca kalkıp bakar). Aynı anda en çok iki canlı kedi
const KEDI_YAKIN := 6.0
const KEDI_H := 0.26        # pişmiş kediyle aynı boy (canli_kit tanım)
var _kediler := {}          # Vector2i(48 m) → [MultiMesh, [yer (dünya)…]]
var _kedi_canli := {}       # "hücre|sıra" → Node3D
var _kedi_t := 0


func _kedi_kur(k: Vector2i, cen: Vector3, host: Node3D) -> void:
	var yer: Array[Transform3D] = []
	for e: Array in _hucre[k]:
		if String(e[0]) == "kedi":
			yer.append(e[1])
	if yer.is_empty():
		return
	var t := _ag("kedi")
	if (t[0] as PackedVector3Array).is_empty():
		return
	if not _mesh.has("kedi_ag"):
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = t[0]
		arr[Mesh.ARRAY_NORMAL] = t[1]
		arr[Mesh.ARRAY_COLOR] = t[2]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(0, CharKit.vc_mat(false))
		_mesh["kedi_ag"] = [am]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _mesh["kedi_ag"][0]
	mm.instance_count = yer.size()
	for i in yer.size():
		mm.set_instance_transform(i, Transform3D(yer[i].basis, yer[i].origin - cen))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Kediler"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = ORTA
	mi.visibility_range_end_margin = 4.0
	for a: String in ["no_walk", "soft", "birlik_yok"]:
		mi.set_meta(a, true)
	host.add_child(mi)
	_kediler[k] = [mm, yer]


func _kedi_adim(cp: Vector3) -> void:
	_kedi_t += 1
	if _kedi_t % 12 != 0:
		return
	for ad: String in _kedi_canli.keys():
		var e: Array = _kedi_canli[ad]
		if (e[2] as Transform3D).origin.distance_to(cp) > KEDI_YAKIN + 1.5 or not _kurulu.has(e[0]):
			if _kediler.has(e[0]) and _kurulu.has(e[0]):
				var cen := Vector3((e[0].x + 0.5) * HUCRE, 0.0, (e[0].y + 0.5) * HUCRE)
				(_kediler[e[0]][0] as MultiMesh).set_instance_transform(e[1], Transform3D((e[2] as Transform3D).basis, (e[2] as Transform3D).origin - cen))
			(e[3] as Node).queue_free()
			_kedi_canli.erase(ad)
	if _kedi_canli.size() >= 2:
		return
	var c0 := Vector2i(floori(cp.x / HUCRE), floori(cp.z / HUCRE))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var k := c0 + Vector2i(dx, dz)
			if not _kediler.has(k) or not _kurulu.has(k):
				continue
			var yer: Array = _kediler[k][1]
			for i in yer.size():
				var xf: Transform3D = yer[i]
				var ad := "%s|%d" % [k, i]
				if xf.origin.distance_to(cp) > KEDI_YAKIN or _kedi_canli.has(ad):
					continue
				var n: Node3D = load("res://scripts/npc/canli_hayvan.gd").kur(doku, xf.origin, {"tur": "kedi", "gez": 0.0, "yon": rad_to_deg(xf.basis.get_euler().y) + 180.0, "H": KEDI_H * xf.basis.get_scale().x})
				if n == null:
					return
				(_kediler[k][0] as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
				_kedi_canli[ad] = [k, i, xf, n]
				return


func akis(cp: Vector3, butce_us: int) -> void:
	_kedi_adim(cp)
	if Vector2(cp.x - _son.x, cp.z - _son.z).length() > 12.0:
		_son = cp
		_kuyruk.clear()
		var lst: Array = []
		var r := int(ceil(YAKIN / HUCRE)) + 1
		var c0 := Vector2i(floori(cp.x / HUCRE), floori(cp.z / HUCRE))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var k := c0 + Vector2i(dx, dz)
				if not _hucre.has(k) or _kurulu.has(k):
					continue
				var d := Vector2((k.x + 0.5) * HUCRE - cp.x, (k.y + 0.5) * HUCRE - cp.z).length()
				if d < YAKIN:
					lst.append([d, k])
		lst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for e: Array in lst:
			_kuyruk.append(e[1])
		for k: Vector2i in _kurulu.keys():
			var d := Vector2((k.x + 0.5) * HUCRE - cp.x, (k.y + 0.5) * HUCRE - cp.z).length()
			if d > SIL:
				(_kurulu[k] as Node).queue_free()
				_kurulu.erase(k)
				_kediler.erase(k)
		_kati_adim(c0)
	var t0 := Time.get_ticks_usec()
	while not _kuyruk.is_empty() and Time.get_ticks_usec() - t0 < butce_us:
		var k: Vector2i = _kuyruk.pop_front()
		if not _kurulu.has(k):
			_hucre_kur(k)


func _kati_adim(c0: Vector2i) -> void:
	for k: Vector2i in _kati.keys():
		if maxi(absi(k.x - c0.x), absi(k.y - c0.y)) > 1:
			(_kati[k] as Node).queue_free()
			_kati.erase(k)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var k := c0 + Vector2i(dx, dz)
			if _kati.has(k) or not _hucre.has(k):
				continue
			var g := StaticBody3D.new()
			g.name = "EsyaKati_%d_%d" % [k.x, k.y]
			g.set_meta("soft", true)
			for e: Array in _hucre[k]:
				var id := String(e[0])
				if not id in BUYUK:
					continue
				var bo := _boy(id)
				if not _sekil.has(id):
					var bs := BoxShape3D.new()
					bs.size = Vector3(bo.x * 0.9, bo.y, bo.z * 0.9)
					_sekil[id] = bs
				var cs := CollisionShape3D.new()
				cs.shape = _sekil[id]
				var xf: Transform3D = e[1]
				cs.transform = Transform3D(xf.basis.orthonormalized(), xf * Vector3(0, bo.y * 0.5, 0))
				g.add_child(cs)
			doku.add_child(g)
			_kati[k] = g


## Görünürlük uzaklığı düğümün konumundan ölçülür: tek parça model kendi yerinde kalırsa öbürlerinden ayrı uzaklıkta
## kaybolur, uzak ağ onu iki kez çizer. Konum hücre ortasına alınır.
static func _ortala(gi: GeometryInstance3D) -> void:
	if not (gi is MeshInstance3D) or gi.transform == Transform3D.IDENTITY:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = (gi as MeshInstance3D).mesh
	mm.instance_count = 1
	mm.set_instance_transform(0, gi.transform)
	var yeni := MultiMeshInstance3D.new()
	yeni.multimesh = mm
	yeni.material_override = gi.material_override
	yeni.cast_shadow = gi.cast_shadow
	yeni.visibility_range_end = gi.visibility_range_end
	yeni.visibility_range_end_margin = gi.visibility_range_end_margin
	for a: String in ["no_walk", "soft", "birlik_yok"]:
		yeni.set_meta(a, true)
	gi.get_parent().add_child(yeni)
	gi.free()


func _hucre_kur(k: Vector2i) -> void:
	var cen := Vector3((k.x + 0.5) * HUCRE, 0.0, (k.y + 0.5) * HUCRE)
	var host := Node3D.new()
	host.name = "SokakEsya_%d_%d" % [k.x, k.y]
	host.position = cen
	doku.add_child(host)
	# yakın: gerçek modeller (Ayrinti'nin model hâli), hücre başına az çizimle; modeli olmayan öğe köşe renkli ağdan
	var modelli := {}
	if MODEL.acik():
		var tmp := Node3D.new()
		for i in (_hucre[k] as Array).size():
			var e: Array = _hucre[k][i]
			var id := String(e[0])
			var m := MODEL.ornek(id, i % int(MODEL.CESIT.get(id, 1)))
			if m == null:
				continue
			modelli[i] = true
			var xf: Transform3D = e[1]
			xf.origin -= cen
			m.transform = xf
			tmp.add_child(m)
		var yakin := Node3D.new()
		MODEL.topla(tmp, yakin, true)
		tmp.free()
		for g in yakin.get_children():
			var gi := g as GeometryInstance3D
			gi.visibility_range_end = ORTA
			gi.visibility_range_end_margin = 4.0
			gi.set_meta("soft", true)
			_ortala(gi)
		host.add_child(yakin)
	for uzak in 2:
		var vv := PackedVector3Array()
		var nn := PackedVector3Array()
		var cc := PackedColorArray()
		var o := 0      # uzakta da öğenin kendi gövdesi (sınır kutusu değil; hücre başına tek çizim)
		for i in (_hucre[k] as Array).size():
			if uzak == 0 and (modelli.has(i) or String(_hucre[k][i][0]) == "kedi"):
				continue
			var e: Array = _hucre[k][i]
			var t: Array = _ag(String(e[0]))
			var xf: Transform3D = e[1]
			xf.origin -= cen
			vv.append_array(xf * (t[o] as PackedVector3Array))
			nn.append_array(Transform3D(xf.basis, Vector3.ZERO) * (t[o + 1] as PackedVector3Array))
			cc.append_array(t[o + 2])
		if vv.is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vv
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_COLOR] = cc
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(0, CharKit.vc_mat(false))
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if uzak == 0:
			mi.visibility_range_end = ORTA
			mi.visibility_range_end_margin = 4.0
		else:
			mi.visibility_range_begin = ORTA
			mi.visibility_range_begin_margin = 4.0
			mi.visibility_range_end = UZAK
			mi.visibility_range_end_margin = 8.0
		mi.set_meta("no_walk", true)
		mi.set_meta("soft", true)
		host.add_child(mi)
	_kedi_kur(k, cen, host)
	_kurulu[k] = host
	stats["kurulan"] = int(stats.get("kurulan", 0)) + 1

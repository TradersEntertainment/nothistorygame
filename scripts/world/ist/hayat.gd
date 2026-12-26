class_name IstHayat
extends Node3D
## İstanbul v2 yaşam katmanı: insanlar, hayvanlar, kuşlar, duman, sancak/çamaşır, ateşler, gece ışıkları.
## Şehre bağlama (ORTAK DOSYA ÖNERİSİ: IstDunya.build / IstSehir.attach_v2 sonunda): IstHayat.attach(dunya, gece)
##
## Mimari: IstHayatVeri bütün kayıtları BİR KEZ üretir (sokak ağı, mahalle türü, yerler); IstHayatKatman kayıtları 48 m'lik hücrelerde
## tutar ve izleyiciye göre (≈ 25 m kayınca) yakından uzağa MultiMesh arabelleğine doldurur: 170 m çevresi ayrıntılı insan (≈ 70 üçgen),
## 170–720 m nokta-figür (≈ 20 üçgen). Hareket (yürüyüş, kol-bacak, sancak, duman, kuş dönüşü) tamamen gölgelendiricide.

const SH := "res://assets/shaders/"
const UZAK_ISIK := preload("res://scripts/world/ist/hayat_uzak_isik.gd")
const YAKIN := 170.0
const UZAK := 720.0
const KAYMA := 25.0
const GECE_KAT := ["pencere", "alev_n", "parilti_n"]
const GUNDUZ_KAT := ["insan_g", "bez_g", "guvercin"]      # güvercin gece tüner (10h gecesinde sürü uçuyordu); martı uçabilir
const KATI_R := 40.0
const KATI_CAP := 96
var gece_kok: Node3D = null
var _kati: StaticBody3D = null
var _kati_son := Vector3(1e9, 0, 1e9)

var dunya: Node3D
var gece := false
var veri: IstHayatVeri
var K: Dictionary = {}
var izle: Node3D = null            # yoksa etkin kamera
var _son := Vector3(1e9, 0, 1e9)
var _kuyruk: Array = []
var _day_t := 0.0
var _mats := {}
var kur_ms := 0.0
## Oyuncunun çevresindeki gerçek kişi katmanı (IstHayatYakin): IstHayat.attach zincirinden kurulur (şehre ek çağrı gerekmez).
## Kapalıysa (yakin_acik = false) küp figürler yakında da görünür (eski davranış).
static var yakin_acik := true
const YAKIN_BOS := {0: 88.0, 1: 66.0, 2: 40.0}     # mod → figürün kaybolduğu kamera uzaklığı (insan, dört ayaklı, tavuk)
var yakin: IstHayatYakin = null
var _yakin_olacak := false


static func attach(dunya_: Node3D, gece_ := false) -> IstHayat:
	var h := IstHayat.new()
	h.name = "IstHayat"
	h.dunya = dunya_
	h.gece = gece_
	dunya_.add_child(h)
	h._kur()
	return h


## G30: tür modelinin katman malzemesi (ist_hayvan: doku, dört don, adım uzunluğu, yakında kaybolma)
func _sh_hayvan(t: String) -> ShaderMaterial:
	var key := "hayvan|" + t
	if _mats.has(key):
		return _mats[key]
	var HP = load("res://scripts/npc/hayvan_pisir.gd")
	var m := ShaderMaterial.new()
	m.shader = load(SH + "ist_hayvan.gdshader")
	var ad: String = HayvanModel.MODEL[t]
	m.set_shader_parameter("doku", HP._doku(ad))
	m.set_shader_parameter("gece", 0.32 if gece else 0.0)
	var o := HayvanModel.olcum(ad)
	var H := float(preload("res://scripts/world/ist/canli_kit.gd").tanim(t)["H"])
	# iki kare = yarım döngü: yarım döngüde gövdenin aldığı yol (kayma × uzunluk / 2, gerçek ölçekte)
	m.set_shader_parameter("adim", float(o["kayma"]) * float(o["uzunluk"]) * 0.5 * H / maxf(float(o["cidago"]), 0.01))
	var post: Array = preload("res://scripts/world/ist/canli_kit.gd").tanim(t)["post"]
	var yeni := t in HayvanModel.DON_CARPMA
	for i in 4:
		var c: Color
		if yeni:
			# G30b don kuralı (HayvanModel.don_carpan, yakın modelle aynı): doku × çarpan, desen kalır
			c = HayvanModel.don_carpan(t, post[i % post.size()] as Color, true)
		else:
			c = (post[i % post.size()] as Color).srgb_to_linear().lerp(post[i % post.size()], 0.5)   # atlar: G30 kuralı
		m.set_shader_parameter("don%d" % i, Vector3(c.r, c.g, c.b))
	var pl := HayvanModel.post_rengi(ad).srgb_to_linear()
	m.set_shader_parameter("post_lum", 0.2126 * pl.r + 0.7152 * pl.g + 0.0722 * pl.b)
	m.set_shader_parameter("don_eski", 0.0 if yeni else 1.0)
	if t == "at" and not HayvanModel.AT0:      # yakın atla aynı kural: gövde boyanır, yele ve koşum kalır
		m.shader = HayvanModel.at_shader(SH + "ist_hayvan.gdshader")
		m.set_shader_parameter("post_lum", HayvanModel.AT_POST_LUM)
	m.set_shader_parameter("don_ac", 1.0)
	if _yakin_olacak:
		m.set_shader_parameter("yakin_bos", float(YAKIN_BOS.get(1, 0.0)))
	_mats[key] = m
	return m


func _sh(ad: String, mode := 0) -> ShaderMaterial:
	var key := "%s|%d" % [ad, mode]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = load(SH + ad + ".gdshader")
	if ad == "ist_insan":
		m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("gece", 1.0 if gece else 0.0)
	if ad == "ist_insan" and _yakin_olacak:
		m.set_shader_parameter("yakin_bos", float(YAKIN_BOS.get(mode, 0.0)))
	_mats[key] = m
	return m


func _std(unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if unshaded else BaseMaterial3D.CULL_BACK
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _kur() -> void:
	var t0 := Time.get_ticks_msec()
	_yakin_olacak = yakin_acik and not OS.has_environment("NO_CITYLIFE") and not GameState.exitcheck \
			and not dunya.has_node("CityLife") and IstSehir.sokak != null
	veri = IstHayatVeri.new()
	veri.uret(IstSehir.sokak, gece)
	LoadingScreen.nabiz("hayat_veri")
	K = veri.K
	var mi := _sh("ist_insan", 0)
	(K["insan"] as IstHayatKatman).gorunum(IstHayatMesh.insan(), mi, 0.0, YAKIN, 1100)
	(K["insan"] as IstHayatKatman).gorunum(IstHayatMesh.insan_uzak(), mi, YAKIN, UZAK, 3200)
	(K["hayvan"] as IstHayatKatman).gorunum(IstHayatMesh.hayvan(false), _sh("ist_insan", 1), 0.0, 520.0, 500)
	(K["yuklu"] as IstHayatKatman).gorunum(IstHayatMesh.hayvan(true), _sh("ist_insan", 1), 0.0, 520.0, 300)
	# G30: modele geçen türler kendi katmanında: yakında (≤ 140 m) ≤ 400 üçgenlik, uzakta ≤ 120 üçgenlik iki kareli ağ
	for t: String in IstHayatVeri.MODEL_TUR:
		if HayvanModel.var_mi(t):
			var HP = load("res://scripts/npc/hayvan_pisir.gd")
			var H := float(preload("res://scripts/world/ist/canli_kit.gd").tanim(t)["H"])
			var k0 := "dur" if t == "koyun" else "yuru0"
			var k1 := "otla" if t == "koyun" else "yuru1"
			var cap := 300 if t == "esek" else 200
			(K["m_" + t] as IstHayatKatman).gorunum(HP.ag_kareli(t, H, k0, k1, 1), _sh_hayvan(t), 0.0, 140.0, cap)
			(K["m_" + t] as IstHayatKatman).gorunum(HP.ag_kareli(t, H, k0, k1, 2), _sh_hayvan(t), 140.0, 520.0, cap)
	(K["tavuk"] as IstHayatKatman).gorunum(IstHayatMesh.tavuk(), _sh("ist_insan", 2), 0.0, 170.0, 200)
	(K["marti"] as IstHayatKatman).gorunum(IstHayatMesh.kus(false), _sh("ist_kus"), 0.0, 1500.0, 400)
	(K["guvercin"] as IstHayatKatman).gorunum(IstHayatMesh.kus(true), _sh("ist_kus"), 0.0, 900.0, 220)
	(K["duman"] as IstHayatKatman).gorunum(IstHayatMesh.puf(), _sh("ist_duman"), 0.0, 800.0, 3200)
	(K["bez"] as IstHayatKatman).gorunum(IstHayatMesh.bez(), _sh("ist_bez"), 0.0, 900.0, 900)
	(K["kutu"] as IstHayatKatman).gorunum(IstHayatMesh.kutu(), _std(false), 0.0, 420.0, 3500)
	(K["cadir"] as IstHayatKatman).gorunum(IstHayatMesh.cadir(), _std(false), 0.0, 120.0, 60)["yakin"] = true      # gölgeli bez çadır
	(K["cadir"] as IstHayatKatman).gorunum(IstHayatMesh.cadir(), _std(false), 120.0, 1800.0, 1200)
	(K["insan_g"] as IstHayatKatman).gorunum(IstHayatMesh.insan(), mi, 0.0, YAKIN, 1100)
	(K["insan_g"] as IstHayatKatman).gorunum(IstHayatMesh.insan_uzak(), mi, YAKIN, UZAK, 3200)
	(K["bez_g"] as IstHayatKatman).gorunum(IstHayatMesh.bez(), _sh("ist_bez"), 0.0, 900.0, 300)
	(K["kandil"] as IstHayatKatman).gorunum(IstHayatMesh.kandil(), _std(false), 0.0, 110.0, 400)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.5, 0.8)
	(K["pencere"] as IstHayatKatman).gorunum(qm, _std(true), 0.0, 450.0, 5000)
	(K["alev_n"] as IstHayatKatman).gorunum(Flame.flame_mesh(), Flame.mat("flame", 1.5), 0.0, 800.0, 900)
	(K["parilti_n"] as IstHayatKatman).gorunum(Flame.glow_mesh(), Flame.mat("glow", 0.55, Color("ffd890"), Color("ff7a20")), 0.0, 1000.0, 1500)
	# Gece katmanları tek düğümün altında. Adı "UzakIsiklar": günün akışı (acikdunya/gun_cevre.gd) bu düğümü akşam açar,
	# sabah kapar; gündüz katmanları da onun görünürlüğünü izler
	gece_kok = Node3D.new()
	gece_kok.name = "UzakIsiklar"
	gece_kok.visible = gece
	add_child(gece_kok)
	gece_kok.visibility_changed.connect(_gece_degisti)
	(K["alev"] as IstHayatKatman).gorunum(Flame.flame_mesh(), Flame.mat("flame", 1.5), 0.0, 800.0, 900)
	(K["parilti"] as IstHayatKatman).gorunum(Flame.glow_mesh(), Flame.mat("glow", 0.55, Color("ffd890"), Color("ff7a20")), 0.0, 1000.0, 1500)
	for k: String in K:
		var kt: IstHayatKatman = K[k]
		if kt.views.is_empty():
			continue
		LoadingScreen.nabiz("hayat_katman")
		kt.kur(gece_kok if k in GECE_KAT else self)
	LoadingScreen.nabiz("hayat_katman")
	print("ISTUZAKISIK ", UZAK_ISIK.kur(gece_kok, K, IstSehir.sokak))
	_gunduz_goster(not gece)
	kur_ms = Time.get_ticks_msec() - t0
	print("ISTHAYAT kur_ms=%d %s" % [kur_ms, veri.ist])
	print("ISTEVONBELLEK ", IstEvler.ob_say)
	if _yakin_olacak and yakin == null:
		var t1 := Time.get_ticks_msec()
		yakin = IstHayatYakin.attach(dunya, null, gece)
		LoadingScreen.nabiz("hayat_yakin")
		print("ISTHAYAT yakin_kur_ms=%d" % (Time.get_ticks_msec() - t1))
	yenile_hepsi()


func _gece_degisti() -> void:
	if gece_kok != null and is_instance_valid(gece_kok) and is_inside_tree():
		_gunduz_goster(not gece_kok.visible)
		for k: String in GECE_KAT + GUNDUZ_KAT:
			(K[k] as IstHayatKatman).yenile(_son)          # kapalıyken yenilenmedi


func _gunduz_goster(acik: bool) -> void:
	for k: String in GUNDUZ_KAT:
		for v: Dictionary in (K[k] as IstHayatKatman).views:
			if v.has("mmi"):
				(v["mmi"] as Node3D).visible = acik


func _acik(k: String) -> bool:
	if gece_kok == null:
		return true
	return gece_kok.visible if k in GECE_KAT else (not gece_kok.visible if k in GUNDUZ_KAT else true)


## Oyuncunun yanındaki çadırların, kasaların ve yüklerin çarpışması (kayıtlar yalnız çizimdi: içlerinden yürünüyordu)
func _kati_adim(p: Vector3) -> void:
	if Vector2(p.x - _kati_son.x, p.z - _kati_son.z).length() < 8.0:
		return
	_kati_son = p
	if _kati == null:
		_kati = StaticBody3D.new()
		_kati.name = "HayatKati"
		_kati.set_meta("soft", true)
		add_child(_kati)
	var i := 0
	for ad: String in ["cadir", "kutu"]:
		var kt: IstHayatKatman = K[ad]
		var c0 := Vector2i(floori(p.x / IstHayatKatman.CELL), floori(p.z / IstHayatKatman.CELL))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var a: PackedFloat32Array = kt.cells.get(c0 + Vector2i(dx, dz), PackedFloat32Array())
				for j in a.size() / kt.stride:
					var o := j * kt.stride
					if i >= KATI_CAP or Vector2(a[o + 3] - p.x, a[o + 11] - p.z).length() > KATI_R:
						continue
					var b := Basis(Vector3(a[o], a[o + 4], a[o + 8]), Vector3(a[o + 1], a[o + 5], a[o + 9]), Vector3(a[o + 2], a[o + 6], a[o + 10]))
					var s := b.get_scale().abs()
					var m := Vector3(a[o + 3], a[o + 7], a[o + 11])
					if ad == "cadir":
						m.y += 1.2 * s.y
						s = Vector3(3.7, 2.4, 3.7) * s
					elif minf(s.x, s.z) < 0.4 or s.y < 0.4 or m.y - s.y * 0.5 > IstGeo.h(m.x, m.z) + 0.6:
						continue                # ip, direk, baca, sur üstündeki kasa
					if i >= _kati.get_child_count():
						var y := CollisionShape3D.new()
						y.shape = BoxShape3D.new()
						_kati.add_child(y)
					var cs := _kati.get_child(i) as CollisionShape3D
					(cs.shape as BoxShape3D).size = s
					cs.transform = Transform3D(b.orthonormalized(), m)
					cs.disabled = false
					i += 1
	for j in range(i, _kati.get_child_count()):
		(_kati.get_child(j) as CollisionShape3D).disabled = true


func _bakan() -> Vector3:
	if izle != null and is_instance_valid(izle) and izle.is_inside_tree():
		return to_local(izle.global_position)
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c != null:
		return to_local(c.global_position)
	return Vector3.ZERO


func yenile_hepsi() -> void:
	var p := _bakan()
	_son = p
	for k: String in K:
		if _acik(k):
			(K[k] as IstHayatKatman).yenile(p)
	_kuyruk.clear()


var _prof := {"n": 0, "ust16": 0, "ust33": 0, "en_ms": 0.0}

func _exit_tree() -> void:
	print("ISTPROF hayat ", _prof)
	if yakin != null and is_instance_valid(yakin):
		print("ISTPROF hayat_yakin en_ms=%.1f ort_ms=%.2f" % [yakin.prof_max_us / 1000.0, yakin.prof_sum_us / maxf(yakin.prof_n, 1) / 1000.0])


func _process(dt: float) -> void:
	var tp := Time.get_ticks_usec()
	_process_ic(dt)
	var ms := (Time.get_ticks_usec() - tp) / 1000.0
	_prof["n"] += 1
	if ms > 16.0:
		_prof["ust16"] += 1
	if ms > 33.0:
		_prof["ust33"] += 1
	_prof["en_ms"] = maxf(_prof["en_ms"], snappedf(ms, 0.1))


func _process_ic(dt: float) -> void:
	var p := _bakan()
	_kati_adim(p)
	if Vector2(p.x - _son.x, p.z - _son.z).length() > KAYMA and _kuyruk.is_empty():
		_son = p
		_kuyruk = K.keys()
	if not _kuyruk.is_empty():
		# kare başına en çok iki katman (sıçrama önlenir)
		for i in 2:
			if _kuyruk.is_empty():
				break
			var k: String = _kuyruk.pop_back()
			if _acik(k):
				(K[k] as IstHayatKatman).yenile(_son)
	_day_t += dt
	if _day_t > 0.6:
		_day_t = 0.0
		Flame.update_day(get_viewport())


## Denetim: çizilen örnek ve üçgen sayısı
func olcum() -> Dictionary:
	var d := 0
	var tris := 0
	var inst := 0
	for k: String in K:
		for v: Dictionary in (K[k] as IstHayatKatman).views:
			if v.get("mm") == null:
				continue
			var n: int = v["n"]
			if n > 0:
				d += 1
				inst += n
				var m: Mesh = v["mesh"]
				var t := 0
				if m is ArrayMesh:
					var ar := (m as ArrayMesh).surface_get_arrays(0)
					t = (ar[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if ar[Mesh.ARRAY_INDEX] != null else (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
				else:
					t = 2
				tris += t * n
	return {"cizim": d, "ornek": inst, "ucgen": tris}

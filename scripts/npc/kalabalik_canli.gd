extends Node3D
## CANLI KALABALIK: Crowd.place'in donuk kopyalarından kameraya yakın olanları kemik dokulu canlı figürle (kum/birlik_figur.gd) çizer:
## herkes kendi evresinde ve kendi hızında soluk alır, ağırlık değiştirir, bakınır; ayakları yerinde durur. Uzaklaşan donuk ağına döner.
## Kurulum (tek satır): KalabalikCanli.ekle(Crowd.place(parent, kisiler))   — Crowd.idle_vary bunu kendisi yapar.
## Ayarlar: YAKIN / CIK (canlıya geçiş ve dönüş uzaklığı), AYRINTI (tam ayrıntılı ağ), EN_COK, DUR_SN. CROWDCANLI0=1: kapalı.
##
## Donuk kalanlar: oturan ve iş yapan (spec "pose"), elinde alet olan, modelsiz ya da eğik duran kopya, yürüyen bir taşıtın üstündekiler,
## "no_vary" ya da "crowd_donuk" işaretli küme. Kıyafet değişmez: figür, donuk ağın kendi modelinden ve aynı tonla kurulur.

const Figur := preload("res://scripts/kum/birlik_figur.gd")
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const YAKIN := 30.0
const CIK := 34.0
const AYRINTI := 7.0
const EN_COK := 60            # aynı anda canlı kopya
const DUR_SN := 12.0          # bekleme klibi
const ADIM := 8.0             # satırların yeniden yazılma aralığı (sn); arasını gölgelendirici bulur
const YOKLA := 0.4
const HIZ := 0.15
const SILAH := {"": "", "spear": "mizrak", "spear_shield": "mizrak_kalkan", "bow": "yay", "sword": "kilic", "sword_shield": "kilic_kalkan"}
const SAKLI := 0.001          # canlı çizilen kopyanın donuk ağı bu ölçeğe iner (yeri ve yönü okunabilir kalır)

static var ACIK := not OS.has_environment("CROWDCANLI0")

var kume: Array[Dictionary] = []      # {mmi, t (tanım), yer (dünya), orta, r, xf, canli {sıra: kayıt}, dur (sn: bu süre donuk)}
var _cizim := {}                      # tanım anahtarı -> {f, malz, mm [tam, sade], sn, no}
var _sira: Array = []                 # pişecek tanımlar
var _piser := false
var _saat := 0.0
var _t0 := 0.0
var _yok_t := 0.0
var sayi := 0                         # şu an canlı kopya (ölçüm)


static func ekle(dugumler: Array) -> void:
	if not ACIK:
		return
	for w in dugumler:
		if not (w is MultiMeshInstance3D):
			continue
		var mmi := w as MultiMeshInstance3D
		var t := tanim(mmi)
		if t.is_empty() or mmi.has_meta("kalabalik_canli"):
			continue
		if mmi.is_inside_tree():
			_kaydet(mmi, t)
		else:
			mmi.tree_entered.connect(_kaydet.bind(mmi, t), CONNECT_ONE_SHOT)


static func _kaydet(mmi: MultiMeshInstance3D, t: Dictionary) -> void:
	var kok := mmi.get_tree().current_scene
	if kok == null or not kok.is_ancestor_of(mmi):
		return
	mmi.set_meta("kalabalik_canli", true)
	var k: Node = kok.get_meta("kalabalik_canli_dugum") if kok.has_meta("kalabalik_canli_dugum") else null
	if k == null or not is_instance_valid(k):
		k = (load("res://scripts/npc/kalabalik_canli.gd") as GDScript).new()
		k.name = "KalabalikCanli"
		kok.set_meta("kalabalik_canli_dugum", k)
		kok.add_child.call_deferred(k)
	k.kume.append({"mmi": mmi, "t": t, "canli": {}, "dur": 0.0, "xf": Transform3D(), "yer": PackedVector3Array(), "orta": Vector3.INF, "r": 0.0})


## Kopyanın figür tanımı; canlanamayacak kümede boş
static func tanim(mmi: MultiMeshInstance3D) -> Dictionary:
	if not mmi.has_meta("crowd_spec") or mmi.has_meta("no_vary") or mmi.has_meta("crowd_donuk") or mmi.multimesh == null or mmi.multimesh.mesh == null:
		return {}
	var spec: Dictionary = mmi.get_meta("crowd_spec")
	var ad := str(mmi.multimesh.mesh.get_meta("gderi", ""))
	var kol := str(spec.get("arm", "")) if str(spec.get("side", "O")) != "C" else ""
	if ad == "" or str(spec.get("pose", "")) != "" or not SILAH.has(kol):
		return {}
	return {"model": ad, "silah": SILAH[kol], "dur_sn": DUR_SN, "yalniz": ["dur"], "kisi": {"coat": _duz_renk()}}


static var _duz := Color(0, 0, 0, 0)

## Tonu tam beyaz çıkan kaftan rengi: figür tek tonla pişer, kopyanın tonu satırdaki renkle verilir (renk başına ayrı figür gerekmez)
static func _duz_renk() -> Color:
	if _duz.a == 0.0:
		for i in 200:
			var c := Color8(120, 90, i)
			if Esleme.ton(hash(c.to_html())) == 0:
				_duz = c
				break
	return _duz


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY      # satırlar dünya yerini taşır: düğüm yerinde durmalı
	process_priority = 100


func _process(dt: float) -> void:
	_saat += dt
	_yok_t -= dt
	if _yok_t <= 0.0:
		_yok_t = YOKLA
		_yokla()
	elif _saat - _t0 >= ADIM:
		_yaz()
	if sayi > 0:
		var a := (_saat - _t0) / ADIM
		for k in _cizim:
			if not (_cizim[k] as Dictionary).is_empty():
				for m: ShaderMaterial in _cizim[k]["malz"]:
					RenderingServer.material_set_param(m.get_rid(), "b_ara", a)


func _yokla() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var kp := cam.global_position
	var degisti := false
	var aday: Array = []
	for i in range(kume.size() - 1, -1, -1):
		var q := kume[i]
		var mmi = q["mmi"]
		if not is_instance_valid(mmi) or (mmi as Node).is_queued_for_deletion() or not (mmi as Node).is_inside_tree():
			kume.remove_at(i)
			degisti = true
			continue
		var xf: Transform3D = (mmi as Node3D).global_transform
		if q["orta"] == Vector3.INF or xf != q["xf"]:
			# İlk ölçüm ya da küme taşındı (gemi, araba): bir süre donuk, yerler yeniden okunur
			if q["orta"] != Vector3.INF:
				q["dur"] = 3.0
				degisti = _birak(q) or degisti
			_olc(q, xf)
		q["dur"] = maxf(float(q["dur"]) - YOKLA, 0.0)
		var c: Dictionary = q["canli"]
		if not (mmi as Node3D).is_visible_in_tree() or q["dur"] > 0.0 or kp.distance_to(q["orta"]) > float(q["r"]) + CIK:
			degisti = _birak(q) or degisti
			continue
		if not _cizim.has(_key(q["t"])):
			if kp.distance_to(q["orta"]) < float(q["r"]) + YAKIN:
				_iste(q["t"])
			continue
		if _cizim[_key(q["t"])].is_empty():
			continue      # figür kurulamadı: donuk kalır
		var mm := (mmi as MultiMeshInstance3D).multimesh
		var yer: PackedVector3Array = q["yer"]
		var en := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		var mesgul: Dictionary = (mmi as Node).get_meta("vary_busy", {})
		for j in yer.size():
			var d := kp.distance_to(yer[j])
			if c.has(j):
				var k: Dictionary = c[j]
				if j >= en or mm.get_instance_transform(j).basis.x.length() > 0.5:
					# Başka biri (sahne, WallCrowd) kopyayı yeniden yazdı: onundur
					c.erase(j)
					mesgul.erase(j)
					yer[j] = Vector3(0, -9999, 0)
					degisti = true
				elif d > CIK:
					_don(q, j)
					degisti = true
				else:
					var sade: bool = d > (AYRINTI if k["sade"] else AYRINTI + 1.5)
					if sade != k["sade"]:
						k["sade"] = sade
						degisti = true
			elif d < YAKIN and j < en and not mesgul.has(j):
				aday.append([d, q, j])
		q["yer"] = yer
	if not aday.is_empty():
		aday.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
		var n := _say()
		for a in aday:
			if n >= EN_COK:
				break
			if _canlan(a[1], int(a[2]), float(a[0])):
				n += 1
				degisti = true
	if degisti or _saat - _t0 >= ADIM:
		_yaz()


func _key(t: Dictionary) -> String:
	return "%s|%s" % [t["model"], t["silah"]]


func _say() -> int:
	var n := 0
	for q in kume:
		n += (q["canli"] as Dictionary).size()
	return n


func _olc(q: Dictionary, xf: Transform3D) -> void:
	var mm := (q["mmi"] as MultiMeshInstance3D).multimesh
	var yer := PackedVector3Array()
	var o := Vector3.ZERO
	for j in mm.instance_count:
		yer.append(xf * mm.get_instance_transform(j).origin)
		o += yer[j]
	o /= maxf(yer.size(), 1.0)
	var r := 0.0
	for p in yer:
		r = maxf(r, p.distance_to(o))
	q["yer"] = yer
	q["orta"] = o
	q["r"] = r
	q["xf"] = xf


func _canlan(q: Dictionary, j: int, d: float) -> bool:
	var mmi: MultiMeshInstance3D = q["mmi"]
	var ic := mmi.multimesh.get_instance_transform(j)
	var g := mmi.global_transform * ic
	var olc := g.basis.get_scale()
	if olc.x < 0.8 or absf(olc.x - olc.y) > 0.02 or g.basis.y.normalized().y < 0.999:
		q["yer"][j] = Vector3(0, -9999, 0)      # gizli, yamuk ya da eğik: hep donuk
		return false
	var h := absi(hash(g.origin.snapped(Vector3.ONE * 0.05)))
	var spec: Dictionary = mmi.get_meta("crowd_spec")
	var coat: Color = spec.get("coat", Color.WHITE)
	(q["canli"] as Dictionary)[j] = {"ic": ic, "yer": g.origin, "yon": atan2(g.basis.z.x, g.basis.z.z), "boy": olc.y, "sade": d > AYRINTI,
		"faz": float(h % 997) / 997.0, "hiz": 1.0 + HIZ * (float((h / 997) % 1000) / 500.0 - 1.0), "renk": Esleme.TONLAR[Esleme.ton(hash(coat.to_html()))]}
	var m: Dictionary = mmi.get_meta("vary_busy", {})
	m[j] = true
	mmi.set_meta("vary_busy", m)
	mmi.multimesh.set_instance_transform(j, Transform3D(ic.basis.scaled(Vector3.ONE * SAKLI), ic.origin))
	return true


## Kopya donuk ağına döner
func _don(q: Dictionary, j: int) -> void:
	var mmi: MultiMeshInstance3D = q["mmi"]
	var c: Dictionary = q["canli"]
	if j < mmi.multimesh.instance_count and mmi.multimesh.get_instance_transform(j).basis.x.length() < 0.5:
		mmi.multimesh.set_instance_transform(j, c[j]["ic"])
	c.erase(j)
	(mmi.get_meta("vary_busy", {}) as Dictionary).erase(j)


func _birak(q: Dictionary) -> bool:
	var c: Dictionary = q["canli"]
	if c.is_empty():
		return false
	for j in c.keys():
		_don(q, j)
	return true


## Figür kare kare, sırayla pişer (ilk açılışta takılma olmasın); hazır olana dek küme donuktur
func _iste(t: Dictionary) -> void:
	for s: Dictionary in _sira:
		if _key(s) == _key(t):
			return
	_sira.append(t)
	if not _piser:
		_pisir()


func _pisir() -> void:
	_piser = true
	while not _sira.is_empty():
		var t: Dictionary = _sira[0]
		await Figur.hazirla(t)
		if not is_inside_tree():
			return
		_kur(t)
		_sira.pop_front()
		await get_tree().process_frame
	_piser = false


func _kur(t: Dictionary) -> void:
	var f = Figur.al(t)
	if f == null or f.malz == null:
		_cizim[_key(t)] = {}
		return
	var malz: Array[ShaderMaterial] = [f.malz.duplicate() as ShaderMaterial]      # b_ara bizim saatimizle yürür
	if f.malz.next_pass is ShaderMaterial:
		malz[0].next_pass = f.malz.next_pass.duplicate() as ShaderMaterial
		malz.append(malz[0].next_pass as ShaderMaterial)
	var mm: Array[MultiMesh] = []
	for l in 2:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_colors = true
		m.use_custom_data = true
		m.mesh = f.aglar[l]
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.material_override = malz[0]
		mi.set_meta("no_walk", true)
		add_child(mi)
		mm.append(m)
	_cizim[_key(t)] = {"f": f, "malz": malz, "mm": mm, "no": int(f.klip_no["dur"]), "sn": maxf(float(f.klip["dur"][3]), 0.5)}


## Canlı kopyaların satırları: yer sabit, evre şimdiden ADIM sn sonrasına
func _yaz() -> void:
	_t0 = _saat
	var buf := {}
	sayi = 0
	for k in _cizim:
		buf[k] = [PackedFloat32Array(), PackedFloat32Array(), AABB(), AABB()]
	for q in kume:
		var c: Dictionary = q["canli"]
		if c.is_empty():
			continue
		var k := _key(q["t"])
		var z: Dictionary = _cizim[k]
		var dizi: Array = buf[k]
		for j in c:
			var e: Dictionary = c[j]
			var yer: Vector3 = e["yer"]
			var s := Figur.satir(yer, e["yon"], z["no"], fposmod(float(e["faz"]) + _saat * float(e["hiz"]) / float(z["sn"]), 1.0), e["boy"], e["renk"])
			s[10] = s[9] + ADIM * float(e["hiz"]) / float(z["sn"])
			var l := 1 if e["sade"] else 0
			var kt := AABB(yer - Vector3(1.6, 0.6, 1.6), Vector3(3.2, 4.2, 3.2))
			var b: PackedFloat32Array = dizi[l]
			dizi[2 + l] = kt if b.is_empty() else (dizi[2 + l] as AABB).merge(kt)
			b.append_array(s)
			dizi[l] = b
			sayi += 1
	for k in _cizim:
		if (_cizim[k] as Dictionary).is_empty():
			continue
		for l in 2:
			var m: MultiMesh = _cizim[k]["mm"][l]
			var b: PackedFloat32Array = buf[k][l]
			var n := b.size() / 20
			if m.instance_count != n:
				m.instance_count = n
			if n > 0:
				m.custom_aabb = buf[k][2 + l]
				m.buffer = b


func _exit_tree() -> void:
	for q in kume:
		if is_instance_valid(q["mmi"]):
			_birak(q)

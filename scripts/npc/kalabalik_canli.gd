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
const YOKLA := 0.3
const PAY := 160              # _yokla: kare başına bakılan kopya
const PISIR := 55.0           # figür bu uzaklıktan pişmeye başlar (yanına varınca hazır olsun)
const HIZ := 0.15
const SILAH := {"": "", "spear": "mizrak", "spear_shield": "mizrak_kalkan", "bow": "yay", "sword": "kilic", "sword_shield": "kilic_kalkan"}
const DISARI := Vector3(0, -9999, 0)      # artık canlanmayacak kopyanın yeri
const SAKLI := 0.001          # canlı çizilen kopyanın donuk ağı bu ölçeğe iner (yeri ve yönü okunabilir kalır)

static var ACIK := not OS.has_environment("CROWDCANLI0")

var _yakin: Array[Dictionary] = []    # kameraya yakın kümeler (_ele: her karede kümelerin bir dilimi elenir)
var _el := 0
var kume: Array[Dictionary] = []      # {mmi, t (tanım), yer (dünya), orta, r, xf, canli {sıra: kayıt}, dur (sn: bu süre donuk)}
var _cizim := {}                      # tanım anahtarı -> {f, malz, mm [tam, sade], sn, no}
var _sira: Array = []                 # pişecek tanımlar
var _piser := false
var _saat := 0.0
var _t0 := 0.0
var _yok_t := 0.0
var _yi := -1                         # _yokla turunda sıradaki küme (-1: tur yok)
var _aday: Array = []                 # turda bulunan canlanacaklar [uzaklık, küme, sıra]
var sayi := 0                         # şu an canlı kopya (ölçüm)
var _suren: Array[RID] = []           # şu an çizilen figürlerin malzemeleri (her kare yalnız evre yazılır)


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
	if mmi.has_meta("kalabalik_canli"):
		return
	# Katman sahnenin en üst düğümüne asılır (sahne değişince onunla silinir); sahne current_scene olmasa da çalışır
	var kok: Node = mmi
	while kok.get_parent() != null and kok.get_parent() != mmi.get_tree().root:
		kok = kok.get_parent()
	mmi.set_meta("kalabalik_canli", true)
	var k: Node = kok.get_meta("kalabalik_canli_dugum") if kok.has_meta("kalabalik_canli_dugum") else null
	if k == null or not is_instance_valid(k):
		k = (load("res://scripts/npc/kalabalik_canli.gd") as GDScript).new()
		k.name = "KalabalikCanli"
		kok.set_meta("kalabalik_canli_dugum", k)
		kok.add_child.call_deferred(k)
	mmi.set_meta("canli_dugum", k)
	k.kume.append({"mmi": mmi, "t": t, "canli": {}, "var": false, "dur": 0.0, "xf": Transform3D(), "yer": PackedVector3Array(), "orta": Vector3.INF, "r": 0.0})


## Kopyayı gerçek kişiye çeviren ya da gizleyen kod önce bunu çağırır (i < 0: bütün küme): kopya asıl dönüşümüne döner ve artık
## canlanmaz. Çağrılmazsa saklanan küçük ölçek "asıl yeri" sanılıp öyle geri yazılır.
static func birak(mmi: MultiMeshInstance3D, i := -1) -> void:
	if not mmi.has_meta("canli_dugum") or not is_instance_valid(mmi.get_meta("canli_dugum")):
		return
	var k: Node = mmi.get_meta("canli_dugum")
	for q: Dictionary in k.kume:
		if not is_same(q["mmi"], mmi):
			continue
		for j in (q["canli"] as Dictionary).keys():
			if i < 0 or j == i:
				k._don(q, j)
				k._t0 = k._saat - ADIM      # satırlar bu karede yeniden yazılır (iki kez çizilmesin)
		var yer: PackedVector3Array = q["yer"]
		for j in yer.size():
			if i < 0 or j == i:
				yer[j] = DISARI
		q["yer"] = yer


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
	_ele()
	if _yi >= 0 or _yok_t <= 0.0:
		_yokla()
	if _saat - _t0 >= ADIM:
		_yaz()
	if sayi > 0:
		var a := (_saat - _t0) / ADIM
		for r in _suren:
			RenderingServer.material_set_param(r, "b_ara", a)


## Kalabalık sahnede yüzlerce küme var: her karede bir dilimine bakılır, yalnız yakındakiler _yokla'ya girer
func _ele() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or kume.is_empty():
		return
	var kp := cam.global_position
	for n in mini(kume.size(), maxi(4, kume.size() / 45)):
		_el = (_el + 1) % kume.size()
		var q := kume[_el]
		if not is_instance_valid(q["mmi"]) or (q["mmi"] as Node).is_queued_for_deletion() or not (q["mmi"] as Node).is_inside_tree():
			if is_instance_valid(q["mmi"]):
				_birak(q)      # ağaçtan çıkarılan küme küçülmüş kopyayla kalmasın
			kume.remove_at(_el)
			_yakin.erase(q)
			_yok_t = 0.0
			if kume.is_empty():
				return
			continue
		var mmi: MultiMeshInstance3D = q["mmi"]
		if q["orta"] == Vector3.INF:
			# İlk bakış: kuran kod place'ten sonra "no_vary" / "crowd_donuk" koymuş olabilir
			if tanim(mmi).is_empty():
				kume.remove_at(_el)
				if kume.is_empty():
					return
				continue
			_olc(q, mmi.global_transform)
		elif mmi.global_transform != q["xf"] and not q["var"]:
			_olc(q, mmi.global_transform)
		var yakin: bool = kp.distance_to(q["orta"]) < float(q["r"]) + PISIR
		if yakin and not q["var"]:
			q["var"] = true
			_yakin.append(q)
		elif not yakin and q["var"] and (q["canli"] as Dictionary).is_empty():
			q["var"] = false
			_yakin.erase(q)


## Yakın kümelerin kopyaları gezilir: canlanacaklar toplanır, uzaklaşan döner. Tur kare başına PAY kopyalık dilimlerle biter (tek
## karede binlerce uzaklık hesabı takılıyordu); canlanma turun sonunda, en yakından başlayarak.
func _yokla() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var kp := cam.global_position
	var degisti := false
	if _yi < 0:
		_yi = _yakin.size() - 1
		_aday.clear()
	_yi = mini(_yi, _yakin.size() - 1)
	var pay := PAY
	while _yi >= 0 and pay > 0:
		var i := _yi
		_yi -= 1
		var q := _yakin[i]
		pay -= 8 + (q["yer"] as PackedVector3Array).size()
		var mmi = q["mmi"]
		if not is_instance_valid(mmi) or (mmi as Node).is_queued_for_deletion() or not (mmi as Node).is_inside_tree():
			_yakin.remove_at(i)
			if is_instance_valid(mmi):
				_birak(q)
			(q["canli"] as Dictionary).clear()
			degisti = true
			continue
		var xf: Transform3D = (mmi as Node3D).global_transform
		if xf != q["xf"]:
			# Küme taşındı (gemi, araba): bir süre donuk, yerler yeniden okunur
			q["dur"] = 3.0
			degisti = _birak(q) or degisti
			_olc(q, xf)
		q["dur"] = maxf(float(q["dur"]) - YOKLA, 0.0)
		var c: Dictionary = q["canli"]
		if not (mmi as Node3D).is_visible_in_tree() or q["dur"] > 0.0 or kp.distance_to(q["orta"]) > float(q["r"]) + PISIR:
			degisti = _birak(q) or degisti
			continue
		if not _cizim.has(_key(q["t"])):
			_iste(q["t"])
			continue
		if _cizim[_key(q["t"])].is_empty():
			continue      # figür kurulamadı: donuk kalır
		var mm := (mmi as MultiMeshInstance3D).multimesh
		var yer: PackedVector3Array = q["yer"]
		var en := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		var mesgul: Dictionary = (mmi as Node).get_meta("vary_busy", {})
		var gizli: Dictionary = (mmi as Node).get_meta("hidden", {})      # WallCrowd ya da RearLife gerçek kişiye çevirdi
		for j in yer.size():
			var d := kp.distance_to(yer[j])
			if c.has(j):
				var k: Dictionary = c[j]
				if j >= en or gizli.has(j) or mm.get_instance_transform(j).basis.x.length() > 0.5:
					# Başka biri (sahne, WallCrowd) kopyayı yeniden yazdı: onundur
					_goster(q)
					c.erase(j)
					mesgul.erase(j)
					yer[j] = DISARI
					degisti = true
				elif d > CIK:
					_don(q, j)
					degisti = true
				else:
					var sade: bool = d > (AYRINTI if k["sade"] else AYRINTI + 1.5)
					if sade != k["sade"]:
						k["sade"] = sade
						degisti = true
			elif d < YAKIN and j < en and not mesgul.has(j) and not gizli.has(j):
				_aday.append([d, q, j])
		q["yer"] = yer
	if _yi < 0:
		_yok_t = YOKLA
		if not _aday.is_empty():
			_aday.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
			var n := _say()
			for a in _aday:
				if n >= EN_COK:
					break
				var q: Dictionary = a[1]
				if q["var"] and is_instance_valid(q["mmi"]) and not (q["canli"] as Dictionary).has(int(a[2])) and int(a[2]) < (q["mmi"] as MultiMeshInstance3D).multimesh.instance_count \
						and _canlan(q, int(a[2]), float(a[0])):
					n += 1
					degisti = true
			_aday.clear()
	if degisti:
		for q in _yakin:
			_ortul(q)
		_yaz()


func _key(t: Dictionary) -> String:
	return "%s|%s" % [t["model"], t["silah"]]


func _say() -> int:
	var n := 0
	for q in _yakin:      # canlı kopyası olan küme hep buradadır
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
	var tb: Array = mmi.get_meta("vary_base", [])      # kıpırdatılan küme (idle_vary, FarSway): o anki eğik hâli değil, asıl duruşu
	var ic: Transform3D = tb[j] if j < tb.size() else mmi.multimesh.get_instance_transform(j)
	if mmi.multimesh.get_instance_transform(j).basis.x.length() < 0.5:
		q["yer"][j] = DISARI
		return false
	var g := mmi.global_transform * ic
	var olc := g.basis.get_scale()
	if olc.x < 0.8 or absf(olc.x - olc.y) > 0.02 or g.basis.y.normalized().y < 0.999:
		q["yer"][j] = DISARI      # gizli, yamuk ya da eğik: hep donuk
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
	_goster(q)
	c.erase(j)
	(mmi.get_meta("vary_busy", {}) as Dictionary).erase(j)


## HIZ: kopyalarının hepsi canlı çizilen kümenin donuk ağı hiç çizilmez (küçültülmüş kopya da köşe ve gölge çizimi harcıyordu).
## Düğümün `visible` alanı değişmez; bir kopya geri dönünce çizim açılır.
func _ortul(q: Dictionary) -> void:
	var c: Dictionary = q["canli"]
	if c.is_empty() or q.get("ortulu", false) or not is_instance_valid(q["mmi"]):
		return
	var mmi: MultiMeshInstance3D = q["mmi"]
	var mm := mmi.multimesh
	var en := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
	var n := c.size()
	for j in mmi.get_meta("hidden", {}):
		if not c.has(j):
			n += 1
	if n >= en:
		q["ortulu"] = true
		RenderingServer.instance_set_visible(mmi.get_instance(), false)


func _goster(q: Dictionary) -> void:
	if q.get("ortulu", false):
		q["ortulu"] = false
		RenderingServer.instance_set_visible((q["mmi"] as MultiMeshInstance3D).get_instance(), (q["mmi"] as Node3D).is_visible_in_tree())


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
	for q in _yakin:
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
	_suren.clear()
	for k in _cizim:
		if (_cizim[k] as Dictionary).is_empty():
			continue
		if not (buf[k][0] as PackedFloat32Array).is_empty() or not (buf[k][1] as PackedFloat32Array).is_empty():
			for m: ShaderMaterial in _cizim[k]["malz"]:
				_suren.append(m.get_rid())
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

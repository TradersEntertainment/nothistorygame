extends RefCounted
## PİŞMİŞ KİŞİ OKUYUCU: cikti/kisi/<ad>.res içindeki kişiyi (ağ basamakları, kemik dokusu, klipler, malzeme) oyun betiği olmadan oynatır.
## Kurulum: figur_oku.gd'yi projeye kopyala, kisi.gdshader ile .res'leri res://pismis/ altına koy, project.godot'a is_* küresel değerlerini yaz (isik.json).
##   var F := preload("res://pismis/figur_oku.gd")
##   var g = F.Topluluk.new(F.al("res://pismis/kisi/azap.res"));  add_child(g)      # aynı figürün hepsi: basamak başına tek çizim
##   var k = g.ekle(Vector3(0, 0, 5), PI);  k.oyna("yuru");  k.yer += …;             # her karede g kendi yazar
## Ayar: Topluluk.seyrek (n karede bir), Topluluk.menzil (basamak uzaklıkları, m), Kisi.oyna(klip, gecis_sn, hiz_carpani, bastan), Kisi.renk, Kisi.boy (0,95–1,05).

const BOY_EN_AZ := 0.95
const BOY_PAY := 0.1


class Figur extends RefCounted:
	var ad := ""
	var aglar: Array = []          # ArrayMesh, yakından uzağa
	var ucgen: Array = []
	var klip := {}                 # ad -> [ilk satır, kare, döngü, süre sn, yol m, vuruş 0..1]
	var klip_no := {}
	var malz: ShaderMaterial
	var kemik: Texture2D


static var _hazir := {}

static func al(yol: String) -> Figur:
	if _hazir.has(yol):
		return _hazir[yol]
	var r: Resource = load(yol)
	if r == null or not r.has_meta("figur"):
		push_error("pismis kisi okunamadi: " + yol)
		return null
	var d: Dictionary = r.get_meta("figur")
	var f := Figur.new()
	f.ad = d["ad"]
	f.aglar = d["aglar"]
	f.ucgen = d["ucgen"]
	f.klip = d["klip"]
	for k: String in f.klip:      # duruş ve yürüyüş klipleri döner (aletli olanlar döngüsüz pişmiş: yürüyen iki adımda donuyordu)
		if k.ends_with("_dur") or k.ends_with("_yuru"):
			f.klip[k][2] = true
	f.klip_no = d["klip_no"]
	f.malz = d["malz"]
	f.kemik = d["kemik"]
	_hazir[yol] = f
	return f


class Kisi extends RefCounted:
	var yer := Vector3.ZERO
	var yon := 0.0                 # +z'ye bakar; rad
	var renk := Color.WHITE
	var boy := 1.0
	var gorunur := true
	var klip := ""
	var faz := 0.0
	var hiz := 1.0
	var bitti := false             # döngüsüz klip sonuna geldi (son karede bekler)
	var f: Figur
	var _b_klip := ""
	var _b_faz := 0.0
	var _b_hiz := 1.0
	var _karis := 1.0
	var _gec := 0.0

	## gec: eski duruştan yenisine geçiş (sn). Aynı klip sürüyorsa yeniden başlamaz (bastan = true: başlar)
	func oyna(ad: String, gec := 0.25, h := 1.0, bastan := false) -> void:
		if not f.klip.has(ad):
			ad = "dur"
		if ad == klip and not bastan:
			hiz = h
			return
		if klip != "" and gec > 0.0:
			_b_klip = klip
			_b_faz = faz
			_b_hiz = hiz
			_karis = 0.0
			_gec = gec
		else:
			_karis = 1.0
		klip = ad
		hiz = h
		bitti = false
		faz = 0.0

	## Klibin yer değiştirme hızı (m/sn): ayak kaymasın diye yürüyenin hızı buna bölünüp oyna'ya çarpan verilir
	func klip_hizi(ad: String) -> float:
		var q: Array = f.klip.get(ad, [0, 1, true, 1.0, 0.0, 0.5])
		return float(q[4]) / maxf(float(q[3]), 0.01)

	func ilerle(dt: float) -> void:
		faz = _akit(klip, faz, dt * hiz)
		var q: Array = f.klip[klip]
		bitti = not q[2] and faz >= 1.0
		if _karis < 1.0:
			_b_faz = _akit(_b_klip, _b_faz, dt * _b_hiz)
			_karis = minf(1.0, _karis + dt / maxf(_gec, 0.001))

	func _akit(ad: String, z: float, dt: float) -> float:
		var q: Array = f.klip[ad]
		z += dt / maxf(float(q[3]), 0.01)
		return fposmod(z, 1.0) if q[2] else minf(z, 1.0)

	func yaz(t: PackedFloat32Array, i: int) -> void:
		var k := smoothstep(0.0, 1.0, _karis)
		var ka := float(f.klip_no[klip])
		var kb := float(f.klip_no[_b_klip]) if _b_klip != "" else ka
		t[i] = yer.x; t[i + 1] = yer.x; t[i + 2] = yer.z; t[i + 3] = yer.z
		t[i + 4] = yer.y; t[i + 5] = yer.y; t[i + 6] = yon; t[i + 7] = yon
		t[i + 8] = ka; t[i + 9] = faz; t[i + 10] = faz; t[i + 11] = kb + clampf((boy - BOY_EN_AZ) / BOY_PAY, 0.0, 0.99)
		t[i + 12] = renk.r; t[i + 13] = renk.g; t[i + 14] = renk.b; t[i + 15] = 1.0
		t[i + 16] = _b_faz; t[i + 17] = _b_faz; t[i + 18] = k; t[i + 19] = k


class Topluluk extends Node3D:
	var f: Figur
	var kisiler: Array = []
	var menzil: Array = []      # bu uzaklıklardan sonra bir sonraki basamak; boşsa üçgen sayısından (9000+: 7 m, 3500+: 28 m, öbürleri 70 m)
	var _mm: Array = []
	var _t: Array = []
	var _say := PackedInt32Array()
	var seyrek := 1               # uzaktaki topluluk: n karede bir yazılır (60 m ötede fark görülmez, işlemci payı n'e bölünür)
	var _bir := 0.0
	var _say_kare := randi() % 8
	var golge_menzil := 25.0      # bundan uzaktakinin gölgesi çizilmez (güneş gölgesi 22 m)
	var _g := 0                   # gölgenin listesi: _mm'in son sırası

	func _init(p_f: Figur, yer := 32) -> void:
		f = p_f
		# Gölge ayrı ve kaba ağdan (3000 üçgenin altındaki ilk basamak): gölge dört dilimde yeniden çizildiği için yakın ağ pahalıydı
		var kaba := 0
		while kaba < f.aglar.size() - 1 and (f.aglar[kaba] as ArrayMesh).surface_get_array_index_len(0) / 3 > 3000:
			kaba += 1
		_g = f.aglar.size()
		for m: ArrayMesh in f.aglar + [f.aglar[kaba]]:
			var uc := m.surface_get_array_index_len(0) / 3
			if menzil.size() < _g:
				menzil.append(7.0 if uc > 9000 else 28.0 if uc > 3500 else 70.0)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = m
			mm.instance_count = yer
			mm.visible_instance_count = 0
			mm.custom_aabb = AABB(Vector3(-2000, -200, -2000), Vector3(4000, 400, 4000))      # yer satırın içinde: motorun kutusu bilemez
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = f.malz
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if _mm.size() == _g else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_mm.append(mm)
			var t := PackedFloat32Array()
			t.resize(yer * 20)
			_t.append(t)
		_say.resize(_g + 1)

	func ekle(yer: Vector3, yon := 0.0, klip := "dur") -> Kisi:
		var k := Kisi.new()
		k.f = f
		k.yer = yer
		k.yon = yon
		k.oyna(klip, 0.0)
		kisiler.append(k)
		return k

	func cikar(k: Kisi) -> void:
		kisiler.erase(k)

	func _process(dt: float) -> void:
		_bir += dt
		_say_kare += 1
		if _say_kare % seyrek != 0:
			return
		dt = _bir
		_bir = 0.0
		var cam := get_viewport().get_camera_3d()
		var c := cam.global_position if cam else Vector3.ZERO
		_say.fill(0)
		for k: Kisi in kisiler:
			k.ilerle(dt)
			if not k.gorunur:
				continue
			var u := k.yer.distance_to(c)
			var b := 0
			while b < f.aglar.size() - 1 and b < menzil.size() and u > float(menzil[b]):
				b += 1
			if _say[b] >= (_mm[b] as MultiMesh).instance_count:
				continue
			k.yaz(_t[b], _say[b] * 20)
			_say[b] += 1
			if u < golge_menzil and _say[_g] < (_mm[_g] as MultiMesh).instance_count:
				k.yaz(_t[_g], _say[_g] * 20)
				_say[_g] += 1
		for b in _mm.size():
			var mm: MultiMesh = _mm[b]
			if _say[b] > 0:
				mm.buffer = _t[b]
			mm.visible_instance_count = _say[b]

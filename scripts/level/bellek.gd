extends RefCounted
## BELLEK44: bölümler arası önbellek süpürgesi.
## Betiklerdeki "static var" önbellekler (model, ağ, malzeme, doku) oyun boyunca hiç boşalmıyordu: bölümler üst üste oynanınca
## her bölümün modelleri bellekte birikiyordu. GameState.change_scene eski sahneyi silmeden HEMEN ÖNCE çağırır: o anda
## önbellekten başka kimsenin tutmadığı kayıtlar (biten bölümün kullanmadığı, daha öncekilerden kalanlar) silinir. Biten
## bölümün kullandıkları kalır, aynı modeli kullanan sıradaki bölüm yeniden yüklemez. Silinen kayıt gerektiğinde önbelleğin
## kendi kodu tarafından yeniden kurulur: görüntü ve davranış değişmez. class_name yok.
##
## Listeye yalnız "yoksa kur" biçiminde okunan sözlükler girer; iş parçacığından okunan ya da sırası anlamlı olan girmez.

## betik → [sözlük alanları]
const LISTE := {
	"res://scripts/world/gmodel.gd": ["_sablon", "_mat", "_mm_ag", "_soluk"],
	"res://scripts/npc/g_deri.gd": ["_sahne", "_malz", "_etek_ag", "_yen_skin", "_kucuk_skin", "_dirsek_skin"],
	"res://scripts/npc/g_deri_kucak.gd": ["_ag", "_ortu", "_malz", "_doku"],
	"res://scripts/npc/g_deri_pisir.gd": ["_malz", "_doku"],
	"res://scripts/npc/g_deri_kumas.gd": ["_etek_skin"],
	"res://scripts/npc/kisi_ao.gd": ["_doku"],
	"res://scripts/npc/kavrama.gd": ["_ps", "_renkli", "_malz"],
	"res://scripts/npc/hayvan_model.gd": ["_malz", "_by_parca"],
	"res://scripts/npc/hayvan_pisir.gd": ["_malz"],
	"res://scripts/npc/dort_ayak.gd": ["_ag", "_malz"],
	"res://scripts/player/esya_model.gd": ["_ps", "_ag", "_malz"],
	"res://scripts/level/kit.gd": ["_cache", "_mats", "_parts", "_catkisiz_ag"],
	"res://scripts/level/props.gd": ["_materials"],
	"res://scripts/level/ayasofya_model.gd": ["_mal"],
	"res://scripts/level/mekan_doku.gd": ["_mat", "_tas_mat"],
	"res://scripts/world/world1453.gd": ["_srgb_mat"],
	# _shaders ve _enj (gölgelendirici) SİLİNMEZ: ölçüldü (sonuc/bellek44.md), silinen gölgelendiricinin yeri geri gelmiyor, yalnız
	# yeniden derleme takılması getiriyor. isik.gd'nin ışıklı eşleri de aynı nedenle durur.
	"res://scripts/world/ist/gorsel_dil.gd": ["_cache"],
	"res://scripts/world/ist/ev_model.gd": ["_ag", "_mat_ton", "_uzak"],
	"res://scripts/world/ist/evler.gd": ["_mesh_cache", "_ob_mat"],
	"res://scripts/world/ist/bizans_ic_kit.gd": ["_mal"],
	"res://scripts/npc/crowd.gd": ["_meshes"],
	"res://scripts/world/ist/sehir.gd": ["_hub_mat", "_hub_ag", "_kursun_mat", "_cizgisiz_mat"],
	"res://scripts/world/ist/sehir_eser.gd": ["_palet_mat", "_palet_tex", "_palet_ag"],
	"res://scripts/world/ist/ayrinti_model.gd": ["_mm_ag"],
	"res://scripts/world/ist/sur_kit.gd": ["_kit_mat", "_kit_doku"],
	# Anahtarı kaynak ağ (ya da kimliği) olanlar: kaynak her bölümde yeniden kurulunca eski kayıt bir daha okunmuyor, birikiyordu
	"res://scripts/npc/kap_ici.gd": ["_ag"],
	"res://scripts/npc/kol_kalkan.gd": ["_ag"],
	"res://scripts/npc/iple_indir.gd": ["_olculen"],
	"res://scripts/level/suya_otur.gd": ["_iz_ag"],
}
## Kaydı silinince aynı anahtarı da silinen yan sözlükler (kaynak tutmayan ölçüler): "betik.alan" → [alan…]
const YAN := {
	"gmodel.gd._sablon": ["_bilgi"],
	"dort_ayak.gd._ag": ["_skin", "_doku"],
}

const SOKAK := "res://scripts/world/ist/sokak.gd"      # arka planda biten önbellek yazımlarının veri kopyaları

static var acik := not OS.has_environment("BELLEK0")      # ölçüm: süpürgesiz hâli
## Bellek bolsa hiçbir şey atılmaz: önceki bölümlerin kişileri, evleri, malzemeleri hazır durur, sıradaki bölüm onları yeniden
## yüklemez. Sınır aşılınca (boş bellek 6 GB altı, oyunun kendisi 6 GB ya da ekran kartı belleği 2,5 GB üstü) bugünkü süpürge çalışır
const BOS_EN_AZ := 6 << 30
const OYUN_EN_COK := 6 << 30
const KART_EN_COK := 5 << 29
static var hep_tut := not OS.has_environment("SUPUR_HEP")      # ölçüm: SUPUR_HEP=1 her geçişte süpürür


static func bol_mu() -> bool:
	var m := OS.get_memory_info()
	return hep_tut and int(m.get("available", 0)) > BOS_EN_AZ and int(Performance.get_monitor(Performance.MEMORY_STATIC)) < OYUN_EN_COK \
			and int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) < KART_EN_COK


static var _pay_ek := -1      # başvuru sayısını okurken bu kodun kendi eklediği


## Kullanılmayan kayıtları siler; dönen: [silinen kayıt, süre ms]
static func supur() -> Array:
	if not acik or bol_mu():
		return [0, 0]
	var t0 := Time.get_ticks_usec()
	if ResourceLoader.has_cached(SOKAK):
		load(SOKAK).arka_topla()
	var d: Array = []
	for yol: String in LISTE:
		if not ResourceLoader.has_cached(yol):
			continue
		var b := load(yol) as Script
		for alan: String in LISTE[yol]:
			var v: Variant = b.get(alan)
			if v is Dictionary and not (v as Dictionary).is_empty():
				d.append([v, b, YAN.get("%s.%s" % [yol.get_file(), alan], [])])
	var n := 0
	# Bir kaydın görülmeyen parçası (gölgelendirici değeri olan doku) öbürünü tutabilir: silinen kalmayana dek yinelenir
	for tur in 6:
		var pay := {}
		for e: Array in d:
			var s: Dictionary = e[0]
			for k: Variant in s:
				_say(k, pay)
				_say(s[k], pay)
		var bu := _ele(d, pay)
		n += bu
		if bu == 0:
			break
	return [n, (Time.get_ticks_usec() - t0) / 1000]


## Önce kullanılanlar (dışarıdan tutulan ve kullanılan bir kaydın parçası olanlar) işaretlenir, kalanlar silinir
static func _ele(d: Array, pay: Dictionary) -> int:
	var canli := {}
	var bos: Array = []      # [d sırası, anahtar]
	for i in d.size():
		var s: Dictionary = d[i][0]
		for k: Variant in s.keys():
			var l: Array = []
			_nesneler(k, l)
			_nesneler(s[k], l)
			if l.is_empty():
				continue
			if kullanimda(l, pay):
				_say(l, canli)
			else:
				bos.append([i, k])
	var degisti := true
	while degisti:
		degisti = false
		var kalan: Array = []
		for e: Array in bos:
			var l: Array = []
			_nesneler(e[1], l)
			_nesneler(d[e[0]][0][e[1]], l)
			var en := 0
			for o: Object in l:
				en = maxi(en, _sira(o))
			if l.any(func(o: Object) -> bool: return _sira(o) == en and canli.has(o.get_instance_id())):
				_say(l, canli)
				degisti = true
			else:
				kalan.append(e)
		bos = kalan
	for e: Array in bos:
		(d[e[0]][0] as Dictionary).erase(e[1])
		for y: String in d[e[0]][2]:
			((d[e[0]][1] as Script).get(y) as Dictionary).erase(e[1])
	return bos.size()


## Önbelleklerin her nesneye verdiği başvuru sayısı (kapların içi, ağın malzemesi, malzemenin dış hattı, sahnenin parçaları)
static func _say(v: Variant, pay: Dictionary) -> void:
	match typeof(v):
		TYPE_ARRAY:
			for x: Variant in v:
				if typeof(x) >= TYPE_OBJECT:
					_say(x, pay)
		TYPE_DICTIONARY:
			for k: Variant in v:
				if typeof(k) >= TYPE_OBJECT:
					_say(k, pay)
				if typeof(v[k]) >= TYPE_OBJECT:
					_say(v[k], pay)
		TYPE_OBJECT:
			if not is_instance_valid(v) or not v is RefCounted:
				return
			var id: int = v.get_instance_id()
			if pay.has(id):
				pay[id] += 1
				return
			pay[id] = 1
			if v is ArrayMesh:
				for i in (v as ArrayMesh).get_surface_count():
					_say((v as ArrayMesh).surface_get_material(i), pay)
			elif v is PrimitiveMesh:
				_say((v as PrimitiveMesh).material, pay)
			elif v is MultiMesh:
				_say((v as MultiMesh).mesh, pay)
			elif v is Material:
				_say((v as Material).next_pass, pay)
				if v.has_meta("birlik_kaynak"):
					_say(v.get_meta("birlik_kaynak"), pay)
			elif v is PackedScene:
				for x: Variant in _parcalar(v):
					_say(x, pay)


## Kaydın asıl nesneleri: en büyük türden olanlar (ağ varsa malzemesi sayılmaz: ortak malzeme her ağı "kullanılıyor" gösterirdi)
static func _nesneler(v: Variant, l: Array, der := 0) -> void:
	match typeof(v):
		TYPE_ARRAY:
			for x: Variant in v:
				if typeof(x) >= TYPE_OBJECT and der < 6:
					_nesneler(x, l, der + 1)
		TYPE_DICTIONARY:
			for k: Variant in v:
				if typeof(k) >= TYPE_OBJECT and der < 6:
					_nesneler(k, l, der + 1)
				if typeof(v[k]) >= TYPE_OBJECT and der < 6:
					_nesneler(v[k], l, der + 1)
		TYPE_OBJECT:
			if is_instance_valid(v):
				l.append(v)


static func _parcalar(ps: PackedScene) -> Array:
	var r: Array = []
	var b: Dictionary = ps.get("_bundled")
	for x: Variant in b.get("variants", []):
		if x is Resource:
			r.append(x)
	return r


static func _sira(o: Object) -> int:
	if o is Node or o is PackedScene or o is Mesh or o is MultiMesh:
		return 3
	if o is Material or o is Shape3D or o is Skin or o is AnimationLibrary or o is Animation:
		return 2
	if o is Texture or o is Image:
		return 1
	return 0 if o is Resource else 4      # betik nesnesi, düğüm: dokunulmaz


## Listedeki asıl nesnelerden birini önbellek dışında tutan var mı
static func kullanimda(l: Array, pay: Dictionary) -> bool:
	if _pay_ek < 0:
		_olc()
	var en := 0
	for o: Object in l:
		en = maxi(en, _sira(o))
	if en == 4:
		return true
	for o: Object in l:
		if o is Node:
			return true
		if _sira(o) != en:
			continue
		if _fazla(o, 1 + l.count(o), pay) > 0:
			return true
		if o is PackedScene:
			var pr := _parcalar(o)
			for x: Object in pr:
				# doku ve malzeme başka yerlerde de paylaşılır: sahnenin örneği varsa ağı, deri bağı ya da klibi tutulur
				if (x is Mesh or x is Skin or x is AnimationLibrary) and _fazla(x, 2, pay) > 0:
					return true
	return false


## o'yu önbelleklerin (pay) ve bu kodun (kendi) dışında tutan başvuru sayısı
static func _fazla(o: RefCounted, kendi: int, pay: Dictionary) -> int:
	return o.get_reference_count() - kendi - _pay_ek - int(pay.get(o.get_instance_id(), 0))


## Okuma yolunun kendi başvuruları: yalnız bir sözlükte ve bir listede duran nesneyle ölçülür
static func _olc() -> void:
	_pay_ek = 0
	var s := {"a": Resource.new()}
	var l: Array = []
	_nesneler(s["a"], l)
	for o: Object in l:
		_pay_ek = _fazla(o, 2, {o.get_instance_id(): 1})

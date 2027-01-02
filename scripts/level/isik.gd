extends Node
## G36 DOĞRU IŞIK (22 Aralık): bütün oyunun malzemeleri tek yerden doğru ışığa bağlanır.
##
## Kök (ölçüldü): Compatibility çizicisi gölge düşüren ışığı ekran eğrisinden SONRA ekler: ekranda T(ortam) + T(güneş).
## Mat levha: 1,000 (kırpık) ↔ doğrusu 0,851. Düzeltme gölgelendiricide (scripts/shaders/isik.gdshaderinc).
##
## Yöntem: malzeme nesnelerine DOKUNULMAZ; yalnız çizim sunucusundaki gölgelendiricileri değişir
## (RenderingServer.material_set_shader). BaseMaterial3D'nin parametreleri (albedo, doku, ışıma…) aynı adlarla durur, oyun
## kodunun sonradan yaptığı renk/ışıma değişiklikleri çalışmayı sürdürür; malzeme ve çizim sayısı artmaz. Özelliği (saydamlık,
## ışıma açma…) sonradan değişen malzeme motorun gölgelendiricisine döner; tarama onu yeniden bağlar. Kendi Shader'ı olan
## malzemelere, o kodun ortak ışık eklenmiş EŞİ bağlanır (kendi light()'ı ya da is_l'si olan, ışıksız olan hariç);
## Shader nesnesinin kendi kodu özgün kalır (zemin.gd, cistern.gd, gorsel_dil.gd… kodu okuyup kendi türevini kuruyor).
##
## GDERI_ISIK0=1: hiçbir şey bağlanmaz, yayınlanmış görünüş birebir.

const Kisi := preload("res://scripts/npc/kisi_isik.gd")
const Ao := preload("res://scripts/npc/kisi_ao.gd")
const EK := "#include \"res://scripts/shaders/isik.gdshaderinc\"\n"

static var ACIK := not OS.has_environment("GDERI_ISIK0")
static var ornek: Node = null

# ------------------------------------------------------------------ C. DENGE (tek yer; ekran hedefleri görev belgesinde)
## Doğru toplama güneşi koyultur; bütün sahnelerin güneş/ortam oranı burada, ortak kuralla.
##   gunes: güneş çarpanı · gunes_ak: güneş renginin beyaza çekilmesi (renkler sRGB'de üst üste binip solan eski toplamaya göre
##   seçilmişti; doğrusal çarpımda sarı güneş toprağı turuncuya boyuyor) · ortam: ortam çarpanı · ust/alt: yarım kürelerin payı
##   gok_ak: gök renginin beyaza çekilmesi · yer: yerin renginin alt yarım küredeki payı · kisi: kişinin dolgu çarpanı
##   yuzey: en mat yüzeyin de geri verdiği renksiz pay (is_yuzey; içeride düşük: raf içi derin kalır) · lamba: lambaların gücü (ana ışık dolgudan ayrılsın) · lamba_ak: lamba renginin
##   beyaza çekilmesi (turuncu mum turuncu duvarı iki kez boyuyor, oda tek renge boğuluyordu)
const DENGE := {
	"gunduz": {"gunes": 1.34, "gunes_ak": 0.4, "ortam": 2.0, "ust": 1.04, "alt": 1.6, "gok_ak": 0.45, "yer": 0.85, "kisi": 1.02, "yuzey": 0.024, "lamba": 2.6, "lamba_ak": 0.0, "havuz": 0.0},
	"gece": {"gunes": 0.8, "gunes_ak": 0.0, "ortam": 1.28, "ust": 1.25, "alt": 0.75, "gok_ak": 0.15, "yer": 0.25, "kisi": 1.05, "yuzey": 0.012, "lamba": 2.3, "lamba_ak": 0.08, "havuz": 0.35},
	"ic": {"gunes": 1.0, "gunes_ak": 0.0, "ortam": 0.7, "ust": 1.2, "alt": 0.8, "gok_ak": 0.65, "yer": 0.35, "kisi": 1.08, "yuzey": 0.017, "lamba": 1.6, "lamba_ak": 0.42, "havuz": 0.95},
}
const GUNES_GUC := 1.3
const ORTAM_GUC := 0.135
static var denge := DENGE.duplicate(true)      # kanıt betiği canlı dener

## Kişi gölge alır: çizgi film ışığında şapka gölgesi yüzü karartıyordu, bu yüzden kapalıydı; doğru toplamada gölge yumuşak
## koyuluktur ve kişi bulunduğu yerin ışığında durur (binanın gölgesinde güneşte gibi parlamaz).
const KISI_GOLGE := true

var _bekleyen: Array[Node] = []
var _gizli_b: Array[Node] = []      # yeni gelen ama görünmeyen düğümler: karede GIZLI_US kadar, görünür olan hemen
const GIZLI_US := 800
var _bitti := {}            # malzeme örnek kimliği → bağlandığı anahtar
var _kod := {}              # anahtar → Shader
var _yamali := {}           # özgün Shader örnek kimliği → ışıklı eşi (null: çevrilmez)
var _es := {}               # özgün kodun özeti → ışıklı eş
var _cikan := {}            # eş kodun özeti → ışıklı eş
var _ao_ok := {}            # kişinin kendi gölgesi (kisi_ao.gd) bağlanan malzeme kimlikleri
var _ao_ac: Array = []      # yeni pişen örtme yumuşakça açılır: [malzeme (zayıf), oran]
var _temas: Node = null     # ayak altı temas gölgesi (temas_golge.gd)
const GDERI := "res://scripts/npc/g_deri.gd"
var _gderi: Script = null
var _temas_olur := not OS.has_environment("ISIK_TEMAS0")
var _kare := 0
var _env_iz := ""
var _ort_dt := 0.0           # son ortam güncellemesinden bu yana geçen süre
## Ortamın gündüz payı (0 gece, 1 gündüz): gök eşiği geçilince denge bir karede atlamaz, GECIS_SN'de yayılır
var _gk := 1.0
var _gk_env: Environment = null
var _gk_gok := 0.0           # son bakışta göğün parlaklığı (perde arkasında tek karede değişen ortam beklemeden geçer)
var _gk_ani := true
var _pus_son := -1.0
var _pus_ez := 0             # art arda kaç bakışta sisi başkası (dawn_to'nun tween'i) yazmış
const GECIS_SN := 3.5
var _ortam: Environment = null
var _gunesler: Array = []
var _kapali: Array = []     # lambalar'ın kapalı salondakileri (_kapali_lambalar)
var _kapali_n := -1
var lambalar: Array = []    # gölgesiz lambalar (temas_golge.gd: gövdenin yöne düşen yumuşak gölgesi)
var _t := 0.0
var _kam: Camera3D = null
var _kam_p := Vector3.ZERO
var _hepsi := {}            # sahneye giren bütün çizilen düğümlerin kimlikleri
var _tara: Array = []
var _tara_i := 0
const TARA_US := 500
var _tara_us := TARA_US
var _turda := false         # malzemeye turda (ya da yeni gelen öbekte) bir kez mi bakılıyor
var _bakilan := {}          # bu turda bakılan malzemeler
static var _yaprak := {}    # ağ kimliği → kıvrık yaprak mı (yüzleri ekran kartından okunur: ortak ağa bir kez)
var sayac := {"malzeme": 0, "golgelendirici": 0, "yama": 0, "atlanan": 0, "ms": 0.0}


static func kur(kok: Node) -> void:
	if not ACIK or ornek != null or DisplayServer.get_name() == "headless":
		return
	ornek = (load("res://scripts/level/isik.gd") as GDScript).new()
	ornek.name = "Isik"
	ornek.process_mode = Node.PROCESS_MODE_ALWAYS
	ornek.process_priority = 100000        # kare içinde en son: o kare eklenen her şey çizilmeden önce bağlansın
	kok.add_child(ornek)


var _ek_lamba: Node = null      # ek_kamera_lamba.gd: ana dünyayı ikinci bir kamera da çizerken lambalar yanıp sönmesin


func _ready() -> void:
	_ek_lamba = (load("res://scripts/level/ek_kamera_lamba.gd") as GDScript).new()
	_ek_lamba.name = "EkKameraLamba"
	_ek_lamba.isik = self
	add_child(_ek_lamba)
	get_tree().node_added.connect(_eklendi)
	_eklendi_agac(get_tree().root)


## Temas gölgesi ilk kişiyle ya da ilk karede kurulur. Açılışta menü ekrandayken değil: g_deri bütün oyunun betiklerini
## derletir (Hazirlik), pencere 10-30 sn donardı.
func _temas_kur() -> void:
	if _temas != null or not _temas_olur or not Hazirlik.hazir():
		return
	_gderi = load(GDERI)
	_temas = (load("res://scripts/npc/temas_golge.gd") as GDScript).new()
	add_child(_temas)
	RenderingServer.frame_pre_draw.connect(_cizimden_once)


const Hazirlik := preload("res://scripts/veri/hazirlik.gd")


func _gderi_mi(n: Node) -> bool:
	var b := n.get_script() as Script
	return b == _gderi if _gderi != null else (b != null and b.resource_path == GDERI)


func _eklendi(n: Node) -> void:
	if n is GeometryInstance3D:
		_bekleyen.append(n)
	elif n is DirectionalLight3D:
		if not n in _gunesler:      # emanetteki dünya ağaca ikinci kez girer: aynı ışık listede bir kez dursun
			_gunesler.append(n)
	elif n is OmniLight3D or n is SpotLight3D:
		if not n in lambalar:
			lambalar.append(n)
	elif n is SubViewport:
		_ek_lamba.ekle(n)
	elif _temas_olur and _gderi_mi(n):
		_temas_kur()
		if _temas != null:
			_temas.ekle(n)


func _eklendi_agac(k: Node) -> void:
	for n in k.find_children("*", "GeometryInstance3D", true, false):
		_bekleyen.append(n)
		_hepsi[n.get_instance_id()] = true
	for n in k.find_children("*", "DirectionalLight3D", true, false):
		if not n in _gunesler:
			_gunesler.append(n)
	for tip in ["OmniLight3D", "SpotLight3D"]:
		for n in k.find_children("*", tip, true, false):
			if not n in lambalar:
				lambalar.append(n)
	for n in k.find_children("*", "SubViewport", true, false):
		_ek_lamba.ekle(n)
	if _temas != null:
		for n in k.find_children("GDeri", "", true, false):
			if _gderi_mi(n):
				_temas.ekle(n)


## Gündüz gövde gölgesini güneş verir; güneş almayan kapalı salonda (ic_kutu metalı ışıklar, bizans_ic_kit.gd) salonun kendi ışıkları
func _kapali_lambalar() -> Array:
	if _kapali_n != lambalar.size():
		_kapali = lambalar.filter(func(l): return is_instance_valid(l) and l.has_meta("ic_kutu"))
		_kapali_n = lambalar.size()
	return _kapali


## İskeletler bu karenin pozunu aldıktan sonra (GDeri._tum aynı sinyale bağlı)
func _cizimden_once() -> void:
	if _temas.visible:
		_temas.lambalar = lambalar if _ortam == null or ornek_tur(_ortam) != "gunduz" else _kapali_lambalar()
		_temas.guncelle(get_process_delta_time())


func _process(dt: float) -> void:
	if _temas == null and _temas_olur:
		_temas_kur()
	_kare += 1
	_ort_dt += dt
	if _kare % 4 == 1:
		_ortam_guncelle()
		_ort_dt = 0.0
	var t0 := Time.get_ticks_usec()
	_kam = get_viewport().get_camera_3d()
	if _kam != null:
		_kam_p = _kam.global_position
	if not _bekleyen.is_empty():
		# Bölüm açılınca on binlerce düğüm aynı karede gelir ve çoğu aynı malzemeleri paylaşır: malzemeye bu öbekte bir kez bakılır
		var l := _bekleyen
		_bekleyen = []
		var tur := _bakilan
		_bakilan = {}
		_turda = true
		var perde := LoadingScreen.nabiz_acik()
		for n in l:
			# Kişi kurulurken ağaca girip aynı karede silinen kukla parçaları (kişi başına ~100) ışığa bağlanmaz
			if not is_instance_valid(n) or not n.is_inside_tree() or n.is_queued_for_deletion():
				continue
			_hepsi[n.get_instance_id()] = true
			if perde or (n as Node3D).is_visible_in_tree():
				_dugum(n)
			else:
				_gizli_b.append(n)
		_turda = false
		_bakilan = tur
	if not _gizli_b.is_empty():
		_gizli_isle()
	_alev_isigi(dt)
	Ao.isle()
	for i in range(_ao_ac.size() - 1, -1, -1):
		var a: Array = _ao_ac[i]
		a[1] = minf(a[1] + dt * 1.6, 1.0)
		var am := (a[0] as WeakRef).get_ref() as Material
		if am:
			_param(am, "is_ao_g", a[1])
		if am == null or a[1] >= 1.0:
			_ao_ac.remove_at(i)
	# Sonradan takılan/özelliği değişen malzemeler: ağaç küçük dilimlerle sürekli taranır
	_t -= dt
	if _tara_i >= _tara.size():
		if _t <= 0.0:
			_t = 1.0
			_tara_us = TARA_US * (4 if _hepsi.size() > _tara.size() + 400 else 1)        # yeni bölüm: ilk tur çabuk bitsin
			_tara = _hepsi.keys()        # ağacı baştan aramak 13'te saniyede bir 100 ms takılma yapıyordu
			_tara_i = 0
			_bakilan.clear()
	else:
		# Kare başına süre bütçesi (26'da kare başına 4 ms yiyordu): görünmeyen ağ atlanır, ortak malzemeye turda bir kez bakılır
		_turda = true
		var bas := Time.get_ticks_usec()
		while _tara_i < _tara.size() and Time.get_ticks_usec() - bas < _tara_us:
			for i in 8:
				if _tara_i >= _tara.size():
					break
				var n := instance_from_id(_tara[_tara_i]) as Node3D
				if n == null:
					_hepsi.erase(_tara[_tara_i])
				elif n.is_visible_in_tree():
					_dugum(n)
				_tara_i += 1
		_turda = false
	sayac["ms"] += (Time.get_ticks_usec() - t0) / 1000.0


## Gizli kurulan düğümler (şehre yaklaşınca sokağa hazırlanan kişiler: her biri ~15 ms'lik takılmaydı) karelere yayılır.
## Sırası gelmeden görünen, çizilmeden önce bu karede bağlanır: görüntü değişmez
func _gizli_isle() -> void:
	var l := _gizli_b
	_gizli_b = []
	var bas := Time.get_ticks_usec()
	var tur := _bakilan
	_bakilan = {}
	_turda = true
	for n: Variant in l:
		if not is_instance_valid(n) or not (n as Node).is_inside_tree() or (n as Node).is_queued_for_deletion():
			continue
		if Time.get_ticks_usec() - bas < GIZLI_US or (n as Node3D).is_visible_in_tree():
			_dugum(n)
		else:
			_gizli_b.append(n)
	_turda = false
	_bakilan = tur


# ------------------------------------------------------------------ malzemeleri bul

func _dugum(n: Node) -> void:
	var g := n as GeometryInstance3D
	if g == null or g is Label3D or g is SpriteBase3D:
		return
	if g is MeshInstance3D:
		_ince(g)
		var ata := g.get_parent()
		if ata != null and ata.has_meta("flame"):
			_alevler[ata.get_instance_id()] = ata
		if _temas != null and _kam != null:
			_temas.esya.aday(g, _kam_p)
	if g.material_override:
		_malz(g.material_override)
	if g.material_overlay:
		_malz(g.material_overlay)
	if g is MeshInstance3D:
		var mi := g as MeshInstance3D
		if mi.mesh:
			for i in mi.get_surface_override_material_count():
				var m := mi.get_surface_override_material(i)
				if m:
					_malz(m)
			_ag(mi.mesh)
	elif g is MultiMeshInstance3D:
		var mm := (g as MultiMeshInstance3D).multimesh
		if mm and mm.mesh:
			_ag(mm.mesh)
	elif g is CPUParticles3D:
		if (g as CPUParticles3D).mesh:
			_ag((g as CPUParticles3D).mesh)
	elif g is GPUParticles3D:
		for i in (g as GPUParticles3D).draw_passes:
			var me := (g as GPUParticles3D).get_draw_pass_mesh(i)
			if me:
				_ag(me)
	elif g is CSGShape3D and "material" in g and g.get("material"):
		_malz(g.get("material"))


## Elde ya da masada duran ince, açık renkli yaprak (form, mektup, harita): kâğıt ışığı öbür yüzüne geçirir; arkadan aydınlanan
## kâğıt ölü bej duruyordu
func _ince(mi: MeshInstance3D) -> void:
	if mi.mesh == null or mi.has_meta("is_ince"):
		return
	var b := mi.mesh.get_aabb().size.abs()
	var uz := b[b.max_axis_index()]
	mi.set_meta("is_ince", true)
	if uz < 0.08 or uz > 0.7:
		return
	var m := mi.get_active_material(0) as BaseMaterial3D
	if m == null or m.metallic > 0.1 or m.albedo_color.get_luminance() < 0.55 or m.albedo_color.s > 0.4 or (m.albedo_texture != null and not _duz_mu(b)):
		return
	var id := mi.mesh.get_instance_id()
	if not _duz_mu(b) and not _yaprak.has(id):
		_yaprak[id] = _egri_yaprak(mi.mesh)
	if _duz_mu(b) or _yaprak[id]:
		m.set_meta("is_yaprak", true)
		_bakilan.erase(m)


static func _duz_mu(b: Vector3) -> bool:
	return b[b.min_axis_index()] < 0.008


## Kıvrık yaprak: kutusu kalın, ama hacmi ince (yüzey alanının yarısı × kalınlık)
static func _egri_yaprak(me: Mesh) -> bool:
	var f := me.get_faces()
	if f.is_empty() or f.size() > 6000:
		return false
	var v := 0.0
	var a := 0.0
	for i in range(0, f.size(), 3):
		v += f[i].dot(f[i + 1].cross(f[i + 2])) / 6.0
		a += (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length() * 0.5
	return a > 0.0 and absf(v) / (a * 0.5) < 0.006


func _ag(me: Mesh) -> void:
	for i in me.get_surface_count():
		var m := me.surface_get_material(i)
		if m:
			_malz(m)


func _malz(m: Material) -> void:
	if _turda:
		if _bakilan.has(m):
			return
		_bakilan[m] = true
	var d := 0
	while m != null and d < 4:
		if m is BaseMaterial3D:
			_taban(m)
		elif m is ShaderMaterial:
			_ozel(m)
		if m.has_meta("kisi_ao") and not _ao_ok.has(m.get_instance_id()):
			_ao_bagla(m)
		m = m.next_pass
		d += 1


static func _param(m: Material, ad: String, v: Variant) -> void:
	RenderingServer.material_set_param(m.get_rid(), ad, (v as Texture2D).get_rid() if v is Texture2D else v)


func _ao_bagla(m: Material) -> void:
	var d := Ao.doku(m)
	if d == null:
		m.set_meta("kisi_ao_bekler", true)
		return                          # daha pişiyor: tarama yine gelir
	_ao_ok[m.get_instance_id()] = true
	_param(m, "is_ao", d)
	if m.has_meta("kisi_ao_bekler"):    # sahnede görünürken pişti: birden değil yumuşakça koyulsun
		m.remove_meta("kisi_ao_bekler")
		_param(m, "is_ao_g", 0.0)
		_ao_ac.append([weakref(m), 0.0])
	else:
		_param(m, "is_ao_g", 1.0)


# ------------------------------------------------------------------ BaseMaterial3D

## Malzemenin gölgelendiriciyi belirleyen ayarları ("" → çevrilmez, motorda kalır)
static func anahtar(m: BaseMaterial3D) -> String:
	if m.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED \
			or m.refraction_enabled or m.heightmap_enabled or m.subsurf_scatter_enabled \
			or (m.detail_enabled and (m.detail_mask != null or m.detail_normal != null or not m.uv2_triplanar or not m.uv2_world_triplanar)) \
			or m.fixed_size or m.use_point_size or m.proximity_fade_enabled or m.shadow_to_opacity or m.anisotropy_enabled \
			or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH or (m.uv2_triplanar and not m.detail_enabled) \
			or m.albedo_texture_msdf or m.blend_mode == BaseMaterial3D.BLEND_MODE_SUB or m.blend_mode == BaseMaterial3D.BLEND_MODE_MUL:
		return ""
	var fade := m.distance_fade_mode
	if fade != BaseMaterial3D.DISTANCE_FADE_DISABLED and fade != BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA:
		return ""
	var emis := 0
	if m.emission_enabled:
		emis = 1 + int(m.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY) * 2 + int(m.emission_on_uv2) * 4 + int(m.emission_texture != null) * 8
	var tri := 0
	if m.uv1_triplanar:
		tri = 2 if m.uv1_world_triplanar else 1
	return "%d%d%d%d_%d%d%d%d%d_%d%d_%d%d%d%d%d_%d%d_%d%d%d_%d" % [m.transparency, m.blend_mode, m.cull_mode, m.depth_draw_mode,
		int(m.no_depth_test), int(m.vertex_color_use_as_albedo), int(m.disable_receive_shadows), int(m.disable_fog), int(m.disable_ambient_light),
		emis, tri, m.texture_filter, int(m.texture_repeat), int(m.albedo_texture != null), int(m.metallic_texture != null) * (1 + m.metallic_texture_channel), int(m.roughness_texture != null) * (1 + m.roughness_texture_channel),
		int(m.normal_enabled and m.normal_texture != null), int(m.ao_enabled and m.ao_texture != null) * (1 + m.ao_texture_channel + 5 * int(m.ao_on_uv2)),
		int(m.grow), fade, int(m.has_meta("kisi_isik")) + int(m.backlight_enabled) * 2 + int(m.has_meta("is_yaprak")) * 4,
		(1 + m.detail_blend_mode) if m.detail_enabled and m.detail_albedo != null else 0] + ("k" if KALDIRIM.var_mi(m) else ("s" if KALDIRIM.siva_mi(m) else ""))


func _taban(m: BaseMaterial3D) -> void:
	var id := m.get_instance_id()
	var k := anahtar(m)
	if _bitti.has(id) and _bitti[id] is String and _bitti[id] == k:
		return
	_bitti[id] = k
	if k == "":
		sayac["atlanan"] += 1
		return
	var sh: Shader = _kod.get(k)
	if sh == null:
		sh = Shader.new()
		sh.code = kod(m)
		_kod[k] = sh
		sayac["golgelendirici"] += 1
	RenderingServer.material_set_shader(m.get_rid(), sh.get_rid())
	if KALDIRIM.var_mi(m) or KALDIRIM.siva_mi(m):
		RenderingServer.material_set_param(m.get_rid(), "is_gur", (load(KALDIRIM.GURULTU) as Texture2D).get_rid())
	if m.has_meta("kisi_isik"):
		RenderingServer.material_set_param(m.get_rid(), "is_kisi", m.get_meta("kisi_isik"))
	sayac["malzeme"] += 1


const SUZGEC := ["filter_nearest", "filter_linear", "filter_nearest_mipmap", "filter_linear_mipmap", "filter_nearest_mipmap_anisotropic", "filter_linear_mipmap_anisotropic"]
const KANAL := ["vec4(1.0, 0.0, 0.0, 0.0)", "vec4(0.0, 1.0, 0.0, 0.0)", "vec4(0.0, 0.0, 1.0, 0.0)", "vec4(0.0, 0.0, 0.0, 1.0)", "vec4(0.3333333, 0.3333333, 0.3333333, 0.0)"]

const KALDIRIM := preload("res://scripts/level/kaldirim.gd")

## BaseMaterial3D'nin aynı adlı parametrelerle yazılmış eşi + ortak ışık
static func kod(m: BaseMaterial3D) -> String:
	var rm: PackedStringArray = [["blend_mix", "blend_add", "blend_sub", "blend_mul", "blend_premul_alpha"][m.blend_mode],
		["depth_draw_opaque", "depth_draw_always", "depth_draw_never"][m.depth_draw_mode], ["cull_back", "cull_front", "cull_disabled"][m.cull_mode]]
	if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
		rm.append("depth_prepass_alpha")
	if m.no_depth_test:
		rm.append("depth_test_disabled")
	if m.disable_receive_shadows and not (m.has_meta("kisi_isik") and KISI_GOLGE):
		rm.append("shadows_disabled")
	if m.disable_fog:
		rm.append("fog_disabled")
	var su: String = SUZGEC[m.texture_filter] + (", repeat_enable" if m.texture_repeat else ", repeat_disable")
	var tri := m.uv1_triplanar
	var dunya := m.uv1_world_triplanar
	var s := "shader_type spatial;\nrender_mode %s;\n%s" % [", ".join(rm), EK]
	s += "uniform vec4 albedo : source_color;\nuniform float roughness;\nuniform float metallic;\nuniform float specular;\nuniform vec3 uv1_scale;\nuniform vec3 uv1_offset;\n"
	var ornekle := func(ad: String, uv2 := false) -> String:
		if uv2:
			return "texture(%s, UV2)" % ad
		return "is_tri(%s, is_w, is_p)" % ad if tri else "texture(%s, UV)" % ad
	if m.albedo_texture:
		s += "uniform sampler2D texture_albedo : source_color, %s;\n" % su
	if m.metallic_texture:
		s += "uniform sampler2D texture_metallic : hint_default_white, %s;\n" % su
	if m.roughness_texture:
		s += "uniform sampler2D texture_roughness : hint_default_white, %s;\n" % su
	if m.normal_enabled and m.normal_texture:
		s += "uniform sampler2D texture_normal : hint_roughness_normal, %s;\nuniform float normal_scale;\n" % su
	if m.ao_enabled and m.ao_texture:
		s += "uniform sampler2D texture_ambient_occlusion : hint_default_white, %s;\n" % su
	if m.emission_enabled:
		s += "uniform vec4 emission : source_color;\nuniform float emission_energy;\n"
		if m.emission_texture:
			s += "uniform sampler2D texture_emission : source_color, hint_default_black, %s;\n" % su
	if m.grow:
		s += "uniform float grow;\n"
	if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		s += "uniform float alpha_scissor_threshold;\n"
	if m.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
		s += "uniform float distance_fade_min;\nuniform float distance_fade_max;\n"
	if m.backlight_enabled:
		s += "uniform vec4 backlight : source_color;\n"
	if tri:
		s += "uniform float uv1_blend_sharpness;\nvarying vec3 is_p;\nvarying vec3 is_w;\n"
		s += KALDIRIM.TRI if KALDIRIM.var_mi(m) or KALDIRIM.siva_mi(m) else "vec4 is_tri(sampler2D d, vec3 w, vec3 p) { return texture(d, p.xy) * w.z + texture(d, p.xz) * w.y + texture(d, p.zy * vec2(-1.0, 1.0)) * w.x; }\n"
	# Ayrıntı katmanı (zemin.gd: döşemenin dünya ölçekli kir/ton dalgası): ikinci uv, dünya triplanarı
	var det := m.detail_enabled and m.detail_albedo != null
	if det:
		s += "uniform sampler2D texture_detail_albedo : source_color, %s;\nuniform vec3 uv2_scale;\nuniform vec3 uv2_offset;\nuniform float uv2_blend_sharpness;\nvarying vec3 is_p2;\nvarying vec3 is_w2;\n" % su
		if not tri:
			s += "vec4 is_tri(sampler2D d, vec3 w, vec3 p) { return texture(d, p.xy) * w.z + texture(d, p.xz) * w.y + texture(d, p.zy * vec2(-1.0, 1.0)) * w.x; }\n"
	var kald: bool = KALDIRIM.var_mi(m)      # taş kaldırım: ton, toprak, ot, saman (kaldirim.gd)
	if kald:
		s += KALDIRIM.ISLEV
	elif KALDIRIM.siva_mi(m):
		s += KALDIRIM.SIVA
	s += bildir(m.has_meta("kisi_isik"))
	s += "void vertex() {\n"
	if det:
		s += "	is_w2 = pow(abs(MODEL_NORMAL_MATRIX * NORMAL), vec3(uv2_blend_sharpness));\n	is_w2 /= dot(is_w2, vec3(1.0));\n"
		s += "	is_p2 = ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * uv2_scale + uv2_offset) * vec3(1.0, -1.0, 1.0);\n"
	if tri:
		s += "	vec3 is_n = %s;\n" % ("MODEL_NORMAL_MATRIX * NORMAL" if dunya else "NORMAL")
		if m.normal_enabled and m.normal_texture:
			s += "	TANGENT = vec3(0.0, 0.0, -1.0) * abs(is_n.x) + vec3(1.0, 0.0, 0.0) * abs(is_n.y) + vec3(1.0, 0.0, 0.0) * abs(is_n.z);\n"
			s += "	TANGENT = %snormalize(TANGENT);\n" % ("inverse(MODEL_NORMAL_MATRIX) * " if dunya else "")
			s += "	BINORMAL = vec3(0.0, 1.0, 0.0) * abs(is_n.x) + vec3(0.0, 0.0, -1.0) * abs(is_n.y) + vec3(0.0, 1.0, 0.0) * abs(is_n.z);\n"
			s += "	BINORMAL = %snormalize(BINORMAL);\n" % ("inverse(MODEL_NORMAL_MATRIX) * " if dunya else "")
		s += "	is_w = pow(abs(is_n), vec3(uv1_blend_sharpness));\n	is_w /= dot(is_w, vec3(1.0));\n"
		s += "	is_p = (%s * uv1_scale + uv1_offset) * vec3(1.0, -1.0, 1.0);\n" % ("(MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz" if dunya else "VERTEX")
	else:
		s += "	UV = UV * uv1_scale.xy + uv1_offset.xy;\n"
	if m.grow:
		s += "	VERTEX += NORMAL * grow;\n"
	if m.has_meta("kisi_isik"):
		s += KOSE
	s += "}\nvoid fragment() {\n	vec4 at = %s;\n" % (ornekle.call("texture_albedo") if m.albedo_texture else "vec4(1.0)")
	if m.vertex_color_use_as_albedo:
		s += "	at *= COLOR;\n"
	s += "	ALBEDO = albedo.rgb * at.rgb;\n"
	if kald:
		s += "	float is_kpur = roughness;\n" + KALDIRIM.CAGRI
	elif KALDIRIM.siva_mi(m):
		s += KALDIRIM.SIVA_CAGRI
	if det:
		s += "	vec4 dt = is_tri(texture_detail_albedo, is_w2, is_p2);\n	ALBEDO = mix(ALBEDO, %s, dt.a);\n" % ["dt.rgb", "ALBEDO + dt.rgb", "ALBEDO - dt.rgb", "ALBEDO * dt.rgb", "dt.rgb"][m.detail_blend_mode]
	s += "	METALLIC = metallic%s;\n" % (" * dot(%s, %s)" % [ornekle.call("texture_metallic"), KANAL[m.metallic_texture_channel]] if m.metallic_texture else "")
	s += "	ROUGHNESS = roughness%s;\n" % (" * dot(%s, %s)" % [ornekle.call("texture_roughness"), KANAL[m.roughness_texture_channel]] if m.roughness_texture else "")
	if kald:
		s += "	ROUGHNESS = is_kpur;\n"
	s += "	SPECULAR = specular;\n"
	if m.normal_enabled and m.normal_texture:
		s += "	NORMAL_MAP = %s.rgb;\n	NORMAL_MAP_DEPTH = normal_scale;\n" % ornekle.call("texture_normal")
	if m.ao_enabled and m.ao_texture:
		s += "	AO = dot(%s, %s);\n" % [ornekle.call("texture_ambient_occlusion", m.ao_on_uv2), KANAL[m.ao_texture_channel]]
	if m.emission_enabled:
		var et: String = "%s.rgb" % ornekle.call("texture_emission", m.emission_on_uv2) if m.emission_texture else ("vec3(0.0)" if m.emission_operator == BaseMaterial3D.EMISSION_OP_ADD else "vec3(0.0)")
		s += "	EMISSION = (emission.rgb %s %s) * emission_energy%s;\n" % ["+" if m.emission_operator == BaseMaterial3D.EMISSION_OP_ADD else "*", et, GECE_K if m.has_meta("kisi_isik") else ""]
	if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		s += "	ALPHA *= albedo.a * at.a;\n"
	if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		s += "	ALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;\n"
	if m.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
		s += "	ALPHA *= clamp(smoothstep(distance_fade_min, distance_fade_max, length(VERTEX)), 0.0, 1.0);\n"
	s += son(m.has_meta("kisi_isik"), m.ao_enabled and m.ao_texture != null, m.emission_enabled, m.disable_fog)
	s += "}\n" + isik_kodu(m.has_meta("kisi_isik"), "backlight.rgb" if m.backlight_enabled else ("vec3(0.6, 0.55, 0.47)" if m.has_meta("is_yaprak") else ""))
	return s


# ------------------------------------------------------------------ ortak kod parçaları

static func bildir(kisi: bool) -> String:
	return "varying vec3 is_l;\nvarying vec4 isg_m;\n" + (KISI_BILDIR if kisi else "varying float isg_yp;\n")


## Gece dolgusu (GDeri GECE_DOLGU, dokunun kendi ışıması) düz çizgi film ışığına göre seçilmişti; ortam kişiyi artık kendisi
## aydınlatıyor: dolgu yarıya iner (gece okunur kalır ama kendi kendine parlamaz)
const GECE_K := " * 0.5"
const KISI_BILDIR := """uniform float is_kisi = 0.62;
global uniform sampler2D is_zemin : filter_nearest, repeat_disable;   // temas_golge.gd: bastığı yerin sektirdiği renk (parlaklığı 1), w: gücü; 0: ortak zemin
varying vec4 is_zem;
uniform sampler2D is_ao : filter_nearest, repeat_disable;
uniform float is_ao_g = 0.0;
varying float isg_ten;
varying vec2 isg_ao;             // x: kendi gölgesi, y: ten izni (baş, el, ayak köşesi)
"""
## Kişinin köşe satırları: kendi gölgesi (köşe numarasıyla okunan örtme, kisi_ao.gd) ve yere yakınlık (kendi gölgesinin düştüğü
## yer az ışık sektirir: paçalar ve etek ucu dibe doğru hafif koyulur, kişi yere oturur)
const KOSE := """	{
		is_zem = textureSize(is_zemin, 0).x == 32 ? texelFetch(is_zemin, ivec2(mod(floor(MODEL_MATRIX[3].xz / 1.5), 32.0)), 0) : vec4(0.0);
		isg_ao = vec2(1.0, 0.85);
		if (textureSize(is_ao, 0).x == 256) {
			isg_ao = mix(vec2(1.0), texelFetch(is_ao, ivec2(VERTEX_ID % 256, VERTEX_ID / 256), 0).rg, is_ao_g);
			isg_ao.x *= mix(0.72, 1.0, smoothstep(0.0, 0.55, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y));
		}
		// KUMAŞ 43: giysinin altındaki bacak (köşe alfası 240, ayak 241, hiç görünmeyen yüz 242; astar 243, yalnız kameraya sırtı dönükken; 244 küçük pay, 245 uzun cüppenin ayağı: yerdeyken pay yok, kalktıkça 0,35 m'ye çıkar, 246 aynı ayağın dinlenmede örtülü yüzü; 247-254 kısa eteklinin bacağı: durma yüksekliğini (alfa - 247) x 10 cm aştıkça 0,35 m'ye çıkar, arkaya kalkan baldır eteğin arkasında kalır; g_deri_kumas.gd) derinlikte bakıştan biraz geride sınanır:
		// kumaşı birkaç santim geçse de önde kumaş çizilir. Ekrandaki yeri değişmez; pay bakış doğrultusunda zemine kalan yolun 0,7'sini aşmaz, yere 3 cm'den yakın köşede yoktur (zemin tabanı örtmesin)
		vec4 is_v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		POSITION = PROJECTION_MATRIX * is_v;
		float is_a = floor(COLOR.a * 255.0 + 0.5);
		// 252-254 ağız etiketleridir (diş, ağız içi cebi, dudak rulosu): bacak sayılınca dişler 35 cm geriye düşüyor, açık ağızda kapkara delik kalıyordu. Bacağın 252-254 sınıfı 237-239 ile yazılır (g_deri_kumas.gd isaret)
		is_a = is_a >= 237.0 && is_a < 240.0 ? is_a + 15.0 : (is_a > 251.5 ? 0.0 : is_a);
		if (is_a >= 240.0 && is_a <= 254.0 && PROJECTION_MATRIX[3][3] < 0.5) {
			float is_d = length(MODEL_MATRIX[2].xyz) / max(length(MODEL_MATRIX[0].xyz), 0.0001) - 1.0;      // zeminin köke göre yüksekliği (g_deri_kumas.gd _yer_yaz)
			float is_h = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y - (abs(is_d) < 0.0026 ? is_d * 500.0 : 0.0);
			vec3 is_b = normalize(is_v.xyz);
			float is_g = is_a == 240.0 || is_a >= 247.0 ? 0.10 : (is_a == 241.0 ? 0.025 : (is_a == 242.0 ? 0.12 : (is_a == 246.0 ? 0.34 : (is_a == 244.0 ? 0.02 : 0.10 * smoothstep(0.0, 0.3, dot(normalize(mat3(MODELVIEW_MATRIX) * NORMAL), is_b))))));
			is_h = max(is_h, 0.0);
			is_g = max(is_a == 245.0 ? 0.025 : is_g, is_a >= 247.0 ? clamp(1.6 * is_h - 0.16 * (is_a - 246.0), 0.0, 0.35) : (is_a >= 245.0 ? clamp(2.5 * (is_h - 0.12), 0.0, 0.35) : 0.0));
			is_g = min(is_g, max(is_h - 0.03, 0.0) * 0.7 / max(-(INV_VIEW_MATRIX * vec4(is_b, 0.0)).y, 0.15));
			vec4 is_u = PROJECTION_MATRIX * vec4(is_v.xyz + is_b * is_g, 1.0);
			POSITION.z = is_u.z / is_u.w * POSITION.w;
		}
#ifdef IS_AGIZ_GERI
		// Açık ağızda üst dişlerin dışındaki ağız parçaları (g_deri_yuz.gd agiz_geri) dişlerin gerisinde sınanır: köşeye doğru kıvrılan diş yayını örtüyor, ortada iki diş kalıyordu
		float is_p = IS_AGIZ_GERI(floor(COLOR.a * 255.0 + 0.5), (INV_VIEW_MATRIX * vec4(is_v.xyz, 1.0)).xyz);
		if (is_p > 0.0 && PROJECTION_MATRIX[3][3] < 0.5) {
			vec4 is_u = PROJECTION_MATRIX * vec4(is_v.xyz + normalize(is_v.xyz) * is_p, 1.0);
			POSITION.z = is_u.z / is_u.w * POSITION.w;
		}
#endif
	}
"""


## El köşelerinin karartması (GDeri EL_TON 0,78/0,72/0,68) yanan çizgi film ışığına göreydi ("güneşte eldiven gibi beyaz"); ışık
## artık yakmıyor, aynı pay eli yüzden koyu ve kızıl gösteriyordu: tende çoğu geri alınır
const EL := "		vec3 is_ck = min(ALBEDO / clamp(COLOR.rgb, vec3(0.6), vec3(1.0)), vec3(1.0));\n		isg_ten = is_tenmi(is_ck, isg_ao.y > 0.95) * min(isg_ao.y * 1.2, 1.0);\n		ALBEDO = mix(ALBEDO, is_ck, 0.75 * isg_ten);\n#ifdef IS_AGIZ_DUDAK\n		is_ck = mix(is_ck, agiz_srt_al, IS_AGIZ_DUDAK);\n		isg_ten = mix(isg_ten, 1.0, IS_AGIZ_DUDAK);\n		ALBEDO = mix(ALBEDO, agiz_srt_al, IS_AGIZ_DUDAK);\n#endif\n"

## fragment() sonu: ortam (IRRADIANCE), gök yansıması, geçiş işareti (RADIANCE) ve light()'a gidecek taban rengi
## su: düzgün yüzey (pürüz < 0,35): göğün kendi yansıması motordan gelir (dalga ışıltısı), yalnız geçiş işareti eklenir
static func son(kisi: bool, ao: bool, isima: bool, sissiz: bool, su := false) -> String:
	var s := "	{\n%s		ALBEDO = is_yuzey(%s, METALLIC, %s);\n		vec3 is_a = dog(ALBEDO);\n		float is_ny = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;\n		float is_me = METALLIC;\n" % [EL if kisi else "", "ALBEDO" if kisi or su else "is_toprak(ALBEDO)", "is_t0.w * 0.55" if kisi else ("0.0" if su else "is_t0.w")]
	if su:
		# Suyun gövde rengi düz çizgi film ışığına göre seçilmişti; doğru toplamada turkuaz boya gibi parlıyordu
		s = s.replace("		vec3 is_a =", "		ALBEDO = mix(vec3(dot(ALBEDO, vec3(0.2126, 0.7152, 0.0722))), ALBEDO, 0.72) * 0.6;\n		vec3 is_a =")
	if kisi:
		# Ten mi kumaş mı: dokunun kendi renginden (sıcak, orta doygun, açık); yumuşak geçişli
		s += "		ROUGHNESS = mix(max(is_kisi, 0.86), 0.5, isg_ten);\n		SPECULAR = mix(0.18, 0.42, isg_ten);\n#ifdef IS_AGIZ_DUDAK\n		ROUGHNESS = mix(ROUGHNESS, 0.96, min(1.0, 2.0 * IS_AGIZ_DUDAK));      // dudak şeridinde gök/güneş parıltısı morumsu beyaz bant oluyordu\n#endif\n"
	if kisi:
		s += "		vec3 is_e = mix(is_zem.w > 0.0 ? is_zem.rgb * (is_zem.w * dot(is_alt.rgb, vec3(0.2126, 0.7152, 0.0722))) : is_alt.rgb, is_ust.rgb, 0.5 + 0.5 * is_ny);\n"
	else:
		s += "		float is_dy = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - CAMERA_POSITION_WORLD.y;\n		vec3 is_e = mix(is_alt.rgb, is_ust.rgb, is_dik(is_ny, is_dy)) * is_yuk(is_ny, is_dy);\n		isg_yp = is_yaprak(ALBEDO);\n		is_e = mix(is_e, vec3(dot(is_e, vec3(0.2126, 0.7152, 0.0722))) * vec3(1.35, 1.6, 0.95), isg_yp);\n"
	if kisi:
		# Kumaşın kadife kenarı: yalnız ortam ışığından, dokunun renginde (ışığı olmayan yerde parlamaz)
		s += "		is_e *= 1.0 + (1.0 - isg_ten) * 0.9 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);\n"
		# Ten: ışık deride dağılıp gölge yüzünü de doldurur; miğfer ve kavuk altındaki yüz çamur gibi kararmaz
		s += "		is_e *= is_ust.w * mix(vec3(1.0), is_tendolgu(is_ck), isg_ten);\n"
		# Kendi gölgesi: tende kıvrımın içi kızıllaşır (ışık deriden sızar), kumaşta nötr
		# Açık ağzın dudak şeridi ve içi: köşe gölgesi kapalı ağızda ölçülmüştür (≈ 0), açılınca geçmez (dudak kara halka kalıyordu)
		s += "		float is_kg = isg_ao.x;\n#ifdef IS_AGIZ_DUDAK\n		is_kg = mix(is_kg, 0.92, clamp(IS_AGIZ_DUDAK + 0.6 * IS_AGIZ_IC, 0.0, 1.0));\n#endif\n"
		s += "		is_e *= pow(vec3(is_kg), mix(vec3(1.0), vec3(0.4, 0.47, 0.5), isg_ten));\n"
	s += "		float is_ry = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y;\n"
	s += "		vec3 is_y = is_yansi(is_ry, ROUGHNESS);\n"
	if kisi:
		# Ağız içi göğü görmez: mavi ortam ışığı koyu kırmızı içi gri-mora çeviriyordu (yalnız IS_AGIZ_IC tanımlayan yüz gölgelendiricisi)
		s += "#ifdef IS_AGIZ_IC\n		is_e = mix(is_e, vec3(dot(is_e, vec3(0.2126, 0.7152, 0.0722))) * vec3(1.16, 0.97, 0.88), clamp(IS_AGIZ_IC + 0.85 * IS_AGIZ_DUDAK, 0.0, 1.0));\n		is_y *= 1.0 - IS_AGIZ_IC;\n#endif\n"
	s += "		is_e = mix(is_e, is_y, is_me);\n		IRRADIANCE = vec4(is_e, 1.0);\n"
	if su:
		s += "		RADIANCE = vec4(is_y + 0.004, 0.02);\n"
	else:
		s += "		RADIANCE = vec4(is_y * (1.0 - ROUGHNESS) * (1.0 - is_me) + 0.004, 1.0);\n"
	s += "		is_l = is_a * is_e%s%s;\n" % [" * AO" if ao else "", " + dog(EMISSION)" if isima else ""]
	if su:
		s += "		is_l += is_yansi(is_ry, 0.0) * (0.04 + 0.96 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0));\n"
	s += "		isg_m = vec4(is_me, ROUGHNESS, 0.16 * SPECULAR * SPECULAR, %s);\n" % ("0.0" if sissiz else "is_sispay(length(VERTEX))")
	s += "		METALLIC = 0.0;\n		SPECULAR = max(SPECULAR, 0.1);\n	}\n"
	return s


static func isik_kodu(kisi: bool, arka: String) -> String:
	var s := "void light() {\n	vec3 e = LIGHT_COLOR * (ATTENUATION / IS_PI);\n	if (LIGHT_IS_DIRECTIONAL) e *= is_gun.rgb; else e = is_lamba(e) * is_havuz(ATTENUATION);\n"
	if kisi:
		# Ten: ışık derinin içinden sızar: kırmızı kanal gölge sınırını daha çok aşar (kulak, burun, parmak kenarında kızıllık)
		s += "	vec3 sar = mix(vec3(0.16), vec3(0.38, 0.24, 0.19), isg_ten);\n"
		# Lamba ve meşale yakındadır: dar sarmal, güçlü pay; kişinin bir yanı ışığa döner, öbürü loş kalır (geniş sarmalda düz duruyordu)
		s += "	if (!LIGHT_IS_DIRECTIONAL) { sar *= 0.45; e *= 1.6 / (1.0 + 1.7 * dot(e, vec3(0.2126, 0.7152, 0.0722))); }\n"
		s += "	vec3 d = max((vec3(dot(NORMAL, LIGHT)) + sar) / ((1.0 + sar) * (1.0 + sar)), vec3(0.0));\n"
		s += "#ifdef IS_AGIZ_DUDAK\n	e *= mix(1.0, mix(isg_ao.x, 0.92, agiz_dud), LIGHT_IS_DIRECTIONAL ? 0.25 : 0.6);\n#else\n	e *= mix(1.0, isg_ao.x, LIGHT_IS_DIRECTIONAL ? 0.25 : 0.6);\n#endif\n"      # gölgesiz lamba kıvrımın içine de vuruyordu
	else:
		s += "	if (!LIGHT_IS_DIRECTIONAL) e = is_doy(e);\n"
		s += "	float d = max(mix(dot(NORMAL, LIGHT), dot(NORMAL, LIGHT) * 0.6 + 0.4, isg_yp), 0.0);\n"
	s += "	vec3 y = e * d;\n"
	if arka != "":
		s += "	y += e * max(-dot(NORMAL, LIGHT), 0.0) * %s;\n" % arka
	s += "	vec3 p = vec3(0.0);\n	if (isg_m.y < 0.93 && dot(NORMAL, LIGHT) > 0.0) p = e * is_ggx(NORMAL, VIEW, LIGHT, isg_m.y) * mix(vec3(isg_m.z), ALBEDO, isg_m.x) * SPECULAR_AMOUNT;\n"
	s += "	y *= 1.0 - isg_m.x;\n"
	if kisi:
		# Kenar ışığı: kumaşın havı ve tenin ince tüyü, arkadan ve yandan gelen güneşi/meşaleyi siluetin kenarında yakalar
		s += "	p += e * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), LIGHT_IS_DIRECTIONAL ? 3.0 : 1.7) * clamp(dot(NORMAL, LIGHT) * 0.7 + 0.3, 0.0, 1.0) * ((LIGHT_IS_DIRECTIONAL ? 0.03 : 0.01) + 0.5 * ALBEDO) * mix(1.0, 0.5, isg_ten) * (LIGHT_IS_DIRECTIONAL ? 1.0 : 6.5 * (1.0 - 0.75 * dot(dog(ALBEDO), vec3(0.2126, 0.7152, 0.0722)))) * (1.0 - isg_m.x);\n"
	s += "	if (SPECULAR_LIGHT.x > 0.0) {\n		DIFFUSE_LIGHT += y;\n		SPECULAR_LIGHT += p;\n	} else {\n"
	s += "		vec3 g = ALBEDO * y + p;\n		if (g.r + g.g + g.b > 1e-5) SPECULAR_LIGHT += is_ekle(is_l, g, isg_m.w);\n	}\n}\n"
	return s


# ------------------------------------------------------------------ kendi gölgelendiricisi olanlar

func _ozel(m: ShaderMaterial) -> void:
	var sh := m.shader
	if sh == null:
		return
	var id := m.get_instance_id()
	var sid := sh.get_instance_id()
	if _bitti.get(id, 0) is int and _bitti.get(id, 0) == sid:
		return
	if not _yamali.has(sid):
		var ka := sh.code.hash()              # aynı kodu taşıyan ayrı Shader'lar tek eşi paylaşır (13'te 101 derleme → 13)
		if not _es.has(ka):
			var y := yama(sh.code)
			var ye: Shader = null
			if y != "":
				# Yalnız ışık kipinde (diffuse_toon, specular_…) ayrılan kodların eşi birebir aynıdır: tek derleme (13'te 43 → yarısı)
				var kc := y.hash()
				if not _cikan.has(kc):
					ye = Shader.new()
					ye.code = y
					_cikan[kc] = ye
					sayac["yama"] += 1
				ye = _cikan[kc]
			_es[ka] = ye
		_yamali[sid] = _es[ka]
		if not sh.changed.is_connected(_kod_degisti.bind(sid)):
			sh.changed.connect(_kod_degisti.bind(sid), CONNECT_ONE_SHOT)
	_bitti[id] = sid
	var e: Shader = _yamali[sid]
	if e != null:
		RenderingServer.material_set_shader(m.get_rid(), e.get_rid())
		sayac["malzeme"] += 1


## Özgün kod sonradan değişti (cistern.gd gibi): eşi ve onu kullananlar yeniden kurulur
func _kod_degisti(sid: int) -> void:
	_yamali.erase(sid)
	for id in _bitti.keys():
		if _bitti[id] is int and _bitti[id] == sid:
			_bitti.erase(id)


## Verilen spatial gölgelendirici koduna ortak ışığı ekler. "" → dokunulmaz (ışıksız, kendi light()'ı var, zaten is_l'li…)
static func yama(c: String) -> String:
	if not c.contains("shader_type spatial") or RegEx.create_from_string("\\bis_l\\b").search(c) != null or c.contains("void light") or not c.contains("void fragment"):
		return ""
	var temiz := _yorumsuz(c)
	var rx := RegEx.create_from_string("render_mode([^;]*);")
	var r := rx.search(temiz)
	var modlar := r.get_string(1) if r else ""
	if modlar.contains("unshaded") or modlar.contains("ambient_light_disabled") or modlar.contains("blend_mul") or modlar.contains("blend_sub"):
		return ""
	var yeni: PackedStringArray = []
	for q in modlar.split(",", false):
		var t := q.strip_edges()
		if t == "shadows_disabled" and KISI_GOLGE and c.contains("//KISI_ISIK"):
			continue
		if t != "" and not t.begins_with("diffuse_") and not t.begins_with("specular_"):
			yeni.append(t)
	var bas := "shader_type spatial;\n" + ("render_mode %s;\n" % ", ".join(yeni) if not yeni.is_empty() else "") + EK
	var ayna := modlar.contains("specular_disabled")
	var kisi := c.contains("//KISI_ISIK")
	temiz = RegEx.create_from_string("shader_type\\s+spatial\\s*;").sub(temiz, "")
	if r:
		temiz = rx.sub(temiz, "")
	# fragment gövdesinin sonu
	var fi := temiz.find("void fragment")
	var a := temiz.find("{", fi)
	var i := _govde_sonu(temiz, a)
	if i < 0:
		return ""
	var govde := temiz.substr(a, i - a)
	if kisi:
		temiz = temiz.substr(0, a) + govde.replace("emission_energy", "(emission_energy%s)" % GECE_K) + temiz.substr(i)
		i = _govde_sonu(temiz, a)
		govde = temiz.substr(a, i - a)
		var vi := temiz.find("void vertex")
		if vi >= 0:
			var ve := _govde_sonu(temiz, temiz.find("{", vi))
			if ve < 0:
				return ""
			temiz = temiz.substr(0, ve) + KOSE + temiz.substr(ve)
			if vi < fi:                      # fragment ileri kaydı
				fi += KOSE.length()
				a += KOSE.length()
				i += KOSE.length()
	if RegEx.create_from_string("\\breturn\\b").search(govde):
		return ""                        # erken çıkış: sona eklenen satırlar atlanabilir
	var ek := ""
	var n0 := ""
	if ayna:
		ek += "	SPECULAR = 0.0;\n"
	if not govde.contains("ROUGHNESS"):
		ek += "	ROUGHNESS = 1.0;\n"
	var pr := RegEx.create_from_string("ROUGHNESS\\s*=\\s*([0-9.]+)\\s*;").search_all(govde)
	var su := not kisi and not pr.is_empty() and pr[-1].get_string(1).to_float() < 0.35
	if not kisi and not su and govde.contains("dFdx(") and RegEx.create_from_string("\\bNORMAL\\s*=").search(govde) != null:
		n0 = "	vec3 isg_n0 = normalize(NORMAL);\n"
		ek += KABARTMA
	var arka := ""
	var on := ""
	if govde.contains("BACKLIGHT"):
		on = "varying vec3 isg_b;\n"
		ek += "	isg_b = BACKLIGHT;\n	BACKLIGHT = vec3(0.0);\n"
		arka = "isg_b"
	var kose := "void vertex() {\n%s}\n" % KOSE if kisi and not temiz.contains("void vertex") else ""
	# Bildirimler başta: köşe satırları vertex()'te, o da fragment'ten önce olabilir
	return bas + bildir(kisi) + on + temiz.substr(0, fi) + kose + temiz.substr(fi, a + 1 - fi) + "\n" + n0 + temiz.substr(a + 1, i - a - 1) + ek \
		+ son(kisi, govde.contains("AO ") or govde.contains("AO="), govde.contains("EMISSION"), modlar.contains("fog_disabled"), su) \
		+ "}\n" + isik_kodu(kisi, arka) + temiz.substr(i + 1)


## Ekran türeviyle kurulan kabartma (sur_doku.gd) derzde piksel öbeğinden öbeğe 90° sapıyor: çizgi film ışığı bunu eziyordu,
## doğru ışıkta derzler siyah benekli çiziliyordu. Eğim yüzeyin kendi normalinden en çok ~27° sapar.
const KABARTMA := """	{
		float is_c = dot(NORMAL, isg_n0);
		vec3 is_s = NORMAL - isg_n0 * is_c;
		NORMAL = normalize(isg_n0 + is_s * min(1.0 / max(is_c, 0.05), 0.5 / max(length(is_s), 1e-4)));
	}
"""


## Süslü ayracın kapanışı (-1: yok)
static func _govde_sonu(s: String, i: int) -> int:
	var der := 0
	while i >= 0 and i < s.length():
		var ch := s.unicode_at(i)
		if ch == 123:
			der += 1
		elif ch == 125:
			der -= 1
			if der == 0:
				return i
		i += 1
	return -1


static func _yorumsuz(c: String) -> String:
	var s := RegEx.create_from_string("(?s)/\\*.*?\\*/").sub(c, "", true)
	return RegEx.create_from_string("(?<!:)//[^\\n]*").sub(s, "", true)        # "res://…" içindeki // yorum değil


# ------------------------------------------------------------------ ortam → küresel değerler

## Ortam birden değişti (suya dalış, sudan çıkış): küresel değerler 4 karede bir yenilendiği için arada sis düzeltmesi eski
## renkle yapılıyor, sudan her çıkışta kıyı birkaç kare kıpkırmızı parlıyordu. Değiştiren, hemen ardından bunu çağırır
static func hemen() -> void:
	if is_instance_valid(ornek) and ornek.is_inside_tree():
		ornek.call("_ortam_guncelle")
		ornek.set("_ort_dt", 0.0)


func _ortam_guncelle() -> void:
	var w := get_viewport().find_world_3d()
	if w == null:
		return
	var e: Environment = w.environment if w.environment else w.fallback_environment
	var kam := get_viewport().get_camera_3d()
	if kam and kam.environment:
		e = kam.environment
	var iz := "-"
	_ortam = e
	_gunduz_payi(e)
	_renk_ayari(e)
	if e:
		var sm := e.sky.sky_material as ProceduralSkyMaterial if e.sky else null
		iz = "%s" % [[e.glow_enabled, e.adjustment_enabled, e.tonemap_mode, e.tonemap_exposure, e.tonemap_white, e.background_mode, e.background_color, e.ambient_light_source,
			e.ambient_light_color, e.ambient_light_energy, e.ambient_light_sky_contribution, e.fog_enabled, e.fog_density, e.fog_light_color, e.fog_light_energy,
			[sm.sky_top_color, sm.sky_horizon_color, sm.ground_horizon_color, sm.ground_bottom_color, sm.sky_energy_multiplier, sm.sky_curve, sm.ground_curve] if sm else 0]]
	var g := _gunes(w)
	_golge_payi()
	_menzil(e != null and ornek_tur(e) == "ic", w)
	# Güneşin yönü ve gücü kaba adımlarla: şafak gibi yavaş geçişlerde küresel değer her kare yazılmaz
	iz += "|%.2f" % _gk
	iz += "|%d %d %s" % [roundi(g[0] * 20.0), roundi(g[1] * 20.0), (g[2] as Color).to_html(false)] if not g.is_empty() else "|0"
	if iz == _env_iz:
		return
	_env_iz = iz
	for a: Array in kuresel(e, ornek_tur(e), g, _gk):
		RenderingServer.global_shader_parameter_set(a[0], a[1])


## Gündüzün doygunluk ve karşıtlık ayarı (Look: 1,12 / 1,08): sRGB'de toplanıp solan, düzleşen eski ışığı diriltmek içindi. Doğru
## toplamada renk ve karşıtlık ışıktan geliyor; üstüne bir kez daha bindirince taş tuğlaya, toprak pasa dönüyor.
const DOYGUN := 1.12
const KARSIT := 1.0
## Gündüz pusu: eski toplamada yanan renkleri uzaklaştırıyordu; doğru toplamada orta planı griye boyuyor
const PUS := 0.62

func _gunduz_payi(e: Environment) -> void:
	var tur := ornek_tur(e)
	if tur == "ic":
		_gk_env = null
		return
	var sm := e.sky.sky_material as ProceduralSkyMaterial if e.sky else null
	var p := sm.sky_top_color.get_luminance() if sm else 1.0
	var hedef := 1.0 if tur == "gunduz" else 0.0
	_gk_ani = e != _gk_env or absf(p - _gk_gok) > 0.05
	_gk = hedef if _gk_ani else move_toward(_gk, hedef, _ort_dt / GECIS_SN)
	if e != _gk_env:
		_pus_ez = 0
		_pus_son = -1.0
	_gk_env = e
	_gk_gok = p


## Ortama son yazdığımız değer mi (32 bitlik saklama payıyla; is_equal_approx'un 1e-5'i yavaş ağarmada sisin adımını yutuyor)
static func _ayni(a: float, b: float) -> bool:
	return absf(a - b) <= absf(a) * 2e-6


## is_pus: [ham sis, yazılan sis, çarpan]. İki elemanlıysa sisi hesaplanmış veren başka bir koddur (gün akışı, uçuş pusu):
## yazdığı değer durdukça dokunulmaz. Ağarma tween'i sisi her karede ham yazar, çarpan ekrana hiç yansımaz; bitince çarpan
## 1'den başlayıp GECIS_SN'de iner (eskiden tek karede %38 açılıyordu).
func _renk_ayari(e: Environment, geri := false) -> void:
	if e == null:
		return
	var tur := ornek_tur(e)
	var pu: Array = e.get_meta("is_pus", [])
	var yazili := not pu.is_empty() and _ayni(e.fog_density, pu[1])
	if geri:
		if not pu.is_empty():
			e.fog_density = pu[0]
			e.remove_meta("is_pus")
	elif e.fog_enabled and tur != "ic" and not (yazili and pu.size() < 3):
		var ham: float = pu[0] if yazili else e.fog_density
		var hedef := PUS if tur == "gunduz" and ham < 0.03 else 1.0      # üstü: sahnenin kendi dumanı
		_pus_ez = 0 if yazili or _ayni(ham, _pus_son) else _pus_ez + 1
		_pus_son = ham
		var c := hedef
		if yazili and not _gk_ani:
			c = move_toward(float(pu[2]), hedef, _ort_dt * (1.0 - PUS) / GECIS_SN)
		elif not yazili and _pus_ez >= 2:
			c = 1.0
		if c >= 1.0 and hedef >= 1.0:
			if yazili:
				e.fog_density = ham
			if not pu.is_empty():
				e.remove_meta("is_pus")
		elif not yazili or c != float(pu[2]):
			e.fog_density = ham * c
			e.set_meta("is_pus", [ham, e.fog_density, c])
	if not e.adjustment_enabled:
		return
	# Doygunluk ve karşıtlık: gündüz payı kadar kısılır, geceye dönünce eski hâline gelir
	var a: Array = e.get_meta("is_ayar", [])
	var ay := not a.is_empty() and _ayni(e.adjustment_saturation, a[2]) and _ayni(e.adjustment_contrast, a[3])
	var k := _gk if tur != "ic" and not geri else 0.0
	var d0: float = a[0] if ay else e.adjustment_saturation
	var k0: float = a[1] if ay else e.adjustment_contrast
	var d1 := lerpf(d0, minf(DOYGUN, d0), k)
	var k1 := lerpf(k0, minf(KARSIT, k0), k)
	if is_equal_approx(d1, d0) and is_equal_approx(k1, k0):
		if ay:
			e.adjustment_saturation = d0
			e.adjustment_contrast = k0
		if not a.is_empty():
			e.remove_meta("is_ayar")
	elif not ay or not is_equal_approx(e.adjustment_saturation, d1) or not is_equal_approx(e.adjustment_contrast, k1):
		e.adjustment_saturation = d1
		e.adjustment_contrast = k1
		e.set_meta("is_ayar", [d0, k0, e.adjustment_saturation, e.adjustment_contrast])


## Gölge payı: doğru toplamada gölge haritasının kendi üstüne düşen ince taraması (düz zeminde kumaş dokusu gibi) görünür oldu;
## pay bütün güneş/ay ışıklarında ortak büyütülür (Look.apply_sun kalite değişince eskisini yazarsa yeniden)
const PAY := 0.09
const PAY_N := 2.0

func _golge_payi(geri := false) -> void:
	for n in _gunesler:
		if is_instance_valid(n) and (n as DirectionalLight3D).shadow_enabled:
			var l := n as DirectionalLight3D
			if geri:
				if l.has_meta("is_pay"):
					l.shadow_bias = l.get_meta("is_pay")[0]
					l.shadow_normal_bias = l.get_meta("is_pay")[1]
			elif l.shadow_bias < PAY or l.shadow_normal_bias < PAY_N:
				l.set_meta("is_pay", [l.shadow_bias, l.shadow_normal_bias])
				l.shadow_bias = maxf(l.shadow_bias, PAY)
				l.shadow_normal_bias = maxf(l.shadow_normal_bias, PAY_N)


## İç mekân lambasının menzili: 5-6 m'de kesilen lamba odanın yarısına hiç değmiyor, orası yalnız düz ortamla (yönsüz, kaynaksız)
## aydınlanıyordu (10a: Nihat en yakın lambaya 6,5 m). Menzil uzar, sönümü ters uzaklıkla kendiliğinden azalır.
const MENZIL := 1.7
const MENZIL_EN := 12.0

func _menzil(ic: bool, w: World3D = null) -> void:
	for n in lambalar:
		if not is_instance_valid(n) or not n is OmniLight3D:
			continue
		var l := n as OmniLight3D
		if ic and not l.has_meta("is_menzil") and l.light_color.s < 0.8:      # doygun kırmızı: ikaz lambası (3), komşu odaya taşmasın
			if l.is_inside_tree() and l.get_world_3d() == w and l.omni_range >= 4.0 and l.omni_range < MENZIL_EN:
				l.set_meta("is_menzil", l.omni_range)
				l.omni_range = minf(l.omni_range * MENZIL, MENZIL_EN)
		elif not ic and l.has_meta("is_menzil"):
			l.omni_range = l.get_meta("is_menzil")
			l.remove_meta("is_menzil")


## Yanında lambası olmayan alev çevresine hiç ışık vermiyordu (26: sur dibindeki meşale). Oyuncuya en yakın böyle alev TEK paylaşılan
## gölgesiz ışıkla çevresini ısıtır; alev değişince ışık söner, yeni yerinde açılır. Çizim çağrısı eklemez.
const ALEV_UZAK := 9.0
var _alevler := {}               # Flame.add düğümleri (kimlik → düğüm)
var _alev: Node3D = null         # ışığın durduğu alev
var _alev_l: OmniLight3D = null
var _alev_t := 0.0
var _alev_g := 0.0
var _alev_s := 0.0
var _alev_h: Node3D = null

func _alev_isigi(dt: float) -> void:
	if _kam == null or (_alevler.is_empty() and _alev_g <= 0.0):
		return
	_alev_t -= dt
	if _alev_t <= 0.0:
		_alev_t = 0.3
		_alev_h = null
		var en := ALEV_UZAK
		var w := _kam.get_world_3d()
		for id in _alevler.keys():
			var f = _alevler[id]
			if not is_instance_valid(f):
				_alevler.erase(id)
				continue
			if not f.is_inside_tree() or not f.is_visible_in_tree():        # ağaçtan çıkarılmış alev (13, 26): yeri (0,0,0) görünür
				continue
			var d: float = _kam_p.distance_to(f.global_position)
			if d < en and f.get_world_3d() == w and not _lambali(f.global_position):
				en = d
				_alev_h = f
	if _alev_h != null and (not is_instance_valid(_alev_h) or not _alev_h.is_inside_tree()):
		_alev_h = null
	if _alev != null and (not is_instance_valid(_alev) or not _alev.is_inside_tree()):
		_alev = null
	if _alev_l == null:
		if _alev_h == null:
			return
		_alev_l = OmniLight3D.new()
		_alev_l.name = "AlevIsigi"
		_alev_l.light_color = Color("ff9a48")
		_alev_l.omni_range = 5.0
		_alev_l.omni_attenuation = 1.0
		_alev_l.shadow_enabled = false
		_alev_l.light_energy = 0.0
		add_child(_alev_l)
	if _alev != _alev_h or _alev == null:      # alev silindiyse ışığı da söner (eski yerinde yanık kalıyordu)
		_alev_g = maxf(_alev_g - dt * 3.0, 0.0)
		if _alev_g <= 0.0:
			_alev = _alev_h
	elif _alev != null:
		_alev_g = minf(_alev_g + dt * 2.0, 1.0)
	_alev_l.visible = _alev_g > 0.01
	if _alev_l.visible:
		_alev_s += dt
		if _alev != null:
			_alev_l.global_position = _alev.global_position + Vector3(0, 0.25, 0)
		_alev_l.light_energy = _alev_g * (1.15 + 0.12 * sin(_alev_s * 9.0) + 0.07 * sin(_alev_s * 17.3))


func _lambali(p: Vector3) -> bool:
	for l in lambalar:
		if is_instance_valid(l) and l != _alev_l and l.is_inside_tree() and l.global_position.distance_squared_to(p) < 4.0:
			return true
	return false


## Sahnenin güneşi/ayı: [enerji, yüksekliğin sinüsü, renk]; yoksa []
func _gunes(w: World3D) -> Array:
	var en := []
	var i := _gunesler.size() - 1
	while i >= 0:
		var n = _gunesler[i]
		if not is_instance_valid(n):
			_gunesler.remove_at(i)
		elif (n as Node3D).is_inside_tree() and (n as Node3D).is_visible_in_tree() and (n as Node3D).get_world_3d() == w and (n as DirectionalLight3D).sky_mode != DirectionalLight3D.SKY_MODE_SKY_ONLY \
				and (en.is_empty() or n.light_energy > en[0]):
			en = [n.light_energy, maxf((n as Node3D).global_basis.z.normalized().y, 0.0), n.light_color]
		i -= 1
	return en


static func ornek_tur(e: Environment) -> String:
	if e == null or e.background_mode != Environment.BG_SKY:
		return "ic"
	var sm := e.sky.sky_material as ProceduralSkyMaterial if e.sky else null
	return "gece" if sm and sm.sky_top_color.get_luminance() < 0.25 else "gunduz"


static func v3(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


## Yerin sektirdiği ışığın rengi (doğrusal; bilinmeyen zemin: kuru toprak/taş)
const YER := Vector3(0.36, 0.29, 0.21)

## Ortamın küresel değerleri: [[ad, değer], …]. Ortalama parlaklık sahnenin bugünkü ortamıyla aynı; yalnız üst (gök/tavan)
## ile alta (yerin sektirdiği) bölünür ve rengi ayrılır: düz ortamda gölgedeki yüzey maviye boyanmış levha gibi duruyordu.
## gk: gündüz payı (0–1): gece ile gündüz arasındayken denge ikisinin arasıdır; -1: yalnız türe bakar
static func kuresel(e: Environment, tur: String, gunes: Array = [], gk := -1.0) -> Array:
	var d: Dictionary = denge[tur]
	var gz := 1.0 if tur == "gunduz" else 0.0
	if gk >= 0.0 and tur != "ic" and not is_equal_approx(gk, gz):
		gz = gk
		d = {}
		for ad: String in denge["gece"]:
			d[ad] = lerpf(denge["gece"][ad], denge["gunduz"][ad], gk)
	var ust := Vector3.ZERO
	var alt := Vector3.ZERO
	var sis := Vector4(0, 0, 0, 0)
	if e:
		var kay := e.ambient_light_source
		if kay == Environment.AMBIENT_SOURCE_BG:
			kay = Environment.AMBIENT_SOURCE_SKY if e.background_mode == Environment.BG_SKY else Environment.AMBIENT_SOURCE_COLOR
		var renk := v3(e.ambient_light_color if e.ambient_light_source != Environment.AMBIENT_SOURCE_BG else e.background_color) * e.ambient_light_energy
		if kay == Environment.AMBIENT_SOURCE_SKY and e.sky and e.sky.sky_material is ProceduralSkyMaterial:
			var g := gok(e.sky.sky_material)
			var p := e.ambient_light_sky_contribution
			ust = renk.lerp(g[0] * e.ambient_light_energy, p)
			alt = renk.lerp(g[1] * e.ambient_light_energy, p)
		elif kay == Environment.AMBIENT_SOURCE_COLOR:
			ust = renk
			alt = renk
		if e.fog_enabled:
			var f := v3(e.fog_light_color) * e.fog_light_energy
			sis = Vector4(f.x, f.y, f.z, e.fog_density)
	var ort := parlak(ust + alt) * 0.5
	var g0 := v3(gunes[2]) if not gunes.is_empty() else Vector3.ONE
	var gun := g0.lerp(Vector3.ONE * parlak(g0), d["gunes_ak"])
	# Gündüz güneşinin gücü bölümden bölüme 0,9–1,35 oynuyor (yanan toplamada fark edilmiyordu): ortak güce yaklaştırılır;
	# şafak ve gün batımı (0,7 altı) olduğu gibi
	var guc := 1.0
	if gz > 0.0 and not gunes.is_empty() and gunes[0] > 0.7:
		var pay := 0.7 * smoothstep(0.7, 0.95, gunes[0]) * gz
		guc = lerpf(gunes[0], GUNES_GUC, pay) / float(gunes[0])
		# Ortam da öyle (43o 0,081, 18b 0,057: güneş gölgenin 10 katıydı; açık havada 5-7 katıdır)
		# 17'nin ortamı 0,48: %70 yaklaştırmada gölge hâlâ düz ve kişi gölgede parlaktı; ortam güneşten daha sıkı çekilir
		ort = lerpf(ort, ORTAM_GUC, minf(pay * 1.25, 1.0))
	var carp := Vector3(gun.x / maxf(g0.x, 0.01), gun.y / maxf(g0.y, 0.01), gun.z / maxf(g0.z, 0.01)) * float(d["gunes"]) * guc
	if ort > 0.0:
		ust = (ust / parlak(ust)).lerp(Vector3.ONE, d["gok_ak"]) if parlak(ust) > 0.0 else Vector3.ONE
		var gr := gun if not gunes.is_empty() else ust
		var ya := YER * (gr / parlak(gr)).lerp(ust, 0.35)
		alt = (alt / parlak(alt)).lerp(ya / parlak(ya), d["yer"]) if parlak(alt) > 0.0 else ya / parlak(ya)
	ust *= ort * d["ortam"] * d["ust"]
	alt *= ort * d["ortam"] * d["alt"]
	var t0 := ton(e)
	t0.w = d["yuzey"]
	t0.y += d["havuz"] if t0.y > 0.5 else 0.0
	return [["is_t0", t0], ["is_ust", Vector4(ust.x, ust.y, ust.z, d["kisi"])], ["is_alt", Vector4(alt.x, alt.y, alt.z, d["lamba"])],
		["is_gun", Vector4(carp.x, carp.y, carp.z, d["lamba_ak"])], ["is_sis", sis]]


static func parlak(v: Vector3) -> float:
	return v.x * 0.2126 + v.y * 0.7152 + v.z * 0.0722


## x: poz, y: son (1: glow/ayar açık → ek geçiş yalnız sRGB), z: Filmic 1/F(beyaz)
static func ton(e: Environment) -> Vector4:
	if e == null:
		return Vector4(1.0, 1.0, 1.0, 0.0)
	var w := 2.0 * e.tonemap_white
	var bw := (w * (0.22 * w + 0.03) + 0.002) / (w * (0.22 * w + 0.3) + 0.06) - 0.0333333
	var son := e.glow_enabled or e.adjustment_enabled or e.tonemap_mode != Environment.TONE_MAPPER_FILMIC
	return Vector4(e.tonemap_exposure, 1.0 if son else 0.0, 1.0 / bw, 0.0)


## ProceduralSkyMaterial'ın kosinüs ağırlıklı üst ve alt yarım küre ortalaması (doğrusal)
static func gok(sm: ProceduralSkyMaterial) -> Array:
	var u := Vector3.ZERO
	var a := Vector3.ZERO
	var tw := 0.0
	for i in 32:
		var y := (i + 0.5) / 32.0                     # sin(yükseklik); kosinüs ağırlığı y, halka alanı dy
		var c := asin(y) / (PI * 0.5)
		var g := sm.sky_horizon_color.lerp(sm.sky_top_color, clampf(1.0 - pow(1.0 - c, 0.6 / sm.sky_curve), 0.0, 1.0)) * sm.sky_energy_multiplier
		var z := sm.ground_horizon_color.lerp(sm.ground_bottom_color, clampf(1.0 - pow(1.0 - c, 0.6 / sm.ground_curve), 0.0, 1.0)) * sm.ground_energy_multiplier
		u += v3(g) * y
		a += v3(z) * y
		tw += y
	return [u / tw, a / tw]


# ------------------------------------------------------------------ önce/sonra (yalnız kanıt kareleri: tests/_isik36)

## Çalışırken eski görünüşe dön / geri al (aynı an, aynı kamera). Motorun kendi gölgelendiricisine dönmek için bir özellik
## iki kare arayla değiştirilip geri konur.
func onceye_don() -> void:
	set_process(false)
	_golge_payi(true)
	_renk_ayari(_ortam, true)
	_menzil(false)
	if _temas != null:
		_temas.visible = false
	if _alev_l != null:
		_alev_l.visible = false
	var l: Array = []
	for id in _bitti:
		var m := instance_from_id(id) as Material
		if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
			RenderingServer.material_set_shader(m.get_rid(), (m as ShaderMaterial).shader.get_rid())
		elif m is BaseMaterial3D and _bitti[id] is String and _bitti[id] != "":
			l.append(m)
			m.set_meta("is_dm", m.disable_ambient_light)
			m.disable_ambient_light = not m.disable_ambient_light
	await get_tree().process_frame
	await get_tree().process_frame
	for m: BaseMaterial3D in l:
		m.disable_ambient_light = m.get_meta("is_dm")
		m.remove_meta("is_dm")
	await get_tree().process_frame
	_bitti.clear()
	_yamali.clear()
	_ao_ok.clear()


func geri_al() -> void:
	_eklendi_agac(get_tree().root)
	if _temas != null:
		_temas.visible = true
	set_process(true)

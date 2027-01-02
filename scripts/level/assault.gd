class_name Assault
extends Node3D
## Son hücum (29 Mayıs 1453): kara surlarının önünde gerçek bir savaş kalabalığı. LandWalls koordinatları
## (x sur boyunca, +z ovaya doğru; dış sur z 14–16, gedik x=0). Oyuncunun yürüdüğü dikdörtgene (keep)
## çarpışmasız kalabalık konmaz; kalabalık onun arkasında, yanlarında ve surla arasındaki hendek kuşağındadır.
##   · ordu: sancaklı, mızraklı yüzlerce asker bloğu (toplu çizim)
##   · dalgalar: sura koşan, hendeğe inen, gediğe dalan askerler (her kare hareket eder)
##   · merdivenler: dış sura dayalı merdivenlerde tırmanan askerler (bazıları düşer)
##   · bataryalar: arkada ateş eden toplar (alev, duman, gülle yayı, surda toz ve taş)
##   · savunanlar: surların üstünde miğferli askerler; ok yağmuru (görünen oklar yere saplanır)
## Kullanım: var a := Assault.new(); a.keep = Rect2(...); add_child(a); a.build()

var keep := Rect2(-32.0, 36.4, 64.0, 42.0)
var night := true
var wall_len := 150.0
var intensity := 1.0              # 0..1 (dalgalar ve top sıklığı)
var with_defenders := true        # false: surdaki savunanları bölüm kendisi koyar (Garrison)
## Yeni sette ek hücum merdivenleri (bölümün kadrajı için): [{"x", "uzat" (tepe korkuluğun bu kadar daha üstünde)}].
## Varsayılan boş: merdivenler aynı (TAŞIMA-4, Bölüm 0 açılışı)
var ek_merdiven: Array = []
var live_span := 0.0              # dış surda |x| < live_span boş (bölüm oraya canlı Garrison askerleri koyar)
var gun_spots: Array = [Vector3(-44, 0, 92), Vector3(-16, 0, 94), Vector3(16, 0, 94), Vector3(44, 0, 92)]
var rng := RandomNumberGenerator.new()
## Bölüm bağdaştırıcısı (SurSet; build'den önce verilir). null ya da eski set: bugünkü davranış birebir. Yeni sette ova
## içeriği (ordu, bataryalar, mancınık, kalkan siperleri, merdiven takımları, meşaleler) eski ova koordinatında `_ova`
## düğümünde kurulur ve SurSet.ova_ofs ile yeni ovaya iner; sura yakın işler (koşanlar, merdivenler, oklar, yangınlar)
## yerlerini bağdaştırıcıdan alır (hendek dolgudan geçilir).
var sur: SurSet = null
## TAŞIMA-8: yeni sette dekor merdivenlerinin konmayacağı x'ler (bölümün kendi merdivenleri; SurSet.hucum_merdivenleri
## kacin, ±2,1 m). build()'den önce verilir; varsayılan boş: aynı yerleşim.
var merdiven_kacin: Array = []
## İçeriden (Bizans yanından) bakılan bölüm: gediğe koşanlar sırtın ova yanında, ayrı yerlerde düşer ve yatık pozla yatar. Kapalıyken
## hepsi gediğin sırtında üst üste, koşu pozuyla devrilmiş kalıyordu (ayak tabanları oyuncuya dönük)
## 29 Mayıs'ın ilk dalgası: koşanlar ve merdivendekiler azap ve başıbozuk (yeniçeriler son dalgada gelir; build()'den önce verilir)
var ilk_dalga := false
var icten := false
var _ova: Node3D = self
const UcanIz := preload("res://scripts/level/ucan_iz.gd")
const VOLLEY_FLIGHT := 2.4        # okun havada kaldığı süre (yüksek yay, dik iniş)
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Zemin := preload("res://scripts/level/zemin.gd")
const WOOD := Color("6b4a2e")

var _t := 0.0
const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
var agi: Node3D                   # sura koşanlar (gerçek koşu hareketi, herkes kendi adımında); numarası _run'daki sıra
var _run: Array = []              # [from, to, speed, t]
var _climb: Array = []            # {node, base, top, t, speed, fall}
var _es: Array = []               # merdiven başına aynı kayıtlar, _climb sırasıyla (c["m"]: kaçıncı merdiven). HIZ A7: komşu
                                  # soruları bütün tırmananları değil yalnız aynı merdivendekileri gezer
static var _fxb0 := OS.has_environment("GDERI_FXB0")
var _guns: Array = []             # {node, muzzle, timer}
## Yaylımın okları bu yerlerden çıkar (Garrison.karsi_sur: SurCanli.okcu_yerleri); boşsa surun üstünde rastgele
var atanlar: Array = []
var _flying: Array = []           # [node, vel, life]
## Yere saplanan oklar (HIZ): ok saplanınca kendi düğümünden, aynı duruşla OK_GOZ m'lik gözün çoklu ağına geçer (ağ, malzeme,
## gölge aynı; ok başına bir çizim yerine göz başına bir). Göz küçüktür: ışıklar nesne başına seçilir. Yanan ok alevi
## sönene dek düğüm kalır (alev ışığını isik.gd düğümden tanır, alevin evresi örnek sırasına bağlıdır), sonra göze geçer.
const OK_OMUR := 18.0             # saplı okun yerde kaldığı süre (sn)
const OK_ALEV := 3.0              # yanan ok saplandıktan sonra bu kadar yanar
const OK_GOZ := 4.0
var _sap_t := 0.0
var _ok_rn := RandomNumberGenerator.new()      # yalnız okun duruşu ve öbekleri
var _stuck: Array = []            # saplanma sırasıyla {"an", "xf", "n" (yalnız yanarken: düğümü), "g" (gözü), "i" (gözdeki sırası)}
var _sap_yanan: Array = []        # bunlardan hâlâ yananlar, aynı sırayla
var _ok_goz := {}                 # Vector3i → {"n": MultiMeshInstance3D, "mm": MultiMesh, "ok": [kayıtlar]}
var _defender_nodes: Array[Node3D] = []
var _ladder_nodes: Array[Node3D] = []
var _army_pts: Array[Vector3] = []
var _torch_lights: Array[OmniLight3D] = []
var _gece_ordu: Array[Node3D] = []       # ordudaki meşaleler (sap, alev, hale, ışık): gece(bool) açar kapar
var _gece_kosan: Array[Node3D] = []      # koşanların elindekiler
var _bloklar: Array[Vector3] = []        # asker bloklarının ortaları (ova koordinatı)
var _serit: Array = []                   # blokların arasındaki geçitler {"x", "yari" (yarım en), "z" (en geri yer)}
var _sancak_yer: Array[Vector3] = []
var _kati_b: StaticBody3D                # ordunun ve donanımın görünmez katı gövdesi (tek düğüm, çok kutu)
var _ucan: Array[Node3D] = []            # havadaki gülle ve mancınık taşları
var _sakin := false                      # build_calm: koşan dalga yok
var fire_ratio := -1.0            # gece oklarının yanan payı (<0: gece 0,35, gündüz 0)
static var _sap_ag: ArrayMesh
static var _arrow_mesh: ArrayMesh
static var _soldier_meshes := {}
static var _defender_meshes := {}


## progressive: adımlar arasında bir kare beklenir (ana menünün arkası: tek karede ~5 sn sürüp pencereyi donduruyordu)
var progressive := false


func _yeni() -> bool:
	return sur != null and not sur.eski_mi


## Ova düğümünü kurar (yeni sette kaydırılmış; eskide kendisi)
func _ova_kur() -> void:
	if not _yeni() or _ova != self:
		return
	_ova = Node3D.new()
	_ova.name = "AssaultOva"
	_ova.position = sur.ova_ofs()
	add_child(_ova)
	gun_spots = sur.top_yuvalari(gun_spots)


## Ova düğümünün koordinatında zemin (eskide ground_y'nin aynısı)
func _oy(x: float, z: float) -> float:
	if _ova == self:
		return ground_y(x, z)
	return ground_y(x, z + _ova.position.z) - _ova.position.y


## Ova koordinatındaki nokta bölüm alanında (keep) mı
func _oblocked(x: float, z: float, margin := 1.5) -> bool:
	return _blocked(x, z + (_ova.position.z if _ova != self else 0.0), margin)


func build() -> void:
	rng.seed = 5291453
	_ova_kur()
	_army()
	await _yield()
	_wave_runners()
	await _yield()
	_ladders()
	await _yield()
	_batteries()
	await _yield()
	_equipment()
	if with_defenders:
		await _yield()
		_defenders()
	_smoke()
	if night:
		_torches()
		_dust_line()


func _yield() -> void:
	if progressive and is_inside_tree():
		await get_tree().process_frame


## Hücumdan önceki gün (Bölüm 32o): ordu, bataryalar, donanım, surda savunanlar ve duman; koşan dalga ve
## merdiven yok (oklar `volley` ile yine atılır)
func build_calm() -> void:
	rng.seed = 5281453
	_sakin = true
	_ova_kur()
	_army()
	_batteries()
	_equipment()
	if with_defenders:
		_defenders()
	_smoke()


## Yalnız sura koşanlar ve sur dibindeki takımları (ovası, topu, ordusu bölümün kendisinden olan gece akını): kaldir() bekler
func build_akin() -> void:
	rng.seed = 5291453
	_sakin = true
	_ova_kur()
	_yerlesim()
	_wave_runners()
	tut(true)


# ---------------------------------------------------------------- modeller

## Uzak asker (kaftan rengi pişirilmiş): şalvar ve çizme, kaftan eteği, gövde, kuşak, kollar, baş, bıyık, börk,
## sağ elde mızrak. Örnek rengi kullanılmaz (börk ve yüz de boyanıyordu).
static func soldier_mesh(coat := Color("b3262d")) -> ArrayMesh:
	var key := coat.to_html()
	if not _soldier_meshes.has(key):
		_soldier_meshes[key] = Scenery.merged([
			[Scenery._cyl(0.07, 0.55, 0.08, 5), Scenery._t(Vector3(-0.09, 0.28, 0)), Color("e8e0d0")],
			[Scenery._cyl(0.07, 0.55, 0.08, 5), Scenery._t(Vector3(0.09, 0.28, 0)), Color("e8e0d0")],
			[Scenery._boxm(Vector3(0.12, 0.08, 0.2)), Scenery._t(Vector3(-0.09, 0.04, 0.04)), Color("4a3020")],
			[Scenery._boxm(Vector3(0.12, 0.08, 0.2)), Scenery._t(Vector3(0.09, 0.04, 0.04)), Color("4a3020")],
			[Scenery._cyl(0.27, 0.5, 0.21, 8), Scenery._t(Vector3(0, 0.72, 0)), coat.darkened(0.08)],
			[Scenery._cyl(0.2, 0.55, 0.19, 8), Scenery._t(Vector3(0, 1.18, 0)), coat],
			[Scenery._cyl(0.215, 0.08, -1.0, 8), Scenery._t(Vector3(0, 0.96, 0)), Color("e0b52a")],
			[Scenery._cyl(0.06, 0.5, 0.05, 4), Scenery._t(Vector3(-0.25, 1.12, 0.04), Vector3(0.2, 0, 0.12)), coat],
			[Scenery._cyl(0.06, 0.5, 0.05, 4), Scenery._t(Vector3(0.25, 1.12, 0.08), Vector3(-0.5, 0, -0.12)), coat],
			[Scenery._ball(0.15), Scenery._t(Vector3(0, 1.6, 0)), Color("e0b08a")],
			[Scenery._boxm(Vector3(0.2, 0.04, 0.05)), Scenery._t(Vector3(0, 1.55, 0.14)), Color("2b1d14")],
			[Scenery._cyl(0.155, 0.07, -1.0, 8), Scenery._t(Vector3(0, 1.72, 0)), Color("c9a24a")],
			[Scenery._cyl(0.13, 0.42, 0.09, 6), Scenery._t(Vector3(0, 1.93, -0.04), Vector3(-0.2, 0, 0)), Color("f3efe4")],
			[Scenery._cyl(0.022, 2.8, -1.0, 4), Scenery._t(Vector3(0.28, 1.25, 0.2)), Color("5a3e26")],
			[Scenery._cyl(0.05, 0.25, 0.0, 4), Scenery._t(Vector3(0.28, 2.75, 0.2)), Color("c8ccd4")],
		])
	return _soldier_meshes[key]


## Aynı rengin askerlerini tek MultiMesh'te toplar: {renk: [Transform3D]} → sahneye.
func _scatter_by_coat(groups: Dictionary) -> Dictionary:
	var out := {}
	for key in groups:
		var xs: Array = groups[key]
		if xs.is_empty():
			continue
		var om := Crowd.ottoman(Color(key), "bork", "spear")
		out[key] = Scenery.scatter(self, om, xs, [], Crowd.mat_for(om))   # gerçek asker modeli
	return out


## Surdaki savunan (uzak): bacaklar, tunik (kaftan rengi pişirilmiş), kollar, baş, sivri miğfer ve burun siperi,
## sol kolda yuvarlak kalkan, sağ elde mızrak. Örnek rengi kullanılmaz (yüzü ve miğferi de boyuyordu).
static func defender_mesh(coat := Color("7a2a24")) -> ArrayMesh:
	var key := coat.to_html()
	if not _defender_meshes.has(key):
		_defender_meshes[key] = Scenery.merged([
			[Scenery._cyl(0.07, 0.6, 0.08, 5), Scenery._t(Vector3(-0.09, 0.3, 0)), Color("3a2a22")],
			[Scenery._cyl(0.07, 0.6, 0.08, 5), Scenery._t(Vector3(0.09, 0.3, 0)), Color("3a2a22")],
			[Scenery._cyl(0.25, 0.42, 0.2, 8), Scenery._t(Vector3(0, 0.76, 0)), coat.darkened(0.1)],
			[Scenery._cyl(0.2, 0.52, 0.19, 8), Scenery._t(Vector3(0, 1.18, 0)), coat],
			[Scenery._cyl(0.2, 0.1, 0.2, 8), Scenery._t(Vector3(0, 1.4, 0)), Color("7a7f86")],
			[Scenery._cyl(0.06, 0.5, 0.05, 4), Scenery._t(Vector3(-0.25, 1.12, 0.04), Vector3(0.2, 0, 0.12)), coat],
			[Scenery._cyl(0.06, 0.5, 0.05, 4), Scenery._t(Vector3(0.25, 1.12, 0.08), Vector3(-0.5, 0, -0.12)), coat],
			[Scenery._ball(0.15), Scenery._t(Vector3(0, 1.58, 0)), Color("e0b08a")],
			[Scenery._ball(0.165), Scenery._t(Vector3(0, 1.66, -0.01), Vector3.ZERO, Vector3(1, 0.8, 1)), Color("9aa0a8")],
			[Scenery._cyl(0.1, 0.16, 0.0, 6), Scenery._t(Vector3(0, 1.82, -0.01)), Color("9aa0a8")],
			[Scenery._boxm(Vector3(0.03, 0.1, 0.03)), Scenery._t(Vector3(0, 1.6, 0.15)), Color("8e949c")],
			[Scenery._cyl(0.3, 0.05, -1.0, 10), Scenery._t(Vector3(-0.28, 1.05, 0.22), Vector3(PI * 0.5, 0, 0)), coat.darkened(0.35)],
			[Scenery._cyl(0.07, 0.06, -1.0, 6), Scenery._t(Vector3(-0.28, 1.05, 0.26), Vector3(PI * 0.5, 0, 0)), Color("c8a040")],
			[Scenery._cyl(0.022, 2.6, -1.0, 4), Scenery._t(Vector3(0.28, 1.2, 0.2)), Color("5a3e26")],
			[Scenery._cyl(0.045, 0.24, 0.0, 4), Scenery._t(Vector3(0.28, 2.6, 0.2)), Color("c8ccd4")],
		])
	return _defender_meshes[key]


## Ok: gövde, uç, tüyler (+Z uçtur). ASCI 44: tüyler iki beyaz karton levhaydı (yerde yüzlercesi beyaz plaka gibi
## parlıyordu); artık gez yanına doğru genişleyen üç kaz tüyü (biri koyu: horoz tüyü), ince hus gövde, yassı demir temren.
static func arrow_mesh() -> ArrayMesh:
	if _arrow_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var uc := func(p: Array, n: Vector3, c: Array) -> void:
			for i in 3:
				st.set_normal(n)
				st.set_color(c[i % c.size()])
				st.add_vertex(p[i])
		var hus := Color("8a6a42")
		for i in 5:      # gövde: beş yüzlü, uca doğru azıcık incelir
			var a0 := TAU * i / 5.0
			var a1 := TAU * (i + 1) / 5.0
			var d0 := Vector3(cos(a0), sin(a0), 0)
			var d1 := Vector3(cos(a1), sin(a1), 0)
			var n := (d0 + d1).normalized()
			var c := hus.darkened(0.10 * (i % 2))
			var k0 := d0 * 0.0085 + Vector3(0, 0, -0.425)
			var k1 := d1 * 0.0085 + Vector3(0, 0, -0.425)
			var b0 := d0 * 0.0105 + Vector3(0, 0, 0.425)
			var b1 := d1 * 0.0105 + Vector3(0, 0, 0.425)
			uc.call([k0, b0, b1], n, [c])
			uc.call([k0, b1, k1], n, [c])
			uc.call([Vector3(0, 0, -0.428), k0, k1], Vector3(0, 0, -1), [Color("3a2a1c")])
		var dm := Color("4a4b52")      # temren: yassı baklava kesit
		var te := [Vector3(0.019, 0, 0.445), Vector3(0, 0.008, 0.440), Vector3(-0.019, 0, 0.445), Vector3(0, -0.008, 0.440)]
		for i in 4:
			var t0: Vector3 = te[i]
			var t1: Vector3 = te[(i + 1) % 4]
			var n := Vector3(t0.x + t1.x, t0.y + t1.y, 0.004).normalized()
			uc.call([t0, Vector3(0, 0, 0.515), t1], n, [dm, dm.lightened(0.3), dm])
			uc.call([t1, Vector3(0, 0, 0.408), t0], n, [dm.darkened(0.2)])
		for k in 3:      # tüyler: önde alçak başlar, gez yanında geniş; ucu eğik kesik
			var y := Vector3(cos(TAU * k / 3.0 + 0.5), sin(TAU * k / 3.0 + 0.5), 0)
			var n := y.cross(Vector3(0, 0, 1)).normalized()
			var dip := Color("5e564c") if k == 0 else Color("9a8f7e")
			var kn := Color("37322e") if k == 0 else Color("c0b49e")
			var p0 := y * 0.009 + Vector3(0, 0, -0.225)
			var p1 := y * 0.026 + Vector3(0, 0, -0.300)
			var p2 := y * 0.033 + Vector3(0, 0, -0.395)
			var p3 := y * 0.022 + Vector3(0, 0, -0.412)
			var p4 := y * 0.009 + Vector3(0, 0, -0.395)
			for yon: float in [1.0, -1.0]:
				for u: Array in [[p0, p1, p4, dip, kn, dip], [p1, p2, p4, kn, kn, dip], [p2, p3, p4, kn, kn, dip]]:
					var v: Array = [u[0], u[1], u[2]]
					var c: Array = [u[3], u[4], u[5]]
					if yon < 0.0:
						v = [u[0], u[2], u[1]]
						c = [u[3], u[5], u[4]]
					uc.call(v, n * yon, c)
		_arrow_mesh = st.commit()
	return _arrow_mesh


## Kırık ok: temren yanı saplı kalır, gövde ortadan çatlamış, tüylü ucu kırıktan yere sarkar (ucu +z, sarkan yan -y)
static var _kirik_mesh: ArrayMesh
const KIRIK_Z := -0.05
static func kirik_ok_mesh() -> ArrayMesh:
	if _kirik_mesh == null:
		var d := arrow_mesh().surface_get_arrays(0)
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = d[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = d[Mesh.ARRAY_COLOR]
		var sir: PackedInt32Array = d[Mesh.ARRAY_INDEX] if d[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var don := Basis(Vector3.RIGHT, deg_to_rad(-104.0)) * Basis(Vector3.BACK, 0.7)
		var o := Vector3(0, 0, KIRIK_Z)
		for t in range(0, sir.size(), 3):
			var z0 := minf(v[sir[t]].z, minf(v[sir[t + 1]].z, v[sir[t + 2]].z))
			var z1 := maxf(v[sir[t]].z, maxf(v[sir[t + 1]].z, v[sir[t + 2]].z))
			for kuyruk: bool in [false, true]:
				if (z0 >= KIRIK_Z) if kuyruk else (z1 <= KIRIK_Z):
					continue
				for k in 3:
					var i := sir[t + k]
					var p := v[i]
					var n := nr[i]
					p.z = minf(p.z, KIRIK_Z) if kuyruk else maxf(p.z, KIRIK_Z)
					if kuyruk:
						p = o + don * (p - o)
						n = don * n
					st.set_normal(n)
					st.set_color(c[i])
					st.add_vertex(p)
		for k in 6:      # kırığın kıymıkları: iki yanda sivri, açık renk odun
			var a := TAU * k / 6.0
			var r := Vector3(cos(a), sin(a), 0)
			var yan := Vector3(-sin(a), cos(a), 0) * 0.004
			var uc := o + r * 0.006 + Vector3(0, 0, -0.02 - 0.022 * float((k * 5) % 3))
			var dp := o + r * 0.0075 + Vector3(0, 0, 0.006)
			for q: Array in [[dp - yan, uc, dp + yan, r], [dp - yan, dp + yan, uc, -r]]:
				for j in 3:
					st.set_normal(q[3])
					st.set_color(Color("cdb284"))
					st.add_vertex(q[j])
		_kirik_mesh = st.commit()
	return _kirik_mesh


## Saplanmış okun duruşu. p: zemine girdiği nokta, yon: uçuşun yatay yönü. Alçalma 28-74 derece, yönü ±17 derece sapar,
## kimi sığ kimi derin; yatan: kayıp yere yatanların oranı. Hepsi aynı dik açıda durunca ok tarlası çit gibi okunuyordu.
static func sapli(p: Vector3, yon: Vector3, rn: RandomNumberGenerator, yatan := 0.1, kirik := false, derin := Vector2(0.06, 0.38)) -> Transform3D:
	var y := Vector3(yon.x, 0, yon.z)
	y = Vector3.BACK if y.length() < 0.01 else y.normalized()
	y = y.rotated(Vector3.UP, clampf(rn.randfn(0.0, 0.3), -0.7, 0.7))
	var eg := deg_to_rad(clampf(rn.randfn(49.0, 11.0), 28.0, 74.0))
	var gir := rn.randf_range(derin.x, derin.y)
	if not kirik and rn.randf() < yatan:
		y = y.rotated(Vector3.UP, rn.randf_range(-1.3, 1.3))
		eg = deg_to_rad(rn.randf_range(2.0, 6.0))
		gir = rn.randf_range(0.0, 0.03)
	var d := y * cos(eg) - Vector3.UP * sin(eg)
	var kok := p - d * (0.515 - gir)
	var b := Basis.looking_at(-d, Vector3.UP) * Basis(Vector3.BACK, rn.randf_range(-0.35, 0.35) if kirik else rn.randf() * TAU)
	return Transform3D(b, kok)


## Okların düştüğü yerler (x, z): çoğu irili ufaklı kümelerde, arası boş, birkaçı tek başına. Eşit aralık değil
static func kumele(alan: Rect2, adet: int, rn: RandomNumberGenerator, kume := 8) -> Array:
	var out: Array = []
	while out.size() < adet:
		var o := alan.position + Vector2(rn.randf(), rn.randf()) * alan.size
		var n := 1 if rn.randf() < 0.3 else maxi(2, int(kume * 2.0 * pow(rn.randf(), 1.4)))
		var s := rn.randf_range(0.35, 0.55) * sqrt(float(n)) * 0.6
		for i in mini(n, adet - out.size()):
			var q := o + Vector2(rn.randfn(0.0, s), rn.randfn(0.0, s * 1.5))
			out.append(Vector2(clampf(q.x, alan.position.x, alan.end.x), clampf(q.y, alan.position.y, alan.end.y)))
	return out


## Ok tarlası: noktalar zeminde (parent'ın yereli), yon: uçuşun yatay yönü. İki çizim (sağlam, kırık); seken taşa saplı
## olanlar çağıranda derin ile sığlaşır
static func ok_tarlasi(parent: Node3D, noktalar: Array, yon: Vector3, tohum := 5, kirik := 0.12, yatan := 0.1, derin := Vector2(0.09, 0.3)) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum * 131 + 17
	var l: Array = [[], []]
	for p: Vector3 in noktalar:
		var k := rn.randf() < kirik
		(l[1 if k else 0] as Array).append(sapli(p, yon, rn, yatan, k, derin))
	for i in 2:
		if not (l[i] as Array).is_empty():
			Scenery.scatter(parent, kirik_ok_mesh() if i else arrow_mesh(), l[i], [], Scenery._vc_mat()).set_meta("no_walk", true)


func _mat() -> StandardMaterial3D:
	return Crowd.material()


func _blocked(x: float, z: float, margin := 1.5) -> bool:
	return keep.grow(margin).has_point(Vector2(x, z))


# ---------------------------------------------------------------- ordu blokları

func _oz() -> float:
	return _ova.position.z if _ova != self else 0.0


## Görünmez katı kutu (ova koordinatı): ordunun, siperin, direğin içinden yürünmesin
func _katila(merkez: Vector3, boy: Vector3, don := Basis.IDENTITY) -> void:
	if _kati_b == null:
		_kati_b = StaticBody3D.new()
		_kati_b.name = "OrduKati"
		_kati_b.set_meta("proxy", true)
		_kati_b.set_meta("no_climb", true)
		_ova.add_child(_kati_b)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = boy
	cs.shape = bs
	cs.transform = Transform3D(don, merkez)
	_kati_b.add_child(cs)


## Blokların ve aralarındaki geçitlerin yeri. Arka bloklar 18 m arayla üç sıra; yan bloklar hendeğin kalkan siperlerinin
## ardından başlar. Arka bloklar yakınsa (0, 20, 26) yan bloklar aynı sütunlara dizilir ve arka bloğa binen sıra kurulmaz:
## eskiden iki küme iç içeydi. Koşanlar ve merdiven takımları yalnız geçitlerden iner (eskiden askerlerin içinden geçiyorlardı).
func _yerlesim() -> void:
	if not _bloklar.is_empty():
		return
	var arka := keep.end.y - _oz() + 26.0
	var yakin := arka < 90.0
	for row in 3:
		for bx in 9:
			_bloklar.append(Vector3(-72.0 + bx * 18.0, 0, arka + row * 14.0))
	for side: float in [-1.0, 1.0]:
		for row in 4:
			for col in 3:
				var b := Vector3(side * (54.0 + col * 18.0 if yakin else keep.end.x + 10.0 + col * 16.0), 0, 44.6 + row * 12.0)
				if not _bloklar.any(func(a: Vector3) -> bool: return absf(a.x - b.x) < 12.0 and absf(a.z - b.z) < 7.2):
					_bloklar.append(b)
		if yakin:
			# x 27 ve 63 geçitlerinin gerisinde mancınık durur
			_serit.append_array([{"x": side * 9.0, "yari": 3.4, "z": 66.0}, {"x": side * 27.0, "yari": 3.4, "z": arka + 1.0},
				{"x": side * 45.0, "yari": 3.4, "z": 66.0}, {"x": side * 63.0, "yari": 3.4, "z": arka + 1.0}])
		else:
			_serit.append_array([{"x": side * (keep.end.x + 1.9), "yari": 1.7, "z": 66.0},
				{"x": side * (keep.end.x + 18.0), "yari": 2.4, "z": 66.0}, {"x": side * (keep.end.x + 34.0), "yari": 2.4, "z": 66.0}])


## Topun, toprak setinin ve tepme payının yeri mi (askerler namlunun ve setin içinde duruyordu)
func _topta(p: Vector3) -> bool:
	for gp: Vector3 in gun_spots:
		var d := (Vector3(gp.x * 0.3, 0, 15.0 - _oz()) - gp).normalized()
		var v := p - gp
		var on := v.dot(d)
		if on > -5.5 and on < 10.8 and absf(v.dot(d.cross(Vector3.UP))) < 9.6:
			return true
	return false


func _pavez_z(x: float) -> float:
	return 39.0 + sin(x * 0.21) * 1.2


## Yürünen alanın arkasında ve iki yanında düzenli bloklar (her blok 8x6 asker), aralarında sancaklar.
func _army() -> void:
	var army: Array = []
	# Birlik türleri (blok başına bir tür): yeniçeri (beyaz börk; krem, lacivert ya da kırmızı dolama), azap
	# (sarıklı hafif piyade; ham bez, kahve, gri; yay ve kalkan), sipahi (sivri miğfer; koyu kırmızı, yeşil; kılıç-kalkan)
	var kinds := [
		{"coats": [Color("d8cfb8"), Color("3e4c68"), Color("8a3a2e")], "hat": "bork", "arms": ["spear", "spear", "spear", "sword_shield"]},
		{"coats": [Color("7a6448"), Color("6a5a48"), Color("5a5448"), Color("a89878")], "hat": "turban", "arms": ["bow", "spear", "sword_shield"]},
		{"coats": [Color("7a2e28"), Color("3e5238"), Color("5a4a3a")], "hat": "helmet", "arms": ["sword_shield", "spear"]},
	]
	_yerlesim()
	var banner_pos: Array = []
	for b: Vector3 in _bloklar:
		var kind: Dictionary = kinds[rng.randi() % kinds.size()]
		var coats: Array = kind["coats"]
		var arms: Array = kind["arms"]
		var dolu: Array = [[], [], [], [], []]      # sıra başına duran askerlerin sütunu
		for i in 8:
			for j in 5:
				var p := b + Vector3(-5.6 + i * 1.6 + rng.randf_range(-0.2, 0.2), 0, -3.2 + j * 1.6 + rng.randf_range(-0.2, 0.2))
				if _oblocked(p.x, p.z) or _topta(p) or p.z < _pavez_z(p.x) + 1.7:
					continue
				# Saf cetvelle çizilmiş değil: kimi öne çıkmış, kimi yanındakine dönmüş, omuz omuza sokulmuş (çizim sayısı aynı)
				var h1 := fposmod(sin(p.x * 12.9898 + p.z * 78.233) * 43758.5, 1.0)
				var h2 := fposmod(h1 * 91.7, 1.0)
				p += Vector3((h1 - 0.5) * 0.7, 0, (h2 - 0.5) * 0.7)
				p.y = _oy(p.x, p.z)
				(dolu[j] as Array).append(i)
				# Aynı birlikte de giysi tek tip değil: iki-üç ton karışık, silah sırası sıraya göre
				_army_pts.append(p)
				army.append([Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.15, 0.15) + (h2 - 0.5) * 0.7 + (1.5 * signf(h2 - 0.5) if h1 > 0.9 else 0.0)).scaled(Vector3.ONE * rng.randf_range(0.93, 1.09)), p),
					{"side": "O", "coat": coats[(i * 3 + j * 5 + rng.randi() % 2) % coats.size()], "hat": kind["hat"], "arm": arms[j % arms.size()], "cosku": true}])
		# Her sıra ayrı alçak kutu: saflar arasından yürünür, askerin içinden geçilmez
		for j in 5:
			var s: Array = dolu[j]
			var k := 0
			while k < s.size():
				var m := k
				while m + 1 < s.size() and int(s[m + 1]) == int(s[m]) + 1:
					m += 1
				var o := b + Vector3(-5.6 + (int(s[k]) + int(s[m])) * 0.8, 0, -3.2 + j * 1.6)
				_katila(Vector3(o.x, _oy(o.x, o.z) + 0.85, o.z), Vector3((int(s[m]) - int(s[k])) * 1.6 + 0.75, 1.7, 0.7))
				k = m + 1
		if not _oblocked(b.x, b.z, 0.5):
			var bz := b.z - 4.6
			for a: Vector3 in _bloklar:      # önündeki blok yakınsa sancak iki bloğun arasında durur
				if a.z < b.z and absf(a.x - b.x) < 6.0 and a.z + 4.2 > bz:
					bz = maxf(bz, (a.z + b.z) * 0.5)
			var bp := Vector3(b.x, _oy(b.x, bz), bz)
			if not _topta(bp):
				banner_pos.append(bp)
	Crowd.place(_ova, army, true, false, null, "saf")      # hücum düzeni
	# Sancaklar ve tuğlar
	for bp: Vector3 in banner_pos:
		_sancak_yer.append(bp)
		_katila(bp + Vector3(0, 1.1, 0), Vector3(0.24, 2.2, 0.24))
		if rng.randf() < 0.3:
			_tug(bp)
		else:
			_sancak(bp, [Color("9a2a24"), Color("2e5a36"), Color("9a2a24"), Color("c8a040")][rng.randi() % 4])


## Sancak: kırmızı ya da yeşil (ya da sarı) çatal kuyruklu bayrak, üstünde beyaz hilal; direğin tepesinde tunç alem.
func _sancak(bp: Vector3, col: Color) -> void:
	var Kumas := preload("res://scripts/world/ist/kumas.gd")
	Props.cyl(_ova, 0.05, 5.5, bp + Vector3(0, 2.75, 0), Color("4a3420"), Vector3.ZERO, 5)
	Props.ball(_ova, 0.1, bp + Vector3(0, 5.58, 0), Color("c8a040"), Vector3.ONE, 6)
	Props.ring(_ova, 0.07, 0.12, bp + Vector3(0, 5.8, 0), Color("c8a040"), Vector3(90, 0, 0))
	# TUR-12: tek ince, çift yüzlü kumaş: çatal kuyruk (kırlangıç) kumaşın kendi ucu, hilal kumaşa işli (gölgelendiricide
	# keskin); rüzgârda dalgalanır, direk kenarı sabit (eski: üç 3 cm'lik kutu + dört ince silindir disk)
	var fl := Kumas.bayrak(_ova, bp + Vector3(0, 5.35, 0), Vector3.FORWARD, 2.45, 1.3, col, [], 10, "Sancak", 0.4, true)
	fl.set_meta("flag", true)


## Tuğ: ordugâhtakiyle aynı ağ (yaldızlı top, tel tel at kuyrukları); ovada uzaktan da seçilsin diye daha uzun gönderli.
func _tug(bp: Vector3) -> void:
	preload("res://scripts/level/tug.gd").koy(_ova, bp, 4.6, bp.x * 0.7, int(fposmod(bp.x, 2.0)))


# ---------------------------------------------------------------- koşan dalgalar

## Surla yürünen alan arasındaki kuşakta sura koşan askerler (döngü): hendeğe iner, sura ya da gediğe varınca
## yeniden arkadan başlar. Tek MultiMesh, her kare dönüşüm güncellenir.
func _wave_runners() -> void:
	var n := int(140 * intensity) + 40
	var dip := _dip_yerleri() if _yeni() else []
	var acik: Takim = null
	var kadro: Array = ILK_KADRO if ilk_dalga else KADRO
	var gedige := 0
	if not saf.is_empty():
		_saf_kur(n)
	agi = KosuAgi.new()
	agi.name = "Kosanlar"
	agi.alev = 1.5 if night else 0.0
	add_child(agi)
	for i in n:
		var x := rng.randf_range(-wall_len * 0.45, wall_len * 0.45)
		var from := Vector3(x + rng.randf_range(-3, 3), 0, rng.randf_range(40.0, 60.0))
		if _yeni():
			from = Vector3(from.x, 0, from.z - 36.0 + sur.ova_z0())
		# Başlangıç noktası oyuncunun alanına düşerse alanın önüne (sur tarafına) alınır. (Eskiden y'ye bakılıyordu:
		# Bizans tarafında alan peribolosu kapsadığından koşanlar şehrin içinden, peribolosun ortasından geçiyordu.)
		if keep.grow(3.0).has_point(Vector2(from.x, from.z)):
			from.z = keep.position.y - 4.0
		# Gediğin karşısındakiler gediğe (gediğin kırık kenarına değil, açıklığın içine), öbürleri sur dibine
		# (dış sur kulesinin, x 13.5–18.5, önüne değil)
		if absf(x) >= 18.0 and absf(x) < 19.5:
			x = signf(x) * 19.5
			from.x = x + rng.randf_range(-1.5, 1.5)
		var to := Vector3(clampf(x * 0.17, -2.6, 2.6) if absf(x) < 18.0 else x, 0, 17.5 if absf(x) >= 18.0 else 15.2)
		var sp := rng.randf_range(3.2, 4.8)
		if _yeni():
			# Yeni sette sur dibine (dış kulenin önü değil) ya da gediğin moloz sırtına; yol hendeği dolgudan geçer
			if absf(x) >= 18.0:
				to = Vector3(sur.dis_yol_x(x), 0, sur.dis_sur_z1() + 1.0)
			elif icten:
				var z0: float = sur.moloz_sirti().z + 1.9
				to = Vector3(-2.4 + (gedige % 6) * 0.96, 0, minf(z0 + (gedige / 6 % 3) * 1.4, sur.hendek_z0() - 3.0))
				gedige += 1
			else:
				to = Vector3(to.x, 0, sur.gedik().z)
			# Çıkış yeri blokların arasındaki geçitte: oradan hendeğin kıyısına iner, kıyı boyunca dolguya koşar. (Eskiden
			# askerlerin ve kalkan siperlerinin içinden geçiyorlardı; 26o'da yarısı 6 m'lik hendeğin dibinden başlıyordu.)
			var yeni_takim := false
			if absf(x) >= 18.0 and (acik != null or not dip.is_empty()):
				# Sur dibine giden bir takıma girer; işi hangi yandaysa ovada da o yandan çıkar (dolgunun ağzında karşıya geçenler tıkıyordu)
				if acik == null:
					acik = _takim_ac(dip, to.x)
					yeni_takim = true
				x = acik.yer.x
			var ayni: Array = _serit.filter(func(s: Dictionary) -> bool: return (float(s["x"]) < 0.0) == (x < 0.0))
			var pay := rng.randf()      # yakın geçit çok, uzaktakiler az kullanılır: hendek boyunca tek sıra yığılmasınlar
			var sr: Dictionary = ayni[mini(0 if pay < 0.5 else 1 if pay < 0.8 else 2, ayni.size() - 1)]
			if ayni.size() == 4:
				sr = ayni[clampi(int(absf(x) / 18.0), 0, 3)]
			var sx := float(sr["x"])
			var yan := (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(1.1, maxf(1.15, float(sr["yari"]) - 0.9))
			var yl: Array = yollar.get("sag" if sx > 0.0 else "sol", [])
			var bitisik := not yl.is_empty() and absf(sx) < keep.end.x + 4.0      # boş ovanın hemen kıyısındaki geçit: iç yanı açıktır, geniş kalkarlar
			if bitisik:
				yan = -signf(sx) * rng.randf_range(-1.1, 3.0)
			from = Vector3(sx + yan, 0, rng.randf_range(44.5, float(sr["z"])) + _oz())
			if not saf.is_empty():
				from = _saf_al(x, acik != null and absf(x) >= 18.0, yeni_takim)
				sx = from.x
			from.y = ground_y(from.x, from.z)
			to.y = ground_y(to.x, to.z)
			var path: Array = sur.kosu_yolu(from, to)
			if path.size() == 4:      # dolgudan tek sıra değil, enine yayılarak geçerler (öndekinin başına mızrak giriyordu)
				for g: Dictionary in sur.gecisler():
					if String(g["tur"]) == "dolgu":
						var yari := maxf(float(g["en"]) * 0.5 - 0.9, 0.3)
						for k: int in [1, 2]:
							var q: Vector3 = path[k]
							# Sağdan gelen dolgunun sağından; gediğe gidenler ortadan, sur dibine sapacaklar dıştan (dolgunun ucunda çaprazlaşıp tıkanıyorlardı)
							# ve şeridini dolgu boyunca korur; dıştaki erken, içteki geç döner ki dönerken de birbirlerinin yolunu kesmesinler
							var ser := clampf(fposmod(i * 0.618, 1.0) + (k - 1.5) * 0.12 * sin(i * 2.1), 0.0, 1.0)
							q.x = float(g["x"]) + signf(sx) * yari * (lerpf(0.5, 1.0, ser) if absf(x) >= 18.0 else lerpf(0.06, 0.45, ser))
							if k == 2 and absf(x) >= 18.0:
								q.z += 1.7 * ser
							q.y = ground_y(q.x, q.z)
							path[k] = q
			var ara: Array = []
			var ic := -signf(sx)
			if not saf.is_empty():
				pass      # saftan dolgunun ağzına düz koşulur
			elif bitisik:
				var v0: Vector2 = yl[_ic_yol(yl, _takim_no if yeni_takim else i)][0]
				ara = [Vector3(sx + yan, 0, minf(v0.y + 1.0, from.z - _oz() - 0.2))]
			elif absf(sx) > 30.0:
				ara = [Vector3(sx + yan, 0, 42.2), Vector3(sx + yan * 0.5, 0, 38.6), Vector3(sx + ic * 2.4 + yan * 0.4, 0, 36.7 + 0.25 * absf(yan))]
			elif from.z - _oz() > 47.6:
				ara = [Vector3(sx + yan, 0, 47.4 + fposmod(i * 0.618, 1.0) * clampf(from.z - _oz() - 47.6, 0.0, 1.8))]      # kıyıda hepsi aynı çizgiye dizilmez
			if not yl.is_empty():      # bölümün ovasında duranların arasından geçen yollar, sırayla; uzak geçitlerden gelenler hendek kıyısındadır, ilkini tutar
				for v: Vector2 in yl[_ic_yol(yl, _takim_no if yeni_takim else i) if bitisik else 0]:
					ara.append(Vector3(v.x + rng.randf_range(-0.4, 0.4), 0, v.y + rng.randf_range(-0.35, 0.35)))
			_takim_no += int(yeni_takim)
			for k in ara.size():
				var q: Vector3 = ara[k] + Vector3(0, 0, _oz())
				q.y = ground_y(q.x, q.z)
				path.insert(1 + k, q)
			var faz := rng.randf()
			if absf(x) >= 18.0 and acik != null:      # takımın ilk adamı yolu açar, ötekiler yanından koşar
				if yeni_takim:
					path[path.size() - 1] = acik.yer
					acik.yol = path
					acik.hiz = sp
					acik.faz = faz
				path = _yol_yana(acik.yol, acik.ara * (float(acik.k.size()) - (acik.en - 1) * 0.5))
				from = path[0]
				to = path[path.size() - 1]
				sp = acik.hiz
				faz = acik.faz
				acik.k.append(i)
				_takimi[i] = acik
				if acik.k.size() >= acik.en:
					acik = null
			_run.append([from, to, sp, faz, path, _poly_len(path), _parca_boylari(path), not saf.is_empty()])
		else:
			_run.append([from, to, sp, rng.randf()])
		var kd: Array = kadro[i % kadro.size()]
		if night and i % 5 == 0:      # meşale iki kıyafette: figür sayısı artmasın
			kd = [["azap3a", "osm_sarikli_er"] if ilk_dalga else ["asker_yeniceri", "azap3a"], "mesale"]
			kd[0] = kd[0][(i / 5) % 2]
		agi.ekle({"model": kd[0], "silah": kd[1], "ton": (i * 7 + i / 8) % 6})
	_kosan_zemini()
	agi.kur()
	_takim_kur()
	agi.adimla = _kosan_adim
	_gece_kosan = agi.alev_mi      # gece hücumunda her beş koşandan birinin elinde meşale


# ---- SUR DİBİNDEKİ İŞ. Sahibi: "duvarın üstüne koşan askerler var, bazıları sadece koşuyor". Koşan çıplak duvara varmaz: ya üçü bir tahta
# siperin (level/hucum_tasi.gd) ardında gelir, sur dibinde onu başlarının üstüne eğip altına siner, ya da ikisi bir merdivenin ayağını tutar.
# Siper isabet aldıkça adamları teker teker düşer; son kalan siperi atıp gerisin geri kaçar, takım arkada yeniden toplanır.
const Tasi := preload("res://scripts/level/hucum_tasi.gd")
const MERDIVEN_X := [-44.0, -33.0, -24.0, -12.0, 12.0, 22.0, 31.0, 42.0]
const DIP_ARA := 2.7              # iki siperin arası (m)
var tasi: Node3D
var dip_bos: Array = []           # Rect2: bölümün sur dibinde boş isteyeceği yer (build()'den önce verilir)
## Bölümün ovasında bekleyenler hendeğin ağzını daraltıyorsa: {"sag": [[Vector2(x, z), …], …], "sol": […]} geçitten dolguya giden yollar, takımlar
## sırayla kullanır; ilki hendek kıyısından gider, yalnız uzak geçitlerden gelenler onu tutar (z eski ova ölçüsünde, ova kayması ayrıca eklenir; build()'den önce verilir)
var yollar := {}
var _takim_no := 0

## Boş ovanın kıyısındaki geçitten çıkan hangi yoldan gider: hendek kıyısındaki ilk yol uzaktan gelenlerindir (dar, ikisi birden sığmıyordu)
func _ic_yol(yl: Array, no: int) -> int:
	return 0 if yl.size() < 2 else 1 + no % (yl.size() - 1)

var _takimi := {}                 # koşan no -> Takim


## Koşanların emri beklediği yer: [[Vector2(ön safın ortası x, hendek kıyısından uzaklığı m), yan yana kaç üçlü], …] (build_akin()'dan önce verilir).
## Boşsa koşanlar yandaki geçitlerden çıkar, beklerken görünmez. Doluysa ovada saf saf görünür; öndekiler önce kopar
var saf: Array = []
var gerilim := 0.0                # 0..1: bekleyen saf öne abanır (işaretten önceki nefes)
var _saf_bos: Array = []          # daha kimsenin durmadığı üçlü yerleri, ön saftan arkaya
var _safta := {}                  # koşan no -> sn: izin çıkınca bu kadar sonra kalkar
var _saf_tek := {}                # yan (-1, 1) -> [yer, kaç kişi durdu]


func _saf_kur(n: int) -> void:
	var sira := 0
	while _saf_bos.size() * 3 < n + 18:      # merdivene giden ikişer kişidir, birkaç üçlü eksik kalır
		for b: Array in saf:
			var o: Vector2 = b[0]
			var en: int = b[1]
			for c in en:
				_saf_bos.append(Vector3(o.x + (c - (en - 1) * 0.5) * 2.5 + rng.randf_range(-0.15, 0.15), 0,
					sur.ova_z0() + o.y + sira * 2.1 + rng.randf_range(-0.22, 0.22)))
		sira += 1


## Takımın ilk adamı ya da tek koşan için saftaki yer: işi hangi yandaysa o yandaki bloktan
func _saf_al(x: float, takimli: bool, yeni_takim: bool) -> Vector3:
	var yan := -1.0 if x < 0.0 else 1.0
	if takimli and not yeni_takim:
		return Vector3.ZERO      # yeri öndekinin yanıdır
	if not takimli and _saf_tek.has(yan):
		var t: Array = _saf_tek[yan]
		t[1] += 1
		if t[1] >= 3:
			_saf_tek.erase(yan)
		return t[0] + Vector3((t[1] - 2) * 0.66, 0, rng.randf_range(-0.12, 0.12))
	var no := 0
	for k in _saf_bos.size():
		if (_saf_bos[k].x < 0.0) == (yan < 0.0):
			no = k
			break
	var y: Vector3 = _saf_bos[no]
	_saf_bos.remove_at(no)
	if not takimli:
		_saf_tek[yan] = [y, 1]
		return y + Vector3(-0.66, 0, 0)
	return y


## Safta bekler; izin çıkınca (takım hep birden) kalkar
func _safta_dur(i: int, r: Array, delta: float) -> void:
	var tk: Takim = _takimi.get(i)
	var bas: int = tk.k[0] if tk != null else i
	if i == bas and (not tutuluyor or _izin.has(i)):
		_safta[i] = float(_safta[i]) - delta
		if float(_safta[i]) <= 0.0:
			for j: int in (Array(tk.k) if tk != null else [i]):
				if _safta.has(j):
					_safta.erase(j)
					_sirada.erase(j)
					_run[j][3] = 0.0
				elif _sirada.has(j):
					_basa_al(j)
			_izin.erase(i)
			if tk != null:
				tk.evre = 0
				tk.bekle = 0.0
				if tk.s >= 0:
					tasi.dik(tk.s, false)
					tasi.tasiyan(tk.s, tk.k)
			return
	var p: Vector3 = r[0]
	p.z -= gerilim * (0.6 + 0.3 * sin(i * 1.7))
	agi.koy(i, to_global(p), PI + global_rotation.y + 0.22 * sin(i * 2.3), "comel" if tk == null and i % 6 == 2 and gerilim <= 0.0 else "dur")


class Takim:
	var k := PackedInt32Array()
	var en := 3                   # kaç kişi
	var ara := 0.58               # omuz arası
	var s := -1                   # siper no (-1: merdiven tutanlar)
	var yer := Vector3.ZERO       # adamların duracağı yerin ortası
	var cati := false
	var evre := 0                 # 0 koşar, 1 dipte, 2 döner
	var sn := 0.0
	var bekle := 0.0
	var yol: Array = []
	var hiz := 4.0
	var faz := 0.0


## Sur dibindeki iş yerleri [{yer, siper, cati, en}]: önce merdivenlerin ayağı, sonra surun dibi (siper başın üstünde), sonra onun gerisi
func _dip_yerleri() -> Array:
	var out: Array = []
	var z1 := sur.dis_sur_z1()
	var son: float = sur.teras()["z1"]
	var md: Array = sur.hucum_merdivenleri(MERDIVEN_X, wall_len * 0.45, merdiven_kacin)
	for m: Dictionary in md:
		var a: Vector3 = m["ayak"]
		if absf(a.x) >= 18.0 and _dip_acik(a):
			out.append({"yer": a + Vector3(0, 0, 0.42), "siper": false, "cati": false, "en": 2})
	for sira in 2:
		var z := z1 + (0.95 if sira == 0 else 4.4)
		if z + 1.6 > son:
			break
		for yan: float in [-1.0, 1.0]:
			var x := 19.8 + sira * DIP_ARA * 0.5
			while x < wall_len * 0.45:
				var q := Vector3(x * yan, 0, z)
				x += DIP_ARA
				if absf(sur.dis_yol_x(q.x) - q.x) > 0.01 or not _dip_acik(q):
					continue
				if md.any(func(m: Dictionary) -> bool: return absf(float(m["x"]) - q.x) < (1.75 if sira == 0 else 2.3)):
					continue
				if merdiven_kacin.any(func(k: float) -> bool: return absf(k - q.x) < 2.6):
					continue
				out.append({"yer": q + Vector3(0, 0, 0.8), "siper": true, "cati": sira == 0, "en": 3})
	return out


func _dip_acik(p: Vector3) -> bool:
	return not dip_bos.any(func(r: Rect2) -> bool: return r.has_point(Vector2(p.x, p.z)))


## Aynı yandaki en yakın boş iş yeri (o yanda kalmadıysa öbür yandan)
func _takim_ac(dip: Array, x: float) -> Takim:
	var iyi := 0
	var en := INF
	for j in dip.size():
		var y: Vector3 = dip[j]["yer"]
		var u := absf(y.x - x) + (200.0 if signf(y.x) != signf(x) else 0.0)
		if u < en:
			en = u
			iyi = j
	var d: Dictionary = dip[iyi]
	dip.remove_at(iyi)
	var t := Takim.new()
	t.yer = d["yer"]
	t.yer.y = ground_y(t.yer.x, t.yer.z)
	t.cati = d["cati"]
	t.en = d["en"]
	t.ara = 0.58 if d["siper"] else 1.25      # merdivenin iki dikmesinde birer kişi
	t.s = 0 if d["siper"] else -1
	return t


## Yolun yana kaydırılmış eşi
func _yol_yana(yol: Array, yan: float) -> Array:
	var out: Array = []
	for k in yol.size():
		var a: Vector3 = yol[maxi(k - 1, 0)]
		var b: Vector3 = yol[mini(k + 1, yol.size() - 1)]
		var f := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var q: Vector3 = yol[k] + (Vector3(-f.z, 0, f.x) if k < yol.size() - 1 else Vector3.RIGHT) * yan
		q.y = ground_y(q.x, q.z)
		out.append(q)
	return out


func _takim_kur() -> void:
	if _takimi.is_empty():
		return
	tasi = Tasi.new()
	tasi.name = "HucumTasi"
	tasi.agi = agi
	tasi.zemin = agi.zemin
	add_child(tasi)
	for t: Takim in _takimlar():
		if t.s >= 0:
			t.s = tasi.siper(t.k, to_global(t.yer + Vector3(0, 0, -0.8)), PI + global_rotation.y, t.cati)
	tasi.kur()


func _takimlar() -> Array:
	var out: Array = []
	for i in _takimi:
		if (_takimi[i] as Takim).k[0] == i:
			out.append(_takimi[i])
	return out


## Bütün adamları düşmüş ya da kaçmış takım arkada yeniden kurulur; göz önündeki devrik siper önce toprağa iner
func _takim_yeniden(t: Takim, delta: float) -> void:
	for j in t.k:
		if not _sirada.has(j):
			return
	if tutuluyor and not _izin.has(t.k[0]) or _goz_onunde(_run[t.k[0]][0], 24.0 if _izin.has(t.k[0]) else 40.0):
		return
	if t.s >= 0:
		if _goz_onunde(t.yer) and not tasi.gomuldu(t.s):
			t.bekle += delta
			if t.bekle > 4.0:
				tasi.gom(t.s)
			return
		tasi.dik(t.s, false)
		tasi.tasiyan(t.s, t.k)
	t.bekle = 0.0
	t.evre = 0
	for j in t.k:
		_basa_al(j)


# ---- Hücum anının (level/hucum_ani.gd) kumandası: sura koşanlar tutulur, müziğin vuruşlarında dalga dalga salınır, boruyla döner
var tutuluyor := false
var _izin := {}                   # tutulurken salınan koşanlar (takımda ilk adam)
var _kac_gedik := {}              # gediğe koşarken dönenler


func tut(t: bool) -> void:
	tutuluyor = t
	_izin.clear()
	if t and _t < 0.4:      # sahne daha açılmadı: herkes geride toplanmış başlar
		for i in _run.size():
			_down.erase(i)
			_sirada[i] = true
			if saf.is_empty():
				agi.gizle(i, true)
			else:
				_safta[i] = 0.5 * fposmod(i * 0.618, 1.0)


## Geride toplanmış koşanların n dilimi birden kalkar (yedi dilim hepsidir). Dönen: kalkan kişi
func kaldir(n := 1) -> int:
	var l: Array = []
	for i in _run.size():
		if _takimi.has(i) and (_takimi[i] as Takim).k[0] != i or _izin.has(i):
			continue
		if _sirada.has(i):
			l.append(i)
	var say := 0
	if not saf.is_empty():
		l.sort_custom(func(a: int, b: int) -> bool: return _run[a][0].z < _run[b][0].z)
	for k in l.size():
		if (k * 7 < n * l.size() if not saf.is_empty() else (k * 3) % 7 < n) or l.size() < 6:
			_izin[l[k]] = true
			say += (_takimi[l[k]] as Takim).k.size() if _takimi.has(l[k]) else 1
	return say


func geri_cekil() -> void:
	tut(true)
	for i in _run.size():
		if _takimi.has(i):
			var t: Takim = _takimi[i]
			if t.evre == 1 and t.s >= 0:
				tasi.dik(t.s, false)
			t.evre = 2
		else:
			_kac_gedik[i] = true


## p'nin (dünya) çevresinde koşanlardan en çok n kişi vurulur (yaylım indi). Dönen: düşen
func vurul(p: Vector3, yaricap: float, n: int) -> int:
	var say := 0
	var bas := rng.randi() % maxi(_run.size(), 1)
	for k in _run.size():
		if say >= n:
			break
		var i := (bas + k * 7) % _run.size()
		if _down.has(i) or _sirada.has(i) or float(_run[i][3]) < 0.08 or float(_run[i][3]) >= 1.0:
			continue
		var q: Vector3 = agi.yer(i)
		if Vector2(q.x - p.x, q.z - p.z).length() < yaricap:
			_down[i] = DOWN_TIME
			say += 1
	return say


func _basa_al(i: int) -> void:
	var r: Array = _run[i]
	_sirada.erase(i)
	_izin.erase(i)
	_kac_gedik.erase(i)
	agi.gizle(i, false)
	r[3] = 0.0
	if r.size() > 7:
		r[7] = false
	var b := _run_pos(r, 0.0)
	agi.isinla(i, to_global(Vector3(b.x, 0, b.z)), _kosan_yon(r, b, _run_pos(r, 0.01)), -1.8, float(r[2]))


## Geldiği yoldan kaçar; çıktığı yere varınca gözden çıkar, sırasını bekler
func _kos_geri(i: int, r: Array, delta: float) -> void:
	var d := maxf(_run_len(r), 1.0)
	var u := float(r[3]) - delta * 3.9 / d * float(agi.serbest(i))
	r[3] = maxf(u, 0.0)
	if u <= 0.0:
		_kac_gedik.erase(i)
		_sirada[i] = true
		if saf.is_empty():
			agi.gizle(i, true)
		else:      # safına döndü: görünür bekler
			_safta[i] = 0.5 * fposmod(i * 0.618, 1.0)
			r[7] = true
		return
	var g := _run_pos(r, r[3])
	agi.koy(i, to_global(g), _kosan_yon(r, _run_pos(r, minf(r[3] + ILERI / d, 1.0)), g), "kac", 0.0, _kosan_ek(r, g, r[3] * d))


func _takim_adim(i: int, r: Array, t: Takim, delta: float) -> void:
	var d := maxf(_run_len(r), 1.0)
	var u := float(r[3])
	if t.evre == 2:      # siperi attı, geldiği yoldan kaçar
		_kos_geri(i, r, delta)
		return
	if u < 1.0:
		var h := clampf((1.0 - u) * d / 1.4 + 0.3, 0.3, 1.0)      # son adımlarda yavaşlar
		var b := t.k[0]
		if i != b and not _down.has(b) and not _sirada.has(b):      # öndekiyle omuz omuza: siper üçünün arasında
			h *= clampf(1.0 + (float(_run[b][3]) - u) * d * 0.7, 0.6, 1.35)
		u = minf(u + delta * float(r[2]) / d * float(agi.serbest(i)) * h, 1.0)
		r[3] = u
		var p := _run_pos_ileri(r, u, minf(u + ILERI / d, 1.0))
		agi.koy(i, to_global(p), _kosan_yon(r, p, _run_ileri), "kos", 0.0, _kosan_ek(r, p, u * d))
		return
	var ilk := -1      # ayakta kalanların ilki takımın saatini yürütür
	var sag := 0
	var gelen := true
	for j in t.k:
		if _down.has(j) or _sirada.has(j):
			continue
		sag += 1
		ilk = j if ilk < 0 else ilk
		gelen = gelen and float(_run[j][3]) >= 1.0
	if i == ilk:
		if t.evre == 0 and gelen:
			t.evre = 1
			t.sn = 5.0 + 9.0 * fposmod(_t * 0.37 + i * 0.618, 1.0)
			if t.s >= 0:
				tasi.dik(t.s, true)
		elif t.evre == 1:
			t.sn -= delta
			if t.sn <= 0.0:
				t.sn = 1.6 + 4.0 * fposmod(_t * 0.73 + i * 0.382, 1.0)
				if t.s >= 0:
					tasi.darbe(t.s)
					if _kam != null and _kam.global_position.distance_to(to_global(t.yer)) < 24.0:
						Audio.sfx_at("kalkan_darbe", to_global(t.yer + Vector3(0, 1.4, 0)), -4.0, 0.85)
				if sag > 1:
					var sagl: Array = Array(t.k).filter(func(j: int) -> bool: return not _down.has(j) and not _sirada.has(j))
					_down[sagl[int(_t * 7.0) % sagl.size()]] = DOWN_TIME
				else:
					t.evre = 2
					if t.s >= 0:
						tasi.dik(t.s, false)
						tasi.tasiyan(t.s, PackedInt32Array())
	if _down.has(i):
		return
	var dur := "comel"
	if t.s < 0 and fposmod(_t * 0.13 + i * 0.618, 1.0) < 0.6 or t.s >= 0 and not t.cati and t.evre > 0 and fposmod(_t * 0.11 + i * 0.618, 1.0) < 0.14 \
			and to_local(tasi.siper_yer(t.s)).distance_squared_to(r[1]) < 5.0:
		dur = "dur"      # merdiveni tutan çoğu zaman ayaktadır; siperdeki arada doğrulup bakar, siperi başının üstünde tutan bakmaz (siperi gelmeyen ya da yolda kalan çömelip bekler)
	agi.koy(i, to_global(r[1]), PI + global_rotation.y, dur)


## Koşanın gövdesi (kosu_agi.gd) yana açılırken bastığı yer; yeni sette dolgunun kenarından hendeğe, geçidin yanından alçak sura girilmez
func _kosan_zemini() -> void:
	var o := global_position
	var duz := global_basis.is_equal_approx(Basis.IDENTITY)
	if not duz:
		agi.zemin = func(x: float, z: float) -> float:
			var q := to_local(Vector3(x, 0, z))
			return to_global(Vector3(q.x, ground_y(q.x, q.z), q.z)).y
		return
	agi.zemin = ground_y if o == Vector3.ZERO else func(x: float, z: float) -> float: return ground_y(x - o.x, z - o.z) + o.y
	if not _yeni():
		return
	var g0 := {}
	for g: Dictionary in sur.gecisler():
		if String(g["tur"]) == "dolgu":
			g0 = g
	if g0.is_empty():
		return
	var gx := float(g0["x"]) + o.x
	var yari := float(g0["en"]) * 0.5 - 0.45
	var z0 := sur.hendek_z0() - 2.0 + o.z
	var z1 := sur.hendek_z1() + 0.6 + o.z
	agi.yasak = func(x: float, z: float) -> bool: return z > z0 and z < z1 and absf(x - gx) > yari


## Koşanın t (0..1) evresindeki yeri: eski düz çizgi, yeni sette çoklu çizgi (r[4], boyu r[5])
func _run_pos(r: Array, t: float) -> Vector3:
	if r.size() <= 4:
		return (r[0] as Vector3).lerp(r[1], t)
	var path: Array = r[4]
	var want := clampf(t, 0.0, 1.0) * float(r[5])
	var boy: PackedFloat64Array = r[6]
	for k in path.size() - 1:
		var l := boy[k]
		if want <= l or k == path.size() - 2:
			return (path[k] as Vector3).lerp(path[k + 1], clampf(want / maxf(l, 0.001), 0.0, 1.0))
		want -= l
	return path[path.size() - 1]


## _run_pos(r, t) ile _run_pos(r, t2) tek geçişte (t2 ≥ t: çoğu zaman aynı parçada). Yalnız çoklu çizgi yol (r[4]).
## Döner: t'deki yer; t2'deki yer _run_ileri'de. HIZ: yol başından iki kez taranıyordu
var _run_ileri := Vector3.ZERO
func _run_pos_ileri(r: Array, t: float, t2: float) -> Vector3:
	var path: Array = r[4]
	var boy: PackedFloat64Array = r[6]
	var want := clampf(t, 0.0, 1.0) * float(r[5])
	var want2 := clampf(t2, 0.0, 1.0) * float(r[5])
	var son := path.size() - 2
	var k := 0
	while k < son and want > boy[k]:
		want -= boy[k]
		want2 -= boy[k]
		k += 1
	var p := (path[k] as Vector3).lerp(path[k + 1], clampf(want / maxf(boy[k], 0.001), 0.0, 1.0))
	while k < son and want2 > boy[k]:
		want2 -= boy[k]
		k += 1
	_run_ileri = (path[k] as Vector3).lerp(path[k + 1], clampf(want2 / maxf(boy[k], 0.001), 0.0, 1.0))
	return p


## Koşanın yolunun boyu
func _run_len(r: Array) -> float:
	return (r[0] as Vector3).distance_to(r[1]) if r.size() <= 4 else float(r[5])


## HIZ A5: parça boyları kurulumda bir kez (her koşan için karede iki kez yeniden ölçülüyordu)
static func _parca_boylari(path: Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for k in path.size() - 1:
		out.append((path[k] as Vector3).distance_to(path[k + 1]))
	return out


static func _poly_len(path: Array) -> float:
	var l := 0.0
	for k in path.size() - 1:
		l += (path[k] as Vector3).distance_to(path[k + 1])
	return l


const YerSor := preload("res://scripts/level/yer_sor.gd")
## Surun önündeki arazinin yüksekliği (LandWalls ve SiegeField'in kesiti): karşı duvardan hendeğe atlar (dibi -3),
## iç yamaçtan çıkar, korkuluğun (z 18.8–19.6, 1.4 m) üstünden atlar, sur dibindeki sete (y 0) varır. Gediğin önünde
## korkuluk yıkıktır: molozun dış basamaklarına ve hendeğe dökülen dile (LandWalls.tongue_y) basar.
## Eskiden hendeğin üstünde yer seviyesinde yürüyor, hendek duvarının ve korkuluğun içinden geçiyorlardı; karşı
## duvarın içinden eğik iniyorlardı.
static func ground_y(x: float, z: float) -> float:
	if YerSor.zemin.is_valid():      # surdan başka bir arazi: bölüm kendi zeminini verdi
		return float(YerSor.zemin.call(x, z))
	if SurSet.etkin != null and not SurSet.etkin.eski_mi:
		return SurSet.etkin.zemin_y(x, z)
	return _ground_y_eski(x, z)


## Eski setin (LandWalls) kesiti: bağdaştırıcının eski uygulaması da bunu verir
static func _ground_y_eski(x: float, z: float) -> float:
	if absf(x - LandWalls.BREACH.x) < LandWalls.TONGUE_W * 0.5 and z >= 16.0 and z <= LandWalls.TONGUE_Z1:
		return LandWalls.outside_y(x, z)
	var y := 0.0
	if LandWalls.ditch_filled and z >= 18.4 and z <= 35.8:
		# Dolu hendek: korkuluk dövülmüş, set ile dolgu tek yüzey
		y = LandWalls.fill_y(x, z)
	elif z >= 35.7:
		y = 0.0
	elif z >= 34.8:
		y = -2.9 * pow((35.7 - z) / 0.9, 2.0)      # karşı duvarın (z 35.7–36.3) kenarından hendeğe düşüş
	elif z >= 20.8:
		y = -2.9
	elif z >= 20.3:
		y = lerpf(0.0, -2.9, (z - 20.3) / 0.5)
	elif z >= 19.7:
		y = lerpf(1.45, 0.0, (z - 19.7) / 0.6)
	elif z >= 18.7:
		y = 1.45
	elif z >= 18.4:
		y = lerpf(0.0, 1.45, (z - 18.4) / 0.3)
	# Hendekten çıkan taş rampalar (LandWalls: |x| 38 → 47, z 22,4 ve 33,6, 3,2 m eninde): rampanın altından değil
	# üstünden geçilir (x 42'deki merdivenin tırmananları rampanın içinden yürüyordu)
	if not LandWalls.ditch_filled and absf(x) >= 37.8 and absf(x) <= 47.0 and (absf(z - 22.4) <= 1.85 or absf(z - 33.6) <= 1.85):      # gövde yarıçapı kadar geniş: kenarda duran rampanın yan yüzüne girmesin
		y = maxf(y, lerpf(-2.9, 0.05, (absf(x) - 38.0) / 9.0))
	# Gediğin moloz yamacı ve basamakları (iki yanda korkuluğa kadar uzanır)
	if z < 20.4:
		y = maxf(y, LandWalls.rubble_y(x, z))
	return y


## Koşanların kendisi: _kosan_adim (npc/kosu_agi.gd çağırır)
func _update_runners(_delta: float) -> void:
	_kam = get_viewport().get_camera_3d()
	if agi:
		agi.isle()


## Sura koşanlar [model, silah]: yeniçeri, azap, sipahi karışık. İlk dalga: azaplar ve başıbozuklar (hücumun yarısı aynı kırmızı yeniçeriydi)
const KADRO := [["asker_yeniceri", "kilic_kalkan"], ["azap3a", "mizrak"], ["asker_yeniceri_mavi", "mizrak"], ["sipahi", "mizrak"],
	["azap3c", "mizrak"], ["asker_yeniceri_yesil", "kilic_kalkan"], ["osm_sarikli_er", "mizrak"], ["azap3b", "kilic"]]
const ILK_KADRO := [["azap3a", "mizrak"], ["osm_sarikli_er", "mizrak"], ["azap3b", "kilic"], ["osm_kalpak", "kilic_kalkan"], ["azap3c", "mizrak"]]
var _down := {}           # vurulan koşan: indeks → yerde kalacağı süre
const DOWN_TIME := 3.2
const YATAN_EN := 24
var _yatan := {}          # göz önünde olduğu için yerde yatmayı sürdürenler (en çok YATAN_EN: hücum seyrelmesin)
var _sirada := {}         # yeniden çıkacak ama çıkış yeri göz önünde olanlar
var _kam: Camera3D


## Yer oyuncunun gözü önünde mi (40 m'den yakın ve kadrajda): orada kimse belirmez, kaybolmaz. p bu düğümün koordinatında
func _goz_onunde(p: Vector3, uzak := 40.0) -> bool:
	if _kam == null or not is_instance_valid(_kam):
		return false
	return _goz_kare(p, _kam.global_position, global_transform, uzak)


## _goz_onunde'nin karede çok soranlar için eşi: kameranın (_kam) ve bu düğümün yeri bir kez okunur
func _goz_kare(p: Vector3, goz: Vector3, dunya: Transform3D, uzak := 40.0) -> bool:
	if _kam == null:
		return false
	var g := dunya * p
	var u := goz.distance_to(g)
	return u < 5.0 or (u < uzak and (_kam.is_position_in_frustum(g + Vector3(0, 0.3, 0)) or _kam.is_position_in_frustum(g + Vector3(0, 1.7, 0))))


## Koşanın bir adımı (kosu_agi.gd saniyede on kez sorar). Sura varan ya da okla vurulan düşer, bir süre yatar, sonra arkadan yeniden koşar.
func _kosan_adim(i: int, delta: float) -> void:
	var r: Array = _run[i]
	var tk: Takim = _takimi.get(i)
	if _safta.has(i):
		_safta_dur(i, r, delta)
		return
	if _sirada.has(i):
		if tk != null:
			if tk.k[0] == i:
				_takim_yeniden(tk, delta)
			return
		if tutuluyor and not _izin.has(i) or _goz_onunde(r[0], 24.0 if _izin.has(i) else 40.0):
			return
		_basa_al(i)
	if _down.has(i):
		_kosan_yatan(i, r, delta)
		return
	if tk != null:
		_takim_adim(i, r, tk, delta)
		return
	if _kac_gedik.has(i):
		_kos_geri(i, r, delta)
		return
	var d := maxf(_run_len(r), 1.0)
	var acik := float(agi.serbest(i))
	var t := float(r[3]) + delta * float(r[2]) / d * acik
	# sura/gediğe vardı: savunanlar düşürür (yok olmaz, yerde kalır). Ağızdaki kalabalığa dayanıp kalan da: orada dikilip beklemez
	if t >= 1.0 or acik < 0.05 and (1.0 - t) * d < 2.5:
		t = 1.0
		_down[i] = DOWN_TIME
	r[3] = t
	var p: Vector3
	var on: Vector3
	if r.size() > 4:
		p = _run_pos_ileri(r, t, minf(t + ILERI / d, 1.0))
		on = _run_ileri
	else:
		p = _run_pos(r, t)
		on = p + (r[1] as Vector3) - (r[0] as Vector3)
	agi.koy(i, to_global(p), _kosan_yon(r, p, on), "kos", 0.0, _kosan_ek(r, p, t * d))


## Koşanın bastığı yere eklenen yükseklik (zemini kosu_agi.gd gövdenin yerinden okur). Başlangıçta arkadaki toprak tabyanın/çukurların ardından yükselerek çıkar (birden belirmez);
## eski sette korkuluğun ve hendek kenarının üstünden sıçrar
func _kosan_ek(r: Array, p: Vector3, w: float) -> float:
	var y := 0.0
	if r.size() <= 4 and ((p.z > 18.3 and p.z < 20.9) or (p.z > 35.0 and p.z < 36.5)):
		y += 0.35 * sin(clampf((p.z - 18.3) / 2.6, 0.0, 1.0) * PI)
	if r.size() > 7 and r[7]:      # safından kalkan yerden yükselmez
		return y
	return y - 1.8 * (1.0 - clampf(w / 2.2, 0.0, 1.0))


func _kosan_yon(r: Array, p: Vector3, on: Vector3) -> float:
	var v := on - p
	if Vector2(v.x, v.z).length() < 0.01:
		v = (r[1] as Vector3) - (r[0] as Vector3)
	return atan2(v.x, v.z) + global_rotation.y


func _kosan_yatan(i: int, r: Array, delta: float) -> void:
	var p := to_local(agi.yer(i))      # gövdenin düştüğü yer
	if not agi.dususuyor(i):
		agi.vur(i, fposmod(i * 0.382 + float(r[3]), 1.0) < 0.45)      # kimi göğsünden yer, olduğu yere yıkılır; kimi hızıyla öne savrulur
	var left := float(_down[i]) - delta
	if not agi.yatti(i):
		left = maxf(left, 1.2)
	if left < 0.7:      # oyuncunun gözü önünde gömülmez: bakış çevrilene dek yatar
		if (_yatan.has(i) or _yatan.size() < YATAN_EN) and _goz_onunde(p):
			_yatan[i] = true
			left = 0.7
		elif _yatan.erase(i):
			left = 0.0
	if left <= 0.0:
		_down.erase(i)
		_sirada[i] = true
		agi.gizle(i, true)
		return
	_down[i] = left
	agi.koy(i, to_global(p), 0.0, "dus", _kosan_egim(p, float(agi.yonu(i)) - global_rotation.y), -0.45 * clampf(1.0 - left / 0.7, 0.0, 1.0))


## Yatan, yamacın eğimine yaslanır
func _kosan_egim(p: Vector3, a: float) -> float:
	var y := Vector3(sin(a), 0, cos(a)) * 0.85
	return clampf(atan2(ground_y(p.x - y.x, p.z - y.z) - ground_y(p.x + y.x, p.z + y.z), 1.7), -0.7, 0.7)


const ILERI := 0.4                       # yön, yolun bu kadar ilerisine bakar (m)


## Koşanın t'si
func _ilerleme(i: int) -> float:
	return float(_run[i][3])


# ---------------------------------------------------------------- merdivenler

func _ladders() -> void:
	# Merdiven ayağı korkuluğun (z 18.8–19.6) önündeki sette, dış sur kulelerinin (x 13.5–18.5) dışında. Eskiden ayak
	# korkuluğun içindeydi ve ince direkler uzaktan görünmüyordu: tırmananlar duvarda süzülüyor gibiydi.
	var xs := MERDIVEN_X
	var yer: Array = sur.hucum_merdivenleri(xs, wall_len * 0.45, merdiven_kacin) if _yeni() else []
	if _yeni():
		for e: Dictionary in ek_merdiven:
			yer.append(sur.merdiven_dayama(float(e["x"]), float(e.get("uzat", 0.0))))
	for li in (yer.size() if _yeni() else xs.size()):
		var x: float = float(yer[li]["x"]) if _yeni() else float(xs[li])
		var base := Vector3(x, 0.0, 18.35)
		var top := Vector3(x, 7.7, 16.25)
		if _yeni():
			base = yer[li]["ayak"]
			top = yer[li]["tepe"]
		var l := Node3D.new()
		add_child(l)
		_ladder_nodes.append(l)
		var yv := (top - base).normalized()
		l.transform = Transform3D(Basis(Vector3.RIGHT, yv, Vector3.RIGHT.cross(yv)), base)
		var len := base.distance_to(top)
		Ladder.agac(l, len, Color("8a6440"), 0.68, 0.45, 0.06)
		# Tırmananlar: iki-üç kişi, farklı yüksekliklerde
		var boy := base.distance_to(top)
		for k in 3:
			var s := Soldier.new([Color("7a6448") if ilk_dalga else Color("8a3a2e"), Color("8a5a3a") if ilk_dalga else Color("3e4c68"), Color("6a5a48")][k],
				"stand", (["turban", "azap", "turban"] if ilk_dalga else ["bork", "helmet", "turban"])[k])
			s.set_meta("no_talk", true)
			s.set_meta("climber", true)      # merdivende (altında zemin olmaması doğal)
			add_child(s)
			s.rotation.y = PI
			_climb.append({"node": s, "base": base + Vector3(0, 0, 0.22), "top": top + Vector3(0, 0, 0.3), "t": k * 0.33 + rng.randf() * 0.1,
				"speed": _tirman_hizi(rng.randf_range(0.14, 0.2), boy), "fall": -1.0, "a": 1.0, "i": _climb.size()})
			_es_ekle(_climb.back())


## Kaydı aynı dipten çıkanların listesine koyar ("base" kurulumdan sonra değişmez).
func _es_ekle(c: Dictionary) -> void:
	c["boy"] = (c["base"] as Vector3).distance_to(c["top"])
	for m in _es.size():
		if (_es[m][0]["base"] as Vector3).is_equal_approx(c["base"]):
			c["m"] = m
			_es[m].append(c)
			return
	c["m"] = _es.size()
	_es.append([c])


## G43 TIRMANIŞ TEMPOSU: hız merdivenin oranıydı (0,14-0,2 /sn): 12 m'lik merdivende 1,7-2,4 m/sn, saniyede 5 basamak; kol
## çevrimi 0,35-0,45 sn'ye düşüyor, el basamağı tutmadan öbürüne geçiyordu. İnsan hücumda en çok 1-1,3 m/sn tırmanır
## (kol çevrimi 0,7-0,9 sn). GDERI_TIRMAN0=1: eskisi
static func _tirman_hizi(oran: float, boy: float) -> float:
	if OS.has_environment("GDERI_TIRMAN0"):
		return oran
	return minf(oran, remap(oran, 0.14, 0.2, 1.0, 1.3) / maxf(boy, 0.1))


func _update_climbers(delta: float) -> void:
	var goz := _kam.global_position if _kam else Vector3.INF
	var dunya := global_transform
	for c: Dictionary in _climb:
		var s: Soldier = c["node"]
		if not is_instance_valid(s):
			continue
		# Konum karşılaştırması mantık yeriyle (lp): merdivendeyken gövdeyi tırmanma animasyonu basamaklara oturtur
		var yer: Vector3 = c["lp"] if c.has("lp") else s.position
		var t: float = c["t"]
		var a: float = c["a"]
		_climber_step(c, s, delta, goz, dunya)
		var ca := _tirmanis(c)
		if ca == null:
			c["lp"] = s.position
		# Son güvence: yeni yer aynı merdivendeki birinin içine yaklaştırıyorsa bu kare ilerlemez (yaklaşma, dipte bekleme ve
		# korkuluktan atlama sırasında yan yana gelip iç içe kalıyorlardı)
		if float(c["fall"]) < 0.0 and _too_close(c, c["lp"], yer):
			if ca == null:
				s.position = yer
			c["lp"] = yer
			c["t"] = t
			c["a"] = a


## Tırmananın animasyonu (CLIMB.of'un kayıttaki eşi: her karede düğüm aranmaz); bırakılan animasyon kare sonuna dek geçerlidir
func _tirmanis(c: Dictionary) -> Node:
	var ca: Variant = c.get("ca")
	return ca if is_instance_valid(ca) else null


func _too_close(c: Dictionary, now: Vector3, before: Vector3) -> bool:
	for o: Dictionary in _es[c["m"]]:
		if is_same(o, c) or float(o["fall"]) >= 0.0:
			continue
		var op: Vector3 = o["lp"] if o.has("lp") else (o["node"] as Node3D).position
		if absf(op.y - now.y) > 0.8:
			continue
		var dn := Vector2(op.x - now.x, op.z - now.z).length()
		if dn < 0.55 and dn < Vector2(op.x - before.x, op.z - before.z).length():
			return true
	return false


const YIG := preload("res://scripts/npc/yigilma.gd")
func _climber_step(c: Dictionary, s: Soldier, delta: float, goz: Vector3, dunya: Transform3D) -> void:
	if true:
		var base: Vector3 = c["base"]
		var top: Vector3 = c["top"]
		if float(c["fall"]) >= 0.0:
			# Düşüş: kollar havada, geriye devrilip sur dibine; yerde yatar, sonra toprağa gömülüp gözden çıkar
			var fca := _tirmanis(c)
			if fca:
				fca.release(true, "fall")
				s.position = c.get("lp", s.position)
			if float(c["fall"]) == 0.0:
				YIG.baslat(s, {"dusus": true, "kok": s, "itme": -s.global_basis.z * 1.0, "h": 1.4, "donus": -1.6, "kare": "merdiven", "lod": 30.0, "sure": 1.4})   # bez bebek (scripts/npc/yigilma.gd)
			var f := float(c["fall"]) + delta
			c["fall"] = f
			var bura := s.position
			var gy: float
			if c.get("yz") == bura and SurSet.etkin and int(c["zn"]) == SurSet.etkin.zemin_no and not YerSor.zemin.is_valid():
				gy = c["gy"]      # kıpırdamadan yatıyor, zemin değişmedi
			else:
				gy = ground_y(bura.x, bura.z)
				c["yz"] = bura
				c["zn"] = SurSet.etkin.zemin_no if SurSet.etkin else -1
				c["gy"] = gy
			if bura.y > gy + 0.15:
				if s.rig:
					s.rig.activity = "fall"
				s.set_meta("no_turn", true)   # +z kayarken kendiliğinden yaw 0'a dönüp yüzüstü duvara devrilmesin
				s.rotation.y = PI
				s.position += Vector3(0, -YIG.YERCEKIMI * f * delta, 0.9 * delta)   # yavaş yatay kayma: düşerken dönmesin; bez bebekle aynı ivme (27 m/s² ile bir karede 2,6 m iniyordu)
				s.position.y = maxf(s.position.y, gy + 0.15)
				s.rotation.x = -minf(f * 3.0, 1.4)
				c["lie"] = 0.0
			else:
				if absf(s.rotation.x + PI * 0.5) > 0.000001:
					s.rotation.x = -PI * 0.5
				var lie := float(c.get("lie", 0.0)) + delta
				# Oyuncunun gözü önünde toprağa gömülüp yok olmaz, dibe ışınlanmaz: bakış çevrilene dek yatar (koşanlarla aynı kural)
				if lie > 2.2 and (_goz_kare(bura, goz, dunya) or _goz_kare(_climb_from(c), goz, dunya)):
					lie = 2.2
				c["lie"] = lie
				if lie > 2.2:
					s.position.y = gy + 0.15 - (lie - 2.2) * 0.6
				if lie > 3.0:
					c["fall"] = -1.0
					c["t"] = 0.0
					c["a"] = 0.0
					s.rotation.x = 0.0
					YIG.birak_kisi(s)
					s.remove_meta("no_turn")
					# Hemen hendekteki çıkış yerine: eskiden gömüldüğü yerde dik kalıyordu (çıkış yeri doluysa adım geri
					# alınıyordu); aynı anda düşen ikisi orada iç içe duruyordu (Bölüm 0, VISAUDIT overlap)
					var st := _climb_from(c)
					s.position = Vector3(st.x, ground_y(st.x, st.z), st.z)
			return
		# Yaklaşma: hendekten çıkar, korkuluğun üstünden sete atlar, merdivenin dibine koşar (eskiden dipte belirirdi)
		var a: float = c.get("a", 1.0)
		if a < 1.0:
			# Merdivenin dibi doluysa (biri ilk basamaklarda) dipte bekler: eskiden ikisi aynı basamakta iç içe çıkıyordu
			var na := minf(a + delta * 0.45, 0.92 if _rung_taken(c, 0.0, true) else 1.0)
			var from := _climb_from(c)
			# Sırada bekleyen: öndekinin (merdivene daha yakın olanın) 0,9 m gerisinde durur (dipte üst üste birikiyorlardı)
			if _queue_blocked(c, from.lerp(base, na)):
				na = a
			a = na
			c["a"] = a
			var p := from.lerp(base, a)
			var jump := p.z > 18.3 and p.z < 20.9 and not _yeni()
			p.y = ground_y(p.x, p.z) + (0.7 * sin(clampf((p.z - 18.3) / 2.6, 0.0, 1.0) * PI) if jump else 0.0)    # 0,8 m'lik korkuluğun üstünden (0,35'te bacakları taşın içinden geçiyordu)
			s.position = p
			if s.rig:
				s.rig.activity = "leap" if jump else ("run_a" if fmod(_t * 2.6, 1.0) < 0.5 else "run_b")
			return
		var len: float = c["boy"]
		# Hemen üstündeki tırmanana yetişen bekler (hızları farklı: aynı basamağa varıp iç içe giriyorlardı)
		if not _rung_taken(c, float(c["t"]) * len):
			c["t"] = float(c["t"]) + delta * float(c["speed"])
		var t: float = c["t"]
		if t >= 1.0:
			# Tepeye vardı: savunan mızrakla iter, geri düşer (ışınlanıp yeniden dipte belirmez)
			c["fall"] = 0.0
			var tca := _tirmanis(c)
			if tca:
				tca.release(true, "fall")
			s.position = top
			return
		# Basamak basamak: bir el ve karşı ayak kalkar, gövde bir basamak (0.45 m) yükselir, sonra öbür taraf.
		# Basamak arasındaki duraklama kısa (eskiden her basamakta ~0,6 s durup bekliyor gibiydiler)
		var rung := t * len / 0.45
		var ph := fmod(rung, 1.0)
		var yer := base.lerp(top, (floorf(rung) + smoothstep(0.1, 0.85, ph)) * 0.45 / len)
		c["lp"] = yer
		# Gövde merdivenin üstünde (ortak tırmanma animasyonu): merdivene paralel, eller/ayaklar basamakta. Kameraya yakın
		# olanlar tam sürüm, uzaktakiler ucuz sürüm (IK üç karede bir)
		# HIZ: kökü animasyon aynı karede yerleştirir; burada yalnız bağlanmadan önce konur (bütün iskelet iki kez taşınıyordu)
		var ca := _tirmanis(c)
		if ca == null:
			s.position = yer
			ca = CLIMB.attach(s, null, 0.0, "assault")
			c["ca"] = ca
			var lad: Node3D = _ladder_nodes[0]
			for ln: Node3D in _ladder_nodes:      # bu tırmananın merdiveni: dibi base'in 0,22 m gerisinde
				if ln.position.distance_to(base - Vector3(0, 0, 0.22)) < lad.position.distance_to(base - Vector3(0, 0, 0.22)):
					lad = ln
			var ll := base.distance_to(top)
			ca.set_line(Vector3.ZERO, Vector3(0, ll, 0), Vector3(0, 0, 1), 0.3, 0.45, 0.68, lad)
			ca.blend_from(s.global_position, 0.4)
		# W19 FX-B (26 sipahi/yeniçeri: "el tek karede çeneye", "üst kol tek karede 60-70°"): tırmanma animasyonu sürülen
		# ilerlemeyi (follow_frac(.., true)) kendisi yumuşatır (gövde smoothstep(0, 1, p)); buradaki smoothstep üstüne
		# binince adım 0,75 evrede sıkışıyor, el iki basamağı (0,9 m) 60 fps'te kare başı 0,16-0,19 m (11 m/sn) ile
		# geçiyordu (tests/_fxb/tirman, fx/B olc/tr0). İlerleme doğrusal verilir. GDERI_FXB0=1: eskisi
		var ilr: float = rung if not _fxb0 else floorf(rung) + smoothstep(0.1, 0.85, ph)
		ca.follow_frac(ilr * 0.45 / len, true)
		# Aynı merdivende üstündekine görünüşte 0,8 m'den çok yaklaşmaz (mantık yeri değişmez; yalnız gövde bekler)
		for o: Dictionary in _es[c["m"]]:
			if is_same(o, c) or float(o["fall"]) >= 0.0 or float(o["t"]) <= t:
				continue
			var oca := _tirmanis(o)
			if oca and ca.s > oca.s - 0.8 / 0.45:
				ca.s = maxf(0.0, oca.s - 0.8 / 0.45)
				ca.goal = ca.s
		ca.full = _kam == null or goz.distance_to(dunya * yer) < 30.0
		if t > 0.45 and rng.randf() < delta * 0.08 * intensity:
			c["fall"] = 0.0


## Tırmananın hendekteki çıkış yeri: aynı merdivenin üç tırmananı 0,8 m arayla (aynı yerden çıkıp iç içe girmesinler)
func _climb_from(c: Dictionary) -> Vector3:
	var base: Vector3 = c["base"]
	if _yeni():
		# terasta, merdiven ayağının önünde (parateikhionun içinde)
		if not c.has("cikis"):
			c["cikis"] = Vector3(base.x + 0.8 + float(int(c["i"]) % 3 - 1) * 0.8, sur.teras_y(), minf(base.z + 2.4, sur.teras()["z1"] - 0.6))
		return c["cikis"]
	return Vector3(base.x + 0.8 + float(int(c["i"]) % 3 - 1) * 0.8, 0, 23.5)


## Aynı merdivende, merdiven boyunca at metresinin 1,1 m yukarısına kadar başka bir tırmanan var mı (düşen ve henüz
## merdivene varmamış olan sayılmaz). approach: dipte bekleyen soruyor; dipte biri varsa o da bekler.
func _rung_taken(c: Dictionary, at: float, approach := false) -> bool:
	var len: float = c["boy"]
	for o: Dictionary in _es[c["m"]]:
		if is_same(o, c) or float(o["fall"]) >= 0.0 or float(o.get("a", 1.0)) < 1.0:
			continue
		var d := float(o["t"]) * len - at
		if d < 0.0 or d >= 1.1:
			continue
		# Aynı basamaktaki ikisinden yalnız önce eklenen ilerler, öbürü bekler. Eskiden ya ikisi birbirini kilitleyip
		# dipte iç içe kalıyor ya da (basamağın ortasında) birlikte tırmanıyorlardı (VISAUDIT overlap, 0, 20, 26o)
		if not approach and absf(d) < 0.02 and int(o.get("i", 0)) > int(c.get("i", 0)):
			continue
		return true
	return false


func _queue_blocked(c: Dictionary, to: Vector3) -> bool:
	var base: Vector3 = c["base"]
	for o: Dictionary in _es[c["m"]]:
		if is_same(o, c):
			continue
		if float(o["fall"]) >= 0.0:
			# Düşen: yere yatmışsa üstünden geçilir; düşerken (henüz ayakta, dipte) engeldir (içine yürünüyordu)
			if absf((o["node"] as Node3D).rotation.x) > 0.4:
				continue
		else:
			var oa := float(o.get("a", 1.0))
			var ca := float(c.get("a", 1.0))
			if oa < ca or (oa >= 1.0 and float(o["t"]) * base.distance_to(o["top"] as Vector3) > 1.5):
				continue          # arkadaki ya da merdivende yükselmiş olan engel değil
			if absf(oa - ca) < 0.001 and int(o.get("i", 0)) > int(c.get("i", 0)):
				continue          # aynı anda düşüp aynı yerden yola çıkan ikisi: önce eklenen gider (ikisi de bekleyip iç içe kalıyordu)
		var op: Vector3 = o.get("lp", (o["node"] as Node3D).position)
		if Vector2(op.x - to.x, op.z - to.z).length() < 0.9 and absf(op.y - to.y) < 1.5:
			return true
	return false


# ---------------------------------------------------------------- bataryalar

## Ovadaki yapıyı (ova koordinatı p) sura döndürür: yerinde, gediğe bakan (x · k, z 15). look_at_from_position KÜRESEL konum
## alır: eski sette ova düğümü Assault'un kendisidir (koordinatlar aynı, davranış bit bit eskisi). Yeni sette ova düğümü
## (SurSet.ova_ofs) kaydırılmış: ova koordinatı küresel diye verilince batarya, tabya ve mancınık yeni ovanın 3,55 m üstünde
## (havada) ve 10,6 m önde kuruluyordu (TAŞIMA-6: 37o yürüyüş karesi, sonda SONDA37 tabya y 0,5 ↔ ova −3,58).
func _sura_bak(n: Node3D, p: Vector3, k: float) -> void:
	var hedef := Vector3(p.x * k, 0, 15.0 - (_ova.position.z if _ova != self else 0.0))
	if _ova == self:
		n.look_at_from_position(p, hedef, Vector3.UP)
	else:
		n.look_at_from_position(_ova.to_global(p), _ova.to_global(hedef), Vector3.UP)


func _batteries() -> void:
	var d := Dressing.new(761)
	d.chunk = 160.0
	for gp: Vector3 in gun_spots:
		var g := Node3D.new()
		_ova.add_child(g)
		g.position = gp
		_sura_bak(g, gp, 0.3)
		# ASCI 44: düz kutu kaide, sarı boru top ve kalın düz silindirler yerine kalas döşeme, kızaklı tunç namlu, hasır siper
		# sepetleri, gülle ve barut. Bütün bataryalar tek Dressing'de: parça başına bir çizim
		d.at(gp, g.rotation.y)
		for k in 10:
			var kk := fposmod(k * 0.37 + gp.x * 0.013, 1.0)
			d.kalas(Vector3(3.4 + kk * 0.6, 0.08, 0.6), Vector3((kk - 0.5) * 0.25, 0.03, -2.9 + k * 0.66), WOOD.darkened(0.08 + 0.3 * kk), Vector3(0, (kk - 0.5) * 3.0, 0))
		if d.esya_c("esya_bombard_namlu", Vector3(0, 0.62, -0.8), Vector3(1.75, 1.75, 5.7), Basis(Vector3.UP, PI), {"duz": true}):
			d.esya_c("esya_bombard_kizak", Vector3(0, 0.02, -0.2), Vector3(6.2, 1.35, 2.6), Basis(Vector3.UP, -PI * 0.5), {"duz": true})
		else:
			d.box(Vector3(3.0, 0.8, 6.0), Vector3(0, 0.4, 0), Color("4a3420"))
			d.cyl(0.8, 5.5, Vector3(0, 1.4, -0.8), Color("8c5e26"), Vector3(90, 0, 0), 14)
		for k in 6:
			SiegeField.gabion(d, Vector3([-4.6, -3.3, -2.0, 2.0, 3.3, 4.6][k], 0, -5.7 + (k % 2) * 0.22), 0.6, 1.4, rng.randf_range(0.0, 0.15))
		for k in 6:
			d.esya_c("esya_gulle", Vector3(2.7 + (k % 3) * 0.6, 0.0, 1.5 + (k / 3) * 0.6), Vector3.ONE * 0.58, Basis(Vector3.UP, k * 1.1))
		for k in 3:
			d.esya_c("esya_barut_fici", Vector3(-4.6 + k * 0.74, 0, 2.7 + (k % 2) * 0.3), Vector3(0.68, 0.84, 0.68), Basis(Vector3.UP, k * 2.0))
		d.kalas(Vector3(3.1, 0.07, 0.07), Vector3(2.0, 0.09, 3.6), WOOD, Vector3(0, 14, 0))
		# Çarpışma kutuları (kızak + namlu, sepet sıraları)
		Mutfak.kati(g, Vector3(2.8, 2.2, 6.0), Vector3(0, 1.1, -0.4))
		for sx: float in [-1.0, 1.0]:
			Mutfak.kati(g, Vector3(3.8, 1.4, 1.2), Vector3(sx * 3.3, 0.7, -5.6))
		Mutfak.kati(g, Vector3(2.2, 0.84, 1.0), Vector3(-3.86, 0.42, 2.85))      # barut fıçıları
		Mutfak.kati(g, Vector3(1.8, 0.56, 1.2), Vector3(3.3, 0.28, 1.8))         # gülle yığını
		# Topçular: gerçek asker modelinin kopyası, toplu çizim
		for c in 2:
			var xs: Array = []
			for k in [c, c + 2]:
				xs.append(Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.5, 0.5)), Vector3(-2.2 + (k % 2) * 4.4, 0, 1.0 + (k / 2) * 1.5)))
			var om := Crowd.ottoman([Color("b3262d"), Color("6a4a3a")][c], "bork", "")
			Scenery.solidify(Scenery.scatter(g, om, xs, [], Crowd.mat_for(om)), AABB(Vector3(-0.25, 0.0, -0.22), Vector3(0.5, 1.75, 0.44)), xs, 1.0)
		var m := Node3D.new()
		m.position = Vector3(0, 1.4, -3.9)
		g.add_child(m)
		_guns.append({"node": g, "muzzle": m, "timer": rng.randf_range(2.0, 8.0)})
	d.build(_ova)


var _sustu := false

## Kuşatma susar (akşam, "Sükût!"): bataryalar ve mancınıklar yeni atış yapmaz; kalkmış mancınık kolu yerine iner, havadaki düşer
func sustur(sus := true) -> void:
	_sustu = sus


func _update_guns(delta: float) -> void:
	if _sustu:
		return
	for gd: Dictionary in _guns:
		gd["timer"] = float(gd["timer"]) - delta * intensity
		if float(gd["timer"]) > 0.0:
			continue
		gd["timer"] = rng.randf_range(9.0, 16.0)
		_fire_gun(gd)


func _fire_gun(gd: Dictionary) -> void:
	var m: Node3D = gd["muzzle"]
	var g: Node3D = gd["node"]
	var mp := m.global_position
	var fwd := -g.global_basis.z
	Vfx.explosion(self, mp + fwd * 1.5, 1.3)
	Vfx.dust(self, mp + fwd * 3.0 + Vector3(0, 1.0, 0), 1.2)
	var fl := OmniLight3D.new()
	fl.light_color = Color("ffb060")
	fl.light_energy = 10.0
	fl.omni_range = 50.0
	add_child(fl)
	fl.global_position = mp + fwd * 2.0
	var tw := fl.create_tween()
	tw.tween_property(fl, "light_energy", 0.0, 0.5)
	tw.tween_callback(fl.queue_free)
	var cam := get_viewport().get_camera_3d()
	var dist := cam.global_position.distance_to(mp) if cam else 100.0
	Audio.sfx_at("top", mp, 0.0, rng.randf_range(0.93, 1.0))
	# Gülle yayı: sura (gediğin çevresine) düşer
	var hit := Vector3(clampf(mp.x * 0.35 + rng.randf_range(-12, 12), -wall_len * 0.4, wall_len * 0.4), rng.randf_range(3.0, 7.0), 16.2)
	if _yeni():
		hit = Vector3(hit.x, lerpf(sur.teras_y(), sur.dis_yol_y(), rng.randf_range(0.35, 0.85)), sur.dis_sur_z1() + 0.2)
	hit.x = _away_from_quiet(hit.x)
	var ball := Props.ball(self, 0.32, mp + fwd * 2.0, Color("3c3834"), Vector3.ONE, 12)
	Vfx.iz(ball)
	ball.add_child(UcanIz.new(0.32, true))
	var peak := (mp + hit) * 0.5 + Vector3(0, 10.0, 0)
	var start := ball.global_position
	_ucan.append(ball)
	var tb := ball.create_tween()
	tb.tween_method(func(k: float): ball.global_position = start.lerp(peak, k).lerp(peak.lerp(hit, k), k), 0.0, 1.0, 1.4)
	tb.tween_callback(func():
		preload("res://scripts/level/gulle_izi.gd").tas(self, hit, 0.8)      # taş gülle patlamaz: kırık taş ve kireç tozu (alev topu çıkıyordu)
		for k in 5:
			var st := _kirik_tas(rng.randf_range(0.2, 0.45), hit) if _yeni() else Props.box(self, Vector3.ONE * rng.randf_range(0.2, 0.45), hit, Color("cdbd9e"))
			var v := Vector3(rng.randf_range(-3, 3), rng.randf_range(2, 5), rng.randf_range(2, 6))
			_flying.append([st, v, 2.5])
		Audio.sfx_at("gulle_duvar", hit, -8.0, rng.randf_range(0.90, 1.00))
		_ucan.erase(ball)
		ball.queue_free())


# ---------------------------------------------------------------- kuşatma donanımı

var _trebs: Array = []        # {arm: Node3D, t: float, fire_at: float, fired: bool, tip: Node3D}
var _teams: Array = []        # {root: Node3D, men: [Soldier], from, to, t, speed}


## Mancınıklar (bataryaların gerisinde), merdiven taşıyan takımlar, okçuların önünde kalkan siperleri (pavise),
## bataryaların önünde toprak tabya.
func _equipment() -> void:
	var d := Dressing.new(762)
	d.chunk = 160.0
	var tas: Array = []
	for gp: Vector3 in gun_spots:
		_earthwork(gp, d, tas)
	d.build(_ova)
	Moloz.serp(_ova, tas, rng, "Tas_Tabya")
	# Ordu bloklarının (18 m arayla) arasındaki boşluklarda, iki blok sırası arasında
	var oz := _ova.position.z if _ova != self else 0.0
	for x: float in [-27.0, 27.0, -63.0, 63.0]:
		var p := Vector3(x, 0, keep.end.y - oz + 32.6)
		if not _oblocked(p.x, p.z, 4.0):
			_trebuchet(p)
	_pavises()
	# Merdiven takımları blokların arasındaki geçitlerden iner
	var ts: Array = []
	if _serit.size() == 8:
		for x: float in [-45.0, 45.0]:
			ts.append([x, 62.0])
		for x: float in [-63.0, 63.0, 27.0]:
			ts.append([x, float((_serit[1] as Dictionary)["z"]) - 1.6])
	else:
		var e := keep.end.x
		for x: float in [-e - 18.0, e + 18.0, e + 34.0] + ([] if _sakin else [-e - 1.9, e + 1.9]):
			ts.append([x, 64.0])
	for t: Array in ts:
		if not _oblocked(t[0], 44.0, 1.8) and not _oblocked(t[0], 30.0, 1.8):
			_ladder_team(t[0], t[1])


## Toprak tabya: bataryanın önünde eğimli toprak set, üstünde sepet siperler; toplar arasından ateş eder.
func _earthwork(gp: Vector3, d: Dressing, tas: Array) -> void:
	var g := Node3D.new()
	_ova.add_child(g)
	g.position = gp
	_sura_bak(g, gp, 0.3)
	# (yüzü ovanın kendi toprağı: Zemin; taş yığını dokusu eğimde mermer gibi uzuyordu)
	# ASCI 44: 12 m'lik düz gri kahverengi levhalar ve havada duran düz silindirler yerine yığma toprak: namlunun önü açık
	# (mazgal), iki yanda dalgalı sırtlı set, kanatları geriye kıvrılır; sepetler sırtın üstünde
	var earth := Color("5e4c36")
	d.at(gp, g.rotation.y)
	for side: float in [-1.0, 1.0]:
		var kol := Node3D.new()
		kol.position = Vector3(side * 4.7, 0, -8.1)
		kol.rotation.y = side * deg_to_rad(-9.0)
		g.add_child(kol)
		Moloz.toprak_set(kol, 5.2, 1.75, 2.0, Vector3.ZERO, earth, 31 + int(side) + int(gp.x), false)
		Mutfak.kati(kol, Vector3(6.4, 1.5, 2.6), Vector3(0, 0.75, 0))
		var kan := Node3D.new()
		kan.position = Vector3(side * 8.0, 0, -5.4)
		kan.rotation.y = side * deg_to_rad(-68.0)
		g.add_child(kan)
		Moloz.toprak_set(kan, 3.6, 1.35, 1.5, Vector3.ZERO, earth, 41 + int(side) + int(gp.x), false)
		for t: Node3D in [kol, kan]:
			Zemin.kutu_zemin(t, Color("4a3a2a"))
		Mutfak.kati(kan, Vector3(4.6, 1.2, 2.0), Vector3(0, 0.6, 0))
		for k in 3:
			SiegeField.gabion(d, Vector3(side * (3.1 + k * 1.3), 1.52 - 0.05 * (k % 2), -8.05 + side * 0.0 + k * 0.16), 0.52, 1.05, rng.randf_range(0.0, 0.18))
		for k in 16:
			var q := Vector3(side * rng.randf_range(1.6, 8.6), 0, -8.1 + (-1.0 if k % 3 else 1.0) * rng.randf_range(1.9, 2.7))
			tas.append([gp + Basis(Vector3.UP, g.rotation.y) * q, 0.06 + 0.2 * pow(rng.randf(), 2.0), false])


## Karşı ağırlıklı mancınık: kalın kızaklı taban, iki A ayak, mil; kısa uçta taş dolu sandık, uzun kolda sapan.
## Arada bir kol savrulur, taş sura yay çizer.
func _trebuchet(p: Vector3) -> void:
	var r := Node3D.new()
	_ova.add_child(r)
	r.position = p
	_sura_bak(r, p, 0.4)
	var wood := Color("6b4a2e")
	# ASCI 44: düz kutu kirişler yerine damarlı kalas ve yontma direk; ayaklar tabana oturur, çapraz payandalı
	var kl: Array = []
	var dr: Array = []
	for sx: float in [-1.3, 1.3]:
		kl.append([Mutfak.kalas_xf(Vector3(0.35, 0.35, 6.5), Vector3(sx, 0.18, 0)), wood.darkened(0.15)])
		for sz: float in [-1.0, 1.0]:
			dr.append([Vector3(sx, 0.2, sz * 1.75), Vector3(sx, 5.45, sz * 0.12), 0.15])
		dr.append([Vector3(sx, 2.0, -1.15), Vector3(sx, 2.0, 1.15), 0.09])
		dr.append([Vector3(sx * 1.9, 0.12, 0.0), Vector3(sx, 3.3, 0.0), 0.1])
	for sz: float in [-2.6, 0.0, 2.6]:
		kl.append([Mutfak.kalas_xf(Vector3(3.3, 0.24, 0.3), Vector3(0, 0.44, sz)), wood.darkened(0.1)])
	Mutfak.kalaslar(r, kl)
	Mutfak.direkler(r, dr, Color("7a5a3a"), int(absf(p.x)))
	Props.cyl(r, 0.14, 3.0, Vector3(0, 5.2, 0), Color("3a3634"), Vector3(0, 0, 90), 8)
	var arm := Node3D.new()
	arm.position = Vector3(0, 5.2, 0)
	r.add_child(arm)
	# Kol: uzun ucu +z (geriye, yere yatık dururken), kısa ucu -z (karşı ağırlık)
	Mutfak.direkler(arm, [[Vector3(0, 0, -2.3), Vector3(0, 0, 7.4), 0.17], [Vector3(0.0, 0.2, -2.1), Vector3(0, 0.17, 3.2), 0.11]], Color("8a6642"), 7)
	var cw := Node3D.new()
	cw.position = Vector3(0, 0, -2.0)
	arm.add_child(cw)
	var sn: Array = []      # tahta sandık, ağzında taş ve toprak; iki askıyla kola asılı
	for i in 5:
		var y := -1.76 + i * 0.27
		for s: float in [-1.0, 1.0]:
			sn.append([Mutfak.kalas_xf(Vector3(1.66, 0.25, 0.06), Vector3(0, y, s * 0.68)), Color("5a4028").darkened(0.06 * ((i * 3) % 4))])
			sn.append([Mutfak.kalas_xf(Vector3(0.06, 0.25, 1.36), Vector3(s * 0.78, y, 0)), Color("5a4028").darkened(0.05 * ((i * 2) % 5))])
	for s: float in [-1.0, 1.0]:
		sn.append([Mutfak.kalas_xf(Vector3(0.1, 1.9, 0.12), Vector3(s * 0.88, -0.92, 0)), Color("4a3422")])
	Mutfak.kalaslar(cw, sn)
	Moloz.dolgu(cw, Vector3(0, -0.62, 0), 0.8, 0.22, Color("7d7466"), 16, 5)
	var tip := Node3D.new()
	tip.position = Vector3(0, 0, 7.3)
	arm.add_child(tip)
	EsyaModel.gulle(Props.ball(tip, 0.28, Vector3.ZERO, Color("8a8478"), Vector3.ONE, 6))
	arm.rotation.x = 0.72
	cw.rotation.x = -0.72
	# Mancınıkçılar: çıkrık başında
	var xs: Array = []
	for k in 4:
		xs.append(Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.6, 0.6)), Vector3(-1.9 + (k % 2) * 3.8, 0, 2.2 + (k / 2) * 1.6)))
	var om := Crowd.ottoman(Color("6a5a48"), "turban", "", "", "osmanli_isci")
	Scenery.solidify(Scenery.scatter(r, om, xs, [], Crowd.mat_for(om)), AABB(Vector3(-0.25, 0.0, -0.22), Vector3(0.5, 1.75, 0.44)), xs, 1.0)
	# İskelet katı: iki A ayak (yan payandalarıyla) ve kızak tabanı; ortasındaki sandık da içinde
	Mutfak.kati(r, Vector3(3.3, 0.6, 6.5), Vector3(0, 0.3, 0))
	Mutfak.kati(r, Vector3(3.6, 3.2, 3.4), Vector3(0, 1.6, 0))
	_trebs.append({"arm": arm, "cw": cw, "tip": tip, "t": 0.0, "wait": rng.randf_range(4.0, 14.0), "fired": false})


func _update_trebuchets(delta: float) -> void:
	for tr: Dictionary in _trebs:
		var arm: Node3D = tr["arm"]
		var cw: Node3D = tr["cw"]
		if float(tr["wait"]) > 0.0:
			if not _sustu:
				tr["wait"] = float(tr["wait"]) - delta * intensity
			continue
		tr["t"] = float(tr["t"]) + delta
		var t: float = tr["t"]
		if t < 0.9:
			# Savruluş: karşı ağırlık düşer, kol öne ve yukarı döner
			var k := ease(t / 0.9, 2.2)
			arm.rotation.x = lerpf(0.72, -2.3, k)
			if not tr["fired"] and arm.rotation.x < -1.35:
				tr["fired"] = true
				_lob((tr["tip"] as Node3D).global_position)
		elif t < 7.5:
			# Geri sarılır (çıkrık): kol ağır ağır yere iner
			arm.rotation.x = lerpf(-2.3, 0.72, smoothstep(0.9, 7.5, t))
		else:
			tr["t"] = 0.0
			tr["fired"] = false
			tr["wait"] = rng.randf_range(10.0, 18.0)
		cw.rotation.x = -arm.rotation.x


## Sessiz kuşak (fragman/sinematik: kameranın önüne gülle ve taş tozu düşmesin): quiet_x çevresindeki isabet kaydırılır.
## Oyuncu surun üstünde dövüşürken de (26'nın ilk dalgası, merdiven başı) gülle ve mancınık taşı tam yanına değil birkaç
## metre ötesine iner: taş tozu bulutu mazgalı ve rakibi saniyelerce kapatıyordu.
var quiet_x := INF
const QUIET_R := 12.0
const NEAR_R := 7.0


func _away_from_quiet(x: float) -> float:
	if quiet_x != INF and absf(x - quiet_x) < QUIET_R:
		x = quiet_x + (QUIET_R if x >= quiet_x else -QUIET_R) * 1.2
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		var c := to_local(cam.global_position)
		if c.y > 4.0 and c.z > 8.0 and c.z < 22.0 and absf(x - c.x) < NEAR_R:
			x = c.x + (NEAR_R if x >= c.x else -NEAR_R) * 1.2
	return x


## Mancınık taşı: yüksek yay, sura ya da surun ardına düşer, toz ve kırık taş.
func _lob(from: Vector3) -> void:
	var hit := Vector3(clampf(from.x * 0.5 + rng.randf_range(-10, 10), -wall_len * 0.4, wall_len * 0.4), rng.randf_range(4.0, 9.0), rng.randf_range(12.0, 16.2))
	hit.x = _away_from_quiet(hit.x)
	if _yeni():
		hit = _lob_yeri(hit.x)
	var stone := Props.ball(self, 0.38, from, Color("5c564c"), Vector3(1.15, 0.85, 1.0), 7)
	Vfx.iz(stone)
	stone.add_child(UcanIz.new(0.36))
	var peak := (from + hit) * 0.5 + Vector3(0, 28.0, 0)
	_ucan.append(stone)
	var tb := stone.create_tween()
	tb.tween_method(func(k: float):
		stone.global_position = from.lerp(peak, k).lerp(peak.lerp(hit, k), k)
		stone.rotation = Vector3(k * 11.0, k * 4.0, 0), 0.0, 1.0, 2.6)
	tb.tween_callback(func():
		Vfx.dust(self, hit, 1.6)
		for k in 4:
			var st := _kirik_tas(rng.randf_range(0.2, 0.4), hit) if _yeni() else Props.box(self, Vector3.ONE * rng.randf_range(0.2, 0.4), hit, Color("cdbd9e"))
			_flying.append([st, Vector3(rng.randf_range(-3, 3), rng.randf_range(2, 5), rng.randf_range(1, 5)), 2.5])
		Audio.sfx_at("gulle_duvar", hit, -10.0, rng.randf_range(0.82, 0.90))
		_ucan.erase(stone)
		stone.queue_free())


## TAŞIMA-7 (yalnız yeni set): mancınık taşının düştüğü yer GERÇEK bir yüzeyde. Eski kesitteki rastgele yer (y 4–9, z 12–16,2:
## eski dış sur 14–16, 8 m) yeni sette ya surun gövdesinin içine ya peribolosun 4–9 m üstüne, havaya düşüyordu: toz bulutu
## (Vfx.dust, 8 dilimli beyaz küre) ve kırık taşlar havada belirip saçılıyordu (37o an_04'ün sağ üstündeki "havada beyaz
## altıgen" ve sol üstteki küçük turuncu "kutu", docs/_kanit_ist2_tasima7 §1). Aynı anlam ("sura ya da surun ardına"): dış
## surun ova yüzü (yarısı), sur yolunun taşı (gedik ve kule dışında), peribolosun toprağı (surun ardı).
func _lob_yeri(x: float) -> Vector3:
	var r := rng.randf()
	if r < 0.5 or (r < 0.8 and not sur.dis_yol_bos(x)):
		var y := lerpf(sur.teras_y(), sur.dis_yol_y(), rng.randf_range(0.35, 0.9))
		var z := sur.dis_sur_z1() + 0.15
		if absf(x) < sur.gedik_bosluk():
			z = sur.dis_sur_z1() + rng.randf_range(0.0, 2.0)
			y = sur.zemin_y(x, z)
		return Vector3(x, y, z)
	if r < 0.8:
		return Vector3(x, sur.dis_yol_y(), lerpf(sur.dis_sur_z0(), sur.dis_sur_z1(), rng.randf_range(0.3, 0.7)))
	var zp := sur.dis_sur_z0() - rng.randf_range(1.5, 4.0)
	return sur.on_rubble(Vector3(x, 0.0, zp))


## Kırık taş (yeni set; kutu değil): düzensiz, yassı bir kaya parçası
func _kirik_tas(boy: float, at: Vector3) -> Node3D:
	var st := Props.ball(self, boy * 0.5, at, Color("cdbd9e").darkened(rng.randf_range(0.0, 0.25)),
		Vector3(rng.randf_range(1.0, 1.4), rng.randf_range(0.55, 0.8), rng.randf_range(0.8, 1.2)), 5)
	st.rotation = Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))
	return st


## Pavise (kalkan siper): hendeğin ötesinde, okçu sıralarının önünde, arkası payandalı büyük tahta kalkanlar;
## arkalarında diz çökmüş Osmanlı okçuları.
## TUR-13: kutu levha + kutu kenar yerine pavez_ag (kalın tahtalar, kavisli, pahlı, boyalı yüz, kuşaklı arka, dayanak ayağı);
## renk başına tek MultiMesh (az çizim). Yer, eğim, okçular ve rng sırası aynı. Kalkanlar katı (içlerinden geçiliyordu).
func _pavises() -> void:
	var archers: Array = []
	var xfs := {}
	var x := -wall_len * 0.47
	while x < wall_len * 0.47:
		var z := _pavez_z(x)
		# Geçitlerin ağzı ve sancak dipleri açık (koşanlar ve merdiven takımları siperin içinden geçiyordu)
		if _serit.any(func(s: Dictionary) -> bool: return absf(float(s["x"]) - x) < 1.9) \
				or _sancak_yer.any(func(q: Vector3) -> bool: return absf(q.x - x) < 0.9 and absf(q.z - z) < 1.6):
			x += 0.8
			continue
		if not _oblocked(x, z, 1.0) and absf(x) > live_span:
			var col: Color = [Color("7a5634"), Color("6b4a2e"), Color("8a3a2e"), Color("3e5238")][int(absf(x) * 7.0) % 4]
			var k := col.to_html()
			if not xfs.has(k):
				xfs[k] = [col, []]
			(xfs[k][1] as Array).append(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12.0)), Vector3(x, 0.0, z)))
			if rng.randf() < 0.55:
				archers.append([Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.2, 0.2)), Vector3(x + rng.randf_range(-0.3, 0.3), 0, z + 1.0)),
					{"side": "O", "coat": [Color("7a6448"), Color("6a5a48"), Color("a89878")][rng.randi() % 3], "hat": "turban", "arm": "bow", "pose": "sit_ground" if rng.randf() < 0.3 else ""}])
		x += rng.randf_range(2.6, 4.2)
	for k in xfs:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pavez_ag(1.1, 1.7, 0.1, xfs[k][0], -12.0)
		var lst: Array = xfs[k][1]
		mm.instance_count = lst.size()
		for i in lst.size():
			mm.set_instance_transform(i, lst[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Ahsap_Pavez"
		mmi.multimesh = mm
		mmi.material_override = IstSurlarKapi.kanat_mat()      # TUR-14: köşe rengi × ahşap damarı (Dressing gibi toon + dış çizgi)
		_ova.add_child(mmi)
		Scenery.solidify(mmi, AABB(Vector3(-0.55, 0.0, -0.12), Vector3(1.1, 1.7, 0.24)), lst, 1.0)
	Crowd.place(_ova, archers, true, true, null, "saf")


static var _pavez_cache := {}

## TUR-13 PAVEZ (büyük ahşap kalkan siper) görünüşü; KUTU DEĞİL. Yerel: alt kenarın ortası (0,0,0), ön yüz −z, boy +y.
## Beş kalın dikey tahta (aralarında 7 mm derz, her tahta kendi tonu ve boyu ±1,5 cm), ön yüz enine kavisli (ortada 4 cm
## öne şişkin), tahta kenarları pahlı (1,5 cm), üst ön kenarı pahlı; ön yüz boyalı (taban boya, ortada soluk enine
## şerit, dipte kir), arkada iki enine kuşak (tahtaları bağlayan kalas, demir çivili), arkadan inen
## dayanak ayağı (altıgen kesitli sırık; egim_deg ile yatık kurulduğunda ucu zemine, y 0) ve altta iki demir uç.
## kal: tahta kalınlığı. Köşe renkli tek ağ (Dressing malzemesi: toon + dış çizgi).
static func pavez_ag(en: float, boy: float, kal: float, boya: Color, egim_deg: float) -> ArrayMesh:
	var key := "%.2f|%.2f|%.2f|%s|%.1f" % [en, boy, kal, boya.to_html(), egim_deg]
	if _pavez_cache.has(key):
		return _pavez_cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		var nrm := (b - a).cross(c - a)
		if nrm.length_squared() < 1e-12:
			return
		nrm = nrm.normalized()
		for v: Vector3 in [a, c, b]:
			st.set_color(col)
			st.set_normal(-nrm)
			st.add_vertex(v)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, dis: Vector3, col: Color) -> void:
		# dis: dışa bakan yaklaşık yön (sarım ona göre)
		var nrm := (b - a).cross(d - a)
		if nrm.dot(dis) < 0.0:
			tri.call(a, d, c, col)
			tri.call(a, c, b, col)
		else:
			tri.call(a, b, c, col)
			tri.call(a, c, d, col)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var ahsap := Color("7a5a3c")
	var acik := Color("a8915f") if boya.get_luminance() < 0.45 else Color("4a3422")   # soluk aşı/koyu şerit (saf beyaz yok)
	# TUR-14 ("30o pavez düz levha"): tahta eni gerçek ölçü (≈ 22–26 cm; eskisi 2,6 m'lik pavezde 52 cm), ön yüzde boyalı
	# HAM DERİ kaplama (kenarlarda 6–7 cm tahta açıkta; deri tahtadan 6 mm kalkık, kenarı kıvrık koyu), deri kenarında çivi
	# sırası (dövme baş), tahtada damar (malzeme: IstSurlarKapi.kanat_mat — köşe rengi × damar dokusu, toon + dış çizgi)
	var n := maxi(5, int(round(en / 0.24)))
	var derz := 0.007
	var pah := 0.015
	var bw := (en - derz * (n - 1)) / n
	var zf := func(xx: float) -> float:
		var u := xx / (en * 0.5)
		return -kal * 0.5 - 0.04 * (1.0 - u * u)
	for i in n:
		var xa := -en * 0.5 + i * (bw + derz)
		var xb := xa + bw
		var yt := boy + rng.randf_range(-0.015, 0.015)
		var y0 := 0.02
		var tv := rng.randf_range(0.88, 1.06)
		var c_on := Color(boya.r * tv, boya.g * tv, boya.b * tv)
		var c_ah := Color(ahsap.r * tv, ahsap.g * tv, ahsap.b * tv)
		var xs := [xa + pah, (xa + xb) * 0.5, xb - pah]
		# ön yüz: 3 dilim yükseklik (boya / arma şeridi / boya), 2 dilim enine (kavis)
		# tahtanın ön yüzü: çıplak ahşap (deri kaplamanın altında kalan kısım da; deri ayrı yüz olarak önde)
		for j in 2:
			var x0: float = xs[j]
			var x1: float = xs[j + 1]
			quad.call(Vector3(x0, y0, zf.call(x0)), Vector3(x1, y0, zf.call(x1)), Vector3(x1, yt - pah, zf.call(x1)),
				Vector3(x0, yt - pah, zf.call(x0)), Vector3(0, 0, -1), c_ah)
		# pah yüzleri (ön kenarlar ve üst ön kenar), yan yüzler, arka, üst
		var zb := kal * 0.5
		for sx: float in [-1.0, 1.0]:
			var xe: float = xa if sx < 0.0 else xb
			var xp: float = xs[0] if sx < 0.0 else xs[2]
			quad.call(Vector3(xp, y0, zf.call(xp)), Vector3(xe, y0, zf.call(xe) + pah), Vector3(xe, yt - pah, zf.call(xe) + pah),
				Vector3(xp, yt - pah, zf.call(xp)), Vector3(sx, 0, -1), c_on.darkened(0.12))
			quad.call(Vector3(xe, y0, zf.call(xe) + pah), Vector3(xe, y0, zb), Vector3(xe, yt, zb), Vector3(xe, yt - pah * 0.3, zf.call(xe) + pah),
				Vector3(sx, 0, 0), c_ah.darkened(0.2))
		for j in 2:
			var x0: float = xs[j]
			var x1: float = xs[j + 1]
			quad.call(Vector3(x0, yt - pah, zf.call(x0)), Vector3(x1, yt - pah, zf.call(x1)), Vector3(x1, yt, zf.call(x1) + pah),
				Vector3(x0, yt, zf.call(x0) + pah), Vector3(0, 1, -1), c_on.darkened(0.06))
		quad.call(Vector3(xa, yt, zf.call(xa) + pah), Vector3(xb, yt, zf.call(xb) + pah), Vector3(xb, yt, zb), Vector3(xa, yt, zb), Vector3.UP, c_ah.darkened(0.05))
		quad.call(Vector3(xa, y0, zb), Vector3(xb, y0, zb), Vector3(xb, yt, zb), Vector3(xa, yt, zb), Vector3.BACK, c_ah)
		quad.call(Vector3(xa, y0, zf.call(xa)), Vector3(xb, y0, zf.call(xb)), Vector3(xb, y0, zb), Vector3(xa, y0, zb), Vector3.DOWN, c_ah.darkened(0.3))
	# ---- ham deri kaplama: boyalı (taban boya, ortada soluk enine şerit, dipte kir), tahtanın kavsini izler (6 mm önde),
	# kenarı kıvrık ve koyu (2,5 cm), kenar boyunca çivi başları (≈ 14 cm arayla)
	var dk := 0.065
	var dx0 := -en * 0.5 + dk
	var dx1 := en * 0.5 - dk
	var dy0 := 0.12
	var dy1 := boy - 0.1
	var zd := func(xx: float) -> float: return zf.call(xx) - 0.006
	var nxs := maxi(2, int(ceil((dx1 - dx0) / 0.2)))
	var deri_bant := [[dy0, boy * 0.52, boya], [boy * 0.52, boy * 0.66, acik], [boy * 0.66, dy1, boya]]
	for j in nxs:
		var xa2 := lerpf(dx0, dx1, float(j) / nxs)
		var xb2 := lerpf(dx0, dx1, float(j + 1) / nxs)
		var hv := rng.randf_range(0.93, 1.04)
		for bnt: Array in deri_bant:
			var cc: Color = (bnt[2] as Color) * hv
			cc.a = 1.0
			if bnt[0] < 0.2:
				cc = cc.darkened(0.1)                # dipte çamur/kir
			quad.call(Vector3(xa2, bnt[0], zd.call(xa2)), Vector3(xb2, bnt[0], zd.call(xb2)), Vector3(xb2, bnt[1], zd.call(xb2)),
				Vector3(xa2, bnt[1], zd.call(xa2)), Vector3(0, 0, -1), cc)
	# kıvrık kenar (koyu deri şerit, 2,5 cm, 1 cm kalkık) dört yanda
	var kd := Color(0.27, 0.2, 0.14)
	var kk := 0.025
	for j in nxs:
		var xa3 := lerpf(dx0, dx1, float(j) / nxs)
		var xb3 := lerpf(dx0, dx1, float(j + 1) / nxs)
		for yy: Array in [[dy0, dy0 + kk], [dy1 - kk, dy1]]:
			quad.call(Vector3(xa3, yy[0], zd.call(xa3) - 0.004), Vector3(xb3, yy[0], zd.call(xb3) - 0.004),
				Vector3(xb3, yy[1], zd.call(xb3) - 0.004), Vector3(xa3, yy[1], zd.call(xa3) - 0.004), Vector3(0, 0, -1), kd)
	for xx: Array in [[dx0, dx0 + kk], [dx1 - kk, dx1]]:
		quad.call(Vector3(xx[0], dy0, zd.call(xx[0]) - 0.004), Vector3(xx[1], dy0, zd.call(xx[1]) - 0.004),
			Vector3(xx[1], dy1, zd.call(xx[1]) - 0.004), Vector3(xx[0], dy1, zd.call(xx[0]) - 0.004), Vector3(0, 0, -1), kd)
	# çivi başları (dört yüzlü piramit) kenar boyunca
	var civi := func(c: Vector3) -> void:
		var hw := 0.013
		var a := c + Vector3(-hw, -hw, 0)
		var b := c + Vector3(hw, -hw, 0)
		var d := c + Vector3(hw, hw, 0)
		var e := c + Vector3(-hw, hw, 0)
		var t := c + Vector3(0, 0, -0.012)
		var cn := Color("3a3634")
		tri.call(a, b, t, cn)
		tri.call(b, d, t, cn)
		tri.call(d, e, t, cn)
		tri.call(e, a, t, cn)
	var ncx := maxi(2, int(round((dx1 - dx0) / 0.14)))
	for j in ncx + 1:
		var xc2 := lerpf(dx0 + kk * 0.5, dx1 - kk * 0.5, float(j) / ncx)
		for yc: float in [dy0 + kk * 0.5, dy1 - kk * 0.5]:
			civi.call(Vector3(xc2, yc, zd.call(xc2) - 0.008))
	var ncy := maxi(2, int(round((dy1 - dy0) / 0.14)))
	for j in range(1, ncy):
		var yc2 := lerpf(dy0, dy1, float(j) / ncy)
		for xc3: float in [dx0 + kk * 0.5, dx1 - kk * 0.5]:
			civi.call(Vector3(xc3, yc2, zd.call(xc3) - 0.008))
	# arka kuşaklar (enine kalas, 9 × 4 cm) ve çivi başları
	var kus := ahsap.darkened(0.2)
	for yk: float in [boy * 0.22, boy * 0.78]:
		var z0 := kal * 0.5
		var z1 := z0 + 0.04
		var xa := -en * 0.5 + 0.04
		var xb := en * 0.5 - 0.04
		quad.call(Vector3(xa, yk - 0.045, z1), Vector3(xb, yk - 0.045, z1), Vector3(xb, yk + 0.045, z1), Vector3(xa, yk + 0.045, z1), Vector3.BACK, kus)
		quad.call(Vector3(xa, yk + 0.045, z0), Vector3(xb, yk + 0.045, z0), Vector3(xb, yk + 0.045, z1), Vector3(xa, yk + 0.045, z1), Vector3.UP, kus.lightened(0.05))
		quad.call(Vector3(xa, yk - 0.045, z0), Vector3(xb, yk - 0.045, z0), Vector3(xb, yk - 0.045, z1), Vector3(xa, yk - 0.045, z1), Vector3.DOWN, kus.darkened(0.2))
		for sx: float in [-1.0, 1.0]:
			var xe: float = xa if sx < 0.0 else xb
			quad.call(Vector3(xe, yk - 0.045, z0), Vector3(xe, yk + 0.045, z0), Vector3(xe, yk + 0.045, z1), Vector3(xe, yk - 0.045, z1), Vector3(sx, 0, 0), kus.darkened(0.1))
	# dayanak ayağı: tahtanın arkasında boy × 0,72'den zemine (egim ile kurulunca ucu y 0'da, 0,75 m geride)
	var R := Basis(Vector3.RIGHT, deg_to_rad(egim_deg))
	var ust := Vector3(0.0, boy * 0.72, kal * 0.5 + 0.04)
	var ust_d := R * ust
	var alt := R.inverse() * Vector3(0.0, 0.0, ust_d.z + 0.75)
	var eks := (alt - ust).normalized()
	var u1 := eks.cross(Vector3.RIGHT).normalized()
	var u2 := eks.cross(u1).normalized()
	var r := 0.028
	for k in 6:
		var a0 := TAU * k / 6.0
		var a1 := TAU * (k + 1) / 6.0
		var o0 := (u1 * cos(a0) + u2 * sin(a0)) * r
		var o1 := (u1 * cos(a1) + u2 * sin(a1)) * r
		var om := (u1 * cos((a0 + a1) * 0.5) + u2 * sin((a0 + a1) * 0.5))
		quad.call(ust + o0, ust + o1, alt + o1, alt + o0, om, kus.lightened(0.04 * (k % 2)))
	# altta iki demir uç (zemine batan kısa sivri ayak: tahtanın alt kenarında)
	for sx: float in [-0.32, 0.32]:
		var xc := sx * en
		var a := Vector3(xc - 0.03, 0.03, -0.01)
		var b := Vector3(xc + 0.03, 0.03, -0.01)
		var c := Vector3(xc, -0.12, 0.0)
		var d := Vector3(xc, 0.03, 0.04)
		tri.call(a, b, c, Color("3a3634"))
		tri.call(b, d, c, Color("3a3634"))
		tri.call(d, a, c, Color("3a3634"))
	var am := st.commit()
	_pavez_cache[key] = am
	return am


## Merdiven taşıyan takım: üç asker omuzlarında uzun merdiveni blokların arasından hendeğin kıyısına taşır, orada bekler.
## İki uç da gözden uzaksa arkadan yeniden gelir; göz önündeyse merdiveni alıp geldiği yoldan geri döner (kimse belirip
## kaybolmaz: eskiden yerden yükselerek çıkıyor, yolun sonunda bir karede siliniyorlardı).
func _ladder_team(x: float, z0: float) -> void:
	var root := Node3D.new()
	_ova.add_child(root)
	var lad := Node3D.new()
	root.add_child(lad)
	Ladder.yatik(lad, 7.2, Color("8a6440"), 0.6, 0.48)
	var men: Array = []
	for k in 3:
		var s := Soldier.new([Color("7a6448") if ilk_dalga else Color("d8cfb8"), Color("6a5a48"), Color("8a3a2e")][k], "stand",
			(["turban", "turban", "azap"] if ilk_dalga else ["bork", "turban", "bork"])[k])
		s.set_meta("no_talk", true)
		s.set_meta("shoulder_load", true)
		root.add_child(s)
		s.rig.activity = "carry"
		men.append(s)
	var from := Vector3(x + rng.randf_range(-0.3, 0.3), 0, z0)
	# Yeni sette hendek 6 m: öndeki adam hendeğin kıyısında durur. Eski sette hendeğin dibine iner
	var to_z := 25.4 if not _yeni() else 39.4
	_teams.append({"root": root, "lad": lad, "men": men, "from": from, "to": Vector3(x, 0, to_z), "t": rng.randf(), "speed": rng.randf_range(2.2, 2.8),
		"yon": 1.0, "dur": 0.0, "aci": 0.0})


func _update_teams(delta: float) -> void:
	# Açık ovada zemin sabit (_oy'nin verdiğinin aynısı): her ayak için sorulmaz
	var ss: SurSet = null
	if _ova != self and SurSet.etkin and not SurSet.etkin.eski_mi and not YerSor.zemin.is_valid():
		ss = SurSet.etkin
	var kay := _oz()
	var duz := ss.duz_ova_z0() if ss else INF
	var ova := ss.ova_y() - _ova.position.y if ss else 0.0
	for tm: Dictionary in _teams:
		var from: Vector3 = tm["from"]
		var to: Vector3 = tm["to"]
		var yon: float = tm["yon"]
		if float(tm["dur"]) > 0.0:
			tm["dur"] = float(tm["dur"]) - delta
			if float(tm["dur"]) <= 0.0:
				var oz := Vector3(0, 0, _oz())
				# 90 m: açık ovada üç adam ve 7 m'lik merdiven 45 m'den de seçiliyor, bir karede yok oluyordu (26o)
				if yon > 0.0 and not _goz_onunde(to + oz + Vector3(0, _ova.position.y if _ova != self else 0.0, 0), 90.0) \
						and not _goz_onunde(from + oz + Vector3(0, _ova.position.y if _ova != self else 0.0, 0), 90.0):
					tm["t"] = 0.0
				else:
					tm["yon"] = -yon
		elif absf(float(tm["aci"]) - (0.0 if yon > 0.0 else PI)) < 0.4:
			tm["t"] = clampf(float(tm["t"]) + yon * delta * float(tm["speed"]) / maxf(from.distance_to(to), 1.0), 0.0, 1.0)
			if float(tm["t"]) == (1.0 if yon > 0.0 else 0.0):
				tm["dur"] = rng.randf_range(4.0, 8.0) if yon > 0.0 else rng.randf_range(1.5, 3.0)
		tm["aci"] = move_toward(float(tm["aci"]), 0.0 if float(tm["yon"]) > 0.0 else PI, delta * 2.4)
		var c := from.lerp(to, float(tm["t"]))
		var fwd := (to - from).normalized()
		var yaw := atan2(fwd.x, fwd.z) + float(tm["aci"])
		var side := Vector3(cos(yaw), 0, -sin(yaw))
		var men: Array = tm["men"]
		for k in men.size():
			var s: Soldier = men[k]
			var p := c + fwd * (2.4 - k * 2.4)
			p.y = ova if p.z + kay > duz else _oy(p.x, p.z)
			# HIZ: her yazış adamın bütün iskeletini tazeler; aynı değer yazılmaz
			if s.position != p:
				s.position = p
			if absf(s.rotation.y - yaw) > 0.000001:
				s.rotation.y = yaw
			# Karşı duvardan hendeğe atlayışta (ground_y'nin z 34,8–35,7 düşüşü) ayağının altında zemin yoktur: havadadır.
			# İşaretsizken görsel denetim (hud._ground_audit) onu havada kalmış sayıyordu (yalnız CI'da, rastgele anda)
			if p.z > 34.8 and p.z < 35.7 and not LandWalls.ditch_filled and not _yeni():
				s.set_meta("airborne", true)
			elif s.has_meta("airborne"):
				s.remove_meta("airborne")
		var lad: Node3D = tm["lad"]
		var front := c + fwd * 2.4
		var back := c - fwd * 2.4
		var kalk := 0.45 * sin(float(tm["aci"]))      # dönerken merdiven başların üstünden öbür omza geçer
		front.y = (ova if front.z + kay > duz else _oy(front.x, front.z)) + 1.5 + kalk
		back.y = (ova if back.z + kay > duz else _oy(back.x, back.z)) + 1.5 + kalk
		if tm.get("on") == front and tm.get("ar") == back and tm["ya"] == yaw:      # duruyor
			continue
		tm["ya"] = yaw
		tm["on"] = front
		tm["ar"] = back
		if _ova == self:
			lad.global_position = (front + back) * 0.5 + side * 0.36
		else:
			lad.position = (front + back) * 0.5 + side * 0.36
		lad.look_at(lad.global_position + (front - back), Vector3.UP)


# ---------------------------------------------------------------- savunanlar ve oklar

func _defenders() -> void:
	var xf: Array = []
	var cols: Array = []
	var x := -wall_len * 0.5
	while x < wall_len * 0.5:
		# Dış kuleler (x ±16, 5 m genişlik) içine asker konmaz (kule duvarından kol, kafa taşıyordu). Gediğin kırık
		# kenarı (x ±3,5..6,5) basamaklı: surun tam boylu üstü ±7,2'de başlar (eskiden ±5'te duranlar boşlukta kalıyordu)
		if _yeni():
			var xj := x + rng.randf_range(-0.4, 0.4)
			if absf(xj) > maxf(sur.gedik_bosluk() + 1.1, live_span) and sur.dis_yol_bos(xj):
				xf.append(Transform3D(Basis.IDENTITY, Vector3(xj, sur.dis_yol_y(), sur.dis_yol_on_z() - 0.1)))
				cols.append([Color("7a2a24"), Color("5a4a3a"), Color("3a4a6a")][rng.randi() % 3])
		elif absf(x) > maxf(LandWalls.BREACH_W * 0.5 + LandWalls.EDGE_W + 1.1, live_span) and absf(absf(x) - 16.0) > 3.4:
			xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE), Vector3(x + rng.randf_range(-0.4, 0.4), 8.0, 15.2)))
			cols.append([Color("7a2a24"), Color("5a4a3a"), Color("3a4a6a")][rng.randi() % 3])
		x += rng.randf_range(1.6, 3.2)
	# İç sur (yüksek) üstünde de
	x = -wall_len * 0.5
	while x < wall_len * 0.5:
		if _yeni():
			if sur.ic_yol_bos(x):
				xf.append(Transform3D(Basis.IDENTITY, Vector3(x, sur.ic_yol_y(), sur.ic_yol_z())))
				cols.append([Color("7a2a24"), Color("5a4a3a")][rng.randi() % 2])
		elif absf(absf(x) - 24.0) > 5.2:
			xf.append(Transform3D(Basis.IDENTITY, Vector3(x, 12.0, -1.8)))
			cols.append([Color("7a2a24"), Color("5a4a3a")][rng.randi() % 2])
		x += rng.randf_range(2.5, 4.5)
	var items: Array = []
	for i in xf.size():
		var arm: String = ["spear_shield", "bow", "spear"][i % 3]
		# Dış surdaki okçular yayı germiş durur (ovaya nişan); iç surdakiler bekler
		var outer := (xf[i] as Transform3D).origin.z > 10.0
		items.append([xf[i], {"side": "B", "coat": cols[i], "arm": arm, "pose": "aim" if arm == "bow" and outer else ""}])
		if arm == "bow" and (xf[i] as Transform3D).origin.z > 10.0:
			_archer_spots.append((xf[i] as Transform3D).origin + Vector3(0, 1.45, 0.35))
	var sway := preload("res://scripts/level/far_sway.gd").new()
	add_child(sway)
	for n in Crowd.place(self, items, true, false, null, "saf"):      # surda nöbet
		_defender_nodes.append(n)
		if n is MultiMeshInstance3D:
			sway.add(n)


## Surdaki okçular: hücum edenlere tek tek nişan alır. Oku koşanın varacağı yere atar; kimi ıskalar (ok toprağa
## saplanır), kimi vurur (asker geriye devrilir, bir süre yatar). Surun gerisinden okçu yoksa (Garrison) sur çizgisi.
var _archer_spots: Array = []
var _archer_t := 1.0


func _update_archers(delta: float) -> void:
	_archer_t -= delta * (0.4 + intensity)
	if _archer_t > 0.0 or _run.is_empty():
		return
	_archer_t = rng.randf_range(0.25, 0.7)
	# Hedef: surun önündeki ovada koşan (hendek ve ötesi), yerde yatmayan biri
	var i := -1
	for tries in 8:
		var c := rng.randi() % _run.size()
		if _down.has(c) or float(_run[c][3]) >= 1.0:      # sur dibindeki siperin altında: oku tahta yer
			continue
		var r: Array = _run[c]
		var p := _run_pos(r, _ilerleme(c))
		var za: float = 21.0 if not _yeni() else sur.dis_sur_z1() + 1.0
		var zb: float = 42.0 if not _yeni() else sur.ova_z0() + 6.0
		if p.z > za and p.z < zb:
			i = c
			break
	if i < 0:
		return
	var r: Array = _run[i]
	var from_r: Vector3 = r[0]
	var to_r: Vector3 = r[1]
	var flight := rng.randf_range(0.8, 1.1)
	var d := _run_len(r)
	var tk := minf(_ilerleme(i) + flight * float(r[2]) / maxf(d, 1.0), 0.999)
	var aim := _run_pos(r, tk)
	aim.y = ground_y(aim.x, aim.z)
	var hit := rng.randf() < 0.45
	if hit:
		aim.y += 1.2
	else:
		aim += Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.2, 1.6))
		aim.y = ground_y(aim.x, aim.z)
	var src := Vector3(clampf(aim.x + rng.randf_range(-5, 5), -wall_len * 0.45, wall_len * 0.45), 9.45, 15.55)
	if _yeni():
		src = Vector3(src.x, sur.dis_yol_y() + 1.45, sur.dis_sur_z1() - 0.45)
	if not _archer_spots.is_empty():
		var best: Vector3 = _archer_spots[0]
		for sp: Vector3 in _archer_spots:
			if absf(sp.x - aim.x) < absf(best.x - aim.x):
				best = sp
		if absf(best.x - aim.x) < 14.0:
			src = best
	elif absf(src.x) < live_span:
		src.x = signf(src.x if src.x != 0.0 else 1.0) * (live_span + 1.0)
	var v := (aim - src) / flight
	v.y = (aim.y - src.y + 0.5 * 9.8 * flight * flight) / flight
	var mi := MeshInstance3D.new()
	mi.mesh = arrow_mesh()
	mi.material_override = _mat()
	add_child(mi)
	mi.global_position = src
	_maybe_flame(mi)
	_flying.append([mi, v, flight + 0.05, "arrow", aim.y, i if hit else -1])


## Ok yağmuru: surdan kalkan oklar yay çizip hedef çemberine düşer ve saplanıp kalır. Uçuş süresini döndürür.
## inward: oklar dışarıdaki okçulardan (hendek ve ova) kalkar, surların üstünden aşıp içeri düşer.
## drop > 0: oklar surun üstünden dik iner ve drop saniyede yere saplanır (fragman: koşanın çevresine tam o anda düşer).
func volley(target: Vector3, radius := 6.0, count := 40, inward := false, drop := 0.0) -> float:
	var flight := VOLLEY_FLIGHT if not inward else 3.1
	if drop > 0.0:
		flight = drop
	# Yaylım birkaç öbek hâlinde düşer (görünüş; ana rastgele sırası değişmez)
	var obek: Array = []
	for i in 2 + count / 12:
		var oa := _ok_rn.randf() * TAU
		obek.append(Vector2(cos(oa), sin(oa)) * sqrt(_ok_rn.randf()) * radius * 0.8)
	var obek_s := clampf(radius * 0.13, 0.22, 0.8)
	for i in count:
		var from := Vector3(clampf(target.x + rng.randf_range(-18, 18), -wall_len * 0.45, wall_len * 0.45), rng.randf_range(8.8, 12.5), rng.randf_range(-1.5, 15.6))
		if inward:
			from = Vector3(target.x + rng.randf_range(-14, 14), rng.randf_range(0.8, 2.6), rng.randf_range(27.0, 42.0))
			if _yeni():
				from = Vector3(from.x, sur.ova_y() + rng.randf_range(0.8, 2.6), sur.ova_z0() + rng.randf_range(0.5, 6.0))
		elif not atanlar.is_empty():
			from = (atanlar[i % atanlar.size()] as Vector3) + Vector3(_ok_rn.randf_range(-0.2, 0.2), _ok_rn.randf_range(0.0, 0.3), 0.2)
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var to := target + Vector3(cos(a) * r, 0, sin(a) * r)
		if _ok_rn.randf() < 0.8:
			var oq: Vector2 = (obek[mini(obek.size() - 1, int(obek.size() * pow(_ok_rn.randf(), 1.5)))] as Vector2) + Vector2(_ok_rn.randfn(0.0, obek_s), _ok_rn.randfn(0.0, obek_s * 1.4))
			oq = oq.limit_length(radius)
			to = target + Vector3(oq.x, 0, oq.y)
		# Surun dışına düşen ok gerçek zemine iner (hendeğin dibi -2,9 m): eskiden hedefin yüksekliğinde (0) duruyor,
		# hendeğin üstünde havada asılı bir ok yığını kalıyordu (Bölüm 26 Şafak)
		if absf(target.y) < 0.01 and to.z > 16.0 and not inward and not _yeni():
			to.y = ground_y(to.x, to.z)
		elif _yeni() and not inward and to.z > sur.dis_sur_z1():
			to.y = ground_y(to.x, to.z)
		var ses := from
		if drop > 0.0:
			ses = to + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(11.0, 14.0), rng.randf_range(6.0, 9.0) * (1.0 if inward else -1.0))      # ovadaki hedefe surdan (arkasından geliyordu)
			if not (inward and _yeni()):
				from = ses
		var t := flight * rng.randf_range(0.85, 1.15)
		var g := 9.8
		if drop > 0.0 and from != ses:
			g = 8.0 * _asirma(from, to) / (t * t)
		var v := (to - from) / t
		v.y = (to.y - from.y + 0.5 * g * t * t) / t
		var mi := MeshInstance3D.new()
		mi.mesh = arrow_mesh()
		mi.material_override = _mat()
		add_child(mi)
		mi.global_position = from
		_maybe_flame(mi)
		_flying.append([mi, v, t + 0.05, "arrow", to.y] if g == 9.8 else [mi, v, t + 0.05, "arrow", to.y, -1, g])
		if i % 8 == 0:
			Audio.sfx_at("ok_gec", ses, -8.5, rng.randf_range(0.96, 1.14))
	return flight


## Ova tarafından sur içine inen okun kavisi (m, atanla hedefi birleştiren çizginin üstünde): ordunun ön sırasından kalkar, dış surun
## korkuluğunu aşıp iner. Eskiden hedefin 11-14 m üstünde, atanı olmayan boş gökte beliriyordu. Uçuş süresi değişmez (ok hızlıdır).
func _asirma(from: Vector3, to: Vector3) -> float:
	var s := clampf((from.z - sur.dis_sur_z0()) / maxf(from.z - to.z, 0.1), 0.05, 0.95)
	var gerek := sur.dis_yol_y() + 3.0 - lerpf(from.y, to.y, s)
	return clampf(gerek / (4.0 * s * (1.0 - s)), 9.0, 30.0)


func _update_flying(delta: float) -> void:
	for k in range(_flying.size() - 1, -1, -1):
		var f: Array = _flying[k]
		var n: Node3D = f[0]
		if not is_instance_valid(n):
			_flying.remove_at(k)
			continue
		var v: Vector3 = f[1]
		var yer := n.global_position
		if f.size() > 6:      # aşırma ok (volley drop): kavisi dik, adımın ortasıyla ilerler ki az karede de yerine insin
			v.y -= float(f[6]) * delta * 0.5
			yer += v * delta
			v.y -= float(f[6]) * delta * 0.5
		else:
			v.y -= 9.8 * delta
			yer += v * delta
		f[1] = v
		f[2] = float(f[2]) - delta
		var is_arrow := f.size() > 3
		if is_arrow and v.length() > 0.1:      # ucu (+z) uçuş yönünde; yer ve duruş tek yazışta
			n.global_transform = Transform3D(Basis.looking_at(v, Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT, true), yer)
		else:
			n.global_position = yer
		var ground: float = f[4] if is_arrow else -0.5
		if not is_arrow and _yeni():
			ground = sur.zemin_y(yer.x, yer.z)      # yeni: taş gerçek zemine değince (teras, ova 3,6 m aşağıda)
		if yer.y <= ground or float(f[2]) <= -1.0:
			_flying.remove_at(k)
			if is_arrow and f.size() > 5 and int(f[5]) >= 0:
				# Okçunun oku koşana isabet etti: asker devrilir (ok onunla gider)
				if not _down.has(int(f[5])):
					_down[int(f[5])] = DOWN_TIME
				n.queue_free()
			elif is_arrow:
				# Uçla toprağa saplanır; duruşu sapli() verir. Yanmayanların bir kısmı çarpınca kırılır
				var kir := not n.has_node(^"Flame") and _ok_rn.randf() < 0.2
				n.global_transform = sapli(Vector3(n.global_position.x, ground, n.global_position.z), v, _ok_rn, 0.1, kir)
				_saplan(n, kir)
			else:
				n.queue_free()


## Hepsinin ömrü aynı ve kayıtlar saplanma sırasıyla durur: yalnız baştakilere bakmak yeter.
func _update_stuck(delta: float) -> void:
	_sap_t += delta
	# Yanan ok saplandıktan sonra birkaç saniye yanar, söner
	while not _sap_yanan.is_empty() and _sap_t - float(_sap_yanan[0]["an"]) > OK_ALEV:
		_goze_al(_sap_yanan.pop_front())
	while not _stuck.is_empty() and _sap_t - float(_stuck[0]["an"]) >= OK_OMUR:
		_gozden_al(_stuck.pop_front())


func _saplan(n: Node3D, kir := false) -> void:
	var k := {"an": _sap_t, "xf": n.transform, "n": n, "g": Vector3i.ZERO, "i": -1, "kir": kir}
	_stuck.append(k)
	if n.has_node(^"Flame"):
		_sap_yanan.append(k)
	else:
		_goze_al(k)


## Okun düğümü kalkar, aynı dönüşümle bulunduğu gözün çoklu ağına yazılır (aynı karede: ok ne iki kez çizilir ne kaybolur)
func _goze_al(k: Dictionary) -> void:
	if is_instance_valid(k["n"]):
		(k["n"] as Node).queue_free()
	k["n"] = null
	var xf: Transform3D = k["xf"]
	var kir: bool = k["kir"]
	var boy := OK_GOZ * (2.0 if kir else 1.0)      # kırıklar seyrek: gözü iri, çizimi az
	var gz := Vector3i((xf.origin / boy).floor())
	var a: Variant = Vector4i(gz.x, gz.y, gz.z, 1) if kir else gz
	if not _ok_goz.has(a):
		var yeni := MultiMesh.new()
		yeni.transform_format = MultiMesh.TRANSFORM_3D
		yeni.mesh = kirik_ok_mesh() if kir else arrow_mesh()
		yeni.instance_count = 16
		yeni.custom_aabb = AABB(Vector3(gz) * boy, Vector3.ONE * boy).grow(0.6)      # okun ucu gözden en çok 0,52 m taşar
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = yeni
		mi.material_override = _mat()
		add_child(mi)
		_ok_goz[a] = {"n": mi, "mm": yeni, "ok": []}
	var mm: MultiMesh = _ok_goz[a]["mm"]
	var ok: Array = _ok_goz[a]["ok"]
	k["g"] = a
	k["i"] = ok.size()
	ok.append(k)
	if ok.size() > mm.instance_count:      # yer büyüyünce örnekler sıfırlanır: hepsi yeniden yazılır
		mm.instance_count = mm.instance_count * 2
		for i in ok.size():
			mm.set_instance_transform(i, ok[i]["xf"])
	else:
		mm.set_instance_transform(int(k["i"]), xf)
	mm.visible_instance_count = ok.size()


## Süresi dolan ok: gözün son oku onun yerine geçer; boşalan göz silinir
func _gozden_al(k: Dictionary) -> void:
	if int(k["i"]) < 0:
		if is_instance_valid(k["n"]):
			(k["n"] as Node).queue_free()
		_sap_yanan.erase(k)
		return
	var g: Dictionary = _ok_goz[k["g"]]
	var ok: Array = g["ok"]
	var son: Dictionary = ok.pop_back()
	if ok.is_empty():
		(g["n"] as Node).queue_free()
		_ok_goz.erase(k["g"])
		return
	if not is_same(son, k):
		son["i"] = k["i"]
		ok[int(k["i"])] = son
		(g["mm"] as MultiMesh).set_instance_transform(int(k["i"]), son["xf"])
	(g["mm"] as MultiMesh).visible_instance_count = ok.size()


# ---------------------------------------------------------------- duman

func _smoke() -> void:
	if _yeni():
		# Altı duman da yanan bir şeyin üstünde (eski surun ölçüsüyle zeminin 7 m üstünde, altı boş başlıyorlardı): sur yolunda
		# iki, surun dibindeki terasta iki, ovada blokların arasında iki yanık yığın
		for x: float in [-39.0, 44.0]:
			var q := Vector3(sur.dis_yol_x(x), sur.dis_yol_y(), sur.dis_yol_z())
			if not night:
				_yanik(self, q, 0.55, 0.45)
			Scenery.smoke_column(self, q, night)
		for x: float in [-13.0, 38.0]:
			var z := sur.dis_sur_z1() + 3.4
			for adim in 8:
				var bos := true
				for ld in _ladder_nodes:
					bos = bos and absf(ld.position.x - x) > 1.8
				for kx in merdiven_kacin:
					bos = bos and absf(float(kx) - x) > 2.2
				for kx in sur.dis_kuleler():
					bos = bos and absf(float(kx) - x) > 5.0
				if bos:
					break
				x += signf(x) * 1.3
			var q := Vector3(x, sur.zemin_y(x, z), z)
			if not _blocked(x, z, 1.0):
				_yanik(self, q, 0.8, 0.6)
			Scenery.smoke_column(self, q, night)
		var yakin := _serit.size() == 8
		for q: Vector3 in ([Vector3(-54, 0, 0), Vector3(36, 0, 0)] if yakin else [Vector3(-keep.end.x - 10.0, 0, 50.6), Vector3(keep.end.x + 26.0, 0, 62.6)]):
			if yakin:
				q.z = keep.end.y - _oz() + 33.0      # arka blokların birinci ve ikinci sırası arası
			q.y = _oy(q.x, q.z)
			_yanik(_ova, q, 0.95, 0.7)
			_katila(q + Vector3(0, 0.25, 0), Vector3(1.5, 0.5, 1.5))
			Scenery.smoke_column(_ova, q, night)
	else:
		for p: Vector3 in [Vector3(-30, 6, 12), Vector3(-8, 4, 20), Vector3(18, 6, 12), Vector3(40, 3, 24), Vector3(-50, 2, 60), Vector3(55, 2, 70)]:
			Scenery.smoke_column(self, p, night)
	if not night:
		return
	# Gece yangınları: surun üstünde tutuşmuş çalı demetleri ve enkaz, hendekte yanan merdiven ve kalas yığınları;
	# duvar yüzüne turuncu ışık düşürür (canlı savunanların alanı ve gedik boş kalır)
	for x: float in [-39.0, -22.0, 27.0, 44.0]:
		if absf(x) > live_span + 2.0:
			if _yeni():
				Vfx.fire(self, Vector3(sur.dis_yol_x(x), sur.dis_yol_y() + 0.1, sur.dis_yol_z()), 0.8)
			else:
				Vfx.fire(self, Vector3(x, LandWalls.OUTER_H + 0.1, 15.0), 0.8)
	for p: Vector3 in [Vector3(-9.0, -2.8, 27.0), Vector3(12.0, -2.8, 31.0), Vector3(-30.0, -2.8, 24.0)]:
		if _yeni():
			# eski hendek kesitindeki yer yeni hendekte aynı orana (dip, dolgunun yanı değil)
			p = Vector3(p.x, sur.hendek_dip_y() + 0.1, sur.hendek_z((p.z - 20.0) / 16.0))
		if not _blocked(p.x, p.z, 0.5):
			Vfx.fire(self, p, 1.1)


## Yanık yığın: kül ve kömür tepeciği, üstünde kararmış kalaslar, arasında süren ateş
func _yanik(ust: Node3D, p: Vector3, r: float, ates: float) -> void:
	var n := Node3D.new()
	n.name = "YanikYigin"
	n.position = p
	ust.add_child(n)
	var toh := int(absf(p.x) * 7.0) + 11
	Moloz.dolgu(n, Vector3.ZERO, r, r * 0.22, Color("231d1a"), 12, toh)
	var rn := RandomNumberGenerator.new()
	rn.seed = toh
	var dr: Array = []
	for k in 7:
		var a := TAU * k / 7.0 + rn.randf_range(-0.3, 0.3)
		var d := Vector3(cos(a), 0, sin(a))
		dr.append([d * r * rn.randf_range(0.85, 1.15) + Vector3(0, 0.03, 0), d * r * -0.12 + Vector3(0, r * rn.randf_range(0.45, 0.75), 0), 0.045 + 0.02 * rn.randf()])
	Mutfak.direkler(n, dr, Color("2a211b"), toh)
	Vfx.fire(n, Vector3(0, r * 0.2, 0), ates)


## Gece ışıkları: ordunun ve koşanların meşaleleri. Zaferde söner; açık dünyada saat değişince de bu çağrılır
func gece(acik: bool) -> void:
	for n in _gece_ordu:
		if is_instance_valid(n):
			n.visible = acik
	for n in _gece_kosan:
		if is_instance_valid(n):
			n.visible = acik and is_processing()      # hücum durduysa koşan da yok


## Şehir düştü: hücum durur. Koşanlar, tırmananlar, savunanlar, merdivenler ve yerdeki oklar kalkar;
## ordu blokları ve sancaklar kalır (Fatih'in girişini seyreder).
func victory() -> void:
	set_process(false)
	gece(false)
	for n in _ucan:      # havadaki gülle: iş durunca kırdığı taşlar surun önünde asılı kalıyordu
		if is_instance_valid(n):
			n.queue_free()
	_ucan.clear()
	if agi:
		agi.visible = false
	for c: Dictionary in _climb:
		if is_instance_valid(c["node"]):
			(c["node"] as Node3D).visible = false
	for n in _defender_nodes:
		n.visible = false
	for n in _ladder_nodes:
		n.visible = false
	for tm: Dictionary in _teams:
		(tm["root"] as Node3D).visible = false
	for f in _flying:
		if is_instance_valid(f[0]):
			(f[0] as Node).queue_free()
	_flying.clear()
	for k: Dictionary in _sap_yanan:
		if is_instance_valid(k["n"]):
			(k["n"] as Node).queue_free()
	_sap_yanan.clear()
	for g: Dictionary in _ok_goz.values():
		(g["n"] as Node).queue_free()
	_ok_goz.clear()
	_stuck.clear()


func _process(delta: float) -> void:
	_t += delta
	for i in _torch_lights.size():
		_torch_lights[i].light_energy = 1.3 + 0.35 * sin(_t * (7.0 + i) + i * 1.7) + 0.2 * sin(_t * 13.0 + i)
	_update_runners(delta)
	_update_climbers(delta)
	_update_archers(delta)
	_update_trebuchets(delta)
	_update_teams(delta)
	_update_guns(delta)
	_update_flying(delta)
	_update_stuck(delta)


# ---------------------------------------------------------------- gece: meşaleler, yanan oklar, toz

## Elde meşale sapı (dibi orijinde, 1 m): ucu kalınlaşan zift sargılı değnek; köşe renkli
static func _mesale_sapi() -> ArrayMesh:
	if _sap_ag:
		return _sap_ag
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [boy, yarıçap, renk]
	var pr: Array = [[0.0, 0.016, Color("5a3e26")], [0.45, 0.019, Color("6e5030")], [0.76, 0.021, Color("5a3e26")], [0.78, 0.042, Color("3a2a1c")],
		[0.88, 0.052, Color("2a1e14")], [0.97, 0.045, Color("201610")], [1.0, 0.012, Color("4a2410")]]
	for k in pr.size():
		for i in 8:
			var a := TAU * i / 7.0
			st.set_color(pr[k][2])
			st.set_normal(Vector3(cos(a), 0.0, sin(a)))
			st.add_vertex(Vector3(cos(a) * float(pr[k][1]), float(pr[k][0]), sin(a) * float(pr[k][1])))
	for k in pr.size() - 1:
		for i in 7:
			var a := k * 8 + i
			for x: int in [a, a + 8, a + 1, a + 1, a + 8, a + 9]:
				st.add_index(x)
	_sap_ag = st.commit()
	return _sap_ag


## Yanan ok: ucunda turuncu alev (gece okların bir kısmı; ovayı ve hendeği aydınlatır).
func _maybe_flame(arrow: Node3D) -> void:
	var ratio := fire_ratio if fire_ratio >= 0.0 else (0.35 if night else 0.0)
	if rng.randf() >= ratio:
		return
	var f := Flame.add(arrow, Vector3(0, -0.02, 0.38), 0.12, 0.26, 0.5)
	f.name = "Flame"


## Ordunun elinde meşaleler: blokların arasında yüzlerce alev (toplu çizim) ve arkada, ordugâhın önünde uzanan
## meşale dizisi; sekiz titreyen ışık zemine ve askerlere turuncu düşer.
func _torches() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 29051453
	var flames: Array = []
	var poles: Array = []
	for i in _army_pts.size():
		if r.randf() > 0.16:
			continue
		var p: Vector3 = _army_pts[i] + Vector3(0.32, 0, 0.1)
		p.y = _oy(p.x, p.z)
		poles.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 1.55, 0)))
		flames.append(Transform3D(Basis.from_scale(Vector3.ONE * r.randf_range(0.8, 1.25)), p + Vector3(0, 2.45, 0)))
	# Arkada, ordugâhın önünde: kilometrelerce meşale ve ateş (uzak ışık noktaları)
	for i in 420:
		var x := r.randf_range(-190.0, 190.0)
		var z := r.randf_range(keep.end.y + 70.0, keep.end.y + 170.0) - (_ova.position.z if _ova != self else 0.0)
		flames.append(Transform3D(Basis.from_scale(Vector3.ONE * r.randf_range(1.4, 2.6)), Vector3(x, _oy(x, z) + 2.2, z)))
		# yere dikili sırık (alevler direksiz, boşlukta duruyordu)
		poles.append(Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3(1.9, 2.05, 1.9)), Vector3(x, _oy(x, z) + 0.31, z)))
	_gece_ordu.append(Scenery.scatter(_ova, _mesale_sapi(), poles.map(func(t: Transform3D) -> Transform3D: return t.translated(Vector3(0, -0.36, 0))), [], Dressing._material()))
	# Alev: ortak alev dili (ASCI 44: altıgen turuncu damlalardı); yakındakilerde hale
	var ax: Array = []
	var hx: Array = []
	for i in flames.size():
		var f: Transform3D = flames[i]
		var k := f.basis.get_scale().x
		ax.append(Transform3D(Basis.from_scale(Vector3(0.32, 0.58, 0.32) * k), f.origin - Vector3(0, 0.27, 0)))
		hx.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.2 * k), f.origin))
	_gece_ordu.append(Flame.scatter_flames(_ova, ax, 1.5))
	_gece_ordu.append(Flame.scatter_glows(_ova, hx, 0.5, Color("ffd890"), Color("ff7a20")))
	for i in 8:
		if _army_pts.is_empty():
			break
		var p: Vector3 = _army_pts[r.randi() % _army_pts.size()]
		var l := OmniLight3D.new()
		l.light_color = Color("ff9a48")
		l.omni_range = 16.0
		l.light_energy = 1.4
		l.shadow_enabled = false
		l.position = p + Vector3(0, 3.0, 0)
		_ova.add_child(l)
		_torch_lights.append(l)
		_gece_ordu.append(l)


## Surun dibinde ve hendekte asılı toz ve barut dumanı: yavaş kıvrılan, alçak, kahverengi-gri bulutlar.
func _dust_line() -> void:
	var puff := Vfx.puf(1.0)      # yumuşak topak (eskiden 8 dilimli yarı saydam küre)
	var g := Gradient.new()
	g.set_color(0, Color(0.42, 0.37, 0.31, 0.0))
	g.add_point(0.25, Color(0.42, 0.37, 0.31, 0.22))
	g.add_point(0.7, Color(0.36, 0.33, 0.30, 0.16))
	g.set_color(g.get_point_count() - 1, Color(0.3, 0.3, 0.3, 0.0))
	for x: float in [-66.0, -44.0, -24.0, -8.0, 8.0, 24.0, 44.0, 66.0]:
		var d := CPUParticles3D.new()
		d.amount = 18
		d.lifetime = 7.0
		d.preprocess = 7.0
		d.mesh = puff
		d.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		d.emission_box_extents = Vector3(9.0, 0.4, 3.5)
		d.direction = Vector3(0.3, 1, 0)
		d.spread = 40.0
		d.initial_velocity_min = 0.2
		d.initial_velocity_max = 0.6
		d.gravity = Vector3(0.15, 0.08, 0)
		d.scale_amount_min = 1.6
		d.scale_amount_max = 3.2
		d.color_ramp = g
		d.position = Vector3(x, ground_y(x, 21.0) + 0.8, 21.0)
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(d)

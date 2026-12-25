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
var _ova: Node3D = self
const VOLLEY_FLIGHT := 2.4        # okun havada kaldığı süre (yüksek yay, dik iniş)
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Zemin := preload("res://scripts/level/zemin.gd")
const WOOD := Color("6b4a2e")

var _t := 0.0
var _runners: Array = []          # [[MultiMeshInstance3D (RUN_POSES sırasıyla)], [indeks listesi _run içinde]]
var _run: Array = []              # [from, to, speed, t]
var _climb: Array = []            # {node, base, top, t, speed, fall}
var _es: Array = []               # merdiven başına aynı kayıtlar, _climb sırasıyla (c["m"]: kaçıncı merdiven). HIZ A7: komşu
                                  # soruları bütün tırmananları değil yalnız aynı merdivendekileri gezer
static var _fxb0 := OS.has_environment("GDERI_FXB0")
var _guns: Array = []             # {node, muzzle, timer}
var _flying: Array = []           # [node, vel, life]
## Yere saplanan oklar (HIZ): ok saplanınca kendi düğümünden, aynı duruşla OK_GOZ m'lik gözün çoklu ağına geçer (ağ, malzeme,
## gölge aynı; ok başına bir çizim yerine göz başına bir). Göz küçüktür: ışıklar nesne başına seçilir. Yanan ok alevi
## sönene dek düğüm kalır (alev ışığını isik.gd düğümden tanır, alevin evresi örnek sırasına bağlıdır), sonra göze geçer.
const OK_OMUR := 18.0             # saplı okun yerde kaldığı süre (sn)
const OK_ALEV := 3.0              # yanan ok saplandıktan sonra bu kadar yanar
const OK_GOZ := 4.0
var _sap_t := 0.0
var _stuck: Array = []            # saplanma sırasıyla {"an", "xf", "n" (yalnız yanarken: düğümü), "g" (gözü), "i" (gözdeki sırası)}
var _sap_yanan: Array = []        # bunlardan hâlâ yananlar, aynı sırayla
var _ok_goz := {}                 # Vector3i → {"n": MultiMeshInstance3D, "mm": MultiMesh, "ok": [kayıtlar]}
var _defender_nodes: Array[Node3D] = []
var _ladder_nodes: Array[Node3D] = []
var _army_pts: Array[Vector3] = []
var _torch_lights: Array[OmniLight3D] = []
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
	_ova_kur()
	_army()
	_batteries()
	_equipment()
	if with_defenders:
		_defenders()
	_smoke()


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


func _mat() -> StandardMaterial3D:
	return Crowd.material()


func _blocked(x: float, z: float, margin := 1.5) -> bool:
	return keep.grow(margin).has_point(Vector2(x, z))


# ---------------------------------------------------------------- ordu blokları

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
	var blocks: Array = []
	# Arka: iki sıra blok
	for row in 3:
		for bx in 9:
			blocks.append(Vector3(-72.0 + bx * 18.0, 0, keep.end.y - (_ova.position.z if _ova != self else 0.0) + 26.0 + row * 14.0))
	# Yanlar: hendeğin (z 20–36) hemen ardından geriye. (Eskiden ilk sıra z 27–33'te, hendeğin üstünde zemin
	# seviyesinde, dibinin 2,9 m üstünde havada duruyordu.)
	for side in [-1.0, 1.0]:
		for row in 4:
			for col in 3:
				blocks.append(Vector3(side * (keep.end.x + 10.0 + col * 16.0), 0, 41.0 + row * 12.0))
	var banner_pos: Array = []
	for b: Vector3 in blocks:
		var kind: Dictionary = kinds[rng.randi() % kinds.size()]
		var coats: Array = kind["coats"]
		var arms: Array = kind["arms"]
		for i in 8:
			for j in 5:
				var p := b + Vector3(-5.6 + i * 1.6 + rng.randf_range(-0.2, 0.2), 0, -3.2 + j * 1.6 + rng.randf_range(-0.2, 0.2))
				if _oblocked(p.x, p.z):
					continue
				p.y = _oy(p.x, p.z)
				# Aynı birlikte de giysi tek tip değil: iki-üç ton karışık, silah sırası sıraya göre
				_army_pts.append(p)
				army.append([Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.15, 0.15)).scaled(Vector3.ONE * rng.randf_range(0.95, 1.08)), p),
					{"side": "O", "coat": coats[(i * 3 + j * 5 + rng.randi() % 2) % coats.size()], "hat": kind["hat"], "arm": arms[j % arms.size()]}])
		if not _oblocked(b.x, b.z, 0.5):
			banner_pos.append(b + Vector3(0, 0, -4.6))
	Crowd.place(_ova, army)
	# Sancaklar ve tuğlar
	for bp: Vector3 in banner_pos:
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


## Tuğ: uzun direk, tepede tunç top ve alem, altından sarkan at kılı demetleri (koyu ve kızıl).
func _tug(bp: Vector3) -> void:
	var Kumas := preload("res://scripts/world/ist/kumas.gd")
	Props.cyl(_ova, 0.05, 6.0, bp + Vector3(0, 3.0, 0), Color("4a3420"), Vector3.ZERO, 5)
	Props.ball(_ova, 0.14, bp + Vector3(0, 6.05, 0), Color("c8a040"), Vector3.ONE, 8)
	Props.cyl(_ova, 0.02, 0.35, bp + Vector3(0, 6.35, 0), Color("c8a040"), Vector3.ZERO, 4, 0.0)
	Props.cyl(_ova, 0.16, 0.08, bp + Vector3(0, 5.85, 0), Color("c8a040"), Vector3.ZERO, 10)
	# TUR-12: at kılı demetleri tek sarkık kumaş ağı: bağ yeri (üst) sabit, alt uçlar rüzgârda hafif salınır
	var tv := PackedVector3Array()
	var tn := PackedVector3Array()
	var tc := PackedColorArray()
	for k in 5:
		var a := k * TAU / 5.0
		var cm := CylinderMesh.new()
		cm.top_radius = 0.07
		cm.bottom_radius = 0.02
		cm.height = 1.3
		cm.radial_segments = 5
		cm.rings = 2
		var ar := cm.get_mesh_arrays()
		var xf := Transform3D(Basis.from_euler(Vector3(deg_to_rad(sin(a) * 6.0), 0, deg_to_rad(cos(a) * 6.0))), Vector3(cos(a) * 0.1, -0.65, sin(a) * 0.1))
		var iv: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
		var pv: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var pn: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		for ii in iv:
			tv.append(xf * pv[ii])
			tn.append(xf.basis * pn[ii])
			tc.append([Color("2a1e18"), Color("6a2a1e")][k % 2])
	var tuv := PackedVector2Array()
	var tuv2 := PackedVector2Array()
	Kumas.sarkik_isaretle(tv, tuv, tuv2, 0, func(q: Vector3) -> float: return -q.y / 1.3, bp.x * 0.3, 2.0)
	var tmi := MeshInstance3D.new()
	tmi.mesh = Kumas._dizi_ag(tv, tn, tc, tuv, tuv2)
	tmi.material_override = Kumas.mat(true)
	tmi.position = bp + Vector3(0, 5.8, 0)
	tmi.name = "TugPuskul"
	_ova.add_child(tmi)


# ---------------------------------------------------------------- koşan dalgalar

## Surla yürünen alan arasındaki kuşakta sura koşan askerler (döngü): hendeğe iner, sura ya da gediğe varınca
## yeniden arkadan başlar. Tek MultiMesh, her kare dönüşüm güncellenir.
func _wave_runners() -> void:
	var n := int(140 * intensity) + 40
	# Hücum eden: yeniçeri (krem, kırmızı; börk), azap (kahve; sarık), sipahi (lacivert; miğfer)
	var coats := [Color("d8cfb8"), Color("8a3a2e"), Color("6a5a48"), Color("3e4c68")]
	var groups := {}
	var idx := {}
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
			else:
				to = Vector3(to.x, 0, sur.gedik().z)
			from.y = ground_y(from.x, from.z)
			to.y = ground_y(to.x, to.z)
			var path: Array = sur.kosu_yolu(from, to)
			_run.append([from, to, sp, rng.randf(), path, _poly_len(path), _parca_boylari(path)])
		else:
			_run.append([from, to, sp, rng.randf()])
		var key: String = (coats[i % coats.size()] as Color).to_html()
		if not groups.has(key):
			groups[key] = []
			idx[key] = []
		(groups[key] as Array).append(Transform3D(Basis.IDENTITY, from))
		(idx[key] as Array).append(i)
	# Her renk için üç poz (koşu adımının iki ucu ve sıçrayış): her asker o anki pozun ağında görünür, öbürlerinde gizli
	for key in groups:
		var xs: Array = groups[key]
		var set_mm: Array = []
		var hat: String = RUN_HATS.get(key, "bork")
		for pose in RUN_POSES:
			var om := Crowd.ottoman(Color(key), hat, "spear", pose)
			set_mm.append(Scenery.scatter(self, om, xs, [], Crowd.mat_for(om)))
		_runners.append([set_mm, idx[key]])
	# Gece hücumunda her beş koşandan birinin sol elinde meşale (alev koşanla birlikte gider)
	if night:
		var fx: Array = []
		for i in n:
			if i % 5 == 0:
				_run_flame[i] = fx.size()
				fx.append(_hidden)
		# ASCI 44: alev altıgen turuncu toptu, sapı da yoktu: ortak alev dili, halesi ve zift sargılı saplı meşale
		var mm := Flame.scatter_flames(self, fx, 1.5)
		_run_hale = Flame.scatter_glows(self, fx, 0.5, Color("ffd890"), Color("ff7a20")).multimesh
		_run_sap = Scenery.scatter(self, _mesale_sapi(), fx, [], Dressing._material()).multimesh
		for m2: MultiMesh in [mm.multimesh, _run_hale, _run_sap]:
			m2.custom_aabb = AABB(Vector3(-200, -8, -40), Vector3(400, 40, 240))
		_run_flames = mm.multimesh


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


## Surun önündeki arazinin yüksekliği (LandWalls ve SiegeField'in kesiti): karşı duvardan hendeğe atlar (dibi -3),
## iç yamaçtan çıkar, korkuluğun (z 18.8–19.6, 1.4 m) üstünden atlar, sur dibindeki sete (y 0) varır. Gediğin önünde
## korkuluk yıkıktır: molozun dış basamaklarına ve hendeğe dökülen dile (LandWalls.tongue_y) basar.
## Eskiden hendeğin üstünde yer seviyesinde yürüyor, hendek duvarının ve korkuluğun içinden geçiyorlardı; karşı
## duvarın içinden eğik iniyorlardı.
static func ground_y(x: float, z: float) -> float:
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


## Sıkı yerleşim: her poz ağına yalnız o an o pozda olan koşanlar art arda yazılır ve ağ yalnız ilk
## visible_instance_count örneği çizer. Eskiden her koşan üç poz ağının üçünde de vardı, o pozda olmayanlar 1 mm'ye
## küçültülüp yerin 200 m altına konuyordu: görünmüyordu ama üç ağ da bütün koşanları tam ağla çiziyordu (köşe işi
## üç kat). Görüntü aynı: her koşan yine yalnız kendi pozunun ağında, aynı dönüşümle. Ağın kutusu (custom_aabb) eskisi
## gibi hesaplanır (o pozdakiler + başka pozdaki varsa -200'deki gizli örnek): kırpma ve ayrıntı katmanı (LOD) seçimi
## değişmez.
func _update_runners(delta: float) -> void:
	for grp in _runners:
		var mms: Array = []
		var cnt: Array = []
		var boxes: Array = []
		var kutu: Array[AABB] = []      # poz ağının kutusu: koşan başına değil, bir kez sorulur
		for mi in grp[0]:
			var gm := (mi as MultiMeshInstance3D).multimesh
			mms.append(gm)
			cnt.append(0)
			boxes.append(null)
			kutu.append(gm.mesh.get_aabb())
		var ids: Array = grp[1]
		for j in ids.size():
			_update_runner(mms, cnt, boxes, int(ids[j]), delta, kutu)
		for m in mms.size():
			var mm := mms[m] as MultiMesh
			var c := int(cnt[m])
			var box = boxes[m]
			if c < ids.size():
				var hb: AABB = _hidden * kutu[m]
				box = hb if box == null else (box as AABB).merge(hb)
			mm.visible_instance_count = c
			mm.custom_aabb = box
			(grp[0][m] as Node3D).visible = c > 0


const RUN_POSES := ["run_a", "run_b", "leap"]
const RUN_HATS := {"d8cfb8ff": "bork", "8a3a2eff": "bork", "6a5a48ff": "turban", "3e4c68ff": "helmet"}
var _hidden := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -200, 0))
var _down := {}           # vurulan koşan: indeks → yerde kalacağı süre
const DOWN_TIME := 3.2
var _run_flame := {}      # koşan indeksi → meşale örneği
var _run_flames: MultiMesh
var _run_hale: MultiMesh
var _run_sap: MultiMesh


## Koşan: adım evresine göre iki koşu pozu arasında gidip gelir; hendeğe inişte, iç yamaçta ve korkulukta sıçrar.
## Okla vurulan geriye devrilir, bir süre yerde yatar, sonra arkadan yeniden koşar.
func _update_runner(mms: Array, cnt: Array, boxes: Array, i: int, delta: float, kutu: Array[AABB]) -> void:
	var r: Array = _run[i]
	var from: Vector3 = r[0]
	var to: Vector3 = r[1]
	var yaw := atan2(to.x - from.x, to.z - from.z)
	var pose := 0
	var xf: Transform3D
	if _down.has(i):
		# Yerde: devrilir (0.45 s), yatar, son 0.7 s'de toprağa/molozun arkasına gömülür; sonra arkadan yeniden koşar.
		# (Eskiden sura varan koşan o anda yok olup başa ışınlanıyordu: surda beliren-kaybolan adamlar.)
		var left: float = float(_down[i]) - delta
		var p := _run_pos(r, float(r[3]))
		var k := clampf((DOWN_TIME - left) / 0.45, 0.0, 1.0)
		p.y = ground_y(p.x, p.z) + 0.12 * k - 0.45 * clampf(1.0 - left / 0.7, 0.0, 1.0)
		xf = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5 * k), p)
		pose = 1
		if left <= 0.0:
			_down.erase(i)
			r[3] = 0.0
		else:
			_down[i] = left
	else:
		var d := _run_len(r)
		r[3] = float(r[3]) + delta * float(r[2]) / maxf(d, 1.0)
		if float(r[3]) >= 1.0:
			# Sura/gediğe vardı: savunanlar düşürür (yok olmaz, yerde kalır)
			r[3] = 1.0
			_down[i] = DOWN_TIME
		var p := _run_pos(r, float(r[3])) if r.size() <= 4 else _run_pos_ileri(r, float(r[3]), minf(float(r[3]) + 0.4 / maxf(d, 1.0), 1.0))
		if r.size() > 4:
			# yön: yolun o anki parçası
			var ah := _run_ileri
			if Vector2(ah.x - p.x, ah.z - p.z).length() > 0.01:
				yaw = atan2(ah.x - p.x, ah.z - p.z)
		var gy := ground_y(p.x, p.z)
		var z := p.z
		var jump := ((z > 18.3 and z < 20.9) or (z > 35.0 and z < 36.5)) and r.size() <= 4
		var stride := fmod(_t * float(r[2]) * 0.55 + i * 0.37, 1.0)
		pose = 2 if jump else (0 if stride < 0.5 else 1)
		p.y = gy + (0.35 * sin(clampf((z - 18.3) / 2.6, 0.0, 1.0) * PI) if jump else absf(sin(stride * TAU)) * 0.08)
		# Başlangıçta arkadaki toprak tabyanın/çukurların ardından yükselerek çıkar (birden belirmez)
		p.y -= 1.8 * (1.0 - clampf(float(r[3]) * d / 2.2, 0.0, 1.0))
		xf = Transform3D(Basis(Vector3.UP, yaw), p)
	# Bu pozun ağında sıradaki boş yuvaya (öbür ağlarda bu koşan yok)
	var mm := mms[pose] as MultiMesh
	mm.set_instance_transform(int(cnt[pose]), xf)
	cnt[pose] = int(cnt[pose]) + 1
	var b: AABB = xf * kutu[pose]
	boxes[pose] = b if boxes[pose] == null else (boxes[pose] as AABB).merge(b)
	if _run_flames and _run_flame.has(i):
		var up := not _down.has(i)
		var fi := int(_run_flame[i])
		var uc := xf * Vector3(-0.36, 2.02, 0.2)
		var ti := 0.85 + 0.25 * fposmod(i * 0.618, 1.0)
		_run_flames.set_instance_transform(fi, Transform3D(Basis.from_scale(Vector3(0.3, 0.56, 0.3) * ti), uc) if up else _hidden)
		_run_hale.set_instance_transform(fi, Transform3D(Basis.from_scale(Vector3.ONE * 1.15), uc + Vector3(0, 0.2, 0)) if up else _hidden)
		_run_sap.set_instance_transform(fi, xf * Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(-0.36, 1.1, 0.11)) if up else _hidden)


# ---------------------------------------------------------------- merdivenler

func _ladders() -> void:
	# Merdiven ayağı korkuluğun (z 18.8–19.6) önündeki sette, dış sur kulelerinin (x 13.5–18.5) dışında. Eskiden ayak
	# korkuluğun içindeydi ve ince direkler uzaktan görünmüyordu: tırmananlar duvarda süzülüyor gibiydi.
	var xs := [-44.0, -33.0, -24.0, -12.0, 12.0, 22.0, 31.0, 42.0]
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
			var s := Soldier.new([Color("8a3a2e"), Color("3e4c68"), Color("6a5a48")][k], "stand", ["bork", "helmet", "turban"][k])
			s.set_meta("no_talk", true)
			s.set_meta("climber", true)      # merdivende (altında zemin olmaması doğal)
			add_child(s)
			s.rotation.y = PI
			_climb.append({"node": s, "base": base + Vector3(0, 0, 0.22), "top": top + Vector3(0, 0, 0.3), "t": k * 0.33 + rng.randf() * 0.1,
				"speed": _tirman_hizi(rng.randf_range(0.14, 0.2), boy), "fall": -1.0, "a": 1.0, "i": _climb.size()})
			_es_ekle(_climb.back())


## Kaydı aynı dipten çıkanların listesine koyar ("base" kurulumdan sonra değişmez).
func _es_ekle(c: Dictionary) -> void:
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
	for c: Dictionary in _climb:
		var s: Soldier = c["node"]
		if not is_instance_valid(s):
			continue
		# Konum karşılaştırması mantık yeriyle (lp): merdivendeyken gövdeyi tırmanma animasyonu basamaklara oturtur
		var prev := [c.get("lp", s.position), c["t"], c.get("a", 1.0)]
		_climber_step(c, s, delta)
		if CLIMB.of(s) == null:
			c["lp"] = s.position
		# Son güvence: yeni yer aynı merdivendeki birinin içine yaklaştırıyorsa bu kare ilerlemez (yaklaşma, dipte bekleme ve
		# korkuluktan atlama sırasında yan yana gelip iç içe kalıyorlardı)
		if float(c["fall"]) < 0.0 and _too_close(c, c["lp"], prev[0]):
			s.position = prev[0]
			c["lp"] = prev[0]
			c["t"] = prev[1]
			c["a"] = prev[2]


func _too_close(c: Dictionary, now: Vector3, before: Vector3) -> bool:
	for o: Dictionary in _es[c["m"]]:
		if is_same(o, c) or float(o["fall"]) >= 0.0:
			continue
		var op: Vector3 = o.get("lp", (o["node"] as Node3D).position)
		if absf(op.y - now.y) > 0.8:
			continue
		var dn := Vector2(op.x - now.x, op.z - now.z).length()
		if dn < 0.55 and dn < Vector2(op.x - before.x, op.z - before.z).length():
			return true
	return false


const YIG := preload("res://scripts/npc/yigilma.gd")
func _climber_step(c: Dictionary, s: Soldier, delta: float) -> void:
	if true:
		var base: Vector3 = c["base"]
		var top: Vector3 = c["top"]
		if float(c["fall"]) >= 0.0:
			# Düşüş: kollar havada, geriye devrilip sur dibine; yerde yatar, sonra toprağa gömülüp gözden çıkar
			var fca: Node = CLIMB.of(s)
			if fca:
				fca.release(true, "fall")
				s.position = c.get("lp", s.position)
			if float(c["fall"]) == 0.0:
				YIG.baslat(s, {"dusus": true, "kok": s, "itme": -s.global_basis.z * 1.0, "h": 1.4, "donus": -1.6, "kare": "merdiven", "lod": 30.0, "sure": 1.4})   # bez bebek (scripts/npc/yigilma.gd)
			c["fall"] = float(c["fall"]) + delta
			var f: float = c["fall"]
			var gy := ground_y(s.position.x, s.position.z)
			if s.position.y > gy + 0.15:
				if s.rig:
					s.rig.activity = "fall"
				s.set_meta("no_turn", true)   # +z kayarken kendiliğinden yaw 0'a dönüp yüzüstü duvara devrilmesin
				s.rotation.y = PI
				s.position += Vector3(0, -9.0 * f * delta * 3.0, 0.9 * delta)   # yavaş yatay kayma: düşerken dönmesin
				s.position.y = maxf(s.position.y, gy + 0.15)
				s.rotation.x = -minf(f * 3.0, 1.4)
				c["lie"] = 0.0
			else:
				s.rotation.x = -PI * 0.5
				c["lie"] = float(c.get("lie", 0.0)) + delta
				var lie: float = c["lie"]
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
		var len := base.distance_to(top)
		# Hemen üstündeki tırmanana yetişen bekler (hızları farklı: aynı basamağa varıp iç içe giriyorlardı)
		if not _rung_taken(c, float(c["t"]) * len):
			c["t"] = float(c["t"]) + delta * float(c["speed"])
		var t: float = c["t"]
		if t >= 1.0:
			# Tepeye vardı: savunan mızrakla iter, geri düşer (ışınlanıp yeniden dipte belirmez)
			c["fall"] = 0.0
			var tca: Node = CLIMB.of(s)
			if tca:
				tca.release(true, "fall")
			s.position = top
			return
		# Basamak basamak: bir el ve karşı ayak kalkar, gövde bir basamak (0.45 m) yükselir, sonra öbür taraf.
		# Basamak arasındaki duraklama kısa (eskiden her basamakta ~0,6 s durup bekliyor gibiydiler)
		var rung := t * len / 0.45
		var ph := fmod(rung, 1.0)
		s.position = base.lerp(top, (floor(rung) + smoothstep(0.1, 0.85, ph)) * 0.45 / len)
		c["lp"] = s.position
		# Gövde merdivenin üstünde (ortak tırmanma animasyonu): merdivene paralel, eller/ayaklar basamakta. Kameraya yakın
		# olanlar tam sürüm, uzaktakiler ucuz sürüm (IK üç karede bir)
		var ca: Node = CLIMB.of(s)
		if ca == null:
			ca = CLIMB.attach(s, null, 0.0, "assault")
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
			var oca: Node = CLIMB.of(o["node"])
			if oca and ca.s > oca.s - 0.8 / 0.45:
				ca.s = maxf(0.0, oca.s - 0.8 / 0.45)
				ca.goal = ca.s
		var cam := get_viewport().get_camera_3d()
		ca.full = cam == null or cam.global_position.distance_to(s.global_position) < 30.0
		if t > 0.45 and rng.randf() < delta * 0.08 * intensity:
			c["fall"] = 0.0


## Tırmananın hendekteki çıkış yeri: aynı merdivenin üç tırmananı 0,8 m arayla (aynı yerden çıkıp iç içe girmesinler)
func _climb_from(c: Dictionary) -> Vector3:
	var base: Vector3 = c["base"]
	if _yeni():
		# terasta, merdiven ayağının önünde (parateikhionun içinde)
		return Vector3(base.x + 0.8 + float(int(c["i"]) % 3 - 1) * 0.8, sur.teras_y(), minf(base.z + 2.4, sur.teras()["z1"] - 0.6))
	return Vector3(base.x + 0.8 + float(int(c["i"]) % 3 - 1) * 0.8, 0, 23.5)


## Aynı merdivende, merdiven boyunca at metresinin 1,1 m yukarısına kadar başka bir tırmanan var mı (düşen ve henüz
## merdivene varmamış olan sayılmaz). approach: dipte bekleyen soruyor; dipte biri varsa o da bekler.
func _rung_taken(c: Dictionary, at: float, approach := false) -> bool:
	var base: Vector3 = c["base"]
	var len := base.distance_to(c["top"] as Vector3)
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
			d.esya_c("esya_barut_fici", Vector3(-3.3 + k * 0.74, 0, 2.7 + (k % 2) * 0.3), Vector3(0.68, 0.84, 0.68), Basis(Vector3.UP, k * 2.0))
		d.kalas(Vector3(3.1, 0.07, 0.07), Vector3(2.0, 0.09, 3.6), WOOD, Vector3(0, 14, 0))
		# Çarpışma kutuları (kızak + namlu, sepet sıraları)
		Mutfak.kati(g, Vector3(2.8, 2.2, 6.0), Vector3(0, 1.1, -0.4))
		for sx: float in [-1.0, 1.0]:
			Mutfak.kati(g, Vector3(3.8, 1.4, 1.2), Vector3(sx * 3.3, 0.7, -5.6))
		# Topçular: gerçek asker modelinin kopyası, toplu çizim
		for c in 2:
			var xs: Array = []
			for k in [c, c + 2]:
				xs.append(Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.5, 0.5)), Vector3(-2.2 + (k % 2) * 4.4, 0, 1.0 + (k / 2) * 1.5)))
			var om := Crowd.ottoman([Color("b3262d"), Color("6a4a3a")][c], "bork", "")
			Scenery.scatter(g, om, xs, [], Crowd.mat_for(om))
		var m := Node3D.new()
		m.position = Vector3(0, 1.4, -3.9)
		g.add_child(m)
		_guns.append({"node": g, "muzzle": m, "timer": rng.randf_range(2.0, 8.0)})
	d.build(_ova)


func _update_guns(delta: float) -> void:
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
	Audio.sfx("cannon", clampf(-4.0 - dist * 0.08, -22.0, -4.0), rng.randf_range(0.75, 0.9))
	# Gülle yayı: sura (gediğin çevresine) düşer
	var hit := Vector3(clampf(mp.x * 0.35 + rng.randf_range(-12, 12), -wall_len * 0.4, wall_len * 0.4), rng.randf_range(3.0, 7.0), 16.2)
	if _yeni():
		hit = Vector3(hit.x, lerpf(sur.teras_y(), sur.dis_yol_y(), rng.randf_range(0.35, 0.85)), sur.dis_sur_z1() + 0.2)
	hit.x = _away_from_quiet(hit.x)
	var ball := Props.ball(self, 0.35, mp + fwd * 2.0, Color("2a2624"), Vector3.ONE, 6)
	var peak := (mp + hit) * 0.5 + Vector3(0, 10.0, 0)
	var start := ball.global_position
	var tb := ball.create_tween()
	tb.tween_method(func(k: float): ball.global_position = start.lerp(peak, k).lerp(peak.lerp(hit, k), k), 0.0, 1.0, 1.4)
	tb.tween_callback(func():
		Vfx.explosion(self, hit, 0.8)
		Vfx.dust(self, hit + Vector3(0, -1.0, 1.0), 1.4)
		for k in 5:
			var st := _kirik_tas(rng.randf_range(0.2, 0.45), hit) if _yeni() else Props.box(self, Vector3.ONE * rng.randf_range(0.2, 0.45), hit, Color("cdbd9e"))
			var v := Vector3(rng.randf_range(-3, 3), rng.randf_range(2, 5), rng.randf_range(2, 6))
			_flying.append([st, v, 2.5])
		Audio.sfx("explosion_small", -12.0, rng.randf_range(0.7, 1.0))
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
	for x: float in [-40.0, 38.0, -54.0, 50.0, 23.0 if keep.position.y < 30.0 else 66.0]:
		if not _oblocked(x, 44.0, 2.0) and not _oblocked(x, 30.0, 2.0):
			_ladder_team(x)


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
	Scenery.scatter(r, om, xs, [], Crowd.mat_for(om))
	_trebs.append({"arm": arm, "cw": cw, "tip": tip, "t": 0.0, "wait": rng.randf_range(4.0, 14.0), "fired": false})


func _update_trebuchets(delta: float) -> void:
	for tr: Dictionary in _trebs:
		var arm: Node3D = tr["arm"]
		var cw: Node3D = tr["cw"]
		if float(tr["wait"]) > 0.0:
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
	var stone := Props.ball(self, 0.4, from, Color("8a8478"), Vector3.ONE, 6)
	var peak := (from + hit) * 0.5 + Vector3(0, 28.0, 0)
	var tb := stone.create_tween()
	tb.tween_method(func(k: float): stone.global_position = from.lerp(peak, k).lerp(peak.lerp(hit, k), k), 0.0, 1.0, 2.6)
	tb.tween_callback(func():
		Vfx.dust(self, hit, 1.6)
		for k in 4:
			var st := _kirik_tas(rng.randf_range(0.2, 0.4), hit) if _yeni() else Props.box(self, Vector3.ONE * rng.randf_range(0.2, 0.4), hit, Color("cdbd9e"))
			_flying.append([st, Vector3(rng.randf_range(-3, 3), rng.randf_range(2, 5), rng.randf_range(1, 5)), 2.5])
		Audio.sfx("explosion_small", -16.0, rng.randf_range(0.5, 0.7))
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
## renk başına tek MultiMesh (az çizim). Yer, eğim, okçular ve rng sırası aynı (çarpışma yoktu, yok).
func _pavises() -> void:
	var archers: Array = []
	var xfs := {}
	var x := -wall_len * 0.47
	while x < wall_len * 0.47:
		var z := 39.0 + sin(x * 0.21) * 1.2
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
	Crowd.place(_ova, archers)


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


## Merdiven taşıyan takım: üç asker omuzlarında uzun merdiveni arkadan sura taşır, hendeğe iner; hendek dibine
## varınca yeniden arkadan gelir (döngü).
func _ladder_team(x: float) -> void:
	var root := Node3D.new()
	_ova.add_child(root)
	var lad := Node3D.new()
	root.add_child(lad)
	Ladder.yatik(lad, 7.2, Color("8a6440"), 0.6, 0.48)
	var men: Array = []
	for k in 3:
		var s := Soldier.new([Color("d8cfb8"), Color("6a5a48"), Color("8a3a2e")][k], "stand", ["bork", "turban", "bork"][k])
		s.set_meta("no_talk", true)
		s.set_meta("shoulder_load", true)
		root.add_child(s)
		s.rig.activity = "carry"
		men.append(s)
	var from := Vector3(x + rng.randf_range(-2, 2), 0, 58.0 if not _oblocked(x, 58.0) else 46.0)
	# Yeni sette hendek 6 m: takım hendeğin kıyısındaki kalkan siperlerinin ardında gözden çıkar (dipte değil)
	var to_z := 22.0 if not _yeni() else 38.0
	_teams.append({"root": root, "lad": lad, "men": men, "from": from, "to": Vector3(x * 0.98, 0, to_z), "t": rng.randf(), "speed": rng.randf_range(2.2, 2.8)})


func _update_teams(delta: float) -> void:
	for tm: Dictionary in _teams:
		var from: Vector3 = tm["from"]
		var to: Vector3 = tm["to"]
		tm["t"] = fmod(float(tm["t"]) + delta * float(tm["speed"]) / maxf(from.distance_to(to), 1.0), 1.0)
		var c := from.lerp(to, float(tm["t"]))
		# Uçlarda birden belirip kaybolmasınlar: arkadaki tabyanın ardından yükselir. Hendeğin dibinde (surdan görünen yer)
		# eskiden toprağın içine 1,8 m gömülerek kayboluyorlardı; şimdi dipte durup gözden çıkarlar (gömülen insan yok).
		var dl := from.distance_to(to)
		var tt: float = tm["t"]
		var dy := -1.8 * (1.0 - clampf(tt * dl / 2.5, 0.0, 1.0))
		var gone := (1.0 - tt) * dl < 3.4          # öndeki adam hendeğin dibinde, sur korkuluğunun 1 m önünde
		(tm["root"] as Node3D).visible = not gone
		var fwd := (to - from).normalized()
		var yaw := atan2(fwd.x, fwd.z)
		var side := Vector3(cos(yaw), 0, -sin(yaw))
		var men: Array = tm["men"]
		for k in men.size():
			var s: Soldier = men[k]
			var p := c + fwd * (2.4 - k * 2.4)
			p.y = _oy(p.x, p.z) + dy
			s.position = p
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
		front.y = _oy(front.x, front.z) + 1.5 + dy
		back.y = _oy(back.x, back.z) + 1.5 + dy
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
	for n in Crowd.place(self, items):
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
		if _down.has(c):
			continue
		var r: Array = _run[c]
		var p := _run_pos(r, float(r[3]))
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
	var tk := minf(float(r[3]) + flight * float(r[2]) / maxf(d, 1.0), 0.999)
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
	for i in count:
		var from := Vector3(clampf(target.x + rng.randf_range(-18, 18), -wall_len * 0.45, wall_len * 0.45), rng.randf_range(8.8, 12.5), rng.randf_range(-1.5, 15.6))
		if inward:
			from = Vector3(target.x + rng.randf_range(-14, 14), rng.randf_range(0.8, 2.6), rng.randf_range(27.0, 42.0))
			if _yeni():
				from = Vector3(from.x, sur.ova_y() + rng.randf_range(0.8, 2.6), sur.ova_z0() + rng.randf_range(0.5, 6.0))
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var to := target + Vector3(cos(a) * r, 0, sin(a) * r)
		# Surun dışına düşen ok gerçek zemine iner (hendeğin dibi -2,9 m): eskiden hedefin yüksekliğinde (0) duruyor,
		# hendeğin üstünde havada asılı bir ok yığını kalıyordu (Bölüm 26 Şafak)
		if absf(target.y) < 0.01 and to.z > 16.0 and not inward and not _yeni():
			to.y = ground_y(to.x, to.z)
		elif _yeni() and not inward and to.z > sur.dis_sur_z1():
			to.y = ground_y(to.x, to.z)
		if drop > 0.0:
			from = to + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(11.0, 14.0), rng.randf_range(6.0, 9.0))
		var t := flight * rng.randf_range(0.85, 1.15)
		var v := (to - from) / t
		v.y = (to.y - from.y + 0.5 * 9.8 * t * t) / t
		var mi := MeshInstance3D.new()
		mi.mesh = arrow_mesh()
		mi.material_override = _mat()
		add_child(mi)
		mi.global_position = from
		_maybe_flame(mi)
		_flying.append([mi, v, t + 0.05, "arrow", to.y])
		if i % 8 == 0:
			Audio.sfx("whoosh_fly", -18.0, rng.randf_range(0.9, 1.4))
	return flight


func _update_flying(delta: float) -> void:
	for k in range(_flying.size() - 1, -1, -1):
		var f: Array = _flying[k]
		var n: Node3D = f[0]
		if not is_instance_valid(n):
			_flying.remove_at(k)
			continue
		var v: Vector3 = f[1]
		v.y -= 9.8 * delta
		f[1] = v
		n.global_position += v * delta
		f[2] = float(f[2]) - delta
		var is_arrow := f.size() > 3
		if is_arrow and v.length() > 0.1:
			n.look_at(n.global_position + v, Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT)
			n.rotate_object_local(Vector3.UP, PI)
		var ground: float = f[4] if is_arrow else -0.5
		if not is_arrow and _yeni():
			ground = sur.zemin_y(n.global_position.x, n.global_position.z)      # yeni: taş gerçek zemine değince (teras, ova 3,6 m aşağıda)
		if n.global_position.y <= ground or float(f[2]) <= -1.0:
			_flying.remove_at(k)
			if is_arrow and f.size() > 5 and int(f[5]) >= 0:
				# Okçunun oku koşana isabet etti: asker devrilir (ok onunla gider)
				if not _down.has(int(f[5])):
					_down[int(f[5])] = DOWN_TIME
				n.queue_free()
			elif is_arrow:
				# Uçla toprağa saplanır: gövdenin yarısı dışarıda, iniş açısıyla
				var dir := v.normalized()
				n.global_position = Vector3(n.global_position.x, ground, n.global_position.z) - dir * 0.18
				_saplan(n)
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


func _saplan(n: Node3D) -> void:
	var k := {"an": _sap_t, "xf": n.transform, "n": n, "g": Vector3i.ZERO, "i": -1}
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
	var a := Vector3i((xf.origin / OK_GOZ).floor())
	if not _ok_goz.has(a):
		var yeni := MultiMesh.new()
		yeni.transform_format = MultiMesh.TRANSFORM_3D
		yeni.mesh = arrow_mesh()
		yeni.instance_count = 16
		yeni.custom_aabb = AABB(Vector3(a) * OK_GOZ, Vector3.ONE * OK_GOZ).grow(0.6)      # okun ucu gözden en çok 0,52 m taşar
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


## Şehir düştü: hücum durur. Koşanlar, tırmananlar, savunanlar, merdivenler ve yerdeki oklar kalkar;
## ordu blokları ve sancaklar kalır (Fatih'in girişini seyreder).
func victory() -> void:
	set_process(false)
	for grp in _runners:
		for mi in grp[0]:
			(mi as Node3D).visible = false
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
	Scenery.scatter(_ova, _mesale_sapi(), poles.map(func(t: Transform3D) -> Transform3D: return t.translated(Vector3(0, -0.36, 0))), [], Dressing._material())
	# Alev: ortak alev dili (ASCI 44: altıgen turuncu damlalardı); yakındakilerde hale
	var ax: Array = []
	var hx: Array = []
	for i in flames.size():
		var f: Transform3D = flames[i]
		var k := f.basis.get_scale().x
		ax.append(Transform3D(Basis.from_scale(Vector3(0.32, 0.58, 0.32) * k), f.origin - Vector3(0, 0.27, 0)))
		hx.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.2 * k), f.origin))
	Flame.scatter_flames(_ova, ax, 1.5)
	Flame.scatter_glows(_ova, hx, 0.5, Color("ffd890"), Color("ff7a20"))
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

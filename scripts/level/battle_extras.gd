extends Node3D
## Peribolosta gerçek savaş kalabalığı (Bölüm 0 ve fragmanın soğuk açılışı): kalkanını başının üstüne kaldırıp koşan
## savunucular, kova/taş taşıyanlar, gedik ağzında kalkan kalkana duran küme, yerde oklanmış yatanlar ve ara ara
## ok yiyip geriye devrilen koşanlar. Koşanlar koridorun iki ucu arasında gidip gelir (uçlarda yok olmazlar).
## Kullanım: var b := BattleExtras.new(); parent.add_child(b); b.populate(a, b, genişlik, koşan, ölü, küme, tohum)
##   b.assault = assault   (varsa koşanların çevresine de ok iner)

const Kavrama := preload("res://scripts/npc/kavrama.gd")
const KosuAgi := preload("res://scripts/npc/kosu_agi.gd")
const LOOKS := [Color("7a2a24"), Color("5a6a7a"), Color("8a8e96"), Color("6a4a30"), Color("4a5a3a")]

var assault: Assault
## "byz": Bizans savunucuları (peribolos, surların içi). "osm": Osmanlı hücum kıtaları (surların önü, hendek):
## azaplar (kırmızı keçe börk, zırhsız, hasır kalkan, yay/mızrak), yeniçeriler (beyaz börk, uzun dolama),
## sipahiler (zincir zırh, sarıklı çiçak miğfer). Zemin hendeğin kesitine göre (Assault.ground_y).
var side := "byz"
var flat := false                # düz zemin (LandWalls/Assault arazisi olmayan haritalar: Blakherna)
var flat_y := 0.0
var hit_every := 1.3             # saniyede bir koşan ok yiyip düşer (0: hiç)
var max_fallen_ratio := 0.45
var rng := RandomNumberGenerator.new()
var _runners: Array = []         # {p, a, b, t, speed, dir}
var _fallen := 0
var _run_total := 0
var _hit_t := 1.0
var _arrow_t := 0.6
var _avoid: Array = []           # [nokta, yarıçap]: buralarda kimse devrilmez (kamera önü)


## Kesmede kadrajın önüne düşenler (yeni çekim başlarken) gizlenir.
func hide_near(p: Vector3, r: float) -> void:
	for c in get_children():
		if c is Node3D and (c as Node3D).global_position.distance_to(p) < r:
			(c as Node3D).visible = false


## "Siper!": koşanlar durur, herkes çömelir; kalkanı olanlar kalkanı başının üstünde tutar.
var _cover := false:
	set(v):
		if _cover and not v:
			# Siper bitti: kalkan yeniden ön kola iner (cover_briefly koşanları işine döndürür)
			# Gizliler (düelloya ayaklanmış) de: atlanan, dönünce kalkanı başının üstünde koşuyordu
			for r: Dictionary in _runners:
				if is_instance_valid(r["p"]):
					kalkan_indir(r["p"])
		_cover = v


func take_cover() -> void:
	_cover = true
	for r: Dictionary in _runners:
		var sinmis := float(r.get("siper", 0.0)) > 0.0
		r["siper"] = 0.0
		if is_instance_valid(r["p"]) and (r["p"] as Person).is_inside_tree():
			# Yaylımda zaten sinmişti (duck_all çömelmişi atlar): siper bitince o da kalkar, çömelik koşup kalmaz
			if sinmis and (r["p"] as Person).activity == "crouch":
				(r["p"] as Person).set_meta("pre_cover", "")
			kalkan_kaldir(r["p"])
	# Koşarken yan yana gelenler olduğu yerde çömelir: iç içe durmasınlar (ayrılır, şeritteki yerleri de kayar)
	for r: Dictionary in _runners:
		var p: Person = r["p"]
		if is_instance_valid(p) and p.is_inside_tree():
			var before := p.global_position
			if Unclip.spread(p, 0.55):
				var lane := (r["b"] as Vector3) - (r["a"] as Vector3)
				lane.y = 0.0
				if lane.length() > 0.01:
					r["off"] = float(r.get("off", 0.0)) + (p.global_position - before).dot(lane.normalized().cross(Vector3.UP))
	duck_all(self, [])


## Kökün altındaki ayakta duran herkesi (yatanlar, kilitliler hariç) çömeltir.
static func duck_all(root: Node, except: Array, extras_only := false) -> void:
	for n in root.find_children("*", "Node3D", true, false):
		if not n is Person:
			continue
		var p := n as Person
		if p in except or not p.visible or p.rig == null or p.rig.lock > 0:
			continue
		if extras_only and not p.has_meta("no_talk"):
			continue
		# Osmanlı kıtaları kendi toplarının atışında siper almaz
		if p.get_parent() and p.get_parent().get("side") == "osm":
			continue
		# Gediğin moloz yamacındakiler çömelmez (eğimde çömelen, ayakları molozun içine gömülüyordu)
		if _dik_moloz(p.global_position):
			continue
		# Barikatın dibinde tokmak ve balta sallayan işçi de siner (gözcü "Yatın!" diye bağırırken kazık çakmayı sürdürüyordu)
		if p.rig.activity in ["", "carry", "goge_siper"] or (p.rig.activity in ["hammer", "chop"] and p.has_meta("garrison") and not p.has_meta("isci_yer")):
			p.set_meta("pre_cover", p.rig.activity)
			p.set_activity("crouch")


## Moloz yamacının dik yeri mi. Yeni sette eğim setin kendi molozundan ölçülür: eski gediğin dikdörtgeni bugünkü düzlüğü de sayıyor,
## "Yere yatın!" bağırılırken gediğin önündeki savunucular dimdik duruyordu (Bölüm 0, 20, 26).
const DIK_MOLOZ := 0.45      # yükselti ÷ yatay
static func _dik_moloz(g: Vector3) -> bool:
	var s := SurSet.etkin
	if s == null or s.eski_mi:
		return LandWalls.rubble_y(g.x, g.z) > 0.1
	const A := 0.3
	return maxf(absf(s.moloz_y(g.x + A, g.z) - s.moloz_y(g.x - A, g.z)), absf(s.moloz_y(g.x, g.z + A) - s.moloz_y(g.x, g.z - A))) / (2.0 * A) > DIK_MOLOZ


## Top ateşinde kısa siper (oyun içi): herkes çömelir, secs sonra kalkıp işine döner (koşanlar yeniden koşar).
## Yalnız figüranlar (no_talk) çömelir: konuşan karakterlerin sahnesi bozulmaz.
static func cover_briefly(root: Node, secs := 3.5) -> void:
	var tree := root.get_tree()
	for b in tree.get_nodes_in_group("battle_extras"):
		if b.get("side") != "osm":
			(b as Node).call("take_cover")
	duck_all(root, [], true)
	var up := func() -> void:
		if not is_instance_valid(root):
			return
		for b in tree.get_nodes_in_group("battle_extras"):
			b.set("_cover", false)
		for n in root.find_children("*", "Node3D", true, false):
			if n is Person and n.has_meta("pre_cover") and (n as Person).rig and (n as Person).rig.lock == 0:
				(n as Person).set_activity(str(n.get_meta("pre_cover")))
				n.remove_meta("pre_cover")
	tree.create_timer(secs, false).timeout.connect(up)


func avoid(p: Vector3, r: float) -> void:
	_avoid.append([p, r])


## Başın üstünde tutulan yuvarlak kalkan: el(ler) kalkanın ortasının altında tutar; kalkanı Rig her karede elin
## üstüne yerleştirir (Rig.shield_node). one_hand: yalnız sol el (sağ elde yük).
## Osmanlı hasır kalkanı (kalkan): ahşap göbek çevresine spiral örülmüş kamış, renkli iplikle dikili halkalar,
## demir göbek ve kenar. Blades.shield gibi yüzü +Z'ye bakar.
static func kalkan(parent: Node3D, thread: Color) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	# Kamış sargılar: açık ve koyu saman tonları sırayla (spiral örgü), ortası hafif kabarık
	for k in 7:
		var r := 0.3 - k * 0.04
		# Kurumuş kamış: koyu saman (açık sarı tonlar gece meşale ışığında başların üstünde sarı top gibi parlıyordu)
		var c := Color("8e7446") if k % 2 == 0 else Color("74603a")
		Props.cyl(n, r, 0.03 + k * 0.005, Vector3(0, 0, k * 0.004), c, Vector3(90, 0, 0), 20)
	# Renkli iplik dikiş halkaları (ince) ve demir kenar, demir göbek
	for r: float in [0.25, 0.17]:
		Props.ring(n, r - 0.008, r + 0.008, Vector3(0, 0, 0.022 + (0.3 - r) * 0.1), thread, Vector3(90, 0, 0))
	Props.ring(n, 0.295, 0.315, Vector3(0, 0, 0.0), Color("4a4a50"), Vector3(90, 0, 0))
	Props.ball(n, 0.06, Vector3(0, 0, 0.045), Color("6a6a72"), Vector3(1, 1, 0.6), 8)
	return n


static func overhead_shield(p: Person, color: Color, one_hand := false, wicker := false) -> Node3D:
	var n := Node3D.new()
	n.name = "OverShield"
	var parent: Node3D = p.rig.body if p.rig and p.rig.body else p
	parent.add_child(n)
	n.position = Vector3(0, 2.0, 0.05)
	if wicker:
		kalkan(n, color).scale = Vector3.ONE * 1.2
	else:
		Blades.shield(n, color, Color("9aa0a8")).scale = Vector3.ONE * 1.2
	# 0.99.137 (sahibi: "eskiler de var arada"): yeni karakterler her zaman açık; başın üstündeki kalkan da gerçek model
	# (Osmanlı hasırı → silah_kalkan_osm2, Bizans → silah_bizans_kalkan; prosedürel ağlar gizlenir, kalkan düğümü aynı)
	if GModel.acik():
		Kavrama.model_tak(n, "shield_osm" if wicker else "shield_biz")
	if p.rig:
		p.rig.shield_up = 1 if one_hand else 2
		p.rig.shield_node = n
	return n


## G38 (sahibi: "tüm karakterlerde el kol hareketleri bozuk"; 26 koşan muhafız): koşanlar kalkanı hep başının üstünde, iki kolu
## dümdüz havada taşıyordu; kalkan kişinin üstünde uçuyor gibi okunuyordu. Koşan asker kalkanı ön kolunda, gövdesinin
## önünde-yanında taşır (Rig.arm_shield, koşu pozu Rig._kalkan_kosu); yalnız ok yağmurunda durup çömelince başının üstüne
## kaldırır (kalkan_kaldir), yağmur geçince indirir (kalkan_indir). Kalkan tek düğümdür: ön kolla baş üstü arasında taşınır.
## GDERI_KOLKALKAN0=1: eskisi (hep başın üstünde)
static var KOL_KALKANI := not OS.has_environment("GDERI_KOLKALKAN0")
const SIPER_SN := 2.2              # ok yağmurunda çömelme süresi (sn)
const SIPER_R := 2.6               # yaylımın düştüğü yere bu kadar yakın koşanlar siner (m)


## Sağ ele düz kılıç (Person.equip'te "sword" yok: sessizce boş dönüyor, eli boş yumruk kalıyordu)
static func kilic_ver(p: Person) -> void:
	var er: Node3D = p.rig.elbow_r if p.rig else null
	if er == null:
		if not p.is_node_ready():
			p.ready.connect(func(): kilic_ver(p), CONNECT_ONE_SHOT)
		return
	p.set_meta("armed", true)
	var m := Node3D.new()
	m.name = "Kilic"
	m.set_meta("esya_tur", "spathion")
	er.add_child(m)
	m.position = Vector3(0, -0.28, 0.02)
	m.rotation_degrees = Vector3(60, 0, 0)
	Blades.spathion(m)


static func arm_shield(p: Person, color: Color, wicker := false) -> Node3D:
	var n := overhead_shield(p, color, false, wicker)
	if KOL_KALKANI:
		p.set_meta("armed", true)
		kalkan_indir(p)
	return n


## Kalkan ön kolun dış yüzünde (Rig._fit_arm_shield her karede oturtur; GDeri sol eli tutamağa götürür)
static func kalkan_indir(p: Person) -> void:
	var r: Rig = p.rig
	if not KOL_KALKANI or r == null or r.elbow_l == null or not is_instance_valid(r.shield_node) or not p.has_meta("armed"):
		return
	if r.arm_shield == r.shield_node:
		return
	var n := r.shield_node
	r.shield_up = 0
	n.reparent(r.elbow_l, false)
	n.position = Vector3(-0.08, -0.18, 0.12)
	r.arm_shield = n
	r.arm_shield_out = 0.6
	r.hold_yokla()
	p._el_karis_bas(KALKAN_SN)


static func kalkan_kaldir(p: Person) -> void:
	var r: Rig = p.rig
	if not KOL_KALKANI or r == null or r.body == null or not is_instance_valid(r.shield_node) or r.arm_shield != r.shield_node:
		return
	var n := r.shield_node
	n.set_meta("kalkan_kalk", KALKAN_SN)      # GDeri._kalkan_yerlestir: ön koldan başın üstüne bu sürede kayar
	n.reparent(r.body, true)
	r.arm_shield = null
	r.shield_up = 2
	r.hold_yokla()
	p._el_karis_bas(KALKAN_SN)

const KALKAN_SN := 0.35            # kalkanın ön kol ile baş üstü arasında geçişi (sn)


## Ok demeti: iple iki yerden bağlı 37 ok (uzunluk yerel Z boyunca, uçlar +Z; yarıçap Blades.DEMET_R). 0.99.137: gerçek
## görünüş (Blades.ok_demeti: ahşap sap, demir temren, tüy, ip; dış çizgi yok); eskisi 18 kalın çubuk + iki kutu bilezikti.
static func arrow_bundle(parent: Node3D) -> Node3D:
	return Blades.ok_demeti(parent)


const AZAP_COATS := [Color("8a3a2e"), Color("7a5a38"), Color("a07a48"), Color("5a4a3a")]
const JAN_COATS := [Color("2e4a7a"), Color("7a2a24"), Color("3a5a3a")]


## Osmanlı askeri: i'ye göre azap, yeniçeri ya da sipahi (araştırma: docs/SIEGE.md, kıyafet notu).
static func osm_look(i: int) -> Dictionary:
	match i % 5:
		0, 1, 2:
			return {"coat": AZAP_COATS[i % AZAP_COATS.size()], "pants": Color("5a4630"), "hat": "azap", "armor": "none",
				"beard": i % 2 == 0, "mustache": true, "n": 700 + i}
		3:
			var jc: Color = JAN_COATS[i % JAN_COATS.size()]
			return {"coat": jc, "robe": jc.darkened(0.1), "pants": Color("3a2a22"), "hat": "bork", "armor": "none",
				"mustache": true, "n": 700 + i}
		_:
			return {"coat": Color("6a3a2a"), "pants": Color("3a2a22"), "hat": "cicak", "armor": "mail", "beard": true, "n": 700 + i}


func _person(i: int, pos: Vector3) -> Person:
	var look: Dictionary = osm_look(i) if side == "osm" else {"coat": LOOKS[i % LOOKS.size()], "pants": Color("3a2a22"),
		"hat": "helm" if i % 4 != 3 else "", "beard": i % 2 == 0, "mustache": true, "n": 900 + i}
	var p := Person.new(look)
	p.set_meta("no_talk", true)
	# 0.99.137: kadro modeli tipi (Bizans yanında her dördüncüsü miğfersizdi: tipi yoktu, eski bebek kalıyordu; Bölüm 0, 26)
	p.set_meta("gderi_tip", "osm_asker" if side == "osm" else "biz_asker")
	add_child(p)
	p.global_position = pos
	return p


const YerSor := preload("res://scripts/level/yer_sor.gd")
func _ground(p: Vector3) -> Vector3:
	if flat:
		return Vector3(p.x, flat_y, p.z)
	if side == "osm" or YerSor.zemin.is_valid():
		return Vector3(p.x, Assault.ground_y(p.x, p.z), p.z)
	if SurSet.etkin != null and not SurSet.etkin.eski_mi:
		return SurSet.etkin.on_rubble(Vector3(p.x, 0, p.z))      # yeni sur seti (bölüm bağdaştırıcısı)
	return LandWalls.on_rubble(Vector3(p.x, 0, p.z))


## Koşanın bastığı yer. Hendeğin dibinde boydan boya koşan, kalas geçidin ALTINDAN geçer: ground_y orada kalasın üstünü
## verdiği için adam 0,3 sn'liğine 6 m yukarı sıçrayıp geri düşüyordu ("arada askerler silikleşip yok oluyor", 26o)
func _kosu_yeri(p: Vector3, boydan: bool) -> Vector3:
	var g := _ground(p)
	var ss := SurSet.etkin
	if not boydan or side != "osm" or flat or ss == null or ss.eski_mi or p.z < ss.hendek_z0() or p.z > ss.hendek_z1():
		return g
	for gc: Dictionary in ss.gecisler():
		if String(gc["tur"]) == "kalas" and absf(p.x - float(gc["x"])) <= 0.8:
			g.y = _ground(Vector3(float(gc["x"]) + 0.85 * (1.0 if p.x > float(gc["x"]) else -1.0), 0, p.z)).y
	return g


## "Siper!" herkese: sahnedeki bütün BattleExtras koşanları durur ve kökteki ayaktakiler çömelir.
static func all_take_cover(root: Node, except: Array) -> void:
	for b in root.get_tree().get_nodes_in_group("battle_extras"):
		(b as Node).call("take_cover")
	duck_all(root, except)


func populate(a: Vector3, b: Vector3, width: float, n_run: int, n_dead: int, n_wall: int, seed := 7) -> void:
	add_to_group("battle_extras")
	rng.seed = seed
	var along := (b - a)
	var perp := Vector3(-along.z, 0, along.x).normalized()
	for i in n_run:
		var off := perp * rng.randf_range(-width * 0.5, width * 0.5)
		var pa := _ground(a + off + along.normalized() * rng.randf_range(-2.0, 2.0))
		var pb := _ground(b + off + along.normalized() * rng.randf_range(-2.0, 2.0))
		var p := _person(i, pa)
		var kind := i % 5
		if side == "osm":
			# Azaplar hasır kalkanı ön kolunda (ok yağmurunda çömelip başının üstüne kaldırır), yeniçeri yay, sipahi mızrak
			match kind:
				0, 1, 2:
					arm_shield(p, [Color("8a2a2a"), Color("2e4a7a"), Color("6a4a2a")][i % 3], true)
				3:
					p.equip("bow")
				_:
					p.equip("spear")
		elif kind <= 2:
			arm_shield(p, [Color("7a2a24"), Color("3a4a6a"), Color("6a5a3a")][i % 3])
			kilic_ver(p)      # kalkanlı koşan savunucunun sağ eli boş yumruktu
		elif kind == 3:
			p.carry("barrel" if i % 10 == 3 else "earth")      # G38: elde dokusuz sekizgen prizma kova vardı (KUTU), kollar da onu tutmuyordu
		else:
			p.equip("spear_shield", Color("5a2a24"))
		# Şeritteki ilk yeri (ilk karede oraya sıçrayıp önceki koşanın üstüne düşmesin): boş bir yer
		var t0 := rng.randf()
		for k in 8:
			if not Unclip.crowded(p, _ground(pa.lerp(pb, t0)), 0.8):
				break
			t0 = fmod(t0 + 0.137, 1.0)
		p.global_position = _kosu_yeri(pa.lerp(pb, t0), absf(along.x) > absf(along.z))
		_runners.append({"p": p, "a": pa, "b": pb, "t": t0, "speed": rng.randf_range(3.4, 5.0), "dir": 1.0 if i % 2 == 0 else -1.0,
			"off": 0.0, "w": width * 0.5})
	_run_total = n_run
	var laid: Array[Vector3] = []
	for i in n_dead:
		var pos := _ground(a.lerp(b, rng.randf()) + perp * rng.randf_range(-width * 0.5, width * 0.5))
		# Yerde yatanlar üst üste düşmesin, koşanların başlangıç yerine de (VISAUDIT overlap, 26)
		for k in 10:
			var near := false
			for q: Vector3 in laid:
				near = near or Vector2(q.x - pos.x, q.z - pos.z).length() < 1.3
			for r: Dictionary in _runners:
				var rp: Vector3 = (r["p"] as Node3D).global_position
				near = near or Vector2(rp.x - pos.x, rp.z - pos.z).length() < 1.0
			if not near:
				break
			pos = _ground(a.lerp(b, rng.randf()) + perp * rng.randf_range(-width * 0.5, width * 0.5))
		laid.append(pos)
		var p := _person(100 + i, pos)
		var sirtustu := rng.randf() < 0.5
		_lay(p, sirtustu)
		var ok_n := rng.randi_range(1, 3)
		for k in maxi(1, ok_n - 1):
			_stick(p, Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.9, 1.35), 0.12), not sirtustu)
		if rng.randf() < 0.6:
			var sh := Node3D.new()
			add_child(sh)
			sh.global_position = pos + Vector3(rng.randf_range(-0.9, 0.9), 0.04, rng.randf_range(-0.9, 0.9))
			sh.rotation = Vector3(-PI * 0.5, rng.randf() * TAU, 0)
			if side == "osm":
				Kavrama.model_tak(kalkan(sh, Color("8a2a2a")), "shield_osm")      # ASCI 44: yerdeki kalkanlar düz diskti
			else:
				Kavrama.model_tak(Blades.shield(sh, Color("5a2a24"), Color("9aa0a8")), "shield_biz")
			if ok_n > 1:      # oklardan biri yerdeki kalkanda
				_stick(sh, Vector3(rng.randf_range(-0.13, 0.13), rng.randf_range(-0.16, 0.16), 0.05))
		if rng.randf() < 0.5:
			_leke.append([to_local(_ground(pos)), rng.randf_range(0.35, 0.55)])
	if n_dead > 0 and not flat:
		_yatan_oturt()
	for i in n_dead * 2:
		_debris(a.lerp(b, rng.randf()) + perp * rng.randf_range(-width * 0.6, width * 0.6))
	SavasAlani.lekeler(self, _leke, Color(0.17, 0.07, 0.05, 0.8), n_dead + 4)      # hepsi tek çizim
	_leke.clear()
	# Gedik ağzında kalkan kalkana duran küme (başlarının üstünde çatı gibi kalkanlar)
	var wall_c := _ground(LandWalls.BREACH + Vector3(0, 0, -3.2))
	for i in n_wall:
		var pos := _ground(wall_c + Vector3((i % 4) * 0.72 - 1.1, 0, -floorf(i / 4.0) * 0.7))
		var p := _person(200 + i, pos)
		p.look_at_from_position(pos, pos + Vector3(0, 0, 5), Vector3.UP)
		p.rotate_y(PI)
		overhead_shield(p, [Color("7a2a24"), Color("8a8e96")][i % 2])


## Yerde yatan: sırtüstü ya da yüzüstü, düz uzanmış, kollar açık; biraz yana dönük olabilir. Gövde yere değer
## (eskiden "düşüş" pozunda kalıyor, bacakları havada, yere değmeden eğik duruyorlardı).
func _lay(p: Person, back: bool) -> void:
	if p.rig:
		p.rig.shield_up = 0
		p.set_activity("dead")
		var rg := p.rig
		var hold := func() -> void:
			rg.lock += 1
		p.get_tree().create_timer(0.5, false).timeout.connect(hold)
	p.rotation = Vector3(-PI * 0.5 if back else PI * 0.5, rng.randf() * TAU, rng.randf_range(-0.15, 0.15))
	p.global_position = _ground(p.global_position) + Vector3(0, 0.13, 0)
	_yatan.append(p)
	p.add_to_group("yatan")


## Yatanlar gerçek zemine oturur. `_ground` yalnız molozu bilir, sur dibinin toprak eteğini bilmez: orada yatanların başı ve göğsü
## eteğin içindeydi. Çarpışmalar yerleşince ayak, bel ve baş altına ışınla bakılır; yerin en düz, boş (siper, kalas, başka yatan
## değmeyen) yönüne çevrilir, gerekirse bir adım yana alınır, eğimine yatırılır
const YATAN_BOY := 1.7
const YATAN_KALIN := 0.13
var _yatan: Array[Person] = []

func _yatan_oturt() -> void:
	for i in 3:
		await get_tree().physics_frame
	for i in _yatan.size():
		var p := _yatan[i]
		if i % 4 == 3:
			await get_tree().physics_frame
		if not is_instance_valid(p) or not p.is_inside_tree() or not p.visible:
			continue
		var sirt := p.rotation.x < 0.0
		var en := INF
		var sec: Array = []
		for k in 12 * 9:
			var kay := Vector3.ZERO if k < 12 else Basis(Vector3.UP, (k / 12) * TAU / 4.0) * Vector3(0.7 if k < 60 else 1.3, 0, 0)
			var ayak := p.global_position + kay
			var yaw := p.rotation.y + k * TAU / 12.0
			var yon := Basis(Vector3.UP, yaw) * (Vector3.FORWARD if sirt else Vector3.BACK)
			var y0 := Unclip.floor_y(p, ayak, 2.0, 3.0)
			var y1 := Unclip.floor_y(p, ayak + yon * YATAN_BOY * 0.5, 2.0, 3.0)
			var y2 := Unclip.floor_y(p, ayak + yon * YATAN_BOY, 2.0, 3.0)
			if is_nan(y0) or is_nan(y1) or is_nan(y2):
				continue
			var tumsek := y1 - (y0 + y2) * 0.5
			var puan := absf(tumsek) * 3.0 + maxf(0.0, absf(y2 - y0) / YATAN_BOY - 0.2) * 4.0 + k * 0.004
			if puan < en:
				var bas := Vector3(ayak.x, y0, ayak.z)
				puan += _yatan_dolu(p, bas, bas.lerp(Vector3(ayak.x, y2, ayak.z) + yon * YATAN_BOY, 0.5), Vector3(ayak.x, y2, ayak.z) + yon * YATAN_BOY)
			if puan < en:
				en = puan
				sec = [yaw, y0 + maxf(0.0, tumsek), atan2(y2 - y0, YATAN_BOY), ayak]
			if en < 0.06 + k * 0.004:
				break
		if sec.is_empty():
			continue
		p.rotation = Vector3((-PI * 0.5 + sec[2]) if sirt else (PI * 0.5 - sec[2]), sec[0], p.rotation.z)
		p.global_position = Vector3((sec[3] as Vector3).x, float(sec[1]) + YATAN_KALIN, (sec[3] as Vector3).z)


## Yatanın yerinde katı ya da başka yatan var mı (0: boş)
func _yatan_dolu(p: Person, a: Vector3, orta: Vector3, b: Vector3) -> float:
	var ceza := 0.0
	var q := PhysicsShapeQueryParameters3D.new()
	var kure := SphereShape3D.new()
	kure.radius = 0.2
	q.shape = kure
	q.collision_mask = 1
	for n: Vector3 in [a, orta, b]:
		q.transform = Transform3D(Basis.IDENTITY, n + Vector3(0, 0.36, 0))
		for h in p.get_world_3d().direct_space_state.intersect_shape(q, 4):
			if h["collider"] is StaticBody3D and not (h["collider"] as Node).get_parent() is Person:
				ceza += 0.6
				break
	for o in get_tree().get_nodes_in_group("yatan"):
		if o != p and is_instance_valid(o) and (o as Node3D).global_position.distance_to(a) < 4.0:
			var oa := (o as Node3D).global_position
			var ob := oa + (o as Node3D).global_basis.y.normalized() * YATAN_BOY
			var c := Geometry3D.get_closest_points_between_segments(a, b, oa, ob)
			ceza += maxf(0.0, 0.62 - Vector2(c[0].x - c[1].x, c[0].z - c[1].z).length()) * 2.0
	return ceza


var _leke: Array = []       # [yer, yarıçap]: populate sonunda toplu çizilir
const SavasAlani := preload("res://scripts/level/savas_alani.gd")


## Savaş enkazı: surdan düşmüş taş bloklar, kırık kılıçlar, yanan oklar, dağılmış barikat kalasları, kara lekeler.
func _debris(at: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = _ground(at)
	match rng.randi() % 5:
		0:
			# W19 #31: düşmüş taş bloklar Props.box (bej küp, KUTU) idi → onaylı taş öbeği modeli (0,4-0,55 m boy)
			var tg := GModel.koy(n, "tas_grubu_gri", Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), rng.randf() * 360.0,
				GModel.gercek_hedef("tas_grubu_gri", {"carpan": rng.randf_range(0.58, 0.8)}))
			if tg == null:
				for k in rng.randi_range(1, 3):
					Props.box(n, Vector3(rng.randf_range(0.35, 0.7), rng.randf_range(0.25, 0.45), rng.randf_range(0.3, 0.55)),
						Vector3(rng.randf_range(-0.6, 0.6), 0.15, rng.randf_range(-0.6, 0.6)), LandWalls.C_STONE.darkened(rng.randf_range(0.15, 0.4)),
						Vector3(rng.randf_range(-15, 15), rng.randf() * 180.0, rng.randf_range(-15, 15)))
		1:
			# Yere düşmüş kılıç: model varken yassı yatan kılıç modeli (namlu kutunun X'i, balçak yatay Y'si; kutu X ekseninde
			# 90° döner: Y yatay, Z dik), yoksa kabzalı kısa parça ve uzakta kopmuş uç (eski kutular)
			var kb := Props.box(n, Vector3(0.9, 0.16, 0.035), Vector3(0, 0.02, 0), Color("b8bec6"), Vector3(90, rng.randf() * 180.0, 0))
			if EsyaModel.agi_degistir(kb, "silah/silah_kilic", {"golge": false}) == null:
				kb.free()
				Props.box(n, Vector3(0.04, 0.012, 0.42), Vector3(0, 0.02, 0), Color("b8bec6"), Vector3(0, rng.randf() * 180.0, 0))
				Props.box(n, Vector3(0.2, 0.03, 0.04), Vector3(0, 0.03, -0.2), Color("7a6a4a"), Vector3(0, rng.randf() * 180.0, 0))
				Props.box(n, Vector3(0.04, 0.012, 0.3), Vector3(0.5, 0.02, 0.3), Color("b8bec6"), Vector3(0, rng.randf() * 180.0, 0))
		2:
			# Yanan oklar: toprağa saplı, ucunda alev
			for k in rng.randi_range(2, 4):
				var mi := MeshInstance3D.new()
				mi.mesh = Assault.arrow_mesh()
				n.add_child(mi)
				var p := Vector3(rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(-0.7, 0.7))
				# ucu toprakta (temreni havaya bakıyordu); üstüpü temrenin ardında sarılı, alev yere yakın
				mi.transform = Assault.sapli(p, Vector3(0, 0, 1.0 if side == "osm" else -1.0), rng, 0.0, false, Vector2(0.06, 0.12))
				preload("res://scripts/level/flame.gd").tongue(n, p + Vector3(0, 0.12, 0), 0.1, 0.2, 1.8)      # parlak sarı toptu, lamba gibi duruyordu
		3:
			# Dağılmış barikat kalasları
			for k in 3:
				var kl := Props.box(n, Vector3(0.22, 0.07, rng.randf_range(1.0, 1.8)), Vector3(rng.randf_range(-0.5, 0.5), 0.05 + k * 0.06, rng.randf_range(-0.4, 0.4)),
					Color("7a5634").darkened(rng.randf_range(0.0, 0.3)), Vector3(rng.randf_range(-6, 6), rng.randf() * 180.0, 0))
				# W19 #31: düz turuncu-kahve levha (KUTU) yerine kalas modeli (taşınan kalasla aynı eşleme, chapter20 "plank")
				EsyaModel.agi_degistir(kl, "esya_kalas", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "golge": false})
		4:
			_leke.append([to_local(n.global_position), rng.randf_range(0.4, 0.7)])


## Gövdeye (ya da kalkana) saplı ok: local yüzeydeki giriş noktası (ön yüz +z; sirt: arkadan). Ucu 8-14 cm içeride, tüyü
## dışarıda, yukarıdan aşağı geliyor (eskiden gövdeyi yandan delip geçen, rastgele dönük oklardı)
func _stick(p: Node3D, local: Vector3, sirt := false) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Assault.arrow_mesh()
	p.add_child(mi)
	var y := -1.0 if not sirt else 1.0
	var d := Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.7, -0.15), y).normalized()
	mi.transform = Transform3D(Basis.looking_at(-d, Vector3.UP) * Basis(Vector3.BACK, rng.randf() * TAU), Vector3(local.x, local.y, local.z * -y) - d * 0.4)


## G43 ŞERİT: koşan şeridin ucunda (ve yolu kapanınca) 4 m/sn'lik kökü tek karede ters çeviriyor, ayrılırken tek karede 40 cm
## yana atlıyordu: gövde sıçrıyor, ayak kayıyor, klip yarım saniyede 6-9 kez değişiyordu. Uca yaklaşırken yavaşlar, dönüşte
## durağandan hızlanır, yana adımını YAN_HIZ ile atar. GDERI_SERIT0=1: eskisi
static var _serit43 := not OS.has_environment("GDERI_SERIT0")
const SERIT_IVME := 7.0
const SERIT_AZ := 0.5
const YAN_IVME := 14.0
const YAN_HIZ := 2.6
const HIZ_AZ := 0.6                # karşılaşmada kesilen hızın tabanı (kurulduğu hızın oranı)
const HIZ_GERI := 0.5              # kesilen hızın geri gelişi (m/sn²)

func _serit_hizi(r: Dictionary, boy: float, delta: float) -> float:
	if r.has("hiz0"):
		r["speed"] = move_toward(float(r["speed"]), float(r["hiz0"]), HIZ_GERI * delta)
	var yon := float(r["dir"])
	var v: float = r.get("v", float(r["speed"]))
	if float(r.get("vyon", yon)) != yon:
		v = 0.0      # yeni döndü
	r["vyon"] = yon
	var kalan := (1.0 - float(r["t"]) if yon > 0.0 else float(r["t"])) * boy
	v = minf(move_toward(v, float(r["speed"]), SERIT_IVME * delta), maxf(sqrt(2.0 * SERIT_IVME * maxf(kalan, 0.0)), SERIT_AZ))
	r["v"] = v
	return v


func _process(delta: float) -> void:
	for r: Dictionary in _runners:
		if _cover:
			break
		var p: Person = r["p"]
		var pa: Vector3 = r["a"]
		var pb: Vector3 = r["b"]
		# Ayaklanıp düelloya giden (Melee.rally: gizli) şeridinde yürütülmez: gizliler birbirini görmüyor, dönünce ikisi
		# üçü aynı yerde beliriyordu (26 VISAUDIT overlap). Döndüğünde yeri doluysa şeridinde boş bir yere geçer.
		if not p.visible:
			r["hid"] = true
			continue
		if r.get("hid", false):
			r["hid"] = false
			var t0: float = r["t"]
			var side_off: float = r.get("off", 0.0)
			var lane0 := pb - pa
			lane0.y = 0.0
			var perp0 := lane0.normalized().cross(Vector3.UP) if lane0.length() > 0.01 else Vector3.RIGHT
			# Gizliyken kaydığı yan (side_off) bir katının içine düşüyorsa şeridin ortasına döner (26: yanındaki koşanlar
			# gizliyi yana itiyordu, dönünce iç surun içinde beliriyordu: CI'da WALKTHRU/VISAUDIT insolid)
			if Unclip.in_solid(p, _ground(pa.lerp(pb, t0) + perp0 * side_off), 0.18):
				side_off = 0.0
				r["off"] = 0.0
			for k in 8:
				var spot := _ground(pa.lerp(pb, t0) + perp0 * side_off)
				if not Unclip.crowded(p, spot, 0.8) and not Unclip.in_solid(p, spot, 0.18):
					break
				t0 = fmod(t0 + 0.137, 1.0)
			r["t"] = t0
			p.global_position = _kosu_yeri(pa.lerp(pb, t0) + perp0 * side_off, absf(lane0.x) > absf(lane0.z))
		# Ok yağmuru: durur, çömelir, kalkanı başının üstüne kaldırır; yağmur geçince kalkar ve koşusuna döner
		if float(r.get("siper", 0.0)) > 0.0:
			r["siper"] = float(r["siper"]) - delta
			if float(r["siper"]) <= 0.0:
				if p.rig and p.rig.activity == "crouch":
					p.set_activity("")
				kalkan_indir(p)
				r["kalk"] = 0.45
			continue
		if float(r.get("kalk", 0.0)) > 0.0:
			r["kalk"] = float(r["kalk"]) - delta      # doğrulurken yürümez (ayak yerinde)
			continue
		var t_old: float = r["t"]
		var boy := maxf(pa.distance_to(pb), 1.0)
		var hizi := float(r["speed"])
		if _serit43:
			hizi = _serit_hizi(r, boy, delta)
		var t: float = float(r["t"]) + delta * hizi * float(r["dir"]) / boy
		if t >= 1.0 or t <= 0.0:
			r["dir"] = -float(r["dir"])
			t = clampf(t, 0.0, 1.0)
		r["t"] = t
		# Önündekinin içinden geçmez: 1,5 ve 3 m önünde biri varsa (karşıdan koşan, yavaş koşan, duran) yana kayar;
		# tam karşıdaysa ikisi de kendi sağına geçer. Yol açılınca şeridine döner. (Eskiden şeritteki koşanlar karşılaşınca
		# birbirinin içinden geçiyordu.)
		var dsg := float(r["dir"])
		var lane := pb - pa
		lane.y = 0.0
		lane = lane.normalized() if lane.length() > 0.01 else Vector3.FORWARD
		var perp := lane.cross(Vector3.UP)          # sabit yan eksen (off bunun üstünde; dönüşte zıplamaz)
		var fwd := lane * dsg
		var right := perp * dsg
		var off: float = r.get("off", 0.0)
		var here := pa.lerp(pb, t) + perp * off
		var steer := 0.0
		for k: float in [1.5, 3.0]:
			var ahead := _it(p, here + fwd * k, 1.0) + KosuAgi.itis(get_tree(), here + fwd * k, 1.0)      # koşan kalabalık da engeldir
			ahead.y = 0.0
			if ahead.length() > 0.01:
				var lat := ahead.dot(right)
				steer += (signf(lat) if absf(lat) > ahead.length() * 0.25 else 1.0) * (2.0 if k < 2.0 else 1.0)
		var near := _it(p, here, 0.6) + KosuAgi.itis(get_tree(), here, 0.7)
		steer += near.dot(right) * 4.0
		var lim: float = float(r.get("w", 0.7)) + 0.6
		var want := off
		if absf(steer) > 0.01:
			var yana := clampf(steer, -1.0, 1.0) * 2.6 * dsg
			if _serit43:
				yana = move_toward(float(r.get("yhiz", 0.0)), yana, YAN_IVME * delta)
				r["yhiz"] = yana
			want = clampf(off + yana * delta, -lim, lim)
		else:
			r["yhiz"] = 0.0
			want = move_toward(off, 0.0, 0.6 * delta)
		var yan: float = r.get("yan", 0.0)      # _side_step'ten kalan yan adım
		if yan != 0.0:
			var ad := clampf(yan, -YAN_HIZ * delta, YAN_HIZ * delta)
			r["yan"] = yan - ad
			want = clampf(off + ad, -lim, lim)
		# Yana kaçtığı yer bir katının (sur, siper, sandık) içiyse oraya geçmez: şeridine doğru döner
		if absf(want) > absf(off) and Unclip.in_solid(p, _ground(pa.lerp(pb, t) + perp * want), 0.18):
			want = move_toward(off, 0.0, 1.2 * delta)
		off = want
		r["off"] = off
		var boydan := absf(pb.x - pa.x) > absf(pb.z - pa.z)
		var np := _kosu_yeri(pa.lerp(pb, t) + perp * off, boydan)
		# Şeridin yana kaymış hali bir katının (siper, sandık) içinden geçiyorsa ya da adım ince bir katının (siper)
		# yüzeyinden geçiyorsa şeride döner. Kenarına zaten sürtünen (gövdesi değen) yalnız oradan uzaklaşabilir.
		# Eskiden "zaten içinde" sayılıp tekerlekli siperin ucundan içine yürüyor, test hızında bir karede yana kayıp
		# 20 cm'lik siperin öbür yanına geçiyordu (37o, WALKTHRU)
		var cur := p.global_position
		if Unclip.crosses(p, cur, np) or (Unclip.in_solid(p, np, 0.17) and not Unclip.in_solid(p, cur, 0.17)):
			r["off"] = move_toward(off, 0.0, 2.0 * delta)
			np = _kosu_yeri(pa.lerp(pb, t) + perp * float(r["off"]), boydan)
			if Unclip.in_solid(p, np, 0.17) or Unclip.crosses(p, cur, np):
				r["t"] = t_old
				r["dir"] = -dsg
				continue
		# Son denetim: yeni yer ayakta birinin içindeyse ilerlemez (önündekini bekler); uzun sürerse geri döner
		if Unclip.blocks_step(p, p.global_position, np, 0.5) or _runner_near(p, p.global_position, np) \
				or KosuAgi.itis(get_tree(), np, 0.55).dot(np - p.global_position) < 0.0:      # koşanın dibine doğru adım atmaz
			r["t"] = t_old
			r["v"] = 0.0
			r["blk"] = float(r.get("blk", 0.0)) + delta
			if float(r["blk"]) > 0.6:
				r["blk"] = 0.0
				r["dir"] = -dsg
			continue
		r["blk"] = 0.0
		p.global_position = np
	_part_runners()
	if hit_every > 0.0 and not _runners.is_empty() and _fallen < int(_run_total * max_fallen_ratio) and _oyuncu_yakin():
		_hit_t -= delta
		if _hit_t <= 0.0:
			_hit_t = hit_every * rng.randf_range(0.6, 1.4)
			_hit(_runners[rng.randi() % _runners.size()])
	if assault:
		_arrow_t -= delta
		if _arrow_t <= 0.0 and not _runners.is_empty():
			_arrow_t = rng.randf_range(0.35, 0.8)
			var p: Person = (_runners[rng.randi() % _runners.size()] as Dictionary)["p"]
			assault.volley(p.global_position, 2.2, 6, side != "osm", 0.6 if side != "osm" else 0.0)
			if KOL_KALKANI:
				_siner(p.global_position)


## Vurulmalar yalnız oyuncu görecek kadar yakınken işler: uzakta saniyeler içinde bitiyor, sonradan gelen kimsenin
## düştüğünü görmüyordu (düşenlerin oranı aynı)
const VURUS_UZAK := 60.0

func _oyuncu_yakin() -> bool:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return true
	for r: Dictionary in _runners:
		var p: Node3D = r["p"]
		if is_instance_valid(p) and p.global_position.distance_squared_to(kam.global_position) < VURUS_UZAK * VURUS_UZAK:
			return true
	return false


## Yaylımın altında kalan kalkanlı koşanlar siner (kendi hızıyla koşan öbürleri yanlarından dolanır)
func _siner(at: Vector3) -> void:
	for r: Dictionary in _runners:
		var p: Person = r["p"]
		if not is_instance_valid(p) or not p.visible or p.rig == null or p.rig.lock > 0 or float(r.get("siper", 0.0)) > 0.0 \
				or p.rig.arm_shield == null or p.rig.arm_shield != p.rig.shield_node or p.rig.activity != "":
			continue
		if Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() > SIPER_R or LandWalls.rubble_y(p.global_position.x, p.global_position.z) > 0.1:
			continue
		r["siper"] = SIPER_SN * rng.randf_range(0.8, 1.3)
		p.set_activity("crouch")
		kalkan_kaldir(p)


## Bu karede daha önce yürümüş koşanlar (canlı konumları): Unclip.blocks_step'in kalabalık ızgarası karenin başında
## kurulur, aynı karede o yere yeni gelmiş koşanı görmez. Test hızında bir karede ~1,8 m ilerleyen iki koşan iç içe
## giriyordu (22o hendeği, 31o sokağı: VISAUDIT overlap).
## Unclip.push'un aynısı (aynı ızgara, aynı gezme sırası, aynı toplam), yalnız ucuz uzaklık elemesi pahalı görünürlük ve
## ata denetiminden önce (HIZ A11): bir koşan karede üç kez sorar, hücredeki kişilerin çoğu yarıçapın dışındadır.
static func _it(who: Node3D, p: Vector3, r: float) -> Vector3:
	if who == null or not who.is_inside_tree():
		return Vector3.ZERO
	var g := Unclip._crowd(who.get_tree())
	var out := Vector3.ZERO
	var c := Vector2i(floori(p.x / Unclip.PUSH_CELL), floori(p.z / Unclip.PUSH_CELL))
	var span := ceili(r / Unclip.PUSH_CELL)
	for dx in range(-span, span + 1):
		for dz in range(-span, span + 1):
			var cell = g.get(c + Vector2i(dx, dz))
			if cell == null:
				continue
			for o in cell:
				if not is_instance_valid(o) or o == who:
					continue
				var on := o as Node3D
				var op := on.global_position
				if absf(op.y - p.y) > 0.9:
					continue
				var d := Vector3(p.x - op.x, 0.0, p.z - op.z)
				var l := d.length()
				if l >= r or who.is_ancestor_of(on) or on.is_ancestor_of(who) or not on.is_visible_in_tree():
					continue
				if l < 0.02:
					var a := float(who.get_instance_id() % 6283) * 0.001
					d = Vector3(sin(a), 0.0, cos(a))
					l = 0.02
				out += d / l * (r - l) / r
	return out


func _runner_near(p: Person, from: Vector3, to: Vector3) -> bool:
	for o: Dictionary in _runners:
		var q: Person = o["p"]
		if q == p or not is_instance_valid(q) or not q.visible:
			continue
		var qp := q.global_position
		if absf(qp.y - to.y) > 0.9:
			continue
		var dn := Vector2(to.x - qp.x, to.z - qp.z).length()
		if dn < 0.5 and dn < Vector2(from.x - qp.x, from.z - qp.z).length():
			return true
	return false


## Aynı karede birlikte ilerleyenler (aynı hızla yan yana koşan iki kişi, test hızında bir karede birbirinin üstünden
## atlayan karşılıklı ikisi) adım denetiminden kaçar: kare sonunda 0,55 m'den yakın iki koşandan biri ayrılır. Aynı yöne
## koşuyorlarsa arkadaki yavaşlar ve yanına açılır, karşılıklıysa biri geri döner.
func _part_runners() -> void:
	if _cover:
		return
	for i in _runners.size():
		var ra: Dictionary = _runners[i]
		var pa: Person = ra["p"]
		if not is_instance_valid(pa) or not pa.visible:
			continue        # gizli (düelloya ayaklanmış) yerinde durur: yanından geçen onu yana itmez
		for j in range(i + 1, _runners.size()):
			var rb: Dictionary = _runners[j]
			var pb: Person = rb["p"]
			if not is_instance_valid(pb) or not pb.visible:
				continue
			var d := Vector2(pa.global_position.x - pb.global_position.x, pa.global_position.z - pb.global_position.z)
			if d.length() >= 0.55 or absf(pa.global_position.y - pb.global_position.y) > 0.9:
				continue
			# G43'te yan adım karelere yayılır: çift ayrılırken hız ve yön her karede değil bir kez değişir; kurulduğu hız da
			# saklanır. Yoksa ikisi sırayla birbirinin 0,85'ine iniyor, bir daha hızlanmıyor, koşanlar sürünüp şeridi tıkıyordu
			var ayriliyor := float(ra.get("yan", 0.0)) != 0.0 or float(rb.get("yan", 0.0)) != 0.0
			if float(ra["dir"]) == float(rb["dir"]):
				var slow: Dictionary = ra if float(ra["speed"]) < float(rb["speed"]) else rb
				var fast: Dictionary = rb if slow == ra else ra
				if not ayriliyor:
					var yeni := float(slow["speed"]) * 0.85
					if _serit43:
						if not fast.has("hiz0"):
							fast["hiz0"] = fast["speed"]
						yeni = maxf(yeni, float(fast["hiz0"]) * HIZ_AZ)
					fast["speed"] = yeni
				_side_step(fast, 0.4 if float(slow.get("off", 0.0)) <= float(fast.get("off", 0.0)) else -0.4)
			elif not ayriliyor:
				rb["dir"] = -float(rb["dir"])
				_side_step(rb, 0.4)


## Ayrılan koşan şeridinde yana açılır; o yan bir katının (sur, siper) içiyse öbür yana, ikisi de doluysa yerinde kalır.
## Bir sonraki adım denetimi yana açılmış yeri katının içinde bulursa geri çeviriyordu ama koşan katının yüzeyine
## yapışık kalıyordu (26, iç surun dibindeki şerit).
func _side_step(r: Dictionary, by: float) -> void:
	var p: Person = r["p"]
	var pa: Vector3 = r["a"]
	var pb: Vector3 = r["b"]
	var lane := pb - pa
	lane.y = 0.0
	var perp := lane.normalized().cross(Vector3.UP) if lane.length() > 0.01 else Vector3.RIGHT
	var lim := float(r.get("w", 0.7)) + 0.6
	var off := float(r.get("off", 0.0))
	for d: float in [by, -by]:
		var o := clampf(off + d, -lim, lim)
		if not Unclip.in_solid(p, _ground(pa.lerp(pb, float(r["t"])) + perp * o), 0.18):
			if _serit43:
				if float(r.get("yan", 0.0)) == 0.0:
					r["yan"] = o - off
			else:
				r["off"] = o
			return


## Ok yiyen koşan: kalkanı düşer, geriye devrilir, yerde kalır (oklar gövdesinde).
func _hit(r: Dictionary) -> void:
	var p: Person = r["p"]
	if not p.visible:
		return            # düelloya gitmiş (gizli): dönünce yerde yatan biri olarak belirmesin
	for av: Array in _avoid:
		if p.global_position.distance_to(av[0]) < float(av[1]):
			return
	_runners.erase(r)
	_fallen += 1
	if p.has_meta("pre_cover"):
		p.remove_meta("pre_cover")      # siper sürerken vurulan: siper bitince yatanı ayakta pozuna çeviriyordu
	var sh := p.find_child("OverShield", true, false) as Node3D
	if sh:
		sh.reparent(self)
		var st := sh.create_tween().set_parallel(true)
		st.tween_property(sh, "global_position", _ground(sh.global_position) + Vector3(rng.randf_range(-0.6, 0.6), 0.04, rng.randf_range(-0.6, 0.6)), 0.45)
		st.tween_property(sh, "rotation", Vector3(-PI * 0.5, rng.randf() * TAU, 0), 0.45)
	var back := rng.randf() < 0.65
	_stick(p, Vector3(0.05, 1.25, 0.14), not back)
	if p.rig:
		p.rig.shield_up = 0
		p.rig.shield_node = null
		p.rig.arm_shield = null
		p.rig.activity = "fall"
	var tw := p.create_tween().set_parallel(true)
	tw.tween_property(p, "rotation:x", -PI * 0.5 if back else PI * 0.5, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(p, "global_position:y", p.global_position.y + 0.14, 0.5)
	var freeze := func() -> void:
		if p.rig:
			p.set_activity("dead")
			var rg := p.rig
			var hold := func() -> void:
				rg.lock += 1
			p.get_tree().create_timer(0.3, false).timeout.connect(hold)
	tw.chain().tween_callback(freeze)

extends Node3D
## CANLI SUR (Garrison.karsi_sur): Osmanlı tarafından bakılan surun gediğin iki yanındaki savunucuları. Hepsi gerçek kişi;
## yan yana iki kişi aynı işte değil: okçu, arbaletli ve taşçı Nisanci ile oyuncuya ve dostlarına atar, mızraklı dürter
## (spear_loop), arkada ok demeti ve taş taşıyanlar koşar, bölükbaşı gösterip bağırır, arada biri vurulup siperin ardına
## düşer, yerine bir başkası kalkar. Sahibi (26 Aralık): "siperin üstündeki askerler dümdüz, hep aynı hareketi yapıyor".
##   var sur_er := Garrison.karsi_sur(self, sur, player, {"dost": azaplar})
##   sur_er.yaylim(merkez, 10)      # okçular o yere hep birlikte atar (uyarıyla çağır: okların inişi ~2,4 sn sonra)
##   sur_er.tas_at(yer)             # o yere en yakın taşçı taş kaldırıp atar; döner: Nisanci ya da null (kimse uygun değil)
##   sur_er.sus() / sur_er.basla()   ·   GunRange'e "targets": sur_er.hedefler()   (görünen herkes tüfekle vurulabilir)

const Yigilma := preload("res://scripts/npc/yigilma.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")

var oyuncu: Player
var on: Array = []                # {"p": Person, "n": Nisanci | null, "rol": String}
var gezen: Array = []             # {"p", "x0", "x1", "z", "y", "hiz", "hedef", "dur", "rol"}
var sustu := false
var toplar: Array = []            # surdaki küçük topların ağızları (dış kule tepeleri; Garrison.karsi_sur doldurur)
var vurulma := Vector2(11.0, 24.0)
var _vt := 14.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1453
	_vt = _rng.randf_range(6.0, vurulma.y)


## Bu surdaki nişancılar (bölüm sinyal bağlamak ya da payı değiştirmek isterse)
func nisancilar(silah := "") -> Array:
	var out: Array = []
	for a: Dictionary in on:
		var n = a["n"]
		if is_instance_valid(n) and (silah == "" or str(n.silah) == silah):
			out.append(n)
	return out


## Hedef listesi değişti (yeni bölük geldi, biri düştü)
func dostlar(l: Array) -> void:
	for n in nisancilar():
		n.dost = l


func pay_ver(pay: float) -> void:
	for n in nisancilar():
		n.pay = pay


## Okçular ve arbaletliler hep birlikte: merkezin çevresine (r yarıçap) adet ok. Döner: atan sayısı
func yaylim(merkez: Vector3, adet: int, r := 5.0, oyuncu_yani := 0.0) -> int:
	var l := nisancilar("yay") + nisancilar("arbalet")
	l.sort_custom(func(a, b) -> bool: return absf(a.kisi.global_position.x - merkez.x) < absf(b.kisi.global_position.x - merkez.x))
	var k := 0
	for n in l:
		if k >= adet:
			break
		var u := r * sqrt(_rng.randf())
		if k == 0 and oyuncu_yani > 0.0:
			u = oyuncu_yani      # biri hep dibine: oku nereden yediği görülsün
		var a := _rng.randf() * TAU
		var q := merkez + Vector3(cos(a) * u, 0, sin(a) * u)
		q.y = Nisanci.zemin_y(self, q, merkez.y)
		if n.at_simdi(q):
			k += 1
	return k


## Yaylımın okları kaç saniyede iner (en uzak okçudan)
func varis_sn(yer: Vector3) -> float:
	var s := 0.0
	for n in nisancilar("yay") + nisancilar("arbalet"):
		if n.saglam():
			s = maxf(s, n.varis_sn(yer))
	return s


## Yay tutanların yerleri (dünya; Assault.atanlar): yaylımın kalabalığı da görünen insanların elinden çıksın
func okcu_yerleri() -> Array:
	var out: Array = []
	for a: Dictionary in on:
		var p := a["p"] as Person
		if is_instance_valid(p) and str(a["rol"]) in ["yay", "arbalet"]:
			out.append(p.global_position + Vector3(0, 1.5, 0.35))
	return out


## Bu x aralığındakiler çekilir / geri gelir (ekran karartıkken: atış sahnesinin hedefleri oraya dizilir).
## dogrul: karartma yokken geri gelirler: siperin ardından teker teker doğrulurlar (aşağıdan bakana)
func bosalt(x0: float, x1: float, bos := true, dogrul := false) -> void:
	for a: Dictionary in on + gezen:
		var p := a["p"] as Person
		if is_instance_valid(p) and p.position.x > x0 and p.position.x < x1:
			p.visible = not bos
			p.process_mode = Node.PROCESS_MODE_DISABLED if bos else Node.PROCESS_MODE_INHERIT
			if dogrul and not bos:
				var y := p.position.y
				p.position.y = y - 1.9
				var tw := p.create_tween()
				tw.tween_interval(_rng.randf_range(0.2, 2.2))
				tw.tween_property(p, "position:y", y, 0.55).set_trans(Tween.TRANS_SINE)


func tas_at(yer: Vector3) -> Node:
	var l := nisancilar("tas")
	l.sort_custom(func(a, b) -> bool: return a.kisi.global_position.distance_to(yer) < b.kisi.global_position.distance_to(yer))
	for n in l:
		if n.kisi.global_position.distance_to(yer) < 22.0 and n.at_simdi(yer):
			return n
	return null


## Surdaki küçük top bir taş gülle atar: kule tepesinde parlama ve duman, gülle havada görünür, sn sonra `yer`e iner (toprağı
## bölüm kaldırır). Eskiden yalnız ıslık vardı, gülle atansız düşüyordu
func gulle(yer: Vector3, sn := 0.9) -> void:
	if toplar.is_empty():
		return
	var a: Vector3 = toplar[0]
	for t: Vector3 in toplar:
		if t.distance_to(yer) < a.distance_to(yer):
			a = t
	Vfx.explosion(self, a, 0.45)
	Vfx.dust(self, a + Vector3(0, 0.2, 0.6), 1.4)
	DostTepki.tehdit(get_tree(), yer, "tas", sn)
	var top := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 10
	sm.rings = 6
	sm.material = Props.mat(Color("6a645c"))
	top.mesh = sm
	add_child(top)
	var y0 := maxf(4.0, a.distance_to(yer) * 0.08)
	var tw := top.create_tween()
	tw.tween_method(func(k: float) -> void: top.global_position = a.lerp(yer, k) + Vector3(0, 4.0 * y0 * k * (1.0 - k), 0), 0.0, 1.0, sn)
	tw.tween_callback(top.queue_free)


## Oyuncunun tüfeğine hedef olarak bu surdakiler (GunRange "targets"): mazgalda gözle görülen herkes vurulabilir; vurulan siperin
## ardına yığılır, bir süre sonra yerine başkası kalkar
func hedefler() -> Array:
	var out: Array = []
	for a: Dictionary in on:
		var p := a["p"] as Person
		if is_instance_valid(p):
			p.set_meta("vuruldu", _dus.bind(p))
			out.append(p)
	return out


func sus() -> void:
	sustu = true
	for n in nisancilar():
		n.dur()
	Garrison.sakin_yap(self, true)


func basla() -> void:
	sustu = false
	for n in nisancilar():
		n.surdur()
	Garrison.sakin_yap(self, false)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	for g: Dictionary in gezen:
		_gez(g, delta)
	if sustu:
		return
	_vt -= delta
	if _vt <= 0.0:
		_vt = _rng.randf_range(vurulma.x, vurulma.y)
		_vur()


## Arkadaki yol: demet taşıyan bir uçtan öbürüne koşar, bırakıp döner; bölükbaşı yürür, durur, ovayı gösterir, bağırır
func _gez(g: Dictionary, delta: float) -> void:
	var p := g["p"] as Person
	if not is_instance_valid(p) or p.rig == null or p.rig.lock > 0:
		return
	if float(g["dur"]) > 0.0:
		g["dur"] = float(g["dur"]) - delta
		if float(g["dur"]) <= 0.0:
			if p.rig.activity == "crouch" or p.rig.activity == "lean_down":
				p.set_activity("")
			g["hedef"] = _rng.randf_range(float(g["x0"]), float(g["x1"]))
		else:
			p.rotation.y = lerp_angle(p.rotation.y, 0.0, clampf(delta * 5.0, 0.0, 1.0))      # ovaya bakar
		return
	var dx := float(g["hedef"]) - p.position.x
	if absf(dx) < 0.15:
		g["dur"] = _rng.randf_range(1.2, 3.6)
		var q := _rng.randf()
		if str(g["rol"]) == "bas":
			p.emote("point" if q < 0.6 else "cheer")
			var cam := get_viewport().get_camera_3d()
			if q < 0.45 and cam and cam.global_position.distance_to(p.global_position) < 60.0:
				Nisanci.ses_at(p, "war_cry", -12.0, _rng.randf_range(0.9, 1.05))
		elif q < 0.5:
			p.set_activity("crouch")
		return
	p.position.x += signf(dx) * minf(float(g["hiz"]) * delta, absf(dx))


## Bizim oklardan biri isabet eder: siperin ardına yığılır; 6-9 sn sonra (aşağıdan görünmezken) yerine başkası kalkar
func _vur() -> void:
	if oyuncu != null and is_instance_valid(oyuncu) and oyuncu.global_position.y > 5.0:
		return      # oyuncu sur yolunda: gözünün önünde kimse dirilmez
	var ad: Array = on.filter(func(a: Dictionary) -> bool:
		return is_instance_valid(a["p"]) and (a["p"] as Person).rig != null and (a["p"] as Person).rig.lock == 0 and not (a["p"] as Person).has_meta("yigilma"))
	if ad.size() < 6:
		return
	_dus(Vector3.INF, (ad[_rng.randi() % ad.size()] as Dictionary)["p"] as Person)


func _dus(_atan: Vector3, p: Person) -> void:
	if not is_instance_valid(p) or p.has_meta("yigilma"):
		return
	p.set_meta("ducked", true)      # yığılmışken yeniden vurulmaz
	var y: Node = Yigilma.baslat(p, {"itme": Vector3(_rng.randf_range(-0.4, 0.4), 0.3, -1.4), "h": 1.4, "v0": Vector3(0, 0, -0.3), "diz": 1.0, "sure": 2.0})
	if y == null:
		return
	Nisanci.ses_at(p, "fall_scream", -13.0, _rng.randf_range(0.95, 1.1))
	await get_tree().create_timer(_rng.randf_range(6.0, 9.0), false).timeout
	if not is_instance_valid(p) or not p.has_meta("yigilma"):
		return
	while is_instance_valid(oyuncu) and oyuncu.global_position.y > 5.0:
		await get_tree().create_timer(3.0, false).timeout
		if not is_instance_valid(p):
			return
	Yigilma.birak_kisi(p)
	p.remove_meta("ducked")
	p.set_activity("crouch")
	await get_tree().create_timer(_rng.randf_range(1.0, 2.5), false).timeout
	if is_instance_valid(p) and p.rig != null and p.rig.activity == "crouch":
		p.set_activity("")

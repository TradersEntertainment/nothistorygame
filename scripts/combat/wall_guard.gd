class_name WallGuard
extends Node3D
## Sur yolunda canlı savunan: uzak kalabalık (MultiMesh) yerine gerçek asker. Oyuncu yakındayken ona döner ve başını
## çevirir; yanına sokulursa mızrağıyla dürter (can götürür, sendeletir). `active` kapalıyken yalnız bakar.
## Bölüm Blachernae.live_spots'tan kurar: WallGuard.spawn_all(scene, walls.live_spots, player)
## is_ver(guards, player, {...}): savaş sürerken boş durmazlar. Sırayla okçu, taşçı, arbaletçi, mızraklı: aşağıya atar, taş yuvarlar,
## mazgaldan eğilir (combat/nisanci.gd; oyuncuya atmazlar, pay 0). Oyuncu yanlarına sokulunca işi bırakır, kılıca davranırlar.
## okcu(scene, yer, p, coat, {...}): bölümün emriyle atan okçu (30o'nun ok yağmuru): `nisanci()` ile atılır; öbürleri gibi yer açar, dövüşür, kaçar.
## Oyuncu surdayken hepsini SurNobeti yönetir (`nobet`): üstüne yürüyenler kılıç boyuna gelir, öbürleri üç adım geride silahı çekili
## bekler, dövüş kazanılınca sur yolu boyunca kaçar. Bu sırada kimse kendi başına dürtmez. Düşenin yerine, kimse bakmazken yenisi gelir.

const SapTut := preload("res://scripts/npc/sap_tut.gd")
const NOTICE := 28.0       # bu mesafede oyuncuya döner
const REACH := 2.3         # bu mesafede dürter
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const AyniKisi := preload("res://scripts/npc/ayni_kisi.gd")
const ISLER := ["yay", "tas", "arbalet", "mizrak"]
const FIGUR := [17.0, 21.0]      # vekil figür: 21 m'den uzakta figür (npc/sur_gorevi.gd), 17 m'den yakında kendi gövdesi
const YAKIN := 9.0         # oyuncu bu kadar yakın ve aynı kattaysa iş durur, silah çekilir
const ARA := 3.0           # dövüşe girmeyen, oyuncuya bundan çok sokulmaz (m)
const HABER := 0.42        # dürtüşten önce mızrağın geri çekildiği an (sn): geri adım atan ya da kalkanını kaldıran kurtulur
const COATS := [Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a"), Color("2e4a6a"), Color("5a2a6a")]

var soldier: Soldier
var player: Player
var active := true
var damage := 9.0
var son_can := 0.0         # dürtme canı bunun altına indirmez, yalnız iter. Oyuncudan dövüş değil iş (tespit karesi) beklenen yerde 25
var pokes := 0
var _cool := 0.0
var _home := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
var is_ad := ""            # yay | tas | arbalet | mizrak | ""
var _nis: Node             # Nisanci
var _ev_yon := 0.0
var _isde := false
var _egil := 0.0
var _uzak_t := 0.0
var _eski_silah: Array = []      # işin silahı (kılıç çekilince gizlenir)
var _kilic: Array = []
var _gorev: Node           # SurGorevi: uzaktayken yerine geçen figür (is_ver "gorev")
var _fig := -1
var _figur := false
var _gecis := 0.0          # figür çizime girene dek kendi gövdesi görünür kalır (arada kimse yokken bir an boş kalıyordu)
var nobet: Node            # SurNobeti (combat/sur_nobeti.gd)
var onde := false          # üstüne yürüyenlerden
var _silah_tur := "spear"
var _nis_ayar := {}
var _git := Vector3.INF
var _git_hiz := 2.0
var _git_t := 0.0
var _geri_geri := false
var _yan := 0.0
var _bak_t := 0.0
var _yerinden := false     # yerinden sur nöbeti oynattı: ortalık yatışınca mazgalına döner
var _son_yer := Vector3.INF
var _bos_t := 0.0


## Savaş işi: i. nöbetçi ISLER sırasından. opts: "dost" (Array: aşağıda hedef olabilecek kişiler), "alev" (0..1), "atla" (sıralar: iş almaz),
## "gorev" (SurGorevi): uzaktayken yerini aynı model, aynı kumaşla iş başındaki figür tutar (kare süresi); spawn_all ile AYNI karede çağrılmalı
static func is_ver(guards: Array[WallGuard], p: Player, opts := {}) -> void:
	for i in guards.size():
		var g := guards[i]
		if i in opts.get("atla", []) or not is_instance_valid(g) or not is_instance_valid(g.soldier):
			continue
		var ad: String = ISLER[i % ISLER.size()]
		g.is_ad = ad
		g._ev_yon = g.rotation.y
		var gv = opts.get("gorev", null)
		if gv != null and ad != "arbalet":      # arbaletin figürü yok: o hep kendi gövdesiyle
			g._fig = gv.vekil_ekle(g.global_position, g.global_rotation.y, {"yay": "okcu", "tas": "tas", "mizrak": "mizrak"}[ad], g.soldier.coat)
			if g._fig >= 0:
				g._gorev = gv
				AyniKisi.kopya_giysisi(g.soldier, gv.model(g._fig), gv.kaftan(g._fig))
		if ad == "mizrak":
			g._egil = g._rng.randf_range(0.5, 3.0)
			g._isde = true
			continue
		for e in g._elde():      # mızrağını duvara dayadı: iki eli yayda, taşta
			e.visible = false
		if g.soldier.rig:
			g.soldier.rig.arm_shield = null
		g._nis_ayar = {"silah": ad, "dost": opts.get("dost", []) if ad != "tas" else [], "pay": 0.0, "menzil": 60.0, "yurur": false, "isaret": false,
			"alev": float(opts.get("alev", 0.0)) if ad == "yay" else 0.0, "bekle": Vector2(1.2, 3.4), "bos": Vector2(2.4, 4.6) if ad == "tas" else Vector2(15.0, 40.0)}
		g._nis = Nisanci.tak(g.soldier, p, g._nis_ayar)
		g._isde = true


## Bölümün okçusu: oklarını bölüm attırır (nisanci().at_simdi). ayar: Nisanci.tak'ın değerleri
static func okcu(scene: Node3D, yer: Vector3, p: Player, coat: Color, ayar: Dictionary) -> WallGuard:
	var g := WallGuard.new()
	g.player = p
	g.active = false
	g._rng.seed = hash(yer.snapped(Vector3.ONE * 0.1))
	scene.add_child(g)
	g.position = yer
	g._home = g.global_position
	g._silah_tur = "bow"
	g.is_ad = "yay"
	g._nis_ayar = ayar
	g._er_koy(coat)
	g._isde = true
	return g


func nisanci() -> Node:
	return _nis if is_instance_valid(_nis) else null


## Mazgalı değişti (bölüm koydu): yeni yeri orası, işinin başında
func yerles(yer: Vector3, yon := 0.0) -> void:
	if not saglam():
		yenile()
	_git = Vector3.INF
	_yerinden = false
	global_position = yer
	rotation.y = yon
	_home = yer
	_ev_yon = yon
	soldier.position = Vector3.ZERO
	visible = true
	soldier.visible = true
	set_process(true)
	_isde = false
	_ise_don()


func _er_koy(coat: Color) -> void:
	soldier = Soldier.new(coat, "stand", "helm")
	soldier.set_meta("no_talk", true)
	soldier.set_meta("climber", true)
	if _gorev != null and is_instance_valid(_gorev) and _fig >= 0:
		AyniKisi.kopya_giysisi(soldier, _gorev.model(_fig), _gorev.kaftan(_fig))
	add_child(soldier)
	soldier.equip(_silah_tur, COATS[_rng.randi() % COATS.size()])
	if _nis_ayar.is_empty():
		return
	if _silah_tur != "bow":
		for e in _elde():
			e.visible = false
		if soldier.rig:
			soldier.rig.arm_shield = null
	_nis = Nisanci.tak(soldier, player, _nis_ayar)


## Gövdesi yerinde ve ayakta mı (dövüşe verilen, ölen, gizlenen değil)
func saglam() -> bool:
	return is_instance_valid(soldier) and soldier.get_parent() == self and not soldier.has_meta("corpse") and (_figur or soldier.visible)


## Düşenin yerine arkadan yenisi gelir
func yenile() -> void:
	for c in get_children():
		if c is Soldier:
			c.queue_free()
	_eski_silah.clear()
	_kilic.clear()
	_er_koy(COATS[_rng.randi() % COATS.size()])
	_git = Vector3.INF
	_yerinden = false
	_bos_t = 0.0
	onde = false
	global_position = _home
	rotation.y = _ev_yon
	_isde = is_ad != ""


## Dürtme, itme, geri çekilme: gövdesi dövüşteyken ya da yatarken nöbetçinin kendisi iş görmez (ölünün yeri oyuncuyu dürtüyordu)
func _bos(dt: float) -> void:
	if not is_instance_valid(nobet) or (is_instance_valid(soldier) and soldier.get_parent() != self and not soldier.has_meta("corpse")):
		_bos_t = 0.0
		return
	_bos_t += dt
	if _bos_t < 12.0 or nobet.yonetir() or not visible or player.global_position.distance_to(_home) < 14.0:
		return
	var cam := get_viewport().get_camera_3d()
	if not NightArmy._gorulmez(cam, _home) and cam.global_position.distance_to(_home) < 45.0:
		_bos_t = 10.0
		return
	if is_instance_valid(soldier) and soldier.get_parent() == self and not soldier.has_meta("corpse"):      # çekilip gizlenen: kendisi döner
		soldier.visible = true
		soldier.process_mode = Node.PROCESS_MODE_INHERIT
		soldier.position = Vector3.ZERO
		_bos_t = 0.0
		return
	yenile()


# ------------------------------------------------------------------ yürüme (sur nöbeti)

## Yürür ya da koşar; geri: yüzü oyuncuda, geri geri. Önüne çıkanın (nöbetçi, düellocu, oyuncu) yanından geçer
func yuru(h: Vector3, hiz := 2.4, geri := false) -> void:
	if not saglam() or _figur:
		return
	if _git == Vector3.INF:
		_git_t = 0.0
		_bak_t = 0.0
	_git = h
	_git_hiz = hiz
	_yerinden = true
	if geri != _geri_geri or not geri:
		_geri_geri = geri
		if geri:
			soldier.set_meta("geri_yuru", true)
		elif soldier.has_meta("geri_yuru"):
			soldier.remove_meta("geri_yuru")


func dur() -> void:
	_git = Vector3.INF
	_son_yer = global_position
	if _geri_geri:
		_geri_geri = false
		if is_instance_valid(soldier) and soldier.has_meta("geri_yuru"):
			soldier.remove_meta("geri_yuru")


func yolda() -> bool:
	return _git != Vector3.INF


func _yuru_adim(dt: float) -> void:
	var p := global_position
	var d := Vector3(_git.x - p.x, 0, _git.z - p.z)
	var u := d.length()
	_git_t += dt
	if u < maxf(0.08, _git_hiz * dt) or _git_t > 9.0:
		dur()
		return
	var y := d / u
	var yan := y.cross(Vector3.UP)
	_bak_t -= dt
	if _bak_t <= 0.0:
		_bak_t = 0.12
		_yan = 0.0
		var l: Array = Unclip.yakindakiler(get_tree(), p + y * 0.6, 1.0)
		l.append(player)
		for o in l:
			if not is_instance_valid(o) or o == soldier:
				continue
			var v: Vector3 = (o as Node3D).global_position - p
			if absf(v.y) > 1.2:
				continue
			v.y = 0.0
			if v.dot(y) > 0.0 and v.dot(y) < 1.3 and absf(v.dot(yan)) < 0.65 and v.length() < u + 0.3:
				_yan = -1.0 if v.dot(yan) > 0.0 else 1.0
				break
		if _yan != 0.0 and Unclip.in_solid(self, p + (y + yan * _yan) * 0.35, 0.2):
			_yan = -_yan
		if Unclip.in_solid(self, p + (y + yan * _yan).normalized() * 0.4, 0.2):
			dur()
			return
		var fy := Unclip.floor_y(self, p + y * 0.3, 0.6, 0.9)
		if is_nan(fy):
			dur()
			return
		global_position.y = move_toward(global_position.y, fy, 0.12)
	var n := p + (y + yan * _yan).normalized() * _git_hiz * dt
	var o := Vector3(n.x - player.global_position.x, 0, n.z - player.global_position.z)
	if o.length() < 0.8 and absf(player.global_position.y - p.y) < 1.4 and o.length() < Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length():
		n = player.global_position + (o.normalized() if o.length() > 0.02 else -y) * 0.8
	global_position = Vector3(n.x, global_position.y, n.z)
	_son_yer = global_position
	var bak := player.global_position - global_position if _geri_geri else y
	rotation.y = lerp_angle(rotation.y, atan2(bak.x, bak.z), clampf(dt * 8.0, 0.0, 1.0))


## p'den en az r uzakta, zemini olan, boş bir yer: önce tam tersi yön, sonra iki yana açılarak
func _kenara(p: Vector3, r: float) -> Vector3:
	var b := Vector3(global_position.x - p.x, 0, global_position.z - p.z)
	b = b.normalized() if b.length() > 0.05 else Vector3(cos(_ev_yon), 0, -sin(_ev_yon))
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var h := p + b.rotated(Vector3.UP, a) * r
		if _bos_yer(h):
			return Vector3(h.x, global_position.y, h.z)
	return Vector3.INF


func _bos_yer(h: Vector3) -> bool:
	h.y = global_position.y
	var fy := Unclip.floor_y(self, h, 0.6, 0.8)
	return not is_nan(fy) and absf(fy - h.y) < 0.4 and not Unclip.in_solid(self, h, 0.22) and not Unclip.crowded(soldier, h, 0.65) \
		and (not is_instance_valid(nobet) or nobet.iceride(h))


## Bozguna uğradı: sur yolu boyunca oyuncudan uzağa koşar, varınca döner bakar
func kac(p: Vector3) -> void:
	if not saglam():
		return
	onde = false
	var boy := Vector3(cos(_ev_yon), 0, -sin(_ev_yon))
	var s := 1.0 if (global_position - p).dot(boy) >= 0.0 else -1.0
	for r: float in [13.0, 10.5, 8.0, 5.5, 3.5]:
		var h := global_position + boy * s * (r + _rng.randf_range(-0.8, 0.8))
		if _bos_yer(h):
			yuru(h, _rng.randf_range(4.0, 4.8))
			return
	var k := _kenara(p, 4.0)
	if k != Vector3.INF:
		yuru(k, 3.4)


## Oyuncu içerideyken: silahı çekili, gözü onda; dövüşe girmeyen üç adım geride durur, haykırır
func _nobette(dt: float, to: Vector3, d: float) -> void:
	is_birak()
	soldier.look_target = player
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(dt * 5.0, 0.0, 1.0))
	_bak_t -= dt
	if _bak_t > 0.0:
		return
	_bak_t = 0.25
	if d < (0.9 if onde else ARA) and absf(to.y) < 1.8:
		var h := _kenara(player.global_position, 1.6 if onde else ARA + 0.5)
		if h != Vector3.INF:
			yuru(h, 2.4, true)
			return
	if not onde and _rng.randf() < 0.05:
		soldier.emote("cheer")
		if _rng.randf() < 0.5:
			Audio.sfx_at("bagir", self, -6.0, _rng.randf_range(0.93, 1.08))




## Uzakta figür, yakında kendi gövdesi. Değişim ikisi de ayakta dururken ya da görülmezken olur. Döner: şu an figür mü
func _vekil() -> bool:
	if _fig < 0 or not is_instance_valid(_gorev) or soldier.get_parent() != self:
		return false
	var u := player.camera.global_position.distance_to(global_position)
	if _figur:
		if u < 11.0 or (u < FIGUR[0] and (_gorev.duragan(_fig) or _gorev.gorulmez(_fig))) or global_position.distance_to(_home) > 0.3:
			_figur = false
			_gorev.gizle(_fig)
			soldier.visible = true
			soldier.process_mode = Node.PROCESS_MODE_INHERIT
			rotation.y = _ev_yon
	elif u > FIGUR[1] and _isde and _gorev.pisti(_fig) and global_position.distance_to(_home) < 0.3 \
			and (u > 45.0 or _gorev.gorulmez(_fig) or (soldier.rig and soldier.rig.activity == "")):
		_figur = true
		_gecis = 0.5
		_gorev.geri(_fig)
	if _figur and soldier.visible:
		_gecis -= get_process_delta_time()
		if _gorev.cizilen(_fig) or _gecis <= 0.0:
			soldier.visible = false
			soldier.process_mode = Node.PROCESS_MODE_DISABLED
	return _figur


## İş durur (oyuncu yanında, dövüşe girdi); kılıç çekilir
func is_birak() -> void:
	if not _isde:
		return
	_isde = false
	if is_instance_valid(_nis):
		_nis.call("dur")
	if soldier.rig and soldier.rig.activity in ["lean_down", "crouch"]:
		soldier.rig.activity = ""
	if is_ad == "mizrak":
		return
	if _kilic.is_empty():
		_eski_silah = _elde().filter(func(e: Node3D) -> bool: return e.visible)
		var once := _elde()
		soldier.equip("sword_shield", COATS[_rng.randi() % COATS.size()])
		_kilic = _elde().filter(func(e: Node3D) -> bool: return not e in once)
		if soldier.rig:
			_kilic.append(soldier.rig.arm_shield)
	_silah(true)
	Audio.sfx_at("kilic_cek", self, -9.0, _rng.randf_range(0.95, 1.1))


func _ise_don() -> void:
	if _isde or is_ad == "":
		return
	_isde = true
	if is_ad != "mizrak":
		_silah(false)
	if is_instance_valid(_nis):
		_nis.call("surdur")


func _silah(kilic: bool) -> void:
	if soldier.rig == null:
		return
	for e in _eski_silah:
		if is_instance_valid(e):
			soldier.rig.elde_goster(e, not kilic)
	for e in _kilic:
		if is_instance_valid(e):
			soldier.rig.elde_goster(e, kilic)
	if not _kilic.is_empty():
		soldier.rig.arm_shield = _kilic[-1] if kilic and is_instance_valid(_kilic[-1]) else null


## Elindekiler (mızrak, kılıç, kalkan, yay, arbalet)
func _elde() -> Array:
	var o: Array = []
	for n in soldier.find_children("*", "Node3D", true, false):
		if n.has_meta("esya_tur") or n.name == &"Arbalet":
			o.append(n)
	if soldier.rig and is_instance_valid(soldier.rig.arm_shield) and not soldier.rig.arm_shield in o:
		o.append(soldier.rig.arm_shield)
	return o


## Oyuncu uzakta: işinin başında (Nisanci kendi döner); mızraklı mazgaldan eğilip aşağı bakar, doğrulur, haykırır
func _isle(dt: float) -> void:
	soldier.look_target = null
	if is_ad != "mizrak":
		return
	rotation.y = lerp_angle(rotation.y, _ev_yon, clampf(dt * 4.0, 0.0, 1.0))
	_egil -= dt
	if _egil <= 0.0 and soldier.rig:
		if soldier.rig.activity == "lean_down":
			soldier.rig.activity = ""
			_egil = _rng.randf_range(0.8, 2.6)
			if _rng.randf() < 0.4:
				soldier.emote("cheer")
		elif soldier.rig.activity == "":
			soldier.rig.activity = "lean_down"
			_egil = _rng.randf_range(1.2, 3.0)


static func spawn_all(scene: Node3D, spots: Array[Transform3D], p: Player) -> Array[WallGuard]:
	var out: Array[WallGuard] = []
	for i in spots.size():
		var g := WallGuard.new()
		g.player = p
		g._rng.seed = 7301 + i * 13
		scene.add_child(g)
		g.global_transform = spots[i]
		g._home = spots[i].origin
		g.soldier = Soldier.new(COATS[i % COATS.size()], "stand", "helm")
		g.soldier.set_meta("no_talk", true)
		g.soldier.set_meta("climber", true)
		g.add_child(g.soldier)
		g._silah_tur = "spear" if i % 3 != 2 else "sword_shield"
		g.soldier.equip(g._silah_tur, COATS[(i + 2) % COATS.size()])
		g._cool = g._rng.randf_range(0.0, 1.0)
		out.append(g)
	return out


func _process(delta: float) -> void:
	if not is_instance_valid(player) or not visible:
		return
	_cool -= delta
	if not saglam():
		_bos(delta)
		return
	if _vekil():
		return
	var to := player.global_position - global_position
	var flat := Vector2(to.x, to.z)
	var d := flat.length()
	if _git != Vector3.INF:
		soldier.look_target = player if _geri_geri else null
		_yuru_adim(delta)
		return
	if is_instance_valid(nobet) and nobet.yonetir():
		_nobette(delta, to, d)
		return
	if _yerinden:
		if not _son_yer.is_equal_approx(global_position):      # bölüm başka yere aldı
			_yerinden = false
		elif global_position.distance_to(_home) < 0.35:
			_yerinden = false
			global_position = _home
		elif d > 2.4:
			yuru(_home, 1.7)
			return
	# Burnunun dibine giren oyuncuya bir adım yer açar (gövdeler iç içe giriyordu)
	if d < 0.75 and absf(to.y) < 1.4 and not player.frozen and player.ladder == null:
		var k := _kenara(player.global_position, 1.25)
		if k != Vector3.INF:
			yuru(k, 2.2, true)
			return
	if is_ad != "":
		if d > (YAKIN if _isde else YAKIN + 5.0) or absf(to.y) > 3.0:
			_uzak_t += delta
			if not _isde and _uzak_t > 2.5:
				_ise_don()
			if _isde:
				_isle(delta)
				return
		else:
			_uzak_t = 0.0
			is_birak()
	if d > NOTICE or absf(to.y) > 6.0:
		soldier.look_target = null
		return
	soldier.look_target = player
	# Yumuşak dönüş: gövde oyuncuya
	var want := atan2(to.x, to.z)
	rotation.y = lerp_angle(rotation.y, want, clampf(delta * 5.0, 0.0, 1.0))
	# Kıpırdayamayan oyuncu (replik, ara sahne) dürtülmez: Gunner'daki kuralla aynı
	if active and d < REACH and absf(to.y) < 1.6 and _cool <= 0.0 and not player.is_down and not player.frozen:
		_poke(Vector3(to.x, 0.0, to.z).normalized())


## Dürtme: mızrağını geri çeker, yüklenir (HABER: geri adım atan kurtulur), sonra iter. Kalkanını ona doğru kaldıran karşılar.
## Oyuncu hâlâ menzildeyse can götürür ve sendeler.
func _poke(dir: Vector3) -> void:
	_cool = _rng.randf_range(1.3, 1.9)
	pokes += 1
	var er := soldier
	var mizrak: bool = _silah_tur == "spear" and (_isde or is_ad in ["", "mizrak"]) and er.rig != null
	Audio.sfx_at("zorlan", self, -7.0, _rng.randf_range(0.95, 1.08))
	if mizrak:
		SapTut.durt(er, HABER, "dik")
	elif er._arm_r:
		er._arm_r.rotation.x = -2.3      # kılıç omuzun ardına kalkar
	var tw := er.create_tween()
	tw.tween_property(er, "position", Vector3(0, 0, -0.16), HABER).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if not is_instance_valid(er) or er != soldier or not saglam():
		return
	Audio.sfx("iska", -3.5, 1.10)
	if not mizrak and er._arm_r:
		er._arm_r.rotation.x = -1.3
	var it := er.create_tween()
	it.tween_property(er, "position", Vector3(0, 0, 0.45), 0.14).set_ease(Tween.EASE_OUT)
	await it.finished
	if is_instance_valid(player) and player.global_position.distance_to(global_position) < REACH + 0.5 and not player.is_down and not player.frozen \
			and not (is_instance_valid(nobet) and nobet.yonetir()):
		var yer := global_position + Vector3(0, 1.4, 0)
		if bool(player.get_meta("kalkan_yukari", false)) and is_instance_valid(player.kalkan) and player.kalkan._kapsar(yer):
			player.kalkan._darbe(yer, 0.7, "mizrak")
		else:
			var can := minf(damage, maxf(0.0, player.hp - son_can))
			if can > 0.0:
				player.hurt(can, yer)
				player.stagger(0.35)
			Audio.sfx("darbe", -10.5, 1.07)
			# İtilir: sur yolunda adamın önünden geri
			var push := dir * (0.7 if can > 0.0 else 1.1)
			var col := player.move_and_collide(push, true)
			if col == null:
				player.global_position += push
	if not is_instance_valid(er) or er.get_parent() != self:
		return
	var back := er.create_tween()
	back.tween_property(er, "position", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_SINE)
	await back.finished
	if not is_instance_valid(er):
		return
	if not mizrak and er._arm_r:
		er._arm_r.rotation.x = 0.0

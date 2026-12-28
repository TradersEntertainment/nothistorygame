class_name WallGuard
extends Node3D
## Sur yolunda canlı savunan: uzak kalabalık (MultiMesh) yerine gerçek asker. Oyuncu yakındayken ona döner ve başını
## çevirir; yanına sokulursa mızrağıyla dürter (can götürür, sendeletir). `active` kapalıyken yalnız bakar.
## Bölüm Blachernae.live_spots'tan kurar: WallGuard.spawn_all(scene, walls.live_spots, player)
## is_ver(guards, player, {...}): savaş sürerken boş durmazlar. Sırayla okçu, taşçı, arbaletçi, mızraklı: aşağıya atar, taş yuvarlar,
## mazgaldan eğilir (combat/nisanci.gd; oyuncuya atmazlar, pay 0). Oyuncu yanlarına sokulunca işi bırakır, kılıca davranırlar.

const NOTICE := 28.0       # bu mesafede oyuncuya döner
const REACH := 2.3         # bu mesafede dürter
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const ISLER := ["yay", "tas", "arbalet", "mizrak"]
const FIGUR := [17.0, 21.0]      # vekil figür: 21 m'den uzakta figür (npc/sur_gorevi.gd), 17 m'den yakında kendi gövdesi
const YAKIN := 9.0         # oyuncu bu kadar yakın ve aynı kattaysa iş durur, silah çekilir
const COATS := [Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a"), Color("2e4a6a"), Color("5a2a6a")]

var soldier: Soldier
var player: Player
var active := true
var damage := 9.0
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
				g.soldier.set_meta("gderi_model", gv.model(g._fig))
		if ad == "mizrak":
			g._egil = g._rng.randf_range(0.5, 3.0)
			g._isde = true
			continue
		for e in g._elde():      # mızrağını duvara dayadı: iki eli yayda, taşta
			e.visible = false
		if g.soldier.rig:
			g.soldier.rig.arm_shield = null
		g._nis = Nisanci.tak(g.soldier, p, {"silah": ad, "dost": opts.get("dost", []) if ad != "tas" else [], "pay": 0.0, "menzil": 60.0, "yurur": false, "isaret": false,
			"alev": float(opts.get("alev", 0.0)) if ad == "yay" else 0.0, "bekle": Vector2(1.2, 3.4), "bos": Vector2(2.4, 4.6) if ad == "tas" else Vector2(15.0, 40.0)})
		g._isde = true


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
		_gorev.geri(_fig)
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
	for e in _eski_silah:
		if is_instance_valid(e):
			e.visible = not kilic
	for e in _kilic:
		if is_instance_valid(e):
			e.visible = kilic
	if soldier.rig and not _kilic.is_empty():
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
		g.soldier.equip("spear" if i % 3 != 2 else "sword_shield", COATS[(i + 2) % COATS.size()])
		g._cool = g._rng.randf_range(0.0, 1.0)
		out.append(g)
	return out


func _process(delta: float) -> void:
	if not is_instance_valid(player) or soldier == null:
		return
	_cool -= delta
	if _vekil():
		return
	var to := player.global_position - global_position
	var flat := Vector2(to.x, to.z)
	var d := flat.length()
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


## Dürtme: öne atılır, mızrak ileri, geri çekilir. Oyuncu hâlâ menzildeyse can götürür ve sendeler.
func _poke(dir: Vector3) -> void:
	_cool = _rng.randf_range(1.3, 1.9)
	pokes += 1
	Audio.sfx("iska", -3.5, 1.10)
	var tw := soldier.create_tween()
	tw.tween_property(soldier, "position", Vector3(0, 0, 0.45), 0.14).set_ease(Tween.EASE_OUT)
	if soldier._arm_r:
		soldier._arm_r.rotation.x = -1.5
	await tw.finished
	if is_instance_valid(player) and player.global_position.distance_to(global_position) < REACH + 0.5 and not player.is_down and not player.frozen:
		player.hurt(damage, global_position + Vector3(0, 1.4, 0))
		player.stagger(0.35)
		Audio.sfx("darbe", -10.5, 1.07)
		# İtilir: sur yolunda adamın önünden geri
		var push := dir * 0.7
		var col := player.move_and_collide(push, true)
		if col == null:
			player.global_position += push
	if not is_instance_valid(soldier):
		return
	var back := soldier.create_tween()
	back.tween_property(soldier, "position", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_SINE)
	await back.finished
	if is_instance_valid(soldier) and soldier._arm_r:
		soldier._arm_r.rotation.x = 0.0

extends Node
## DÜŞÜNCE KURTARILMA: canı biten oyuncunun yakınında ayakta bir dost varsa ekran kararmaz; dost koşup gelir, koltuk altından
## tutup geriye çeker, oyuncu orada kalkar (Player.down çağırır). Dost ya da çekilecek boş yer yoksa kur() null döner:
## eski yol (kızıl kararma, aynı yerde kalkış) sürer. Can, sayaç ve bölümün cezası iki yolda da aynıdır.
##   var d: Node = Dusus.kur(self)
##   if d != null: await d.bitti
## Dost iki türlü olur: savaş sahnesinin askeri (DostTepki takılı, onu DostTepki.cek yürütür) ya da dövüşteki yoldaş
## (Melee.allies: Duelist, buradan yürütülür).

const Nisanci := preload("res://scripts/combat/nisanci.gd")
const YAKIN := 11.0               # dost en çok bu kadar uzaktan gelir (m)
const CEKIS := 2.6                # çekilen yol (m)
const EN_COK := 8.0               # her durumda bu sürede biter (sn)

signal bitti

## Çekilen "yaralı" (DostTepki.cek'in beklediği adlar). Oyuncunun kendisi değil bir vekil düğüm taşınır: bölüm oyuncuyu
## başka yere koyarsa bağ kopar, dost boşa çeker
class Yarali extends Node3D:
	signal tasindi(k: Node3D)
	var kisi: Node3D
	var geri := Vector3(0, 0, 1)
	var mesafe := CEKIS

var oyuncu: Player
var dost: Node3D                  # koşan kişi
var _y: Yarali
var _t := 0.0
var _son := Vector3.ZERO          # vekilin son yeri
var _pl_son := Vector3.ZERO
var _tuttu := false
var _oldu := false
var _nabiz := 0.0
var _duel_dost: Duelist


static func kur(p: Player) -> Node:
	if p == null or not p.is_inside_tree() or p.ladder != null or p.floating or p.pinned or p.frozen \
			or (p.powers != null and p.powers.flying) or (p.traversal != null and p.traversal.state != ""):
		return null
	var h := p.get_tree().get_first_node_in_group("hud") as Hud
	if h == null or h.is_faded():
		return null
	var aday := _dost_bul(p)
	if aday.is_empty():
		return null
	var g := _geri_bul(p, aday)
	if g == Vector3.ZERO:
		return null
	var n: Node = (load("res://scripts/player/dusus.gd") as GDScript).new()
	n.name = "Dusus"
	n.set("oyuncu", p)
	n.set("dost", aday["kisi"])
	p.add_child(n)
	n.call("_basla", aday, g)
	return n


## En yakın ayakta dost: {"kisi": Node3D, "tepki": DostTepki | null, "duel": Duelist | null}
static func _dost_bul(p: Player) -> Dictionary:
	var out := {}
	var en := YAKIN
	for n in p.get_tree().get_nodes_in_group("dost_tepki"):
		if bool(n.get("isli")) or bool(n.get("_tasiyor")) or not bool(n.call("saglam")):
			continue
		var k := n.get("kisi") as Node3D
		var r := k.get("rig") as Rig
		if r == null or r.lock > 0 or bool(k.get("talking")) or k.has_meta("yarali") or k.has_meta("climber"):
			continue
		var u := _ulasir(p, k)
		if u < en:
			en = u
			out = {"kisi": k, "tepki": n, "duel": null}
	var m := _melee(p)
	if m != null:
		for d in m.allies:
			if not is_instance_valid(d) or not d.alive() or d._falling or d.climbing() or not d.is_visible_in_tree() \
					or d.state in [Duelist.St.DOWN, Duelist.St.STAGGER] or d.body == null or d.body.rig == null:
				continue
			var u := _ulasir(p, d)
			if u < en:
				en = u
				out = {"kisi": d, "tepki": null, "duel": d}
	return out


static func _melee(p: Player) -> Melee:
	var s := p.get_tree().current_scene
	if s != null:
		for c in s.get_children():
			if c is Melee:
				return c
	return null


## Yürüyerek varılacak uzaklık (arada duvar ya da kat farkı varsa INF)
static func _ulasir(p: Player, k: Node3D) -> float:
	var d := k.global_position - p.global_position
	if absf(d.y) > 0.8:
		return INF
	var bir := Vector3(0, 0.9, 0)
	if not Nisanci.acik_mi(p, k.global_position + bir, p.global_position + bir, p):
		return INF
	return Vector2(d.x, d.z).length()


## Çekilecek yön: tehditten uzağa, CEKIS m boyunca zemini düz ve boş olan ilk yön (yoksa ZERO)
static func _geri_bul(p: Player, aday: Dictionary) -> Vector3:
	var o := p.global_position
	var g := p.global_basis.z
	var m := _melee(p)
	var c := Vector3.ZERO
	var kac := 0
	if m != null:
		for d in m.foes:
			if is_instance_valid(d) and d.global_position.distance_to(o) < 9.0:
				c += d.global_position
				kac += 1
	if kac > 0:
		g = o - c / kac
	elif aday["tepki"] != null:
		g = (aday["tepki"] as Node).get("geri")
	g.y = 0.0
	g = g.normalized() if g.length() > 0.05 else Vector3(0, 0, 1)
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var y := g.rotated(Vector3.UP, a)
		var olur := true
		var kot := o.y
		for i in range(1, 6):
			var q := o + y * (CEKIS + 1.0) * i / 5.0
			var fy := Unclip.floor_y(p, Vector3(q.x, kot, q.z), 0.7, 1.2)
			if is_nan(fy) or absf(fy - kot) > 0.4 or Unclip.in_solid(p, Vector3(q.x, fy, q.z), 0.3):
				olur = false
				break
			kot = fy
		if olur:
			return y
	return Vector3.ZERO


func _basla(aday: Dictionary, g: Vector3) -> void:
	_y = Yarali.new()
	_y.kisi = _y
	_y.geri = g
	oyuncu.get_parent().add_child(_y)
	_y.global_position = oyuncu.global_position
	_son = _y.global_position
	_pl_son = oyuncu.global_position
	_y.tasindi.connect(func(_k: Node3D) -> void: _oldu = true)
	Audio.sfx_at("zorlan", dost, 2.0)      # "tutun!": sesi gelen yöne bakılır
	if aday["tepki"] != null:
		(aday["tepki"] as Node).call("cek", _y)
	else:
		_duel_dost = aday["duel"]
		_duellocu(_duel_dost, _y)


func _process(delta: float) -> void:
	_t += delta
	_nabiz -= delta
	if _nabiz <= 0.0:
		_nabiz = 1.05
		Fx.edge(Color("7a0f0a"), 0.75, 0.95)      # göz kararıyor: kenarlar kalp atışıyla kızarır, orta açık kalır
	var h := oyuncu.get_tree().get_first_node_in_group("hud") as Hud
	if _oldu or _t > EN_COK or not is_instance_valid(_y) or not is_instance_valid(dost) or not dost.is_inside_tree() \
			or oyuncu.global_position.distance_to(_pl_son) > 1.2 or (h != null and h.is_faded()):
		_bitir()
		return
	# Vekil ne kadar çekildiyse oyuncu da o kadar gelir
	var ad := _y.global_position - _son
	_son = _y.global_position
	if ad.length() > 0.0001:
		if not _tuttu:
			_tuttu = true
			oyuncu.shake(0.25)
			Audio.sfx("bez", 3.0, 0.90)
		oyuncu.global_position += ad
		# Adım adım asılır: gövde silkinir, topuklar toprağa sürter
		var f := fmod(_t, 0.62)
		oyuncu.camera.rotation.z += sin(_t * TAU / 0.62) * 0.35 * delta
		if f < delta:
			Audio.sfx("bez", -24.5, randf_range(1.07, 1.18))
			oyuncu.shake(0.08)
	_pl_son = oyuncu.global_position
	_bak(delta)


## Bakış: önce koşup gelen dosta, tutulunca düşmana (geri geri çekilirken önünü görür). Fare yine serbesttir
func _bak(delta: float) -> void:
	var yer := dost.global_position + Vector3(0, 1.2, 0) if not _tuttu else oyuncu.global_position - _y.geri * 8.0 + Vector3(0, 1.6, 0)
	if _tuttu and _t > _tut_t + 1.0:
		return
	if not _tuttu:
		_tut_t = _t
		if _t > 1.6:
			return
	var to := yer - oyuncu.camera.global_position
	var k := clampf(delta * 3.2, 0.0, 1.0)
	oyuncu.rotation.y = lerp_angle(oyuncu.rotation.y, atan2(-to.x, -to.z), k)
	oyuncu.camera.rotation.x = lerpf(oyuncu.camera.rotation.x, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.3, 0.6), k)


var _tut_t := 0.0


func _bitir() -> void:
	set_process(false)
	if is_instance_valid(_duel_dost):
		_duel_dost.remove_meta("tasiyor")
	if is_instance_valid(_y):
		_y.queue_free()
	bitti.emit()
	queue_free()


## Dövüşteki yoldaş (Duelist): koşar, eğilir, çeker. Melee bu sırada onu yerine yollamaz ("tasiyor" metası).
func _duellocu(d: Duelist, y: Yarali) -> void:
	d.set_meta("tasiyor", true)
	d.set_process(false)
	d.state = Duelist.St.IDLE
	var g := y.geri
	var son := 0.0
	if d.anim:
		d.anim.fade = 0.18
		d.anim.play("Jog_Fwd_Loop", 1.1)
	while _saglam(d, y) and son < 4.5:
		var to := y.global_position + g * 0.95 - d.global_position
		to.y = 0.0
		if to.length() < 0.14:
			break
		var dt := get_process_delta_time()
		son += dt
		var once := d.global_position
		d._walk(to.normalized() * minf(3.6 * dt, to.length()))
		if once.distance_to(d.global_position) < 0.0005 and son > 0.8 and to.length() < 1.3:
			break                      # dibine kadar geldi, biri yolunda: buradan uzanır
		d.global_position.y = d._ground_y()
		if d.body.rig:
			d.body.rig.speed = 3.6
		d.global_rotation.y = lerp_angle(d.global_rotation.y, atan2(to.x, to.z), clampf(dt * 9.0, 0.0, 1.0))
		await get_tree().process_frame
		while get_tree().paused:      # menü açıkken yürümez
			await get_tree().process_frame
	if _saglam(d, y):
		if d.anim:
			d.anim.stop_driving()
		d.body.rig.speed = 0.0
		d.body.set_activity("lean_down")
		d.body.set_meta("geri_yuru", true)
		await get_tree().create_timer(0.35, false).timeout
		var yol := 0.0
		while _saglam(d, y) and yol < y.mesafe:
			var dt := get_process_delta_time()
			var ad := g * 1.05 * dt
			d.global_position += ad
			d.global_position.y = d._ground_y()
			d.global_rotation.y = lerp_angle(d.global_rotation.y, atan2(-g.x, -g.z), clampf(dt * 9.0, 0.0, 1.0))
			if d.body.has_method("discount_move"):      # askerde bu işlev yok
				d.body.discount_move(ad)
			var fy := Unclip.floor_y(oyuncu, y.global_position + ad, 0.7, 1.2)
			ad.y = 0.0 if is_nan(fy) else fy - y.global_position.y
			y.global_position += ad
			yol += Vector2(ad.x, ad.z).length()
			await get_tree().process_frame
			while get_tree().paused:      # menü açıkken çekmez
				await get_tree().process_frame
	if is_instance_valid(d) and d.is_inside_tree():
		if is_instance_valid(d.body):
			d.body.remove_meta("geri_yuru")
			d.body.set_activity("")
		if d.anim:
			d.anim.play("Idle_Shield_Loop" if d.shield else "Sword_Idle")
		d.remove_meta("tasiyor")
		d.set_process(true)
	if is_instance_valid(y):
		y.tasindi.emit(y)


func _saglam(d, y) -> bool:
	return is_inside_tree() and is_instance_valid(d) and d.is_inside_tree() and d.alive() and is_instance_valid(y) and y.is_inside_tree()

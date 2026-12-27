extends Node
## Yerde: bacağı kırık, yaralı oyuncu yerde yatar; W ile dirseklerinin üstünde sürünür, E ile kalkmayı dener, bacak tutmaz, geri düşer.
##   Bir dayanağın (merdiven basamağı, sandık, korkuluk) yanındaysa ona tutunup neredeyse ayağa kalkar. Bakış serbesttir.
## Kurulum: var y := Yerde.kur(host, player, hud, {ayar}); y.kalk_olur = true (istem açılır) … y.bos_sn() (elini çektiği süre) … y.birak()
##   (const Yerde := preload("res://scripts/player/yerde.gd"); oyuncuyu yatıran, donduran çağırandır: göz boyu 0,4)
## Ayarlar: istem, hedef (dayanağa varınca yazılan hedef); dayanak (dibi), tutunak (elin gittiği yer; hedef işareti de orası);
##   yol (en çok bu kadar uzağa); engel ([[Vector3, yarıçap], …]); sinir (Callable(Vector3) -> bool: gidilebilir mi); zemin (Callable(x, z) -> y)

const AYAR := {"istem": "", "hedef": "", "dayanak": Vector3.INF, "tutunak": Vector3.INF, "yol": 3.2, "engel": [], "sinir": Callable(), "zemin": Callable()}
const GOZ := 0.4               # yatarken göz boyu
const CEKIS := 1.5             # bir dirsek çekişi (sn)
const HIZ := 0.34              # ortalama (m/sn)
const DIBI := 1.35             # dayanağa bundan çok yaklaşılmaz
const YANINDA := 1.75
const DOGRUL := [0.8, 1.05, 0.9]      # kalkma denemelerinde göz boyu (sırayla)
const DOGRUL_TUTUNUR := 1.35

var player: Player
var hud: Hud
var a := {}
var bas := Vector3.INF         # yattığı yer
var kalk_olur := false
var yakin_bakis := false       # görüş açısı daraltılmıştı: sürünmeye başlayınca açılır
var deneme := 0
var deniyor := false
var _t := 0.0
var _son := -9.0               # son sürünme ya da deneme
var _f := 0.0
var _vardi := false
var _bitti := false


static func kur(host: Node, oyuncu: Player, h: Hud, ayar := {}) -> Node:
	var y := new()
	y.player = oyuncu
	y.hud = h
	y.a = AYAR.merged(ayar, true)
	y.bas = oyuncu.global_position
	host.add_child(y)
	return y


func birak() -> void:
	_bitti = true
	kalk_olur = false
	hud.set_prompt("")
	queue_free()


## Oyuncu kaç saniyedir ne sürünüyor ne kalkmayı deniyor (sahne bakışı ancak o zaman çevirir)
func bos_sn() -> float:
	return 0.0 if deniyor else _t - _son


func _process(dt: float) -> void:
	if _bitti or player.is_down:
		return
	_t += dt
	if deniyor:
		return
	var ileri := Input.get_axis("move_back", "move_forward")
	if absf(ileri) > 0.1:
		_surun(ileri, dt)
	if not kalk_olur:
		return
	var yakin := _yatay(player.global_position, a["dayanak"]) < YANINDA
	if yakin and not _vardi:
		_vardi = true
		if String(a["hedef"]) != "":
			hud.set_objective(String(a["hedef"]), a["tutunak"])
	hud.set_prompt(String(a["istem"]))
	if Input.is_action_just_pressed("interact"):
		hud.set_prompt("")
		dene(yakin)


func _yatay(p: Vector3, q: Vector3) -> float:
	return INF if q == Vector3.INF else Vector2(p.x - q.x, p.z - q.z).length()


func _surun(ileri: float, dt: float) -> void:
	if yakin_bakis:
		yakin_bakis = false
		player._fov_to(1.0, 0.4)
	_son = _t
	var f0 := _f
	_f += dt / CEKIS
	var yon := -player.global_transform.basis.z * signf(ileri)
	yon.y = 0.0
	var p := player.global_position
	var q := p + yon.normalized() * HIZ * (1.0 + sin(_f * TAU)) * dt * (1.0 if ileri > 0.0 else 0.5)
	if _gecer(p, q):
		player.move_and_collide(Vector3(q.x - p.x, 0, q.z - p.z))
		var c: Callable = preload("res://scripts/level/yer_sor.gd").bic(a["zemin"])
		if c.is_valid():
			player.global_position.y = float(c.call(player.global_position.x, player.global_position.z)) + 0.05
	player.eye_height = GOZ + 0.07 * maxf(0.0, sin(_f * TAU))
	if int(_f) != int(f0):      # her çekişte: kumaş sesi, arada bir bacağın sızısı
		Audio.sfx("cloth", -9.0, 0.7)
		if int(_f) % 3 == 0:
			Fx.edge(Color("ff2a1a"), 0.35, 0.7)


func _gecer(p: Vector3, q: Vector3) -> bool:
	if _yatay(q, bas) > float(a["yol"]) or _yatay(q, a["dayanak"]) <= DIBI:
		return false
	var s: Callable = a["sinir"]
	if s.is_valid() and not bool(s.call(q)):
		return false
	for e: Array in a["engel"]:      # içine girilmez; içinde başladıysa çıkabilir
		var d := _yatay(q, e[0])
		if d <= float(e[1]) and d <= _yatay(p, e[0]):
			return false
	return true


## Doğrulmaya çalışır, bacak tutmaz, geri düşer. Önce dirseğinin, sonra dizinin üstüne kalkıp çevresini görür;
## dayanağın dibindeyse ona tutunup neredeyse ayağa kalkar
func dene(tutunur := false) -> void:
	if deniyor:
		return
	deniyor = true
	_son = _t
	if not GameState.autotest:
		var tw := create_tween()
		if tutunur:
			player.reach_grab(a["tutunak"])
			Audio.sfx("wood_creak", -8.0, 0.9)
		else:
			Audio.sfx("cloth", -8.0, 0.8)
		tw.tween_property(player, "eye_height", DOGRUL_TUTUNUR if tutunur else float(DOGRUL[deneme % DOGRUL.size()]), 0.8 if tutunur else 0.55) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(1.1)
		tw.tween_property(player, "eye_height", GOZ, 0.3).set_ease(Tween.EASE_IN)
		await tw.finished
		if tutunur:
			player.release_grab()
			player.flail(0.4)
		Audio.sfx("inis", -11.5, 1.04)
	Fx.edge(Color("ff2a1a"), 0.85, 1.0)
	Audio.stinger("hurt", -4.0)
	player.shake(0.4)
	deneme += 1
	_son = _t
	deniyor = false

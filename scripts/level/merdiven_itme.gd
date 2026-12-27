extends Node
## Surun üstünden merdiven itme: iki avuç merdivenin dikmelerinde, bakış ucuyla tırmananın arasında, devrilişi izlenir.
## Kur:  const Itme := preload("res://scripts/level/merdiven_itme.gd");  Itme.kur(host, merdiven, {ayar})   -> merdiven oyuncu
##       yaklaşınca E basılı itilir, üstündekiler düşer, bir süre sonra yeniden dayanır. Oyuncuyu ve ekranı kendi bulur.
## Ayar: sure 0,8 (basılı tutma, sn), yeniden 7 (sn; 0 = bir daha dayanmaz), yakin 2,2 (m), yati 78 (derece), yazi/sayac (metin
##       anahtarı; "" = yazı yok), ustteki: Callable() -> Array (tırmananlar; verilmezse merdivene tutunan dövüşçüler),
##       itildi: Callable(merdiven).
## Kendi sayacı olan işler (Melee, talim avlusu) yalnız görüntüyü kullanır: her karede Itme.it(oyuncu, merdiven, oran, dt,
## ustteki); bırakınca Itme.birak(oyuncu); devrilince Itme.izle(oyuncu, merdiven).

const AYAR := {"sure": 0.8, "yeniden": 7.0, "yakin": 2.2, "yati": 78.0, "yazi": "UI_PROMPT30_PUSH", "sayac": "UI_CH30_PUSH"}
const SOKUL := 0.55        # oyuncu merdivenin ucundan bu kadar içeride durur (m)
const IZLE := 1.3          # devrilişi izleme (sn)
const EL_IZLE := 0.14      # eller dikmelerle bu kadar gider (sn)
const ALT_BAKIS := -0.42    # iterken bakış en çok bu kadar aşağı (radyan): dikmelerin ucu ortada, eller altta, dirsekler kadraj dışında
const EGIL := 0.45         # göz, merdivenin ucundan bu kadar yukarıda; uç alçaksa oyuncu eğilir (m)
const GOZ_EN_AZ := 0.98
const UZAN := 0.65         # araya parapet girerse gövde en çok bu kadar öne uzanır (m); önünde diş varsa uzanmaz
const BAKIS := 0.3         # bakış, uçtan tırmananın başına doğru bu kadar iner (0..1)

var merdiven: Ladder
var ayar := {}
var itilen := 0            # kaç kez devrildi
var _oyuncu: Player
var _hud: Node
var _bas := 0.0
var _yatik := -1.0         # yerde kalan süre; < 0: ayakta
var _yazili := false


static func kur(host: Node, p_merdiven: Ladder, p_ayar := {}) -> Node:
	var n: Node = new()
	n.merdiven = p_merdiven
	n.ayar = AYAR.merged(p_ayar, true)
	host.add_child(n)
	# İtilen merdivenin başındaki oyuncu ona tutunup inmeye kalkmasın
	if p_merdiven.is_in_group("ladder"):
		p_merdiven.remove_from_group("ladder")
	return n


func _process(dt: float) -> void:
	if not is_instance_valid(merdiven) or not merdiven.is_inside_tree():
		_sil()
		return
	if _yatik >= 0.0:
		_yatik -= dt
		if _yatik < 0.0 and float(ayar["yeniden"]) > 0.0:
			_dayan()
		elif _yatik < 0.0:
			set_process(false)
		return
	if not is_instance_valid(_oyuncu):
		_oyuncu = get_tree().get_first_node_in_group("player") as Player
		if _oyuncu == null:
			return
	if not is_instance_valid(_hud):
		_hud = get_tree().get_first_node_in_group("hud")
	var ust := merdiven.point_at(merdiven.height)
	var d := _oyuncu.global_position - ust
	if _oyuncu.frozen or _oyuncu.is_down or Vector2(d.x, d.z).length() > float(ayar["yakin"]) or absf(d.y) > 2.2 or not onunde(_oyuncu, merdiven):
		_sil()
		return
	_yazili = true
	if _hud and String(ayar["yazi"]) != "":
		_hud.set_prompt(tr(ayar["yazi"]))
	if not Input.is_action_pressed("interact"):
		if _bas > 0.0:
			_bas = 0.0
			birak(_oyuncu)
			_say("", 0.0)
		return
	_bas += dt
	var k := _bas / float(ayar["sure"])
	_say(tr(ayar["sayac"]) if String(ayar["sayac"]) != "" else "", k)
	it(_oyuncu, merdiven, k, dt, _ustteki())
	if k >= 1.0:
		devir()


## Merdiveni devirir (oyuncu itince ya da çağıran isteyince)
func devir() -> void:
	if _yatik >= 0.0 or not is_instance_valid(merdiven):
		return
	var ustteki := _ustteki()
	itilen += 1
	_bas = 0.0
	_yazili = true
	_sil(false)
	_yatik = float(ayar["yeniden"]) if float(ayar["yeniden"]) > 0.0 else 1.5
	if is_instance_valid(_oyuncu):
		izle(_oyuncu, merdiven)
	yatir(merdiven, float(ayar["yati"]))
	var disa := disari(merdiven)
	for u in ustteki:
		if is_instance_valid(u) and u.has_method("ladder_pushed"):
			u.call("ladder_pushed", disa)
	var cb: Callable = ayar.get("itildi", Callable())
	if cb.is_valid():
		cb.call(merdiven)


func _dayan() -> void:
	var m := merdiven
	var tw := m.create_tween()
	tw.tween_property(m, "rotation:x", 0.0, 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: Audio.sfx_at("merdiven", m, -9.0))


func _ustteki() -> Array:
	var cb: Callable = ayar.get("ustteki", Callable())
	if cb.is_valid():
		return cb.call()
	return get_tree().get_nodes_in_group("duellolar").filter(func(n: Node) -> bool:
		return n.has_method("climbing") and n.call("climbing") and _cizgi_uzakligi((n as Node3D).global_position) < 1.0)


func _cizgi_uzakligi(p: Vector3) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, merdiven.point_at(0.0), merdiven.point_at(merdiven.height)))


func _say(yazi: String, k: float) -> void:
	if _hud:
		_hud.set_chase(yazi, k, false, false)


## Yazıyı ve elleri bırakır (yalnız kendi yazdığını siler)
func _sil(eller := true) -> void:
	if not _yazili:
		return
	_yazili = false
	if is_instance_valid(_hud):
		_hud.set_prompt("")
		if _bas > 0.0 or not eller:
			_say("", 0.0)
	_bas = 0.0
	if eller:
		birak(_oyuncu)


func _exit_tree() -> void:
	_sil()


# ---------------------------------------------------------------- ortak görüntü (bu düğüm kurulmadan da çağrılır)

## Merdivenin dışa bakan yatay yönü
static func disari(m: Ladder) -> Vector3:
	var d := m.front_dir()
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.BACK


## Merdiven bakışın önünde mi (45 derece)
static func onunde(p: Player, m: Ladder) -> bool:
	var to := m.point_at(m.height - 0.3) + disari(m) * 0.8 - p.camera.global_position
	var on := -p.camera.global_basis.z
	return Vector2(on.x, on.z).normalized().dot(Vector2(to.x, to.z).normalized()) > 0.707


## İterken her karede: oyuncu merdivenin başına sokulur (uç alçaksa eğilir), eller dikmelere dayanır, bakış uç ile en yüksekteki
## tırmananın arasına döner. oran 0..1.
static func it(p: Player, m: Ladder, oran: float, dt: float, ustteki: Array = []) -> void:
	if not is_instance_valid(p) or p.camera == null or p.frozen or not is_instance_valid(m):
		return
	var disa := disari(m)
	var ust := m.point_at(m.height)
	var hedef := ust - Vector3(0, 0.6, 0) + disa * 0.3
	var en := ust.y - 3.0
	for u in ustteki:
		if is_instance_valid(u) and (u as Node3D).global_position.y + 1.5 > en:
			en = (u as Node3D).global_position.y + 1.5
			hedef = ust.lerp((u as Node3D).global_position + Vector3(0, 1.5, 0), BAKIS)
	bak(p, hedef, 9.0, dt, ALT_BAKIS)
	_dogrulma_dur(p)
	var goz := clampf(ust.y - p.global_position.y + EGIL, GOZ_EN_AZ, p.eye_rest)
	if goz < p.eye_rest - 0.05:
		p.set_meta("merdiven_egik", true)
		p.eye_height = move_toward(p.eye_height, goz, dt * 2.4)
	# Önce merdivenin hizasına, sonra başına (tek vektörle parapete değince yana da gidemiyordu)
	var yer := ust - disa * SOKUL - p.global_position
	yer.y = 0.0
	var ileri := yer.dot(disa)
	var yana := yer - disa * ileri
	if oran < 0.9:
		if yana.length() > 0.03:
			p.move_and_collide(yana.limit_length(3.0 * dt))
		if absf(ileri) > 0.03:
			p.move_and_collide(disa * clampf(ileri, -3.0 * dt, 3.0 * dt))
	var pay := 0.0
	if yana.length() < 0.35:
		pay = clampf((ust - p.global_position).dot(disa) - SOKUL, 0.0, UZAN)
		var bas := p.global_position + Vector3(0, p.eye_height, 0)
		var q := PhysicsRayQueryParameters3D.create(bas, bas + disa * (pay + 0.25), 1, [p.get_rid()])
		var h := p.get_world_3d().direct_space_state.intersect_ray(q)
		if not h.is_empty():
			pay = clampf(bas.distance_to(h["position"]) - 0.25, 0.0, pay)
	if pay > 0.0 or p.his.uzan != Vector3.ZERO:
		p.set_meta("merdiven_egik", true)
		p.his.uzan = p.his.uzan.move_toward(p.global_basis.inverse() * disa * pay, dt * 1.8)
	Ladder.it_elleri(p, m, oran)


## Eller iner, kılıç ile kalkan geri gelir, eğilen doğrulur
static func birak(p: Player) -> void:
	if not is_instance_valid(p):
		return
	Ladder.it_elleri(p, null, 0.0, false)
	if p.has_meta("merdiven_egik"):
		p.remove_meta("merdiven_egik")
		if p.is_inside_tree():
			var tw := p.create_tween().set_parallel(true)
			tw.tween_property(p, "eye_height", p.eye_rest, 0.5).set_trans(Tween.TRANS_SINE)
			tw.tween_property(p.his, "uzan", Vector3.ZERO, 0.45).set_trans(Tween.TRANS_SINE)
			p.set_meta("merdiven_dogrul", tw)


static func _dogrulma_dur(p: Player) -> void:
	if p.has_meta("merdiven_dogrul"):
		var tw: Tween = p.get_meta("merdiven_dogrul")
		if tw:
			tw.kill()
		p.remove_meta("merdiven_dogrul")


## alt: bakış bundan aşağı inmez (radyan); eller dikmedeyken kolun kesik ucu kadraja girmesin
static func bak(p: Player, yer: Vector3, hiz: float, dt: float, alt := -1.15) -> void:
	var to := yer - p.camera.global_position
	var k := 1.0 - exp(-hiz * dt)
	p.rotation.y = lerp_angle(p.rotation.y, atan2(-to.x, -to.z), k)
	p.camera.rotation.x = lerpf(p.camera.rotation.x, clampf(atan2(to.y, Vector2(to.x, to.z).length()), alt, 0.5), k)


## Merdiven dışa yatar, yere vurunca ses ve toz; yerde: Callable (vurduğu an)
static func yatir(m: Ladder, yati := 78.0, yerde := Callable()) -> void:
	Audio.sfx_at("wood_creak", m, 0.0)
	Audio.sfx_at("whoosh_fly", m, 0.0, 0.6)
	var disa := disari(m)
	var tw := m.create_tween()
	tw.tween_property(m, "rotation:x", deg_to_rad(yati), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Audio.sfx_at("merdiven", m, -3.0)
		Vfx.dust(m.get_parent(), m.point_at(0.0) + disa * (m.height * 0.9 + 0.35) + Vector3(0, 0.2, 0), 1.0)
		if yerde.is_valid():
			yerde.call())


## Devriliş görülür: eller bir an dikmelerle gider, sonra iner; bakış düşen merdivenin ucunu izler
static func izle(p: Player, m: Ladder) -> void:
	if not is_instance_valid(p):
		return
	var eski := izleniyor(p)
	if eski:
		eski.queue_free()
	var n := _Izleyici.new()
	n.m = m
	p.add_child(n)


static func izleniyor(p: Player) -> Node:
	for c in p.get_children():
		if c is _Izleyici and not c.is_queued_for_deletion():
			return c
	return null


class _Izleyici extends Node:
	const Itme := preload("res://scripts/level/merdiven_itme.gd")
	var m: Ladder
	var t := 0.0

	func _process(dt: float) -> void:
		var p := get_parent() as Player
		t += dt
		if t >= IZLE or not is_instance_valid(m) or p.frozen or p.is_down:
			queue_free()
			set_process(false)
			return
		Itme.bak(p, m.point_at(m.height * 0.85), 5.0, dt, ALT_BAKIS if t < EL_IZLE + 0.25 else -1.15)
		if t < EL_IZLE:
			Ladder.it_elleri(p, m, 1.0)
		else:
			Itme.birak(p)

	func _exit_tree() -> void:
		Itme.birak(get_parent() as Player)

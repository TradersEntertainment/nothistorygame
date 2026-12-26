extends Node
## Omuz: yaralı kişi oyuncunun omzuna yaslanıp onunla yürür: topallar, kolu omuzda, eli göğsünde. Yanında yer yoksa izden gelir.
## Kurulum: var o := Omuz.kur(host, player, kisi, {"zemin": yer_y}); o.kaldir(); … o.birak() (oyuncu yavaşlar, bırakınca düzelir)
##   (const Omuz := preload("res://scripts/npc/omuz.gd"); oyuncunun taşındığı karşılığı: koluna_gir.gd)
## Ayarlar (hepsi isteğe bağlı): zemin (Callable(Vector3) -> y; verilmezse ışınla bulunur), arka (Callable() -> Vector3: yan
##   doluyken durulacak yer), yer ([sol, ileri] m, öncelik sırasıyla), el (gözüne göre elinin yeri), dirsek (dirseğin yönü),
##   hiz (oyuncunun hız çarpanı), kalk_sn, ik (modelin eli tam yerine gider), bilek (oyuncu sağ eliyle onun bileğini tutar), bilek_pay (bilekten dirseğe bu kadar içeriden)

const AYAR := {"zemin": Callable(), "arka": Callable(), "yer": [Vector2(0.48, 0.16), Vector2(0.5, -0.1), Vector2(0.36, -0.42)],
	"el": Vector3(0.03, -0.27, -0.37), "dirsek": Vector3(-0.1, 0.6, 0.35), "hiz": 0.62, "kalk_sn": 1.2, "ik": true, "bilek": true, "bilek_pay": 0.3}
const Unclip_ := preload("res://scripts/npc/unclip.gd")
const ARKA := 1.2              # yan doluyken bu kadar geriden
const TUTAR := 0.95            # bundan yakınken kolu omuzda
const COKUS := 0.05            # yaralı bacağa basınca bu kadar çöker (m)
const YAN_HIZ := 4.6           # yanına yetişirken (m/sn)
const IZ_HIZ := 3.0            # izden gelirken (m/sn)
const SOL_EL := Vector3(-0.45, -0.42, -0.3)      # oyuncunun sol eli yaralının belinde: kadrajın dışında
const TAKILDI := 2.0           # izde bu kadar sn kıpırdamazsa öne alınır

var player: Player
var kisi: Person
var a := {}
var kalkiyor := false
var _iz: Array[Vector3] = []
var _bekle := 0.0
var _y := INF
var _topal := 0.0
var _kol: Tween
var _bilekte := false


static func kur(host: Node, oyuncu: Player, yarali: Person, ayar := {}) -> Node:
	var o := new()
	o.name = "Omuz"
	o.player = oyuncu
	o.kisi = yarali
	o.a = AYAR.duplicate(true).merged(ayar, true)
	host.add_child(o)
	o.set_process(false)
	return o


static func yatay(p: Vector3, q: Vector3) -> float:
	return Vector2(p.x - q.x, p.z - q.z).length()


func uzak() -> float:
	return kisi.global_position.distance_to(player.global_position)


func iz_sil() -> void:
	_iz.clear()


## Yerden kaldırır: yatık gövde doğrulup oyuncunun yanına, omzuna gelir. Hızlı testte hemen arkasında durur
func kaldir() -> void:
	iz_sil()
	kisi.set_activity("")
	kisi.set_meta("no_yield", true)
	kisi.set_meta("no_block", true)      # omuzda: oyuncuyu itmez
	player.hiz_ver("omuz", float(a["hiz"]))
	set_process(true)
	if Stage.fast():
		kisi.rotation = Vector3(0.0, kisi.rotation.y, 0.0)
		kisi.global_position = arkasi()
		return
	kalkiyor = true
	player.reach_grab(kisi.global_position + Vector3(0, 0.45, 0))
	var bas := kisi.global_transform
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var y := _yani()
		if y == Vector3.INF:
			y = arkasi()
		var br := Basis(Vector3.UP, player.rotation.y + PI)
		kisi.global_transform = Transform3D(Basis(bas.basis.get_rotation_quaternion().slerp(br.get_rotation_quaternion(), smoothstep(0.0, 0.85, k))),
			bas.origin.lerp(y, k)), 0.0, 1.0, float(a["kalk_sn"])).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		kalkiyor = false
		player.release_grab())
	_kol = kisi.create_tween().set_loops()       # kendi yürüyüş pozu yazıldıktan sonra her karede
	_kol.tween_method(func(_k: float) -> void: _kol_sar(), 0.0, 1.0, 1.0)


## Omuzdan iner: dik durur, kolu serbest, oyuncu eski hızında
func birak() -> void:
	set_process(false)
	kalkiyor = false
	if _kol != null and _kol.is_valid():
		_kol.kill()
	player.hiz_al("omuz")
	_bilek_birak()
	if is_instance_valid(kisi):
		kisi._uzan_w = 0.0
		kisi.remove_meta("no_block")
		kisi.remove_meta("no_yield")
		kisi.rotation = Vector3(0, kisi.rotation.y, 0)
	queue_free()


func _zemin(p: Vector3) -> float:
	var z: Callable = a["zemin"]
	if z.is_valid():
		return float(z.call(p))
	return Stage._ground_under(kisi, p, Callable())


## Yan doluyken durulacak yer
func arkasi() -> Vector3:
	var f: Callable = a["arka"]
	if f.is_valid():
		return f.call()
	var q := player.global_position + player.global_basis.z * ARKA
	q.y = _zemin(q)
	return q


## Omuzdaki yeri: oyuncunun yanı. Zemin yoksa (köprünün kenarı) ya da duvar varsa sıradaki; hiçbiri olmazsa INF: izden yürür
func _yani() -> Vector3:
	var b := player.global_basis
	var pp := player.global_position
	var py := _zemin(pp)
	for o: Vector2 in a["yer"]:
		var p := pp - b.x * o.x - b.z * o.y
		p.y = _zemin(Vector3(p.x, py + 0.3, p.z))
		if absf(p.y - py) < 0.42 and not Unclip_.in_solid(kisi, p):
			return p
	return Vector3.INF


## Bir basışlık topallama (0-1): yaralı bacağa basınca çöker
func _sek(delta: float, hiz: float) -> float:
	_topal += delta * lerpf(4.4, 7.2, clampf(hiz / 3.2, 0.0, 1.0))
	return maxf(0.0, sin(_topal))


func _process(delta: float) -> void:
	if not is_instance_valid(kisi) or not is_instance_valid(player):
		return
	var pp := player.global_position
	# İz yalnız oyuncu yere basarken yazılır, uzaklık yerde ölçülür: zıplayınca havadaki noktanın altında sonsuza dek bekliyordu
	if player.is_on_floor() and (_iz.is_empty() or yatay(_iz[_iz.size() - 1], pp) > 0.3):
		_iz.append(pp)
	if kalkiyor:
		return
	var lp := kisi.global_position
	var yan := _yani()
	if yan != Vector3.INF and yatay(lp, pp) < 2.4 and absf(yan.y - lp.y) < 1.2:
		_yanda(delta, lp, yan)
	else:
		_izde(delta, lp, pp)


func _yanda(delta: float, lp: Vector3, yan: Vector3) -> void:
	while _iz.size() > 1:
		_iz.pop_front()
	_bekle = 0.0
	yan += Vector3(player.velocity.x, 0, player.velocity.z) * 0.07      # yürürken geride kalmaz (izleme gecikmesi kadar)
	var hizi := YAN_HIZ
	var g := player.global_basis.inverse() * (lp - player.global_position)
	if g.z < 0.1 and g.x > -0.2:      # oyuncu hızla döndü, kişi önünde ya da sağında kaldı: arkasından dolanıp yanına geçer (gözün önünü kapatıyordu)
		yan = player.global_position + player.global_basis * Vector3(0.45 if g.z < -0.1 and g.x > 0.0 else -0.1, 0, 0.55)
		yan.y = _zemin(Vector3(yan.x, player.global_position.y + 0.3, yan.z))
		hizi = YAN_HIZ * 2.5
	var u := yatay(lp, yan)
	var ad := minf(u * (1.0 - exp(-14.0 * delta)), hizi * delta)
	var q := lp + (Vector3(yan.x - lp.x, 0, yan.z - lp.z) / maxf(u, 0.001)) * ad
	_y = yan.y if _y == INF else lerpf(_y, _zemin(Vector3(q.x, yan.y + 0.3, q.z)), 1.0 - exp(-16.0 * delta))
	var hiz := Vector2(player.velocity.x, player.velocity.z).length()
	var cok := _sek(delta, hiz) if hiz > 0.3 else 0.0
	q.y = _y - COKUS * cok
	kisi.global_position = q
	# Oyuncuya yaslanır; yaralı bacağına basınca üstüne çöker, sağlam bacağıyla doğrulur
	kisi.rotation = Vector3(0.07 + 0.05 * cok, lerp_angle(kisi.rotation.y, player.rotation.y + PI, 1.0 - exp(-10.0 * delta)), 0.06 + 0.07 * cok)


func _izde(delta: float, lp: Vector3, pp: Vector3) -> void:
	_y = INF
	while _iz.size() > 1 and yatay(lp, _iz[0]) < 0.35:
		_iz.remove_at(0)
	_bekle += delta
	if yatay(lp, pp) < 4.0:
		_bekle = 0.0
	elif _bekle > TAKILDI:
		_bekle = 0.0
		while _iz.size() > 1 and yatay(_iz[_iz.size() - 1], pp) < ARKA:
			_iz.pop_back()
		if not _iz.is_empty():
			kisi.global_position = _iz[_iz.size() - 1]
			_iz.clear()
		return
	if _iz.is_empty() or yatay(lp, pp) < 1.3:
		return
	var adim := Vector3(_iz[0].x - lp.x, 0.0, _iz[0].z - lp.z)
	var d := adim.length()
	if d < 0.01:
		return
	var at := lp + adim / d * minf(d, IZ_HIZ * delta)
	at.y = _zemin(at)            # yükseklik izden değil zeminden: rampada köşeyi kesince havada kalıyordu
	kisi.global_position = at
	_bekle = 0.0
	if d > 0.05:
		kisi.look_at(at + adim, Vector3.UP)
		kisi.rotate_y(PI)
		var cok := _sek(delta, IZ_HIZ)
		kisi.rotation.x = 0.13 + 0.05 * cok
		kisi.rotation.z = 0.05 + 0.13 * cok
		kisi.global_position.y -= COKUS * cok


## Sağ kolu oyuncunun omzunda, eli göğsünde
func _kol_sar() -> void:
	if not is_instance_valid(kisi) or kisi.rig == null or kisi.rig.arm_r == null:
		return
	var yakin := yatay(kisi.global_position, player.global_position) <= TUTAR and not kalkiyor
	kisi._uzan_sol = false
	kisi._uzan_w = move_toward(kisi._uzan_w, 1.0 if yakin and a["ik"] else 0.0, 3.0 * get_process_delta_time())
	if not yakin:
		_bilek_birak()
		return
	if a["bilek"]:
		_bilek_tut()
	var b := player.global_transform
	var el: Vector3 = b * ((a["el"] as Vector3) + Vector3(0, player.eye_height, 0))
	kisi._uzan_hedef = el      # modelin eli tam oraya gider (bebeğin kol açısı modelde yirmi santim yukarı düşüyordu)
	Rig.reach(kisi.rig.arm_r, kisi.rig.elbow_r, el, b.basis * (a["dirsek"] as Vector3))


## Omzuna aldığı kolu bileğinden tutar: el, modelin gerçek ön kolunu izler. Kol kadrajdan çıkınca (yukarı, aşağı bakış) bırakır
func _bilek_tut() -> void:
	var gd = kisi.get_node_or_null("GDeri")
	var sk: Skeleton3D = gd.skel if gd != null else null
	if sk == null or player.camera == null or kisi._uzan_w < 0.9:
		return
	var el := sk.find_bone("R_Hand")
	var on := sk.find_bone("R_Forearm")
	if el < 0 or on < 0:
		return
	var c := player.camera
	var e := c.to_local(sk.global_transform * sk.get_bone_global_pose(el).origin)
	var d := c.to_local(sk.global_transform * sk.get_bone_global_pose(on).origin)
	var p := e.lerp(d, float(a["bilek_pay"]))
	if p.y < -0.44 or p.y > 0.06 or p.z > -0.26 or absf(p.x) > 0.45:
		_bilek_birak()
		return
	_bilekte = true
	player.iki_tut(SOL_EL, Vector3.ZERO, p, (e - d).normalized())


func _bilek_birak() -> void:
	if _bilekte:
		_bilekte = false
		player.release_both()

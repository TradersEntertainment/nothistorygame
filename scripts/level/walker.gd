class_name Walker
extends Node
## Yürüyen halk: bir Person'u yürüyüş noktaları arasında gezdirir. Bir sonraki nokta, aradaki çizgi
## açık olan (ışın bir şeye çarpmayan) ve 3-14 m uzaktaki noktalardan rastgele seçilir; varınca 1-5 sn durur,
## bazen etrafına bakar. Person'un Rig'i hızdan yürüme animasyonunu kendisi çıkarır.

var person: Person
var nodes: Array[Vector3] = []
var seed_value := 1
var space_owner: Node3D
## YAYA-1: tören/sahne alanları (Rect2, dünya x-z): yürüyen bunların içinden geçen bir yol seçmez, kaçınırken de içeri
## adım atmaz (Dressing "yaya_yok" doldurur; boşsa eski davranış). İçeride başlamışsa çıkabilir.
var yasak: Array = []
var speed := 1.1
var _rng := RandomNumberGenerator.new()
var _target := Vector3.ZERO
var _wait := 0.0
var _has := false
var _dodging := false
## Tek hedef (Walker.go): sahne betiğinin yürüttüğü kişi. Varınca "arrived" yayar ve kendini siler.
signal arrived
var _goal := Vector3.INF
var _goal_t := 0.0
## Yerde yürü (v0.99.9; EdirneInterlude._walk açar): yükseklik hedefin yüksekliğine çekilmez, her adımda ayağın
## altındaki zemine oturur. En çok STEP_UP çıkılır; daha yüksek bir set (havuz kenarı, köşk döşemesi) önüne çıkarsa
## yanından dolanılır. Kaçınma itişi basamağın kenarını birkaç santim aştırınca kişi alt basamağın üstünde havada
## yürüyordu (CI'de, kare hızı sınırsızken).
var ground := false
const STEP_UP := 0.22
## Yolları çaprazlanan iki yürüyen birbirini "tam karşımda" sayıp ikisi de bekliyordu (yarım dakika). Art arda TIKALI bekleyişten
## sonra biri (kimliği büyük olan; öbürü kıpırdamıyorsa iki katında herhangi biri) GECIS sn boyunca yandan geçer, öbürü yol verir
const TIKALI := 3
const GECIS := 1.2
static var yol_hakki := true      # deneme: false eski hâl
var _tikali := 0
var _gecis := 0.0
## ground kapalı uzun yolda (UZUN_YOL'dan uzak hedef) da arazi izlenir, ama seyrek: yüksekliği hedefe çekilen kişi yamacın
## ortasında havada ya da toprağın içinde kalıyordu. Yalnız yola zemine basarak çıkan için (sandalda, döşemede eski davranış)
const UZUN_YOL := 6.0
var _uzun := false
var _uzun_t := 0.0
var _uzun_y := NAN
var _uzun_hedef := Vector3.INF


func _uzun_yol(delta: float) -> float:
	if _target != _uzun_hedef:
		_uzun_hedef = _target
		var here := person.global_position
		var y0 := Unclip.floor_y(person, here, STEP_UP, 0.6) if Vector2(_target.x - here.x, _target.z - here.z).length() > UZUN_YOL else NAN
		_uzun = not is_nan(y0) and absf(y0 - here.y) < 0.15
		_uzun_y = y0
		_uzun_t = 0.0
	if not _uzun:
		return NAN
	_uzun_t -= delta
	if _uzun_t <= 0.0:
		var kam := person.get_viewport().get_camera_3d()
		_uzun_t = 0.1 if kam and kam.global_position.distance_squared_to(person.global_position) < 900.0 else 0.4
		_uzun_y = Unclip.floor_y(person, person.global_position, 0.5, 1.2)
	return _uzun_y


func _ready() -> void:
	add_to_group("sight_dodgers")
	_rng.seed = seed_value
	if _goal != Vector3.INF:
		return
	speed = _rng.randf_range(0.9, 1.4)
	_wait = _rng.randf_range(0.0, 3.0)


## Bir kişiyi tek bir hedefe yürütür (sahne betiklerindeki düz tween'in yerine): yakındakilerin içinden geçmez (yana
## kayar, karşıdakini bekler), konuşmanın görüş çizgisinden çekilir, varınca "arrived" yayar ve kendini siler. Yol
## kapalı kalırsa ya da çok uzarsa (mesafe/hız × 2 + 6 sn) olduğu yerde varmış sayılır: bekleyen betik takılmaz.
static func go(p: Person, dst: Vector3, spd := 1.3) -> Walker:
	var w := Walker.new()
	w.person = p
	w.space_owner = p
	var gd = p.get_node_or_null("GDeri")
	if gd != null and gd.get("_v34") != null:
		w._hiz = clampf(float(gd._v34), 0.0, spd)      # yürürken yeni hedef alan durup yeniden kalkmaz
	w._goal = dst
	w._target = dst
	w._has = true
	w.speed = spd
	w._goal_t = p.global_position.distance_to(dst) / maxf(spd, 0.1) * 2.0 + 6.0
	w.seed_value = p.get_instance_id() % 1000
	p.get_parent().add_child(w)
	return w


## G37 KALKIŞ VE DURUŞ: yürüyen halk tek karede 0'dan tam hıza çıkıyor, kaçınırken 2,2 katına sıçrıyor, varınca tam hızdan
## duruyordu; ilk adım hamleye, son adım kaymaya dönüyordu. Hız HIZLANMA ile artar, hedefe yaklaşırken YAVASLAMA'nın
## elverdiği hıza (en az VARIS_HIZ) iner. GDERI_IVME0=1: eskisi
static var _ivme37 := not OS.has_environment("GDERI_IVME0")
const HIZLANMA := 3.5
const YAVASLAMA := 4.0
const VARIS_HIZ := 0.45
var _hiz := 0.0

func _ivme(istenen: float, kalan: float, delta: float) -> float:
	if not _ivme37:
		return istenen * delta
	var h := minf(istenen, maxf(sqrt(2.0 * YAVASLAMA * maxf(kalan - 0.1, 0.0)), VARIS_HIZ))
	_hiz = move_toward(_hiz, h, (HIZLANMA if h > _hiz else YAVASLAMA) * delta)
	return maxf(_hiz, 0.0) * delta


## Hedefe yürüyenin yolunu kapatan oyuncu bir saniye sonra omuzla usulca yana alınır (dar geçitte duran oyuncuyu sonuna dek
## bekliyordu: Edirne'de şehzade masanın ardında 30 sn dikildi). Donuk, sabit ya da havadaki oyuncuya dokunmaz.
var _kapali := 0
var _yol_ver := 0.0
var _yol_yan := 0.0

func _oyuncuyu_yana_al(delta: float) -> void:
	var pl := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if pl == null or pl.get("frozen") or pl.get("pinned") or pl.get("floating") or not pl.is_on_floor():
		return
	var to := (_target - person.global_position) * Vector3(1, 0, 1)
	var d := (pl.global_position - person.global_position) * Vector3(1, 0, 1)
	if to.length() < 0.1 or d.length() > 1.6:
		return
	var yan := Vector3(-to.z, 0, to.x).normalized()
	if _yol_yan == 0.0:
		_yol_yan = 1.0 if d.dot(yan) >= 0.0 else -1.0
	var carp := pl.move_and_collide(yan * _yol_yan * 1.4 * delta)
	if carp != null and carp.get_travel().length() < 0.4 * delta:
		_yol_yan = -_yol_yan      # o yan duvar: öbür yana


func _arrive() -> void:
	arrived.emit()
	queue_free()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(person):
		queue_free()
		return
	if _goal != Vector3.INF:
		_goal_t -= delta
		if _goal_t <= 0.0:
			_arrive()
			return
		if not _has and _wait <= 0.0:
			_target = _goal       # yana çekildikten / bekledikten sonra asıl hedefe döner
			_has = true
	if _yol_ver > 0.0:
		_yol_ver -= delta
		_oyuncuyu_yana_al(delta)
	if _wait > 0.0:
		_wait -= delta
		_hiz = maxf(_hiz - YAVASLAMA * delta, 0.0)
		# Beklerken üstüne biri gelirse (sahnede yürütülen kafile, karşıdan gelen yürüyen) yana çekilir: içinden geçilmesin
		var yp := Unclip.push(person, person.global_position, 0.65)
		yp.y = 0.0
		if yp.length() > 0.01:
			_sidestep(yp.normalized(), minf(yp.length(), 1.0) * 1.8 * delta)
		# Beklerken biri tam üstündeyse (aynı noktada başlayan iki yürüyen) hemen yürüyüp ayrılır
		if _wait > 0.3 and Engine.get_physics_frames() % 20 == seed_value % 20:
			for n in get_tree().get_nodes_in_group("persons") + Unclip.askerler(get_tree()):
				var o := n as Node3D
				if o != person and o != null and o.is_visible_in_tree() and o.global_position.distance_to(person.global_position) < 0.5:
					_wait = 0.0
					break
		return
	if not _has:
		_pick()
		return
	var to := _target - person.global_position
	to.y = 0.0
	# Hedefte biri duruyorsa (sonradan gelip dikilen) oraya gidilmez: yeni yol (tek hedefte: burada durur)
	if to.length() < 1.2 and to.length() > 0.15 and Engine.get_physics_frames() % 10 == seed_value % 10 \
			and Unclip.crowded(person, Vector3(_target.x, person.global_position.y, _target.z), 0.55):
		if _goal != Vector3.INF and _target == _goal:
			_arrive()
			return
		_has = false
		_wait = 0.3
		return
	if to.length() < 0.15:
		if _ivme37 and to.length() > 0.01:
			# G37: son 15 cm'yi ışınlanarak değil yürüyerek kapatır (kaçınma itişi bu kadar yakında işlemez)
			person.global_position += to.normalized() * minf(_ivme(speed, to.length(), delta), to.length())
			return
		if _goal != Vector3.INF and _target == _goal:
			person.global_position = Vector3(_goal.x, person.global_position.y, _goal.z)
			if ground:
				# Kaçınırken bir basamak inip hedefin dibine gelen hedefin zeminine oturur (eski yükseklikte kalırsa döşemeye gömülür)
				var gy := Unclip.floor_y(person, _goal, STEP_UP, 0.6)
				person.global_position.y = _goal.y if is_nan(gy) else gy
			_arrive()
			return
		_has = false
		_dodging = false
		_wait = _rng.randf_range(1.0, 5.0)
		if _rng.randf() < 0.3 and person.has_method("emote"):
			person.emote(["wave", "shrug", "nod"][_rng.randi() % 3])
		return
	var step := minf(to.length(), _ivme(speed * (2.2 if _dodging else 1.0), to.length(), delta))
	var dir := to.normalized()
	# Yakındaki insanlardan kaçın (birbirinin içinden geçilmesin): 1 m içindekiler yana iter; önü tamamen kapalıysa bekler
	var push := Vector3.ZERO
	var engel: Node3D = null      # en yakındaki kişi
	var engel_dl := INF
	var here := person.global_position
	for n in get_tree().get_nodes_in_group("persons") + Unclip.askerler(get_tree()):
		var o := n as Node3D
		if o == person or o == null:
			continue
		# HIZ A9: uzaklık önce (ucuz), görünürlük yalnız yakındakine sorulur; toplama sırası aynı
		var og := o.global_position
		var d := Vector3(here.x - og.x, 0, here.z - og.z)
		var dl := d.length()
		if dl < 1.0 and dl > 0.001 and absf(here.y - og.y) < 1.0 and o.is_visible_in_tree():
			push += d / dl * (1.0 - dl) * 1.6
			if dl < engel_dl:
				engel = o
				engel_dl = dl
	# Oyuncu da bir engel: içinden geçilmez (biraz daha geniş pay: kamera onun gözünde)
	var by_player := false
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl:
		var d := Vector3(here.x - pl.global_position.x, 0, here.z - pl.global_position.z)
		var dl := d.length()
		if dl < 1.3 and dl > 0.001 and absf(here.y - pl.global_position.y) < 1.2:
			push += d / dl * (1.3 - dl) * 2.2
			by_player = true
	if push != Vector3.ZERO:
		if _gecis > 0.0 and engel != null and not by_player:
			_gecis -= delta
			var yan := (here - engel.global_position).cross(Vector3.UP)      # ona çarpmadan yanından
			yan.y = 0.0
			push = push * 0.3 + yan.normalized() * (0.8 if yan.dot(dir) >= 0.0 else -0.8)
		dir = (dir + push).normalized()
		if dir.dot(to.normalized()) < -0.2:
			_wait = 0.4          # tam karşıda biri var: geri geri yürümez, bir an bekler
			if by_player:
				_has = false     # oyuncu yolda duruyor: başka yere yürür (sonsuza dek beklemez)
				if _goal != Vector3.INF:
					_kapali += 1
					if _kapali >= 3:
						_yol_ver = 0.5
			elif engel != null and yol_hakki:
				_tikali += 1
				if _tikali >= TIKALI and (person.get_instance_id() > engel.get_instance_id() or _tikali >= TIKALI * 2):
					_tikali = 0
					_gecis = GECIS
					_wait = 0.0
			return
	else:
		_kapali = 0
		_tikali = 0
		_gecis = 0.0
	if _goal != Vector3.INF and space_owner != null:
		# Tek hedefe yürüyen (yolu önceden denetlenmemiş): sütun, sandık, kürsü önüne çıkarsa yanından dolanır
		var od := _open_dir(here, dir, step)
		if od == Vector3.ZERO:
			_wait = 0.4
			return
		dir = od
	elif push != Vector3.ZERO and space_owner != null:
		# Kaçınma yön değiştirdiyse duvarın/evin içine itilmesin: önü kapalıysa asıl yöne döner, o da kapalıysa yeni yol seçer
		var sp := space_owner.get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(here + Vector3(0, 0.5, 0), here + Vector3(0, 0.5, 0) + dir * (step + 0.35), 1)
		if not sp.intersect_ray(q).is_empty():
			dir = to.normalized()
			q = PhysicsRayQueryParameters3D.create(here + Vector3(0, 0.5, 0), here + Vector3(0, 0.5, 0) + dir * (step + 0.35), 1)
			if not sp.intersect_ray(q).is_empty():
				_has = false
				_wait = 0.4
				return
	if space_owner != null and (_goal != Vector3.INF or _dodging):
		# Gövde payı: ışınlar önü yokluyor, yüzeye yandan sürtünerek yaklaşan gövdeyi görmüyordu (31o'da cemaatten biri
		# ambonun içine giriyordu). Adım bir katının içine bitiyorsa yana dönülür; olmazsa hedefin dibindeyse varılmış
		# sayılır, değilse beklenir.
		var bd := _body_dir(here, dir, step)
		if bd == Vector3.ZERO:
			if _goal != Vector3.INF and _target == _goal and to.length() < 0.6:
				_arrive()
				return
			_wait = 0.25
			if _goal == Vector3.INF:
				_has = false
				_dodging = false
			return
		dir = bd
	if ground:
		var gd := _ground_dir(here, dir, step)
		if gd == Vector3.ZERO:
			if _goal != Vector3.INF and _target == _goal and to.length() < 0.6:
				_arrive()
				return
			_wait = 0.25
			return
		dir = gd
	# Son denetim: adım ayakta birinin içine (0,4 m) bitiyorsa atılmaz, bir an beklenir (beklerken itilen yana çekilir).
	# Yumuşak kaçınma büyük adımlarda (test hızı, takılan kare) yetmiyordu: 31o'da camiye akan cemaat iç içe yürüyordu.
	var np := here + dir * step
	if not yasak.is_empty() and yasakta(np) and not yasakta(here):
		# Kaçınma itişi tören alanının kenarından içeri bastırıyor: adım atılmaz, başka yol seçilir
		_has = false
		_dodging = false
		_wait = 0.3
		return
	for n in get_tree().get_nodes_in_group("persons") + Unclip.askerler(get_tree()):
		var o := n as Node3D
		if o == person or o == null:
			continue
		var og := o.global_position
		var dn := Vector2(np.x - og.x, np.z - og.z).length()
		if dn < 0.4 and dn < Vector2(here.x - og.x, here.z - og.z).length() and absf(og.y - np.y) <= 0.9 \
				and o.is_visible_in_tree() and not Unclip.lying(o):
			_wait = 0.25
			return
	person.global_position += dir * step
	var fy := Unclip.floor_y(person, person.global_position, STEP_UP, 0.6) if ground else NAN
	if not is_nan(fy):
		person.global_position.y = fy
	else:
		var uy := NAN if ground else _uzun_yol(delta)
		person.global_position.y = lerpf(person.global_position.y, _target.y if is_nan(uy) else uy, clampf(delta * (4.0 if is_nan(uy) else 10.0), 0.0, 1.0))
	person.rotation.y = lerp_angle(person.rotation.y, atan2(to.x, to.z), clampf(delta * 6.0, 0.0, 1.0))


## Önü (diz, bel, omuz hizasında; gövde genişliğinde) açık bir yön: önce istenen, sonra ±40°, ±80° döndürülmüş. Yoksa sıfır.
func _open_dir(here: Vector3, dir: Vector3, step: float) -> Vector3:
	var sp := space_owner.get_world_3d().direct_space_state
	var ex: Array[RID] = []
	var pl := get_tree().get_first_node_in_group("player")
	if pl is CollisionObject3D:
		ex.append((pl as CollisionObject3D).get_rid())
	for a: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var d := dir.rotated(Vector3.UP, a)
		var side := d.cross(Vector3.UP) * 0.2
		var open := true
		for off: Vector3 in [Vector3.ZERO, side, -side]:
			for hy: float in [0.4, 0.9, 1.4]:
				var o := here + off + Vector3(0, hy, 0)
				var q := PhysicsRayQueryParameters3D.create(o, o + d * (step + 0.3), 1, ex)
				if not sp.intersect_ray(q).is_empty():
					open = false
					break
			if not open:
				break
		if open:
			return d
	return Vector3.ZERO


## Yerde yürüyenin (ground) adımı: adımın biraz ötesindeki zemin STEP_UP'tan yüksek değilse (basamak, kenar) istenen
## yön, değilse ±40°, ±80° döndürülmüş. Hiçbiri açık değilse sıfır.
func _ground_dir(here: Vector3, dir: Vector3, step: float) -> Vector3:
	for a: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var d := dir.rotated(Vector3.UP, a)
		var fy := Unclip.floor_y(person, here + d * maxf(step, 0.15), 0.6, 0.6)
		if is_nan(fy) or fy <= here.y + STEP_UP:
			return d
	return Vector3.ZERO


## Görünen bir katıdan (kürsü, sütun, sandık) gövdenin uzak durduğu pay: Hud'un kalabalık denetiminin ölçüsünden (0,14) biraz geniş.
const BODY_R := 0.16


## Adımın bittiği yerde gövde bir katının dışında kalıyor mu: önce istenen yön, sonra ±40°, ±80°. Zaten bir katının
## içindeyse istenen yön (çıkabilsin). Hiçbiri açık değilse sıfır.
func _body_dir(here: Vector3, dir: Vector3, step: float) -> Vector3:
	if not Unclip.in_solid(person, here + dir * step, BODY_R) or Unclip.in_solid(person, here, BODY_R):
		return dir
	for a: float in [0.7, -0.7, 1.4, -1.4]:
		var d := dir.rotated(Vector3.UP, a)
		if not Unclip.in_solid(person, here + d * step, BODY_R):
			return d
	return Vector3.ZERO


## Bekleyen yürüyenin yana çekilmesi: önü (diz ve bel hizasında) açıksa ve gövde bir katının içine girmiyorsa adım kadar kayar.
func _sidestep(dir: Vector3, step: float) -> void:
	if space_owner == null or step <= 0.0:
		return
	var here := person.global_position
	var sp := space_owner.get_world_3d().direct_space_state
	for hy: float in [0.4, 1.0]:
		var q := PhysicsRayQueryParameters3D.create(here + Vector3(0, hy, 0), here + Vector3(0, hy, 0) + dir * (step + 0.3), 1)
		if not sp.intersect_ray(q).is_empty():
			return
	if Unclip.in_solid(person, here + dir * step, BODY_R) and not Unclip.in_solid(person, here, BODY_R):
		return
	if not yasak.is_empty() and yasakta(here + dir * step) and not yasakta(here):
		return
	person.global_position += dir * step


## Nokta (dünya) yasak alanlardan birinin içinde mi
func yasakta(p: Vector3) -> bool:
	for r: Rect2 in yasak:
		if r.has_point(Vector2(p.x, p.z)):
			return true
	return false


## a → b çizgisi yasak bir alana giriyor mu. Zaten alanın içindeki, dışarı çıkan yolu seçebilir (yalnız varış denetlenir)
func _yasaktan_gecer(a: Vector3, b: Vector3) -> bool:
	var s := Vector2(a.x, a.z)
	var e := Vector2(b.x, b.z)
	for r: Rect2 in yasak:
		if r.has_point(e):
			return true
		if r.has_point(s):
			continue
		var k := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(s, e, k[i], k[(i + 1) % 4]) != null:
				return true
	return false


func _pick() -> void:
	if nodes.is_empty() or space_owner == null:
		return
	var space := space_owner.get_world_3d().direct_space_state
	var here := person.global_position
	for tries in 12:
		var c: Vector3 = nodes[_rng.randi() % nodes.size()]
		var d := c.distance_to(here)
		if d < 3.0 or d > 14.0:
			continue
		if not yasak.is_empty() and _yasaktan_gecer(here, c):
			continue
		# Yol açık mı: diz, bel ve omuz hizasında, ortada ve iki yanda (alçak masa, sandık, tezgâh içinden geçilmesin)
		var side := (c - here).normalized().cross(Vector3.UP) * 0.35
		var blocked := false
		for off in [Vector3.ZERO, side, -side]:
			for hy: float in [0.35, 0.7, 1.2]:
				var q := PhysicsRayQueryParameters3D.create(here + off + Vector3(0, hy, 0), c + off + Vector3(0, hy, 0), 1)
				if not space.intersect_ray(q).is_empty():
					blocked = true
					break
			if blocked:
				break
		if blocked or _crosses_sightline(here, c) or _crosses_person(here, c):
			continue
		_target = c
		_has = true
		return
	_wait = 1.0


## Yol, yerinde duran (yürümeyen) birinin 0.7 m yakınından geçiyor mu (sokakta dikilenin, satıcının içinden geçilmesin).
func _crosses_person(a: Vector3, b: Vector3) -> bool:
	var s := Vector2(a.x, a.z)
	var e := Vector2(b.x, b.z)
	for n in get_tree().get_nodes_in_group("persons") + Unclip.askerler(get_tree()):
		var o := n as Node3D
		if o == person or o == null or not o.is_visible_in_tree():
			continue
		var op := Vector2(o.global_position.x, o.global_position.z)
		if Geometry2D.get_closest_point_to_segment(op, s, e).distance_to(op) < 0.7 and absf(o.global_position.y - a.y) < 1.2:
			return true
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl:
		var pp := Vector2(pl.global_position.x, pl.global_position.z)
		if Geometry2D.get_closest_point_to_segment(pp, s, e).distance_to(pp) < 1.0 and absf(pl.global_position.y - a.y) < 1.2:
			return true
	return false


## Konuşma sürerken (Hud.sightline) yol, oyuncunun gözünden konuşana uzanan çizgiyi kesiyor mu (yerde, 1 m pay).
func _crosses_sightline(a: Vector3, b: Vector3) -> bool:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null or (hud.get("sightline") as PackedVector3Array).size() < 2:
		return false
	var sl: PackedVector3Array = hud.get("sightline")
	var p := Vector2(sl[0].x, sl[0].z)
	var q := Vector2(sl[1].x, sl[1].z)
	var s := Vector2(a.x, a.z)
	var e := Vector2(b.x, b.z)
	if Geometry2D.segment_intersects_segment(s, e, p, q) != null:
		return true
	var c := Geometry2D.get_closest_points_between_segments(s, e, p, q)
	return c[0].distance_to(c[1]) < 1.0


## Replik başladı: kişi oyuncuyla konuşanın arasında (ya da oraya yürüyorsa) çizginin dışına yana çekilir.
## Otomatik testte beklemeden yerine konur.
func dodge(eye: Vector3, head: Vector3, speaker: Node3D) -> void:
	if not is_instance_valid(person) or person == speaker:
		return
	var here := person.global_position
	var flat := Vector3(head.x - eye.x, 0, head.z - eye.z)
	if flat.length() < 0.5:
		return
	var dir := flat.normalized()
	var t := clampf((here - eye).dot(dir), 0.0, flat.length())
	var foot := Vector3(eye.x, here.y, eye.z) + dir * t
	var off := Vector3(here.x - foot.x, 0, here.z - foot.z)
	var raw := (here - eye).dot(dir)
	if off.length() > 1.1 or raw <= 0.0 or raw >= flat.length():
		if _has and _crosses_sightline(here, _target):
			_has = false      # yolu çizgiyi kesiyordu: durup başka yol seçer
			_wait = 0.5
		return
	var side := off.normalized() if off.length() > 0.05 else dir.cross(Vector3.UP)
	if not yasak.is_empty() and yasakta(foot + side * 1.6) and not yasakta(foot - side * 1.6):
		side = -side          # tören alanının içine değil, öbür yana çekilir
	var to := foot + side * 1.6
	to.y = here.y
	if GameState.autotest:
		# Yerine konur, ama bir katının (kürsü, sütun, duvar) ya da başkasının içine değil: öbür yana, biraz daha öteye.
		# Hiçbiri boş değilse eskisi gibi ilk yana (görüş çizgisi açık kalsın)
		var put := to
		for c: Vector3 in [to, foot - side * 1.6, foot + side * 2.4, foot - side * 2.4]:
			c.y = here.y
			if not Unclip.in_solid(person, c, BODY_R) and not Unclip.crowded(person, c, 0.45):
				put = c
				break
		person.global_position = put
		_has = false
		_wait = 1.0
		return
	_target = to
	_has = true
	_wait = 0.0
	_dodging = true

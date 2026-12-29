extends Node
## Surdaki canlı mızraklı (Garrison, dış surun yürüyüş yolu): sırayla bakınır, siperden aşağı eğilip bakar,
## mızrakla merdivenlere/tırmananlara dürter (mızrak öne-aşağı döner, ileri geri gider), taş kaldırıp aşağı atar
## (taş hendeğe düşer, toz), sur boyunca bir iki adım yer değiştirir. Ebeveyn bir Person'dır (mızrağı "Spear").

const MizrakHamle := preload("res://scripts/npc/mizrak_hamle.gd")
var _t := 0.0
var _dur := 0.0
var _state := "watch"
var _home := Vector3.INF
var _yaw := 0.0
var _jab := 0.0
var _stones: Array = []      # [MeshInstance3D, hız]
## Aşağıda düşman yok (Garrison.sakin_yap): dürtmez, taş atmaz; bakınır, siperden eğilip bakar, bir iki adım gezinir
var sakin := false
## Bu kişiyi şu an Nisanci yönetiyor (scripts/combat/nisanci.gd): yeni iş yok, yalnız atılmış taşlar iner
var ara := false
var _bak := 0.0
var _held: Node3D    # atılmadan önce baş üstünde tutulan taş
## W19 FX-C: mızrak dürtme pozuna tek karede girip tek karede dinlenmeye dönüyordu (26 biz-mizrakci-11 #4→#5: sap öne-aşağı
## çaprazdan dikeye, tutan el göğüsten kalçaya bir karede); dürtüşte sap 0,65 m'yi bir karede gidip geliyordu. Dürtme pozunun
## ağırlığı FXC_DON sn'de açılıp kapanır (sap dinlenme yeri ile dürtme yeri arasında süzülür, el sapı izler), dürtüş öne
## FXC_ITME sn'de hızlı, geri FXC_GERI sn'de çekilir. GDERI_FXC0=1: eski yol
static var FXC := not OS.has_environment("GDERI_FXC0")
const FXC_DON := 0.35
const FXC_ITME := 0.1
const FXC_GERI := 0.28
var _w := 0.0        # dürtme pozunun ağırlığı (0 dinlenme, 1 dürtme)
var _off := 0.0      # sapın el boyunca kayması (m; dürtüş ileri artı)
## Yer değiştirmekte olanların varacağı yerler (global; örnek kimliği → Vector3). Komşu nöbetçi o an yürüyorsa şimdiki yeri
## değil varacağı yer dolu sayılır: ikisi aynı anda birbirine doğru kayıp aynı noktada kalıyordu (26 =hold_box, 6 koşuda 1
## VISAUDIT overlap Garrison/Garrison)
static var _hedefler := {}
var _esya: Node3D             # son bulunan "Spear" (HIZ A12: her karede bütün iskelet aranmasın)


## Elindeki eşya: hâlâ bu kişideyse saklanan, değilse yeniden aranır.
func _esyam(p: Node) -> Node3D:
	if not is_instance_valid(_esya) or _esya.name != &"Spear" or not p.is_ancestor_of(_esya):
		_esya = p.find_child("Spear", true, false) as Node3D
	return _esya


func _ready() -> void:
	add_to_group("sur_dongu")
	_dur = randf_range(0.5, 3.0)
	if EsyaModel.K38 and EsyaModel.acik():      # taşın modeli ilk atışta oyun içinde açılıyordu (kare 40-60 ms uzuyordu)
		preload("res://scripts/level/ilk_kullanim.gd").iste(self, "surdan_tas", [EsyaModel.dosya("esya_tas")], _tas_ornegi)


func _process(delta: float) -> void:
	_fly(delta)      # atılmış taş, atan o an başka işe geçse de düşer
	var p := get_parent() as Person
	if p == null or not p.visible or p.rig == null or p.rig.lock > 0 or ara:
		_drop_held()
		return
	if _home == Vector3.INF:
		_home = p.position
		_yaw = p.rotation.y
	# Yer değiştirirken yürüme yönüne döner; sonra yine ovaya (dışarı) bakar
	# Konuşurken ya da birine bakarken yönünü kişi kendisi verir (iki yön çekişip gövde yarı yolda kalıyordu)
	var mesgul := p.talking or p.look_target != null
	if _state != "shift" and not mesgul:
		p.rotation.y = lerp_angle(p.rotation.y, _yaw + (_bak if sakin else 0.0), clampf(delta * (2.5 if sakin else 5.0), 0.0, 1.0))
	_t += delta
	var sp := _esyam(p)
	var modelli := _hamle_adim(p, sp, delta)
	if not modelli:
		_eski_mizrak(p, sp, delta)
	if _state == "throw":
		if p.rig.activity == "throw_up":
			if not is_instance_valid(_held):
				_held = _stone_mesh()
			var orta := _avuc_orta(p)      # G38: taş iki avucun arasında kalkar (eskiden sabit yükseklikte, ellerden 15-25 cm yukarıda duruyordu)
			_held.visible = orta == Vector3.INF or orta.y > p.global_position.y + 1.35 * p.scale.y
			_held.global_position = orta if orta != Vector3.INF else p.global_position + Vector3(0, 2.3 * p.scale.y, 0) + _fwd(p) * 0.12
		if _t > 0.6 and p.rig.activity == "throw_up":
			p.rig.activity = "throw_down"
			_drop_stone(p)
	if _t >= _dur and (_state != "thrust" or not modelli or _mh.nobette()):
		_next(p, mesgul)


## G38 MIZRAK DÜRTÜŞÜ: kadro modelinde sapı ve elleri GDeri kurar, burası yalnız zamanlar (MizrakHamle)
const EGIM := 0.6            # sapın yataydan aşağı eğimi (rad): siperin ötesi, merdivenler
var _mh: MizrakHamle

func _hamle_adim(p: Person, sp: Node3D, delta: float) -> bool:
	if not MizrakHamle.olur(p, sp):
		if _mh != null:      # model gitti: sönmekte olan "hamle" işi ve sapın işareti kalırdı (gövde yana dönük dikiliyordu)
			if _mh.k > 0.0:
				MizrakHamle.birak(p, sp)
			_mh = null
		return false
	if _mh == null:
		_mh = MizrakHamle.new(int(p.get_instance_id() % 100003) + 1)
	if _state != "thrust" and _mh.k <= 0.0:
		return true
	_mh.ilerle(delta, _state == "thrust")
	_mh.yaz(p, sp, EGIM)
	return true


func _eski_mizrak(p: Person, sp: Node3D, delta: float) -> void:
	match _state:
		"watch", "lean", "shift":
			if FXC:
				_w = maxf(_w - delta / FXC_DON, _kol_kalkik(p, sp))
				_off = move_toward(_off, 0.0, delta * 2.0)
				_spear_karis(p, sp)
			else:
				_spear_rest(sp)
		"thrust":
			_jab += delta
			var out := fmod(_jab, 0.5) < 0.22
			p.rig.activity = "thrust_b" if out else "thrust_a"
			if FXC:
				_w = minf(1.0, _w + delta / FXC_DON)
				_off = _itme(fmod(_jab, 0.5))
				_spear_karis(p, sp)
			else:
				_spear_down(p, sp, 0.1 if out else -0.55)
		"throw":
			if FXC:
				_w = maxf(_w - delta / FXC_DON, _kol_kalkik(p, sp))
				_off = move_toward(_off, 0.0, delta * 2.0)
				_spear_karis(p, sp)
			else:
				_spear_rest(sp)


func _next(p: Person, mesgul := false) -> void:
	_t = 0.0
	var r := randf()
	if _state == "thrust" or _state == "throw" or _state == "lean":
		# G38: modelli dürtüşte işi MizrakHamle.yaz bırakır (ağırlık 0,35'e inince): burada silinince gövde bir kare dinlenmeye dönüyordu
		if _state != "thrust" or p.rig.activity != "hamle":
			p.rig.activity = ""
		_state = "watch"
		_dur = randf_range(1.0, 2.5)
		return
	if mesgul:      # sözü bitene dek yeni iş yok
		_state = "watch"
		_dur = 0.5
		return
	if sakin and r < 0.62:
		_state = "watch"
		_dur = randf_range(2.0, 5.0)
		_bak = 0.0 if r < 0.25 else randf_range(-0.7, 0.7)
		return
	if r < 0.45:
		_state = "thrust"
		_jab = randf()
		_dur = randf_range(1.6, 3.2) if _mh == null else randf_range(2.6, 5.5)
	elif r < 0.62:
		_state = "throw"
		_dur = 1.3
		p.rig.activity = "throw_up"
	elif r < 0.82:
		_state = "lean"
		_dur = randf_range(1.2, 2.4)
		p.rig.activity = "lean_down"
	else:
		# Sur boyunca bir iki adım (yürüme adımı Rig'den; ev konumundan en çok 1 m)
		_state = "shift"
		_dur = 1.0
		p.rig.activity = ""
		var to := _home + Vector3(randf_range(-1.0, 1.0), 0, 0)
		# Kule duvarına ya da mazgal taşına girmesin: yol (ve 0.4 m ötesi) boşsa yürür
		var from := p.global_position + Vector3(0, 1.0, 0)
		var dir := (p.get_parent() as Node3D).global_transform.basis * (to - p.position)
		var q := PhysicsRayQueryParameters3D.create(from, from + dir + dir.normalized() * 0.4) if dir.length() > 0.05 else null
		# Yanındaki nöbetçinin yerine de yürümez (iki mızraklı iç içe giriyordu)
		var to_g := (p.get_parent() as Node3D).global_transform * to
		# Gizliyken yürümez: Unclip.crowded görünmeyeni saymaz (26: Büro alarmında bölüm gizliyken zamanlayıcılar sürer;
		# kazanın kolundaki adamın ya da yandaki nöbetçinin içinde bitiyordu)
		if q and p.is_visible_in_tree() and p.get_world_3d().direct_space_state.intersect_ray(q).is_empty() \
				and not Unclip.crowded(p, to_g, 0.7) \
				and not _ayrilmis(p, to_g, 0.7):
			var id := p.get_instance_id()
			_hedefler[id] = to_g
			var tw := p.create_tween()
			tw.tween_property(p, "position", to, 0.9)
			tw.finished.connect(func(): _hedefler.erase(id))


## Başka bir nöbetçinin varmak üzere olduğu yer (r içinde) mi
static func _ayrilmis(p: Node3D, at: Vector3, r: float) -> bool:
	var me := p.get_instance_id()
	for id: int in _hedefler.keys():
		if id == me:
			continue
		if not is_instance_id_valid(id):
			_hedefler.erase(id)
			continue
		var o: Vector3 = _hedefler[id]
		if absf(o.y - at.y) < 0.9 and Vector2(o.x - at.x, o.z - at.z).length() < r:
			return true
	return false


func _exit_tree() -> void:
	_drop_held()
	var p := get_parent()
	if p:
		_hedefler.erase(p.get_instance_id())
	for a: Array in _stones:
		if is_instance_valid(a[0]):
			(a[0] as Node).queue_free()
	_stones.clear()


func _drop_held() -> void:
	if is_instance_valid(_held):
		_held.queue_free()
	_held = null


func _spear_rest(sp: Node3D) -> void:
	if sp and sp.has_meta("rest"):
		sp.transform = sp.get_meta("rest")
		sp.remove_meta("rest")


## Mızrak öne-aşağı (siperin ötesine, merdivenlere): el hizasından ileri; off: dürtüş ileri/geri kayması.
func _spear_down(p: Person, sp: Node3D, off: float) -> void:
	if sp == null:
		return
	if not sp.has_meta("rest"):
		sp.set_meta("rest", sp.transform)
	var b := p.global_basis.orthonormalized() * Basis(Vector3.RIGHT, 2.2)
	var hand := (sp.get_parent() as Node3D).global_transform * Vector3(0, -0.28, 0.06)
	sp.global_transform = Transform3D(b, hand + b.y * off)


## W19 FX-C: dürtüşün sap kayması (m), yarım saniyelik döngünün içinde: FXC_ITME sn'de geriden (−0,55) öne (0,1), 0,22'ye dek
## önde, sonra FXC_GERI sn'de geri (eskisi iki değer arasında tek karede atlıyordu)
static func _itme(ph: float) -> float:
	if ph < FXC_ITME:
		return lerpf(-0.55, 0.1, smoothstep(0.0, 1.0, ph / FXC_ITME))
	if ph < 0.22:
		return 0.1
	return lerpf(0.1, -0.55, smoothstep(0.0, 1.0, (ph - 0.22) / FXC_GERI))


## W19 FX-C: sap dinlenme yeri ile dürtme yeri arasında (_w ağırlığı, yumuşak); ağırlık sıfıra inince dinlenme yeri birebir geri
func _spear_karis(p: Person, sp: Node3D) -> void:
	if sp == null:
		return
	# Kadro modeli (GDeri._dinlen) mızrağı her yazımda bebeğin kendi dönüşümünden ("gd_dinlen") kurar ve sarkan ön kolda dik
	# yöne çevirir: o meta durdukça buranın sp.transform yazımı yok sayılıyordu (dürtmeden dönüşte mızrak, ön kol inip
	# _dinlen devreye girdiği karede yakalanan yerde donup dikleşiyordu). Dinlenme yeri o metadan okunur, yazılan da ona yazılır
	if not sp.has_meta("rest"):
		if _w <= 0.0:
			return
		sp.set_meta("rest", sp.get_meta("gd_dinlen") if sp.has_meta("gd_dinlen") else sp.transform)
	var rest: Transform3D = sp.get_meta("rest")
	if _w <= 0.0:
		sp.transform = rest
		sp.remove_meta("rest")
		sp.remove_meta("fxc_karis")
		if sp.has_meta("gd_dinlen"):
			sp.set_meta("gd_dinlen", rest)
		return
	# Sapın doğrultusu dinlenmedekinden dürtmedekine en kısa yay üstünde döner (tam dönüşümler arası küresel ara değer, dinlenme
	# yeri dirsekle oynarken yön değiştirip sapı bir karede 87° savuruyordu: stüdyo mz1 f=14); kavrama noktası (düğümün kökü)
	# elde kalır, dürtüşün kayması ağırlıkla açılır
	var ust := sp.get_parent() as Node3D
	var rg := ust.global_transform * rest
	var da := (p.global_basis.orthonormalized() * Basis(Vector3.RIGHT, 2.2)).y.normalized()
	var r0 := rg.basis.y.normalized()
	# Başlangıç doğrultusu: kadro modelinde dinlenmedeki mızrağın göründüğü dik yön (GDeri DINLEN "spear": 4° öne, 3° dışa).
	# Bebeğin dinlenme yeri ön kola bağlı: kol dürtmeye kalkarken o doğrultu geriye-aşağı dönüyor, sap ondan başlayınca 170°'ye
	# savruluyordu (stüdyo mz3 f=7-11, karede 35°)
	var ra := r0
	if _gderi(p):
		var gb := p.rig.body.global_basis.orthonormalized()
		var dis := gb.x * signf(gb.x.dot(ust.global_position - p.rig.body.global_position) + 1e-4)
		ra = (gb.y * cos(deg_to_rad(4.0)) + gb.z * sin(deg_to_rad(4.0))).normalized()
		ra = (ra * cos(deg_to_rad(3.0)) + dis * sin(deg_to_rad(3.0))).normalized()
	var k := smoothstep(0.0, 1.0, _w)
	sp.set_meta("fxc_karis", k)      # GDeri._dinlen bu kadar zayıflar (yatık sapın dibini yere çekmesin)
	var ax := ra.slerp(da, k).normalized()
	var hand := ust.global_transform * Vector3(0, -0.28, 0.06)
	sp.global_transform = Transform3D(Basis(Quaternion(r0, ax)) * rg.basis, hand + ax * _off * k)
	if sp.has_meta("gd_dinlen"):
		sp.set_meta("gd_dinlen", sp.transform)


## W19 FX-C: kadro modeli giyili mi (mızrağın dinlenme yönünü GDeri._dinlen kurar)
static func _gderi(p: Person) -> bool:
	var g := p.get_node_or_null("GDeri")
	return g != null and g.has_method("giyili") and g.giyili() and p.rig != null and p.rig.body != null


## W19 FX-C: dürtme ağırlığının inebileceği en düşük değer: kadro modelinde bebeğin ön kolu kalkıkken (GDeri._dinlen ağırlığı
## 1 − smoothstep(55°, 95°)) mızrak bebeğin dirseğine bırakılırsa sap ön kolun doğrultusuna (geriye-aşağı) bir karede dönüyordu;
## ağırlık ön kol inene dek o kadar kalır
func _kol_kalkik(p: Person, sp: Node3D) -> float:
	if sp == null or not _gderi(p):
		return 0.0
	var ust := sp.get_parent() as Node3D
	var asagi := -p.rig.body.global_basis.orthonormalized().y
	var aci := acos(clampf((ust.global_basis * Vector3.DOWN).normalized().dot(asagi), -1.0, 1.0))
	return smoothstep(deg_to_rad(55.0), deg_to_rad(95.0), aci) if _w > 0.0 else 0.0


func _fwd(p: Person) -> Vector3:
	var fwd := p.global_basis.z
	fwd.y = 0.0
	return fwd.normalized() if fwd.length() > 0.1 else Vector3.BACK


static func _tas_ornegi(kok: Node3D) -> void:
	EsyaModel.tas(kok, 0.15, Vector3.ZERO, Vector3(1.0, 0.8, 0.95), Color("a89878"))


func _stone_mesh() -> Node3D:
	if EsyaModel.K38 and EsyaModel.acik():
		return EsyaModel.tas(get_tree().current_scene, 0.15, Vector3.ZERO, Vector3(1.0, 0.8, 0.95), Color("a89878"))
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.26
	sm.radial_segments = 6
	sm.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("a89878")
	sm.material = m
	mi.mesh = sm
	(get_tree().current_scene if get_tree().current_scene else get_tree().root).add_child(mi)
	return mi


## Çizilen modelin iki avucunun ortası, biraz üstü (model yoksa INF)
func _avuc_orta(p: Person) -> Vector3:
	if not EsyaModel.K38:
		return Vector3.INF
	if not is_instance_valid(_gd):
		_gd = p.find_child("GDeri", true, false)
	if _gd == null or not _gd.has_method("avuc"):
		return Vector3.INF
	var a: Array = _gd.call("avuc", "l")
	var b: Array = _gd.call("avuc", "r")
	if a[1] == Vector3.INF or b[1] == Vector3.INF:
		return Vector3.INF
	return ((a[0] as Vector3) + a[1] + b[0] + b[1]) * 0.25 + Vector3(0, 0.05, 0)

var _gd: Node


func _drop_stone(p: Person) -> void:
	var fwd := _fwd(p)
	var mi := _held if is_instance_valid(_held) else _stone_mesh()
	# Taş elde durduğu yerden çıkar (sabit noktaya konuyordu: bir karede 30-40 cm öne sıçrıyordu)
	if mi != _held or not mi.visible:
		mi.global_position = p.global_position + Vector3(0, 2.0 * p.scale.y, 0) + fwd * 0.3
	mi.visible = true
	_held = null
	_stones.append([mi, fwd * randf_range(1.5, 3.0) + Vector3(0, 1.0, 0)])


func _fly(delta: float) -> void:
	for k in range(_stones.size() - 1, -1, -1):
		var a: Array = _stones[k]
		var n: Node3D = a[0] as Node3D if is_instance_valid(a[0]) else null
		if not is_instance_valid(n):
			_stones.remove_at(k)
			continue
		var v: Vector3 = a[1]
		v.y -= 9.8 * delta
		a[1] = v
		n.global_position += v * delta
		n.rotate_x(delta * 6.0)
		var gy := Assault.ground_y(n.global_position.x, n.global_position.z)
		if n.global_position.y <= gy + 0.1:
			var cam := get_viewport().get_camera_3d()
			if cam and cam.global_position.distance_to(n.global_position) < 40.0:
				Vfx.dust(get_tree().current_scene, n.global_position, 0.6)
			n.queue_free()
			_stones.remove_at(k)

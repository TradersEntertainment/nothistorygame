extends Node
## SU: oyuncu suya girince yüzme kendiliğinden başlar (sıçrama, kulaç, Shift hız, Ctrl dalış, baş su altındayken nefes), sığda ayağı yere basar, alçak
## kenara ya da merdivene kendi çıkar. Bölüm yalnız su yüzünün yüksekliğini verir; görüntü ve ses player/yuzme.gd'de.
##   var su: Node = (load("res://scripts/player/su.gd") as GDScript).call("kur", self, 0.0)
##   su.girdi / su.cikti(yer) sinyalleri · su.yuzuyor · ayar: aşağıdaki AYAR tablosunun istenen satırları
## 1453 dünyasını kuran bölümde (WorldWalk) kendiliğinden vardır; ayrıca kurmak yalnız bölümün kendi suyu için gerekir.
## Botta ya da sahne oyuncuyu dondurmuşken Tolga en yakın çıkışa kendiliğinden yüzer; 45 sn çıkamayanı akıntı oraya iter.

signal girdi
signal cikti(yer: Vector3)

const AYAR := {
	"alan": [],                  # Rect2 (x, z) dizisi; boş: her yer
	"dip": Callable(),           # (x, z) -> dibin y'si; yoksa ışınla bulunur
	"sig": 1.15,                 # bundan sığ yerde yürünür (m)
	"kenar": 1.0,                # sudan bu kadar yüksek kenara çıkılır (m)
	"hiz": 0.62,                 # yürüyüş hızının çarpanı (≈2 m/sn; Shift ≈3,2)
	"akinti": Vector3.ZERO,      # m/sn
	"dalis": true,
	"is": false,                 # yüzerken etkileşim (E) kapalıdır: elleri kulaçta; suda iş isteyen bölüm true verir
	"cikis": [],                 # kuru noktalar (dünya) dizisi ya da onu veren Callable; boş: en son bastığı kuru yer
	"menzil": 0.0,               # girdiği yerden bu kadar açılanı akıntı geri iter (0: sınırsız)
	"kendi": true,               # false: suya girişi başkası anlar ve basla() der (WorldWalk)
	"halka": true,               # sığda yürürken halka ve şapırtı
	"maske": 1,
}
const DALIS_SN := 1.6
const DALIS_M := 1.35
const YARDIM_SN := 45.0
const GOZ := 0.2                 # durgunken gözün sudan yüksekliği

var ayar := {}
var kot := 0.0
var yuzuyor := false
var nefes := 1.0      # yalnız baş suyun altındayken azalır (çubuğu da yalnız o zaman görünür)
var takat := 1.0      # Shift'le hızlı kulacın gücü: çubuğu yok, yorulunca solukları sıklaşır ve yavaşlar

var _p: Player
var _hud: Hud
var _kuru := Vector3.INF
var _giris := Vector3.ZERO
var _vy := 0.0
var _dal := 0.0
var _sn := 0.0
var _yol := 0.0
var _iter := 0.0
var _takili := 0.0
var _altinda := 0.0
var _en_yakin := INF
var _altta := false
var _cikiyor := false
var _acik := Vector3.INF      # üstü açık son yer: karanın altına dalan buradan ileri geçemez
var _cubuk := false
var _halka := 0.0
var _seyrek := 0
var _eski := {}
var _sekil := CapsuleShape3D.new()


static func kur(host: Node, su_kotu: float, p_ayar := {}) -> Node:
	var s: Node = (load("res://scripts/player/su.gd") as GDScript).new()
	s.set("kot", su_kotu)
	s.set("ayar", (AYAR as Dictionary).merged(p_ayar, true))
	s.name = "Su"
	host.add_child(s)
	return s


func _ready() -> void:
	process_physics_priority = 20      # oyuncu adımını attıktan sonra
	_sekil.radius = 0.28
	_sekil.height = 1.5


func _oyuncu() -> Player:
	if not is_instance_valid(_p):
		yuzuyor = false      # dünya başka bölüme taşındı: oyuncu yenidir
		_p = get_tree().get_first_node_in_group("player") as Player
		_hud = get_tree().get_first_node_in_group("hud") as Hud
	return _p


func _physics_process(d: float) -> void:
	if _oyuncu() == null or not _p.is_inside_tree() or _cikiyor:
		return
	if yuzuyor:
		if _p.pinned or not _p.floating:      # sahne oyuncuyu aldı (kayığa çekildi)
			_birak(true)
			cikti.emit(_p.global_position)
			return
		_yuz(d)
	elif ayar["kendi"]:
		_bak(d)


# ================================================================ suya giriş

func _alanda(q: Vector3) -> bool:
	var a: Array = ayar["alan"]
	return a.is_empty() or a.any(func(r: Rect2) -> bool: return r.has_point(Vector2(q.x, q.z)))


func _bak(d: float) -> void:
	var q := _p.global_position
	var der := kot - q.y
	if der < 0.05:
		_seyrek += 1
		if _seyrek % 12 == 0 and _p.is_on_floor():
			_kuru = q
		return
	if _p.pinned or _p.floating or _p.ladder != null or _p.is_down or not _p.gravity_on or not _alanda(q) or (_p.powers and _p.powers.flying):
		return
	var dip := dip_y(q)
	if der > 0.5 and not _p.is_on_floor() and kot - dip > float(ayar["sig"]) and not _tavan(q):
		_basla()
	elif der > float(ayar["sig"]) and not _tavan(q):
		_basla()
	elif ayar["halka"] and _p.is_on_floor():
		_halka -= d
		if _halka <= 0.0 and Vector2(_p.velocity.x, _p.velocity.z).length() > 0.5:
			_halka = 0.5
			Audio.sfx("splash", -17.0, randf_range(1.15, 1.45))
			Vfx.water_ring(get_parent(), q, kot, 0.25, 1.2, 1.1, 0.4)
			Vfx.water_drops(get_parent(), q, kot, 4)


## Dibin yüksekliği (yoksa çok derin)
func dip_y(q: Vector3) -> float:
	var c: Callable = ayar["dip"]
	if c.is_valid():
		var y: float = c.call(q.x, q.z)
		if y > -INF:
			return y
	var h := _isin(Vector3(q.x, maxf(kot, q.y + 0.4), q.z), Vector3(q.x, kot - 6.0, q.z))
	return (h["position"] as Vector3).y if not h.is_empty() else kot - 6.0


## Baş suyun altındayken üstünde tavan varsa burası su değil, mahzen ya da lağımdır
func _tavan(q: Vector3) -> bool:
	var bas := q + Vector3(0, 1.75, 0)
	return bas.y < kot - 0.3 and not _isin(bas, Vector3(q.x, kot + 0.2, q.z)).is_empty()


func _isin(a: Vector3, b: Vector3) -> Dictionary:
	return _p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, int(ayar["maske"]), [_p.get_rid()]))


## Burası karanın altı mı: üstteki ilk yüzeyin altı suya değiyor (sur, rıhtım, gemi gövdesi; çarpışma kutuları su yüzünde bitiyordu) ya da tek
## yüzlü bir kabuğun içindeyiz (arazi levhası). Kazıklı iskelenin, köprünün altı açıktır. bas: yüzenin başı
static func kara_alti(p: CollisionObject3D, bas: Vector3, su_kotu: float, maske := 1) -> bool:
	var u := PhysicsRayQueryParameters3D.create(Vector3(bas.x, minf(bas.y, su_kotu - 0.1), bas.z), Vector3(bas.x, su_kotu + 40.0, bas.z), maske, [p.get_rid()])
	var uz := p.get_world_3d().direct_space_state
	var h := uz.intersect_ray(u)
	if h.is_empty():
		return false
	var y: float = (h["position"] as Vector3).y
	if y < su_kotu + 0.9:
		return true
	u.hit_back_faces = false
	var on := uz.intersect_ray(u)
	return on.is_empty() or (on["position"] as Vector3).y > y + 0.05


## Surun, rıhtımın, arazinin altına yüzülmez: kenarı boyunca kayar
func _altina_girme(q: Vector3) -> Vector3:
	var once := _acik
	_acik = q
	if once == Vector3.INF or _p.frozen or GameState.autotest:
		return q
	var v := (q - once) * Vector3(1, 0, 1)
	if v.length() < 0.002 or v.length() > 2.0:
		return q
	var bas := Vector3(0, 1.5, 0)
	var on := v.normalized() * 0.4
	if not kara_alti(_p, q + on + bas, kot, int(ayar["maske"])) or kara_alti(_p, once + bas, kot, int(ayar["maske"])):
		return q
	for e: Vector3 in [Vector3(v.x, 0, 0), Vector3(0, 0, v.z)]:
		if e.length() > 0.001 and not kara_alti(_p, once + e + e.normalized() * 0.4 + bas, kot, int(ayar["maske"])):
			_acik = Vector3(once.x + e.x, q.y, once.z + e.z)
			return _acik
	_acik = Vector3(once.x, q.y, once.z)
	return _acik


## Yüzmeyi başlatır (kendi: false iken dışarıdan çağrılır). Başladı mı
func basla() -> bool:
	if yuzuyor or _cikiyor or _oyuncu() == null or _p.floating or _p.pinned or _tavan(_p.global_position):
		return false
	_basla()
	return true


func _basla() -> void:
	yuzuyor = true
	_giris = _p.global_position
	_eski = {"hiz": _p.speed_mult, "bekci": _p.fall_guard, "odak": _p.odak_kapali, "yapis": _p.floor_snap_length}
	_p.floor_snap_length = 0.0      # yamaçtan suya yürüyeni zemin dibe yapıştırıyordu: derine vardıkça başı suyun altında, nefesi bitene dek dipten gidiyordu
	if not ayar["is"]:
		_p.odak_kapali = true
	var carpma := maxf(0.0, -_p.velocity.y)
	_vy = -clampf(carpma * 0.55, 0.5, 4.5)
	_p.velocity = Vector3.ZERO
	_p.gravity_on = false
	_p.fall_guard = false
	_p.su_y = kot
	_p.floating = true
	nefes = 1.0
	takat = 1.0
	_dal = 0.0
	_sn = 0.0
	_yol = 0.0
	_iter = 0.0
	_takili = 0.0
	_en_yakin = INF
	_acik = Vector3.INF
	_cubuk = false
	var yer := Vector3(_p.global_position.x, kot, _p.global_position.z)
	var guc := clampf(carpma / 7.0, 0.15, 1.0)
	Audio.sfx("dalis", lerpf(-12.0, -2.0, guc) + 5.0, lerpf(1.0, lerpf(1.2, 0.85, guc), 0.35))
	Vfx.water_ring(get_parent(), yer, kot, 0.4, 1.4 + 1.4 * guc, 1.3, 0.55)
	for k in 4:
		Vfx.water_drops(get_parent(), yer + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 4.0 + 0.4) * 1.1, kot, 2 + int(4.0 * guc))
	if guc > 0.4:
		_p.shake(0.5 * guc)
		_p.flail(0.7)
	if _hud:
		_hud.wet(2.5)
		if not GameState.flags.has("yuzme_ogrendi"):
			_hud.ogret(_ipucu(), func() -> bool: return not yuzuyor or GameState.flags.has("yuzme_ogrendi"))
	girdi.emit()


func _ipucu() -> String:
	var t := tr("UI_SWIM_HINT")
	if GameState.pad:
		for k in ["WASD", "Shift", "CTRL"]:
			t = t.replace(k, GameState.key_hint(k))
	return t


# ================================================================ yüzüş

func _yuz(d: float) -> void:
	_sn += d
	var kendi := GameState.autotest or _p.frozen
	var once := _p.global_position
	# Nefes, hız, dalış
	var shift := Input.is_action_pressed("sprint") and not kendi
	var hizli := shift and takat > 0.08 and _dal <= 0.0
	var taban := float(ayar["hiz"])
	_p.speed_mult = taban if hizli or not shift else taban * Player.WALK / Player.RUN
	takat = clampf(takat + d * (-0.2 if hizli and _p.velocity.length() > 0.5 else 0.14), 0.0, 1.0)
	if _altta or _dal > 0.0:
		nefes = maxf(0.0, nefes - d * 0.3)
	else:
		nefes = minf(1.0, nefes + d * 0.5)
	if _dal > 0.0:
		_dal -= d
		if nefes <= 0.0:
			_dal = 0.0
	else:
		if ayar["dalis"] and not kendi and nefes > 0.25 and Input.is_action_just_pressed("dive"):
			_dal = DALIS_SN
			GameState.flags["yuzme_ogrendi"] = true
			Audio.sfx("dalis", -5.0, 1.07)
	if _p.yuzme:
		_p.yuzme.set("nefes", minf(nefes, lerpf(0.45, 1.0, takat)))
	_nefes_cubugu()
	# Yükseklik: su kaldırır, dalgın düşen önce batar sonra çıkar
	var q := _p.global_position
	var dip := dip_y(q)
	var yuz := kot - Player.EYE + GOZ
	var hedef := yuz - (DALIS_M if _dal > 0.0 else 0.0)
	_vy += ((hedef - q.y) * 9.0 - _vy * 4.4) * d
	q.y = maxf(q.y + _vy * d, dip + 0.02)
	_altinda = _altinda + d if _dal <= 0.0 and _sn > 1.2 and q.y < yuz - 0.35 else 0.0
	if _altinda > 0.5:      # üstünde tekne ya da sal var: altından açığa kayar
		q += acik_yon(_p, yuz, int(ayar["maske"])) * 1.9 * d
	if not _p.frozen:
		q += (ayar["akinti"] as Vector3) * d
		var acik := (_giris - q) * Vector3(1, 0, 1)
		var tas := acik.length() - float(ayar["menzil"])
		if float(ayar["menzil"]) > 0.0 and tas > 0.0:
			q += acik.normalized() * minf(3.4, tas * 0.3) * d
	q = _altina_girme(q)
	_p.global_position = q
	var goz := _p.camera.global_position.y
	if _altta != (goz < kot - (0.02 if not _altta else -0.04)):
		_altta = not _altta
		if _hud:
			_hud.set_underwater(_altta)
	# Kendiliğinden: bot, donmuş oyuncu ya da çıkışı bulamayan
	if (kendi and _sn > 0.8) or _sn > YARDIM_SN:
		if _kendin_yuz(d, kendi):
			return
	else:
		_yol += Vector2(q.x - once.x, q.z - once.z).length()
	_yol += Vector2(_p.velocity.x, _p.velocity.z).length() * d
	if _yol > 5.0:
		GameState.flags["yuzme_ogrendi"] = true
	# Çıkışlar
	if kendi or _sn < 0.5 or _dal > 0.0:
		return
	if kot - dip < float(ayar["sig"]):
		_ayaga(dip)
		return
	if _merdivende():
		_birak()
		cikti.emit(_p.global_position)
		return
	var yon := _p.global_transform.basis * Vector3(Input.get_axis("move_left", "move_right"), 0, Input.get_axis("move_forward", "move_back"))
	if yon.length() < 0.3:
		_iter = 0.0
		return
	var k := kenar_bul(_p.global_position, yon.normalized())
	_iter = _iter + d if k != Vector3.INF else 0.0
	if _iter > 0.18 or (k != Vector3.INF and Input.is_action_just_pressed("jump")):
		_tirman(k)


## Kayığın, salın, tomruğun altında kalıp yüzeye çıkamayan yüzene açık suyun yatay yönü; üstü açıksa ZERO. y: yüzerken ayağın
## duracağı yükseklik. Kendi yüzüşünü süren bölüm de çağırır (Bölüm 2)
static func acik_yon(p: CharacterBody3D, y: float, maske := 1) -> Vector3:
	var s := PhysicsShapeQueryParameters3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.3
	k.height = 1.5
	s.shape = k
	s.collision_mask = maske
	s.exclude = [p.get_rid()]
	var uz := p.get_world_3d().direct_space_state
	var o := Vector3(p.global_position.x, y + 0.9, p.global_position.z)
	s.transform = Transform3D(Basis(), o)
	if uz.intersect_shape(s, 1).is_empty():
		return Vector3.ZERO
	for m: float in [0.5, 1.0, 1.6, 2.4, 3.4]:
		for i in 12:
			var yon := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0)
			s.transform = Transform3D(Basis(), o + yon * m)
			if uz.intersect_shape(s, 1).is_empty():
				return yon
	return Vector3.ZERO


## Hafif yüzen eşya (fıçı, kasa) yüzenin önünde dalgasıyla yana kayar: suda göz hizası alçak, çarpılan fıçı bütün ekranı kaplıyordu.
## Her kare çağrılır; ağır olanı (kütük) listeye koyma
static func yana_it(p: CharacterBody3D, esya: Array, dt: float, menzil := 4.5, hiz := 1.3) -> void:
	var g := p.velocity * Vector3(1, 0, 1)
	for n: Variant in esya:
		if not is_instance_valid(n):
			continue
		var v := ((n as Node3D).global_position - p.global_position) * Vector3(1, 0, 1)
		var u := v.length()
		if u > menzil or u < 0.01:
			continue
		if u < 1.1:      # değdi: yüzenden dışarı
			(n as Node3D).global_position += v / u * hiz * 1.6 * dt
		if g.length() < 0.6 or v.dot(g) < 0.0:
			continue
		var ileri := g.normalized()
		var yan := v - ileri * v.dot(ileri)
		if yan.length() > 1.5:
			continue
		if yan.length() < 0.05:
			yan = Vector3(-ileri.z, 0.0, ileri.x)
		(n as Node3D).global_position += yan.normalized() * hiz * smoothstep(menzil, menzil * 0.7, u) * dt


## En yakın çıkışa yüzer; varınca kenara çıkar. Bitti mi
func _kendin_yuz(d: float, hizla: bool) -> bool:
	var h := cikis_bul()
	if h == Vector3.INF:
		return false
	var v := (h - _p.global_position) * Vector3(1, 0, 1)
	var k := kenar_bul(_p.global_position, v.normalized()) if v.length() < 6.0 else Vector3.INF      # rıhtım duvarı araya girer: kenarına tutunur
	if v.length() < 0.9 or k != Vector3.INF:
		_tirman(h if k == Vector3.INF else k)
		return true
	# Araya direk, tekne, duba girdi: yanından dolaşır; yine olmazsa kısa kararmayla çıkışta
	if v.length() < _en_yakin - 0.02:
		_en_yakin = v.length()
		_takili = 0.0
	_takili += d
	if _takili > 12.0:
		_karart(h)
		return true
	var yon := v.normalized()
	if _takili > 0.5:
		yon = yon.rotated(Vector3.UP, 1.35 if fmod(_takili, 6.0) < 3.0 else -1.35)
	if hizla:
		_p.face(Vector3(h.x, kot + 0.5, h.z))
	var hz := 1.2 if not hizla else (25.0 if Stage.fast() else 2.6)
	_p.global_position += yon * minf(v.length() - 0.8, hz * d)
	return false


func cikis_bul() -> Vector3:
	var en := _kuru
	var a: Array = (ayar["cikis"] as Callable).call() if ayar["cikis"] is Callable else ayar["cikis"]
	if not a.is_empty():
		en = a[0]
		for c: Vector3 in a:
			if c.distance_squared_to(_p.global_position) < en.distance_squared_to(_p.global_position):
				en = c
	return en


## Yüzülen yönde bir adım ötede, sudan en çok `kenar` kadar yüksek, üstü boş yer
func kenar_bul(q: Vector3, yon: Vector3) -> Vector3:
	var en := float(ayar["kenar"])
	for m: float in [0.55, 0.85, 1.15]:
		var a := q + yon * m
		var h := _isin(Vector3(a.x, kot + en + 0.05, a.z), Vector3(a.x, kot - 0.3, a.z))
		if h.is_empty() or (h["normal"] as Vector3).y < 0.7:
			continue
		var y: Vector3 = h["position"]
		var s := PhysicsShapeQueryParameters3D.new()
		s.shape = _sekil
		s.transform = Transform3D(Basis(), y + Vector3(0, 0.85, 0))
		s.collision_mask = int(ayar["maske"])
		s.exclude = [_p.get_rid()]
		if _p.get_world_3d().direct_space_state.intersect_shape(s, 1).is_empty():
			return y
	return Vector3.INF


func _merdivende() -> bool:
	if Input.get_axis("move_back", "move_forward") < 0.3:
		return false
	for n in get_tree().get_nodes_in_group("ladder"):
		var l := n as Ladder
		if l and l.is_visible_in_tree() and l.has_body(_p) and (-_p.global_transform.basis.z).dot(-l.front_dir()) > 0.3:
			return true
	return false


func _nefes_cubugu() -> void:
	if _hud == null or GameState.autotest:
		return
	if not _cubuk and (not _altta or _hud._chase_box.visible):      # bölümün kendi çubuğu varken karışmaz
		return
	_cubuk = _altta      # baş sudan çıkınca çubuk da gider
	_hud.set_chase(tr("UI_SWIM_BREATH") if _cubuk else "", nefes, false)


# ================================================================ sudan çıkış

## alindi: oyuncuyu sahne aldı (kayığa çekti, bir yere oturttu): yüzme bayrağı ve su kotu artık onundur
func _birak(alindi := false) -> void:
	yuzuyor = false
	if _cubuk and _hud:
		_hud.set_chase("", 0.0)
	_cubuk = false
	if _altta and _hud:
		_hud.set_underwater(false)
	_altta = false
	if not is_instance_valid(_p):
		return
	if not alindi:
		_p.floating = false
		_p.su_y = INF
	_p.odak_kapali = bool(_eski.get("odak", false))
	_p.gravity_on = true
	_p.velocity = Vector3.ZERO
	_p.speed_mult = float(_eski.get("hiz", 1.0))
	_p.floor_snap_length = float(_eski.get("yapis", 0.1))
	_p.fall_guard = bool(_eski.get("bekci", true))


## Sığ: ayağı dibe basar, göz yumuşak yükselir
func _ayaga(dip: float) -> void:
	var goz := _p.camera.global_position
	_birak()
	_p.global_position.y = dip + 0.03
	_p.his.kamera_yetis(goz)
	_kurulan(dip)
	cikti.emit(_p.global_position)


## Kenara tutunur, kendini çeker, bir adım içeri basar
func _tirman(yer: Vector3) -> void:
	_cikiyor = true
	var donuk := _p.frozen
	_p.frozen = true
	_p.floating = false
	var a := _p.global_position
	var ic := (yer - a) * Vector3(1, 0, 1)
	var ust := Vector3(a.x, yer.y + 0.06, a.z)
	var son := yer + ic.normalized() * 0.25 + Vector3(0, 0.03, 0)
	if _isin(son + Vector3(0, 0.6, 0), son - Vector3(0, 0.4, 0)).is_empty() or not _isin(yer + Vector3(0, 0.6, 0), son + Vector3(0, 0.6, 0)).is_empty():
		son = yer + Vector3(0, 0.03, 0)
	if yer.y > kot - 0.2 and not Stage.fast():
		_p.reach_grab(yer)
	Audio.sfx("dok", -4.0, 1.05)
	Audio.sfx("bez", -0.5, 0.95)
	var hz := 0.05 if Stage.fast() else 1.0
	var tw := create_tween()
	tw.tween_property(_p, "global_position", ust, maxf(0.25, (ust.y - a.y) * 0.42) * hz).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_p, "global_position", son, 0.4 * hz).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_cikiyor = false
	if not is_instance_valid(_p):
		return
	_p.release_grab()
	_birak()
	_kurulan(yer.y)
	if not donuk:
		_p.frozen = false
	cikti.emit(_p.global_position)


func _karart(yer: Vector3) -> void:
	_cikiyor = true
	if _hud and not Stage.fast():
		await _hud.fade_to(1.0, 0.3)
	_cikiyor = false
	if not is_instance_valid(_p):
		return
	_birak()
	_p.global_position = yer + Vector3(0, 0.05, 0)
	if _hud and not Stage.fast():
		_hud.fade_to(0.0, 0.4)
	cikti.emit(_p.global_position)


## Giysiden su damlar, yerde ıslak izler kalır
func _kurulan(y: float) -> void:
	Vfx.water_exit(_p, func(_x: float, _z: float) -> float: return y, 6.0, _p.camera)

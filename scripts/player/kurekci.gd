extends Node
## KÜREKÇİ: oyuncu herhangi bir kayıkta ya da gemide kürek çeker. Oturur, elindeki eşya cebe iner, iki eli sapta durur, her
##   basış gerçek bir çekiştir; öteki kürekçiler ona uyar, uzun süre çekmezse kendileri çeker. Tekneyle birlikte taşınır.
## Kurulum: const Kurekci := preload("res://scripts/player/kurekci.gd")
##   var k := Kurekci.kur(tekne, oyuncu, {"olcer": meter});  await k.bin();  …;  k.birak()          (iki küçük kürek kendi yapılır)
##   Kurekci.kur(gemi, oyuncu, {"koltuk": yer, "kurekler": [kurek], "olcer": meter}).basla()        (hazır tek büyük kürek: iki el)
## Ayarlar: AYAR tablosu (yazılmayan ayar oradaki değeri alır). Yalnız eller gerekiyorsa: Kurekci.el_kur(oyuncu).kurekler = [kurek]

signal cekildi      # bir çekiş başladı (pala suya giriyor)

const AYAR := {
	"koltuk": Vector3(0, 0.24, 2.32),            # oyuncunun ayak noktası, teknenin yerelinde (göz 1,07 m üstünde)
	"yon": 0.0,                                  # oturuş yönü (rad); 0: teknenin -Z'sine (pruvaya) bakar, PI: kıça
	"iterek": true,                              # pruvaya bakan sapı iter; kıça bakan (false) kendine çeker
	"kurekler": [],                              # hazır kürekler (OarGrip.make_oar). Boşsa iki yana birer kürek yapılır:
	"iskarmoz": Vector3(0.74, 0.61, -0.605),     #   sağ yandaki ıskarmoz, koltuğa göre (öbürü aynası)
	"sap": 0.64, "boy": 1.7, "kalin": 0.028,     #   ıskarmozdan içeri, dışarı, yarıçap
	"pala": Vector2(0.42, 0.15), "mil": 0.12,
	"su_y": 0.0,                                 # su yüzeyi (dünya)
	"olcer": null,                               # RowMeter: her vuruşu bir çekiş olur (yoksa cek() çağrılır)
	"kurekciler": [],                            # Person'lar ("row"): oyuncunun temposuna uyar
	"kendi_sn": 5.0,                             # bu kadar süre çekilmezse kürekçiler kendi çeker, oyuncunun küreği dinlenir
	"tasi": true,                                # her karede oyuncuyu koltuğa koyar, bakışını tekneyle döndürür
	"iceri_aci": Vector2(106.0, 86.0),           # içeri alınan küreğin açısı: oyuncununki (dar kıç), ötekiler (borda boyu)
}
const HAZIR := 0.9            # geri alışın sonu: pala havada, ileride, suya girmeye hazır
const HIZLI := 2.4            # erken basılınca geri alış bu kadar hızlanır
const SAP_UC := 0.22          # elin sap ucundan uzaklığı (küçük kürek)
const SAP_IKI := Vector2(0.12, 0.5)      # tek büyük kürekte iki elin sap ucundan uzaklığı

var ayar := {}
var tekne: Node3D
var oyuncu: Player
var kurekler: Array[Node3D] = []
var calisiyor := false
var el: El
var _kavrama: Array[OarGrip] = []
var _cek := HAZIR
var _istek := false
var _bos := 0.0
var _yaw := 0.0


static func kur(p_tekne: Node3D, p_oyuncu: Player, p_ayar := {}) -> Node:
	var k: Node = load("res://scripts/player/kurekci.gd").new()
	k.name = "Kurekci"
	k.tekne = p_tekne
	k.oyuncu = p_oyuncu
	k.ayar = AYAR.duplicate()
	k.ayar.merge(p_ayar, true)
	p_tekne.add_child(k)
	return k


## Yalnız iki el sapta (kürekleri ve oyuncunun yerini bölüm yönetiyorsa)
static func el_kur(p_oyuncu: Player) -> El:
	var e := El.new()
	e.oyuncu = p_oyuncu
	p_oyuncu.add_child(e)
	return e


func _init() -> void:
	process_priority = 100      # oyuncu ve OarGrip'ten sonra, El'den önce


func _ready() -> void:
	for o in ayar["kurekler"]:
		kurekler.append(o)
	if kurekler.is_empty():
		for sx: float in [-1.0, 1.0]:
			var y: Vector3 = ayar["iskarmoz"]
			var p: Vector3 = ayar["koltuk"] + _don() * Vector3(y.x * sx, y.y, y.z)
			kurekler.append(OarGrip.make_oar(tekne, p, signf(p.x), ayar["sap"], ayar["boy"], ayar["kalin"], ayar["pala"], ayar["mil"]))
	if ayar["olcer"] != null:
		ayar["olcer"].stroke.connect(func(_iyi: bool): cek())


func _don() -> Basis:
	return Basis(Vector3.UP, float(ayar["yon"]))


## Bulunduğu yerden koltuğa geçer, oturur, sapları tutar
func bin(sure := 0.9) -> void:
	oyuncu.frozen = true
	oyuncu.pinned = true
	oyuncu.sit_view(true)
	var a := oyuncu.global_position
	var tw := create_tween()
	tw.tween_method(func(k: float):
		oyuncu.global_position = a.lerp(tekne.to_global(ayar["koltuk"]), k) + Vector3(0, sin(k * PI) * 0.35, 0), 0.0, 1.0,
			0.05 if Stage.fast() else sure).set_trans(Tween.TRANS_SINE)
	await tw.finished
	Audio.sfx("land_thud", -8.0, 0.8)
	Audio.sfx("splash", -16.0, 1.0)
	basla()


func basla() -> void:
	if calisiyor:
		return
	calisiyor = true
	oyuncu.stow_hands(true)
	if not oyuncu.seated:
		oyuncu.sit_view(true)
	oyuncu.pinned = true
	oyuncu.frozen = false      # yerinden kalkamaz ama çekerken çevresine bakar
	_yaw = tekne.global_rotation.y
	_cek = HAZIR
	_istek = false
	_bos = 0.0
	var b := _don()
	var yer := Transform3D(b * Basis(Vector3.UP, PI), ayar["koltuk"] + b * Vector3(0, -0.16, -0.14))
	var iki := "auto" if kurekler.size() > 1 else "both"
	for o in kurekler:
		_kavrama.append(OarGrip.phantom(tekne, yer, [[o, iki]], ayar["su_y"], ayar["iterek"]))
	el = el_kur(oyuncu)
	el.kurekler = kurekler


## Bir çekiş: pala suya girer, çekilir, geri alınır ve hazır bekler
func cek() -> void:
	if calisiyor:
		_istek = true
		_bos = 0.0


## Elleri bırakır, eşya cepten çıkar. kalk: ayağa kalkar (yeri ve pinned bölümündür)
func birak(kalk := true) -> void:
	if not calisiyor:
		return
	calisiyor = false
	for k in _kavrama:
		if is_instance_valid(k):
			k.get_parent().queue_free()
	_kavrama.clear()
	if is_instance_valid(el):
		el.birak()
	if is_instance_valid(oyuncu):
		oyuncu.stow_hands(false)
		if kalk:
			oyuncu.sit_view(false)


## Bütün kürekler bordaya yatırılır, kürekçiler oturur (yanaşırken)
func iceri_al(sure := 0.9) -> void:
	for r in ayar["kurekciler"]:
		for c in r.get_children():
			if c is OarGrip:
				c.queue_free()
		r.set_activity("sit")
	var aci: Vector2 = ayar["iceri_aci"]
	for o in tekne.get_children():
		if o is Node3D and o.has_meta("inboard"):
			var hedef := Vector3(0.0, -float(o.get_meta("side")) * deg_to_rad(aci.x if o in kurekler else aci.y), 0.0)
			(o as Node3D).create_tween().tween_property(o, "quaternion", Quaternion.from_euler(hedef),
				0.05 if Stage.fast() else sure).set_trans(Tween.TRANS_SINE)


func _exit_tree() -> void:
	if calisiyor and is_instance_valid(oyuncu) and oyuncu.is_inside_tree():
		birak()


func _process(delta: float) -> void:
	if not calisiyor or not is_instance_valid(oyuncu):
		return
	if ayar["tasi"]:
		oyuncu.global_position = tekne.to_global(ayar["koltuk"])
		oyuncu.rotation.y += wrapf(tekne.global_rotation.y - _yaw, -PI, PI)
		_yaw = tekne.global_rotation.y
	_bos += delta
	if is_equal_approx(_cek, HAZIR):
		if _istek:
			_istek = false
			_cek = HAZIR + 0.001
			cekildi.emit()
	else:
		var once := _cek
		var hizli := _cek > HAZIR or (_istek and _cek > OarGrip.DRIVE)
		_cek += delta / RowMeter.PERIOD * (HIZLI if hizli else 1.0)
		if once < HAZIR and _cek >= HAZIR:
			_cek = HAZIR
		elif _cek >= 1.0:
			_cek -= 1.0
	var kendi: bool = _bos > ayar["kendi_sn"]
	for k in _kavrama:
		k.phase = Rig.ROW_REST if kendi else _cek
		k._cam_clear_on = false      # göz oturuşta, sap onun altında: hayalet küreğin kameradan kaçışı gerekmez (çekişin ortasında sıçratıyordu)
		k._cam_clear = 0.0
	var olcer = ayar["olcer"]
	for r in ayar["kurekciler"]:
		if is_instance_valid(r) and r.rig:
			r.rig.row_phase = _cek if not kendi else (OarGrip.meter(olcer.phase) if olcer != null else -1.0)


## İki el kürek sapında: iki kürek varsa her ele biri, tek kürek varsa iki el bir sapta. Sap görüş dışına çıkınca (yana bakıyor)
## el bırakır. Her karede oyuncudan sonra çalışır: çekişte el sapla birebir gider.
class El:
	extends Node

	var oyuncu: Player
	var kurekler: Array[Node3D] = []
	var _w := 0.0
	var _tutuyor := false

	func _init() -> void:
		process_priority = 101

	## Elleri bırakır ve kendini siler
	func birak() -> void:
		_coz()
		set_process(false)
		queue_free()

	func _coz() -> void:
		_w = 0.0
		if _tutuyor and is_instance_valid(oyuncu):
			oyuncu.release_both()
			oyuncu.free_hold = Vector3.INF
			if oyuncu.hand:
				oyuncu.hand.visible = true
		_tutuyor = false

	## Tutulacak yerler (dünya): [[nokta, başparmağın yönü, ıskarmozun yönü, sapta en çok kayma], …]. Avuçlar hep sapın üstünde:
	## tek kürekte başparmaklar birbirine bakar
	func _yerler() -> Array:
		var out: Array = []
		for o in kurekler:
			if not is_instance_valid(o) or not o.is_visible_in_tree():
				return []
			var u := (-o.global_transform.basis.x * float(o.get_meta("side", 1.0))).normalized()
			var ic: float = o.get_meta("inboard", 0.8)
			if kurekler.size() > 1:
				out.append([o.global_position + u * maxf(ic - SAP_UC, 0.1), u, -u, 0.34])
			else:
				out.append([o.global_position + u * maxf(ic - SAP_IKI.x, 0.4), -u, -u, 0.1])
				out.append([o.global_position + u * maxf(ic - SAP_IKI.y, 0.1), u, -u, 0.1])
		return out

	## Kameranın yerelinde el yeri [nokta, yön, görünür mü]: sap göğse çok yakınsa el sap boyunca ıskarmoza kayar, kol boyunu
	## aşınca bakış doğrusunda yaklaşır (ekranda yeri aynı). Kameranın yanında ya da arkasında kalan sapta el kadrajın dışında durur
	func _yerel(ters: Transform3D, y: Array) -> Array:
		var p: Vector3 = ters * (y[0] as Vector3)
		var ek := (ters.basis * (y[1] as Vector3)).normalized()
		var isk := (ters.basis * (y[2] as Vector3)).normalized()
		if p.z > -0.36 and isk.z < -0.05:
			p += isk * minf((-0.36 - p.z) / isk.z, float(y[3]))
		p *= minf(1.0, minf(0.74 / maxf(-p.z, 0.01), 0.85 / maxf(absf(p.x), 0.01)))
		if p.z < -0.28 and p.y > -0.62 and p.y < 0.25:
			return [p, ek, true]
		return [Vector3(signf(p.x) * 0.95, minf(p.y, -0.45), clampf(p.z, -0.74, -0.35)), ek, false]

	func _process(delta: float) -> void:
		if not is_instance_valid(oyuncu):
			return
		var yer := _yerler()
		if yer.size() < 2 or (oyuncu._cam != null and oyuncu._cam.visible):
			_coz()
			return
		_tutuyor = true
		var ters := oyuncu.camera.global_transform.affine_inverse()
		if (ters * (yer[0][0] as Vector3)).x > (ters * (yer[1][0] as Vector3)).x:
			yer.reverse()
		var sol := _yerel(ters, yer[0])
		var sag := _yerel(ters, yer[1])
		var gorunur: bool = sol[2] or sag[2]
		if oyuncu.hand:
			oyuncu.hand.visible = sag[2]      # sap görüş dışında: boş el havada durmasın
		if gorunur:
			oyuncu.iki_tut(sol[0], sol[1], sag[0], sag[1])
			_otur(oyuncu.free_hand, oyuncu._both_l, oyuncu._sol_q(oyuncu._both_l, -20.0, 30.0, sol[1]))
			_otur(oyuncu.hand, oyuncu._both_r, oyuncu._sag_q(oyuncu._both_r, sag[1]))
			_w = move_toward(_w, 1.0, delta * 3.0)
		else:
			oyuncu.release_both()
			oyuncu.free_hold = Vector3.INF
			_w = 0.0

	func _otur(e: Node3D, p: Vector3, q: Quaternion) -> void:
		if e == null or _w <= 0.0:
			return
		e.position = e.position.lerp(p, _w)
		e.quaternion = e.quaternion.slerp(q, _w)

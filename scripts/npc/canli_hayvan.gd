extends Node3D
## CANLI HAYVAN: tek satırla konan, kendi başına yaşayan dört ayaklı. Evinin çevresinde gezer, durur, bakınır; kedi oturur; yaklaşana
## türüne göre bakar, gelir ya da kaçar. Zemini kendi bulur, duvara, kenara ve insana yürümez; ses ve çarpışma ayarla gelir.
## Kurulum: CanliHayvan.kur(host, Vector3(3, 0, 2), {"tur": "kedi"}). Bölümden değişken istemez; tepki verdiği kişi kameradır.
## Ayar (hepsi isteğe bağlı, eksikleri TUR tablosundan): tur, H (boy, m), renk, yon (derece), gez (evinden uzaklaşma, m; 0 = yerinde),
##   hiz ve kac_hiz (m/sn), tepki ("bak" | "gel" | "kac" | "yok"), yakin (tepki uzaklığı, m), otur, ses, ses_ara (sn), kati, r (gövde, m)
const DortAyak := preload("res://scripts/npc/dort_ayak.gd")
const Ikili := preload("res://scripts/npc/kedi_ikili.gd")
const Pesinden := preload("res://scripts/npc/pesinden.gd")
const AyakHayvan := preload("res://scripts/npc/ayak_hayvan.gd")
const ORTAK := {"renk": Color.TRANSPARENT, "yon": 0.0, "gez": 4.0, "hiz": 0.9, "kac_hiz": 3.0, "tepki": "bak", "yakin": 3.0, "otur": false,
	"ses": "", "ses_ara": 14.0, "kati": false, "r": 0.2, "dur": Vector2(3.0, 9.0)}
const TUR := {
	"kedi": {"H": 0.26, "gez": 3.0, "hiz": 0.75, "kac_hiz": 3.4, "yakin": 2.3, "otur": true, "r": 0.1, "dur": Vector2(6.0, 20.0)},
	"kopek": {"H": 0.56, "gez": 6.0, "hiz": 1.3, "tepki": "gel", "yakin": 6.0, "r": 0.18},
	"keci": {"H": 0.72, "gez": 5.0, "tepki": "kac", "yakin": 2.4, "kac_hiz": 2.6, "ses": "goat"},
	"esek": {"H": 1.08, "gez": 3.0, "hiz": 0.8, "kati": true, "r": 0.3},
	"koyun": {"H": 0.7, "tepki": "kac", "yakin": 2.2, "kac_hiz": 2.4, "r": 0.24},
	"at": {"H": 1.5, "gez": 3.0, "kati": true, "r": 0.36}, "katir": {"H": 1.38, "gez": 3.0, "kati": true, "r": 0.34},
	"okuz": {"H": 1.42, "gez": 2.0, "hiz": 0.6, "kati": true, "r": 0.4}, "manda": {"H": 1.38, "gez": 2.0, "hiz": 0.6, "kati": true, "r": 0.4},
	"deve": {"H": 1.78, "gez": 0.0, "kati": true, "r": 0.4},
}
const UZAK := 45.0            # bundan uzakta düşünmez (m)
const GEL_DUR := 1.2          # "gel": kişiye bu kadar kala durur
const BIKMA := Vector2(7.0, 14.0)      # ilgisi: sürer, sonra dinlenir (sn)
const DONUS := 3.5            # rad/sn
const GRUP := "canli_hayvan"      # bu gruptaki hayvanlar birbirinin içine girmez (gezen kalabalık hayvanı da gruptadır)
const KOMSU_PAY := 0.3        # iki hayvanın merkezleri arasında gövdelerden artan boşluk (m)
const YER_ARA: Array[float] = [0.0, 0.4, 0.8, 1.3, 2.0]      # konduğu yer doluysa çevresinde aranan uzaklıklar (m)

var ayar := {}
var govde: Node3D             # kedi_ikili, dort_ayak ya da HayvanModel
var ev := Vector3.INF
var hal := "dur"              # dur, git, kac, gel, yol (yanına sokulana yer verir)
var _komsu_t := 0.0
var _pes
var _ah
var _hedef := Vector3.ZERO
var _t := 0.0
var _ilgi := 0.0              # artı: ilgileniyor; eksi: dinleniyor
var _ses_t := 0.0
var _v := 0.0
var _kisi_q: PhysicsShapeQueryParameters3D


static func var_mi(tur: String) -> bool:
	return DortAyak.hazir(tur) or HayvanModel.var_mi(tur)


## yer: host'un yerelinde. Yükseklik altındaki katı zeminden düzelir (zemin yoksa verilen y kalır). Model yoksa null
static func kur(host: Node, yer: Vector3, ayarlar := {}) -> Node3D:
	var tur := String(ayarlar.get("tur", "kedi"))
	if not TUR.has(tur) or not var_mi(tur):
		push_warning("CanliHayvan: modeli olmayan tür: %s" % tur)
		return null
	var n: Node3D = (load("res://scripts/npc/canli_hayvan.gd") as GDScript).new()
	n.name = "Canli_" + tur
	n.ayar = ORTAK.merged(TUR[tur], true).merged(ayarlar, true)
	n.ayar["tur"] = tur
	n._govde_kur()
	n.position = yer
	n.rotation.y = deg_to_rad(float(n.ayar["yon"]))
	n.add_to_group(GRUP)
	host.add_child(n)
	return n


func _govde_kur() -> void:
	var tur: String = ayar["tur"]
	var H: float = ayar["H"]
	var renk: Color = ayar["renk"]
	if tur == "kedi":
		govde = Ikili.yeni(H, renk, bool(ayar["otur"]))
	elif DortAyak.hazir(tur):
		govde = DortAyak.yeni(tur, H, renk)
	else:
		govde = HayvanModel.yeni(tur, H, {"renk": renk} if renk.a > 0.0 else {})
	add_child(govde)
	var az: Vector2 = govde.ayak_z()
	_ah = AyakHayvan.kur(self, [govde], az.x, az.y)
	_pes = Pesinden.new(self, float(ayar["r"]))
	if ayar["kati"]:
		var b := StaticBody3D.new()
		b.name = "Kati"
		b.set_meta("soft", true)
		var k := CapsuleShape3D.new()
		k.radius = float(ayar["r"])
		k.height = maxf(H * 1.5, k.radius * 2.1)
		var cs := CollisionShape3D.new()
		cs.shape = k
		cs.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, H * 0.62, 0))
		b.add_child(cs)
		add_child(b)


func _ready() -> void:
	_t = randf_range(0.5, 1.0) * float((ayar["dur"] as Vector2).x)
	_ses_t = randf_range(0.3, 1.0) * float(ayar["ses_ara"])


func _physics_process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if ev == Vector3.INF:      # ilk fizik karesi: ayağını yere bas, yeri doluysa yanına kay
		global_position = _bos_yer(global_position)
		ev = global_position
	var kam := get_viewport().get_camera_3d()
	var goz := kam.global_position if kam else Vector3(1e6, 0, 1e6)
	var uz := Vector2(goz.x - global_position.x, goz.z - global_position.z).length()
	if uz > UZAK:
		govde.hiz = 0.0
		return
	_ah.guncelle(delta)
	_sec(delta, goz, uz)
	_yuru(delta)
	_bakis(goz, uz, delta)
	_ses_t -= delta
	if _ses_t <= 0.0:
		_ses_t = float(ayar["ses_ara"]) * randf_range(0.7, 1.6)
		if String(ayar["ses"]) != "" and uz < 22.0:
			Audio.sfx_at(String(ayar["ses"]), self, -10.0, randf_range(0.92, 1.1))


## Verilen yere en yakın boş ve basılır yer (duvarın, fıçının içine konan hayvan dışarı çıkar); yoksa verilen yer
func _bos_yer(p: Vector3) -> Vector3:
	for u: float in YER_ARA:
		for i in (1 if u == 0.0 else 12):
			var y := p + Vector3(u, 0, 0).rotated(Vector3.UP, TAU * i / 12.0)
			var z: float = _pes._zemin(y, 0.6, 1.5)
			if is_nan(z):
				continue
			y.y = z
			if not _pes._dolu(y) and not _kisi(y):
				return y
	return p


## Ne yapacağını seçer: önce yaklaşana tepki, yoksa kendi işi
func _sec(delta: float, goz: Vector3, uz: float) -> void:
	_t -= delta
	var yakin: float = ayar["yakin"]
	var kat := absf(goz.y - global_position.y) < 3.0
	if uz < yakin and kat:
		_ilgi = _ilgi + delta if _ilgi >= 0.0 else minf(_ilgi + delta * 0.5, -0.001)
		if _ilgi > BIKMA.x and ayar["tepki"] != "kac":
			_ilgi = -BIKMA.y
	else:
		_ilgi = 0.0 if _ilgi > 0.0 else minf(_ilgi + delta, 0.0)
	var kac := Vector3(global_position.x - goz.x, 0, global_position.z - goz.z).normalized()
	match String(ayar["tepki"]):
		"kac":
			if uz < yakin and kat and hal != "kac":
				hal = "kac"
				_hedef = global_position + kac.rotated(Vector3.UP, randf_range(-0.5, 0.5)) * (yakin + 2.5)
				_t = 3.0
		"gel":
			if _ilgi > 0.0 and uz < yakin and kat:
				hal = "gel"
				_hedef = global_position - kac * maxf(uz - GEL_DUR, 0.0)
				_t = 1.5
			elif hal == "gel":
				_dur()
		"bak":
			if _ilgi > 0.0 and hal == "git":
				_dur()
	_komsu_t -= delta
	if _komsu_t <= 0.0 and hal in ["dur", "gel"]:
		_komsu_t = 0.4
		_yol_ver()
	if hal == "dur" and _t <= 0.0 and _ilgi <= 0.0:
		var gez: float = ayar["gez"]
		if gez <= 0.0:
			_t = 5.0
			return
		_hedef = ev + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * gez * sqrt(randf())
		_t = 14.0
		hal = "git"
	elif hal in ["git", "kac", "yol"] and _t <= 0.0:
		_dur()


## Başka bir hayvan gövdesine girecek kadar sokulduysa yana çekilir (yerinde duran da)
func _yol_ver() -> void:
	for d in get_tree().get_nodes_in_group(GRUP):
		var k := d as Node3D
		if k == null or k == self or not k.is_visible_in_tree() or (k.get("hal") == "yol"):
			continue
		var y := Vector3(global_position.x - k.global_position.x, 0, global_position.z - k.global_position.z)
		var en := float(ayar["r"]) * 2.0 + float(ayar["H"]) * 0.6 + KOMSU_PAY
		if y.length() < en and absf(global_position.y - k.global_position.y) < 1.0:
			y = y.normalized() if y.length() > 0.02 else global_basis.x.normalized()
			_hedef = global_position + y * (en + 0.3)
			hal = "yol"
			_t = 2.5
			return


func _dur() -> void:
	hal = "dur"
	var d: Vector2 = ayar["dur"]
	_t = randf_range(d.x, d.y)


func _yuru(delta: float) -> void:
	var y := Vector3(_hedef.x - global_position.x, 0, _hedef.z - global_position.z)
	var ist := 0.0
	if hal != "dur" and y.length() > 0.12 and not (govde is Ikili and govde.kalkiyor()):
		ist = float(ayar["kac_hiz"]) if hal == "kac" else float(ayar["hiz"]) * (1.5 if hal == "gel" and y.length() > 2.0 else 1.0)
		# Önce döner, sonra yürür: yan yan kaymaz
		var fark := wrapf(atan2(y.x, y.z) - global_rotation.y, -PI, PI)
		rotation.y += clampf(fark, -DONUS * delta, DONUS * delta) * (2.0 if hal == "kac" else 1.0)
		ist *= clampf(1.4 - absf(fark), 0.15, 1.0)
	elif hal in ["git", "kac", "yol"]:
		_dur()
	_v = move_toward(_v, ist, delta * 6.0)
	var gidilen := 0.0
	if _v > 0.02 and hal != "dur":
		var p := global_position
		var yeni: Vector3 = _pes._bir(p, global_basis.z.normalized(), _v * delta, _hedef)
		if yeni == Vector3.INF or _kisi(yeni):
			_v = 0.0
			if hal != "gel":
				_dur()
		else:
			gidilen = Vector2(yeni.x - p.x, yeni.z - p.z).length() / delta
			global_position = Vector3(yeni.x, lerpf(p.y, yeni.y, 1.0 - exp(-14.0 * delta)), yeni.z)
	govde.hiz = gidilen
	if govde is Ikili:
		govde.otursun = bool(ayar["otur"]) and hal == "dur" and _ilgi <= 0.0


## Baş yaklaşana döner; gövde ancak başın yetmediği açıda ağır ağır döner
func _bakis(goz: Vector3, uz: float, delta: float) -> void:
	var bakar: bool = hal in ["dur", "gel"] and uz < float(ayar["yakin"]) * 1.6 and ayar["tepki"] != "yok" and _ilgi >= 0.0
	var a := wrapf(atan2(goz.x - global_position.x, goz.z - global_position.z) - global_rotation.y, -PI, PI)
	if bakar and absf(a) > 1.1 and _ilgi > 0.0:
		rotation.y += signf(a) * DONUS * 0.4 * delta
	if govde.has_method("bakis"):
		if bakar:
			govde.bakis(goz)
		else:
			govde.bak = 0.0
			govde.egil = 0.0
	elif "bas_yaw" in govde:
		govde.bas_yaw = lerpf(govde.bas_yaw, clampf(a, -0.6, 0.6) if bakar else 0.0, clampf(delta * 4.0, 0.0, 1.0))


## Adım bir insanın gövdesine mi (kişiler katman 2'de; oyuncu da)
func _kisi(p: Vector3) -> bool:
	if _kisi_q == null:
		_kisi_q = PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = float(ayar["r"]) + 0.18
		_kisi_q.shape = s
		_kisi_q.collision_mask = 3
	var ileri := global_basis.z.normalized() * float(ayar["r"])
	_kisi_q.transform.origin = p + ileri + Vector3(0, 0.6, 0)
	for c in get_world_3d().direct_space_state.intersect_shape(_kisi_q, 4):
		if c["collider"] is CharacterBody3D or c["collider"] is AnimatableBody3D:
			return true
	return false

extends Node
## KÂSE TUTUŞ: kişi kâseyi, tası, bardağı alttan iki eliyle avuçlar, göğsünün önünde tutar; ic() ile ağzına götürüp içer.
## Kur: const KASE := preload("res://scripts/npc/kase_tutus.gd"); var t = KASE.kur(kisi, kap, {"nereden": elin_yeri}); await t.ic()
## Ayar: AYAR tablosu (kur'un üçüncü değeriyle değişir). Boyu ağdan ölçer. KASE.birak(kisi) kabı kaldırır, KASE.tutan(kisi) parçayı verir.
##
## Kap kişinin çocuğudur ama her karede dünyada yerleşir; eller kaba gider (Rig.reach bebeğin kolunu, Rig.temas modelin
## elini götürür). Kilit koymaz: kişi yürür, oturur, konuşur, bakar; yalnız kolları kabı tutar. Bir eli doluysa (silah,
## kalkan) öbür eliyle alttan tutar.

const ONCELIK := 100              # kişinin kendi pozundan sonra (OarGrip gibi)
const AYAR := {
	"nereden": Vector3.INF,       # kabın geldiği yer (verenin eli); boşsa kap baştan elindedir
	"al": 0.5, "cek": 0.55,       # eller kaba varır / kap göğse gelir (sn)
	"on": 0.27, "asagi": 0.25,    # duruş: omuz ortasından öne ve aşağı (m, kişinin ölçeğiyle)
	"tek_yan": 0.5,               # tek elle tutuşta kap o omza doğru (0 orta, 1 omuz)
	"erim": 0.5,                  # kabı omzundan en çok bu kadar uzaktan alır (m)
	"kaldir": 0.6, "yudum": 1.1, "indir": 0.65,      # içiş (sn)
	"egim": 12.0,                 # içerken kabın yatışı (derece)
	"ic_in": 0.02,                # içerken eller kabın bu kadar aşağısında (m): parmaklar kenarı aşıp gözü örtmesin
	"bas_kalk": -0.1,             # içerken başın açısı (eksi: geriye)
	"dudak": Vector2(0.004, -0.018),      # kenarın dudağa payı: öne, yukarı (m); gözler kabın üstünden görünür
	"ses": "tea_sip", "ses_db": -10.0,
}

var kisi: Node3D
var kap: Node3D
var ayar: Dictionary
var elde := false                 # kap göğse geldi
var _rig: Rig
var _kol := []                    # tutan kollar: 0 arm_l, 1 arm_r
var _bas := [Vector3.ZERO, Vector3.ZERO]      # almaya başlarken ellerin yeri (kişinin yereli)
var _yer0 := Vector3.INF          # kabın alındığı yer (dünya)
var _al := 1.0
var _cek := 1.0
var _ic := 0.0
var _bitti := false
var _orta := Vector3.ZERO         # kabın ortası (kendi yereli, ölçekli)
var _r := 0.08
var _boy := 0.075
var _olcek := Vector3.ONE
var _agiz := []                   # son çizilen karedeki ağız ve yüzün yönü (kişinin yereli)
var _t := 0.0


static func kur(p_kisi: Node3D, p_kap: Node3D, p_ayar := {}):
	birak(p_kisi)
	var n = new()
	n.name = "KaseTutus"
	n.kisi = p_kisi
	n.kap = p_kap
	n.ayar = AYAR.merged(p_ayar, true)
	n.process_priority = ONCELIK
	p_kisi.add_child(n)
	n._baslat()
	return n


static func tutan(p_kisi: Node3D):
	return p_kisi.get_node_or_null("KaseTutus") if is_instance_valid(p_kisi) else null


## Kabı bırakır. sil: false ise kap olduğu yerde kalır ve geri verilir (masaya konan, başkasına geçen kap)
static func birak(p_kisi: Node3D, sil := true) -> Node3D:
	var n = tutan(p_kisi)
	if n == null:
		return null
	n.name = "KaseBitti"
	return n._bitir(sil)


## Kap bir kişiden ötekine geçer: alan uzanır, veren bırakır
static func gecir(veren: Node3D, alan: Node3D, p_ayar := {}):
	var k := birak(veren, false)
	if k == null:
		return null
	return kur(alan, k, {"nereden": k.global_position}.merged(p_ayar, true))


## Kaç yudum içilecekse; bitince (ya da kap bırakılınca) döner
func ic(kez := 1) -> void:
	await alinsin()
	if Handover.instant():
		return
	var k: float = ayar["kaldir"]
	var y: float = ayar["yudum"]
	var i: float = ayar["indir"]
	for _n in kez:
		var t := 0.0
		var ses := false
		while _surer() and t < k + y + i:
			await get_tree().process_frame
			if get_tree().paused or not _surer():
				continue
			t += get_process_delta_time()
			_ic = smoothstep(0.0, 1.0, t / k) if t < k else 1.0 - smoothstep(0.0, 1.0, (t - k - y) / i)
			if t >= k and not ses:
				ses = true
				if str(ayar["ses"]) != "":
					Audio.sfx_at(ayar["ses"], kap, ayar["ses_db"])
		_ic = 0.0


## Kap göğse gelene dek bekler
func alinsin() -> void:
	while _surer() and not elde:
		await get_tree().process_frame


func _surer() -> bool:
	return not _bitti and is_inside_tree() and is_instance_valid(kap) and is_instance_valid(kisi)


func _baslat() -> void:
	_rig = kisi.get("rig")
	if kap.get_parent():
		kap.get_parent().remove_child(kap)
	kisi.add_child(kap)
	kap.top_level = true
	_olcek = kap.scale
	_olc()
	if _rig == null or _rig.arm_l == null or _rig.arm_r == null or _rig.elbow_l == null or _rig.elbow_r == null:
		set_process(false)
		elde = true
		return
	var dolu := [_rig._el_dolu(0), _rig._el_dolu(1)]
	_kol = [0, 1] if dolu[0] == dolu[1] else ([1] if dolu[0] else [0])
	kisi.set_meta("grip_lean", 0.0)      # GDeri: kollar bebeğin pozunu izlesin (hazır duruş klibi değil)
	get_tree().process_frame.connect(_agiz_oku)
	for k: int in [0, 1]:
		var d: Node3D = _dirsek(k)
		_bas[k] = kisi.to_local(d.global_transform * (d.get_meta("hand", Vector3(0, -0.3, 0)) as Vector3))
	var n0: Vector3 = ayar["nereden"]
	if n0 == Vector3.INF or Handover.instant():
		elde = true
		return
	_yer0 = n0
	_al = 0.0
	_cek = 0.0
	kap.global_position = n0


func _bitir(sil: bool) -> Node3D:
	_bitti = true
	set_process(false)
	if get_tree() and get_tree().process_frame.is_connected(_agiz_oku):
		get_tree().process_frame.disconnect(_agiz_oku)
	if is_instance_valid(kisi) and kisi.has_meta("grip_lean"):
		kisi.remove_meta("grip_lean")
	var k := kap
	get_tree().create_timer(0.3).timeout.connect(queue_free)      # süren ic() önce kendi döner
	if not is_instance_valid(k):
		return null
	if sil:
		k.queue_free()
		return null
	var x := k.global_transform
	k.top_level = false
	k.global_transform = x
	return k


func _exit_tree() -> void:
	if get_tree().process_frame.is_connected(_agiz_oku):
		get_tree().process_frame.disconnect(_agiz_oku)


func _dirsek(k: int) -> Node3D:
	return _rig.elbow_l if k == 0 else _rig.elbow_r


## Kabın ortası, yarıçapı ve boyu ağından
func _olc() -> void:
	var ters := kap.global_transform.affine_inverse()
	var kutu := AABB()
	var ilk := true
	for m: MeshInstance3D in kap.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null and m.visible:
			var q: AABB = (ters * m.global_transform) * m.get_aabb()
			kutu = q if ilk else kutu.merge(q)
			ilk = false
	if ilk:
		return
	_orta = kutu.get_center() * _olcek
	_r = clampf(minf(kutu.size.x * _olcek.x, kutu.size.z * _olcek.z) * 0.5, 0.02, 0.16)
	_boy = clampf(kutu.size.y * _olcek.y, 0.03, 0.3)


## Kare başı: önceki karenin çizilmiş ağzı (kare ortasında modelin iskeleti ham canlandırma pozundadır)
func _agiz_oku() -> void:
	if not _surer() or _rig == null or not kisi.is_inside_tree():
		return
	if _rig.has_method("_agiz_yeri") and _rig.head != null:
		var a: Array = _rig._agiz_yeri()
		_agiz = [kisi.to_local(a[0]), (kisi.global_basis.inverse() * (a[1] as Vector3)).normalized()]


func _process(delta: float) -> void:
	if not _surer() or not kisi.is_inside_tree():
		return
	_t += delta
	if not elde:
		_al = move_toward(_al, 1.0, delta / float(ayar["al"]))
		if _al >= 1.0:
			_cek = move_toward(_cek, 1.0, delta / float(ayar["cek"]))
		elde = _cek >= 1.0
	var yon := kisi.global_basis.orthonormalized()
	var olc := kisi.global_basis.get_scale().y
	var omuz := (_rig.arm_l.global_position + _rig.arm_r.global_position) * 0.5
	# Duruş: göğsün önünde, dik, nefesle hafif oynar
	var ileri := yon.z
	var yer := omuz + ileri * (float(ayar["on"]) * olc + _r * 0.4) - Vector3.UP * (float(ayar["asagi"]) * olc + sin(_t * 1.5) * 0.004)
	if _kol.size() == 1:
		var ko: Node3D = _rig.arm_l if _kol[0] == 0 else _rig.arm_r
		yer += (ko.global_position - omuz) * Vector3(1, 0, 1) * float(ayar["tek_yan"])
	var B := yon
	# İçiş: kabın yakın kenarı alt dudağa gelir, kap kişiye doğru yatar
	if _ic > 0.0:
		var ag: Vector3 = kisi.to_global(_agiz[0]) if not _agiz.is_empty() else _rig.head.global_position + yon * Vector3(0, -0.06, 0.13)
		var yuz: Vector3 = kisi.global_basis.orthonormalized() * (_agiz[1] as Vector3) if not _agiz.is_empty() else ileri
		yuz.y = 0.0
		yuz = yuz.normalized() if yuz.length() > 0.05 else ileri
		var e := deg_to_rad(float(ayar["egim"])) * smoothstep(0.75, 1.0, _ic)
		var Bi := Basis(Vector3.UP.cross(yuz).normalized(), Vector3.UP, yuz)
		Bi = Bi * Basis(Vector3.RIGHT, -e)
		var pay: Vector2 = ayar["dudak"]
		var agizda := ag + yuz * pay.x + Vector3.UP * pay.y + Bi.z * _r - Bi.y * (_boy * 0.5)
		yer = yer.lerp(agizda, _ic) + ileri * sin(PI * _ic) * 0.05
		B = Basis(Quaternion(yon).slerp(Quaternion(Bi.orthonormalized()), _ic))
		_rig.head.rotation.x = lerpf(_rig.head.rotation.x, float(ayar["bas_kalk"]), _ic)
	# Alış: kap verenin elinden erim içindeki buluşma yerine, oradan göğse
	if _cek < 1.0:
		var bul := _yer0
		var en := (float(ayar["erim"]) + _r) * olc
		if bul.distance_to(omuz) > en:
			bul = omuz + (bul - omuz).normalized() * en
		yer = _yer0.lerp(bul, smoothstep(0.35, 1.0, _al)).lerp(yer, smoothstep(0.0, 1.0, _cek))
	kap.global_transform = Transform3D(B * Basis.from_scale(_olcek), yer - B * _orta)
	_eller(yer, B, yon)


## Eller kabın iki yanından alta: avuçlar kaba, parmaklar öne. Tek elde avuç tam altta
func _eller(yer: Vector3, B: Basis, yon: Basis) -> void:
	var alt := clampf(1.1 - _boy / (2.0 * _r), 0.2, 0.75) if _kol.size() == 2 else 0.94
	for k: int in _kol:
		var ko: Node3D = _rig.arm_l if k == 0 else _rig.arm_r
		var sx := signf((ko.global_position - kisi.global_position).dot(yon.x))
		# elden kaba yön: yandan içe ve yukarı
		var N := (B * Vector3(-sx * sqrt(1.0 - alt * alt), alt, 0.0)).normalized()
		var avuc := yer - N * _r * 0.92 - Vector3.UP * float(ayar["ic_in"]) * _ic
		var hedef := (kisi.to_global(_bas[k]) as Vector3).lerp(avuc, smoothstep(0.0, 1.0, _al))
		Rig.reach(ko, _dirsek(k), hedef, yon * Vector3(sx * 0.55, -0.8, -0.35))
		if _al > 0.25:
			_rig.temas[k] = [null, hedef + N * _r * 0.92, Vector3.ZERO, _r * 0.92, N, Engine.get_process_frames(), false]

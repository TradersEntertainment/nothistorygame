extends Node
## BİLEKTEN ÇEK: oyuncu aşağıdaki kişiyi (suda, çukurda, kenardan sarkmış) bileğinden tutup yukarı çeker; kişi kenara tırmanır, ayağını yere basar.
## Kur: var c = preload("res://scripts/npc/bilekten_cek.gd").kur(oyuncu, kisi, Transform3D(yon, kenarin_ustu), {…}); her karede c.sur(dt, tutuyor, oran, itme); en sonda await c.cikar(tutuyor)
##   yon: +z kenardan karaya, +x kenar boyunca. oran: ne kadar çekildi (0–1). itme: kişiyi aşağı bastıran şey (0–1; yaklaşan tekne, dalga)
## Ayarlar: AYAR tablosu (yerler kenarın yerelinde, metre).

const ONCELIK := 100                      # kişinin ve oyuncunun kendi pozundan sonra
const AYAR := {
	"bekle": Vector3(0.0, -1.0, -1.15),   # elini uzatmış beklerken kişinin omuz ortası
	"tut": Vector3(0.0, -0.55, -0.45),    # bileğinden tutulunca
	"son": Vector3(0.0, -0.2, -0.42),     # çekiş bitince
	"cikis": Vector3(1.1, 0.0, 0.55),     # çıkınca bastığı yer
	"goz": Vector3(0.9, 0.3, 0.62),       # oyuncunun göz boyu: beklerken, tutunca, çekiş bitince
	"oyuncu_z": Vector3(0.28, 0.12, 1.15),      # oyuncunun kenardan uzaklığı: beklerken, tutunca, kişi çıkınca
	"oyuncu_x": -0.12,
	"yaklas": 0.55, "birak": 0.7,         # tutunca kişi ele gelir / bırakınca geri kayar (sn)
	"dalga": 0.06,                        # beklerken inip kalkma
	"itme": Vector3(0.0, -0.8, 0.3),      # bastırılınca kayması
	"cikis_suresi": 2.8,
	"bekle_is": "swim", "cikis_is": "crouch",
	"el": Vector3(0.02, -0.13, -0.5),     # bileklerin birleştiği yer (kameranın yereli)
	"bakis": 3.0,                         # çekerken kişinin yüzü bakışın bu kadar üstünde kalır (derece); büyürse yüz üstteki çubuğun altına girer
	"pay": 0.07,                          # kenetli eller kenar taşının bu kadar üstünden görünür (m)
}
const ERIM := 0.6             # kişinin kolu
const OYUNCU_ERIM := 0.62     # oyuncunun kolu (kameradan)
const BILEK := 0.085          # bilekten avuca

var kisi: Person
var oyuncu: Player
var kenar: Transform3D
var ayar: Dictionary
var tuttu := false            # bilekler kenetli
var _rig: Rig
var _yakin := 0.0
var _oran := 0.0
var _itme := 0.0
var _iste := false
var _cik := -1.0              # çıkışta geçen süre (−1: daha çekiliyor)
var _cik_yer := Vector3.ZERO
var _omuz_ofs := Vector3(0, 1.38, 0.08)
var _t := 0.0
var _gz := 0.0


static func kur(p_oyuncu: Player, p_kisi: Person, p_kenar: Transform3D, p_ayar := {}):
	var n = new()
	n.name = "BilektenCek"
	n.oyuncu = p_oyuncu
	n.kisi = p_kisi
	n.kenar = p_kenar
	n.ayar = AYAR.merged(p_ayar, true)
	n.process_priority = ONCELIK
	n._rig = p_kisi.rig
	n._gz = p_oyuncu.eye_height
	p_kisi.global_rotation = p_kenar.basis.get_euler()      # yüzü karaya, oyuncuya
	p_kisi.set_meta("grip_lean", 0.0)      # kollar bebeğin pozunu izlesin
	p_kisi.add_child(n)
	return n


## Her karede: tutuyor mu, ne kadar çekildi, ne kadar bastırılıyor
func sur(dt: float, tut: bool, oran: float, itme := 0.0) -> void:
	if _t == 0.0:
		_gz = oyuncu.eye_height
	_t += dt
	_iste = tut
	_oran = oran
	_itme = itme
	_yakin = move_toward(_yakin, 1.0 if tut else 0.0, dt / float(ayar["yaklas"] if tut else ayar["birak"]))
	if not tut:
		tuttu = false
	var w := smoothstep(0.0, 1.0, _yakin)
	var gz: Vector3 = ayar["goz"]
	var oz: Vector3 = ayar["oyuncu_z"]
	_goz(lerpf(gz.x, lerpf(gz.y, gz.z, oran), w), lerpf(oz.x, oz.y, w), dt)
	var s := (ayar["bekle"] as Vector3).lerp((ayar["tut"] as Vector3).lerp(ayar["son"], oran), w)
	s.y += sin(_t * 3.0) * float(ayar["dalga"]) * (1.0 - w * 0.7)
	s += (ayar["itme"] as Vector3) * itme
	_omuz_koy(kenar * s, dt)
	_bak(dt)


## Kişi kenara çıkar: önce yükselir, göğsünü taşa atar, sonra ayağını basar. tut: oyuncu bileğini bırakmadan geri asılır
func cikar(tut := true) -> void:
	var sure: float = ayar["cikis_suresi"]
	var s0 := kenar.affine_inverse() * (kisi.global_position + _omuz_ofs)
	var g0 := oyuncu.eye_height
	var z0 := (kenar.affine_inverse() * oyuncu.global_position).z
	_iste = tut
	_cik = 0.0
	while _cik < sure and is_inside_tree() and is_instance_valid(oyuncu):
		await get_tree().process_frame
		if get_tree().paused or not is_inside_tree():
			continue
		var dt := get_process_delta_time()
		_cik += dt
		_yakin = move_toward(_yakin, 1.0 if tut else 0.0, dt / float(ayar["yaklas"]))
		var u := _cik / sure
		# Çek: omuzları kenarın üstüne çıkar, gövdesi karaya eğilir
		var a := smoothstep(0.08, 0.5, u)
		var omuz := s0.lerp(Vector3(s0.x + 0.05, 0.5, -0.3), a)
		kisi.rotation.x = 0.34 * smoothstep(0.1, 0.45, u) * (1.0 - smoothstep(0.62, 0.9, u))
		if u < 0.52:
			_omuz_koy(kenar * omuz, dt)
			_cik_yer = kenar.affine_inverse() * kisi.global_position
		else:
			# Ayağını kenara atar: önce yükselir, sonra karaya adım atıp durunca çöker
			if kisi.activity != str(ayar["cikis_is"]):
				kisi.set_activity(ayar["cikis_is"])
				kisi.remove_meta("grip_lean")      # yürüyüşü ve çömelmesi kendi klibinden; eller yine temasta
			var son: Vector3 = ayar["cikis"]
			var y := smoothstep(0.52, 0.86, u)
			var z := smoothstep(0.62, 0.97, u)
			kisi.global_position = kenar * Vector3(lerpf(_cik_yer.x, son.x, z), lerpf(_cik_yer.y, son.y, y), lerpf(_cik_yer.z, son.z, z))
		if u > 0.62:      # ayağı taşa bastı
			_iste = false
			tuttu = false
		_goz(lerpf(g0, float((ayar["goz"] as Vector3).x), smoothstep(0.1, 0.7, u)), lerpf(z0, float((ayar["oyuncu_z"] as Vector3).z), smoothstep(0.3, 0.9, u)), dt)
		_bak(dt)
	if is_instance_valid(kisi):
		kisi.rotation.x = 0.0
		kisi.global_position = kenar * (ayar["cikis"] as Vector3)
	birak()


func birak() -> void:
	tuttu = false
	if is_instance_valid(oyuncu):
		oyuncu.free_hold = Vector3.INF
	if is_instance_valid(kisi):
		kisi.remove_meta("grip_lean")
	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(oyuncu) and tuttu:
		oyuncu.free_hold = Vector3.INF


func _omuz_koy(p: Vector3, dt: float) -> void:
	kisi.global_position = kisi.global_position.lerp(p - _omuz_ofs, clampf(dt * 9.0, 0.0, 1.0))


func _goz(boy: float, z: float, dt: float) -> void:
	_gz = lerpf(_gz, boy, clampf(dt * 8.0, 0.0, 1.0))
	oyuncu.eye_height = _gz
	var y := oyuncu.global_position.y
	var hedef := kenar * Vector3(float(ayar["oyuncu_x"]), 0, z)
	hedef.y = y
	oyuncu.global_position = oyuncu.global_position.lerp(hedef, clampf(dt * 8.0, 0.0, 1.0))


## Yüzü ekranın üst yarısında, kenetlenen bilekler altında
func _bak(dt: float) -> void:
	var c := oyuncu.camera
	var to := kisi.global_position + _omuz_ofs + Vector3(0, 0.12, 0) - c.global_position
	var k := clampf(dt * (5.0 if _cik < 0.0 else 9.0), 0.0, 1.0)      # kişi ayağa kalkarken yüzü kareden çıkmasın
	var egim := atan2(to.y, maxf(0.05, Vector2(to.x, to.z).length())) - deg_to_rad(float(ayar["bakis"])) * (smoothstep(0.0, 1.0, _yakin) if _cik < 0.0 else 0.0)
	oyuncu.rotation.y = lerp_angle(oyuncu.rotation.y, atan2(-to.x, -to.z), k)
	c.rotation.x = lerpf(c.rotation.x, clampf(egim, -1.32, 0.6), k)


func _process(_dt: float) -> void:
	if _rig == null or _rig.arm_r == null or not is_instance_valid(oyuncu):
		return
	var sol := _rig.arm_l.global_position
	var sag := _rig.arm_r.global_position
	_omuz_ofs = _omuz_ofs.lerp((sol + sag) * 0.5 - kisi.global_position, 0.3)
	var c := oyuncu.camera
	if _iste and _yakin > 0.55:
		tuttu = true
		_kenetlen(sag, c)
	else:
		if oyuncu.free_hold != Vector3.INF:
			oyuncu.free_hold = Vector3.INF
		if _cik < 0.0:      # elini yukarı, oyuncuya uzatır
			var yon := (c.global_position - sag).normalized()
			var salla := kisi.global_basis.x * sin(_t * 4.0) * 0.07
			Rig.reach(_rig.arm_r, _rig.elbow_r, sag + yon * ERIM * 0.95 + salla, Vector3.DOWN)
		else:
			_dayan(1, sag)
	if tuttu or _cik >= 0.0:
		_dayan(0, sol)
	if _rig.head and _cik < 1.4:
		_rig.head.rotation.x = -0.5      # yukarı, çekene bakar


## Kenetli eller kenarın taşının ardında kalmaz: gözden o yere giden çizgi taşın üstünden geçene dek yükselir
func _gorunur(m: Vector3, goz: Vector3) -> Vector3:
	var ters := kenar.affine_inverse()
	var e := ters * m
	var g := ters * goz
	var pay: float = ayar["pay"]
	if e.z >= 0.0:
		e.y = maxf(e.y, pay)
	elif g.z > 0.0:
		var u := g.z / (g.z - e.z)      # çizginin kenarı geçtiği yer
		e.y = maxf(e.y, (pay - g.y * (1.0 - u)) / u)
	return kenar * e


## Bilek bileğe: oyuncunun yumruğu kişinin bileğinde, kişinin avucu oyuncunun bileğinde
func _kenetlen(omuz: Vector3, c: Camera3D) -> void:
	var m := c.global_transform * (ayar["el"] as Vector3)
	var d := omuz.distance_to(m)
	if d > ERIM - BILEK:      # kol yetmiyor: oyuncu uzanır, kalanı kişiyi yukarı çeker
		var yeni := m.move_toward(omuz, d - (ERIM - BILEK))
		var yerel := yeni - c.global_position
		if yerel.length() > OYUNCU_ERIM:
			yeni = c.global_position + yerel.normalized() * OYUNCU_ERIM
		m = yeni
	m = _gorunur(m, c.global_position)
	var kalan := omuz.distance_to(m) - (ERIM - BILEK)
	if kalan > 0.0:
		var it := (m - omuz).normalized() * minf(kalan, 0.3)
		kisi.global_position += it
		omuz += it
	var y := c.to_local(m)
	oyuncu.sol_tut(y)
	var w := (m - omuz).normalized()
	var avuc := m + w * BILEK
	var kol := w
	var fh: Node3D = oyuncu.free_hand
	if fh and fh.is_visible_in_tree():
		var kolluk := fh.global_transform * Vector3(0, 0, 0.02)      # oyuncunun bileği, çizildiği yerde
		if kolluk.distance_to(avuc) < 0.2:
			avuc = kolluk
		kol = fh.global_basis.z.normalized()
	Rig.reach(_rig.arm_r, _rig.elbow_r, avuc, Vector3.DOWN)
	_rig.temas[1] = [null, avuc, kol, 0.034, c.global_basis.y, Engine.get_process_frames(), false]


## Boştaki eli kenarın taşına dayanır: yetişiyorsa üstüne, yetişmiyorsa duvarın yüzüne
func _dayan(k: int, omuz: Vector3) -> void:
	var o := kenar.affine_inverse() * omuz
	var ust := Vector3(o.x + 0.06 * signf(o.x - (kenar.affine_inverse() * kisi.global_position).x), 0.02, maxf(0.1, o.z + 0.12))
	var n := -kenar.basis.y
	if o.distance_to(ust) > ERIM:
		var yatay := Vector2(ust.x - o.x, -0.02 - o.z).length()
		if yatay > ERIM:
			return
		ust = Vector3(ust.x, minf(-0.04, o.y + sqrt(ERIM * ERIM - yatay * yatay)), -0.02)
		n = kenar.basis.z
	var p := kenar * ust
	Rig.reach(_rig.arm_l if k == 0 else _rig.arm_r, _rig.elbow_l if k == 0 else _rig.elbow_r, p, Vector3.DOWN * 0.3 - kenar.basis.z)
	_rig.temas[k] = [null, p, Vector3.ZERO, 0.004, n, Engine.get_process_frames(), absf(n.dot(kenar.basis.y)) < 0.5]

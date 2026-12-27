class_name LimbAnim
extends Node
## Pişirilmiş iskelet animasyonlarını (assets/anim/ual.json, tools/anim_bake.py) oyunun kendi eklemlerine uygular.
## Kaynak Quaternius Universal Animation Library 1–2 (CC0). Kemik açısı yerine uzuv YÖNLERİ saklanır: üst kol, ön kol,
## uyluk, baldır, gövde, baş. Her karede kolun/bacağın omuz ekseni o yöne çevrilir, dirsek/diz o açıyla bükülür.
## Kullanım: var a := LimbAnim.new(); person.add_child(a); a.bind(person.rig); a.play("Sword_Idle")
## Rig.lock > 0 iken çalışır (Rig'in kendi boşta/yürüme hareketi devre dışı).

const PATH := "res://assets/anim/ual.json"
static var _data: Dictionary = {}

var rig: Rig
var clip := ""
var t := 0.0              # saniye
var speed := 1.0
var loop := true
var hold_end := false     # döngüsüzken son karede kal
var fade := 0.12          # geçiş (sn)
var body_amount := 0.7    # gövde eğiminin ne kadarı uygulansın
## Kılıç hamlesinde gövde payı: kitaplığın Sword_Regular klipleri 57° öne yatıyor, uzaktan yerde yatan biri gibi okunuyordu
const HAMLE_EGIM := 0.75
var _egim := 1.0
var _cur: Dictionary = {} # son uygulanan yönler (geçiş için)
var _k := 1.0
var _body_y0 := 0.0
var _playing := true
## Ek gövde eğimi (rad, karakterin X ekseni çevresinde; eksi geriye): tekmeyle sendeleme, darbeyle iki büklüm olma
var lean := 0.0
## Zemin: 0 dokunma · 1 hiçbir uzuv karakterin y=0 düzleminin altına inmez (gömülmez) · 2 en alçak uzuv tam zemine
## oturur (yerde yatan: ne gömülür ne havada kalır)
var ground_mode := 0
## Döngüsüz klip son karesine varınca: true (bir kez) — ölüm pozu donar, işlem kapanır
signal finished_clip
var _done_sent := false
var _dt := 0.0


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			_data = JSON.parse_string(f.get_as_text())
			_synth_kick(_data)
	return _data


## Kütüphanede tekme klibi yok (NPC tekmelerken bacağı hiç kıpırdamıyordu): "Kick_Front" Sword_Idle duruşundan
## anahtar pozlarla kurulur. Sağ (arka) bacakla itme tekmesi: diz göğse toplanır (beklenti), bacak öne açılır, ayak
## tabanı karın hizasında bir an kalır (darbe), toplanıp geri iner. Gövde geriye yaslanır, sol (destek) bacak altına
## girer, kalkan kolu dengede öne. Yönler karakterin yerel uzayında (+z ön, +y yukarı).
const KICK_HIT := 0.2
static func _synth_kick(d: Dictionary) -> void:
	var anims: Dictionary = d.get("anims", {})
	if anims.has("Kick_Front") or not anims.has("Sword_Idle"):
		return
	var base: Array = (anims["Sword_Idle"]["frames"] as Array)[0]
	var chamber := {4: Vector3(0.18, 0.35, 0.92), 5: Vector3(0.05, -0.9, 0.42), 6: Vector3(0.02, -0.97, 0.22),
		7: Vector3(-0.05, -0.98, -0.12), 8: Vector3(0.08, 0.99, -0.1), 2: Vector3(-0.55, -0.6, 0.58)}
	var extend := {4: Vector3(0.12, 0.3, 0.95), 5: Vector3(0.08, 0.22, 0.97), 6: Vector3(0.02, -0.98, 0.18),
		7: Vector3(-0.05, -0.99, -0.1), 8: Vector3(0.06, 0.96, -0.25), 9: Vector3(0.1, 0.96, 0.26), 2: Vector3(-0.5, -0.45, 0.74)}
	var keys := [[0.0, {}], [0.13, chamber], [KICK_HIT, extend], [0.32, extend], [0.42, chamber], [0.62, {}]]
	var fps := float(d.get("fps", 30.0))
	var n := int(ceil(0.62 * fps)) + 1
	var frames: Array = []
	for i in n:
		var t := i / fps
		var k := 0
		while k < keys.size() - 2 and t > float(keys[k + 1][0]):
			k += 1
		var t0: float = keys[k][0]
		var t1: float = keys[k + 1][0]
		var u := smoothstep(0.0, 1.0, clampf((t - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0))
		var row: Array = base.duplicate()
		for idx in 10:
			var b := Vector3(base[idx * 3], base[idx * 3 + 1], base[idx * 3 + 2])
			var a: Vector3 = (keys[k][1] as Dictionary).get(idx, b)
			var c: Vector3 = (keys[k + 1][1] as Dictionary).get(idx, b)
			var v := a.normalized().lerp(c.normalized(), u).normalized()
			row[idx * 3] = v.x
			row[idx * 3 + 1] = v.y
			row[idx * 3 + 2] = v.z
		# Destek bacağı bükülünce kalça biraz iner
		var w := u if k == 0 else (1.0 - u if k == keys.size() - 2 else 1.0)
		row[row.size() - 1] = float(base[base.size() - 1]) - 0.03 * w
		frames.append(row)
	anims["Kick_Front"] = {"frames": frames, "hit": int(round(KICK_HIT * fps))}


static func has_clip(name: String) -> bool:
	return (data().get("anims", {}) as Dictionary).has(name)


static func length(name: String) -> float:
	var a: Dictionary = data().get("anims", {}).get(name, {})
	return maxf(0.0, (a.get("frames", []) as Array).size() - 1) / float(data().get("fps", 30.0))


## Vuruş anı (el en hızlı): saldırı animasyonlarında darbe karesi (sn).
static func hit_time(name: String) -> float:
	var a: Dictionary = data().get("anims", {}).get(name, {})
	return float(a.get("hit", 0)) / float(data().get("fps", 30.0))


func bind(r: Rig) -> void:
	rig = r
	if rig and rig.body:
		_body_y0 = rig.body.position.y


## Klip, eklemlerin o anki duruşundan karışarak başlar (dövüşe kalkan asker oturduğu pozdan kalkar)
func simdiden() -> void:
	if rig == null or rig.body == null:
		return
	_body_y0 = 0.0
	var b := rig.body.basis.orthonormalized()
	_cur["sp"] = b * Vector3.UP
	if rig.head:
		_cur["hd"] = b * (rig.head.basis.orthonormalized() * Vector3.UP)
	for a: Array in [["ua_r", "la_r", rig.arm_r, rig.elbow_r], ["ua_l", "la_l", rig.arm_l, rig.elbow_l],
			["th_r", "ca_r", rig.leg_r, rig.knee_r], ["th_l", "ca_l", rig.leg_l, rig.knee_l]]:
		if a[2] == null:
			continue
		var ust := b * (a[2] as Node3D).basis.orthonormalized()
		_cur[a[0]] = ust * Vector3.DOWN
		_cur[a[1]] = (ust * (a[3] as Node3D).basis.orthonormalized() if a[3] != null else ust) * Vector3.DOWN


func play(name: String, p_speed := 1.0, p_loop := true, from := 0.0) -> void:
	if name == clip and loop == p_loop and absf(speed - p_speed) < 0.001:
		return
	clip = name
	speed = p_speed
	loop = p_loop
	t = from
	_k = 0.0
	_playing = true
	_done_sent = false


## Zamanı dışarıdan sür (saldırının darbe anını oyun mantığına denk getirmek için).
func scrub(name: String, time: float) -> void:
	if name != clip:
		clip = name
		_k = 0.0
	t = time
	loop = false          # son karede durur (döngülü klipten kalan "loop" klibi başa sarıyordu)
	_playing = false


## Döngüsüz klip son karesine vardı mı
func done() -> bool:
	return clip != "" and not loop and _playing and t >= length(clip)


func stop_driving() -> void:
	clip = ""


func _process(delta: float) -> void:
	if rig == null or clip == "":
		return
	var d := data()
	var a: Dictionary = d.get("anims", {}).get(clip, {})
	var frames: Array = a.get("frames", [])
	if frames.is_empty():
		return
	var fps := float(d.get("fps", 30.0))
	if _playing:
		t += delta * speed
	var len := (frames.size() - 1) / fps
	var ft := t
	if loop and len > 0.0:
		ft = fmod(t, len)
	else:
		ft = clampf(t, 0.0, len)
		if _playing and t >= len and _k >= 1.0 and not _done_sent:
			_done_sent = true
			finished_clip.emit.call_deferred()
	var fi := ft * fps
	var i0 := clampi(int(fi), 0, frames.size() - 1)
	var i1 := clampi(i0 + 1, 0, frames.size() - 1)
	var f := fi - float(i0)
	var r0: Array = frames[i0]
	var r1: Array = frames[i1]
	_k = minf(1.0, _k + delta / maxf(fade, 0.001))
	if rig.ayak:
		rig.ayak.geri_al()
	_dt = delta
	_apply(r0, r1, f)


func _dir(r0: Array, r1: Array, idx: int, f: float) -> Vector3:
	var a := Vector3(r0[idx * 3], r0[idx * 3 + 1], r0[idx * 3 + 2])
	var b := Vector3(r1[idx * 3], r1[idx * 3 + 1], r1[idx * 3 + 2])
	return a.lerp(b, f).normalized()


func _blend(key: String, v: Vector3) -> Vector3:
	var prev: Vector3 = _cur.get(key, v)
	var out := prev.lerp(v, _k).normalized() if _k < 1.0 else v
	_cur[key] = out
	return out


func _apply(r0: Array, r1: Array, f: float) -> void:
	var body := rig.body
	# Gövde: omurga yönü (UP'tan en kısa yay), kısmen
	var sp := _blend("sp", _dir(r0, r1, 8, f))
	if body:
		_egim = lerpf(_egim, HAMLE_EGIM if clip.begins_with("Sword_Regular") else 1.0, clampf(_dt * 10.0, 0.0, 1.0))
		var tilt := Quaternion(Vector3.UP, Vector3.UP.lerp(sp, body_amount * _egim).normalized())
		if absf(lean) > 0.001:
			tilt = Quaternion(Vector3.RIGHT, lean) * tilt
		if SIPER_DOLU:                       # siperde ağırlık kalkanın arkasında; koşarken gövde hamleye yatar
			_on = lerpf(_on, 0.13 if kilic != null and clip == "Shield_OneShot" else (0.09 if kilic != null and clip == "Idle_Shield_Loop" else (0.17 if kilic != null and (clip.begins_with("Jog") or clip.begins_with("Sprint")) else 0.0)), 1.0 - exp(-9.0 * maxf(_dt, 0.0)))
			if _on > 0.001:
				tilt = Quaternion(Vector3.RIGHT, _on) * tilt
		if _send > 0.01 and rig.arm_r:      # sersemlerken gövde kalkan yanına burulur ve yana yatar
			tilt = Quaternion(Vector3.BACK, 0.13 * _send * signf(rig.arm_r.position.x)) * Quaternion(Vector3.UP, 0.22 * _send * signf(rig.arm_r.position.x)) * tilt
		if OMUZ_DON and rig.arm_r:
			_don = lerpf(_don, _omuz_don(_dir(r0, r1, 0, f)), 1.0 - exp(-14.0 * maxf(_dt, 0.0)))
			if absf(_don) > 0.001:
				tilt = tilt * Quaternion(Vector3.UP, _don)
		body.basis = Basis(tilt)
		# Gövde KALÇADAN döner (eskiden ayak tabanından dönüyordu: geriye düşen asker 0,8 m aşağı da indirilince
		# belinden aşağısı yerin dibine giriyordu). Kalça yüksekliği: klibin kalça oranı × bacak boyu.
		var pel: float = lerpf(float(r0[r0.size() - 1]), float(r1[r1.size() - 1]), f)
		var hip := rig.leg_r.position.y if rig.leg_r else 0.66
		pel *= 1.0 - 0.075 * _send
		var want := Vector3(0, _body_y0 + hip * pel, 0) - body.basis * Vector3(0, hip, 0)
		body.position = Vector3(want.x, lerpf(body.position.y, want.y, 0.5), want.z)
	var binv := body.basis.inverse() if body else Basis.IDENTITY
	var ua := _dir(r0, r1, 0, f)
	var la := _dir(r0, r1, 1, f)
	if HAZIR_KOL and kilic != null and clip in ["Idle_Shield_Loop", "Shield_OneShot"] and rig.arm_r:
		var yan := signf(rig.arm_r.position.x)
		var sp1 := 1.0 if SIPER_DOLU and clip == "Shield_OneShot" else 0.0
		ua = ua.lerp(Vector3(yan * 0.30, -0.90, -0.30).lerp(Vector3(yan * 0.40, -0.84, -0.10), sp1), 0.8).normalized()
		la = la.lerp(Vector3(yan * 0.12, 0.10, 0.98).lerp(Vector3(yan * 0.05, 0.56, 0.83), sp1), 0.8).normalized()
	var ual := _dir(r0, r1, 2, f)
	var lal := _dir(r0, r1, 3, f)
	var thr := _dir(r0, r1, 4, f)
	var car := _dir(r0, r1, 5, f)
	var thl := _dir(r0, r1, 6, f)
	var cal := _dir(r0, r1, 7, f)
	_send = lerpf(_send, sendele, 1.0 - exp(-(16.0 if sendele > _send else 5.0) * maxf(_dt, 0.0)))
	if _send > 0.01 and rig.arm_r and rig.leg_r:
		var ys := signf(rig.arm_r.position.x)
		var w := _send * 0.85
		ua = ua.lerp(Vector3(ys * 0.62, -0.72, -0.30), w).normalized()
		la = la.lerp(Vector3(ys * 0.50, -0.42, 0.75), w).normalized()
		ual = ual.lerp(Vector3(-ys * 0.52, -0.68, 0.50), w).normalized()
		lal = lal.lerp(Vector3(-ys * 0.30, 0.30, 0.90), w).normalized()
		var yb := signf(rig.leg_r.position.x)
		thr = thr.lerp(Vector3(yb * 0.16, -0.84, 0.52), w).normalized()      # öndeki bacak bükülür
		car = car.lerp(Vector3(yb * 0.06, -0.98, -0.18), w).normalized()
		thl = thl.lerp(Vector3(-yb * 0.20, -0.93, -0.30), w).normalized()    # arkadaki geriye basar
		cal = cal.lerp(Vector3(-yb * 0.10, -0.78, -0.62), w).normalized()
	_limb(rig.arm_r, rig.elbow_r, binv * _blend("ua_r", ua), binv * _blend("la_r", la), false)
	_limb(rig.arm_l, rig.elbow_l, binv * _blend("ua_l", ual), binv * _blend("la_l", lal), false)
	_limb(rig.leg_r, rig.knee_r, binv * _blend("th_r", thr), binv * _blend("ca_r", car), true)
	_limb(rig.leg_l, rig.knee_l, binv * _blend("th_l", thl), binv * _blend("ca_l", cal), true)
	if rig.head:
		var hd := binv * _blend("hd", _dir(r0, r1, 9, f))
		var pitch := clampf(-atan2(hd.z, hd.y) * 0.6, -0.6, 0.6)
		rig.head.rotation.x = lerpf(rig.head.rotation.x, pitch + 0.42 * _send, 0.5)
		if OMUZ_DON and (_don_bas or absf(_don) > 0.001):      # gövde dönse de yüz rakipte kalır
			_don_bas = absf(_don) > 0.001
			rig.head.rotation.y = -_don * 0.85
	if ground_mode > 0 and body:
		_clamp_to_ground()
	elif body and Rig.Ayak.etkin and rig.owner != null and rig.owner.is_inside_tree():
		# Ayakta oynatılan klip (düello duruşu, yürüyüş): ayaklar bu duruşta kendi zeminine basar (Rig.ayak, izdüşüm)
		if rig.ayak == null:
			rig.ayak = Rig.Ayak.new(rig)
		rig.ayak.uygula(_dt, false, true)
	_kilic_ac()
	rig.extremities()


## SAVURUŞTA GÖVDE KOLLA DÖNER (bitiricide Tolga: "omuz balon, boyun kayboluyor"). KÖK: klipte yalnız uzuv yönleri var, omurganın
## burulması yok; kol göğsün önüne geçince omuz tek başına öne yumruluyordu. Kılıçlı omuz kolun gittiği yana gider (geride açılır,
## önde kapanır), yüz rakipte kalır; uzuv yönleri klipteki gibi, vuruş anı ve erimi süreyle ölçülür: denge aynı. GDERI_OMUZDON0=1: eskisi
static var OMUZ_DON := not OS.has_environment("GDERI_OMUZDON0")
var _don := 0.0
var _don_bas := false


func _omuz_don(u: Vector3) -> float:
	if not clip.begins_with("Sword_") or clip == "Sword_Idle":
		return 0.0
	var ys := signf(rig.arm_r.position.x)
	var yatay := Vector2(u.x * ys, u.z)
	return -ys * clampf((atan2(yatay.y, yatay.x) - 0.7) * 0.5, -0.45, 0.62) * smoothstep(0.15, 0.7, yatay.length())


## KILIÇ KENDİ GÖVDESİNDEN GEÇMESİN (41o Hızır; iki kör göz: "namlu kol altından geriye dönüyor"). KÖK: klipte bilek yok, yalnız
## on uzuv yönü var; kılıç ön kola dik ve sabit (dirseğin büküldüğü yana bakar). Savuruşta kol göğsün önüne geçince o yan geridir:
## namlu göğüsten ve kalkan kolunun altından arkaya çıkar. El gövdenin önündeyken namlunun ileri payı en az EN_ILERI olur; bağ
## yalnız gereken açı kadar döner, zamanla yumuşar (el modelde kılıcı izler). Vuruş anı ve erimi süreyle ölçülür: denge aynı.
## GDERI_KILICAC0=1: eskisi
## SİPERDE KILIÇ KOLU (iki kör göz: "kılıç kolu boşta, aşağı dışa sarkıyor"): kalkanla bekleme klibinde sağ kol düz sarkıyordu.
## Dirsek bükülür, kılıç bel hizasında ucu ileri-yukarı hazır bekler (klibin nefesi %20 kalır). GDERI_HAZIRKOL0=1: eskisi
static var HAZIR_KOL := not OS.has_environment("GDERI_HAZIRKOL0")
## Siperde kılıç eli kaburga hizasına kalkar, gövde kalkanın arkasında öne verir; koşarken öne yatar. GDERI_SIPERDOLU0=1: eskisi
static var SIPER_DOLU := not OS.has_environment("GDERI_SIPERDOLU0")
var _on := 0.0
static var YANINDA := not OS.has_environment("GDERI_KILICYAN0")
static var KILIC_ACIK := not OS.has_environment("GDERI_KILICAC0")
const EN_ILERI := {"Sword_Regular": 0.38, "Sword_Block": 0.12, "Shield": 0.55, "Idle_Shield": 0.55, "Jog": 0.6, "Sprint": 0.6, "Walk": 0.5}
const KILIC_HIZ := 22.0
var kilic: Node3D                  # kılıcın ön koldaki bağı (Duelist kurar)
var _kilic_b := Vector3.ZERO       # yumuşatılmış namlu yönü (kişi uzayı)
var _kilic_b0 := Basis()


func _kilic_ac() -> void:
	if not KILIC_ACIK or kilic == null or not is_instance_valid(kilic) or rig.elbow_r == null or kilic.get_parent() != rig.elbow_r:
		return
	var o := rig.owner
	if o == null or not o.is_inside_tree():
		return
	if _kilic_b == Vector3.ZERO:
		_kilic_b0 = kilic.basis
	var inv := o.global_transform.affine_inverse()
	var x := inv * rig.elbow_r.global_transform
	var eb := x.basis.orthonormalized()
	var yer := x * kilic.position
	var g := inv * (rig.body.global_transform * Vector3(0, 1.15, 0)) if rig.body else Vector3(0, 1.15, 0)
	var b := (eb * (_kilic_b0 * Vector3.UP)).normalized()      # klibin verdiği namlu yönü
	var ist := b
	for k: String in EN_ILERI:
		if clip.begins_with(k):
			var yan := signf((inv * rig.arm_r.global_position).x - g.x) if rig.arm_r else 1.0
			var m := lerpf(-1.0, float(EN_ILERI[k]), smoothstep(-0.05, 0.22, yer.z - g.z))
			if b.z < m:
				var d := Vector2(b.x, b.y) + Vector2(yan * 0.3, 0.45) * clampf((m - b.z) * 0.8, 0.0, 1.0)
				d = d.normalized() if d.length() > 0.05 else Vector2(yan * 0.55, 0.83)
				ist = Vector3(d.x, d.y, 0.0) * sqrt(maxf(1.0 - m * m, 0.0)) + Vector3(0, 0, m)
			# Yürürken ve koşarken uç kendi yanında kalır (karşıya geçip kalkanın yüzüne biniyordu)
			if YANINDA and (k in ["Jog", "Sprint", "Walk"] or _send > 0.2 or (SIPER_DOLU and k == "Shield")) and ist.x * yan < 0.16:
				var yz := Vector2(ist.y, ist.z).normalized() * sqrt(1.0 - 0.16 * 0.16)
				ist = Vector3(yan * 0.16, yz.x, yz.y)
			if YANINDA and k in ["Shield", "Idle_Shield"] and ist.x * yan < 0.30:      # namlu omza ve yüze yaslanmaz
				var yo := Vector2(ist.y, ist.z).normalized() * sqrt(1.0 - 0.30 * 0.30)
				ist = Vector3(yan * 0.30, yo.x, yo.y)
			if YANINDA and k == "Walk":      # yürürken uç önde ve alçakta (dümdüz ileri uzatmıyor)
				ist = Vector3(yan * 0.20, -0.52, 0.83).normalized()
			elif YANINDA and k in ["Jog", "Sprint"]:
				ist = ist.lerp(Vector3(yan * 0.24, -0.20, 0.95), 0.7).normalized()
			break
	if _send > 0.01 and rig.arm_r:      # darbede bilek boşalır: namlu dışa ve öne düşer (dimdik kalmıyordu)
		ist = ist.lerp(Vector3(signf((inv * rig.arm_r.global_position).x - g.x) * 0.72, 0.02, 0.69), 0.9 * _send).normalized()
	var kay := ist - b                                         # klibe eklenen sapma yumuşar, klibin kendi hareketi gecikmez
	_kilic_k = _kilic_k.lerp(kay, 1.0 - exp(-KILIC_HIZ * maxf(_dt, 0.0)))
	_kilic_b = (b + _kilic_k).normalized()
	kilic.basis = Basis(Quaternion(eb.inverse() * b, (eb.inverse() * _kilic_b).normalized())) * _kilic_b0


var _kilic_k := Vector3.ZERO

## SERSEMLEME (iki kör göz: "bacaklar sakin, kollar açık; eylem okunmuyor"): Duelist STAGGER boyunca 1 verir; gövde burulup yatar,
## bir ayak geri basar, dizler kırılır, baş öne düşer. Süre ve denge aynı. GDERI_SENDELE0=1: eskisi
static var SENDELE := not OS.has_environment("GDERI_SENDELE0")
var sendele := 0.0
var _send := 0.0


## En alçak nokta (ayak, diz, el, kalça, göğüs, omuz, baş; yarıçaplarıyla) karakterin y=0 düzlemine oturur.
func _clamp_to_ground() -> void:
	var o := rig.owner
	if o == null or not o.is_inside_tree():
		return
	var inv := o.global_transform.affine_inverse()
	var body := rig.body
	var lo := INF
	for pr in [[body, Vector3(0, 0.62, 0), 0.2], [body, Vector3(0, 1.0, 0), 0.23], [body, Vector3(0, 1.22, 0), 0.24],
			[rig.head, Vector3.ZERO, 0.21], [rig.knee_l, Vector3.ZERO, 0.09], [rig.knee_r, Vector3.ZERO, 0.09],
			[rig.knee_l, Vector3(0, -0.31, 0.05), 0.07], [rig.knee_r, Vector3(0, -0.31, 0.05), 0.07],
			[rig.elbow_l, Vector3(0, -0.27, 0), 0.06], [rig.elbow_r, Vector3(0, -0.27, 0), 0.06]]:
		var n := pr[0] as Node3D
		if n == null:
			continue
		var p := inv * (n.global_transform * (pr[1] as Vector3))
		lo = minf(lo, p.y - float(pr[2]))
	if lo < INF and (lo < 0.0 or ground_mode == 2):
		body.position.y -= lo


## Omuz/kalça ekseni: yerel -Y üst uzva (u) bakar; dirsek/diz yerel X çevresinde bükülür ve alt uzvu (l) izler.
## Kol: bükülme +Z yönüne (dirsek açısı eksi) · Bacak: bükülme -Z yönüne (diz açısı artı).
func _limb(pivot: Node3D, joint: Node3D, u: Vector3, l: Vector3, is_leg: bool) -> void:
	if pivot == null:
		return
	var y_axis := -u
	var perp := l - u * l.dot(u)
	if perp.length() < 0.02:
		# Düz uzuv: bükülme düzlemi olarak karakterin önünü kullan
		perp = Vector3(0, 0, 1) - u * u.z
		if perp.length() < 0.02:
			perp = Vector3(0, 1, 0) - u * u.y
	perp = perp.normalized()
	var z_axis := -perp if is_leg else perp
	var x_axis := y_axis.cross(z_axis).normalized()
	z_axis = x_axis.cross(y_axis).normalized()
	pivot.basis = Basis(x_axis, y_axis, z_axis)
	if joint:
		var ang := acos(clampf(u.dot(l), -1.0, 1.0))
		joint.rotation = Vector3(ang if is_leg else -ang, 0, 0)

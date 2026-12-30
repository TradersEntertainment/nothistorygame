extends Node
## DOST TEPKİSİ: bizim askerler savaşta olduğunu bilir (sahibi, 26 Aralık: "bizim askerler çok tepkisiz"). Yakınına ok, taş,
## kurşun gelince eğilir ya da kalkanını kaldırır, sesin geldiği yere bakar; oyuncu koşunca gözüyle izler, ara sıra eliyle
## gel eder. İşi olan (opts "is": true) işini bırakmaz, yalnız başını çevirir. "vurulabilir": true olan ara sıra vurulup
## düşer; yanındaki onu kollarının altından tutup geriye çeker.
##   const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
##   DostTepki.tak(azap, player, {"vurulabilir": true})
##   DostTepki.tehdit(get_tree(), yer, "ok")      # "ok" | "tas" | "kursun" | "top": Nisanci her atışta kendisi çağırır
## opts: "is" (bool), "vurulabilir" (bool), "izle" (bool, oyuncuyu izler; varsayılan true), "geri" (Vector3, yaralının
## çekileceği yön; varsayılan surdan uzağa +Z), "kalkan" (bool: elindeki kalkanı başına kaldırabilir, varsayılan true).

const PATH := "res://scripts/combat/dost_tepki.gd"
const Yigilma := preload("res://scripts/npc/yigilma.gd")
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
## tür -> [eğilme yarıçapı, bakma yarıçapı, siperde kalma sn]
const TUR := {"ok": [3.4, 9.0, Vector2(0.9, 1.8)], "tas": [4.2, 12.0, Vector2(1.1, 2.0)], "kursun": [3.6, 14.0, Vector2(0.8, 1.6)],
	"top": [16.0, 60.0, Vector2(1.4, 2.6)]}
const VURUL_ARA := 9.0            # iki vuruluş arası en az (sn, bütün sahne)

signal vuruldu(kisi: Node3D)
signal tasindi(kisi: Node3D)

var kisi: Node3D
var oyuncu: Player
var isli := false
var vurulabilir := false
var izle := true
var kalkanli := true
var geri := Vector3(0, 0, 1)
## Ölçüm (bölümün denetimi okur)
var egildi := 0

var _siper := -1.0                # siperde kalan süre (sn; < 0: değil)
var _gecik := -1.0                # tepki gecikmesi
var _yer := Vector3.INF
var _tur := ""
var _once := ""                   # eğilmeden önceki iş
var _bak_t := 0.0
var _bak_yer := Vector3.INF
var _izle_t := 0.0
var _izle_ara := 0.0
var _ev_yaw := INF
var _tasiyor := false
var _rng := RandomNumberGenerator.new()

static var _son_vurul := -100.0
static var _son_ses := -100.0


static func tak(asker: Node3D, p_oyuncu: Player, opts := {}) -> Node:
	var eski := asker.get_node_or_null("DostTepki")
	if eski != null:
		eski.name = "DostTepkiEski"
		eski.queue_free()
	var n: Node = load(PATH).new()
	n.name = "DostTepki"
	n.set("kisi", asker)
	n.set("oyuncu", p_oyuncu)
	n.set("isli", bool(opts.get("is", false)))
	n.set("vurulabilir", bool(opts.get("vurulabilir", false)))
	n.set("izle", bool(opts.get("izle", true)))
	n.set("kalkanli", bool(opts.get("kalkan", true)))
	n.set("geri", (opts.get("geri", Vector3(0, 0, 1)) as Vector3).normalized())
	asker.add_child(n)
	return n


## Yakına bir şey geliyor/düştü: takılı bütün askerler uzaklığına göre tepki verir.
## sn: kaç saniye sonra iner (atılan ok havadayken eğilirler, vurulan ok inince düşer)
## vurmaz: yalnız eğilirler, kimse düşmez (kaç dostun düşeceğini başka bir düzenek sayıyorsa)
static func tehdit(agac: SceneTree, yer: Vector3, tur: String, sn := 0.0, vurmaz := false) -> void:
	if agac == null:
		return
	for n in agac.get_nodes_in_group("dost_tepki"):
		n.call("duy", yer, tur, sn, vurmaz)


func _ready() -> void:
	add_to_group("dost_tepki")
	_rng.seed = int(kisi.get_instance_id() % 1000003) + 29
	_izle_ara = _rng.randf_range(0.5, 4.0)


func _rig() -> Rig:
	return kisi.get("rig") as Rig if is_instance_valid(kisi) else null


func saglam() -> bool:
	return is_instance_valid(kisi) and kisi.is_inside_tree() and kisi.is_visible_in_tree() and not kisi.has_meta("corpse") \
		and not kisi.has_meta("yigilma") and not kisi.has_meta("gun_down")


## Eğilmiş, vurulmuş ya da yaralı taşıyor: bölüm onu o an yürütmesin
func mesgul() -> bool:
	return _siper >= 0.0 or _tasiyor or not saglam() or kisi.has_meta("yarali")


func duy(yer: Vector3, tur: String, sn := 0.0, vurmaz := false) -> void:
	if not saglam() or _tasiyor:
		return
	var t: Array = TUR.get(tur, TUR["ok"])
	var d := Vector2(yer.x - kisi.global_position.x, yer.z - kisi.global_position.z).length()
	if d > float(t[1]):
		return
	_bak_yer = yer
	_bak_t = _rng.randf_range(0.8, 1.6)
	if d <= float(t[0]):
		_yer = yer
		_tur = tur
		_gecik = maxf(0.0, sn - 0.9) + _rng.randf_range(0.04, 0.3)
		# Kalkanlı er oku kalkanıyla karşılar: ok kalkansızı vurur
		if vurulabilir and not vurmaz and tur != "top" and not (tur == "ok" and kalkan_var()) and d < 1.9 and absf(GameState.play_time - _son_vurul) > VURUL_ARA and _rng.randf() < 0.45:
			_son_vurul = GameState.play_time
			_vurul_birazdan(sn if sn > 0.0 else (0.6 if tur == "tas" else 0.45), yer)


func _process(delta: float) -> void:
	if not saglam() or _tasiyor:
		return
	var r := _rig()
	if r == null or bool(kisi.get("talking")):
		return
	if _ev_yaw == INF:
		_ev_yaw = kisi.global_rotation.y
	if _gecik >= 0.0:
		_gecik -= delta
		if _gecik < 0.0:
			_egil(r)
	if _siper >= 0.0:
		_siper -= delta
		if _siper < 0.0:
			_kalk(r)
		return
	var mesgul: bool = isli or r.lock > 0 or not r.activity in ["", "sohbet_dinle", "sohbet_el", "goge_bak"]
	if mesgul:
		return
	# Sesin geldiği yere bakar, sonra oyuncuyu izler
	if _bak_t > 0.0:
		_bak_t -= delta
		_don(_bak_yer, delta, 6.0)
		return
	if izle and is_instance_valid(oyuncu) and kisi.get("look_target") == null:
		_izle_adim(delta)


func _izle_adim(delta: float) -> void:
	var d := oyuncu.global_position.distance_to(kisi.global_position)
	var hiz := Vector2(oyuncu.velocity.x, oyuncu.velocity.z).length()
	if _izle_t > 0.0:
		_izle_t -= delta
		_don(oyuncu.global_position, delta, 4.0)
		if _izle_t <= 0.0:
			_izle_ara = _rng.randf_range(2.5, 6.0)
		return
	_izle_ara -= delta
	if _izle_ara <= 0.0 and d < 14.0 and hiz > 3.4 and not oyuncu.frozen:
		_izle_t = _rng.randf_range(1.2, 2.4)
		if d < 9.0 and _rng.randf() < 0.35 and kisi.has_method("emote"):
			kisi.call("emote", ["wave", "point", "cheer"][_rng.randi() % 3])
	elif _ev_yaw != INF and not _yuruyor():
		kisi.global_rotation = Vector3(0, lerp_angle(kisi.global_rotation.y, _ev_yaw, clampf(delta * 1.5, 0.0, 1.0)), 0)


var _son_yer := Vector3.INF
var _son_kare := 0
func _yuruyor() -> bool:
	var p := kisi.position
	var y := _son_yer != Vector3.INF and p.distance_to(_son_yer) > 0.004
	_son_yer = p
	if y:
		_ev_yaw = kisi.global_rotation.y      # bölüm yürütüyor: yeni yönü evi
	return y


func _don(yer: Vector3, delta: float, hiz: float) -> void:
	var to := yer - kisi.global_position
	if yer == Vector3.INF or Vector2(to.x, to.z).length() < 0.3:
		return
	kisi.global_rotation = Vector3(0, lerp_angle(kisi.global_rotation.y, atan2(to.x, to.z), clampf(delta * hiz, 0.0, 1.0)), 0)


## Kolunda kaldırabileceği kalkan var mı (nisanci.gd hedef seçerken de sorar)
func kalkan_var() -> bool:
	var r := _rig()
	return kalkanli and kisi is Person and r != null and is_instance_valid(r.shield_node) and r.arm_shield == r.shield_node


func _egil(r: Rig) -> void:
	egildi += 1
	var yakin := _yer.distance_to(kisi.global_position) < 6.0
	if yakin and absf(GameState.play_time - _son_ses) > 2.5:
		_son_ses = GameState.play_time
		var cam := kisi.get_viewport().get_camera_3d()
		if cam and cam.global_position.distance_to(kisi.global_position) < 24.0:
			Audio.sfx_at("crowd_gasp" if _rng.randf() < 0.4 else "heave_shout", kisi, -8.0, _rng.randf_range(0.95, 1.15))
	if isli or r.lock > 0:
		# İşini bırakmaz: yalnız omzunun üstünden bakar
		return
	if not (r.activity in ["", "carry", "sohbet_dinle", "sohbet_el", "goge_bak"]) or kisi.get("pose") in ["haul", "pull", "push"]:
		return
	_once = r.activity
	var s: Vector2 = (TUR.get(_tur, TUR["ok"]) as Array)[2]
	_siper = _rng.randf_range(s.x, s.y)
	if kalkan_var():
		BattleExtras.kalkan_kaldir(kisi as Person)
	if _once != "carry":
		_is("crouch")


func _kalk(r: Rig) -> void:
	_siper = -1.0
	if r.activity == "crouch":
		_is(_once)
	if kisi is Person and is_instance_valid(r.shield_node) and r.shield_up > 0 and kisi.has_meta("armed"):
		BattleExtras.kalkan_indir(kisi as Person)


func _is(a: String) -> void:
	if kisi is Person:
		(kisi as Person).activity = a
	var r := _rig()
	if r != null:
		r.activity = a


# ------------------------------------------------------------------ vurulma ve taşıma

func _vurul_birazdan(sn: float, yer: Vector3) -> void:
	await get_tree().create_timer(sn, false).timeout
	if saglam() and _rig() != null and _rig().lock == 0:
		vurul(yer + Vector3(0, 3.0, 0))


## Vurulur, yığılır; yakındaki bir dost koşup geriye çeker.
func vurul(from := Vector3.INF) -> void:
	if not saglam():
		return
	_siper = -1.0
	var it := (kisi.global_position - from) if from != Vector3.INF else geri
	it.y = 0.0
	it = it.normalized() if it.length() > 0.05 else geri
	var y: Node = Yigilma.baslat(kisi, {"itme": it * 1.6, "h": 1.25, "v0": it * 0.4, "diz": 0.9, "sure": 2.0})
	if y == null:
		return
	kisi.set_meta("yarali", true)
	kisi.set_meta("no_block", true)
	Audio.sfx_at("fall_scream", kisi, -12.0, _rng.randf_range(0.9, 1.1))
	vuruldu.emit(kisi)
	await y.bitti
	if not is_instance_valid(kisi) or not kisi.is_inside_tree():
		return
	var en: Node = null
	var eu := 9.0
	for n in kisi.get_tree().get_nodes_in_group("dost_tepki"):
		if n == self or bool(n.get("isli")) or bool(n.get("_tasiyor")) or not bool(n.call("saglam")):
			continue
		var k := n.get("kisi") as Node3D
		var u := k.global_position.distance_to(kisi.global_position)
		if u < eu and k.get("rig") != null and (k.get("rig") as Rig).lock == 0 and absf(k.global_position.y - kisi.global_position.y) < 0.8:
			eu = u
			en = n
	if en != null:
		en.call("cek", self)


## Yanındaki yaralıya koşar, kollarının altından tutup `geri` yönüne 4-6 m çeker, başında çömelir, sonra yerine döner.
func cek(yarali: Node) -> void:
	var y := yarali.get("kisi") as Node3D
	var r := _rig()
	if y == null or r == null or _tasiyor:
		return
	_tasiyor = true
	if _siper >= 0.0:
		_kalk(r)
	var ev := kisi.global_position
	var g: Vector3 = yarali.get("geri")
	# Yaralının başucu: kökten geriye
	await _kos(y.global_position + g * 0.95, 3.4)
	if not _iyi(y):
		await _eve(ev)
		return
	_yuz(-g)
	_is("lean_down")
	await get_tree().create_timer(0.35, false).timeout
	var yol := 0.0
	kisi.set_meta("geri_yuru", true)      # geri geri çeker: gövde gidiş yönüne dönmesin
	var en: float = float(yarali.get("mesafe")) if yarali.get("mesafe") != null else 5.0      # oyuncu daha kısa çekilir
	while _iyi(y) and yol < en:
		var dt := get_process_delta_time()
		var ad := g * 1.05 * dt
		var np := kisi.global_position + ad
		var fy := Unclip.floor_y(kisi, np, 0.7, 1.2)
		if is_nan(fy) or Unclip.in_solid(kisi, Vector3(np.x, fy + 0.9, np.z) + g * 0.3, 0.2):
			break
		ad.y = fy - kisi.global_position.y
		kisi.global_position += ad
		y.global_position += ad
		if kisi is Person:
			(kisi as Person).discount_move(ad)
		yol += Vector2(ad.x, ad.z).length()
		await get_tree().process_frame
		while get_tree().paused:      # menü açıkken çekmez (oyuncu tek karede sıçrıyordu)
			await get_tree().process_frame
	if is_instance_valid(kisi):
		kisi.remove_meta("geri_yuru")
	if not _iyi(y):
		await _eve(ev)
		return
	_is("crouch")
	(yarali as Node).emit_signal("tasindi", y)
	await get_tree().create_timer(_rng.randf_range(2.0, 3.5), false).timeout
	if saglam():
		_is("")
		await _kos(ev, 2.2)
	_tasiyor = false


## Yaralı artık yok (kurtarma süresi doldu): doğrulur, yerine döner (iki büklüm kalıyordu)
func _eve(ev: Vector3) -> void:
	if saglam():
		_is("")
		await _kos(ev, 2.2)
	_tasiyor = false


## y türsüz: silinmiş vekil türlü parametreye geçince çağrı hata verip cek() yarıda kalıyordu
func _iyi(y) -> bool:
	return saglam() and is_instance_valid(y) and y.is_inside_tree()


func _yuz(yon: Vector3) -> void:
	kisi.global_rotation = Vector3(0, atan2(yon.x, yon.z), 0)


func _kos(yer: Vector3, hiz: float) -> void:
	_is("")
	var son := 0.0
	while saglam() and son < 6.0:
		var to := yer - kisi.global_position
		to.y = 0.0
		if to.length() < 0.12:
			break
		var dt := get_process_delta_time()
		son += dt
		var ad := to.normalized() * minf(hiz * dt, to.length())
		if kisi is Person:
			ad = Unclip.free_step(kisi, ad)
		var np := kisi.global_position + ad
		var fy := Unclip.floor_y(kisi, np, 0.7, 1.2)
		if not is_nan(fy):
			np.y = fy
		kisi.global_position = np
		kisi.global_rotation = Vector3(0, lerp_angle(kisi.global_rotation.y, atan2(to.x, to.z), clampf(dt * 9.0, 0.0, 1.0)), 0)
		await get_tree().process_frame
		while get_tree().paused:      # menü açıkken yürümez
			await get_tree().process_frame

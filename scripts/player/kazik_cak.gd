extends Node3D
## Kazık çakma: oyuncu kazığın başına yürür, iki eliyle tokmağı kaldırır, E ile indirir; kazık vuruş vuruş toprağa gömülür.
## Kurulur: `await KazikCak.cak(player, kazik, 0.6)` (kazik: kökü ayağında, tepesi yerelde +Y'de duran Node3D; derinlik m)
## Ayarlar AYAR tablosunda. Taşımak için player/yuk_tasi.gd ("kazik"); erken inen vuruş az gömer ve kazığı yatırır.

const YerSor := preload("res://scripts/level/yer_sor.gd")
const PATH := "res://scripts/player/kazik_cak.gd"
const AYAR := {
	"boy": 0.9,                      # kazığın kökünden tepesine (m)
	"vurus": 3,                      # kaç iyi vuruşta gömülür
	"zemin": Callable(),             # (x, z) -> y; yoksa oyuncunun bastığı yer
	"yazi": "UI_KAZIK_E_VUR",
}

var a := {}
var player: Player
var hud: Hud


static func cak(p: Player, kazik: Node3D, derinlik := 0.6, ayar := {}) -> void:
	var n: Node3D = load(PATH).new()
	n.set("a", AYAR.merged(ayar, true))
	n.set("player", p)
	p.get_parent().add_child(n)
	await n.call("_cak", kazik, derinlik)
	if is_instance_valid(n):
		n.queue_free()


func _zemin(p: Vector3) -> float:
	var f := YerSor.bic(a["zemin"])      # ayar, yoksa bölümün zemini
	return float(f.call(p.x, p.z)) if f.is_valid() else player.global_position.y


func _cak(st: Node3D, derinlik: float) -> void:
	hud = get_tree().get_first_node_in_group("hud") as Hud
	var tepe: float = a["boy"]
	var was := player.frozen
	player.frozen = true
	# Önce kazığın başına yürünür (1 m), bakış kazığın tepesine. Tokmak gerçek ölçüde (sap ~90 cm, baş 18x12 cm). Her vuruşta
	# başı kazığın tepesine iner, kazık görünür biçimde gömülür, değme anında toz ve yonga.
	var top := st.to_global(Vector3(0, tepe, 0))
	var base := Vector3(top.x, _zemin(top) + 0.55, top.z)
	var hm := _tokmak()
	var yolda := [not Stage.fast()]
	if yolda[0]:      # tokmak omuzda yürünür (eldeki kazık bırakılınca boş el havada kalıyordu)
		_omuzda(hm, st, yolda)
	await Stage.walk_player(player, Vector3(top.x, player.global_position.y, top.z), 0.8, base, 1.2)
	# 4. tur: bakış ani değil, 0,3 sn'de kazığın dibine doğru iner (eğim ~50°: sur ve sepet yığını kadrajın dışında
	# kalır; eskiden ani dönüşle bakış sura gidiyor, üçgen +%42'ydi)
	var cam_f := -player.camera.global_transform.basis.z
	var from := player.camera.global_position + cam_f * 2.0
	if Stage.fast():
		player.face(base)
	else:
		var lt := create_tween()
		lt.tween_method(func(k: float): player.face(from.lerp(base, k)), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
		await lt.finished
	yolda[0] = false
	var f := Stage.fast()
	# Vuran oyuncudur: tokmak kalkar, E ile iner. Tepeden inen vuruş kazığı düz gömer;
	# kalkarken inen yarım vuruş az gömer ve kazığı yana yatırır, sonraki iyi vuruş doğrultur. "vurus" kadar iyi vuruş yeter
	var pay := 1.0 / maxf(1.0, float(a["vurus"]))
	var inen := 0.0
	var egik := 0.0
	var yan := 1.0 if randf() < 0.5 else -1.0
	var k := 0
	if not f:
		if hud:
			hud.konusurken_is = true      # E tokmağındır: söz sürerken basış vuruşu yutup cümleyi geçiyordu
			hud.set_prompt(tr(a["yazi"]))
	while inen < 0.99 and k < int(a["vurus"]) * 4 and is_instance_valid(st):
		var v := 1.0 if k == 0 and not f else 0.0      # ilk vuruşta tokmak zaten omuzda
		var durus := 0.0
		while not f and durus < 2.6:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			var dt := get_process_delta_time()
			v = minf(1.0, v + dt / 0.42)
			if v >= 1.0:
				durus += dt
			_maul_pose(hm, sin(v * PI * 0.5) - (0.03 + 0.03 * sin(durus * 5.0) if v >= 1.0 else 0.0), st)
			if v > 0.22 and Input.is_action_just_pressed("interact"):
				break
		var iyi := f or v >= 0.85
		var v0 := 1.0 if f else sin(v * PI * 0.5)
		var tw := hm.create_tween()
		tw.tween_method(func(q: float): _maul_pose(hm, q, st), v0, 0.0, 0.03 if f else 0.05 + 0.09 * v0).set_ease(Tween.EASE_IN)
		await tw.finished
		_maul_pose(hm, 0.0, st)
		if is_instance_valid(st):
			inen += pay if iyi else pay * 0.5
			st.position.y -= derinlik * (pay if iyi else pay * 0.5)
			egik = egik * 0.3 if iyi else clampf(egik + yan * randf_range(5.0, 8.0), -14.0, 14.0)
			st.create_tween().tween_property(st, "rotation_degrees:z", egik, 0.08)
			var tp := st.to_global(Vector3(0, tepe, 0))
			Vfx.dust(get_parent(), tp + Vector3(0, 0.05, 0), 0.04)            # değme: tepeden küçük yonga tozu (büyüğü tokmağı örtüyordu)
			Vfx.dust(get_parent(), Vector3(tp.x, _zemin(tp), tp.z), 0.07)  # dipte kabaran toprak
		Audio.sfx("tokmak", -5.0 if iyi else -12.0, lerpf(1.0, 0.75 + mini(k, 3) * 0.08 if iyi else 1.35, 0.35))
		player.shake(0.04)
		k += 1
		# Değme anında kısa duraklama (tokmak kazığın başında görünür)
		if not f:
			for n in 4:
				_maul_pose(hm, 0.0, st)
				await get_tree().process_frame
	if hud:
		hud.set_prompt("")
		if not f:
			hud.konusurken_is = false
	player.release_both()
	player.stow_hands(false)
	hm.queue_free()
	player.frozen = was
	player.odak_yenile()


## Tokmak elde kurulur, eldeki eşya cebe girer
func _tokmak() -> Node3D:
	var hm := Node3D.new()
	hm.set_meta("transient", true)
	player.camera.add_child(hm)
	var handle := Props.cyl(hm, 0.016, 1.0, Vector3(0, 0.5, 0), Color("6a4a2c"), Vector3.ZERO, 6)
	var head := Node3D.new()
	hm.add_child(head)
	Props.cyl(head, 0.06, 0.18, Vector3.ZERO, Color("8a6a44"), Vector3(0, 0, 90), 9)
	for sx: float in [-0.08, 0.08]:
		Props.cyl(head, 0.062, 0.02, Vector3(sx, 0, 0), Color("3a3634"), Vector3(0, 0, 90), 9)
	Props.strip_outlines(hm)
	# G38: gerçek balyoz; sap ve baş ayrı düğüm kalır (_maul_pose sapı uzatır, başı kaydırır)
	if EsyaModel.k38_el(head, "balyoz_bas") != null:
		var sap := Node3D.new()
		hm.add_child(sap)
		if EsyaModel.k38_el(sap, "balyoz_sap") != null:
			handle.queue_free()
			hm.set_meta("handle", sap)
	if not hm.has_meta("handle"):
		hm.set_meta("handle", handle)
	hm.set_meta("head", head)
	player.stow_hands(true)
	return hm


func _omuzda(hm: Node3D, st: Node3D, yolda: Array) -> void:
	while yolda[0] and is_instance_valid(hm):
		_maul_pose(hm, 1.0, st)
		await get_tree().process_frame


## Tokmağın duruşu: v = 0 vuruş (baş kazığın tepesinde), v = 1 kalkık (baş sağ omzun üstünde). Sol yumruk sapın ucunda, sağ
## yumruk ARA kadar yukarısında; kalkarken ikisi de sağa çekilir (sol kol ekranın ortasını, kazığı kapatıyordu). Sap boyu
## vuruşta başı tam tepeye getirecek kadar.
const UC := [Vector3(0.1, -0.24, -0.38), Vector3(0.15, -0.25, -0.42)]      # sol yumruk: vuruşta, kalkıkta (kameranın yereli)
const KALKIK := Vector3(0.5, 0.75, 0.3)
const ARA := 0.28

func _maul_pose(hm: Node3D, v: float, st: Node3D) -> void:
	if not is_instance_valid(hm) or not is_instance_valid(st):
		return
	var cam := player.camera
	var cb := cam.global_transform.basis
	var uc: Vector3 = (UC[0] as Vector3).lerp(UC[1], v)
	var top := st.to_global(Vector3(0, float(a["boy"]) + 0.06, 0))
	var kalkik := (cb * KALKIK).normalized()
	var k := clampf(v, 0.0, 1.0)
	var ek := cb.inverse() * (top - cam.to_global(uc)).normalized().slerp(kalkik, k).normalized()
	var sag := uc + ek * ARA
	var rw := cam.to_global(sag)
	if (hm.get_meta("head") as Node3D).has_node("GModel"):      # sap iki yumruğun içinden geçer; el yumuşayarak gelir, tokmak elde kalır
		player.iki_tut(uc, ek, sag, ek)
		if player._hand_shown:
			rw = player.hand.global_transform * Player.YUMRUK
	else:
		player.hold_both(uc, sag)
	var ax := (top - rw).normalized().slerp(kalkik, k).normalized()
	var son := rw - ax * ARA
	var x := ax.cross(Vector3.UP if absf(ax.y) < 0.95 else Vector3.FORWARD).normalized()
	hm.global_transform = Transform3D(Basis(x, ax, x.cross(ax)), son)
	var handle: Node3D = hm.get_meta("handle")
	var head: Node3D = hm.get_meta("head")
	var dl := lerpf(clampf((top - son).length(), 0.5, 1.4), 0.95, k)
	handle.scale = Vector3(1, dl + 0.1, 1)
	handle.position = Vector3(0, (dl - 0.1) * 0.5, 0)
	head.position = Vector3(0, dl, 0)

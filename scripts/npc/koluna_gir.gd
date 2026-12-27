extends Node
## KolunaGir: yerde yatan ya da bacağı sakat oyuncuyu bir kişi kaldırır, koluna girip götürür; konuşma yolda akar.
## Kurulum: await KolunaGir.kur(host, player, hud, er, {"istem": tr("…"), "yol": Vector3(-1, 0, 0)}).gotur(sozler)
##   (const KolunaGir := preload("res://scripts/npc/koluna_gir.gd"); sozler: hud.say_chain satırları; iş bitince kendini siler)
## Ayarlar (hepsi isteğe bağlı): istem, hedef (yazılar); yol (yatay yön); onde (önden giden kişi); isikci (duvar tarafından öne geçen
##   meşaleci); zemin (Callable(x, z) -> y); hiz, surukle (m/sn: W ile, basmadan); goz (yürürken göz boyu); sabir (E beklenen sn)

const AYAR := {"istem": "", "hedef": "", "yol": Vector3(-1, 0, 0), "onde": null, "isikci": null, "zemin": Callable(),
	"hiz": 0.68, "surukle": 0.45, "goz": 1.38, "sabir": 6.0}
const SEKME := 0.55            # bir sekmede alınan yol (m)
const SEKME_BOY := 0.06        # sekerken gözün inip kalktığı (m)
const YAN := Vector2(0.22, -0.6)       # koluna giren: önde, sağda (eksi: solda)
const ONDE := Vector2(2.5, 0.25)
const ISIK := Vector2(1.5, 1.15)
const ISIK_DOLAN := 1.25       # ışıkçı oyuncunun yanından bu kadar açıktan geçer
const YUR_ALT := 0.4           # bundan yavaş yürünmez (rig yürüyüşü 0,35 m/sn'de başlar; altında kayar)

var player: Player
var hud: Hud
var er: Node3D
var a := {}


static func kur(host: Node, oyuncu: Player, h: Hud, kisi: Node3D, ayar := {}) -> Node:
	var k := new()
	k.player = oyuncu
	k.hud = h
	k.er = kisi
	k.a = AYAR.merged(ayar, true)
	k.a["yol"] = Vector3((k.a["yol"] as Vector3).x, 0, (k.a["yol"] as Vector3).z).normalized()
	host.add_child(k)
	return k


## Yerde yatan oyuncuya kalçadan eğilip elini uzatır, sn kadar öyle durur (kolu göğsünün önünde yatay kalıyordu)
static func el_uzat(kisi: Node3D, oyuncu: Player, sn: float) -> void:
	var agac := kisi.get_tree()
	var rg = kisi.get("rig")
	if rg != null and rg.has_method("egil"):
		rg.egil(0.6, 0.4, sn + 0.05)
	await agac.create_timer(0.3, false).timeout      # gövde eğilince: kol o duruştan hesaplanır
	if not is_instance_valid(kisi):
		return
	var goz := oyuncu.camera.global_position
	Stage.reach(kisi, goz.lerp(kisi.global_position + Vector3(0, 1.2, 0), 0.4) + Vector3(0, -0.08, 0), maxf(0.2, sn - 0.5))
	await agac.create_timer(maxf(0.1, sn - 0.3), false).timeout


## Kaldırır, sözler bitene dek yürütür. E'ye basmayanı kişi kendisi kaldırır, W'ye basmayanı kendisi yürütür
func gotur(sozler: Array) -> void:
	if GameState.autotest and not GameState.pace:
		await hud.say_chain(sozler)
		queue_free()
		return
	await _kaldir()
	var bitti := [false]
	(func() -> void:
		await hud.soz_akisi(sozler, {"is": true})
		bitti[0] = true).call()
	await _yuru(func() -> bool: return bitti[0])
	player.release_grab()
	if String(a["hedef"]) != "":
		hud.set_objective("")
	queue_free()


func _kaldir() -> void:
	er.set("look_target", player)
	var rg = er.get("rig")
	if rg != null and rg.has_method("egil"):
		rg.egil(0.55, 0.45, 2.2)
	if String(a["istem"]) != "":
		hud.tus.is_yazisi = String(a["istem"])
		hud.set_prompt(String(a["istem"]))
	var t := 0.0
	await get_tree().process_frame      # sözü kapatan basış kaldırmasın
	while t < float(a["sabir"]) and not Input.is_action_just_pressed("interact"):
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	hud.set_prompt("")
	player.reach_grab(er.global_position + Vector3(0, 1.3, 0))
	Audio.sfx("cloth", -7.0, 0.8)
	Fx.edge(Color("ff2a1a"), 0.6, 0.9)
	create_tween().tween_property(player, "eye_height", float(a["goz"]), 1.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	er.set("look_target", null)


func _yuru(bitti: Callable) -> void:
	var yol: Vector3 = a["yol"]
	Stage.oyuncu_don(player, player.global_position + yol * 6.0 + Vector3(0, 1.3, 0), 1.2)
	var onde := a["onde"] as Node3D
	if String(a["hedef"]) != "":
		if onde != null:
			hud.set_objective(String(a["hedef"]), onde, 2.0)
		else:
			hud.set_objective(String(a["hedef"]), player.global_position + yol * 12.0 + Vector3(0, 1.5, 0))
	var v := 0.0
	var f := 0.0
	var bos := 0.0
	var gecen := 0.0
	while is_inside_tree() and not bitti.call():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		gecen += dt
		var basili := Input.is_action_pressed("move_forward")
		bos = 0.0 if basili else bos + dt
		var hiz := 0.0
		if gecen > 1.2:      # doğrulunca
			hiz = float(a["hiz"]) if basili else (float(a["surukle"]) if bos > 2.5 else 0.0)
		v = move_toward(v, hiz, dt * 1.4)
		if v > 0.02:
			var f0 := f
			f += v * dt / SEKME
			player.move_and_collide(yol * v * dt)
			player.eye_height = float(a["goz"]) + SEKME_BOY * sin(f * TAU)
			if int(f) != int(f0):
				Audio.sfx("cloth", -14.0, 0.8)
				if int(f) % 5 == 0:
					Fx.edge(Color("ff2a1a"), 0.3, 0.6)
		var o := player.global_position
		player.global_position.y = _zemin(o.x, o.z, o.y - 0.05) + 0.05
		_yanas(er, _yer(YAN), dt, 1.1)
		if onde != null and gecen > 0.8:
			_yanas(onde, _yer(ONDE), dt, 1.0)
		var isik := a["isikci"] as Node3D
		if isik != null and (onde == null or (onde.global_position - o).dot(yol) > 1.4):      # öndeki yolu açınca
			var ileri := (isik.global_position - o).dot(yol)
			_yanas(isik, _yer(ISIK) if ileri > 0.3 else _yer(Vector2(ileri + 1.0, ISIK_DOLAN)), dt, 1.2)


## Oyuncuya göre yer: x = gidiş yönünde, y = sağda
func _yer(k: Vector2) -> Vector3:
	var yol: Vector3 = a["yol"]
	return player.global_position + yol * k.x + yol.cross(Vector3.UP) * k.y


func _zemin(x: float, z: float, yoksa: float) -> float:
	var c: Callable = preload("res://scripts/level/yer_sor.gd").bic(a["zemin"])
	return float(c.call(x, z)) if c.is_valid() else yoksa


## Yerine adım adım gelir, gittiği yöne bakar; yakındaysa durur (kaymaz)
func _yanas(n: Node3D, yer: Vector3, dt: float, hiz: float) -> void:
	var p := n.global_position
	var fark := Vector3(yer.x - p.x, 0, yer.z - p.z)
	var gider: bool = fark.length() > (0.06 if n.get_meta("kg_gider", false) else 0.3)
	n.set_meta("kg_gider", gider)
	if gider:
		p += fark.normalized() * minf(fark.length(), clampf(fark.length() * 2.2, YUR_ALT, hiz) * dt)
		n.global_position = Vector3(p.x, _zemin(p.x, p.z, p.y), p.z)
	var yol: Vector3 = a["yol"]
	var bak := fark if gider and fark.length() > 0.5 else yol
	n.global_rotation.y = lerp_angle(n.global_rotation.y, atan2(bak.x, bak.z), minf(1.0, dt * 5.0))

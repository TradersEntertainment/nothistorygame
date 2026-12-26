extends Node3D
## Ortak parça denemesi (görüntüsüz): boş bir sahnede tek satırla kurulan kızak çekme ve top işi kendi botuyla biter mi?
const KizakCekme := preload("res://scripts/level/kizak_cekme.gd")
const TopIsi := preload("res://scripts/combat/top_isi.gd")
const YukTasi := preload("res://scripts/player/yuk_tasi.gd")

func _ready() -> void:
	GameState.autotest = true
	var hud := Hud.new()
	add_child(hud)
	var player := Player.new()
	add_child(player)
	hud.set_fade(0.0)
	Props.solid(self, Vector3(200, 0.4, 200), Vector3(0, -0.2, 0), Color.WHITE)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Engine.time_scale = 3.0
	player.global_position = Vector3(3, 0.1, 6)
	player.frozen = false
	# 1) kızak: tek satır, çapraz yönde
	var k := KizakCekme.kur(self, Vector3(10, 0, -5), {"yon": 90.0, "mesafe": 9.0, "bot_kayar": true})
	await get_tree().process_frame
	var bas: Vector3 = k.sled.global_position
	print("ORD KIZAK bas=%s halatci=%d ileri=%s" % [bas.snapped(Vector3.ONE * 0.01), k.haulers.size(), (k.yerde(5.0) as Vector3).snapped(Vector3.ONE * 0.01)])
	k.basla()
	for i in 20:
		await get_tree().process_frame
	# Halat ellerde mi: halatçı kendi halatının yanında (Soldier.HALAT_YAN), halatın yük ucu kızak tarafında
	var acik := 0.0
	var ters := 0
	for d: Dictionary in k.haulers:
		var s: Soldier = d["s"]
		var a0: Vector3 = s.get_parent_node_3d().to_global(s.rope[0])
		var a1: Vector3 = s.get_parent_node_3d().to_global(s.rope[1])
		var u := (a1 - a0).normalized()
		var f := s.global_position + Vector3(0, Soldier.HALAT_Y, 0) - a0
		acik = maxf(acik, (f - u * f.dot(u)).length())
		if (a0 - s.global_position).dot(bas - s.global_position) < 0.0:
			ters += 1
	print("ORD HALAT acik=%.2f (en cok 0.35) ters=%d %s" % [acik, ters, "TAMAM" if acik < 0.35 and ters == 0 else "HATA"])
	var t := 0.0
	while not k.bitti and t < 150.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	var son: Vector3 = k.sled.global_position
	var en := 0.0
	for d: Dictionary in k.haulers:
		en = maxf(en, absf((d["s"] as Node3D).global_position.y))
	print("ORD KIZAK bitti=%s sn=%.0f yol=%.2f yer=%s kayma=%d kutuk=%d adam_y=%.2f hiz=%.2f el=%s" % [k.bitti, t, k.yol, son.snapped(Vector3.ONE * 0.01), k.slips, k.rollers_set, en, player.hiz(), player.free_hold])
	k.queue_free()
	await get_tree().process_frame
	# 2) kütük ve kazık elde
	for tur in ["kutuk", "kazik"]:
		var y := YukTasi.al(player, tur)
		for i in 10:
			await get_tree().process_frame
		print("ORD YUK %s yer=%s hiz=%.2f" % [tur, ((y.yer() as Transform3D).origin - player.global_position).snapped(Vector3.ONE * 0.01), player.hiz()])
		y.birak()
		await get_tree().process_frame
		print("ORD YUK birakildi hiz=%.2f el=%s" % [player.hiz(), player.free_hold])
	# 3) top: tek satır
	var top := TopIsi.kur(self, Vector3(-20, 0, 10), {"hedef": Vector3(-20, 1, -30)})
	await get_tree().process_frame
	var isabet: float = await top.atis()
	print("ORD TOP isabet=%.2f dustu=%s topcu=%s" % [isabet, top.drill.last_impact, top.topcular.map(func(p: Node3D) -> Vector3: return (p.global_position - Vector3(-20, 0, 10)).snapped(Vector3.ONE * 0.1))])
	print("ORD BITTI")
	get_tree().quit()

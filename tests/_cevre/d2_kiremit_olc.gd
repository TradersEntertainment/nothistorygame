extends Node
## Yalnız ölçüm, 39o yangını: merdiveni getiren dikmeyi tutuyor mu; çatı inince merdiven düz yatıyor, cumba kapanıyor mu;
## evin önünde 40 sn kıpırdamadan durulunca kaç kiremit düşer, kaç kez yıkılınır, kalkınca kaç sn
## rahat kalınır, "Kiremit! Yukarı bak!" kaç kez söylenir.  SURE=235 bassiz.sh res://tests/_cevre/d2_kiremit_olc.tscn
const DM := preload("res://scripts/level/dayali_merdiven.gd")
var ch: Node
var say := false


func _ready() -> void:
	ch = (load("res://scenes/chapter39o.tscn") as PackedScene).instantiate()
	add_child(ch)
	for i in 30:
		await get_tree().process_frame
	# Yangın aşaması iki tayfa ister (oyunda kilise kapısında gelirler)
	for k in 2:
		var s := Person.new({"mustache": true, "hat": "azap"})
		s.set_meta("spk", "SPK_SAILOR")
		s.position = Vector3(-1.0 + k * 2.0, 0.05, -44.0)
		ch.add_child(s)
		ch.sailors.append(s)
	ch._fire()
	Engine.time_scale = 2.0
	var fh: Vector3 = Petrion.FIRE_HOUSE
	var yer := Vector3(signf(fh.x) * (Petrion.HALF - 1.4), 0.05, fh.z)
	print("KO yer=", yer, " ev=", fh, " x farki=%.2f" % absf(yer.x - fh.x))
	say = true
	# Merdiven: gelene dek beklenir, kalkınca iki elin dikmeye uzaklığı ölçülür
	var u := 0.0
	while u < 25.0 and not (is_instance_valid(ch._merdiven) and ch.townsfolk[2].has_meta("grip_tw")):
		await get_tree().process_frame
		u += get_process_delta_time()
		ch.roof_left = 60.0
	if is_instance_valid(ch._merdiven):
		await get_tree().create_timer(0.8, false).timeout
		var kim: Person = ch.townsfolk[2]
		var m: Ladder = ch._merdiven
		var rg := Handover.rig_of(kim)
		for kol: Node3D in [rg.elbow_l, rg.elbow_r]:
			var el: Vector3 = kol.global_position
			print("KO TUTAN dirsek y=%.2f" % el.y)
		print("KO TUTAN geldi=%.1f sn yer=" % u, kim.global_position, " dip=", m.global_position, " grip=", kim.has_meta("grip_tw"),
			" uzanma payi=%.3f m" % Stage.grip(kim, m, [DM._dikme(m, -1.0, 1.02), DM._dikme(m, -1.0, 1.42)]))
	else:
		print("KO GECERSIZ: merdiven gelmedi")
	var t := 0.0
	var n0: int = ch._tile_n
	var yik := 0
	var kalk := -1.0
	var enaz := 99.0
	var yerde := false
	var soz := 0
	var sozde := false
	var son_n := n0
	var can0: float = ch.player.hp
	while t < 40.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		ch.phase = "fire"
		if t > 15.0 and ch._tile_n == n0:
			print("KO GECERSIZ: 15 sn'de hiç kiremit düşmedi, faz=", ch.phase)
			break
		ch.roof_left = maxf(ch.roof_left, 60.0)
		ch.player.frozen = false
		if not ch.player.is_down:
			ch.player.global_position = yer
		if ch._tile_n != son_n:
			son_n = ch._tile_n
			if kalk >= 0.0:
				enaz = minf(enaz, t - kalk)
				kalk = -1.0
			print("KO t=%.1f kiremit %d can=%.0f" % [t, son_n - n0, ch.player.hp])
		if ch.player.is_down and not yerde:
			yik += 1
			print("KO t=%.1f yikildi" % t)
		elif yerde and not ch.player.is_down:
			kalk = t
		yerde = ch.player.is_down
		var v := yazi_var(ch.hud, tr("D39O_S_TILE"))
		if v and not sozde:
			soz += 1
		sozde = v
	print("KO SONUC 40 sn: kiremit=", ch._tile_n - n0, " yikilma=", yik, " soz=", soz, " kalkinca ilk kiremide en kisa=%.1f sn" % enaz, " ilk can=%.0f" % can0)
	# Çatı iner
	ch.player.global_position = Vector3(1.2, 0.05, -36.2)
	ch.roof_left = 0.1
	await get_tree().create_timer(3.5, false).timeout
	var m2: Ladder = ch._merdiven
	var enalt := 9.0
	var enust := -9.0
	for x: float in [-0.4, 0.4]:
		for h: float in [0.0, m2.height]:
			var q: Vector3 = m2.global_transform * (Basis.from_euler(Vector3(-deg_to_rad(m2.tilt), 0, 0)) * Vector3(x, h, 0))
			enalt = minf(enalt, q.y)
			enust = maxf(enust, q.y)
			print("KO UC ", q.snapped(Vector3.ONE * 0.01))
	print("KO COKUS indi=", ch.roof_fell, " merdiven y %.2f..%.2f" % [enalt, enust], " grupta=", m2.is_in_group("ladder"), " tutan bırakti=", not ch.townsfolk[2].has_meta("grip_tw"),
		" yikinti=", ch.city.find_children("CokukAgiz*", "Node3D", true, false).size())
	get_tree().quit()


func yazi_var(n: Node, soz: String) -> bool:
	for l in n.find_children("*", "", true, false):
		if (l is Label or l is RichTextLabel) and l.is_visible_in_tree() and String(l.text).length() > 6 and soz.contains(String(l.text).strip_edges().left(12)):
			return true
	return false

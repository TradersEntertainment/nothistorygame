extends Node
## Yalnız ölçüm: 39o yangın evinin önünde 60 sn kıpırdamadan durulunca kaç kiremit düşer, kaç kez yıkılınır, kalkınca kaç sn
## rahat kalınır, "Kiremit! Yukarı bak!" kaç kez söylenir.  SURE=235 bassiz.sh res://tests/_cevre/d2_kiremit_olc.tscn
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
	while t < 60.0:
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
	print("KO SONUC 60 sn: kiremit=", ch._tile_n - n0, " yikilma=", yik, " soz=", soz, " kalkinca ilk kiremide en kisa=%.1f sn" % enaz, " ilk can=%.0f" % can0)
	get_tree().quit()


func yazi_var(n: Node, soz: String) -> bool:
	for l in n.find_children("*", "", true, false):
		if (l is Label or l is RichTextLabel) and l.is_visible_in_tree() and String(l.text).length() > 6 and soz.contains(String(l.text).strip_edges().left(12)):
			return true
	return false

extends RefCounted
## 39o baştan sona, oyuncu gibi (söz olayla basılan "advance" ile geçilir; hizli=false iken dinlenir)
var o
var ch
var pl
var hizli := false
var bitti := false
var atla := {}
func gecir() -> void:
	while not bitti:
		if hizli and ch.hud.line_open and not ch.hud.is_choosing():
			await o.bas("advance", 0.05)
		await o.bekle(0.15)
func durum(ad: String) -> void:
	print("DO2 ", ad, " t=%.1f" % o.t, " faz=", ch.phase, " oyuncu=", pl.global_position.snapped(Vector3.ONE * 0.1), " cavus=", ch.cavus.global_position.snapped(Vector3.ONE * 0.1),
		" sancak=", ch.flags_done, "/", ch.flags_lost, " kapi=%.0f cati=%.0f" % [ch.door_hp, ch.roof_left], " istem='", ch.hud.prompt_text(), "' hedef='", ch.hud._hedef_ham.replace("\n", " / "), "'")
func yol(h: Vector3, en := 20.0, kos := true) -> void:
	for q: Vector3 in ch.city.street_path(pl.global_position, h):
		await o.git(q, en, kos)
func dik(idx: int, yuru := true) -> void:
	var d: Vector3 = ch.city.door_pos(idx)
	var yer := d + Vector3(-signf(d.x) * 1.4, 0.05, 0.1)
	if yuru:
		await yol(yer)
	else:
		pl.global_position = yer
	await o.bak(d + Vector3(0, 1.4, 0))
	await o.bekle(0.4)
	await o.bas("interact")
	await o.bekle(1.3)
	durum("sancak%d" % idx)
func k(p_o, p_ch, p_pl):
	o = p_o
	ch = p_ch
	pl = p_pl
	o.gec = false
	gecir()
	await o.kadar(func(): return not pl.frozen, 60.0)
	hizli = true
	Engine.time_scale = 2.0
	pl.global_position = ch.cavus.global_position + Vector3(-0.4, 0.05, 2.2)
	await o.kadar(func(): return is_instance_valid(ch._cavus_yol), 40.0)
	while ch.phase != "al":
		pl.global_position = ch.cavus.global_position + Vector3(-0.6, 0.05, 1.9)
		await o.bekle(0.4)
	await o.bekle(0.5)
	pl.global_position = ch.cavus.global_position + ch.cavus.global_transform.basis.z * 1.5 + Vector3(0, 0.05, 0)
	await o.bak(ch.cavus.global_position + Vector3(0, 1.3, 0))
	await o.bekle(0.4)
	await o.bas("interact")
	await o.kadar(func(): return ch.phase == "flags" and not ch._is_sozu, 40.0)
	Engine.time_scale = 3.0
	for idx in [2, 12, 4, 14, 7]:
		await dik(idx, false)
		if idx in [2, 12, 14]:      # iki el: demet solda, kâğıt sağda; sonra yalnız demet
			Engine.time_scale = 1.0
			await o.bekle(0.5)
			await o.kare("liste%d" % idx)
			await o.bekle(2.4)
			await o.kare("demet%d" % idx)
			Engine.time_scale = 3.0
	Engine.time_scale = 1.0
	await dik(9, false)
	await o.kadar(func(): return ch.phase == "door", 30.0)
	# 1) Çavuş deniz kapısına inerken komşu onu çağırır: yürüyüş kesilmeli, kiliseye düz gitmeli
	Engine.time_scale = 1.0
	pl.global_position = Vector3(-0.8, 0.05, -30.0)
	ch.cavus.global_position = Vector3(1.2, 0.0, -26.0)
	ch._cavus_indi = false
	ch._cavus_iner()
	await o.bekle(1.5)
	var z0: float = ch.cavus.global_position.z
	print("DO2 CAVUS inis z=%.2f" % z0)
	ch._call_cavus()
	var son: Vector3 = ch.cavus.global_position
	var ters := 0
	for i in 24:
		await o.bekle(0.5)
		var p: Vector3 = ch.cavus.global_position
		var hiz: float = Vector2(p.x - son.x, p.z - son.z).length() / 0.5
		if p.z > son.z + 0.02:
			ters += 1
		print("DO2 CAVUS %.1f sn z=%.2f hiz=%.2f yon=%.0f" % [i * 0.5 + 0.5, p.z, hiz, rad_to_deg(ch.cavus.rotation.y)])
		if i == 3:
			await o.bak(p + Vector3(0, 1.2, 0))
			await o.kare("cavus_gelir")
		son = p
		if ch.phase != "door" or absf(p.z - Petrion.CHURCH_Z) < 7.0:
			break
	print("DO2 CAVUS ters adim=", ters)
	# 2) Yangın evinin önünde 60 sn kıpırdamadan: kaç kez yıkılır, kalkınca kaç sn rahat kalır, söz kaç kez duyulur
	Engine.time_scale = 3.0
	var w := 0.0
	while ch.phase != "fire" and w < 150.0:
		if ch._cavus_follow and ch.cavus.global_position.distance_to(pl.global_position) > 10.0 and ch.phase == "door":
			pl.global_position = ch.cavus.global_position + Vector3(0.6, 0.05, -2.0)
		elif ch.hud._hedef_ham == TranslationServer.translate("UI_OBJ39O_ICERI"):
			pl.global_position = Vector3(-2.6, 0.05, -44.5)
		await o.bekle(0.5)
		w += 0.5
	durum("yangin")
	Engine.time_scale = 1.0
	await o.kadar(func(): return not pl.frozen and not ch.hud.line_open, 30.0)
	var im: Vector3 = ch._cumba_isareti(pl.global_position)
	pl.global_position = Vector3(im.x, 0.05, im.z)
	await o.bak(im + Vector3(0, 2.0, 0))
	var n0: int = ch._tile_n
	var yik := 0
	var kalk := -1.0
	var enaz := 99.0
	var yerde := false
	var soz := 0
	var sozde := false
	var kiremit: String = TranslationServer.translate("D39O_S_TILE")
	var t0: float = o.t
	hizli = false
	while o.t - t0 < 60.0:
		ch.roof_left = maxf(ch.roof_left, 60.0)
		if pl.is_down and not yerde:
			yik += 1
			if kalk >= 0.0:
				enaz = minf(enaz, o.t - kalk)
			if yik <= 2:
				await o.kare("yikildi%d" % yik)
		elif yerde and not pl.is_down:
			kalk = o.t
		yerde = pl.is_down
		var v := yazi_var(ch.hud, kiremit)
		if v and not sozde:
			soz += 1
		sozde = v
		await o.bekle(0.05)
	print("DO2 KIREMIT 60 sn: dusen=", ch._tile_n - n0, " yikilma=", yik, " soz=", soz, " kalkinca en kisa rahat=%.1f sn" % enaz)
	await o.kare("yangin_onu")
	bitti = true


## Bu söz şu an ekranda görünen bir yazıda mı
func yazi_var(n: Node, soz: String) -> bool:
	for l in n.find_children("*", "", true, false):
		if (l is Label or l is RichTextLabel) and l.is_visible_in_tree() and String(l.text) != "" and String(l.text).length() > 6 and soz.contains(String(l.text).strip_edges().left(12)):
			return true
	return false

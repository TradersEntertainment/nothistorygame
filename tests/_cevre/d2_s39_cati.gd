extends RefCounted
## 39o: tayfayla karşılaşma, merdiveni tutan, kiremit, çatının çöküşü ve son yürüyüş; oyuncu gibi (söz olayla basılan "advance" ile geçilir; hizli=false iken dinlenir)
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
			Engine.time_scale = 3.0
	Engine.time_scale = 1.0
	await dik(9, false)
	await o.kadar(func(): return ch.phase == "door", 30.0)
	# 1) Tam kapının önünde bekleyen oyuncu: tayfa gelince yüzü kameranın içine girmesin
	pl.global_position = Vector3(-2.9, 0.05, -46.4)
	await o.bak(Vector3(-4.5, 1.5, -46.0))
	hizli = false
	await o.kadar(func(): return ch._met, 40.0)
	await o.bekle(0.9)
	print("DO2 TAYFA yuz arasi=%.2f" % Vector2(pl.global_position.x - ch.sailors[0].global_position.x, pl.global_position.z - ch.sailors[0].global_position.z).length())
	await o.kare("tayfa_yuz")
	# Tezkire hakkı: tayfanın kendi sözü E ile geçilir, hak yanmaz; sözü bitince aynı E tezkireyi gösterir
	var basilan := 0
	var u := 0.0
	while u < 40.0 and (ch.hud.line_open or pl.frozen):
		await o.bak(ch.sailors[0].global_position + Vector3(0, 1.4, 0))
		if ch.hud.line_open:
			basilan += 1
			await o.bas("interact")
			print("DO2 TEZKIRE soz surerken E ", basilan, " hak yanan=", ch.tez_used, " istem='", ch.hud.prompt_text(), "'")
		await o.bekle(0.5)
		u += 0.6
	await o.bak(ch.sailors[0].global_position + Vector3(0, 1.4, 0))
	await o.bekle(0.4)
	print("DO2 TEZKIRE soz bitti hak yanan=", ch.tez_used, " istem='", ch.hud.prompt_text(), "' odak=", pl.focus_id)
	await o.kare("tezkire_istem")
	if ch.tez_used == 0:
		await o.bas("interact")
	await o.bekle(0.8)
	print("DO2 TEZKIRE gosterildi hak yanan=", ch.tez_used)
	await o.kare("tezkire")
	for i in 5:
		if ch.hud.line_open:
			await o.bas("interact")
		await o.bekle(0.5)
	print("DO2 TEZKIRE yanit gecildi hak yanan=", ch.tez_used)
	hizli = true
	await o.kadar(func(): return not pl.frozen, 30.0)
	# Çavuş çağrılmış sayılır; yanında yürünür
	ch._cavus_indi = true
	ch._call_cavus()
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
	# 2) Merdiven gelir, kaldırılır, dibi tutulur
	pl.global_position = Vector3(-0.6, 0.05, -35.6)
	await o.kadar(func(): return ch._merdiven_var, 30.0)
	var dip: Vector3 = ch._merdiven.global_position
	for i in 4:
		await o.bak(dip + Vector3(-0.4, 1.5, 0.3))
		await o.kare("kalkis%d" % i)
		await o.bekle(0.7)
	var kim = ch.townsfolk[2]
	pl.global_position = dip + Vector3(1.3, 0.05, -1.0)
	await o.bak(kim.global_position + Vector3(0, 1.2, 0))
	await o.kare("tutan_on")
	pl.global_position = dip + Vector3(1.5, 0.05, 1.7)
	await o.bak(kim.global_position + Vector3(0, 1.2, 0))
	await o.kare("tutan_yan")
	durum("merdiven")
	pl.global_position = dip + Vector3(0.75, 0.05, 0.0)
	await o.bak(dip + Vector3(-1.2, 2.4, 0))
	await o.bekle(0.2)
	Input.action_press("move_forward")
	await o.bekle(0.55)
	Input.action_release("move_forward")
	await o.kare("tirman")
	print("DO2 TIRMAN merdivende=", pl.ladder != null)
	Input.action_press("move_forward")
	await o.kadar(func(): return pl.ladder == null, 6.0)
	Input.action_release("move_forward")
	await o.bekle(0.3)
	durum("cumba")
	await o.kare("cumba")
	# 3) Evin önünde kıpırdamadan 40 sn: kaç kiremit, kaç yıkılma, kalkınca kaç sn rahat, söz kaç kez
	hizli = false
	var yer := Vector3(-1.9, 0.05, -34.6)
	pl.global_position = yer
	await o.bak(Vector3(-4.5, 2.4, -33.4))
	var n0: int = ch._tile_n
	var yik := 0
	var kalk := -1.0
	var enaz := 99.0
	var yerde := false
	var son_n := n0
	var t0: float = o.t
	while o.t - t0 < 40.0:
		ch.roof_left = maxf(ch.roof_left, 30.0)
		if ch._tile_n != son_n:
			son_n = ch._tile_n
			if kalk >= 0.0:
				enaz = minf(enaz, o.t - kalk)
				kalk = -1.0
		if pl.is_down and not yerde:
			yik += 1
		elif yerde and not pl.is_down:
			kalk = o.t
		yerde = pl.is_down
		await o.bekle(0.05)
	print("DO2 KIREMIT 40 sn: dusen=", ch._tile_n - n0, " yikilma=", yik, " kalkinca ilk kiremide en kisa=%.1f sn" % enaz)
	await o.kadar(func(): return not pl.is_down, 8.0)
	# 4) Çatı iner: merdiven devrilir, cumba kapanır
	pl.global_position = Vector3(1.2, 0.05, -36.2)
	await o.bak(Vector3(-3.9, 3.0, -32.6))
	ch.roof_left = 0.3
	await o.kadar(func(): return ch.roof_fell, 5.0)
	for i in 9:
		await o.kare("cokus%d" % i)
		await o.bekle(0.28)
	await o.kadar(func(): return not pl.frozen, 40.0)
	durum("cokuk")
	await o.bak(Vector3(-3.9, 3.0, -32.4))
	await o.kare("cokuk_on")
	pl.global_position = Vector3(-0.4, 0.05, -31.0)
	await o.bak(Vector3(-4.3, 3.9, -32.6))
	await o.kare("cokuk_cumba")
	pl.global_position = Vector3(-0.9, 0.05, -36.6)
	await o.bak(Vector3(-4.5, 4.0, -36.0))
	await o.kare("cokuk_pencere")
	pl.global_position = Vector3(-0.2, 0.05, -28.6)
	await o.bak(Vector3(-2.4, 0.1, -30.4))
	await o.kare("yatan_merdiven")
	print("DO2 GRUP merdiven grupta=", ch._merdiven.is_in_group("ladder"))
	# 5) Nöbet: söz sürerken kalkılıp yürünür, çavuşa dönülür, deniz kapısına yürünür
	hizli = true
	await o.kadar(func(): return ch.phase == "watch" and not pl.frozen, 60.0)
	await o.bekle(0.5)
	await o.git(Vector3(-1.4, 0, -39.4), 8.0, false, 0.5)
	await o.bak(Vector3(-1.2, 0.6, -41.5))
	await o.bekle(0.3)
	await o.bas("interact")
	await o.kadar(func(): return ch.hud.is_choosing(), 60.0)
	hizli = false
	ch.hud._choice_made.emit(2)
	await o.kadar(func(): return ch.hud._hedef_ham == TranslationServer.translate("UI_OBJ39O_PHOTO"), 40.0)
	await o.bekle(0.8)
	durum("kalkti")
	print("DO2 SERBEST donuk=", pl.frozen, " pinned=", pl.pinned)
	await o.git(Vector3(-1.4, 0, -43.4), 8.0, false, 0.5)
	await o.bak(Vector3(-4.5, 1.8, -46.0))
	await o.kare("nihat_anlatir")
	await o.kadar(func(): return is_instance_valid(ch.cam), 40.0)
	await o.bekle(0.8)
	await o.bak(Vector3(-4.5, 1.8, -46.0))
	await o.bas("interact")
	await o.kadar(func(): return ch.hud._hedef_ham == TranslationServer.translate("UI_OBJ39O_VEDA"), 20.0)
	await o.bekle(0.4)
	await o.bak(ch.cavus.global_position + Vector3(0, 1.4, 0))
	await o.kare("veda_hedef")
	durum("veda")
	await o.git(ch.cavus.global_position + Vector3(-0.9, 0, 1.6), 10.0, false, 0.5)
	await o.bak(ch.cavus.global_position + Vector3(0, 1.5, 0))
	await o.bekle(1.2)
	await o.kare("veda")
	await o.kadar(func(): return ch.hud._hedef_ham == TranslationServer.translate("UI_OBJ39O_SOKAK"), 30.0)
	durum("sokak")
	await o.git(Vector3(0.6, 0, -30.0), 7.0, false, 0.6)
	await o.kare("sokak1")
	await o.git(Vector3(0.6, 0, -8.0), 9.0, false, 0.6)
	await o.kare("sokak2")
	print("DO2 SONUC sonuc=", ch._outcome, " cati_indi=", ch.roof_fell)
	bitti = true


## Bu söz şu an ekranda görünen bir yazıda mı
func yazi_var(n: Node, soz: String) -> bool:
	for l in n.find_children("*", "", true, false):
		if (l is Label or l is RichTextLabel) and l.is_visible_in_tree() and String(l.text) != "" and String(l.text).length() > 6 and soz.contains(String(l.text).strip_edges().left(12)):
			return true
	return false

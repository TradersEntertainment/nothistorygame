extends RefCounted
## Yürürken süren konuşma: söz akarken oyuncu serbesttir. Konuşanın yanından `menzil`den çok uzaklaşırsa sıradaki söz onu
## bekler, dönünce kaldığı yerden sürer; satır kaybolmaz, sıra ve ses aynı kalır. Işınlanan test botunda beklenmez.
## satirlar: [["SPK_X", "ANAHTAR"], ...]; araya konan Callable o an çalışır (bakış, jest). ayar: hud.soz_akisi'nin tarifi
## ("is": yolda E bakılan kişinindir · "birakilmaz" · "is_sozu"); hud.kisiyle_konus kalan satırları da düşürür


## İşin gövdesini örten başka etkileşim kutularını kapatır (Asır'ın kutusu tezgâhtaki şapkayı içine alıyor, bakış hep ona
## takılıyordu). Dönen listeyi iş bitince `ac`a ver.
static func yalniz_bu(govde: StaticBody3D, menzil := 2.4) -> Array:
	var kapali: Array = []
	for n in govde.get_tree().get_nodes_in_group("interact_govde"):
		var b := n as CollisionObject3D
		if b != null and b != govde and b.collision_layer != 0 and b.global_position.distance_to(govde.global_position) < menzil:
			kapali.append([b, b.collision_layer])
			b.collision_layer = 0
	return kapali


static func ac(kapali: Array) -> void:
	for k: Array in kapali:
		if is_instance_valid(k[0]):
			(k[0] as CollisionObject3D).collision_layer = k[1]


static func oyna(hud: Hud, player: Player, satirlar: Array, yaninda: Node3D = null, menzil := 8.0, ayar := {}) -> void:
	player.frozen = false
	for s: Variant in satirlar:
		if s is Callable:
			(s as Callable).call()
			continue
		var bekledi := 0.0
		var cagri := ""
		# Donuk oyuncu yanaşamaz: o beklenmez (söz de bölüm de sonsuza dek dururdu)
		while yaninda != null and not GameState.autotest and is_instance_valid(yaninda) and is_instance_valid(player) \
				and not player.frozen and player.global_position.distance_to(yaninda.global_position) > menzil:
			await hud.get_tree().process_frame
			if not is_instance_valid(hud) or not hud.is_inside_tree():      # bölüm menüden kapandı
				return
			# Uzaklaşan oyuncu sözün onu beklediğini bilmiyordu (hedef boş, bölüm sessizce duruyordu): başka hedef yoksa
			# konuşanı gösterir, dönünce kaldırır (hud.soz_akisi'ndeki gibi)
			bekledi += hud.get_process_delta_time()
			if bekledi > 2.5 and cagri == "" and hud._hedef_ham == "" and is_instance_valid(yaninda):
				cagri = hud.tr("UI_OBJ_LISTEN_TO") % _ad(hud, yaninda, satirlar)
				hud.set_objective(cagri, yaninda, 1.9)
		if cagri != "" and hud._hedef_ham == cagri:
			hud.set_objective("")
		await hud.soz_akisi([s], ayar)


## Beklenen kişinin adı: satırlardan sahnede ona ait olanı
static func _ad(hud: Hud, kim: Node3D, satirlar: Array) -> String:
	for s: Variant in satirlar:
		if s is Array and hud.find_speaker(s[0]) == kim:
			return hud.tr(s[0])
	for s: Variant in satirlar:
		if s is Array and not hud._is_player_voice(s[0]):
			return hud.tr(s[0])
	return "..."

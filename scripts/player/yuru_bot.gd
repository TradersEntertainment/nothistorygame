extends RefCounted
## YURU BOT: sınama botunun yürüyüşü ve E tuşu. Gerçek tuşlara basar: oyuncu gibi yürür, çarpar, takılır, düşer.
##   const YuruBot := preload("res://scripts/player/yuru_bot.gd")
##   var r := await YuruBot.git(player, hedef, {"bak": nokta, "ad": "kapi", "etiket": "TASIMA28OYURU", "sayac": _yz})
##   await YuruBot.bas(player)      # E'ye basar (3 kare), bırakır (6 kare)
## Döner: {"sure", "yol", "takil", "dus", "kalan", "kesik"}; "sayac" verilirse bacak, takilma, dusme, sure, yol toplamlarını ona ekler.

const AYAR := {
	"yuru": true,             # yanlış: yürümez (kare çekiminde çağıran oyuncuyu kendisi ışınlar), yalnız döner ve sayar
	"bak": Vector3.INF,       # varınca bakılacak nokta
	"var": 0.35,              # bu kadar yaklaşınca varmış sayılır (m)
	"ilerleme": 0.2,          # en yakın uzaklık bu kadar kısalırsa ilerliyor sayılır (m)
	"takil_sn": 6.0,          # bu kadar süre ilerleyemezse takılmıştır
	"sure": 40.0,             # en çok yürüyüş (sn)
	"bekle": Vector2i(4, 4),  # vardıktan ve döndükten sonra beklenen fizik karesi
	"zipla": false,           # zıplayarak başlar
	"iptal": Callable(),      # () -> bool: doğruysa bacak yarıda kalır
	"dustu": Callable(),      # () -> bool: bu karede düştü mü (boş: saniyede 7 m'den hızlı iniyor)
	"dus_dur": false,         # düşünce bacak biter
	"dus_bir": false,         # sayaca bacak başına en çok bir düşme yazılır
	"tutulunca_bekle": false, # oyuncu donmuş ya da yerdeyse bekler, takılma saymaz
	"her_kare": Callable(),   # () -> void: çağıranın kendi ölçüsü
	"ad": "", "etiket": "",   # etiket boşsa satır basmaz
	"sayac": {},
}


static func git(player: Player, hedef: Vector3, ayar := {}) -> Dictionary:
	var a := AYAR.merged(ayar, true)
	var agac := player.get_tree()
	var r := {"sure": 0.0, "yol": 0.0, "takil": 0, "dus": 0, "kalan": INF, "kesik": false}
	var son := player.global_position
	var iz := 0.0
	var iptal: Callable = a["iptal"]
	var dustu: Callable = a["dustu"]
	var her: Callable = a["her_kare"]
	if a["yuru"]:
		if a["zipla"]:
			player.face(Vector3(hedef.x, player.global_position.y + 1.4, hedef.z))
			Input.action_press("move_forward")
			Input.action_press("jump")
			for k in 3:
				await agac.physics_frame
			Input.action_release("jump")
		while r["sure"] < float(a["sure"]):
			if iptal.is_valid() and iptal.call():
				r["kesik"] = true
				break
			if a["tutulunca_bekle"] and (player.frozen or player.is_down):
				Input.action_release("move_forward")
				await agac.physics_frame
				iz += player.get_physics_process_delta_time()
				r["sure"] += player.get_physics_process_delta_time()
				continue
			player.face(Vector3(hedef.x, player.global_position.y + 1.4, hedef.z))
			Input.action_press("move_forward")
			await agac.physics_frame
			r["sure"] += player.get_physics_process_delta_time()
			var p := player.global_position
			r["yol"] += Vector2(p.x - son.x, p.z - son.z).length()
			son = p
			if (dustu.call() if dustu.is_valid() else player.velocity.y < -7.0):
				r["dus"] += 1
				if a["dus_dur"]:
					break
			if her.is_valid():
				her.call()
			var d := Vector2(p.x - hedef.x, p.z - hedef.z).length()
			if d < r["kalan"] - float(a["ilerleme"]):
				r["kalan"] = d
				iz = r["sure"]
			if d < float(a["var"]):
				break
			if r["sure"] - iz > float(a["takil_sn"]):
				r["takil"] = 1
				break
		Input.action_release("move_forward")
	var bekle: Vector2i = a["bekle"]
	for k in bekle.x:
		await agac.physics_frame
	if a["bak"] != Vector3.INF and not r["kesik"]:
		player.face(a["bak"])
		for k in bekle.y:
			await agac.physics_frame
	var s: Dictionary = a["sayac"]
	if not s.is_empty():
		for k: Array in [["bacak", 1], ["takilma", r["takil"]], ["dusme", mini(r["dus"], 1) if a["dus_bir"] else r["dus"]], ["sure", r["sure"]], ["yol", r["yol"]]]:
			s[k[0]] = s.get(k[0], 0) + k[1]
	if a["etiket"] != "":
		print("%s bacak=%s sure=%.1f yol=%.1f takilma=%d dusme=%d%s son=%s odak=%s" % [a["etiket"], a["ad"], r["sure"], r["yol"], r["takil"], r["dus"],
			" kesik=%s" % r["kesik"] if iptal.is_valid() else "", player.global_position.snapped(Vector3.ONE * 0.1), player.focus_id])
	return r


## Gerçek etkileşim tuşu: bas, 3 kare, bırak, 6 kare
static func bas(player: Player, tus := "interact", bas_kare := 3, birak_kare := 6) -> void:
	for on: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = tus
		ev.pressed = on
		Input.parse_input_event(ev)
		for k in (bas_kare if on else birak_kare):
			await player.get_tree().physics_frame

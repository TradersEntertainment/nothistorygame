extends Node
## Tarayıcı kareleri, oyuncunun kamerasından. kapak.sh --kod='load("res://tests/_cevre/tarayici_kare.gd").new().kos(ch, pl, "is")'
var ch: Node
var pl: Node
var out := "C:/oyun/kare/ajan/tarayici/"


func kos(c: Node, p: Node, is_: String) -> void:
	ch = c
	pl = p
	c.get_tree().root.add_child(self)
	DirAccess.make_dir_recursive_absolute(out)
	if is_.begins_with("zincir"):
		# "zincir:liste": yollar koşu başlarken dosyadan okunur (sırada beklerken değiştirilebilsin)
		var l := is_.split(":").slice(1)
		if l[0] == "liste":
			l = FileAccess.get_file_as_string("C:/oyun/log/ekip/tarayici_liste.txt").strip_edges().split(":")
		# Sırada beklerken araya giren öncelikli yollar (tek satır, ":" ile): önce onlar
		var on := "C:/oyun/log/ekip/tarayici_once.txt"
		if FileAccess.file_exists(on):
			l = FileAccess.get_file_as_string(on).strip_edges().split(":", false) + l
			DirAccess.remove_absolute(on)
		for ad in l:
			await zincir(ad)
	elif is_.begins_with("seyir"):
		await seyir(is_.split(":"))
	else:
		await call(is_)
	print("TARAYICI KARE bitti")
	get_tree().quit()


func bek(s: float) -> void:
	await get_tree().create_timer(s).timeout


func cek(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		print("KAPAK (görüntüsüz) ", ad)
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + ad + ".jpg", 0.92)
	print("KAPAK ", ad)


## 7: ekran dört hâlde (uzak, yakın, dalga, taranıyor, bulundu)
func ekran() -> void:
	var t: Node = pl.tarayici
	ch.phase = "test"
	pl.frozen = false
	pl.show_remote(true)
	pl.tarayici_ac(true)
	await bek(1.5)
	ch.set_process(false)
	for a: Array in [["yok", 0.0], ["orta", 0.45], ["dip", 0.97]]:
		t.yakin = a[1]
		await bek(1.3)
		await cek("ekran_" + a[0])
	t.izler = func(): return [ch._traces[ch._traces.keys()[0]]["node"]]
	t.dalga()
	await bek(0.35)
	await cek("ekran_dalga1")
	await bek(0.45)
	await cek("ekran_dalga2")
	await bek(1.5)
	t.tara_basla()
	t.tara_ilerle(0.6)
	await bek(0.8)
	await cek("ekran_tara")
	t.tara_bitti("Mürekkep lekesi", tr("UI_TARA_SICAK"))
	await bek(0.6)
	await cek("ekran_bulundu")
	pl.tarayici_ac(false)
	await bek(1.2)
	await cek("ekran_cep")
	pl.hand_gesture("reach")
	await bek(0.14)
	await cek("ekran_cep_uzan")


func git(x: Vector3, b: Vector3) -> void:
	pl.global_position = x
	pl.velocity = Vector3.ZERO
	pl.face(b)


func bas(eylem: String) -> void:
	var e := InputEventAction.new()
	e.action = eylem
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var u := InputEventAction.new()
	u.action = eylem
	Input.parse_input_event(u)


## 3: Büro'da cep, garajda ilk ele alış, G ile dalga, E ile tarama
func garaj() -> void:
	var s := 0.0
	while pl.frozen and s < 40.0:
		await bek(0.5)
		s += 0.5
	await bek(0.5)
	await cek("3_buro_cep")
	ch._load_garage()
	ch.hud.set_fez(true)
	ch.phase = "garage"
	ch.hud.marker.hide_near = 1.0
	await bek(1.0)
	git(Vector3(0.6, 0.05, 2.3), Vector3(-0.8, 0.5, -1.0))
	pl.frozen = false
	ch._tarayici_cikar()
	ch._trace_objective()
	await bek(1.6)
	await cek("3_ilk")
	await bas("use_item")
	await bek(0.12)
	await cek("3_dalga1")
	await bek(0.2)
	await cek("3_dalga2")
	await bek(0.5)
	await cek("3_dalga3")
	await bek(2.5)
	var n: Node3D = ch._clue_nodes["clue:shells"]
	git(n.global_position + Vector3(1.1, 0.05, 0.9), n.global_position)
	await bek(1.2)
	await cek("3_yakin")
	ch._scan("clue:shells")
	await bek(0.7)
	await cek("3_tara")
	await bek(1.3)
	await cek("3_ad")
	await bek(3.0)
	await cek("3_ad2")
	ch._interrogation()
	await bek(3.5)
	await cek("3_sorgu")


## Bölümü kendi akışıyla oynar, oyuncunun kamerasından her `ara` saniyede kare alır: "seyir:<ad>:<sure>:<ara>[:<basla>][:yanlis|kacir]".
## Basılı tutma istemlerine 1 sn sonra basar, frekansı bulur (yanlis: bulmaz), serbest kalınca hedefe gidip E'ye basar, seçimde ilkini alır.
func seyir(a: PackedStringArray) -> void:
	var ad := a[1]
	var sure := float(a[2])
	var ara := float(a[3])
	var basla := float(a[4]) if a.size() > 4 else 0.0
	var tarz := a[5] if a.size() > 5 else ""
	var t := 0.0
	var son := -99.0
	var qt := 0.0
	var no := 0
	var gitti := 0.0
	var bitis := 0.0
	var soz := ""
	var iz := ""
	var ayni := 0.0
	var satir := 0.0
	var tamam := false
	while t < sure:
		await get_tree().process_frame
		if not is_instance_valid(ch) or not is_instance_valid(pl):
			break
		var dt := minf(get_process_delta_time(), 0.2)
		t += dt
		if (ad.begins_with("13") or ad.begins_with("14")) and String(ch._outcome) != "":      # bölüm bitti: son karelerden sonra sıradaki yola
			bitis += dt
			if bitis > (7.0 if ad.begins_with("13") else 16.0):
				break
		var hud: Node = ch.hud
		var tut := false
		for c in hud.get_children():
			if c is RadioTuner and tarz != "yanlis":
				c.freq = c.target
				tut = true
		var q: Label = hud._qte
		qt = qt + dt if q.visible else 0.0
		var kirmizi := q.visible and q.text.contains("[R]")
		if q.visible and qt > 1.2 and not (kirmizi and tarz == "kacir"):
			if kirmizi:
				Input.action_press("red_button")
			elif q.text == tr("UI_CH13_ALKIS") or q.text == tr("UI_CH13_TEMPO"):      # art arda basılan iş
				tut = fmod(t, 0.7) < 0.35
			else:
				tut = true
		else:
			Input.action_release("red_button")
		if hud._choice_box.visible and hud._choice_box.get_child_count() > 0 and fmod(t, 2.0) < dt:
			hud._choice_made.emit(secim(ad, hud))
		if hud._typing and fmod(t, 0.22) < dt:
			hud._type_hits += 1
		# Sözler okununca geçilir (oyuncunun bastığı tuşla): koşu payına iki kat yol sığar. Her satırın dolu hâli bir kare
		# acele: işini sözden önce yapan oyuncu (sözleri geçmez, serbest kalır kalmaz işe basar; iki bekleme birbirini beklemesin)
		if not hud.line_open or tarz == "acele":
			satir = 0.0
			tamam = false
		else:
			satir += dt
			if not tamam and satir > 1.2:
				await bas("advance")
				tamam = true
			elif tamam and satir > 1.6:
				if t - son >= 1.4:
					son = t
					await cek("%s_%02d_%03d" % [ad, no, int(t)])
					no += 1
				await bas("advance")
				satir = 0.3
				tamam = false
		# Serbestken konuşana bir kez dönülür (kim, nerede, ne yapıyor görünsün)
		if not pl.frozen and hud.line_open and str(hud.simdiki.get("anahtar", "")) != soz:
			soz = str(hud.simdiki.get("anahtar", ""))
			var kisi: Variant = hud.simdiki.get("kisi")
			if is_instance_valid(kisi) and kisi != pl and pl.global_position.distance_to(kisi.global_position) < 14.0:
				pl.face(kisi.global_position + Vector3(0, 1.3, 0))
				await bek(0.7)
				await cek("%s_soz_%s" % [ad, soz])
		var hd: Variant = hedef(hud)
		if ad.begins_with("11"):
			var ph: String = ch.phase
			if hd == null and ph == "seek" and t > 9.0 and not pl.frozen and not ch._taraniyor:
				hd = (ch._izler[ch._iz_no][0] if ch._iz_no < ch._izler.size() else ch.tolga_npc).global_position      # sıradaki ize, sonra Tolga'ya
			if bitti11(hd):
				bitis += dt
				if bitis > 9.0:
					break
			# Kaçarken ve kovalarken ileri tuşu ve koşma basılı
			var kos_: bool = not pl.frozen and hud._objective.text in [tr("UI_OBJ11_KAC"), tr("UI_OBJ11_KOS")]
			for e: String in ["move_forward", "sprint"]:
				if kos_ and not Input.is_action_pressed(e):
					Input.action_press(e)
				elif not kos_ and Input.is_action_pressed(e):
					Input.action_release(e)
			if kos_ and hud._objective.text == tr("UI_OBJ11_KOS") and is_instance_valid(ch.tolga_npc) and ch.tolga_npc.visible:
				pl.face(ch.tolga_npc.global_position + Vector3(0, 1.2, 0))
			if kos_:
				hd = null
		if ad.begins_with("7"):
			hd = yedi(ad)
			if ch.phase == "done":
				bitis += dt
				if bitis > 1.5:
					break
		# Aynı hedefte söz de yokken 40 sn: yol takıldı, sıradakine geçilir
		var im := "%s|%s|%s" % [hud._objective.text if hud.get("_objective") else "", hd, soz]
		ayni = ayni + dt if im == iz and not hud.line_open else 0.0
		iz = im
		if ayni > 40.0 and tarz in ["", "acele"]:
			print("TAKILDI %s: %s odak=%s donuk=%s" % [ad, im, pl.focus_id, pl.frozen])
			await cek("%s_takildi" % ad)
			break
		if not pl.frozen and hd != null:
			gitti += dt
			if gitti > (0.5 if tarz == "acele" else 3.0):
				var hp: Vector3 = hd
				var hy := hp + Vector3(0, 0.12 if hp.y > 0.5 else 0.7, 0)
				git(yanas(hp, hy, 0.0 if ad.begins_with("14") or ad.begins_with("13") or ad.begins_with("3") else 0.4), hy)
				await bek(0.3)
				print("ODAK %s hedef=%s yer=%s odak=%s" % [ad, hp, pl.global_position, pl.focus_id])
				await cek("%s_odak" % ad)
				await bas("interact")
				gitti = 0.0
		if tut:
			Input.action_press("interact")
		else:
			Input.action_release("interact")
		if t >= basla and t - son >= ara:
			son = t
			await cek("%s_%02d_%03d" % [ad, no, int(t)])
			no += 1


## 7: sıradaki iş (tanık, iz, "gor": Tolga'yı uzaktan görmek, rapor). Dönüş: gidilecek yer
const SIRA7 := {"7": ["kadri", "trace:kitchen", "gor", "report"], "7cay": ["guards", "trace:artillery", "gor", "report"], "7kayip": ["trace:otag", "report"],
	"7cadir": ["trace:tent", "gor", "report"], "7pazar": ["trace:market", "gor", "report"], "7dis": ["trace:outside", "sicak", "report"],
	"7hucre": ["giustiniani", "trace:cell", "sicak", "report"], "7taniktan": ["lutfi", "report"], "7acele": ["trace:cell", "sicak", "report"]}

func yedi(ad: String) -> Variant:
	if ch.phase != "free" or ch._busy:
		return null
	for i: String in SIRA7.get(ad, []):
		if i.begins_with("trace:"):
			if not ch._scanned.has(i.trim_prefix("trace:")):
				return (ch._traces[i.trim_prefix("trace:")]["node"] as Node3D).global_position
		elif i == "gor":
			if not ch._goruldu:
				if ch._iz_tut < 0.0:
					var tl: Node3D = ch._tolga
					git(ch._clear_view(tl.global_position, tl), tl.global_position + Vector3(0, 1.1, 0))
				return null
		elif i == "sicak":      # sıcak izin başında durur: gördüğü sahne orada yaşanır (hemen uzaklaşınca sahne atlanıyordu)
			if not ch._goruldu:
				return null
		elif i == "report":
			return ch.door.global_position + Vector3(1.0, 0.55, -0.7)
		elif not ch._talked.has(i):
			return (ch._npc_node(i) as Node3D).global_position
	return null


func bitti11(_hd: Variant) -> bool:
	return String(ch._outcome) != ""


## Seçimde alınacak satır: sayı (sıra) ya da art arda seçimlerin metin anahtarları
var _sec_no := 0

func secim(ad: String, hud: Node) -> int:
	var s: Variant = SEC.get(ad, 0)
	var dugme: Array = hud._choice_box.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion())
	if s is Array:
		var k := tr((s as Array)[mini(_sec_no, (s as Array).size() - 1)]).trim_prefix("⏱ ")
		_sec_no += 1
		for i in dugme.size():
			if (dugme[i] as Button).text.contains(k):
				return i
		return 0
	return mini(int(s), dugme.size() - 1)


## Hedefin yanında, onu gören ve bir şeyin içinde olmayan yer (duvarın dibine düşüyordu)
func yanas(hp: Vector3, bak: Vector3, yuk: float) -> Vector3:
	var ham := Vector3(pl.global_position.x - hp.x, 0, pl.global_position.z - hp.z)
	var y: float = pl.global_position.y + yuk
	var d: PhysicsDirectSpaceState3D = pl.get_world_3d().direct_space_state
	var ilk := atan2(ham.x, ham.z)
	for r: float in [1.3, 1.8, 0.9]:
		for k: int in [0, 1, -1, 2, -2, 3, -3, 4]:
			var a := ilk + k * PI / 4.0
			var p := Vector3(hp.x + sin(a) * r, y, hp.z + cos(a) * r)
			var bos := PhysicsShapeQueryParameters3D.new()
			var s := SphereShape3D.new()
			s.radius = 0.3
			bos.shape = s
			bos.transform.origin = p + Vector3(0, 0.75, 0)
			bos.collision_mask = 1
			bos.exclude = [pl.get_rid()]
			if not d.intersect_shape(bos, 1).is_empty():
				continue
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.6, 0), bak, 1, [pl.get_rid()])
			var c := d.intersect_ray(q)
			if c.is_empty() or (c["position"] as Vector3).distance_to(bak) < 0.6:
				return p
	return Vector3(hp.x, y, hp.z) + ham.limit_length(1.5)


## Hedef işaretinin yeri: düğüm, nokta ya da işlev
func hedef(hud: Node) -> Variant:
	if not is_instance_valid(hud.marker):
		return null
	var h: Variant = hud.marker.get("target")
	if h is Callable:
		h = (h as Callable).call()
	if h is Vector3:
		return h
	return (h as Node3D).global_position if is_instance_valid(h) and h is Node3D and h.is_inside_tree() else null


## 11: gece ordugâh. Arama başlayınca alet elde, dalga, Tolga'ya yaklaşma; büyük patlamada çukur; iz yoksa üç ateş
func onbir() -> void:
	var s := 0.0
	while not ch.phase in ["seek", "ara"] and s < 240.0:
		await bek(0.5)
		s += 0.5
	await bek(2.0)
	await cek("11_bas")
	await bas("use_item")
	await bek(0.35)
	await cek("11_dalga")
	await bek(4.0)
	var tl: Node3D = ch.tolga_npc
	if is_instance_valid(tl) and tl.visible:
		var g := tl.global_position
		for u: float in [16.0, 7.0]:
			git(g + Vector3(u * 0.8, 0.6, u * 0.6), g + Vector3(0, 1.2, 0))
			await bek(1.4)
			await cek("11_tolga_%d" % int(u))
	if ch.day.cannon and not ch.day.cannon.visible:
		var c: Vector3 = ch.day.cannon.global_position
		git(c + Vector3(-6.0, 0.4, 4.5), c)
		await bek(1.0)
		await cek("11_cukur")
	if ch.phase == "ara":
		for p: Vector3 in [Vector3(-4.0, 0, 9.0), Vector3(-12.0, 0, -2.0), Vector3(11.0, 0, -3.0)]:
			git(p + Vector3(5.6, 0.5, 2.0), p + Vector3(0, 0.6, 0))
			await bek(1.2)
			await cek("11_ates_%d" % int(p.x))
			git(p + Vector3(2.5, 0.3, 1.0), p)
			await bek(0.6)
		await bek(6.0)
		await cek("11_yok_son")


const SIC := "C:/oyun/kare/ajan/tarayici/sicil/"
const SEC := {"13kal": 1, "14s": 1, "14f": 1, "14i": 1, "11birak": 1,
	"7": ["LOC7_KITCHEN", "UI_CH7_SEND"], "7cay": ["UI_CH7_TEA", "LOC7_ARTILLERY", "UI_CH7_DELAY"], "7kayip": ["LOC7_OTAG"], "7cadir": ["LOC7_TENT", "UI_CH7_SEND"],
	"7pazar": ["LOC7_MARKET", "UI_CH7_DELAY"], "7dis": ["LOC7_OUTSIDE", "UI_CH7_SEND"], "7hucre": ["LOC7_CELL", "UI_CH7_SEND"], "7acele": ["LOC7_CELL", "UI_CH7_SEND"],
	"7taniktan": ["UI_CH7_FORM", "LOC7_TENT", "UI_CH7_SEND"],
	"11": ["UI_CH11_ARREST", "UI_CH11_T_HONEST", "UI_CH11_T_INSURANCE", "UI_CH11_T_RUN"],
	"11kac": ["UI_CH11_ARREST", "UI_CH11_T_HONEST", "UI_CH11_T_RUN"]}      # seçimde ilki yerine alınan

## Tek açılışta birkaç yol: [bölüm, sonuçlar, bayraklar, seyir ayarı]
const YOL := {
	"14": ["14", {13: "13.3"}, {"tolga_fate": "T3"}, "seyir:14:110:3.5"],
	"14s": ["14", {13: "13.1", 11: "11.1", 17: "17.1", 20: "20.1", 22: "22.1", 24: "24.1", 26: "26.1", 29: "29.1", 30: "30.1", 31: "31O.1"},
		{"tolga_arrested": true, "nihat_seen": 1, "edirne_vlad": "kebab", "dossier": {"17": {}, "20": {"photo": SIC + "20.jpg"}, "22": {"photo": SIC + "22o.jpg"},
		"24": {}, "26": {"photo": SIC + "26.jpg"}, "29": {}, "30": {}, "31": {}}}, "seyir:14s:200:3"],
	"14f": ["14", {13: "13.1", 17: "17.1", 20: "20.2"}, {"nihat_rulefree": true, "edirne_vlad": "policy", "dossier": {"17": {}, "20": {"photo": SIC + "20.jpg"}}},
		"seyir:14f:170:3"],
	"14i": ["14", {13: "13.1"}, {"hn_rel": 1}, "seyir:14i:120:3"],
	"14y": ["14", {13: "13.1"}, {"nihat_dismissed": true}, "seyir:14y:90:3"],
	"3": ["3", {}, {}, "seyir:3:330:4"],
	"11": ["11", {6: "6a.1", 7: "7.1", 10: "10Z.1"}, {}, "seyir:11:170:3"],
	"11kac": ["11", {6: "6a.1", 7: "7.1"}, {}, "seyir:11kac:190:3"],
	"11niko": ["11", {6: "6b.4", 7: "7.1"}, {"niko_friend": true}, "seyir:11niko:150:2.5"],
	"11birak": ["11", {6: "6a.1", 7: "7.1"}, {"flying_legend": true}, "seyir:11birak:150:3"],
	"11hik": ["11", {6: "6a.1", 7: "7.1", 8: "8.4", 10: "10B.3"}, {"big_bang": true}, "seyir:11hik:105:3"],
	"damga6": ["6", {4: "4b.1"}, {}, "damga"],      # damga vuranlar: Theodoros (6b), Nuran (Büro: 11, 27)
	"damga11": ["11", {6: "6a.1", 7: "7.1", 10: "10Z.1"}, {}, "damga"],
	"damga27": ["27", {6: "6a.1", 7: "7.1", 10: "10Z.1"}, {}, "damga"],
	"11yok": ["11", {6: "6a.1", 7: "7.2", 10: "10Z.1"}, {}, "seyir:11yok:60:3"],
	"7": ["7", {4: "4a.1", 6: "6a.1"}, {"leblebi_given": true}, "seyir:7:190:3"],
	"7cay": ["7", {4: "4a.2", 6: "6a.3"}, {"guards_break": true, "cannon_taped": true}, "seyir:7cay:210:3"],
	"7kayip": ["7", {4: "4a.1", 6: "6a.1"}, {}, "seyir:7kayip:120:3"],
	"7cadir": ["7", {4: "4a.1", 6: "6a.2"}, {"shown": {"lutfi": ["book"]}}, "seyir:7cadir:170:3"],
	"7pazar": ["7", {4: "4a.1", 6: "6a.4"}, {"goat_caught": true, "has_kaftan": true}, "seyir:7pazar:170:3"],
	"7dis": ["7", {4: "4b.1", 6: "6b.1"}, {}, "seyir:7dis:170:3"],
	"7hucre": ["7", {4: "4b.1", 6: "6b.3"}, {}, "seyir:7hucre:190:3"],
	"7acele": ["7", {4: "4b.1", 6: "6b.3"}, {}, "seyir:7acele:110:4:0:acele"],
	"7kazan": ["7", {4: "4a.1", 6: "6a.1"}, {}, "kazan"],
	"18kese": ["18b", {17: "17.1"}, {}, "kese18"],
	"10btorba": ["10b", {8: "8.1"}, {}, "torba10b"],
	"13balkon": ["13", {8: "8.1", 12: "12.1"}, {}, "balkon"],
	"13acele": ["13", {8: "8.1", 12: "12.1"}, {}, "seyir:13acele:75:3:0:acele"],
	"7taniktan": ["7", {4: "4a.1", 6: "6a.2"}, {"shown": {"lutfi": ["book"]}}, "seyir:7taniktan:170:3"],
	"13depo": ["13", {8: "8.3", 12: "12.5"}, {"machine": "confiscated"}, "seyir:13depo:95:3"],
	"13w4": ["13", {8: "8.1", 12: "12.4"}, {}, "seyir:13w4:75:3"],
	"13h3": ["13", {8: "8.4", 12: "12.1"}, {}, "seyir:13h3:110:3"],
	"13kal": ["13", {8: "8.4", 12: "12.1"}, {}, "seyir:13kal:120:3", ["lighter", "thermos"]],
	"13gidak": ["13", {8: "8.1", 12: "12.5"}, {"sinerji": true}, "seyir:13gidak:80:2.5:14:kacir"],
	"13meclis": ["13", {8: "8.4", 12: "12.6"}, {}, "seyir:13meclis:40:3"],
	"el": ["3", {}, {}, "el"],      # eller: 1815 torba ve saat, sonra başka eşya ve kollar (el_tutus_kare.gd)
	"13dugun": ["13", {8: "8.2", 12: "12.1"}, {}, "seyir:13dugun:170:3:38:yanlis"],
	"13sehir": ["13", {8: "8.1", 12: "12.1"}, {"cur_scene": "chapter12b", "late_window": true}, "seyir:13sehir:75:3:24:kacir"],
	"13patlama": ["13", {8: "8.1", 10: "10B.3"}, {"big_bang": true}, "seyir:13patlama:60:3:24:kacir"],
	"13galata": ["13", {8: "8.4", 10: "10G.1"}, {"cur_scene": "chapter10g"}, "seyir:13galata:90:3"],
}


## 7: Tolga dört yerde işinin başında (uzaktan, yandan, üstten): alet işin içinde mi, havada duran bir şey var mı
func kazan() -> void:
	var saha: GDScript = load("res://scripts/level/saha_tolga.gd")
	ch.hud.visible = false
	var kam := Camera3D.new()
	kam.fov = 45.0
	ch.add_child(kam)
	kam.current = true
	for loc: String in ["kitchen", "tent", "artillery", "market"]:
		var t: Person = ch._tolga if loc == ch._truth and is_instance_valid(ch._tolga) \
			else saha.kur(ch, loc, {"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "skin": Color("e6ad88"), "hat": "fez"}, "")
		var on := t.global_basis.z.normalized()
		var yan := t.global_basis.x.normalized()
		var bas := t.global_position + Vector3(0, 0.95, 0) + on * 0.4
		for a: Array in [["uzak", yan * 5.0 - on * 1.5 + Vector3(0, 0.75, 0)], ["yan", yan * 2.1 + Vector3(0, 0.55, 0)], ["ust", on * 1.7 + yan * 0.9 + Vector3(0, 1.2, 0)]]:
			kam.global_position = bas + a[1]
			kam.look_at(bas)
			await bek(2.5)
			await cek("7kazan_%s_%s" % [loc, a[0]])


## Damga: basan kişinin tezgâhının önünden, on altı kare (0,1 sn'de bir), bölümün kendi yerinde
func damga() -> void:
	await bek(4.0)
	ch.hud.visible = false
	var k: Person = null
	if ch.get("city") != null:
		k = ch.city.clerks[6]
	else:
		k = (ch.bureau as Bureau)._rc_nuran
	pl.frozen = true
	var on := k.global_basis.z.normalized()
	var yan := k.global_basis.x.normalized()
	git(k.global_position + on * 1.75 + yan * 0.45, k.global_position + Vector3(0, 1.15, 0) + on * 0.35)
	k.look_target = pl
	await bek(1.5)
	k.stamp()
	for i in 16:
		await cek("damga_%s_%02d" % [str(ch.scene_file_path).get_file().get_basename(), i])
		await bek(0.09)


## 10b: barut torbası (az, iki katı ve üstünde powerbank) kendi sahnesinde, topun önünde
func torba10b() -> void:
	await bek(7.0)
	for p: int in [0, 2]:
		ch._powder = p
		pl.frozen = false
		pl.face(ch.CANNON + Vector3(0, 1.4, 0))
		var n: Node3D = ch._torba_eline()
		await bek(1.6)
		await cek("10btorba_%d" % p)
		pl.release_both()
		pl._prop_item = null
		n.queue_free()
		await bek(0.6)


## 18b: az barut, tapa, gülle ve uzun kese oyuncunun elinde, sonra namluya girerken (torba boyuna mı giriyor)
func kese18() -> void:
	var s := 0.0
	while (ch.gun_crew == null or ch.phase != "acilis") and s < 60.0:
		await bek(0.5)
		s += 0.5
	await bek(3.0)
	var cr: Node3D = ch.gun_crew
	pl.show_remote(true)
	for buyuk: bool in [false, true]:
		var ek := "uzun" if buyuk else "az"
		ch._buyuk = buyuk
		ch._atis = 0
		cr.helped = false
		ch._top_koy(0.0, 0.0)
		ch.drill.start(0.3, 0.18, 1.0 if buyuk else 0.72)
		ch._top_koy(1.0, 0.0)
		cr.yaw = 0.0
		for esya: String in (["powder"] if buyuk else ["powder", "wad", "ball"]):
			var agiz: Vector3 = cr.muzzle.global_position
			pl.frozen = false
			pl.global_position = Vector3(agiz.x - 1.25, ch.WALK_Y + 0.05, agiz.z + 0.25)
			pl.face(ch.gunner.global_position + Vector3(0, 1.2, 0))
			cr._take(esya)
			await bek(1.6)
			await cek("18kese_%s_%s_elde" % [ek, esya])
			pl.face(agiz)
			await bek(0.9)
			await cek("18kese_%s_%s_namlu" % [ek, esya])
			cr._load()
			for i in 3:
				await bek(0.17)
				await cek("18kese_%s_%s_gir%d" % [ek, esya, i])
			await bek(1.2)
		ch.drill.stop()
		await bek(0.6)
	# Öbür bölümlerin topundaki malzeme (18b kendi kesesini kullanır)
	for esya: String in ["powder", "wad"]:
		var h: Node3D = cr._item_mesh(esya)
		pl.camera.add_child(h)
		h.position = CannonCrew.ELDE[esya][0]
		h.rotation = CannonCrew.ELDE[esya][1]
		h.scale = Vector3.ONE * float(CannonCrew.ELDE[esya][2])
		pl.iki_kolla(h)
		await bek(1.4)
		await cek("18kese_ortak_%s" % esya)
		pl.release_both()
		h.queue_free()
		await bek(0.6)


## 13'ün 1977 düğünü: balkondaki her komşunun yakın karesi (elleri korkulukta mı, kollar çapraz mı)
func balkon() -> void:
	var s := 0.0
	while ch.garage == null and s < 40.0:
		await bek(0.5)
		s += 0.5
	await bek(1.0)
	ch.garage.visible = false
	ch._build_wedding()
	ch.hud.visible = false
	var kam := Camera3D.new()
	kam.fov = 50.0
	ch.add_child(kam)
	kam.current = true
	kam.global_position = Vector3(0, 5.0, 0)
	await bek(6.0)
	var no := 0
	for p: Node in ch.wedding.find_children("*", "", true, false):
		if not (p is Person) or not p.has_meta("no_talk") or (p as Node3D).global_position.y < 2.0 or no >= 14:
			continue
		var n := p as Node3D
		var yan := n.get_parent() as Node3D
		var on := yan.global_basis.z.normalized()
		var bas := n.global_position + Vector3(0, 1.15, 0)
		kam.global_position = bas + on * 2.3 + yan.global_basis.x.normalized() * 0.5 + Vector3(0, 0.45, 0)
		kam.look_at(bas)
		await bek(1.4)
		await cek("13balkon_%02d" % no)
		no += 1
	print("BALKON %d kişi" % no)


func zincir(ad: String) -> void:
	var y: Array = YOL[ad]
	if is_instance_valid(ch):
		ch.queue_free()
		await bek(0.5)
	GameState.chapter_outcomes.clear()
	GameState._snapshots.clear()      # aynı bölümün ikinci yolu ilkinin başlangıcına dönmesin
	for k: int in y[1]:
		GameState.chapter_outcomes[k] = y[1][k]
	for k: String in ["machine", "cur_scene", "late_window", "big_bang", "tolga_fate", "tolga_arrested", "nihat_seen", "dossier", "edirne_vlad", "nihat_rulefree", "hn_rel",
			"nihat_dismissed", "sinerji", "hikmet_fate", "nihat_fate", "world_fixed", "niko_friend", "flying_legend", "leblebi_given", "guards_break", "cannon_taped", "shown", "goat_caught", "has_kaftan", "ch7_tea", "ch7_form", "ch7_wall",
			"ch7_delayed", "ch7_lie", "sadakat", "fez"]:
		GameState.flags.erase(k)
	for k: String in y[2]:
		GameState.flags[k] = y[2][k]
	GameState.bag.clear()
	for e: String in (y[4] if y.size() > 4 else []):
		GameState.bag.append(e)
	var t0 := Time.get_ticks_msec()
	_sec_no = 0
	if (y[3] as String) == "el":      # kendi boş sahnesini kurar
		var t: Node = load("res://tests/_cevre/el_tutus_kare.gd").new()
		get_tree().root.add_child(t)
		await t.bitti
		t.queue_free()
		print("ZINCIR el bitti %d sn" % ((Time.get_ticks_msec() - t0) / 1000))
		return
	ch = (load("res://scenes/chapter%s.tscn" % y[0]) as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch      # hud.spot sahneyi oradan arar
	await get_tree().process_frame
	pl = ch.player
	print("ZINCIR %s kuruldu %d sn" % [ad, (Time.get_ticks_msec() - t0) / 1000])
	if (y[3] as String) == "balkon":
		await balkon()
	elif (y[3] as String) == "kazan":
		await kazan()
	elif (y[3] as String) == "damga":
		await damga()
	elif (y[3] as String) == "kese18":
		await kese18()
	elif (y[3] as String) == "torba10b":
		await torba10b()
	else:
		await seyir((y[3] as String).split(":"))
	print("ZINCIR %s bitti %d sn" % [ad, (Time.get_ticks_msec() - t0) / 1000])

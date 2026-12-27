extends Node3D
## JEST POZLARI: kişiler yan yana; her poz (Rig.JEST_MODEL sırası) sırayla zorlanır, karşıdan ve yandan kare. Sonda söz biter: dinlenme kareleri
## --yer=yan,kenar,bel,kusak: önce dinlenen elin yerleri (KonusGovde.YER_PAY) sessiz kişide
## godot res://tests/_cevre/jest_poz.tscn -- --out=<dizin> [--poz=11,12,13] [--tablo=<json: {"11": [on sayı]}>] [--kim=fatih,nihat2,asker_yeniceri:spear]
const KG := preload("res://scripts/npc/konus_govde.gd")
var out := ""
var poz: Array = [11, 12, 13, 14, 15, 16]
var kim: Array = ["fatih", "nihat2", "asker_yeniceri", "hikmet", "asker_yeniceri:spear"]
var ks: Array = []
var dene: Array = []
var yer: Array = []
var cam: Camera3D


## --yuzey (ekransız): bütün modellerde elin dayandığı giysi yüzeyi (el sırası yerlerinde) ve 4 sn boyunca havaya kalkan ya da sayısı bozuk el
func _yuzey() -> void:
	var ad: Array = preload("res://scripts/npc/g_deri_durus_veri.gd").M.keys() if kim.size() == 5 else kim
	var kotu := 0
	for i0 in range(0, ad.size(), 8):
		var g8: Array = []
		for j in range(i0, mini(i0 + 8, ad.size())):
			var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": j * 7 + 3})
			p.set_meta("gderi_model", ad[j])
			p.set_meta("no_chat", true)
			p.set_meta("el_tur", 3)
			p.position = Vector3((j - i0 - 3.5) * 1.0, 0, 0)
			add_child(p)
			g8.append([ad[j], p, 0])
		for f in 120:
			await _bekle(1)
			for a: Array in g8:
				var g = (a[1] as Node).get_node_or_null("GDeri")
				if g == null or f < 30:
					continue
				for z: Dictionary in g._zincir:
					if z["tur"] == "kol":
						var om: Vector3 = (a[1] as Node3D).to_local(g.skel.global_transform * g.skel.get_bone_global_pose(z["kem"][0]).origin)
						var el: Vector3 = (a[1] as Node3D).to_local(g.skel.global_transform * g.skel.get_bone_global_pose(z["kem"][2]).origin)
						if not el.is_finite() or el.y > om.y - 0.05:
							a[2] += 1
		for a: Array in g8:
			var g = (a[1] as Node).get_node_or_null("GDeri")
			if g == null:
				print("YUZEY %s katman yok" % a[0])
				continue
			var ws := float(g._sark_o.get("ws", 1.0))
			var d: Array = []
			for h: float in [g.KUSAK_YUK, g.GOG_YUK, KG.KENAR.x, KG.KALP_YER.x]:
				d.append(snappedf(g._el_on_d(h) * ws, 0.001))
			d.append(snappedf(g._el_on_y(KG.KENAR.x, KG.KENAR.y).x * ws, 0.001))
			d.append(snappedf(g._el_on_y(g.KUSAK_YUK, 0.075).x * ws, 0.001))
			var bozuk: bool = a[2] > 0 or d.min() < 0.05 or d.max() > 0.4
			kotu += int(bozuk)
			print("YUZEY %s%s kalkik=%d %s" % ["KOTU " if bozuk else "", a[0], a[2], d])
			(a[1] as Node).queue_free()
	print("YUZEY BITTI model=%d kotu=%d" % [ad.size(), kotu])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--poz="): poz = Array(a.substr(6).split(",")).map(func(x): return int(x))
		elif a.begins_with("--kim="): kim = Array(a.substr(6).split(","))
		elif a.begins_with("--yer="): yer = Array(a.substr(6).split(","))      # "kenar:0.2:0.135" değeri de değiştirir (yükseklik, yan)
		elif a.begins_with("--dene="): dene = JSON.parse_string(FileAccess.get_file_as_string(a.substr(7)))
		elif a.begins_with("--tablo="):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.substr(8)))
			for k: String in d:
				Rig.JEST_MODEL[int(k)] = d[k]
	DirAccess.make_dir_recursive_absolute(out)
	GameState.autotest = true
	KumOva.kur(self)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 24.0
	if "--yuzey" in OS.get_cmdline_user_args():
		await _yuzey()
		OS.kill(OS.get_process_id())
		return
	for i in kim.size():
		var b: PackedStringArray = String(kim[i]).split(":")
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": i * 7 + 3})
		p.set_meta("gderi_model", b[0])
		p.set_meta("no_chat", true)
		p.name = "k%d" % i
		p.position = Vector3((i - (kim.size() - 1) * 0.5) * 1.25, 0, 0)
		add_child(p)
		if b.size() > 1 and b[1] == "form":
			p.hold_item(Handover.form_model(), false, false)
		elif b.size() > 1 and b[1].begins_with("fig_"):      # "galileo:fig_gal:sit": konuğun el eşyası, istenirse etkinlik
			FigCostume._el_esyasi(b[1].substr(4), p)
			if b.size() > 2:
				p.set_activity(b[2])
				Props.box(self, Vector3(0.42, 0.44, 0.42), p.position + Vector3(0, 0.22, -0.08), Color("6a4a2c"))
		elif b.size() > 1:
			p.equip(b[1])
		ks.append(p)
	await _bekle(90)
	_yaz()
	if "--say" in OS.get_cmdline_user_args():      # ekransız: yalnız durum dökümü
		for i in 4:
			await _bekle(90)
			_yaz()
		OS.kill(OS.get_process_id())
		return
	if "--elust" in OS.get_cmdline_user_args():      # ekransız: 40 sn beklerken eli omzunun üstüne çıkan kişi var mı (her kare)
		var say := {}
		for i in 1200:
			await _bekle(1)
			for j in ks.size():
				var g = ks[j].get_node_or_null("GDeri")
				for z: Dictionary in g._zincir:
					if z["tur"] != "kol":
						continue
					var om: Vector3 = ks[j].to_local(g.skel.global_transform * g.skel.get_bone_global_pose(z["kem"][0]).origin)
					var el: Vector3 = ks[j].to_local(g.skel.global_transform * g.skel.get_bone_global_pose(z["kem"][2]).origin)
					var k := "%s %s" % [kim[j], z["yan"]]
					if el.y > om.y - 0.1 or not el.is_finite():
						say[k] = int(say.get(k, 0)) + 1
						if int(say[k]) % 40 == 1:
							print("ELUST %s t=%.2f el=%s om=%s yan_w=%.2f ow=%.2f w2=%.2f w2k=%.2f an=%s akt=%s tur=%d din=%s ac=%s s=%s nr=%s fid=%.1f lock=%d sark=%s" % [k, i / 30.0, el, om, g._yan_w, g._fxd_ow, g._w2, g._w2k, g._anim, g.rig.activity,
								g._el_tur, g._din_yer, z.get("yan_ac"), z.get("yan_s"), z.get("yan_nr"), g.rig._fid_left, g.rig.lock, z.get("ond_jw")])
		print("ELUST BITTI ", say)
		OS.kill(OS.get_process_id())
		return
	if "--elyol" in OS.get_cmdline_user_args():      # ekransız: söz sürerken iki elin yüksekliği ve dinlenme yeri (yarım saniyede bir)
		for i in 64:
			if i == 8:
				for p in ks:
					p.talking = true
			await _bekle(15)
			for j in ks.size():
				var g = ks[j].get_node_or_null("GDeri")
				var s := "ELYOL %s t=%.1f hafif=%d akt=%s w2=%.2f w2k=%.2f ow=%.2f din=%s jest=%d" % [kim[j], i * 0.5, g.rig._hafif_kol(), g.rig.activity, g._w2, g._w2k, g._fxd_ow, g._din_yer, g.rig._jest_gi]
				for z: Dictionary in g._zincir:
					if z["tur"] == "kol":
						var el: Vector3 = ks[j].to_local(g.skel.global_transform * g.skel.get_bone_global_pose(z["kem"][2]).origin)
						s += " %s(%.2f %.2f %.2f)" % [z["yan"], el.x, el.y, el.z]
				print(s)
		OS.kill(OS.get_process_id())
		return
	await _cek("bos_a")
	if "--dizesya" in OS.get_cmdline_user_args():      # oturanın hafif eşyası: kalkık, yarıda, dizde
		for w in [0.0, 0.5, 1.0]:
			Rig.KonusGovde.ESYA_DIZ_ZORLA = w
			await _bekle(50)
			await _cek("ed%d" % int(w * 10))
	for yy: String in yer:
		var yb := yy.split(":")
		var y := yb[0]
		if yb.size() > 2 and y == "kenar":
			Rig.KonusGovde.KENAR = Vector3(float(yb[1]), float(yb[2]), Rig.KonusGovde.KENAR.z)
		for p in ks:
			var g = p.get_node_or_null("GDeri")
			g._el_tur = 2
			if y == "gog":
				g._el_tur = 6
				g._din_yer = {}
			else:
				g._din_yer = {"l": y, "r": "kenar" if g._ortulu() else "yan"} if g._tek != "l" else {"r": y}
			g._fxd_onde_durum = 1
			g._fxd_onde_kalan = 99.0
			g._fxd_ow = 0.0
			for z: Dictionary in g._zincir:
				z["yan_ac"] = 1.0 if y == "yan" else 0.0
		await _bekle(50)
		await _cek("y_" + yy.replace(":", "_"))
	for p in ks:
		p.talking = true
	for g: int in poz:
		Rig.KonusGovde.JEST_ZORLA = g
		await _bekle(50)
		await _cek("p%02d" % g)
	for d: Array in dene:      # [ad, poz sırası, on sayı]: aynı koşuda birkaç değer denemek için
		Rig.JEST_MODEL[int(d[1])] = d[2]
		Rig.KonusGovde.JEST_ZORLA = int(d[1])
		await _bekle(50)
		await _cek("d_" + str(d[0]))
	Rig.KonusGovde.JEST_ZORLA = -1
	Rig.KonusGovde.ESYA_DIZ_ZORLA = -1.0
	if "--akis" in OS.get_cmdline_user_args():      # söz kendi planıyla sürer: yarım saniyede bir kare
		for i in 16:
			await _bekle(15)
			await _cek("a%02d" % i, i % 2 == 0)
	for p in ks:
		p.talking = false
	await _bekle(12)
	await _cek("son_04")
	await _bekle(15)
	await _cek("son_09", true)
	await _bekle(75)
	await _cek("son_34")
	print("JESTPOZ BITTI")
	OS.kill(OS.get_process_id())


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _cek(ad: String, tek := false) -> void:
	for y in (1 if tek else 3):
		var a: float = [0.0, 0.75, -0.75][y]
		cam.look_at_from_position(Vector3(sin(a) * 7.4, 1.5, cos(a) * 7.4), Vector3(0, 1.0, 0))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, ad, ["on", "yan", "sag"][y]], 0.9)


func _yaz() -> void:
	for i in ks.size():
		var g = ks[i].get_node_or_null("GDeri")
		if g == null: continue
		var kol := ""
		for z: Dictionary in g._zincir:
			if z["tur"] == "kol":
				kol += " %s ik=%s tutun=%s" % [z["yan"], z.get("ik_bu", false), z.get("tutun", false)]
		print("DURUM %s yan_w=%.2f acik=%.2f ow=%.2f tur=%d tek=%s durum=%d hold=%s held=%s lock=%d hazir=%d fid=%.1f w2=%.2f an=%s armed=%s kalkan=%s pel=%s%s" % [kim[i], g._yan_w, g._yan_acik, g._fxd_ow, g._el_tur, g._tek,
			g._fxd_onde_durum, g.rig._holding, g.rig._held, g.rig.lock, g.rig.emote_hazir, g.rig._fid_left, g._w2, g._anim, ks[i].has_meta("armed"), g.rig.arm_shield, g._el_pelerinli(), kol])

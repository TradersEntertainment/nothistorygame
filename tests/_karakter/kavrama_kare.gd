extends Node3D
## G27 Faz 0 kavrama kareleri: askerlerin silahı parmaklarla kavraması (kılıç, mızrak, kalkan, yay, balta, meşale). Her asker
## türü için tam boy ve elin yakın planı (dört açı: üst, avuç, ön, uç), dinlenme / yürüyüş / koşu / dövüş kiplerinde.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_karakter/kavrama_kare.tscn --
##   kareler=<dizin> --gderi=1 [kip=dur|yuru|kos|dovus|crouch|lean_down] [turler=a,b] [ek=sonra]
## Satır: KAVRAMAKARE tur=.. model=.. esya=.. el_kabza=<avuç ortası ile kabza noktası arası, m> kip=..

const GDeri := preload("res://scripts/npc/g_deri.gd")

## [ad, şapka, gderi_tip, kuşanma, yakın plan eli ("r"/"l")]
const TURLER := [
	["yeniceri_kilic", "bork", "", "sword", "r"],
	["mizrakci_mizrak", "helm", "biz_mizrakci", "spear", "r"],
	["muhafiz_kalkan", "helm", "biz_muhafiz", "sword_shield", "l"],
	["okcu_yay", "helm", "biz_okcu", "bow", "l"],
	["azap_balta", "azap", "", "axe", "r"],
	["ceneviz_kalkan", "helm", "ceneviz_asker", "sword_shield", "r"],
	["sipahi_kalkan", "helmet", "", "sword_shield", "r"],
	["sarikli_mesale", "turban", "", "torch", "r"],
	["mizrakci_kalkan", "helm", "biz_mizrakci", "spear_shield", "l"],
	# Faz A eksen doğrulaması: kadın, çocuk, işçi (Person; "P:" kişi kurulumu)
	["kadin_degnek", "P:kadin", "biz_kadin", "rod", "r"],
	["cocuk_degnek", "P:cocuk", "biz_cocuk", "rod", "r"],
	["isci_kazma", "P:isci", "osm_isci", "pick", "l"],
	["papaz_hac", "P:papaz", "biz_papaz", "cross", "r"],
	# Faz C: kanca ve el feneri
	["papaz_kandil", "P:papaz", "biz_papaz", "lamp", "r"],
	["kesis_buhurdan", "P:papaz", "biz_kesis", "censer", "r"],
	["isci_fener", "P:isci", "osm_isci", "flashlight", "r"],
	# Faz C: kucak (Person.carry; yük gövdenin önünde, eller yanlarında)
	["isci_cuval", "P:isci", "osm_isci", "carry:sack", "r"],
	["isci_sepet", "P:isci", "osm_isci", "carry:basket", "l"],
	["kadin_sandik", "P:kadin", "biz_kadin", "carry:crate", "r"],
	["isci_fici", "P:isci", "osm_isci", "carry:barrel", "l"],
	["isci_toprak", "P:isci", "osm_isci", "carry:earth", "r"],
	# Faz C: çimdik (Rig.hold_item; form okurken ve gösterirken, mühürlü mektup)
	["kesis_form_oku", "P:papaz", "biz_kesis", "hold:form:oku", "r"],
	["isci_form", "P:isci", "osm_isci", "hold:form", "r"],
	["kadin_mektup", "P:kadin", "biz_kadin", "hold:mektup", "r"],
	# W19 FX-C: bölüm 3'ün çay tepsisi (chapter3._serve_tea gibi: 30 × 18 cm sac, iki bardak) Hikmet'in elinde; TEPSIOLC
	["hikmet_tepsi", "P:hikmet", "", "hold:tepsi", "r"],
	# W19 FX-C: 13 keşişin çuvalı, 26 Bizanslı erkeğin fıçısı (KUCAKOLC)
	["kesis_cuval", "P:papaz", "biz_kesis", "carry:sack", "r"],
	["erkek_fici", "P:isci", "biz_erkek", "carry:barrel", "r"],
]

var _kam: Camera3D
var _kip := "dur"
var _kisiler: Array = []


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "docs/_kanit_aa27/kare/faz0/kavrama")
	DirAccess.make_dir_recursive_absolute(dir)
	_kip = _arg("kip", "dur")
	var ek := _arg("ek", "sonra" if GDeri.acik() else "once")
	var secili := _arg("turler", "")
	_kam = Camera3D.new()
	_kam.fov = 40.0
	add_child(_kam)
	var x := 0.0
	for t: Array in TURLER:
		if secili != "" and not t[0] in secili.split(","):
			continue
		var s: Node3D
		match str(t[1]):
			"P:kadin":
				s = Person.new({"coat": Color("6a3a5a"), "robe": Color("6a3a5a"), "skirt": true})
			"P:cocuk":
				s = Person.new({"coat": Color("4a6a8a"), "child": true})
			"P:isci":
				s = Person.new({"coat": Color("8a6a4a"), "hat": "none"})
			"P:papaz":
				s = Person.new({"coat": Color("1a1a1e"), "robe": Color("1a1a1e"), "hat": "kamelaukion", "beard": true})
			"P:hikmet":
				s = Person.new({"coat": Color("6a5a4a")})
				s.set_meta("spk", "SPK_HIKMET")
			_:
				s = Soldier.new(Crowd.OTT_COATS[_kisiler.size() % 6] if t[1] in ["bork", "azap", "turban"] else Color("6a4030"), "stand", t[1])
		if t[2] != "":
			s.set_meta("gderi_tip", t[2])
		add_child(s)
		s.position = Vector3(x, 0, 0)
		if str(t[3]).begins_with("carry:"):
			s.call("carry", str(t[3]).substr(6))
		elif str(t[3]).begins_with("hold:"):
			pass      # eşya kişi sahnedeyken verilir (Rig.hold_item ağaçta olmayı ister)
		else:
			s.call("equip", t[3])
		if str(t[3]).begins_with("hold:"):
			var m := Handover.form_model()
			if str(t[3]).contains("tepsi"):
				m = Node3D.new()
				Props.box(m, Vector3(0.3, 0.012, 0.18), Vector3.ZERO, Color("b8bcc4"))
				for i in 2:
					Props.cyl(m, 0.025, 0.09, Vector3(-0.07 + i * 0.14, 0.051, 0), Color(0.6, 0.2, 0.15))
			if str(t[3]).contains("mektup"):
				m = Node3D.new()
				Props.box(m, Vector3(0.22, 0.14, 0.006), Vector3.ZERO, Color("efe2c4"))
				Props.cyl(m, 0.022, 0.008, Vector3(0, -0.01, 0.005), Color("a8182a"), Vector3(90, 0, 0), 12)
				Props.strip_outlines(m)
			s.call("hold_item", m, str(t[3]).ends_with(":oku"), false)
		_kisiler.append([t, s, Vector3(x, 0, 0)])
		x += 6.0
	for i in 6:
		await get_tree().process_frame
	if _kip in ["crouch", "lean_down"]:
		for e: Array in _kisiler:
			(e[1].get("rig") as Rig).activity = _kip
	if _kip == "dovus":
		for e: Array in _kisiler:
			var s: Node3D = e[1]
			(s.get("rig") as Rig).lock += 1
			var an := LimbAnim.new()
			s.add_child(an)
			an.bind(s.get("rig"))
			an.play("Sword_Idle")
			e.append(an)
	for i in 50:
		await _adim(1.0 / 30.0)
	for e: Array in _kisiler:
		var t: Array = e[0]
		var s: Node3D = e[1]
		var g := s.get_node_or_null("GDeri")
		var model := str(g.ad) if g and g.giyili() else "YOK"
		if g and g.giyili():
			g._kavrama_denetle()       # KAVRAMAAUDIT satırı (avuç/parmak ucu sınırı aşıldıysa)
		var olcu := "-"
		if g and g.giyili():
			for z: Dictionary in g._zincir:
				if z["tur"] == "kol" and z["yan"] == t[4] and z.has("kv_P"):
					var av: Dictionary = z["kv_b"]
					# Kabza kavrama anının iskelet dönüşümüyle yazıldı (GDeri aynasız gövdede hesaplar, sağ el aynası): o dönüşümle
					var gx0: Transform3D = z.get("kv_gx", g.skel.global_transform)
					var ap: Vector3 = gx0 * g.skel.get_bone_global_pose(av["avuc_i"]).origin
					olcu = "%.3f" % (ap.distance_to(z["kv_P"]) - float(z["kv_r"]))
					var elk: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(z["kem"][2]).origin
					var omz: Vector3 = g.skel.global_transform * g.skel.get_bone_global_pose(z["kem"][0]).origin
					var ko: Array = g.kavrama_olc(z, gx0)
					olcu += " avuc=%.4f uc=%.4f" % [ko[0], ko[1]]
					olcu += " uzat=%.3f el_hedef=%.3f omuz_hedef=%.3f erim=%.3f kalk=%.3f is=%s" % [float(z.get("uzat", 1.0)),
						elk.distance_to(z.get("hedef_w", elk)), omz.distance_to(z.get("hedef_w", omz)),
						(float(z["a"]) + float(z["b"])) * g.olcek * s.global_basis.get_scale().y, g._kalk_son, (s.get("rig") as Rig).activity]
		print("KAVRAMAKARE tur=%s model=%s esya=%s el_kabza=%s kip=%s %s" % [t[0], model, t[3], olcu, _kip, _esya_olc(s, t[4])])
		if str(t[3]) == "hold:tepsi" and g and g.giyili():
			_tepsi_olc(s, g, t[0])
		if str(t[3]).begins_with("carry:") and g and g.giyili():
			_kucak_olc(s, g, t[0])
		# Tam boy (önden 3/4), yandan (eşyanın eğimi) ve el (dört açı)
		var p: Vector3 = s.global_position
		var ileri := s.global_basis.z
		await _cek(dir, "kavrama_%s_%s_boy_%s" % [t[0], _kip, ek], s, p + ileri * 3.2 + s.global_basis.x * 1.4 + Vector3(0, 1.4, 0), p + Vector3(0, 1.0, 0))
		var yan := s.global_basis.x * (1.0 if t[4] == "r" else -1.0)
		await _cek(dir, "kavrama_%s_%s_yan_%s" % [t[0], _kip, ek], s, p + yan * 3.4 + ileri * 0.4 + Vector3(0, 1.2, 0), p + Vector3(0, 0.95, 0))
		var el := _el(s, t[4])
		var adlar := ["ust", "dis", "on", "arka"]
		var dis := s.global_basis.x * (1.0 if t[4] == "r" else -1.0)
		var yonler := [Vector3(0, 0.55, 0.0) + dis * 0.12, dis * 0.5 + Vector3(0, 0.1, 0), ileri * 0.5 + dis * 0.22 + Vector3(0, 0.1, 0),
			-ileri * 0.5 + dis * 0.25 + Vector3(0, 0.12, 0)]
		for k in 4:
			el = _el(s, t[4])
			await _cek(dir, "kavrama_%s_%s_el_%s_%s" % [t[0], _kip, adlar[k], ek], s, el + yonler[k], el)
	get_tree().quit()


## 0.99.135: eldeki eşyanın en alt noktası (yerden, m), en üst noktasının başa uzaklığı ve gövde eksenine yatay uzaklığı
## (meşale başı yüze/gövdeye girmesin)
func _esya_olc(s: Node3D, yan: String) -> String:
	var rg: Rig = s.get("rig")
	var el: Node3D = rg.elbow_r if yan == "r" else rg.elbow_l
	var kutu := AABB()
	var ilk := true
	var ust := Vector3.ZERO
	for c in el.get_children():
		if not c is Node3D or String(c.name) in ["Wrist", "Baked"] or not (c as Node3D).visible:
			continue
		for m in c.find_children("*", "MeshInstance3D", true, false) + ([c] if c is MeshInstance3D else []):
			var mi := m as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null:
				continue
			var la := mi.get_aabb()
			for k in 8:
				var w: Vector3 = mi.global_transform * la.get_endpoint(k)
				if ilk or w.y > ust.y:
					ust = w
				kutu = AABB(w, Vector3.ZERO) if ilk else kutu.expand(w)
				ilk = false
	if ilk:
		return "esya_alt=- esya_bas=- esya_govde=-"
	var bas: Vector3 = rg.head.global_position
	var g := s.global_position
	var yatay := Vector2(ust.x - g.x, ust.z - g.z).length()
	return "esya_alt=%.2f esya_bas=%.2f esya_govde=%.2f" % [kutu.position.y - g.y, ust.distance_to(bas), yatay]


func _el(s: Node3D, yan: String) -> Vector3:
	var g := s.get_node_or_null("GDeri")
	if g and g.giyili():
		var av: Array = g.avuc(yan)
		return ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
	var rg: Rig = s.get("rig")
	var el: Node3D = rg.elbow_r if yan == "r" else rg.elbow_l
	return el.global_transform * (el.get_meta("hand", Vector3(0, -0.27, 0)) as Vector3)


## Kipin hareketi: yürüyüş ve koşuda kişi kendi önüne ilerler (her çekimden önce başlangıç yerine döner)
func _adim(dt: float) -> void:
	var v := {"yuru": 1.2, "kos": 3.6}.get(_kip, 0.0) as float
	for e: Array in _kisiler:
		var s: Node3D = e[1]
		if v > 0.0:
			s.position += s.global_basis.z * v * dt
			if s.position.distance_to(e[2]) > 4.0:
				s.position = e[2]
	await get_tree().process_frame


func _cek(dir: String, ad: String, s: Node3D, goz: Vector3, hedef: Vector3) -> void:
	_kam.fov = 34.0 if ad.contains("_el_") else 40.0
	var p0 := s.global_position
	for i in 3:
		await _adim(1.0 / 30.0)
		# Yürüyen/koşan kişi kameradan kaçmasın: kamera kişiyle birlikte kayar
		var d := s.global_position - p0
		_kam.global_position = goz + d
		_kam.look_at(hedef + d, Vector3.UP if absf((hedef - goz).normalized().y) < 0.95 else Vector3.BACK)
		_kam.current = true
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(ad + ".png"))


## W19 FX-C: tepsi taşıma ölçüsü: dirsek açısı (180 düz), ön kolun yataya göre eğimi, üst kolun dikeyden açısı, tepsinin
## yataydan eğimi, avuç ortasının tepsinin tabanının altından düşey uzaklığı (artı: avuç tabanın altında boşlukta) ve tabanın
## ortasından yatay kayması (m)
func _tepsi_olc(s: Node3D, g, ad: String) -> void:
	var rg: Rig = s.get("rig")
	var hn: Node3D = rg._held
	if hn == null or hn.get_child_count() == 0:
		print("TEPSIOLC %s esya yok" % ad)
		return
	var m := hn.get_child(0) as Node3D
	var taban: MeshInstance3D = null
	for c in m.find_children("*", "MeshInstance3D", true, false):
		if (c as MeshInstance3D).mesh is BoxMesh:
			taban = c
	if taban == null:
		return
	var tb := taban.global_transform * taban.get_aabb().get_center()
	var alt_y := INF
	for i in 8:
		alt_y = minf(alt_y, (taban.global_transform * taban.get_aabb().get_endpoint(i)).y)
	var egim := rad_to_deg(acos(clampf(taban.global_basis.y.normalized().dot(Vector3.UP), -1.0, 1.0)))
	var sk: Skeleton3D = g.skel
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol" or z["yan"] != "r":
			continue
		var o: Vector3 = sk.global_transform * sk.get_bone_global_pose(z["kem"][0]).origin
		var d: Vector3 = sk.global_transform * sk.get_bone_global_pose(z["kem"][1]).origin
		var e: Vector3 = sk.global_transform * sk.get_bone_global_pose(z["kem"][2]).origin
		var av: Array = g.avuc("r")
		var ao: Vector3 = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
		var dirsek := rad_to_deg((o - d).angle_to(e - d))
		var onkol := rad_to_deg(asin(clampf((e - d).normalized().y, -1.0, 1.0)))
		var ustkol := rad_to_deg((d - o).angle_to(Vector3.DOWN))
		print("TEPSIOLC %s dirsek=%.0f onkol_egim=%.0f ustkol_dikey=%.0f tepsi_egim=%.1f avuc_bosluk=%.3f avuc_kayma=%.3f el_y=%.2f tepsi_y=%.2f uzat=%.3f" % [ad,
			dirsek, onkol, ustkol, egim, alt_y - ao.y, Vector2(ao.x - tb.x, ao.z - tb.z).length(), e.y - s.global_position.y,
			tb.y - s.global_position.y, float(z.get("uzat", 1.0))])


## W19 FX-C: kucak ölçüsü: yükün ortasının kalçadan ileri uzaklığı, yükün arka yüzü ile karın arası (m; dinlenme ağı, orta
## çizgi ±14 cm, yükün yükseklik bandı), iki kolun dirsek açısı (180 düz) ve üst kolun dikeyden açısı, avuç ortasının yükün
## kutusunun yan yüzüne uzaklığı
func _kucak_olc(s: Node3D, g, ad: String) -> void:
	var c = s.get("_carried")
	if c == null or not is_instance_valid(c):
		return
	var yuk := c as Node3D
	var rg: Rig = s.get("rig")
	var ileri := rg.body.global_basis.z.normalized()
	var yan := rg.body.global_basis.x.normalized()
	var sk: Skeleton3D = g.skel
	var kalca: Vector3 = sk.global_transform * (g._grest[g._hip_i] as Transform3D).origin
	var kutu := AABB()
	var ilk := true
	for m in yuk.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var a := mi.get_aabb()
		for i in 8:
			var k: Vector3 = mi.global_transform * a.get_endpoint(i)
			kutu = AABB(k, Vector3.ZERO) if ilk else kutu.expand(k)
			ilk = false
	var mer := yuk.global_position
	var arka := 0.0
	for i in 8:
		arka = minf(arka, (kutu.get_endpoint(i) - mer).dot(ileri))
	var karin: float = g._karin_on(str(yuk.get_meta("yuk_tur", "")), kutu, yan, ileri, kalca) if g.has_method("_karin_on") else -1.0
	var sat := "KUCAKOLC %s yuk_on=%.3f arka_karin=%.3f" % [ad, (mer - kalca).dot(ileri), (mer - kalca).dot(ileri) + arka - karin]
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol":
			continue
		var o: Vector3 = sk.global_transform * sk.get_bone_global_pose(z["kem"][0]).origin
		var d: Vector3 = sk.global_transform * sk.get_bone_global_pose(z["kem"][1]).origin
		var e: Vector3 = sk.global_transform * sk.get_bone_global_pose(z["kem"][2]).origin
		var av: Array = g.avuc(z["yan"])
		var ao: Vector3 = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
		var yuz := absf(absf((ao - mer).dot(yan)) - absf((kutu.end - mer).dot(yan)) * 0.0) - maxf(absf((kutu.position - mer).dot(yan)), absf((kutu.end - mer).dot(yan)))
		sat += " %s:dirsek=%.0f ustkol=%.0f avuc_yan=%.3f" % [z["yan"], rad_to_deg((o - d).angle_to(e - d)), rad_to_deg((d - o).angle_to(Vector3.DOWN)), yuz]
	print(sat)

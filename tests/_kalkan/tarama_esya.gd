extends Node3D
## KALKAN taraması (sahibi: "bu adam niye kalkanı dışından tutuyor"): elde, kolda, omuzda, kucakta tutulan her eşya türü için
## GDeri'nin o karede ÇİZİLEN ağı (derilenmiş köşeler) ile eşyanın ağı ölçülür (çekirdek: /root/is/w23/kalkan/tarama/olc.cpp).
## Başsız:  godot --headless --path . --fixed-fps 30 res://tests/_kalkan/tarama_esya.tscn -- --autotest --gderi=1 tur=a,b [kip=dur,yuru]
## Kareli:  xvfb-run … --rendering-driver opengl3 … -- --autotest --gderi=1 tur=a kip=dur kareler=<dizin> [yon=on,yan,ust,sirt,yakin]
## Satır: ESYAOLC {"tur","model","kip","f","esya","kat", gom:{öbek:[cm2,cm,x,y,z]}, ici:{…}, on:{…}, karin}
##   gom: eşyanın gövdenin/kolun İÇİNDE kalan yüzü · ici: gövdenin/kolun eşyanın içinde kalan yüzü · on: levhanın ÖN yüzünün
##   önünde kalan tutan kol/gövde (dik izdüşüm) · karin: levhanın arkası ile gövde arası en küçük boşluk (cm)
const OLC := "/root/is/w23/kalkan/tarama/olc"
const HAM := "/root/is/w23/kalkan/tarama/ham/"
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const Buro := preload("res://scripts/level/bureau.gd")
const OSM := {"coat": Color("7a3a2e"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true}
const BIZ := {"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "beard": true}
const SIV := {"coat": Color("6a5a4a")}
const DK := "dur,yuru,kos"
const DUELLO := "k:Idle_Shield_Loop,k:Walk_Loop,k:Jog_Fwd_Loop,k:Sprint_Loop,k:Sword_Block,k:SAL0,k:SAL1,k:SAL2,k:Hit_Chest,k:Idle_Shield_Break,k:Kick_Front"
## [ad, kişi: P Person, S Soldier, D Duelist (kalkanlı), d Duelist (kalkansız), F büro konuğu, A atlı, model, eşya, kipler]
const TURLER := [
	["kal_hizir", "D", "azap2", "kilij", DUELLO],
	["kal_yeniceri", "D", "asker_yeniceri", "kilij", DUELLO],
	["kal_leon", "D", "leon", "spathion", DUELLO],
	["kal_bizmizrak", "D", "biz_mizrakci", "spathion", DUELLO],
	["kal_muhafiz", "S", "biz_muhafiz", "e:sword_shield", "dur,yuru,kos,comel"],
	["kal_ceneviz", "S", "ceneviz_asker", "e:sword_shield", "dur,yuru,kos"],
	["kal_huseyin", "S", "huseyin", "e:spear_shield", "dur,yuru,kos"],
	["kal_p_mizrak", "P", "biz_mizrakci", "e:spear_shield", "dur,yuru,kos,comel"],
	["kal_kosan", "P", "biz_muhafiz", "arm_shield", "dur,yuru,kos"],
	["ust_muhafiz", "P", "biz_muhafiz", "overhead", "dur,kos,comel"],
	["ust_azap", "P", "azap", "overhead_hasir", "dur,kos,comel"],
	["sirt_sipahi", "S", "sipahi", "e:sword_shield", "dur,yuru,kos"],
	["kilic_yeniceri", "S", "asker_yeniceri", "e:sword", "dur,yuru,kos"],
	["kilic_azap", "d", "azap", "kilij", "k:Sword_Idle,k:Walk_Loop,k:Jog_Fwd_Loop,k:Sprint_Loop,k:Sword_Block,k:SAL0,k:SAL1,k:SAL2"],
	["spat_muhafiz", "d", "biz_muhafiz", "spathion", "k:Sword_Idle,k:Walk_Loop,k:Jog_Fwd_Loop,k:Sprint_Loop,k:Sword_Block,k:SAL0,k:SAL1,k:SAL2"],
	["mizrak_yeniceri", "S", "asker_yeniceri", "e:spear", DK],
	["mizrak_biz", "S", "biz_mizrakci", "e:spear", DK],
	["mizrak_hasan", "S", "hasan", "e:spear", DK],
	["mizrak_yakovos", "P", "yakovos", "e:spear", DK],
	["mizrak_ceneviz", "S", "ceneviz_asker", "e:spear", DK],
	["balta_azap", "S", "azap", "e:axe", DK],
	["balta_yeniceri", "S", "asker_yeniceri_mavi", "e:axe", DK],
	["mesale_yeniceri", "S", "asker_yeniceri", "e:torch", DK],
	["mesale_azap", "S", "azap2", "e:torch", DK],
	["yay_okcu", "S", "biz_okcu", "e:bow", "dur,yuru,kos,a:aim"],
	["yay_azap", "S", "azap", "e:bow", "dur,yuru,kos,a:aim"],
	["yay_radu", "P", "radu", "e:bow", "dur,yuru,a:aim"],
	["tufek_biz", "S", "biz_mizrakci", "e:handgun", "dur"],
	["tufek_yeniceri", "S", "asker_yeniceri", "e:handgun", "dur"],
	["kazma_madenci", "P", "novo_madenci", "e:pick", DK],
	["kazma_dragan", "P", "dragan", "e:pick", DK],
	["kandil_madenci", "P", "novo_madenci", "e:lamp", DK],
	["kandil_papaz", "P", "biz_papaz", "e:lamp", DK],
	["kandil_yakovos", "P", "yakovos", "e:lamp", DK],
	["degnek_gurani", "P", "gurani", "e:rod", "dur,yuru,konus"],
	["hac_papaz", "P", "biz_papaz", "e:cross", "dur,yuru"],
	["fanari_muhafiz", "P", "biz_muhafiz", "e:fanari", "dur,yuru"],
	["fanari_erkek", "P", "biz_erkek", "e:fanari", "dur,yuru"],
	["buhur_papaz", "P", "biz_papaz", "e:censer", "dur,yuru"],
	["buhur_kesis", "P", "biz_kesis", "e:censer", "dur,yuru"],
	["fener_ajan", "P", "ajan", "e:flashlight", DK],
	["tepsi_hikmet", "P", "hikmet", "h:tepsi", "dur,yuru,konus"],
	["tepsi_kadri", "P", "kadri", "h:tepsi", "dur,yuru,konus"],
	["tepsi_cayci", "P", "cayci", "h:tepsi", "dur,yuru"],
	["sini_radu", "P", "radu", "c:tray", "dur,yuru"],
	["kova_nihat", "P", "osmanli_isci", "t:bucket", DK],
	["kova_hamal", "P", "hamal", "t:bucket", DK],
	["cekic_urban", "P", "urban", "t:hammer:1.35", "is"],
	["cekic_isci", "P", "osmanli_isci", "t:hammer", "is"],
	["tokmak_isci", "P", "osmanli_isci", "t:mallet", "is"],
	["balta_isci", "P", "osmanli_isci", "t:axe", "is"],
	["satir_kadri", "P", "kadri", "t:cleaver:1.1", "is"],
	["bicak_isci", "P", "osmanli_isci", "t:knife", "is"],
	["kazmai_dragan", "P", "dragan", "t:pickaxe", "is"],
	["kurek_madenci", "P", "novo_madenci", "t:shovel", "is"],
	["kurek_isci", "P", "osmanli_isci", "t:shovel", "is"],
	["supurge_isci", "P", "osmanli_isci", "t:broom", "is"],
	["kepce_kadri", "P", "kadri", "t:ladle", "is"],
	["paddle_isci", "P", "osmanli_isci", "t:paddle", "is"],
	["firca_saray", "P", "biz_saray_1", "t:brush", "is"],
	["testere_isci", "P", "osmanli_isci", "t:saw", "is"],
	["harbi_topcu", "P", "topcubasi", "t:rammer", "is"],
	["sopa_vlad", "P", "vlad", "a:whittle", "is"],
	["yazi_gurani", "P", "gurani", "a:write", "is"],
	["yazi_sehzade", "P", "sehzade", "a:write", "is"],
	["yer_okur_sehzade", "P", "sehzade", "a:read_ground", "is"],
	["cuval_kesis", "P", "biz_kesis", "c:sack", DK],
	["cuval_hamal", "P", "hamal", "c:sack", DK],
	["cuval_isci", "P", "osmanli_isci", "c:sack", DK],
	["sepet_kadin77", "P", "s1977_kadin", "c:basket", DK],
	["sepet_bizkadin", "P", "biz_kadin", "c:basket", DK],
	["sepet_hamal", "P", "hamal", "c:basket", DK],
	["sandik_hamal", "P", "hamal", "c:crate", DK],
	["sandik_erkek", "P", "biz_erkek", "c:crate", DK],
	["sandik_yeniceri", "P", "asker_yeniceri", "c:crate", DK],
	["fici_erkek", "P", "biz_erkek", "c:barrel", DK],
	["fici_hamal", "P", "hamal", "c:barrel", DK],
	["fici_cocuk", "P", "osm_cocuk", "c:barrel", DK],
	["toprak_isci", "P", "osmanli_isci", "c:earth", DK],
	["toprak_mizrakci", "P", "biz_mizrakci", "c:earth", DK],
	["kalas_erkek", "P", "biz_erkek", "c:plank", DK],
	["kalas_hamal", "P", "hamal", "c:plank", DK],
	["koltuk_sehzade", "P", "sehzade", "tuck", "dur,yuru,konus"],
	["oku_nihat", "P", "nihat2", "h:form:oku", "dur,yuru,konus"],
	["oku_hikmet", "P", "hikmet", "h:form:oku", "dur,konus"],
	["oku_erkek26", "P", "s2026_erkek", "h:gazete:oku", "dur"],
	["kitap_sehzade", "P", "sehzade", "h:kitap:oku", "dur"],
	["goster_nihat", "P", "nihat2", "h:form", "dur,yuru,konus"],
	["goster_fatih", "P", "fatih", "h:form", "dur,konus"],
	["goster_halil", "P", "halil2", "h:mektup", "dur,konus"],
	["goster_huseyin", "S", "huseyin", "h:kup", "dur,konus"],
	["goster_hasan", "S", "hasan", "h:termos", "dur,konus"],
	["kaftan_lutfi", "P", "lutfi", "h:kaftan", "dur,konus"],
	["davul_yeniceri", "S", "asker_yeniceri", "davul", "dur,yuru"],
	["davul_azap", "P", "azap", "davul", "dur,yuru"],
	["davul_77", "P", "s1977_erkek", "davul", "dur"],
	["yag_topcu", "G", "asker_yeniceri", "", "dur"],
	["at_fatih", "A", "fatih", "", "dur,at"],
	["at_sipahi", "A", "sipahi", "", "dur,at"],
	["at_ulak", "A", "ulak", "e:spear", "dur,at"],
	["kon_shk", "F", "shk", "", "is"], ["kon_col", "F", "col", "", "is"], ["kon_cur", "F", "cur", "", "is"], ["kon_gal", "F", "gal", "", "is"],
	["kon_tes", "F", "tes", "", "is"], ["kon_edi", "F", "edi", "", "is"], ["kon_sok", "F", "sok", "", "is"], ["kon_new", "F", "new", "", "is"],
	["kon_gui", "F", "gui", "", "is"], ["kon_arc", "F", "arc", "", "is"], ["kon_dio", "F", "dio", "", "is"], ["kon_evl", "F", "evl", "", "is"],
	["kon_cen", "F", "gen", "", "is"], ["kon_nap", "F", "nap", "", "is"],
]
const HIZ := {"yuru": 1.25, "kos": 3.5}
var _kam: Camera3D
var _ler: Array = []
var _mdl := {}


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	seed(7)
	KumOva.kur(self)
	DirAccess.make_dir_recursive_absolute(HAM)
	_kam = Camera3D.new()
	_kam.fov = 40.0
	add_child(_kam)
	_kam.current = true
	get_viewport().disable_3d = _arg("kareler") != ""      # yazılımla çizim yavaş: yalnız çekilen kareler çizilir
	_calis.call_deferred()


func _kur(t: Array, x: float) -> Dictionary:
	var e := {"t": t, "x": x}
	var k: Node3D
	var ust: Node3D
	var sil := str(t[3])
	match str(t[1]):
		"D", "d":
			var d := Duelist.new((OSM if sil == "kilij" else BIZ).duplicate(), sil, 0.4, t[1] == "D")
			d.body.set_meta("gderi_model", t[2])
			ust = d
			k = d.body
		"S":
			k = Soldier.new(Color("6a4030"), "stand", "helm" if str(t[2]).begins_with("biz") or str(t[2]).begins_with("cen") else "bork")
			k.set_meta("gderi_model", t[2])
			ust = k
		"G":
			k = Soldier.new(Color("6a4030"), "grease", "bork")
			k.set_meta("gderi_model", t[2])
			ust = k
		"F":
			for f in Buro._FG:
				if f[0] == t[2]:
					k = Person.new(f[4])
					k.set_meta("spk", f[1])
			if k == null:
				return {}
			ust = k
		"A":
			k = Person.new({"face": "fatih"} if t[2] == "fatih" else SIV.duplicate())
			k.set_meta("gderi_model", t[2])
			ust = Horse.new()
		_:
			var l := SIV.duplicate()
			if str(t[2]) in ["sehzade", "radu", "vlad", "osm_cocuk"]:
				l["child"] = true
			k = Person.new(l)
			k.set_meta("gderi_model", t[2])
			ust = k
	if k is Person:
		k.set_meta("no_talk", true)
		k.set_meta("no_chat", true)
	add_child(ust)
	ust.position = Vector3(x, 0, 0)
	if t[1] == "A":
		(ust as Horse).mount(k as Person)
	if t[1] in ["D", "d"]:
		ust.set_process(false)          # _ready'den SONRA (önce çağrılırsa Godot yeniden açar ve _anim_tick klibi ezer)
		ust.set_physics_process(false)
		e["an"] = (ust as Duelist).anim
	if t[1] == "F":
		FigCostume.dress(t[2], k as Person)
		if Buro._FG_POSE.has(t[2]):
			(k as Person).set_activity(Buro._FG_POSE[t[2]])
	e["k"] = k
	e["ust"] = ust
	return e


func _ver(e: Dictionary) -> void:
	var k: Node3D = e["k"]
	var s := str(e["t"][3])
	if s == "" or e["t"][1] in ["D", "d"]:
		return
	var p := s.split(":")
	match p[0]:
		"e":
			k.call("equip", p[1])
		"c":
			k.call("carry", p[1])
		"t":
			k.call("give_tool", p[1], {"scale": float(p[2])} if p.size() > 2 else {})
		"a":
			k.call("set_activity", p[1])
		"arm_shield":
			BattleExtras.arm_shield(k as Person, Color("7a2a24"))
		"overhead":
			BattleExtras.overhead_shield(k as Person, Color("7a2a24"))
		"overhead_hasir":
			BattleExtras.overhead_shield(k as Person, Color("8a2a2a"), false, true)
		"davul":
			DrumBeat.attach(k, Color("c8a070"), false)
		"tuck":
			var b := Node3D.new()
			Props.box(b, Vector3(0.2, 0.05, 0.27), Vector3.ZERO, Color("8a1c24"))
			(k as Person).tuck(b)
		"h":
			var m: Node3D
			match p[1]:
				"tepsi":
					m = Node3D.new()
					Props.box(m, Vector3(0.3, 0.012, 0.18), Vector3.ZERO, Color("b8bcc4"))
					for i in 2:
						Props.cyl(m, 0.025, 0.09, Vector3(-0.07 + i * 0.14, 0.051, 0), Color(0.6, 0.2, 0.15))
				"mektup":
					m = Node3D.new()
					Props.box(m, Vector3(0.22, 0.14, 0.006), Vector3.ZERO, Color("efe2c4"))
				"gazete":
					m = Node3D.new()
					Props.box(m, Vector3(0.42, 0.3, 0.006), Vector3.ZERO, Color("e4e0d4"))
				"kitap":
					m = Items.open_book()
				"kup":
					m = Handover.item_model("cube")
				"termos":
					m = Handover.item_model("thermos")
				"kaftan":
					m = Handover.kaftan_model()
				_:
					m = Handover.form_model()
			(k.get("rig") as Rig).hold_item(m, p.size() > 2, false)


func _calis() -> void:
	var sec := _arg("tur").split(",", false)
	var kipsec := _arg("kip").split(",", false)
	var dir := _arg("kareler")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	# cek=tur/kip/f/yon+yon,… : yalnız bu kareler (ölçüsüyle)
	var cek := {}
	for c in _arg("cek").split(",", false):
		var q := c.split("/")
		if not cek.has(q[0]):
			cek[q[0]] = {}
			sec.append(q[0])
		cek[q[0]][q[1]] = (cek[q[0]] as Dictionary).get(q[1], []) + [[int(q[2]), q[3].split("+")]]
	var x := 0.0
	for t: Array in TURLER:
		var al := false
		for s in sec:
			if t[0] == s or (s.ends_with("*") and str(t[0]).begins_with(s.trim_suffix("*"))):
				al = true
		if not al:
			continue
		var e := _kur(t, x)
		if e.is_empty():
			print("ESYAOLC_YOK %s" % t[0])
			continue
		_ler.append(e)
		x += 2.6 if t[1] != "A" else 4.0
	var orta := (x - 2.6) * 0.5
	_kamera(orta)
	for i in 8:
		await get_tree().process_frame
	for e in _ler:
		_ver(e)
	# Her kişi kendi kip listesinde ilerler (kipler sırayla, aynı uzunlukta)
	var enk := 0
	for e in _ler:
		var kk := Array(str(e["t"][4]).split(","))
		if not kipsec.is_empty():
			kk = kk.filter(func(q): return q in kipsec)
		if not cek.is_empty():
			kk = kk.filter(func(q): return (cek[e["t"][0]] as Dictionary).has(q))
		e["kip"] = kk
		enk = maxi(enk, kk.size())
	for j in enk:
		for e in _ler:
			e["simdi"] = e["kip"][j] if j < (e["kip"] as Array).size() else ""
			_kip_baslat(e)
		var bek := 44 if j > 0 else 70
		for f in bek + 41:
			for e in _ler:
				_kip_adim(e, f - bek)
			_kamera(orta)
			await get_tree().process_frame
			if not cek.is_empty():
				for e in _ler:
					if e["simdi"] != "":
						for q: Array in cek[e["t"][0]][e["simdi"]]:
							if q[0] == f - bek:
								_olc(e, f - bek)
								await _cek(dir, e, f - bek, q[1])
				continue
			if f >= bek and (f - bek) % maxi(int(_arg("adim", "10")), 1) == 0:
				for e in _ler:
					if e["simdi"] != "":
						_olc(e, f - bek)
			if dir != "" and (f - bek) in Array(_arg("anlar", "16").split(",")).map(func(q): return int(q)):
				for e in _ler:
					if e["simdi"] != "":
						await _cek(dir, e, f - bek)
	get_tree().quit()


func _kamera(orta: float) -> void:
	var z := 0.0
	_kam.position = Vector3(orta, 1.5, z + maxf(4.5, 3.0 + orta * 0.9))
	_kam.look_at(Vector3(orta, 1.0, z))


func _klip(e: Dictionary) -> String:
	var kl := str(e["simdi"]).substr(2)
	return Duelist.ATTACK_CLIP[int(kl.substr(3))] if kl.begins_with("SAL") else kl


func _kip_baslat(e: Dictionary) -> void:
	var kip := str(e["simdi"])
	var k: Node3D = e["k"]
	(e["ust"] as Node3D).position = Vector3(e["x"], 0, 0)
	k.set("talking", kip == "konus")
	var rg: Rig = k.get("rig")
	if kip == "comel":
		k.call("set_activity", "crouch") if k is Person else rg.set("activity", "crouch")
	elif kip.begins_with("a:"):
		if k is Soldier:
			k.set("pose", kip.substr(2))
		rg.activity = kip.substr(2)
	elif str(e["t"][4]).contains("comel") or str(e["t"][4]).contains("a:"):
		if k is Soldier:
			k.set("pose", "stand")
		rg.activity = ""


## Klip kipleri: döngülüler oynar; tek atımlı klipte ölçü anı (0..40) klibin 0..%100'üne düşer. Yürüyen/koşan yerinde durmaz: ileri
## gider, ölçü bitince geri alınır (kök adımı 30 fps)
func _kip_adim(e: Dictionary, f: int) -> void:
	var kip := str(e["simdi"])
	var ust: Node3D = e["ust"]
	var v: float = HIZ.get(kip, 0.0)
	if kip == "at":
		v = 1.6
		(ust as Horse).speed = v
	elif ust is Horse:
		(ust as Horse).speed = 0.0
	if e.has("an") and kip != "":
		var kl := _klip(e)
		var an: LimbAnim = e["an"]
		var rg: Rig = e["k"].get("rig")
		if kl == "Walk_Loop":
			v = 1.4
		elif kl == "Jog_Fwd_Loop":
			v = 3.6
		rg.speed = v
		if LimbAnim.has_clip(kl):
			if kl.ends_with("_Loop") or kl in ["Sword_Idle", "Sword_Block"]:
				an.play(kl, 1.0)
			else:
				an.scrub(kl, LimbAnim.length(kl) * clampf(f / 40.0, 0.0, 1.0))
		else:
			e["simdi"] = ""
			print("ESYAOLC_KLIPYOK ", kl)
	if v > 0.0:
		ust.position.z += v / 30.0
		if f < 0 and ust.position.z > 1.5:       # ısınırken kameranın önünde döner
			ust.position.z -= 3.0


func _obek(sk: Skeleton3D, i: int) -> int:
	var nm := sk.get_bone_name(i)
	var yan := 0
	var p := i
	var g := 0
	while p >= 0:
		var n := sk.get_bone_name(p)
		var y := 8 if n.begins_with("L_") else (16 if n.begins_with("R_") else 0)
		if n == "Head" or n.contains("Neck"):
			return 1
		if n.contains("Thumb"):
			return y + 5
		if n.contains("Index") or n.contains("Middle") or n.contains("Ring") or n.contains("Pinky"):
			return y + 6
		if n.ends_with("Hand") or n.contains("Avuc"):
			return y + 4
		if n.contains("Forearm"):
			return y + 3
		if n.contains("Upperarm"):
			return y + 2
		if n.contains("Thigh") or n.contains("Calf") or n.contains("Foot") or n.contains("Toe"):
			return y + 7
		p = sk.get_bone_parent(p)
	return g


## Bebeğin "l"/"r" kolunun modeldeki öneki (L_/R_)
func _yan_kod(g, yan: String) -> int:
	for z: Dictionary in g._zincir:
		if z["tur"] == "kol" and z["yan"] == yan:
			return 1 if str(g.skel.get_bone_name(z["kem"][2])).begins_with("L_") else 2
	return 0


func _model_yaz(g, yol: String) -> Array:
	var sk: Skeleton3D = g.skel
	var liste: Array = []
	var f := FileAccess.open(yol, FileAccess.WRITE)
	var ms: Array = []
	for c in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh != null and mi.skin != null and mi.visible:
			for si in mi.mesh.get_surface_count():
				ms.append([mi, si])
	f.store_32(ms.size())
	for q: Array in ms:
		var mi: MeshInstance3D = q[0]
		var arr := mi.mesh.surface_get_arrays(q[1])
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		f.store_32(v.size())
		f.store_32(bo.size() / maxi(v.size(), 1))
		f.store_32(mi.skin.get_bind_count())
		f.store_32(ix.size())
		f.store_buffer(v.to_byte_array())
		f.store_buffer(bo.to_byte_array())
		f.store_buffer(we.to_byte_array())
		f.store_buffer(ix.to_byte_array())
		var gr := PackedByteArray()
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			gr.append(_obek(sk, maxi(bi, 0)))
		f.store_buffer(gr)
	f.close()
	return ms


## Kişinin eşyaları: [ad, düğüm, sınıf (1 levha), ön yön (dünya), tutan yan]
func _esyalar(e: Dictionary, g) -> Array:
	var k: Node3D = e["k"]
	var rg: Rig = k.get("rig")
	var o: Array = []
	var gorulen := {}
	var aday: Array = (e["ust"] if e["t"][1] != "A" else k).find_children("*", "MeshInstance3D", true, false)
	if e["t"][1] == "A" and (e["ust"] as Horse)._dizgin != null:
		aday.append((e["ust"] as Horse)._dizgin)
	for c in aday:
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or g._gizli.has(mi) or g.model.is_ancestor_of(mi) or g.skel.is_ancestor_of(mi):
			continue
		if rg.head != null and rg.head.is_ancestor_of(mi):
			continue
		# Üst düğüm: pivotun (kol, dirsek, bilek, gövde, kişi) doğrudan çocuğu
		var n: Node = mi
		while n.get_parent() != null and not n.get_parent() in [rg.elbow_l, rg.elbow_r, rg.arm_l, rg.arm_r, rg.body, k, e["ust"], rg.leg_l, rg.leg_r, rg.knee_l, rg.knee_r] \
				and String(n.get_parent().name) != "Wrist":
			n = n.get_parent()
		if n == k or n == rg.body or n in [rg.leg_l, rg.leg_r, rg.knee_l, rg.knee_r]:
			continue
		if not gorulen.has(n):
			gorulen[n] = []
		gorulen[n].append(mi)
	for n: Node3D in gorulen:
		var ad := String(n.name).replace("@", "")
		for m in ["esya_tur", "tool_kind", "yuk_tur"]:
			if n.has_meta(m):
				ad = str(n.get_meta(m))
		var sinif := 0
		var on := Vector3.ZERO
		var tut := 0
		var kap: Node3D = n
		if e["t"][1] == "A" and n == (e["ust"] as Horse)._dizgin:
			ad = "dizgin"
		elif n == rg.arm_shield or n == rg.shield_node:
			ad = "kalkan" if n == rg.arm_shield else "kalkan_ust"
			if n.has_meta("esya_kok") and is_instance_valid(n.get_meta("esya_kok")):
				kap = n.get_meta("esya_kok")
			sinif = 1
			on = kap.global_basis.z.normalized()
			tut = _yan_kod(g, "l") if n == rg.arm_shield else 0
		elif n == rg._held:
			ad = "elde_" + str(e["t"][3]).get_slice(":", 1)
			tut = _yan_kod(g, "r")
			if str(e["t"][3]).contains("tepsi"):
				sinif = 1
				on = (n.get_child(0) as Node3D).global_basis.y.normalized()
		elif ad == "tray":
			sinif = 1
			on = n.global_basis.y.normalized()
		o.append([ad, gorulen[n], sinif, on, tut, n])
	return o


func _olc(e: Dictionary, f: int) -> void:
	var k: Node3D = e["k"]
	var g = k.get_node_or_null("GDeri")
	var t: Array = e["t"]
	if g == null or not g.giyili():
		if not e.has("yok"):
			print("ESYAOLC_MODELYOK %s" % t[0])
			e["yok"] = true
		return
	var sk: Skeleton3D = g.skel
	var my := HAM + str(t[0]) + _arg("ek") + ".mdl"
	if not _mdl.has(t[0]):
		_mdl[t[0]] = _model_yaz(g, my)
	var ms: Array = _mdl[t[0]]
	var es := _esyalar(e, g)
	if es.is_empty() and not e.has("esyok"):
		print("ESYAOLC_ESYAYOK %s kip=%s" % [t[0], e["simdi"]])
		e["esyok"] = true
	for q: Array in es:
		var ky := HAM + str(t[0]) + _arg("ek") + ".kare"
		var fl := FileAccess.open(ky, FileAccess.WRITE)
		for a in 3:
			fl.store_float(k.global_position[a])
		for m: Array in ms:
			var mi: MeshInstance3D = m[0]
			for b in mi.skin.get_bind_count():
				var bi := mi.skin.get_bind_bone(b)
				if bi < 0:
					bi = sk.find_bone(mi.skin.get_bind_name(b))
				var x: Transform3D = sk.global_transform * sk.get_bone_global_pose(maxi(bi, 0)) * mi.skin.get_bind_pose(b)
				for r in 3:
					fl.store_float(x.basis.x[r])
					fl.store_float(x.basis.y[r])
					fl.store_float(x.basis.z[r])
					fl.store_float(x.origin[r])
		fl.store_32(q[2])
		fl.store_32(q[4])
		for a in 3:
			fl.store_float((q[3] as Vector3)[a])
		var uc := PackedVector3Array()
		for mi: MeshInstance3D in q[1]:
			uc.append_array(mi.global_transform * mi.mesh.get_faces())
		fl.store_32(uc.size() / 3)
		fl.store_buffer(uc.to_byte_array())
		fl.close()
		var out: Array = []
		OS.execute(OLC, [my, ky], out)
		var js := str(out[0]).strip_edges() if not out.is_empty() else "{}"
		print("ESYAOLC {\"tur\":\"%s\",\"model\":\"%s\",\"kip\":\"%s\",\"f\":%d,\"esya\":\"%s\",\"kat\":%d,%s" % [t[0], g.ad, e["simdi"], f, q[0], g.katman(), js.substr(1)])


func _cek(dir: String, e: Dictionary, f: int, yonler: Array = []) -> void:
	var k: Node3D = e["k"]
	var p: Vector3 = k.global_position
	var bz := (k.get("rig") as Rig).body.global_basis
	var on := Vector3(bz.z.x, 0, bz.z.z).normalized()
	var sag := Vector3(bz.x.x, 0, bz.x.z).normalized()
	var boy := 1.0 if not str(e["t"][2]) in ["sehzade", "radu", "vlad", "osm_cocuk"] else 0.72
	if e["ust"] is Horse:
		boy = 1.7
	var goz := {"on": on * 3.3 + sag * 0.5 + Vector3(0, 1.4 * boy, 0), "sol": -sag * 3.1 + on * 1.2 + Vector3(0, 1.35 * boy, 0), "sag": sag * 3.1 + on * 1.2 + Vector3(0, 1.35 * boy, 0),
		"ust": on * 1.7 - sag * 0.9 + Vector3(0, 3.0 * boy, 0), "ark": -on * 3.1 + sag * 0.8 + Vector3(0, 1.5 * boy, 0)}
	get_tree().paused = true
	get_viewport().disable_3d = false
	for d in _ler:
		(d["ust"] as Node3D).visible = d == e
	for y in (yonler if not yonler.is_empty() else Array(_arg("yon", "on,sol").split(","))):
		_kam.global_position = p + goz[y]
		_kam.look_at(p + Vector3(0, 0.98 * boy, 0))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%d_%s.jpg" % [dir, e["t"][0], str(e["simdi"]).replace(":", ""), f, y], 0.88)
	for d in _ler:
		(d["ust"] as Node3D).visible = true
	get_viewport().disable_3d = _arg("kareler") != ""
	get_tree().paused = false

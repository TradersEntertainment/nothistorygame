extends Node3D
## Bölüm 10Z — Ziyafet (Tolga · 25 Nisan 1453). CHAPTERS Bölüm 10, STORY_BRANCHES Son 8.
##
## 9.1'de Kadri'nin teklifi kabul edildi: Sultan'ın ziyafetini Tolga pişirecek.
##   1. Menü: Tolga modern yemek önerir, her biri tarihe takılır (domates ve patates Amerika'dan gelir,
##      acı biber de yoktur). Sonunda dönemin malzemeleriyle üç tabak seçilir.
##   2. Ocak: üç tabak, ısı çubuğu (yeşilde dur). Kırmızı = yandı. Her tabaktan sonra Kadri'nin "denetimi".
##      🥜 leblebi gizli malzeme olarak eklenebilir.
##   3. İki tabak yanarsa mutfak alev alır, havaya patlamış leblebi yağar → 10Z.2 (Paradoks +30)
##      Yoksa Fatih mutfağa gelir, üçüncü tabağı tadar: "Bunu kim pişirdi?" → 10Z.1 (W7 Sultan'ın Sofrası)
##   --autotest[=fire|noleb|next]   (varsayılan: 10Z.1)

const KITCHEN := Vector3(-13.0, 0.0, -8.0)
const STOVES := [Vector3(-14.8, 0.0, -8.8), Vector3(-13.0, 0.0, -8.8), Vector3(-11.2, 0.0, -8.8)]
const TOLGA_AT := Vector3(-13.0, 0.0, -5.6)
const KADRI_AT := Vector3(-15.6, 0.0, -6.6)
const DOOR := Vector3(-8.0, 0.0, -4.0)
## Kazan başında duruş: tezgâhla kazanlar arasındaki koridor (z -7,0..-8,25). Tolga kazanın önünde, Kadri bir adım solunda
const OCAK_TOLGA := [Vector3(-14.4, 0.0, -7.65), Vector3(-12.65, 0.0, -7.65), Vector3(-11.0, 0.0, -7.65)]
const OCAK_KADRI := [Vector3(-15.65, 0.0, -8.05), Vector3(-13.95, 0.0, -7.95), Vector3(-12.3, 0.0, -7.95)]
const GECIT := Vector3(-14.48, 0.0, -6.7)      # tezgâhın sol ucuyla sepetlerin arası: Kadri koridora buradan girer çıkar
const GECIT_TOLGA := Vector3(-14.62, 0.0, -6.85)      # aynı geçitte Tolga'nın yolu (yarıçapı 0,3: tezgâh köşesine değmeden)
const TABAK_YERI := Vector3(-13.05, 0.9, -6.42)      # tezgâhın ön kenarı, kesme tahtasının önü
const YEMEK := ["SOUP", "MAIN", "SWEET"]
const MUTFAK := preload("res://scripts/level/mutfak.gd")
const YerineKoy := preload("res://scripts/player/yerine_koy.gd")
## Ziyafeti izleme yeri: tentenin ön sağ direğinin önünde; Kadri, sofra ve gelen Sultan aynı bakışta
const ZIYAFET_TOLGA := Vector3(-10.9, 0.0, -4.6)
const ZIYAFET_KADRI := Vector3(-9.35, 0.0, -4.05)
const ZIYAFET_SULTAN := Vector3(-8.33, 0.0, -5.0)      # tentenin germe halatı Tolga'nın gözünden Sultan'ın önünden geçmesin
const ISTIF := Vector3(-13.85, 0.0, -8.62)      # iki kazanın arasında odun
const KAZAN_CAP := [1.12, 0.94, 1.2]            # camp_day._build_kitchen ölçüleri
## Kazanın içi menüye göre: ham ve pişmiş renk, içinde yüzenler [renk, boy, adet]
const ICERIK := [
	[{"ham": "cbb795", "pis": "bf6230", "ek": [["a83a1c", Vector3(0.05, 0.012, 0.04), 9], ["6f8a3a", Vector3(0.022, 0.006, 0.012), 22]]},      # tarhana: kızgın yağ, nane
		{"ham": "b7a57c", "pis": "d59b38", "ek": [["a83a1c", Vector3(0.045, 0.01, 0.03), 8], ["7d5a2a", Vector3(0.02, 0.012, 0.02), 26]]}],      # mercimek
	[{"ham": "9d8570", "pis": "864020", "ek": [["8a4c34", Vector3(0.1, 0.07, 0.085), 12], ["e4d2ac", Vector3(0.07, 0.03, 0.09), 7], ["d9b56a", Vector3(0.035, 0.032, 0.035), 14]]},      # kuzu yahnisi
		{"ham": "cfcab8", "pis": "eee2c0", "ek": [["fbf5e4", Vector3(0.012, 0.012, 0.045), 170], ["8a4c34", Vector3(0.085, 0.055, 0.07), 10]]}],      # etli pilav
	[{"ham": "d6d0b6", "pis": "e7ab28", "ek": [["f3dc92", Vector3(0.011, 0.01, 0.036), 90], ["a8202a", Vector3(0.022, 0.018, 0.022), 14]]},      # zerde: pirinç, nar
		{"ham": "d8c595", "pis": "b67e3c", "ek": [["c99a5a", Vector3(0.06, 0.035, 0.05), 46], ["f0dcae", Vector3(0.018, 0.012, 0.03), 22]]}]]      # irmik helvası, fıstık

var _ladle: Node3D
var _made_up := 0
var day: CampDay
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _good := 0
var _burnt := 0
var _thermos_saved := false     # Kadri'deki termos (6a takası) ilk taşan tabağı kurtardı
var _leblebi := false
var _leblebi_at := -1           # leblebinin girdiği tabak: 0 çorba, 1 ana yemek, 2 tatlı
var _main_good := false         # ana yemek (yahni/pilav) tam pişti mi
var _yanik: Array[int] = []     # yanan kazanlar (sırayla): son yanan patlar
var _kasikta := false           # Kadri'nin elinde tadım kaşığı
var _termos: Node3D             # Kadri'ye verilen termos: tezgâhta durur
var _sofra: Node3D              # akşamki ziyafet sofrası
var _sultan_yer := Vector3.ZERO
var _sofra_y := 0.4             # sofranın üstü (yerelde)
var _kadri_yerde := [true]      # ziyafette sofrayı gören yerine vardı mı
var _tabak: Node3D              # oyuncunun sofraya götürdüğü son tabak
var _menu: Array[int] = []
var _kaz: Array[Dictionary] = []      # kazanların içi: n (yüzey düğümü), m (boya), y, r, t (yüzenlerin boyası)
var _durum := ["", "", ""]            # her tabağın sonucu: sweet, weak, hot, saved
var _kurek: Node3D                    # iki elle tutulan karıştırma küreği
var _konuk: Array[Person] = []
var _bakiyorlar := false              # sofradakiler yemeği bırakıp Tolga'ya bakar
var _is_id := ""                      # oyuncunun şimdi yapacağı iş
var _is_istem := ""
var _is_kalan := 0
var _is_vur := Callable()
var kadri: Person
var fatih: Person


func _ready() -> void:
	GameState.snapshot(10)
	_apply_autotest_setup()
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	day = CampDay.al(self, {"ates": load("res://scripts/acikdunya/yol.gd").yolda()})      # 9'dan yürüyerek gelindiyse aynı ordugâh
	if day.ring_node:
		day.ring_node.queue_free()
	day.goat.chase = null
	kadri = day.kadri
	kadri.position = KADRI_AT
	kadri.look_target = player
	kadri.set_activity("")          # bu bölümde doğramaz, Tolga'yı yönetir (satır elinden kalkar)
	fatih = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true, "robe": Color("c8323a"),
		"hair": Color("2a1e14"), "skin": Color("e0b08a")})
	fatih.scale = Vector3(1.06, 1.06, 1.06)
	fatih.visible = false
	add_child(fatih)
	if not GModel.acik():      # kaftan modelinin kendi şeridi var; bu çıta önünde boyalı levha gibi duruyordu
		Props.box(fatih, Vector3(0.06, 1.1, 0.02), Vector3(0, 0.95, 0.25), Color("d8b040"))
	_tezgah_cevresi()
	MUTFAK.su_ficisi(self, SU_FICISI)      # mutfağın suyu: yangında kova buradan dolar
	_kova_yerde = MUTFAK.esya(self, "esya_kova", SU_FICISI + Vector3(0.78, 0, 0.3), Vector3(0.34, 0.36, 0.34), 30.0)
	_kazanlari_bosalt()
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	GameState.chapter_outcomes[9] = "9.1"
	GameState.chapter_outcomes[6] = "6a.1"
	if GameState.autotest_variant == "noleb":
		GameState.bag.erase("chickpeas")
	elif not "chickpeas" in GameState.bag:
		GameState.bag.append("chickpeas")
	if GameState.autotest_variant == "thermos":
		GameState.flags["given"] = {"thermos": "kadri"}      # 6a'da kaftanla takas


func _d(sec: float) -> float:
	return 0.05 if GameState.autotest else sec


func _wait(sec: float) -> void:
	await get_tree().create_timer(_d(sec), false).timeout      # duraklatmada beklemez


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH10Z_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH10Z_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	player.global_position = TOLGA_AT + Vector3(0, 0.1, 0)
	player.face(kadri.global_position + Vector3(0, 1.5, 0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	for id in ["mg:cauldron", "mg:archery", "mg:haggle_urban"]:      # iş başındayken oyuna dalınmaz
		day.nokta_ac(id, false)
	await _k("D10Z_K_01")
	if GameState.autotest:
		await _t("D10Z_T_02")
		await _k("D10Z_K_03")
	else:
		# Gerisi oyuncu serbestken: söz bitince menü Kadri'nin yanında kurulur
		player.frozen = false
		hud.set_objective(tr("UI_OBJ10Z_MENU"), kadri, 2.0)
		await hud.soz_akisi([["SPK_TOLGA", "D10Z_T_02"], ["SPK_KADRI", "D10Z_K_03"]], {"konusan": kadri, "menzil": 8.0})
		while _uzak(kadri.global_position) > 3.4:
			await get_tree().process_frame
		player.frozen = true
		player.face(kadri.global_position + Vector3(0, 1.5, 0))
	await _menu_planning()
	await _cooking()
	if _burnt >= 2:
		await _fire()
	else:
		await _feast()
	await _end_chapter()


## Bir avuç leblebi kazana: el atar, taneler kameradan ocağa uçar.
func _toss_leblebi(stove: Vector3) -> void:
	player.face(stove + Vector3(0, 1.1, 0))      # kamera tadan Kadri'de kalıyor, taneler kadrajın dışına uçuyordu
	player.hand_gesture("throw")
	Audio.sfx("al", -14.0, 1.35)
	if Handover.instant():
		return
	var from := player.camera.global_transform * Vector3(0.1, -0.2, -0.5)
	for k in 7:
		var b := Props.ball(self, 0.02, from, Color("e2b85a"), Vector3.ONE, 5)
		var tw := b.create_tween()
		tw.tween_property(b, "global_position", stove + Vector3(randf_range(-0.2, 0.2), 1.0, randf_range(-0.2, 0.2)), 0.5 + k * 0.03).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(b.queue_free)


## Menü sorulurken kazanlarda yalnız su kaynar (yemek çoktan pişmiş görünüyordu). Yalnız bu bölümde: mutfağın kendisi aynı
func _kazanlari_bosalt() -> void:
	for i in 3:
		var cap: float = KAZAN_CAP[i]
		var y := 0.36 + cap * 0.74 * 0.86
		var kok: Node3D = null
		for n in day.get_children():
			if not n is Node3D or Vector2(n.position.x - STOVES[i].x, n.position.z - STOVES[i].z).length() > 0.05:
				continue
			var ust: MeshInstance3D = null
			for c in n.get_children():
				if c is MultiMeshInstance3D and ust != null:      # çorbanın üstünde yüzenler
					c.visible = false
					ust.visible = false
					kok = n
					break
				ust = c as MeshInstance3D if c is MeshInstance3D and absf(c.position.y - y) < 0.02 and absf(c.position.x) < 0.01 else null
		if kok == null:
			_kaz.append({})
			continue
		var s := Node3D.new()
		s.position = Vector3(0, y, 0)
		kok.add_child(s)
		var r := cap * 0.4
		MUTFAK.corba(s, Vector3.ZERO, r, Color("ececec"), 31 + i)
		(s.get_child(1) as Node3D).visible = false
		var m := (s.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
		m.albedo_color = Color("5f6c66")
		m.roughness = 0.3
		_kaz.append({"n": s, "m": m, "y": y, "r": r, "kok": kok, "ham": Color("5f6c66"), "pis": Color("5f6c66"), "p": 0.0})


func _tane_koy(i: int, l: Array, tohum: int) -> StandardMaterial3D:
	var k: Dictionary = _kaz[i]
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var hepsi: Array = []
	for q: Array in l:
		for j in int(q[2]):
			hepsi.append([Color(q[0]), q[1]])
	var top := SphereMesh.new()
	top.radius = 0.5
	top.height = 1.0
	top.radial_segments = 8
	top.rings = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = top
	mm.instance_count = hepsi.size()
	for j in hepsi.size():
		var a := rn.randf() * TAU
		var u: float = sqrt(rn.randf()) * k["r"] * 0.88
		mm.set_instance_transform(j, Transform3D(Basis(Vector3.UP, rn.randf() * TAU) * Basis.from_scale((hepsi[j][1] as Vector3) * rn.randf_range(0.85, 1.2)), Vector3(cos(a) * u, 0.004, sin(a) * u)))
		mm.set_instance_color(j, (hepsi[j][0] as Color).darkened(rn.randf() * 0.2))
	var m := (k["m"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.albedo_color = Color.WHITE
	m.roughness = 0.7
	var ti := MultiMeshInstance3D.new()
	ti.multimesh = mm
	ti.material_override = m
	(k["n"] as Node3D).add_child(ti)
	ti.scale = Vector3(0.35, 1.0, 0.35)
	ti.create_tween().tween_property(ti, "scale", Vector3.ONE, _d(0.6)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return m


## Seçilen yemeğin malzemesi kazanın yüzünde
func _malzeme_kur(i: int) -> void:
	if _kaz[i].is_empty() or i >= _menu.size():
		return
	var ic: Dictionary = ICERIK[i][clampi(_menu[i] - 1, 0, 1)]
	_kaz[i]["ham"] = Color(ic["ham"])
	_kaz[i]["pis"] = Color(ic["pis"])
	(_kaz[i]["m"] as StandardMaterial3D).roughness = 0.55
	_kaz[i]["t"] = _tane_koy(i, ic["ek"], 40 + i)


## p: pişme (0 çiğ, 1 tam), yanik: 0–1
func _kazan_renk(p: float, yanik: float, i: int) -> void:
	var k: Dictionary = _kaz[i]
	if k.is_empty():
		return
	k["p"] = p
	(k["m"] as StandardMaterial3D).albedo_color = (k["ham"] as Color).lerp(k["pis"], p).lerp(Color("17110d"), yanik)
	if k.has("t"):
		(k["t"] as StandardMaterial3D).albedo_color = Color.WHITE.lerp(Color("2b2019"), yanik)


## Çubuk yürürken: yemek renk alır, ateş harlandıkça kabarır; küreğin peşinden döner
func _kaynat(i: int, val: float, t: float, dt: float) -> void:
	var k: Dictionary = _kaz[i]
	if k.is_empty():
		return
	_kazan_renk(maxf(k["p"], minf(t / 8.0, 1.0) * 0.55), 0.0, i)
	var s: Node3D = k["n"]
	s.rotation.y -= dt * 1.1
	s.position.y = k["y"] + smoothstep(0.72, 1.0, val) * 0.085 + sin(t * 9.0) * 0.005 * (0.4 + val)


## Ateş fazla kaldı: köpük kenardan taşar, ateşe tıslar; ikinci taşmada Kadri telaşlanır
func _tas(i: int, kez: int) -> void:
	var k: Dictionary = _kaz[i]
	var stove: Vector3 = STOVES[i]
	var renk: Color = (k["ham"] as Color).lerp(k["pis"], 0.5) if not k.is_empty() else Color("c8a878")
	var kenar := stove + Vector3(randf_range(-0.2, 0.2), 0.36 + KAZAN_CAP[i] * 0.74, KAZAN_CAP[i] * 0.46)
	var m := SphereMesh.new()
	m.radius = 0.02
	m.height = 0.04
	m.radial_segments = 8
	m.rings = 4
	m.material = Vfx._mat(Color.WHITE)
	Vfx._burst(self, kenar, 34, m, Vfx._grad([renk.lightened(0.25), renk, Color(renk, 0.0)]), 0.9, Vector2(0.3, 1.1), 42.0, Vector3(0, -7.0, 0), Vector2(0.7, 1.5), Vector3(0, 0.7, 0.7))
	Vfx.steam(self, stove + Vector3(0, 0.75, 0.5), false, 1.4)
	Audio.sfx_at("splash", kadri, -14.0, 1.5)
	Audio.sfx("cizir", -10.0, 0.93)
	if kez >= 2:
		kadri.emote("facepalm" if kez % 3 == 0 else "point")


func _kazan_sonuc(i: int, bolge: String) -> void:
	_durum[i] = bolge
	var k: Dictionary = _kaz[i]
	if k.is_empty():
		return
	var p0: float = k["p"]
	var p1: float = {"sweet": 1.0, "weak": minf(p0, 0.3), "saved": 0.35, "hot": 1.0}[bolge]
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(q: float): _kazan_renk(lerpf(p0, p1, q), q * {"hot": 1.0, "saved": 0.25}.get(bolge, 0.0), i), 0.0, 1.0, _d(1.1))
	tw.tween_property(k["n"], "position:y", k["y"], _d(0.8))
	if bolge == "hot":
		Vfx.smolder(self, STOVES[i] + Vector3(0, k["y"], 0), 0.4, false, true)


## Karıştırma küreği iki elde: ucu kazanın içinde döner (elde küçük bir kepçe, yemeğin üstünde boşta sallanıyordu)
const KUREK_BOY := 1.2

func _kurek_al() -> void:
	if is_instance_valid(_kurek):
		return
	_kurek = Node3D.new()
	add_child(_kurek)
	if MUTFAK.esya(_kurek, "esya/el/esya_karistirma_kuregi", Vector3.ZERO, Vector3(0.13, KUREK_BOY, 0.045), 0.0, {"ana": "-y"}) == null:
		MUTFAK.direkler(_kurek, [[Vector3.ZERO, Vector3(0, KUREK_BOY, 0), 0.018]], Color("8a6a44"), 9)
	player.show_remote(false)


func _karistir(i: int, t: float) -> void:
	if not is_instance_valid(_kurek):
		return
	var y: float = _kaz[i].get("y", 1.05)
	var r: float = _kaz[i].get("r", 0.42) * 0.5
	var c := player.camera
	var uc: Vector3 = STOVES[i] + Vector3(sin(t * 2.6) * r, y - 0.13, cos(t * 2.6) * r * 0.8)
	var el := c.global_transform * Vector3(0.05 + sin(t * 2.6) * 0.045, -0.3, -0.44 + cos(t * 2.6) * 0.03)
	var e := (el - uc).normalized()
	var x := e.cross(Vector3.BACK).normalized()
	_kurek.global_transform = Transform3D(Basis(x, e, x.cross(e)), uc)
	var d := el.distance_to(uc)
	var ek := c.global_basis.inverse() * e
	player.iki_tut(c.to_local(uc + e * (d - 0.13)), ek, c.to_local(uc + e * (d + 0.12)), ek)


## Kürek kazanda, kenarına dayalı kalır
func _kurek_birak(i: int) -> void:
	player.release_both()
	player.show_remote(true)
	if not is_instance_valid(_kurek):
		return
	var k := _kurek
	_kurek = null
	var rim: Vector3 = STOVES[i] + Vector3(0.2, 0.36 + KAZAN_CAP[i] * 0.74 + 0.02, KAZAN_CAP[i] * 0.47)
	var uc: Vector3 = STOVES[i] + Vector3(-0.1, float(_kaz[i].get("y", 1.05)) - 0.34, -0.2)
	var e := (rim - uc).normalized()
	var x := e.cross(Vector3.BACK).normalized()
	var x0 := k.global_transform
	var x1 := Transform3D(Basis(x, e, x.cross(e)), uc)
	k.create_tween().tween_method(func(q: float): k.global_transform = x0.interpolate_with(x1, q), 0.0, 1.0, _d(0.35))


## Oyuncunun kendi işi: yere yürür, E'ye basar (kere kez). Beklerken serbesttir
func _yap(id: String, yer: Vector3, boy: Vector3, hedef: String, istem: String) -> void:
	hud.set_objective(tr(hedef), yer, 0.4)
	Props.is_kutusu(self, id, boy, yer)
	_is_id = id
	_is_istem = tr(istem)
	player.frozen = false
	player.odak_yenile()
	while _is_id != "" and is_inside_tree():
		await get_tree().process_frame
	_nokta_sil(id)
	hud.set_prompt("")
	hud.set_objective("")


## i. kazanın önü oyuncunun: üç kazan ayrı. İlkine malzemeyi atar; ikincisinin altı geçmiş, odun taşır; üçüncüde safranı sayar
## ya da helvayı karıştırır. Sonra ateş çubuğu
func _kazana(i: int) -> void:
	var stove: Vector3 = STOVES[i]
	var geldi := [false]
	_kadri_yuru(geldi, [GECIT, GECIT + Vector3(0, 0, -1.0), OCAK_KADRI[i]] if i == 0 else [OCAK_KADRI[i]])
	var on := Vector3(stove.x, 1.1, stove.z + 0.55)
	var boy := Vector3(1.1, 1.0, 0.6)
	if i == 1:
		await _yap("odun", ISTIF + Vector3(0, 0.35, 0.1), Vector3(0.8, 0.9, 0.7), "UI_OBJ10Z_ODUN", "UI_PROMPT10Z_ODUN")
		var kt := Node3D.new()
		MUTFAK.direkler(kt, [[Vector3(-0.24, 0, 0), Vector3(0.24, 0, 0), 0.055]], Color("6f5b45"), 77)
		player.hold_model(kt)
		kt.position = Vector3(0, -0.21, -0.52)
		player.iki_kolla(kt)      # odun iki avucun üstünde
		await _yap("ocak", Vector3(on.x, 0.8, on.z), Vector3(1.1, 1.4, 0.6), "UI_OBJ10Z_ATES", "UI_PROMPT10Z_ATES")
		await _odun_at(kt, stove)
		_savur(kadri.global_position + Vector3(0, 1.25, 0) + kadri.global_basis.z * 0.3, i)      # "Sen bakarsın": eti Kadri atar
		Stage.reach(kadri, stove + Vector3(-0.4, 1.3, 0.3), 0.3)
	else:
		await _yap("malzeme", on, boy, "UI_OBJ10Z_MALZEME", "UI_PROMPT10Z_MALZEME")
		player.hand_gesture("throw")
		_savur(player.camera.global_transform * Vector3(0.1, -0.2, -0.5), i)
	player.frozen = true
	await _wait(0.55)
	_malzeme_kur(i)
	_kazan_renk(0.0, 0.0, i)
	await Stage.walk_player(player, OCAK_TOLGA[i], 0.1, stove + Vector3(0, 1.1, 0), 1.5)
	await _bekle_kadri(geldi)
	if i == 2:
		await _sayarak(stove)


## Malzeme elden kazana uçar
func _savur(from: Vector3, i: int) -> void:
	var stove: Vector3 = STOVES[i]
	var ek: Array = ICERIK[i][clampi(_menu[i] - 1, 0, 1)]["ek"]
	Audio.sfx("savur", -7.5, 1.14)
	for k in 12:
		var q: Array = ek[k % ek.size()]
		var b := Props.ball(self, 0.5, from, Color(q[0]), Vector3(q[1]).max(Vector3.ONE * 0.022), 6)
		var tw := b.create_tween()
		tw.tween_property(b, "global_position", stove + Vector3(randf_range(-0.22, 0.22), 1.02, randf_range(-0.2, 0.2)), 0.42 + k * 0.025).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(b.queue_free)
	get_tree().create_timer(0.45, false).timeout.connect(func(): Audio.sfx("splash", -14.0, 1.4))


func _odun_at(kt: Node3D, stove: Vector3) -> void:
	var k: Node = YerineKoy.gotur(player, kt, self, stove + Vector3(0.05, 0.42, 0.72),
		{"don": Quaternion.from_euler(Vector3(0.1, 0.7, 0.0)), "it": stove + Vector3(0.05, 0.12, 0.3), "it_sn": 0.3})
	await k.bitti
	Audio.sfx_at("kalas", kt, -4.0, 0.93)
	Audio.sfx("fire_crackle", -5.0, 1.1)
	Vfx.sparks(self, stove + Vector3(0, 0.25, 0.35), 0.8)
	_ocak_alevi(1, true)


## Kazanın altındaki alevler görünür ya da sönük
func _ocak_alevi(i: int, on: bool) -> void:
	if _kaz[i].is_empty():
		return
	for c in (_kaz[i]["kok"] as Node3D).get_children():
		if c is MultiMeshInstance3D and c.multimesh.mesh in [Flame.flame_mesh(), Flame.glow_mesh()]:
			c.visible = on


## Üçüncü kazan: "Safranı sayarak koyarız. Bir tane fazla, bir altın gider" / "Karıştırırsın, karıştırırsın, karıştırırsın"
func _sayarak(stove: Vector3) -> void:
	var zerde := _menu[2] == 1
	var hy := "UI_OBJ10Z_SAFRAN" if zerde else "UI_OBJ10Z_HELVA"
	await hud.soz_bitsin()
	if not zerde:
		_kurek_al()
	var aci := 0.0
	for n in 4:
		hud.set_objective(tr(hy) % n)
		hud.set_prompt(tr("UI_PROMPT10Z_SAFRAN" if zerde else "UI_PROMPT10Z_HELVA"))
		var bek := 0.35
		while is_inside_tree():
			await get_tree().process_frame
			if get_tree().paused:
				continue
			bek -= get_process_delta_time()
			if not zerde:
				_karistir(2, aci)
			if bek <= 0.0 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("kick")):
				break
		hud.set_prompt("")
		if zerde:
			player.hand_gesture("pour")
			var from := player.camera.global_transform * Vector3(0.1, -0.2, -0.5)
			var tel := Props.cyl(self, 0.003, 0.05, from, Color("c8281a"), Vector3(70, n * 40.0, 0), 5)
			var tw := tel.create_tween()
			tw.tween_property(tel, "global_position", stove + Vector3(0.05 * n - 0.1, 1.08, 0.05), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(tel.queue_free)
			await _wait(0.5)
		else:
			Audio.sfx("kazan", -0.5, 0.82)
			var hedef := aci + TAU / 2.6
			while aci < hedef and is_inside_tree():
				await get_tree().process_frame
				if get_tree().paused:
					continue
				aci += get_process_delta_time() * 1.6
				_karistir(2, aci)
		_kazan_renk(0.13 * (n + 1), 0.0, 2)
		if n == 1 or n == 3:
			kadri.emote("nod")
	hud.set_objective("")


## Tolga'nın elinde kepçe (Sultan kapıdayken "Kaşık elinde").
func _hold_ladle() -> void:
	if is_instance_valid(_ladle):
		return
	var l := Node3D.new()
	_ladle = l
	# Sap elde (altta), kâse uçta (yukarıda, kazana dönük)
	Props.cyl(l, 0.009, 0.3, Vector3(0, 0.14, 0), Color("6a4a2c"), Vector3.ZERO, 6)
	Props.ball(l, 0.035, Vector3(0, 0.3, 0), Color("b0703a"), Vector3(1, 0.5, 1), 8)
	# Aynı tahta kaşık: sap elde, kâse yukarıda, oyuğu oyuncuya
	EsyaModel.k38_el(l, "tahta_kasik", Transform3D(Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, PI), Vector3(0, 0.02, 0)))
	Props.strip_outlines(l)
	l.set_meta("tutus_sap", [Vector3(0, 0.05, 0), Vector3.UP])      # sağ yumruk sapı sarar (SagTut)
	l.set_meta("tut_kip", "sap")
	player.hold_model(l)
	l.position = Vector3(0.2, -0.36, -0.55)      # sağ altta, küçük (ekranın sağını kaplıyordu)
	l.rotation = Vector3(0.4, 0, -0.3)


## Kadri'nin tadım kaşığı (tahta, uzun saplı)
func _spoon_model() -> Node3D:
	var n := Node3D.new()
	# Sap avuçta, ön kolun uzantısında; kâse parmakların ötesinde (tadarken ağza gelir)
	# Tur 2: aşçının tahta kepçe-kaşığı ~36 cm (eskiden 26 cm; oyuncunun yerinden minikti)
	Props.cyl(n, 0.017, 0.32, Vector3(0, -0.13, 0), Color("a07a4e"), Vector3.ZERO, 6)
	Props.ball(n, 0.06, Vector3(0, -0.32, 0.012), Color("c09a64"), Vector3(1.0, 1.3, 0.5), 8)
	EsyaModel.k38_el(n, "tahta_kasik", Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	Props.strip_outlines(n)
	n.set_meta("on_kol", true)          # alet: gösterilen eşya gibi dik tutulmaz (Rig.hold_item)
	return n


## Pişen yemeğin tabağı. yemek: 0 çorba, 1 ana yemek, 2 tatlı; içi menüdeki seçime göre (hep yahni görünüyordu)
func _plate_model(yemek := 1) -> Node3D:
	var n := Node3D.new()
	n.set_meta("kaba", true)      # dolu tabak cebe girmez (ElEsya)
	var secim: int = _menu[yemek] if yemek < _menu.size() else 1
	if yemek == 0:
		Props.cyl(n, 0.08, 0.06, Vector3.ZERO, Color("e8e2d4"), Vector3.ZERO, 14)
		Props.cyl(n, 0.07, 0.01, Vector3(0, 0.03, 0), Color("d8a04a"), Vector3.ZERO, 12)
		EsyaModel.k38_el(n, "corba_kasesi")
		Props.strip_outlines(n)
		return n
	Props.cyl(n, 0.13, 0.02, Vector3.ZERO, Color("e8e2d4"), Vector3.ZERO, 14)
	Props.cyl(n, 0.08, 0.03, Vector3(0, 0.02, 0), Color("a0582a"), Vector3.ZERO, 12)
	EsyaModel.k38_el(n, "yahni_tabagi")
	Props.strip_outlines(n)
	if yemek == 1 and secim == 1:
		return n
	# Pilav, zerde, helva: aynı sahanın içi başka dolu
	var MU := preload("res://scripts/level/mutfak.gd")
	var b: RefCounted = MU.Boya.new()
	if yemek == 1:
		MU.tane(b, Vector3(0, 0.014, 0), 0.098, 0.05, Color("f4ecd8"), Color("d9c79c"))
		for i in 9:      # pilavın üstünde kuşbaşı et
			var a := i * 2.4
			var u := 0.075 * sqrt((i + 0.5) / 9.0)
			MU.tane(b, Vector3(cos(a) * u, 0.062 - u * u * 5.5, sin(a) * u), 0.014, 0.013, Color("7a4426"), Color("55301c"))
	elif secim == 1:
		MU.tane(b, Vector3(0, 0.018, 0), 0.1, 0.018, Color("eab53c"), Color("d2952a"))
		for i in 7:      # zerdenin üstünde nar taneleri
			var a := i * 2.4
			var u := 0.06 * sqrt((i + 0.5) / 7.0)
			MU.tane(b, Vector3(cos(a) * u, 0.034 - u * u, sin(a) * u), 0.006, 0.007, Color("a8202a"), Color("7a1420"))
	else:
		MU.tane(b, Vector3(0, 0.014, 0), 0.094, 0.056, Color("cfa066"), Color("a87840"))
	b.kur(n, "Dolgu")
	return n


## Tezgâhın çevresi: ocağın yanında ağzı açık pirinç çuvalı (pilav yağmuru oradan), Kadri'deki termos tezgâhta. Yerdeki testi ve
## çömlek Tolga'nın kazanlara geçtiği yoldan direğin dibine alınır (içlerinden yürünüyordu)
func _tezgah_cevresi() -> void:
	var MU := preload("res://scripts/level/mutfak.gd")
	if MU.acik():
		var yer := Vector3(-12.1, -0.03, -9.1)
		MU.esya(self, "esya_barut_torbasi", yer, Vector3(0.5, 0.6, 0.46), 20.0, {"ton": Color(0.92, 0.84, 0.7)})
		var b: RefCounted = MU.Boya.new()
		MU.tane(b, yer + Vector3(0, 0.565, 0), 0.152, 0.07, Color("f6f0e0"), Color("dccfae"))
		b.kur(self, "Pirinc")
		for q: Array in [[Vector3(-11.45, 0, -7.25), Vector3(-10.33, 0, -6.45)], [Vector3(-11.75, 0, -7.55), Vector3(-10.28, 0, -6.95)]]:
			for n in day.get_children():
				if n is Node3D and (n as Node3D).position.distance_to(q[0]) < 0.03:
					(n as Node3D).position = q[1]
		# Lahana sepetinin görünmez katısı geçidi 0,59 m'ye indiriyordu: Tolga (0,6 m) yangında ateşin başında sıkışıyordu
		for n in day.get_children():
			if n is StaticBody3D and (n as Node3D).position.distance_to(Vector3(-15.0, 0.17, -7.05)) < 0.03:
				(n as Node3D).position.x -= 0.16
		var ist := Node3D.new()      # iki kazanın arasında odun: ikinci ocak buradan beslenir
		add_child(ist)
		ist.position = ISTIF
		MUTFAK.odun_istifi(ist, Vector3(0.46, 0.34, 0.5), 3)
	if GameState.given_to("thermos") == "kadri":
		_termos = Handover.item_model("thermos")
		add_child(_termos)
		_termos.position = Vector3(-13.3, 0.9, -6.6)


## Tolga i. kazanın başına geçer, Kadri de solunda yerini alır (Kadri bölüm boyunca tezgâhın ucundan "tadıyordu")
func _ocaga(i: int) -> void:
	var geldi := [false]
	_kadri_yuru(geldi, [GECIT, GECIT + Vector3(0, 0, -1.0), OCAK_KADRI[i]] if i == 0 else [OCAK_KADRI[i]])
	if i == 0:
		await Stage.walk_player(player, GECIT_TOLGA, 0.1, STOVES[i] + Vector3(0, 1.1, 0), 4.0)
	await Stage.walk_player(player, OCAK_TOLGA[i], 0.1, STOVES[i] + Vector3(0, 1.1, 0), 4.0)
	await _bekle_kadri(geldi)


func _kadri_yuru(geldi: Array, yol: Array, hiz := 2.2) -> void:
	_kasik(false)
	for p: Vector3 in yol:
		await Stage.approach(kadri, p, 0.0, hiz)
	geldi[0] = true


func _bekle_kadri(geldi: Array) -> void:
	var t := 0.0
	while not geldi[0] and t < 4.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()


## Kadri'nin eline tadım kaşığı: kazana uzanıp alır, sonra ağzına götürür
func _kasik(on: bool, stove := Vector3.INF) -> void:
	if not on:
		if _kasikta:
			_kasikta = false
			kadri.release_item()
		return
	if not _kasikta:
		_kasikta = true
		kadri.hold_item(_spoon_model(), false, false)
	if stove != Vector3.INF and not Stage.fast():
		await get_tree().create_timer(0.36, false).timeout
		var d := kadri.global_position - stove
		await Stage.reach(kadri, stove + Vector3(d.x, 0, d.z).normalized() * 0.34 + Vector3(0, 1.2, 0), 0.2)


# ---------------------------------------------------------------- menü: tarih dersi

## Bu sabah (Bölüm 9) Kadri'nin menü denemesine verilen cevap burada yaşar: benimsediği tabak yeniden sorulmaz, Kadri onu
## söyler. 0 leblebili menü → helva; 1 mercimek, sütlaç ve "Hünkârbeğendi... bu isim kalsın" → çorba belli, yahninin adı o;
## 2 pizza → kabul edilen yok, uydurma bir oldu ("bugün iki kere uydurdun")
const SABAHKI := [{"SWEET": 2}, {"SOUP": 2}, {}]


func _sabah() -> int:
	return clampi(int(GameState.flags.get("ch9_trial_kadri", -1)), -1, 2)


func _yemek_adi(ders: String, c: int) -> String:
	if ders == "MAIN" and c == 1 and _sabah() == 1:
		return tr("UI_CH9_KADRI_T2").get_slice(" · ", 1)
	return tr("UI_CH10Z_%s_OLD_%d" % [ders, c])


## Menü kuruldukça hedefin altında tabak tabak birikir
func _menu_hedefi() -> void:
	var s := tr("UI_OBJ10Z_MENU")
	if _sabah() == 2:
		s += "\n✗ " + tr("UI_CH9_KADRI_T3")
	for i in _menu.size():
		s += "\n✓ " + _yemek_adi(YEMEK[i], _menu[i])
	hud.set_objective(s)


func _menu_planning() -> void:
	_menu_hedefi()
	if _sabah() == 2:
		_made_up = 1
	# Üç ders: domates, patates, acı biber. Modern öneriler her seferinde tarihe takılır.
	for course: String in YEMEK:
		var belli: int = SABAHKI[_sabah()].get(course, 0) if _sabah() >= 0 else 0
		if belli > 0:
			await _k("D10Z_K_%s_OK_%d" % [course, belli])
			_menu.append(belli)
			_menu_hedefi()
			continue
		await _k("D10Z_K_ASK_" + course)
		var tries := 0
		while true:
			var keys := ["UI_CH10Z_%s_MODERN" % course, "UI_CH10Z_%s_OLD_1" % course, "UI_CH10Z_%s_OLD_2" % course]
			if _yemek_adi(course, 1) != tr(keys[1]):
				keys[1] = "%s (%s)" % [_yemek_adi(course, 1), tr(keys[1])]
			var pick := 0 if tries == 0 else 1
			var c := await hud.choose(keys, 0.0, pick)
			if c <= 0:
				_made_up += 1
				await _t("D10Z_T_%s_MODERN" % course)
				# "Bugün iki kere uydurdun" yalnız gerçekten ikinci uydurmada
				await _k("D10Z_K_MAIN_NO_1" if course == "MAIN" and _made_up < 2 else "D10Z_K_%s_NO" % course)
				tries += 1
				continue
			await _k("D10Z_K_%s_OK_%d" % [course, c])
			_menu.append(c)
			_menu_hedefi()
			break
	GameState.flags["ch10z_menu"] = _menu
	hud.set_objective("")
	if GameState.autotest:
		await _t("D10Z_T_MENU_DONE")      # oynarken kazana yürürken söylenir (_cooking)


# ---------------------------------------------------------------- ocak

func _cooking() -> void:
	var oyna := not GameState.autotest
	if oyna:      # sözü oyuncu kazana yürürken sürer
		hud.soz_akisi([["SPK_TOLGA", "D10Z_T_MENU_DONE"], ["SPK_KADRI", "D10Z_K_STOVE"]], {"konusan": kadri, "menzil": 12.0})
		_ocak_alevi(1, false)
	else:
		await _k("D10Z_K_STOVE")
	var meter := KickMeter.new()
	meter.visible = false      # ilk kazana yürürken boş çubuk ekranda duruyordu
	meter.add_to_group("is_olcer")      # çubuk açıkken E çubuğundur: söz sürerken basış çubuğu durdurmuyor, cümleyi geçiyordu
	hud.add_child(meter)
	var vp := get_viewport().get_visible_rect().size
	meter.position = Vector2((vp.x - meter.size.x) / 2.0, vp.y * 0.24)   # hedef kutusunun altında (üstüne biniyordu)
	var v := GameState.autotest_variant
	for i in 3:
		var stove: Vector3 = STOVES[i]
		# Tolga ocağın başına yürür: tezgâhın ucundan dolaşıp kazanla arasına girer
		if oyna:
			await _kazana(i)
		else:
			await _ocaga(i)
			_malzeme_kur(i)
		Audio.sfx("cizir", -12.0)          # ocak harlanır, kazan karıştırılır
		Audio.sfx("kazan", -2.5, 0.86)
		player.face(stove + Vector3(0, 1.1, 0))
		hud.set_objective(tr("UI_OBJ10Z_COOK") % (i + 1))
		meter.label_text = GameState.tr_pad("UI_CH10Z_HEAT")
		if oyna:
			_kurek_al()
		else:
			_hold_ladle()
		var tasma := 0
		meter.visible = true
		var t := randf() * 0.2
		var val := 0.0
		var auto_at := 0.93 if (v in ["fire", "thermos"] and i < 2) else 0.7
		var steam := Vfx.steam(self, stove + Vector3(0, 1.2, 0))
		var alev := Flame.add(self, stove + Vector3(0, 0.12, 0.12), 0.62, 0.7, 1.2)      # ateş çubuğun dediği kadar yanar
		var since := 0.0      # ilk yarım saniyede tuş sayılmaz: aynı tuş repliği de geçiyor, çubuk 0'da duruyordu
		while true:
			if get_tree().paused:      # duraklatma menüsünde ateş çubuğu durur
				await get_tree().process_frame
				continue
			var prev_val := val
			t += get_process_delta_time()
			since += get_process_delta_time()
			val = pingpong(t * (0.6 + i * 0.2), 1.0)
			# Otomatik test: hedef değerin geçildiği kare yakalanır, değer tam hedefe sabitlenir (düşük FPS'te kare
			# adımı büyükken de döngü takılmaz ve bölge doğru kalır)
			if GameState.autotest and (absf(val - auto_at) < 0.05 or (prev_val - auto_at) * (val - auto_at) <= 0.0):
				val = auto_at
			meter.value = val
			alev.scale = Vector3.ONE * lerpf(0.35, 1.55, val) * (1.0 + 0.1 * mini(tasma, 4))      # beklenirse ateş harlanır
			if oyna:
				_karistir(i, t)
				_kaynat(i, val, t, get_process_delta_time())
				if prev_val < 0.92 and val >= 0.92:
					tasma += 1
					_tas(i, tasma)
			if GameState.autotest and val == auto_at:
				break
			if since > 0.5 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("kick")):
				break
			await get_tree().process_frame
		meter.flash = 1.0
		steam.queue_free()
		get_tree().create_timer(2.5, false).timeout.connect(alev.queue_free)
		await _wait(0.2)
		meter.visible = false
		if oyna:
			_kurek_birak(i)
			await hud.soz_bitsin()
		var bolge := KickMeter.zone(val)
		if bolge != "sweet" and bolge != "weak":
			bolge = "saved" if GameState.given_to("thermos") == "kadri" and not _thermos_saved else "hot"
		_kazan_sonuc(i, bolge)
		match bolge:
			"sweet":
				_good += 1
				if i == 1:
					_main_good = true
				await _kasik(true, stove)      # lokmayla değil kaşıkla tadar
				await _k("D10Z_K_TASTE_OK_%d" % (i + 1))
			"weak":
				await _k("D10Z_K_TASTE_RAW")
			_:
				if GameState.given_to("thermos") == "kadri" and not _thermos_saved:
					# 6a'da kaftanla takas edilen termos Kadri'de: taşan sosu termosun kaynar suyuyla kesip ocaktan
					# alır, tabak yanmaz (çiğ kalır)
					_thermos_saved = true
					GameState.note_use("thermos", "kadri_dish_10z")
					var puff := Vfx.steam(self, stove + Vector3(0, 1.2, 0))
					get_tree().create_timer(1.5, false).timeout.connect(puff.queue_free)
					var ts := Handover.item_model("thermos")      # tezgâhtan kapar, sosa boşaltır, yerine koyar
					var yeri := Transform3D()
					if is_instance_valid(_termos):
						_termos.visible = false
						add_child(ts)
						yeri = _termos.global_transform
						ts.global_transform = yeri
					ElEsya.al(kadri, ts)
					Audio.sfx("doldur", -5.0, 1.14)
					await _k("D10Z_K_THERMOS_SAVE")
					if is_instance_valid(_termos):
						var birak := func() -> void:
							var m := await ElEsya.koy(kadri, yeri, self)
							if is_instance_valid(m):
								m.queue_free()
							if is_instance_valid(_termos):
								_termos.visible = true
						birak.call()
					else:
						kadri.release_item()
				else:
					_burnt += 1
					_yanik.append(i)
					if _burnt >= 2:
						_tutus(stove)
						preload("res://scripts/ui/tutanak.gd").yaz("mutfak", 1.0)
					Audio.sfx("fire_crackle", -3.0, 1.3)
					Vfx.dust(self, stove + Vector3(0, 1.3, 0), 0.5)
					await _k("D10Z_K_TASTE_BURNT" if _burnt == 1 else "D10Z_K_TASTE_BURNT2")
		if _burnt >= 2:
			break
		# Kadri'nin denetimi: her tadımda fikir değiştirir. Tadar: tahta kaşık elinde, ağzına götürür (eskiden
		# eli boş "tadıyordu")
		if not _kasikta:
			await _kasik(true, stove)
		kadri.emote("eat")
		await _k("D10Z_K_CRIT_%d" % (i + 1))
		_kasik(false)
		var keys := ["UI_CH10Z_CRIT_YES", "UI_CH10Z_CRIT_FUSION"]
		if "chickpeas" in GameState.bag and not _leblebi:
			keys.append("UI_CH10Z_CRIT_LEBLEBI")
		var c := await hud.choose(keys, 0.0, keys.size() - 1 if i == 1 else 0)
		match keys[maxi(c, 0)]:
			"UI_CH10Z_CRIT_LEBLEBI":
				_leblebi = true
				_leblebi_at = i
				GameState.flags["leblebi_given"] = true
				GameState.spend("chickpeas", "feast_10z")
				_toss_leblebi(STOVES[i])            # avuçtan kazana: el savrulur, taneler kazana düşer
				if not _kaz[i].is_empty():
					get_tree().create_timer(_d(0.6), false).timeout.connect(_tane_koy.bind(i, [["e2b85a", Vector3(0.034, 0.03, 0.034), 26]], 60))
				await _t("D10Z_T_LEBLEBI")
				await _kasik(true, stove)
				await _k("D10Z_K_LEBLEBI")
				_kasik(false)
			"UI_CH10Z_CRIT_FUSION":
				await _t("D10Z_T_FUSION")
				await _kadri_yolda("D10Z_K_FUSION", oyna and i < 2)
			_:
				await _t("D10Z_T_YES")
				await _kadri_yolda("D10Z_K_YES_%d" % (i + 1), oyna and i < 2)
	meter.queue_free()
	hud.set_objective("")


## Kadri'nin karşılığı oyuncu öbür kazana giderken sürer (donuk dinleniyordu)
func _kadri_yolda(key: String, yolda: bool) -> void:
	if yolda:
		hud.soz_akisi([["SPK_KADRI", key]], {"konusan": kadri, "menzil": 12.0})
	else:
		await _k(key)


# ---------------------------------------------------------------- sonuçlar

## Taşan kazanın alevi tenteye sıçrar: kazanda ateş, arka saçakta tutuşan bez (bölüm sonuna dek yanar). "Ateş çadıra
## gidiyor" derken ortada yangın yoktu
func _tutus(stove: Vector3) -> void:
	var k := Node3D.new()
	k.name = "Yangin"
	add_child(k)
	Vfx.fire(k, stove + Vector3(0, 1.0, 0), 0.62)
	for i in 6:
		var x := clampf(stove.x + (i - 2.5) * 0.42, -16.1, -9.9)
		var f := Flame.add(k, Vector3(x, 2.74 + 0.05 * (i % 2), -10.33), 0.5, [0.55, 0.8, 1.0, 0.95, 0.7, 0.5][i], 1.3)
		f.scale = Vector3.ONE * 0.1
		var tw := f.create_tween()
		tw.tween_property(f, "scale", Vector3.ONE, 1.2 + absf(i - 2.5) * 0.9).set_trans(Tween.TRANS_SINE)
	Vfx.smolder(k, Vector3(stove.x, 3.1, -10.4), 0.55, true, true)
	_bez_yak(stove.x, 0.0, 0.9)


const TENTE := Vector3(-13.0, 0.0, -8.0)
var _bez_mi: MeshInstance3D
var _bez_ham: Array = []
var _yanan_alan := 0.9

## Tentenin bezi x hizasında kararır; delik > 0: yanan yer açılır, gökyüzü görünür (yangından sonra bez tertemiz kalıyordu)
func _bez_yak(x: float, delik: float, kara: float) -> void:
	if _bez_mi == null:
		for n in day.get_children():
			if n is Node3D and n.position.distance_to(TENTE) < 0.1 and n.has_node("TenteBez"):
				_bez_mi = n.get_node("TenteBez")
		if _bez_mi == null or not _bez_mi.mesh is ArrayMesh:
			_bez_mi = null
			return
		_bez_ham = (_bez_mi.mesh as ArrayMesh).surface_get_arrays(0)
	var a := _bez_ham.duplicate()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if c.size() != v.size() or ix.is_empty():
		return
	var nz := FastNoiseLite.new()
	nz.seed = 12
	nz.frequency = 1.1
	var m := Vector2(clampf(x - TENTE.x, -2.6, 2.6), -1.75)
	var uz := PackedFloat32Array()
	uz.resize(v.size())
	for i in v.size():
		uz[i] = Vector2((v[i].x - m.x) * 0.8, v[i].z - m.y).length() + nz.get_noise_2d(v[i].x, v[i].z) * 0.42
		c[i] = c[i].lerp(Color("15100c"), 1.0 - smoothstep(delik + 0.12, maxf(kara, delik + 0.3), uz[i]))
	var y2 := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		if delik <= 0.0 or (uz[ix[i]] + uz[ix[i + 1]] + uz[ix[i + 2]]) / 3.0 > delik:
			y2.append_array([ix[i], ix[i + 1], ix[i + 2]])
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = y2
	var ag := ArrayMesh.new()
	ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_bez_mi.mesh = ag


## Yangın büyürken sıradaki tutuşan yer: arka saçak, arka kiriş, sonra yan kirişler (altında bez ya da ağaç olmayan boşlukta
## alev çıkıyordu)
func _alev_yeri(stove: Vector3, n: int) -> Vector3:
	var yan := 1.0 if stove.x > TENTE.x - 0.1 else -1.0
	match n % 7:
		0: return Vector3(clampf(stove.x + 1.5, -16.0, -10.0), 2.74, -10.33)
		1: return Vector3(clampf(stove.x - 1.5, -16.0, -10.0), 2.74, -10.33)
		2: return Vector3(clampf(stove.x + 0.3, -15.8, -10.2), 3.08, -10.0)
		3: return TENTE + Vector3(3.0 * yan, 3.04, -1.5)
		4: return Vector3(clampf(stove.x + 2.1, -16.0, -10.0), 2.74, -10.33)
		5: return TENTE + Vector3(3.0 * yan, 3.04, -0.7)
		_: return TENTE + Vector3(3.0 * yan, 3.04, 0.1)


## 10Z.2: kazan alev alır, patlamış leblebi yağar. Nihat'ın paradoks göstergesi zıplar.
func _fire() -> void:
	_ahali_kos(STOVES[_yanik.back() if not _yanik.is_empty() else 1])
	# Son yanan kazan patlar (hangisi yanarsa yansın ortadaki, iyi pişen patlıyordu)
	var son: int = _yanik.back() if not _yanik.is_empty() else 1
	var stove: Vector3 = STOVES[son]
	await _kacis(son)
	player.face(stove + Vector3(0, 1.4, 0))
	await _k("D10Z_K_FIRE_1")
	player.face(stove + Vector3(0, 1.4, 0))      # kamera soruyu soran Kadri'deydi: patlama kadraj dışında kalıyordu
	await _wait(0.4)
	if ResourceLoader.exists("res://assets/audio/sfx/explosion_small.ogg"):
		Audio.sfx_at("patlama_kucuk", stove, -9.0)
	else:
		Audio.sfx_at("patlama", stove, 6.5, 1.14)
	Vfx.explosion(self, stove + Vector3(0, 1.2, 0), 0.4)
	if _peas() == "":
		Vfx.popcorn(self, stove + Vector3(0, 1.5, 0))
	else:
		_pirinc_yagmuru(stove + Vector3(0, 1.5, 0))
	player.shake(0.5)
	await _t("D10Z_T_FIRE_2" + _peas())
	kadri.emote("facepalm")
	await _k("D10Z_K_FIRE_3" + _peas())
	player.face(stove + Vector3(0, 1.8, 0))
	for i in _yanik:
		if i != son:
			Vfx.smolder(self, STOVES[i] + Vector3(0, 1.1, 0), 0.35, false, true)
	await _yangin_sondur(stove)
	if await _radio_ok():
		await hud.soz_akisi([["SPK_HIKMET", "D10Z_H_FIRE"], ["SPK_TOLGA", "D10Z_T_FIRE_4" + _peas()]])
	player.frozen = true
	GameState.paradox += 30
	GameState.flags["kitchen_fire"] = true
	_outcome = "10Z.2"


## "SU! SU GETİRİN!": suyu oyuncu getirir. Fıçıdan kova doldurur, tezgâhın önünden ateşe atar; üç kova. Oyalanırsa alev büyür,
## saçak boyunca yürür; iyice gecikirse Kadri kendi kovasıyla koşar
const SU_FICISI := Vector3(-16.1, 0.0, -4.5)
var _kova: Node3D
var _kova_dolu := false
var _kova_yerde: Node3D               # fıçının dibinde duran kova
var _kadri_vuruyor := false
var _su_kalan := 0
var _yangin_t := 0.0

func _yangin_sondur(stove: Vector3) -> void:
	var y := get_node_or_null("Yangin") as Node3D
	if y == null:
		return
	_su_kalan = 3
	if GameState.autotest:
		while _su_kalan > 0:
			_kova_al()
			_su_at(stove, y)
		await _wait(0.5)
		_kova_birak()
		return
	phase = "yangin"
	Props.interactable(self, "su_ficisi", Vector3(1.0, 1.3, 1.0), SU_FICISI + Vector3(0, 0.65, 0))
	Props.interactable(self, "yangin", Vector3(2.6, 2.0, 1.2), Vector3(stove.x, 1.0, -6.6))
	_su_hedef(stove)
	player.frozen = false
	_kadri_vur(stove)
	_yangin_t = 0.0
	var dalga := 9.0
	var yeni_alev := 0
	var kadri_kosar := false
	while _su_kalan > 0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		_yangin_t += get_process_delta_time()
		dalga -= get_process_delta_time()
		if dalga <= 0.0:      # her gecikme görünür: alev kabarır, saçakta yeni bir yer tutuşur
			dalga = 9.0
			Audio.sfx("fire_crackle", -2.0, 1.2)
			for c in y.get_children():      # her alev kendi dibinden büyür (bütün yangın yukarı kayıp bezden kopuyordu)
				if c is Node3D and not c.has_meta("sonuyor"):
					c.create_tween().tween_property(c, "scale", Vector3.ONE * minf((c as Node3D).scale.x * 1.12, 1.45), 0.8)
			if y.get_child_count() < 14:
				var f := Flame.add(y, _alev_yeri(stove, yeni_alev), 0.45, 0.8, 1.0)
				yeni_alev += 1
				f.scale = Vector3.ONE * 0.1
				f.create_tween().tween_property(f, "scale", Vector3.ONE, 1.4)
			_yanan_alan = minf(_yanan_alan + 0.16, 1.7)
			_bez_yak(stove.x, 0.0, _yanan_alan)
		if _yangin_t > 45.0 and not kadri_kosar:
			kadri_kosar = true
			_kadri_su(stove, y)
	phase = "sondu"
	_kadri_vuruyor = false
	hud.set_prompt("")
	hud.set_objective("")
	await _wait(0.5)
	_kova_birak()
	_bez_yak(stove.x, 0.42 + _yanan_alan * 0.22, _yanan_alan + 0.25)
	Vfx.dust(self, Vector3(stove.x, 2.9, -9.8), 0.8)
	await _wait(0.8)


## Kadri kazanın başındaki alevlere bezle vurur (45 saniye boyunca yerinde duruyordu). Suyun payını azaltmaz
func _kadri_vur(stove: Vector3) -> void:
	_kadri_vuruyor = true
	var i := STOVES.find(stove)
	for p: Vector3 in [GECIT, GECIT + Vector3(0, 0, -1.0), OCAK_KADRI[i]]:
		await Stage.approach(kadri, p, 0.0, 3.0)
		if not _kadri_vuruyor:
			return
	kadri.look_target = null
	kadri.face_toward(stove)
	kadri.hold_item(_bez_parca(), false, false)
	while _kadri_vuruyor and is_inside_tree():
		kadri.emote("swing")
		await get_tree().create_timer(0.45, false).timeout
		if not _kadri_vuruyor or not is_inside_tree():
			break
		Audio.sfx_at("bez", kadri, 3.5, 0.90)
		Vfx.sparks(self, stove + Vector3(randf_range(-0.3, 0.2), 1.2, 0.3), 0.6)
		await get_tree().create_timer(0.85, false).timeout
	kadri.release_item()
	kadri.look_target = player


## Alevlere vurulan ıslak bez: elden sarkar
func _bez_parca() -> Node3D:
	var n := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 9:
		for i in 7:
			var u := i / 6.0 - 0.5
			var v := j / 8.0
			st.set_color(Color("d8cdb2").darkened(0.35 * smoothstep(0.55, 1.0, v)))
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(u * lerpf(0.08, 0.42, smoothstep(0.0, 0.5, v)), -0.62 * v, 0.03 * sin(u * 13.0) * v + 0.05 * v * v))
	for j in 8:
		for i in 6:
			var a := j * 7 + i
			for k: int in [a, a + 7, a + 1, a + 1, a + 7, a + 8]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = MUTFAK.bez_mat(false)
	n.add_child(mi)
	return n


## Patlamaya ordugâh döner: meydandan iki kişi koşar gelir, yere düşen közleri ayağıyla söndürür; yakındakiler bakar
func _ahali_kos(stove: Vector3) -> void:
	if GameState.autotest:
		return
	var bak := Marker3D.new()
	add_child(bak)
	bak.position = stove + Vector3(0, 1.8, 0)
	var say := 0
	for n in day.get_children():
		if say < 4 and (n is Soldier or n is Person) and n != kadri and n.visible and n.global_position.distance_to(stove) < 17.0:
			say += 1
			get_tree().create_timer(1.6 + 0.3 * say, false).timeout.connect(func():
				if is_instance_valid(n):
					n.look_target = bak
					n.emote("point" if n is Person else "surprise"))
	for i in 2:
		var k := Person.new({"coat": [Color("6a5030"), Color("4a5a3a")][i], "pants": Color("3a2a1e"), "hat": "turban", "mustache": true, "skin": Color("c98f66"), "n": 5 + i})
		k.set_meta("gderi_tip", "osm_isci")
		k.set_meta("no_talk", true)
		k.position = Vector3(stove.x + 4.5 + i * 1.6, 0, 6.5 + i * 0.8)
		add_child(k)
		_kos_sondur(k, Vector3(stove.x + 2.2 + i * 1.1, 0, -5.0 + i * 0.9), bak, 2.4 + i * 0.5)


func _kos_sondur(k: Person, yer: Vector3, bak: Node3D, bekle: float) -> void:
	await get_tree().create_timer(bekle, false).timeout
	if not is_instance_valid(k):
		return
	await Stage.approach(k, yer, 0.0, 4.0)
	k.look_target = bak
	k.emote("surprise")
	while is_instance_valid(k) and k.is_inside_tree() and phase in ["yangin", "intro"]:
		await get_tree().create_timer(1.7 + randf() * 0.6, false).timeout
		if is_instance_valid(k) and phase == "yangin":
			k.emote(["stamp", "point", "stamp"].pick_random())
			Vfx.dust(self, k.global_position + k.global_basis.z * 0.3, 0.12)


func _su_hedef(stove: Vector3) -> void:
	hud.set_objective(tr("UI_OBJ10Z_SU") % _su_kalan, (Vector3(stove.x, 1.1, -6.2) if _kova_dolu else SU_FICISI + Vector3(0, 1.0, 0)), 0.0)


const KOVA_YER := Vector3(-0.02, -0.4, -0.66)

## Tek kova: fıçının dibinden alınır, elde kalır; her seferinde fıçıya daldırılıp dolar
func _kova_al() -> void:
	if _kova_dolu or _su_kalan <= 0:
		return
	if not is_instance_valid(_kova):
		if is_instance_valid(_kova_yerde):
			_kova_yerde.visible = false
		_kova = Node3D.new()
		MUTFAK.esya(_kova, "esya_kova", Vector3(0, -0.16, 0), Vector3(0.34, 0.36, 0.34))
		var su := Props.cyl(_kova, 0.125, 0.015, Vector3(0, 0.1, 0), Color("4a7aa8"), Vector3.ZERO, 14)
		su.name = "Su"
		player.hold_model(_kova)
		_kova.position = KOVA_YER
		player.hold_both(Vector3(-0.19, -0.36, -0.62), Vector3(0.16, -0.36, -0.62))
	_kova_dolu = true
	var s := _kova.get_node("Su") as Node3D
	s.visible = false
	var tw := _kova.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_kova, "position", KOVA_YER + Vector3(0, -0.14, -0.14), _d(0.18))
	tw.parallel().tween_property(_kova, "rotation:x", -0.7, _d(0.18))
	tw.tween_callback(func(): s.visible = true)
	tw.tween_property(_kova, "position", KOVA_YER, _d(0.25))
	tw.parallel().tween_property(_kova, "rotation:x", 0.0, _d(0.25))
	Audio.sfx("doldur", -7.0, 1.18)
	Vfx.water_drops(self, SU_FICISI + Vector3(0, 1.0, 0), 1.0, 6, 1.0, 0.016)


## İş bitince kova yere konur
func _kova_birak() -> void:
	if _kova != null:
		player.release_both()
	if is_instance_valid(_kova):
		_kova.queue_free()
		var yer := player.global_position - player.global_basis.z * 0.55 + player.global_basis.x * 0.3
		if is_instance_valid(_kova_yerde):
			_kova_yerde.position = Vector3(yer.x, CampDay.height(yer.x, yer.z), yer.z)
			_kova_yerde.visible = true
		Audio.sfx("sandik", -9.0, 1.04)
	_kova = null
	_kova_dolu = false


func _su_at(stove: Vector3, y: Node3D) -> void:
	if not is_instance_valid(_kova) or not _kova_dolu or _su_kalan <= 0:
		return
	_kova_dolu = false
	if GameState.autotest:
		_su_dok(stove, y)
		return
	var s := _kova.get_node("Su") as Node3D
	var tw := _kova.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_kova, "rotation:x", 0.45, 0.12)
	tw.tween_property(_kova, "rotation:x", -1.15, 0.16)
	tw.parallel().tween_property(_kova, "position", KOVA_YER + Vector3(0, 0.12, -0.12), 0.16)
	tw.tween_callback(func(): s.visible = false)
	tw.tween_property(_kova, "rotation:x", 0.0, 0.4)
	tw.parallel().tween_property(_kova, "position", KOVA_YER, 0.4)
	await get_tree().create_timer(0.2, false).timeout
	if is_instance_valid(_kova):
		_su_yayi(_kova.global_position + Vector3(0, 0.1, 0), _su_yeri(stove, _su_kalan - 1))
	await get_tree().create_timer(0.42, false).timeout
	_su_dok(stove, y)


## Kovadan alevlere giden su yayı
func _su_yayi(a: Vector3, b: Vector3) -> void:
	var m := SphereMesh.new()
	m.radius = 0.034
	m.height = 0.085
	m.radial_segments = 8
	m.rings = 4
	m.material = Vfx._mat(Color.WHITE)
	const SURE := 0.5
	const G := 7.0
	var hiz := (b - a) / SURE + Vector3(0, G * SURE * 0.5, 0)
	var p := Vfx._burst(self, a, 90, m, Vfx._grad([Color(0.82, 0.9, 0.96, 0.85), Color(0.66, 0.78, 0.88, 0.75), Color(0.7, 0.8, 0.9, 0.0)]),
		SURE + 0.12, Vector2(hiz.length() * 0.86, hiz.length() * 1.06), 5.0, Vector3(0, -G, 0), Vector2(0.6, 1.5), hiz.normalized())
	p.explosiveness = 0.72
	p.damping_min = 0.0
	p.damping_max = 0.4


func _su_yeri(stove: Vector3, kalan: int) -> Vector3:
	return stove + Vector3(0, 1.2, 0) if kalan != 1 else Vector3(stove.x, 2.7, -10.0)


## Bir kova su: alevin üçte biri söner, buhar kalkar
func _su_dok(stove: Vector3, y: Node3D) -> void:
	_su_kalan -= 1
	var yer := _su_yeri(stove, _su_kalan)
	Vfx.splash(self, yer, 0.9)
	Vfx.steam(self, yer + Vector3(0, 0.3, 0), false, 3.0)
	Audio.sfx("dok", 1.5, 1.04)
	Audio.sfx("sondur", -7.5, 0.90)
	if not is_instance_valid(y):
		return
	var cocuk := y.get_children()
	var n := cocuk.size()
	for i in n:
		if _su_kalan <= 0 or i % 3 == _su_kalan:
			var c := cocuk[i] as Node3D
			if c:
				c.set_meta("sonuyor", true)
				var t := c.create_tween()
				t.tween_property(c, "scale", Vector3.ONE * 0.05, _d(0.7))
				t.tween_callback(c.queue_free)
	if _su_kalan <= 0:
		Vfx.smolder(self, stove + Vector3(0, 1.1, 0), 0.4, false, true)
		Vfx.smolder(self, Vector3(stove.x, 2.9, -10.2), 0.4, false, true)


## Oyuncu oyalandı: Kadri fıçıya koşar, kalan suyu kendisi atar
func _kadri_su(stove: Vector3, y: Node3D) -> void:
	_kadri_vuruyor = false
	await get_tree().create_timer(0.9, false).timeout
	for p: Vector3 in [GECIT + Vector3(0, 0, -1.0), GECIT]:      # tezgâhın içinden değil ucundan çıkar
		await Stage.approach(kadri, p, 0.0, 3.4)
	var kv: Node3D = null
	while _su_kalan > 0 and is_inside_tree():
		await Stage.approach(kadri, SU_FICISI + Vector3(0.9, 0, -0.3), 0.0, 3.4)
		if kv == null:      # kovayı fıçının dibinden alır (elinde beliriyor, dökünce siliniyordu)
			kv = _kadri_kovasi()
			await ElEsya.al(kadri, kv)
		await Stage.approach(kadri, Vector3(stove.x - 0.6, 0, -5.55), 0.0, 3.4)
		kadri.face_toward(stove)
		kadri.emote("point")
		await _wait(0.5)
		if _su_kalan > 0:
			_su_dok(stove, y)
		if _su_kalan > 0:
			_su_hedef(stove)
	if kv != null and is_inside_tree():
		ElEsya.koy(kadri, _kova_yeri(kv, 0.3, 0.4), self)


## Kadri'nin su kovası, ayağının dibinde. Kulpu köktedir: elinden sarkar (eskiden açık avucunun üstünde duruyordu)
func _kadri_kovasi() -> Node3D:
	var kv := Items.tool_model("bucket")
	kv.set_meta("kavra", "bucket")
	add_child(kv)
	kv.global_transform = _kova_yeri(kv, 0.15, 0.5)
	return kv


## Kovanın Kadri'ye göre (x yanında, z önünde) yere basan yeri
func _kova_yeri(kv: Node3D, x: float, z: float) -> Transform3D:
	return Transform3D(kadri.global_basis.orthonormalized(), kadri.global_transform * Vector3(x, 0, z) - Vector3(0, ElEsya.kutu(kv).position.y, 0))


## İkisi de tentenin önüne kaçar: patlama, alevler ve Kadri aynı kadrajda. İlk kazanda tek çıkış Tolga'nın arkasındaki geçit:
## önce o çıkar, Kadri peşinden
func _kacis(son: int) -> void:
	var stove: Vector3 = STOVES[son]
	var geldi := [false]
	var yol := [GECIT + Vector3(0, 0, -1.0), GECIT, Vector3(stove.x - 0.9, 0, -5.55)]
	if son == 0:
		get_tree().create_timer(_d(0.8), false).timeout.connect(_kadri_yuru.bind(geldi, yol, 3.0))
	else:
		_kadri_yuru(geldi, yol, 3.0)
	var on := Vector3(stove.x + 0.6, 0, -3.6)
	if son == 0:
		await Stage.walk_player(player, GECIT_TOLGA, 0.1, on + Vector3(0, 1.5, 0), 2.0)
	await Stage.walk_player(player, on, 0.1, stove + Vector3(0, 1.4, 0), 5.0)
	await _bekle_kadri(geldi)


## Leblebisiz yolda havaya pirinç savrulur: ince uzun beyaz taneler (leblebi resmi ve iri bej toplar değil)
func _pirinc_yagmuru(pos: Vector3) -> void:
	var m := SphereMesh.new()
	m.radius = 0.016
	m.height = 0.062
	m.radial_segments = 6
	m.rings = 3
	m.material = Vfx._mat(Color.WHITE)
	Vfx._burst(self, pos, 220, m, Vfx._grad([Color("fbf7ea"), Color("f0e8d2"), Color("e2d6b8")]),
		3.0, Vector2(3.0, 9.0), 62.0, Vector3(0, -9.8, 0), Vector2(0.8, 1.3))


## Ziyafet yeri: halının üstünde ayaklı sofra ve üstünde sini, çevresinde minderler; davetliler bağdaş kurmuş bekler, baş
## minder Sultan'ın. İki yanda ayaklı fenerler, ibrikle leğen, ekmek sepeti (akşam yalnız mutfak vardı, sofra yoktu)
const SOFRA := Vector3(-5.6, 0.0, -6.9)
func _ziyafet_yeri() -> void:
	var MU := preload("res://scripts/level/mutfak.gd")
	if not MU.acik() or not GModel.var_mi("otag_ici_sofra"):
		return
	var k := Node3D.new()
	k.name = "Ziyafet"
	k.position = Vector3(SOFRA.x, CampDay.height(SOFRA.x, SOFRA.z), SOFRA.z)
	k.rotation.y = 0.3
	add_child(k)
	_sofra = k
	MU.hali(k, Vector3(0, 0.018, 0), 0.0, Vector2(4.6, 3.6), {"doygunluk": 0.5, "ton": Color(0.82, 0.76, 0.7)})      # fener ışığında şeker kırmızısı parlıyordu
	# Sofra için meydandaki çatılmış mızraklar kaldırıldı (halıya giriyordu)
	for c in day.find_children("*Catma*", "Node3D", false, false):
		c.queue_free()
	var hs := {"uyum": "boy", "boy": 0.36}
	GModel.koy(k, "otag_ici_sofra", Vector3(0, 0.03, 0), 0.0, hs)
	var y := GModel.yuzey_y("otag_ici_sofra", hs, 0.0, 0.0, 3.0)
	y = 0.36 if y == -INF else y + 0.035
	# Ayaklığın üstünde ondan geniş dövme bakır sini (0,57 m yarıçap): kâseler dar tablanın kenarından taşıp havada duruyordu
	preload("res://scripts/level/sini.gd").kur(k, Vector3(0, y, 0), 0.57)
	y += 0.012
	_sofra_y = y
	MU.kati(k, Vector3(0.95, 0.4, 0.95), Vector3(0, 0.2, 0))      # oyuncu sofranın üstünden yürümesin
	var b: RefCounted = MU.Boya.new()
	# Sofranın üstü: ortada iki sahan, her oturanın önünde bir kâse ve kaşık, pide destesi, somun, yemiş
	for i in 2:
		var s := _plate_model(1)
		s.position = Vector3(-0.13 + i * 0.27, y + 0.012, -0.03 + i * 0.05)
		s.rotation.y = i * 1.9
		k.add_child(s)
	for i in 4:
		var a: float = [2.7, 0.35, 1.5, -PI * 0.5][i]
		if i < 3:      # davetlilerin kaşığı elinde; Sultan'ın önü son tabağa ayrılmış
			MU.esya(k, "esya/el/esya_corba_kasesi", Vector3(cos(a) * 0.41, y, sin(a) * 0.41), Vector3(0.15, 0.065, 0.15), i * 71.0)
			continue
		MU.esya(k, "esya/el/esya_tahta_kasik", Vector3(cos(a + 0.3) * 0.385, y, sin(a + 0.3) * 0.385), Vector3(0.2, 0.024, 0.044), -rad_to_deg(a) + 8.0, {"ana": ""})
	for i in 4:
		MU.pide(b, Vector3(-0.2 + [0.0, 0.014, -0.012, 0.02][i], y + i * 0.0235, 0.31 + [0.0, -0.012, 0.01, 0.006][i]), i * 1.7, [0.76, 0.69, 0.73, 0.64][i])      # elle açılmış: boyları ayrı
	MU.somun(b, Vector3(-0.33, y, -0.2), 0.7, 0.8)
	# Yemiş: saplı elmalar, taçlı bütün nar ve ikiye ayrılmış nar (düz kırmızı-sarı toplar domates sanılıyordu)
	for i in 3:
		MU.elma(b, Vector3(0.14 + i * 0.088, y, -0.285 - 0.03 * float(i == 1)), 0.4 + i * 1.7, 0.92, 0)
	MU.elma(b, Vector3(0.27, y + 0.055, -0.275), 2.3, 0.88, 0)
	MU.elma(b, Vector3(0.38, y, -0.2), 0.9, 1.05, 2)
	MU.nar_yarim(b, Vector3(0.285, y + 0.004, -0.17), 0.7, 1.1, Vector3(0.3, 0, -0.12))
	MU.nar_yarim(b, Vector3(0.17, y + 0.004, -0.18), 2.4, 1.1, Vector3(0.24, 0, 0.2))
	# Minderler ve davetliler (paşa, molla, yeniçeri ağası): baş minder (−z, büyük) boş
	GModel.koy(k, "edirne_minder", Vector3(0, 0.02, -1.22), 0.0, {"ayak": Vector2(1.25, 0.95), "kat": "kumas", "gomme": 0.0, "doygunluk": 0.6, "ton": Color(0.72, 0.62, 0.58)})
	var konuk := [[2.7, "osm_vezir", "vizier", Color("3a6b3a")], [0.35, "osm_ulema", "turban", Color("3a4a5a")], [1.5, "osm_vezir", "vizier", Color("6a4a2c")]]
	for i in konuk.size():
		var q: Array = konuk[i]
		var a: float = q[0]
		var yer := Vector3(cos(a) * 1.22, 0.0, sin(a) * 1.05)
		var kisi := Person.new({"coat": q[3], "robe": q[3], "pants": Color("2a2a30"), "hat": q[2], "beard": true, "mustache": true, "hair": Color("4a4038"), "skin": Color("d9a07a"), "n": i + 3})
		kisi.set_meta("gderi_tip", q[1])
		kisi.set_meta("gderi_model", ["vezir", "osm_ulema", "osm_sarikli_sivil"][i])      # iki paşa aynı kürkün içinde ikiz gibiydi
		kisi.scale = Vector3.ONE * [1.02, 0.97, 0.99][i]
		kisi.set_meta("no_talk", true)
		kisi.set_meta("no_chat", true)
		kisi.position = yer + Vector3(0, 0.03, 0)
		kisi.rotation.y = atan2(-yer.x, -yer.z) + [0.5, -0.3, 0.0][i]
		k.add_child(kisi)
		kisi.set_activity("sit_ground")
		_konuk.append(kisi)
	# Sultan baş minderde: tadacağı tabakla sofrasından kalkıp gelir (minder boştu, Sultan yoktan beliriyordu)
	var mo := {"ayak": Vector2(1.25, 0.95), "kat": "kumas", "gomme": 0.0}
	var my := GModel.yuzey_y("edirne_minder", mo, 0.0, 0.0, 3.0)
	fatih.position = k.position + Vector3(0, 0.02 + (0.12 if my == -INF else maxf(0.0, my - 0.05)), -1.2).rotated(Vector3.UP, k.rotation.y)
	fatih.rotation.y = k.rotation.y
	fatih.visible = true
	fatih.set_activity("sit_ground")
	_sultan_yer = fatih.position
	# Sofranın çevresi: ibrik ve leğen, ekmek sepeti, testi
	GModel.koy(k, "otag_ici_ibrik_legen", Vector3(1.75, 0.02, -0.95), 30.0, {"uyum": "boy", "boy": 0.34, "kat": "metal"})
	MU.esya(k, "esya_sepet", Vector3(-1.7, 0.02, -0.85), Vector3(0.5, 0.24, 0.5), 20.0)
	for i in 5:
		MU.somun(b, Vector3(-1.7 + cos(i * 1.26) * 0.11, 0.15, -0.85 + sin(i * 1.26) * 0.11), i * 1.3, 0.62)
	MU.esya(k, "esya/el/esya_testi", Vector3(-1.95, 0.02, -0.35), Vector3(0.22, 0.38, 0.22), 70.0)
	b.kur(k, "ZiyafetSofrasi")
	# Ayaklı fenerler: sofraya sıcak ışık (gölgesiz)
	for sx: float in [-1.0, 1.0]:
		var f := Vector3(sx * 1.95, 0.0, -1.45)
		MU.direkler(k, [[f, f + Vector3(0, 1.75, 0), 0.035], [f + Vector3(0, 1.7, 0), f + Vector3(-sx * 0.34, 1.7, 0), 0.02]], Color("6a4a30"), 5)
		GModel.koy(k, "otag_ici_fener", f + Vector3(-sx * 0.3, 1.24, 0), 0.0, {"uyum": "boy", "boy": 0.44, "kat": "metal", "gomme": 0.0})
		Flame.glow(k, f + Vector3(-sx * 0.3, 1.45, 0), 0.9, 0.5, Color("ffe0a0"), Color("ff9a3a"))
	var l := OmniLight3D.new()
	l.position = Vector3(0, 1.7, -0.7)
	l.light_color = Color("ffd3a0")      # her şey turuncu-pembeye boyanıyordu (kör oylama 3)
	l.light_energy = 1.35
	l.omni_range = 5.5
	l.shadow_enabled = false
	k.add_child(l)


## Davetliler kaşıkla yer; Tolga gelince durup ona bakar ("Sessiz. Yiyorlar" derken kimse yemiyordu)
func _yesinler() -> void:
	if GameState.autotest:
		return
	await get_tree().create_timer(0.3, false).timeout
	for k in _konuk:
		var sp := _spoon_model()
		sp.scale = Vector3.ONE * 0.72
		k.hold_item(sp, false, false)
	var n := 0
	while is_inside_tree() and phase != "done":
		await get_tree().create_timer(0.95 + 0.4 * (n % 2), false).timeout
		n += 1
		if _bakiyorlar or _konuk.is_empty():
			continue
		var k := _konuk[n % _konuk.size()]
		k.emote("eat")
		if n % 3 == 0:
			Audio.sfx_at("tea_stir", k, -20.0, 0.7)


func _sofra_baksin(sure: float) -> void:
	_bakiyorlar = true
	for k: Person in _konuk + [fatih]:
		k.look_target = player
	await get_tree().create_timer(_d(sure), false).timeout
	_bakiyorlar = false
	for k: Person in _konuk:
		if is_instance_valid(k):
			k.look_target = null


## Oyuncunun bıraktığı tabağı Sultan önünden alır, onunla kalkar (elinde ikinci bir tabak beliriyordu)
func _sultan_kalkar() -> void:
	fatih.look_target = null
	if is_instance_valid(_tabak) and _tabak.get_parent() == _sofra:
		if not GameState.autotest:
			await Stage.reach(fatih, _tabak.global_position, 0.15)
		fatih.hold_item(_tabak, false, false)
	fatih.set_activity("")
	fatih.position.y = CampDay.height(fatih.position.x, fatih.position.z)


## Unvanın kâğıdı: Sultan tabağı Kadri'ye verir, koynundan mühürlü kâğıdı çıkarıp Tolga'ya uzatır (unvan yoktan geliyordu)
func _unvan_kagidi() -> void:
	if GameState.autotest or _sofra == null:
		return
	if is_instance_valid(_ladle):
		player.tuck_hand(true)
		await _wait(0.3)
		if is_instance_valid(_ladle):
			_ladle.queue_free()
		_ladle = null
		player.tuck_hand(false)
	kadri.look_target = null
	await Stage.approach(kadri, fatih.global_position, 1.0, 1.7)
	await kadri.receive_from(fatih, null, false, false)
	kadri.look_target = player
	await Stage.approach(fatih, player.global_position, 1.35, 1.4)
	fatih.look_target = player
	player.face(fatih.global_position + Vector3(0, 1.45, 0))
	Audio.sfx("cloth", -14.0, 1.2)
	await Handover.take_from(self, player, fatih, Handover.letter_model(), "letter", 1.8)


## Sultan kendi minderine döner ve oturur (sininin kenarında ayakta kalıyordu)
func _sultan_sofraya() -> void:
	fatih.look_target = null
	await _sultan_yuru(Vector3(_sultan_yer.x, 0, _sultan_yer.z), [false])
	fatih.position = _sultan_yer
	fatih.rotation.y = _sofra.rotation.y
	fatih.set_activity("sit_ground")


## 10Z.1: akşam, ziyafet. Fatih mutfağa gelir.
func _feast() -> void:
	await hud.fade_to(1.0, 0.8)
	_kasik(false)
	kadri.global_position = KADRI_AT
	kadri.look_target = player
	day.make_night()
	Audio.ambience("night_camp")      # akşam gündüz ordugâhının kalabalık sesi sürüyordu
	_ziyafet_yeri()
	await hud.card([[tr("UI_CH10Z_EVENING"), 30, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	player.global_position = TOLGA_AT + Vector3(0.6, 0.1, 0.4)
	player.face(TABAK_YERI + Vector3(0, 0.02, 0))      # nişan tabakta: "Al" yazısı tabağın altında kalır, üstünü örtmez
	if is_instance_valid(_ladle):
		_ladle.queue_free()      # tabak iki elle taşınır: kepçe elden bırakılır, dönünce yine alınır
		_ladle = null
	_tabak_hazirla()
	_yesinler()
	await hud.fade_to(0.0, 0.8)
	await _son_tabak()
	_hold_ladle()
	player.set_meta("bakis_tut", true)      # Kadri sağda, sofra solda: ikisi aynı bakışta
	await _k("D10Z_K_WAIT")
	# Sultan sofradan aynı tabakla kalkar, mutfağa kendi adımıyla gelir
	if _sofra:
		_sultan_kalkar()
	else:
		fatih.position = DOOR + Vector3(4.0, 0, 1.5)
		fatih.visible = true
		fatih.position.y = CampDay.height(fatih.position.x, fatih.position.z)
		fatih.hold_item(_plate_model(_leblebi_at if _leblebi else 1), false, false)
	await _t("D10Z_T_WAIT")
	while _sofra and fatih.activity != "" and is_inside_tree():      # tabağı almadan yürümeye başlamasın
		await get_tree().process_frame
	await _sultan_gelir(ZIYAFET_SULTAN)
	fatih.look_target = player
	# Kadri dimdik: Sultan'a döner, topuklarını vurur; bakışı yamakta kalıyordu
	kadri.look_target = fatih
	kadri.face_toward(fatih.global_position)
	kadri.emote("nod")
	player.face(_ucu_bir())
	_hold_ladle()                 # "Kaşık elinde"
	await _t("D10Z_T_ENTER")
	await _f("D10Z_F_01")
	# Tabağı gerçekten tadar
	await _wait(0.4)
	fatih.emote("eat")
	await _wait(1.2)
	await _f(_taste_key())
	await _f("D10Z_F_WHO")
	# "BEN": ikisi aynı anda, aynı karede. Kadri elini göğsüne koyar, Tolga kaşığı kaldırır
	if not GameState.autotest:
		player.face(_ucu_bir())
		Stage.reach(kadri, kadri.to_global(Vector3(0.02, 1.28, 0.2)), 0.9)
		if is_instance_valid(_ladle):
			var lt := _ladle.create_tween().set_trans(Tween.TRANS_SINE)
			lt.tween_property(_ladle, "position:y", _ladle.position.y + 0.13, 0.25)
			lt.tween_interval(1.0)
			lt.tween_property(_ladle, "position:y", _ladle.position.y, 0.4)
	await hud.say("SPK_KADRI", "D10Z_BOTH")
	await _f("D10Z_F_STAY")
	await _t("D10Z_T_TITLE")
	await _unvan_kagidi()
	# Sultan sofrasına döner, oyuncu serbest kalır (38 sn donuk kapanış)
	if _sofra and not GameState.autotest:
		_sultan_sofraya()
		player.remove_meta("bakis_tut")
		player.frozen = false
	await _k("D10Z_K_TITLE" if _leblebi else "D10Z_K_TITLE_PLAIN")      # "Gelecek" unvanı yalnız leblebi tadı varsa
	if GameState.telsiz_bag > 0:
		if _leblebi:
			if not GameState.autotest:
				player.show_prop("letter", 5.0)      # kâğıttan okur
			await _t("D10Z_T_TITLE_2")      # "Gelecek... Müş... (Telsiz cızırdar)"
		else:
			# Unvanda "Gelecek" yok: Tolga onu tekrarlamaz, telsiz kendisi açılır
			Audio.sfx("radio_beep", -12.0, 1.2)
			player.radio_listen(5.0)
			Audio.sfx("radio_static", -16.0)
			await _wait(0.7)
	if await _radio_ok():
		await hud.say("SPK_HIKMET", "D10Z_H_RADIO")
		await _t("D10Z_T_RADIO")
	player.frozen = true
	GameState.flags["world10"] = "W7"
	GameState.flags["merak"] = int(GameState.flags.get("merak", 0)) + 1
	GameState.paradox += 10
	_outcome = "10Z.1"


## Sultan ile Kadri'nin ortası: üçü aynı karede
func _ucu_bir() -> Vector3:
	return (fatih.global_position + kadri.global_position) * 0.5 + Vector3(0, 1.45, 0)


## Sultan sofradan mutfağa yürür: kapı yok, açık tente (kapı sesi çalıyordu); toprakta adım, kaftan hışırtısı
func _sultan_gelir(yer: Vector3) -> void:
	Audio.sfx("bez", -5.5, 0.93)
	var vardi := [false]
	_sultan_yuru(yer, vardi)
	var t := 0.0
	var ses := 0.0
	while not vardi[0] and t < 9.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		ses -= dt
		if ses <= 0.0:
			ses = 0.55
			Audio.sfx_at("footstep_grass_%d" % randi_range(1, 4), fatih, -8.0, 0.9)


func _sultan_yuru(yer: Vector3, vardi: Array) -> void:
	await Stage.approach(fatih, yer, 0.0, 1.6, Vector3.ZERO, CampDay.height)
	vardi[0] = true


# ---------------------------------------------------------------- son tabak: oyuncu kendi eliyle sofraya götürür

func _tabak_hazirla() -> void:
	if _sofra == null:
		return
	var i := 2
	if _leblebi and _durum[_leblebi_at] == "sweet":      # çıtırtılı tabak: Sultan'ın konuştuğu tabak elindeki olsun
		i = _leblebi_at
	while i > 0 and i in _yanik:      # yanan tabak Sultan'a gitmez
		i -= 1
	_tabak = _plate_model(i)
	_tabak.set_meta("yemek", i)
	add_child(_tabak)
	_tabak.position = TABAK_YERI + Vector3(0, 0.036 if i == 0 else 0.012, 0)


## Akşam açılınca oyuncu serbest: tezgâhtaki son tabağı alır, sofraya bırakır, Kadri'nin yanına döner. Bölümün sonu bir dakika
## yalnız izleniyordu, kurulan sofraya da hiç gidilemiyordu
func _son_tabak() -> void:
	if _tabak == null:
		return
	phase = "tabak"
	if GameState.autotest:
		_tabak_al()
		_tabak_koy()
		await _wait(0.5)
	else:
		for id in ["mg:cauldron", "mg:archery", "mg:haggle_urban"]:      # Sultan sofradayken oyuna dalınmaz
			day.nokta_ac(id, false)
		Props.interactable(self, "son_tabak", Vector3(0.6, 0.5, 0.5), TABAK_YERI + Vector3(0, 0.12, 0))
		hud.set_objective(tr("UI_OBJ10Z_TABAK"), _tabak, 0.3)
		player.frozen = false
		# Kadri de yerine varmış olsun: yoldayken söz başlayınca bakış ona dönüyor, sofradan kalkan Sultan görünmüyordu
		while phase != "don" or not _kadri_yerde[0] or minf(_uzak(ZIYAFET_TOLGA) - 0.6, _uzak(ZIYAFET_KADRI) - 1.2) > 1.2:
			await get_tree().process_frame      # uzaklaşan ışınlanmaz: hedef işareti sofrayı gösterir, kendisi döner
		player.frozen = true
	phase = "sofra"
	hud.set_prompt("")
	hud.set_objective("")
	kadri.look_target = null
	kadri.face_toward((SOFRA + ZIYAFET_TOLGA) * 0.5)      # yarı sofraya, yarı Tolga'ya
	await Stage.walk_player(player, ZIYAFET_TOLGA, 0.1, ZIYAFET_TOLGA + Vector3(3.0, 1.4, -0.35), 3.0)


func _uzak(p: Vector3) -> float:
	return Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()


func _nokta_sil(id: String) -> void:
	var n := get_node_or_null("Interact_" + id)
	if n:
		n.queue_free()


func _tabak_al() -> void:
	phase = "tasi"
	_nokta_sil("son_tabak")
	hud.set_prompt("")
	_tabak.get_parent().remove_child(_tabak)
	player.camera.add_child(_tabak)
	_kadri_yerde = [false]
	_kadri_yuru(_kadri_yerde, [Vector3(-14.9, 0, -5.4), ZIYAFET_KADRI], 1.8)      # Kadri de sofrayı gören yere gelir
	_tabak.position = Vector3(0.0, -0.24, -0.55)
	player.iki_kolla(_tabak)      # tabak iki avucun üstünde
	Audio.sfx("cloth", -16.0, 1.2)
	Props.interactable(self, "sofra", Vector3(1.5, 0.9, 1.5), _sofra.position + Vector3(0, 0.45, 0))
	hud.set_objective(tr("UI_OBJ10Z_SOFRA"), _sofra, 0.9)


func _tabak_koy() -> void:
	phase = "don"
	_nokta_sil("sofra")
	hud.set_prompt("")
	var yer := Vector3(0.0, _sofra_y + (0.036 if int(_tabak.get_meta("yemek")) == 0 else 0.012), -0.38)      # Sultan'ın önüne
	var k: Node = YerineKoy.gotur(player, _tabak, _sofra, _sofra.to_global(yer), {"don": _sofra.global_basis.get_rotation_quaternion() * Quaternion(Vector3.UP, 0.6), "olcek": 0.85})
	k.koydu.connect(Audio.sfx.bind("kap", -11.0, 0.90))
	_sofra_baksin(3.0)
	hud.set_objective(tr("UI_OBJ10Z_DON"), kadri, 2.0)


func _on_focus(id: String) -> void:
	if _is_id != "":
		if id == _is_id:
			hud.set_prompt(_is_istem)
		elif not (id.begins_with("npc:") or id.begins_with("ev:")):
			hud.set_prompt("")
	elif id == "son_tabak" and phase == "tabak":
		var i := int(_tabak.get_meta("yemek"))
		hud.set_prompt(tr("UI_PROMPT_TAKE") % _yemek_adi(YEMEK[i], _menu[i] if i < _menu.size() else 1))
	elif id == "sofra" and phase == "tasi":
		hud.set_prompt(tr("UI_PROMPT26_GIVE"))
	elif phase == "yangin":
		hud.set_prompt(tr("UI_PROMPT29_FILL") if id == "su_ficisi" and not _kova_dolu else tr("UI_PROMPT29_POUR") if id == "yangin" and _kova_dolu else "")
	elif phase in ["tabak", "tasi", "don"] and not (id.begins_with("npc:") or id.begins_with("ev:")):
		hud.set_prompt("")


func _on_interact(id: String) -> void:
	if _is_id != "" and id == _is_id:
		_is_id = ""
	elif id == "son_tabak" and phase == "tabak":
		_tabak_al()
	elif id == "sofra" and phase == "tasi":
		_tabak_koy()
	elif phase == "yangin":
		var stove: Vector3 = STOVES[_yanik.back() if not _yanik.is_empty() else 1]
		if id == "su_ficisi" and not _kova_dolu:
			_kova_al()
			_su_hedef(stove)
		elif id == "yangin" and _kova_dolu:
			_su_at(stove, get_node_or_null("Yangin") as Node3D)
			hud.set_prompt("")
			get_tree().create_timer(0.7, false).timeout.connect(func():
				if phase == "yangin":
					_su_hedef(stove))


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	GameState.set_outcome(10, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=10z -> 11 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter11.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter11.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW10Z_TITLE")
	c.nodes = [
		{"id": "menu", "key": "FLOW10Z_MENU", "pos": Vector2(0.2, 0.16)},
		{"id": "stove", "key": "FLOW10Z_STOVE", "pos": Vector2(0.5, 0.16)},
		{"id": "leb", "key": "FLOW10Z_LEBLEBI", "pos": Vector2(0.8, 0.16)},
		{"id": "10Z.1", "key": "FLOW_10Z_1", "pos": Vector2(0.3, 0.46), "outcome": true},
		{"id": "10Z.2", "key": "FLOW_10Z_2", "pos": Vector2(0.7, 0.46), "outcome": true},
	]
	c.edges = [["menu", "stove"], ["stove", "leb"], ["stove", "10Z.1"], ["stove", "10Z.2"], ["leb", "10Z.1"]]
	for id in ["menu", "stove", _outcome]:
		c.taken[id] = true
	if _leblebi:
		c.taken["leb"] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH10Z_STATS") % [_good, _burnt, GameState.paradox],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW10Z_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ yardımcılar

func _k(key: String) -> void:
	# Kadri kadrajda değilse ona dönülür (arkadan bağırıyordu: "Yamak, o kazan...")
	if player.frozen and not player.camera.is_position_in_frustum(kadri.global_position + Vector3(0, 1.5, 0)):
		player.face(kadri.global_position + Vector3(0, 1.5, 0))
	kadri.talking = true
	await hud.say("SPK_KADRI", key)
	kadri.talking = false


func _f(key: String) -> void:
	fatih.talking = true
	await hud.say("SPK_FATIH", key)
	fatih.talking = false


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "10Z.1", "fire": "10Z.2", "noleb": "10Z.1", "next": "10Z.1", "thermos": "10Z.1"}[v]
	var ok: bool = _outcome == expected and GameState.chapter_outcomes.get(10, "") == _outcome
	if v == "":
		ok = ok and _leblebi and _menu.size() == 3
	if v == "noleb":
		ok = ok and not _leblebi
	# Kadri'deki termos: iki tabak taşar, biri kurtulur; mutfak yanmaz
	if v == "thermos":
		ok = ok and _thermos_saved and _burnt == 1
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=10z variant=%s outcome=%s good=%d burnt=%d leblebi=%s" % [
		"PASS" if ok else "FAIL", v, _outcome, _good, _burnt, str(_leblebi)])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(file_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file_name))
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await get_tree().create_timer(0.8, false).timeout
	player.global_position = TOLGA_AT + Vector3(0, 0.1, 0)
	player.face(kadri.global_position + Vector3(0, 1.4, 0))
	kadri.talking = true
	hud.bark("SPK_KADRI", "D10Z_K_MAIN_NO", 30.0)
	hud.choose(["UI_CH10Z_MAIN_MODERN", "UI_CH10Z_MAIN_OLD_1", "UI_CH10Z_MAIN_OLD_2"], 0.0, 0)
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c10z_01_menu.png")
	hud.choose_cancel()
	player.face(STOVES[1] + Vector3(0, 1.3, 0))
	Vfx.explosion(self, STOVES[1] + Vector3(0, 1.2, 0), 0.4)
	Vfx.popcorn(self, STOVES[1] + Vector3(0, 1.5, 0))
	hud.bark("SPK_KADRI", "D10Z_K_FIRE_3", 30.0)
	await get_tree().create_timer(0.35, false).timeout
	get_tree().paused = true
	await _shot("c10z_02_yangin.png")
	get_tree().quit()


## Hikmet telsizi: 8.4'te Hikmet zaten 1453'te Tolga'yla, telsizden konuşmaz. Bağ sıfırsa yalnız "telsiz sessiz".
func _radio_ok() -> bool:
	# 8.4'te Hikmet 1453'te, Urban'ın atölyesinde: telsizden konuşur (_H1453 replikleri; Bölüm 9 "çok yakından")
	if GameState.telsiz_bag <= 0:
		if str(GameState.chapter_outcomes.get(8, "")) == "8.4":
			return false        # Hikmet ordugâhta, Tolga'nın yanında: "ses yok" denmez, telsiz sahnesi atlanır
		await _t("D9_T_RADIO_DEAD")
		return false
	return true


## Fatih'in tadım repliği: leblebinin girdiği tabağa ve ana yemek seçimine göre (menü: 1 yahni, 2 pilav).
func _taste_key() -> String:
	if _leblebi and _durum[_leblebi_at] == "sweet":      # yanık ya da çiğ yemeğin çıtırtısı övülmez
		if _leblebi_at == 0:
			return "D10Z_F_TASTE_LEB"
		if _leblebi_at == 1:
			return "D10Z_F_TASTE_LEB_MAIN"
		return "D10Z_F_TASTE_LEB_SWEET"
	if _main_good and _good >= 3:      # yanan ya da çiğ tabak varken "kendini aşmış" denmez
		if _menu.size() > 1 and _menu[1] == 2:
			return "D10Z_F_TASTE_PILAF"
		return "D10Z_F_TASTE_GOOD"
	if _good >= 1:
		return "D10Z_F_TASTE_OK"
	return "D10Z_F_TASTE_RAW"


## Kadri'nin mutfağında leblebi yalnız Bölüm 6'da ona verildiyse ya da Tolga kazana attıysa var: yoksa pilav yağar.
func _peas() -> String:
	return "" if _leblebi or GameState.flags.get("leblebi_given", false) else "_PLAIN"

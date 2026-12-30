extends Node3D
## Bölüm 25 — Son Akşam (Tolga · 27–28 Mayıs 1453). docs/SIEGE.md §3.
##
## İlk yarı (Osmanlı ordugâhı, 27 Mayıs gecesi): ordugâh kandillerle aydınlanmıştır. Tolga aşçı yamağıdır; otağa
## şerbet götürür, sonra otağın arka duvarının dibinde meclisi dinler: Çandarlı Halil barıştan (Batı'dan yardım
## gelir korkusu), Zağanos Paşa hücumdan yana; Sultan kararını verir: yarın oruç ve dinlenme, ertesi gün hücum.
## Nöbetçiler otağın çevresinde döner: görülen yamak mutfağa geri gönderilir. İki kez görülürse meclisin sonu kaçar.
## Tespit karesi: kandillerle ordugâh.
## İkinci yarı (Ayasofya, 28 Mayıs akşamı): Rum ve Latin aynı mekânda son ayin. İmparator helallik ister.
## Tolga bir mum yakabilir. Fotoğraf yok. Bölüm 24'te selde saçaktan çekilen çocuk (siege_kid) annesiyle mumluğun yanındadır.
##   25.1 Meclis sonuna kadar dinlendi · 25.2 Meclisin sonu kaçtı (nöbetçiler)
##   --autotest[=caught|pass|osm|osm_caught|osm_tez|kid]   (varsayılan: 25.1)

const OTAG := CampDay.OTAG_POS
const LISTEN_R := 7.7
const GUARD_R := 10.6        # kapı nöbetçisinin (9,9 m) ve saçak direğinin dışından döner (9,6'da içinden geçiyordu)
const COUNCIL := ["D25_H_1", "D25_Z_1", "D25_H_2", "D25_Z_2", "D25_F_1", "D25_F_2"]
const COUNCIL_SPK := ["SPK_HALIL", "SPK_ZAGANOS", "SPK_HALIL", "SPK_ZAGANOS", "SPK_FATIH", "SPK_FATIH"]
const LISTEN_TIME := 26.0     # en az; gerçek süre meclis kliplerinin toplamı (_council_t)
const AYA := Vector3(-14.0, 0.0, -82.0)

var day: CampDay
var city: ByzCity
var player: Player
var hud: Hud
var kadri: Person
var guards: Array[Soldier] = []
var _guard_a := [0.0, PI]
var door_guard: Soldier
var tray: Node3D
var _tasi: Node                              # tepsi_servis.gd: şerbet tepsisi iki avuçta, koşan döker
var phase := "intro"
var _outcome := ""
var _listen := 0.0
var _line := 0
## Meclisin replikleri: Osmanlı tarafında Bölüm 43'te Sultan kuşla surları gördüyse Zağanos onu anar (43O.1: kuşun
## gördüğü; 43O.2: "büyücü yamağın kuşu"). Gördüğü tarihte zaten bilinen şeydir: savunucular az, hücum.
var _council: Array = COUNCIL.duplicate()
var _council_spk: Array = COUNCIL_SPK.duplicate()
var _council_t: Array[float] = []      # her satırın başladığı dinleme saniyesi
var _listen_total := LISTEN_TIME
var caught := 0
## Sultan'ın tezkiresi (Bölüm 12) ilk yakalanışta gösterildi: nöbetçi tuğrayı görür, yamağı mutfağa göndermez
var tez_shown := false
var _cool := 0.0
var _yakalaniyor := false            # nöbetçi kolundan tuttu: o sürerken ne yeniden görülür ne meclis ilerler
var _yakalayan: Node3D               # yakalayan nöbetçi: halkadaki yerini sahne yazar (varınca geri sıçrıyordu)
var _goturuluyor := false
var _teslim_t := 0.0                 # tepsi içeri verilene dek kapının önündeki yamak yakalanmaz
var _heard_all := false
var candle_lit := false
## Bölüm 24'te selde saçaktan çekilen çocuk (Venedikli Marco) annesini bulmuş: mumluğun yanında Tolga'yı bekler
var marco: Person
var _marco_spoke := false
var _photo := ""
var cam: TespitCam
var emperor: Person
var _t := 0.0
## Bizans tarafı: ilk yarı ordugâhta değil, kara surlarında (27 Mayıs gecesi ordugâhın ışıkları surdan görülür)
var byz := false
var walls: LandWalls
var _surdaki: Node3D                 # surda konuşan nöbetçi
var _night: Node3D
## Bizans yarısının sur gecesi (dış sur yolunda yürü-konuş): bölüm bağdaştırıcısı. Eski: LandWalls sabitleri; yeni: İstanbul
## kara suru, Mesoteikhion kesimi (SurSetSahne; docs/SUR_SOZLESME.md). Ayin (ByzCity) ve Osmanlı yarısı (CampDay) surdan
## bağımsız: aynı. --eskisur[=25] eski seti seçer (karar 13).
var sur: SurSet
## Bölüm sabiti: true → eski set (geri dönüş; komut satırında --eskisur ile de)
const ESKI_SUR := false
const Mutfak = preload("res://scripts/level/mutfak.gd")
const YOL := preload("res://scripts/acikdunya/yol.gd")
const TALIM := preload("res://scripts/npc/archer_loop.gd")
const GOLGE := preload("res://scripts/level/bez_golge.gdshader")
## Kandiller Sultan'ın emriyle ("Kandiller yansın") otağdan dışarı halka halka yanar: halkaların otağa uzaklığı (m) ve anı (sn)
const YerKurali := preload("res://scripts/acikdunya/yer_kurali.gd")
const Oyala := preload("res://scripts/acikdunya/oyala.gd")
const Sakla := preload("res://scripts/acikdunya/saklanma.gd")
const YAN := Vector2(258.0, 282.0)      # ikinci dinleme yeri: otağın batı yanındaki zokağın ardı (derece; 0 kapının önü, 90 +x)
const YAN_R := 9.3
var kural: Node                               # ordugâhın yer kuralı ve saklanma
var oy: Node3D                                # nöbetçiyi oyalama
var _sakla_yer: Array = []
const HALKA := [30.0, 62.0, 100.0]
const HALKA_AN := [0.5, 3.0, 5.8, 8.8]
var _halkalar: Array = [[], [], [], []]      # halka → [[düğüm, asıl malzeme, özellik, değer]…]
var _yandi := false
var _atesler: Array[Vector3] = []             # yerdeki ateşler: fotoğraf yeri bunların dibine düşmez
## Meclisin gölgeleri (otağın arka bezi): kim konuşuyor (0 Halil, 1 Sultan, 2 Zağanos)
const GOLGE_SIRA := {"SPK_HALIL": 0, "SPK_FATIH": 1, "SPK_ZAGANOS": 2}
var _perde: ShaderMaterial
var _perde_isik: OmniLight3D
var _konusan := -1
var _konusan_t := 0.0
var _konus := Vector3.ZERO
var _ayakta := 0.0
var _karar := false
var _kaseler: Array = []                      # tepsideki bardaklar: dökünce biri devrilir
## Son ayin
var _cemaat: Array = []
var _yuruyor := false                         # İmparator yürüyor
var _mum_acik := false                        # mum ayinin sözleri bitince yakılır
## Oyuncunun ve yanındaki nöbetçinin sur yolundaki x'i (gediğin solu; yeni sette gedik boşluğu 4,5 m, yol 1,7 m eninde)
const YOL_OYUNCU_X := -9.2
const YOL_NOBETCI_X := -7.4
const YOL_GERI := 5.6        # oyuncu mazgalın bu kadar gerisinde başlar, nöbetçiye doğru yürür
## Mangallar: biri nöbetçinin, biri oyuncunun başladığı yerin bu kadar ardında. Sur yolundaki dört fıçılık dizilere
## (sur.stauroma_xs) FICI_PAY'dan yakın konmaz: fıçıların karşısına düşünce yol kapanıyordu
const MANGAL_ARD := [1.7, 1.4]
const FICI_PAY := 2.6
const FICI_SIPER := preload("res://scripts/level/fici_siper.gd")
const SIPER_PAY := 0.15      # siperin gedik kenarından uzaklığı (m)
const SIPER_MANGAL := 1.3   # mangal sipere bundan yakın konmaz (m)
const MANGAL_KATI := Vector3(0.36, 0.65, 0.36)      # yanından geçilsin (yol 1,7 m)


func _ready() -> void:
	GameState.snapshot(25)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_signal(0)
	var v := GameState.autotest_variant
	byz = Siege.side() != "O" and not v.begins_with("osm")
	GameState.flags["ch25_byz"] = byz        # 26: surdan mı (kandiller) ordugâhtan mı (meclis) dönüldüğü
	if GameState.autotest and v == "osm_tez":
		GameState.pocket_add("tezkire", "tezkire_12")
	if GameState.autotest and v == "kid":
		GameState.flags["siege_kid"] = true          # Bölüm 24: çocuk saçaktan çekildi
	if GameState.autotest and v.begins_with("cistern"):
		GameState.chapter_outcomes[44] = "44.2" if v == "cistern_blab" else "44.1"       # Bölüm 44: sarnıç
	if GameState.autotest and v == "pass":
		# 23'te Theodoros yortu iznine ikinci mührü bastı: saray tercümanı (sadık tercüme)
		GameState.pocket_add("guest_pass", "permit_6b")
		GameState.flags["pass_palace"] = true
		GameState.chapter_outcomes[23] = "23.1"
	if byz:
		hud.set_fez(false)
		_build_walls_night()
	else:
		hud.set_fez(true)
		day = CampDay.al(self, {"gece": true})
		_kandil_kur()
		var yol: Dictionary = YOL.satir()
		if yol.get("n", "") == "chapter25" and yol.has("karsilasma"):      # çadırdan mutfağa gece yürünür: gündüz karşılaşmaları çıkmasın
			yol["karsilasma"]["gece"] = true
		_build_camp()
	if GameState.autotest and byz and v in ["yuru", "kare"]:
		_yuru25()
		return
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _gy(p: Vector3) -> Vector3:
	return Vector3(p.x, CampDay.height(p.x, p.z), p.z)


func _build_camp() -> void:
	# Otağın duvarı katı: içeri girilmez (dışarıdan dinlenir)
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 7.15
	cyl.height = 6.0
	cs.shape = cyl
	wall.position = _gy(OTAG) + Vector3(0, 3.0, 0)
	wall.set_meta("no_climb", true)
	wall.add_child(cs)
	add_child(wall)
	kadri = Person.new({"face": "kadri", "coat": Color("f0e8d8"), "pants": Color("5a4028"), "hat": "cook", "mustache": true,
		"apron": Color("f0e8d8"), "skin": Color("d9a07a")})
	kadri.position = _gy(CampDay.KADRI_POS)          # tezgâhın arkasında (önü tezgâhın içine düşüyordu)
	add_child(kadri)
	# Ordugâhın kendi Kadri'si aynı yerde duruyordu: iki Kadri iç içe. Bölümün Kadri'si konuşur, öbürü gizlenir
	if day and is_instance_valid(day.kadri):
		day.kadri.visible = false
	if is_instance_valid(day.ring_node):
		day.ring_node.queue_free()        # 23 Nisan'ın kayıp yüzüğü 27 Mayıs gecesi pazarda parlıyordu
	_yan_isler(false)
	for c in day.get_children():          # gece karanlıkta hedefe ok atan talimci yok (sifirla() geri getirir)
		if c is Person and c.get_children().any(func(x: Node) -> bool: return x.get_script() == TALIM):
			(c as Person).visible = false
			c.process_mode = Node.PROCESS_MODE_DISABLED
	kadri.look_target = player
	# Nöbetçiler: ikisi otağın çevresinde döner, biri kapıda durur
	for i in 2:
		var g := Soldier.new(Color("2f5fa8"), "stand", "bork")
		g.set_meta("spk", "SPK_SOLDIER")          # yakalayan nöbetçi konuşur (kameraya en yakın)
		add_child(g)
		# Meşalesinin ışığı gözünün eriştiği yer kadardır: ışık sana değiyorsa görülürsün (görüş kuralı görünmüyordu)
		g.equip("torch")
		var uc := g.find_child("TorchTip", true, false) as Node3D
		if uc:
			Flame.tongue(uc, Vector3.ZERO, 0.15, 0.34)
		var isik := OmniLight3D.new()
		isik.position = Vector3(-0.3, 2.0, 0.9)
		isik.light_color = Color("ffb060")
		isik.light_energy = 1.7
		isik.omni_range = 5.0
		isik.shadow_enabled = false
		g.add_child(isik)
		guards.append(g)
	door_guard = Soldier.new(Color("2f5fa8"), "stand", "bork")
	door_guard.set_meta("spk", "SPK_SOLDIER")    # tepsiyi alan kapı nöbetçisi
	# Saçak direğinin (x 1,6, z 9,6) dışında: eskiden direk gövdesinin içinden geçiyordu
	door_guard.position = _gy(OTAG + Vector3(2.35, 0, 9.6))
	add_child(door_guard)
	# Tepsi kapıdaki nöbetçiye verilir (eskiden kapının boşluğuna veriliyor, tepsi havada kayboluyordu)
	Props.is_kutusu(self, "otag_door", Vector3(1.4, 2.0, 1.4), door_guard.position + Vector3(0, 1.0, 0))
	# Dinleme yerleri: otağın arkası (kapının tersi); küçük kazık işaretleri
	for a: float in [150.0, 180.0, 210.0]:
		var r := deg_to_rad(a)
		var p := _gy(OTAG + Vector3(sin(r) * LISTEN_R, 0, cos(r) * LISTEN_R))
		Mutfak.direkler(self, [[p + Vector3(0.03, -0.12, 0), p + Vector3(-0.02, 0.6, 0.02), 0.042, 0.1]], Color("7a5a38"), 5 + int(a))
	_place_guards(0.0)
	_meclis_perdesi()
	_yan_yollar()


## Otağın çevresi, açı (derece) ve uzaklıkla, zeminde
func _cevre(aci: float, r: float) -> Vector3:
	return _gy(OTAG + Vector3(sin(deg_to_rad(aci)) * r, 0, cos(deg_to_rad(aci)) * r))


## Meclisi dinlemenin öbür yolları: batı yanda zokağın ardı (ikinci dinleme yeri), nöbetçiyi oyalayan üç düzenek (kandil, eşek,
## taş) ve iki saklanma yeri (saman arabası, arkadaki ateşin başında oturanların arası). Hepsi aynı dinleme süresini doldurur
func _yan_yollar() -> void:
	kural = YerKurali.ordugah(self, player, hud, ["otag"])      # otağın nöbeti bu bölümde: iki yakalanma hakkı
	var dir: Array = []
	for i in 5:
		dir.append(_cevre(lerpf(YAN.x, YAN.y, i / 4.0), YAN_R))
	Sakla.zokak(self, dir)
	_yan_aralik()
	oy = Oyala.kur(self, player, hud, {
		"duyan": func() -> Array: return guards.filter(func(g: Soldier) -> bool: return g != _yakalayan),
		"acik": func() -> bool: return phase == "listen" and not _yakalaniyor and (not GameState.autotest or GameState.autotest_variant == "osm_yan"),
		"zemin": CampDay.height})
	oy.kandil(_cevre(292.5, 12.4), 292.5)
	oy.taslar(_cevre(295.0, 14.4))
	oy.taslar(_cevre(157.5, 11.9))
	oy.hayvan(_cevre(112.5, 14.2), _cevre(116.0, 27.0))
	_sakla_yer.append(Sakla.saman_arabasi(self, _cevre(247.5, 13.7), -22.5))
	var ates := _cevre(202.5, 13.3)
	var yon := atan2(OTAG.z - ates.z, OTAG.x - ates.x)      # açık yanı otağa bakar
	Mutfak.ates_basi(self, ates, yon, 25, 2, CampDay.height)
	var ot := _gy(ates + Vector3(cos(yon + PI + 1.32), 0, sin(yon + PI + 1.32)) * 1.5)
	var ic := (ates - ot) * Vector3(1, 0, 1)
	_sakla_yer.append({"tur": "bank", "yer": ot, "yon": ic.normalized(), "goz": 0.0, "giris": _gy(ot - ic.normalized() * 0.9), "dugum": null})


## Batı yanda bezin iki eni tam kapanmamış: aralıktan içerinin ışığı sızar, ses de oradan gelir
func _yan_aralik() -> void:
	var a := deg_to_rad((YAN.x + YAN.y) * 0.5)
	var yer := _gy(OTAG) + Vector3(sin(a) * 5.44, 1.25, cos(a) * 5.44)
	# İki perdenin tam kavuşmadığı yer: ortası bir parmak açık, uçları kapalı, kenarı ışığı süzen bez (düz şerit neon gibi duruyordu)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 13:
		var u := k / 12.0
		var en := 0.021 * pow(sin(PI * clampf(u * 0.92 + 0.06, 0.0, 1.0)), 0.8) * (1.0 + 0.22 * sin(u * 9.0 + 0.7))
		var ek := 0.012 * sin(u * 5.0)
		var sic := Color(1.25, 0.66, 0.27).lerp(Color(0.62, 0.17, 0.07), pow(absf(u - 0.46) * 1.9, 1.6))
		for w: Array in [[-1.0, Color(0.42, 0.075, 0.045, 0.0)], [-0.42, sic], [0.42, sic], [1.0, Color(0.42, 0.075, 0.045, 0.0)]]:
			st.set_color(w[1])
			st.add_vertex(Vector3(ek + float(w[0]) * (en + 0.022 * absf(float(w[0]))), (u - 0.5) * 1.9, 0))
		if k < 12:
			for w in 3:
				var i := k * 4 + w
				for v: int in [i, i + 4, i + 1, i + 1, i + 4, i + 5]:
					st.add_index(v)
	var q := st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ar := MeshInstance3D.new()
	ar.name = "PerdeAraligi"
	ar.mesh = q
	ar.material_override = m
	ar.set_meta("no_walk", true)
	ar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ar.position = yer
	ar.rotation.y = a
	add_child(ar)
	var isik := OmniLight3D.new()
	isik.position = _gy(OTAG) + Vector3(sin(a) * 6.3, 1.4, cos(a) * 6.3)
	isik.light_color = Color("ff9a50")
	isik.light_energy = 0.5
	isik.omni_range = 4.0
	isik.shadow_enabled = false
	add_child(isik)


func _yan_yerde() -> bool:
	var p := player.global_position - OTAG
	var a := fposmod(rad_to_deg(atan2(p.x, p.z)), 360.0)
	return a > YAN.x - 1.0 and a < YAN.y + 1.0 and Vector2(p.x, p.z).length() < YAN_R - 0.1


## Şenlik ışıkları baştan kurulur ama sönüktür (emirden önce ordugâh baştan başa kandilliydi): ışıyan her küme otağa uzaklığına
## göre dört halkaya bölünür. Fenerin gövdesi, sırığı, ocağın taşı yerinde durur; yanan yalnız ateşi ve halesidir. Yol
## meşaleleri, ateş başları ve nöbetçilerin meşaleleri baştan yanıktır.
func _kandil_kur() -> void:
	var once := day.get_child_count()
	day._illuminate()
	for n: Node in day.get_children().slice(once):
		day._gece_ek.append(n)      # gök değişince ordugâh kendi siler
		var mi := n as MultiMeshInstance3D
		if mi == null:
			continue
		var alev: bool = mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader == Flame.SHADER
		var sm := mi.material_override as StandardMaterial3D
		if not alev and (sm == null or not sm.emission_enabled):
			continue
		var grup: Array = [[], [], [], []]
		for x: Transform3D in mi.get_meta("xforms", []):
			var u := Vector2(x.origin.x - OTAG.x, x.origin.z - OTAG.z).length()
			if alev and x.origin.y - CampDay.height(x.origin.x, x.origin.z) < 1.2:
				_atesler.append(x.origin)
			grup[0 if u < HALKA[0] else (1 if u < HALKA[1] else (2 if u < HALKA[2] else 3))].append(x)
		var ozellik := "shader_parameter/energy" if alev else "emission_energy_multiplier"
		var deger := float(mi.material_override.get(ozellik))
		for h in 4:
			if (grup[h] as Array).is_empty():
				continue
			var m := mi.material_override.duplicate() as Material
			m.set(ozellik, 0.0)
			if alev:
				m.set("shader_parameter/day", 0.0)
			var y := Flame._scatter(day, mi.multimesh.mesh, m, grup[h])
			y.visible = not alev
			day._gece_ek.append(y)
			_halkalar[h].append([y, mi.material_override, ozellik, deger])
		day._gece_ek.erase(mi)
		mi.queue_free()


## Emir ordugâha yayılır: otağdan meşaleli bir ulak koşar, kandiller halka halka yanar (iki kez yakalanan yamak da görür)
func _kandiller_yansin() -> void:
	if _yandi:
		return
	_yandi = true
	for h in 4:
		get_tree().create_timer(HALKA_AN[h], false).timeout.connect(_halka_yak.bind(h))
	_ulak_kosar()


func _halka_yak(h: int) -> void:
	if day == null:
		return
	Audio.sfx("tutus", -10.0 - 2.0 * h + 4.5, 0.91)
	Audio.sfx("crowd_camp", -16.0 + 2.0 * h, 1.05)
	for q: Array in _halkalar[h]:
		if not is_instance_valid(q[0]):
			continue
		var y := q[0] as MultiMeshInstance3D
		var m := y.material_override
		var ad: String = q[2]
		y.visible = true
		var tw := y.create_tween()
		tw.tween_method(func(v: float) -> void: m.set(ad, v), 0.0, float(q[3]), 2.2).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void: y.material_override = q[1])      # ortak malzeme: gün ışığı ayarı yeniden işler


func _ulak_kosar() -> void:
	var u := Soldier.new(Color("2f5fa8"), "stand", "bork")
	u.position = _gy(OTAG + Vector3(-0.6, 0, 4.4))      # kapı perdesinin ardı: göz önünde belirmez
	u.rotation.y = 0.0
	add_child(u)
	u.equip("torch")
	var uc := u.find_child("TorchTip", true, false) as Node3D
	if uc:
		Flame.tongue(uc, Vector3.ZERO, 0.15, 0.34)
	await _kapidan_cik(u, Vector3(-0.6, 0, 9.6), 2.6)
	for z: float in [18.0, 28.0, 38.0, 48.0]:
		if not is_instance_valid(u) or not u.is_inside_tree():
			return
		await Stage.approach(u, _gy(OTAG + Vector3(-1.2, 0, z)), 0.0, 3.0, Vector3.ZERO, CampDay.height)


## Otağın kapı perdesinin ardından eşiğe (bölümün katı silindirinin içinden: yol araması burada çalışmaz)
func _kapidan_cik(kim: Node3D, varis: Vector3, hiz: float) -> void:
	var v := _gy(OTAG + varis)
	var tw := kim.create_tween()
	tw.tween_property(kim, "position", v, kim.position.distance_to(v) / hiz)
	await tw.finished


## Otağın arka bezi: içeride kandil yanar, meclistekilerin gölgesi beze düşer; konuşan elini kaldırır, Sultan kararını ayakta
## söyler. Bez ışık geçirmiyor: ışık, bezin 5 cm önündeki eğri şeride eklenir (otag3 ölçüldü: bez arkada 5,22, yanda 5,37 m).
func _meclis_perdesi() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 37:
		var u := lerpf(-0.86, 0.86, i / 36.0)
		var r := 5.27 + 0.16 * absf(u) / 0.86
		for y: float in [0.16, 3.08]:
			st.set_uv(Vector2(u * 5.3, y))      # metre; +x arkada duranın sağı
			st.set_uv2(Vector2((0.86 - absf(u)) * 5.3, 0.0))
			st.add_vertex(Vector3(-sin(u) * r, y, -cos(u) * r))
	for i in 36:
		for k: int in [0, 2, 1, 1, 2, 3]:
			st.add_index(i * 2 + k)
	_perde = ShaderMaterial.new()
	_perde.shader = GOLGE
	_perde.set_shader_parameter("isik", 0.62)
	var mi := MeshInstance3D.new()
	mi.name = "MeclisGolgesi"
	mi.mesh = st.commit()
	mi.material_override = _perde
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	mi.position = _gy(OTAG)
	add_child(mi)
	_perde_isik = OmniLight3D.new()      # bezden sızan ışık yere ve dinleyenin eline vurur
	_perde_isik.position = _gy(OTAG) + Vector3(0, 1.5, -6.3)
	_perde_isik.light_color = Color("ff9a50")
	_perde_isik.light_energy = 0.55
	_perde_isik.omni_range = 4.6
	_perde_isik.shadow_enabled = false
	add_child(_perde_isik)


func _perde_islet(delta: float) -> void:
	if _perde == null:
		return
	_konusan_t -= delta
	var h := Vector3.ZERO
	if _konusan >= 0 and _konusan_t > 0.0:
		h[_konusan] = 1.0
	_konus = _konus.lerp(h, minf(1.0, delta * 4.0))
	_ayakta = lerpf(_ayakta, 1.0 if _karar else 0.0, minf(1.0, delta * 1.8))
	_perde.set_shader_parameter("konus", _konus)
	_perde.set_shader_parameter("ayakta", _ayakta)


## Paşalar çıkar, Sultan tahtında kalır; içerideki ışık kısılır
func _meclis_dagilir() -> void:
	if _perde == null:
		return
	_konusan = -1
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _perde.set_shader_parameter("orada", Vector3(v, 1.0, v)), 1.0, 0.0, 1.6)
	tw.tween_callback(func() -> void: _karar = false)
	tw.tween_method(func(v: float) -> void: _perde.set_shader_parameter("isik", v), 0.62, 0.34, 4.0)


## Devriyenin halkası; mehter davullarının önünde (54°, 63°) içeri kıvrılır: davulun içinden geçiyordu
func _halka_r(a: float) -> float:
	return GUARD_R - 1.5 * smoothstep(0.36, 0.16, absf(angle_difference(a, 1.02)))


func _place_guards(delta: float) -> void:
	var dagildi := phase in ["listened", "lights"]      # meclis bitti: devriye kapının iki yanında nöbete durur
	for i in guards.size():
		var kapi: float = [0.55, TAU - 0.35][i]
		var durdu: bool = dagildi and absf(angle_difference(_guard_a[i], kapi)) < 0.03
		if not durdu:
			_guard_a[i] = fposmod(_guard_a[i] + delta * (0.24 if dagildi else 0.16), TAU)
		if guards[i] == _yakalayan or (oy != null and oy.mesgul(guards[i])):
			continue
		var a: float = _guard_a[i]
		var g := guards[i]
		var hr := _halka_r(a)
		var yer := _gy(OTAG + Vector3(sin(a) * hr, 0, cos(a) * hr))
		var yon := a if durdu else a + PI * 0.5
		var d := yer - g.position
		d.y = 0.0
		if delta > 0.0 and d.length() > 0.5:      # yolundan ayrılan nöbetçi halkasına otağın çevresinden yürür (düz çizgi bezin içinden geçiyordu)
			var c := g.position - OTAG
			var r0 := Vector2(c.x, c.z).length()
			var a0 := atan2(c.x, c.z)
			var adim := 3.2 * delta
			var r1 := move_toward(r0, _halka_r(a0), adim * 0.7)
			var a1 := a0 + clampf(angle_difference(a0, a), -adim / maxf(r1, 5.0), adim / maxf(r1, 5.0))
			yer = _gy(OTAG + Vector3(sin(a1) * r1, 0, cos(a1) * r1))
			yon = atan2(yer.x - g.position.x, yer.z - g.position.z)
		g.position = yer
		g.rotation.y = yon if delta <= 0.0 else lerp_angle(g.rotation.y, yon, minf(1.0, delta * 8.0))


## Ordugâhın mini oyunları bölüm sürerken kapalı (elde tepsi, gece): kazan ve gülle pazarlığı bölüm bitince açılır
func _yan_isler(on: bool) -> void:
	if day == null:
		return
	for k: String in ["mg:cauldron", "mg:archery", "mg:haggle_urban"]:
		if not (on and k == "mg:archery"):
			day.nokta_ac(k, on)


## Dolan iş çubuğu: tek renk, kovalamaca müziği yok (meclisi dinlemek kovalamaca parçasını açıyor, çubuk dolarken kızarıyordu)
func _is_cubugu(yazi: String, v: float) -> void:
	hud.set_chase(yazi, v, false, false)
	hud._chase_bar.color = Color("7cc8ff")


## Ayak üstü sözler sıradaki konuşmanın arkasına girer (iki zincir satır satır birbirine karışmasın)
func _ardindan(satirlar: Array) -> void:
	while hud.chain_busy():
		await get_tree().process_frame
	hud.say_chain(satirlar)


## Tolga dinleme yerinde mi (otağın arka yarısında, duvara yakın)?
func _at_wall() -> bool:
	var p := player.global_position - OTAG
	p.y = 0.0
	var r := p.length()
	return (r < LISTEN_R + 0.9 and p.z < -2.5) or _yan_yerde()


## Bir nöbetçi Tolga'yı görüyor mu (yakın ve önünde)?
func _seen() -> bool:
	if kural != null and kural.gizli():      # samanın içinde ya da ateş başındakilerin arasında
		return false
	for g in guards:
		var to := player.global_position - g.global_position
		to.y = 0.0
		if to.length() > 4.2:
			continue
		var fwd := Vector3(sin(g.rotation.y), 0, cos(g.rotation.y))
		if fwd.dot(to.normalized()) > 0.3 and _arasi_acik(g):
			return true
	return false


## Göz ışını: zokağın, arabanın ardındaki görülmez
func _arasi_acik(g: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(g.global_position + Vector3(0, 1.6, 0), player.global_position + Vector3(0, maxf(0.7, player.eye_height - 0.25), 0), 1, [player.get_rid()])
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.is_empty() or (h["position"] as Vector3).distance_to(q.to) < 0.5


## Nöbetçi geliyor mu: 7 m içinde ve yüzü Tolga'dan yana (_seen'in yönü, biraz geniş açıyla). Geçip giden için uyarı yazılmaz
func _nobetci_geliyor() -> bool:
	for g in guards:
		var to := player.global_position - g.global_position
		to.y = 0.0
		if to.length() < 7.0 and Vector3(sin(g.rotation.y), 0, cos(g.rotation.y)).dot(to.normalized()) > 0.1:
			return true
	return false


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH25_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH25B_SUB" if byz else "UI_CH25_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	if byz:
		await _walls_night()
		await _liturgy()
		await _end_chapter()
		return
	player.global_position = _gy(CampDay.KITCHEN_SPAWN) + Vector3(0, 0.05, 0)
	player.face(kadri.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (bölüm boyunca kapalıydı; tepsi elsiz havada duruyordu)
	Audio.step_surface = "grass"         # ordugâh toprağı (taş adımı çalıyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Nihat'ın sözü Kadri'ye bakarken; öbürleri oyuncu serbestken söylenir (tepsi elde, hedef ekranda). Hepsi yolda söylenince
	# zincir yürüyüşten uzun sürüyor, nöbetçinin sözü ve "arka taraf" ipucu hiç duyulmuyordu
	await hud.say("SPK_NIHAT", "D25O_N_01")
	_give_tray()
	Lore.scatter(self, "25")
	player.frozen = false
	phase = "tray"
	hud.set_objective(tr("UI_OBJ25_TRAY"), door_guard, 2.1)
	var opening: Array = [["SPK_KADRI", "D25_K_01"],
		["SPK_TOLGA", "D25_T_01" if "chickpeas" in GameState.bag else "D25_T_01_NOLEB"], ["SPK_KADRI", "D25_K_02"]]
	# 43O.2: Sultan iki gün önce "zincire vurun" demişti; şimdi otağa şerbet taşıyan yamak o (yalnız 32o'da anılıyordu)
	if not byz and Siege.outcome(43) == "43O.2":
		opening.append(["SPK_TOLGA", "D25O_T_43BAD"])
	hud.say_chain(opening)
	if GameState.autotest:
		while hud.chain_busy():      # test botu ışınlanır: konuşan görüşten çıkmasın
			await get_tree().process_frame
		# Oyuncu nöbetçinin önüne gelir (gerçek oyunda yürüyerek), ona bakar, tepsiyi uzatır
		var gp := door_guard.global_position
		var to_p := player.global_position - gp
		to_p.y = 0.0
		player.global_position = gp + to_p.normalized() * 1.8 + Vector3(0, 0.05, 0)
		player.face(gp + Vector3(0, 1.4, 0))
		for i in 3:
			await get_tree().process_frame
		_on_interact("otag_door")
		# Nöbetçinin tepsiyi alıp otağa götürmesi denetimde de oynansın
		await get_tree().create_timer(3.4, false).timeout
	while phase == "tray":
		await get_tree().process_frame
	await _listen_phase()
	await _lights()
	# Osmanlı tarafının tanığı ayine gitmez: 27 Mayıs gecesi meclisle biter. Ertesi gün (hazırlık, ışıklar, Hasan'la
	# ateş başı) Bölüm 32o'dur (eskiden ateş başı burada, 28 Mayıs'ın gündüzü hiç oynanmıyordu).
	if not byz:
		await _handoff()
	else:
		await _liturgy()
	await _end_chapter()


## Nöbetçi tepsiyi Tolga'nın elinden alır (tepsi onun ellerine geçer), döner, otağın kapısından içeri uzatır;
## içeriden alınınca eli boş yerine döner
func _hand_tray() -> void:
	if not tray or not is_instance_valid(door_guard):
		return
	var g := door_guard
	var dokuldu: bool = is_instance_valid(_tasi) and is_instance_valid(_tasi.carry) and _tasi.carry.spills > 0
	g.face_toward(player.global_position)
	if is_instance_valid(_tasi):
		_tasi.ver(g)
	else:
		tray.reparent(g)
	player.hand_gesture("reach")
	var held := tray
	tray = null
	if g.rig:
		g.rig.activity = "carry"
	var tw := create_tween()
	tw.tween_property(held, "position", Vector3(0, 1.12, 0.42), 0.45).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(held, "rotation", Vector3.ZERO, 0.45)
	if dokuldu:      # devrilmiş bardağa, ıslak tepsiye bakıp iç çeker
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void:
			if g.rig:
				g.rig.emote("sigh"))
	tw.tween_interval(1.6)
	var post := g.position
	# Kapının eşiğine kadar gider, tepsiyi perdenin aralığından içeri uzatır: içeriden alınır (perde 5,3 m'de; tepsi 1,3 m
	# önünde, havada siliniyordu)
	var door := _gy(OTAG + Vector3(0.7, 0, 6.35))
	tw.tween_callback(func(): g.face_toward(door))
	tw.tween_property(g, "position", door, 1.4)
	tw.tween_property(held, "position", Vector3(0, 1.12, 1.18), 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		if is_instance_valid(held):
			held.queue_free()
		if g.rig:
			g.rig.activity = "")
	tw.tween_property(g, "position", post, 1.4)
	tw.tween_callback(func(): g.face_toward(player.global_position))


func _give_tray() -> void:
	# Kadri'nin elinden, Tolga'nın iki avucuna (yalnız sol kenarından tutuluyordu)
	tray = Node3D.new()
	add_child(tray)
	var ara := player.global_position - kadri.global_position
	ara.y = 0.0
	tray.global_position = kadri.global_position + ara.limit_length(0.5) + Vector3(0, 1.12, 0)
	Props.cyl(tray, 0.32, 0.03, Vector3.ZERO, Color("c8a040"), Vector3.ZERO, 16)
	for k in 4:
		Props.cyl(tray, 0.05, 0.1, Vector3(-0.15 + k * 0.1, 0.06, 0.05 * (k % 2)), Color("c8e0f0"), Vector3.ZERO, 8)
	Props.strip_outlines(tray)
	_kaseler = EsyaModel.kase_tepsisi(tray, 0.29, ["kil_bardak", "kil_bardak", "kil_bardak"])      # şerbet kil bardakta (ince belli cam çay bardağıydı: 1453'te yok)
	_tasi = preload("res://scripts/player/tepsi_servis.gd").kur(player, tray, {"dok": _tepsi_dokuldu})


## Her taşmada bir bardak devrilir, şerbet tepsiye yayılır (döken de dolu üç bardak veriyordu). Denge ve söz aynı
func _tepsi_dokuldu(c: Carry) -> void:
	var i := c.spills - 1
	if i >= _kaseler.size() or not is_instance_valid(_kaseler[i]) or tray == null:
		return
	var k := _kaseler[i] as Node3D
	var yan := -1.0 if i % 2 else 1.0
	var tw := k.create_tween()
	tw.tween_property(k, "rotation", Vector3(0.5 * yan, 0.7 * yan, PI * 0.5 * yan), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(k, "position", k.position + Vector3(-0.03 * yan, 0.034, 0.03 * yan), 0.28)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.add_vertex(Vector3.ZERO)
	for a in 24:
		var u := TAU * a / 24.0
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(cos(u) * 1.25, 0, sin(u)) * (0.058 + 0.014 * sin(u * 3.0 + i * 2.0) + 0.008 * sin(u * 5.0 + 1.0)))
	for a in 24:
		for v: int in [0, 1 + a, 1 + (a + 1) % 24]:
			st.add_index(v)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.05, 0.03, 0.82)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.08
	var su := MeshInstance3D.new()
	su.mesh = st.commit()
	su.material_override = m
	su.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	su.position = Vector3(k.position.x - 0.06 * yan, 0.0385 + 0.0006 * i, 0.03 * yan)
	su.scale = Vector3.ONE * 0.2
	tray.add_child(su)
	su.create_tween().tween_property(su, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _listen_phase() -> void:
	phase = "listen"
	var drone := Siege.outcome(43)
	if drone != "" and not byz:
		var at := _council.find("D25_Z_2") + 1
		_council.insert(at, "D25_Z_DRONE" if drone == "43O.1" else "D25_Z_DRONE_2")
		_council_spk.insert(at, "SPK_ZAGANOS")
	# Satırlar kliplerinin süresince sırayla gelir (26 sn'ye sığdırılınca birbirini kesiyordu; son satır, hücumun
	# tarihi, "Hepsini duydum" ile kesilirdi)
	_council_t.clear()
	var acc := 0.0
	for k in _council:
		_council_t.append(acc)
		var vs := hud.voice_stream(GameState.line_variant(k))
		acc += (GameState.voice_len(vs) if vs else 4.5) + 0.5
	_listen_total = maxf(LISTEN_TIME, acc)
	hud.set_objective(tr("UI_OBJ25_LISTEN3"), _gy(OTAG + Vector3(0, 0, -LISTEN_R)) + Vector3(0, 1.4, 0))
	for s: Dictionary in _sakla_yer:
		kural.gizle_ekle(s)
	_teslim_t = 5.5
	_ardindan([["SPK_SOLDIER", "D25_G_TRAY"], ["SPK_TOLGA", "D25_T_LISTEN"]])
	if GameState.autotest:
		if GameState.autotest_variant in ["caught", "osm_caught", "osm_tez"]:
			for i in 2:
				await _caught_once()      # beklenmeyince ikinci yakalanış dinlemeyi bitirmeden meclis "duyuldu" sayılıyordu
		if GameState.autotest_variant == "osm_yan":
			await _bot_yan()
		elif phase == "listen":
			# Yakalanmadı (ya da tezkire ilk yakalanmayı sildi): meclisi sonuna kadar dinler
			player.global_position = _gy(OTAG + Vector3(0, 0, -LISTEN_R)) + Vector3(0, 0.05, 0)
			_listen = _listen_total
			_line = _council.size()
			_heard_all = true
	while phase == "listen":
		await get_tree().process_frame
	oy.sustur()
	kural.sustur()
	hud.set_chase("", 0.0)
	hud.set_objective("")
	hud.set_prompt("")


## Bot, yeni yollar: taş, kandil ve eşek nöbetçiyi yerinden eder, dönünce düzenek yeniden hazırdır; ateş başında oturan görülmez;
## meclis zokağın ardından, gerçek süresinde sonuna dek dinlenir
func _bot_yan() -> void:
	var n := {"gitti": 0, "dondu": 0}
	oy.gitti.connect(func(_k: Node3D, _t2: String) -> void: n["gitti"] += 1)
	oy.dondu.connect(func(_k: Node3D, _t2: String) -> void: n["dondu"] += 1)
	var bekle := func(kosul: Callable, sn: float) -> bool:
		var t := 0.0
		while t < sn and not kosul.call():
			await get_tree().process_frame
			t += get_process_delta_time()
		return kosul.call()
	var otur: Dictionary = _sakla_yer[1]
	player.global_position = (otur["giris"] as Vector3) + Vector3(0, 0.05, 0)
	await get_tree().create_timer(0.6, false).timeout
	kural._gir(otur)
	var gecti := [false]
	var gor: bool = await bekle.call(func() -> bool:
		for g in guards:
			gecti[0] = gecti[0] or g.global_position.distance_to(player.global_position) < 3.6
		return gecti[0] and not _nobetci_geliyor(), 45.0)
	print("YAN otururken nobetci gecti=%s yakalanma=%d" % [gor, caught])
	for d: Dictionary in [oy._yerler[2], oy._yerler[0], oy._yerler[3]]:
		var g0: int = n["gitti"]
		oy._etkilesim(d["id"])
		if d["tur"] == "tas":
			player.face(_cevre(150.0, 10.6))
			await get_tree().create_timer(0.3, false).timeout
			oy._etkilesim(Oyala.AT_ODAK)
		var ok: bool = await bekle.call(func() -> bool: return n["gitti"] > g0, 6.0)
		var ok2: bool = await bekle.call(func() -> bool: return n["dondu"] > g0 and d["hal"] == "hazir", 60.0)
		print("YAN %s: gitti=%s dondu=%s" % [d["tur"], ok, ok2])
		_yan_ok = _yan_ok and ok and ok2
	kural._cik(true)
	_yan_ok = _yan_ok and gor and caught == 0
	player.global_position = _cevre(YAN.y - 5.0, 8.3) + Vector3(0, 0.05, 0)
	player.face(_cevre(270.0, 5.4) + Vector3(0, 1.4, 0))


var _yan_ok := true


## Yakalanınca kesilen meclis satırı dönüşte baştan söylenir
func _satir_geri() -> void:
	if _line <= 0 or _line > _council_t.size():
		return
	var sonraki: float = _council_t[_line] if _line < _council_t.size() else _listen_total
	if _listen < sonraki - 0.5:
		_line -= 1
		_listen = _council_t[_line]


## Nöbetçi yamağı kolundan tutar, otağın çevresinden öne doğru yürütüp mutfağın yönünü gösterir (ekran kararıp oyuncu ışınlanıyordu)
func _kolundan_gotur(gd: Node3D) -> void:
	var p := player.global_position - OTAG
	var a := atan2(p.x, p.z)                    # 0: kapının önü, ±PI: dinleme yeri
	var son := move_toward(a, 0.0, 1.15)
	_goturuluyor = true
	_yaninda(gd)
	for k in 3:
		var q := lerpf(a, son, (k + 1) / 3.0)
		await Stage.walk_player(player, _gy(OTAG + Vector3(sin(q) * 13.0, 0, cos(q) * 13.0)), 0.0, Vector3.INF, 4.0)
	_goturuluyor = false
	player.face(_gy(CampDay.KITCHEN_SPAWN) + Vector3(0, 1.6, 0))
	if is_instance_valid(gd) and "rig" in gd and gd.rig:
		gd.face_toward(_gy(CampDay.KITCHEN_SPAWN))
		gd.rig.emote("point")
	await get_tree().create_timer(0.7, false).timeout


func _yaninda(gd: Node3D) -> void:
	while _goturuluyor and is_instance_valid(gd):
		var dt := get_process_delta_time()
		var b := player.global_transform.basis
		var h := player.global_position - b.x * 0.85 - b.z * 0.25      # Tolga'nın solunda: meşale dış elinde kalır (ekranı kaplıyordu)
		var d := h - gd.global_position
		d.y = 0.0
		if not get_tree().paused:
			gd.global_position = _gy(gd.global_position + d.normalized() * minf(d.length(), 5.0 * dt))
			gd.rotation.y = lerp_angle(gd.rotation.y, atan2(-b.z.x, -b.z.z), minf(1.0, dt * 8.0))
		await get_tree().process_frame


func _caught_once() -> void:
	# Sultan'ın tezkiresi (12): ilk yakalanışta Tolga kâğıdı uzatır; nöbetçi tuğrayı alnına götürür, geri göndermez
	if not tez_shown and GameState.in_pocket("tezkire"):
		tez_shown = true
		_cool = 4.0
		Audio.sfx("crowd_gasp", -12.0, 1.3)
		player.show_prop("tezkire", 2.2)
		# Yakalayan nöbetçi tuğrayı görünce eğilir (sahne notu: kâğıdı alnına götürür)
		for gd in guards:
			if gd.global_position.distance_to(player.global_position) < 5.0:
				gd.face_toward(player.global_position)
				if gd.rig:
					gd.rig.emote("bow")
				_yakalayan = gd      # eğilirken halkada kaymaz
				oy.birak(gd)
				get_tree().create_timer(2.8, false).timeout.connect(func() -> void:
					if _yakalayan == gd and not _yakalaniyor:
						_yakalayan = null)
				break
		_satir_geri()
		hud.bark("SPK_SOLDIER", "D25_G_TEZKIRE", 4.0, true)
		GameState.pocket_use("tezkire", "tezkire_25")
		return
	caught += 1
	_cool = 2.0
	_yakalaniyor = true
	player.frozen = true
	hud.set_prompt("")
	_satir_geri()
	Audio.sfx("crowd_gasp", -8.0, 1.2)
	hud.bark("SPK_SOLDIER", "D25_G_CAUGHT_%d" % mini(caught, 2), 3.0, true)
	# Yakalayan nöbetçi yanına gelir, kolundan tutup mutfağı gösterir (4 m öteden bağırıyordu); karartmada yerine döner
	var gd: Node3D = null
	for g in guards:
		if g.global_position.distance_to(player.global_position) < 5.0 and (gd == null or
				g.global_position.distance_to(player.global_position) < gd.global_position.distance_to(player.global_position)):
			gd = g
	_yakalayan = gd
	if gd:
		oy.birak(gd)
		player.face(gd.global_position + Vector3(0, 1.6, 0))
		await Stage.approach(gd, player.global_position, 1.0, 2.4)
		await Stage.reach(gd, Stage.player_arm(player, true), 0.5, true)      # boş eliyle: meşale tutan eli uzanıyor, meşale yüzünü örtüyordu
	if gd and not Stage.fast():
		await _kolundan_gotur(gd)
	else:
		player.global_position = _gy(OTAG + Vector3(0, 0, 16.0)) + Vector3(0, 0.05, 0)
		player.face(_gy(CampDay.KITCHEN_SPAWN) + Vector3(0, 1.6, 0))
		await get_tree().create_timer(0.4, false).timeout
	_yakalayan = null
	_cool = 2.0
	_yakalaniyor = false
	player.frozen = false
	if caught >= 2:
		if phase == "listen":
			phase = "listened"
	else:
		# İkinci yakalanış dinlemeyi bitirir: sınır söylenir (gizliydi)
		hud.set_objective(tr("UI_OBJ25_LISTEN2"), _gy(OTAG + Vector3(0, 0, -LISTEN_R)) + Vector3(0, 1.4, 0))


## Meclis dağılır: iki paşa otağdan çıkar, fenerlerin altından ordugâha yürür (dinlenen kişiler hiç görünmüyordu)
func _pasalar_cikar() -> void:
	for k in 2:
		var spk: String = ["SPK_HALIL", "SPK_ZAGANOS"][k]
		if not PortraitLooks.LOOKS.has(spk):
			continue
		var pa := Person.new(PortraitLooks.LOOKS[spk])
		pa.set_meta("spk", spk)
		pa.set_meta("no_talk", true)
		pa.set_meta("no_chat", true)
		pa.position = _gy(OTAG + Vector3(-0.4 + 0.5 * k, 0, 4.4))      # kapı perdesinin ardı (eşikte beliriyordu)
		add_child(pa)
		_pasa_yolu(pa, -1.3 + 2.4 * k, 0.6 + 2.6 * k)


func _pasa_yolu(pa: Person, x: float, gecikme: float) -> void:
	pa.visible = false
	await get_tree().create_timer(gecikme, false).timeout
	if not is_instance_valid(pa):
		return
	pa.visible = true
	await _kapidan_cik(pa, Vector3(x * 0.6, 0, 9.4), 1.25)
	for z: float in [11.5, 18.5, 25.5, 32.5, 39.0]:
		if not is_instance_valid(pa) or not pa.is_inside_tree():
			return
		await Stage.approach(pa, _gy(OTAG + Vector3(x, 0, z)), 0.0, 1.25, Vector3.ZERO, CampDay.height)
	if is_instance_valid(pa):
		pa.face_toward(_gy(OTAG + Vector3(x * 4.0, 0, 60.0)))


func _lights() -> void:
	# Meclis dağılır, emir çıkar: kandiller otağdan dışarı halka halka yanar. Tespit karesi. Oyuncu kendisi yürür; yer
	# nöbetçilerin uzağında, otağın yanındaki çadırların arasında (kapının önüne, iki kez kovulduğu yere çağrılıyordu)
	phase = "lights"
	_kandiller_yansin()
	_meclis_dagilir()
	_pasalar_cikar()
	var target := Node3D.new()
	add_child(target)
	target.global_position = Vector3(0.0, 4.0, 20.0)
	Lore.scatter(self, "25")
	player.frozen = false
	var yan_yer := _kare_yeri(target.global_position) + Vector3(0, 1.4, 0)
	if GameState.autotest:
		player.global_position = yan_yer + Vector3(0, -1.35, 0)
		player.face(target.global_position)
	hud.set_objective(tr("UI_OBJ25_PHOTO"), yan_yer)
	_ardindan([["SPK_TOLGA", "D25_T_HEARD" if _heard_all else "D25_T_HALF"], ["SPK_NIHAT", "D25_N_LIGHTS"]])
	cam = TespitCam.new(player, hud, target, "siege25")
	hud.add_child(cam)
	cam.max_dist = 200.0
	cam.cone_deg = 25.0
	cam.taken.connect(func(path: String):
		_photo = path
		Crowd.look_at_event([door_guard] + guards, player, 2.5, 0.8))      # flaşı görenler döner bakar
	var basladi := false
	var t := 0.0
	var bekle := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # ışıklar yerinde duruyor: iş kendiliğinden kapanmaz
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		if not basladi:
			bekle += dt
			if hud.chain_busy():
				continue
			if _fotograf_yeri() or bekle > 90.0 or GameState.autotest:
				basladi = true
				hud.set_objective(tr("UI_OBJ25_PHOTO"), target.global_position)
				cam.start()
			continue
		t += dt
		cam.cone_deg = 25.0 if GameState.autotest or bekle > 90.0 or _fotograf_yeri() else 0.0      # nöbetçinin dibinde makine çıkmaz
	cam.stop()
	hud.set_objective("")
	await hud.say("SPK_TOLGA", "D25_T_LIGHTS")


## Fotoğraf yeri: otağın sağ önünde, ateşlerden uzak, önünde çadır olmayan yer (seçilen yerde dev bir alev vizörü dolduruyordu)
func _kare_yeri(hedef: Vector3) -> Vector3:
	for l: Node3D in day.lights:
		var y := l.global_position
		if y.y - CampDay.height(y.x, y.z) < 1.2:
			_atesler.append(y)
	var iyi := _gy(OTAG + Vector3(15.0, 0, 4.5))
	var puan := INF
	var sf := get_world_3d().direct_space_state
	for gx in range(9, 27):
		for gz in range(0, 24):
			var p := _gy(OTAG + Vector3(gx, 0, gz))
			var u := Vector2(p.x - OTAG.x - 13.0, p.z - OTAG.z - 11.0).length()
			if u >= puan or Vector2(p.x - OTAG.x, p.z - OTAG.z).length() < 11.0 or _onunde_ates(p, hedef) or not _yer_bos(p):
				continue
			var kapida := false
			for a: float in [0.0, 0.55, TAU - 0.35]:      # kapı nöbetçisi ile nöbete dönen devriyelerin yeri
				kapida = kapida or p.distance_to(OTAG + Vector3(sin(a), 0, cos(a)) * GUARD_R) < 9.5
			if kapida:
				continue
			var goz := p + Vector3(0, 1.6, 0)
			var kapali := false
			for yan: float in [-0.16, 0.0, 0.16]:
				var isin := PhysicsRayQueryParameters3D.create(goz, goz + (hedef - goz).normalized().rotated(Vector3.UP, yan) * 19.0, 1)
				isin.exclude = [player.get_rid()]
				kapali = kapali or not sf.intersect_ray(isin).is_empty()
			if not kapali:
				puan = u
				iyi = p
	print("KARE yeri=%s puan=%.1f ates=%d" % [(iyi - OTAG).snapped(Vector3.ONE * 0.1), puan, _atesler.size()])
	return iyi


## p'nin dibinde ya da hedefe bakınca önünde ateş var mı
func _onunde_ates(p: Vector3, hedef: Vector3) -> bool:
	var yon := Vector2(hedef.x - p.x, hedef.z - p.z).normalized()
	for a in _atesler:
		var f := Vector2(a.x - p.x, a.z - p.z)
		if f.length() < 4.5 or (f.length() < 13.0 and f.dot(yon) > 0.0 and absf(f.cross(yon)) < 2.2 + f.length() * 0.12):
			return true
	return false


## Otağın yanı ya da önü, nöbetçilerin en az 8,5 m uzağı (arkadan yalnız çadır bezi görünür)
func _fotograf_yeri() -> bool:
	if player.global_position.z < OTAG.z - 1.0:
		return false
	for g: Node3D in ([door_guard] as Array) + guards:
		if g.global_position.distance_to(player.global_position) < 8.5:
			return false
	var c := player.camera
	for a in _atesler:      # alevin dibinde, ateşe bakarken makine çıkmaz
		var f := a + Vector3(0, 0.6, 0) - c.global_position
		if f.length() < 4.0 and f.normalized().dot(-c.global_transform.basis.z) > 0.6:
			return false
	return true


## Bizans tarafı, 27 Mayıs gecesi: kara surlarının yürüyüş yolu. Karşıda ordugâh baştan uca kandil ve ateşle
## aydınlanır (kaynaklar: surdakiler kampın yandığını sandı); davul ve bağırış sesleri. Yanında bir nöbetçi.
func _build_walls_night() -> void:
	sur = SurSet.sec("25", ESKI_SUR)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		walls = ss
	add_child(walls)
	walls.set_repair(LandWalls.STAGES)
	# Nöbetçiyle gedik arasında ikinci asker durmaz: oyuncu dar yolda ikisinin arasına sıkışıp miğferin içine giriyordu
	Garrison.land_walls(self, [Vector2(YOL_OYUNCU_X - YOL_GERI - 1.6, -6.8 if sur.eski_mi else 0.0)], [Vector2(-30.0, 10.0)], [], 25, 47.0, true, false, false, null if sur.eski_mi else sur)
	Garrison.sakin_yap(self)      # aşağıda düşman yok: boşluğa mızrak dürtüp ok atmazlar, ışıklara bakarlar
	_night = Node3D.new()
	add_child(_night)
	# ordugâhın ışıkları ovada: yeni sette ova peribolostan 3,57 m aşağıda ve hendeğin ötesinde (SurSet.ova_ofs; eski 0).
	# Kaydırmasız alevler ovanın 3,5 m üstünde havada dururdu.
	var uzak := Node3D.new()
	uzak.position = sur.ova_ofs()
	_night.add_child(uzak)
	var rng := RandomNumberGenerator.new()
	rng.seed = 527
	# Kandiller: her çadırın önünde küçük ışık; buradan (140–600 m) yalnız sıcak bir hale, ışık tozu gibi. Arada büyük
	# ateşler: kor, titreyen alev, geniş hale. (Eskiden turuncu küreler ve ters koniler: "üçgen koni gibi")
	var xs: Array = []
	for i in 4200:
		var centre: Vector3 = [Vector3(0, 0, 380), Vector3(-420, 0, 360), Vector3(420, 0, 360)][0 if i % 5 < 3 else (1 if i % 5 == 3 else 2)]
		var r := sqrt(rng.randf()) * (270.0 if centre.x == 0.0 else 220.0)
		var a := rng.randf() * TAU
		var p := centre + Vector3(sin(a) * r, 0, cos(a) * r)
		if p.z < 120.0:
			continue
		var k := rng.randf_range(2.6, 4.4) * clampf(p.z / 300.0, 0.7, 1.6)
		xs.append(Transform3D(Basis().scaled(Vector3.ONE * k), p + Vector3(0, rng.randf_range(0.8, 2.6), 0)))
	Flame.scatter_glows(uzak, xs, 1.25, Color("ffe2a8"), Color("ff9a38"))
	var fx: Array = []
	var halos: Array = []
	for i in 120:
		var p := Vector3(rng.randf_range(-360.0, 360.0), 0.0, rng.randf_range(140.0, 600.0))
		var k := rng.randf_range(0.8, 1.6)
		var w := 3.4 * k
		var h := rng.randf_range(6.5, 10.0) * k
		fx.append(Transform3D(Basis().scaled(Vector3(w, h, w)), p))
		fx.append(Transform3D(Basis().scaled(Vector3(w * 0.6, h * 0.65, w * 0.6)), p + Vector3(w * 0.35, 0, 0.5)))
		halos.append(Transform3D(Basis().scaled(Vector3.ONE * h * 2.4), p + Vector3(0, h * 0.4, 0)))
	Flame.scatter_flames(uzak, fx, 1.8)
	Flame.scatter_glows(uzak, halos, 0.6, Color("ffc070"), Color("ff6418"))
	# Ufuk turuncu: gök ve sis ordugâhın ışığını yansıtır
	var e := walls.env.environment
	e.fog_light_color = Color("7a4a3a")
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	if sm:
		sm.sky_horizon_color = Color("8a5a48")
		sm.ground_horizon_color = Color("6a4030")
	# Yanındaki nöbetçi (konuşur). Gece sahnesiyle birlikte kalkar (eskiden bölümün kökündeydi: surlar kaldırılınca
	# Ayasofya'nın üstünde 8 m havada kalıyordu)
	var d := Garrison.man(_night, Vector3(-7.4, LandWalls.OUTER_H, 14.75) if sur.eski_mi
		else Vector3(sur.mazgal_x(YOL_NOBETCI_X), sur.dis_yol_y(), sur.dis_yol_ic_z()), 0.1, 2501, "spear")
	_surdaki = d
	d.set_meta("spk", "SPK_DEFENDER")
	d.remove_meta("no_talk")
	d.remove_meta("garrison")
	for c in d.get_children():      # konuşurken mızrak dürtüp taş atıyor, oyuncuya tam dönmüyordu
		if c.get_script() == preload("res://scripts/npc/spear_loop.gd"):
			c.queue_free()
	# Nöbetçinin mangalı: sur yolunda tek sıcak ışık yoktu, taşlar simsiyah kalıyordu (gece nöbetinin ateşi)
	if not sur.eski_mi and Mutfak.acik():
		# Yol gedikte biter: toprak dolu fıçılar kapatır (gezen oyuncu yıkığın kenarından düşüp yola geri konuyordu)
		var sx := -(sur.gedik_bosluk() + SIPER_PAY)
		FICI_SIPER.kur(_night, Vector3(sx, sur.dis_yol_y(), sur.dis_sur_z0() + IstSurlar.PARAPET_T), Vector3(sx, sur.dis_yol_y(), sur.dis_sur_z1() - IstSurlar.PARAPET_T), {"tohum": 25})
		var ficilar := sur.stauroma_xs(walls)
		for k in 2:
			var mx: float = d.position.x + MANGAL_ARD[0] if k == 0 else YOL_OYUNCU_X - YOL_GERI - MANGAL_ARD[1]
			var uygun := false
			for i in 14:
				uygun = mx < sx - SIPER_MANGAL and sur.dis_yol_bos(mx) and not ficilar.any(func(f: float) -> bool: return absf(f - mx) < FICI_PAY)
				if uygun:
					break
				mx -= 0.2 if k == 0 else 0.4      # nöbetçininki siperden ona doğru çekilir
			if uygun:
				var yer := Vector3(mx, sur.dis_yol_y(), sur.dis_yol_ic_z())
				var m := Mutfak.demir_mangal(_night, yer, 3 + k).get_parent()
				for b in m.find_children("*", "CollisionShape3D", true, false):
					var kutu := BoxShape3D.new()
					kutu.size = MANGAL_KATI
					(b as CollisionShape3D).shape = kutu
				_nobet_esyasi(yer, 40 + k)


## Nöbet yerinin eşyası (sur yolu bomboştu): mangalın odunu, su testisi ve kâsesi; dış korkuluğun dibinde hücumda
## aşağı atılacak taşlar. Alçak ve kenarda: yol açık, çarpışma yok.
func _nobet_esyasi(m: Vector3, tohum: int) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var kut: Array = []
	for i in 6:
		var kat := 0 if i < 3 else (1 if i < 5 else 2)
		var sira := i - ([0, 3, 5][kat] as int)
		var c := m + Vector3(0.78 + rn.randf_range(-0.03, 0.03), 0.055 + kat * 0.09, -0.16 + (sira + kat * 0.5) * 0.115)
		kut.append(Mutfak.direk(c - Vector3(0.23, 0, 0.02), c + Vector3(0.23, 0, rn.randf_range(-0.02, 0.03)), 0.052, rn.randf() * 3.0))
	Mutfak.coklu(_night, "esya/el/esya_kutuk", kut)
	Mutfak.esya(_night, "esya/el/esya_testi", m + Vector3(-0.56, 0, -0.08), Vector3(0.22, 0.38, 0.22), rn.randf() * 360.0)
	Mutfak.esya(_night, "esya/el/esya_corba_kasesi", m + Vector3(-0.5, 0, 0.2), Vector3(0.17, 0.075, 0.17), rn.randf() * 360.0)
	var xs: Array = []
	var cs: Array = []
	for i in 21:      # sıkışık üç kat: 12, 7, 2 (her taş alttakilere gömülür, arada boşluk kalmaz)
		var kat := 0 if i < 12 else (1 if i < 19 else 2)
		var sira := i - ([0, 12, 19][kat] as int)
		var en: int = [6, 4, 2][kat]
		var k := rn.randf_range(0.24, 0.31)
		var o := Vector3((sira % en - (en - 1) * 0.5) * 0.17, 0.06 + kat * 0.11, 0.05 - (sira / en) * 0.17 - kat * 0.03)
		xs.append(Transform3D(Basis.from_euler(Vector3(rn.randf() * TAU, rn.randf() * TAU, 0)) * Basis.from_scale(Vector3(k * 1.1, k * 0.85, k)),
			Vector3(m.x - 0.3 + rn.randf_range(-0.02, 0.02), m.y, sur.dis_yol_z() + 0.62) + o))
		cs.append(Color("9a9080").darkened(rn.randf_range(0.0, 0.25)))
	Scenery.scatter(_night, Nature.rock(1), xs, cs, Nature.rock_material())


## Dış korkuluktaki dişlerin üst kenarı, sur yolu boyunca 5 cm'lik dilimlerle (dünya x'i → en yüksek y). Dişler tek ağ ve
## çarpışmasız; makinenin önü açık mı diye buna bakılır
var _dis_ust := {}

func _disleri_oku() -> void:
	if sur.eski_mi:
		return
	var ms := Time.get_ticks_msec()
	var z1 := sur.dis_sur_z1()
	var esik := sur.dis_yol_y() + IstSurlar.PARAPET_H
	# Sur dilimi pişirilirken ağlar birleşir, dişlerin kendi düğümü kalmaz: korkuluğun üstünden geçen bütün ağlara bakılır
	var bolge := AABB(Vector3(YOL_OYUNCU_X - 28.0, esik + 0.1, z1 - IstSurlar.PARAPET_T - 0.15), Vector3(40.0, 1.4, IstSurlar.PARAPET_T + 0.3))
	var ag := 0
	for n in walls.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or not (mi.global_transform * mi.get_aabb()).intersects(bolge):
			continue
		ag += 1
		var xf := mi.global_transform
		var f := mi.mesh.get_faces()
		for k in range(0, f.size() - 2, 3):
			var a := xf * f[k]
			if a.z < bolge.position.z or a.z > bolge.end.z or a.x < bolge.position.x or a.x > bolge.end.x:
				continue
			var b := xf * f[k + 1]
			var c := xf * f[k + 2]
			var ust := maxf(a.y, maxf(b.y, c.y))
			if ust < bolge.position.y or ust > bolge.end.y or minf(b.z, c.z) < bolge.position.z or maxf(b.z, c.z) > bolge.end.z:
				continue
			for q in range(floori(minf(a.x, minf(b.x, c.x)) * 20.0), floori(maxf(a.x, maxf(b.x, c.x)) * 20.0) + 1):
				_dis_ust[q] = maxf(float(_dis_ust.get(q, -1e9)), ust)
	print("MAZGAL ag=%d dilim=%d %d ms" % [ag, _dis_ust.size(), Time.get_ticks_msec() - ms])


## Bakılan yönde korkuluk ya da diş var mı: mazgal açıklığından (ya da dişin üstünden) bakan ovayı görür. Taşın fotoğrafı
## "ışıklar kayda geçti" sayılıyordu
func _onu_acik() -> bool:
	if sur.eski_mi:
		return true
	var o := player.camera.global_position
	var f := -player.camera.global_transform.basis.z
	if f.z < 0.05:
		return false
	var esik := sur.dis_yol_y() + IstSurlar.PARAPET_H
	var z1 := sur.dis_sur_z1()
	for zp: float in [z1 - IstSurlar.PARAPET_T, z1]:
		var q := o + f * ((zp - o.z) / f.z)
		if zp > o.z and q.y < maxf(esik, float(_dis_ust.get(floori(q.x * 20.0), -1e9))):
			return false
	return true


func _ordugaha_bakiyor(hedef: Vector3) -> bool:
	var c := player.camera
	return rad_to_deg((-c.global_transform.basis.z).angle_to((hedef - c.global_position).normalized())) < 25.0 and _onu_acik()


## "Mazgaldan karşı ordugâha bak" oyuncu gerçekten bakınca kapanır; sözler o sırada akar
var _gordu := false
var _bot_bakti := false        # bot mazgala konup baktı (açı ve taş denetimi oyuncununkiyle aynı)
var _bakis_kapali := false     # mazgaldan bakınca ordugâh görünmedi: oyuncu burada kalırdı

## Sur yolunda a'dan b'ye oyuncunun gövdesi geçebiliyor mu: 10 cm'de bir, yolun eninde boş bir şerit aranır (kişiler sayılmaz)
func _yol_acik_mi(a: float, b: float) -> bool:
	if sur.eski_mi:
		return true
	var kap := CapsuleShape3D.new()
	kap.radius = 0.3
	kap.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = kap
	q.collision_mask = player.collision_mask
	for n in find_children("*", "CharacterBody3D", true, false):
		q.exclude = q.exclude + [(n as CollisionObject3D).get_rid()]
	var x := a
	while absf(x - a) < absf(b - a):
		var acik := false
		var z := sur.dis_yol_ic_z()
		while z <= sur.dis_yol_on_z():
			q.transform = Transform3D(Basis.IDENTITY, Vector3(x, sur.dis_yol_y() + 1.0, z))
			acik = acik or get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
			z += 0.05
		if not acik:
			push_error("25: sur yolu x=%.1f'de kapalı" % x)
			return false
		x += 0.1 * signf(b - a)
	print("SURYOLU acik %.1f -> %.1f fici=%s" % [a, b, sur.stauroma_xs(walls)])
	return true


func _bot_mazgalda(yer: Vector3, hedef: Vector3) -> void:
	await get_tree().physics_frame
	_yol_acik_mi(player.global_position.x, yer.x)
	player.global_position = yer
	for i in 4:
		player.face(hedef)
		await get_tree().physics_frame
	await get_tree().process_frame
	_bakis_kapali = not _ordugaha_bakiyor(hedef)
	_bot_bakti = true


## Gedikteki tahtadan (iki yanı açık) ya da başka yerden şehir yanına düşen oyuncu, son bastığı sur yoluna alınır: aşağıdan
## mazgala bakılamaz, merdiven 50 m ötede kalır, iş orada kilitleniyordu
var _surda := false

func _sur_yolu_bekcisi() -> void:
	_surda = true
	var son := player.global_position
	var once := son
	var t := 0.0
	while _surda and is_inside_tree():
		await get_tree().physics_frame
		if get_tree().paused or not _surda:
			continue
		var p := player.global_position
		t += get_physics_process_delta_time()
		if t > 0.5 and player.is_on_floor() and absf(p.y - sur.dis_yol_y()) < 0.4 and (sur.eski_mi or sur.dis_yol_bos(p.x)):
			t = 0.0
			once = son
			son = p
		if p.y < sur.dis_yol_y() - 2.0:
			await hud.fade_to(1.0, 0.25)
			if not _surda:
				return
			player.velocity = Vector3.ZERO
			player.global_position = Vector3(sur.dis_yol_x(once.x), sur.dis_yol_y() + 0.05, sur.dis_yol_z())
			await get_tree().physics_frame
			await hud.fade_to(0.0, 0.4)


func _bakisi_bekle(hedef: Vector3) -> void:
	var t := 0.0
	while not _gordu and is_inside_tree():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t = t + get_process_delta_time() if _ordugaha_bakiyor(hedef) else 0.0
		if t > 0.4 or (GameState.autotest and _bot_bakti):
			_gordu = true
			hud.set_objective("")


## Kayıt almadan gidilecek yer: sur yolunun solunda, mazgaldan 26 m ötesi (orada kule yok)
func _uzak_uc() -> Vector3:
	var x := sur.dis_yol_x(YOL_OYUNCU_X - YOL_GERI)
	while x > YOL_OYUNCU_X - 26.0 and sur.dis_yol_bos(x - 0.5):
		x -= 0.5
	return Vector3(x + 0.7, sur.dis_yol_y() + 1.2, sur.dis_yol_z())


func _walls_night() -> void:
	phase = "walls"
	var y0 := (LandWalls.OUTER_H if sur.eski_mi else sur.dis_yol_y()) + 0.05
	var z0 := 14.9 if sur.eski_mi else sur.dis_yol_z()
	var kx := YOL_OYUNCU_X if sur.eski_mi else sur.mazgal_x(YOL_OYUNCU_X)
	# Sur yolu boyunca, nöbetçiye doğru bakarak başlar (mazgalın önünde, ordugâha dönük konuyordu: iş baştan bitmişti)
	player.global_position = Vector3(sur.dis_yol_x(YOL_OYUNCU_X - YOL_GERI), y0, z0)
	player.face(Vector3(kx + 3.0, y0 + 1.5, z0 + 0.4))
	_capture_mouse()
	player.show_remote(true)             # Tolga'nın eli açık (Bizans yolunda da kapalıydı)
	Audio.ambience("amb_wall_night")
	Audio.music("walls_night")           # sur gecesi (ordugâhın parçası çalıyordu)
	await hud.card([[tr("UI_CH25B_WALL"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	_disleri_oku()
	Audio.sfx("crowd_camp", -2.0, 0.8)
	await hud.fade_to(0.0, 1.2)
	# Sur yolunda yürünürken konuşulur (beş replik boyunca donuk bekleniyordu); vizör konuşma bitince açılır
	player.frozen = false
	var karsi := Vector3(0.0, 8.0, 330.0) + sur.ova_ofs()
	hud.set_objective(tr("UI_OBJ25B_LOOK"), Vector3(kx, y0 + 1.4, sur.dis_yol_on_z()))
	if not sur.eski_mi:
		_sur_yolu_bekcisi()
	if GameState.autotest:
		await _bot_mazgalda(Vector3(kx, y0, sur.dis_yol_on_z()), karsi)
	_bakisi_bekle(karsi)
	await hud.say_chain([["SPK_NIHAT", "D25B_N_1"]])
	var bekle := 0.0
	while not _gordu and bekle < 12.0 and absf(player.global_position.x - _surdaki.global_position.x) > 4.5:
		await get_tree().process_frame
		bekle += get_process_delta_time() if not get_tree().paused else 0.0
	# Nöbetçi ışıkları gösterir: yüzü ovada, eli ileride (Tolga'ya dönüp konuşuyordu)
	_surdaki.set_meta("no_face_player", true)
	_surdaki.rotation.y = 0.0
	_surdaki.call("emote", "point")
	get_tree().create_timer(2.6, false).timeout.connect(func() -> void:
		if is_instance_valid(_surdaki) and _surdaki.has_meta("no_face_player"):
			_surdaki.call("emote", "point"))
	await hud.say_chain([["SPK_DEFENDER", "D25B_S_1"]])
	_surdaki.remove_meta("no_face_player")
	await hud.say_chain([["SPK_TOLGA", "D25B_T_1"]])
	while not _gordu:      # hedef ekranda, işareti mazgalda: bakan ilerler
		await get_tree().process_frame
	Audio.sfx("crowd_camp", -1.0, 0.7)
	for k in 3:                         # "Davulları duyuyor musun?": karşıdan davul (yalnız kalabalık vardı)
		get_tree().create_timer(0.2 + k * 0.9, false).timeout.connect(Audio.sfx.bind("drum_boom", -16.0, 0.75))
	await hud.say_chain([["SPK_DEFENDER", "D25B_S_2"], ["SPK_TOLGA", "D25B_T_2"]])
	var target := Node3D.new()
	add_child(target)
	target.global_position = karsi
	Lore.scatter(self, "25")
	player.frozen = false
	var kule := _uzak_uc() if not sur.eski_mi else Vector3(YOL_OYUNCU_X - 14.0, y0 + 1.2, z0)
	hud.set_objective(tr("UI_OBJ25B_PHOTO"), target.global_position, 1.6, [[kule, tr("UI_OBJ25B_UZAK")]])
	cam = TespitCam.new(player, hud, target, "siege25")
	hud.add_child(cam)
	cam.max_dist = 600.0
	cam.cone_deg = 25.0
	cam.taken.connect(func(path: String): _photo = path)
	var skip: bool = GameState.autotest and GameState.autotest_variant == "caught"
	if not skip:
		cam.start()
	# Süre sınırı yok (ışıklar bütün gece yanar): kaydetmek istemeyen yolda uzaklaşır, sonuç 25.2
	var t := 0.0
	while not cam.done and not skip and t < (3.0 if GameState.autotest else INF):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		cam.cone_deg = 25.0 if GameState.autotest or _onu_acik() else 0.0      # dişin taşına bakarken vizör açılmaz
		if not cam._busy and not GameState.autotest and absf(player.global_position.x - kule.x) < 1.1:
			break
	cam.stop()
	hud.set_objective("")
	_heard_all = cam.done
	await hud.say_chain([["SPK_TOLGA", "D25B_T_3"], ["SPK_NIHAT", "D25B_N_2"]])      # sur yolunda gezerken


## İmparator'un kapının dışındaki yeri ve ambonun önünde cemaate döndüğü yer (AYA'ya göre)
const IMP_DISARI := Vector3(-2.6, 0, 18.4)
const IMP_YER := Vector3(0, 0, 2.8)
## Arka sıraların cemaati (tek çoklu ağ): Rum halkı, kadınlar, Latinler, keşişler
const SIRA_HALKI := [
	{"side": "C", "coat": Color("5a3a2a"), "hat": "none", "tip": "biz_sivil"},
	{"side": "C", "coat": Color("2a3a6a"), "hat": "berretta", "tip": "latin_halk"},
	{"side": "C", "coat": Color("6a5a4a"), "hat": "scarf", "tip": "biz_kadin"},
	{"side": "C", "coat": Color("3a4a5a"), "hat": "none", "tip": "biz_sivil"},
	{"side": "C", "coat": Color("4a3a4a"), "hat": "scarf", "tip": "biz_kadin"},
	{"side": "C", "coat": Color("1e1e22"), "hat": "kamelaukion", "tip": "biz_papaz"},
	{"side": "C", "coat": Color("5a2a2a"), "hat": "berretta", "tip": "latin_halk"},
]


## Son ayinin cemaati: önde ve orta yolun iki yanında canlı kişiler (İmparator girince ona dönerler, kendi aralarında
## sohbet etmezler), arka sıralarda ve yan neflerde ucuz kalabalık. Orta yol, mumluk ve Isidoros'a bakış açık kalır.
func _cemaat_kur(rng: RandomNumberGenerator, yer: Vector3, isi: Vector3) -> void:
	for i in 2:
		await get_tree().physics_frame      # sütunların çarpışması yerine otursun
	var dolu: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group("persons"):
		if n is Node3D and (n as Node3D).is_visible_in_tree():
			dolu.append((n as Node3D).global_position - AYA)
			n.set_meta("no_chat", true)      # Ayasofya'nın kendi insanları da ayinde sohbet etmez
	var mumluk := Vector3(-5.5, 0, 7.5)
	var komsu := yer + Vector3(-1.1, 0, -0.9)      # Eudokia'nın yeri (Bölüm 44)
	var acik := func(p: Vector3, ara: float) -> bool:
		if absf(p.x) < 1.55 and p.z > -5.0:      # orta yol, ambon, solea
			return false
		if absf(p.x) < 2.1 and p.z < 1.8:
			return false
		if p.distance_to(yer) < 1.25 or p.distance_to(komsu) < 0.85 or p.distance_to(isi) < 1.4 or p.distance_to(mumluk) < 1.7:
			return false
		for uc: Vector3 in [IMP_YER, isi, mumluk]:      # Tolga'nın gördüğü üç yer
			var k := Geometry3D.get_closest_point_to_segment(p, yer, uc)
			if k.distance_to(p) < 0.85:
				return false
		return not dolu.any(func(q: Vector3) -> bool: return Vector2(p.x - q.x, p.z - q.z).length() < ara) and _yer_bos(AYA + p)
	# Önde: ambonun iki yanı (yüzleri orta yere) ve Tolga'nın sırası
	var on_yan: Array[Vector3] = []
	var orta: Array[Vector3] = []
	for gz in range(-3, 9):
		for gx in range(-6, 7):
			var sp := Vector3(gx * 0.95 + rng.randf_range(-0.14, 0.14), 0, gz + rng.randf_range(-0.15, 0.15))
			if gz < 4:
				on_yan.append(sp)
			else:
				orta.append(sp)
	var i := 0
	for grup: Array in [[on_yan, 10], [orta, 14]]:
		var l: Array = grup[0]
		for k in range(l.size() - 1, 0, -1):
			var j := rng.randi_range(0, k)
			var tmp = l[k]
			l[k] = l[j]
			l[j] = tmp
		var kalan: int = grup[1]
		for sp: Vector3 in l:
			if kalan <= 0:
				break
			if not acik.call(sp, 0.92):
				continue
			var latin := i % 4 == 0
			var p := Person.new({"coat": ([Color("5a3a2a"), Color("3a4a5a"), Color("6a5a4a"), Color("4a3a4a")][i % 4]) if not latin else Color("2a3a6a"),
				"pants": Color("2a2a2a"), "skirt": i % 3 == 1, "hat": "berretta" if latin else "none", "hair": Color("3a2a1e"),
				"beard": i % 5 == 0, "mustache": i % 2 == 0})
			p.set_meta("gderi_tip", "latin_halk" if latin else "biz_sivil")      # G25b: kadro modeli tipi
			p.set_meta("no_talk", true)
			p.set_meta("no_chat", true)
			p.position = AYA + sp
			p.rotation.y = PI + rng.randf_range(-0.2, 0.2) if sp.z > 3.5 else atan2(-sp.x, IMP_YER.z - sp.z) + rng.randf_range(-0.15, 0.15)
			add_child(p)
			_cemaat.append(p)
			dolu.append(sp)
			kalan -= 1
			i += 1
	# Arka sıralar ve yan nefler
	var sira: Array = []
	for gz in 6:
		for gx in range(-7, 7):
			sira.append(Vector3(gx * 0.93 + 0.2 + rng.randf_range(-0.12, 0.12), 0, 9.3 + gz * 1.02 + rng.randf_range(-0.14, 0.14)))
	for k in 30:
		sira.append(Vector3((8.2 + rng.randf() * 3.6) * (-1.0 if k % 2 else 1.0), 0, rng.randf_range(-3.0, 13.0)))
	var kalabalik: Array = []
	for sp: Vector3 in sira:
		if rng.randf() < 0.1 or not acik.call(sp, 0.8):
			continue
		dolu.append(sp)
		var yon := atan2(IMP_YER.x - sp.x, IMP_YER.z - 3.0 - sp.z) + rng.randf_range(-0.16, 0.16)
		kalabalik.append([Transform3D(Basis(Vector3.UP, yon) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.94, 1.04)), AYA + sp), SIRA_HALKI[rng.randi() % SIRA_HALKI.size()]])
	Crowd.place(self, kalabalik, false, true, null, "saf")      # ayin: kimse konuşmaz
	print("AYIN cemaat=%d arka=%d" % [_cemaat.size(), kalabalik.size()])


## Burada ayakta durulur mu (sütun, ayak, korkuluk yok)
func _yer_bos(p: Vector3) -> bool:
	var sk := PhysicsShapeQueryParameters3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.34
	kap.height = 1.2
	sk.shape = kap
	sk.collision_mask = 1
	sk.exclude = [player.get_rid()]
	sk.transform = Transform3D(Basis(), p + Vector3(0, 1.15, 0))
	return get_world_3d().direct_space_state.intersect_shape(sk, 1).is_empty()


## İmparator ağır adımla durak durak yürür (tek parça uzun yolda Stage.approach hızlanır)
func _imparator_yurur(yol: Array) -> void:
	_yuruyor = true
	emperor.visible = true
	for p: Vector3 in yol:
		if not is_instance_valid(emperor) or not emperor.is_inside_tree():
			break
		await Stage.approach(emperor, AYA + p, 0.0, 1.6)
	_yuruyor = false
	if is_instance_valid(emperor) and emperor.global_position.distance_to(AYA + IMP_DISARI) < 0.6:
		emperor.visible = false


## Bakış kişiye yumuşakça döner ve onu izler; oyuncu fareyi oynatınca bırakır
var _izle_no := 0

func _izle(kim: Node3D, sure: float, boy := 1.5) -> void:
	_izle_no += 1
	var no := _izle_no
	if Stage.fast():
		player.face(kim.global_position + Vector3(0, boy, 0))
		return
	var t := 0.0
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	while t < sure and no == _izle_no and is_instance_valid(kim) and kim.is_inside_tree():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		if absf(angle_difference(player.rotation.y, y0)) > 0.02 or absf(player.camera.rotation.x - x0) > 0.02:
			return
		var dt := get_process_delta_time()
		t += dt
		var to := kim.global_position + Vector3(0, boy, 0) - player.camera.global_position
		var k := 1.0 - exp(-dt * minf(1.5 + t * 3.0, 5.0))
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), k)
		player.camera.rotation.x = lerpf(player.camera.rotation.x, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 0.6), k)
		y0 = player.rotation.y
		x0 = player.camera.rotation.x


## Saray tercümanına helallik: İmparator Frenk'e döner. Bölüm 23'te sözlerini olduğu gibi taşıdıysa teşekkür eder,
## yumuşattıysa bildiğini söyler ve affeder.
var emperor_personal := false

func _emperor_to_tolga() -> void:
	emperor.look_target = player
	player.face(emperor.global_position + Vector3(0, 1.6, 0))
	emperor.talking = true
	# "Sözlerimi yumuşattın" yalnız İmparator'un kendi cevabı değiştirildiyse (şaka eklemek ya da susmak değil)
	await hud.say("SPK_EMPEROR", "D25_K_PASS_SOFT" if GameState.flags.get("ch23_soft_emperor", false) else "D25_K_PASS")
	emperor.talking = false
	await hud.say("SPK_TOLGA", "D25_T_PASS")
	emperor.look_target = null
	GameState.pocket_use("guest_pass", "pass_25")
	emperor_personal = true


func _handoff() -> void:
	if tray:
		tray.queue_free()
		tray = null
	await hud.say("SPK_NIHAT", "D25O_N_HANDOFF")
	_outcome = "25.1" if _heard_all else "25.2"
	Siege.record(25, _photo, "SIEGE_NOTE_25O_%s" % _outcome.split(".")[1])


## 28 Mayıs akşamı, Ayasofya: son ayin. Rum ve Latin birlikte. İmparator helallik ister.
func _liturgy() -> void:
	player.frozen = true      # perde ve kart sürerken karanlıkta yürünüyor, yerine dönüş noktası kayıyordu
	_surda = false
	await hud.fade_to(1.0, 1.0)
	if tray:
		tray.queue_free()
		tray = null
	if day:
		day.queue_free()
		day = null
	if walls:
		Garrison.clear(get_tree())
		walls.queue_free()
		walls = null
	if _night:
		_night.queue_free()
		_night = null
	guards.clear()
	await get_tree().process_frame
	await GameState.kurulum_perdesi_bekle(scene_file_path, "ayasofya")      # siyah kararma altında: Ayasofya parçası baştan kurulur
	Audio.ambience("amb_church")          # Ayasofya: ayin sessizliği (kubbenin uğultusu; boşlukta konuşuluyordu)
	Audio.music("")             # ordugâh gecesinin müziği ayinde de çalıyordu
	Audio.step_surface = "stone"
	city = ByzCity.new()
	city.part = "aya"             # tek harita: Ayasofya'nın gerçek yeri (hub'ın sur tarafı kurulmaz)
	add_child(city)
	city.make_sunset()
	hud.set_fez(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 528
	# Saray tercümanı (23'te ikinci mühür) orta yolun sağında, ötekiler solunda durur; İmparator ambonun önünde cemaate döner
	var palace: bool = GameState.flags.get("pass_palace", false) and GameState.in_pocket("guest_pass")
	var yer := Vector3(2.4, 0, 6.2) if palace else Vector3(-2.6, 0, 6.2)
	# Isidore kürsünün (ambon) sağ önünde: Tolga'dan görünür, İmparator'la arasına girmez
	var isi_pos := AYA + Vector3(4.5, 0, 0.5)
	await _cemaat_kur(rng, yer, isi_pos - AYA)
	var isidore := Person.new({"coat": Color("b3262d"), "robe": Color("b3262d"), "hat": "galero", "face": "cardinal", "beard": true,
		"hair": Color("e8e8e8"), "skin": Color("e8c0a0")})
	isidore.position = isi_pos
	isidore.rotation.y = atan2(-8.5, 8.5)
	add_child(isidore)
	isidore.set_meta("no_chat", true)
	isidore.look_target = player
	# Mumluk: kum dolu tepsi, yanan ince mumlar; bir tane boş yer
	var stand := AYA + Vector3(-5.5, 0, 7.5)
	var yeni: bool = Ayasofya.Model.acik()
	if yeni:
		Ayasofya.Model.mumluk(self, stand, 9, 25)
		_mumluk_kumu(stand)
	else:
		Props.cyl(self, 0.05, 1.0, stand + Vector3(0, 0.5, 0), Color("c8a040"), Vector3.ZERO, 6)
		Props.cyl(self, 0.5, 0.08, stand + Vector3(0, 1.02, 0), Color("c8a040"), Vector3.ZERO, 16)
	for k in (0 if yeni else 9):
		var a := k * TAU / 9.0
		var cp := stand + Vector3(sin(a) * 0.35, 1.15, cos(a) * 0.35)
		Props.cyl(self, 0.012, 0.2, cp, Color("f4ecd0"), Vector3.ZERO, 5)
		Flame.mum(self, cp + Vector3(0, 0.098, 0), 0.055)
	var cl := OmniLight3D.new()
	cl.position = stand + Vector3(0, 1.5, 0)
	cl.light_color = Color("ffc070")
	cl.light_energy = 1.2
	cl.omni_range = 5.0
	add_child(cl)
	Props.interactable(self, "candle", Vector3(1.2, 1.4, 1.2), stand + Vector3(0, 1.0, 0))
	if GameState.flags.get("siege_kid", false):
		_build_marco(stand)
	emperor = Person.new({"coat": Color("5a2a6a"), "pants": Color("3a1a4a"), "hat": "stemma", "face": "emperor", "beard": true,
		"mustache": true, "hair": Color("6a6a6a"), "robe": Color("5a2a6a")})
	emperor.set_meta("no_chat", true)
	emperor.position = AYA + IMP_DISARI      # nartekste, kapının yanındaki duvarın ardında (kapının önünde tek başına bekliyordu)
	emperor.rotation.y = PI
	emperor.visible = false
	add_child(emperor)
	player.global_position = AYA + yer + Vector3(0, 0.05, 0)
	player.face(AYA + Vector3(0, 5.0, -8.0))
	await GameState.kurulum_perdesi_kapat()
	await hud.card([[tr("UI_CH25_AYA"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	await hud.fade_to(0.0, 1.5)
	Audio.sfx("church_bell", -8.0, 0.7)
	player.frozen = false                 # Nihat anlatırken Ayasofya'da yürünür; İmparator girince durulur
	var giris := AYA + yer + Vector3(0, 0.05, 0)
	await hud.say_chain([["SPK_NIHAT", "D25_N_AYA"], ["SPK_TOLGA", "D25_T_AYA"]])
	player.frozen = true
	# Cemaatin arasındaki yerine döner; İmparator'un geçeceği orta yol ve duracağı yer boş kalır
	var uzak := player.global_position - AYA
	if player.global_position.distance_to(giris) > 3.0 or (absf(uzak.x) < 1.6 and uzak.z > 1.0) or uzak.z < 4.8:
		await Stage.walk_player(player, giris, 0.0, AYA + Vector3(0, 1.6, 0.0), 8.0)
	await _cistern_neighbor()
	# İmparator narteksten girer, cemaatin arasından yürür: bakışlar kapıya döner, ilk sözünü yürürken söyler. Oyuncu
	# yerinde durur ama başını çevirebilir (giriş arkasında oluyor, kişi önünde beliriyordu)
	player.pinned = true
	player.frozen = false
	_imparator_yurur([Vector3(-0.3, 0, 18.6), Vector3(0, 0, 11.0), IMP_YER])
	_izle(emperor, 14.0)
	isidore.look_target = emperor
	Crowd.look_at_event(_cemaat, emperor, 0.0, 1.6)
	while _yuruyor and emperor.global_position.z > AYA.z + 9.5:
		await get_tree().process_frame
	emperor.set_meta("no_face_player", true)      # sözü herkese: yüzü yürürken yolunda, dururken cemaatte
	emperor.talking = true
	await hud.say_chain([["SPK_EMPEROR", "D25_K_1"]])
	while _yuruyor:
		await get_tree().process_frame
	var cemaate := Node3D.new()      # cemaate döner ve sözü bitene dek ona bakar (yavaş makinede yürüdüğü yöne, sunağa dönük kalıyordu)
	add_child(cemaate)
	cemaate.global_position = AYA + Vector3(-0.4, 1.5, 9.0)
	emperor.face_toward(cemaate.global_position)
	emperor.look_target = cemaate
	_izle(emperor, 1.4)
	emperor.talking = true
	await hud.say_chain([["SPK_EMPEROR", "D25_K_2"]])
	emperor.talking = false
	emperor.remove_meta("no_face_player")
	emperor.look_target = null
	if palace:
		player.frozen = true      # İmparator doğrudan Tolga'ya konuşur
		await _emperor_to_tolga()
		player.frozen = false
	isidore.look_target = null
	await hud.say_chain([["SPK_ISIDORE", "D25_I_1"]])
	player.pinned = false
	_mum_acik = true
	GameState.flags["met_isidore"] = true
	# Mum: isteğe bağlı. Kardinalin kim olduğu (Bölüm 26'da esir kafilesinde yeniden görülür) oyuncu yürürken anlatılır
	for c in get_children():      # surda kalan sayfalar kalkar, yenileri burada dağılır
		if c is Lore:
			remove_child(c)
			c.queue_free()
	Lore.scatter(self, "25")
	player.frozen = false
	hud.say_chain([["SPK_NIHAT", "D25_N_ISI"]])
	if player.focus_id == "candle":
		hud.set_prompt(tr("UI_PROMPT25_CANDLE"))      # sözler sürerken mumluğun başına gelmiş
	hud.set_objective(tr("UI_OBJ25_CANDLE"), stand + Vector3(0, 1.4, 0))
	var t := 0.0
	if GameState.autotest:
		_on_interact("candle")
	while (not candle_lit and t < 30.0) or hud.chain_busy():
		await get_tree().process_frame
		if candle_lit:
			hud.set_objective("")      # yakılan mum yeniden istenmez
		if not get_tree().paused:
			t += get_process_delta_time()
	player.frozen = true
	hud.set_objective("")
	hud.set_prompt("")
	if candle_lit:      # mumun başında bir an durulur (Marco yoksa tek karede geçiyordu)
		hud.bark("SPK_TOLGA", "D25_T_CANDLE", 3.0)      # Nihat'ın sözü bitmiştir (söz sürerken söylenince siliniyordu)
		await get_tree().create_timer(3.0, false).timeout
		player.frozen = true      # mumu diken el oyuncuyu serbest bırakmıştı
	if marco and candle_lit:
		# Tolga'nın mumundan sonra çocuk konuşur
		_izle(marco, 1.2, 0.8)
		marco.talking = true
		await hud.say("SPK_KID", "D25_K_CANDLE")
		marco.talking = false
		marco.emote("wave")
		_marco_spoke = true
		await hud.say("SPK_TOLGA", "D25_T_MARCO")
	# Aynı ağır adımla, cemaatin arasından kapıya yürür (16 m'yi beş saniyede alıyordu). Son sözler o yürürken söylenir
	_imparator_yurur([Vector3(0, 0, 11.0), Vector3(-0.3, 0, 18.6), IMP_DISARI])
	_izle(emperor, 6.0)
	player.frozen = false
	await hud.say_chain([["SPK_TOLGA", "D25_T_EMPEROR"], ["SPK_NIHAT", "D25_N_END"]])
	while _yuruyor and emperor.global_position.z < AYA.z + 16.5:      # kapıdan çıkmadan sayfa açılmaz
		await get_tree().process_frame
	player.frozen = true
	_outcome = "25.1" if _heard_all else "25.2"
	GameState.flags["siege_candle"] = candle_lit
	Siege.record(25, _photo, ("SIEGE_NOTE_25B_%s" if byz else "SIEGE_NOTE_25_%s") % _outcome.split(".")[1])


func _process(delta: float) -> void:
	_t += delta
	if day == null:
		return
	_place_guards(delta)
	_perde_islet(delta)
	if phase != "listen" or _yakalaniyor:
		return
	_cool = maxf(0.0, _cool - delta)
	_teslim_t = maxf(0.0, _teslim_t - delta)
	var kapida := _teslim_t > 0.0 and player.global_position.z > OTAG.z + 6.0
	if _cool <= 0.0 and not kapida and _seen():
		_caught_once()
		return
	if _cool > 0.0:
		return       # yakalanma ve karartma sürerken meclis ilerlemez (karartmada da dinleniyordu)
	var near := _at_wall()
	# Nöbetçi yaklaşırken uyarı: görüş kuralı ekranda yoktu, istem "kıpırdama" diyordu; oysa duran oyuncu yakalanıyor
	var guard_near := _nobetci_geliyor()
	# Uyarı otağın çevresinde her yerde çıkar (yalnız arkada yazıyordu)
	var cevrede := Vector2(player.global_position.x - OTAG.x, player.global_position.z - OTAG.z).length() < 15.0
	var el: String = kural.istem() if kural.istem() != "" else oy.istem() if oy.istem() != "" or not is_instance_valid(player.telsiz_yerde) else player.telsiz_yerde.istem()      # elinin altındaki iş (saklan, taşı at) önce
	hud.set_prompt(el if el != "" else tr("UI_PROMPT25_GUARD") if guard_near and cevrede and not kapida else (tr("UI_PROMPT25_LISTEN") if near else ""))
	if near and not hud.chain_busy():      # açılış sözleri sürerken meclis satırı kesilirdi
		_listen += delta
		_is_cubugu(tr("UI_CH25_LISTEN"), _listen / _listen_total)
		if _line < _council.size() and _line < _council_t.size() and _listen >= _council_t[_line]:
			hud.bark(_council_spk[_line], _council[_line], 4.2, true)
			_konusan = GOLGE_SIRA.get(_council_spk[_line], -1)
			_konusan_t = (_council_t[_line + 1] if _line + 1 < _council_t.size() else _listen_total) - _council_t[_line] - 0.4
			_karar = _council_spk[_line] == "SPK_FATIH"
			_line += 1
		if _listen >= _listen_total:
			_heard_all = true
			phase = "listened"


func _on_focus(id: String) -> void:
	match id:
		"otag_door":
			hud.set_prompt(tr("UI_PROMPT25_TRAY") if phase == "tray" else "")
		"candle":
			hud.set_prompt(tr("UI_PROMPT25_CANDLE") if _mum_acik and not candle_lit else "")
		_:
			if phase != "listen":
				hud.set_prompt("")


## Selden çekilen Marco ve annesi: mumluğun kapı tarafında, Tolga'ya dönük (cemaatin ve İmparator'un yolunun dışında).
## Bölüm 44 (Sarnıç) oynandıysa kuyusuna inilen Eudokia ayindedir, Tolga'nın yanında: sır korunduysa (44.1) fısıltıyla
## "cin" balığını anar, ağızdan kaçtıysa (44.2) yanındakine Tolga'yı "bodrumda saray var diyen tercüman" diye gösterir.
var _cistern_spoke := false


func _cistern_neighbor() -> void:
	var o44 := Siege.outcome(44)
	if o44 == "":
		return
	var e := Person.new({"coat": Color("4a4a5a"), "pants": Color("3a3028"), "robe": Color("3a3a48"), "skirt": true,
		"hat": "scarf", "scarf": Color("2a2a30"), "hair": Color("b0aca4"), "skin": Color("e0b896")})
	e.set_meta("spk", "SPK_EUDOKIA")
	e.set_meta("gderi_model", "biz_kadin")      # 44b'deki Eudokia ile aynı kadın
	var fwd := Vector3(0, 0, -0.82)      # sunağa doğru (oyuncunun baktığı yana göre orta yola düşebiliyordu)
	var side := Vector3.RIGHT
	# Sol önde (45°): İmparator ortadan, Isidoros sağdan gelir; Eudokia ikisinin görüş çizgisine girmez
	var want := player.global_position + fwd * 1.1 - side * 1.1
	var at := Person.clear_spot(get_tree(), want, e, 0.7)
	e.position = Vector3(at.x, player.global_position.y, at.z)
	add_child(e)
	e.look_target = player
	await get_tree().process_frame
	e.talking = true
	player.pinned = true      # yanı başındaki komşusunu dinlerken çevresine bakabilir
	player.frozen = false
	await hud.say_chain([["SPK_EUDOKIA", "D25_E_CISTERN_1" if o44 == "44.1" else "D25_E_CISTERN_2"]])
	e.talking = false
	_cistern_spoke = true


## Mumluğun kumu: tepsi düz altın bir tabak gibi okunuyordu, mumlar üstünde havada duruyor sanılıyordu. Engebeli kum, her
## mumun dibinde erimiş mum birikintisi ve kumdan çıkan bitmiş mum dipleri (sıra ve tohum mumluk() ile aynı).
var _mumlar: Array[Vector3] = []      # yanan mumların alevi (dünya)

func _mumluk_kumu(p: Vector3) -> void:
	preload("res://scripts/level/moloz.gd").dolgu(self, p + Vector3(0, 1.073, 0), 0.478, 0.014, Color("8f7a58"), 0, 25)      # altındaki düz kum tabağı yer yer içinden çıkıyordu
	var rn := RandomNumberGenerator.new()
	rn.seed = 25 * 7919
	var g = Ayasofya.Model.Ag.new()
	var mum := Color("e6d9b4")
	for k in 9:
		var a := TAU * (k + rn.randf_range(-0.2, 0.2)) / 9
		var u := 0.35 * (1.0 if k % 3 else 0.62)
		_mumlar.append(p + Vector3(sin(a) * u, 1.05 + rn.randf_range(0.14, 0.26) + 0.02, cos(a) * u))
		var xf := Transform3D(Basis(Vector3.UP, a * 3.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.72 + 0.09 * (k % 4))), p + Vector3(sin(a) * u, 1.072, cos(a) * u))
		g.torna("mum", xf, [Vector3(0.044, 0.0, 0), Vector3(0.040, 0.013, 0), Vector3(0.026, 0.021, 0), Vector3(0.0155, 0.034, 0), Vector3(0.012, 0.055, 0)], 12, 1.0, mum.darkened(0.06 * (k % 3)))
	for k in 7:
		var a := TAU * (k + 0.5) / 7.0 + 0.3
		var u := 0.2 + 0.2 * fposmod(k * 0.37, 1.0)
		var q := p + Vector3(sin(a) * u, 1.071, cos(a) * u)
		Ayasofya.Model.mum(g, q, 0.013, 0.028 + 0.012 * (k % 3), false)
		g.torna("mum", Transform3D(Basis.IDENTITY, q + Vector3(0, 0.004, 0)), [Vector3(0.032, 0.0, 0), Vector3(0.028, 0.012, 0), Vector3(0.0135, 0.021, 0)], 10, 1.0, mum.darkened(0.16))
	g.kur(self, "MumlukKumu", 14.0)


func _build_marco(stand: Vector3) -> void:
	var mother := Person.new({"coat": Color("6a4a5a"), "pants": Color("3a2a2a"), "skirt": true, "hat": "scarf", "scarf": Color("8a6a4a"),
		"skin": Color("f0c8a0"), "n": 2540})
	mother.set_meta("no_talk", true)
	mother.position = stand + Vector3(-1.0, 0, -0.45)
	add_child(mother)
	marco = Person.new({"coat": Color("c8603a"), "pants": Color("3a3a5a"), "hair": Color("5a3a1e"), "skin": Color("f0c8a0"), "child": true})
	marco.scale = Vector3.ONE * 0.6
	marco.set_meta("spk", "SPK_KID")
	marco.position = stand + Vector3(-0.75, 0, 0.4)
	add_child(marco)
	marco.look_target = player
	mother.look_target = player


func _on_interact(id: String) -> void:
	match id:
		"otag_door":
			if phase != "tray":
				return
			_hand_tray()
			hud.set_prompt("")
			phase = "delivered"
		"candle":
			if candle_lit or not _mum_acik:
				return
			candle_lit = true
			hud.set_prompt("")
			_mum_yak()


## Tolga ince mumu elinde yanındaki muma eğer, fitil tutuşur, kuma diker (el bir an uzanıyor, yanan mum beliriyordu)
func _mum_yak() -> void:
	var yer := AYA + Vector3(-5.5, 1.055, 7.5)      # tepsinin ortası
	if not Ayasofya.Model.acik():
		Audio.sfx("cakmak", -15.5, 1.28)
		Props.cyl(self, 0.012, 0.24, yer + Vector3(0, 0.125, 0), Color("f4ecd0"), Vector3.ZERO, 5)
		Flame.tongue(self, yer + Vector3(0, 0.235, 0), 0.05, 0.1)
		return
	if Stage.fast():
		_mum_dik(yer)
		return
	var m := Node3D.new()
	add_child(m)
	var g = Ayasofya.Model.Ag.new()
	Ayasofya.Model.mum(g, Vector3.ZERO, 0.013, 0.27, false)
	g.kur(m, "EldekiMum", 40.0)
	# En yakın yanan mum
	var c := player.camera
	var alev := yer + Vector3(0, 0.24, 0)
	var en := INF
	for q: Vector3 in _mumlar:
		var u := q.distance_to(c.global_position)
		if u < en:
			en = u
			alev = q
	var geri := (c.global_position - alev)
	geri.y = 0.0
	geri = geri.normalized()
	var egik := Basis(geri, -0.66)      # sol el yanda, mumun ucu sağa, aleve eğilir (öne eğilince yumruğun ardında kalıyordu)
	var dik := Basis.IDENTITY
	var el := func() -> Vector3: return c.global_transform * Vector3(-0.13, -0.27, -0.46)
	player.frozen = true
	var t := 0.0
	var yandi := false
	while t < 2.7:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var to := alev - c.global_position
		var k := 1.0 - exp(-get_process_delta_time() * 6.0)
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-to.x, -to.z), k)
		c.rotation.x = lerpf(c.rotation.x, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 0.6), k)
		var ucta := alev - egik * Vector3(0, 0.275, 0)      # fitili alevin içinde
		var a := smoothstep(0.35, 1.0, t)
		var b := smoothstep(1.7, 2.35, t)
		var p: Vector3 = (el.call() as Vector3).lerp(ucta, a).lerp(yer + Vector3(0, 0.10 * (1.0 - b), 0), b)
		m.global_transform = Transform3D(dik.slerp(egik, a * (1.0 - b)), p)
		player.reach_grab(p + m.global_basis.y * 0.02)
		if not yandi and t > 1.25:
			yandi = true
			Audio.sfx("tutus", -15.5, 1.28)        # fitil tutuşur
			Flame.tongue(m, Vector3(0, 0.272, 0), 0.022, 0.055)
	player.release_grab()
	player.frozen = false
	m.queue_free()
	_mum_dik(yer)


func _mum_dik(yer: Vector3) -> void:
	var g = Ayasofya.Model.Ag.new()
	Ayasofya.Model.mum(g, yer, 0.013, 0.27, true)      # mumluktaki öteki mumların aynısı
	g.kur(self, "TolgaMumu", 40.0)


# ================================================================ bölüm sonu

## Görev bitti, oyuncu ordugâhta serbest (açık dünya yolu): yan işler açılır
func _yolda_serbest(_m: Node) -> void:
	if day and not (YOL.satir().get("icerik", []) as Array).is_empty():
		day.serbest_ac(self)


func _end_chapter() -> void:
	player.frozen = true
	_yan_isler(true)
	GameState.set_outcome(25, _outcome)
	await Siege.show_page(hud, 25)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	if YOL.dugum():
		YOL.dugum().serbest.connect(_yolda_serbest, CONNECT_ONE_SHOT)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(25)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW25_TITLE")
	c.nodes = [
		{"id": "tray", "key": "FLOW25B_WALL" if byz else "FLOW25_TRAY", "pos": Vector2(0.5, 0.12)},
		{"id": "25.1", "key": "FLOW_25B_1" if byz else "FLOW_25_1", "pos": Vector2(0.3, 0.32), "outcome": true},
		{"id": "25.2", "key": "FLOW_25B_2" if byz else "FLOW_25_2", "pos": Vector2(0.7, 0.32), "outcome": true},
		{"id": "liturgy", "key": "FLOW25_LITURGY" if byz else "FLOW25O_VIGIL", "pos": Vector2(0.5, 0.52)},
		{"id": "candle", "key": "FLOW25_CANDLE", "pos": Vector2(0.5, 0.68)},
	]
	c.edges = [["tray", "25.1"], ["tray", "25.2"], ["25.1", "liturgy"], ["25.2", "liturgy"], ["liturgy", "candle"]]
	var taken_keys := ["tray", _outcome]
	if not byz:
		# Osmanlı tarafı: meclisle biter; Hasan'la ateş başı Bölüm 32o'da (bu şemada yaşanmamış bir düğüm yok)
		c.nodes = c.nodes.slice(0, 3)
		c.edges = c.edges.slice(0, 2)
	else:
		taken_keys.append("liturgy")
	for k in taken_keys:
		c.taken[k] = true
	if candle_lit:
		c.taken["candle"] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		# Bizans tarafında gizlenme yok: "Görülme: 0" yazılmaz
		tr("UI_CH26_STATS") % [Siege.page_count(), Siege.page_total()] if byz else tr("UI_CH25_STATS") % [caught, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "25.1", "caught": "25.2", "osm": "25.1", "osm_caught": "25.2", "osm_tez": "25.1"}.get(v, "25.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("25", {})
	# Bizans tarafında "caught" = ışıklar kayda geçmedi (tespit karesi çekilmez)
	var shot_ok: bool = cam != null and (cam.done or (byz and v == "caught"))
	var ok: bool = _outcome == expected and not page.is_empty() and shot_ok and (candle_lit or v.begins_with("osm"))
	if _cistern_spoke != v.begins_with("cistern"):
		printerr("AUTOTEST: Eudokia (44)=%s" % _cistern_spoke)
		ok = false
	if _marco_spoke != (v == "kid"):
		printerr("AUTOTEST: Marco=%s" % _marco_spoke)
		ok = false
	if (v == "pass") != emperor_personal:
		printerr("AUTOTEST: İmparator'un helalliği saray tercümanına=%s" % emperor_personal)
		ok = false
	# Tezkireyle iki kez görülen yamak bir kez sayılır, meclisin sonunu duyar
	if v == "osm_yan" and not (_yan_ok and _heard_all and caught == 0):
		printerr("AUTOTEST: yan yollar=%s duydu=%s yakalanma=%d" % [_yan_ok, _heard_all, caught])
		ok = false
	if v == "osm_tez" and not (tez_shown and caught == 1 and _heard_all):
		printerr("AUTOTEST: tezkire=%s yakalanma=%d duydu=%s" % [tez_shown, caught, _heard_all])
		ok = false
	if _bakis_kapali:
		printerr("AUTOTEST: mazgaldan bakınca ordugâh görünmüyor (oyuncu ilk işte kalır)")
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=25 variant=%s outcome=%s caught=%d candle=%s tezkire=%s marco=%s sur=%s" % ["PASS" if ok else "FAIL", v, _outcome,
		caught, candle_lit, tez_shown, _marco_spoke, "-" if sur == null else ("eski" if sur.eski_mi else "yeni")])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	phase = "listen"
	player.global_position = _gy(OTAG + Vector3(2.0, 0, -LISTEN_R - 0.3)) + Vector3(0, 0.05, 0)
	await get_tree().create_timer(0.8, false).timeout
	if not guards.is_empty():          # Bizans tarafında ordugâh (ve nöbetçiler) kurulmaz
		player.face(guards[0].global_position + Vector3(0, 1.4, 0))
	hud.set_chase(tr("UI_CH25_LISTEN"), 0.45)
	hud.bark("SPK_ZAGANOS", "D25_Z_1", 30.0)
	await _shot("c25_01_listen.png")
	phase = "shots"
	hud.set_chase("", 0.0)
	player.global_position = _gy(OTAG + Vector3(4.0, 0, 18.0)) + Vector3(0, 0.05, 0)
	player.face(Vector3(0.0, 4.0, 20.0))
	await _shot("c25_02_lights.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = _gy(OTAG + Vector3(10.0, 0, 22.0)) + Vector3(0, 5.0, 0)
	cv.look_at(_gy(OTAG) + Vector3(0, 4.0, 0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await _shot("c25_cover.png")
	get_tree().quit()


# ================================================================ yürüyüş ve kare kanıtı (=yuru, =kare; TAŞIMA-3, Bizans yarısı)

## =yuru: gerçek Player botu dış sur yolunda: başlangıç → nöbetçinin yanı → sur yolu boyunca 12 m (gedikten uzağa) → geri
## başlangıca (yeni sette yol 1,7 m, gedik tarafı kesik; eski 1,45 m). İleri tuşu basılı; takılma (8 sn yaklaşmama), düşme
## (dikey hız < −7 ya da sur yolu hizasından 1 m aşağı) sayılır. Satır: TASIMA25YURU bacak=… ; son: TASIMA25YURU OZET …
## =kare: oyuncunun kamerasından altı an + bütçe (her anda 4 karenin ortalama çizim çağrısı / ilkel sayısı).
var _yz25 := {"bacak": 0, "takilma": 0, "dusme": 0, "sure": 0.0, "yol": 0.0}
var _kare25_n := 0

func _yuru25() -> void:
	var kare := GameState.autotest_variant == "kare"
	Engine.time_scale = 1.0
	hud.set_fade(0.0)
	var y0 := (LandWalls.OUTER_H if sur.eski_mi else sur.dis_yol_y()) + 0.05
	var z0 := 14.9 if sur.eski_mi else sur.dis_yol_z()
	var bas := Vector3(-9.2 if sur.eski_mi else sur.mazgal_x(YOL_OYUNCU_X), y0, z0)
	player.global_position = bas
	player.face(Vector3(10.0, 6.0, 300.0) + sur.ova_ofs())
	player.show_remote(true)
	for i in 10:
		await get_tree().physics_frame
	var nob := Vector3(-7.4 if sur.eski_mi else sur.mazgal_x(YOL_NOBETCI_X), y0, z0)
	var uzak := Vector3(bas.x - 12.0, y0, z0)
	print("TASIMA25YURU set=%s bas=%s nobetci=%s uzak=%s yol_en=%s" % ["eski" if sur.eski_mi else "yeni", bas, nob, uzak, "1,45" if sur.eski_mi else "1,7"])
	if kare:
		await _kare25("acilis_ordugah")
		player.face(nob + Vector3(0, 1.5, 0))
		await _kare25("nobetci")
		player.face(Vector3(0.0, 8.0, 330.0) + sur.ova_ofs())
		await _kare25("tespit_ordugah")
		player.face(uzak + Vector3(-6.0, 1.0, 0))
		await _kare25("sur_yolu_boyunca")
		player.face(Vector3(bas.x + 4.0, 0.5, 6.0))
		await _kare25("peribolos_asagi")
		player.global_position = Vector3(bas.x + 3.0, y0, z0)
		player.face(Vector3(0.0, y0 - 1.0, z0))
		await _kare25("gedik_sur_yolundan")
		print("TASIMA25KARE BITTI")
		get_tree().quit(0)
		return
	player.frozen = false
	await _yb25("bas_nobetci", nob + Vector3(-0.9, 0, 0), y0)
	await _yb25("nobetci_uzak", uzak, y0)
	await _yb25("uzak_bas", bas, y0)
	print("TASIMA25YURU OZET set=%s bacak=%d takilma=%d dusme=%d sure=%.1f yol=%.1f" % ["eski" if sur.eski_mi else "yeni",
		_yz25["bacak"], _yz25["takilma"], _yz25["dusme"], _yz25["sure"], _yz25["yol"]])
	get_tree().quit(0)


func _yb25(ad: String, to: Vector3, y0: float) -> void:
	var t := 0.0
	var yol := 0.0
	var son := player.global_position
	var takil := 0
	var dus := 0
	var best := 1e9
	var iz := 0.0
	while t < 40.0:
		player.face(Vector3(to.x, player.global_position.y + 1.4, to.z))
		Input.action_press("move_forward")
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var p := player.global_position
		yol += Vector2(p.x - son.x, p.z - son.z).length()
		son = p
		if player.velocity.y < -7.0 or p.y < y0 - 1.0:
			dus += 1
			break
		var dd := Vector2(p.x - to.x, p.z - to.z).length()
		if dd < best - 0.3:
			best = dd
			iz = t
		if dd < 0.5:
			break
		if t - iz > 8.0:
			takil += 1
			break
	Input.action_release("move_forward")
	for k in 4:
		await get_tree().physics_frame
	_yz25["bacak"] += 1
	_yz25["takilma"] += takil
	_yz25["dusme"] += dus
	_yz25["sure"] += t
	_yz25["yol"] += yol
	print("TASIMA25YURU bacak=%s sure=%.1f yol=%.1f takilma=%d dusme=%d son=%s" % [ad, t, yol, takil, dus, player.global_position.snapped(Vector3.ONE * 0.1)])


func _kare25(ad: String) -> void:
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	for k in 4:
		await get_tree().process_frame
	var dc := 0.0
	var pr := 0.0
	for k in 4:
		await RenderingServer.frame_post_draw
		dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_kare25_n += 1
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare25_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	print("TASIMA25KARE %s oyuncu=%s cizim=%.0f ilkel=%.0f sur=%s" % [f.get_file(), player.global_position.snapped(Vector3.ONE * 0.1),
		dc / 4.0, pr / 4.0, "eski" if sur.eski_mi else "yeni"])

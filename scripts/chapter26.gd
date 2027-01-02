extends Node3D
## Bölüm 26 — Şafak (Tolga · 29 Mayıs 1453). docs/SIEGE.md §3. Perde IV'ün son bölümü ve kapanışı.
##
## Gece 01.30'da son hücum üç dalga halinde gelir (Barbaro, Kritovoulos): azaplar, Anadolu askeri, yeniçeriler.
## Tolga Mesoteichion'da Giustiniani'nin adamlarına yardım eder:
##   1. dalga: okçulara ok demeti taşır · 2. dalga: Urban'ın topu barikatı yıkar, Tolga yeniden örer (top uyarısı) ·
##   3. dalga: Giustiniani yaralanır; Tolga poterna yolundaki fıçıları çeker, adamları onu gemiye taşır.
## Burçta sancak (Ulubatlı Hasan; uzaktan, saygıyla), İmparator'un son görüntüsü (arkası dönük, dumana yürür).
## Öğleden sonra Fatih Ayasofya'ya girer, taşa zarar veren bir askeri durdurur. Son kare: çekilir ya da çekilmez.
## Kapanış (Çarşamba): Nihat dosyayı imzalar; ofiste müdür hafta sonunu sorar.
##   3. dalgada, şafak: gediğin ağzında bir tüfekçi Giustiniani'ye nişan alır. ⏱ Tolga uyarır ya da susar (tespit).
##   Perde II'de İmparator'un güvenini kazanan Tolga (Direniş ≥ 1) uyarırsa, ya da powerbank "zırh ısıtıcısı" komutanın
##   omzundaysa, Giustiniani vurulmaz: hücum püskürtülür, şehir o sabah düşmez (26.3; Siege.resolve → W10/W11/W12).
##   26.1 Son kare çekildi · 26.2 Son kare çekilmedi ("bazı şeyler tanıkla kaydedilir") · 26.3 Hücum püskürtüldü
##   Bölüm 21'deki sorguda sözüne güvenilen lağımcıbaşı Kasım (siege21_talk) şehir düşünce serbesttir: tezkire
##   yoksa Isidoros'u kafileden o çıkarır. Bölüm 25'te yakılan mum (siege_candle) öğleden sonra Ayasofya'da hâlâ yanar.
##   10H'de "sağ omzunuza dikkat edin" dendiyse (giust_warned) Giustiniani bunu anar (_WARNED replikleri).
##   Dallanma v3: 25'te otağın arkasında meclis sonuna kadar dinlendiyse (25.1) Tolga hücumun sırasını Giustiniani'ye
##   söyler: ilk dalga azaplardır, merdiven dibine yağ ilk dalgaya dökülür, merdivenden bir azap az çıkar. Nöbetçiye
##   yakalanıp sonu kaçırdıysa (25.2) söyleyecek bir şeyi yoktur; iki azap çıkar.
##   --autotest[=nophoto|hold|hold_box|hold23|hold3|warn_notrust|lighter|isidore|kasim|candle|council_ok|council_bad]   (varsayılan: 26.1)

const DEVIR := preload("res://scripts/combat/devir.gd")
const SavasAlani := preload("res://scripts/level/savas_alani.gd")
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const IcMerdiven := preload("res://scripts/level/ic_merdiven.gd")
const HendekMerdiveni := preload("res://scripts/level/hendek_merdiveni.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const SiraylaAc := preload("res://scripts/veri/sirayla_ac.gd")
const Tirman := preload("res://scripts/npc/climb_anim.gd")
const Yigilma := preload("res://scripts/npc/yigilma.gd")
## TAŞIMA-8: Bölüm 26 yeni Mesoteikhion surunda (SurSet/SurSetSahne). Geri dönüş: `--eskisur` ya da `--eskisur=26`, ya
## da bu sabit true. 26o bu dosyadan türer ve kendi _ready'sinde eski seti kurar: `sur` varsayılanı ESKİ bağdaştırıcıdır
## (bütün sorguları LandWalls sabitlerinin aynısı), 26o'nun yolu bit bit aynı kalır.
const ESKI_SUR := false
var sur: SurSet = SurSet.eski()
## Set noktaları (eski değerler; yeni sette _yeni_yerler değiştirir). Eskiden sabitti.
var WELL := LandWalls.DEPOT + Vector3(-4.2, 0.0, 1.6)
var POSTERN := Vector3(LandWalls.DEPOT.x + 3.5, 0.0, LandWalls.INNER_Z1 + 0.6)
var BLOCKS := [Vector3(12.6, 0.0, 3.2), Vector3(14.6, 0.0, 2.2)]
var BANNER_TOWER := Vector3(16.0, LandWalls.OUTER_H + 3.0, LandWalls.OUTER_Z1 + 1.0)
const AYA := Vector3(-14.0, 0.0, -82.0)

var walls: LandWalls
var city: ByzCity
var player: Player
var hud: Hud
var giust: Person
var assault: Assault
var emperor: Person
var bearers: Array[Person] = []
var defenders: Array[Person] = []
var fight: WallFight
var chaos: SiegeChaos
var attackers: Array[Node3D] = []
var ladders: Array[Node3D] = []
const HucumAni := preload("res://scripts/level/hucum_ani.gd")
var hucum: Node3D
var banner: Node3D
var fatih: Person
var axeman: Node3D
var phase := "intro"
var gun_shots := 0
var gunner_shots := 0
var gunner_dodged := 0
var gun_hits := 0
var _gun_missed := 0
var _outcome := ""
var water := 0
var repaired := 0
var carrying := ""
var _carry: Node3D
const Yuk := preload("res://scripts/level/elde_yuk.gd")
const KumasBoya := preload("res://scripts/npc/kumas_boya.gd")
const ISIDOROS_KUMAS := Color(0.27, 0.22, 0.175)      # yıpranmış boz kahverengi (27'deki giysiyle aynı)
var _cleared := 0
var _gun_t := 99.0
var _warn := false
var _knocks := 0
## Sürekli bekçinin aralığı (sn) ve bir önceki bakışta iç içe görülen çiftler (_kamera_bekci)
const BEKCI_ARA := 0.4
var _bekci_onceki := {}
var _photo := ""
var cam: TespitCam
var _t := 0.0
var _fx_t := 0.0
## Savunanların merdiveni: peribolostan dış surun yoluna (oyuncu kararmayla ışınlanmaz, kendisi çıkar ve iner). Eski sette yok.
var ic_merdiven: Ladder
## Merdivenin dibinde ok bekleyen sur okçusu. Üçüncü demet ona ya da gediğe verilir: verilen yerin dövüşüne bir düşman az gelir.
var _sur_okcu: Person
var ok_yeri := ""                  # "gedik" | "sur" | "bos" (oyuncu oyalandı, okçular kendileri aldı)
var _nisancilar: Array = []        # bizim okçular (gedik ve sur)
var _tepe_okculari: Array = []     # gediğin tepesine çıkan azap okçular: [kişi, nişancı]
var _bos_t := 0.0                  # oyuncunun iş yapmadan geçirdiği süre
const SurNobeti := preload("res://scripts/combat/sur_nobeti.gd")
var nobet: Node                    # gedikten dışarı çıkana azapların karşılığı
var _yenik_n := 0                  # dışarıda kaç kez yenildi (her birinde kolundan içeri alınır)
var gec_kaldi := 0                 # oyalanınca dövüşe fazladan gelenler
var _yukler: Array[String] = []    # 2. dalgada barikata konanlar (gülle toprağı yutar, fıçıyı ve kalası dağıtır)
var dagilan := 0
var _dusenler: Array[Node3D] = []  # okla düşen saldıranlar (sonraki dalgada kaldırılır)
var _yol_ac := false               # poterna fıçıları ancak komutan vurulunca çekilir


func _ready() -> void:
	GameState.snapshot(26)
	_apply_autotest_setup()
	_kamera_bekci.call_deferred()
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(false)
	hud.set_signal(0)
	sur = SurSet.sec("26", ESKI_SUR)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.ic_poterna = true            # Giustiniani'nin taşındığı kapı iç surda (eski setle aynı hikâye)
		ss.romanos_kanat = true         # karar 11-A: iç kapı (Sultan'ın girişi) Romanos'ta
		ss.govde_gorunur = true         # sur yolunun korkuluğu düellocu için görünür duvar (kenardan düşüş)
		walls = ss
		_yeni_yerler()
	walls.assault_mode = true
	add_child(walls)
	SavasAlani.hendek.call_deferred(walls)
	if not sur.eski_mi:
		# ok sandığından (x −4,6) gediğe giden yol çitin ortasından geçer; boydan boya kapalıyken yük gediğe götürülemiyordu
		(walls as SurSetSahne).cit_gecidi(Vector2(-3.7, -1.7))
	walls.set_repair(LandWalls.STAGES)
	# Dalga arasında gedikten çıkan, surdan aşağı atlayan savunucu: azaplar üstüne yürür, dövüşür; yenilirse gedikteki yerine çekilir
	nobet = SurNobeti.tak(self, player, hud, {"taraf": "O",
		"icerde": func(p: Vector3) -> bool: return p.z > (sur.moloz_sirti().z if not sur.eski_mi else LandWalls.OUTER_Z1 + 2.0) + 2.4 and p.y < (sur.dis_yol_y() if not sur.eski_mi else LandWalls.OUTER_H) - 1.0,
		"musait": func() -> bool: return phase in ["wave1", "wave2", "wave3"], "izler": func() -> Array: return attackers,
		"disari": _azaplarin_biraktigi})
	if not GameState.autotest and get_script().resource_path.ends_with("chapter26.gd"):
		hud._studio.prewarm.call_deferred(["SPK_LOOKOUT"])      # gözcünün konuşma kartı: ilk dalga koparken kuruluyor, o kare 60 ms uzuyordu
	# HIZ 44: hücumda ve düellolarda ilk kez görünenler
	preload("res://scripts/npc/g_deri.gd").on_yukle(["asker_yeniceri_kirmizi", "osm_sarikli_er", "azap3a", "azap3b", "azap3c", "sipahi", "biz_mizrakci", "biz_muhafiz"], ["sword", "spathion", "bow", "shield_osm", "shield_biz"])
	_build_walls_scene()
	if GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]:
		_t8_yuru()
		return
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## Dışarıda yenilen Tolga'yı azaplar gediğin dış yamacına bırakır; oradan iki savunan kolundan içeri alır (_process). Barikat
## kapalıysa eskisi gibi içeride açılır.
func _azaplarin_biraktigi() -> Vector3:
	if sur.eski_mi:
		return LandWalls.BREACH + Vector3(0, 0.05, -5.0)
	if Gecit.gecilir(walls):
		return Gecit.dis_yamac(sur) + Vector3(0, 0.05, 0)
	return Person.clear_spot(get_tree(), sur.on_rubble(sur.gedik_onu()), null, 0.8) + Vector3(0, 0.05, 0)


## Dışarıdaki Tolga'yı almaya giden savunanlar: okçular (2, 4) yerinde kalır; önce Leon. Kılıçları o ara kında
func _cagri_ayar() -> Dictionary:
	var er: Array = []
	for i: int in [3, 1, 0, 5]:
		if i < defenders.size() and is_instance_valid(defenders[i]) and not defenders[i] in bearers:
			er.append(defenders[i])
	return {"nobet": nobet, "erler": er, "hazirla": func(e: Node3D, gider: bool) -> void:
		var d := e as Person
		if gider:
			d.set_meta("kilici_vardi", d.has_meta("armed"))
			_kilici_birak(d)
		elif d.has_meta("kilici_vardi"):
			if d.get_meta("kilici_vardi") and not d.has_meta("armed"):
				BattleExtras.kilic_ver(d)
			d.remove_meta("kilici_vardi")}


## Bölümün kendi sahnesi ya da dalgası başlamadan Tolga içeride olur: "Gediğe dön"; dönmezse iki savunan getirir
func _iceri_gel() -> void:
	if not sur.eski_mi and not GameState.autotest:
		await Gecit.iceri_bekle(self, player, hud, sur, walls, _cagri_ayar())


## Bölümün dövüşü sürerken dışarının nöbeti susar (iki düello üst üste binmesin)
func _nobet_ver(on: bool) -> void:
	if is_instance_valid(nobet):
		nobet.set("enabled", on)


## TAŞIMA-8: yeni setin set noktaları (bölüm çerçevesi: gedik x 0, peribolos y 0, dış surun iç yüzü z 14).
##   Ok sandığı: eski yeri (gediğin +x yanı, x 6,8) yeni sette iç kulenin gövdesine düşer (x 0,2–9,2, eteğiyle −2,8–12,2;
##   z ≤ 8): gediğin −x yanında, deponun (x −14…−6) ile iç kule eteğinin arasında, gedik teslim yerine ≈ 7 m (eski 10 m).
##   Poterna: iç surun peribolos yüzünde (SurOyun.ic_poterna; gediğin +x yanı, iç kule eteğinin dışı); fıçılar önünde,
##   kapı kanadının tam önünde (kanat peribolosa açılır: fıçılar durdukça açılamaz; orada etek kurulmaz, zemin düz). Sancak: gediğe en yakın kurulu dış kule (x ≈ 35,4; eski ±16'nın karşılığı).
func _yeni_yerler() -> void:
	WELL = Vector3(-4.6, 0.0, 5.6)
	POSTERN = sur.ic_poterna() + Vector3(0.0, 0.0, 0.6)
	# (26 Aralık: kapının 3 m önünde, açıkta duruyorlardı; oyuncu yanlarından geçip kapıya varıyor, hedef hâlâ "çek" diyordu)
	BLOCKS = [POSTERN + Vector3(0.47, 0.0, 0.35), POSTERN + Vector3(-0.47, 0.0, 0.35)]
	var tx := INF
	for x: float in sur.dis_kuleler_kurulu():
		if absf(x) < absf(tx):
			tx = x
	BANNER_TOWER = sur.dis_kule_tepe(tx) + Vector3(0.0, 0.0, -0.6)


## TAŞIMA-8: gedik dövüşünden sonra dinlenen dost düellocular savunucu sırasının ve onarım ekibinin içinde kalmasın
## (yeni sette sıra moloz yamacının hemen önünde: VISAUDIT overlap, kasim/nophoto): kalabalıksa en yakın boş, katısız
## yere (Unclip.spread). Eski sette yapılmaz (davranış aynı).
func _dostlari_dagit() -> void:
	if sur.eski_mi:
		return
	# TAŞIMA-8D: dövüş son vuruşun öldürme kamerası sürerken bitebilir; kamera kadrajı kapatanları (savunucu sırası,
	# onarımcı, dost düellocu) o süre gizler. Unclip.spread gizliyi saymaz: dostu gizli savunucunun dibine koyuyor, kamera
	# bitip herkes görünür olunca ikisi iç içe kalıyordu (VISAUDIT overlap SPK_DEFENDER|Duelist, 8D tanı izi). Oyuncunun
	# kamerası dönene (gizlenenler geri gelene) kadar beklenir; çağıran beklemez (akışın süresi aynı).
	var t := 0.0
	while t < 6.0 and is_inside_tree() and get_viewport().get_camera_3d() != player.camera:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
	await get_tree().process_frame
	if not is_inside_tree():
		return
	for n in get_children():
		var d := n as Duelist
		if d and d.visible and d.team == 0 and d.global_position.distance_to(sur.gedik()) < 14.0:
			Unclip.spread(d, 0.6)


## TAŞIMA-8D: öldürme kamerası (Duel finisher) kadrajı kapatanları (savunucu sırası, onarımcı, yedek bölük) o süre gizler;
## gizliyken yürüyenler (düellocu, yerinde adım atan) onları görmez (Unclip gizliyi saymaz), yerlerine adım atar; kamera
## bitip gizlenenler geri gelince ikisi iç içe kalıyordu (VISAUDIT overlap WallFight{chop}|Duelist, SPK_DEFENDER|Duelist;
## 8D tanı izi: onarımcı k 366–370 gizli, dost düellocu 3,5 → 2,55). Kamera oyuncuya her döndüğünde oyuncunun çevresinde
## iç içe ayakta duran çiftlerin yürüyeni (düellocu; yoksa yerinde durmayan) boş yere ayrılır.
##
## Sürekli bekçi (0,4 sn'de bir, oyuncunun kamerası açıkken): olaya bağlı bekçiler aradakini kaçırıyordu. Tam paket
## council_ok: dövüşten sonra dost düellocu yedek bölüğün arka köşesindeki askerin içinde kaldı (VISAUDIT overlap
## Squad|Duelist (−15,6; 0; 5,5): gediğe 15 m, _dostlari_dagit'in 14 m'sinin dışında; bölüğün sık nizamında
## Unclip.spread'in 1,4 m'si boş yer bulamıyordu). 6 tekrarın birinde, öldürme kamerasından sonra dost düellocu gediğin
## toprak setinin 10 cm içindeydi (VISAUDIT insolid … Asama>Toprak_GedikSet_Carp). İki ardışık bakışta iç içe duran çift
## ayrılır (yanından geçen bir an çakışır, sayılmaz; denetim 1 sn ister); görünen bir katının içindeki düellocu dışarı alınır.
func _kamera_bekci() -> void:
	var onceki := true
	var sure := 0.0
	while is_inside_tree():
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		if player == null or not is_instance_valid(player):
			continue
		var simdi := get_viewport().get_camera_3d() == player.camera
		if simdi and not onceki:
			await get_tree().process_frame      # gizlenenler bir kare içinde geri gelir
			while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
				await get_tree().process_frame
			_ic_ice_ayir()
		onceki = simdi
		sure += get_process_delta_time()
		if sure >= BEKCI_ARA:
			sure = 0.0
			if simdi and is_inside_tree():
				_ic_ice_ayir(true)
				_katidan_cikar()


## Görünen bir katının (gedik seti, siper, sandık) içinde kalan dost/düşman düellocu en yakın boş, katısız yere alınır.
func _katidan_cikar() -> void:
	var pp := player.global_position
	for n in get_children():
		var d: Duelist = n as Duelist if is_instance_valid(n) else null
		if d == null or not is_instance_valid(d) or d.is_queued_for_deletion() or not d.is_visible_in_tree() or not d.alive():
			continue
		if bool(d.get("_falling")) or not (d.get("_climb") as Dictionary).is_empty() or d.global_position.distance_to(pp) > 36.0:
			continue
		if not Unclip.in_solid(d, d.global_position, 0.16):
			continue
		var once := d.global_position
		if _bosa_al(d):
			d.set("_dodge_to", Vector3.INF)
			if GameState.autotest:
				print("BEKCI26 katidan at=%s -> %s" % [once.snapped(Vector3.ONE * 0.1), d.global_position.snapped(Vector3.ONE * 0.1)])


## Düellocu için boş yer: halkalar 0,35–2,5 m, zemini 0,6 m içinde, katısız (0,2) ve kalabalıksız (0,45). Unclip.spread'in
## 1,4 m'si sık nizamdaki bölüğün içinde yetmiyordu.
func _bosa_al(who: Node3D) -> bool:
	var p := who.global_position
	var a0 := float(who.get_instance_id() % 628) * 0.01
	for ring: float in [0.35, 0.6, 0.9, 1.2, 1.6, 2.0, 2.5]:
		for k in 12:
			var a := a0 + k * TAU / 12.0
			var c := p + Vector3(sin(a), 0, cos(a)) * ring
			var fy := Unclip.floor_y(who, c, 0.6, 1.0)
			if is_nan(fy) or absf(fy - p.y) > 0.6:
				continue
			c.y = fy
			if Unclip.in_solid(who, c, 0.2) or Unclip.crowded(who, c, 0.45):
				continue
			who.global_position = c
			return true
	return false


func _ic_ice_ayir(kalici := false) -> void:
	var pp := player.global_position
	var menzil := 36.0 if kalici else 30.0
	var who: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var p := n as Node3D
		# HIZ: en ucuz ve en çok eleyen denetim (uzaklık) başta
		if p == null or p.global_position.distance_to(pp) >= menzil or not p.is_visible_in_tree() or p in who or p.has_meta("corpse") or p.has_meta("no_audit") or Unclip.lying(p):
			continue
		# denetimin (Hud._crowd_audit) saydıkları: ayakta, binmemiş, oturmayan
		if p is Soldier and (p as Soldier).pose != "stand":
			continue
		var act := str(p.get("activity")) if p.get("activity") != null else ""
		if act.begins_with("sit") or act in ["row", "ride", "swim"]:
			continue
		var at := false
		var q: Node = p.get_parent()
		while q != null and q != self:
			if q is Horse:
				at = true
				break
			q = q.get_parent()
		if not at:
			who.append(p)
	# kalici (sürekli bekçi): yalnız bir önceki bakışta da iç içe olan çift ayrılır
	var simdi := {}
	# HIZ A12: yerler bir kez okunur; itilenin yeri itilince tazelenir (çift sırası aynı)
	var yer := PackedVector3Array()
	for w in who:
		yer.append(w.global_position)
	for i in who.size():
		for j in range(i + 1, who.size()):
			var fx := yer[i].x - yer[j].x
			if fx > 0.41 or fx < -0.41:
				continue
			var a := who[i]
			var b := who[j]
			if not is_instance_valid(a) or not is_instance_valid(b) or a == b:
				continue
			var d := Vector2(yer[i].x - yer[j].x, yer[i].z - yer[j].z).length()
			if d >= 0.4 or absf(yer[i].y - yer[j].y) > 0.6:
				continue
			if kalici:
				var key := "%d_%d" % [mini(a.get_instance_id(), b.get_instance_id()), maxi(a.get_instance_id(), b.get_instance_id())]
				simdi[key] = true
				if not _bekci_onceki.has(key):
					continue
			if _eve_dondur(a, b):
				print("BEKCI26 ayir eve a=%s b=%s d=%.2f" % [a.get_parent().name, b.get_parent().name, d])
				_yerleri_oku(who, yer)
				continue
			var m := _ayrilan(a, b)
			if m != null:
				print("BEKCI26 ayir%s a=%s b=%s d=%.2f" % [" surekli" if kalici else "", a.get_parent().name, b.get_parent().name, d])
				# Düellocu sık nizamdaki bölüğün içinde: Unclip.spread'in 1,4 m'si yetmiyordu, daha geniş arar
				if not Unclip.spread(m, 0.6) and m is Duelist:
					_bosa_al(m)
				_yerleri_oku(who, yer)
	if kalici:
		_bekci_onceki = simdi


func _yerleri_oku(who: Array[Node3D], yer: PackedVector3Array) -> void:
	for i in who.size():
		if is_instance_valid(who[i]):
			yer[i] = who[i].global_position


## Gizlenip yeniden görünen (Melee.rally: ayaklandırılan asker dövüş boyunca gizli, dönüşte evinde görünür; Duel öldürme
## kamerası: kadrajı kapatan gizli): gizliyken komşusu (reserve_loop yerinde adımı, düellocu) onu saymadan yerine girmiş
## olabilir (VISAUDIT overlap Squad{crouch}|Squad{crouch} (−20,1; 0; 5,1), isidore: RALLY'nin hemen ardında). Göründüğü
## andan 0,5 sn sonra yanında hâlâ iç içe ayakta duran varsa ayrılır (yanından geçen, evine koşan geçicidir; denetim 1 sn ister).
func _gorunce_ayir(p: Person) -> void:
	if is_instance_valid(p) and p.is_inside_tree() and p.is_visible_in_tree():
		get_tree().create_timer(0.5, false).timeout.connect(_yakin_ayir.bind(p))


func _yakin_ayir(p: Person) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree() or not p.is_visible_in_tree() or Unclip.lying(p):
		return
	var gp := p.global_position
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var o := n as Node3D
		if o == null or o == p or not o.is_visible_in_tree() or o.has_meta("corpse") or o.has_meta("no_audit") or Unclip.lying(o):
			continue
		if o is Soldier and (o as Soldier).pose != "stand":
			continue
		var op := o.global_position
		if Vector2(op.x - gp.x, op.z - gp.z).length() >= 0.4 or absf(op.y - gp.y) > 0.6:
			continue
		var dd := Vector2(op.x - gp.x, op.z - gp.z).length()
		if _eve_dondur(p, o):
			print("BEKCI26 gorunce eve a=%s b=%s d=%.2f" % [p.get_parent().name, o.get_parent().name, dd])
			return
		var m := _ayrilan(p, o)
		if m != null:
			print("BEKCI26 gorunce a=%s b=%s d=%.2f" % [p.get_parent().name, o.get_parent().name, dd])
			Unclip.spread(m, 0.6)
		return


## Yedek bölük askeri (reserve_loop) iç içe kaldıysa, evinden (reserve_loop._home) uzaklaşmış olanı evine geri koyar.
## Bölük 1,1 × 1,2 m sık nizamda dizili: Unclip.spread 1,4 m içinde 0,6 m boş yer bulamıyor, iki asker iç içe kalıyordu
## (birleşik doğrulama, 26 =hold_box ×11'de 2: "BEKCI26 gorunce d=0.19" ardından "VISAUDIT overlap Squad|Squad"; ayaklanıp
## dönen askerin evine, o gizliyken komşusu yerinde adımla girmişti). Evler arası en az ≈0,66 m: ikisi evindeyken iç içe değil.
func _eve_dondur(a: Node3D, b: Node3D) -> bool:
	var en: Node3D = null
	var en_rl: Node = null
	var en_d := 0.15
	for o: Node3D in [a, b]:
		var rl := _yedek_dongu(o)
		if rl == null:
			continue
		var h: Vector3 = rl.get("_home")
		if h == Vector3.INF:
			continue
		var d := Vector2(o.position.x - h.x, o.position.z - h.z).length()
		if d > en_d:
			en_d = d
			en = o
			en_rl = rl
	if en == null:
		return false
	var tw = en_rl.get("_shift")
	if tw is Tween and (tw as Tween).is_running():
		(tw as Tween).kill()
	var h: Vector3 = en_rl.get("_home")
	en.position = Vector3(h.x, en.position.y, h.z)
	return true


func _yedek_dongu(o: Node3D) -> Node:
	for c in o.get_children():
		if c.get("group") is Dictionary and c.get("officer") != null and c.get("_home") != null:
			return c
	return null


## İç içe çiftten yer değiştirecek olan: düellocu (yürüyen); yoksa yerinde durması istenmeyen (no_yield değil)
func _ayrilan(a: Node3D, b: Node3D) -> Node3D:
	for o: Node3D in [a, b]:
		if o.get_parent() is Duelist:
			return o.get_parent() as Node3D
	for o: Node3D in [a, b]:
		if not o.has_meta("no_yield") and o != giust and o != emperor:
			return o
	return null


## TAŞIMA-8: x'e en yakın dış sur mazgal açıklığı (dişlerin arası; SurOyun.mazgallar), kacin'daki x'lerden 2,1 m ve
## kurulmuş merdivenlerden 4 m uzak; yoksa x. Eski sette x.
func _acikliga(x: float, kacin: Array) -> float:
	if sur.eski_mi:
		return x
	var adaylar: Array = []
	for mz: Dictionary in sur.a.mazgallar("dis"):
		var mx: float = (mz["ayak"]["yerel"] as Vector3).x + sur.ofs.x
		if absf(mx - x) < 2.0 and sur.dis_yol_bos(mx):
			adaylar.append(mx)
	adaylar.sort_custom(func(p: float, q: float): return absf(p - x) < absf(q - x))
	for mx: float in adaylar:
		var ok := true
		for k: float in kacin:
			if absf(mx - k) < 2.1:
				ok = false
		for l: Node3D in ladders:
			if absf(mx - l.position.x) < 4.0:
				ok = false
		if ok:
			return mx
	return x


## Eski setin gedik çevresindeki peribolos noktası (LandWalls.BREACH'e göre ofset) → bu setin aynı yeri. Yeni sette gediğin
## önü (teslim yeri; eski BREACH + (0, 0, −3,4) = z 11,6 ↔ yeni SurSet.gedik_onu z 10,8) hizalanır: savunucu sırası,
## komutan ve onarım ekibi dış surun iç yüzüne eskisi kadar uzak durur.
func _gp(off: Vector3) -> Vector3:
	if sur.eski_mi:
		return LandWalls.BREACH + off
	return Vector3(off.x, off.y, sur.gedik_onu().z + 3.4 + off.z)


## İmparator'un gediğe yürümeden önce durduğu yer (eski BREACH + (3, 0, −9)). Yeni sette o nokta iç kulenin eteğinde;
## oyuncu o anda poternada (x 13): İmparator iç kulenin önünde, poternadan görünür yerde (−4; 6,8'de kulenin ardında
## kalıyordu: VISAUDIT hidden D26_K_LAST).
func _imparator_yeri() -> Vector3:
	return LandWalls.BREACH + Vector3(3.0, 0, -9.0) if sur.eski_mi else Vector3(8.0, 0.0, 9.4)


## Yeni sette yaralı komutanı poternaya taşıma yolunun ara noktaları: iç kulenin (x −2,8…12,2, z ≤ 8 eteğiyle) önünden
## dolanır, sonra poternaya iner (doğrudan çizgi kulenin içinden geçiyordu). Yol savunucu sırasından (z 11,2–11,5) 2 m
## uzakta: önce sıradan geri çekilir (z 9,2 iken öndeki taşıyıcı sıranın içinden geçiyordu: VISAUDIT overlap). Kapıya
## fıçıların sol yanından iner (fıçılar sağa, +x'e yuvarlanır). Eski: [].
func _tasima_yolu() -> Array:
	if sur.eski_mi:
		return []
	return [Vector3(-3.4, 0.0, 9.0), Vector3(POSTERN.x - 1.4, 0.0, 9.0)]


## Son ara nokta (yoksa INF)
func _tasima_ara() -> Vector3:
	var y := _tasima_yolu()
	return Vector3.INF if y.is_empty() else y[y.size() - 1]


## Çekilen fıçının yuvarlanma yönü: eski +z (surdan uzağa); yeni kapının iki yanına, sur boyunca (taşıma yolu kapıya karşıdan gelir)
func _yuvarla(i := 0) -> Vector3:
	return Vector3(0, 0, 1) if sur.eski_mi else (Vector3(1, 0, 0.35) if i == 0 else Vector3(-1, 0, 0.35))


## İşaret kapıyı değil, henüz çekilmemiş fıçıyı gösterir
func _engel_yeri() -> Vector3:
	for i in BLOCKS.size():
		var b := get_node_or_null("Block%d" % i) as Node3D
		if b and not b.has_meta("moved"):
			return b.global_position + Vector3(0, 1.1, 0)
	return POSTERN + Vector3(0, 1.2, 0)


func _build_walls_scene() -> void:
	giust = Person.new({"face": "giustiniani", "coat": Color("8a8e96"), "pants": Color("3a3a40"), "hat": "condottiero",
		"beard": true, "skin": Color("e0b08a")})
	giust.position = sur.on_rubble(_gp(Vector3(-4.2, 0, -3.0)))     # savunucu sırasının ve taşıyıcı şeritlerinin dışında
	giust.set_meta("no_yield", true)     # komutan yerinde durur (itilip siperin arkasına geçmesin)
	add_child(giust)
	giust.look_target = player
	_giust_yer = giust.position
	_gedik_bak = Node3D.new()
	add_child(_gedik_bak)
	_gedik_bak.global_position = sur.gedik() + Vector3(0, 1.4, 0)
	# 10H'de omzuna yerleştirilen ısınan kutu (powerbank) burada da omzunda ("kutu kararır" görünmeyen kutuya düşüyordu)
	if GameState.flags.get("giust_armored", false):
		_heater = Props.box(giust, Vector3(0.12, 0.04, 0.07), Vector3(-0.2, 1.43, 0.04), Color("2b2f3a"))
	for i in 6:
		var d := Person.new({"coat": [Color("7a2a24"), Color("5a6a7a"), Color("8a8e96")][i % 3], "pants": Color("3a2a22"), "hat": "helm",
			"beard": i % 2 == 0, "mustache": true})
		# 18 Nisan huruçundan (36.1) sağ dönen Leon son gece sıradadır: altı savunucudan biri odur (sayı aynı)
		if i == LEON_SIRA and Siege.outcome(36) == "36.1":
			d = Person.new({"coat": Color("5a6a7a"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": false})
			_leon = d
		d.set_meta("no_talk", true)
		d.set_meta("spk", "SPK_LEON" if d == _leon else "SPK_DEFENDER")   # "Komutan vuruldu!", "Gemiye!": kartta yanındaki savunucu
		d.set_meta("no_yield", true)     # sırada yerinde durur: geçenler itip Giustiniani'nin önüne, yamacın içine sokmasın
		# Barikatın (toprak tabya) arkasında: eskiden tabyanın içinde, beline kadar toprağa gömülü duruyorlardı
		d.position = sur.on_rubble(_gp(Vector3(-3.2 + i * 1.3, 0, -2.7 - (i % 2) * 0.35)))
		d.rotation.y = 0.0
		add_child(d)
		defenders.append(d)
		if d == _leon:
			d.look_target = player
	# Ok deposu: açık sandık ve üst üste ok demetleri (29 Mayıs gecesi gedikteki okçuların oku tükeniyordu; demetler
	# buradan alınıp okçulara taşınır). Etkileşim adı eskisi gibi "well".
	# 0.99.137: gerçek sandık modeli (açık kapak, içi ok dolu; KUTU YASAĞI: eskiden düz kahverengi kutu ve kara çizgi).
	# Çarpışma görünmez kutu, modelin ölçüsünde. Demetler: beşi sandığın yanında yığın (alt sırada üç, üstte iki, yuvalarına
	# oturur), üçü öbür uçta ikinci yığın. Model yoksa eski sandık ve dizilim (yandakiler kapağa yaslı, temren yerde).
	var dr := Blades.DEMET_R
	var eg := 0.3
	var sandik := GModel.koy(self, "esya_ok_sandigi", WELL, 0.0, {"uyum": "boy", "boy": 0.55, "kat": "ahsap", "gomme": 0.02})
	if sandik != null:
		Props.solid_model(sandik, 1.0)
		# Sandığın dış hattı kalkar: demetler, mızraklar ve karakter modelleriyle tek görsel dil (Fable ikinci tur)
		for n: Node in (sandik.find_children("*", "MeshInstance3D", true, false) if sandik != null else []):
			var gm := n as MeshInstance3D
			for si in gm.mesh.get_surface_count():
				var sm := gm.get_surface_override_material(si) as BaseMaterial3D
				if sm != null and sm.next_pass != null:
					sm = sm.duplicate() as BaseMaterial3D
					sm.next_pass = null
					gm.set_surface_override_material(si, sm)
		# Ölçü (katalog kutusu 1,0 × 0,514 × 0,447, boy 0,55'e ölçekli): kulplar dahil uç x 0,534
		var ux := 0.534
		for k in 5:
			var bd := BattleExtras.arrow_bundle(self)
			var ust := k >= 3
			var z := (float(k) - 1.0) * dr * 2.0 if not ust else (float(k) - 3.5) * dr * 2.0
			var y := dr + (dr * sqrt(3.0) if ust else 0.0)
			bd.position = WELL + Vector3(-ux - 0.1 - 0.48, y, z)
			bd.rotation = Vector3(0, PI * 0.5, k * 1.3)      # tümü sandığa dönük; kendi ekseninde döndürülür (aynı görünmesin)
		# Öbür uçta üç demetlik ikinci yığın (altta iki, üstte bir; uçlar sandığa dönük). Sandığın gövdesi alçak (kenar
		# 0,255 m, kalkık kapak 0,53): uca yaslanan demetin ağırlık merkezi dayanağın üstünde kalıp içeri devrilirdi
		for k in 3:
			var bd := BattleExtras.arrow_bundle(self)
			var ust := k == 2
			bd.position = WELL + Vector3(ux + 0.1 + 0.48, dr + (dr * sqrt(3.0) if ust else 0.0), 0.0 if ust else (k * 2.0 - 1.0) * dr)
			bd.rotation = Vector3(0, -PI * 0.5, k * 2.1)
	else:
		Props.solid(self, Vector3(1.2, 0.6, 0.8), WELL + Vector3(0, 0.3, 0), Color("6a4a2c"))      # sandığın içinden yürünmesin
		Props.box(self, Vector3(1.24, 0.06, 0.84), WELL + Vector3(0, 0.62, 0), Color("4a3422"))
		for k in 5:
			var bd := BattleExtras.arrow_bundle(self)
			bd.position = WELL + Vector3(-0.4 + (k % 3) * 0.4, 0.65 + dr + floorf(k / 3.0) * dr * 2.0, 0.0)
			bd.rotation = Vector3(0, 0.1 * k, 0)
		var yas := Basis(Vector3(0, 0, -1), Vector3(cos(eg), sin(eg), 0), Vector3(sin(eg), -cos(eg), 0))
		var my := 0.48 * cos(eg)
		var mx := 0.62 + dr / cos(eg) + (0.65 - my) * tan(eg)
		for k in 3:
			var bd := BattleExtras.arrow_bundle(self)
			bd.transform = Transform3D(yas, WELL + Vector3(mx, my, -0.28 + k * 0.28))
	Props.interactable(self, "well", Vector3(1.8, 1.6, 1.8), WELL + Vector3(0.2, 0.8, 0))
	# Poterna yolunu kapatan fıçılar (3. dalgada çekilir)
	for i in BLOCKS.size():
		var b := Node3D.new()
		b.name = "Block%d" % i
		b.position = BLOCKS[i]
		add_child(b)
		Props.cyl(b, 0.42, 1.0, Vector3(0, 0.5, 0), Color("6a4a2c"), Vector3.ZERO, 10)
		Props.cyl(b, 0.43, 0.06, Vector3(0, 0.85, 0), Color("3a3634"), Vector3.ZERO, 10)
		var s := Props.solid(b, Vector3(0.9, 1.0, 0.9), Vector3(0, 0.5, 0), Color.WHITE)
		s.get_child(0).visible = false
		Props.interactable(b, "block_%d" % i, Vector3(1.3, 2.1, 1.3), Vector3(0, 1.05, 0))      # dibinde duran, karşıya bakan oyuncu da tutar
	# Dış surun önüne dayanan merdivenler (hücumda görünür)
	# Dış sur kulelerinin (x ±13.5–18.5) ve gediğin kırık kenarının (x ±6.5) dışında (eskiden biri kulenin, biri
	# gediğin içindeydi)
	var lx := [-10.5, 9.5, -24.0, 22.0, 28.0]
	if sur.eski_mi:
		for i in 5:
			var l := Ladder.new(9.0, 16.0)
			l.position = Vector3(lx[i], 0, LandWalls.OUTER_Z1 + 2.6)
			l.visible = false
			add_child(l)
			ladders.append(l)
	else:
		# Yeni sette (karar 8-A: sayı aynı, aralık geniş): bağdaştırıcının dayama kuralıyla gediğin İKİ yanına, kule,
		# poterna ve geçitlerden uzak; eski sıra korunur (ilki gediğin solundaki: 1. dalgada oyuncu onun başına çıkar)
		# merdiven başı sur yolundaki stauroma fıçılarına dayanmasın (x −10,5'teki dizinin içine iniyordu: kare an_03)
		var st := sur.stauroma_xs(walls)
		if GameState.autotest:
			print("TASIMA8 stauroma=%s" % [st])
		# ve kazanların (±8,6) başına (eskide merdiven kazandan 1,9 m ötedeydi)
		var yer: Array = sur.hucum_merdivenleri(lx, 40.0, st + [-8.6, 8.6])
		var kalan: Array = yer.duplicate()
		for i in 5:
			var en := 0
			for k in kalan.size():
				if absf(float(kalan[k]["x"]) - float(lx[i])) < absf(float(kalan[en]["x"]) - float(lx[i])):
					en = k
			var m: Dictionary = kalan[en]
			kalan.remove_at(en)
			# Merdivenin tepesi bir mazgal AÇIKLIĞINA dayanır: dişin önündeki merdivenden çıkan azap dişin tepesine çıkıp
			# düşüyordu (hold_lose: 1. dalga 75 sn sınıra dayandı). Fıçı/kazan kaçınması ve merdiven aralığı korunur.
			m = sur.merdiven_dayama(_acikliga(float(m["x"]), st + [-8.6, 8.6]))
			var ay: Vector3 = m["ayak"]
			var tp: Vector3 = m["tepe"]
			var boy := ay.distance_to(tp)
			var l := Ladder.new(boy, rad_to_deg(asin((ay.z - tp.z) / boy)))
			l.position = ay
			l.visible = false
			add_child(l)
			ladders.append(l)
		if get_script().resource_path.ends_with("chapter26.gd"):      # gedikten çıkıp hendeğe düşen Tolga geri çıkabilsin (azapların getirdiği merdivenler)
			HendekMerdiveni.kur(self, sur, [-16.0, 16.0], "sur")      # dolgunun yamacından uzakta (±8,6'da toprağın içinde kalıyordu)
	# Surların önündeki hücum: ova boyunca sancaklı ordu, sura koşan dalgalar, merdivenlerde tırmananlar,
	# ateş eden bataryalar (Bizans tarafından, surdan görülür). Oyuncunun alanı surların içi.
	if assault == null and get_script().resource_path.ends_with("chapter26.gd"):
		assault = Assault.new()
		assault.icten = true
		if not sur.eski_mi:
			assault.sur = sur
			# dekor merdivenleri bölümün beş merdiveninin üstüne düşmesin (11,79 ↔ 12,0 gibi iki merdiven iç içeydi)
			assault.merdiven_kacin = ladders.map(func(l): return l.position.x)
		# yeni sette ordu ova kaydırmasıyla aynı yerde dursun (Bölüm 0 ve 20 gibi): ilk saf hendeğin kıyısında duruyordu
		assault.keep = Rect2(-40.0, -10.0, 80.0, 36.0) if sur.eski_mi else Rect2(-40.0, -10.0, 80.0, 36.0 + sur.ova_ofs().z)
		assault.live_span = 30.0
		assault.intensity = 1.5        # son hücum: ova baştan başa koşan asker (eskiden çevre boş görünüyordu)
		add_child(assault)
		assault.build()
		if not sur.eski_mi:
			var on := Vector3(0, sur.ova_y(), sur.hendek_z1() + 8.0)
			hucum = HucumAni.kur(self, {"ordu": assault, "oyuncu": player, "zemin": sur.zemin_y, "muzik": "walls_night", "dalga": [3, 3, 7],
				"merdiven_vurus": 1, "ses_yer": on, "sarsinti": 0.35})
			hucum.bekle()      # ilk dalgaya dek ova saf saf bekler
		# Surda canlı savunanlar (gediğin iki yanında; sancağın çıkacağı burç boş), peribolosta yedek bölükler
		# Sur yolu dolu (her iki savunanın arasında mazgala eğilen, dürten, taş atan) ve iç surun üstü de (eskiden boştu)
		if sur.eski_mi:
			Garrison.land_walls(self, [Vector2(13.0, 19.0), Vector2(-10.4, -6.8), Vector2(6.8, 10.4)], [Vector2(-30.0, 30.0)], [], 26, 46.0, true, true, true)
		else:
			# Boş kalan aralıklar: kazanlar ve merdiven başları (eski: ±6,8…10,4 kazan ve el merdiveni)
			var bos: Array = [Vector2(-12.6, -6.8), Vector2(6.8, 13.8)]
			for l in ladders:
				bos.append(Vector2(l.position.x - 1.4, l.position.x + 1.4))
			var ix := _ic_merdiven_x()
			bos.append(Vector2(ix - 1.2, ix + 1.2))
			# Şafakta tüfekle çıkılacak basamağın mazgalı: orada eğilen savunan vardı, oyuncu onun gövdesinin içinde duruyor,
			# dört atış boyunca ekranı miğferi ve yüzü dolduruyordu
			_tufek_yeri = _tufek_x(ix)
			bos.append(Vector2(_tufek_yeri - 1.5, _tufek_yeri + 1.5))
			_ic_merdiven_kur(ix)
			Garrison.land_walls(self, bos, [Vector2(-30.0, 30.0)], [], 26, 46.0, true, true, true, sur)
		# Gediğin iki yanında kaynar yağ kazanları; peribolosta gediği ayakta tutan onarım ekibi
		fight = WallFight.new()
		if not sur.eski_mi:
			fight.sur = sur
		add_child(fight)
		for sx: float in [-1.0, 1.0]:
			fight.add_cauldron(Vector3(sx * 8.6, sur.dis_yol_y(), sur.dis_yol_z()), 2640 + int(sx))
		if sur.eski_mi:
			fight.add_carriers(sur.depo() + Vector3(-2.6, 0, 2.6), sur.gedik_onu(), 4, 2650)
		else:
			# Şerit doğuşun 1,8 m önünden, varış gediğin sağından: taşıyıcılar açılışta oyuncunun yüzünün dibinden geçiyor, ok
			# verirken önünü kapatıyordu
			fight.add_carriers(sur.depo() + Vector3(-2.6, 0, 3.9), sur.gedik_onu() + Vector3(2.6, 0, -0.4), 3, 2650)
			# Dost Niko son gece de taşıyıcıdır (sayı aynı: birinin yerine)
			if GameState.flags.get("niko_friend", false) and GameState.flags.get("siege_side", "B") != "O":
				fight.swap_carrier(2, Person.new({"face": "niko", "coat": Color("8a2b22"), "pants": Color("4a3a2a"), "hair": Color("2a1e14"),
					"hat": "helm", "mustache": true, "beard": true, "skin": Color("d9a07a")}), "plank").set_meta("spk", "SPK_NIKO")
		# yeni sette barikatın dibinde (savunucu sırasının 1 m önü): sıranın içinde duran çekiççinin yanına dinlenen dost
		# düellocu geliyordu (VISAUDIT overlap, nophoto)
		fight.add_builders(_gp(Vector3(0, 0, -2.6)) if sur.eski_mi else sur.gedik_onu() + Vector3(0, 0, 1.6), 2, 2660)
		# yeni sette peribolosun ortasında (z 6,6 / 5,4 sıraları): z 8'de ön sıra 3. şeridin (z 9,6) koşanlarına değiyor,
		# itilen iki asker iç içe kalıyordu (VISAUDIT overlap, hold23)
		var bolukler: Array = [
			Garrison.squad(self, Vector3(-18.0, 0, 8.0) if sur.eski_mi else Vector3(-18.0, 0, 6.6), 5, 2, 0.0, 2610, "spear_shield", true),
			Garrison.squad(self, Vector3(22.5, 0, 9.0) if sur.eski_mi else Vector3(24.0, 0, 7.4), 4, 2, 0.0, 2620, "spear_shield", true)]
		# Gerçek savaş (Bölüm 0'daki gibi): kalkanını başına kaldırıp koşanlar, ok yiyip devrilenler, yerde yatanlar,
		# enkaz; oyuncunun ok deposu–gedik yolunu ve poterna fıçılarını kesmeyen şeritlerde
		var serit: Array = [[Vector3(-17.5, 0, 2.4), Vector3(3.0, 0, 2.4), 1.4, 9, 5, 0], [Vector3(9.0, 0, 12.6), Vector3(26, 0, 12.6), 1.2, 8, 4, 0],
				[Vector3(-26, 0, 12.6), Vector3(-6.5, 0, 12.6), 1.2, 8, 4, 0],
				# Peribolosun iki ucu: yedekler gediğe koşar, yaralılar geri taşınır. x=±32'deki ara duvarın geçidinden
				# (z 5-8,6) ortadan geçerler: eskiden geçidin kenarından (z 4,8) geçen taşıyıcı duvarın içine giriyordu
				[Vector3(-37, 0, 6.8), Vector3(-24, 0, 6.6), 1.6, 5, 3, 0], [Vector3(26, 0, 6.6), Vector3(38, 0, 6.8), 1.6, 5, 3, 0]]
		if not sur.eski_mi:
			# Yeni peribolos z 2,4–10,6 (iki surun dibindeki eteklerin arası), x −25…44; iç kule (x −2,8…12,2, z ≤ 8) gediğin
			# arkasında: şeritler kulenin iki yanında ve önünde; poterna fıçılarının önü boş
			# (deponun yığınları x −14,1…−6, z 3,1–5,7: sol şerit deponun solunda biter)
			serit = [[Vector3(-25.0, 0, 3.2), Vector3(-15.6, 0, 3.2), 1.2, 6, 4, 0], [Vector3(16.0, 0, 9.6), Vector3(30, 0, 9.6), 1.2, 8, 4, 0],
				# (doğuş (−9,6; 7,2) ile komutan arasındaki görüş çizgisine girmesin: x −8,5'te bitince ucundaki koşan
				# "D26_G_LADDER"da komutanı örtüyordu, VISAUDIT personhidden)
				[Vector3(-24.5, 0, 9.6), Vector3(-11.4, 0, 9.6), 1.2, 7, 4, 0],
				# TAŞIMA-8D: dördüncü şerit z 5,4–5,6 (en 1,6: z 4,7–6,3) ikinci yedek bölüğün (24; 7,4) arka sırasının (z 6,2)
				# içinden geçiyordu: koşanlar askerleri itiyor, iki asker iç içe kalıyordu (VISAUDIT overlap Squad|Squad
				# (24,6; 0; 6,0), hold_box). Bölüğün güneyinde, arka sıradan 1,5 m (itme erimi 0,7 + yerinde adım payı); batı
				# ucu poterna fıçılarının yuvarlandığı yerin (17,95; 3,2) ötesinde
				[Vector3(21.0, 0, 3.6), Vector3(31.0, 0, 3.6), 1.2, 5, 3, 0], [Vector3(32.0, 0, 6.6), Vector3(43.0, 0, 6.8), 1.6, 5, 3, 0]]
		for lane: Array in serit:
			var bx := BattleExtras.new()
			add_child(bx)
			bx.assault = assault
			bx.hit_every = 2.2
			bx.populate(lane[0], lane[1], lane[2], lane[3], lane[4], lane[5], 2600 + int(lane[0].x))
		# Sur içi kargaşa: peribolosta koşuşan yedekler, kaçan halk, yaralısının başına çökenler, kalkanın altına sinenler,
		# dua edenler (eskiden sur içi boştu: "savunan çok az, kaos kargaşa olması gerekmez mi"). Gediğin arkası (barikat,
		# Giustiniani), ok deposu, poterna, merdiven ayakları ve İmparator'un gediğe yürüyeceği yol boş kalır.
		chaos = SiegeChaos.new()
		if not sur.eski_mi:
			chaos.sur = sur
		chaos.player = player
		chaos.area = Rect2(-44.0, 1.4, 88.0, 10.6)
		chaos.static_clear_x = 12.0
		chaos.bells = true
		chaos.avoid = [[Vector3(0, 0, sur.dis_sur_z0()), 5.4], [WELL, 2.4], [POSTERN, 2.2], [BLOCKS[0], 1.5], [BLOCKS[1], 1.5], [sur.depo(), 3.0],
			[Vector3(-8.0, 0, 12.2), 1.8], [Vector3(8.0, 0, 12.2), 1.8], [_imparator_yeri(), 2.2], [Vector3(1.6, 0, 9.5), 1.8],
			[sur.dogus(), 1.8]]
		if not sur.eski_mi:
			# Giustiniani'yi poternaya taşıma yolu (iç kulenin önünden dolanır) boş kalır
			var ty := _tasima_yolu()
			chaos.avoid_lines = [[_gp(Vector3(-4.2, 0, -3.0)), ty[0], 1.6], [ty[0], ty[1], 1.6], [ty[1], POSTERN, 1.6]]
			for bi in BLOCKS.size():
				chaos.avoid.append([BLOCKS[bi] + _yuvarla(bi) * 2.6, 1.5])
			# TAŞIMA-8D: yedek bölüklerin askerleri. Kargaşada koşanların yolu bir insandan yalnız 0,6 m uzak tutuluyordu;
			# yürüyen (Person._clear_way) 0,7 m'deki ayaktakini yana iter: bölüğün içinden geçenler askerleri evinden
			# itiyor, itilen asker şeridin koşanlarınca daha da itiliyor (8D tanı izi: asker z 5,4 → 3,65), iki asker iç
			# içe kalıyordu (VISAUDIT overlap Squad|Squad). Her askerin çevresi (itme erimi 0,7 + yerinde adım 0,4 + pay)
			# yolsuz; bölüğün önünde ve ardında peribolosun geçişi açık kalır.
			for bk: Node3D in bolukler:
				for m in bk.get_children():
					if m is Node3D:
						chaos.avoid.append([(m as Node3D).global_position if (m as Node3D).is_inside_tree() else bk.position + (m as Node3D).position, 1.3])
		add_child(chaos)
		# TAŞIMA-8D: gizlenip geri gelenler (dövüşte ayaklandırılan yedek asker, öldürme kamerasının gizlediği savunucu,
		# onarımcı) yeniden göründüğü anda yanında iç içe kalan varsa ayrılır (_gorunce_ayir)
		var izle: Array = defenders.duplicate()
		for bk: Node3D in bolukler:
			izle.append_array(bk.get_children())
		for c: Dictionary in fight.crew:
			izle.append(c["node"])
		izle.append_array(fight.builders)
		for n in izle:
			if n is Person:
				(n as Person).visibility_changed.connect(_gorunce_ayir.bind(n))
	# Burçtaki sancak (Ulubatlı Hasan): başta görünmez, 3. dalgada yükselir
	banner = Node3D.new()
	banner.position = BANNER_TOWER + Vector3(0, -4.0, 0)
	banner.visible = false
	add_child(banner)
	Props.cyl(banner, 0.05, 4.0, Vector3(0, 2.0, 0), Color("5a3e26"), Vector3.ZERO, 5)
	# TUR-13: setin kumaş bayrağı (ince çift yüzlü, direk kenarı sabit, rüzgârda dalgalanır; eski: 4 cm'lik düz kutu levha).
	# Aynı ölçü (1,8 × 1,2 m, üst kenar direğin 3,9 m'sinde), aynı renk; yükselişi banner düğümüyle (tween) aynı.
	preload("res://scripts/world/ist/kumas.gd").bayrak(banner, Vector3(0, 3.9, 0.03), Vector3.BACK, 1.8, 1.2, Color("b3262d"), [], 8, "Sancak").set_meta("flag", true)
	emperor = Person.new({"coat": Color("5a2a6a"), "pants": Color("3a1a4a"), "hat": "stemma", "face": "emperor", "beard": true,
		"mustache": true, "hair": Color("6a6a6a"), "robe": Color("5a2a6a")})
	emperor.visible = false
	add_child(emperor)


# ================================================================ akış

## Stage.approach için zemin: gedik yamacında moloz yüzeyi.
func _rubble_y(x: float, z: float) -> float:
	return sur.on_rubble(Vector3(x, 0.0, z)).y


func _run() -> void:
	hud.set_fade(1.0)
	_basa_koy()      # yükleme perdesi altında: oyun nereden açılıyorsa orada ne görünecekse perde kalkmadan hazırlanır
	_dalga_hazirla(_dalga_sayisi(1), 1)
	await hud.card([[tr("UI_CH26_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH26_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	_basa_koy()
	player.show_remote(true)             # Tolga'nın eli açık (ok demeti, çakmak, tezkire elsiz duruyordu)
	_capture_mouse()
	await hud.fade_to(0.0, 1.2)
	# Komutan gedikten Tolga'yı karşılamaya iner, "Hazır ol" deyip yerine döner (15 m öteden konuşuyordu; SAYDIST)
	var g_post := giust.global_position
	Stage.approach(giust, player.global_position, 2.2, 2.4, Vector3.ZERO, _rubble_y)
	await hud.say("SPK_NIHAT", "D26_N_01")
	# Yalnız Nihat'ın sözü donuk dinlenir; gerisini yürürken duyar (açılış ve ilk emir boyunca ~43 sn yerine mıhlıydı)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ26_WALK"), sur.gedik_onu() + Vector3(0, 1.4, 0))
	await _zincir([["SPK_TOLGA", "D26_T_01"]])
	await Stage.settle(giust)
	await _zincir([["SPK_GIUST", "D26_G_01"]])
	Stage.approach(giust, g_post, 0.0, 2.0, Vector3.ZERO, _rubble_y)
	await _council_memory()
	await _wave1()
	await _wave2()
	await _wave3()
	if _outcome != "26.3":
		await _aya()
	await _end_chapter()


func _basa_koy() -> void:
	player.global_position = sur.dogus()
	player.face(giust.global_position + Vector3(0, 1.5, 0))


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	var f := GameState.flags
	var o := GameState.chapter_outcomes
	match GameState.autotest_variant:
		"hold", "hold23", "hold3", "hold_lose":
			f["siege_side"] = "B"
			f["direnc"] = 1
			if GameState.autotest_variant == "hold23":
				o[23] = "23.2"
			if GameState.autotest_variant == "hold3":
				o[20] = "20.2"
				o[21] = "21.1"
				o[22] = "22.1"
		"hold_box":
			f["siege_side"] = "B"
			f["direnc"] = 2
			f["giust_armored"] = true
		"warn_notrust":
			f["siege_side"] = "B"
			f["direnc"] = 0
		"lighter":
			# 6b'de Giustiniani çakmağı aldı ("Ama alırım."), kitabı da okudu; çantada yer var
			f["given"] = {"lighter": "giustiniani", "book": "giustiniani"}
			GameState.bag.erase("lighter")
			GameState.bag.erase("book")
			if GameState.bag.size() >= GameState.BAG_MAX:
				GameState.bag.pop_back()        # kuşatmanın sonunda çantada bir göz boş
		"isidore":
			# 12'de Fatih'in verdiği tezkire cepte: esir kafilesindeki Isidoros'u çıkarır
			GameState.pocket_add("tezkire", "tezkire_12")
		"kasim":
			# 21'deki sorguda Kasım Tolga'nın sözüne güvenip konuştu; tezkire yok
			f["siege21_talk"] = "talk"
			f["giust_warned"] = true           # 10H: "Sağ omzunuza dikkat edin"
		"candle":
			f["siege_candle"] = true           # 25: son ayinde mum yakıldı
		"council_ok", "council_bad":
			f["siege_side"] = "B"
			o[25] = "25.2" if GameState.autotest_variant == "council_bad" else "25.1"


func _dalga_sayisi(n: int) -> int:
	return 6 + n * 5


func _wave_start(n: int) -> void:
	# Gece ilerledikçe doğu ağarır (dalgalar boyunca kademe kademe; şafak üçüncü dalgada): eskiden gece gece kalıp
	# 3. dalgada bir anda sabah oluyordu
	if n < 3 and walls:
		walls.dawn_to([0.0, 0.12, 0.38][n], 110.0)
	Audio.sfx("crowd_camp", 0.0, 0.8 + n * 0.1)
	# Yeni dalganın merdivenleri ovadan kalkıp vuruşta sura dayanır (bir karede beliriyorlardı)
	var yeni: Array = []
	for i in ladders.size():
		if i < n + 2 and not ladders[i].visible and hucum:
			yeni.append(ladders[i])
		else:
			ladders[i].visible = i < n + 2
	if hucum:
		hucum.basla({"duzey": mini(n, 2), "merdiven": yeni})
	else:
		Audio.intensity(mini(n, 2), "walls_night")
	_spawn_attackers(_dalga_sayisi(n), n)
	hud.bark("SPK_LOOKOUT", "D26_L_WAVE_%d" % n, 3.5)
	_pour_loop("wave%d" % n)


## Dalga sürerken kazanlar sırayla sur dibine kaynar yağ döker (merdiven dipleri ve gedik önü); saldıranlar tutuşur.
func _pour_loop(wave: String) -> void:
	if fight == null or fight.cauldrons.is_empty():
		return
	await get_tree().create_timer(2.0, false).timeout
	var k := 0
	_arrow_loop(wave)
	while is_inside_tree() and phase == wave and is_instance_valid(fight):
		var d: Dictionary = fight.cauldrons[k % fight.cauldrons.size()]
		# Kızgın yağ tehlikesine ayrılmış kazan (OilHazard, 26o) bu sıraya girmez: uyarı geldiğinde dolu olmalı
		var n := 0
		while bool(d.get("ayrik", false)) and n < fight.cauldrons.size():
			k += 1
			n += 1
			d = fight.cauldrons[k % fight.cauldrons.size()]
		var px := (d["pos"] as Vector3).x + randf_range(-1.0, 1.0)
		if bool(d.get("ayrik", false)):
			pass
		elif sur.eski_mi:
			fight.pour(d, Vector3(px, 0.0, 18.0), 2)
		else:
			# sur dibi: dış yüzün 1,4 m önü, terasta (eski z 18 = dış yüz 16 + 2)
			fight.pour(d, Vector3(px, sur.teras_y(), sur.dis_sur_z1() + 1.4), 2)
		if assault:
			# Surun boyunca bir yerden (hendek, karşı set, ovanın başı): eskiden hep gediğin önünde aynı yere düşüyordu
			if sur.eski_mi:
				assault.volley(Vector3(randf_range(-34.0, 34.0), 0, randf_range(21.0, 33.0)), 6.0, 18)
			else:
				var vx := randf_range(-34.0, 34.0)
				var vz := randf_range(sur.dis_sur_z1() + 3.0, sur.hendek_z1() - 2.0)
				assault.volley(Vector3(vx, sur.zemin_y(vx, vz), vz), 6.0, 18)
		k += 1
		await get_tree().create_timer(randf_range(3.5, 5.5), false).timeout


## Karşı yağmur: Osmanlı okçuları ovadan sura ve gediğe atar (oklar sur yoluna, siperlere, moloza saplanır).
## Oyuncunun üstüne değil, çevresine: savaşın ortasında olunduğu duyulsun.
func _arrow_loop(wave: String) -> void:
	await get_tree().create_timer(1.2, false).timeout
	while is_inside_tree() and phase == wave and assault:
		var x := randf_range(-30.0, 30.0)
		if absf(x - player.global_position.x) < 4.0:
			x += 8.0 * signf(x - player.global_position.x + 0.01)
		var on_wall := absf(x - sur.gedik().x) > sur.gedik_en() * 0.5 + 1.0
		if on_wall and not sur.eski_mi:
			x = sur.dis_yol_x(x)          # kule ve basamakları değil, sur yolu
		var zb := 13.0 if sur.eski_mi else sur.dis_sur_z0() - 1.0
		var to := Vector3(x, sur.dis_yol_y() if on_wall else sur.on_rubble(Vector3(x, 0, zb)).y, sur.dis_yol_z() if on_wall else zb)
		assault.volley(to, 3.0, 14, true)
		await get_tree().create_timer(randf_range(2.5, 4.5), false).timeout


func _spawn_attackers(count: int, wave: int) -> void:
	for a in attackers + _dusenler:
		a.queue_free()
	attackers.clear()
	_dusenler.clear()
	var hazir: Array[Soldier] = []
	if _hazir_dalga == wave:
		hazir = _hazir
	else:
		for s in _hazir:
			s.queue_free()
	_hazir = []
	_hazir_dalga = 0          # hâlâ kuruluyorsa durur, eksiği burada tamamlanır
	for i in count:
		attackers.append(hazir[i] if i < hazir.size() else _saldiran(count, wave, i))
	SiraylaAc.ac(attackers)


## HIZ: dalganın askerleri dalga başlamadan (kararmış ekranda ya da konuşma sürerken), `ara` karede bir, gizli kurulur;
## _spawn_attackers onları art arda karelerde gösterir (21 asker perde açıldıktan sonra tek karede kuruluyordu). `attackers`a
## girmedikleri için yürümezler; modelini giyenin (GDeri ilk işlemesinde giydirir) işlemesi de gösterilene dek durur.
var _hazir: Array[Soldier] = []
var _hazir_dalga := 0

func _dalga_hazirla(count: int, wave: int, ara := 1) -> void:
	for s in _hazir:          # kullanılmadan kalmış başka dalga
		s.queue_free()
	_hazir = []
	_hazir_dalga = wave
	await get_tree().process_frame      # kare başında kurulan asker o karede işlenir (modelini giyer), sonraki kare başında durur
	while _hazir_dalga == wave and _hazir.size() < count:
		var s := _saldiran(count, wave, _hazir.size())
		s.visible = false
		_hazir.append(s)
		for k in ara:
			await get_tree().process_frame
		if _hazir_dalga == wave and is_instance_valid(s):
			s.process_mode = Node.PROCESS_MODE_DISABLED


func _saldiran(count: int, wave: int, i: int) -> Soldier:
	var coat: Color = [Color("8a6a4a"), Color("6a4a3a"), Color("2f5fa8")][wave - 1]
	var s := Soldier.new(coat, "stand", "bork" if wave == 3 else "turban")
	# Kendi şeridinde (hepsi hendekte z 24'te durur: rastgele x'te ikisi aynı yere varıp iç içe duruyordu)
	s.position = Vector3(lerpf(-16.0, 20.0, (i + 0.5) / count) + randf_range(-0.5, 0.5), 0, randf_range(40, 70)) + sur.ova_ofs()
	if not sur.eski_mi:
		s.position.y = sur.zemin_y(s.position.x, s.position.z)
	s.rotation.y = PI
	add_child(s)
	_saldiran_yeri(s)
	return s


## 26o yerini kalabalığa göre seçer
func _saldiran_yeri(_s: Soldier) -> void:
	pass


## Çantada kolonya ya da bant varsa Tolga yaraya onu kullanabilir (eşya kullanımı: eskiden yalnız seyrediliyordu).
func _treat_wound() -> void:
	var opts: Array = []
	var ids: Array = []
	for id in ["cologne", "tape"]:
		if GameState.has_item(id):
			opts.append("UI_C26_WOUND_" + id.to_upper())
			ids.append(id)
	if ids.is_empty():
		return
	opts.append("UI_C26_WOUND_NONE")
	var c := await hud.choose(opts, 0.0, 0)
	if c < 0 or c >= ids.size():
		return
	var id: String = ids[c]
	if not GameState.spend(id, "giust_wound_26"):
		return
	player.duck(0.6, 1.6)                     # yanına eğilir
	player.hold_now(id, 2.0)
	player.hand_gesture("reach")
	Audio.sfx("bant" if id == "tape" else "yudum", -3.5, 1.07)
	GameState.flags["giust_treated"] = id
	await hud.say("SPK_GIUST", "D26_G_WOUND_" + id.to_upper())


## Yatan komutanın göğsü (dir: ayaktan başa)
func _gogsu(dir: Vector3) -> Vector3:
	var g := _carry_at + dir * 0.45
	var fy := _visible_floor(g)
	return Vector3(g.x, (g.y if is_nan(fy) else fy) + 0.25, g.z)


## Yarayı saran göğsünün yanındadır: yüzü ve yarası önünde (ayak ucunda dururken konuşan komutan kadrajın dışında kalıyordu)
func _basucuna_gec(dir: Vector3) -> void:
	var g := _gogsu(dir)
	var yan := dir.cross(Vector3.UP).normalized()
	if (player.global_position - g).dot(yan) < 0.0:
		yan = -yan
	for s: float in [1.0, -1.0]:
		var p := g + yan * s * 1.0 - dir * 0.25
		p.y = _visible_floor(p)
		if is_nan(p.y) or _siperde(p) or Unclip.in_solid(self, p, 0.25):
			continue
		await Stage.walk_player(player, p, 0.0, g, 1.6)
		break
	await Stage.oyuncu_don(player, g + dir * 0.15, 0.4)


func _siperde(p: Vector3) -> bool:
	return sur.siperler().any(func(m: Vector3) -> bool: return absf(p.x - m.x) < 1.35 and p.z < m.z + 0.5 and p.z > m.z - 1.7)


## Vurulan komutanın sendeleyip düşeceği yer (ayaklarının yeri): gövdesi, başucundaki ve ayak ucundaki adam siperin, kayanın ya da
## bir ölünün içinde kalmasın. En yakın boş yer; hiçbiri boş değilse en az değen
func _dusecek_yer(g0: Vector3, dir: Vector3) -> Vector3:
	var yan := dir.cross(Vector3.UP).normalized()
	var olu: Array[Vector3] = []
	for c in Duelist._corpses:
		if is_instance_valid(c) and (c as Node3D).is_inside_tree() and (c as Node3D).visible:
			olu.append((c as Node3D).global_position)
			for bas in (c as Node3D).find_children("*", "Person", true, false):
				if bas.rig and is_instance_valid(bas.rig.head):
					olu.append((bas.rig.head as Node3D).global_position)
					olu.append(((bas.rig.head as Node3D).global_position + (bas as Node3D).global_position) * 0.5)
	var en := g0 + dir * 0.35
	var en_c := INF
	for s: float in [0.35, 0.6, 0.85, 1.1, 1.35, 1.6]:
		for k: float in [0.0, -0.3, 0.3, -0.6, 0.6]:
			var g := g0 + dir * s + yan * k
			var c := s * 0.2 + absf(k) * 0.3
			for u: float in [-0.45, 0.0, 0.45, 0.9, 1.35, 1.8, 2.25]:
				var p := g + dir * u
				var fy := _visible_floor(p)
				if is_nan(fy):
					c += 3.0
					continue
				p.y = fy
				if _siperde(p) or Unclip.in_solid(self, p, 0.28):
					c += 3.0
				if absf(fy - g0.y) > 0.7:
					c += 1.0
				if u >= 0.0 and u <= 1.8 and olu.any(func(o: Vector3) -> bool: return Vector2(o.x - p.x, o.z - p.z).length() < 0.5):
					c += 1.5
			if c < en_c:
				en_c = c
				en = g
	return en


## Yatan (yatacak) gövdenin üstünde duran yana çekilir: kartta yüzünün önünde bir savunucunun pelerini vardı
func _govde_ustu_ac(dir: Vector3, sn := 0.0) -> void:
	if GameState.autotest:
		return
	var uc := Node3D.new()
	add_child(uc)
	uc.global_position = _carry_at + dir * 1.1
	Unclip.clear_line(self, _carry_at - dir * 1.0, [uc], [giust, emperor, player], sn)
	uc.queue_free()


## Dallanma v3: 25'in izi (bkz. başlık). Kaç azap merdivenden çıkar: 25.1'de bir, yoksa iki (artı arkalarından biri).
var ladder_foes := 2
var thrown_off := 0          # surdan atılan / merdivenle devrilen
var _council_said := ""

func _council_memory() -> void:
	var o := String(GameState.chapter_outcomes.get(25, ""))
	if o == "" or GameState.flags.get("siege_side", "B") == "O":
		return
	# Bizans tarafında 25 surdan oynanır (ordugâhın kandilleri), meclis dinlenmez: replikler onu anar ("otağın arka
	# duvarındaydım" deniyordu). Meclis yalnız 25 ordugâhta oynandıysa (Osmanlı nüshası) anılır.
	var b := "B" if GameState.flags.get("ch25_byz", true) else ""
	if o == "25.1":
		_council_said = "ok"
		await _zincir([["SPK_TOLGA", "D26_T_25%s_OK" % b], ["SPK_GIUST", "D26_G_25%s_OK" % b]])
		ladder_foes = 1
	else:
		_council_said = "bad"
		await _zincir([["SPK_TOLGA", "D26_T_25%s_BAD" % b], ["SPK_GIUST", "D26_G_25%s_BAD" % b]])


## Söz sürerken oyuncu serbesttir (yürür, taşır); sahne sözlerin bitmesini bekler
func _zincir(satirlar: Array) -> void:
	while hud.chain_busy():
		await get_tree().process_frame
	hud.say_chain(satirlar)
	while hud.chain_busy():
		await get_tree().process_frame


func _wave1() -> void:
	phase = "wave1"
	_wave_start(1)
	_update_objective()
	giust.set_meta("afar", true)      # gediğe dönerken bağırır
	await _zincir([["SPK_GIUST", "D0_G_ARROWS"]])
	giust.remove_meta("afar")
	# Sayfalardan biri öğleden sonra alayın geçtiği caddenin kenarında (hepsi surda dağılıyordu, cadde boştu)
	Lore.scatter(self, "26", [] if sur.eski_mi else [sur.sehir_ofs(float(sur.romanos()["x"])) + Vector3(3.1, 0.0, -21.0)])
	_okculari_kur()
	player.frozen = false
	_update_objective()
	if GameState.autotest:
		var sur_payi := GameState.autotest_variant in ["hold", "isidore", "council_ok"]
		for i in 3:
			_on_interact("well")
			_on_interact("sur_okcu" if i == 2 and sur_payi and ic_merdiven != null else "breach")
			await get_tree().process_frame
	_bos_t = 0.0
	while water < 3:
		await get_tree().process_frame
		if _oyalandi(38.0):
			_okcu_kendi_alir()
	_drop()
	# Kaynar yağa rağmen azaplar merdivenden sura çıkar: Tolga gediğin solundaki merdivenin başında, dış surun yürüyüş
	# yolunda karşılar. Tırmananı merdivenle birlikte itebilir (E basılı) ya da sur yoluna atlayanı tekmeyle surdan
	# atabilir; kazanın başındaki adamlar ve surdaki nöbetçiler de kılıca davranır.
	var back := player.global_position
	var lad: Ladder = ladders[0]
	var land := Vector3(lad.position.x, sur.dis_yol_y(), 15.05 if sur.eski_mi else sur.dis_yol_z())
	if ic_merdiven != null:
		# Emir koşarken duyulur (dip dibe duran komutanın yüzü ekranı kaplıyor, oyuncu 4 sn donuyordu)
		hud.say_chain([["SPK_GIUST", "D26_G_LADDER"]])
		await _merdiven_dovusu(lad, land)
		return
	await hud.say("SPK_GIUST", "D26_G_LADDER")
	await hud.fade_to(1.0, 0.35)
	# Işınlanma noktası merdiven başındaki nöbetçinin üstüne denk gelirse oyuncu onun içinde kalır (kamera figürün
	# içinde, yere kilitli kaldı): yakın boş bir nokta seçilir; uzakta boş yer yoksa nokta olduğu gibi kalır
	var want := Vector3(lad.position.x - 1.9, sur.dis_yol_y() + 0.05, 14.95 if sur.eski_mi else sur.dis_yol_ic_z())
	var spot := Person.clear_spot(get_tree(), want, null, 1.2)
	player.global_position = spot if spot.distance_to(want) < 2.5 else want
	player.face(land + Vector3(0, 1.4, 0.6))
	await hud.fade_to(0.0, 0.35)
	player.frozen = false
	var r1: Dictionary = await WaveRunner.run(self, hud, player, [
		{"specs": _foe_specs(ladder_foes + 3, "azap", [land]), "max_active": 2, "skill": 0.35, "limit": 75.0,
		"ladder_nodes": [[lad, land]], "rally": 9.0}], "spathion")
	_fights_won += int(r1["won"])
	thrown_off += int(r1.get("thrown", 0))
	player.frozen = true
	await hud.fade_to(1.0, 0.35)
	_dalga_hazirla(_dalga_sayisi(2), 2)
	player.global_position = back
	await hud.fade_to(0.0, 0.35)
	await _repelled("D26_G_REPELLED_1")


## Merdiven başı dövüşü: Tolga sura kendi çıkar. Sur okçusu ok aldıysa çıkanlardan birini indirir; oyalanan daha çoğunu bulur;
## hiç çıkmayanın yanına azaplar iç merdivenden iner (düşman onu bekleyip durmaz).
func _merdiven_dovusu(lad: Ladder, land: Vector3) -> void:
	# "Tolga, kılıcı al!": kılıç merdivenin başında, sur yolunda yatar; yukarı çıkan onu eline alıp dövüşe girer
	var ust := ic_merdiven.top_exit()
	var kilic := Blades.yerde(self, "spathion", Vector3(ust.x + signf(land.x - ust.x) * 1.2, sur.dis_yol_y(), sur.dis_yol_z()), -55.0)
	var ciktim := await _sura_cik(land + Vector3(0, 1.4, 0.6), 60.0)
	if not ciktim:
		gec_kaldi += 1
	var kac := clampi(ladder_foes + 3 - (1 if ok_yeri == "sur" else 0) + gec_kaldi, 3, 7)
	gec_kaldi = 0
	print("K26 merdiven dovusu=%d ok=%s surda=%s" % [kac, ok_yeri, _surda()])
	hud.set_objective("")
	var dalga := {"specs": _foe_specs(kac, "azap", [land]), "max_active": 2, "skill": 0.35, "limit": 75.0}
	if _surda():
		player.face(land + Vector3(0, 1.4, 0.6))
		_gedik_bak.global_position = land      # merdiven başı ile göz arası açılır (iki nöbetçi ekranın yarısını kapatıyordu)
		_clear_line(player.camera.global_position, [_gedik_bak])
		_gedik_bak.global_position = sur.gedik() + Vector3(0, 1.4, 0)
		dalga["ladder_nodes"] = [[lad, land]]
		dalga["rally"] = 9.0
	else:
		dalga["specs"] = _foe_specs(kac, "azap", [ic_merdiven.global_position + Vector3(0.8, 0, -1.6), ic_merdiven.global_position + Vector3(-0.8, 0, -2.2)])
		dalga["from"] = [ic_merdiven.global_position + ic_merdiven.front_dir() * 0.8]
		dalga["allies"] = 2
	kilic.queue_free()
	hud.set_prompt("")      # tepeye çıkınca yazılan "[E] Merdivenden in" dövüşte de duruyordu
	var r1: Dictionary = await WaveRunner.run(self, hud, player, [dalga], "spathion")
	_fights_won += int(r1["won"])
	thrown_off += int(r1.get("thrown", 0))
	player.frozen = true
	_dalga_hazirla(_dalga_sayisi(2), 2, 4)
	await _repelled("D26_G_REPELLED_1")


## Tüfek yeri: iç merdivenle gedik arasında, önü açık bir mazgal (kazan, haç fıçıları ve hücum merdivenleri uzağında).
## Merdivenin tepesinde kalınca mazgal dişinin ardından nişan alınıyordu: hedef hiç görünmüyordu.
var _tufek_yeri := 0.0
func _tufek_x(mx0: float) -> float:
	var en := sur.dis_yol_x(-14.0)
	var bd := INF
	var kacin: Array = sur.stauroma_xs(walls) + [-8.6, mx0]
	for l: Node3D in ladders:
		kacin.append(l.position.x)
	for mz: Dictionary in sur.a.mazgallar("dis"):
		var mx: float = (mz["ayak"]["yerel"] as Vector3).x + sur.ofs.x
		if absf(mx + 14.0) >= bd or not sur.dis_yol_bos(mx) or kacin.any(func(k: float) -> bool: return absf(mx - k) < 1.7):
			continue
		bd = absf(mx + 14.0)
		en = mx
	print("K26 tufek yeri x=%.2f" % en)
	return en


## Sur yolunda mazgaldaki basamağa yürür; 20 sn'de varmazsa bir yeniçeri daha gediğe ulaşır, basamağa kararmayla geçilir
func _mazgala(yer: Vector3) -> void:
	hud.set_objective(tr("UI_OBJ20_GUNSPOT"), yer + Vector3(0, 1.2, 0))
	player.frozen = false
	var t := 0.0
	while not GameState.autotest and t < 20.0:
		if not _surda():      # hiç çıkmadı ya da yeniden indi
			t = 20.0
			break
		if Vector2(player.global_position.x - yer.x, player.global_position.z - yer.z).length() < 1.4:
			break
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	player.frozen = true
	hud.set_objective("")
	if t >= 20.0:
		gec_kaldi += 1
		await hud.fade_to(1.0, 0.35)
	player.global_position = yer
	if t >= 20.0:
		await hud.fade_to(0.0, 0.35)


## Oyuncu dış surun yolunda mı
func _surda() -> bool:
	return not sur.eski_mi and player.global_position.y > sur.dis_yol_y() - 0.4


## Oyuncu savunanların merdiveninden sura çıkar (kararma ve ışınlama yok). sinir sn içinde çıkarsa true; sinirin bir buçuk katında
## beklemekten vazgeçilir (sahne aşağıda sürer).
func _sura_cik(bak: Vector3, sinir: float) -> bool:
	if _surda():
		return true
	player.frozen = false
	hud.set_objective(tr("UI_OBJ26_CLIMB"), ic_merdiven.point_at(1.5))
	var t := 0.0
	var tirmaniyor := false
	while not (_surda() and player.ladder == null and player.is_on_floor()):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		if (player.ladder == ic_merdiven) != tirmaniyor:
			tirmaniyor = not tirmaniyor
			hud.set_objective(tr("UI_OBJ26_CLIMB"), ic_merdiven.point_at(ic_merdiven.height if tirmaniyor else 1.5))
		if GameState.autotest:
			# Bot merdivenin dibine konur, gerçekten W ile tırmanır
			if player.ladder == null and not _surda():
				if Vector2(player.global_position.x - ic_merdiven.global_position.x, player.global_position.z - ic_merdiven.global_position.z).length() > 1.6:
					player.global_position = ic_merdiven.global_position + ic_merdiven.front_dir() * 0.9 + Vector3(0, 0.1, 0)
				player.face(ic_merdiven.point_at(2.0))
			Input.action_press("move_forward")
			if t > 30.0:
				printerr("AUTOTEST: bot iç merdivenden çıkamadı at=%s" % player.global_position)
				player.global_position = ic_merdiven.top_exit()
		elif t > sinir * 1.5 and player.ladder == null:
			break
	if GameState.autotest:
		Input.action_release("move_forward")
		print("K26 tirmanis sure=%.1f at=%s" % [t, player.global_position.snapped(Vector3.ONE * 0.1)])
	hud.set_objective("")
	if _surda() and t < sinir:
		player.face(bak)
	return _surda() and t < sinir


## Surdan gediğe iner (E ile merdivene tutunur, S ile iner); oyalanırsa yeniçeriler gediğe ondan önce varır.
func _gedige_in(yer: Vector3) -> void:
	if GameState.autotest:
		player.global_position = yer
		player.face(sur.gedik() + Vector3(0, 1.5, 0))
		return
	player.frozen = false
	var t := 0.0
	var onceki := ""
	while t < 60.0:
		var p := player.global_position
		var asagida := player.ladder == null and p.y < 1.8
		if asagida and Vector2(p.x - yer.x, p.z - yer.z).length() < 5.5:
			break
		var h := "yer" if asagida else ("iniyor" if player.ladder != null else "merdiven")
		if h != onceki:
			onceki = h
			hud.set_objective(tr("UI_OBJ26_DOWN"), (yer + Vector3(0, 1.4, 0)) if asagida else IcMerdiven.inis_yeri(ic_merdiven, sur, player))
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
	if t > 35.0:
		gec_kaldi += 1
	hud.set_objective("")
	await _iceri_gel()


func _gun_hazir(atis: Dictionary) -> void:
	atis["hazir"] = await GunRange.hazirla(self, player, atis)


## Oyuncu serbestken `sn` boyunca hiçbir şey teslim etmediyse true (bir kez; sayaç yeniden başlar)
func _oyalandi(sn: float) -> bool:
	if get_tree().paused or player.frozen or GameState.autotest or SurNobeti.mesgul(self):
		return false
	_bos_t += get_process_delta_time()
	# elinde yükle yürüyen iş yapıyordur: iki katı süre
	if _bos_t < sn * (2.0 if carrying != "" else 1.0):
		return false
	_bos_t = 0.0
	return true


## İç merdiven ve sur okçusu: savunanlar ovadan görünmeyen iç yüzdeki merdivenle çıkar. Yer: hücum merdiveninin yanı, sur yolundaki
## fıçı ve kazanların dışı. Ayak eteğin üstünde (zemin ışınla ölçülür: fizik kurulduktan sonra çağrılır).
func _ic_merdiven_kur(ix: float) -> void:
	var m := await IcMerdiven.kur(self, sur, ix, _visible_floor)
	ic_merdiven = m
	var ayak := m.position
	if GameState.autotest:
		print("K26 ic merdiven ayak=%s boy=%.1f" % [ayak.snapped(Vector3.ONE * 0.1), m.height])
	# Okçu merdivenin dibinde, oku bitmiş, sandığa bakarak bekler
	_sur_okcu = Person.new({"coat": Color("5a6a7a"), "pants": Color("3a2a22"), "hat": "helm", "beard": true, "mustache": true})
	_sur_okcu.set_meta("no_talk", true)
	_sur_okcu.set_meta("no_yield", true)
	_sur_okcu.set_meta("spk", "SPK_DEFENDER")
	add_child(_sur_okcu)
	var oy := Vector3(ix + 1.25, 0.0, ayak.z - 0.35)
	var ofy := _visible_floor(oy + Vector3(0, 0.6, 0))
	_sur_okcu.global_position = Vector3(oy.x, ofy if not is_nan(ofy) else 0.0, oy.z)
	_sur_okcu.equip("bow")
	_sur_okcu.face_toward(WELL)
	Props.is_kutusu(_sur_okcu, "sur_okcu", Vector3(1.6, 2.0, 1.6), Vector3(0, 1.0, 0))
	for d: Person in defenders:
		DostTepki.tak(d, player, {"kalkan": false})


## Gediğin iki okçusu: ok gelene kadar yayları boş, gelen her demetten sonra ovaya atarlar
func _okculari_kur() -> void:
	if sur.eski_mi:
		return
	for i: int in [2, 4]:
		(defenders[i] as Person).equip("bow")


func _okcu_basla(kim: Person) -> void:
	if not is_instance_valid(kim):
		return
	for n in _nisancilar:
		if is_instance_valid(n) and n.get("kisi") == kim:
			return
	var n := Nisanci.tak(kim, player, {"silah": "yay", "dost": attackers, "pay": 0.0, "yurur": false, "bekle": Vector2(1.6, 3.2)})
	_nisancilar.append(n)


## Teslimden hemen sonra: iki okçu çekip gediğin üstünden hendeğe atar; dalgadan biri devrilir
func _okcular_atar(kimler: Array) -> void:
	for k: Person in kimler:
		_okcu_basla(k)
		for n in _nisancilar:
			if is_instance_valid(n) and n.get("kisi") == k:
				var x := k.global_position.x + randf_range(-1.5, 1.5)
				n.call("at_simdi", Vector3(x, sur.dis_yol_y() * 0.5, sur.hendek_z(0.5)))
	await get_tree().create_timer(2.0, false).timeout
	_saldiran_duser()


## Dalganın en öndekilerinden biri okla düşer
func _saldiran_duser() -> void:
	var en: Soldier
	for a in attackers:
		var s := a as Soldier
		if s and s.visible and not s.has_meta("corpse") and (en == null or s.global_position.z < en.global_position.z):
			en = s
	if en and Yigilma.baslat(en, {"itme": Vector3(0, 0, 1.2), "h": 1.25, "v0": Vector3(0, 0, 0.4), "diz": 0.9, "sure": 2.0}) != null:
		attackers.erase(en)
		_dusenler.append(en)
		Audio.sfx_at("fall_scream", en, -10.0, randf_range(0.9, 1.1))


## Oyuncu oyalandı: okçu yayını bırakmadan sandığa gider, demeti kendisi alır. O sırada ok atmayan yer bir düşman fazla verir.
func _okcu_kendi_alir() -> void:
	var kim: Person = defenders[2]
	if water >= 3 or not is_instance_valid(kim):
		return
	gec_kaldi = mini(gec_kaldi + 1, 2)
	var yer := kim.global_position
	Audio.sfx_at("zorlan", kim, -2.0, 1.04)
	await Stage.approach(kim, WELL + Vector3(0.3, 0, 1.5), 0.3, 3.0, Vector3.ZERO, _rubble_y)
	if phase != "wave1":
		return
	if water >= 3:      # son demeti o yürürken oyuncu verdi: sandığın başında kalmaz, yerine döner
		await Stage.approach(kim, yer, 0.0, 3.0, Vector3.ZERO, _rubble_y)
		return
	kim.emote("nod")
	await Stage.approach(kim, yer, 0.0, 3.0, Vector3.ZERO, _rubble_y)
	if phase != "wave1" or water >= 3:
		return
	water += 1
	if water == 3 and ok_yeri == "":
		ok_yeri = "bos"
	_okcular_atar([defenders[2], defenders[4]])
	_update_objective()


## Oyuncu oyalandı: onarım ekibi bir yükü kendisi koyar; barikat geç kapandığı için gedikten biri fazla girer
func _ekip_onarir() -> void:
	if phase != "wave2" or repaired >= 3:
		return
	gec_kaldi = mini(gec_kaldi + 1, 2)
	_yuk_kondu("earth")


func _yuk_kondu(kind: String) -> void:
	_yukler.append(kind)
	repaired += 1
	_barikat_kur()
	Audio.sfx("sandik", -10.5, 1.07)
	Vfx.dust(self, sur.barikat(), 0.6)
	_update_objective()


## Gülle barikata indi: toprak gülleyi yutar, en üstteki fıçı ya da kalas dağılır (toprak dolu stauroma bu yüzden örülürdü)
func _gulle_barikata() -> void:
	if phase != "wave2" or repaired <= 0 or repaired >= 3 or _yukler.is_empty() or _yukler[-1] == "earth":
		return
	_yukler.pop_back()
	repaired -= 1
	dagilan += 1
	_barikat_kur()
	Vfx.dust(self, sur.barikat(), 1.4)
	Audio.sfx_at("tahta_kir", sur.barikat(), -2.0, 0.93)
	_update_objective()


## Gülleden sonra iki azap okçu gediğin dış yamacını tırmanır, tepeden savunanlara ve açıkta dolaşan Tolga'ya nişan alır.
## Barikat kapanınca geri kaçarlar. Oklar boşluktan değil onların elinden çıkar.
func _tepe_okcu_cikar() -> void:
	if sur.eski_mi:
		return
	for i in 2:
		var x := -2.5 + i * 4.8
		var s := Soldier.new([Color("8a6a4a"), Color("b3262d")][i], "stand", "turban")
		s.set_meta("no_talk", true)
		s.set_meta("climber", true)
		add_child(s)
		s.global_position = sur.on_rubble(sur.gedik() + Vector3(x, 0, 6.5))
		s.equip("bow")
		_tepe_okcu_yuru(s, x, 1.5 + i * 2.5)


func _tepe_okcu_yuru(s: Soldier, x: float, sonra: float) -> void:
	await get_tree().create_timer(sonra, false).timeout
	if not is_instance_valid(s):
		return
	await Stage.approach(s, sur.on_rubble(sur.gedik() + Vector3(x, 0, 1.6)), 0.0, 2.2, Vector3.ZERO, _rubble_y)
	if not is_instance_valid(s) or not (_hat_dagildi or (phase == "wave2" and repaired < 3)):
		if is_instance_valid(s):
			s.queue_free()
		return
	var hedefler: Array = defenders.duplicate()
	hedefler.append_array(fight.builders)
	var n := Nisanci.tak(s, player, {"silah": "yay", "dost": hedefler, "pay": 0.35, "hasar": 8.0, "yurur": false, "bekle": Vector2(2.4, 4.6)})
	_tepe_okculari.append([s, n])
	for b in _nisancilar:
		if is_instance_valid(b):
			b.set("dost", _tepe_okculari.map(func(k: Array): return k[0]) + attackers)


func _tepe_okcu_cek() -> void:
	for k: Array in _tepe_okculari:
		var s := k[0] as Soldier
		if not is_instance_valid(s):
			continue
		if is_instance_valid(k[1]):
			k[1].call("dur")
		_geri_kac(s, 7.0)
	_tepe_okculari.clear()
	for b in _nisancilar:
		if is_instance_valid(b):
			b.set("dost", attackers)


## Gediğin dış yamacından ovaya kaçar, gözden çıkınca silinir
func _geri_kac(s: Node3D, uzak: float) -> void:
	await Stage.approach(s, sur.on_rubble(s.global_position + Vector3(0, 0, uzak)), 0.0, 3.2, Vector3.ZERO, _rubble_y)
	if is_instance_valid(s):
		s.queue_free()


## Sur okçusu demeti alınca merdivenden çıkar, mazgalda çalışır
func _sur_okcu_cik() -> void:
	var kim := _sur_okcu
	if not is_instance_valid(kim) or ic_merdiven == null:
		return
	kim.emote("nod")
	await get_tree().create_timer(0.7, false).timeout
	if not is_instance_valid(kim):
		return
	var ca: Node = Tirman.attach(kim, ic_merdiven, 0.0, "26")
	ca.blend_from(kim.global_position, 0.6)
	ca.go_to(ic_merdiven.height, 1.9)
	var t := 0.0
	while is_instance_valid(ca) and not ca.at_top() and t < 14.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	if not is_instance_valid(ca) or not is_instance_valid(kim):
		return
	var yer := Vector3(ic_merdiven.global_position.x - 1.5, sur.dis_yol_y(), sur.dis_yol_on_z())
	ca.mantle(Vector3(ic_merdiven.global_position.x, sur.dis_yol_y(), sur.dis_yol_ic_z()), Vector3(0, 0, 1), 1.2)
	await get_tree().create_timer(1.4, false).timeout
	if not is_instance_valid(kim):
		return
	await Stage.approach(kim, yer, 0.0, 1.8)
	kim.face_toward(yer + Vector3(0, 0, 5.0))
	_okcu_basla(kim)


func _wave2() -> void:
	phase = "wave2"
	_drop()          # son teslimden sonra sandıktan alınmış demet elde kalmasın (barikat işi yapılamıyordu)
	await _iceri_gel()
	_wave_start(2)
	# Urban'ın topu barikatı yıkar: ateşten önce zaman ağırlaşır, bakış topa döner
	hud.bark("SPK_LOOKOUT", "D20_L_WARN_1", 2.5)
	Audio.stinger("warn", -6.0)
	player.frozen = true
	var top_yer := sur.top() + Vector3(0, 2.0, 0)
	if _surda():      # surda bakış bir mazgal dişine çevriliyordu: topu açıklıktan görür
		await Stage.walk_player(player, _mazgal_ardi(top_yer, sur.dis_yol_ic_z() + 0.15), 0.0, top_yer, 1.8)
	await Stage.oyuncu_don(player, top_yer, 0.35)
	Fx.slowmo(0.3, 1.2, 0.4)
	await get_tree().create_timer(0.5, false).timeout
	walls.fire_flash()
	Audio.sfx_at("sahi", walls.to_global(walls.CANNON), 2.5)
	# Gülle yoldayken bakış gediğe döner: barikatın yıkıldığını görür (yalnız duyuyordu)
	# Surdan bakanın önünde korkuluk var, setin dibi görünmez: bakış boşluğun tepesine döner, kalaslar ve toz oradan fışkırır
	await get_tree().create_timer(0.35, false).timeout
	var ustte := _surda()
	if ustte:
		_gedik_bak.global_position = sur.gedik() + Vector3(0, sur.dis_yol_y() + 0.6, 0)
	_clear_line(player.camera.global_position, [_gedik_bak])
	await Stage.oyuncu_don(player, _gedik_bak.global_position if ustte else sur.gedik_onu() + Vector3(0, 1.0, 1.8), 0.6)
	_gedik_bak.global_position = sur.gedik() + Vector3(0, 1.4, 0)
	await get_tree().create_timer(0.15, false).timeout
	if ustte:
		Gecit.GulleIzi.tas(self, sur.gedik() + Vector3(0, sur.dis_yol_y() - 0.8, 0), 1.2, Vector3(0, 1.0, -0.4))
		for i in 3:
			Vfx.dust(self, sur.gedik() + Vector3(-1.6 + i * 1.6, sur.dis_yol_y() - 0.4, 0), 1.3)
	walls.impact(sur.gedik() + Vector3(0, 2.0, 0.6))
	Audio.sfx_at("gulle_duvar", sur.gedik() + Vector3(0, 2.0, 0.6), -0.5)
	player.shake(0.8)
	_barikat_kur()
	var yukarida := _surda()
	if _acikta():
		player.stagger(1.2)      # gediğin dibinde duran sendeler
	Lore.scatter(self, "26")
	_tepe_okcu_cikar()
	_sira_hazir()      # gülle inince kılıçlar çekilir (dövüş başlarken göz önünde ellerinde beliriyordu)
	await get_tree().create_timer(_dd(0.7), false).timeout
	player.frozen = false
	_gun_t = 26.0
	_update_objective()
	giust.set_meta("afar", true)      # gedikten bağırır; oyuncu depoya koşarken duyar
	await _zincir([["SPK_GIUST", "D26_G_WAVE2"]])
	giust.remove_meta("afar")
	if GameState.autotest:
		if yukarida:
			player.global_position = sur.dogus()
		for i in 3:
			_pick("earth" if i == 0 else "barrel")
			_deliver()
			await get_tree().process_frame
	_bos_t = 0.0
	while repaired < 3:
		await get_tree().process_frame
		if _oyalandi(42.0):
			_ekip_onarir()
	_tepe_okcu_cek()
	_gun_t = 99.0
	_warn = false
	hud.set_qte("")
	_drop()
	await _iceri_gel()      # barikat o dışarıdayken bitti: dalga onsuz başlamaz
	_nobet_ver(false)
	# Barikat kapanırken gediğin ağzından bir bölük dalar; iki savunucu yanında çarpışır. Haykırış, yarıktan girerlerken.
	hud.set_objective("")
	if sur.eski_mi:
		player.face(giust.global_position + Vector3(0, 1.5, 0))
		await hud.say("SPK_GIUST", "D26_G_BREACH_FIGHT")
	# Son demeti alan gedik okçuları bir azabı moloza çıkmadan indirir; barikatı ekip bitirdiyse oyalanılan sürede biri girer
	var kac := clampi(5 - (1 if ok_yeri == "gedik" else 0) + gec_kaldi, 4, 7)
	gec_kaldi = 0
	print("K26 gedik dovusu=%d ok=%s dagilan=%d" % [kac, ok_yeri, dagilan])
	var w2 := {"specs": _foe_specs(kac, "azap", _ladder_heads()),
		"max_active": 2, "skill": 0.4, "allies": 3, "limit": 85.0, "intro": func():
			if not sur.eski_mi:
				hud.bark("SPK_GIUST", "D26_G_BREACH_FIGHT", 3.5)
			await _yariktan()
			_leon_dovus()}
	_gedikten(w2, 1.1)
	_komutan_kilici(true)
	_sira_hazir()
	if fight:
		fight.geri_cek(true)
	var r2: Dictionary = await WaveRunner.run(self, hud, player, [w2], "spathion")
	if fight:
		fight.geri_cek(false)
	_drop()          # dövüş sürerken depodan alınmış yük bölümün sonuna dek kameraya asılı kalıyordu
	_fights_won += int(r2["won"])
	_dostlari_dagit()
	player.frozen = true
	_nobet_ver(true)
	await _repelled("D26_G_REPELLED_2")


## Gedik dövüşlerinde rakip gerçekten gedikten gelir: teras eteğinden moloza tırmanır, sırttan iner, güllenin barikatta
## açtığı yarıktan peribolosa girer (level/gedik_gecidi.gd; 20 de kullanır). Eskiden yol barikatın ucundan geçiyordu, orada
## gövde sığacak yer yoktu: rakipler barikatın ova yüzünde kalıyor, oyuncu üç dakika toprak sete bakıyordu.
const Gecit := preload("res://scripts/level/gedik_gecidi.gd")

func _gedikten(w: Dictionary, ara: float) -> void:
	if sur.eski_mi:
		return
	Gecit.yol(sur, player, w, [-1.6, 1.6], sur.hendek_z(0.5))      # dolgunun ortası: on metre ötede, gözün önünde belirmez
	w["stagger"] = ara


## "intro" içinde: rakip yarıktan girene dek oyuncu serbest, gediğe bakar
func _yariktan() -> void:
	if not sur.eski_mi:
		player.frozen = false
		hud.set_objective(tr("UI_OBJ26_TUT"))      # sayaç rakip içeri girince gelir; o ana dek hedefsiz kalınıyordu
		await Gecit.girsin(self, player, sur, 9.0, [giust, emperor])


## Onarımın görünen hâli: her yük yarığı bir parça daraltır; tam kapanmadan son bölük dalar
const YARIK := [4.4, 3.4, 2.6, 2.6]

func _barikat_kur() -> void:
	if sur.eski_mi:
		walls.set_repair(LandWalls.STAGES - 4 + repaired)
	else:
		Gecit.kur(walls, LandWalls.STAGES - 4 + repaired, YARIK[clampi(repaired, 0, 3)])


## Bölük molozdayken sıradakiler kılıcını çekmiş, gediğe dönük bekler: elleri boş, kolları sarkık duruyor, Leon da sırtını
## düşmana verip Tolga'ya bakıyordu. Okçuların yayı kalır (dövüşe girince yere düşer)
func _sira_hazir() -> void:
	if sur.eski_mi:
		return
	for d: Person in defenders:
		if not is_instance_valid(d) or d.get_parent() is Duelist or d in bearers:
			continue
		d.look_target = _gedik_bak
		d.face_toward(_gedik_bak.global_position)
		if d.rig and d.rig.elbow_r and not d.has_meta("armed"):
			BattleExtras.kilic_ver(d)


func _kilici_birak(d: Person) -> void:
	var k: Node3D = d.rig.elbow_r.get_node_or_null("Kilic") if d.rig and d.rig.elbow_r else null
	if k:
		k.name = "KilicEski"
		k.queue_free()
		d.remove_meta("armed")


## Komutan gedik dövüşlerinde eli boş, kolları kavuşuk durmaz: kılıcı elindedir. Tüfeği verirken ve yaralanınca elinde yoktur
## (vurulunca kılıç ayağının dibine düşer).
func _komutan_kilici(on: bool, dussun := false) -> void:
	if not is_instance_valid(giust) or giust.rig == null:
		return
	giust.look_target = _gedik_bak if on else player      # dövüş sürerken gediğe bakar (sırtı düşmana dönük, Tolga'ya bakıyordu)
	var k: Node3D = giust.rig.elbow_r.get_node_or_null("Kilic") if giust.rig.elbow_r else null
	if on and k == null:
		BattleExtras.kilic_ver(giust)
	elif not on and k != null:
		k.name = "KilicEski"
		k.queue_free()
		giust.remove_meta("armed")
		if dussun:
			# Siperin içine ya da birazdan düşeceği yere değil, yanındaki boş toprağa
			var g := giust.global_position
			var d := Vector3(POSTERN.x - g.x, 0, POSTERN.z - g.z).normalized()
			var yer := g + giust.global_basis.x * 0.7
			for a: float in [0.0, -60.0, 60.0, 180.0, -120.0, 120.0]:
				var q := g + giust.global_basis.x.rotated(Vector3.UP, deg_to_rad(a)) * 0.7
				if (q - g).dot(d) < 0.25 and not _siperde(q) and not Unclip.in_solid(self, q, 0.3):
					yer = q
					break
			Blades.yerde(self, "spathion", yer, rad_to_deg(atan2(-d.z, d.x)))


var _giust_yer := Vector3.ZERO
var _gedik_bak: Node3D


## Tüfeği verince yerine döner (Tolga'nın bir metre önünde kalıp gedik dövüşü boyunca ekranın üçte birini kapatıyordu)
func _komutan_yerine() -> void:
	giust.look_target = _gedik_bak
	await Stage.approach(giust, _giust_yer, 0.0, 2.0, Vector3.ZERO, _rubble_y)
	if is_instance_valid(giust) and giust.look_target == _gedik_bak:
		giust.face_toward(_gedik_bak.global_position)


## Sur yolunda, hedefi en yakın mazgal açıklığından gören yer (z: yolun iç ya da dış kenarı)
func _mazgal_ardi(hedef: Vector3, z: float) -> Vector3:
	var p := player.global_position
	var f := clampf((sur.dis_sur_z1() - 0.3 - z) / maxf(hedef.z - z, 1.0), 0.0, 0.6)
	var en := p.x
	var bd := INF
	for mz: Dictionary in sur.a.mazgallar("dis"):
		var mx: float = (mz["ayak"]["yerel"] as Vector3).x + sur.ofs.x
		var px := (mx - hedef.x * f) / (1.0 - f)
		if absf(px - p.x) < bd and sur.dis_yol_bos(px):
			bd = absf(px - p.x)
			en = px
	return Vector3(en, p.y, z)


## Yeniçerilerden önce bir gülle, siz surdayken ekibin kapattığı barikatı ortasından yarar
func _yarik_ac() -> void:
	if sur.eski_mi or Gecit.acik(walls):
		return
	player.face(sur.moloz_sirti() + Vector3(0, 1.4, 0))
	walls.fire_flash()
	Audio.sfx_at("sahi", walls.to_global(walls.CANNON), 2.5)
	await get_tree().create_timer(1.1, false).timeout
	walls.impact(sur.gedik() + Vector3(0, 2.0, 0.6))
	Audio.sfx_at("gulle_duvar", sur.gedik() + Vector3(0, 2.0, 0.6), -0.5)
	player.shake(0.8)
	Vfx.dust(self, sur.barikat(), 1.4)
	Gecit.ac(walls)


## Leon yanındaki dostlardan biri olarak gerçekten dövüşür (dost sayısı aynı). Adı olan kişi bu dövüşte düşmez.
const LEON_SIRA := 3
var _leon: Person

func _leon_dovus() -> void:
	if not is_instance_valid(_leon):
		return
	_leon.remove_meta("spk")
	var t := 0.0
	while t < 6.0 and is_instance_valid(_leon) and _ayaklanan(_leon) == null:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		t += get_process_delta_time()
	if not is_instance_valid(_leon):
		return
	_leon.set_meta("spk", "SPK_LEON")
	var d := _ayaklanan(_leon)
	if d:
		d.max_hp = 99999.0
		d.hp = d.max_hp


## Dövüşe kalkan kişinin dövüşçüsü (kişinin kendisi gizlenir, Melee yerine Duelist kurar); yoksa null
func _ayaklanan(kisi: Node3D) -> Duelist:
	for c in get_children():
		if c is Melee:
			for r: Dictionary in (c as Melee)._risen:
				if is_instance_valid(r["src"]) and r["src"] == kisi and is_instance_valid(r["d"]):
					return r["d"]
	return null


func _repelled(key: String) -> void:
	hud.set_objective("")
	Audio.intensity(0)
	if hucum:
		hucum.sondur()
	Audio.stinger("victory", -5.0)
	for i in 3:
		Gecit.gulle_duser(walls, sur, -10.0, 12.0, 0.7)
		await get_tree().create_timer(0.3, false).timeout
	# Koşarak çekilirler (40 m'yi 3 sn'de kayarak alıyorlardı); yeni dalga kurulurken silinmezler, yolun sonunda kalkarlar
	var kacan := attackers.filter(func(a: Node3D) -> bool: return a.visible)
	for a in kacan:
		attackers.erase(a)
		_cekil(a, 40.0, 9.0, true)
	if _surda():
		# "Geri çekildiler!": sur yolundaki oyuncu kaçanları mazgaldan görür
		player.frozen = true
		var ova := Vector3(player.global_position.x * 0.6, 0.0, sur.hendek_z(0.6))
		await Stage.walk_player(player, _mazgal_ardi(ova, sur.dis_yol_on_z()), 0.0, ova, 1.6)
		await Stage.oyuncu_don(player, ova, 0.4)
	else:
		# Komutana döner; aradaki onarımcılar görüşten çekilir (taş dizen biri tam araya düşüyordu)
		player.face(giust.global_position + Vector3(0, 1.5, 0))
		_clear_line(player.camera.global_position, [giust])
	# Oyuncu donmaz ve komutana yürütülmez: komutan gedikten bütün hatta bağırır, Tolga o arada toparlanır
	if player.global_position.distance_to(giust.global_position) > 5.0:
		giust.set_meta("afar", true)
	player.frozen = false
	await _zincir([["SPK_GIUST", key]])
	giust.remove_meta("afar")


## Geri çekilirken zemini izler (hendekten ovaya çıkar; eskiden hendeğin yüksekliğinde kalıp ovanın toprağına gömülüyordu)
func _cekil(a: Node3D, yol: float, sn: float, sil := false) -> void:
	if Stage.dovuste(a):      # dövüşe kalkmış: çekilmesini düellocu yürütür
		return
	var z0: float = a.position.z
	a.rotation.y = 0.0
	var tw := a.create_tween()
	var step := func(z: float):
		a.position.z = z
		a.position.y = Assault.ground_y(a.position.x, z)
		# Görünen zemine basar (hendeğin dış şevinde Assault.ground_y yarım metre yukarıda kalıyordu: 26 council_ok)
		var fy: float = _visible_floor(a.global_position)
		if not is_nan(fy):
			a.global_position.y = fy
	tw.tween_method(step, z0, z0 + yol, sn)
	if sil:
		tw.tween_callback(a.queue_free)
	elif phase == "held":
		tw.tween_callback(a.hide)


func _janissary_duel() -> void:
	_nobet_ver(false)      # buradan sonrası gedikte, içeride geçer
	var p := player.global_position
	var to := sur.gedik() - p
	to.y = 0.0
	to = to.normalized() if to.length() > 0.1 else Vector3(0, 0, 1)
	var side := to.cross(Vector3.UP).normalized()
	var specs := []
	for k in 2:
		specs.append({"pos": p + to * 3.8 + side * (-1.0 + k * 2.0), "blade": "kilij", "shield": k == 0,
			"name": "SPK_JANISSARY", "look": {"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "bork",
			"mustache": true, "beard": k == 1}})
	if fight:
		fight.geri_cek(true)      # taşıyıcılar (Niko da) depoya siner
	_komutan_kilici(true)
	_sira_hazir()
	await _yarik_ac()
	if sur.eski_mi:
		await hud.say("SPK_GIUST", "D26_G_DUEL")
	player.frozen = false
	# İki yeniçeri, ardından gediği dolduran son bölük (dört kişi, aynı anda ikisi): dayanmak gerek
	var last := _foe_specs(6 + mini(_gun_missed, 2) + mini(gec_kaldi, 1), "janissary", _ladder_heads())
	gec_kaldi = 0
	if _gun_missed > 0:
		print("GUN extra=%d" % mini(_gun_missed, 2))
	# Gedik ağzında bir tüfekçi: nişan alınca yer değiştir ya da siper al
	var gn := Gunner.spawn(self, sur.on_rubble(sur.gedik() + Vector3(2.2, 0, 1.4)), player, hud, 6.0)
	var w1 := {"specs": specs, "max_active": 2, "skill": 0.45, "limit": 60.0, "intro": func():
			if not sur.eski_mi:
				hud.bark("SPK_GIUST", "D26_G_DUEL", 4.0)      # "Molozun üstünden geliyorlar!": söz, onlar molozdayken; bakış orada
			await _yariktan()
			_leon_dovus()}
	_gedikten(w1, 0.8)
	var w2 := {"specs": last, "max_active": 2, "skill": 0.45, "allies": 3, "limit": 95.0,
		"intro": func():
			# "İki tane gitti": iki yeniçeriden hemen sonra (bütün bölük bitince söyleniyordu); ardından komutanın haykırışı
			hud.bark("SPK_TOLGA", "D26_T_DUEL", 3.0)
			await get_tree().create_timer(1.5, false).timeout
			# Dövüşün ortasında haykırış (Tolga kılıç sallarken komutana dönmez)
			hud.bark("SPK_GIUST", "D26_G_LAST_WAVE", 3.5)
			await get_tree().create_timer(1.0, false).timeout
			await _yariktan()}
	_gedikten(w2, 1.1)
	var r: Dictionary = await WaveRunner.run(self, hud, player, [w1, w2], "spathion")
	await gn.settle_test()
	gunner_shots += gn.shots
	gunner_dodged += gn.dodged
	gn.stop()
	_duel_won = r["won"]
	_dostlari_dagit()
	player.frozen = true
	if _duel_won and not sur.eski_mi:
		await Gecit.iceri_yuru(player, sur)      # yarığın içinde dövüştüyse: komutanın sahnesi içeride
	if not _duel_won and not sur.eski_mi and not GameState.autotest:
		# Yere serildi: gözü kararır, gediğin dibinde açılır; kalkamaz ama sürünebilir (üç söz boyunca donuk ayakta duruyordu)
		await Gecit.iceri_al(player, hud, sur, _gp(Vector3(-5.4, 0, -6.2)))
		player.eye_height = 0.65
		_yerde = true
		player.speed_mult = 0.22
	# Önce komutana döner, sonra konuşur: dövüş biterken sur dibinde duvara dönük kalabiliyordu (VISAUDIT wall)
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	if not _duel_won:
		player.frozen = not _yerde
		await hud.say("SPK_TOLGA", "D26_T_LOST")
		player.frozen = true


var _yerde := false


## Yerden kalkar
func _ayaga_kalk() -> void:
	if not _yerde:
		return
	_yerde = false
	player.speed_mult = 1.0
	create_tween().tween_property(player, "eye_height", player.eye_rest, 0.9).set_trans(Tween.TRANS_SINE)


## Şafak tüfeği: Giustiniani tüfeği yeniden verir (Bölüm 20'de kullandıysa "yine sen"). Tolga dış surun yürüyüş
## yolundan hendeği geçip gediğe koşan dört yeniçeriye ateş eder; sonra gedikteki yerine döner.
func _gun_dawn() -> void:
	var back := player.global_position
	_komutan_kilici(false)
	# Giustiniani bağırarak verir (kalabalık arasından: konuşma kamerası gerekmez)
	var tufek := Handover.tufek_goster(giust) if is_instance_valid(giust) and giust.visible else null
	hud.bark("SPK_GIUST", "D26_G_GUN_AGAIN" if GameState.flags.get("gun_used", false) else "D26_G_GUN", 4.0)
	await _iceri_gel()
	# Giustiniani tüfeği getirip eline verir (bağırıp uzaktan veriyordu)
	if is_instance_valid(giust) and giust.visible and giust.global_position.distance_to(player.global_position) < 25.0:
		await Handover.hand_rifle(self, player, giust, tufek)
		if not sur.eski_mi:
			_komutan_yerine()
	else:
		if is_instance_valid(tufek):
			tufek.queue_free()
		await get_tree().create_timer(2.5, false).timeout
	if ic_merdiven == null:
		await hud.fade_to(1.0, 0.35)
	var gun_look := Vector3(0, -1.0, 28.0)
	if sur.eski_mi:
		player.global_position = Vector3(-10.0, LandWalls.OUTER_H + 0.05, 15.3)
	else:
		gun_look = Vector3(0, sur.teras_y() - 1.0, sur.hendek_z(0.5))
	var runners: Array = []
	for i in 4:
		var x0 := -4.5 + i * 3.0
		var path: Array = [Vector3(x0, 0, 35.5), Vector3(x0 * 0.4, 0, 25.0), Vector3(x0 * 0.15, 0, 17.6)]
		if not sur.eski_mi:
			# Ovadan hendeği gediğin önündeki dolgudan (x 0 ± 5) geçip moloz yamacının dibine (eski: hendeğin uzak yakası →
			# hendeğin içi → sur dibi)
			path = [Vector3(x0, 0, sur.hendek_z1() - 0.5), Vector3(x0 * 0.4, 0, sur.hendek_z(0.25)), Vector3(x0 * 0.15, 0, sur.dis_sur_z1() + 1.0)]
		runners.append({"coat": Color("2f5fa8"), "hat": "bork", "path": path, "delay": i * 1.9})
	var atis := {"runners": runners, "kosar_biter": true, "ground": LandWalls.outside_y if sur.eski_mi else sur.dis_zemin_y,
		"speed": 2.4, "objective": tr("UI_OBJ26_GUN") % 4, "look": gun_look,
		"son_soz": func(isabet: int) -> void: await hud.say_chain([["SPK_TOLGA", "D20_T_GUN_GOOD" if isabet >= 2 else "D20_T_GUN_BAD"]])}
	if ic_merdiven != null:
		# Tüfek sırtında, savunanların merdiveninden sur yoluna çıkar; oyalanırsa yeniçerilerden biri o arada gediğe varır
		_gun_hazir(atis)
		var yer: Vector3 = IcMerdiven.basamak(self, sur, Vector3(_tufek_yeri, 0, 0)).get_meta("ust")
		if not await _sura_cik(yer + Vector3(0, 1.4, 0), 40.0):
			gec_kaldi += 1
			await _iceri_gel()      # tüfekle gedikten dışarı çıkmış
		await _mazgala(yer)
		while not atis.has("hazir"):
			await get_tree().process_frame
		player.face(gun_look)
	else:
		player.face(gun_look)
		atis["hazir"] = await GunRange.hazirla(self, player, atis)
		await hud.fade_to(0.0, 0.35)
	var res: Dictionary = await GunRange.run(self, hud, player, atis)
	gun_shots = res["shots"]
	gun_hits = res["hits"]
	_gun_missed = res["missed"]
	GameState.flags["gun_used"] = true
	Gecit.kapat(walls)      # siz mazgalda ateş ederken ekip yarığı doldurdu (yeniçerilerden önce bir gülle yine yarar)
	if ic_merdiven != null:
		await _gedige_in(back)
		return
	await hud.fade_to(1.0, 0.35)
	player.global_position = back
	player.face(sur.gedik() + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 0.35)


func _wave3() -> void:
	phase = "wave3"
	await _iceri_gel()
	await hud.fade_to(1.0, 0.6)
	_dalga_hazirla(_dalga_sayisi(3), 3)
	walls.make_dawn(0.01)
	await hud.card([[tr("UI_CH26_DAWN"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	player.global_position = LandWalls.BREACH + Vector3(4.0, 0.05, -6.0) if sur.eski_mi else _gp(Vector3(2.0, 0.05, -5.0))
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	_clear_line(player.camera.global_position, [giust])      # pelerinli bir savunucu ekranın yarısını kapatıyordu
	await hud.fade_to(0.0, 0.8)
	_wave_start(3)
	giust.set_meta("afar", true)      # son dalga: bütün savunucu sırasına seslenir
	await hud.say("SPK_GIUST", "D26_G_WAVE3")
	giust.remove_meta("afar")
	# Şafak: hendeği geçen yeniçerilere surdan tüfekle (vurulamayanlar gedik dövüşünün son bölüğüne katılır)
	await _gun_dawn()
	# Yeniçeriler gediğin moloz yamacını tırmanıp içeri dalar: göğüs göğüse (StoryDuel: ölüm yok)
	_t8_sonda("duel_once")
	await _janissary_duel()
	_t8_sonda("duel_sonra")
	# Şafak: gediğin ağzında bir tüfekçi nişan alır. Tolga bu sahneyi belgesellerden bilir.
	if await _dawn_shot():
		_ayaga_kalk()
		await _hold()
		return
	# Yaralanma: yakın mesafeden atış (kaynaklarda göğüs zırhını delen kurşun). Zaman ağırlaşır, müzik susar,
	# yalnız kalp atışı duyulur.
	# Kısa ağır çekim: uzun 0,2'lik çekim düşüşü ve koşanları beş kat yavaşlatıp "dondu" sandırıyordu
	Fx.slowmo(0.4, 0.7, 0.5)
	Audio.duck(-30.0, 3.0)
	Audio.stinger("heart", -2.0)
	Audio.sfx_at("tufek", sur.gedik() + Vector3(0, 1.4, 4.0), 1.0)
	Vfx.dust(self, giust.global_position + Vector3(0, 1.4, 0), 0.5)
	player.shake(0.3)
	_komutan_kilici(false, true)
	# Sırt üstü yere düşer: başı poternaya dönük, gövdesi moloz yamacının eğimine yaslanır
	giust.look_target = null            # bakışı olan karakter kendini dikleştirir; yaralı yatar
	giust.set_meta("no_face_player", true)
	giust.set_meta("no_turn", true)     # "Zırhı deldi..." derken Hud onu oyuncuya döndürüp ayağa dikiyordu
	giust.talking = false
	var dir := (POSTERN - giust.global_position)
	dir.y = 0.0
	dir = dir.normalized()
	_carry_at = giust.global_position + dir * 0.9          # yatınca gövdenin ortası
	# Vuruş tepkisi: kurşunun yönünde yarım adım geri savrulur, eli göğsünde, dizleri çöker
	if is_instance_valid(gunner):
		var push := giust.global_position - gunner.global_position
		push.y = 0.0
		var hit := create_tween()
		# Görünen zemine basarak: moloz katmanının kenarından geri itilince 0,5 m havada kalıyordu (VISAUDIT float)
		var g0 := giust.global_position
		# Siperin desteği bacaklarının içinden geçiyor, Tolga ayaklarını tutarken önünde kalas görüyordu: kapıya doğru, gövdesine ve
		# onu kaldıracak iki kişiye yer olan en yakın boşluğa sendeler (test: eskisi gibi yarım adım)
		var g1 := g0 + push.normalized() * 0.35 if GameState.autotest else _dusecek_yer(g0, dir)
		hit.tween_method(func(k: float):
			var gp := g0.lerp(g1, k)
			var fy := Unclip.floor_y(giust, gp, 0.9, 2.0)
			if not is_nan(fy):
				gp.y = fy
			giust.global_position = gp, 0.0, 1.0, 0.12 + maxf(0.0, g0.distance_to(g1) - 0.35) * 0.5).set_ease(Tween.EASE_OUT)
		if giust._arm_l:
			giust._arm_l.rotation.x = -1.3
		Vfx.dust(self, giust.global_position + Vector3(0, 1.3, 0), 0.25)
		await hit.finished
		await get_tree().create_timer(0.25, false).timeout
		_carry_at = giust.global_position + dir * 0.9
		_govde_ustu_ac(dir, 0.5)
	Stage.oyuncu_don(player, _carry_at + Vector3(0, 0.35, 0), 0.5)      # düşüşü izler
	_ayaga_kalk()
	var fall := create_tween()
	fall.tween_method(func(k: float): _carry_pose(dir, 0.15, k), 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN)
	await fall.finished
	_t8_sonda("dusus")
	Vfx.dust(self, giust.global_position, 0.6)
	if is_instance_valid(gunner):
		# Vuran yeniçeri dumanın içinden gediğin dışına çekilir (bölümün sonuna dek boş yere nişan alıyordu)
		gunner.remove_meta("nisanda")
		gunner.rig.lock = maxi(0, gunner.rig.lock - 1)
		_geri_kac(gunner, 8.0)
	# W22: dövüşten kalan dost düellocu, komutan arkaya düşünce tam başucunda kalabiliyor (44 koşuda 1: VISAUDIT personhidden
	# D26_G_HURT, kişi komutana 0,28 m). Düşüşün tozu kalkarken görüş hattı açılır
	_clear_line(player.camera.global_position, [giust])
	# Komutan yerdeyken oyuncu donmaz: yanına kendi koşar. Yalnız çakmak ve yara sarma için diz çökünce durur.
	player.frozen = false
	hud.set_objective(tr("UI_OBJ26_GIUST"), _gogsu(dir) + Vector3(0, 0.45, 0))      # işaret göğsünde (ayak ucundaydı: yanına koşan siperlere bakıyordu)
	await _zincir([["SPK_DEFENDER", "D26_S_GIUST"], ["SPK_GIUST", "D26_G_HURT"]])
	if GameState.given_to("lighter") == "giustiniani" or GameState.has_item("cologne") or GameState.has_item("tape"):
		var yt := 0.0
		while yt < 8.0 and not GameState.autotest and player.global_position.distance_to(giust.global_position) > 3.2:
			await get_tree().process_frame
			if not get_tree().paused:
				yt += get_process_delta_time()
		player.frozen = true
		hud.set_objective("")
		# Yarayı görerek sarar: komutan konuşma kutusunun altında kalıyor, bakış başının üstünden gediğe gidiyordu
		if not GameState.autotest:
			await _basucuna_gec(dir)
		await _lighter_back()
		await _treat_wound()
		if String(GameState.flags.get("giust_treated", "")) != "":
			giust.emote("nod")                    # sarılan yara: başıyla teşekkür eder
		player.frozen = false
	_yol_ac = true      # fıçıları hemen itebilir; iki adam bu arada komutanın başına gelir
	hud.set_objective(tr("UI_OBJ26_CLEAR") % [_cleared, BLOCKS.size()], _engel_yeri())
	hud.say_chain([["SPK_TOLGA", "D26_T_HURT"]])
	# İki adam koşup yanına diz çöker gibi eğilir: biri başında (koltuk altlarından), biri ayaklarında
	for i in 2:
		var d: Person = defenders[i]
		d.look_target = null
		d.set_meta("no_face_player", true)
		_kilici_birak(d)      # iki eliyle komutanı taşıyacak
		bearers.append(d)
	# Her biri kendisine yakın uca gider (yollarını çaprazlayıp birbirinin içinden geçmesinler)
	var s0 := _bearer_spot(dir, 0)
	var s1 := _bearer_spot(dir, 1)
	if bearers[0].global_position.distance_to(s1) + bearers[1].global_position.distance_to(s0) \
			< bearers[0].global_position.distance_to(s0) + bearers[1].global_position.distance_to(s1):
		bearers.reverse()
	var come := create_tween().set_parallel()
	for i in 2:
		var at := _bearer_spot(dir, i)
		var b0: Person = bearers[i]
		var from := b0.global_position
		# Moloz yamacının üstünden koşar: zemini izler (düz çizgide yamacın yarım metre üstünden süzülüyordu)
		come.tween_method(func(k: float):
			var q := from.lerp(at, k)
			var fy := _visible_floor(q)
			b0.global_position = Vector3(q.x, q.y if is_nan(fy) else fy, q.z), 0.0, 1.0, 1.0)
	await come.finished
	_t8_sonda("tasiyici")
	for i in 2:
		bearers[i].rotation.y = atan2(dir.x, dir.z) + (PI if i == 0 else 0.0)
	# Taşıyıcılar moloz basamağının kenarında bekler: kalabalıktan yana itilen basamaktan iner (havada kalıyordu).
	# Kaldırana dek (no_audit) her kare görünen zemine oturur
	var keep_grounded := func() -> void:
		while is_inside_tree() and bearers.size() == 2 and not bearers[0].has_meta("no_audit"):
			for b: Person in bearers:
				var fy := _visible_floor(b.global_position)
				if not is_nan(fy) and absf(fy - b.global_position.y) > 0.02:
					b.global_position.y = fy
			await get_tree().process_frame
	keep_grounded.call()
	Lore.scatter(self, "26")
	if GameState.autotest:
		for i in BLOCKS.size():
			_on_interact("block_%d" % i)
	while _cleared < BLOCKS.size() or hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true
	hud.set_objective("")
	_t8_sonda("tasima_once")
	await _carry_giust(dir)
	_t8_sonda("tasima_sonra")
	# Buradan sonrası (sancak, İmparator, "Çekilin") en gergin anda ~43 sn donuk dinleniyordu: oyuncu gediğe koşar,
	# İmparator'u orada görür, "Çekilin" denince poternaya çekilir. Hiç kımıldamazsa sahne kendi ilerler.
	player.frozen = false
	hud.set_objective(tr("UI_OBJ26_BACK"), sur.gedik_onu() + Vector3(0, 1.4, 0))
	await _zincir([["SPK_TOLGA", "D26_T_GONE"]])
	# Burçta sancak: yalnız yükselirken bakış oraya döner
	player.frozen = true
	# İmparator yerini bakış kuledeyken alır: bakış yere inerken 7 m önde birden beliriyordu
	DEVIR.gir(emperor, Person.clear_spot(get_tree(), _imparator_yeri(), emperor), 0.0, 60.0)
	await _sancak_dikilir()
	player.frozen = false
	_hat_dagildi = true
	_tepe_okcu_cikar()      # gediğin ağzına çıkan okçular: artık karşılarında hat yok
	# İmparator'un son görüntüsü: arkası dönük, gediğe ve dumana yürür
	# Boş bir yerde (dövüşten sonra nefeslenen dost askerlerin üstünde değil); aradakiler görüşten çekilir
	if not emperor.visible:
		emperor.position = Person.clear_spot(get_tree(), _imparator_yeri(), emperor)
		emperor.rotation.y = 0.0
		emperor.visible = true
	hud.set_objective(tr("UI_OBJ26_BACK"), emperor.global_position + Vector3(0, 1.8, 0))
	if sur.eski_mi:
		await _zincir([["SPK_LOOKOUT", "D26_L_BANNER"]])
	while hud.chain_busy():
		await get_tree().process_frame
	_diken_duser(3.2)      # "Kaynaklar orada düştüğünü yazar. Sancak kaldı."
	await _zincir([["SPK_NIHAT", "D26_N_BANNER"]])
	var kt := 0.0
	while kt < 9.0 and not GameState.autotest and player.global_position.distance_to(emperor.global_position) > 7.0:
		await get_tree().process_frame
		if not get_tree().paused:
			kt += get_process_delta_time()
	if GameState.autotest:
		player.face(emperor.global_position + Vector3(0, 1.5, 0))
	emperor.face_toward(player.global_position)
	_clear_line(player.camera.global_position, [emperor])
	if not GameState.autotest:
		emperor.look_target = player      # sözüne başlamadan döner (ilk saniyede sırtı görünüyordu)
		await _yuzune_bak(emperor)
	if player.global_position.distance_to(emperor.global_position) > 5.0:
		emperor.set_meta("afar", true)
	await _zincir([["SPK_EMPEROR", "D26_K_LAST"]])
	emperor.remove_meta("afar")
	emperor.look_target = null
	emperor.rotation.y = 0.0
	hud.set_objective("")
	var walk := create_tween()
	# Yamacın dibine yürür, sonra molozun üstünden gediğe tırmanır
	# Savunanların sırasındaki aralıktan (x −0,6 ile 0,7 arası) geçer: eskiden x 0,5'ten yürüyüp birinin içinden geçiyordu
	walk.tween_property(emperor, "position", sur.on_rubble(_gp(Vector3(0.05, 0, -4.2))), 2.8)
	walk.tween_property(emperor, "position", sur.on_rubble(_gp(Vector3(0.05, 0, -1.4))), 1.6)
	# Son görüntüsü: bakış bir kez ardından döner (oyuncunun yanından geçip kadrajdan çıkıyor, gediğe yürüdüğü görülmüyordu)
	if not GameState.autotest:
		Stage.oyuncu_don(player, sur.on_rubble(_gp(Vector3(0.05, 0, -2.2))) + Vector3(0, 1.3, 0), 1.3)
	for i in 4:
		Vfx.dust(self, sur.on_rubble(_gp(Vector3(randf_range(-2, 2), 0.0, -1.0))) + Vector3(0, 1.0, 0), 1.4)
	await walk.finished
	_dumanda_kaybol(emperor)
	# Gedik aşılır: yeniçeriler içeri girer; "Çekilin" denince Tolga poternaya koşar
	_gedik_asildi()
	hud.set_objective(tr("UI_OBJ26_OUT"), POSTERN + Vector3(0, 1.4, 0))
	await _zincir([["SPK_NIHAT", "D26_N_OUT"], ["SPK_TOLGA", "D26_T_OUT"]])
	var ct := 0.0
	while ct < 14.0 and not GameState.autotest and Vector2(player.global_position.x - POSTERN.x, player.global_position.z - POSTERN.z).length() > 3.2:
		await get_tree().process_frame
		if not get_tree().paused:
			ct += get_process_delta_time()
	_tepe_okcu_cek()
	player.frozen = true
	hud.set_objective("")
	await hud.fade_to(1.0, 1.5, Color.WHITE)


## Gediğin tepesini aşar, içeri dolanların arasında tozun içinde görünmez olur (yamaçta, gözün önünde birden yok oluyordu)
func _dumanda_kaybol(kim: Node3D) -> void:
	if GameState.autotest or sur.eski_mi:
		kim.visible = false
		return
	var a := kim.global_position
	var b := _gp(Vector3(0.05, 0, 2.4))
	var yuru := create_tween()
	yuru.tween_method(func(k: float) -> void:
		if is_instance_valid(kim):
			var q := a.lerp(Vector3(b.x, a.y, b.z), k)
			var fy := Unclip.floor_y(kim, Vector3(q.x, kim.global_position.y, q.z), 1.0, 1.6)
			kim.global_position = Vector3(q.x, kim.global_position.y if is_nan(fy) else fy, q.z), 0.0, 1.0, 2.6)
	for i in 3:
		await get_tree().create_timer(0.75, false).timeout
		if is_instance_valid(kim):
			Vfx.dust(self, kim.global_position + Vector3(0, 1.0, 0.3), 1.4)
	if yuru.is_running():
		await yuru.finished
	if is_instance_valid(kim):
		kim.visible = false


## Son sözünü söyleyenin yüzü ekranın ortasında: dibine girmiş oyuncu bir adım geri basar, bakış yüzüne iner (İmparator'un yüzü
## konuşma kutusunun ardında kalıyordu)
func _yuzune_bak(kisi: Node3D) -> void:
	var k := kisi.global_position
	var g := player.global_position - k
	g.y = 0.0
	if g.length() < 1.9 and g.length() > 0.05:
		var p := k + g.normalized() * 2.2
		p.y = _visible_floor(p)
		if not is_nan(p.y) and not Unclip.in_solid(self, p, 0.3):
			await Stage.walk_player(player, p, 0.0, k + Vector3(0, 1.3, 0), 0.9)
	await Stage.oyuncu_don(player, k + Vector3(0, 1.3, 0), 0.4)


var _hat_dagildi := false
var _diken: Soldier


## Burca bir yeniçeri çıkar, sancağı iki eliyle diker (direk kendi kendine yükseliyordu). Gözcü direk yükselirken bağırır; bakış o
## sürede burca daralır, sonra açılır.
func _sancak_dikilir() -> void:
	var tepe := BANNER_TOWER
	if sur.eski_mi:
		banner.visible = true
		player.face(tepe + Vector3(0, 2.0, 0))
		Audio.sfx("crowd_gasp", -2.0)
		var eski := create_tween()
		eski.tween_property(banner, "position", tepe, 2.4).set_trans(Tween.TRANS_SINE)
		await eski.finished
		return
	# Kulenin oyuncuya bakan yanında, sur yolundan çıkan basamağın başı: orada korkuluk yok, diken adam aşağıdan boydan boya
	# görünür (kulenin ortasında yalnız börkü seçiliyordu)
	var yan := signf(player.global_position.x - tepe.x)
	var en := float(sur.d["OTW"]) * 0.5
	tepe = Vector3(tepe.x + yan * (en - 0.1), tepe.y, sur.dis_yol_z())
	var dip := Vector3(tepe.x + yan * (ceilf((tepe.y - sur.dis_yol_y()) / IstSurlar.STEP_RISE) * 0.42 + 0.6), sur.dis_yol_y(), tepe.z)
	banner.scale = Vector3.ONE * 1.45      # yirmi beş metre öteden, aşağıdan okunsun
	banner.position = tepe + Vector3(0, -5.8, 0)
	var bk := tepe - player.global_position
	banner.rotation.y = atan2(-bk.z, bk.x)      # bez bakışa dik açılır (yandan, ince bir şerit gibi görünüyordu)
	_diken = Soldier.new(Color("b3262d"), "stand", "bork")
	add_child(_diken)
	_diken.set_meta("no_chat", true)
	_diken.set_meta("no_talk", true)
	_diken.global_position = dip      # sur yolundan basamakları koşarak çıkar
	_diken.face_toward(tepe)
	_clear_line(player.camera.global_position, [_diken])
	var f0 := player.camera.fov
	var bak := create_tween().set_trans(Tween.TRANS_SINE)
	bak.tween_property(player.camera, "fov", f0 * 0.58, _dd(1.0))
	await Stage.oyuncu_don(player, tepe + Vector3(0, 2.2, 0), 0.7)
	var dur := tepe + Vector3(yan * 0.42, 0, 0)
	var cik := create_tween()
	cik.tween_method(func(k: float) -> void:
		var q := dip.lerp(dur, k)
		var fy := _visible_floor(q + Vector3(0, 0.5, 0))
		_diken.global_position = Vector3(q.x, q.y if is_nan(fy) else fy, q.z), 0.0, 1.0, _dd(1.6))
	await cik.finished
	_diken.face_toward(tepe)
	await get_tree().create_timer(_dd(0.5), false).timeout      # gövde dönüşünü bitirir, sonra eller direğe
	banner.visible = true
	_diken.rig.lock += 1
	var el := _diken.global_transform.basis.x * 0.02
	Rig.reach(_diken._arm_r, _diken._elbow_r, Vector3(tepe.x, _diken.global_position.y + 1.42, tepe.z) + el, _diken.global_transform.basis * Vector3(0.6, -1.0, -0.2))
	Rig.reach(_diken._arm_l, _diken._elbow_l, Vector3(tepe.x, _diken.global_position.y + 1.08, tepe.z) - el, _diken.global_transform.basis * Vector3(-0.6, -1.0, -0.2))
	Audio.sfx("crowd_gasp", -2.0)
	hud.say_chain([["SPK_LOOKOUT", "D26_L_BANNER"]])
	var up := create_tween()
	up.tween_property(banner, "position", tepe, 2.4).set_trans(Tween.TRANS_SINE)
	await up.finished
	await get_tree().create_timer(_dd(1.0), false).timeout
	var ac := create_tween().set_trans(Tween.TRANS_SINE)
	ac.tween_property(player.camera, "fov", f0, _dd(0.6))
	await ac.finished


## Sancağı diken orada okla vurulup düşer; sancak dikili kalır
func _diken_duser(sonra: float) -> void:
	if not is_instance_valid(_diken):
		return
	await get_tree().create_timer(_dd(sonra), false).timeout
	if not is_instance_valid(_diken):
		return
	_diken.rig.lock = maxi(0, _diken.rig.lock - 1)
	_diken.set_meta("corpse", true)
	if Yigilma.baslat(_diken, {"itme": -_diken.global_transform.basis.z * 0.6, "h": 1.3, "diz": 0.8, "sure": 2.5}) == null:
		_diken.rotation.x = -PI * 0.5
	Audio.sfx_at("fall_scream", _diken, -12.0, 1.0)


## Son savunucular da çekilince saldıranlardan altısı gediğin sırtından içeri iner, peribolosa yayılır
func _gedik_asildi() -> void:
	if sur.eski_mi:
		return
	var n := 0
	for a in attackers:
		if not is_instance_valid(a) or not a.visible or n >= 6:
			continue
		a.global_position = sur.on_rubble(sur.moloz_sirti() + Vector3(-2.4 + n * 0.95, 0, 0.6 + (n % 2) * 1.0))
		_iceri_kos(a, sur.on_rubble(_gp(Vector3(-4.0 + n * 1.3, 0, -3.4 - (n % 2) * 0.9))), n * 0.35)
		n += 1


func _iceri_kos(a: Node3D, yer: Vector3, sonra: float) -> void:
	await get_tree().create_timer(0.1 + sonra, false).timeout
	if is_instance_valid(a):
		await Stage.approach(a, yer, 0.0, 3.0, Vector3.ZERO, _rubble_y)


# ================================================================ şafak: tüfekçi ve hüküm

var gunner: Soldier
## Düello kazanıldı mı. Bizans: yenilirse Tolga yerdeyken tüfekçi ateş eder, uyaramaz (26.3 kapanır).
## Osmanlı (26o): yenilirse Fatih'in girişini kaçırır (kare yok, 26.2).
var _duel_won := true
## Dalga çarpışmalarından kazanılanlar (merdiven başı, gedik ağzı)
var _fights_won := 0


## 6b'de aldığı çakmak ("Ama alırım."): gemiye götürülmeden Tolga'nın avucuna bırakır. Çanta doluysa Tolga ona bırakır.
func _lighter_back() -> void:
	if GameState.given_to("lighter") != "giustiniani":
		return
	await hud.say("SPK_GIUST", "D26_G_LIGHTER_BACK")
	if GameState.gain("lighter", "giust_back_26"):
		# Tolga yerdeki Giustiniani'nin yanına diz çöker, çakmak avucuna bırakılır (4,4 m'den elde beliriyordu)
		var to := giust.global_position + (player.global_position - giust.global_position) * Vector3(1, 0, 1)
		to = giust.global_position + (to - giust.global_position).normalized() * 0.9
		to.y = player.global_position.y
		var tw := create_tween()
		tw.tween_property(player, "global_position", to, 0.05 if Handover.instant() else 0.8).set_trans(Tween.TRANS_SINE)
		await tw.finished
		player.face(giust.global_position + Vector3(0, 0.6, 0))
		player.duck(0.35, 1.6)
		await Handover.take_from(self, player, giust, Handover.item_model("lighter"), "lighter", 1.6)
		await hud.say("SPK_TOLGA", "D26_T_LIGHTER_BACK")
	else:
		await hud.say("SPK_TOLGA", "D26_T_LIGHTER_KEEP")


## Tüfekçi moloz yamacının ardından çıkar, yerini alır, nişana geçer (gediğin ağzında hazır beliriyordu)
func _tufekci_gelir(yer: Vector3) -> void:
	var g := gunner
	g.set_meta("geliyor", true)
	g.pose = "stand"
	g.global_position = sur.on_rubble(yer + Vector3(0.4, 0, 5.4))
	await Stage.approach(g, yer, 0.0, 3.0, Vector3.ZERO, _rubble_y)
	if not is_instance_valid(g):
		return
	g.global_position = yer
	g.face_toward(giust.global_position)
	_nisan_durusu(g)
	g.remove_meta("geliyor")


## Nişan duruşu (Gunner._pose ile aynı): dipçik omuzda, sağ el kabzada, sol el ön kundağın altında. Askerin "aim" pozunda bir kol
## havada kalıyordu.
func _nisan_durusu(g: Soldier) -> void:
	if g.rig == null:
		return
	g.pose = "stand"
	if not g.has_meta("nisanda"):      # her karede yeniden (Gunner gibi): gövde dönerken kurulan duruşta bir kol havada kalıyordu
		g.rig.lock += 1
		g.set_meta("nisanda", true)
	g._body.rotation = Vector3(0, 0.65, 0)
	g._head.rotation.y = -0.6
	var xf := g.global_transform
	Rig.reach(g._arm_r, g._elbow_r, xf * Vector3(0.17, 1.3, 0.11), xf.basis * Vector3(0.6, -1.0, -0.3))
	Rig.reach(g._arm_l, g._elbow_l, xf * Vector3(0.15, 1.33, 0.47), xf.basis * Vector3(-0.8, -1.0, 0.0))


## Gediğin ağzında fitilli tüfeğini Giustiniani'ye doğrultan yeniçeri. Tolga uyarır ya da susar.
## Giustiniani kurtulursa true (Siege.can_hold: Bizans tarafı ve İmparator'un güveni; ya da omzundaki ısınan kutu).
func _dawn_shot() -> bool:
	gunner = Soldier.new(Color("2f5fa8"), "stand", "bork")
	add_child(gunner)
	# Barikatın yıkılan ortasında, fıçı sırasının önünde (eskiden toprak tabyanın içinde duruyordu)
	walls.set_repair(3)
	var tyer := sur.on_rubble(_gp(Vector3(0.9, 0, -0.8)))
	gunner.global_position = tyer
	gunner.set_meta("no_chat", true)
	gunner.face_toward(giust.global_position)
	gunner.equip("handgun")
	if GameState.autotest or sur.eski_mi:
		_nisan_durusu(gunner)
	else:
		_tufekci_gelir(tyer)
	_fx_t = 14.0      # bu sahnede ovadaki rastgele patlamalar durur: dumanı komutanın vurulduğu anı örtüyordu
	giust.look_target = player
	var mid := (gunner.global_position + giust.global_position) * 0.5 + Vector3(0, 1.4, 0)
	var yanasma := sur.on_rubble(_gp(Vector3(-0.6, 0, -5.2)))
	if not sur.eski_mi:      # komutan 3,4 m önde solda, tüfekçi 8 m ötede onun sağında: ikisi tek bakışta
		giust.global_position = _giust_yer if giust.global_position.distance_to(_giust_yer) > 0.6 else giust.global_position
		mid = (gunner.global_position + giust.global_position) * 0.5 + Vector3(0, 1.4, 0)
		yanasma = Person.clear_spot(get_tree(), sur.on_rubble(_gp(Vector3(-5.4, 0, -6.2))), null, 0.8)
	if _yerde:
		pass
	elif player.global_position.distance_to(yanasma) < 14.0 and not GameState.autotest:
		if sur.eski_mi or player.global_position.z < sur.dis_sur_z0() - 0.5:
			await Stage.walk_player(player, yanasma, 0.0, gunner.global_position + Vector3(0, 1.4, 0), 3.0)
		if not sur.eski_mi and Vector2(player.global_position.x - yanasma.x, player.global_position.z - yanasma.z).length() > 1.8:
			await Gecit.iceri_al(player, hud, sur, yanasma)      # yarıkta ya da bir şeye takılı kaldıysa
	else:
		player.global_position = yanasma + Vector3(0, 0.05, 0)
	var tt := 0.0
	while tt < 3.0 and gunner.has_meta("geliyor"):
		await get_tree().process_frame
		if not get_tree().paused:
			tt += get_process_delta_time()
	_t8_sonda("dawn_once")
	_clear_line(player.global_position, [gunner, giust])
	_t8_sonda("dawn_sonra")
	player.face(gunner.global_position + Vector3(0, 1.4, 0))
	await hud.think("SPK_TOLGA", "D26_T_SEE_GUN")      # parantez içinde düşünce: söylenmez
	player.face(mid)
	var pick := 1 if GameState.autotest_variant == "hold_box" else 0
	var c := 1
	if _duel_won:
		c = await hud.choose(["UI_C26G_WARN", "UI_C26G_WATCH"], 4.0, pick)
	else:
		# Düelloda yere serilen Tolga daha kalkamadan tüfekçi nişan alır: uyaracak vakit yok. Ona doğru sürünebilir; yetişemez.
		player.frozen = not _yerde
		await hud.say("SPK_TOLGA", "D26_T_TOO_LATE")
		player.frozen = true
	var armored: bool = GameState.flags.get("giust_armored", false) and Siege.can_hold()
	var warned := c == 0
	GameState.flags["dawn_warned"] = warned
	if warned:
		if not GameState.autotest:
			BattleExtras.cover_briefly(self, 5.0)      # herkes eğilir; yalnız komutan dik durur
		await hud.say("SPK_TOLGA", "D26_T_WARN")
	var trusted := warned and Siege.can_hold()
	if warned and not trusted and not armored:
		await hud.say("SPK_GIUST", "D26_G_NOTRUST")
	# Ateş
	Audio.sfx_at("tufek", gunner, 1.0)
	Vfx.gun_blast(self, gunner.global_position + gunner.global_basis.z * 1.0 + Vector3(0, 1.4, 0), 0.4)
	player.shake(0.3)
	_fx_t = maxf(_fx_t, 5.0)
	Stage.oyuncu_don(player, giust.global_position + Vector3(0, 1.25, 0), 0.3)      # namlu parlar, bakış vurulana döner
	if trusted:
		# Eğilir: kurşun omzunun üstünden surun taşına çarpar (dizler kırılır; gövde dimdik toprağa batıp çıkıyordu)
		giust.set_activity("crouch")
		get_tree().create_timer(_dd(1.5), false).timeout.connect(func() -> void:
			if is_instance_valid(giust) and giust.rig and giust.rig.activity == "crouch":
				giust.set_activity(""))
		Vfx.dust(self, giust.global_position + Vector3(0, 2.2, -1.2), 0.4)
		await hud.say("SPK_GIUST", "D26_G_DUCK")
		return true
	if armored:
		Vfx.dust(self, giust.global_position + Vector3(0.2, 1.45, 0), 0.3)
		if is_instance_valid(_heater):
			_heater.material_override = Props.mat(Color("0e0f12"))     # "kutu kararır"
		await hud.say("SPK_GIUST", "D26_G_BOX")
		return true
	return false


## Giustiniani kurtulduğu an Zaman Bürosu sarsılır: siren, kırmızı çakarlar, tavandan dökülen dosyalar, koridordaki
## "1453" kapısının yazısı titreyip değişir; Nihat elinde boşalan dosyayla koşar, Saniye hoparlörden anons eder.
## Tolga'nın sesi surdan gelir (Büro'da değildir). Sonra kamera sura döner.
var _alarm_on := false
## Büro sahnesindeki tweenler (sarsıntı, düşen kâğıt): Büro silinmeden önce durdurulur (silinen düğümü süren tween
## ve döngü, ara sıra motoru çökertiyordu)
var _alarm_tweens: Array[Tween] = []


func _bureau_alarm() -> void:
	var back_pos := player.global_position
	var look := giust.global_position + Vector3(0, 1.5, 0)
	Audio.sfx("machine_jump", -6.0, 1.3)
	# Büro Tolga'yı savaşın ortasından çeker (v0.99.6): kısa, arızalı girdap
	await hud.play_jump({"from": Siege.date_label(26), "to": tr("UI_JUMP_BUREAU"), "glitch": true, "secs": 1.3,
		"caption": tr("UI_JUMP_CAP_ALARM")})
	await hud.fade_to(1.0, 0.2, Color.WHITE)
	GameState.kurulum_perdesi_ac(scene_file_path, "buro_alarm", false)      # beyaz kararma altında: yalnız nabız
	var b := Bureau.new()
	b.position = Vector3(0, -400, 0)
	add_child(b)
	Audio.ambience("fluorescent")       # Büro: floresan (gece surunun ortamı sürüyordu)
	Audio.music("bureau")
	# Tek WorldEnvironment kalsın: surun ortamı Büro'nunkiyle değişir (sur gizlenir ama sahnede kalır, zamanlayıcıları sürer)
	var wall_env: Environment = walls.env.environment if walls.env else null
	for c in b.get_children():
		if c is WorldEnvironment:
			if walls.env:
				walls.env.environment = (c as WorldEnvironment).environment
			b.remove_child(c)
			c.queue_free()
	var hidden: Array[Node3D] = []
	for c in get_children():
		if c is Node3D and c != b and c != player and (c as Node3D).visible:
			(c as Node3D).visible = false
			hidden.append(c)
	var o := b.global_position
	player.global_position = o + Vector3(0, 0.05, -24.0)
	player.face(o + Vector3(0, 1.5, -4.0))
	# Alarmda Müfide odasından koridora çıkar (masası koridorun doğusundaki odasında; duvarın ardından bağırıyordu)
	if b.mufide:
		b.mufide.position = Vector3(1.3, 0.0, -25.7)
		b.mufide.face_toward(player.global_position)
	if is_instance_valid(b._ld_zeki):
		b._ld_zeki.visible = false      # çay arabasının yolu Müfide'nin durduğu yerden geçiyor
	# Kırmızı çakarlar; tavan lambaları söner
	var lights: Array[OmniLight3D] = []
	for z in [-2.0, -8.0, -14.0, -20.0, -26.0, -32.0]:
		var l := OmniLight3D.new()
		l.light_color = Color("ff2a1a")
		l.omni_range = 9.0
		l.position = Vector3(0, 2.9, z)
		b.add_child(l)
		lights.append(l)
		Props.ball(b, 0.12, Vector3(0, 3.3, z), Color("ff2a1a"), Vector3(1, 0.6, 1), 8, 3.0)
	for n in b.find_children("*", "OmniLight3D", true, false):
		if not (n in lights):
			(n as OmniLight3D).light_energy = 0.15
	# Kapılardaki "1453" yazıları
	var plates: Array[Label3D] = []
	for n in b.find_children("*", "Label3D", true, false):
		var lb := n as Label3D
		# Kameranın yanındaki kapılar da 1453 olur: yazının titreyip değiştiği görülsün
		if lb.text == "1453" or (lb.text.is_valid_int() and absf(lb.global_position.z - (o.z - 24.0)) < 3.0):
			lb.text = "1453"
			plates.append(lb)
	# Nihat koridorun başından koşarak gelir, elinde dosya
	var nihat := Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true,
		"hair": Color("3a2a1e"), "skin": Color("ecb892")})
	b.add_child(nihat)
	nihat.position = Vector3(0.3, 0, -6.0)
	nihat.set_meta("no_chat", true)
	var file := Node3D.new()
	Props.box(file, Vector3(0.32, 0.03, 0.24), Vector3.ZERO, Color("d8b878"))
	EsyaModel.k38_el(file, "dosya")
	nihat.tuck(file)      # koltuğunun altında (yanında havada gidiyordu)
	_alarm_on = true
	_alarm_loop(b, lights, plates)
	GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 0.25, Color.WHITE)
	player.frozen = GameState.autotest      # alarm (47 sn) yerinde donuk dinlenmez: koridorda yürür, kapıların yılına bakar
	var run := nihat.create_tween()
	_alarm_tweens.append(run)
	run.tween_property(nihat, "position", Vector3(0.1, 0, -20.5), _dd(2.2))
	nihat.rotation.y = PI
	await _al("SPK_MUFIDE", "D26_M_ALARM")
	nihat.face_toward(player.global_position)
	nihat.talking = true
	await _al("SPK_NIHAT", "D26_N_ALARM_1")
	nihat.talking = false
	await _al("SPK_TOLGA", "D26_T_ALARM")
	nihat.talking = true
	await _al("SPK_NIHAT", "D26_N_ALARM_2")
	nihat.talking = false
	file.visible = false
	for k in 5:
		_paper(b, nihat.position + Vector3(0.2, 1.2, 0.2), true)
	await _al("SPK_MUFIDE", "D26_M_ALARM_2")
	# Kapının yılı yeni dünyaya döner
	var year: String = {"W10": "1454", "W11": "1455", "W12": "14??"}.get(Siege.pending_world(true), "1454")
	for pl in plates:
		pl.text = year
		pl.modulate = Color("c8262f")
	if GameState.shots_dir != "":
		await get_tree().create_timer(0.8, false).timeout
		await _shot("c26_02b_alarm.png")
	nihat.talking = true
	await _al("SPK_NIHAT", "D26_N_ALARM_3")
	nihat.talking = false
	player.frozen = true
	_alarm_on = false
	await hud.play_jump({"from": tr("UI_JUMP_BUREAU"), "to": Siege.date_label(26), "secs": 1.3})
	await hud.fade_to(1.0, 0.3, Color.WHITE)
	# Önce döngü bitsin ve Büro'yu süren tweenler dursun; sonra Büro görünmez olur ve bir kare sonra silinir
	for tw in _alarm_tweens:
		if tw and tw.is_valid():
			tw.kill()
	_alarm_tweens.clear()
	await get_tree().process_frame
	await get_tree().process_frame
	b.visible = false
	b.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	b.queue_free()
	for c in hidden:
		if is_instance_valid(c):
			c.visible = true
	Duelist.resnap(self)
	if walls.env and wall_env:
		walls.env.environment = wall_env
	Audio.voice_space("outdoor")
	# Büro'nun floresan uğultusu ve müziği surda sürüyordu
	Audio.ambience("amb_battle_b")
	Audio.intensity(0, "walls_night")
	player.global_position = back_pos
	player.face(look)
	await hud.fade_to(0.0, 0.4, Color.WHITE)


## Alarm repliği (ekran görüntüsü modunda beklemeden geçer: orada kimse "devam"a basmaz).
func _al(spk: String, key: String) -> void:
	if GameState.shots_dir != "":
		await get_tree().create_timer(0.6, false).timeout
		return
	if GameState.autotest:
		await hud.say(spk, key)
	else:
		await _zincir([[spk, key]])


## Alarm sürerken: siren, çakarlar, sarsıntılar (yer sallanır), tavandan dökülen dosyalar, titreyen yıl yazıları.
func _alarm_loop(b: Node3D, lights: Array[OmniLight3D], plates: Array[Label3D]) -> void:
	var t := 0.0
	var siren := 0.0
	var quake := 0.4
	while _alarm_on and is_instance_valid(b):
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		if not _alarm_on or not is_instance_valid(b):
			break
		var dt := get_process_delta_time()
		t += dt
		siren -= dt
		quake -= dt
		for i in lights.size():
			if is_instance_valid(lights[i]):
				lights[i].light_energy = 7.0 if fmod(t + i * 0.25, 0.8) < 0.4 else 0.5
		if siren <= 0.0:
			siren = 2.3
			Audio.sfx("alarm_klaxon", -8.0)
		if quake <= 0.0:
			quake = randf_range(1.1, 2.0)
			Audio.sfx("rumble", -3.0, randf_range(0.8, 1.1))
			player.shake(0.5)
			var jolt := b.create_tween()
			_alarm_tweens.append(jolt)
			jolt.tween_property(b, "position:x", randf_range(-0.06, 0.06), 0.06)
			jolt.tween_property(b, "position:x", 0.0, 0.1)
			for k in 3:
				_paper(b, Vector3(randf_range(-1.6, 1.6), 3.3, randf_range(-26.0, -16.0)))
		for pl in plates:
			if is_instance_valid(pl) and pl.modulate != Color("c8262f"):
				pl.text = ["1453", "14?3", "1 453", "145_"][int(t * 9.0) % 4]


## Tavandan (ya da Nihat'ın dosyasından) dökülen bir kâğıt: dönerek yere iner, orada kalır.
func _paper(b: Node3D, from: Vector3, scatter := false) -> void:
	var p := SavasAlani.kagit(b, from, Vector3(randf_range(-40, 40), randf_range(0, 360), 0))
	var to := from + Vector3(randf_range(-1.2, 1.2) if scatter else randf_range(-0.4, 0.4), 0, randf_range(-1.2, 1.2) if scatter else 0.0)
	to.y = 0.02
	var tw := p.create_tween().set_parallel()
	_alarm_tweens.append(tw)
	tw.tween_property(p, "position", to, randf_range(1.0, 1.8)).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "rotation", Vector3(0, randf_range(0, TAU), 0), 1.6)


## Oyuncudan hedeflere giden görüş çizgisindeki savunucuları kenara çeker (tüfekçiyi ve komutanı kimse örtmesin).
## sn > 0: oyuncu bakarken birden yer değiştirmez, o sürede yana yürür.
func _clear_line(from: Vector3, targets: Array, sn := 0.0) -> void:
	# Kenara çekildiği yer görünen zeminde (moloz yamacında yüksekliği değişir), bir katının ya da başkasının içi değil
	Unclip.clear_line(self, from, targets, [giust, emperor, player], sn)


## Hücum püskürtülür: Giustiniani ayakta kalır, adamları gediği tutar, yeniçeriler geri çekilir. Şehir o sabah düşmez.
func _hold() -> void:
	phase = "held"          # hücum biter: ok yağmuru, kazan dökme ve patlamalar "wave3" sürdükçe akıyor, oklar gökte asılı kalıyordu
	gunner.queue_free()
	# Tarih kırıldı: aynı anda zamanın dışında, Büro'da kırmızı alarm
	await _bureau_alarm()
	player.frozen = GameState.autotest      # hat tutuldu: çekilişi gedikten, kendi gözüyle izler
	await _zincir([["SPK_GIUST", "D26_G_STAY"], ["SPK_DEFENDER", "D26_S_STAY"]])
	for a in attackers:
		if is_instance_valid(a):
			_cekil(a, 30.0, 9.0)
	await get_tree().create_timer(_dd(1.2), false).timeout
	await _zincir([["SPK_LOOKOUT", "D26_L_RETREAT"]])
	if assault:
		assault.victory()
	Audio.ambience("amb_wall_day")
	walls.make_dawn(0.3)
	# İmparator gediğe gelir, Giustiniani'nin yanında durur (dumana yürümez)
	emperor.visible = true
	# Yüksekliği yamaçtan (Giustiniani'ninkinden değil: yamaç orada daha alçak, havada duruyordu)
	var durak := sur.on_rubble(Vector3(giust.position.x + 1.3, 0.0, giust.position.z - 0.8))
	emperor.position = durak
	if not GameState.autotest and not sur.eski_mi:      # poternadan yürüyerek gelir (komutanın yanında birden beliriyordu)
		emperor.position = sur.on_rubble(_imparator_yeri())
		await Stage.approach(emperor, durak, 0.0, 3.0, Vector3.ZERO, _rubble_y)
	emperor.look_target = player
	player.frozen = true
	# İmparator, gediğe bakan bir savunucunun sırtının ardında kalıyordu: sözü ve tespit karesi boyunca görünmüyordu
	_clear_line(player.camera.global_position, [emperor, giust], 0.0 if GameState.autotest else 0.7)
	player.face(emperor.global_position + Vector3(0, 1.5, 0))
	var ans: String = GameState.chapter_outcomes.get(12, "")
	if ans.begins_with("12B") or GameState.autotest:
		await hud.say("SPK_EMPEROR", "D26_K_HOLD_%s" % {"12B.2": "2", "12B.3": "3"}.get(ans, "1"))
	else:
		# 12B oynanmadıysa Tolga "Söyleyemem" dememiştir: İmparator yalnız başıyla selam verir
		emperor.emote("nod")
		await get_tree().create_timer(_dd(1.8), false).timeout
	# Tespit karesi: gedikte ayakta kalan komutan ve İmparator
	var target := Node3D.new()
	add_child(target)
	target.global_position = (giust.global_position + emperor.global_position) * 0.5 + Vector3(0, 1.4, 0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ26_HOLD_PHOTO"), target.global_position)
	cam = TespitCam.new(player, hud, target, "siege26")
	var kare := tr("UI_OBJ26_HOLD_PHOTO").get_slice(": ", 1)
	cam.kare_adi = kare.left(1).to_upper() + kare.substr(1)      # "Ayasofya'da Sultan" yazıyordu: bu yolda şehir düşmedi
	hud.add_child(cam)
	cam.max_dist = 30.0
	cam.cone_deg = 16.0
	cam.hepsi = [giust, emperor]
	cam.taken.connect(func(path: String): _photo = path)
	if not GameState.autotest:
		_clear_line(player.camera.global_position, [emperor, giust], 0.6)      # oyuncu sözden sonra yer değiştirdiyse
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")
	# Nihat'ın hesabı (≈35 sn) gedikte serbestken dinlenir: çekilen ordu, ayakta kalan hat görülür
	player.frozen = GameState.autotest
	await _zincir([["SPK_NIHAT", "D26_N_HOLD"], ["SPK_TOLGA", "D26_T_HOLD"], ["SPK_NIHAT", "D26_N_HOLD_2"]])
	_outcome = "26.3"
	Siege.record(26, _photo, "SIEGE_NOTE_26_3")
	Siege.resolve(true)
	# Şehir düşmediği için Galata (27) ve Büro kapanışı yok: dönüş buradan (eskiden siege_done kurulmuyordu,
	# Bölüm 15'te müdürün "bir ay" sorusu bu yolda hiç gelmiyordu)
	# Büro'nun zimmet telefonu (17'de verildi) 27'nin Büro kapanışında iade ediliyordu; o kapanış bu yolda yok
	var phone_back: bool = GameState.flags.get("bureau_phone", false) and GameState.has_item("phone")
	if phone_back:
		await _zincir([["SPK_NIHAT", "D26_N_PHONE_BACK"]])
		player.show_prop("phone", 2.4)
		await _zincir([["SPK_TOLGA", "D26_T_PHONE_BACK"]])
	await _zincir([["SPK_NIHAT", "D26_N_RETURN"], ["SPK_TOLGA", "D26_T_RETURN"]])
	player.frozen = true
	GameState.flags["siege_done"] = true
	Siege.fes_geri()
	Audio.sfx("machine_jump", -4.0)
	await hud.fade_to(1.0, 1.5, Color.WHITE)
	if phone_back:                       # Büro telefonu atlamada geri alır
		GameState.lose("phone", "bureau_return")
		GameState.flags.erase("bureau_phone")
	await hud.card([[tr("UI_ACT4_END_HOLD"), 34, Color("f2e6c9")],
		[tr(GameState.line_variant("UI_ACT4_END_SUB")) % [Siege.page_count(), Siege.page_total()], 18, Color(1, 1, 1, 0.75)]], 3.5)
	hud.clear_card()


## Yaralı Giustiniani'nin taşınma pozu. _carry_at: gövdenin ortası (yerde); dir: başın yönü (poterna).
## h: sırtın yerden yüksekliği; k: 0 ayakta → 1 sırt üstü yatmış. Gövde zeminin (moloz yamacı) eğimine yaslanır.
var _carry_at := Vector3.ZERO


## Komutanı poternaya Tolga taşır (v0.99.95; eskiden iki savunucu taşırken Tolga bakıyordu): ayak ucundaki savunucunun
## yerini alır, baş ucundaki geri geri yürür. Tolga yürür, sedyesiz taşıma: koşmak ya da sert dönmek yarayı sarsar
## (gösterge; uca varınca Giustiniani inler, Tolga sendeler, bir an durulur). Arkada yeniçeriler gediğe doluşur.
var giust_jolts := 0
var _carrying_giust := false
var _ara_i := 0
## TAŞIMA-8: taşıma yürüyüşünün süresi (sn; oyun saati, autotest ölçüm satırı TASIMA8 tasima)
var _tasima_t := 0.0


func _carry_giust(dir: Vector3) -> void:
	# Ayak ucundaki savunucu yana çekilir; Tolga onun yerini alır
	var helper: Person = bearers[1]
	bearers.remove_at(1)
	helper.set_activity("")
	var feet_spot := _carry_at - dir * 1.35
	var side := dir.cross(Vector3.UP).normalized()
	# Çekildiği yer doluysa (şafak atışında görüş çizgisinden itilen savunucu orada) öbür yana: yeni sette yardımcı onun
	# üstüne çekiliyordu (VISAUDIT overlap 1,5; 0,5; 10,6). Boşsa eskisiyle aynı yer.
	var cek := helper.global_position + side * 1.4
	if Unclip.crowded(helper, cek, 0.7):
		cek = helper.global_position - side * 1.4
	Stage.approach(helper, cek, 0.0, 1.6, Vector3.ZERO, _rubble_y)
	await Stage.walk_player(player, feet_spot, 0.0, giust.global_position + Vector3(0, 0.4, 0), 4.0)
	player.face(giust.global_position + dir * 0.6 + Vector3(0, 0.3, 0))
	bearers[0].set_activity("carry")
	bearers[0].set_meta("no_audit", true)      # poternadan içeri girer (kapı surun yüzünde)
	bearers[0].set_meta("geri_yuru", true)     # baş ucunda geri geri yürür: gövde gidiş yönüne dönmesin (Person)
	giust.set_meta("geri_yuru", true)
	giust.set_meta("carried", true)
	player.duck(0.5, 0.7)
	await hud.say("SPK_TOLGA", "D26_T_LIFT")
	# Kaldırırlar: Tolga ayaklardan (iki el bileklerde), savunucu koltuk altlarından
	var hand_back := player._hand_shown
	player.show_remote(true)
	player.stow_hands(true)      # iki eli yaralıda: tekerlek ve rakam tuşuyla ele eşya gelmez
	player.hold_both(Vector3(-0.13, 0.36, 0.02), Vector3(0.13, 0.36, 0.02), giust)      # iki el baldırlarında
	Audio.sfx("zorlan", -4.5, 0.96)
	var lift := create_tween()
	lift.tween_method(func(h: float): _carry_pose(dir, h, 1.0), 0.15, 0.85, 0.05 if GameState.autotest else 0.8).set_ease(Tween.EASE_OUT)
	await lift.finished
	if chaos:
		chaos.rout()     # komutanın götürüldüğünü gören Cenevizliler ve ardından ötekiler dağılır (bozgun)
	hud.bark("SPK_DEFENDER", "D26_S_SHIP", 3.0)
	player.speed_mult = 0.5
	player.frozen = false
	# Ara geçitler iç kulenin önünden dolandırır (ObjectiveMarker.yol): işaret düz çizgide kulenin içini gösteriyordu
	hud.set_objective(tr("UI_OBJ26_CARRY"), ObjectiveMarker.yol(_tasima_yolu().map(func(v: Vector3) -> Vector3: return v + Vector3(0, 1.4, 0))
			+ [POSTERN + Vector3(0, 1.2, 0)]))
	var meter := BalanceMeter.new()
	meter.label_text = tr("UI_CH26_JOLT")
	hud.add_child(meter)
	meter.place_bottom()
	meter.visible = false
	var cdir := dir
	var jolt := 0.0
	var stop_t := 0.0
	# Yeni sette varış kapının tam önü (yarım metre solda kalıyordu: kapıya düz yürüyende bir şey olmuyordu)
	var arrive := Vector3(POSTERN.x, 0.0, POSTERN.z) - dir * 1.6 if sur.eski_mi else Vector3(POSTERN.x, 0.0, POSTERN.z + 1.6)
	_carrying_giust = true
	var en_yakin := INF
	var son_uz := INF
	var cagri := 0.0
	while Vector2(player.global_position.x - arrive.x, player.global_position.z - arrive.z).length() > 1.2:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		_tasima_t += dt
		if GameState.autotest:
			# Yeni sette doğrudan çizgi iç kulenin içinden geçer: bot önce kulenin önündeki ara noktaya yürür
			var hedef := arrive
			var yol := _tasima_yolu()
			if _ara_i < yol.size():
				hedef = yol[_ara_i]
				if Vector2(player.global_position.x - hedef.x, player.global_position.z - hedef.z).length() < 0.8:
					_ara_i += 1
			var to := hedef - player.global_position
			to.y = 0.0
			player.global_position += to.normalized() * minf(to.length(), (2.0 if GameState.flags.get("trailer", false) else 5.0) * dt)
			var fy := _visible_floor(player.global_position)
			if not is_nan(fy):
				player.global_position.y = fy + 0.05
			player.face(player.global_position + to.normalized() * 4.0 + Vector3(0, 1.2, 0))
		# Gövde Tolga'nın önünde, bakışın yönüne gecikmeyle döner (sedye dümen gibi)
		var fwd := -player.camera.global_basis.z
		fwd.y = 0.0
		if fwd.length() > 0.01:
			fwd = fwd.normalized()
			var turn := absf(cdir.signed_angle_to(fwd, Vector3.UP))
			cdir = cdir.slerp(fwd, clampf(dt * 2.2, 0.0, 1.0)).normalized()
			# Sarsıntı: koşu (yük altındaki yürüyüşe göre), sert dönüş
			var spd := Vector2(player.velocity.x, player.velocity.z).length()
			var walk := Player.WALK * player.hiz()
			if not GameState.autotest:
				jolt += (maxf(0.0, spd - walk * 1.1) * 0.5 + maxf(0.0, turn - 0.5) * 1.2) * dt
		jolt = move_toward(jolt, 0.0, 0.3 * dt)
		meter.visible = jolt > 0.3
		meter.value = clampf(jolt, 0.0, 1.0)
		if jolt >= 1.0:
			giust_jolts += 1
			jolt = 0.35
			stop_t = 1.2
			Audio.stinger("hurt", -10.0)
			hud.bark("SPK_GIUST", "D26_G_JOLT_%d" % mini(giust_jolts, 2), 2.6)
			player.stagger(0.6)
		# Ters yöne götüreni baştaki savunucu tutar: ayak sürür, kapıyı bağırır; kapıya dönünce adım açılır
		var uz := Vector2(player.global_position.x - arrive.x, player.global_position.z - arrive.z).length()
		en_yakin = minf(en_yakin, uz)
		var ters := uz > en_yakin + 4.0 and uz >= son_uz - 0.002
		son_uz = uz
		cagri = maxf(0.0, cagri - dt)
		if ters and cagri <= 0.0 and not hud.line_open and not GameState.autotest:
			cagri = 9.0
			bearers[0].emote("point")
			hud.bark("SPK_DEFENDER", "D26_S_SHIP", 3.0)
		if stop_t > 0.0:
			stop_t -= dt
			player.speed_mult = 0.15
		else:
			player.speed_mult = 0.18 if ters else 0.5
		_carry_at = player.global_position + cdir * 1.35
		_carry_pose(cdir, 0.85, 1.0)
	meter.queue_free()
	_carrying_giust = false
	if GameState.autotest:
		print("TASIMA8 tasima sure=%.1f set=%s" % [_tasima_t, "eski" if sur.eski_mi else "yeni"])
	player.frozen = true
	player.speed_mult = 1.0
	hud.set_objective("")
	# Poternanın eşiği: baş kapıya girer, Tolga ayaklarını yere bırakır; savunucu komutanı koltuk altından karanlık geçide çeker
	# (kapının önünde yan dönmüş havada asılı kalıp gözün önünde yok oluyordu)
	var from := _carry_at
	var ice := dir if sur.eski_mi else Vector3(0, 0, -1)
	var to := Vector3(POSTERN.x, 0.0, POSTERN.z) + (-dir * 0.2 if sur.eski_mi else Vector3(0, 0, 0.35))
	var last := create_tween()
	last.tween_method(func(k: float):
		_carry_at = from.lerp(to, k)
		_carry_pose(cdir.slerp(ice, k).normalized(), 0.85, 1.0), 0.0, 1.0, 0.05 if GameState.autotest else 0.9)
	await last.finished
	player.release_both()
	player.stow_hands(false)
	if not sur.eski_mi:
		var ceki := create_tween()
		ceki.tween_method(func(k: float):
			_carry_at = to + ice * (3.6 * smoothstep(0.12, 1.0, k))
			_carry_pose(ice, 0.85, 1.0, lerpf(0.85, 0.12, smoothstep(0.0, 0.25, k))), 0.0, 1.0, 0.05 if GameState.autotest else 2.6)
		await ceki.finished
	if not hand_back:
		player.show_remote(false)
	for n: Node3D in [giust] + bearers:
		n.visible = false


## ayak: ayak ucunun yüksekliği (verilmezse h: gövde düz)
func _carry_pose(dir: Vector3, h: float, k: float, ayak := -1.0) -> void:
	var feet := _carry_at - dir * 0.9
	var head := _carry_at + dir * 0.9
	# Görünen zemin (yamaç formülü gediğin iç yanında toprağın yarım metre üstündeydi: vurulan komutan havada duruyordu)
	feet.y = sur.moloz_y(feet.x, feet.z)
	head.y = sur.moloz_y(head.x, head.z)
	var ffy := _visible_floor(feet)
	if not is_nan(ffy):
		feet.y = ffy
	var hfy := _visible_floor(head)
	if not is_nan(hfy):
		head.y = hfy
	var ah := h if ayak < 0.0 else ayak
	var along := (head - feet + Vector3(0, h - ah, 0)).normalized()
	# Ayakta (k 0): ayakları yerde dik; yatmış (k 1): ayaklardan başa uzanan çizgi boyunca, h kadar yukarıda
	var up_stand := Vector3.UP
	var lying_up := along                      # Person'un yerel +Y'si (ayaktan başa) gövde boyunca
	var up := up_stand.slerp(lying_up, k).normalized()
	var fwd_flat := Vector3(dir.x, 0, dir.z).normalized()
	var face := fwd_flat.slerp(Vector3.UP, k).normalized()      # yatınca yüzü göğe
	var x := up.cross(face).normalized()
	face = x.cross(up).normalized()
	var base := feet + Vector3.UP * lerpf(0.0, ah, k)
	giust.global_transform = Transform3D(Basis(x, up, face), base)
	if k >= 1.0:
		for i in bearers.size():
			var b: Person = bearers[i]
			b.global_position = _bearer_spot(dir, i)
			b.rotation.y = atan2(dir.x, dir.z) + (0.0 if i == 1 else PI)


## Taşıyıcının yeri: 0 başta (koltuk altları; önde, geri geri yürür), 1 ayak ucunda (arkada).
func _bearer_spot(dir: Vector3, i: int) -> Vector3:
	var p := _carry_at + dir * (1.35 if i == 0 else -1.35)
	p.y = sur.moloz_y(p.x, p.z)
	# Görünen zemin: gediğin iç yanında yamaç formülü (ve onun görünmez çarpışma kutusu) görünen toprağın yarım metre
	# üstünde kalıyordu (taşıyıcı havada). Yalnız görünen gövdeler sayılır (denetçinin ölçüsü)
	var fy := _visible_floor(p)
	if not is_nan(fy):
		p.y = fy
	return p


var _zemin_q: PhysicsRayQueryParameters3D      # HIZ: her çağrıda (yürüyen her saldıran, her kare) yeniden kurulmaz

func _visible_floor(p: Vector3) -> float:
	if _zemin_q == null:
		_zemin_q = PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)
	var q := _zemin_q
	q.from = p + Vector3(0, 1.0, 0)
	q.to = p + Vector3(0, -1.6, 0)
	var disi: Array[RID] = []
	q.exclude = disi
	var uzay := get_world_3d().direct_space_state
	# Üstte yatan komutanın ve kalabalığın gövde parçaları çok: 6 denemede zemine inilemiyor, NAN dönüyordu (taşıyıcı
	# moloz formülünün yarım metre yüksek değerinde, havada kalıyordu)
	for i in 24:
		var h := uzay.intersect_ray(q)
		if h.is_empty():
			break
		# Yalnız görünen sabit zemin (yerde yatan komutanın, taşıyanların gövdesi değil)
		# (komutanın ve kalabalığın gövde parçaları da StaticBody: denetçi gibi kişinin parçası zemin sayılmaz)
		if h["collider"] is StaticBody3D and Unclip.visible_body(h["collider"]) and not _person_part(h["collider"]):
			return (h["position"] as Vector3).y
		disi.append((h["collider"] as CollisionObject3D).get_rid())
		q.exclude = disi
	return NAN


func _person_part(n: Node) -> bool:
	while n != null:
		if n is Person or n is Soldier or n is Hikmet:
			return true
		n = n.get_parent()
	return false


## Girişin sahnesi: hendek dolgusu, iki yanda yeniçeriler, at ve Sultan, arkada vezirler.
func _entry_stage() -> Dictionary:
	if not sur.eski_mi:
		return _entry_stage_yeni()
	# Hendek, gedik önünde toprakla doldurulmuş (atın yolu)
	Props.box(walls, Vector3(8.0, 3.0, 17.0), Vector3(0, -1.5, 28.0), Color("6a5a40"))
	var line: Array[Node3D] = []
	# Yolun iki yanı: hendek dolgusunun üstü (dışarıda) ve peribolos (içeride); moloz yamacında kimse durmaz
	var zs := [32.0, 28.5, 25.0, 21.5, 8.0, 4.5, 1.0]      # iç surun (z -4..-0.6) içinde kimse durmaz
	for i in zs.size() * 2:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z: float = zs[i / 2]
		var s := Soldier.new(Color("2f5fa8") if i % 3 != 2 else Color("b3262d"), "stand", "bork")
		s.position = Vector3(side * 3.0, 0.0, z)
		s.position.y = _entry_ground(s.position)
		s.rotation.y = -side * PI * 0.5
		add_child(s)
		s.equip("spear")
		line.append(s)
	# Peribolos (surlar arası) ve şehir tarafı: iki yanda saf saf yeniçeriler, sancaklar; hepsi yola dönük
	for side: float in [-1.0, 1.0]:
		for row in 2:
			for k in 7:
				var z := 11.0 - k * 2.0
				var x := side * (4.4 + row * 1.3) + randf_range(-0.15, 0.15)
				if z < 0.0 or (side > 0.0 and z < 5.0):
					continue
				var s := Soldier.new([Color("2f5fa8"), Color("b3262d"), Color("3a6b3a"), Color("8a6a4a")][(row + k) % 4], "stand", "bork" if (row + k) % 3 != 0 else "turban")
				s.set_meta("no_talk", true)
				s.position = Vector3(x, 0.0, z + randf_range(-0.2, 0.2))
				s.rotation.y = -side * PI * 0.5 + randf_range(-0.2, 0.2)
				add_child(s)
				s.equip(["spear", "sword_shield", "spear"][(row + k) % 3])
				line.append(s)
		for k in 2:
			var bp := Node3D.new()
			bp.position = Vector3(side * 7.5, 0, 9.0 - k * 8.0)
			add_child(bp)
			Props.make_solid(Props.cyl(bp, 0.05, 5.0, Vector3(0, 2.5, 0), Color("4a3420"), Vector3.ZERO, 5))
			Props.ball(bp, 0.12, Vector3(0, 5.1, 0), Color("d8b040"), Vector3.ONE, 6)
			preload("res://scripts/world/ist/kumas.gd").bayrak(bp, Vector3(0, 4.88, -0.04 * side), Vector3(0, 0, -side), 2.0, 1.3, Color("b3262d") if k == 0 else Color("2e6a3a"), [], 8, "Sancak")
			line.append(bp)
	var horse := Horse.new(Color("e4e0d8"), Color("b3262d"), "at_sultan")
	add_child(horse)
	var sultan := Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true,
		"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
	horse.mount(sultan)
	horse.position = Vector3(0, 0, 44.0)
	horse.rotation.y = PI
	var retinue: Array[Node3D] = []
	for i in 4:
		var v := Person.new({"coat": [Color("2f4a6a"), Color("3a6b3a"), Color("f0e8d8"), Color("6a4a2c")][i], "pants": Color("2a2a30"),
			"hat": "turban", "beard": true, "robe": [Color("2f4a6a"), Color("3a6b3a"), Color("f0e8d8"), Color("6a4a2c")][i]})
		v.set_meta("gderi_tip", "osm_vezir")      # G25b: kadro modeli tipi
		v.set_meta("no_talk", true)
		v.set_meta("no_chat", true)      # yol boyundaki yeniçerilerle sohbete dönüp yanlış tarafa bakmasın
		v.position = Vector3(-1.0 + (i % 2) * 2.0, 0, 47.5 + (i / 2) * 1.6)
		v.rotation.y = PI
		add_child(v)
		retinue.append(v)
	return {"line": line, "horse": horse, "sultan": sultan, "retinue": retinue}


## TAŞIMA-8 — yeni setin giriş sahnesi. Hendek gediğin önünde zaten dolu (setin Dolgu'su, SurSetSahne.dolgu 1: 29 Mayıs).
## Saflar: dolgunun iki yanında (dışarıda) ve gediğin iç yanında, peribolosta (iç kulenin eteği ve ok sandığı dışında).
## Romanos koridoru ve caddenin başındaki saflar _entry'de, ekran kararınca kurulur (aynı listeye eklenir).
func _entry_stage_yeni() -> Dictionary:
	var line: Array[Node3D] = []
	var z0 := sur.hendek_z0()
	var z1 := sur.hendek_z1()
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := lerpf(z1 - 2.0, z0 + 2.0, float(i / 2) / 3.0)
		var s := Soldier.new(Color("2f5fa8") if i % 3 != 2 else Color("b3262d"), "stand", "bork")
		s.position = Vector3(side * 3.2, 0.0, z)
		s.position.y = _entry_ground(s.position)
		s.rotation.y = -side * PI * 0.5
		add_child(s)
		s.equip("spear")
		line.append(s)
	# Gediğin iç yanı (peribolos): iki yanda saf; sağda iç kulenin eteği (z ≤ 8), solda ok sandığı ve oyuncunun yeri boş
	for side: float in [-1.0, 1.0]:
		for row in 2:
			for k in 3:
				var z := sur.gedik_onu().z - 0.6 - k * 1.0
				# Soldakiler yarım metre geride: oyuncu onların önünde, yolun kenarında durur (Sultan'ın önünü kapatıyorlardı)
				var x := side * ((4.6 if side > 0.0 else 5.1) + row * 1.2) + randf_range(-0.12, 0.12)
				var s := Soldier.new([Color("2f5fa8"), Color("b3262d"), Color("3a6b3a"), Color("8a6a4a")][(row + k) % 4], "stand", "bork" if (row + k) % 3 != 0 else "turban")
				s.set_meta("no_talk", true)
				s.position = Vector3(x, 0.0, z + randf_range(-0.15, 0.15))
				s.position.y = _entry_ground(s.position)
				s.rotation.y = -side * PI * 0.5 + randf_range(-0.2, 0.2)
				add_child(s)
				s.equip(["spear", "sword_shield", "spear"][(row + k) % 3])
				line.append(s)
	for side: float in [-1.0, 1.0]:
		var bp := Node3D.new()
		bp.position = Vector3(side * 7.6, 0, sur.gedik_onu().z - 1.2)
		add_child(bp)
		Props.make_solid(Props.cyl(bp, 0.05, 5.0, Vector3(0, 2.5, 0), Color("4a3420"), Vector3.ZERO, 5))
		Props.ball(bp, 0.12, Vector3(0, 5.1, 0), Color("d8b040"), Vector3.ONE, 6)
		preload("res://scripts/world/ist/kumas.gd").bayrak(bp, Vector3(0, 4.88, -0.04 * side), Vector3(0, 0, -side), 2.0, 1.3, Color("b3262d") if side < 0.0 else Color("2e6a3a"), [], 8, "Sancak")
		line.append(bp)
	var horse := Horse.new(Color("e4e0d8"), Color("b3262d"), "at_sultan")
	add_child(horse)
	var sultan := Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true,
		"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
	horse.mount(sultan)
	horse.position = Vector3(0, 0, z1 + 8.0)
	horse.position.y = _entry_ground(horse.position)
	horse.rotation.y = PI
	var retinue: Array[Node3D] = []
	for i in 4:
		var v := Person.new({"coat": [Color("2f4a6a"), Color("3a6b3a"), Color("f0e8d8"), Color("6a4a2c")][i], "pants": Color("2a2a30"),
			"hat": "turban", "beard": true, "robe": [Color("2f4a6a"), Color("3a6b3a"), Color("f0e8d8"), Color("6a4a2c")][i]})
		v.set_meta("gderi_tip", "osm_vezir")      # G25b: kadro modeli tipi
		v.set_meta("no_talk", true)
		v.set_meta("no_chat", true)
		v.position = Vector3(-1.0 + (i % 2) * 2.0, 0, z1 + 11.5 + (i / 2) * 1.6)
		v.position.y = _entry_ground(v.position)
		v.rotation.y = PI
		add_child(v)
		retinue.append(v)
	return {"line": line, "horse": horse, "sultan": sultan, "retinue": retinue}


## TAŞIMA-8 — yeni sette giriş: Sultan dolgudan gediğin tepesine çıkar, durur, şehre bakar ("gediğin üstünden"). Mesoteikhion
## diliminde iç surda kapı yok, Romanos koridoru (iç kapıdan dış kapıya iki yan duvar) peribolostan kapalı (karar 11-A:
## kapı Romanos'ta): ekran kararır; alay Romanos'un dış kapısından koridora, iç kapıdan caddeye girer, oyuncu caddenin
## başında, kapının şehir yanında ("Aziz Romanos Kapısı'ndan içeri girdiniz"). FallenCity iç kapının şehir yanında
## (SurSet.sehir_ofs). Dönen: caddenin çerçevedeki kaydırması (eski 0).
func _entry_romanos(horse: Horse, retinue: Array[Node3D], line: Array[Node3D]) -> Vector3:
	var ro := sur.romanos()
	var co := sur.sehir_ofs(float(ro["x"]))
	player.frozen = true
	await hud.fade_to(1.0, 0.8)
	walls.open_inner_gate()
	# Koridor ve kapının şehir yanı: iki yanda saf (koridorun ortası açık); caddenin başı FallenCity'nin kendi kalabalığı
	var rx := float(ro["x"])
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		# koridorun iki ucundaki sur dibi eteklerinin (≈ 3 m) dışında (eteğe 0,15 m gömülüyorlardı: VISAUDIT sunk)
		var z := lerpf(float(ro["dis_z0"]) - 3.4, float(ro["ic_z1"]) + 3.4, float(i / 2) / 3.0)
		var s := Soldier.new(Color("2f5fa8") if i % 3 != 2 else Color("b3262d"), "stand", "bork")
		s.set_meta("no_talk", true)
		s.position = Vector3(rx + side * 1.75, 0.0, z)
		s.rotation.y = -side * PI * 0.5
		add_child(s)
		s.equip("spear")
		line.append(s)
	# At iç kapının önünden başlar: koridorun 13 m'si boşuna bekletiyordu
	horse.position = Vector3(rx, 0.0, minf(float(ro["dis_z0"]) - 0.5, float(ro["ic_z1"]) + 2.0))
	horse.rotation.y = PI
	_co = co
	_kafile_kur(co.z - 47.0)      # esir kafilesi caddenin ilerisinde, yol kenarında bekler (oyuncunun önünde beliriyordu)
	for i in retinue.size():
		retinue[i].position = horse.position + Vector3(-1.0 + (i % 2) * 2.0, 0, 3.0 + (i / 2) * 1.6)
		retinue[i].rotation.y = PI
	_trail = [horse.position]
	player.global_position = co + Vector3(2.6, 0.05, -9.5)
	player.face(Vector3(rx, 2.4, float(ro["ic_z1"])))
	await get_tree().create_timer(0.3, false).timeout
	await hud.fade_to(0.0, 0.8)
	return co


## Osmanlı yanının sahnesi mi. Yalnız taraf bayrağına bakılınca bölüm menüden tek başına açıldığında sur içinin sözleri
## çalınıyordu (su taşıyan Tolga'ya "Bizans pelerinini çıkarın")
func _osmanli_yani() -> bool:
	return Siege.side() == "O" or scene_file_path.get_file().begins_with("chapter26o")


## Söz, söyleyen görülecek yakınlıktayken başlar: geride kalan oyuncu en çok sn saniye beklenir (50 m öteden duyuluyordu)
func _yakina_gelsin(kim: Node3D, m: float, sn: float) -> void:
	var t := 0.0
	while not GameState.autotest and t < sn and is_instance_valid(kim) and kim.global_position.distance_to(player.global_position) > m:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		t += get_process_delta_time()


## Öğle: Sultan Mehmed beyaz atıyla gedikten (Topkapı / Aziz Romanos Kapısı yanı) şehre girer. Yeniçeriler yolun iki
## yanında; vezirler ve ulema arkasında. Tolga moloz yamacının yanında, kalabalığın arasında izler.
func _entry() -> void:
	phase = "entry"
	for a in attackers:
		a.queue_free()
	attackers.clear()
	# Alayın yolundaki ölüler kaldırılmıştır (at gediğin tepesinde bir ölünün üstünde duruyordu); yolun kenarındakiler kalır
	for c: Node3D in Duelist._corpses.filter(func(n: Variant) -> bool: return is_instance_valid(n)) + _dusenler:
		if is_instance_valid(c) and is_ancestor_of(c) and absf(c.global_position.x) < 4.2:
			c.visible = false
	Duelist.dismiss_idle(self)      # sabahki çarpışmadan kalan dost düellocular yol boyu dizilen yeniçerilerin içinde kalmasın
	for k in _nisancilar:
		if is_instance_valid(k):
			k.call("dur")
	_nisancilar.clear()
	if is_instance_valid(_diken):
		_diken.visible = false
	for n: Node3D in [giust, emperor, banner, _sur_okcu] + defenders + bearers + ladders:
		if n:
			n.visible = false
	if is_instance_valid(gunner):
		gunner.visible = false
	walls.set_repair(0)
	walls.make_day()
	if assault:
		assault.victory()
	if walls.field:
		walls.field.victory()
	Garrison.clear(get_tree())
	# Savunanların merdivenleri kaldırıldı (içinden geçen olmasın)
	for l in get_tree().get_nodes_in_group("ladder"):
		(l as Node3D).visible = false
	# Sabah hücumundan kalanlar: kalkanlar devrilmiş
	for mn in get_tree().get_nodes_in_group("mantlet"):
		(mn as Node3D).rotation.x = deg_to_rad(-82)
		(mn as Node3D).position.y = -0.9
		# Yolun kenarına savrulmuş: yol boyunca dizilen yeniçeriler devrik kalkanın içinde durmasın
		(mn as Node3D).position.x = signf((mn as Node3D).position.x) * 10.5
	GameState.kurulum_perdesi_ac(scene_file_path, "giris", false)      # beyaz kararma altında: yalnız nabız
	var st := _entry_stage()
	var line: Array[Node3D] = st["line"]
	var horse: Horse = st["horse"]
	var sultan: Person = st["sultan"]
	var retinue: Array[Node3D] = st["retinue"]
	# İç surun kapısı açık; ardında yıkık, yanık cadde (Mese'ye giden yol). Yeni sette kapı ve cadde Romanos'ta (karar 11-A)
	var city := FallenCity.new()
	city.field = walls.field
	if sur.eski_mi:
		walls.open_inner_gate()
	else:
		city.yer = sur.sehir_ofs(float(sur.romanos()["x"]))
	add_child(city)
	FallenCity.mood(walls.env.environment, walls.moon)
	walls.env.environment.tonemap_exposure = 0.92
	Look.sabitle(walls.env.environment)      # kalite değişince fethin dumanlı ışığı kararmasın
	# Oyuncu yolun sağ kenarında, safların bittiği açıklıkta (arada yeniçeri yok): atı gedikten inerken önden görür
	if sur.eski_mi:
		player.global_position = Vector3(2.4, 0.05, 0.8)
		player.face(Vector3(0, 2.5, 15.0))
	else:
		# Gediğin iç yanında, solda, safın ÖNÜNDE, yolun kenarında: Sultan gediğin tepesinde 9 m önünde, arada kimse yok
		# (-6,6'dayken iki sıra yeniçeri tam arada duruyordu, oyuncu Sultan'ın girişini hiç görmüyordu)
		player.global_position = Vector3(-3.7, 0.05, 7.3)
		player.face(Vector3(0, 2.5, sur.gedik().z))
	hud.set_fez(true)   # Tolga fesini takar: kalabalıkta Bizanslı sanılmasın
	# At, konuşmalar sürerken yaklaşır (boş bekleme olmasın): hendek dolgusu → gediğin tepesi, orada durur
	horse.position = Vector3(0, 0, 36.0) if sur.eski_mi else Vector3(0, 0, sur.hendek_z1())
	horse.position.y = _entry_ground(horse.position)
	for r in retinue:
		r.position.z -= 8.0
		r.position.y = _entry_ground(r.position)
	_trail = [horse.position]
	GameState.kurulum_perdesi_kapat()
	await hud.card([[tr("UI_CH26_ENTRY"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	var outside := [Vector3(0, 0, 30.0), Vector3(0, 0.1, 20.0), Vector3(0, 2.3, 15.0)]
	if not sur.eski_mi:
		# dolgunun üstü → moloz yamacının dibi (teras) → gediğin tepesi (y: _entry_ground)
		outside = [Vector3(0, 0, sur.hendek_z(0.4)), Vector3(0, 0, sur.dis_sur_z1() + 2.0), Vector3(0, 0, sur.gedik().z)]
	var t_alay := _t
	var riding := _ride(horse, retinue, outside)
	await hud.fade_to(0.0, 1.2, Color.WHITE)
	Audio.sfx("sevinc", 1.0, 0.96)
	# Osmanlı rotası (26o, aynı giriş): Bizans pelerini yok; Tolga sabah surda sancak dikmişti
	var ottoman := _osmanli_yani()
	await hud.say("SPK_NIHAT", "D26O_N_HIDE" if ottoman else "D26_N_HIDE")
	# KARAR: burada serbest kalır (bir buçuk dakika yürüyemeden dinliyordu); alay gelirken yürür, safların arasından bakar
	player.frozen = false
	hud.set_objective(tr("UI_OBJ26_FOLLOW"), sultan, 2.6)
	await hud.say("SPK_TOLGA", "D26O_T_HIDE" if ottoman else "D26_T_HIDE")
	if GameState.autotest:
		player.face(horse.global_position + Vector3(0, 2.4, 0))
	await hud.say("SPK_NIHAT", "D26_N_ENTRY")
	await hud.say("SPK_TOLGA", "D26_T_ENTRY")
	while not _ride_done:
		await get_tree().process_frame
	# Gediğin üstünde durur, şehre bakar
	await hud.say("SPK_NIHAT", "D26_N_ENTRY_2")
	await hud.say("SPK_TOLGA", "D26_T_ENTRY_2")
	# Yeni sette: Romanos koridoru ve cadde (ekran kararır; co: caddenin kaydırması)
	var co := Vector3.ZERO
	var ro := {}
	if not sur.eski_mi:
		ro = sur.romanos()
		co = await _entry_romanos(horse, retinue, line)
		_co = co
	# Serbest: alayın yanında yürü (gedikten geri çıkılmaz, yan sokaklar molozla kapalı). Yeni sette: kapıdan geri koridora
	# girilmez (iç kapının şehir yüzü)
	var back := Props.solid(self, Vector3(LandWalls.BREACH_W + 4.0, 6.0, 0.4), Vector3(0, 3.0, 12.6), Color.WHITE)
	if not sur.eski_mi:
		back.position = Vector3(float(ro["x"]), 3.0, float(ro["ic_z0"]) + 0.6)
	back.get_child(0).visible = false
	back.set_meta("no_climb", true)
	Lore.scatter(self, "26")
	player.frozen = false
	hud.set_objective(tr("UI_OBJ26_FOLLOW"), sultan, 2.6)
	var inside := [Vector3(0, 0.6, 9.5), Vector3(0, 0.0, 5.0), Vector3(0, 0, -2.0), Vector3(0, 0, -8.0), Vector3(0.5, 0, -24.0),
		Vector3(-0.3, 0, -44.0), FallenCity.STOP]
	if not sur.eski_mi:
		# koridor → iç kapı → cadde (FallenCity'nin noktaları, kaydırmayla)
		inside = [Vector3(float(ro["x"]), 0, float(ro["ic_z1"]) + 1.0), Vector3(float(ro["x"]), 0, float(ro["ic_z0"]) - 1.5)]
		for q: Vector3 in [Vector3(0, 0, -8.0), Vector3(0.5, 0, -24.0), Vector3(-0.3, 0, -44.0), FallenCity.STOP]:
			inside.append(q + co)
	if not sur.eski_mi and horse.position.z < (inside[0] as Vector3).z:
		inside.pop_front()
	riding = _ride(horse, retinue, inside)
	# Yol boyunca: kapıdan geçince şehir, sancaklı evler; sarayın önünde durur
	while horse.position.z > -3.0 + co.z and not _ride_done:
		await get_tree().process_frame
	await hud.say("SPK_NIHAT", "D26_N_CITY")
	await hud.say("SPK_TOLGA", "D26_T_CITY")
	while horse.position.z > -28.0 + co.z and not _ride_done:
		await get_tree().process_frame
	# "Kapılardaki sancaklara bakın": işaret o an öndeki en yakın sancakta (yalnız Sultan'ın sırtına bakılıyordu)
	var sancak := _yakin_sancak(city)
	if sancak != Vector3.INF:
		hud.set_objective(tr("UI_OBJ26_FOLLOW"), sancak)
	await hud.say("SPK_NIHAT", "D26_N_FLAGS")
	hud.set_objective(tr("UI_OBJ26_FOLLOW"), sultan, 2.6)
	while horse.position.z > -36.0 + co.z and not _ride_done:
		await get_tree().process_frame
	await _isidore_column(sultan)
	await hud.say("SPK_NIHAT", "D26_N_GIUST")
	while not _ride_done:
		await get_tree().process_frame
	sultan.look_target = null
	if GameState.autotest and not sur.eski_mi:      # test alayı yürüyerek izlemez: atın önünde, yolun kenarında bekler
		player.global_position = FallenCity.STOP + co + Vector3(-2.4, 0.05, -5.5)      # karşı kaldırım (sağdaki revakın sütunu Sultan'ı kapatıyordu)
		player.face(horse.global_position + Vector3(0, 2.4, 0))
	await _yakina_gelsin(horse, 14.0, 20.0)
	var saray := Node3D.new()      # beyit yıkık saraya bakarak söylenir (dümdüz ileri bakıyordu)
	add_child(saray)
	saray.global_position = FallenCity.PALACE + co + Vector3(0, 2.8, -3.0)
	sultan.look_target = saray
	await hud.say("SPK_FATIH", "D26_F_COUPLET")
	await hud.say("SPK_NIHAT", "D26_N_COUPLET")
	sultan.look_target = null
	saray.queue_free()
	await hud.say("SPK_FATIH", "D26_F_ENTRY")
	# Ara bölüm (Edirne, 1444): on iki yaşındaki Mehmed "Kostantiniyye'de görüşürüz" demişti
	var who := str(GameState.flags.get("edirne_who", ""))
	if who != "":
		await hud.say("SPK_FATIH", "D26_F_EDIRNE_" + who.to_upper())
	# Ayasofya'ya doğru devam eder; ekran ağarır
	riding = _ride(horse, retinue, [Vector3(0.2, 0, -72.0) + co, Vector3(0, 0, -80.0) + co])
	var t := 0.0   # oyuncu hâlâ serbest: "Padişahı izle" hedefi ve işareti ağarmaya dek kalır
	while not _ride_done and t < 14.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	player.frozen = true
	if GameState.autotest:
		print("TASIMA8 alay sure=%.1f set=%s" % [_t - t_alay, "eski" if sur.eski_mi else "yeni"])
	await hud.fade_to(1.0, 1.5, Color.WHITE)
	for n in line + retinue:
		n.queue_free()
	horse.queue_free()
	back.queue_free()
	city.queue_free()
	for n in _entry_extras:
		if is_instance_valid(n):
			n.queue_free()
	_entry_extras.clear()


## Esir kafilesi: bir asker önde, beş esir (elleri önde bağlı gibi) caddenin sol kenarından kapıya doğru yürür. Üçüncüsü
## yırtık kahverengi cüppeli, ak sakallı yaşlı adam: Kardinal Isidoros (kaynaklar: kırmızı şapkasını bir ölüye giydirip
## esirlerin arasında, tanınmadan şehirden çıktı). Yakında bir asker kırmızı kardinal şapkasını mızrağının ucunda
## sallar. Kafile oyuncunun yanında bir an durur; Isidoros Tolga'ya bakar, parmağını dudağına götürür.
var _entry_extras: Array[Node] = []
## TAŞIMA-8: caddenin (FallenCity) bölüm çerçevesindeki kaydırması (eski 0; yeni: Romanos iç kapısının şehir yanı)
var _co := Vector3.ZERO

var _kafile: Array[Person] = []
var _sapkaci: Person      # mızrağının ucunda kardinalin şapkasını taşıyan asker

func _kafile_kur(z0: float) -> void:
	var column: Array[Person] = []
	for i in 6:
		var spec := {"coat": [Color("6a5040"), Color("5a6a7a"), Color("6a5a48"), Color("7a6a4a"), Color("4a4a3a"), Color("5a4a3a")][i],
			"pants": Color("3a3028"), "hair": Color("3a2a1e"), "mustache": true, "n": 2980 + i}
		if i == 0:
			spec = {"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("d9a07a"), "n": 2980}
		elif i == 3:
			spec = {"coat": Color("5a4a3c"), "robe": Color("5a4a3c"), "beard": true, "hair": Color("e8e8e8"), "hat": "none", "skin": Color("e8c0a0"),
				"face": "cardinal", "n": 2983}
		var p := Person.new(spec)
		p.set_meta("gderi_tip", "" if i in [0, 3] else "biz_erkek")      # G25b: kadro modeli tipi
		p.set_meta("no_talk", true)
		p.position = Vector3(-1.8 + _co.x, 0, z0 - i * 1.3)
		if i == 0 and OS.get_cmdline_user_args().has("--sonda8"):
			print("SONDA8 kafile oyuncu=%s bas=%s at=%s" % [player.global_position.snapped(Vector3.ONE * 0.1), p.position, "?"])
		p.rotation.y = 0.0
		add_child(p)
		if i == 0:
			p.equip("spear")
			p.set_meta("spk", "SPK_SOLDIER")      # kafilenin başı: tezkireye / Kasım'a cevap veren
		else:
			p.set_activity("carry")          # eller önde, bağlı gibi
		if i == 3:
			p.set_meta("spk", "SPK_ISIDORE")
			KumasBoya.kur(p, {"doku": "isidoros_Color", "renk": ISIDOROS_KUMAS, "butun": true})      # kırmızı cüppesiyle değil: tanınmadan çıkıyor
		column.append(p)
		_entry_extras.append(p)
	# Mızrağın ucunda kırmızı kardinal şapkası (galero), asker gülüyor
	var mock := Person.new({"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("d9a07a"), "n": 2990})
	mock.set_meta("no_talk", true)
	# Kafileyle yürür, ihtiyarın bir adım ötesinde: "Mızraktaki kırmızı şapka onun" denirken şapka oyuncunun arkasında kalıyordu
	mock.position = Vector3(-2.8 + _co.x, 0, z0 - 3 * 1.3 - 0.65) if not sur.eski_mi else Vector3(2.3 + _co.x, 0, z0 + 3.0)
	mock.rotation.y = 0.0 if not sur.eski_mi else -PI * 0.5
	_sapkaci = mock
	add_child(mock)
	# Şapka askerin elindeki mızrağın ucunda (mızrak ondan 0,4 m ötede, kendi başına dikili duruyordu)
	mock.equip("spear")
	var pole := Node3D.new()
	pole.name = "Galero"
	pole.position = Vector3(0, -0.84, 0)      # mızrağın ucu 2,2 m'de: kenar demirin hemen altına oturur
	mock._elbow_r.get_node("Spear").add_child(pole)
	Props.cyl(pole, 0.36, 0.04, Vector3(0, 2.86, 0), Color("b3262d"), Vector3.ZERO, 14)
	Props.cyl(pole, 0.16, 0.14, Vector3(0, 2.95, 0), Color("b3262d"), Vector3.ZERO, 12)
	for sd: float in [-1.0, 1.0]:
		for k in 3:
			var puskul := Vector3(sd * (0.28 + k * 0.05), 2.72 - k * 0.1, 0)      # kırmızı küp dizisi değil, düğümlü püskül
			Props.ball(pole, 0.026, puskul + Vector3(0, 0.035, 0), Color("9c2028"), Vector3.ONE, 8)
			Props.cyl(pole, 0.022, 0.085, puskul + Vector3(0, -0.02, 0), Color("8a1a20"), Vector3.ZERO, 8)
	mock.emote("laugh")
	_entry_extras.append(mock)
	_kafile = column


func _kafile_yuruyen(column: Array[Person]) -> Array:
	var l: Array = column.duplicate()
	if is_instance_valid(_sapkaci) and not sur.eski_mi:
		l.append(_sapkaci)
	return l


## Parmağı dudağına götüren sağ el: k 0 (el0, durduğu yer) → 1 (dudağın önü)
func _sus_eli(k: float, p: Person, el0: Vector3) -> void:
	if not is_instance_valid(p) or p.rig == null:
		return
	var ag: Array = p.rig._agiz_yeri()
	var dudak: Vector3 = (ag[0] as Vector3) + (ag[1] as Vector3) * 0.045 + Vector3(0, -0.075, 0)
	Rig.reach(p._arm_r, p._elbow_r, p.to_global(el0).lerp(dudak, smoothstep(0.0, 1.0, k)), p.global_basis * Vector3(0.5, -1.0, 0.1))


func _sus_tut(p: Person, el0: Vector3) -> void:
	p.set_meta("susturuyor", true)
	while is_inside_tree() and is_instance_valid(p) and p.has_meta("susturuyor"):
		_sus_eli(1.0, p, el0)
		await get_tree().process_frame


## Oyuncunun gittiği yönde, 4-22 m içindeki en yakın sancak (yoksa INF)
func _yakin_sancak(city: FallenCity) -> Vector3:
	var en := Vector3.INF
	for s: Vector3 in city.sancaklar:
		var g := city.to_global(s)
		var ileri := player.global_position.z - g.z      # cadde -z yönünde ilerler
		if ileri > 4.0 and ileri < 22.0 and (en == Vector3.INF or g.distance_to(player.global_position) < en.distance_to(player.global_position)):
			en = g
	return en


func _isidore_column(sultan: Node3D) -> void:
	if _kafile.is_empty():
		_kafile_kur(minf(player.global_position.z, -36.0 + _co.z) - 9.0)
	var column := _kafile
	var isidore: Person = column[3]
	# Kafile kapıya doğru yürür; Isidoros oyuncunun 6,5 m yakınına gelince (ya da 28 sn sonra: kaçan oyuncu akışı tutmasın) durur
	var t := 0.0
	var walking := true
	while walking:
		var dt := get_process_delta_time()
		t += dt
		for p: Person in _kafile_yuruyen(column):
			p.position.z += 0.9 * dt
			p.position.y = _entry_ground(p.position)      # yana itilen esir görünen zeminde kalsın
			_kafile_zemin(p)
		if GameState.autotest and not sur.eski_mi:      # test alayı yürüyerek izlemez: kafilenin yanında durur
			player.global_position = isidore.global_position + Vector3(2.6, 0.05, 3.4)
		if GameState.autotest or t > 28.0 or _kafilede_gorulur(isidore, column):
			walking = false
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
	_clear_line(player.camera.global_position, [isidore], 0.6)      # öndeki esirler "sus" diyen elini örtüyordu
	isidore.look_target = player
	if is_instance_valid(_sapkaci) and not sur.eski_mi:
		_sapkaci.look_target = player
		_sapkaci.emote("laugh")
	# Söz ihtiyarı anlatırken işaret de onu gösterir (Sultan'da kalıyordu: oyuncu şapkayı ve "sus" elini kaçırıyordu)
	if not sur.eski_mi:
		hud.set_objective(tr("UI_OBJ26_FOLLOW"), isidore, 2.1)
	await get_tree().create_timer(_dd(0.6), false).timeout
	var met: bool = GameState.flags.get("met_isidore", false)
	# Tolga onu fark eder (sonra yine serbestçe bakılır)
	Stage.oyuncu_don(player, isidore.global_position + Vector3(0, 1.5, 0), 0.6, 4.0)
	await hud.say("SPK_TOLGA", "D26_T_ISI" if met else "D26_T_ISI_O")
	# Parmağını dudağına götürür: sus
	if isidore.rig:
		isidore.rig.lock += 1
	var hush := create_tween()
	var el0: Vector3 = isidore.to_local(isidore._elbow_r.to_global(isidore._elbow_r.get_meta("hand", Vector3(0, -0.27, 0.02))))
	hush.tween_method(_sus_eli.bind(isidore, el0), 0.0, 1.0, _dd(0.4))
	await hush.finished
	# Söz boyunca el dudakta kalır (kol sabit açıyla başının yanına kalkıyor, eli görünmüyordu)
	_sus_tut(isidore, el0)
	await hud.say("SPK_NIHAT", "D26_N_ISI" if met else "D26_N_ISI_O")
	isidore.remove_meta("susturuyor")
	if not sur.eski_mi:
		hud.set_objective(tr("UI_OBJ26_FOLLOW"), sultan, 2.6)
	var down := create_tween()
	down.tween_property(isidore._arm_r, "rotation", Vector3(-0.55, 0, 0.18), _dd(0.4))
	down.parallel().tween_property(isidore._elbow_r, "rotation:x", -1.1, _dd(0.4))
	await down.finished
	if isidore.rig:
		isidore.rig.lock = maxi(0, isidore.rig.lock - 1)
	isidore.look_target = null
	if is_instance_valid(_sapkaci):
		_sapkaci.look_target = null
	# Sultan'ın tezkiresi (Bölüm 12): Tolga kafilenin başındaki askere tuğrayı gösterir. Kaynaklar Isidoros'un kaçtığını
	# yazar, nasıl kaçtığını yazmaz: bu yolda Tolga'nın kâğıdıyla çıkar (tarih aynı kalır, Tolga'nın sayfası değişir)
	if GameState.in_pocket("tezkire"):
		var was_frozen := player.frozen
		player.frozen = true
		var c := await hud.choose(["UI_C26_TEZ_FREE", "UI_C26_TEZ_SILENT"], 0.0, 0 if GameState.autotest_variant == "isidore" else 1)
		if c == 0:
			# Kardinalin teşekkürü bitene dek işaret onda (hemen Sultan'a dönüyor, söz elli metre geride kalıyordu)
			if not sur.eski_mi:
				hud.set_objective(tr("UI_OBJ26_FOLLOW"), isidore, 2.1)
			await _free_isidore(column, isidore)
			if not sur.eski_mi:
				hud.set_objective(tr("UI_OBJ26_FOLLOW"), sultan, 2.6)
		player.frozen = was_frozen
	# Bölüm 21: 23 Mayıs sorgusunda Tolga'nın sözüyle konuşan lağımcıbaşı Kasım şehir düşünce serbest kaldı. Isidoros
	# hâlâ kafiledeyse kafilenin yanından geçen Kasım tanır; Tolga ondan ihtiyarı isteyebilir
	if not GameState.flags.get("isidore_freed", false) and str(GameState.flags.get("siege21_talk", "")) == "talk":
		var was_frozen := player.frozen
		player.frozen = true
		await _kasim_frees(column, isidore)
		player.frozen = was_frozen
	# Kafile yoluna devam eder, kapıdan çıkar
	var go := func() -> void:
		var tt := 0.0
		while tt < 60.0 and is_instance_valid(isidore):
			var dt := get_process_delta_time()
			tt += dt
			for p in _kafile_yuruyen(column):
				if is_instance_valid(p):
					p.position.z += 0.9 * dt
					p.position.y = _entry_ground(p.position)
					_kafile_zemin(p)
					if p.position.z > -7.0 + _co.z:
						p.visible = false
			await get_tree().process_frame
			while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
				await get_tree().process_frame
	go.call()


## TAŞIMA-8: yeni sette kafile caddenin görünen zeminine basar: alay geçerken yana çekilen kafile başı kilisenin
## basamağının (0,3 m, üstüne çıkılır) üstüne geliyordu, yüksekliği düz zeminden alındığı için basamağa gömülü duruyordu
## (VISAUDIT sunk, nophoto/council_bad). Eski sette değişmez.
func _kafile_zemin(p: Person) -> void:
	if sur.eski_mi or not p.is_inside_tree():
		return
	var fy := _visible_floor(p.global_position + Vector3(0, 0.5, 0))
	if not is_nan(fy) and fy > p.global_position.y and fy - p.global_position.y < 0.6:
		p.global_position.y = fy


## Oyuncu kafiledeki kişiyi görebiliyor mu: 6,5 m içinde ve arada yürüyen yok, ya da yanı başında
func _kafilede_gorulur(kim: Person, column: Array[Person]) -> bool:
	var a := player.global_position
	var b := kim.global_position
	var uz := Vector2(a.x - b.x, a.z - b.z).length()
	if uz > 6.5:
		return false
	if uz < 2.6 or b.z > a.z:
		return true
	for p: Person in _kafile_yuruyen(column):
		if p == kim or not is_instance_valid(p):
			continue
		var q := Geometry2D.get_closest_point_to_segment(Vector2(p.global_position.x, p.global_position.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
		if q.distance_to(Vector2(p.global_position.x, p.global_position.z)) < 0.45:
			return false
	return true


## Tezkireyle kafileden çıkarılan Isidoros: asker tuğrayı alnına götürür, "kâtibimi" alıp götürmesine izin verir. Eller
## çözülür; kardinal Tolga'ya fısıldar ve yan sokağa sapar (Bölüm 27'de Galata rıhtımında yeniden görülür).
func _free_isidore(column: Array[Person], isidore: Person) -> void:
	var leader: Person = column[0]
	player.face(leader.global_position + Vector3(0, 1.5, 0))
	player.show_prop("tezkire", 2.6)
	GameState.pocket_use("tezkire", "isidore_26")
	await hud.say("SPK_TOLGA", "D26_T_TEZ_FREE")
	leader.look_target = player
	player.frozen = GameState.autotest      # karar verildi: gerisi yanlarında serbestken dinlenir
	await _zincir([["SPK_SOLDIER", "D26_S_TEZ_FREE"]])
	leader.look_target = null
	column.erase(isidore)
	isidore.set_activity("")
	isidore.look_target = player
	if GameState.autotest:
		player.face(isidore.global_position + Vector3(0, 1.5, 0))
	await _zincir([["SPK_ISIDORE", "D26_I_TEZ_FREE"]])
	GameState.flags["isidore_freed"] = true
	GameState.flags["isidore_by"] = "tezkire"
	isidore.leave(player.global_position + Vector3(4.0, 0, 0), 9.0, 4.0, true)
	await _zincir([["SPK_NIHAT", "D26_N_TEZ_FREE"]])


## Lağımcıbaşı Kasım (Bölüm 21): kafilenin başındaki askerin yanına gelir, Tolga'yı tanır. Tolga isterse "bir söz de
## sen tut" der; Kasım askere kardinali "tercümanın kâtibi" diye bıraktırır.
func _kasim_frees(column: Array[Person], isidore: Person) -> void:
	var leader: Person = column[0]
	var kasim := Person.new({"coat": Color("4a5a3a"), "pants": Color("3a3028"), "hat": "turban", "beard": true, "mustache": true,
		"hair": Color("2a1e14"), "skin": Color("c89070"), "n": 2195})
	kasim.set_meta("spk", "SPK_KASIM")
	add_child(kasim)
	_entry_extras.append(kasim)
	kasim.global_position = leader.global_position + Vector3(1.3, 0, 0.6)
	kasim.look_target = player
	player.face(kasim.global_position + Vector3(0, 1.5, 0))
	kasim.talking = true
	# Bölüm 21: tünelde Mirko'yla kaçılıp ateş atıldıysa (siege21_tunnel "fight") Kasım onu da hatırlar
	await hud.say("SPK_KASIM", "D26_KS_1_FIRE" if str(GameState.flags.get("siege21_tunnel", "")) == "fight" else "D26_KS_1")
	kasim.talking = false
	var c := await hud.choose(["UI_C26_KASIM_ASK", "UI_C26_TEZ_SILENT"], 0.0, 0 if GameState.autotest_variant == "kasim" else 1)
	if c != 0:
		kasim.emote("nod")
		kasim.leave(player.global_position + Vector3(-4.0, 0, 0), 9.0, 4.0, true)
		return
	await hud.say("SPK_TOLGA", "D26_T_KASIM_ASK")
	player.frozen = GameState.autotest
	kasim.face_toward(leader.global_position)
	leader.look_target = kasim
	kasim.talking = true
	await _zincir([["SPK_KASIM", "D26_KS_FREE"]])
	kasim.talking = false
	await _zincir([["SPK_SOLDIER", "D26_S_KASIM_FREE"]])
	leader.look_target = null
	column.erase(isidore)
	isidore.set_activity("")
	isidore.look_target = player
	if GameState.autotest:
		player.face(isidore.global_position + Vector3(0, 1.5, 0))
	await _zincir([["SPK_ISIDORE", "D26_I_KASIM_FREE"]])
	GameState.flags["isidore_freed"] = true
	GameState.flags["isidore_by"] = "kasim"
	isidore.leave(player.global_position + Vector3(4.0, 0, 0), 9.0, 4.0, true)
	kasim.leave(player.global_position + Vector3(-4.0, 0, 0), 9.0, 4.0, true)
	await _zincir([["SPK_NIHAT", "D26_N_KASIM_FREE"]])


## Atı noktalar boyunca yürütür (adım hızında); maiyet izini takip eder. Oyuncu atın önüne çıkarsa bekler.
var _trail: Array[Vector3] = []
var _ride_done := false
var _ride_id := 0


## Alayın yolundaki zemin: dışarıda hendek dolgusunun üstü (y 0), gedikte moloz katmanları ve iç yamaç, içeride
## peribolos ve cadde.
func _entry_ground(p: Vector3) -> float:
	if not sur.eski_mi:
		return sur.zemin_y(p.x, p.z)       # peribolos, moloz, teras, dolgu, ova; iç surun ötesi (koridor, cadde) 0
	return maxf(0.0, LandWalls.rubble_y(p.x, p.z))
var _blocked_t := 0.0

func _ride(horse: Horse, retinue: Array[Node3D], points: Array) -> int:
	_ride_id += 1
	var my := _ride_id
	_ride_done = false
	_ride_loop(horse, retinue, points, my)
	return my


func _ride_loop(horse: Horse, retinue: Array[Node3D], points: Array, my: int) -> void:
	var spd := 1.7
	for pt: Vector3 in points:
		while is_instance_valid(horse) and my == _ride_id:
			var to := pt - horse.position
			to.y = 0.0          # yükseklik yolun noktalarından değil zeminden gelir (_entry_ground)
			if to.length() < 0.08:
				break
			var dt := get_process_delta_time()
			var dir := to.normalized()
			# Oyuncu önündeyse durur
			var rel := player.global_position - horse.global_position
			rel.y = 0.0
			var ahead := rel.dot(Vector3(dir.x, 0, dir.z).normalized()) if Vector2(dir.x, dir.z).length() > 0.01 else 0.0
			var lateral := (rel - Vector3(dir.x, 0, dir.z).normalized() * ahead).length()
			if ahead > 0.0 and ahead < 2.8 and lateral < 1.3:
				horse.speed = 0.0
				_blocked_t += dt
				# Uzun süre yolda durulursa oyuncu yavaşça yana itilir (alay sonsuza dek beklemez)
				if _blocked_t > 3.0:
					var side_dir := Vector3(-dir.z, 0, dir.x).normalized()
					if side_dir.dot(rel) < 0.0:
						side_dir = -side_dir
					player.global_position += side_dir * 1.2 * dt
				await get_tree().process_frame
				while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
					await get_tree().process_frame
				continue
			_blocked_t = 0.0
			horse.speed = spd
			horse.position += dir * minf(to.length(), spd * dt)
			# Gediğin basamaklı molozunu çıkar, iç yamaçtan iner (eskiden noktalar arası düz çizgide: dış basamaklara
			# 0,8 m gömülüyor, iç yamacın üstünde 1 m havada yürüyordu)
			horse.position.y = lerpf(horse.position.y, _entry_ground(horse.position), clampf(dt * 14.0, 0.0, 1.0))
			var flat := Vector3(dir.x, 0, dir.z)
			if flat.length() > 0.01:
				horse.rotation.y = lerp_angle(horse.rotation.y, atan2(flat.x, flat.z), clampf(dt * 5.0, 0.0, 1.0))
			if _trail.is_empty() or _trail[-1].distance_to(horse.position) > 0.2:
				_trail.append(horse.position)
			_maiyet(horse, retinue, dt)
			await get_tree().process_frame
			while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
				await get_tree().process_frame
	if is_instance_valid(horse):
		horse.speed = 0.0
	if my == _ride_id:
		_ride_done = true
	# At durunca maiyet de oyuncuya yol açmayı sürdürür (sarayın önünde kavuklar beyti söyleyen Sultan'ı kapatıyordu)
	while not GameState.autotest and is_inside_tree() and my == _ride_id and is_instance_valid(horse):
		if not get_tree().paused:
			_maiyet(horse, retinue, get_process_delta_time())
		await get_tree().process_frame


## Maiyet: izin 2.6 m ve 4 m gerisinde, ikişer yan yana
func _maiyet(horse: Horse, retinue: Array[Node3D], dt: float) -> void:
	for i in retinue.size():
		var back := 13 + (i / 2) * 7
		var r := retinue[i]
		if _trail.size() <= back or not is_instance_valid(r):
			continue
		var tp: Vector3 = _trail[_trail.size() - 1 - back]
		var side := Vector3(cos(horse.rotation.y), 0, -sin(horse.rotation.y)) * _maiyet_yani(r, tp, horse.rotation.y, -0.8 if i % 2 == 0 else 0.8, dt)
		var np := tp + side
		# Yumuşak takip (izin 20 cm'lik noktalarına zıplayınca titriyordu) ve atın yönüne bakış. Yükseklik
		# o anki yerin zemininden (hedefin zemininden alınınca molozun basamaklarında geride kalıp gömülüyordu).
		var cur := r.position.lerp(np, clampf(dt * 6.0, 0.0, 1.0))
		# Basamağa çıkarken hemen basar (gecikince molozun basamağına gömülü yürüyordu), inerken çabuk iner
		var gy := _entry_ground(cur)
		cur.y = gy if gy > r.position.y else lerpf(r.position.y, gy, clampf(dt * 30.0, 0.0, 1.0))
		r.position = cur
		r.rotation.y = lerp_angle(r.rotation.y, horse.rotation.y, clampf(dt * 4.0, 0.0, 1.0))


## Vezirin izden yana açıklığı (m, + sağ): Sultan'ın ardından yürüyen oyuncuya omuz vermez, ona yol açar (kavukları geçit
## boyunca ekranın üçte ikisini dolduruyordu). Duvar varsa kendi yerinde kalır
const MAIYET_ARA := 1.9
func _maiyet_yani(r: Node3D, tp: Vector3, yon: float, dogal: float, dt: float) -> float:
	var sag := Vector3(cos(yon), 0, -sin(yon))
	var p := player.global_position - tp
	var on := p.dot(Vector3(sin(yon), 0, cos(yon)))
	var yn := p.dot(sag)
	var istek := dogal
	if not GameState.autotest and on > -4.5 and on < 2.2 and absf(yn - dogal) < MAIYET_ARA:
		istek = clampf(yn + signf(dogal) * MAIYET_ARA, -2.5, 2.5)
		if absf(istek - yn) < 1.2:      # o yanda yer kalmadı: öbür yana geçer
			istek = yn - signf(dogal) * MAIYET_ARA
	var su := float(r.get_meta("yan_acik", dogal))
	var yeni := move_toward(su, istek, 1.1 * dt)
	if yeni != su and absf(yeni) > absf(su) and Unclip.in_solid(self, tp + sag * (yeni + signf(yeni) * 0.25)):
		yeni = su
	r.set_meta("yan_acik", yeni)
	return yeni


## Ayasofya'ya sığınanlar (kaynaklar: melek kehanetine inanıp binlerce kişi kiliseye kapandı): yan neflerde ve apsisin
## önünde yere oturmuş, birbirine sokulmuş aileler, çocuklar, dua eden bir papaz; ortalarında mumlar. Bazıları başını
## kaldırmış kubbeye bakar. Fetihten sonra kilisede Bizans muhafızı durmaz.
func _refugees() -> void:
	var inner := city.get_node_or_null("AyasofyaInterior")
	if inner:
		for n in inner.get_children():
			if n is Person:
				if str((n as Person).get("hat")) == "helm" or (n as Node3D).position.x > 9.0:
					(n as Node3D).visible = false
				else:
					(n as Person).set_activity("sit_ground")
	var rng := RandomNumberGenerator.new()
	rng.seed = 291453
	var coats := [Color("6a3a5a"), Color("5a4a3a"), Color("3a5a6a"), Color("7a6a4a"), Color("4a3a4a"), Color("6a5040"), Color("2a3a5a")]
	var groups := [[Vector3(-7.5, 0, 3.0), 4], [Vector3(-6.6, 0, -4.2), 3], [Vector3(7.4, 0, -2.0), 4], [Vector3(-2.8, 0, -7.2), 3],
		[Vector3(7.8, 0, 5.6), 2]]
	var k := 0
	for g in groups:
		var c: Vector3 = g[0]
		var n: int = g[1]
		for i in n:
			var a := TAU * i / n + rng.randf_range(-0.3, 0.3)
			var child := i == n - 1 and n >= 3
			var p := Person.new({"coat": coats[k % coats.size()], "robe": coats[k % coats.size()], "skirt": k % 2 == 0,
				"hat": ["hood", "none", "bun", "none"][k % 4], "beard": k % 3 == 1, "hair": [Color("3a2a1e"), Color("6a6a6a"), Color("5a3a1e")][k % 3],
				"child": child, "n": 2900 + k})
			p.set_meta("gderi_tip", "biz_sivil")      # G25b: kadro modeli tipi
			p.set_meta("no_talk", true)
			p.set_meta("no_yield", true)
			if child:
				p.scale = Vector3.ONE * 0.8      # gerçek çocuk modeli zaten küçük: 0,6 ile 90 cm'lik kişi çıkıyordu
			p.position = AYA + c + Vector3(cos(a), 0, sin(a)) * (0.55 if child else 0.8)
			p.rotation.y = atan2(-cos(a), -sin(a))        # ortaya (mumlara) dönük
			add_child(p)
			p.set_activity("sit_ground")
			if k % 4 == 1 and p.rig:
				p.rig.lock += 1
				p._head.rotation.x = -0.6                   # kubbeye bakar: melek bekler
			k += 1
		# Ortada mumlar (tek ağ)
		var mg := Ayasofya.Model.Ag.new()
		for j in 3:
			var cp := AYA + c + Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
			Ayasofya.Model.mum(mg, cp, 0.02, 0.2 + j * 0.05)      # erimiş kenarlı mum, fitil, alev (altı köşeli çubuk ve toptu)
		mg.kur(self, "AyaYerMumu", 40.0)
		var l := OmniLight3D.new()
		l.position = AYA + c + Vector3(0, 0.6, 0)
		l.light_color = Color("ffc488")      # üç ince mum: çevresindekileri kamp ateşi gibi turuncuya boyuyordu
		l.light_energy = 0.5
		l.omni_range = 2.8
		add_child(l)
	# Dua eden papaz: apsisin önünde, diz çökmüş
	var priest := Person.new({"coat": Color("1e1e22"), "robe": Color("1e1e22"), "beard": true, "hat": "kamelaukion", "hair": Color("c8c8c8"), "n": 2950})
	priest.set_meta("no_talk", true)
	priest.set_meta("no_yield", true)
	priest.position = AYA + Vector3(0.8, 0, -9.0)
	priest.rotation.y = PI
	add_child(priest)
	priest.set_activity("sit_ground")


## Sultan kapının eşiğinde eğilir, yerden bir avuç toprak alır ve sarığının üstüne serper.
func _fatih_earth() -> Tween:
	if fatih.rig:
		fatih.rig.lock += 1
	var tw := create_tween()
	# G37: belden eğilir (Rig.bel_egim); gövdenin tümü çevrilince Sultan bileklerinden kalas gibi devriliyordu. Kol omuzdan
	# yere sarkar (kalasta öne uzanıyordu)
	tw.tween_property(fatih.rig, "bel_egim", 1.3, _dd(0.9)).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(fatih.rig, "bel_cok", 0.24, _dd(0.9)).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(fatih._arm_r, "rotation", Vector3(-0.3, 0, 0.1), _dd(0.9))
	tw.tween_interval(_dd(0.4))
	tw.tween_property(fatih.rig, "bel_egim", 0.0, _dd(0.9)).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(fatih.rig, "bel_cok", 0.0, _dd(0.9)).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(fatih._arm_r, "rotation", Vector3(-2.9, 0, 0.3), _dd(0.9))
	tw.tween_callback(func():
		Vfx.dust(self, fatih.global_position + Vector3(0.1, 2.0, 0), 0.25)
		# Avuçtan sarığa dökülen toprak taneleri
		for q in 8:
			var grain := Props.ball(self, 0.025, fatih.global_position + Vector3(randf_range(-0.12, 0.12), 2.15, randf_range(-0.12, 0.12)), Color("6a5236"), Vector3.ONE, 4)
			var fall := create_tween()
			fall.tween_property(grain, "global_position:y", fatih.global_position.y + 1.85, _dd(0.5 + q * 0.05)).set_ease(Tween.EASE_IN)
			fall.tween_callback(grain.queue_free))
	tw.tween_interval(_dd(0.6))
	tw.tween_property(fatih._arm_r, "rotation", Vector3.ZERO, _dd(0.7))
	tw.tween_callback(func():
		if fatih.rig:
			fatih.rig.lock = maxi(0, fatih.rig.lock - 1))
	return tw


## Ayasofya'nın içi: kapıda Fatih, zemine balta vuran asker, koridorun iki yanında yeniçeriler, sığınanlar, oyuncu.
func _aya_stage() -> void:
	fatih = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true,
		"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
	# İmparator Kapısı'nın (z 16,5) dış yanında: "kiliseye girmeden önce" kapıda eğilir, sonra içeri yürür (içeride, nefin
	# mermerinden toprak alıyordu)
	fatih.position = AYA + Vector3(0, 0, 17.4)
	fatih.rotation.y = PI
	add_child(fatih)
	# Öğleden sonra: kırk pencereden ve açık kapılardan giren gün. Loş ayin ışığında Sultan'ın yüzü sözünü söylerken karaltıydı
	var los := city.find_child("IcLos", true, false)
	if los:
		los.ic_ortam = 0.21
		los.ic_poz = 0.74
	# Mermer döşemeden yüzüne vuran ışık: onunla yürür
	var yl := OmniLight3D.new()
	yl.light_color = Color("ffe6c8")
	yl.light_energy = 0.55
	yl.omni_range = 2.1
	yl.shadow_enabled = false
	fatih.add_child(yl)
	yl.position = Vector3(0.2, 0.95, 0.95)
	# Mihraba dönünce sırtı kapkara kalıyordu: açık kapılardan gelen günün zayıf payı
	var sl := yl.duplicate() as OmniLight3D
	sl.light_color = Color("dfe6ee")
	sl.light_energy = 0.3
	fatih.add_child(sl)
	sl.position = Vector3(-0.35, 1.15, -1.05)
	# Baltalı asker: yan dönük, mermer zemine balta indiriyor (Fatih'in "Dur!"u ona); oyuncu onu Fatih'le aynı
	# kadrajda görür
	axeman = Soldier.new(Color("2f5fa8"), "stand", "bork")
	axeman.set_meta("spk", "SPK_SOLDIER")       # "Sultanım... mermer..."
	axeman.position = AYA + Vector3(1.4, 0, 1.6)     # Fatih'in durduğu yerin önünde; kameradan Fatih'in arkasında kalmaz
	axeman.rotation.y = PI * 0.5
	add_child(axeman)
	_chop_on = true
	_chop_loop()
	# Yeniçeriler koridorun iki yanında, ortası açık (Fatih içlerinden geçmesin), yüzleri koridora
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var s := Soldier.new([Color("2f5fa8"), Color("b3262d"), Color("6a4a3a")][i % 3], "stand", "bork" if i % 2 == 0 else "turban")
		s.position = AYA + Vector3(side * (3.6 + (i / 2) * 1.4), 0, 11.5 - (i / 2) * 1.3)
		s.rotation.y = -side * PI * 0.5
		add_child(s)
	_refugees()
	if GameState.flags.get("siege_candle", false):
		_candle_stand()
	# Oyuncu koridorun solunda, önü açık: kapıdaki Fatih'i de baltalı askeri de görür
	player.global_position = AYA + Vector3(-4.5, 0.05, 6.0)
	# "Şimdi her yer asker": bakış kapıya, iki sıra yeniçeriye ve eşikteki Sultan'a (boş kubbeye bakılıyordu)
	player.face(AYA + Vector3(0, 1.8, 14.0))


## Bölüm 25'in mumluğu (aynı yerde): dünkü mumlar dibine kadar yanıp sönmüş, ortadaki uzun mum (Tolga'nın) hâlâ yanıyor.
func _candle_stand() -> void:
	var stand := AYA + Vector3(-5.5, 0, 7.5)
	_candle_lit_here = true
	var yeni: bool = Ayasofya.Model.acik()
	if yeni:
		Ayasofya.Model.mumluk(self, stand, 9, 25, false, true)      # dünkü mumlar dibine kadar yanmış
	else:
		Props.cyl(self, 0.05, 1.0, stand + Vector3(0, 0.5, 0), Color("c8a040"), Vector3.ZERO, 6)
		Props.cyl(self, 0.5, 0.08, stand + Vector3(0, 1.02, 0), Color("c8a040"), Vector3.ZERO, 16)
	for k in (0 if yeni else 9):
		var a := k * TAU / 9.0
		Props.cyl(self, 0.014, 0.04, stand + Vector3(sin(a) * 0.35, 1.08, cos(a) * 0.35), Color("e8dcc0"), Vector3.ZERO, 5)
	var mg := Ayasofya.Model.Ag.new()
	Ayasofya.Model.mum(mg, stand + Vector3(0, 1.055, 0), 0.012, 0.2)      # Tolga'nın uzun mumu (beş köşeli çubuk ve toptu)
	mg.kur(self, "AyaTolgaMumu", 40.0)
	var cl := OmniLight3D.new()
	cl.position = stand + Vector3(0, 1.4, 0)
	cl.light_color = Color("ffc070")
	cl.light_energy = 0.6
	cl.omni_range = 2.5
	add_child(cl)


var _candle_lit_here := false
var _heater: MeshInstance3D


## Baltalı asker mermere vurur: çekiç hareketi, her inişte taş sesi ve kırıntı. _chop_on false olunca durur.
var _chop_on := false
var _balta: Node3D


func _chop_loop() -> void:
	var sd := axeman as Soldier
	if sd and sd.rig:
		# Balta elinde, vuruşu yerdeki mermere (kolları iki yanda dikiliyor, balta görünmüyordu)
		_balta = sd.give_tool("axe", {"activity": "chop"})
		sd.rig.is_alet = _balta
		sd.rig.is_hedef = sd.global_position + sd.global_transform.basis.z * 0.75 + Vector3(0, 0.05, 0)
	while _chop_on and is_instance_valid(axeman):
		await get_tree().create_timer(0.75, false).timeout
		if not _chop_on or not is_instance_valid(axeman):
			break
		var hit := axeman.global_position + axeman.global_transform.basis.z * 0.75 + Vector3(0, 0.05, 0)
		Audio.sfx_at("balta", axeman, 1.5)
		for k in 3:
			var chip := Props.box(self, Vector3(0.05, 0.03, 0.04), hit, Color("e8e0d0"))
			var ct := chip.create_tween()
			ct.tween_property(chip, "position", hit + Vector3(randf_range(-0.4, 0.4), randf_range(0.2, 0.5), randf_range(-0.4, 0.4)), 0.25)
			ct.tween_property(chip, "position:y", hit.y - 0.02, 0.25)
			ct.tween_callback(chip.queue_free)
	if sd and is_instance_valid(sd) and sd.rig:
		sd.rig.is_dinlen = true      # "Dur!": balta elinde kalır, vurmaz


## Kamerayı yumuşakça bir noktaya çevir.
func _pan_to(p: Vector3, sec: float) -> void:
	var from := player.camera.global_position + (-player.camera.global_transform.basis.z) * 5.0
	var tw := create_tween()
	tw.tween_method(func(k: float): player.face(from.lerp(p, k)), 0.0, 1.0, _dd(sec)).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _dd(sec: float) -> float:
	return 0.05 if GameState.autotest else sec


## Öğleden sonra: Ayasofya. Fatih girer; taşa zarar veren bir askeri durdurur. Son kare.
func _aya() -> void:
	await _entry()
	await _aya_ici()


func _aya_ici() -> void:
	hud.set_objective("")      # "Alayı izle" Ayasofya'da da duruyordu
	phase = "aya"
	if assault:
		assault.queue_free()
		assault = null
	walls.queue_free()
	walls = null
	for a in attackers:
		a.queue_free()
	attackers.clear()
	await get_tree().process_frame
	# G19: beyaz kararma altında: koyu perde yok, yalnız nabız (kurulum kapsamı)
	GameState.kurulum_perdesi_ac(scene_file_path, "aya", false, player)
	city = ByzCity.new()
	city.part = "aya"             # tek harita: Ayasofya'nın gerçek yeri
	add_child(city)
	Audio.ambience("amb_church")            # öğleden sonra, Ayasofya: savaş bitti (gece surunun ortamı ve müziği sürüyordu)
	Audio.music("tender")
	Audio.voice_space("hall")
	_aya_stage()
	GameState.kurulum_perdesi_kapat()
	await hud.card([[tr("UI_CH26_AYA"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	await hud.fade_to(0.0, 1.5, Color.WHITE)
	# Ayasofya'da oyuncu serbesttir (≈55 sn yerinde donuk izliyordu): Padişah'ı kendi seçtiği yerden izler
	var bot := GameState.autotest
	player.frozen = bot
	if not bot:
		hud.set_objective(tr("UI_OBJ26_AYA"), fatih, 2.3)
	if _candle_lit_here:
		# Bölüm 25: dün akşam yakılan mum
		player.face(AYA + Vector3(-5.5, 1.2, 7.5))
		await _zincir([["SPK_TOLGA", "D26_T_AYA_CANDLE"]])
	else:
		await _zincir([["SPK_TOLGA", "D26_T_AYA" if not _osmanli_yani() else "D26_T_AYA_O"]])      # Osmanlı yanı ayinde yoktu
	if not bot:      # "binlerce kişi sığındı": bakış bir kez yere oturmuş sığınanlara döner
		Stage.oyuncu_don(player, AYA + Vector3(-7.5, 0.7, 3.0), 1.1)
	await _zincir([["SPK_NIHAT", "D26_N_ANGEL"]])
	# Kapıda: eğilir, bir avuç toprak alıp sarığının üstüne serper (kaynaklar: Tanrı önünde alçakgönüllülük)
	if bot:
		player.face(fatih.global_position + Vector3(0, 1.4, 0))
	else:      # "Bakın: kapıda eğildi": bakış sığınanlardan kapıya döner
		Stage.oyuncu_don(player, fatih.global_position + Vector3(0, 1.3, 0), 0.8)
	var earth := _fatih_earth()
	await _zincir([["SPK_NIHAT", "D26_N_EARTH"]])
	if earth.is_running():
		await earth.finished
	# Fatih koridordan yürür; kamera onu izler. Yolun sonunda balta sesi: kamera baltalı askere döner.
	var tw := create_tween()
	tw.tween_property(fatih, "position", AYA + Vector3(0.2, 0, 4.6), _dd(6.2))
	var follow := create_tween()
	follow.tween_method(func(_k: float):
		if bot and is_instance_valid(fatih):
			player.face(fatih.global_position + Vector3(0, 1.6, 0)), 0.0, 1.0, _dd(6.2))
	await tw.finished
	fatih.face_toward(axeman.global_position)
	if bot:
		await _pan_to(axeman.global_position + Vector3(0, 1.2, 0), 0.6)
	await get_tree().create_timer(_dd(1.2), false).timeout
	# İkisi de kadrajda: aradaki noktaya bak
	if bot:
		await _pan_to((fatih.global_position + axeman.global_position) * 0.5 + Vector3(0, 1.5, 0), 0.5)
	await _zincir([["SPK_FATIH", "D26_F_STOP"]])
	_chop_on = false
	(axeman as Soldier).face_toward(fatih.global_position)
	await get_tree().create_timer(_dd(0.4), false).timeout
	await _zincir([["SPK_SOLDIER", "D26_S_AXE"], ["SPK_FATIH", "D26_F_TRUST"]])
	fatih.face_toward(AYA + Vector3(0, 20, -10))
	await get_tree().create_timer(1.0, false).timeout
	if not bot:
		await _yuzune_bak(fatih)      # "Son kare": bakış Sultan'da (ambonun altına girmiş oyuncu seçimi karanlık bir duvara bakarak yapıyordu)
	await _zincir([["SPK_NIHAT", "D26_N_AYA"]])
	player.frozen = true
	hud.set_objective("")
	var pick := 1
	if _duel_won or not _osmanli_yani():
		pick = await hud.choose(["UI_C26_PHOTO", "UI_C26_POCKET"], 0.0, 1 if GameState.autotest_variant == "nophoto" else 0)
	else:
		await hud.say("SPK_TOLGA", "D26_T_MISSED")
	if pick == 0:
		var target := Node3D.new()
		add_child(target)
		target.global_position = fatih.global_position + Vector3(0, 2.0, -2.0)
		Lore.scatter(self, "26")
		player.frozen = false
		hud.set_objective(tr("UI_OBJ26_PHOTO"), fatih, 2.0)
		cam = TespitCam.new(player, hud, target, "siege26")
		hud.add_child(cam)
		cam.max_dist = 30.0
		cam.cone_deg = 14.0
		cam.hepsi = [fatih]      # "Ayasofya'da Sultan": önündeki boş nokta sayılıyor, Sultan'sız duvar karesi dosyaya giriyordu
		cam.taken.connect(func(path: String): _photo = path)
		cam.start()
		var t := 0.0
		while not cam.done and t < (3.0 if GameState.autotest else INF):
			await get_tree().process_frame
			if get_tree().paused:      # duraklatmada sayaç akmaz
				continue
			t += get_process_delta_time()
		cam.stop()
		player.frozen = true
		hud.set_objective("")
		await hud.say("SPK_TOLGA", "D26_T_PHOTO")
	else:
		await hud.say("SPK_TOLGA", "D26_T_POCKET")
	_outcome = "26.1" if pick == 0 and cam != null and cam.done else "26.2"
	# ("A": Tolga su değil ok taşıdı; eski metin "Su taşındı" diyordu)
	Siege.record(26, _photo if _outcome == "26.1" else "", "SIEGE_NOTE_26_%sA" % _outcome.split(".")[1])
	# Osmanlı nüshasında 26o'dan sonra dört sayfa daha var (38o, 39o, 31o, 27): "Eve" denmez
	await hud.say("SPK_NIHAT", "D26O_N_LIFT" if _osmanli_yani() else "D26_N_LIFT")
	Audio.sfx("machine_jump", -4.0)
	await hud.fade_to(1.0, 1.0)


## Kapanış: Çarşamba. Büro'da dosya imzalanır, ofiste müdür hafta sonunu sorar.
# ================================================================ taşıma (1. ve 2. dalga)

func _update_objective() -> void:
	match phase:
		"wave1":
			if water >= 3 and carrying == "":
				# Üç demet teslim: "Ok sandığı (3/3)" merdiven dövüşü boyunca kalıyordu
				var lad0: Node3D = ladders[0] if not ladders.is_empty() else null
				hud.set_objective(tr("UI_OBJ26_LADDER"), Vector3(lad0.position.x, sur.dis_yol_y() + 1.6, 15.05 if sur.eski_mi else sur.dis_yol_z()) if lad0 else sur.gedik())
			elif carrying == "water" and water == 2 and is_instance_valid(_sur_okcu):
				# Son demet: iki yer işaretli, hangi dövüşün hafifleyeceğini oyuncu seçer
				hud.set_objective(tr("UI_OBJ26_ARROWS_LAST"), null, 1.6, [[_gp(Vector3(0, 1.6, -2.0)), tr("UI_C26_OK_GEDIK")], [_sur_okcu, tr("UI_C26_OK_SUR")]])
			elif carrying == "water":
				hud.set_objective(tr("UI_OBJ26_ARROWS_GIVE") % [water, 3], _gp(Vector3(0, 1.6, -2.0)))
			else:
				hud.set_objective(tr("UI_OBJ26_ARROWS") % [water, 3], WELL + Vector3(0, 1.2, 0))
		"wave2":
			if repaired >= 3:
				return          # barikat bitti: gedik dövüşünün sayacı "Depodan malzeme getir (3/3)" ile eziliyordu
			if _warn and _acik:
				var best: Vector3 = sur.siperler()[0]
				for m: Vector3 in sur.siperler():
					if player.global_position.distance_to(m) < player.global_position.distance_to(best):
						best = m
				hud.set_objective(tr("UI_QTE20_COVER"), best + Vector3(0, 1.2, -0.8))
			elif _surda() and ic_merdiven and repaired < 3:
				hud.set_objective(tr("UI_OBJ26_DOWN"), IcMerdiven.inis_yeri(ic_merdiven, sur, player))      # malzeme aşağıda: önce merdivenden inilir
			elif carrying != "":
				hud.set_objective(tr("UI_OBJ26_REPAIR_PUT") % [repaired, 3], sur.barikat())
			else:
				hud.set_objective(tr("UI_OBJ26_REPAIR") % [repaired, 3], sur.depo() + Vector3(0, 1.2, 0))


func _pick(kind: String) -> void:
	if carrying != "":
		return
	carrying = kind
	# Sol kolun altında iki ok demeti ("water" adı sayaçlar ve testler için korunur). Toprak ağırdır ama gülleyi yutar; kalas
	# hafiftir ama gülle dağıtır (_gulle_barikata). Görünüş, el ve ağırlık ortak parçada
	_carry = Yuk.al(player, "demet" if kind == "water" else kind)
	_update_objective()


func _drop() -> void:
	carrying = ""
	Yuk.birak(player, _carry)
	_carry = null
	_on_focus(player.focus_id)      # elde yük yokken "Barikata koy" yazısı kalıyordu


func _deliver() -> void:
	if phase == "wave1" and carrying == "water":
		_drop()
		water += 1
		_bos_t = 0.0
		if water == 3:
			ok_yeri = "gedik"
		hud.bark("SPK_DEFENDER", "D26_S_ARROWS_%d" % water, 2.2)
		if not sur.eski_mi:
			player.hand_gesture("show")
			_okcular_atar([defenders[2], defenders[4]])
		_update_objective()
	elif phase == "wave2" and carrying != "" and carrying != "water" and repaired < 3:      # yalnız gerçekten konan yük hedefi yazar
		var kind := carrying
		_drop()
		_bos_t = 0.0
		_yuk_kondu(kind)


func _process(delta: float) -> void:
	_t += delta
	if walls == null:
		return
	# Kucağında yaralıyla ya da yükle merdivene çıkılmaz (yanından geçerken W tutunduruyordu)
	IcMerdiven.elde_yuk(ic_merdiven, _carrying_giust or carrying != "")
	# Dalga dövüşü ve sahneler sürerken gedikten çıkılmaz; iş arasında çıkan azapların karşılığını bulur (bir saniyede geri ışınlanıyordu)
	if phase in ["wave1", "wave2", "wave3"] and not (is_instance_valid(nobet) and nobet.acik()):
		Gecit.iceride_tut(player, hud, sur, delta)
	if is_instance_valid(nobet) and int(nobet.yenildi) != _yenik_n:
		_yenik_n = int(nobet.yenildi)
		Gecit.iceri_getir(self, player, hud, sur, _cagri_ayar())
	if is_instance_valid(gunner) and gunner.has_meta("nisanda"):
		_nisan_durusu(gunner)
	# Hücum sırasında surun ötesinde ateş, patlama, toz
	if phase in ["wave1", "wave2", "wave3"]:
		_fx_t -= delta
		if _fx_t <= 0.0:
			_fx_t = randf_range(0.8, 2.0)
			Gecit.gulle_duser(walls, sur, -14.0, 18.0, randf_range(0.4, 0.7))
		# Hendekte durdukları yer: eski hendeğin (z 20–36) dörtte biri, z 24; yeni sette aynı oran (parateikhion duvarının
		# ve hendek iç yüzünün önünde; eşik eski z 24'te kalınca hendek duvarının içine yürüyorlardı: VISAUDIT insolid, WALKTHRU)
		var dur_z := 24.0 if sur.eski_mi else sur.hendek_z(0.25)
		var askerler: Array[Node] = []      # HIZ A8: küme kare başına bir kez (ilk yürüyen saldıranda) alınır
		var asker_yer := PackedVector3Array()      # yerleri de; bu döngüde yalnız saldıranlar oynar, oynayanın kaydı tazelenir
		for a in attackers:
			if a.position.z > dur_z and a.visible:
				# Hemen önünde (0,6 m içinde) duran biri varsa bekler (hendekte üst üste birikmesinler)
				var blocked := false
				for o in attackers:
					if o != a and o.visible and o.position.z < a.position.z and a.position.z - o.position.z < 0.6 \
							and absf(o.position.x - a.position.x) < 0.5:
						blocked = true
						break
				if blocked:
					continue
				a.position.z -= delta * 2.2
				# Başka bir askerle (merdiven bölüğü, düşen, önceki dalgadan kalan) iç içe yürümesin: yana açılır
				if askerler.is_empty():
					askerler = get_tree().get_nodes_in_group("soldiers")
					for o in askerler:
						asker_yer.append((o as Node3D).global_position)
				var ag := a.global_position
				var ben := askerler.find(a)
				for i in askerler.size():
					var og := asker_yer[i]
					var dx := ag.x - og.x
					var dz := ag.z - og.z
					# uzaklık önce, görünürlük sonra; kayma birikir: a'nın yeri her kaymadan sonra yeniden okunur
					if dx * dx + dz * dz < 0.25 and i != ben and absf(ag.y - og.y) < 1.0 and (askerler[i] as Node3D).is_visible_in_tree():
						a.position.x += (1.0 if dx >= 0.0 else -1.0) * (0.5 - sqrt(dx * dx + dz * dz))
						ag = a.global_position
				# Hendeğe iner (eskiden hendeğin üstünde, havada yürüyorlardı)
				a.position.y = Assault.ground_y(a.position.x, a.position.z)
				# Görünen zemine basar (karşı duvarın dibinde eğri, görünen zeminin 0,3 m üstünde kalıyordu)
				var fy := _visible_floor(a.global_position)
				if not is_nan(fy):
					a.global_position.y = fy
				if ben >= 0:
					asker_yer[ben] = a.global_position
	if phase == "wave2" and not player.frozen:
		var hal := (1 if _surda() else 0) + (2 if player.ladder != null else 0)
		if hal != _surda_idi:
			_surda_idi = hal
			_update_objective()
	if phase == "wave2" and not player.frozen:
		_gun_t -= delta
		if not _warn and _gun_t <= 4.0:
			_warn = true
			hud.bark("SPK_LOOKOUT", "D20_L_WARN_1", 3.0)
			Audio.stinger("warn", -9.0)
			_acik = false
		# Yazı ve siper işareti yalnız açıktayken: surun üstünde, depoda ve siperde duran oyuncuyu vurulma alanına koşturuyordu
		if _warn and _acikta() != _acik:
			_acik = not _acik
			hud.set_qte(tr("UI_QTE20_COVER") if _acik else "")
			_update_objective()
		if _gun_t <= 0.0:
			_fire()


## Gülle buraya düşerse oyuncu devrilir mi (surun üstü, depo ve siperlerin arkası güvenli)
func _acikta() -> bool:
	var p := player.global_position
	if p.distance_to(sur.gedik()) > 9.0 or p.distance_to(sur.depo()) < 4.5 or _surda():
		return false
	for m: Vector3 in sur.siperler():
		if absf(p.x - m.x) < 1.5 and p.z < m.z + 0.9 and p.z > m.z - 2.2:
			return false
	return true


var _acik := false
var _surda_idi := 0


func _fire() -> void:
	_warn = false
	_acik = false
	_gun_t = randf_range(22.0, 28.0)
	hud.set_qte("")
	walls.fire_flash()
	Audio.sfx_at("sahi", walls.to_global(walls.CANNON), 2.5)
	await get_tree().create_timer(1.1, false).timeout
	if walls == null:
		return
	walls.impact(sur.gedik() + Vector3(randf_range(-2.5, 2.5), 2.0, 0.6))
	Audio.sfx_at("gulle_duvar", sur.gedik() + Vector3(0, 2.0, 0.6), -2.5)
	player.shake(0.5)
	DostTepki.tehdit(get_tree(), sur.gedik_onu() + Vector3(0, 0, 1.5), "top")      # gediğin adamları sipere eğilir
	_gulle_barikata()
	if _acikta():
		_knocks += 1
		player.stagger(1.2)
		player.hurt(40.0, sur.gedik() + Vector3(0, 2.0, 30.0))
		if carrying != "":
			_drop()
			_update_objective()
		hud.bark("SPK_TOLGA", "D20_T_KNOCK_%d" % mini(_knocks, 3), 3.0)
	if phase == "wave2":
		_update_objective()      # gülle indi: işaret "Siperin arkasına geç"te kalıyordu


func _on_focus(id: String) -> void:
	match id:
		"well":
			hud.set_prompt(tr("UI_PROMPT26_ARROWS") if phase == "wave1" and carrying == "" and water < 3 else "")
		"pile_barrel", "pile_earth", "pile_plank":
			hud.set_prompt(tr("UI_PROMPT26_TAKE_" + id.trim_prefix("pile_").to_upper()) if phase == "wave2" and carrying == "" and repaired < 3 else "")
		"breach":
			# İkinci dalgada fıçı, toprak, kalas barikata konur (kimseye verilmez)
			hud.set_prompt("" if carrying == "" else tr("UI_PROMPT20_PUT" if phase == "wave2" else "UI_PROMPT26_GIVE"))
		"sur_okcu":
			hud.set_prompt(tr("UI_PROMPT26_GIVE_WALL") if phase == "wave1" and carrying == "water" and water == 2 else "")
		"ic_merdiven":
			hud.set_prompt(tr("UI_PROMPT26_DOWN") if _surda() and player.ladder == null and _merdiven_var() and ic_merdiven.inilir else "")
		"ic_merdiven_alt":
			hud.set_prompt(tr("UI_PROMPT26_UP") if not _surda() and player.ladder == null and carrying == "" and not _carrying_giust and _merdiven_var() else "")
		"block_0", "block_1":
			hud.set_prompt(tr("UI_PROMPT26_BLOCK") if _yol_ac else "")
		_:
			hud.set_prompt("")


## Öğleden sonra merdivenler kaldırılır; görünmeyen merdivene tutunulmaz
func _merdiven_var() -> bool:
	return is_instance_valid(ic_merdiven) and ic_merdiven.visible


func _on_interact(id: String) -> void:
	match id:
		"well":
			if phase == "wave1" and water < 3:
				_pick("water")
		"pile_barrel", "pile_earth", "pile_plank":
			if phase == "wave2" and repaired < 3:
				_pick(id.trim_prefix("pile_"))
		"breach":
			_deliver()
		"sur_okcu":
			if phase == "wave1" and carrying == "water" and water == 2:
				_drop()
				water += 1
				ok_yeri = "sur"
				player.hand_gesture("show")
				_update_objective()
				_sur_okcu_cik()
		"ic_merdiven":
			if _surda() and _merdiven_var():
				player.merdiven_inis()
		"ic_merdiven_alt":
			if not _surda() and player.ladder == null and not player.frozen and carrying == "" and not _carrying_giust and _merdiven_var():
				IcMerdiven.tutun(ic_merdiven, player)
				hud.set_prompt("")
		"block_0", "block_1":
			if not _yol_ac:
				return
			var b := get_node_or_null("Block%s" % id.trim_prefix("block_")) as Node3D
			if b == null or b.has_meta("moved"):
				return
			b.set_meta("moved", true)
			for c in b.get_children():
				if c is StaticBody3D:
					c.queue_free()
			# Fıçı yana yatırılır: yan yatınca ekseni yataydır, yarıçapı (0,42) kadar yükselir (eskiden yarısı toprağa
			# gömülüyordu). Yattığı yerde katıdır.
			# Omuz verip devirir: önce sallanır (zorlanma), sonra yan yatıp yoldan yuvarlanır
			player.shake(0.18)
			Audio.sfx("sandik", -15.5, 0.86)
			var tw := create_tween()
			tw.tween_property(b, "rotation:z", deg_to_rad(8), 0.12)
			tw.tween_property(b, "rotation:z", deg_to_rad(-5), 0.12)
			tw.tween_property(b, "rotation:z", 0.0, 0.08)
			tw.tween_property(b, "rotation:x", deg_to_rad(90), 0.35).set_ease(Tween.EASE_IN)
			var yon := _yuvarla(int(id.trim_prefix("block_")))
			var son := b.position + yon * 2.6
			var sy := _visible_floor(son)
			son.y = (b.position.y if is_nan(sy) else sy) + 0.42      # sur dibinde toprak yükselir: gömülmez
			tw.parallel().tween_property(b, "position", b.position + Vector3(0, 0.42, 0) + yon * 0.6, 0.35)
			tw.tween_callback(func():
				Audio.sfx("fici", -9.5, 0.90)
				Vfx.dust(self, b.global_position, 0.6)
				player.shake(0.25))
			# Yuvarlanır (ekseni yatay: x'te döner) ve duvarın dibinde durur
			tw.tween_property(b, "position", son, 0.7).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(b, "rotation:y", deg_to_rad(200), 0.7).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func():
				for c in b.get_children():
					if c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh and ((c as MeshInstance3D).mesh as CylinderMesh).height > 0.5:
						Props.make_solid(c as MeshInstance3D)
						break)
			Audio.sfx("fici", -11.5, 0.93)
			_cleared += 1
			hud.set_objective(tr("UI_OBJ26_CLEAR") % [_cleared, BLOCKS.size()], _engel_yeri())
			if _cleared < BLOCKS.size():
				hud.bark("SPK_DEFENDER", "D26_S_CLEAR_1", 2.2)
			else:
				if not GameState.autotest and not sur.eski_mi:
					await get_tree().create_timer(1.1, false).timeout      # kanat, fıçı önünden yuvarlanınca açılır
				_open_postern()


## Yol açılınca poterna da açılır: içeriden fenerli bir nöbetçi kanatları çeker, sıcak ışık peribolosa düşer
func _open_postern() -> void:
	var door := Vector3(POSTERN.x, 0.0, LandWalls.INNER_Z1 if sur.eski_mi else sur.ic_sur_z1())
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffb862")
	glow.light_energy = 0.0
	glow.omni_range = 7.0
	glow.position = door + Vector3(0, 1.8, 0.6)
	add_child(glow)
	if not sur.eski_mi:
		# Yeni sette kapı setin kendi poternası (iç surun peribolos yüzü; SurOyun.ic_poterna): kanadı peribolosa açılır
		(walls as SurSetSahne).ic_poterna_ac(true)
		# Geçidin içi karanlık (oyuğun arkası taş duvardı: içeri taşınan komutan duvara giriyordu); yerde fenerin sönük ışığı
		var kr := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(IstSurlar.POTERNA_W + 0.02, IstSurlar.IC_PO_HS + 0.2)
		kr.mesh = qm
		var gr := Gradient.new()
		gr.set_color(0, Color(0.012, 0.01, 0.009))
		gr.set_color(1, Color(0.075, 0.052, 0.032))
		var gt := GradientTexture2D.new()
		gt.gradient = gr
		gt.fill_from = Vector2(0.5, 0.35)
		gt.fill_to = Vector2(0.5, 1.0)
		var km := StandardMaterial3D.new()
		km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		km.albedo_texture = gt
		kr.material_override = km
		kr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(kr)
		kr.global_position = door + Vector3(0, IstSurlar.IC_PO_HS * 0.5, -IstSurlar.IC_PO_D + 0.04)
	for k: float in ([-1.0, 1.0] if sur.eski_mi else []):
		var hinge := Node3D.new()
		hinge.position = door + Vector3(k * 1.0, 0, 0.12)
		add_child(hinge)
		Props.box(hinge, Vector3(0.95, 3.0, 0.1), Vector3(-k * 0.48, 1.5, 0), Color("4a3220"))
		Props.box(hinge, Vector3(0.95, 0.12, 0.12), Vector3(-k * 0.48, 2.2, 0.06), Color("2a2622"))
		var tw := create_tween()
		tw.tween_interval(0.3)
		tw.tween_property(hinge, "rotation:y", k * deg_to_rad(-100), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var lt := create_tween()
	lt.tween_interval(0.4)
	lt.tween_property(glow, "light_energy", 2.2, 0.8)
	Audio.sfx("door_metal", -6.0, 0.8)
	var keeper := Soldier.new(Color("5a6a7a"), "stand", "helm")
	keeper.position = door + Vector3(0.7, 0, 0.9 if sur.eski_mi else 1.4)
	keeper.set_meta("no_talk", true)
	add_child(keeper)
	keeper.equip("spear")      # kapının nöbetçisi: şehir düşerken kollarını kavuşturmuş seyrediyordu
	keeper.face_toward(giust.global_position)
	hud.bark("SPK_DEFENDER", "D26_S_CLEAR_2", 2.4)
	if GameState.autotest or sur.eski_mi:      # oyuncu zaten kapının önünde: bakışı çekilmez
		player.face(door + Vector3(0, 1.6, 0))


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	if _outcome != "26.3":
		Siege.resolve(false)
	GameState.set_outcome(26, _outcome)
	await Siege.show_page(hud, 26)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"replay":
			GameState.replay_scene()
		"next":
			# Kuşatmanın son sayfası (Bölüm 27, Galata) ve Büro'daki kapanış
			var nxt := Siege.next_path(26)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW26_TITLE")
	c.nodes = [
		{"id": "waves", "key": "FLOW26_WAVES", "pos": Vector2(0.5, 0.12)},
		{"id": "dawn", "key": "FLOW26_DAWN", "pos": Vector2(0.5, 0.26)},
		{"id": "giust", "key": "FLOW26_GIUST", "pos": Vector2(0.3, 0.42)},
		{"id": "aya", "key": "FLOW26_AYA", "pos": Vector2(0.3, 0.58)},
		{"id": "26.1", "key": "FLOW_26_1", "pos": Vector2(0.16, 0.76), "outcome": true},
		{"id": "26.2", "key": "FLOW_26_2", "pos": Vector2(0.44, 0.76), "outcome": true},
		{"id": "26.3", "key": "FLOW_26_3", "pos": Vector2(0.76, 0.5), "outcome": true},
	]
	c.edges = [["waves", "dawn"], ["dawn", "giust"], ["dawn", "26.3"], ["giust", "aya"], ["aya", "26.1"], ["aya", "26.2"]]
	for k in (["waves", "dawn", "26.3"] if _outcome == "26.3" else ["waves", "dawn", "giust", "aya", _outcome]):
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH26_STATS") % [Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	c.footer_lines.insert(0, Grade.finish("26"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "26.1", "nophoto": "26.2", "hold": "26.3", "hold_box": "26.3", "hold23": "26.3", "hold3": "26.3",
		"hold_lose": "26.1"}.get(v, "26.1")
	var want_w: String = {"hold": "W10", "hold_box": "W10", "hold23": "W12", "hold3": "W11", "warn_notrust": "", "hold_lose": "W1"}.get(v, "")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("26", {})
	var ok: bool = _outcome == expected and not page.is_empty() and water == 3 and repaired == 3 \
		and (_cleared == 2 or _outcome == "26.3") and String(GameState.flags.get("world10", "")) == want_w
	# Yenilgi testi: oyuncu düelloda yere düşmüş ve düello kaybedilmiş olmalı
	if v.ends_with("lose"):
		ok = ok and player.downs >= 1 and not _duel_won
	# Şafak tüfeği: en az üç atış, en az bir isabet
	ok = ok and gun_shots >= 3 and gun_hits >= 1
	# Düşman tüfekçisi: en az bir atış; bot kaçar (=lose'da kaçmaz, yine de ateş edilmiş olmalı)
	# (=lose'da düello tüfekçinin ilk nişanından önce kaybedilebilir: atış beklenmez)
	ok = ok and (gunner_shots >= 1 or v.ends_with("lose")) and (gunner_dodged >= 1 or v.ends_with("lose"))
	if v == "lighter" and not ("lighter" in GameState.bag and GameState.given_to("lighter") == ""):
		printerr("AUTOTEST: yaralı Giustiniani çakmağı geri vermedi")
		ok = false
	# Tezkire Isidoros'u kafileden çıkarır; kâğıt cepte kalır (gösterildi, verilmedi)
	if v == "isidore" and not (GameState.flags.get("isidore_freed", false) and GameState.in_pocket("tezkire")):
		printerr("AUTOTEST: Isidoros kafileden çıkmadı (serbest=%s)" % GameState.flags.get("isidore_freed", false))
		ok = false
	if v == "kasim" and not (GameState.flags.get("isidore_freed", false) and GameState.flags.get("isidore_by", "") == "kasim"):
		printerr("AUTOTEST: Kasım Isidoros'u kafileden çıkarmadı")
		ok = false
	if (v == "candle") != _candle_lit_here:
		printerr("AUTOTEST: Ayasofya'daki mum=%s" % _candle_lit_here)
		ok = false
	if v == "council_ok" and not (_council_said == "ok" and ladder_foes == 1):
		ok = false
	if v == "council_bad" and not (_council_said == "bad" and ladder_foes == 2):
		ok = false
	if v == "hold" and Siege.next_path(26) != "":
		printerr("AUTOTEST: şehir düşmedi ama Bölüm 27 (ahitname) sırada")
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (su=%d onarım=%d fıçı=%d)" % [expected, _outcome, water, repaired, _cleared])
	print("AUTOTEST %s chapter=26 variant=%s outcome=%s water=%d repaired=%d cleared=%d world=%s gun=%d/%d gunner=%d/%d" % ["PASS" if ok else "FAIL", v, _outcome,
		water, repaired, _cleared, String(GameState.flags.get("world10", "")), gun_hits, gun_shots, gunner_dodged, gunner_shots])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


## Çekim: yedek bölüklere işaret (reserve_loop'un bölük sözlüğü): "brace" mızraklar gediğe, "cover" kalkan altına
func _squad_phase(phase: String) -> void:
	for r in get_tree().get_nodes_in_group("garrison"):
		if not str(r.name).begins_with("Squad"):
			continue
		for d in r.get_children():
			for c in d.get_children():
				if c.get("group") is Dictionary and c.get("officer") != null:
					var g: Dictionary = c.get("group")
					g["phase"] = phase
					g["t"] = 0.0
					g["dur"] = 6.0
					g["at"] = GameState.play_time - 1.0


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	phase = "wave1"
	_wave_start(1)
	player.global_position = LandWalls.BREACH + Vector3(3.5, 0.05, -7.0)
	await get_tree().create_timer(1.0, false).timeout
	player.face(LandWalls.BREACH + Vector3(0, 2.5, 0))
	await _shot("c26_01_assault.png")
	# Sur içi (SiegeChaos): sur yolundan ve iç surun üstünden peribolos: koşuşan yedekler, kaçan halk, yaralılar
	while chaos and not chaos.built:
		await get_tree().process_frame
	var ic := Camera3D.new()
	add_child(ic)
	ic.fov = 62.0
	ic.global_position = Vector3(9.4, LandWalls.OUTER_H + 4.2, 14.0)
	ic.look_at(Vector3(-10.0, 0.5, 4.0), Vector3.UP)
	ic.make_current()
	hud.visible = false
	await get_tree().create_timer(1.2, false).timeout
	await _shot("c26_01b_inside.png")
	ic.global_position = Vector3(-14.0, LandWalls.INNER_H + 11.0, -9.0)
	ic.look_at(Vector3(2.0, 0.5, 8.0), Vector3.UP)
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c26_01c_peribolos.png")
	# Yedek bölük (Garrison.squad, reserve_loop) ve ardında iç surun okçuları (PoseCrew): "hazır ol" (mızraklar gediğe)
	# ve ok yağmurunda kalkanın altına
	ic.global_position = Vector3(-11.4, 3.4, 9.8)
	ic.look_at(Vector3(-19.0, 1.4, 6.4), Vector3.UP)
	_squad_phase("brace")
	await get_tree().create_timer(1.0, false).timeout
	await _shot("c26_01d_reserves.png")
	_squad_phase("cover")
	await get_tree().create_timer(1.0, false).timeout
	await _shot("c26_01e_reserves_cover.png")
	hud.visible = true
	player.camera.make_current()
	ic.queue_free()
	walls.make_dawn(0.01)
	banner.visible = true
	banner.position = BANNER_TOWER
	emperor.visible = true
	emperor.position = LandWalls.on_rubble(LandWalls.BREACH + Vector3(1.5, 0, -4.0))
	player.face(BANNER_TOWER + Vector3(-6, 1.0, 0))
	await get_tree().create_timer(0.5, false).timeout
	await _shot("c26_02_banner.png")
	# Şafak: tüfekçi Giustiniani'ye nişan alıyor; ardından şehir düşmediyse gedikte komutan ve İmparator
	banner.visible = false
	emperor.visible = false
	gunner = Soldier.new(Color("2f5fa8"), "stand", "bork")
	add_child(gunner)
	# Barikatın yıkılan ortasında, fıçı sırasının önünde (eskiden toprak tabyanın içinde duruyordu)
	walls.set_repair(3)
	gunner.global_position = sur.on_rubble(_gp(Vector3(0.9, 0, -0.8)))
	gunner.set_meta("no_chat", true)
	gunner.face_toward(giust.global_position)
	gunner.equip("handgun")
	_nisan_durusu(gunner)
	player.global_position = sur.on_rubble(_gp(Vector3(-0.6, 0, -5.2))) + Vector3(0, 0.05, 0)
	_clear_line(player.global_position, [gunner, giust])
	player.face((gunner.global_position + giust.global_position) * 0.5 + Vector3(0, 1.3, 0))
	await get_tree().create_timer(0.6, false).timeout
	await _shot("c26_02d_gunner.png")
	gunner.queue_free()
	emperor.visible = true
	# Yüksekliği yamaçtan (Giustiniani'ninkinden değil: yamaç orada daha alçak, havada duruyordu)
	emperor.position = sur.on_rubble(Vector3(giust.position.x + 1.3, 0.0, giust.position.z - 0.8))
	player.face((giust.global_position + emperor.global_position) * 0.5 + Vector3(0, 1.4, 0))
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c26_02h_hold.png")
	emperor.visible = false
	await _bureau_alarm()
	for l in ladders:
		l.visible = false
	banner.visible = false
	emperor.visible = false
	for a in attackers:
		a.queue_free()
	attackers.clear()
	walls.set_repair(0)
	walls.make_day()
	if assault:
		assault.victory()
	if walls.field:
		walls.field.victory()
	Garrison.clear(get_tree())
	# Savunanların merdivenleri kaldırıldı (içinden geçen olmasın)
	for l in get_tree().get_nodes_in_group("ladder"):
		(l as Node3D).visible = false
	# Sabah hücumundan kalanlar: kalkanlar devrilmiş
	for mn in get_tree().get_nodes_in_group("mantlet"):
		(mn as Node3D).rotation.x = deg_to_rad(-82)
		(mn as Node3D).position.y = -0.9
		# Yolun kenarına savrulmuş: yol boyunca dizilen yeniçeriler devrik kalkanın içinde durmasın
		(mn as Node3D).position.x = signf((mn as Node3D).position.x) * 10.5
	var st := _entry_stage()
	var hr: Horse = st["horse"]
	hr.position = Vector3(0, 2.3, 15.0)
	hr.speed = 1.6
	hud.visible = false
	var ec := Camera3D.new()
	add_child(ec)
	ec.global_position = Vector3(6.2, 1.7, 3.2)
	ec.look_at(Vector3(0, 3.6, 15.0), Vector3.UP)
	ec.fov = 60.0
	ec.make_current()
	await get_tree().create_timer(0.6, false).timeout
	await _shot("c26_05_entry.png")
	ec.global_position = Vector3(-4.0, 3.2, 21.0)
	ec.look_at(Vector3(0, 3.4, 15.0), Vector3.UP)
	await get_tree().create_timer(0.2, false).timeout
	await _shot("c26_06_entry_side.png")
	hud.visible = true
	phase = "aya"
	walls.queue_free()
	walls = null
	for a in attackers:
		a.queue_free()
	attackers.clear()
	await get_tree().process_frame
	GameState.kurulum_perdesi_ac(scene_file_path, "aya_cekim", false)      # G19: çekim yolu, yalnız nabız
	city = ByzCity.new()
	city.part = "aya"
	add_child(city)
	_aya_stage()
	GameState.kurulum_perdesi_kapat()
	player.camera.make_current()     # giriş çekimlerinin kamerası hâlâ etkin kalıyordu
	await get_tree().create_timer(1.0, false).timeout
	await _shot("c26_03a_door.png")
	fatih.position = AYA + Vector3(0.2, 0, 4.6)
	fatih.face_toward(axeman.global_position)
	(axeman as Soldier).face_toward(fatih.global_position)
	player.face((fatih.global_position + axeman.global_position) * 0.5 + Vector3(0, 1.5, 0))
	hud.bark("SPK_FATIH", "D26_F_STOP", 30.0)
	await get_tree().create_timer(0.9, false).timeout
	await _shot("c26_03_aya.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = AYA + Vector3(-3.0, 1.7, 10.0)
	cv.look_at(AYA + Vector3(0.5, 4.0, 0.0), Vector3.UP)
	cv.fov = 62.0
	cv.make_current()
	await _shot("c26_cover.png")
	get_tree().quit()


# ================================================================ TAŞIMA-8: =yuru / =kare

## =yuru: gerçek bot bölümün ana yolunu YÜRÜR (ileri tuşu; bölümün kendisi gibi yalnız sur yoluna çıkış ve caddeye geçiş
## karartmalı ışınlamadır): doğuş → ok sandığı → okçular (gedik teslim yeri) → [sur yolu] merdiven ağzı → kazan →
## [peribolos] depo → barikat → poterna fıçıları → Giustiniani'nin yeri → (kulenin önünden) poterna → [cadde] Romanos iç
## kapısının önü. Satır: TASIMA8YURU … takilma/dusme. =kare: aynı yerlere ışınlanır, 8 kare (an_NN_ad.jpg) + bütçe satırı.
##   godot --path . -- --chapter=26 --autotest=yuru [--eskisur=26]
##   xvfb-run … -- --chapter=26 --autotest=kare --dialogshots=DIR [--eskisur=26]
var _yz := {"bacak": 0, "takilma": 0, "dusme": 0, "sure": 0.0, "yol": 0.0}
var _kare_n := 0


func _t8_yuru() -> void:
	Engine.time_scale = 1.0
	var kare := GameState.autotest_variant == "kare"
	var set_ad := "eski" if sur.eski_mi else "yeni"
	hud.set_fade(0.0)
	player.show_remote(true)
	for i in 10:
		await get_tree().physics_frame
	print("TASIMA8YER set=%s kuyu=%s poterna=%s fici=%s sancak=%s merdiven=%s" % [set_ad, WELL, POSTERN, BLOCKS, BANNER_TOWER,
		ladders.map(func(l): return snappedf(l.position.x, 0.1))])
	# 1. açılış (doğuş, komutana bakış)
	player.global_position = sur.dogus()
	player.frozen = false
	await _t8_bekle(0.5)
	player.face(giust.global_position + Vector3(0, 1.5, 0))
	if kare:
		await _t8_kare("acilis")
	# 2. ok sandığı → okçular (1. dalga)
	phase = "wave1"
	_wave_start(1)
	await _t8_yb("kuyu", WELL + Vector3(0.0, 0.0, 1.6), WELL + Vector3(0, 0.6, 0))
	if kare:
		await _t8_kare("ok_demeti")
	await _t8_yb("okcular", _gp(Vector3(-0.8, 0, -2.4)), sur.gedik() + Vector3(0, 2.0, 0))
	# 3. sur yolu: merdiven ağzı (bölümde karartmayla ışınlanır), kazana yürü
	var lad: Ladder = ladders[0]
	var land := Vector3(lad.position.x, sur.dis_yol_y(), 15.05 if sur.eski_mi else sur.dis_yol_z())
	var back := player.global_position
	player.global_position = Vector3(lad.position.x - 1.9, sur.dis_yol_y() + 0.05, 14.95 if sur.eski_mi else sur.dis_yol_ic_z())
	await _t8_bekle(0.4)
	await _t8_yb("merdiven_agzi", land + Vector3(-0.6, 0, 0), land + Vector3(0, -2.0, 3.0))
	if kare:
		var az := Soldier.new(Color("8a6a4a"), "stand", "turban")
		add_child(az)
		# merdivenin üstünde, tepeye yakın (basamağa basar: eğim boyunca, ön yüzünde)
		az.global_position = lad.point_at(lad.height - 1.2) + lad.front_dir() * 0.3
		az.rotation.y = PI
		az.set_meta("no_audit", true)
		# kadraj: merdiven başının 2,6 m yanından, korkuluğun üstüne çıkan azaba
		var kx := lad.position.x + 2.6 * signf(lad.position.x)      # gedikten uzak yan (stauroma gedik yanında)
		player.global_position = Vector3(kx, sur.dis_yol_y() + 0.05, 14.7 if sur.eski_mi else sur.dis_yol_ic_z())
		await _t8_bekle(0.3)
		player.face(az.global_position + Vector3(0, 1.4, 0))
		await _t8_kare("merdiven_azap")
		az.queue_free()
	# kazan sur yolunu kapatır: merdiven ağzı yanındaki kazanın merdiven tarafına (eski ve yeni sette kazan x ±8,6)
	var cx := 8.6 * signf(lad.position.x)
	await _t8_yb("kazan", Vector3(cx + 1.4 * signf(cx), 0, land.z), Vector3(cx, sur.dis_yol_y() + 0.6, land.z))
	if kare:
		player.global_position = Vector3(cx + 3.2 * signf(cx), sur.dis_yol_y() + 0.05, land.z)
		await _t8_bekle(0.3)
		player.face(Vector3(cx, sur.dis_yol_y() + 0.9, land.z + 0.3))
		await _t8_kare("kazan")
	player.global_position = back
	await _t8_bekle(0.4)
	# 4. depo → barikat (2. dalga)
	phase = "wave2"
	walls.set_repair(LandWalls.STAGES - 4)
	await _t8_yb("depo", sur.depo() + Vector3(-0.8, 0, 2.2), sur.depo() + Vector3(0, 1.0, 0))
	await _t8_yb("barikat", sur.gedik_onu() + Vector3(0.6, 0, -0.4), sur.barikat())
	if kare:
		await _t8_kare("barikat")
	# 5. poterna fıçıları (3. dalga, şafak)
	phase = "wave3"
	_yol_ac = true
	walls.make_dawn(0.01)
	await _t8_yb("fici", BLOCKS[0] + Vector3(-1.2, 0, 1.0), POSTERN + Vector3(0, 1.2, 0))
	# fıçılar çekilir (oyunda da poternaya ancak böyle geçilir), poterna açılır
	for i in BLOCKS.size():
		_on_interact("block_%d" % i)
	await _t8_bekle(2.0)
	if kare:
		await _t8_kare("poterna")
	# 6. Giustiniani'yi taşıma yolu: yaralının yanından poternaya (yeni sette iç kulenin önünden)
	await _t8_yb("giust", giust.global_position + Vector3(0.0, 0, -1.6), giust.global_position + Vector3(0, 1.0, 0))
	var t_tas := _yz["sure"] as float
	var yol_tas := _yz["yol"] as float
	for q: Vector3 in _tasima_yolu():
		await _t8_yb("tasima_ara", q, POSTERN + Vector3(0, 1.0, 0))
	# taşıma bitişi (bölümün kendi ölçüsü: poternanın 1,6 m önü, 1,2 m yakınlık; eski sette kapının nöbetçisi önünde)
	await _t8_yb("poterna", POSTERN + Vector3(-0.6, 0, 2.2), POSTERN + Vector3(0, 1.2, 0))
	print("TASIMA8YURU tasima set=%s yol=%.1f sure=%.1f" % [set_ad, float(_yz["yol"]) - yol_tas, float(_yz["sure"]) - t_tas])
	if kare:
		# taşıma pozu poternanın önünde (oyuncu ayak ucunda)
		var dir := (POSTERN - player.global_position)
		dir.y = 0.0
		dir = dir.normalized()
		_carry_at = player.global_position + dir * 1.35
		_carry_pose(dir, 0.85, 1.0)
		player.face(_carry_at + Vector3(0, 0.6, 0))
		await _t8_kare("tasima")
		giust.visible = false
	# 7. cadde: Romanos iç kapısının (eski: iç kapı) önü
	walls.make_day()
	var ro := sur.romanos()
	var co := sur.sehir_ofs(float(ro["x"]))
	var city := FallenCity.new()
	city.field = walls.field
	if sur.eski_mi:
		walls.open_inner_gate()
	else:
		city.yer = co
		walls.open_inner_gate()
	add_child(city)
	player.global_position = co + Vector3(2.6, 0.05, -9.5)
	await _t8_bekle(1.0)
	await _t8_yb("kapi", Vector3(float(ro["x"]) + 1.2, 0, float(ro["ic_z0"]) - 2.2), Vector3(float(ro["x"]), 2.4, float(ro["ic_z1"])))
	if kare:
		var horse := Horse.new(Color("e4e0d8"), Color("b3262d"), "at_sultan")
		add_child(horse)
		var sultan := Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true,
			"robe": Color("c8323a"), "hair": Color("2a1e14"), "skin": Color("e0b08a")})
		horse.mount(sultan)
		horse.position = Vector3(float(ro["x"]), 0.0, (float(ro["ic_z1"]) + float(ro["dis_z0"])) * 0.5) if not sur.eski_mi else Vector3(0, 0.0, 5.0)
		horse.rotation.y = PI
		player.global_position = co + Vector3(2.6, 0.05, -9.5)
		player.face(horse.global_position + Vector3(0, 2.0, 0))
		await _t8_kare("kapi_final")
	print("TASIMA8YURU OZET set=%s bacak=%d takilma=%d dusme=%d sure=%.1f yol=%.1f" % [set_ad, _yz["bacak"], _yz["takilma"],
		_yz["dusme"], _yz["sure"], _yz["yol"]])
	print("AUTOTEST PASS chapter=26 variant=%s set=%s takilma=%d dusme=%d" % [GameState.autotest_variant, set_ad, _yz["takilma"], _yz["dusme"]]
		if int(_yz["takilma"]) == 0 and int(_yz["dusme"]) == 0 else
		"AUTOTEST FAIL chapter=26 variant=%s set=%s takilma=%d dusme=%d" % [GameState.autotest_variant, set_ad, _yz["takilma"], _yz["dusme"]])
	get_tree().quit()


## Sonda (--sonda8): savunucu sırasının yerleri
func _t8_sonda(an: String) -> void:
	if not OS.get_cmdline_user_args().has("--sonda8"):
		return
	var sat := "SONDA8 %s" % an
	for d in defenders:
		sat += " %s" % d.global_position.snapped(Vector3.ONE * 0.1)
	print(sat)


func _t8_bekle(sn: float) -> void:
	var t := 0.0
	while t < sn:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


## Tek bacak: hedefe yürü (gerçek ileri tuşu), varınca bak. =kare: ışınlanır.
func _t8_yb(ad: String, to: Vector3, bak: Vector3) -> void:
	var t := 0.0
	var yol := 0.0
	var son := player.global_position
	var takil := 0
	var dus := 0
	var best := 1e9
	var iz := 0.0
	if GameState.autotest_variant == "kare":
		var gy := Unclip.floor_y(player, Vector3(to.x, player.global_position.y + 1.0, to.z), 2.5, 6.0)
		player.global_position = Vector3(to.x, (player.global_position.y if is_nan(gy) else gy) + 0.05, to.z)
	else:
		while t < 30.0:
			player.face(Vector3(to.x, player.global_position.y + 1.4, to.z))
			Input.action_press("move_forward")
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var p := player.global_position
			yol += Vector2(p.x - son.x, p.z - son.z).length()
			son = p
			if player.velocity.y < -7.0:
				dus += 1
			var dd := Vector2(p.x - to.x, p.z - to.z).length()
			if dd < best - 0.2:
				best = dd
				iz = t
			if dd < 0.4:
				break
			if t - iz > 6.0:
				takil += 1
				break
		Input.action_release("move_forward")
	for k in 4:
		await get_tree().physics_frame
	player.face(bak)
	for k in 4:
		await get_tree().physics_frame
	_yz["bacak"] += 1
	_yz["takilma"] += takil
	_yz["dusme"] += dus
	_yz["sure"] += t
	_yz["yol"] += yol
	print("TASIMA8YURU bacak=%s t=%.1f yol=%.1f takilma=%d dusme=%d yer=%s hedef=%s" % [ad, t, yol, takil, dus,
		player.global_position.snapped(Vector3.ONE * 0.1), to.snapped(Vector3.ONE * 0.1)])


func _t8_kare(ad: String) -> void:
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	# --karebas=N: N'den önceki kareler atlanır (yazılımsal GL'de seri 10 dakikayı aşıyordu: iki parçada çekilir)
	var bas := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--karebas="):
			bas = int(arg.trim_prefix("--karebas="))
	if _kare_n + 1 < bas:
		_kare_n += 1
		return
	for k in 8:
		await get_tree().process_frame
	# bütçe: bu bakışta 4 karenin ortalama çizim çağrısı ve ilkel sayısı (eski ↔ yeni aynı anlamdaki kameradan)
	var dc := 0.0
	var pr := 0.0
	for k in 4:
		await RenderingServer.frame_post_draw
		dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_kare_n += 1
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	print("TASIMA8KARE %s oyuncu=%s cizim=%.0f ilkel=%.0f sur=%s" % [f.get_file(), player.global_position.snapped(Vector3.ONE * 0.1),
		dc / 4.0, pr / 4.0, "eski" if sur.eski_mi else "yeni"])


## Dalga rakipleri: tür ("azap", "janissary", "genoese", "defender"), doğuş noktaları sırayla dağıtılır.
func _foe_specs(n: int, kind: String, spots: Array) -> Array:
	var out := []
	for i in n:
		var look: Dictionary
		var blade := "kilij"
		var shield := false
		var name := "SPK_AZAP"
		match kind:
			"janissary":
				look = {"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": i % 2 == 1}
				name = "SPK_JANISSARY"
				shield = i % 3 == 0
			"genoese":
				look = {"coat": Color("8a8e96"), "pants": Color("3a2a22"), "hat": "helm", "mustache": true, "beard": i % 2 == 0}
				blade = "spathion"
				shield = true
				name = "SPK_GENOESE"
			"defender":
				look = {"coat": [Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a")][i % 3], "pants": Color("3a2a22"), "hat": "helm",
					"mustache": true, "beard": i % 2 == 1}
				blade = "spathion"
				shield = i % 2 == 0
				name = "SPK_DEFENDER"
			_:
				look = {"coat": [Color("8a6a4a"), Color("b3262d"), Color("6a4a3a")][i % 3], "pants": Color("e8e0d0"), "hat": "turban",
					"mustache": true, "beard": i % 2 == 0}
		out.append({"pos": spots[i % spots.size()], "blade": blade, "shield": shield, "name": name, "look": look})
	return out


## Savunanların merdiveninin x'i: ilk hücum merdiveninin 3-6 m yanında; sur yolunda fıçı, kazan, kule yok, peribolosta engel yok
func _ic_merdiven_x() -> float:
	var x0: float = ladders[0].position.x
	var st := sur.stauroma_xs(walls) + [-8.6, 8.6]
	for dx: float in [-3.2, -3.8, -4.4, -2.6, 3.2, -5.0, 3.8, -5.6, 4.4, -6.4]:
		var x := x0 + dx
		if not sur.dis_yol_bos(x) or sur.engelde(Vector3(x, 0.0, sur.dis_sur_z0() - 2.6)) or absf(x) < sur.gedik_en() * 0.5 + 1.6:
			continue
		if st.all(func(s): return absf(float(s) - x) > 1.5):
			return x
	return x0 - 3.2


## Merdivenden çıkıp gelenlerin doğduğu yer: oyuncunun gedik/sur tarafında, 4 m ötede iki yan (boş yer _free_spot'ta)
func _ladder_heads() -> Array:
	var p := player.global_position
	var to := sur.gedik() - p
	to.y = 0.0
	to = to.normalized() if to.length() > 0.1 else Vector3(0, 0, 1)
	var side := to.cross(Vector3.UP).normalized()
	return [p + to * 4.5 + side * 1.6, p + to * 4.5 - side * 1.6]

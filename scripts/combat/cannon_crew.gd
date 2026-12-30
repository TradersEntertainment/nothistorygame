class_name CannonCrew
extends Node3D
## Topu ELLE doldur, gerçekten nişan al, ateşle (kuşatmanın top bölümleri: 17o, 18b, 20o).
##   1) Barut fıçısından torba al (E) → namluya götür, sür (E): torba namluya kayar, toz çıkar.
##   2) Tapa (saman) ve 3) gülle (ağır: yavaş yürürsün) aynı şekilde.
##   4) Tokmağı al, namluda ritimle sıkıştır: işaret yeşildeyken E (3 iyi vuruş); tokmak içeri girip çıkar.
##   5) Topun arkasına geç, nişan al: fare / A-D yön, W-S yükseklik; namludan uzanan nişan çizgisi.
##   6) Ateş (E): fitil cızırdar, alev, duman, geri tepme, sarsıntı; gülle balistik uçar (yerçekimi), hedefe değerse
##      isabet, suya/yere düşerse sıçrama; "kısa / uzun / yandan N m" bilgisi. Sonuç GunDrill.fired(acc) ile gider.
## Otomatik testte adımlar kendiliğinden yapılır, nişan hedefe göre hesaplanır.
##
## Kurulum: pivot (muylu ekseni; namlu parçaları çocukları), muzzle (namlu ağzında, -Z dışarı bakar), yerler.

signal finished(acc: float)
signal sekti(no: int, degis: Dictionary)      # seken gülle (sekme_yuzey verildiyse): her sekişte, 1'den
signal indi(degis: Dictionary)                # ... ve saplandığı ya da durduğu yerde
signal alindi(ne: String)                     # oyuncu malzemeyi eline aldı
signal yuklendi(ne: String)                   # malzeme namluya sürüldü (oyuncu ya da yamak)

const G := 9.8
const RAM_GOOD := 3
const ITEMS := ["powder", "wad", "ball"]

var player: Player
var hud: Node
var drill: GunDrill
var pivot: Node3D
var muzzle: Node3D
var recoil_node: Node3D          # geri teper (topun kökü)
var aim_spot := Vector3.ZERO      # nişan alırken oyuncunun durduğu yer (dünya)
var supplies := {}                # "powder" | "wad" | "ball" | "rammer" -> Vector3 (dünya)
var target: Callable              # () -> Vector3 hedefin şu anki yeri
var hit_radius := 6.0
var tolerance := 30.0             # bu kadar ıskada doğruluk 0
## Usta nişanı kendi alır, Tolga yalnız doldurur (28o: Edirne'de deneme güllesi kısa düştüyse Urban nişanı bırakmaz)
var master_aims := false
var ground_y := 0.0               # güllenin düştüğü düzlem (deniz / zemin)
var load_radius := 2.8
var yaw_limit := 25.0
var pitch_min := -6.0
var pitch_max := 28.0
var design_elev := 9.0            # doğru atış yaklaşık bu yükseklikte olsun: hız buna göre ayarlanır
var power := 1.0                  # barut miktarı (18b: az barut = kısa atış)
## Gülle kamerası: ateşte kamera gülleyi ağır çekimde hedefe kadar izler, düştüğü yeri gösterir, sonra oyuncuya döner
var ball_cam := false
var _bcam: Camera3D
var cam_bekle := 1.4              # gülle kamerası indiği yerde kaç sn kalır
var cam_geri := 3.0               # ... ve kaç m geri çekilir (20o: çöken duvar kadraja sığsın)
## Gülle hedefin çevresine girince havada durmaz, katı yüze (sura) değene dek uçar; isabet ölçüsü aynı
var yuzeyde := false
var _girdi := false
var aim_back := 4.2               # nişan alırken göz namlu ağzının bu kadar gerisinde
var aim_side := 0.7               # ... ve namlu ekseninin bu kadar sağında (büyük topta namlu görüşü kapatmasın)
var spawn: Array = []             # sahnede görünür karşılığı olmayan malzemeler: bunlar için model konur
var hoist_prompt := ""            # boş değilse gülle elle taşınmaz: namlu ağzında E basılı tutulur, makara indirir (34o)
var hoist_time := 2.5
var gulle_r := 0.0                # taş güllenin yarıçapı (m): elde, havada aynı boy; 0: küçük topun güllesi (elde 13 cm, havada 20 cm)
var tas_hedef := false            # hedef sur: isabette alevli patlama değil taş kırığı ve kireç tozu (taş gülle patlamaz)
var usta_bekle: Callable          # usta nişanı alırken, ateşten önce: bölüm ustayı topa yürütür, oyuncunun çekilmesini bekler (await)
var ram_needed := RAM_GOOD        # tokmakta gereken iyi vuruş (34o: büyük gülle sıkışırsa 6)
var on_aim: Callable             # nişana geçilince (ör. siperlik kalkar: sur görünsün)
var before_fire: Callable         # ateşten hemen önce (ör. Urban'ın topunda ahşap siper kaldırılır)
var alev_pay := Vector2(2.2, 0.6)      # ağız alevinin namlu ucundan uzaklığı: ileri, yukarı (m). Topun Muzzle'ındaki "alev_pay" metası önce gelir
var on_blast: Callable            # namlu patladığı anda (parlama, duman: fitil bitmeden ateş almasın)
var after_fire: Callable
var falya: Node3D                 # varsa fitil alevi bu düğümde yanar (yoksa topun "Falya" düğümünde, o da yoksa muylunun biraz gerisinde)
## Karada atılan top (20o, 28o, 32o, arena): (x, z) -> y, yerin gerçek yüksekliği. Verilmezse güllenin düştüğü düzlem
## sudur (su sütunu, şapırtı). Verilirse gülle ova düzleminin altına, hendeğin dibine kadar iner; toprak savrulur, krater
## kalır. İsabet ölçüsü yine ova düzlemini kestiği yerden alınır (nişanın zorluğu aynı).
var zemin: Callable
var ok_acc := 1.0                 # bölümün isabet saydığı doğruluk: üstündeki atışa "Kısa kaldı" denmez
## Bölüm isabeti güllenin düştüğü yere göre kendisi sayıyorsa (33o, 34o): gerçek hedef ve çevresindeki sınır (m, yatay).
## `target` o zaman yalnız nişan yeridir (yürüyen geminin önü). Ekrandaki yazı, yön ve metre gerçek hedefe göre ölçülür;
## sonuç `counted`ta durur, bölüm de onu okur: yazı ile ustanın sözü aynı ölçüden çıkar
var real_target: Callable
var ok_dist := 0.0
var counted := false              # son gülle bölümce isabet mi
## (önceki yer, şimdiki yer) -> Vector3: gülle geminin gövdesine girdiyse girdiği nokta, yoksa INF. Verilirse nişan yerinin
## çevresindeki küre aranmaz (33o: gülle geminin önündeki boşlukta patlıyor, kıça gelen gövdenin içinden geçiyordu)
var hull: Callable
var hit_water := false            # hedef suyun yüzü (33o uyarı atışı): isabette kıymık patlaması değil su sütunu
var miss_dir := ""                # son gülle hedefe göre: short | long | left | right (ustanın sözü buna göre)
var aim_mark := true              # nişan alırken hedefin üstünde işaret (33o'da kapalı: hedef yürüyen geminin önü)
## Topu yamaklar doldurur (32o: 17o'da fustayı vuran nişancı): adımlar kendiliğinden ilerler, oyuncu yalnız nişan alır
var helped := false
var help_kadar := ""             # boş değilse yamaklar yalnız bu adıma kadar doldurur ("ball": barut ve tapa onlardan), gerisi oyuncunun
var on_help: Callable             # (adım): bölüm yamakları canlandırır; doldurma bitince "aim" ile çağrılır
var help_from := Vector3.INF      # yamağın malzemeyi uzattığı yer (dünya)
const Sekme := preload("res://scripts/combat/sekme.gd")
const HELP_T := {"powder": 1.6, "wad": 0.9, "ball": 1.2, "ram": 1.6}
var _help_t := 0.0
## (adım) -> bool: yamak yerine vardı mı. Verilirse adım, adam oraya varana dek başlamaz (tokmak sesi adam yoldayken gelmez);
## on_help yine hemen çağrılır, adamı bölüm yürütür. Denemede beklenmez
var yamak_hazir: Callable
var _yamak_bekler := false
## () -> Node3D: tokmak şu an kimin elinde (kimse tutmuyorsa null). Doluyken boş sehpadan ikinci bir tokmak alınmaz; tutanın yanına
## giden onun elinden alır: `alindi("rammer")` gelir, bölüm o kişinin elini boşaltır
var tokmak_kimde: Callable
var _tokmak_im := Vector3.INF
## devret'ten sonra topun başındaki oyuncuya yazılacak istem (çevrilmiş; boş: yok). Bölüm yazar, geri alma kararı da onundur
var devir_istem := ""
var _devir_istemi_acik := false
## Bölümün kendi hedefi ("… nişan al (atış 1/3)"): doluysa adım ipucunun üstünde ilk satırda durur, nişan alırken de kalır ve işaret
## hedefi gösterir. Boşsa eskisi gibi yalnız adım ipucu yazılır (bölümün drill.start'tan önceki yazısı aynı karede eziliyordu)
var objective_head := ""
var hedef_kim: Object               # Hud.hedef_tut ile satırı alan iş (boşsa bölümün kendi hedefi yazılır)
## (Vector3) -> bool: ıskanın düştüğü yeri bölüm kendisi gösterdiyse true (18b: köprünün döşemesi; içinden su sütunu çıkmaz)
var on_ground: Callable

## SEKEN GÜLLE (scripts/combat/sekme.gd): (x, z) -> {"tur", "y"}. Verilirse yay, halka ve uçuş o yolu izler; hedef aranmaz, patlama olmaz,
## sekti / indi sinyalleri gelir, sonuç `sekme_yol`da durur, finished(sekme sayısı) ile biter. Verilmezse her şey eskisi gibi.
var sekme_yuzey: Callable
var sekme_ayar := {}              # Sekme.AYAR'ın üstüne
var sekme_hiz := 62.0             # tam barutla ağız hızı (m/sn); power ile çarpılır
var sekme_yol := {}               # son atışın yolu (Sekme.yol)
var sekme_izi: Callable           # (degis: Dictionary, no: int) -> void: yere değişte efekt ve ses (su, çamur); yoksa düz toprak
var nisan_fov := 0.0              # nişanda görüş açısı (0: değişmez)
var nisan_goz := 0.0              # nişanda göz bu kadar yüksekte (m)
var adimlar: Array = []           # boş değilse yalnız bu doldurma adımları vardır (ör. ["powder", "ball"]: tapasız, tokmaksız)
var yamak_adim: Array = []        # bu adımları yamaklar yapar, gerisi oyuncunun (ör. ["powder", "ram"])
var yon_kilit := false            # nişanda yalnız yükseklik ayarlanır
var esya_yap: Callable            # (adım) -> Node3D: başka dönemin malzemesi (null dönerse bu dosyanınki)
var ucan_yap: Callable            # (yarıçap) -> Node3D: havadaki gülle (yoksa taş gülle)
var tutus := {}                   # adım → [elde yeri (kameranın yereli), sol avuç, sağ avuç (eşyanın yereli)]: küçük eşya iki avuçta; ya da
                                  # [elde yeri, ayar sözlüğü]: iki kolla yatık yük (Player.iki_kolla), eller eşyanın kutusuna göre
var hiz_carp := 1.0               # nişan tuşlarının hızı (1: derecede 14 yan, 7 dik)
## İkinci, küçük barut yığını: oradan alan az barutla atar (hangi yığına uzandıysan o). Boş: yalnız `supplies["powder"]` vardır.
## {"yer": Vector3 (dünya), "power": 0.7, "istem": "UI_…" (E'yi kendi söyler), "alindi": Callable, "bot": bool (deneme botu bunu alır)}
var az_barut := {}

var state := "idle"               # powder | wad | ball | ram | aim | fly | done | idle
var carrying := ""
var last_impact := Vector3.INF
var feedback := ""                # ekrandaki kısa bilgi (erken/geç, kısa/uzun)
var _feedback_t := 0.0
var ram_phase := 0.0
var ram_good := 0
var yaw := 0.0                    # derece, dinlenmeye göre
var elev := 0.0                   # derece, yatayla
var speed := 60.0
var _held: Node3D
var _two_hands := false           # G28: taşınan şey iki elde (hold_both)
var _ram_tw: Tween
var _ram_p0 := Vector3.INF        # G28: eldeki harbinin dinlenme yeri (vuruşlar üst üste binmesin)
var _rammer_prop: Node3D
var _marker: MeshInstance3D
var agiz_halka := 0.42                          # namlu ağzındaki halkanın ölçeği (1: 0,6 m yarıçap)
var _sight: MeshInstance3D
var _ball: Node3D
var _vel := Vector3.ZERO          # ateşteki hız (uçuş kapalı biçimde: _ball_at)
var _p0 := Vector3.ZERO           # ateşteki konum (namlunun ağzı)
var _fly_t := 0.0
var _duzlem := Vector3.INF        # güllenin ova düzlemini kestiği nokta (karada: isabet ölçüsü)
var _trail_t := 0.0
var _rest_fwd := Vector3.FORWARD
var _corr := Basis.IDENTITY
var _rest_pivot := Basis.IDENTITY
var _rest_root := Vector3.ZERO
var _aiming := false
var _cooldown := 0.0
var _hoist_t := 0.0
var _hoist_ball: Node3D
## Nişan: güllenin gerçekten düşeceği yer (uçuşla aynı fizik ve çarpışma) ve oraya giden yay
var predicted := Vector3.INF
var _land: MeshInstance3D
var _arc: MultiMeshInstance3D
var _pred_key := Vector3.INF
const ARC_DOTS := 36
var _pred_fire := Vector3.INF      # ateş anındaki öngörü (test: gerçek düşüşle karşılaştırılır)


func setup() -> void:
	_rest_pivot = pivot.global_basis
	_rest_fwd = (-muzzle.global_basis.z).normalized()
	_corr = Basis.looking_at(_rest_fwd, Vector3.UP).inverse() * _rest_pivot
	if recoil_node:
		_rest_root = recoil_node.position
	elev = rad_to_deg(asin(clampf(_rest_fwd.y, -1.0, 1.0)))
	# Ek donatı: sahnede olmayan malzemeler (barut fıçısı, gülle yığını, tapa sepeti), tokmak, hedef halkası
	for k in spawn:
		if supplies.has(k) and k != "rammer":
			_spawn_supply(k, supplies[k])
	if supplies.has("rammer"):
		# Tokmak sehpası: iki direk ve üst kiriş; tokmak kirişe yaslı
		var st := Node3D.new()
		get_parent().add_child(st)
		var rp: Vector3 = supplies["rammer"]
		st.global_position = Vector3(rp.x, _floor_y(rp) if player else rp.y, rp.z)
		# Yontma iki kazık ve üstlerine oturan kiriş, tek ağ (altı köşeli düz borulardı)
		preload("res://scripts/level/mutfak.gd").direkler(st, [[Vector3(-0.47, -0.1, 0.36), Vector3(-0.44, 1.52, 0.34), 0.05],
			[Vector3(0.46, -0.1, 0.34), Vector3(0.45, 1.5, 0.36), 0.047], [Vector3(-0.6, 1.46, 0.35), Vector3(0.6, 1.44, 0.35), 0.038]], Color("6a4a2e"), 5)
		_rammer_prop = _rammer_mesh()
		get_parent().add_child(_rammer_prop)
		_rammer_prop.global_position = supplies["rammer"] + Vector3(0, 1.4, 0)
		_rammer_prop.rotation = Vector3(deg_to_rad(15), 0, 0)
	_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.605      # ince: 15 cm kalınlığındaki halka eşyanın kendisini örtüyordu
	tm.outer_radius = 0.65
	_marker.mesh = tm
	_marker.material_override = Props.mat(Color("ffd060"), 1.2, false, "", false)
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	get_parent().add_child(_marker)
	_land = MeshInstance3D.new()
	var lt := TorusMesh.new()
	lt.inner_radius = 0.9
	lt.outer_radius = 1.0
	lt.rings = 32
	_land.mesh = lt
	var lmat := Props.mat(Color("ff7a30"), 2.5, false, "", false).duplicate() as StandardMaterial3D
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.albedo_color.a = 0.9
	lmat.no_depth_test = true            # dalga, tepe ya da namlu arkasında kalsa da görünsün
	lmat.render_priority = 10             # su yüzeyinden (saydam) sonra çizilir
	_land.material_override = lmat
	_land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_land.visible = false
	get_parent().add_child(_land)
	_arc = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var dot := SphereMesh.new()
	dot.radius = 0.12
	dot.height = 0.24
	dot.radial_segments = 6
	dot.rings = 3
	mm.mesh = dot
	mm.instance_count = ARC_DOTS
	_arc.multimesh = mm
	var amat := Props.mat(Color("ffd070"), 0.8, true, "", false).duplicate() as StandardMaterial3D
	amat.albedo_color.a = 0.55
	amat.render_priority = 10
	_arc.material_override = amat
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.visible = false
	get_parent().add_child(_arc)
	_sight = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.04, 0.04, 40.0)
	_sight.mesh = bm
	var sm := Props.mat(Color("ffe6a0"), 1.5, true, "", false)
	sm.albedo_color.a = 0.35
	_sight.material_override = sm
	_sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sight.visible = false
	get_parent().add_child(_sight)


## Doğru yüksekliği design_elev civarına oturtan namlu hızı (hedef uzaklığına göre).
func _tune_speed() -> void:
	var t: Vector3 = target.call()
	var m := muzzle.global_position
	var d := maxf(Vector2(t.x - m.x, t.z - m.z).length(), 5.0)
	var dy := t.y - m.y
	var th := deg_to_rad(design_elev)
	var den := 2.0 * cos(th) * cos(th) * (d * tan(th) - dy)
	speed = sqrt(G * d * d / den) if den > 0.1 else sqrt(G * d / sin(deg_to_rad(2.0 * maxf(design_elev, 5.0))))


## Top başındayken eldeki çanta eşyası cebe girer (sahibi: "topu doldururken elimizde bant çok saçma"); iş bitince çıkar
var _stowed := false


func _stow_hands(on: bool) -> void:
	if player == null or not is_instance_valid(player) or on == _stowed:
		return
	_stowed = on
	player.stow_hands(on)
	player.hand_tuck = on        # boş el kadrajdan iner (gülle ve tokmakta hold_both eli yine nesneye götürür)


func _exit_tree() -> void:
	_stow_hands(false)


func begin(p_power := 1.0) -> void:
	_stow_hands(true)
	_devir_birak()
	power = p_power
	_tam_guc = p_power
	state = "powder"
	_adim_atla()
	carrying = ""
	ram_good = 0
	yaw = 0.0
	_aiming = false
	last_impact = Vector3.INF
	miss_dir = ""
	counted = false
	_tune_speed()
	player.frozen = false
	player.hiz_al("top")
	if helped or not yamak_adim.is_empty():
		_yamak_basla()
	_update_marker()
	if GameState.autotest:
		_auto.call_deferred()


func end() -> void:
	_stow_hands(false)
	state = "idle"
	_aiming = false
	if _held and is_instance_valid(_held):
		_held.queue_free()
	_held = null
	if player:
		_release_two()
		player.free_hold = Vector3.INF
	if _hoist_ball and is_instance_valid(_hoist_ball):
		_hoist_ball.queue_free()
	_hoist_ball = null
	_hoist_t = 0.0
	carrying = ""
	# Gülle havadayken bırakıldıysa (süre doldu): gülle havada asılı, kamera orada kalmasın
	if is_instance_valid(_ball):
		_ball.queue_free()
	_ball = null
	if is_instance_valid(_bcam):
		_bcam.queue_free()
		if player and is_instance_valid(player.camera):
			player.camera.current = true
	_bcam = null
	if _marker:
		_marker.visible = false
	if _land:
		_land.visible = false
		_arc.visible = false
	if _sight:
		_sight.visible = false
	if hud:
		hud.set_prompt("")
	if player:
		player.hiz_al("top")
	if _rammer_prop and supplies.has("rammer"):
		_rammer_prop.global_position = supplies["rammer"] + Vector3(0, 1.4, 0)
		_rammer_prop.rotation = Vector3(deg_to_rad(15), 0, 0)
		_rammer_prop.visible = true


func step_index() -> int:
	return ["powder", "wad", "ball", "ram", "aim"].find(state) if state in ["powder", "wad", "ball", "ram", "aim"] else 5


## Şu anki adımın açıklaması (GunDrill ekranda gösterir).
func hint() -> String:
	if _yamakta():
		return tr("UI_CREW_GO_AIM" if help_kadar == "" else "UI_CREW_TAKE_" + help_kadar.to_upper())
	match state:
		"powder", "wad", "ball":
			if state == "ball" and hoist_prompt != "":
				return tr(hoist_prompt)
			if carrying == "":
				return tr("UI_CREW_TAKE_" + state.to_upper())
			return tr("UI_CREW_LOAD")
		"ram":
			if carrying != "rammer":
				return tr("UI_CREW_TAKE_RAMMER")
			return tr("UI_CREW_RAM") + "  %d/%d" % [ram_good, ram_needed]
		"aim":
			if _aiming:
				return tr("UI_CREW_AIM_KEYS")
			return tr("UI_CREW_GO_AIM")
	return ""


## Şu anki doldurma adımı yamakların mı
func _yamakta() -> bool:
	return state in ITEMS + ["ram"] and (helped or yamak_adim.has(state))


func _yamak_basla(gecik := 0.0) -> void:
	if not _yamakta():
		return
	_yamak_bekler = yamak_hazir.is_valid() and not GameState.autotest
	if not _yamak_bekler:
		_yamak_isle(gecik)
	if on_help.is_valid():
		on_help.call(state)


## Yamağın elindeki iş başlar: süre ve tokmağın üç vuruşu
func _yamak_isle(gecik := 0.0) -> void:
	_yamak_bekler = false
	_help_t = float(HELP_T.get(state, 0.0)) + gecik
	if state == "ram":
		ram_good = ram_needed
		for i in 3:
			get_tree().create_timer(gecik + 0.25 + 0.5 * i, false).timeout.connect(Audio.sfx.bind("land_thud", -8.0, 0.95 + i * 0.1))


## Bu topta olmayan doldurma adımlarını geç
func _adim_atla() -> void:
	while not adimlar.is_empty() and state in ITEMS + ["ram"] and not adimlar.has(state):
		state = {"powder": "wad", "wad": "ball", "ball": "ram", "ram": "aim"}[state]


func _spot() -> Vector3:
	if _yamakta():
		return aim_spot if help_kadar == "" else supplies.get(help_kadar, aim_spot)
	match state:
		"powder", "wad", "ball":
			if state == "ball" and hoist_prompt != "":
				return muzzle.global_position
			return muzzle.global_position if carrying != "" else supplies.get(state, muzzle.global_position)
		"ram":
			return muzzle.global_position if carrying == "rammer" else _tokmak_yeri()
		"aim":
			return aim_spot
	return muzzle.global_position


## Hedef satırına yazar. hedef_kim: satırı o an tutan iş (yan iş gibi); hikâyenin araya giren yazısı ezilmez, ekranı da bölmez
func _hedefe(yazi: String, yer: Variant) -> void:
	if hedef_kim != null and is_instance_valid(hedef_kim):
		hud.hedef_tutan_yaz(hedef_kim, yazi, yer)
	else:
		hud.set_objective(yazi, yer)


func _update_marker() -> void:
	if _marker == null:
		return
	var on := state in ["powder", "wad", "ball", "ram", "aim"] and not _aiming and not (state == "aim" and master_aims) and not devredildi
	_marker.visible = on
	if on:
		var sp := _spot()
		if sp.is_equal_approx(muzzle.global_position):
			# Namlu ağzının çevresinde halka (namlu eksenine dik)
			var fwd := -muzzle.global_basis.z
			_marker.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * agiz_halka), muzzle.global_position + fwd * 0.05)
		else:
			_marker.global_transform = Transform3D(Basis.IDENTITY, Vector3(sp.x, _floor_y(sp) + 0.06, sp.z))
	_yaz_hedef()


## Hedef satırı: üstte bölümün görevi (objective_head), altında şu anki adım ve yerinin işareti. Nişanda, ateşte ve nişanı
## usta alırken yalnız görev kalır ("Topun arkasına geç" yazısı nişan boyunca duruyordu).
func _yaz_hedef() -> void:
	if hud == null or state in ["idle", "done"]:
		return
	if devredildi:      # iş ustalarda: "torbayı al", "topun arkasına geç" yazmaz
		_hedefe(objective_head, null)
		return
	if _aiming or state == "fly" or (state == "aim" and master_aims):
		_hedefe(objective_head, target.call() if _aiming and aim_mark and objective_head != "" else null)
	else:
		if state == "ram" and carrying != "rammer" and tokmak_kimde.is_valid():      # tokmağı taşıyan yürür: işaret onu izler
			_hedefe(hint() if objective_head == "" else objective_head + "\n" + hint(), func() -> Vector3: return _tokmak_yeri() + Vector3.UP)
			return
		var sp := _spot()      # namlu ağzı zaten göz hizasında: işaret 1 m üstte gökyüzünde kalıyordu
		_hedefe(hint() if objective_head == "" else objective_head + "\n" + hint(), sp + Vector3(0, 0.38 if sp.is_equal_approx(muzzle.global_position) else 1.0, 0))


## Bölümün görev satırını tazele (saniye sayan bölüm: 33o); adım ipucu ve işareti yerinde kalır
func set_head(metin: String) -> void:
	if metin != objective_head:
		objective_head = metin
		_yaz_hedef()


func _floor_y(p: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p + Vector3(0, -6.0, 0))
	q.exclude = [player.get_rid()]
	var h := space.intersect_ray(q)
	# Etkileşim gövdesi zemin değildir (arenada gediğin görünmez "bak" kutusu: barut torbaları 1,5 m havada duruyordu)
	while not h.is_empty() and (h["collider"] as Node).is_in_group("interact_govde"):
		q.exclude = q.exclude + [(h["collider"] as CollisionObject3D).get_rid()]
		h = space.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else p.y


func _near(p: Vector3, r: float) -> bool:
	var e := player.global_position + Vector3(0, 1.0, 0)
	return Vector2(e.x - p.x, e.z - p.z).length() < r and absf(e.y - p.y) < 3.0


func _process(delta: float) -> void:
	if not crew.is_empty():
		_crew_tick()
	if _feedback_t > 0.0:
		_feedback_t -= delta
		if _feedback_t <= 0.0:
			feedback = ""
	_cooldown = maxf(0.0, _cooldown - delta)
	if state == "idle" or state == "done" or GameState.autotest:
		if state == "fly":
			_fly(delta)
		return
	if state == "fly":
		_fly(delta)
		return
	if _marker and _marker.visible and not _spot().is_equal_approx(muzzle.global_position):
		_marker.rotate_y(delta * 1.5)
	if _yamakta():
		hud.set_prompt(devir_istem if devredildi else "")
		_devir_istemi_acik = devredildi and devir_istem != ""
		if state == "ball" and hoist_prompt != "":      # makarayı da yamaklar çeker: gülle yoktan belirmez, askıda iner
			_hoist(delta)
			return
		if _yamak_bekler:
			if not bool(yamak_hazir.call(state)):
				return
			_yamak_isle()
		_help_t -= delta
		if _help_t <= 0.0:
			_help_step()
		if drill:
			drill.queue_redraw()
		return
	var pressed := Input.is_action_just_pressed("interact") and _cooldown <= 0.0
	if state == "ball" and hoist_prompt != "":
		var near_h := _near(muzzle.global_position, load_radius + 1.0)
		hud.set_prompt(tr(hoist_prompt) if near_h else "")      # metin tuşu kendisi söylüyor ("E basılı: …")
		if near_h and Input.is_action_pressed("interact"):
			_hoist(delta)
		if drill:
			drill.queue_redraw()
		return
	match state:
		"powder", "wad", "ball":
			if _az_yakin():
				hud.set_prompt(tr(String(az_barut.get("istem", "UI_CREW_TAKE_POWDER"))))
				if pressed:
					_az_al()
			elif carrying == "":
				var sp: Vector3 = supplies.get(state, muzzle.global_position)
				var near := _near(sp, 2.0)
				hud.set_prompt(("[E] " + tr("UI_CREW_TAKE_" + state.to_upper())) if near else "")
				if near and pressed:
					_take(state)
			else:
				var near := _near(muzzle.global_position, load_radius)
				hud.set_prompt(("[E] " + tr("UI_CREW_LOAD")) if near else "")
				if near and pressed:
					_load()
		"ram":
			if carrying != "rammer":
				var yer := _tokmak_yeri()
				if tokmak_kimde.is_valid() and _marker and not yer.is_equal_approx(_tokmak_im):      # yer halkası da boş sehpada kalmaz
					_tokmak_im = yer
					_marker.global_position = Vector3(yer.x, (yer.y if tokmak_kimde.call() != null else _floor_y(yer)) + 0.06, yer.z)
				var near := _near(yer, 2.0)
				hud.set_prompt(("[E] " + tr("UI_CREW_TAKE_RAMMER")) if near else "")
				if near and pressed:
					_take("rammer")
			else:
				var near := _near(muzzle.global_position, load_radius)
				ram_phase = fmod(ram_phase + delta * 0.9, 1.0) if near else 0.0
				hud.set_prompt(("[E] " + tr("UI_GUN_RAM")) if near else "")      # tersti: uzaktayken yazıyor, namluda susuyordu
				if near and pressed:
					_ram_stroke()
		"aim":
			if master_aims:                # usta nişan alıyor (_master_shot)
				var ist := devir_istem if devredildi else ""
				if ist != "" or _devir_istemi_acik:      # yalnız kendi yazdığını siler
					hud.set_prompt(ist)
				_devir_istemi_acik = ist != ""
			elif not _aiming:
				var near := _near(aim_spot, 1.8)
				hud.set_prompt(("[E] " + tr("UI_CREW_GO_AIM")) if near else "")
				if near and pressed:
					_start_aim()
			else:
				# Kolda sağ çubuk da çevirir (ipucu "R" diyordu, yalnız sol çubuk çalışıyordu)
				var yi := clampf(Input.get_axis("move_left", "move_right") + Input.get_axis("look_left", "look_right"), -1.0, 1.0)
				var pi := clampf(Input.get_axis("move_back", "move_forward") + Input.get_axis("look_down", "look_up"), -1.0, 1.0)
				if not yon_kilit:
					yaw = clampf(yaw - yi * 14.0 * hiz_carp * delta, -yaw_limit, yaw_limit)
				elev = clampf(elev + pi * 7.0 * hiz_carp * delta, pitch_min, pitch_max)
				_apply_aim()
				if pressed or Input.is_action_just_pressed("sword_attack"):
					_fire()
	if drill:
		drill.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if state == "aim" and _aiming and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := event as InputEventMouseMotion
		if not yon_kilit:
			yaw = clampf(yaw - m.relative.x * 0.06 * hiz_carp, -yaw_limit, yaw_limit)
		elev = clampf(elev - m.relative.y * 0.04 * hiz_carp, pitch_min, pitch_max)
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- işi bırakmak ve geri almak

## Oyuncu işi bıraktı mı: kalan doldurma yamakların, nişan ustanın
var devredildi := false
var _devir_once := []             # [yamak_adim, master_aims, objective_head]: geri alınca bölümün kendi ayarı döner
var _devir_yazi := ""
var _tam_guc := 1.0               # atışın kendi gücü: az barut elden bırakılınca buna döner


## Oyuncu topu bıraktı. p_adimlar: `_help_step`in kendiliğinden yapacağı adımlar (ör. ["ball", "ram"]); listede olmayan adımı
## bölüm YamakYukle ile yürüyerek getirtir. Nişanı ve ateşi usta alır (`usta_bekle`). Eldeki malzeme yerine döner.
## yazi: hedef satırı (çevrilmiş). Nişana geçmiş ya da ateşlenmiş topta hiçbir şey yapmaz. Döner: devredildi mi
func devret(p_adimlar: Array, yazi := "") -> bool:
	if devredildi or _aiming or not state in ITEMS + ["ram", "aim"]:
		return false
	_devir_once = [yamak_adim, master_aims, objective_head]
	_devir_yazi = yazi
	_eldekini_birak()
	devredildi = true
	yamak_adim = p_adimlar
	master_aims = true
	objective_head = yazi
	hud.set_prompt("")
	_update_marker()
	if state == "aim":
		if not GameState.autotest:
			_master_shot.call_deferred()
	else:
		_yamak_basla()
	return true


## Oyuncu topun başına döndü: iş hangi adımdaysa oradan yine onun (tokmak yarıdaysa baştan). Bölümün kendi yamak ve nişan ayarı
## yerine gelir: nişanı baştan ustada olan topta (28o) nişan ustada kalır. Döner: geri alındı mı
func geri_al() -> bool:
	if not devredildi or not state in ITEMS + ["ram", "aim"]:
		return false
	_devir_birak()
	_yamak_bekler = false
	_cooldown = maxf(_cooldown, 0.25)      # geri alan E, önündeki torbayı da aldırmasın
	if state == "ram":
		ram_good = 0
	_update_marker()
	return true


## Devir sürerken hedef satırı (çevrilmiş): doldurma bitip nişan sırası gelince "dolduruyorlar" yazısı kalmasın
func devir_yaz(yazi: String) -> void:
	if not devredildi:
		return
	_devir_yazi = yazi
	set_head(yazi)


## Tokmağın alınacağı yer: sehpası ya da onu şu an tutan kişi
func _tokmak_yeri() -> Vector3:
	var kim: Node3D = null
	if tokmak_kimde.is_valid():
		kim = tokmak_kimde.call()
	return kim.global_position if is_instance_valid(kim) else supplies.get("rammer", muzzle.global_position)


## Devirden önceki ayar geri gelir (yeni atış da buradan geçer: eski atışın devri kalmaz)
func _devir_birak() -> void:
	if not devredildi:
		return
	devredildi = false
	devir_istem = ""
	yamak_adim = _devir_once[0]
	master_aims = _devir_once[1]
	if objective_head == _devir_yazi:      # bölüm bu arada yeni görev yazdıysa o kalır
		objective_head = _devir_once[2]


func _eldekini_birak() -> void:
	if _ram_tw and _ram_tw.is_valid():
		_ram_tw.kill()
	_ram_p0 = Vector3.INF
	if _held and is_instance_valid(_held):
		_held.queue_free()
	_held = null
	_release_two()
	player.free_hold = Vector3.INF
	player.hiz_al("top")
	if carrying == "rammer" and _rammer_prop:
		_rammer_prop.visible = true
	if state == "powder":
		power = _tam_guc
	carrying = ""


## İki barut yığını da eldeyse bakılan seçilir (yakın olan sayılınca küçük keseye bakana büyük torba veriliyordu)
func _az_yakin() -> bool:
	if az_barut.is_empty() or state != "powder" or carrying != "" or not _near(az_barut["yer"], 1.6):
		return false
	var tam: Vector3 = supplies.get("powder", Vector3.INF)
	if not _near(tam, 1.6):
		return true
	var goz := player.camera.global_position
	var bak := -player.camera.global_basis.z
	return bak.angle_to(az_barut["yer"] + Vector3(0, 0.2, 0) - goz) < bak.angle_to(tam + Vector3(0, 0.2, 0) - goz)


func _az_al() -> void:
	power = float(az_barut.get("power", 0.7))
	_take("powder")
	if _held:      # küçük kese: eller yeni boyuna göre yeniden oturur
		_held.scale *= 0.62
		if _two_hands and not tutus.has("powder"):
			player.iki_kolla(_held)
	var alindi_is: Callable = az_barut.get("alindi", Callable())
	if alindi_is.is_valid():
		alindi_is.call()


# ---------------------------------------------------------------- taşıma ve doldurma

func _take(item: String) -> void:
	carrying = item
	_cooldown = 0.2
	Audio.sfx("al", -7.5, 1.07)
	if item == "rammer":
		if _rammer_prop:
			_rammer_prop.visible = false
		_held = _rammer_mesh()
		player.camera.add_child(_held)
		_held.position = Vector3(0.1, -0.45, -0.9)
		_held.rotation = Vector3(deg_to_rad(-70), deg_to_rad(10), 0)
		player.free_hold = Vector3(-0.02, -0.36, -0.62)        # sol el tokmağın sapında (kameraya asılı duruyordu)
	else:
		_held = _item_mesh(item)
		player.camera.add_child(_held)
		_held.position = Vector3(-0.06, -0.42, -0.8)
		player.free_hold = _held.position + Vector3(-0.07, 0.03, 0.06)   # sol el taşıdığını tutar
	player.hiz_ver("top", 0.6 if item == "ball" else 1.0)
	# G28 (DÜZELTME 25): model açıkken gülle ve harbi iki elle (Player.hold_both: sağ el de tutar, eller eşyanın
	# yerelindeki noktalarda ve onunla gider). Gülle göğüs önünde, harbi sapından iki yerden.
	if EsyaModel.acik() and item in ["ball", "rammer"]:
		_two_hands = true
		if item == "ball":
			if gulle_r > 0.0:      # büyük taş gülle kucakta: iki kol iki yanında
				_held.position = Vector3(0.0, -0.3 - gulle_r * 0.75, -0.55 - gulle_r)
				player.hold_both(Vector3(-gulle_r, 0.02, 0.06), Vector3(gulle_r, 0.02, 0.06), _held)
			else:
				_iki_avuca(item)
		else:
			_held.position = Vector3(0.05, -0.22, -0.8)
			player.hold_both(Vector3(0, -0.12, 0), Vector3(0, -0.47, 0), _held)
	elif EsyaModel.acik() and not tutus.has(item):      # torba ve tapa sol elin kenarına dayanmış, havada duruyordu
		_iki_avuca(item)
	if tutus.has(item):
		_two_hands = true
		player.free_hold = Vector3.INF
		_held.position = tutus[item][0]
		if tutus[item][1] is Dictionary:
			player.iki_kolla(_held, tutus[item][1])
		else:
			player.avuclarla(tutus[item][1], tutus[item][2], _held)
	_update_marker()
	alindi.emit(item)


## Malzemenin eldeki yeri: adım → [kameranın yerelinde yer, dönüş, ölçek]; dolu torba ağzı yukarıda, iki yanından tutulur. Ölçek:
## göze yakın duran torba ve tapa avuçları ve namluyu örtmesin
const ELDE := {
	"powder": [Vector3(0, -0.26, -0.58), Vector3(-PI * 0.5 + 0.14, 0, 0), 0.8],
	"wad": [Vector3(0, -0.2, -0.55), Vector3.ZERO, 0.62],
	"ball": [Vector3(0, -0.25, -0.58), Vector3.ZERO, 1.0],
}

func _iki_avuca(item: String) -> void:
	_two_hands = true
	player.free_hold = Vector3.INF
	_held.position = ELDE[item][0]
	_held.rotation = ELDE[item][1]
	_held.scale = Vector3.ONE * float(ELDE[item][2])
	player.iki_kolla(_held)


## G28: iki el tutuşunu bırakır (yalnız biz başlattıysak).
func _release_two() -> void:
	if _two_hands and player and is_instance_valid(player):
		player.release_both()
	_two_hands = false


func _load() -> void:
	var item := carrying
	var elle := _two_hands and item in ITEMS and player and is_instance_valid(player)
	if elle:
		_two_hands = false      # elleri YerineKoy bırakır
	_release_two()
	carrying = ""
	_cooldown = 0.3
	player.hiz_al("top")
	var n := _held
	_held = null
	if elle:
		_elle_sur(n, item)
		_advance()
		yuklendi.emit(item)
		_yamak_basla(YerineKoy.AYAR["sn_ara"].y)
		return
	player.free_hold = Vector3.INF
	# Eldeki nesne dünyaya geçer ve namluya kayar
	var gt := n.global_transform
	n.get_parent().remove_child(n)
	get_parent().add_child(n)
	n.global_transform = gt
	_surul(n, item)
	_advance()
	yuklendi.emit(item)
	_yamak_basla()


const YerineKoy := preload("res://scripts/player/yerine_koy.gd")

## Eldeki malzemeyi iki avuç ağza kadar götürür, içeri iter, çekilir (gülle elden kopup namluya uçuyordu)
func _elle_sur(n: Node3D, item: String) -> void:
	var fwd := -muzzle.global_basis.z.normalized()
	var yari := preload("res://scripts/player/sag_tut.gd").kutu(n).size.z * 0.5 * n.global_basis.get_scale().z
	var k: Node = YerineKoy.gotur(player, n, get_parent(), muzzle.global_position + fwd * (yari + 0.03),
		{"don": _boyuna(fwd).get_rotation_quaternion(), "it": muzzle.global_position - fwd * 0.9, "it_olcek": 0.6, "sil": true})
	k.koydu.connect(_surul_ses.bind(item))


## Elde nasıl tutulursa tutulsun namluya boyuna girer: ağzı (+Z) dışarıda, dibi önde
static func _boyuna(fwd: Vector3) -> Basis:
	return Basis.looking_at(-fwd.normalized(), Vector3.UP if absf(fwd.normalized().y) < 0.95 else Vector3.RIGHT)


func _surul_ses(item: String) -> void:
	Audio.sfx("harbi" if item != "ball" else "agir_otur", -2.0 if item != "ball" else -7.5, [0.93, 1.03, 0.9][ITEMS.find(item)])
	if item == "powder":
		Vfx.dust(get_parent(), muzzle.global_position - muzzle.global_basis.z * 0.3, 0.25)


## Malzeme namlunun ağzına gider, içeri kayar (yamak doldururken)
func _surul(n: Node3D, item: String) -> void:
	var fwd := -muzzle.global_basis.z
	var tw := create_tween()
	tw.tween_property(n, "global_position", muzzle.global_position + fwd * 0.15, 0.35).set_trans(Tween.TRANS_SINE)
	var ata := n.get_parent() as Node3D
	var don := _boyuna(fwd)
	if ata:
		don = ata.global_basis.orthonormalized().inverse() * don
	tw.parallel().tween_property(n, "quaternion", don.get_rotation_quaternion(), 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "global_position", muzzle.global_position - fwd * 0.9, 0.3)
	tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.6, 0.3)
	tw.tween_callback(n.queue_free)
	_surul_ses(item)


## Yamakların doldurduğu topta sıradaki adım biter: malzeme elden namluya gider, tokmak üç kez vurur
func _help_step() -> void:
	if state in ITEMS:
		var n := _item_mesh(state)
		get_parent().add_child(n)
		var fwd := -muzzle.global_basis.z
		n.global_position = help_from if help_from != Vector3.INF else muzzle.global_position + fwd * 1.1 + fwd.cross(Vector3.UP).normalized() * 1.1
		_surul(n, state)
	var biten := state
	_advance()
	yuklendi.emit(biten)
	if state == help_kadar and helped:      # buradan sonrası oyuncunun
		helped = false
		_update_marker()
		if on_help.is_valid():
			on_help.call(state)
		return
	if _yamakta():
		_yamak_basla()
	elif on_help.is_valid():
		on_help.call(state)


func _ram_stroke() -> void:
	_cooldown = 0.15
	var good := ram_phase > 0.38 and ram_phase < 0.62
	var fwd := -muzzle.global_basis.z
	if not good:
		_say(tr("UI_CREW_EARLY") if ram_phase <= 0.38 else tr("UI_CREW_LATE"))
		Audio.sfx("harbi", -12.5, 1.14)
		return
	ram_good += 1
	_say(tr("UI_CREW_GOOD"))
	_update_marker()
	Audio.sfx("harbi", -11.5, lerpf(1.0, 0.9 + ram_good * 0.1, 0.35))
	player.shake(0.12)
	# G28: model açıkken eldeki harbi kamera uzayında ileri sürülür ve geri çekilir (kopya yok; eller sapta onunla gider)
	# (son vuruşta eskisi gibi hemen biter)
	if _two_hands and _held:
		if ram_good >= ram_needed:
			_ram_done()
			return
		if _ram_p0 == Vector3.INF:
			_ram_p0 = _held.position
		var ax := (_held.basis * Vector3.UP).normalized()
		if _ram_tw and _ram_tw.is_valid():
			_ram_tw.kill()
		_ram_tw = create_tween()
		_ram_tw.tween_property(_held, "position", _ram_p0 + ax * 0.4, 0.15)
		_ram_tw.tween_property(_held, "position", _ram_p0, 0.25)
		return
	# Tokmak namluya girer, çıkar: eldeki tokmak o sırada namluda (elde ikinci bir tokmak duruyordu)
	if _held:
		_held.visible = false
		get_tree().create_timer(0.4, false).timeout.connect(func():
			if is_instance_valid(_held):
				_held.visible = true)
	var r := _rammer_mesh()
	get_parent().add_child(r)
	r.global_position = muzzle.global_position + fwd * 1.2
	r.look_at(muzzle.global_position - fwd * 2.0, Vector3.UP)
	r.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	var tw := create_tween()
	tw.tween_property(r, "global_position", muzzle.global_position - fwd * 0.4, 0.15)
	tw.tween_property(r, "global_position", muzzle.global_position + fwd * 1.2, 0.25)
	tw.tween_callback(r.queue_free)
	if ram_good >= ram_needed:
		_ram_done()


func _ram_done() -> void:
	if _ram_tw and _ram_tw.is_valid():
		_ram_tw.kill()
	_release_two()
	_ram_p0 = Vector3.INF
	if _held:
		_held.queue_free()
		_held = null
	player.free_hold = Vector3.INF
	carrying = ""
	if _rammer_prop:
		_rammer_prop.visible = true
	_advance()


## Makara: gülle namlu ağzının üstünden iner, ağza girer ve içeri kayar (E basılı tuttukça)
func _hoist(delta: float) -> void:
	var fwd := -muzzle.global_basis.z
	if _hoist_ball == null:
		_hoist_ball = _item_mesh("ball")
		get_parent().add_child(_hoist_ball)
		_hoist_ball.scale = Vector3.ONE * 2.2
		Audio.sfx("cark", 0.0, 0.93)
	_hoist_t += delta
	var k := clampf(_hoist_t / hoist_time, 0.0, 1.0)
	var above := muzzle.global_position + fwd * 0.9 + Vector3(0, 2.6, 0)
	var mouth := muzzle.global_position + fwd * 0.6
	_hoist_ball.global_position = above.lerp(mouth, minf(k / 0.75, 1.0)).lerp(muzzle.global_position - fwd * 1.0, maxf((k - 0.75) / 0.25, 0.0))
	_hoist_ball.rotate_x(delta * 2.0)
	if k >= 1.0:
		_hoist_ball.queue_free()
		_hoist_ball = null
		_hoist_t = 0.0
		Audio.sfx("agir_otur", -5.5, 0.90)
		var yamak := _yamakta()
		_advance()
		if _yamakta():
			_yamak_basla()
		elif yamak and on_help.is_valid():
			on_help.call(state)


func _advance() -> void:
	match state:
		"powder": state = "wad"
		"wad": state = "ball"
		"ball": state = "ram"
		"ram": state = "aim"
	_adim_atla()
	if drill:
		drill.step = step_index()
		drill.step_done.emit(state)
	_update_marker()
	if state == "aim" and master_aims and not GameState.autotest:
		_master_shot.call_deferred()


## Usta nişanı alır ve ateşler: namlu hedefe döner (oyuncu topun yanında kalır), kısa bir bekleyişten sonra ateş.
var _usta_no := 0


func _master_shot() -> void:
	_usta_no += 1
	var no := _usta_no      # iş geri alınıp yeniden devredildiyse eski bekleyiş ateşlemez
	hud.set_prompt("")
	if _marker:
		_marker.visible = false
	await get_tree().create_timer(0.05 if GameState.autotest else 0.9, false).timeout
	if usta_bekle.is_valid() and not GameState.autotest:
		await usta_bekle.call()
	if state != "aim" or not master_aims or no != _usta_no:
		return
	var y0 := yaw
	var e0 := elev
	_solve_aim()
	if GameState.autotest:
		_apply_aim()
		await get_tree().create_timer(0.05, false).timeout
	else:
		await _namlu_cevir(y0, e0, 1.1)
	if state == "aim" and master_aims and no == _usta_no:
		_fire()


## Usta namluyu göz önünde çevirir (tek karede hedefe atlıyordu); süre eski bekleyişle aynı
func _namlu_cevir(y0: float, e0: float, sn: float) -> void:
	var y1 := yaw
	var e1 := elev
	var t := 0.0
	while t < sn and state == "aim" and master_aims:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, t / (sn * 0.85))
		yaw = lerpf(y0, y1, k)
		elev = lerpf(e0, e1, k)
		_apply_aim()


# ---------------------------------------------------------------- nişan ve atış

func _start_aim() -> void:
	_aiming = true
	player.frozen = true
	hud.set_prompt("")
	_marker.visible = false
	_yaz_hedef()
	if on_aim.is_valid():
		on_aim.call()
	_sight.visible = true
	if nisan_fov > 0.0:
		_fov_git(nisan_fov, 0.5)
	# Nişan yerine süzülerek geçer (E'ye basınca görüntü bir karede 3,5 m öteye ve başka yöne atlıyordu)
	var goz := player.camera.global_position
	_gec_bas = Vector2(player.rotation.y, player.camera.rotation.x)
	_gec_k = 1.0
	_apply_aim()
	if not player._instant():
		# İlk kare de eski yerden, eski bakışla çizilir (bir karelik nişan görüntüsü çakıp geri dönüyordu)
		player.rotation.y = _gec_bas.x
		player.camera.rotation.x = _gec_bas.y
		player.his.kamera_yetis(goz, 7.0)
		player.camera.position += player.his.kamera_ofs()
		_gec_k = 0.0


var _gec_k := 1.0                 # nişana geçiş (0 → 1)
var _gec_bas := Vector2.ZERO      # geçişten önceki bakış (yön, eğim)


func _dir() -> Vector3:
	var flat := Vector3(_rest_fwd.x, 0, _rest_fwd.z).normalized().rotated(Vector3.UP, deg_to_rad(yaw))
	var e := deg_to_rad(elev)
	return (flat * cos(e) + Vector3.UP * sin(e)).normalized()


func _apply_aim() -> void:
	var d := _dir()
	pivot.global_basis = Basis.looking_at(d, Vector3.UP) * _corr
	if _sight:
		_sight.visible = false     # düz nişan çizgisi yanıltır (gülle düşer): yerine gerçek yay ve düşüş halkası
	_show_prediction()
	if _aiming:
		# Oyuncu topun arkasında; bakışı güllenin düşeceği yerde (namlu çizgisi değil: gülle o çizginin altına düşer)
		var flat := Vector3(d.x, 0, d.z).normalized()
		var eye := muzzle.global_position - flat * aim_back - flat.cross(Vector3.UP) * aim_side   # namlunun sağında: düşüş yeri namlunun ardında kalmaz
		player.global_position = Vector3(eye.x, _floor_y(eye) + 0.05 + nisan_goz, eye.z)
		player.face(predicted if predicted != Vector3.INF else muzzle.global_position + d * 60.0)
		if _gec_k < 1.0:
			_gec_k = minf(1.0, _gec_k + get_process_delta_time() / 0.45)
			var k := smoothstep(0.0, 1.0, _gec_k)
			player.rotation.y = lerp_angle(_gec_bas.x, player.rotation.y, k)
			player.camera.rotation.x = lerpf(_gec_bas.y, player.camera.rotation.x, k)


## Güllenin t anındaki yeri, kapalı biçimde (p0 + v0·t − ½·G·t²). Uçuş da öngörü de bunu izler: kare hızı ne olursa
## olsun gülle nişan halkasına düşer. Eskiden ikisi de hızı adım adım topluyordu (öngörü 1/30 sn'lik, uçuş karenin
## dörtte biri kadar adımla); 20 FPS'te 33o'da gülle halkanın 2,8 m ötesine düştü (WARN_CREW_PREDICT).
func _ball_at(p0: Vector3, v0: Vector3, t: float) -> Vector3:
	return p0 + v0 * t + Vector3(0, -0.5 * G * t * t, 0)


## Güllenin düşeceği yükseklik: suda ve düz ovada ground_y; karada hendeğin üstündeyse dibi
func _zemin_y(p: Vector3) -> float:
	return minf(ground_y, float(zemin.call(p.x, p.z))) if zemin.is_valid() and p.y <= ground_y else ground_y


## Güllenin yolu, uçuştaki gibi (_fly): aynı yay, aynı çarpışma. Dönüş: [yay noktaları, düşüş noktası].
func _predict() -> Array:
	var d := _dir()
	if sekme_yuzey.is_valid():      # seken gülle: yalnız ilk değişe kadar
		sekme_yol = Sekme.yol(muzzle.global_position + d * 0.7, d * sekme_hiz * power, sekme_yuzey, sekme_ayar)
		var dg: Array = sekme_yol["degis"]
		var ilk: float = dg[0]["t"] if not dg.is_empty() else sekme_yol["sure"]
		return [Array(Sekme.noktalar(sekme_yol, 60, 0.0, ilk)), dg[0]["p"] if not dg.is_empty() else sekme_yol["son"]]
	var p0 := muzzle.global_position + d * 0.7
	var v0 := d * speed * power
	var pos := p0
	var pts: Array = [pos]
	var space := get_world_3d().direct_space_state
	var dt := 1.0 / 30.0
	var t := 0.0
	var kendi: Array[RID] = [player.get_rid()]
	var q := PhysicsRayQueryParameters3D.create(pos, pos)      # HIZ: yayın her adımında (en çok 360) yeniden kurulmaz
	q.exclude = kendi
	while t < 12.0:
		var nxt := _ball_at(p0, v0, t + dt)
		q.from = pos
		q.to = nxt
		var h := space.intersect_ray(q)
		var guard := 0
		while not h.is_empty() and h["collider"] is Node and (h["collider"] as Node).has_meta("ball_through") and guard < 4:
			q.exclude = q.exclude + [(h["collider"] as CollisionObject3D).get_rid()]
			h = space.intersect_ray(q)
			guard += 1
		if guard > 0:
			q.exclude = kendi
		if not h.is_empty():
			pts.append(h["position"])
			return [pts, h["position"]]
		var gy := _zemin_y(nxt)
		if nxt.y <= gy:
			var k := (pos.y - gy) / maxf(pos.y - nxt.y, 0.001)
			var g := pos.lerp(nxt, clampf(k, 0.0, 1.0))
			pts.append(g)
			return [pts, g]
		pos = nxt
		pts.append(pos)
		t += dt
	return [pts, pos]


func _show_prediction() -> void:
	if _land == null:
		return
	var on := _aiming and state == "aim"
	_land.visible = on
	_arc.visible = on
	if not on:
		predicted = Vector3.INF
		return
	var key := Vector3(yaw, elev, power)
	if key == _pred_key and predicted != Vector3.INF:
		return
	_pred_key = key
	var r: Array = _predict()
	var pts: Array = r[0]
	predicted = r[1]
	_land.global_transform = Transform3D(Basis.from_scale(Vector3(hit_radius, 1.0, hit_radius)), predicted + Vector3(0, 0.25, 0))
	if sekme_yuzey.is_valid():
		_sekme_halka()
	# Yay: noktalar eşit aralıkla seçilir; namlunun hemen önü boş (göz önünde kalabalık etmesin)
	var n := pts.size()
	for i in ARC_DOTS:
		var k := lerpf(0.12, 1.0, float(i) / (ARC_DOTS - 1))
		var p: Vector3 = pts[mini(int(k * (n - 1)), n - 1)]
		_arc.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.6, 2.2, k)), p))


## Seken güllenin halkası: göze dönük durur (yere yatık halka uzakta çizgiye iner). Yassıysa seker, yuvarlaksa saplanır; rengi yüzeyindir.
func _sekme_halka() -> void:
	var dg: Array = sekme_yol["degis"]
	if dg.is_empty():
		_land.visible = false
		return
	var ilk: Dictionary = dg[0]
	var cam := player.camera
	var bak := predicted - cam.global_position
	var b := Basis.looking_at(bak.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
	var r := bak.length() * (0.030 if nisan_fov <= 0.0 else 0.030 * nisan_fov / 70.0)
	var yassi := Vector2(1.5, 0.42) if ilk["sekti"] else Vector2(0.8, 0.8)
	_land.global_transform = Transform3D(b * Basis.from_scale(Vector3(yassi.x, 1.0, yassi.y) * r), predicted + Vector3(0, r * yassi.y * 0.4, 0))
	var renk: Color = (Sekme.YUZEY.merged(sekme_ayar.get("yuzey_ek", {})).get(ilk["tur"], Sekme.YUZEY["toprak"]) as Dictionary)["renk"]
	var m := _land.material_override as StandardMaterial3D
	m.albedo_color = Color(renk, 0.95)
	m.emission = renk


var _fov0 := 0.0
var _fov_tw: Tween


func _fov_git(v: float, sn: float) -> void:
	if _fov0 <= 0.0:
		_fov0 = player.camera.fov
	if _fov_tw:
		_fov_tw.kill()
	_fov_tw = create_tween()
	_fov_tw.tween_property(player.camera, "fov", v, sn).set_trans(Tween.TRANS_SINE)


static var _iz_ag: Mesh


func _fire() -> void:
	state = "fly"
	_aiming = false
	if _fov0 > 0.0:
		_fov_git(_fov0, 0.7)
	_sight.visible = false
	_show_prediction()
	hud.set_prompt("")
	if drill:
		drill.step = 5
		drill.queue_redraw()
	if before_fire.is_valid():
		await before_fire.call()
		if state != "fly":      # beklerken bölüm topu bıraktı (süre doldu): atış yok
			return
	var fuse := preload("res://scripts/level/flame.gd").tongue(get_parent(), Vector3.ZERO, 0.14, 0.26, 2.2)      # falya alevi (sarı toptu)
	var delik := falya if is_instance_valid(falya) else pivot.get_node_or_null("Falya") as Node3D      # top yatağı parçaları bu düğümü deliğin ağzına koyar
	fuse.global_position = delik.global_position if delik != null else pivot.global_position + Vector3(0, 0.5, 0) - _dir() * 0.8
	Audio.sfx("fuse_burn", -6.0)
	await get_tree().create_timer(0.55, false).timeout
	if is_instance_valid(fuse):
		fuse.queue_free()
	if state != "fly":
		return
	if on_blast.is_valid():
		on_blast.call()
	var d := _dir()
	# Az barut: daha kısık, daha tiz patlama (18B'de iki barut miktarı aynı duyuluyordu)
	Audio.sfx_at("top", muzzle.global_position, lerpf(-3.0, 4.0, clampf(power, 0.0, 1.0)), lerpf(1.12, 1.0, clampf(power, 0.0, 1.0)))
	var pay: Vector2 = muzzle.get_meta("alev_pay", alev_pay)
	Vfx.explosion(get_parent(), muzzle.global_position + d * pay.x + Vector3(0, pay.y, 0), 0.55)
	Vfx.dust(get_parent(), muzzle.global_position + d * 4.0 + Vector3(0, 1.5, 0), 0.5)
	preload("res://scripts/combat/nisanci.gd").duman(muzzle.global_position + d * 4.0 + Vector3(0, 1.2, 0), 3.0, 3.0)
	player.shake(0.9)
	Fx.fov_punch(5.0, 0.35)
	Fx.edge(Color("fff0c8"), 0.35, 0.3)
	Audio.stinger("cannon", -5.0)
	if recoil_node:
		var back := -Vector3(d.x, 0, d.z).normalized() * 0.7
		var tw := create_tween()
		tw.tween_property(recoil_node, "position", _rest_root + recoil_node.get_parent().global_basis.inverse() * back, 0.08)
		tw.tween_callback(Audio.sfx_at.bind("agir_otur", recoil_node, 2.0))      # geri tepen kundak yere oturur
		tw.tween_callback(Audio.sfx_at.bind("gicir", recoil_node, -4.0, 0.85))
		tw.tween_property(recoil_node, "position", _rest_root, 1.4).set_trans(Tween.TRANS_SINE)
	_pred_fire = _predict()[1]
	_ball = _ball_node(get_parent(), maxf(0.2, gulle_r), Color("2a2624"))
	_trail_t = 0.0
	_ball.global_position = muzzle.global_position + d * 0.7
	_vel = d * (sekme_hiz if sekme_yuzey.is_valid() else speed) * power
	_p0 = _ball.global_position
	_sekme_no = 0
	_fly_t = 0.0
	_duzlem = Vector3.INF
	_girdi = false
	if ball_cam:
		_bcam = Camera3D.new()
		_bcam.fov = 58.0
		get_parent().add_child(_bcam)
		# Ağzın parlamasının dışında: yandan ve yukarıdan başlar
		_bcam.global_position = _ball.global_position - d * 3.0 + Vector3(0, 3.0, 0) - d.cross(Vector3.UP).normalized() * 3.0
		_bcam.look_at(_ball.global_position)
		_bcam.current = true
		# Uçuş ağır çekimde (test hızında kısa: botun akışı bozulmasın)
		if not GameState.autotest or GameState.flags.get("trailer", false):
			Fx.slowmo(0.5, 1.8, 0.4)


var _sekme_no := 0


## Seken güllenin uçuşu: önceden hesaplanan yolu izler; değişlerde iz ve ses, sonunda bilgi
func _sekme_uc(delta: float) -> void:
	_fly_t += delta
	var dg: Array = sekme_yol["degis"]
	while _sekme_no < dg.size() and _fly_t >= float(dg[_sekme_no]["t"]):
		var d: Dictionary = dg[_sekme_no]
		_sekme_no += 1
		if sekme_izi.is_valid():
			sekme_izi.call(d, _sekme_no)
		elif String(d["tur"]) == "su":
			_splash(d["p"])
			Audio.sfx_at("sutun", d["p"], 2.5)
		else:
			preload("res://scripts/level/gulle_izi.gd").toprak(get_parent(), d["p"], 0.7, not d["sekti"])
			Audio.sfx_at("gulle_yer", d["p"], 0.5, 0.86)
		if d["sekti"]:
			sekti.emit(_sekme_no, d)
	_ball.global_position = Sekme.yer(sekme_yol, _fly_t)
	if _fly_t < float(sekme_yol["sure"]):
		return
	var p: Vector3 = _ball.global_position
	_ball.queue_free()
	_ball = null
	last_impact = p
	state = "done"
	if not dg.is_empty():
		indi.emit(dg[-1])
	if GameState.autotest or GameState.shots_dir != "":
		print("CREW sekme=%d son=%s elev=%.1f yaw=%.1f guc=%.2f" % [sekme_yol["sekme"], p.snapped(Vector3.ONE * 0.1), elev, yaw, power])
	if _bcam:
		_release_cam(p)
	await get_tree().create_timer(cam_bekle if ball_cam and not GameState.autotest else 0.05, false).timeout
	if state != "done":
		return
	if after_fire.is_valid():
		after_fire.call()
	_stow_hands(false)
	finished.emit(float(sekme_yol["sekme"]))


## Gülle kamerası ve arkasındaki duman izi
func _uc_izle(delta: float, yon: Vector3) -> void:
	if _bcam:
		var f := Vector3(yon.x, 0, yon.z).normalized()
		var want := _ball.global_position - f * 6.5 + Vector3(0, 1.8, 0)
		_bcam.global_position = _bcam.global_position.lerp(want, clampf(delta * 12.0, 0.0, 1.0))
		_bcam.look_at(_ball.global_position + f * 4.0)


func _fly(delta: float) -> void:
	if _ball == null:
		return
	if sekme_yuzey.is_valid():
		var eski := _ball.global_position
		_sekme_uc(delta)
		if _ball:
			_uc_izle(delta, _ball.global_position - eski if not eski.is_equal_approx(_ball.global_position) else _vel)
		return
	# Alt adımlarla ilerle (hızlı gülle hedefin içinden geçmesin)
	var n := 4
	for i in n:
		var dt := delta / n
		var from := _ball.global_position
		_fly_t += dt
		_ball.global_position = _ball_at(_p0, _vel, _fly_t)
		var t: Vector3 = target.call()
		# Duvar, zemin, gemi gövdesi: katı bir şeye çarptıysa orada durur
		var q := PhysicsRayQueryParameters3D.create(from, _ball.global_position)
		q.exclude = [player.get_rid()]
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		# Oyuncuyu alanda tutan görünmez duvarlar gülleyi durdurmaz
		while not h.is_empty() and h["collider"] is Node and (h["collider"] as Node).has_meta("ball_through"):
			q.exclude = q.exclude + [(h["collider"] as CollisionObject3D).get_rid()]
			h = get_world_3d().direct_space_state.intersect_ray(q)
		if not h.is_empty():
			_ball.global_position = h["position"]
			_impact(hull.is_valid() or _girdi or (_duzlem == Vector3.INF and _ball.global_position.distance_to(t) < hit_radius * 1.5))
			return
		if hull.is_valid():
			var borda: Vector3 = hull.call(from, _ball.global_position)
			if borda != Vector3.INF:
				_ball.global_position = borda
				_impact(true)
				return
		# Adım boyunca en yakın nokta: düşük kare hızında bir alt adım 4 m'yi buluyor, gülle hedefin içinden geçip
		# ötesine düşüyordu (8 FPS'te 34O isabetli atış ıska sayılıyordu)
		var near := Geometry3D.get_closest_point_to_segment(t, from, _ball.global_position)
		if yuzeyde and _duzlem == Vector3.INF and near.distance_to(t) < hit_radius:
			_girdi = true
			if (t - _ball.global_position).dot(_vel) < 0.0:      # önünde duvar kalmamış: açıklıktan geçti
				_impact(true)
				return
		elif not hull.is_valid() and _duzlem == Vector3.INF and near.distance_to(t) < hit_radius:
			_ball.global_position = near
			_impact(true)
			return
		var bp := _ball.global_position
		if _duzlem == Vector3.INF and bp.y <= ground_y:
			_duzlem = from.lerp(bp, (from.y - ground_y) / (from.y - bp.y)) if from.y > ground_y and bp.y < ground_y else bp
		var gy := _zemin_y(bp)
		if bp.y <= gy or _fly_t > 12.0:
			# Zemine düştüğü yer: bu adımın zemini kestiği nokta (öngörü de öyle hesaplar; adımın sonu zeminin altındaydı)
			if bp.y < gy and from.y > gy:
				_ball.global_position = from.lerp(bp, (from.y - gy) / (from.y - bp.y))
			elif bp.y < gy and zemin.is_valid():
				_ball.global_position = Vector3(from.x, maxf(from.y, _zemin_y(from)), from.z)      # hendeğin karşı yakasına çarptı
			_impact(_girdi)
			return
	if _bcam and _ball:
		# Güllenin arkasından, biraz yukarıdan: hedef sur kadrajın ortasında büyür
		var vdir := _vel.normalized()
		var want := _ball.global_position - Vector3(vdir.x, 0, vdir.z).normalized() * 6.5 + Vector3(0, 1.8, 0)
		# Suru aşan güllenin peşinden gitmez, oradan bakar (kamera yüzlerce metre ötede, dünyanın bittiği boşlukta duruyordu)
		var hd: Vector3 = target.call() - muzzle.global_position
		var yol := _ball.global_position - muzzle.global_position
		if Vector2(yol.x, yol.z).length() < Vector2(hd.x, hd.z).length() + 30.0:
			_bcam.global_position = _bcam.global_position.lerp(want, clampf(delta * 12.0, 0.0, 1.0))
		_bcam.look_at(_ball.global_position + Vector3(vdir.x, 0, vdir.z) * 4.0)
	# İz: gülle arkasında sönen duman benekleri (uzakta da görünsün)
	_trail_t -= delta
	if _trail_t <= 0.0 and _ball:
		_trail_t = 0.04
		# (beş köşeli açık gri toplardı: yumuşak duman lekesi)
		var puff := MeshInstance3D.new()
		if _iz_ag == null:
			_iz_ag = Vfx.puf(0.42, Color(0.80, 0.78, 0.74, 0.55), false)
		puff.mesh = _iz_ag
		get_parent().add_child(puff)
		puff.global_position = _ball.global_position
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw := puff.create_tween()
		tw.tween_property(puff, "scale", Vector3.ONE * 2.2, 0.9)
		tw.parallel().tween_property(puff, "position:y", puff.position.y + 0.8, 0.9)
		tw.tween_callback(puff.queue_free)


func _impact(hit: bool) -> void:
	var p := _ball.global_position
	_ball.queue_free()
	_ball = null
	last_impact = p
	var sinen: int = preload("res://scripts/combat/nisanci.gd").sindir(get_tree(), p, 12.0, 3.0)
	if GameState.autotest:
		var en := INF
		for o in get_tree().get_nodes_in_group("nisanci"):
			en = minf(en, o._uzak(p))
		print("AKIL gulle sinen=%d en_yakin=%.1f" % [sinen, en])
	var t: Vector3 = real_target.call() if real_target.is_valid() else target.call()
	if ok_dist > 0.0:
		counted = Vector2(p.x - t.x, p.z - t.z).length() < ok_dist
		hit = hit and counted
	var olcu := _duzlem if _duzlem != Vector3.INF and not hit else p
	var miss := Vector2(olcu.x - t.x, olcu.z - t.z).length()
	if GameState.autotest or GameState.shots_dir != "":
		print("CREW impact hit=%s at=%s target=%s t=%.2f speed=%.1f elev=%.1f yaw=%.1f" % [hit, p.snapped(Vector3.ONE * 0.1), t.snapped(Vector3.ONE * 0.1), _fly_t, speed, elev, yaw])
	# Nişandaki düşüş halkası güllenin gerçek düşüşünü göstermeli (hedefe isabet yolu kesmediyse)
	if (GameState.autotest or GameState.shots_dir != "") and _pred_fire != Vector3.INF and not hit and p.distance_to(_pred_fire) > 2.0:
		print("WARN_CREW_PREDICT at=%s predicted=%s" % [p.snapped(Vector3.ONE * 0.1), _pred_fire.snapped(Vector3.ONE * 0.1)])
	var acc := 1.0 if hit else clampf(1.0 - (miss - hit_radius) / tolerance, 0.0, 0.8)
	if ok_dist <= 0.0:
		counted = acc >= ok_acc
	# Kısa mı uzun mu yandan mı: namlu hattına göre
	var m := muzzle.global_position
	var to_t := Vector2(t.x - m.x, t.z - m.z)
	var to_p := Vector2(p.x - m.x, p.z - m.z)
	var along := to_p.dot(to_t.normalized()) - to_t.length()
	var yan := to_t.normalized().cross(to_p)      # + sağ
	miss_dir = ("right" if yan > 0.0 else "left") if absf(yan) > absf(along) else ("short" if along < 0.0 else "long")
	if hit:
		_say(tr("UI_CREW_HIT"))
		if hit_water:
			_splash(Vector3(p.x, ground_y, p.z))
			Audio.sfx_at("sutun", p, 2.5)
		else:
			# İsabet: kıymık ve toz patlaması, küçük alev
			if tas_hedef:
				var geri := muzzle.global_position - p
				geri.y = 0.0
				preload("res://scripts/level/gulle_izi.gd").tas(get_parent(), p, 1.0, geri.normalized() + Vector3(0, 0.6, 0))
			else:
				Vfx.explosion(get_parent(), p, 0.7)
				Vfx.dust(get_parent(), p + Vector3(0, 0.5, 0), 1.0)
			Audio.sfx_at("gulle_duvar" if tas_hedef else "tahta_kir", p, -4.0)
		# İsabet anı ağır çekimde: güllenin vurduğu yer görülsün
		Fx.slowmo(0.35, 0.7, 0.4)
		Audio.stinger("kill", -4.0)
	else:
		if counted:            # bölüm isabet sayıyor (sur yıkılır, usta "İsabet!" der): ekran "Kısa kaldı" demesin
			_say(tr("UI_CREW_HIT"))
		elif miss_dir in ["left", "right"]:
			_say(tr("UI_CREW_WIDE") % int(absf(yan)), MISS_T)
		elif miss_dir == "short":
			_say(tr("UI_CREW_SHORT") % int(-along), MISS_T)
		else:
			_say(tr("UI_CREW_LONG") % int(along), MISS_T)
		if on_ground.is_valid() and on_ground.call(p):
			pass
		elif zemin.is_valid() and p.y <= _zemin_y(p) + 0.5:
			_toprak(Vector3(p.x, minf(float(zemin.call(p.x, p.z)), p.y + 0.6), p.z))
		elif not zemin.is_valid() and p.y <= ground_y + 0.5:      # kara topunda hendeğin duvarına çarpan gülle toz kaldırır
			_splash(Vector3(p.x, ground_y, p.z))
			Audio.sfx_at("sutun", p, 2.5)
		else:
			Vfx.dust(get_parent(), p, 1.2)
			Audio.sfx_at("gulle_yer", p, -10.0, 0.93)
	state = "done"
	if _bcam:
		_release_cam(p)
	await get_tree().create_timer(0.6 if not GameState.autotest else 0.05, false).timeout
	if state != "done":      # bölüm bu arada topu bıraktı
		return
	if after_fire.is_valid():
		after_fire.call()
	_stow_hands(false)
	finished.emit(acc)


## Gülle kamerası düştüğü yere bakarak biraz bekler (gerçek zamanla: ağır çekimden bağımsız), sonra oyuncunun gözüne döner.
func _release_cam(at: Vector3) -> void:
	var c := _bcam
	_bcam = null
	c.look_at(at)
	var tw := c.create_tween()
	var uc := c.global_position + (c.global_position - at).normalized() * cam_geri + Vector3(0, 0.4 * minf(cam_geri, 9.0), 0)
	if cam_geri <= 3.0:
		tw.tween_property(c, "global_position", uc, 1.3)
	else:
		var c0 := c.global_position
		tw.tween_method(func(k: float) -> void:
			c.global_position = c0.lerp(uc, k)
			c.look_at(at), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(cam_bekle if not GameState.autotest or GameState.flags.get("trailer", false) else 0.05, true, false, true).timeout
	if is_instance_valid(player) and player.camera:
		player.camera.current = true
	if is_instance_valid(c):
		c.queue_free()


## Su sütunu: güllenin düştüğü yerde yükselip çöken beyaz su (uzaktan görünür).
func _splash(p: Vector3) -> void:
	preload("res://scripts/level/donanma.gd").su_sutunu(get_parent(), p, 8.0)      # fışkıran su (parlak düz silindirdi)


## Karaya düşen gülle: savrulan toprak, ağır küt sesi, yerde krater (kuru ovadan su fışkırıyordu)
func _toprak(p: Vector3) -> void:
	last_impact = p
	preload("res://scripts/level/gulle_izi.gd").toprak(get_parent(), p, 1.1)      # taş gülle: toprak savrulur, alev yok
	Audio.sfx_at("gulle_yer", p, 0.5, 0.86)
	Audio.sfx("gulle_yer", -12.0, 0.90)


const MISS_T := 2.4               # ölçü yazısı okunacak kadar kalır (liste kapandıktan sonra da: GunDrill)


func _say(text: String, sure := 1.6) -> void:
	feedback = text
	_feedback_t = sure
	if drill:
		drill.queue_redraw()


# ---------------------------------------------------------------- otomatik test

func _auto() -> void:
	if GameState.flags.get("trailer", false):
		await _auto_paced()
		return
	while helped and state in ITEMS + ["ram"]:
		await get_tree().process_frame
		_help_step()
	for item in ITEMS if not helped else []:
		await get_tree().process_frame
		if not adimlar.is_empty() and not adimlar.has(item):
			continue
		if yamak_adim.has(item):
			_help_step()
			continue
		if item == "ball" and hoist_prompt != "":
			for i in 40:
				_hoist(hoist_time / 40.0)
				await get_tree().process_frame
			continue
		if item == "powder" and bool(az_barut.get("bot", false)):
			_az_al()
		else:
			_take(item)
		_load()
	if state == "ram" and yamak_adim.has("ram"):
		_help_step()
	elif state == "ram":
		_take("rammer")
		for i in ram_needed:
			ram_phase = 0.5
			_ram_stroke()
	await get_tree().process_frame
	if sekme_yuzey.is_valid():      # nişanı ve ateşi bölümün denemesi verir (at_dogrudan)
		return
	if master_aims:
		await _master_shot()
		return
	_start_aim()
	_solve_aim()
	_apply_aim()
	await get_tree().process_frame
	_fire()


## Deneme ve yönetmenli an: nişan al, bu açıyla ateşle (oyuncu nişana geçmediyse geçer)
## yerinde: oyuncu nişan yerine geçmez, durduğu yerden (fitili falyaya değdirerek) ateşler
func at_dogrudan(p_yaw: float, p_elev: float, yerinde := false) -> void:
	if state != "aim":
		return
	if yerinde:
		_marker.visible = false
	elif not _aiming:
		_start_aim()
	yaw = clampf(p_yaw, -yaw_limit, yaw_limit)
	elev = clampf(p_elev, pitch_min, pitch_max)
	_apply_aim()
	_fire()


## Fragman: bot adımları görünür hızda yapar (malzemeye yürür, alır, namluya taşır, sürer, tokmaklar, nişanı yavaşça
## alır, ateşler). Oyuncunun yürüyüşü kayarak (bot): yalnız fragman kaydında.
func _auto_paced() -> void:
	# Namlu ağzının yan önü (ağzın tam önünde kadrajı tunç kaplıyordu)
	var g := pivot.get_parent() as Node3D
	var mz := g.to_local(muzzle.global_position)
	var front := g.to_global(Vector3(2.7, 0.0, mz.z + 0.9))     # ağzın yanında (önündeki siperliğe bakmasın)
	while helped and state in ITEMS + ["ram"]:
		await _pause(_help_t)
		_help_step()
	for item in ITEMS + ["rammer"] if not helped else []:
		if item == "ball" and hoist_prompt != "":
			for i in 40:
				_hoist(hoist_time / 40.0)
				await get_tree().process_frame
			continue
		await _walk_to(supplies.get(item, front), 1.2)
		await _snap("%s_yigin" % item)
		_take(item)
		await _pause(0.12)
		await _snap("%s_tasi" % item)
		await _walk_to(front, 0.0, false)
		player.face(muzzle.global_position + Vector3(0, -0.3, 0))
		if item == "rammer":
			for i in ram_needed:
				ram_phase = 0.5
				_ram_stroke()
				if i == 0:
					await _pause(0.1)
					await _snap("rammer_vurus")
				await _pause(0.32)
		else:
			await _snap("%s_namlu" % item)
			_load()
			await _pause(0.4)
	if master_aims:
		await _master_shot()
		return
	await _walk_to(aim_spot, 0.0, false)
	_start_aim()
	var y0 := yaw
	var e0 := elev
	_solve_aim()
	var y1 := yaw
	var e1 := elev
	var t := 0.0
	while t < 0.9:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, t / 0.9)
		yaw = lerpf(y0, y1, k)
		elev = lerpf(e0, e1, k)
		_apply_aim()
	await _pause(0.3)
	await _snap("nisan")
	_fire()
	await _pause(0.7)
	await _snap("ates")


## G28 kanıt karesi (--flag=topsnap:KLASÖR, yalnız fragman botuyla): doldurmanın her adımında oyuncunun gözünden kare.
## Oyunda hiçbir şey yapmaz.
func _snap(name: String) -> void:
	var d := str(GameState.flags.get("topsnap", ""))
	if d == "":
		return
	DirAccess.make_dir_recursive_absolute(d)
	await RenderingServer.frame_post_draw
	var sc := get_tree().current_scene
	get_viewport().get_texture().get_image().save_png(d.path_join("%s_%s_%s.png" % [sc.name if sc else "top",
		"yeni" if EsyaModel.acik() else "eski", name]))


func _pause(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout


## Oyuncuyu hedefin `stop` metre önüne yürütür ve hedefe döndürür (fragman botu). Topun ve kızağın içinden geçmez:
## yol topun yanındaki koridordan (topun yerelinde |x| 3,4) dolaşır; yürürken gittiği yöne, varınca hedefe bakar.
func _walk_to(at: Vector3, stop: float, face := true, look_y := NAN) -> void:
	var from := player.global_position
	var g := pivot.get_parent() as Node3D
	var a := g.to_local(from)
	var b := g.to_local(at)
	var flat := Vector3(at.x - from.x, 0, at.z - from.z)
	var dest := from + flat - flat.normalized() * stop if flat.length() > stop else from
	var d := g.to_local(dest)
	var pts: Array = []
	if absf(a.x) < 3.2 or absf(d.x) < 3.2 or signf(a.x) != signf(d.x):
		var side := signf(d.x if absf(d.x) > 0.3 else (a.x if absf(a.x) > 0.3 else 1.0))
		pts.append(g.to_global(Vector3(side * 3.4, a.y, a.z)))
		pts.append(g.to_global(Vector3(side * 3.4, a.y, d.z)))
	pts.append(dest)
	var ly := from.y + 1.15 if is_nan(look_y) else look_y
	var cur := from
	for p: Vector3 in pts:
		p.y = from.y
		var seg := Vector3(p.x - cur.x, 0, p.z - cur.z)
		if seg.length() < 0.05:
			continue
		if face:
			player.face(Vector3(p.x, ly, p.z) + seg.normalized() * 3.0)
		var tw := create_tween()
		tw.tween_property(player, "global_position", p, clampf(seg.length() / 7.0, 0.12, 1.0))
		await tw.finished
		cur = p
	# Bakış göz hizasına yakın (yerdeki malzemeye dik bakınca kadraj yalnız kaldırım oluyordu)
	if face:
		player.face(Vector3(at.x, ly, at.z))


## Hedefe düşecek yükseklik ve yönü sayısal olarak bul (otomatik test ve ipucu için).
func _solve_aim() -> void:
	var t: Vector3 = target.call()
	var m := muzzle.global_position
	var flat_t := Vector3(t.x - m.x, 0, t.z - m.z)
	var rest_flat := Vector3(_rest_fwd.x, 0, _rest_fwd.z).normalized()
	yaw = clampf(rad_to_deg(rest_flat.signed_angle_to(flat_t.normalized(), Vector3.UP)), -yaw_limit, yaw_limit)
	var best := elev
	var best_err := INF
	var e := pitch_min
	while e <= pitch_max:
		var v := speed * power
		var th := deg_to_rad(e)
		var d := flat_t.length()
		var vx := v * cos(th)
		var tt := d / maxf(vx, 0.1)
		var y := m.y + v * sin(th) * tt - 0.5 * G * tt * tt
		var err := absf(y - t.y)
		if err < best_err:
			best_err = err
			best = e
		e += 0.1
	elev = best


# ---------------------------------------------------------------- modeller

func _item_mesh(item: String) -> Node3D:
	if esya_yap.is_valid():
		var ozel: Node3D = esya_yap.call(item)
		if ozel:
			return ozel
	var n := Node3D.new()
	match item:
		"powder":
			Props.cyl(n, 0.14, 0.32, Vector3.ZERO, Color("d8c8a0"), Vector3(90, 0, 0), 8)
			Props.cyl(n, 0.05, 0.08, Vector3(0, 0, 0.2), Color("8a6a40"), Vector3(90, 0, 0), 6)
		"wad":
			Props.cyl(n, 0.16, 0.12, Vector3.ZERO, Color("c8b060"), Vector3(90, 0, 0), 8)
		"ball":
			Props.ball(n, 0.13, Vector3.ZERO, Color("4a4846"), Vector3.ONE, 10)
	# G28: yeni modeller açıkken barut torbası, saman tapa ve taş gülle Tripo modeli (aynı kutu, köken ortada)
	if EsyaModel.acik():
		EsyaModel.degistir(n, ITEM_MODEL[item][0], ITEM_MODEL[item][1])
	if item == "ball" and gulle_r > 0.0:
		for c in n.get_children():
			if c is Node3D:
				(c as Node3D).transform = Transform3D(Basis.from_scale(Vector3.ONE * gulle_r / 0.13), Vector3.ZERO) * (c as Node3D).transform
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## G28 model eşlemesi: [model, oturtma] (EsyaModel.degistir). Torba ağzı +Z'de (eski torbanın boynu), tapa ekseni Z.
const ITEM_MODEL := {
	"powder": ["esya_barut_torbasi", {"e": [Vector3(1, 0, 0), Vector3(0, 0, -1)], "k": Vector3(0, 0, 1), "y": "merkez"}],
	"wad": ["esya_tapa", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez",
		"kutu": AABB(Vector3(-0.16, -0.16, -0.14), Vector3(0.32, 0.32, 0.28))}],
	"ball": ["esya_gulle", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 0, 0), "y": "merkez"}],
}


func _rammer_mesh() -> Node3D:
	var n := Node3D.new()
	Props.cyl(n, 0.035, 2.6, Vector3(0, 0, 0), Color("7a5a38"), Vector3.ZERO, 6)
	Props.cyl(n, 0.13, 0.22, Vector3(0, 1.3, 0), Color("5a4028"), Vector3.ZERO, 10)
	# G28: harbi modeli (ana ekseni Y, tokmak başı +Y'de; boyu eski harbiyle aynı 2,71 m), sap ve baş iki ağ
	if EsyaModel.acik():
		# Kesit eski harbiyle aynı sınıfta: baş 18 cm, sap ≤ 9 cm (tekdüze ölçekte sap 16 cm kütük oluyordu; istem 4 cm)
		EsyaModel.degistir(n, "esya_harbi", {"ana": "y", "k": Vector3(1, 1, 1), "y": "merkez", "bol": 0.12,
			"kutu": AABB(Vector3(-0.09, -1.3, -0.09), Vector3(0.18, 2.71, 0.18))})
	return n


func _spawn_supply(kind: String, p: Vector3) -> void:
	var b := Node3D.new()
	get_parent().add_child(b)
	b.global_position = Vector3(p.x, _floor_y(p) if is_inside_tree() and player else p.y, p.z)
	match kind:
		"wad":
			Props.cyl(b, 0.35, 0.45, Vector3(0, 0.22, 0), Color("a8844a"), Vector3.ZERO, 10, 0.42)
			for k in 5:
				Props.cyl(b, 0.14, 0.1, Vector3(-0.15 + (k % 3) * 0.15, 0.48, -0.1 + (k / 3) * 0.2), Color("c8b060"), Vector3(90, 0, 0), 8)
		"powder":
			for k in 2:
				Props.cyl(b, 0.3, 0.7, Vector3(-0.35 + k * 0.7, 0.35, 0), Color("3a3028"), Vector3.ZERO, 10)
				Props.cyl(b, 0.31, 0.05, Vector3(-0.35 + k * 0.7, 0.55, 0), Color("6a6460"), Vector3.ZERO, 10)
			for k in 3:
				Props.cyl(b, 0.14, 0.3, Vector3(-0.3 + k * 0.3, 0.1, 0.5), Color("d8c8a0"), Vector3(90, k * 30, 0), 8)
		"ball":
			for k in 6:
				Props.ball(b, 0.2, Vector3(-0.22 + (k % 3) * 0.22, 0.2 + (k / 3) * 0.3, (k / 3) * 0.1), Color("4e4c4a"), Vector3.ONE, 8)
	if EsyaModel.acik():
		_supply_model(b, kind)


## G28: malzeme yığını modelle (yere oturur, eski yığının yerinde ve boyunda). Gülle: taş gülle yığını (G26b'nin
## ordugâhtaki yığını); barut: ağzı bağlı barut torbaları; tapa: hasır sepet ve içinde saman tapalar (tapa sepeti modeli yok).
func _supply_model(b: Node3D, kind: String) -> void:
	match kind:
		"ball":      # altta iki sıra üçer, üstlerindeki çukurlara oturan iki gülle; çevresi kalas (hazır yığında gülleler üst üste dengede duruyordu)
			if not EsyaModel.var_mi("esya_gulle"):
				return
			for c in b.get_children():
				c.queue_free()
			var yer: Array = []
			for k in 6:
				yer.append(Vector3(-0.405 + (k % 3) * 0.405, 0.2, -0.2025 + (k / 3) * 0.405))
			for k in 2:
				yer.append(Vector3(-0.2025 + k * 0.405, 0.486, 0))
			load("res://scripts/world/ist/surlar_ayrinti.gd")._gulleler(b, yer, 0.2)
			var kl: Array = []
			var mut = load("res://scripts/level/mutfak.gd")
			for s: float in [-1.0, 1.0]:
				kl.append([mut.kalas_xf(Vector3(1.42, 0.12, 0.09), Vector3(0, 0.06, s * 0.46)), Color("5e4630")])
				kl.append([mut.kalas_xf(Vector3(1.0, 0.12, 0.09), Vector3(s * 0.67, 0.05, 0), Vector3(0, 90, 0)), Color("6a5034")])
			mut.kalaslar(b, kl)
		"powder":
			if EsyaModel.degistir(b, "esya_barut_torbasi", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0),
					"kutu": AABB(Vector3(-0.62, 0, -0.3), Vector3(0.55, 0.62, 0.55))}) == null:
				return
			# Yanına iki torba daha (yerde, biri yatık)
			for spec: Array in [[Vector3(0.25, 0, -0.05), 0.0, 0.5], [Vector3(0.05, 0, 0.5), 80.0, 0.42]]:
				var t := EsyaModel.kur("esya_barut_torbasi", AABB(Vector3(-0.25, 0, -0.25), Vector3(0.5, 0.5, 0.5)),
					{"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0)})
				b.add_child(t)
				t.position = spec[0]
				t.rotation_degrees = Vector3(0, spec[1], 0)
				t.scale = Vector3.ONE * float(spec[2]) / 0.5
				if float(spec[1]) > 45.0:
					t.rotation_degrees = Vector3(0, spec[1], 90)
					t.position.y = 0.18 * float(spec[2]) / 0.5
		"wad":
			# Sepet eski yığının boyunda (0,58 m; kulpu dahil): uzaktan bakışı kapatmasın
			if EsyaModel.degistir(b, "esya_sepet", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(0, 1, 0),
					"kutu": AABB(Vector3(-0.35, 0, -0.35), Vector3(0.7, 0.58, 0.7))}) == null:
				return
			# Sepetin içinde tapalar (ağızdan biraz taşar)
			for k in 3:
				var t := EsyaModel.kur("esya_tapa", AABB(Vector3(-0.09, -0.09, -0.08), Vector3(0.18, 0.18, 0.16)),
					{"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1), "y": "merkez"})
				b.add_child(t)
				t.position = Vector3(-0.08 + k * 0.08, 0.2 + (k % 2) * 0.05, -0.04 + (k % 2) * 0.08)
				t.rotation_degrees = Vector3(90 if k % 2 == 0 else 0, k * 37, 0)


## Taş gülle (uçan, makaradaki): model açıkken esya_gulle, değilse bugünkü top.
func _ball_node(parent: Node3D, r: float, c: Color) -> Node3D:
	if ucan_yap.is_valid():
		var u: Node3D = ucan_yap.call(r)
		parent.add_child(u)
		return u
	if EsyaModel.acik() and EsyaModel.var_mi("esya_gulle"):
		var n := EsyaModel.kur("esya_gulle", AABB(Vector3(-r, -r, -r), Vector3.ONE * r * 2.0),
			{"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 0, 0), "y": "merkez", "golge": true})
		parent.add_child(n)
		return n
	return Props.ball(parent, r, Vector3.ZERO, c, Vector3.ONE, 8)


# ---------------------------------------------------------------- yardımcı tayfa (yayma P0)
var crew: Array = []          # [{"who": Node3D, "role": String, "ball": Node3D}]
var _crew_ground: Callable
var _crew_state := "-"


## Yardımcı tayfa: NPC topçular oyuncu topu doldururken boş dikilmez. Roller sırayla dağıtılır:
##   "kepçe" (men[0]): namlunun yanında barut kepçesi; barut ve tapa adımında kepçe namluya uzanır, sonra dik tutulur.
##   "gülle" (men[1]): gülle yığınından bir sonraki gülleyi iki elle getirir, namlunun yanında bekler, nişanda yere koyar.
##   "manivela" (men[2]): topun kuyruğunda; nişanda manivelayla kuyruğu çevirir (iki el sırıkta, sırık topa dayalı).
##   men[3..] rollerin tekrarı. Ateşte herkes geri çekilir, sevinir.
## men: sahnede kurulu Person/Soldier'lar. ground: Callable(x, z) -> y (verilmezse topun zemin ışını).
## Örnek: top.add_crew([topcu1, topcu2, topcu3]) — setup()'tan sonra (muzzle, pivot kurulu olmalı).
func add_crew(men: Array, ground := Callable()) -> void:
	_crew_ground = ground if ground.is_valid() else func(x: float, z: float) -> float:
		return _floor_y(Vector3(x, muzzle.global_position.y + 1.0, z))
	var roles := ["kepçe", "gülle", "manivela"]
	for i in men.size():
		var w: Node3D = men[i]
		if w == null or not is_instance_valid(w):
			continue
		crew.append({"who": w, "role": roles[i % 3], "ball": null, "i": i})
	_crew_state = "-"
	_crew_tick()


## Tayfanın topa göre yerleri (dünya): [kepçe, gülle bekleme, manivela, gülle yığını].
func _crew_spots() -> Dictionary:
	var fwd := -muzzle.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var side := fwd.cross(Vector3.UP).normalized()
	var m := muzzle.global_position
	var bp := pivot.global_position if pivot else m - fwd * 1.5
	# Kepçeci namlu ağzının yanında, kepçe boyu (2 m) kadar ötede: kepçenin ucu ağızda, sapı elinde (gövdesine girmez)
	return {"kepçe": m - fwd * 0.3 + side * 1.85, "gülle": m - fwd * 1.0 - side * 1.15, "manivela": bp - fwd * 2.1 + side * 0.25,
		"pile": supplies.get("ball", bp - side * 2.2), "fwd": fwd, "side": side, "m": m, "bp": bp}


func _crew_tick() -> void:
	if state == _crew_state:
		return
	var prev := _crew_state
	_crew_state = state
	var sp := _crew_spots()
	var k := 0
	for c: Dictionary in crew:
		var w: Node3D = c["who"]
		if not is_instance_valid(w) or not w.is_inside_tree():
			continue
		var role: String = c["role"]
		var extra: Vector3 = (sp["side"] as Vector3) * 0.9 * int(int(c["i"]) / 3)      # tekrar eden roller yan yana
		k += 1
		match state:
			"powder", "wad", "ball":
				if role == "kepçe":
					_crew_go(w, (sp["kepçe"] as Vector3) + extra, sp["m"])
					var aim: Vector3 = (sp["m"] as Vector3) + (sp["fwd"] as Vector3) * 0.05 if state != "ball" else Vector3(0.25, 3.0, 0.6)
					_crew_tool(w, "powder_ladle", aim, state != "ball")
				elif role == "gülle":
					if prev in ["-", "idle", "done", "fly"]:
						_crew_fetch_ball(c, sp, extra)
				else:
					_crew_go(w, (sp["manivela"] as Vector3) + extra, sp["bp"])
					_crew_tool(w, "handspike", Vector3(0.0, 2.6, 0.8), false)
			"ram":
				if role == "kepçe":
					_crew_tool(w, "powder_ladle", Vector3(0.25, 3.0, 0.6), false)
			"aim":
				if role == "gülle" and c["ball"] != null:
					_crew_put_ball(c)
				elif role == "manivela":
					var tip: Vector3 = (sp["bp"] as Vector3) - (sp["fwd"] as Vector3) * 1.0 + Vector3(0, 0.25, 0)
					_crew_tool(w, "handspike", tip, true)
			"fly", "done":
				if role == "kepçe":
					_crew_tool(w, "powder_ladle", Vector3(0.25, 3.0, 0.6), false)
				if state == "fly":
					var em := "surprise" if k % 2 == 0 else "cheer"
					w.get_tree().create_timer(0.6 + 0.15 * k, false).timeout.connect(func():
						if is_instance_valid(w) and w.has_method("emote"):
							w.call("emote", em))


## Yürüyerek yerine gider, bakacağı yere döner.
func _crew_go(w: Node3D, to: Vector3, look: Vector3) -> void:
	if Vector2(w.global_position.x - to.x, w.global_position.z - to.z).length() > 0.3:
		Stage.walk_on_ground(w, to, _crew_ground, 1.6, look)
	else:
		Stage.face(w, look)


## Aleti ver (yoksa) ve iş noktasını ayarla: world true ise aim dünya noktası, değilse kişinin yerelinde (dik tutuş).
func _crew_tool(w: Node3D, kind: String, aim: Vector3, world: bool) -> void:
	var t: Node3D = null
	for c in w.find_children("Tool_" + kind, "Node3D", true, false):
		t = c
	if t == null and w.has_method("give_tool"):
		t = w.call("give_tool", kind, {"activity": "", "aim": aim, "aim_world": world})
	if t == null:
		return
	t.set_meta("tool_aim", aim)
	if world:
		t.set_meta("tool_aim_world", true)
	elif t.has_meta("tool_aim_world"):
		t.remove_meta("tool_aim_world")


## Gülle yığınına yürür, bir gülleyi iki elle göğsünün önüne alır (Stage.grip_hold), topun yanına gelip bekler.
func _crew_fetch_ball(c: Dictionary, sp: Dictionary, extra: Vector3) -> void:
	var w: Node3D = c["who"]
	var pile: Vector3 = sp["pile"]
	await Stage.walk_on_ground(w, pile + (sp["side"] as Vector3) * 0.7, _crew_ground, 1.5, pile)
	if not is_instance_valid(w) or not w.is_inside_tree():
		return
	var b := Node3D.new()
	b.name = "CrewBall"
	w.add_child(b)
	b.position = Vector3(0, 1.0, 0.36)
	Props.ball(b, 0.13, Vector3.ZERO, Color("3a3a3e"), Vector3.ONE, 10)
	if EsyaModel.acik():
		EsyaModel.degistir(b, "esya_gulle", {"e": [Vector3(1, 0, 0), Vector3(0, 1, 0)], "k": Vector3(1, 0, 0), "y": "merkez"})
	c["ball"] = b
	Stage.grip_hold(w, b, [Vector3(-0.13, 0.0, 0.0), Vector3(0.13, 0.0, 0.0)], -1.0, 0.05, {"top": true})
	if state in ["powder", "wad", "ball", "ram"]:
		await Stage.walk_on_ground(w, (sp["gülle"] as Vector3) + extra, _crew_ground, 1.2, sp["m"])


## Getirdiği gülleyi topun yanına, yere bırakır (sonraki atış için).
func _crew_put_ball(c: Dictionary) -> void:
	var w: Node3D = c["who"]
	var b: Node3D = c["ball"]
	c["ball"] = null
	if not is_instance_valid(b):
		return
	Stage.grip_release(w)
	var gp := b.global_position
	b.reparent(get_parent())
	b.global_position = Vector3(gp.x, float(_crew_ground.call(gp.x, gp.z)) + 0.13, gp.z)

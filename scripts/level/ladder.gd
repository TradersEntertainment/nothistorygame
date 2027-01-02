class_name Ladder
extends Node3D
## Tırmanılabilir merdiven: iki dikme, basamaklar, ince katı gövde (içinden geçilmez) ve önünde tırmanma alanı.
## Oyuncu alana girip ileri (W) basınca merdivene tutunur: W yukarı, S aşağı, Space bırakır; tepede öne çıkar.
## Yerel +Y merdiven boyunca yukarı, yerel +Z merdivenin önü (oyuncunun durduğu taraf). tilt: arkaya yaslanma (derece).

const WIDTH := 0.8
const RUNG := 0.36

## Dikmenin yarıçapı (elle kavranan yer): 10 cm'lik beş köşeli silindiri hiçbir el saramıyordu (30o'da yarım kalan el)
const DIKME_R := 0.041
const BASAMAK_R := 0.027
static var _aglar := {}      # "boy|renk" -> Mesh: aynı boydaki merdivenler tek ağı paylaşır

var height := 6.0
var tilt := 15.0
var color := Color("6a4a2c")
var aralik := RUNG          # basamak aralığı (30o: basamakları sayan replik tutsun); çarpışma ve tırmanma hızı değişmez
## Tepede E ile yeniden tutunup inilir (Player.merdiven_inis); "yukarı çıktı mı" bekleyen sahneler açmaz. Dövüş oyuncunun
## bulunduğu kattaysa kapanır: 26'da surda ilk azap gelirken basılan E merdivene bindiriyor, oyuncu kılıç elinde aşağı iniyordu
var inilir := false:
	get:
		return inilir and not _dovus_burada()
var hiz := 1.0              # tırmanma hızının çarpanı (sallanan ip merdiven, ıslak demir basamak ağır çıkılır)
var agacsiz := false        # ahşabı ve gövdesi kurulmaz: sahnenin kendi ip merdiveni ya da demir basamakları tırmanılır (add_child'dan önce verilir)
var zone: Area3D


func _init(p_height := 6.0, p_tilt := 15.0, p_color := Color("6a4a2c"), p_aralik := RUNG) -> void:
	height = p_height
	tilt = p_tilt
	color = p_color
	aralik = p_aralik


## Merdivenin ahşabı (+Y boyunca, tabanı y = 0): dibi kalın iki sırık, içinden geçip iki yandan taşan yuvarlak basamaklar.
## Kızak yolunun ahşap dili (Slipway.kutuk_xf). GDERI_MERDIVEN0=1: eski silindir ve kutular
static func agac(parent: Node3D, h: float, renk: Color, en := WIDTH, aralik := RUNG, dikme_r := DIKME_R) -> void:
	var n := int(h / aralik)
	if OS.has_environment("GDERI_MERDIVEN0") or not GModel.acik():
		for sx: float in [-en * 0.5, en * 0.5]:
			Props.cyl(parent, 0.05, h, Vector3(sx, h * 0.5, 0), renk, Vector3.ZERO, 5)
		for k in n:
			Props.box(parent, Vector3(en, 0.05, 0.05), Vector3(0, 0.3 + k * aralik, 0), renk.darkened(0.1))
		return
	var key := "%.2f|%.2f|%.2f|%.3f|%s" % [h, en, aralik, dikme_r, renk.to_html()]
	if _aglar.has(key):
		Slipway._kutuk_acc(parent).mesh = _aglar[key]
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	Slipway.kutuk_ertele = true
	for sx: float in [-en * 0.5, en * 0.5]:
		Slipway.kutuk_xf(parent, dikme_r + 0.002, h, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(sx, h * 0.5, 0)), renk)
	for k in n:
		# Basamak sırıktan geçer, uçları 3–5 cm taşar; her biri biraz başka boyda ve tonda
		var b := Basis(Vector3.RIGHT, rng.randf() * TAU) * Basis(Vector3.BACK, PI * 0.5 + rng.randf_range(-0.012, 0.012))
		Slipway.kutuk_xf(parent, BASAMAK_R * rng.randf_range(0.95, 1.08), en + dikme_r * 2.0 + rng.randf_range(0.06, 0.1),
			Transform3D(b, Vector3(0, 0.3 + k * aralik, 0)), renk.darkened(rng.randf_range(0.0, 0.14)))
	Slipway.kutuk_ertele = false
	var acc := Slipway._kutuk_acc(parent)
	Slipway._kutuk_yenile(acc)
	_aglar[key] = acc.mesh


## Omuzda taşınan merdiven: aynı ağaç, boyu yerel Z'de ve ortası kökte
static func yatik(parent: Node3D, h: float, renk: Color, en := WIDTH, aralik := RUNG) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	n.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -h * 0.5))
	agac(n, h, renk, en, aralik)


func _ready() -> void:
	add_to_group("ladder")
	var frame := Node3D.new()
	frame.rotation_degrees = Vector3(-tilt, 0, 0)
	add_child(frame)
	if not agacsiz:
		agac(frame, height, color, WIDTH, aralik)
		# İnce katı gövde: merdivenin içine yürünmez
		var body := Props.solid(frame, Vector3(WIDTH + 0.1, height, 0.12), Vector3(0, height * 0.5, -0.06), Color.WHITE)
		body.get_child(0).visible = false
		body.set_meta("no_climb", true)
	# Tırmanma alanı (önünde)
	zone = Area3D.new()
	zone.collision_layer = 0
	zone.collision_mask = 0xFFFFFFFF
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(WIDTH + 0.5, height + 0.6, 1.0)
	cs.shape = bs
	cs.position = Vector3(0, height * 0.5, 0.45)
	zone.add_child(cs)
	frame.add_child(zone)
	# Baştan gizli kurulan merdivene görünürlük bildirimi gelmez: gövdesi görünmez engel olarak açık kalıyordu
	if not is_visible_in_tree():
		_notification(NOTIFICATION_VISIBILITY_CHANGED)
	process_priority = 50      # istem bölümünkinden sonra yazılır


## İnilir merdivenin başında duran oyuncuya "E: merdivenden in" yazar (her bölüm kendisi yazıyordu, yazmayanda inildiği anlaşılmıyordu).
## Bölümün kendi istemi, bakılan eşya ve söz önde gelir. Yer ve koşul Player.merdiven_inis ile aynı
var _istem := ""

## Süren dövüşte yaşayan bir düşman oyuncunun katında mı, ya da oraya tırmanıyor mu (düşman başka kattaysa inmek serbest)
func _dovus_burada() -> bool:
	if not is_inside_tree():
		return false
	var d := get_tree().get_first_node_in_group("active_duel")
	if d == null:
		return false
	var p := d.get("player") as Node3D
	if p == null or not is_instance_valid(p) or p.get("ladder") != null:
		return false
	for e in d.get("enemies"):
		if not is_instance_valid(e) or float(e.hp) <= 0.0:
			continue
		var f: Vector3 = (e as Node3D).global_position - p.global_position
		if Vector2(f.x, f.z).length() < 14.0 and (absf(f.y) < 2.5 or not (e.get("_climb") as Dictionary).is_empty()):
			return true
	return false


## Dövüşürken rakibe yürüyen oyuncu yolunun üstündeki merdivene tutunmaz (30o: sur yolunda savunana koşan, kule merdivenine yapışıp
## kılıç elinde yukarı çıkıyordu): önünde, kendi katında, UZAK'tan yakın ayakta bir rakip var mı
const RAKIP_UZAK := 5.5

static func rakip_onunde(p: Node3D) -> bool:
	var d := p.get_tree().get_first_node_in_group("active_duel") if p.is_inside_tree() else null
	if d == null:
		return false
	for e in d.get("enemies"):
		if not is_instance_valid(e) or float(e.hp) <= 0.0 or not (e as Node3D).is_visible_in_tree() or not (e.get("_climb") as Dictionary).is_empty():
			continue
		var f: Vector3 = (e as Node3D).global_position - p.global_position
		if absf(f.y) < 2.0 and Vector2(f.x, f.z).length() < RAKIP_UZAK and f.normalized().dot(-p.global_transform.basis.z) > 0.35:
			return true
	return false


## Ekrandaki istem bir merdivenin "in" istemi mi. Tespit makinesi bunu beklemez: hedefine bakan oyuncunun E'si deklanşördür (30o:
## İmparator'un durduğu yer merdivenin başıydı, vizör hiç açılmıyor, E oyuncuyu surdan aşağı indiriyordu)
static func istemi_mi(yazi: String, agac: SceneTree) -> bool:
	return yazi != "" and agac.get_nodes_in_group("ladder").any(func(l: Node) -> bool: return l is Ladder and (l as Ladder)._istem == yazi)


func _process(_delta: float) -> void:
	if not inilir and _istem == "":
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	var ac := false
	if inilir and p != null and p.ladder == null and p.focus_id == "" and not p.merdiven_yok and not p.is_down and not p.frozen and not p.pinned and not p.floating \
			and is_visible_in_tree() and is_in_group("ladder"):
		var ust := top_exit()
		var g := p.global_position
		ac = absf(g.y - ust.y) <= 1.0 and Vector2(g.x - ust.x, g.z - ust.z).length() <= 1.2 and p.is_on_floor()
	if not ac and _istem == "":
		return
	var h := get_tree().get_first_node_in_group("hud") as Hud
	if h == null:
		return
	if ac and h.prompt_text() == "" and not h.line_open and not h.is_faded() and not h.e_sozde():
		h.set_prompt(tr("UI_PROMPT26_DOWN"))
		_istem = h.prompt_text()
	elif _istem != "" and (not ac or h.prompt_text() != _istem):
		if h.prompt_text() == _istem:
			h.set_prompt("")
		_istem = ""


## Dünya uzayında: merdivenin yüzeyinde, y yüksekliğindeki nokta (oyuncunun gövdesi bu noktanın önünde durur).
func point_at(t: float) -> Vector3:
	var up := global_transform.basis * Basis.from_euler(Vector3(deg_to_rad(-tilt), 0, 0)) * Vector3.UP
	return global_position + up * clampf(t, 0.0, height)


func up_dir() -> Vector3:
	return (global_transform.basis * Basis.from_euler(Vector3(deg_to_rad(-tilt), 0, 0)) * Vector3.UP).normalized()


func front_dir() -> Vector3:
	return (global_transform.basis * Basis.from_euler(Vector3(deg_to_rad(-tilt), 0, 0)) * Vector3.BACK).normalized()


func top_exit() -> Vector3:
	# Tepede: merdivenin ucundan biraz arkaya (yaslandığı yüzeyin üstüne)
	return point_at(height) - front_dir() * 0.7 + Vector3(0, 0.1, 0)


## Tepeden E ile tutunan W'yi basılı tutunca aşağı iner (yukarı çıkıp tepeye geri bırakılıyor, "Merdivenden in" hiç
## bitmiyordu); başını iyice yukarı kaldıran W ile yeniden çıkar. Dibe W ile varan oyuncu sırtını merdivene döner: basılı W
## yeniden tutundurmaz. S ile iniş ve alttan çıkış eskisi gibi.
const YUKARI_BAKIS := 0.6
var _tutunan := false
var _inis := false


func _physics_process(delta: float) -> void:
	if not inilir:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.ladder != self:
		_tutunan = false
		return
	if not _tutunan:
		_tutunan = true
		_inis = p._ladder_t > height - 0.9
	var w := Input.get_axis("move_back", "move_forward")
	if not _inis or w <= 0.3 or p.is_down or p.frozen or p.camera.rotation.x > YUKARI_BAKIS:
		return
	# Oyuncunun kendi adımı yukarı işler: iki katı geri alınır
	p._ladder_t -= 2.0 * w * 2.2 * hiz * (1.5 if Input.is_action_pressed("sprint") else 1.0) * delta
	if p._ladder_t > 0.0:
		return
	p._ladder_t = 0.0
	p.ladder = null
	p._ladder_cool = 0.8
	var a0 := p.rotation.y
	var on := front_dir()
	var a1 := atan2(-on.x, -on.z)
	create_tween().tween_method(func(k: float) -> void: p.rotation.y = lerp_angle(a0, a1, k), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)


## Gizlenen merdivenin ince gövdesi ve tırmanma alanı da kapanır: 26'da fetihten sonra gizlenen merdivenler surun
## dibinde görünmez duvar olarak kalıyordu
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		var off := not is_visible_in_tree()
		for cs in find_children("*", "CollisionShape3D", true, false):
			(cs as CollisionShape3D).set_deferred("disabled", off)


## Oyuncu bu merdivenin alanında mı
func has_body(b: Node3D) -> bool:
	return zone != null and zone.overlaps_body(b)


# ---------------------------------------------------------------- merdiveni iten eller (oyuncu, surun üstünden)

const UZAN_AZ := 0.42      # iten ellerin gözden uzaklığı, itmenin başında (m)
const UZAN_COK := 0.57     # ...ve sonunda: daha uzakta kolun kesik dirsek ucu kadraja giriyor

## Göz ile dikmenin tutulacak yeri arasında taş var mı (bir kez örtülü çıkan taraf itme bitene dek öyle kalır, el gidip gelmez)
static func _dikme_ortulu(p: Player, l: Ladder, yer: Vector3, sx: float) -> bool:
	var once: Dictionary = p.get_meta("merdiven_ortulu", {})
	if once.get(sx, false):
		return true
	var haric: Array[RID] = [p.get_rid()]
	for b in l.find_children("*", "CollisionObject3D", true, false):
		haric.append((b as CollisionObject3D).get_rid())
	var goz := p.camera.global_position
	var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(goz, yer, 1, haric))
	if h.is_empty() or h["collider"] is CharacterBody3D:
		return false
	once[sx] = true
	p.set_meta("merdiven_ortulu", once)
	return true


## Oyuncu surdan merdiveni iterken: kılıç ile kalkan iner, iki avuç merdivenin iki dikmesine dayanır, oran (0..1) arttıkça kollar
## uzanır; merdiven devrilirken de dikmeleri izler. Her karede çağrılır. acik = false: eller bırakır, kılıç ile kalkan geri gelir
## (tutmuyorsa bir şey yapmaz). İtme çubuğu dolarken ekranda yalnız duvar ve kalkan vardı (26, 30o, 42b).
## Örnek: Ladder.it_elleri(player, merdiven, basili / 0.8)      # ... bitince: Ladder.it_elleri(player, null, 0.0, false)
static func it_elleri(p: Player, l: Ladder, oran: float, acik := true) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree() or p.camera == null:
		return
	if not acik or not is_instance_valid(l):
		if p.has_meta("merdiven_it"):
			for n in p.get_meta("merdiven_it"):
				if is_instance_valid(n):
					(n as Node3D).visible = true
			p.remove_meta("merdiven_it")
			p.set_meta("merdiven_ortulu", {})
			p.release_both()
			p.stow_hands(false)
		return
	if not p.has_meta("merdiven_it"):
		var inen: Array = []
		var d := p.get_tree().get_first_node_in_group("active_duel")
		if d != null:
			for ad: String in ["sword_pivot", "shield_pivot"]:
				var n: Variant = d.get(ad)
				if is_instance_valid(n) and (n as Node3D).visible:
					(n as Node3D).visible = false
					inen.append(n)
		p.set_meta("merdiven_it", inen)
		p.stow_hands(true)
	for n in p.get_meta("merdiven_it"):      # kalkan yeni indirildiyse kendi betiği bir kez daha gösterir
		if is_instance_valid(n):
			(n as Node3D).visible = false
	# Dikmenin göğüs hizasındaki yeri; el, gözden o noktaya giden çizginin üstünde, kolun yetiştiği uzaklıkta
	var ust := l.point_at(l.height)
	var goz := p.camera.global_position
	var dik := maxf(l.up_dir().y, 0.2)
	var t := clampf(l.height - (ust.y - (goz.y - 0.3)) / dik, l.height - 1.6, l.height - 0.1)
	var orta := l.point_at(t)
	var yan := l.global_basis.x.normalized() * WIDTH * 0.5
	if yan.dot(p.camera.global_basis.x) < 0.0:
		yan = -yan
	var uzak := lerpf(UZAN_AZ, UZAN_COK, clampf(oran, 0.0, 1.0))
	var el: Array = []
	for sx: float in [-1.0, 1.0]:
		var yer := orta + yan * sx
		if _dikme_ortulu(p, l, yer, sx):      # dikmenin önünde mazgal dişi var: o el basamağı kavrar (kol taşın içinde kayboluyordu)
			var kac := int(l.height / l.aralik) - 1      # en üst basamağın sırası (dikmelerin ucu boş)
			yer = l.point_at(0.3 + clampf(roundf((t - 0.3) / l.aralik), 0.0, kac) * l.aralik) + yan * sx * 0.4
		var q := p.camera.to_local(yer)
		el.append(q * (minf(uzak, absf(q.z)) / maxf(absf(q.z), 0.05)) if q.z < -0.05 else Vector3(0.24 * sx, -0.2, -uzak))
	p.hold_both(el[0], el[1])

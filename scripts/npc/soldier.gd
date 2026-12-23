class_name Soldier
extends Node3D
## 1453 ordugâhından bir asker/işçi: renkli kaftan, beyaz börk, kocaman bıyık.
## pose: "stand", "pull" (halat çeker, geriye yaslanır), "point" (kameraya/oyuncuya döner, bağırır, işaret eder),
## "push" (ırgat kolunu iterek yürür), "grease" (kovadan kızağa iç yağı atar), "haul" (halatı iki eliyle tutar: rope).

var coat := Color("b3262d")
var pose := "stand"
var hat := "bork"          # "bork" (uzun beyaz başlık), "turban", "azap" (kızıl börk), "helmet" (sipahi), "helm" (Bizans), "fez"
var _body: Node3D
var _arm_r: Node3D
var _arm_l: Node3D
var _head: Node3D
var _eyes: Node3D
var _t := 0.0
var _last_pos := Vector3.ZERO
var talking := false
var look_target: Node3D
## İş odağı (Stage.grip_hold): >0 iken look_target gövdeyi çevirmez; work_at işin dünya noktasıdır (yoksa Vector3.INF).
var work_focus := 0
var work_at := Vector3.INF
var _mouth: MeshInstance3D
static var _count := 0
var rig: Rig
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _elbow_r: Node3D
var _elbow_l: Node3D
var _thrown := false
var _hat_node: Node3D       # çıkarılabilen başlık (fes): pişirilen kafaya karışmaz
var _rest := {}             # Unclip.rest_settle: durunca görünen zemine oturur
## "haul": halatın iki ucu, ebeveyne (kızağa) göre [yük tarafı, serbest uç]. Eller bu çizginin üstündedir (Rig.reach).
var rope: Array = []
## "haul": bir "hey-yap" çekişinin gücü (1 → 0 söner): geriye yaslanır, dizler bükülür, ayaklar adım atar
var heave := 0.0


## Hüseyin'in başlığı: Tolga'nın Haliç'te bulduğu yedek fesi aldıysa (4a) fes, yoksa börk. İkizler artık ayırt edilir.
static func huseyin_hat() -> String:
	return "fez" if GameState.given_to("spare_fez") == "huseyin" else "bork"


const Kumas := preload("res://scripts/npc/kumas.gd")

func _init(p_coat := Color("b3262d"), p_pose := "stand", p_hat := "bork") -> void:
	coat = p_coat
	pose = p_pose
	hat = p_hat


func _ready() -> void:
	Props.share_meshes = true          # aynı ölçülü parçalar kişiler arasında paylaşılır (kurulum hızı)
	add_to_group("soldiers")
	Unclip.settle(self)
	_t = randf() * 10.0
	_body = Node3D.new()
	add_child(_body)
	var skin := Color("d9a07a")
	# Çizmeler, şalvar, kaftan (CharKit: yuvarlak parçalar)
	var legs: Array[Node3D] = []
	var knees: Array[Node3D] = []
	for sx in [-0.11, 0.11]:
		var leg := Node3D.new()
		leg.position = Vector3(sx, 0.68, 0)
		_body.add_child(leg)
		knees.append(CharKit.leg(leg, Color("e8e0cc"), Color("5a3a24"), 0.68, 0.1))
		legs.append(leg)
	CharKit.torso(_body, coat, skin, 0.28, 0.6)
	# Kaftan eteği ve kuşak
	Kumas.silindir(_body, 0.31, 0.4, Vector3(0, 0.66, 0), coat.darkened(0.06), 14, 0.27)      # sallanır (scripts/npc/kumas.gd)
	Props.cyl(_body, 0.3, 0.08, Vector3(0, 0.85, 0), Color("e0b52a"), Vector3.ZERO, 14)
	# Kollar
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.33, 1.26, 0)
	_body.add_child(_arm_l)
	var elbow_l := CharKit.arm(_arm_l, coat, skin, 0.5, 0.072)
	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.33, 1.26, 0)
	_body.add_child(_arm_r)
	var elbow_r := CharKit.arm(_arm_r, coat, skin, 0.5, 0.072)
	# Kafa, kocaman bıyık, başlık
	var head := Node3D.new()
	head.position = Vector3(0, 1.58, 0)
	_body.add_child(head)
	_head = head
	_eyes = Node3D.new()
	head.add_child(_eyes)
	var brows := Node3D.new()
	head.add_child(brows)
	# Her asker farklı yüz ve bıyık (sıra sayacıyla tutarlı)
	_count += 1
	var spec := CharKit.random_face(hash(coat.to_html()) + _count * 7919)
	_mouth = CharKit.face(head, _eyes, brows, skin, Color("2b1d14"), 0.21, 1.15, spec)
	var ms := str(spec.get("mustache", "curl"))
	CharKit.mustache(head, Color("2b1d14"), 0.21, 1.45 if ms == "curl" else 1.2, ms)
	CharKit.hair_under_hat(head, Color("2b1d14"), 0.21, spec.get("head", Vector3(1.0, 1.06, 0.98)))
	if hat == "bork":
		Props.cyl(head, 0.205, 0.08, Vector3(0, 0.16, 0), Color("c9a24a"), Vector3.ZERO, 16)
		Props.cyl(head, 0.18, 0.45, Vector3(0, 0.38, -0.04), Color("f3efe4"), Vector3(-12, 0, 0), 16, 0.14)
		Kumas.pano(head, Vector3(0.14, 0.4, 0.04), Vector3(0, 0.12, -0.24), Color("f3efe4"), Vector3(20, 0, 0), Kumas.UC)
	elif hat == "fez":
		# Tolga'nın Haliç'te bulduğu yedek fes (Hüseyin, 4a'dan sonra): kırmızı keçe, yana düşen siyah püskül.
		# Ayrı düğümde: 7'de nöbette fesi başından çıkarıp arkasına saklar (take_off_hat)
		_hat_node = Node3D.new()
		head.add_child(_hat_node)
		Props.cyl(_hat_node, 0.165, 0.22, Vector3(0, 0.27, 0), Color("b3262d"), Vector3.ZERO, 10, 0.13)
		Props.cyl(_hat_node, 0.009, 0.18, Vector3(0.09, 0.3, -0.06), Color("141414"), Vector3(0, 0, 30), 4)
	elif hat == "helmet":
		# Sipahi miğferi (çiçak): sivri külah, tepede tepelik, alın bandı, burun siperi, arkada zincir örgü
		var steel := Color("9aa0a8")
		Props.cyl(head, 0.225, 0.34, Vector3(0, 0.27, -0.01), steel, Vector3.ZERO, 12, 0.03)
		Props.cyl(head, 0.232, 0.06, Vector3(0, 0.12, -0.01), Color("c8a040"), Vector3.ZERO, 12)
		Props.cyl(head, 0.015, 0.14, Vector3(0, 0.5, -0.01), steel.darkened(0.2), Vector3.ZERO, 5)
		Props.box(head, Vector3(0.03, 0.16, 0.05), Vector3(0, 0.03, 0.25), steel.darkened(0.1))      # burnun önünde
		Props.cyl(head, 0.25, 0.24, Vector3(0, -0.03, -0.1), Color("6e737a"), Vector3(-8, 0, 0), 12, 0.21)
	elif hat == "azap":
		# Azap börkü (Person ile aynı): kırmızı keçe, sırmasız, enseye düşen yatırtma. Soldier eskiden tanımıyordu: bütün
		# Soldier azaplar (30o'daki yaralı, 32o'nun azapları, 37o'nun bölüğü) beyaz sarıklıydı, kartın kopyası kırmızı börklü
		Props.cyl(head, 0.2, 0.07, Vector3(0, 0.15, 0), Color("7a1e1a"), Vector3.ZERO, 14)
		Props.cyl(head, 0.17, 0.34, Vector3(0, 0.33, -0.03), Color("a8281f"), Vector3(-10, 0, 0), 14, 0.13)
		Kumas.pano(head, Vector3(0.13, 0.3, 0.035), Vector3(0, 0.12, -0.23), Color("a8281f"), Vector3(18, 0, 0), Kumas.UC)
	elif hat == "helm":
		# Bizans savunucusunun miğferi (Person "helm" ile aynı kettle hat): kubbe, aşağı eğik kenar, zincir boyunluk. Surdaki
		# tüfekçiler (Gunner) bunu ister; Soldier eskiden tanımıyordu, Bizanslı tüfekçi beyaz Osmanlı sarığıyla duruyordu
		var steel := Color("7e848c")
		var dark := Color("555a62")
		Props.ball(head, 0.245, Vector3(0, 0.16, -0.01), steel, Vector3(1.0, 0.8, 1.0), 12)
		Props.cyl(head, 0.34, 0.025, Vector3(0, 0.12, -0.01), steel, Vector3.ZERO, 16, 0.285)       # eskiden 0.37
		Props.cyl(head, 0.345, 0.012, Vector3(0, 0.107, -0.01), dark, Vector3.ZERO, 16)
		Props.box(head, Vector3(0.025, 0.03, 0.45), Vector3(0, 0.33, -0.01), dark)
		Props.ball(head, 0.205, Vector3(0, -0.06, -0.09), Color("5e646c"), Vector3(1.0, 0.75, 0.8), 10)
	else:
		Props.ball(head, 0.24, Vector3(0, 0.16, 0), Color("f3efe4"), Vector3(1.1, 0.7, 1.1), 8)
	_legs = legs
	_knees = knees
	_elbow_r = elbow_r
	_elbow_l = elbow_l
	if pose == "grease":
		# Yağ kovası: sağ elde, kulplu
		var bucket := Node3D.new()
		elbow_r.add_child(bucket)
		bucket.position = Vector3(0, -0.36, 0.02)
		Props.cyl(bucket, 0.13, 0.22, Vector3(0, -0.1, 0), Color("6b4a2e"), Vector3.ZERO, 10, 0.15)
		Props.cyl(bucket, 0.135, 0.03, Vector3(0, -0.02, 0), Color("4a4d52"), Vector3.ZERO, 10)
		Props.cyl(bucket, 0.125, 0.02, Vector3(0, 0.0, 0), Color("f0dc9a"), Vector3.ZERO, 10)
		if EsyaModel.k38_el(bucket, "yag_kovasi") != null:
			bucket.position = Vector3(0, -0.285, 0.02)      # kulp avuçta (ilkelde kova elin altında asılı, kulpsuzdu)
			bucket.set_meta("esya_tur", "bucket")
	CharKit.bake(self, [_body, legs[0], legs[1], knees[0], knees[1], _arm_l, _arm_r, elbow_l, elbow_r, _head, _eyes, brows], [_mouth, _hat_node], [_eyes, brows])
	Props.interactable(self, "soldier", Vector3(0.7, 1.9, 0.7), Vector3(0, 0.95, 0)).collision_layer = 0
	rig = Rig.new(self, {"body": _body, "head": _head, "arm_l": _arm_l, "arm_r": _arm_r, "leg_l": legs[0],
		"leg_r": legs[1], "eyes": _eyes, "brows": brows, "arm_rest_z": 0.17,
		"knee_l": knees[0], "knee_r": knees[1], "elbow_l": elbow_l, "elbow_r": elbow_r})
	preload("res://scripts/npc/g_deri.gd").giydir(self, rig)      # G25: kadro modeli
	Props.share_meshes = false


## "haul": iki el halatın üstünde. Halata uzak omuzdaki el öne (yüke doğru) uzanır, yakındaki el kalçanın yanında kalır;
## dirsekler aşağı-dışa bükülür. Eskiden kollar sabit bir açıdaydı, halat ellerin altından geçiyordu (28o).
func _grip_rope() -> void:
	if rope.size() < 2 or _elbow_l == null or not is_inside_tree():
		return
	var par := get_parent_node_3d()
	var a: Vector3 = par.to_global(rope[0]) if par else rope[0]
	var b: Vector3 = par.to_global(rope[1]) if par else rope[1]
	var ab := b - a
	var ln := ab.length()
	if ln < 0.01:
		return
	var u := ab / ln
	var mid := (_arm_l.global_position + _arm_r.global_position) * 0.5
	var s := clampf((mid - a).dot(u), 0.0, ln)
	var dl := (_arm_l.global_position - (a + u * clampf((_arm_l.global_position - a).dot(u), 0.0, ln))).length()
	var dr := (_arm_r.global_position - (a + u * clampf((_arm_r.global_position - a).dot(u), 0.0, ln))).length()
	for k in 2:
		var arm := _arm_l if k == 0 else _arm_r
		var el := _elbow_l if k == 0 else _elbow_r
		var lead := (k == 0) == (dl > dr)
		var p := a + u * clampf(s + (-0.34 if lead else 0.06), 0.0, ln)
		var out := arm.global_position - mid
		out.y = 0.0
		Rig.reach(arm, el, p, Vector3(0, -1, 0) + (out.normalized() * 0.7 if out.length() > 0.01 else Vector3.ZERO))


## GDERI_HALAT0=1: halat tutuşunun ve yaslanışın eskisi (GDeri._halat_tut)
static var HALAT := not OS.has_environment("GDERI_HALAT0")
## Halatçının yeri (tests/_k38/halat.tscn taraması: üç modelde, çekişin her anında iki el de tutar): halat bu kadar yanında
## ve yüksekte, gövde halata bu kadar dönük (rad)
const HALAT_YAN := 0.26
static var HALAT_CEK := not OS.has_environment("GDERI_HALATCEK0")
const HALAT_Y := 1.12
const HALAT_DON := 0.9

## Yükün yönü (halatın yük ucu) kişinin baktığı yöne göre, yatay açı (rad)
func _yuk_acisi() -> float:
	if not HALAT or rope.size() < 2 or not is_inside_tree():
		return 0.0
	var d: Vector3 = (rope[0] as Vector3) - (rope[1] as Vector3)
	var par := get_parent_node_3d()
	if par:
		d = par.global_basis * d
	d = global_basis.inverse() * d
	return atan2(d.x, d.z) if Vector2(d.x, d.z).length() > 0.01 else 0.0


## Başlığı çıkar (Hüseyin fesi arkasına saklar): başta beyaz takke kalır
func take_off_hat() -> void:
	if _hat_node == null or not _hat_node.visible:
		return
	_hat_node.visible = false
	Props.ball(_head, 0.24, Vector3(0, 0.16, 0), Color("f3efe4"), Vector3(1.1, 0.7, 1.1), 8)


func has_hat_on() -> bool:
	return _hat_node != null and _hat_node.visible


func _process(delta: float) -> void:
	_t += delta
	if not _tools.is_empty() and rig and rig.activity != _tool_act:
		drop_tools()          # iş değişti: alet kalkar
	if GameState.autotest:
		Unclip.walk_audit(self)
	Unclip.rest_settle(self, _rest, delta)
	if _mouth:
		_mouth.scale.y = 0.22 * (1.0 + (LipSync.mouth(_t, delta) * 2.8 if talking else 0.0))
		_mouth.scale.x = rig.mouth_x if rig else 1.0
	match pose:
		"haul":
			# Halatı iki eliyle tutar; çekişte (heave) geriye yaslanıp adım atar, sonra gevşer
			heave = maxf(0.0, heave - delta * 1.4)
			var sway := sin(_t * 2.0) * 0.025
			var yas := -0.2 - heave * 0.32 + sway
			if HALAT_CEK:      # yük hep gergin: beklerken de asılır, ağırlığını ağır ağır verip alır
				yas = -0.3 - heave * 0.24 + sin(_t * 1.7 + position.x * 1.3) * 0.045
			# G38: gövde halata yan dönükken de yükten uzağa, halat boyunca yaslanır (kendi arkasına yaslanınca halattan
			# uzaklaşıyor, uzak el yetişmiyordu)
			var yuk := _yuk_acisi()
			_body.rotation.x = yas * cos(yuk)
			_body.rotation.z = -yas * sin(yuk)
			for i in _legs.size():
				var step := sin(heave * PI * 2.0 + i * PI) * heave * 0.35
				_legs[i].rotation.x = -0.32 - heave * 0.22 + step
				_knees[i].rotation.x = 0.45 + heave * 0.35 + maxf(0.0, -step) * 0.6
			_grip_rope()
		"pull":
			# Halat çekerken geriye yaslanır: bacaklar önde, dizler bükük, kollar önde
			_body.rotation.x = -0.35 + sin(_t * 2.2) * 0.12
			_arm_r.rotation.x = -1.2
			_arm_l.rotation.x = -1.1
			for i in _legs.size():
				_legs[i].rotation.x = -0.45 - sin(_t * 2.2 + i) * 0.08
				_knees[i].rotation.x = 0.7 + sin(_t * 2.2 + i) * 0.1
		"point":
			# Yakından geçen oyuncuya (kameraya) döner, gösterip bağırır; uzaktaysa önüne bakıp el sallar
			_arm_r.rotation.x = -1.6 + sin(_t * 8.0) * 0.25
			_body.rotation.x = 0.05
			var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
			var near := false
			# Birine gösteriyorsa (tartışmada ikizi) ona döner, oyuncuya değil
			var tgt: Node3D = look_target if look_target and is_instance_valid(look_target) else cam
			if tgt:
				var to := tgt.global_position - global_position
				to.y = 0.0
				near = to.length() < 22.0
				if near and to.length() > 0.5:
					var want := atan2(to.x, to.z) - (get_parent_node_3d().global_rotation.y if get_parent_node_3d() else 0.0)
					rotation.y = lerp_angle(rotation.y, want, clampf(delta * 5.0, 0.0, 1.0))
			talking = near
			_arm_l.rotation.x = -0.5 + sin(_t * 8.0 + 1.0) * 0.3 if near else 0.0
		"aim":
			# Tüfek omuzda: iki kol öne, sol kol namluyu tutar, gövde hafif öne
			_body.rotation.x = 0.08
			_arm_r.rotation = Vector3(-1.45, 0, 0.15)
			_arm_l.rotation = Vector3(-1.5, 0, -0.45)
		"push":
			# Irgat: öne yaslanır, kollar kolda, adım adım yürür
			_body.rotation.x = 0.42
			_arm_r.rotation.x = -1.35
			_arm_l.rotation.x = -1.35
			if _elbow_r:
				_elbow_r.rotation.x = -0.35
				_elbow_l.rotation.x = -0.35
			for i in _legs.size():
				var ph := _t * 4.2 + PI * i
				_legs[i].rotation.x = sin(ph) * 0.45 - 0.25
				_knees[i].rotation.x = maxf(0.0, -cos(ph)) * 0.8 + 0.1
		"grease":
			# 3 sn'lik döngü: kovayı geriye alır, ileri savurur (yağ kızağa uçar), bekler
			var k := fmod(_t, 3.0)
			if k < 1.2:
				var a := k / 1.2
				_arm_r.rotation.x = lerpf(0.0, 0.6, a)
				_body.rotation.x = lerpf(0.0, -0.12, a)
				_thrown = false
			elif k < 1.55:
				var b := (k - 1.2) / 0.35
				_arm_r.rotation.x = lerpf(0.6, -1.7, b)
				_arm_l.rotation.x = lerpf(0.0, -1.2, b)
				_body.rotation.x = lerpf(-0.12, 0.3, b)
				if b > 0.55 and not _thrown:
					_thrown = true
					_splash()
			else:
				var c := minf((k - 1.55) / 0.8, 1.0)
				_arm_r.rotation.x = lerpf(-1.7, 0.0, c)
				_arm_l.rotation.x = lerpf(-1.2, 0.0, c)
				_body.rotation.x = lerpf(0.3, 0.0, c)
		_:
			if not has_meta("yigilma"):      # yığılan bez bebeğin gövdesi sallanmaz (scripts/npc/yigilma.gd)
				_body.rotation.z = sin(_t * 1.1) * 0.03
			# Yürürken yürüdüğü yöne bakar
			var mv := position - _last_pos      # yerel: taşıyıcı (gemi) hareketi yürüme sayılmaz
			_last_pos = position
			if look_target == null and delta > 0.0 and not has_meta("no_turn"):   # no_turn: merdivenden düşen vb. yönünü korur
				var hv := Vector2(mv.x, mv.z)
				if hv.length() / delta > 0.6 and hv.length() < 2.0:
					rotation.y = lerp_angle(rotation.y, atan2(mv.x, mv.z), clampf(delta * 8.0, 0.0, 1.0))
			if look_target and is_instance_valid(look_target):
				var to := look_target.global_position - global_position
				if get_parent() is Node3D:   # taşıyıcının (kayık, gemi) dönüşüne göre yerel yön
					to = (get_parent() as Node3D).global_transform.basis.inverse() * to
				to.y = 0.0
				to = Stage.gaze_dir(self, rig.activity if rig else "", talking, to, mv, delta)      # iş/yürüyüş sürerken gövde işine döner
				if to.length() > 0.1:
					rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(delta * 4.0, 0.0, 1.0))
			rig.update(delta, talking, false)
	# İş pozlarında da (halat, kürek, kova) el ve ayak bilekleri; kumaş
	if rig and pose != "" and pose != "stand":
		rig.extremities()
		rig.kumas_tick(delta)


## Tüfekle vurulan (Handgun._down): bez bebek gibi yığılır (scripts/npc/yigilma.gd)
func shot(from: Vector3) -> void:
	preload("res://scripts/npc/yigilma.gd").vuruldu(self, from)


## Kovadan savrulan iç yağı: birkaç sarımsı damla önündeki kızağa yay çizip düşer, yayılıp söner.
func _splash() -> void:
	var par := get_parent_node_3d()
	if par == null or not is_inside_tree():
		return
	var fwd := global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var start := global_position + Vector3(0, 1.35, 0) + fwd * 0.5
	for i in 6:
		var blob := Props.ball(par, 0.07 + randf() * 0.05, Vector3.ZERO, Color("f0dc9a"), Vector3(1, 0.8, 1), 6)
		blob.global_position = start
		var land := global_position + fwd * randf_range(2.0, 3.4) + fwd.cross(Vector3.UP) * randf_range(-0.7, 0.7) + Vector3(0, -0.1, 0)
		var peak := (start + land) * 0.5 + Vector3(0, 0.6, 0)
		var tw := blob.create_tween()
		var d := randf_range(0.35, 0.5)
		tw.tween_method(func(t: float):
			if is_instance_valid(blob):
				blob.global_position = start.lerp(peak, t).lerp(peak.lerp(land, t), t), 0.0, 1.0, d)
		tw.tween_property(blob, "scale", Vector3(2.4, 0.2, 2.4), 0.15)
		tw.tween_interval(0.8)
		tw.tween_property(blob, "scale", Vector3(0.01, 0.01, 0.01), 0.5)
		tw.tween_callback(blob.queue_free)


func emote(kind: String) -> void:
	if pose == "stand":
		await rig.emote(kind)


## W19M onarım (çürütücü mv1 küçük): iş tepkinin tepe anında yapılır (Rig.tepede; bölüm 7 Hüseyin'in fesi)
func emote_tepede(kind: String, is_: Callable) -> void:
	if pose != "stand" or rig == null:
		is_.call()
		return
	await rig.tepede(kind, is_)


## Bir noktaya dön (yalnız yatay: karakter eğilmez; look_at karakteri öne/arkaya yatırıyordu).
func face_toward(p: Vector3) -> void:
	var to := p - global_position
	if Vector2(to.x, to.z).length() > 0.01:
		global_rotation = Vector3(0, atan2(to.x, to.z), 0)


## Silah kuşan (hücum sahneleri): "spear" (dik tutulan mızrak), "sword" (kılıç), "shield" (sol kolda kalkan),
## "sword_shield", "bow" (sol elde yay), "axe". _ready'den sonra çağrılır (CharKit.bake parçaları birleştirir).
func equip(kind: String, shield_color := Color("8a2b22")) -> void:
	if _elbow_r == null:
		ready.connect(func(): equip(kind, shield_color), CONNECT_ONE_SHOT)
		return
	set_meta("armed", true)     # Rig: elinde eşya varken boşta kıpırdanma kolları gövdeye/başa sokmaz
	match kind:
		"spear":
			var sp := Node3D.new()
			sp.set_meta("esya_tur", "spear")
			sp.name = "Spear"        # sahne betiği (8y nöbetçisi) işe girişirken yere diker
			_elbow_r.add_child(sp)
			sp.position = Vector3(0, -0.28, 0.06)
			sp.rotation_degrees = Vector3(0, 0, -7)      # üst uç dışa yatık (başlığa girmez)
			Blades.mizrak(sp, -0.4, 2.7, 0.025)        # sap −0,40..2,30 (eskisiyle aynı), demir uç üstte
		"sword":
			var sw := Node3D.new()
			sw.set_meta("esya_tur", "sword")
			_elbow_r.add_child(sw)
			sw.position = Vector3(0, -0.28, 0.02)
			sw.rotation_degrees = Vector3(60, 0, 0)
			Blades.kilij(sw)
		"shield":
			var sh := Node3D.new()
			_elbow_l.add_child(sh)
			sh.position = Vector3(-0.08, -0.18, 0.12)
			sh.rotation_degrees = Vector3(0, -10, 0)
			Blades.shield(sh, shield_color).scale = Vector3.ONE * 0.8
			if rig:      # Rig her karede önkolun dış yüzüne oturtur (siper pozunda el kalkanın önüne geçmesin)
				rig.arm_shield = sh
				rig.arm_shield_out = 0.6
		"sword_shield":
			equip("sword")
			equip("shield", shield_color)
		"spear_shield":
			# 0.99.141 (Fable: kavrama karelerinde mızraklı-kalkanlı asker eli boş): Person'daki gibi
			equip("spear")
			equip("shield", shield_color)
		"bow":
			var b := Node3D.new()
			b.set_meta("esya_tur", "bow")
			_elbow_l.add_child(b)
			b.position = Vector3(0, -0.28, 0.08)
			Blades.bow_parts(b)
		"handgun":
			# Fitilli el topu (tüfek), omuzda nişanda: ahşap kundak, demir namlu, ucunda fitil kıvılcımı
			var g := Node3D.new()
			g.name = "Handgun"
			add_child(g)
			g.position = Vector3(0.14, 1.36, 0.28)
			Blades.tufek(g)
			pose = "aim"
		"torch":
			# Meşale: sağ elde sap, ucunda zifte batırılmış bez sargı (alev ayrı çizilir: TorchTip noktasında)
			var tc := Node3D.new()
			tc.name = "Torch"
			tc.set_meta("esya_tur", "torch")
			_elbow_r.add_child(tc)
			tc.position = Vector3(0, -0.28, 0.06)
			Props.cyl(tc, 0.026, 0.95, Vector3(0, 0.33, 0), Color("5a3e26"), Vector3.ZERO, 5)
			Props.cyl(tc, 0.05, 0.16, Vector3(0, 0.78, 0), Color("2a221c"), Vector3.ZERO, 6)
			var tip := Node3D.new()
			tip.name = "TorchTip"
			tc.add_child(tip)
			tip.position = Vector3(0, 0.85, 0)
		"axe":
			var ax := Node3D.new()
			ax.set_meta("esya_tur", "axe")
			_elbow_r.add_child(ax)
			ax.position = Vector3(0, -0.28, 0.04)
			Props.cyl(ax, 0.025, 0.9, Vector3(0, 0.3, 0), Color("6a4a2c"), Vector3.ZERO, 5)
			Props.box(ax, Vector3(0.03, 0.2, 0.22), Vector3(0, 0.68, 0.1), Color("9aa0a8"))


var _tools: Array[Node3D] = []
var _tool_act := ""


## Ele iş aleti verir (Person.give_tool ile aynı katalog: Items.TOOLS). Rig işi aletin varsayılanına (ya da
## opts "activity") geçer; iş değişince (rig.activity) alet kalkar. Örnek: asker.give_tool("shovel") — kazar;
## asker.give_tool("rammer", {"aim": namlu_agzi, "aim_world": true}) — iki elle tokmak.
func give_tool(kind: String, opts := {}) -> Node3D:
	if _elbow_r == null or rig == null:
		ready.connect(func(): give_tool(kind, opts), CONNECT_ONE_SHOT)
		return null
	var act: String = opts.get("activity", str((Items.TOOLS.get(kind, [""]) as Array)[0]))
	if act != "" or opts.has("activity"):
		rig.activity = act
	var t := Items.attach_tool(self, kind, opts)
	if t:
		_tools.append(t)
		_tool_act = rig.activity
		if not has_meta("armed"):
			set_meta("armed", true)
			set_meta("tool_armed", true)
	return t


## Eldeki iş aletlerini bırakır.
func drop_tools() -> void:
	for t in _tools:
		if is_instance_valid(t):
			t.queue_free()
	_tools.clear()
	if has_meta("tool_armed"):
		remove_meta("tool_armed")
		remove_meta("armed")

extends Node3D
## AÇIK DÜNYA · BÜRO'NUN SAHA KAPISI (7. ve 11. bölümdeki kapı): tarlada, iskelede, sur dibinde tek başına durur. Eşiğinden
## ve kanatlarının arasından ışık sızar. Oyuncu yaklaşınca açılır, içerisi görünür (buro_kabin.gd: asansör kabini, ardında
## Büro koridoru); arkasında hiçbir şey yoktur. Oyuncu kendi yürüyüp girince kapı kapanır, kadran döner, yolculuk
## (buro_yolculuk.gd) bugünkü zaman atlayışıyla (GameState.change_scene, pending_jump, TimeVortex) hedef bölümde biter.
##
## ARAYÜZ   const KAPI := preload("res://scripts/acikdunya/buro_kapisi.gd")
##   KAPI.kur(ebeveyn, yer, hedef, ek) → Node3D
##     yer: eşiğin yeri, −Z İÇERİ bakar (gecis_kapisi.gd ile aynı); oyuncu +Z yanından gelir. Yüksekliği zemine kendi oturur
##     hedef: sahne yolu ("res://scenes/chapter20o.tscn") ya da bölüm kimliği ("20o"). "": yalnız `girdi` sinyali verir
##     ek (hepsi isteğe bağlı): yil "1453" (kapının kadranı) · kalkis, varis (girdabın iki yazısı) · not_ (girdabın altındaki telsiz satırı) ·
##       toprak Color (tarlada: eşiğin çevresinde itilmiş toprak) · otur (true) · yakin 30 (m; hedef bölüm yüklenmeye başlar) ·
##       degistir Callable (sahneyi çağıran kendi değiştirir; beklenebilir)
##   Değişken: acik (false: kapı kilitli, yaklaşınca açılmaz)   İşlev: ac(), kapat(), gir()
##   Sinyal: yaklasti · acildi · kapandi · girdi(yolculuk) · kapali_denendi
## Otomatik testte ve başsız kipte yolculuk oynanmaz, girince sahne hemen değişir. class_name yok: preload ile kullanılır.

signal yaklasti
signal acildi
signal kapandi
signal girdi(yolculuk: Node)
signal kapali_denendi

const BEN := "res://scripts/acikdunya/buro_kapisi.gd"
const KABIN := preload("res://scripts/acikdunya/buro_kabin.gd")
const YOLCULUK := preload("res://scripts/acikdunya/buro_yolculuk.gd")
const GECIS := preload("res://scripts/acikdunya/ortulu_gecis.gd")
const Esya := preload("res://scripts/level/buro_esya.gd")
const Ofis := preload("res://scripts/level/ofis.gd")
const Iz := preload("res://scripts/level/zemin_iz.gd")
const LEVHA := preload("res://scripts/acikdunya/buro_kapisi.gdshader")
const KANAT := preload("res://scripts/acikdunya/buro_kanat.gdshader")
const SIZINTI := preload("res://scripts/acikdunya/buro_sizinti.gdshader")
const YER_ISIK := preload("res://scripts/level/kapi_isik.gdshader")

const AC_UZAK := 5.5             # m: oyuncu önündeyken bu kadar yaklaşınca açılır
const KAP_UZAK := 8.5
const GIR_Z := 0.44              # m: göz eşiğe bu kadar yaklaşınca içeri girilmiş sayılır
const RENK := Color("e6eeff")

var hedef := ""
var ek := {}
var acik := true
var oran := 0.0                  # kanatların açıklığı 0–1
var kabin: Node
var _on: Array[Node3D] = []
var _kanat_m: Array[ShaderMaterial] = []
var _pencere: MeshInstance3D
var _pen_m: ShaderMaterial
var _siz: ShaderMaterial
var _yer_m: Array[ShaderMaterial] = []
var _spot: SpotLight3D
var _ic: OmniLight3D
var _lamba: StandardMaterial3D
var _govde: CollisionShape3D
var _ses: AudioStreamPlayer3D
var _tw: Tween
var _hedef_oran := 0.0
var _pl: Player
var _t := 0.0
var _bak_t := 0.0
var _yakin := false
var _denedi := false
var _girdi := false
var _toprak := {}                # itilmiş toprağın yüksekliği (10 cm'lik kareler)


static func kur(ebeveyn: Node3D, yer: Transform3D, p_hedef: String, p_ek := {}) -> Node3D:
	var k: Node3D = (load(BEN) as GDScript).new()
	k.name = "BuroKapisi"
	k.hedef = tam_yol(p_hedef)
	k.ek = p_ek.duplicate()
	ebeveyn.add_child(k)
	var i := -yer.basis.z
	k.global_transform = Transform3D(Basis(Vector3.UP, atan2(-i.x, -i.z)), yer.origin)
	k._kur()
	return k


static func tam_yol(h: String) -> String:
	return h if h == "" or h.begins_with("res://") else "res://scenes/chapter%s.tscn" % h


# ---------------------------------------------------------------- kuruluş

func _kur() -> void:
	set_meta("no_cull", true)
	var b := Node3D.new()
	b.name = "Kasa"
	add_child(b)
	Esya.saha_kapisi(b)
	var asil: Array[Node3D] = []
	for n in b.get_children():
		if n is Node3D and not (n is GeometryInstance3D):
			asil.append(n)
	for n in asil:      # arka yüzün kanatları hep kapalıdır: kapının arkasında oda yok
		n.position.z = -0.058
	_on = KABIN.kanatlar(b, 0.050)
	var ters := global_transform.affine_inverse()
	for k in _on:
		for mi in k.find_children("*", "MeshInstance3D", true, false):
			if ((mi as MeshInstance3D).material_override as StandardMaterial3D) == null:
				continue
			var m := ShaderMaterial.new()
			m.shader = KANAT
			m.set_shader_parameter("kapi_ters", Projection(ters))
			(mi as MeshInstance3D).material_override = m
			_kanat_m.append(m)
	# Kadran yazısı iki yüzde (asansörün kat göstergesi: durduğu yer)
	var yil := "◀ %s ▶" % String(ek.get("yil", "1453"))
	for e: float in [1.0, -1.0]:
		Props.label(b, yil, Vector3(0, 2.497, e * 0.1525), 20, Color("ffb020"), Vector3(0, 0.0 if e > 0.0 else 180.0, 0), 0.50)
	_lamba = StandardMaterial3D.new()
	_lamba.albedo_color = Color("dfeaff")
	_lamba.emission_enabled = true
	_lamba.emission = Color("cfe2ff")
	var lm := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.0425
	sm.height = 0.098
	sm.radial_segments = 18
	sm.rings = 9
	lm.mesh = sm
	lm.material_override = _lamba
	lm.position = Vector3(0, 2.690, 0)
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(lm)
	_levhalar(b)
	_isiklar()
	_carpisma()
	kabin = KABIN.new()
	get_tree().root.add_child.call_deferred(kabin)
	kabin.ready.connect(func() -> void:
		_pen_m.set_shader_parameter("gorunum", kabin.doku())
		_oran_yaz(oran), CONNECT_ONE_SHOT)
	_oran_yaz(0.0)
	_otur.call_deferred()


func _levhalar(b: Node3D) -> void:
	_pencere = MeshInstance3D.new()
	_pencere.name = "Iceri"
	var q := QuadMesh.new()
	q.size = KABIN.PEN
	_pencere.mesh = q
	_pen_m = ShaderMaterial.new()
	_pen_m.shader = LEVHA
	_pencere.material_override = _pen_m
	_pencere.position = Vector3(0, KABIN.PEN_Y, KABIN.PEN_Z)
	_pencere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pencere.visible = false
	b.add_child(_pencere)
	var s := MeshInstance3D.new()
	s.name = "Sizinti"
	var sq := QuadMesh.new()
	sq.size = Vector2(1.07, 2.28)
	s.mesh = sq
	_siz = ShaderMaterial.new()
	_siz.shader = SIZINTI
	_siz.set_shader_parameter("renk", RENK)
	s.material_override = _siz
	s.position = Vector3(0, 0.062 + 1.14, 0.110)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(s)


## Gölgesiz iki ışık: eşikten yere vuran ve (açılınca) içeriden gelen
func _isiklar() -> void:
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0, 2.2, 0.2)
	_spot.rotation_degrees = Vector3(-62.0, 180.0, 0)
	_spot.light_color = RENK
	_spot.light_specular = 0.2
	_spot.spot_range = 4.6
	_spot.spot_angle = 44.0
	_spot.spot_attenuation = 1.1
	add_child(_spot)
	_ic = OmniLight3D.new()
	_ic.position = Vector3(0, 1.45, 0.42)
	_ic.light_color = Color("fff0d6")
	_ic.light_specular = 0.1
	_ic.omni_range = 4.2
	add_child(_ic)


func _carpisma() -> void:
	var g := StaticBody3D.new()
	g.name = "Govde"
	add_child(g)
	for q: Array in [[Vector3(0.19, 2.6, 0.26), Vector3(-0.65, 1.3, 0)], [Vector3(0.19, 2.6, 0.26), Vector3(0.65, 1.3, 0)],
			[Vector3(1.50, 0.24, 0.28), Vector3(0, 2.50, 0)], [Vector3(1.12, 2.3, 0.08), Vector3(0, 1.15, -0.08)],
			[Vector3(1.62, 0.16, 0.62), Vector3(0, -0.02, 0)], [Vector3(1.12, 2.3, 0.10), Vector3(0, 1.2, 0.05)]]:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = q[0]
		c.shape = s
		c.position = q[1]
		g.add_child(c)
		_govde = c      # sonuncusu: öndeki kanatlar (açılınca kalkar)


## Zemine oturma: eşiğin dört köşesi ve ortası yoklanır. Kapı en yüksek noktaya oturur, alttaki boşluğu çelik kaide kapatır;
## yere düşen ışık zeminin biçimini izler (düz levha yokuşta havada kalırdı)
func _otur() -> void:
	for i in 3:
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	var ust := -INF
	var alt := INF
	if bool(ek.get("otur", true)):
		for p: Vector2 in [Vector2(-0.78, -0.30), Vector2(0.78, -0.30), Vector2(-0.78, 0.30), Vector2(0.78, 0.30), Vector2.ZERO, Vector2(0, 0.30)]:
			var y := zemin(p.x, p.y)
			if y != INF:
				ust = maxf(ust, y)
				alt = minf(alt, y)
	if ust != -INF and absf(ust) < 1.6:
		global_position.y += ust
		alt -= ust
	else:
		alt = 0.0
	var o := Ofis.new()
	var der := clampf(0.10 - alt, 0.10, 1.0)
	o.kutu(Transform3D(Basis.IDENTITY, Vector3(0, 0.022 - der * 0.5, 0)), Vector3(1.56, der, 0.56), 0.014, Color("2f3438"), "parlak")
	o.kur(self)
	var ters := Projection(global_transform.affine_inverse())
	for m in _kanat_m:
		m.set_shader_parameter("kapi_ters", ters)
	if ek.get("toprak") is Color:
		var t := Iz.itilmis(self, Vector3(0, alt * 0.5, 0), Vector2(0.82, 0.32), 0.62, 0.15, ek["toprak"], 11)
		for v: Vector3 in (t.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var h := Vector2i(roundi(v.x * 10.0), roundi(v.z * 10.0))
			_toprak[h] = maxf(_toprak.get(h, -INF), v.y + alt * 0.5)
	_yer_isigi()
	_oran_yaz(oran)


## Yerel noktadaki zeminin yerel yüksekliği (yoksa INF)
func zemin(x: float, z: float) -> float:
	var a := to_global(Vector3(x, 1.6, z))
	var q := PhysicsRayQueryParameters3D.create(a, a + Vector3.DOWN * 3.4, 1)
	var hr: Array[RID] = [(get_node("Govde") as StaticBody3D).get_rid()]
	for g in ["player", "persons"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is CollisionObject3D:
				hr.append((n as CollisionObject3D).get_rid())
	q.exclude = hr
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return INF if r.is_empty() else to_local(r["position"]).y


func _yer_isigi() -> void:
	for yon: float in [1.0, -1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := 10 if _toprak.is_empty() else 24
		var nz := 10 if _toprak.is_empty() else 24
		var en := 3.0
		var by := 2.8
		var son := 0.0
		for j in nz + 1:
			for i in nx + 1:
				var u := float(i) / nx
				var v := float(j) / nz
				var x := (u - 0.5) * en
				var z := yon * (0.30 + v * by)
				var y := zemin(x, z)
				if y == INF or absf(y) > 0.9:
					y = son
				son = y
				if not _toprak.is_empty():      # itilmiş toprağın üstünden geçer, içinden değil
					for hx in 3:
						for hz in 3:
							y = maxf(y, _toprak.get(Vector2i(roundi(x * 10.0) + hx - 1, roundi(z * 10.0) + hz - 1), -INF))
				st.set_uv(Vector2(u, v))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x, y + 0.022, z))
		for j in nz:
			for i in nx:
				var a := j * (nx + 1) + i
				for q: int in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
					st.add_index(q)
		var mi := MeshInstance3D.new()
		mi.name = "KapiIsigi"
		mi.mesh = st.commit()
		var m := ShaderMaterial.new()
		m.shader = YER_ISIK
		m.set_shader_parameter("doku", Dressing.siva_doku())
		m.set_shader_parameter("renk", RENK)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		mi.set_meta("is_golgesiz", true)
		add_child(mi)
		_yer_m.append(m)


# ---------------------------------------------------------------- açılma

func ac() -> void:
	_git(1.0)


func kapat() -> void:
	_git(0.0)


func _git(v: float) -> void:
	if v == _hedef_oran:
		return
	_hedef_oran = v
	if _tw:
		_tw.kill()
	Audio.sfx_at("door_metal", self, -5.0)
	if v > 0.5:
		Audio.sfx_at("typewriter_bell", self, -14.0)
	_tw = create_tween()
	_tw.tween_method(_oran_yaz, oran, v, 0.9 * absf(v - oran) + 0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_callback(func() -> void: (acildi if v > 0.5 else kapandi).emit())


func _oran_yaz(v: float) -> void:
	oran = v
	KABIN.kanat_ac(_on, v)
	if _govde:
		_govde.set_deferred("disabled", v > 0.6)
	var g: float = Flame._day
	_siz.set_shader_parameter("ara", 0.545 * v)
	_siz.set_shader_parameter("guc", lerpf(0.75, 1.0, g) * (1.0 - smoothstep(0.1, 0.8, v)))
	for i in _yer_m.size():
		_yer_m[i].set_shader_parameter("guc", (lerpf(0.42, 0.95, v) if i == 0 else 0.16) * lerpf(1.0, 0.9, g))
	_spot.light_energy = lerpf(1.1, 1.9, v)
	_ic.light_energy = 0.95 * v


# ---------------------------------------------------------------- her kare

func _process(d: float) -> void:
	_t += d
	_lamba.emission_energy_multiplier = 1.1 + 0.55 * sin(_t * 2.4)
	var cam := get_viewport().get_camera_3d()
	var gor := false
	if oran > 0.004 and cam != null and is_instance_valid(kabin) and kabin.is_inside_tree() and not _girdi:
		var l := to_local(cam.global_position)
		gor = l.z > 0.04 and l.length() < 90.0 and cam.is_position_in_frustum(to_global(Vector3(0, 1.2, 0))) or l.length() < 3.0 and l.z > 0.04
		if gor:
			gor = kabin.pencere(self, cam)
			_ton()
	_pencere.visible = gor
	if not gor and is_instance_valid(kabin) and kabin.is_inside_tree() and not _girdi:
		kabin.dur()
	if _girdi:
		return
	_bak_t -= d
	if not is_instance_valid(_pl) or not _pl.is_inside_tree():
		if _bak_t > 0.0:
			return
		_bak_t = 0.5
		_pl = get_tree().get_first_node_in_group("player") as Player
		return
	var p := to_local(_pl.global_position)
	var u := Vector2(p.x, p.z).length()
	if u > float(ek.get("yakin", 30.0)) + 4.0:
		if _yakin:
			_yakin = false
			if hedef != "":
				GECIS.vazgec(hedef)
		return
	if not _yakin and u < float(ek.get("yakin", 30.0)):
		_yakin = true
		if hedef != "" and not GameState.autotest:
			GECIS.hazirla(hedef)
		yaklasti.emit()
	_vizilti(u)
	if absf(p.y) > 3.0:
		return
	if u < AC_UZAK and p.z > 0.15:
		if acik:
			ac()
		elif u < 2.2 and not _denedi:
			_denedi = true
			kapali_denendi.emit()
	elif u > KAP_UZAK or p.z < -0.4:
		kapat()
		_denedi = false
	if not acik and _hedef_oran > 0.5:
		kapat()
	if oran > 0.9 and absf(p.x) < 0.42 and p.z < GIR_Z and p.z > -0.2 and not _pl.frozen and not GameState.changing:
		var v := global_transform.basis.inverse() * _pl.velocity
		if v.z < -0.3 or p.z < 0.30:
			gir()


## Dünyanın ton eğrisi (levha tersini alır: içerisi iki kez koyulaşmasın)
func _ton() -> void:
	var w := get_world_3d()
	var cam := get_viewport().get_camera_3d()
	var e: Environment = cam.environment if cam and cam.environment else (w.environment if w.environment else w.fallback_environment)
	if e == null:
		return
	_pen_m.set_shader_parameter("poz", e.tonemap_exposure)
	_pen_m.set_shader_parameter("beyaz", e.tonemap_white)
	_pen_m.set_shader_parameter("egri", e.tonemap_mode != Environment.TONE_MAPPER_LINEAR)


func _vizilti(u: float) -> void:
	if u < 14.0 and _ses == null:
		var s := Audio._load(Audio.SFX_DIR + "fluorescent.ogg", true)
		if s == null:
			return
		_ses = AudioStreamPlayer3D.new()
		_ses.stream = s
		_ses.volume_db = -17.0
		_ses.unit_size = 2.0
		_ses.max_distance = 13.0
		_ses.bus = "SFX"
		_ses.position = Vector3(0, 1.4, 0)
		add_child(_ses)
		_ses.play()
	elif u > 16.0 and _ses != null:
		_ses.queue_free()
		_ses = null


## İçeri girildi: bundan sonrası yolculuğun (kapı düğümü eski bölümle birlikte silinebilir)
func gir() -> Node:
	if _girdi:
		return null
	_girdi = true
	if hedef == "" and not (ek.get("degistir") is Callable):
		girdi.emit(null)
		return null
	var y: Node = YOLCULUK.basla(self, _pl, hedef, ek)
	girdi.emit(y)
	return y


func _exit_tree() -> void:
	if is_instance_valid(kabin) and kabin.get_parent() == get_tree().root:
		kabin.queue_free()

extends Node3D
## KARŞI ATEŞ (20o, kör oynanış puanı 26 Aralık: "gündüz tehlikesiz, düşman topa karşılık vermiyor"): surdaki top, topunu
## dolduran oyuncuya nişan alır. Her gülle önce namluda parlar, düşeceği yer yerde kızıl halkayla görünür, ıslıkla gelir.
## Oyuncu ya halkadan çıkar (sepetlerin ardı güvenli) ya da işini bitirip vuruşu göze alır. Her inişte mevzinin bir parçası uçar.
##   var k := KarsiAtes.kur(bolum, player, hud, sur_er, {"zemin": Callable, "sepet": MultiMeshInstance3D, "yazi": "…"})
##   k.ac(5.0)      # 5 sn sonra ilk gülle, sonra ara (sn) aralıkla   ·   k.kapa()
## Başka bölümde: sur_er yerine null verip "at": func(yer: Vector3, sn: float) (gülleyi kim, hangi ağızdan atıyorsa) yeter.
## Ayarlar: "zemin" (yoksa ışınla bulunur), "sepet" (yoksa siper ışınla sorulur, parça uçmaz), "kirinti" (kalasların koptuğu yerel
## kutu; boyu sıfırsa kalas uçmaz), "ara", "ucus", "r", "hasar", "yazi", "bagli".
## Oyuncu yerinden oynayamıyorsa (nişanda, konuşmada) gülle yanına düşer. Yere sermez: canı en az EN_AZ_CAN kalır.

const GulleIzi := preload("res://scripts/level/gulle_izi.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const SavasAlani := preload("res://scripts/level/savas_alani.gd")
const EN_AZ_CAN := 25.0

var bolum: Node3D
var player: Player
var hud: Hud
var sur_er: Node3D
var at: Callable                    # (yer, sn): gülleyi atan; boşsa sur_er.gulle
var zemin: Callable                 # (x, z) -> y; boşsa ışın
var kirinti := AABB(Vector3(-3.0, 1.6, -6.2), Vector3(6.0, 1.6, 0.0))      # sepetin yerelinde siperliğin kalasları
var sepet: MultiMeshInstance3D      # iki yandaki toprak sepetleri: vurulan sepet uçar
var ara := Vector2(5.5, 7.5)
var ucus := 2.5                     # namludan yere (sn): kaçacak süre
var r := 2.4
var hasar := 24.0
var yazi := ""
var bagli: Callable                 # () -> bool: oyuncu şu an yerinden oynayamaz

var acik := false
var sayi := 0
var vurdu := 0
var _t := 0.0
var _uctu: Array = []


static func kur(p_bolum: Node3D, p_player: Player, p_hud: Hud, p_sur_er: Node3D, opts := {}) -> Node3D:
	var k: Node3D = load("res://scripts/combat/karsi_ates.gd").new()
	k.name = "KarsiAtes"
	k.set("bolum", p_bolum)
	k.set("player", p_player)
	k.set("hud", p_hud)
	k.set("sur_er", p_sur_er)
	for a: String in opts:
		k.set(a, opts[a])
	p_bolum.add_child(k)
	return k


func ac(ilk := 5.0) -> void:
	acik = true
	_t = ilk


func kapa() -> void:
	acik = false


func _process(delta: float) -> void:
	if not acik or player.is_down or hud.is_faded():
		return
	_t -= delta
	if _t <= 0.0:
		_t = randf_range(ara.x, ara.y)
		ates()


func ates() -> void:
	sayi += 1
	var no := sayi
	var sabit := GameState.autotest or player.frozen or (bagli.is_valid() and bool(bagli.call()))
	var q := player.global_position
	if sabit:
		q += Vector3(6.0 if no % 2 == 0 else -6.0, 0, -2.0)
	q.y = _yer_y(q)
	if at.is_valid():
		at.call(q, ucus)
	else:
		sur_er.gulle(q, ucus)
	Audio.sfx("top_uzak", -1.5, 1.10)
	var h := SavasAlani.isaret(bolum, q, r)
	_perde(h)
	h.scale = Vector3.ONE * 0.6
	h.create_tween().tween_property(h, "scale", Vector3.ONE, ucus * 0.8)
	if yazi != "" and no == 1:
		hud._toast(yazi, Color("ff9a6a"), 3.4)
	await get_tree().create_timer(ucus * 0.5, false).timeout
	Audio.sfx("gulle_gec", 1.5, 1.07)
	await get_tree().create_timer(ucus * 0.5, false).timeout
	if not is_inside_tree():
		return
	h.queue_free()
	GulleIzi.toprak(bolum, q, 1.25)
	Audio.sfx_at("gulle_yer", q, 3.0, 0.90)
	var p := player.global_position
	var d := Vector2(p.x - q.x, p.z - q.z).length()
	Fx.trauma(clampf(0.75 - d / 22.0, 0.12, 0.7))
	_parca_ucur(no)
	if sabit or d > r or siperde(q):
		return
	vurdu += 1
	player.hurt(minf(hasar, maxf(player.hp - EN_AZ_CAN, 1.0)), q, true)


static var _perde_mat: ShaderMaterial

## Halkanın çevresinde yükselen kızıl perde: topa bakan oyuncu ayağının dibindeki halkayı göremiyordu
func _perde(h: Node3D) -> void:
	if _perde_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;\nvarying float y;\nvoid vertex() { y = clamp(VERTEX.y / 1.3 + 0.5, 0.0, 1.0); }\nvoid fragment() { ALBEDO = vec3(1.0, 0.2, 0.06); ALPHA = pow(1.0 - y, 1.6) * (0.5 + 0.14 * sin(TIME * 14.0)); }"
		_perde_mat = ShaderMaterial.new()
		_perde_mat.shader = sh
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 1.3
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 40
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = _perde_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.62
	h.add_child(mi)


## Zeminin yüksekliği: bölüm vermediyse ışınla (bulunmazsa oyuncunun ayağı)
func _yer_y(p: Vector3) -> float:
	var f: Callable = preload("res://scripts/level/yer_sor.gd").bic(zemin)
	if f.is_valid():
		return float(f.call(p.x, p.z))
	var y := Unclip.floor_y(self, p, 3.0, 12.0)
	return player.global_position.y if is_nan(y) else y


## Sepet duvarının ardında mı: gözden iniş yerine giden ışını sepet kesiyor. Sepet verilmediyse iniş yeriyle göğüs arasına ışın atılır
func siperde(yer: Vector3) -> bool:
	var p := player.global_position
	if sepet == null:
		var isin := PhysicsRayQueryParameters3D.create(yer + Vector3(0, 0.5, 0), p + Vector3(0, 1.1, 0), 1, [player.get_rid()])
		return not get_world_3d().direct_space_state.intersect_ray(isin).is_empty()
	for t: Transform3D in sepet.get_meta("xforms", []):
		var s := sepet.global_transform * t.origin
		if Vector2(p.x - s.x, p.z - s.z).length() < 1.9 and p.z > s.z and yer.z < p.z + 0.4:
			return true
	return false


## Her gülle mevziden bir şey götürür: önce üst sıra sepetler, arada siperliğin kalasları
func _parca_ucur(no: int) -> void:
	var g := sepet.global_transform if sepet else global_transform
	if sepet != null and _uctu.size() < 4:
		var xs: Array = sepet.get_meta("xforms", [])
		var adaylar: Array = []
		for i in xs.size():
			if i % 2 == 1 and not i in _uctu:      # üst sıra
				adaylar.append(i)
		if not adaylar.is_empty():
			var p := player.global_position
			adaylar.sort_custom(func(a: int, b: int) -> bool: return (g * (xs[a] as Transform3D).origin).distance_to(p) < (g * (xs[b] as Transform3D).origin).distance_to(p))
			var i: int = adaylar[0]
			_uctu.append(i)
			var t: Transform3D = xs[i]
			sepet.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), t.origin))
			var s := Node3D.new()
			bolum.add_child(s)
			s.global_transform = Transform3D(g.basis.orthonormalized(), g * (t.origin + Vector3(0, 0.7, 0)))
			Mutfak.sepetler(s, [Transform3D(t.basis, Vector3(0, -0.7, 0))])
			var yan := signf(t.origin.x)
			GulleIzi.toprak(bolum, s.global_position, 0.8, false)
			_ucur(s, Vector3(yan * randf_range(1.0, 2.6), randf_range(3.6, 5.0), randf_range(2.6, 4.4)), Vector3(1.0, 0.2, -yan * 0.6).normalized(), 0.55)
	for k in 3 if sepet != null and kirinti.size != Vector3.ZERO else 0:
		var n := Node3D.new()
		bolum.add_child(n)
		n.global_position = g * (kirinti.position + kirinti.size * Vector3(randf(), randf(), randf()))
		var boy := randf_range(0.7, 1.7)
		Mutfak.kalaslar(n, [[Mutfak.kalas_xf(Vector3(boy, 0.2, 0.09), Vector3.ZERO), Color("6a4e32").darkened(0.1 * k)]])
		_ucur(n, Vector3(randf_range(-3.0, 3.0), randf_range(3.0, 6.5), randf_range(1.0, 6.0)), Vector3(randf(), randf(), randf() + 0.2).normalized(), 0.08)
	Audio.sfx("tahta_kir", -3.5, lerpf(1.0, 0.7 + 0.1 * (no % 3), 0.35))


## Balistik uçuş; yere değince yatar kalır
func _ucur(n: Node3D, v: Vector3, eks: Vector3, yuk: float) -> void:
	var hiz := v
	var don := 6.0
	while is_instance_valid(n) and is_inside_tree():
		await get_tree().process_frame
		if not is_instance_valid(n) or not is_inside_tree():
			return
		if get_tree().paused:
			continue
		var dt := minf(get_process_delta_time(), 0.05)
		hiz.y -= 9.8 * dt
		n.global_position += hiz * dt
		n.rotate(eks, don * dt)
		var y := _yer_y(n.global_position) + yuk
		if n.global_position.y <= y and hiz.y < 0.0:
			n.global_position.y = y
			if hiz.y > -2.5:
				n.rotation.x = 0.0 if yuk < 0.3 else PI * 0.5      # kalas yatık, sepet yan yatar
				n.rotation.z = 0.0
				return
			Audio.sfx_at("dus_govde", n, -15.0, 1.04)
			hiz = Vector3(hiz.x * 0.4, -hiz.y * 0.25, hiz.z * 0.4)
			don *= 0.4

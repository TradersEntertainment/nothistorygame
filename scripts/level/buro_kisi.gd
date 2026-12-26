extends Node3D
## Nihat'ın odasındaki kişilerin ışığı (oda modeli açıkken). Asıl ışık sarkıt (buro_model.gd `SarkitKisi`); burada:
## pencerenin moru ve turuncusu yalnız pencereye dönük yüzde, bel üstünde ince bir kenar (sarkıtın en çok dörtte biri),
## halıdan dönen kırmızımsı dolgu, her ayağın altında temas gölgesi ve sarkıttan uzağa uzanan yumuşak gölge (duran eşyanın
## gölgesi pişmiş; kişinin gerçek zamanlı gölgesi bıçak gibi kesildiğinden soluk bırakılır, asıl koyuyu bu taşır).
const ElDolgu := preload("res://scripts/player/el_dolgu.gd")
const KATMAN := 1 << 16
const KISI := 0xFFFFFFFF ^ KATMAN
const ALAN := Rect2(-3.0, 0.0, 6.0, 6.0)      # odanın zemini (x, z)
const GOLGE := "shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform float guc = 0.7;
uniform bool uzun = false;
void fragment() {
	ALBEDO = vec3(0.046, 0.017, 0.022);      // siyah değil: halının koyu kızıl-moru
	float a;
	if (uzun) {      // ayaktan (v = 0) lambanın tersine: uzadıkça genişler, solar
		float w = mix(0.40, 0.95, UV.y);
		float x = abs(UV.x * 2.0 - 1.0) / w;
		a = pow(1.0 - smoothstep(0.15, 1.0, x), 1.2) * pow(1.0 - UV.y, 1.1) * smoothstep(0.0, 0.10, UV.y);
	} else {
		a = pow(1.0 - smoothstep(0.05, 1.0, length((UV - vec2(0.5)) * 2.0)), 1.35);
	}
	ALPHA = guc * a;
}"
const LAMBA := Vector2(0.0, 3.0)      # sarkıtın yerdeki izi (x, z)
const AYAK := Vector3(0.0, -0.060, 0.070)      # bilek uzayında ayağın ortası
const ORTAM := 0.08      # oda içinde büro ortam ışığının kalan payı
const ANA := 0.055    # sarkıtın kişi payının çarpanı: odanın gölge yanını taşır, ana ışık pencereden gelen gün batımıdır
const SARKIT := 0.42      # sarkıtın odadaki payı: ana ışık penceredir, tam güçte halıdaki pencere izini boğuyordu
const DAMGA_EL := Vector3(0.975, 0.765, 3.870)      # Nihat'ın boştaki eli: masanın ucundaki damganın üstü
const EL_UZAK := 1.8      # bakan göz bundan yakınsa el iner (konuşma ve alışveriş hareketlerine karışmaz)
const TABAN := 0.90      # tabanın altındaki dar temas gölgesi
const UZUN := 1.7      # yumuşak gölgenin boyu

# Oyunun ortak gölgesi (G36) varsa gövdenin uzun gölgesini o çizer (gün batımından masaya doğru); buradaki uzun gölge ikinci bir yöne düşmesin
var _ortak := ResourceLoader.exists("res://scripts/npc/temas_golge.gd")
var _iz := {}      # Person -> [gövde, sol ayak, sağ ayak, uzun gölge]
var _isk := {}      # Person -> Skeleton3D
var _el := {}      # Nihat -> elin masadaki payı (0..1)
var _sh: Shader
var _ortam := -1.0      # büronun kendi ortam ışığı (oda içinde kısılır)
var _yazdim := -1.0
var _dolgu: Node


func kur(yeni: Array) -> void:
	for n: Node in yeni:
		if n is OmniLight3D and (n as OmniLight3D).shadow_enabled and (n as OmniLight3D).light_cull_mask == KATMAN:
			(n as OmniLight3D).shadow_blur = 4.0      # sarkıt: gerçek zamanlı gölgeyi yalnız kişi düşürür, kenarı eşyanın pişmiş gölgesi kadar yumuşak
			(n as OmniLight3D).shadow_opacity = 0.22
			(n as OmniLight3D).light_energy *= SARKIT      # odadaki payı
		if n is OmniLight3D and (n as OmniLight3D).light_cull_mask == KISI:
			var o := n as OmniLight3D
			if o.position.x > 2.0:
				o.visible = false      # iki geniş pencere lambası gövdeyi ayağa kadar mora boyuyordu
			else:      # sarkıtın kişi payı: ana ışık. Kendi gölgesiyle: şapka siperinin altı, çene, kolun gövdeye düşen yanı koyu kalır
				o.light_color = Color("ffa860")
				o.light_energy *= 0.018 if _ortak else ANA      # ortak ışık lambaları 1,6 kat açar: orada düz bir ten rengine dönüyordu
				o.omni_attenuation = 0.8
				o.shadow_enabled = true
				o.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
				o.shadow_blur = 2.2
				o.shadow_opacity = 0.9
	# pencere: ana ışık burasıdır. İlki arkadan-yandan vuran sıcak kenar (omuz, şapka, kol çizgisi), ikincisi yandan gelen gün batımı:
	# (Üçüncüsü yalnız başa: şapka siperinin altındaki yüz okunsun.) Pencere yanı sıcak pembe-turuncu, odaya bakan yanı gölge. Kaynaklar uzakta durur ki yakındaki el ve manşet gövdeden parlak çıkmasın.
	# Ortak ışık lamba rengini %42 beyaza çeker (kızıl ışık gri kumaşı leylak kile çeviriyordu): ton bu yüzden kehribar. Koniler göğüste
	# biter, ayak karanlıkta kalır.
	for e: Array in [[Vector3(3.5, 2.3, 5.1), Color("ff8a30"), 90.0, 11.0, 20.0, 1.48], [Vector3(5.3, 2.3, 3.0), Color("ff9838"), 24.0, 30.0, 13.0, 1.48],
			[Vector3(2.75, 1.75, 2.10), Color("ff9a5c"), 12.0, 6.0, 7.5, 1.80]]:
		var s := SpotLight3D.new()
		s.light_color = e[1]
		s.light_energy = e[2] if _ortak else e[3]      # ortak ışık (G36) doygun lambayı 0,22'ye indirip yumuşak doyurur
		s.spot_range = 9.0
		s.spot_attenuation = 1.0
		s.spot_angle = e[4]
		s.spot_angle_attenuation = 1.6
		s.light_specular = 0.5
		s.light_cull_mask = KISI
		add_child(s)
		s.look_at_from_position(e[0], Bureau.NIHAT_OFFICE_POS + Vector3(0, e[5], 0))
	var d := OmniLight3D.new()
	d.position = Vector3(0.6, 0.15, 2.6)
	d.light_color = Color("a8683e")
	d.light_energy = 0.12
	d.omni_range = 3.6
	d.omni_attenuation = 0.8
	d.light_specular = 0.0
	d.light_cull_mask = KISI
	add_child(d)
	_sh = Shader.new()
	_sh.code = GOLGE
	_huzme()


## Pencereden giren gün batımı huzmesinin havadaki tozu (duvardaki izi pişmiş ışıkta)
func _huzme() -> void:
	var a := Vector3(-1.6, 0.02, 1.7)
	var b := Vector3(3.0, 2.5, 5.98)
	var q := BoxMesh.new()
	q.size = b - a - Vector3.ONE * 0.01      # yüzü pencere duvarıyla aynı düzlemde olmasın
	var ml := ShaderMaterial.new()
	ml.shader = load("res://assets/shaders/buro_huzme.gdshader")
	ml.set_shader_parameter("kaydir", (a + b) * 0.5)
	ml.set_shader_parameter("kutu_a", a)
	ml.set_shader_parameter("kutu_b", b)
	var m := MeshInstance3D.new()
	m.name = "Huzme"
	m.mesh = q
	m.material_override = ml
	m.position = (a + b) * 0.5
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _leke(boy: Vector2, guc: float, uzun: bool) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = boy
	var ml := ShaderMaterial.new()
	ml.shader = _sh
	ml.set_shader_parameter("guc", guc)
	ml.set_shader_parameter("uzun", uzun)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = ml
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _process(dt: float) -> void:
	_ortam_kis()
	for p in _iz.keys():      # türsüz: silinmiş kişi türlü değişkene atanamaz
		if not is_instance_valid(p) or not p.is_inside_tree():
			for m: Node in _iz[p]:
				m.queue_free()
			_iz.erase(p)
			_isk.erase(p)
			_el.erase(p)
	for p: Node in get_tree().get_nodes_in_group("persons"):
		var k := p as Node3D
		if k == null:
			continue
		var y := to_local(k.global_position)
		var var_ := k.is_visible_in_tree() and ALAN.has_point(Vector2(y.x, y.z)) and absf(y.y) < 0.12
		if var_ and not _iz.has(p):
			# ortak ışığın (G36) kendi temas gölgesi var: ikisi tam güçte üst üste gelince ayağın arkasında kapkara leke oluyordu
			_iz[p] = [_leke(Vector2(1.05, 0.90), 0.38 if _ortak else 0.72, false), _leke(Vector2(0.34, 0.58), TABAN, false), _leke(Vector2(0.34, 0.58), TABAN, false), _leke(Vector2(1.05, UZUN), 0.80, true)]
		if not _iz.has(p):
			continue
		_dinlenen_el(k, y, dt)
		var iz: Array = _iz[p]
		var ry := k.global_rotation.y - global_rotation.y
		for i in 4:
			(iz[i] as Node3D).visible = var_ and not (_ortak and i == 3)
		if not var_:
			continue
		var orta := Vector3.ZERO      # iki ayağın ortası: gövde lekesi ayaktan başlar, kökün kaydığı yere düşmez
		var say := 0
		for i in 2:
			var m := iz[1 + i] as MeshInstance3D
			var a := _ayak(p, i)      # [ayağın ortası, ucun yönü (y ekseni dönüşü), yükseklik]
			m.visible = not a.is_empty()
			if a.is_empty():
				continue
			_koy(m, Vector3(a[0].x, 0.0205 + 0.0005 * i, a[0].z), a[1])
			orta += a[0]
			say += 1
			# havalanan ayağın gölgesi açılır ve solar
			(m.material_override as ShaderMaterial).set_shader_parameter("guc", TABAN * (0.75 if _ortak else 1.0) * (1.0 - smoothstep(0.03, 0.20, a[2])))
		_koy(iz[0], Vector3(orta.x / say, 0.0195, orta.z / say) if say > 0 else Vector3(y.x, 0.0195, y.z), ry)
		if _ortak:
			continue
		var yon := Vector2(y.x, y.z) - LAMBA
		var uz := yon.length()
		yon = yon / uz if uz > 0.05 else Vector2(0, 1)
		var u := iz[3] as MeshInstance3D
		# dörtgenin v ekseni (yerel -y) lambadan uzağa bakar
		_koy(u, Vector3(y.x + yon.x * (UZUN * 0.5 - 0.10), 0.0185, y.z + yon.y * (UZUN * 0.5 - 0.10)), atan2(yon.x, yon.y))
		(u.material_override as ShaderMaterial).set_shader_parameter("guc", 0.80 * smoothstep(0.1, 1.1, uz))


## Büronun ortam ışığı koridorun beyaz lambalarına göre ayarlı; odada kişiyi düz ve nötr gri gösteriyordu. Bakan göz kapıdan
## içeri girdikçe kısılır (konuma bağlı, anlık sıçrama yok). Odanın kendisi ortam ışığı almaz (ışığı pişmiş).
func _ortam_kis() -> void:
	var c := get_viewport().get_camera_3d()
	var e := get_world_3d().environment
	if c == null or e == null:
		return
	if not is_equal_approx(e.ambient_light_energy, _yazdim):      # başkası değiştirdi: yeni taban
		_ortam = e.ambient_light_energy
	var y := to_local(c.global_position)
	var k := smoothstep(-1.0, 0.3, y.z) if absf(y.x) < 3.2 and y.z < 6.2 and absf(y.y - 1.5) < 2.0 else 0.0
	_yazdim = _ortam * lerpf(1.0, ORTAM, k)
	e.ambient_light_energy = _yazdim
	# Ortam kısılınca oyuncunun uzattığı kol ve elindeki telefon simsiyah kalıyordu: yalnız ele düşen küçük dolgu
	if not is_instance_valid(_dolgu):
		var o := get_tree().get_first_node_in_group("player") as Player
		if o == null or o.camera == null:
			return
		_dolgu = ElDolgu.kur(o)
	_dolgu.set("pay", k)


## Nihat odasında, masasının ucunda boş dururken bir elini damganın üstünde tutar (iki kolu yanda asılı duruyordu). Kişinin kendi
## uzanma alanlarını kullanır (reach_to ile aynı el IK'si). Bir iş, tepki ya da eşya gelince ve göz yaklaşınca el yumuşakça iner.
func _dinlenen_el(k: Node3D, y: Vector3, dt: float) -> void:
	if str(k.get("face_id")) != "nihat" or k.get("_uzan_w") == null:
		return
	var rg = k.get("rig")
	if rg == null:
		return
	var once: float = _el.get(k, 0.0)
	var c := get_viewport().get_camera_3d()
	# rig.lock: elin payı sürerken bir bizimdir (boş kol salınımı eli geri çekmesin); fazlası bir iş ya da tepkidir
	var bos: bool = int(rg.lock) == (1 if once > 0.0 else 0) and str(k.get("activity")) == "" and k.get("_busy") != true \
			and k.get("talking") != true and rg.get("_held") == null
	var iste: bool = bos and y.distance_to(Bureau.NIHAT_OFFICE_POS) < 0.15 and c != null \
			and to_local(c.global_position).distance_to(y + Vector3(0, 1.6, 0)) > EL_UZAK
	var w := move_toward(once, 1.0 if iste else 0.0, dt / 0.7)
	if once <= 0.0 and w <= 0.0:
		return      # başka bir uzanış sürüyor olabilir: alanlara dokunma
	if once <= 0.0:
		rg.lock += 1
	elif w <= 0.0:
		rg.lock = maxi(0, int(rg.lock) - 1)
	_el[k] = w
	k.set("_uzan_hedef", to_global(DAMGA_EL))
	k.set("_uzan_sol", false)
	k.set("_uzan_w", smoothstep(0.0, 1.0, w))


## i: 0 sol, 1 sağ. Görünen model iskeletliyse (scripts/npc/g_deri.gd) ayağın kemiğinden, değilse bebeğin bileğinden
func _ayak(p: Node, i: int) -> Array:
	if not _isk.has(p) or not is_instance_valid(_isk[p]):
		_isk[p] = null
		for n: Node in p.find_children("*", "Skeleton3D", true, false):
			if (n as Skeleton3D).find_bone("L_Foot") >= 0:
				_isk[p] = n
	var sk := _isk[p] as Skeleton3D
	if sk and sk.is_visible_in_tree():
		var u := to_local(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(["L_Foot", "R_Foot"][i])).origin)
		var b := to_local(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(["L_ToeBase", "R_ToeBase"][i])).origin)
		var d := Vector2(b.x - u.x, b.z - u.z).normalized()
		return [u + Vector3(d.x, 0, d.y) * 0.065, atan2(d.x, d.y), maxf(u.y - 0.055, 0.0)]
	var diz := p.get("_knee_l" if i == 0 else "_knee_r") as Node3D
	if diz == null or not diz.is_inside_tree():
		return []
	if diz.has_node("Ankle"):
		diz = diz.get_node("Ankle") as Node3D
	var a := to_local(diz.global_transform * AYAK)
	return [a, (p as Node3D).global_rotation.y - global_rotation.y, a.y]


func _koy(m: Node3D, yer: Vector3, ry: float) -> void:
	m.position = yer
	m.rotation = Vector3(-PI / 2.0, ry, 0)

class_name Kit
extends RefCounted
## Hazır CC0 modeller (Quaternius; assets/models/CREDITS_QUATERNIUS.txt) oyunun toon görünümüyle:
##  · food(...)   — Ultimate Food Pack: ekmek, balık, tencere, tabak... (yalnız 1453'e uyanlar; domates, biber yok)
##  · horse(...)  — Farm Animals: iskeletli at, Idle/Walk/Run/Eat benzeri döngüler; tüy rengi boyanır
##  · house(...)  — Medieval Village MegaKit: 2 m'lik duvar modülleri, kemerli pencere/kapı, kepenk, balkon, oluklu kiremit
## Model bulunamazsa null döner; çağıran kendi ilkel parçasına düşer.

const FOOD_DIR := "res://assets/models/food/%s.obj"
const VILLAGE_DIR := "res://assets/models/village/%s.gltf"
const HORSE_PATH := "res://assets/models/animals/Horse.fbx"
const PROP_DIR := "res://assets/models/props/%s.gltf"

## Gerçek boyut katsayısı (modeller birbirinden farklı ölçekte).
const FOOD_SCALE := {
	"Apple": 0.1, "Apple_Green": 0.1, "Orange": 0.1, "Bread": 0.26, "Bread_Slice": 0.2, "Carrot": 0.12,
	"ChickenLeg": 0.12, "CookingPot": 0.17, "CookingPot_Soup": 0.17, "CookingPot2": 0.17, "CookingPot2_Soup": 0.17,
	"Eggplant": 0.13, "Egg_Whole": 0.07, "Fish": 0.12, "FishBone": 0.12, "FryingPan": 0.22, "Jar_Large": 0.2,
	"Knife": 0.14, "Lettuce_Whole": 0.16, "Lettuce": 0.16, "Mushroom": 0.06, "Plate": 0.14, "Plate2": 0.14,
	"Spoon": 0.12, "Steak": 0.14, "Turnip": 0.1, "Bottle1": 0.2, "Sausage_Cooked": 0.14,
}
const FRUIT := ["Apple", "Apple_Green", "Apple", "Turnip", "Turnip", "Apple_Green", "Lettuce_Whole", "Mushroom"]      # portakal, turuncu havuç, patlıcan yok (Nisan 1453)
const HORSE_HEIGHT := 2.15      # başı dik duran atın kulak ucu yüksekliği (m); model buna ölçeklenir

static var _cache := {}
static var _mats := {}           # toon malzeme önbelleği (aynı kaynak + boya = aynı malzeme, çizim birleşir)
static var _horse_scale := 0.0


static func has_food() -> bool:
	return GModel.dosya_var(FOOD_DIR % "Bread")


static func has_horse() -> bool:
	return GModel.dosya_var(HORSE_PATH)


static func has_village() -> bool:
	return GModel.dosya_var(VILLAGE_DIR % "Wall_Plaster_Straight")


static func _load(path: String) -> Resource:
	if _cache.has(path):
		return _cache[path]
	var r: Resource = load(path) if ResourceLoader.exists(path) else null
	_cache[path] = r
	return r


## Toon malzeme (Props.model ile aynı işlem): gölgelendirme basamaklı, parlama yok, dış hat.
## tint_only: boşsa her malzeme boyanır; doluysa yalnız adı bunu içerenler (ör. "Plaster": yalnız sıva).
static func toon(inst: Node, tint := Color(1, 1, 1, 0), outline := true, tint_only := "") -> void:
	for n in inst.find_children("*", "MeshInstance3D", true, false) + ([inst] if inst is MeshInstance3D else []):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as BaseMaterial3D
			var paint := tint.a > 0.0 and (tint_only == "" or (src != null and src.resource_name.contains(tint_only)))
			var key := "%d|%s|%s" % [src.get_instance_id() if src else 0, tint.to_html() if paint else "-", outline]
			if not _mats.has(key):
				var m: BaseMaterial3D = src.duplicate() if src else Props.mat(Color("8a8a8a")).duplicate()     # ortak önbellekteki malzeme değişmesin
				m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				m.specular_mode = BaseMaterial3D.SPECULAR_TOON
				m.roughness = 0.9
				m.metallic = 0.0
				m.normal_enabled = false
				if paint:
					m.albedo_color = m.albedo_color * tint
				if m.resource_name == "MI_Vine":      # hazır sarmaşık fosforlu yeşildi
					m.albedo_color = Color("66754a")
				var cut := m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
				if cut:
					# Kumaş/yaprak kenarları: yarı saydam harmanlama yerine kesme (beyaz hale ve sıralama hatası olmasın)
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					m.alpha_scissor_threshold = 0.5
					m.cull_mode = BaseMaterial3D.CULL_DISABLED
				if outline and Props.outlines and not m.emission_enabled and not cut:
					m.next_pass = Props._outline_mat()
				_mats[key] = m
			mi.set_surface_override_material(i, _mats[key])


# ---------------------------------------------------------------- eşya (Fantasy Props MegaKit)

static var _parts := {}
const CLOTH_DEFAULT := Color("a8302a")


static func has_props() -> bool:
	return GModel.dosya_var(PROP_DIR % "Crate_Wooden")


## Eşya modeli tek düğüm olarak (etkileşimli ya da tek tük yerler için). Ölçek gerçek boyutta.
static func prop(parent: Node3D, name: String, pos: Vector3, yaw := 0.0, scale := 1.0) -> Node3D:
	var ps := _load(PROP_DIR % name) as PackedScene
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate()
	inst.position = pos
	inst.rotation.y = yaw
	inst.scale = Vector3.ONE * scale
	parent.add_child(inst)
	toon(inst, CLOTH_DEFAULT, true, "Banner")
	return inst


## Toplu çizim için: modelin parçaları [[toon malzemeli Mesh, köke göre Transform3D], ...] (önbellekli).
static func prop_parts(name: String) -> Array:
	if _parts.has(name):
		return _parts[name]
	var out: Array = []
	# "Ad#renk": kumaşı (MI_Banner: soluk, boyanmak üzere çizilmiş doku) o renge boya
	var base := name.get_slice("#", 0)
	var cloth := Color(name.get_slice("#", 1)) if name.contains("#") else CLOTH_DEFAULT
	var ps := _load(PROP_DIR % base) as PackedScene
	if ps:
		var root: Node3D = ps.instantiate()
		toon(root, cloth, true, "Banner")
		for n in root.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var xf := Transform3D.IDENTITY
			var q: Node = mi
			while q != null and q != root:
				if q is Node3D:
					xf = (q as Node3D).transform * xf
				q = q.get_parent()
			var m := mi.mesh.duplicate() as Mesh
			for i in m.get_surface_count():
				m.surface_set_material(i, mi.get_surface_override_material(i))
			out.append([m, xf])
		root.free()
	_parts[name] = out
	return out


## [[ad, Transform3D], ...] listesini model başına tek MultiMeshInstance3D ile sahneye koyar.
static func batch(parent: Node3D, items: Array) -> void:
	var groups := {}
	for it in items:
		if not groups.has(it[0]):
			groups[it[0]] = []
		groups[it[0]].append(it[1])
	for name in groups:
		var xfs: Array = groups[name]
		for part in prop_parts(name):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = part[0]
			mm.instance_count = xfs.size()
			for i in xfs.size():
				mm.set_instance_transform(i, (xfs[i] as Transform3D) * (part[1] as Transform3D))
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Props_" + String(name)
			mmi.multimesh = mm
			mmi.set_meta("xforms", xfs.map(func(x: Transform3D) -> Transform3D: return x * (part[1] as Transform3D)))
			parent.add_child(mmi)


# ---------------------------------------------------------------- yiyecek

## Yiyecek/mutfak eşyası: pos tabanın konumu (model zemine oturur). Dış hat yok (küçük parçalarda kalın görünür).
static func food(parent: Node3D, name: String, pos: Vector3, yaw := 0.0, size := 1.0) -> MeshInstance3D:
	var mesh := _load(FOOD_DIR % name) as Mesh
	if mesh == null:
		return null
	var s: float = FOOD_SCALE.get(name, 0.15) * size
	var mi := MeshInstance3D.new()
	mi.name = "Food_" + name
	mi.mesh = mesh
	mi.scale = Vector3.ONE * s
	mi.rotation.y = yaw
	mi.position = pos - Vector3(0, mesh.get_aabb().position.y * s, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	toon(mi, Color(1, 1, 1, 0), false)
	return mi


## Tezgâh/masa üstüne karışık sebze-meyve dizisi (w x d alan, merkez pos).
static func produce(parent: Node3D, pos: Vector3, w: float, d: float, rng: RandomNumberGenerator, kinds: Array = FRUIT) -> void:
	var nx := maxi(1, int(w / 0.14))
	var nz := maxi(1, int(d / 0.14))
	for ix in nx:
		for iz in nz:
			if rng.randf() < 0.25:
				continue
			var q := pos + Vector3(-w * 0.5 + (ix + 0.5) * w / nx + rng.randf_range(-0.02, 0.02), 0, -d * 0.5 + (iz + 0.5) * d / nz)
			food(parent, kinds[(ix / 2 + iz) % kinds.size()], q, rng.randf() * TAU, rng.randf_range(0.85, 1.1))


# ---------------------------------------------------------------- at

## İskeletli at modeli. anim: "Idle", "Walk", "WalkSlow", "Run", "Jump", "Death". coat: tüy rengi (boş: modelin kendi).
## G30c: HayvanModel açıkken (at modelde) G30'un at modeli PİŞMİŞ (HayvanPisir.ag, dokulu, durma pozu; derili değil):
## aynı karede iki üslup olmasın (bölüm 2 kızağın ardındaki at sırası). don: çağıranın istediği don (boş: coat'tan).
static func horse(parent: Node3D, pos: Vector3, yaw := 0.0, anim := "Idle", coat := Color(1, 1, 1, 0), solid := true, don := Color(0, 0, 0, 0)) -> Node3D:
	if HayvanModel.var_mi("at"):
		return _horse_pismis(parent, pos, yaw, don if don.a > 0.0 else (coat if coat.a > 0.0 else Color("6a4a3a")), solid)
	var ps := _load(HORSE_PATH) as PackedScene
	if ps == null:
		return null
	var h: Node3D = ps.instantiate()
	h.name = "Horse"
	if _horse_scale == 0.0:
		_horse_scale = HORSE_HEIGHT / maxf(0.01, _height(h))
	h.scale = Vector3.ONE * _horse_scale
	parent.add_child(h)
	h.position = pos
	h.rotation.y = yaw
	toon(h, coat)
	var ap := h.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		var full := "Armature|" + anim
		if ap.has_animation(full):
			ap.get_animation(full).loop_mode = Animation.LOOP_LINEAR
			ap.play(full)
			ap.seek(randf() * ap.current_animation_length, true)
			ap.speed_scale = randf_range(0.85, 1.1)
	_horse_face(h)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.7, 1.7, 2.3) / _horse_scale
		cs.shape = bs
		cs.position = Vector3(0, 0.85, 0) / _horse_scale
		body.add_child(cs)
		h.add_child(body)
	return h


static var _at_mat := {}


## G30c pişmiş at (Kit.horse; dokulu tek ağ, katman 0, dış hatlı). Don G30 at kuralıyla (post rengi istenen dona,
## parlaklık oranıyla: dokunun albedo çarpanı = don / post, kanal başına 0,45..1,6). Çarpışma kutusu eski atınkiyle aynı.
static func _horse_pismis(parent: Node3D, pos: Vector3, yaw: float, don: Color, solid: bool) -> Node3D:
	const HP := preload("res://scripts/npc/hayvan_pisir.gd")
	const CKs := preload("res://scripts/world/ist/canli_kit.gd")
	var H := float(CKs.tanim("at").get("H", 1.6))
	var h := Node3D.new()
	h.name = "AtPismis"
	# Props.bake_static'e girmez (dokulu ağ kendi malzemesiyle; köşe renkli birleşik ağa katılmaz)
	h.set_meta("no_bake", true)
	parent.add_child(h)
	h.position = pos
	h.rotation.y = yaw
	# 0.99.141: canlı at modeli (eyer, koşum, yular kendi dokusunda; "dur" pozu). Pişmiş tek ağ açık donda bembeyaz,
	# yüzleri kırık ("origami") görünüyordu (G30d Fable, bölüm 2 at sırası; G30c'den beri). KIT_AT_PISMIS=1 eski yol.
	# Açık don (kır at) gölgesiz düz beyaz görünüyordu: parlaklık sınırlanır (0.99.141 Fable)
	var don_s := don
	if don_s.v > 0.78:
		don_s.v = 0.78
	var canli: HayvanModel = null if OS.has_environment("KIT_AT_PISMIS") else HayvanModel.yeni("at", H, {"renk": don_s, "poz": "dur"})
	if canli != null:
		h.add_child(canli)
		_at_zemine(h)
	else:
		var mi := MeshInstance3D.new()
		mi.name = "Ag"
		var ag: ArrayMesh = HP.ag("at", H, "dur", 0)
		# yük altında başka süreç yazarken diskten yarım okunan önbellek ağı (köşe dizisi boş): yeniden pişirilir (G30c tam
		# paketi: 26'nın ilk koşusu)
		var sa := ag.surface_get_arrays(0) if ag != null and ag.get_surface_count() > 0 else []
		if sa.size() <= Mesh.ARRAY_INDEX or not (sa[Mesh.ARRAY_VERTEX] is PackedVector3Array) or (sa[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			ag = HP._katman_ag(HP._derile("at", H, "dur"), 0, true)
		mi.mesh = ag
		mi.material_override = at_malzemesi(don)
		h.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.7, 1.7, 2.3)
		cs.shape = bs
		cs.position = Vector3(0, 0.85, 0)
		body.add_child(cs)
		h.add_child(body)
	return h


## Pişmiş atın malzemesi (Kit.horse ve Scenery.camp at sıraları).
## G30d (DÜZELTME 23): bütün doku albedo_color ile çarpılıyordu (eyer, koşum, yular da don rengine boyanıyor: tek ton
## koyu kahve at). Canlı atın gölgelendiricisi (hayvan_boya, G30 at kuralı don_eski): yalnız az doygun post pikselleri
## dona çevrilir, eyer/koşum kendi renginde; dış hat pişmiş malzemeninki.
static func at_malzemesi(don: Color) -> ShaderMaterial:
	const HP := preload("res://scripts/npc/hayvan_pisir.gd")
	var key := don.to_html(false)
	if not _at_mat.has(key):
		var src := HP.malzeme("at", true) as BaseMaterial3D
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/hayvan_boya.gdshader")
		sm.set_shader_parameter("doku", src.albedo_texture)
		var bl := don.srgb_to_linear().lerp(don, 0.5)
		var pl := HayvanModel.post_rengi(String(HayvanModel.MODEL["at"])).srgb_to_linear()
		sm.set_shader_parameter("don_renk", Vector3(bl.r, bl.g, bl.b))
		sm.set_shader_parameter("post_lum", 0.2126 * pl.r + 0.7152 * pl.g + 0.0722 * pl.b)
		sm.set_shader_parameter("don_eski", 1.0)
		sm.set_shader_parameter("don_ac", 1.0)
		sm.next_pass = src.next_pass
		_at_mat[key] = sm
	return _at_mat[key]


## Kamp atı eğimli zeminde: gövde ön ve arka ayağın altındaki görünen zemine göre oturur ve eğime yatar (düz duran at
## yokuşta arka ayaklarıyla 28 cm havada kalıyordu; 0.99.141 bölüm 2). Çarpışmalar fizik dünyasına iki fizik karesinde
## yazılır: ölçüm ondan sonra.
static func _at_zemine(h: Node3D) -> void:
	if not h.is_inside_tree():
		await h.tree_entered
	await h.get_tree().physics_frame
	await h.get_tree().physics_frame
	if not is_instance_valid(h) or not h.is_inside_tree():
		return
	var ileri := h.global_basis.z.normalized()
	ileri.y = 0.0
	if ileri.length() < 0.01:
		return
	ileri = ileri.normalized()
	var o := h.global_position
	var yo := Unclip.floor_y(h, o, 0.8, 1.2)
	var yf := Unclip.floor_y(h, o + ileri * 0.8, 0.8, 1.2)
	var yb := Unclip.floor_y(h, o - ileri * 0.8, 0.8, 1.2)
	if is_nan(yo) or is_nan(yf) or is_nan(yb):
		return
	var orta := minf(yo, (yf + yb) * 0.5)
	if absf(orta - o.y) > 0.6:
		return          # zemin değil (çatı, masa): dokunulmaz
	h.global_position.y = orta
	h.rotate_object_local(Vector3.RIGHT, -atan2(yf - yb, 1.6))


## Göz ve burun delikleri: modelde yüz yok; kafa kemiğine bağlı, kemikle birlikte oynar. Arada bir göz kırpar.
## Konumlar iskelet uzayında (Quaternius Horse: -Y ileri, +Z yukarı, 1 birim ≈ 40 m).
const HORSE_EYES := [Vector3(0.0051, -0.0405, 0.0632), Vector3(-0.0051, -0.0405, 0.0632)]
const HORSE_NOSTRILS := [Vector3(0.0021, -0.0503, 0.0545), Vector3(-0.0021, -0.0503, 0.0545)]


static func _horse_face(h: Node3D) -> void:
	var list := h.find_children("*", "Skeleton3D", true, false)
	if list.is_empty():
		return
	var sk := list[0] as Skeleton3D
	var bone := sk.find_bone("Head")
	if bone < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = "Head"
	sk.add_child(att)
	var face := Node3D.new()
	face.transform = sk.get_bone_global_rest(bone).affine_inverse()
	att.add_child(face)
	var eye_m := Props.mat(Color("140e0a"), 0.0, false, "", false)
	var glint_m := Props.mat(Color.WHITE, 0.6, false, "", false)
	var lid_m := Props.mat(Color("1c1410"), 0.0, false, "", false)
	var eyes: Array[Node3D] = []
	for e: Vector3 in HORSE_EYES:
		var eye := Node3D.new()
		eye.position = e
		face.add_child(eye)
		var ball := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.00115
		sm.height = 0.0023
		sm.radial_segments = 10
		sm.rings = 6
		ball.mesh = sm
		ball.scale = Vector3(0.55, 1.0, 0.85)
		ball.material_override = eye_m
		eye.add_child(ball)
		var glint := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.00032
		gm.height = 0.00064
		gm.radial_segments = 6
		gm.rings = 3
		glint.mesh = gm
		glint.position = Vector3(signf(e.x) * 0.0006, -0.0004, 0.0004)
		glint.material_override = glint_m
		eye.add_child(glint)
		# Üst kapak (kaş gibi koyu çizgi): bakışa ifade verir
		var lid := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.0004, 0.0028, 0.0005)
		lid.mesh = bm
		lid.position = Vector3(signf(e.x) * 0.0003, 0.0002, 0.0012)
		lid.rotation.x = -0.35
		lid.material_override = lid_m
		eye.add_child(lid)
		eyes.append(eye)
	for n: Vector3 in HORSE_NOSTRILS:
		var nm := MeshInstance3D.new()
		var sm2 := SphereMesh.new()
		sm2.radius = 0.0007
		sm2.height = 0.0014
		sm2.radial_segments = 8
		sm2.rings = 4
		nm.mesh = sm2
		nm.position = n
		nm.scale = Vector3(0.7, 0.5, 1.0)
		nm.material_override = eye_m
		face.add_child(nm)
	# Göz kırpma: 2.5–6 sn'de bir, 0.12 sn
	var timer := Timer.new()
	timer.wait_time = randf_range(2.5, 6.0)
	timer.autostart = true
	h.add_child(timer)
	timer.timeout.connect(func():
		timer.wait_time = randf_range(2.5, 6.0)
		for eye in eyes:
			if is_instance_valid(eye):
				var tw := eye.create_tween()
				tw.tween_property(eye, "scale:z", 0.1, 0.06)
				tw.tween_property(eye, "scale:z", 1.0, 0.08))


## Modelin yerleşik (iskelet dahil) yüksekliği: meshin dünya AABB'si.
static func _height(n: Node3D) -> float:
	var top := 0.0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != n:
			if p is Node3D:
				xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var ab := xf * mi.get_aabb()
		top = maxf(top, ab.end.y)
	return top


# ---------------------------------------------------------------- ev

const ROOFS := [["Roof_RoundTiles_4x4", 5.52, 5.56], ["Roof_RoundTiles_4x6", 5.52, 7.58], ["Roof_RoundTiles_4x8", 5.52, 9.68],
	["Roof_RoundTiles_6x10", 8.24, 11.85]]
const ROOF_RISE := 4.25          # modelin saçaktan mahyaya yüksekliği (ölçeklemeden önce)


## Oluklu kiremit beşik çatı. pos: saçak seviyesinde çatı ortası. Mahya yerel z boyunca; span_x saçaktan saçağa,
## len_z mahya boyu, rise mahya yüksekliği. toon_it: false ise çağıran sonra toon() uygular.
static func roof(parent: Node3D, pos: Vector3, yaw: float, span_x: float, len_z: float, rise: float, toon_it := true) -> Node3D:
	var best: Array = ROOFS[0]
	var ratio := len_z / maxf(span_x, 0.1)
	for r in ROOFS:
		if absf(float(r[2]) / float(r[1]) - ratio) < absf(float(best[2]) / float(best[1]) - ratio):
			best = r
	var sc := Vector3(span_x / float(best[1]), rise / ROOF_RISE, len_z / float(best[2]))
	var inst := piece(parent, best[0], Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(sc), pos + Vector3(0, 0.52 * sc.y, 0)))
	if inst and toon_it:
		toon(inst)
	return inst


## Beşik çatının katısı: dama çıkan kiremidin üstünde durur, çatının içine gömülmez. Ölçüler roof() ile aynı; sacak: duvardan
## taşan pay (çarpışma duvar hizasında kalır, duvara tırmanan saçağa takılmaz). body: evin gövdesi; yer: gövdeye göre saçak ortası
static func cati_katisi(body: Node3D, yer: Vector3, yaw: float, span_x: float, len_z: float, rise: float, sacak := 0.3) -> void:
	var hx := span_x * 0.5
	var y0 := rise * sacak / hx      # duvar hizasında kiremidin yüksekliği
	var pts := PackedVector3Array()
	for sz: float in [-1.0, 1.0]:
		var z := sz * (len_z * 0.5 - sacak)
		for sx: float in [-1.0, 1.0]:
			pts.append(Vector3(sx * (hx - sacak), 0.0, z))
			pts.append(Vector3(sx * (hx - sacak), y0, z))
		pts.append(Vector3(0, rise, z))
	var cp := ConvexPolygonShape3D.new()
	cp.points = pts
	var cs := CollisionShape3D.new()
	cs.name = "CatiKati"
	cs.shape = cp
	cs.transform = Transform3D(Basis(Vector3.UP, yaw), yer)
	body.add_child(cs)


static func piece(parent: Node3D, name: String, xf: Transform3D) -> Node3D:
	var ps := _load(VILLAGE_DIR % name) as PackedScene
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate()
	inst.transform = xf
	parent.add_child(inst)
	return inst


## Modüler ev (yerel: cephe z=0'da, sokağa +z bakar, kök cephe ortasının dibi). bays: 2 m'lik bölme sayısı,
## floors: kat (3.12 m). brick: zemin kat düzensiz tuğla (Bizans işi), üstler sıvalı. Yanlar ve arka düz duvar.
## Döner: ev düğümü (çarpışma kutusu dahil).
static func house(parent: Node3D, pos: Vector3, yaw: float, bays: int, floors: int, rng: RandomNumberGenerator, opts := {}) -> Node3D:
	if not has_village():
		return null
	var root := Node3D.new()
	root.name = "KitHouse"
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	var depth: int = opts.get("depth", 3)                       # derinlik (bölme)
	var brick_ground: bool = opts.get("brick", true)
	var tint: Color = opts.get("tint", Color(1, 1, 1, 0))
	var W := bays * 2.0
	var D := depth * 2.0
	var FH := 3.12
	var door_bay := rng.randi_range(0, bays - 1) if opts.get("door", true) else -1
	var yan := RandomNumberGenerator.new()      # yan ve arka pencereler ayrı diziden: cephelerin seçimi değişmez
	yan.seed = 71 + bays * 13 + floors * 7 + depth
	# Cephe (+z), arka (-D), yanlar
	for f in floors:
		var y := f * FH
		var ground := f == 0
		var mat := "UnevenBrick" if ground and brick_ground else "Plaster"
		for b in bays:
			var x := -W * 0.5 + 1.0 + b * 2.0
			var nm := "Wall_%s_Straight" % mat
			var shut := ""
			if ground and b == door_bay:
				nm = "Wall_%s_Door_Round" % mat
			elif not ground or rng.randf() < 0.4:
				var wide := rng.randf() < 0.45
				nm = "Wall_%s_Window_%s_Round" % [mat, "Wide" if wide else "Thin"]
				shut = "WindowShutters_%s_Round_%s" % ["Wide" if wide else "Thin", "Open" if rng.randf() < 0.6 else "Closed"]
			if ground and mat == "Plaster" and nm.ends_with("Straight"):
				nm = "Wall_Plaster_Straight_Base"
			piece(root, nm, Transform3D(Basis.IDENTITY, Vector3(x, y, 0)))
			if ground and b == door_bay:
				piece(root, "Door_2_Round", Transform3D(Basis.IDENTITY, Vector3(x - 0.53, y, -0.1)))
				piece(root, "DoorFrame_Round_Brick", Transform3D(Basis.IDENTITY, Vector3(x, y, 0)))      # örme söve ve kemer: kapı sıvaya açılmış çıplak delikti
			if shut != "":
				piece(root, "Window_%s_Round1" % ("Wide" if shut.contains("Wide") else "Thin"), Transform3D(Basis.IDENTITY, Vector3(x, y, -0.05)))
				piece(root, shut, Transform3D(Basis.IDENTITY, Vector3(x, y, 0)))
			# Balkon: üst katlarda ara sıra
			if f >= 1 and rng.randf() < float(opts.get("balcony", 0.25)) and not shut.contains("Closed"):
				piece(root, "Balcony_Simple_Straight" if rng.randf() < 0.6 else "Balcony_Cross_Straight",
					Transform3D(Basis.IDENTITY, Vector3(x, y, -0.9)))
			# Arka duvar
			_sagir(root, mat, Transform3D(Basis(Vector3.UP, PI), Vector3(x, y, -D)), not ground and yan.randf() < 0.45, yan)
		for s in [-1, 1]:
			for d in depth:
				var z := -1.0 - d * 2.0
				_sagir(root, mat, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * W * 0.5, y, z)), not ground and d % 2 == 1 and yan.randf() < 0.9, yan)
		# Köşe taşları
		for c in [Vector3(-W * 0.5, y, 0), Vector3(W * 0.5, y, 0)]:
			piece(root, "Corner_Exterior_Brick", Transform3D(Basis(Vector3.UP, PI * 0.5 if c.x < 0 else 0.0), c))
	# Çatı: oluklu kiremit, mahya sokağa paralel
	var top := floors * FH
	roof(root, Vector3(0, top, -D * 0.5), PI * 0.5, D + 0.6, W + 0.6, 2.2 + depth * 0.3, false)
	if rng.randf() < 0.6:
		piece(root, "Prop_Chimney2", Transform3D(Basis.IDENTITY, Vector3(rng.randf_range(-W * 0.3, W * 0.3), top, -D * 0.7)))
	if rng.randf() < float(opts.get("vine", 0.3)):
		piece(root, "Prop_Vine1", Transform3D(Basis.IDENTITY, Vector3(rng.randf_range(-W * 0.4, W * 0.4), FH * 1.4, 0.12)))
	_sadelestir(root, W, D, floors, FH, 2.2 + depth * 0.3)
	toon(root, tint, true, "Plaster")
	# Çarpışma: gövde kutusu ve çatı prizması
	var body := StaticBody3D.new()
	body.set_meta("facade", true)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(W, top, D)
	cs.shape = bs
	cs.position = Vector3(0, top * 0.5, -D * 0.5)
	body.add_child(cs)
	cati_katisi(body, Vector3(0, top, -D * 0.5), PI * 0.5, D + 0.6, W + 0.6, 2.2 + depth * 0.3)
	root.add_child(body)
	return root


## Yan ya da arka duvar gözü: sağır sıva, kimi üst katta kepenkli küçük pencere
static func _sagir(root: Node3D, mat: String, xf: Transform3D, pencere: bool, r: RandomNumberGenerator) -> void:
	if not pencere:
		piece(root, "Wall_%s_Straight" % mat, xf)
		return
	piece(root, "Wall_%s_Window_Thin_Round" % mat, xf)
	piece(root, "Window_Thin_Round1", xf * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.05)))
	piece(root, "WindowShutters_Thin_Round_%s" % ("Open" if r.randf() < 0.5 else "Closed"), xf)


## ASCI 44: hazır duvar parçalarının çapraz ahşap çatkısı Orta Avrupa evi gibi duruyordu ve bütün yan yüzler aynıydı; çatının
## alın üçgeni de açıktı (arkasından uzak evin kırmızı çatısı görünüyordu). Çatkı kalkar; kat aralarına iki sıra tuğla
## kuşak, alınlara sıvalı üçgen duvar gelir.
static func _sadelestir(root: Node3D, W: float, D: float, floors: int, FH: float, rise: float) -> void:
	var siva: Material = null
	for n: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var kok: Node = n
		while kok.get_parent() != root and kok.get_parent() != null:
			kok = kok.get_parent()
		if n.mesh == null or not n.mesh is ArrayMesh or not String(kok.scene_file_path).get_file().begins_with("Wall_"):
			continue
		for i in n.mesh.get_surface_count():
			var m := n.mesh.surface_get_material(i)
			if m and m.resource_name.contains("Plaster") and siva == null:
				siva = m
		n.mesh = _catkisiz(n.mesh)
	var tugla := Props.mat(Color("a4684c"), 0.0, false, "brick").duplicate() as Material
	tugla.resource_name = "Kusak"
	for f in floors:
		var y := (f + 1) * FH - 0.12
		for k: Array in [[Vector3(W + 0.1, 0.25, 0.3), Vector3(0, y, -0.1)], [Vector3(W + 0.1, 0.25, 0.3), Vector3(0, y, -D + 0.1)],
				[Vector3(0.3, 0.25, D + 0.1), Vector3(W * 0.5 - 0.1, y, -D * 0.5)], [Vector3(0.3, 0.25, D + 0.1), Vector3(-W * 0.5 + 0.1, y, -D * 0.5)]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = k[0]
			bm.material = tugla
			mi.mesh = bm
			mi.position = k[1]
			root.add_child(mi)
	if siva == null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := floors * FH - 0.02
	var p: Array = [Vector2(-0.5, 0), Vector2(-0.25, 0.37), Vector2(0, 0.86), Vector2(0.25, 0.37), Vector2(0.5, 0)]
	p.append(Vector2.ZERO)      # yelpaze tabanın ortasından açılır (içbükey eteği köşeden açmak bir üçgeni ters çeviriyordu)
	for s: float in [-1.0, 1.0]:
		for i in 4:      # dış yüz saat yönünde: tersken alın duvarı karşı yandan ışık alıyordu
			for j: int in ([5, i, i + 1] if s < 0.0 else [5, i + 1, i]):
				var q: Vector2 = p[j]
				st.set_normal(Vector3(s, 0, 0))
				st.set_uv(Vector2(q.x * D * 0.5, 0.48 - q.y * rise * 0.17))
				st.add_vertex(Vector3(s * W * 0.5, top + q.y * rise, -D * 0.5 + q.x * D))
	st.set_material(siva)
	var al := MeshInstance3D.new()
	al.name = "Alin"
	al.mesh = st.commit()
	root.add_child(al)


static var _catkisiz_ag := {}

static func _catkisiz(m: Mesh) -> Mesh:
	var id := m.get_instance_id()
	if _catkisiz_ag.has(id):
		return _catkisiz_ag[id]
	var y := ArrayMesh.new()
	for i in m.get_surface_count():
		var mt := m.surface_get_material(i)
		if mt and mt.resource_name.contains("WoodTrim"):
			continue
		y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(i))
		y.surface_set_material(y.get_surface_count() - 1, mt)
	_catkisiz_ag[id] = y if y.get_surface_count() > 0 else m
	return _catkisiz_ag[id]

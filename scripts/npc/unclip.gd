class_name Unclip
extends RefCounted
## Karakterler nesnelerin içine gömülmesin: bir sahnede yerleştirilen karakter doğduktan birkaç
## fizik karesi sonra (dolgu ve çarpışmalar kurulduktan sonra) kendini denetler; bir tezgâhın,
## fıçının, çadırın ya da duvarın içindeyse en yakın boş, zeminli noktaya kayar.
## Yalnızca doğrudan bir seviyenin (CampDay, ByzCity, Galata...) çocuğu olan, ayakta duran
## karakterler için: sahne betiklerinin elle yerleştirdikleri, kayıktakiler, oturanlar dokunulmaz.

const RINGS := [0.3, 0.55, 0.8, 1.1, 1.4, 1.8, 2.3, 2.9, 3.6]

static var _cache_frame := -1
static var _cache: Array = []   # [AABB global, Transform3D inverse, AABB yerel, yuvarlak mı]


static func settle(ch: Node3D) -> void:
	if GameState.autotest:
		return
	var tree := ch.get_tree()
	if tree == null or (tree.current_scene and tree.current_scene.has_meta("cinematic")):
		return   # fragman gibi elle kurulmuş çekimlerde karakterler tam konduğu yerde kalır
	for i in 4:
		await tree.physics_frame
	if not is_instance_valid(ch) or not ch.is_inside_tree() or not _eligible(ch):
		return
	if not blocked(ch, ch.global_position):
		return
	var start := ch.global_position
	var yaw := ch.global_rotation.y
	for r: float in RINGS:
		for k in 12:
			# Önce karakterin arkası ve yanları: tezgâh önündeyse arkasına geçsin
			var a := yaw + PI + k * TAU / 12.0 * (1 if k % 2 == 0 else -1) * 0.5
			var p := start + Vector3(sin(a), 0, cos(a)) * r
			var g := _ground(ch, p, start.y)
			if g == INF:
				continue
			p.y = g
			if not blocked(ch, p):
				ch.global_position = p
				# E ile konuşma alanı kişinin eski yerinde kalıyordu: o da birlikte gider
				for b: Node in tree.get_nodes_in_group("interact_govde"):
					var bn := b as Node3D
					if bn and bn.get_parent() == ch.get_parent() and Vector2(bn.global_position.x - start.x, bn.global_position.z - start.z).length() < 0.35:
						bn.global_position += p - start
				return


static func _eligible(ch: Node3D) -> bool:
	if ch.has_meta("no_unclip"):
		return false
	var par := ch.get_parent()
	if not (par is CampDay or par is Camp or par is ByzCity or par is Galata or par is SeaWalls or par is OtagHall \
			or par is Slipway or par is Bureau or par is Garage or par is Monday or par is HardwareStore):
		return false
	if ch is Soldier and (ch as Soldier).pose != "stand":
		return false
	if ch is Person:
		# Oturan ve yatan yerinde kalır (Büro'da daktilodaki Cemal "write_desk" ile sandalyesinden 30 cm kayıyordu)
		var is_ := (ch as Person).activity
		if is_.begins_with("sit") or is_ in Rig.OTURAN_IS or is_.begins_with("lie") or is_.begins_with("sleep"):
			return false
	return true


static func _is_char(n: Node) -> bool:
	return n is Person or n is Soldier or n is Hikmet or n is Chicken or n is Player


static func _meshes(tree: SceneTree) -> Array:
	var f := Engine.get_physics_frames()
	if f == _cache_frame:
		return _cache
	_cache_frame = f
	_cache = []
	var stack: Array = [tree.current_scene if tree.current_scene else tree.root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if _is_char(n):
			continue
		if n is MeshInstance3D:
			var m := n as MeshInstance3D
			if m.mesh and m.is_visible_in_tree():
				var ab := m.global_transform * m.get_aabb()
				if ab.size.x <= 9.0 and ab.size.z <= 9.0 and ab.size.y <= 8.0 and ab.size.y > 0.25:
					_cache.append([ab, m.global_transform.affine_inverse(), m.get_aabb(), m.mesh is CylinderMesh or m.mesh is SphereMesh])
		for c in n.get_children():
			stack.append(c)
	return _cache


## Karakter p noktasında dursa bir nesnenin içinde kalır mı?
static func blocked(ch: Node3D, p: Vector3) -> bool:
	var s := ch.global_transform.basis.get_scale()
	var r := 0.2 * s.x
	var h := 1.5 * s.y
	var body := AABB(p + Vector3(-r, 0.3, -r), Vector3(r * 2.0, h - 0.3, r * 2.0))
	var pts: Array[Vector3] = []
	for hy: float in [0.45, 0.8, 1.15]:
		var y := p.y + hy * s.y
		pts.append(Vector3(p.x, y, p.z))
		for k in 4:
			var a := k * PI / 2.0
			pts.append(Vector3(p.x + cos(a) * r * 0.7, y, p.z + sin(a) * r * 0.7))
	for e: Array in _meshes(ch.get_tree()):
		if not (e[0] as AABB).intersects(body):
			continue
		var inv: Transform3D = e[1]
		var la: AABB = (e[2] as AABB).grow(-0.01)
		if la.size.x <= 0.0 or la.size.y <= 0.0 or la.size.z <= 0.0:
			continue          # 2 cm'den ince levha ve bez: içine girilmez (kutunun boyu eksiye düşüp günlüğe hata yazıyordu)
		var inside := 0
		for pt in pts:
			var lp: Vector3 = inv * pt
			if not la.has_point(lp):
				continue
			if e[3]:
				var c := la.get_center()
				var dx := (lp.x - c.x) / maxf(la.size.x * 0.5, 0.001)
				var dz := (lp.z - c.z) / maxf(la.size.z * 0.5, 0.001)
				if dx * dx + dz * dz >= 1.0:
					continue
			inside += 1
			if inside >= 2:
				return true
	var space := ch.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = r * 0.8
	cap.height = maxf(h - 0.45, r * 2.0)
	q.shape = cap
	q.transform = Transform3D(Basis(), p + Vector3(0, 0.35 + cap.height * 0.5, 0))
	q.collide_with_areas = false
	q.collision_mask = 1
	for hit in space.intersect_shape(q, 8):
		var col: Node = hit["collider"]
		if col is CharacterBody3D or str(col.name).begins_with("Interact"):
			continue
		var up := col
		var own := false
		while up:
			if _is_char(up):
				own = true
				break
			up = up.get_parent()
		if not own:
			return true
	return false


## p'nin altında, başlangıç yüksekliğine yakın zemin (yoksa INF: su, boşluk, sur kenarı).
static func _ground(ch: Node3D, p: Vector3, y0: float) -> float:
	var space := ch.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -0.8, 0), 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return INF
	var y: float = (hit["position"] as Vector3).y
	if absf(y - y0) > 0.25:
		return INF
	return y


# ---------------------------------------------------------------- kişisel alan ve görünen zemin
## Hareket ettiren ve yerleştiren bütün sistemler (koşan şeritleri, onarım ekibi, düellocular, yürüyen halk, sahne
## betikleri) için ortak ölçüler: kimse bir başkasının içinden geçmesin, kimse görünen zeminin içine gömülmesin ya da
## üstünde havada kalmasın, kimse bir katının (sandık, siper, duvar) içinde durmasın. Otomatik testlerin denetçileri
## (Hud._crowd_audit, Hud._ground_audit) aynı ölçüleri kullanır.

const PUSH_CELL := 1.0
static var _crowd_frame := -1
static var _crowd_grid: Dictionary = {}


## Yere uzanmış (yatan, ölü, devrilmiş) ya da oturan: bunların yanından/üstünden geçilir, itilmez.
static func lying(p: Node3D) -> bool:
	if p.has_meta("corpse"):
		return true
	var act := str(p.get("activity")) if p.get("activity") != null else ""
	return act in ["lie", "sleep", "dead"] or absf(p.global_rotation.x) > 0.4 or absf(p.global_rotation.z) > 0.4


## Yürüyenin içinden geçmemesi gereken askerler: Soldier "persons" grubunda değil. Yalnız boşta ayakta duran (nöbetçi, konuşan)
## sayılır; halat çeken, iten, taşıyan, iş gören ya da savaşan birbirine değerek durur. Karede bir kez süzülür.
static var _asker_kare := -1
static var _asker_l: Array = []

static func askerler(tree: SceneTree) -> Array:
	var f := Engine.get_process_frames()
	if f != _asker_kare:
		_asker_kare = f
		_asker_l = []
		for n in tree.get_nodes_in_group("soldiers"):
			var s := n as Soldier
			if s == null or not s.pose in ["stand", "point"] or s.rig == null or not s.is_visible_in_tree() or s.has_meta("no_block") \
					or s.has_meta("corpse") or s.has_meta("yigilma") or s.has_meta("airborne") or absf(s.global_rotation.x) > 0.4 or absf(s.global_rotation.z) > 0.4:
				continue
			var i := s.rig.activity
			if i == "" or i.begins_with("sohbet") or i.begins_with("goge"):
				_asker_l.append(s)
	else:
		for i in range(_asker_l.size() - 1, -1, -1):
			if not is_instance_valid(_asker_l[i]):
				_asker_l.remove_at(i)
	return _asker_l


## Karede bir kez kurulan ızgara: görünen, ayaktaki kişiler (Person) ve boşta duran askerler, 1 m'lik hücrelerde.
static func _crowd(tree: SceneTree) -> Dictionary:
	var f := Engine.get_process_frames()
	if f == _crowd_frame:
		return _crowd_grid
	_crowd_frame = f
	_crowd_grid = {}
	for n in tree.get_nodes_in_group("persons") + askerler(tree):
		var p := n as Node3D
		if p == null or not p.is_visible_in_tree() or lying(p):
			continue
		var k := Vector2i(floori(p.global_position.x / PUSH_CELL), floori(p.global_position.z / PUSH_CELL))
		if _crowd_grid.has(k):
			(_crowd_grid[k] as Array).append(p)
		else:
			_crowd_grid[k] = [p]
	return _crowd_grid


## p'nin r çevresindeki hücrelerde duranlar (karede bir kurulan ızgaradan; uzaklık ayrıca ölçülmeli)
static func yakindakiler(tree: SceneTree, p: Vector3, r: float) -> Array:
	var g := _crowd(tree)
	var l: Array = []
	var x1 := floori((p.x + r) / PUSH_CELL)
	var z1 := floori((p.z + r) / PUSH_CELL)
	for x in range(floori((p.x - r) / PUSH_CELL), x1 + 1):
		for z in range(floori((p.z - r) / PUSH_CELL), z1 + 1):
			var h = g.get(Vector2i(x, z))
			if h != null:
				l.append_array(h)
	return l


## who p noktasında dursa yakınındaki (r içindeki, aynı kattaki) ayaktaki kişilerden uzaklaştıran yatay itiş.
## Her komşu (r - uzaklık) / r kadar iter; tam üst üste duranlar kimliklerinden türeyen sabit bir yöne ayrılır.
## skip: sayılmayacak kişiler (ör. düellocunun kendi rakibi değil; yüklediği yaralı).
static func push(who: Node3D, p: Vector3, r := 0.7, skip: Array = []) -> Vector3:
	if who == null or not who.is_inside_tree():
		return Vector3.ZERO
	var g := _crowd(who.get_tree())
	var out := Vector3.ZERO
	var c := Vector2i(floori(p.x / PUSH_CELL), floori(p.z / PUSH_CELL))
	var span := ceili(r / PUSH_CELL)
	for dx in range(-span, span + 1):
		for dz in range(-span, span + 1):
			var cell = g.get(c + Vector2i(dx, dz))
			if cell == null:
				continue
			for o in cell:
				if not is_instance_valid(o) or o == who or o in skip:
					continue
				var on := o as Node3D
				if who.is_ancestor_of(on) or on.is_ancestor_of(who) or not on.is_visible_in_tree():
					continue
				var op := on.global_position
				if absf(op.y - p.y) > 0.9:
					continue
				var d := Vector3(p.x - op.x, 0.0, p.z - op.z)
				var l := d.length()
				if l >= r:
					continue
				if l < 0.02:
					var a := float(who.get_instance_id() % 6283) * 0.001
					d = Vector3(sin(a), 0.0, cos(a))
					l = 0.02
				out += d / l * (r - l) / r
	return out


## from'dan to'ya atılan adım ayakta birinin (r içinde) üstüne mi bitiyor ve ona yaklaştırıyor mu. Izgara kullanmaz:
## aynı karede yürümüş olanları da görür (blocks_step'in ızgarası karenin başında kurulur; aynı karede çekilen iki
## düellocu iç içe giriyordu).
static func steps_into(who: Node3D, from: Vector3, to: Vector3, r := 0.45, skip: Array = []) -> bool:
	if who == null or not who.is_inside_tree():
		return false
	for n in who.get_tree().get_nodes_in_group("persons") + askerler(who.get_tree()):
		var o := n as Node3D
		if o == null or o == who or o in skip or not o.is_visible_in_tree() or who.is_ancestor_of(o) or o.is_ancestor_of(who) or lying(o):
			continue
		var op := o.global_position
		if absf(op.y - to.y) > 0.9:
			continue
		var dn := Vector2(to.x - op.x, to.z - op.z).length()
		if dn < r and dn < Vector2(from.x - op.x, from.z - op.z).length():
			return true
	return false


## p noktasında r yakınında ayakta biri var mı (doğma ve yerleştirme yeri seçerken). Izgara kullanmaz: aynı karede
## yerleştirilenleri de görür.
static func crowded(who: Node3D, p: Vector3, r := 0.6, skip: Array = []) -> bool:
	if who == null or not who.is_inside_tree():
		return false
	for n in who.get_tree().get_nodes_in_group("persons") + askerler(who.get_tree()):
		var o := n as Node3D
		if o == null or o == who or o in skip or not o.is_visible_in_tree() or who.is_ancestor_of(o) or o.is_ancestor_of(who) or lying(o):
			continue
		var op := o.global_position
		if absf(op.y - p.y) < 0.9 and Vector2(op.x - p.x, op.z - p.z).length() < r:
			return true
	return false


## Görünen bir katı mı: kendi görünür ağı olan (ya da "facade"/"wall"/"ground" işaretli) gövde. Görünmez sınırlar,
## konuşma alanları (Interact_*) ve karakter parçaları sayılmaz. Hud._is_visible_occluder ile aynı ölçü.
static func visible_body(n: Node) -> bool:
	if n == null or n is Area3D or String(n.name).begins_with("Interact_"):
		return false
	var q: Node = n
	while q != null:
		if q.is_queued_for_deletion() or _is_char(q):
			return false
		q = q.get_parent()
	if n.has_meta("facade") or n.has_meta("wall") or n.has_meta("ground"):
		return true
	for c in n.get_children():
		if c is GeometryInstance3D and (c as GeometryInstance3D).is_visible_in_tree():
			return true
	return false


## Üstüne basılan görünen bir yüzey mi: görünen katı (visible_body), görünen arazinin kendi çarpışması (LowPoly.solid:
## gövde arazi ağının çocuğu) ya da arazi biçimli çarpışma (yükseklik haritası, üçgen ağ: görünen arazinin aynısı).
static func standable(col: Object, shape := 0) -> bool:
	if not (col is CollisionObject3D):
		return false
	var n := col as Node
	if visible_body(n):
		return true
	var q: Node = n
	while q != null:
		if q.is_queued_for_deletion() or _is_char(q):
			return false
		q = q.get_parent()
	if n.has_meta("adim"):      # adım sesi işaretli zemin (surların ağsız toprağı ve ahşabı): dövüşen iki sur arasında yer bulamayıp uzakta duruyordu
		return true
	var par := n.get_parent()
	if par is GeometryInstance3D and (par as GeometryInstance3D).is_visible_in_tree():
		return true
	var co := col as CollisionObject3D
	var own := co.shape_find_owner(shape)
	if own < 0 or co.shape_owner_get_shape_count(own) == 0:
		return false
	var sh := co.shape_owner_get_shape(own, 0)
	return sh is HeightMapShape3D or sh is ConcavePolygonShape3D


## p'nin altındaki (p.y + up ile p.y - down arası) ilk GÖRÜNEN zeminin yüksekliği; yoksa NAN. Görünmez çarpışma
## kutuları (barikatın gizli aşaması, yalnız oyuncuyu durduran sınırlar) ve karakterler atlanır: karakter görünen
## yüzeye basar (denetçi de görünen yüzeye bakar).
static func floor_y(ctx: Node3D, p: Vector3, up := 1.0, down := 2.0, gor := false) -> float:
	if ctx == null or not ctx.is_inside_tree():
		return NAN
	var space := ctx.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, up, 0), p + Vector3(0, -down, 0), 1)
	for i in 8:
		var h := space.intersect_ray(q)
		if h.is_empty():
			return NAN
		var col: Object = h["collider"]
		if col is CollisionObject3D and not standable(col, int(h.get("shape", 0))):
			q.exclude = q.exclude + [(col as CollisionObject3D).get_rid()]
			continue
		return gorunen(col, h["position"]) if gor else (h["position"] as Vector3).y
	return NAN


## GÖRÜNEN ZEMİN: çizilen yüzeyi çarpışmasından ayrı olan katı (şehir arazisi ve üstüne serilen sokak döşemesi) bunu
## "gorunen_y" metasıyla söyler: Callable(çarpışma noktası) -> çizilen yükseklik. Yere değdiği GÖRÜLEN şey (ayak, pati, düşen
## eşya, ayak gölgesi) floor_y / floor_hit'i gor = true ile çağırır. Metası olmayan katıda sonuç aynıdır; kökler, fizik ve
## oyuncunun gözü çarpışmada kalır. GORUNEN0=1: kapalı
static var gorunen_acik := not OS.has_environment("GORUNEN0")

static func gorunen(col: Object, p: Vector3) -> float:
	return float((col.get_meta("gorunen_y") as Callable).call(p)) if gorunen_acik and col.has_meta("gorunen_y") else p.y


## G34 (GDeri ayak zemin uyumu): floor_y'nin aynı ölçüsü (yalnız görünen/basılabilir zemin, karakterler atlanır);
## [yükseklik, yüz normali] döner, zemin yoksa boş dizi. onb: çağıranın o an için tuttuğu sözlük; aynı zemine basan herkes için
## "basılır mı" bir kez sorulur (yalnız sahnenin arada değişmediği yerde verilir: çizimden önceki temas gölgesi turu)
static func floor_hit(ctx: Node3D, p: Vector3, up := 1.0, down := 2.0, gor := false, onb: Variant = null) -> Array:
	if ctx == null or not ctx.is_inside_tree():
		return []
	var space := ctx.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, up, 0), p + Vector3(0, -down, 0), 1)
	for i in 8:
		var h := space.intersect_ray(q)
		if h.is_empty():
			return []
		var col: Object = h["collider"]
		if col is CollisionObject3D and not (standable(col, int(h.get("shape", 0))) if onb == null else _basilir(onb, col, int(h.get("shape", 0)))):
			q.exclude = q.exclude + [(col as CollisionObject3D).get_rid()]
			continue
		return [gorunen(col, h["position"]) if gor else (h["position"] as Vector3).y, h["normal"]]
	return []


static func _basilir(onb: Dictionary, col: Object, shape: int) -> bool:
	var k := col.get_instance_id() ^ (shape << 40)
	if onb.has(k):
		return onb[k]
	var r := standable(col, shape)
	onb[k] = r
	return r


## Testte sürekli "içinden geçme" denetimi (v0.91): sahne betiğinin yürüttüğü karakter iki kare arasında görünen bir
## katının yüzeyinden geçerse (rafın, duvarın, sandığın içine girerse) "WALKTHRU" basılır, karakter başına bir kez.
## Gövde hizasında (1 m) önceki karenin konumundan bu karenin konumuna ışın; taşıyıcının (gemi, kayık) hareketi sayılmaz
## (yerel konum, taşıyıcının bu kareki dönüşümüyle). Hud'ın yarım saniyelik "insolid" denetimi kareler arasında katının
## içinden geçip gideni kaçırıyordu (Bölüm 8: ajanlar rafların içinden geçiyordu).
static var _wa_last := {}
static var _wa_done := {}

static func walk_audit(ch: Node3D) -> void:
	var id := ch.get_instance_id()
	var lp := ch.position
	var last: Vector3 = _wa_last.get(id, Vector3.INF)
	_wa_last[id] = lp
	if last == Vector3.INF or _wa_done.has(id):
		return
	var mv := lp - last
	if Vector2(mv.x, mv.z).length() < 0.004 or mv.length() > 1.5:
		return      # durmuş ya da ışınlanmış
	if ch.has_meta("climber") or ch.has_meta("no_audit") or ch.has_meta("corpse") or not ch.is_visible_in_tree() \
			or absf(ch.rotation.x) > 0.4 or absf(ch.rotation.z) > 0.4:
		return      # merdivende, ipte, yatarak taşınan
	var par := ch.get_parent() as Node3D
	if par == null:
		return
	# Havada yürüme (v0.99.8; sahne betiğinin yürüttüğü, "walk_float_audit" işaretli kişiler): ayağın altındaki
	# zeminden 10 cm'den yukarıda adım atan (Walker yüksekliği hedefin yüksekliğine çekerken yerden kopan) kişi
	if ch.has_meta("walk_float_audit"):
		var ex: Array[RID] = []
		for n in ch.find_children("*", "CollisionObject3D", true, false):
			ex.append((n as CollisionObject3D).get_rid())
		var gp := ch.global_position
		var q := PhysicsRayQueryParameters3D.create(gp + Vector3(0, 0.25, 0), gp - Vector3(0, 0.8, 0), 1, ex)
		var g := ch.get_world_3d().direct_space_state.intersect_ray(q)
		if not g.is_empty() and gp.y - (g["position"] as Vector3).y > 0.1:
			_wa_done[id] = true
			var sc0 := ch.get_tree().current_scene
			print("VISAUDIT float walking scene=%s who=%s at=%s gap=%.2f src=%s" % [sc0.scene_file_path.get_file() if sc0 else "",
				ch.get_meta("spk", ch.name), gp.snapped(Vector3.ONE * 0.1), gp.y - (g["position"] as Vector3).y, Hud.audit_src(ch)])
			return
	var up := Vector3(0, 1.0, 0)
	var a := par.global_transform * (last + up)
	var b := par.global_transform * (lp + up)
	var h := ch.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	if h.is_empty() or not (h["collider"] is StaticBody3D) or not visible_body(h["collider"]):
		return
	_wa_done[id] = true
	var col := h["collider"] as Node3D
	var sc := ch.get_tree().current_scene
	print("WALKTHRU scene=%s who=%s at=%s by=%s/%s pos=%s src=%s|%s" % [sc.scene_file_path.get_file() if sc else "",
		ch.get_meta("spk", ch.get_meta("speaker", ch.name)), (h["position"] as Vector3).snapped(Vector3.ONE * 0.1),
		col.get_parent().name, col.name, col.global_position.snapped(Vector3.ONE * 0.1), Hud.audit_src(ch), Hud.audit_src(col)])


## from'dan to'ya adım atan birinin gövdesi (1 m) görünen bir katının yüzeyinden geçiyor mu (walk_audit'in ölçüsü).
## Katının içinden dışarı çıkan sayılmaz (içeriden başlayan ışın o yüzeyi görmez): kenara sürtünen biri uzaklaşabilir,
## içine giremez.
static func crosses(ctx: Node3D, from: Vector3, to: Vector3) -> bool:
	if ctx == null or not ctx.is_inside_tree():
		return false
	var up := Vector3(0, 1.0, 0)
	var h := ctx.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + up, to + up, 1))
	return not h.is_empty() and h["collider"] is StaticBody3D and visible_body(h["collider"])


## p noktasında duran birinin gövdesi (diz üstünden baş altına: 0,6–1,5 m, 0,16 m yarıçap) görünen bir katının
## (sandık, siper, duvar, direk) içinde mi. Hud._crowd_audit'in "insolid" ölçüsü.
static var _caps := {}      # yarıçapa göre kapsül (yürüyenler her karede sorar: her seferinde yenisi kurulmasın)

static func in_solid(ctx: Node3D, p: Vector3, r := 0.16) -> bool:
	if ctx == null or not ctx.is_inside_tree():
		return false
	var cap: CapsuleShape3D = _caps.get(r)
	if cap == null:
		cap = CapsuleShape3D.new()
		cap.radius = r
		cap.height = 0.9
		_caps[r] = cap
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = Transform3D(Basis(), p + Vector3(0, 1.05, 0))
	q.collision_mask = 1
	for h in ctx.get_world_3d().direct_space_state.intersect_shape(q, 8):
		var col = h["collider"]
		if col is StaticBody3D and visible_body(col):
			return true
	return false


## Gövde kapsülünün (in_solid'in aynısı) görünen katılara en derin girişi (m); katıda değilse 0. Değen birinin adımı
## girişi artırıyor mu diye bakılır: "zaten katıdaysa serbest" kuralı duvara değeni adım adım içine yürütüyordu.
static func solid_depth(ctx: Node3D, p: Vector3, r := 0.16) -> float:
	if ctx == null or not ctx.is_inside_tree():
		return 0.0
	var cap: CapsuleShape3D = _caps.get(r)
	if cap == null:
		cap = CapsuleShape3D.new()
		cap.radius = r
		cap.height = 0.9
		_caps[r] = cap
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = Transform3D(Basis(), p + Vector3(0, 1.05, 0))
	q.collision_mask = 1
	var space := ctx.get_world_3d().direct_space_state
	var ex: Array[RID] = []
	var var_mi := false
	for h in space.intersect_shape(q, 8):
		var col = h["collider"]
		if col is StaticBody3D and visible_body(col):
			var_mi = true
		elif col is CollisionObject3D:
			ex.append((col as CollisionObject3D).get_rid())
	if not var_mi:
		return 0.0
	q.exclude = ex
	var d := 0.0
	var pts := space.collide_shape(q, 16)
	for i in range(0, pts.size() - 1, 2):
		d = maxf(d, (pts[i] - pts[i + 1]).length())
	return maxf(d, 0.001)


## Görünen ama çarpışmasız bir eşyanın (güverte tahtası, araba tablası, iskele kalası, sandık) tam üstünde mi duruyor:
## ayağın 4 cm altı bir görünür ağın (kendi ekseninde) kutusunun içinde, 25 cm üstü dışında. Karakterler sayılmaz.
## Önbellek anahtarı fizik karesi + işlem karesi + sahne: sahne değişimi aynı fizik karesinde olur (change_scene, karenin
## sonunda yeni sahne kurulur); yalnız fizik karesine bağlı önbellek ESKİ sahnenin ağlarıyla kalıp yeni sahnenin ilk
## denetiminde görünen döşemeyi bulamıyordu (12=next → 17 sandalyedeki Napolyon VISAUDIT float, CI)
static var _stand_frame := -1
static var _stand_pframe := -1
static var _stand_scene := 0
static var _stand: Array = []    # [AABB global, Transform3D inverse, AABB yerel]

static func on_mesh(ch: Node3D, p: Vector3) -> bool:
	var tree := ch.get_tree()
	if tree == null:
		return false
	var f := Engine.get_physics_frames()
	var pf := Engine.get_process_frames()
	var kok: Node = tree.current_scene if tree.current_scene else tree.root
	if f != _stand_frame or pf != _stand_pframe or kok.get_instance_id() != _stand_scene:
		if _hazir_ag_ustunde(kok, p):
			return true
		_stand_frame = f
		_stand_pframe = pf
		_stand_scene = kok.get_instance_id()
		_stand = []
		var stack: Array = [kok]
		while stack.size() > 0:
			var n: Node = stack.pop_back()
			if _is_char(n) or (n is Node3D and not (n as Node3D).visible):
				continue
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				var m := n as MeshInstance3D
				var ab := m.global_transform * m.get_aabb()
				if ab.size.x <= 40.0 and ab.size.z <= 40.0:
					_stand.append([ab, m.global_transform.affine_inverse(), m.get_aabb().grow(0.02)])
			for c in n.get_children():
				stack.append(c)
	var lo := p + Vector3(0, -0.04, 0)
	var hi := p + Vector3(0, 0.25, 0)
	for e: Array in _stand:
		var ab: AABB = e[0]
		if p.x < ab.position.x or p.x > ab.end.x or p.z < ab.position.z or p.z > ab.end.z or lo.y > ab.end.y or lo.y < ab.position.y:
			continue
		var inv: Transform3D = e[1]
		var la: AABB = e[2]
		if la.has_point(inv * lo) and not la.has_point(inv * hi):
			return true
	return false


## on_mesh'in kısa yolu: görünen ağ zemini aramasının hazır ızgarasındaki (_mz_*) adaylar aynı sınamadan geçer. Yalnız "evet"
## kesindir (aday tam taramanın da listesine girerdi: atalarında kişi ve gizli düğüm yok); bulunamazsa bütün ağaç taranır.
static func _hazir_ag_ustunde(kok: Node, p: Vector3) -> bool:
	if _mz_list.is_empty() or _mz_sc != kok:
		return false
	var lo := p + Vector3(0, -0.04, 0)
	var hi := p + Vector3(0, 0.25, 0)
	for kume: Array in [_mz_idx.get(Vector2i(floori(p.x / _MZ_IDX), floori(p.z / _MZ_IDX)), _MZ_YOK),
			_mz_idx_b.get(Vector2i(floori(p.x / 16.0), floori(p.z / 16.0)), _MZ_YOK), _mz_buyuk]:
		for ei: int in kume:
			var o = _mz_list[ei][1]
			if o == null or not is_instance_valid(o):
				continue
			var m := o as MeshInstance3D
			if m == null or m.mesh == null or not m.is_inside_tree():
				continue
			var gt := m.global_transform
			var yer := m.get_aabb()
			var ab := gt * yer
			if ab.size.x > 40.0 or ab.size.z > 40.0 or p.x < ab.position.x or p.x > ab.end.x or p.z < ab.position.z or p.z > ab.end.z \
					or lo.y > ab.end.y or lo.y < ab.position.y:
				continue
			var inv := gt.affine_inverse()
			var la := yer.grow(0.02)
			if not la.has_point(inv * lo) or la.has_point(inv * hi):
				continue
			var n: Node = m
			while n != null and not _is_char(n) and not (n is Node3D and not (n as Node3D).visible):
				if n == kok:
					return true
				n = n.get_parent()
	return false


## y yüksekliğindeki zemin, ayağın (p) üstünde: ayak zeminin İÇİNDE mi (gömülü), yoksa alçak bir tablanın, kirişin
## ALTINDA mı duruyor. Ayaktan yukarı ışın o yüzeyin altına çarpıyorsa altındadır (gömülü değil).
static func under(ch: Node3D, p: Vector3, y: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.03, 0), Vector3(p.x, y - 0.01, p.z), 1)
	q.hit_back_faces = false
	for i in 4:
		var h := ch.get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			return false
		var col: Object = h["collider"]
		if col is CollisionObject3D and not standable(col, int(h.get("shape", 0))):
			q.exclude = q.exclude + [(col as CollisionObject3D).get_rid()]
			continue
		return true
	return false


## Ayakta duran karakterin görünen zemine göre doğru yüksekliği; düzeltme gerekmiyorsa NAN. Ayak zemine gömülüyse
## (en çok 0,9 m) zemine çıkar; zeminin üstünde havadaysa (en çok 0,8 m) iner, ama görünen bir eşyanın üstünde
## duruyorsa inmez. Daha büyük farklar kasıtlı sayılır (sur üstü, merdiven) ya da denetçiye kalır.
static func settle_y(ch: Node3D) -> float:
	if ch == null or not ch.is_inside_tree():
		return NAN
	var p := ch.global_position
	var y := floor_y(ch, p, 0.9, 0.8)
	if is_nan(y) or absf(y - p.y) < 0.05:
		return NAN
	if y > p.y and under(ch, p, y):
		return NAN
	# "no_unclip" ile bilerek yüksek bir yere konmuş kişi (14: sandalyenin üstündeki Napolyon) yere indirilmez: kökü zemine
	# iniyor, ayakları oturağa çekilip bacakları çaprazlanıyordu
	if y < p.y - 0.3 and ch.has_meta("no_unclip"):
		return NAN
	if y < p.y and on_mesh(ch, p):
		return NAN
	return y


## Yere oturtulabilir mi: ayakta, görünür, bir binekte ya da taşınmıyor, kendi yüksekliğini yöneten bir sistemde değil.
## "climber" (merdiven, mazgal, ip), "no_ground" (kasıtlı havada: patlamanın donmuş karesi), "hologram", "corpse",
## oturan/yatan/kürek çeken/yüzen/uçan, yatırılmış (devrilen, taşınan) ve iskeleti kilitli (elle oynatılan) olanlar dışarıda.
static func keep_ok(ch: Node3D) -> bool:
	if not ch.is_visible_in_tree() or ch.has_meta("climber") or ch.has_meta("no_ground") or ch.has_meta("hologram") \
			or ch.has_meta("corpse") or ch.has_meta("cameo"):
		return false
	var act := str(ch.get("activity")) if ch.get("activity") != null else ""
	if act.begins_with("sit") or act.begins_with("climb") or act in ["row", "lie", "sleep", "dead", "ride", "swim", "fly", "hover", "fall"]:
		return false
	if ch is Soldier and (ch as Soldier).pose != "stand":
		return false
	if absf(ch.global_rotation.x) > 0.3 or absf(ch.global_rotation.z) > 0.3:
		return false
	var rg = ch.get("rig")
	if rg is Rig and (rg as Rig).lock > 0:
		return false
	var q: Node = ch.get_parent()
	while q != null:
		if q is Horse or q is Player or q is Duelist or _is_char(q):
			return false
		q = q.get_parent()
	return true


## Durunca yere otur (Person ve Soldier _process'inden çağrılır): karakter 0,25 sn kıpırdamadıysa ve bu yerde henüz
## oturtulmadıysa ayağını görünen zemine indirir/çıkarır. Sahne betiklerinin elle verdiği yükseklikler (moloz yamacı,
## sur yolu, iskele) böylece görünen yüzeyle eşleşir; yürüyen, taşınan, tween'le hareket eden karışmaz (durmasını bekler).
static func rest_settle(ch: Node3D, st: Dictionary, delta: float) -> void:
	var t: float = st.get("t", randf() * 0.25) - delta
	if t > 0.0:
		st["t"] = t
		return
	st["t"] = 0.25
	var gp := ch.global_position
	var last: Vector3 = st.get("p", Vector3.INF)
	st["p"] = gp
	if last == Vector3.INF or last.distance_squared_to(gp) > 0.0001:
		st["done"] = false
		return
	if st.get("done", false):
		# Durduğu yerin zemini sonradan değişebilir (barikat aşaması kuruldu, kalas kaldırıldı): ara sıra yeniden bakar
		var rc: float = st.get("rc", 0.0) - 0.25
		st["rc"] = rc
		if rc > 0.0:
			return
		st["rc"] = 1.5
		var fy := floor_y(ch, gp, 0.9, 0.8)
		var was: float = st.get("fy", NAN)
		if is_nan(fy) == is_nan(was) and (is_nan(fy) or absf(fy - was) < 0.05):
			return
		st.erase("undo")
	st["done"] = true
	st["rc"] = 1.5
	st["fy"] = floor_y(ch, gp, 0.9, 0.8)
	# Kendi yüksekliğini her karede yeniden yazan bir sistem (ör. bekleyen şehir halkı) düzeltmeyi geri aldıysa
	# bir daha denenmez (iki yükseklik arasında titremesin)
	var undo: Vector3 = st.get("undo", Vector3.INF)
	if undo != Vector3.INF and undo.distance_squared_to(gp) < 0.0001:
		return
	if not keep_ok(ch):
		return
	var y := settle_y(ch)
	if not is_nan(y):
		st["undo"] = gp
		ch.global_position.y = y
		st["p"] = ch.global_position
		st["fy"] = floor_y(ch, ch.global_position, 0.9, 0.8)


## Biri takip eden ya da betikle yürütülen biri için bir adım (d): varılacak yer görünen bir katının (kuyu, sandık,
## araba, duvar) içindeyse adım ±40°, ±80° döndürülerek denenir; hiçbiri açık değilse yerinde kalır. Zaten bir katının
## içindeyse adım olduğu gibi atılır (çıkabilsin). Döner: uygulanacak yer değiştirme.
static func free_step(ch: Node3D, d: Vector3) -> Vector3:
	var p := ch.global_position
	if d.length_squared() < 1e-8 or in_solid(ch, p, 0.2):
		return d
	for a: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var m := d.rotated(Vector3.UP, a)
		if not in_solid(ch, p + m, 0.22):
			return m
	return Vector3.ZERO


## Konuşanla oyuncunun arasında duran (düellocu, asker, yürüyen) yana çekilir: from'dan her hedefe uzanan çizgiye yatayda
## 1 m'den yakın olan, görünen zeminde, katısız ve boş bir yere konur (1,3 m; o yan doluysa öbür yan). keep: dokunulmaz;
## ölüler (yerde yatan) çekilmez. Düellocunun gövdesi her karede kendi düğümüne döndüğünden düğümü taşınır.
## Dövüşten sonra boşta kalan dost düellocu hareket etmediği an (yerde sendeliyken) yan çekilmesini kaçırabiliyordu.
## sn > 0: birden yer değiştirmez, bu sürede yana yürür (oyuncu ona bakarken).
static func clear_line(root: Node, from: Vector3, targets: Array, keep: Array = [], sn := 0.0) -> void:
	var done := {}
	for n in root.get_tree().get_nodes_in_group("npc") + root.find_children("*", "Person", true, false) + root.find_children("*", "Soldier", true, false):
		var p := n as Node3D
		if p == null or p in targets or p in keep or not p.visible or p.has_meta("corpse"):
			continue
		if p.get_parent() is Duelist:
			p = p.get_parent()
		if done.has(p) or p in keep:
			continue
		done[p] = true
		for t: Node3D in targets:
			var q := Geometry3D.get_closest_point_to_segment(p.global_position, from, t.global_position)
			var off := Vector2(p.global_position.x - q.x, p.global_position.z - q.z)
			# Bakana 0,6 m'den yakın olan eskiden hiç çekilmiyordu; çizgi boyunca bakanın ÖNÜNDEYSE (ileri bileşen > 0) o da
			# çekilir. 31o =late: derviş oyuncunun 0,28 m önünde azabın başını kapatıyordu (tam paket VISAUDIT personhidden
			# D31O_AZ_03; denetim çizginin %8'inden ötesine bakar). Arkada ya da yanda duran yine çekilmez.
			var ileri := Vector2(p.global_position.x - from.x, p.global_position.z - from.z).dot(Vector2(t.global_position.x - from.x, t.global_position.z - from.z))
			if off.length() < 1.0 and (p.global_position.distance_to(from) > 0.6 or (ileri > 0.0 and off.length() < 0.5)):
				# Tam çizginin üstünde duran için "yan" çizgiye dik olmalı (eskiden sabit (1, 0): çizgi x yönündeyse
				# yan çekilme çizgi boyunca oluyor, kişi görüşün önünde kalıyordu; 26 hold_lose personhidden)
				var side := off.normalized() if off.length() > 0.05 else Vector2(-(t.global_position.z - from.z), t.global_position.x - from.x).normalized()
				if side.is_zero_approx():
					side = Vector2(1, 0)
				for sg: float in [1.0, -1.0]:
					var c := p.global_position + Vector3(side.x, 0, side.y) * sg * (1.3 - off.length() if sg > 0.0 else 1.3 + off.length())
					var fy := floor_y(p, c, 1.0, 1.2)
					if is_nan(fy):
						continue
					c.y = fy
					if in_solid(p, c) or crowded(p, c, 0.55):
						continue
					if sn > 0.0:
						p.create_tween().tween_property(p, "global_position", c, sn).set_trans(Tween.TRANS_SINE)
					else:
						p.global_position = c
					break


## Ayakta biri başkasının içinde (r'den yakın) duruyorsa en yakın boş, görünen zeminli, katısız noktaya kayar (en çok
## 1,4 m; zemin 0,5 m'den fazla değişmez). Kalabalık kuran ve yerinde donduran sistemler (siper alan koşanlar, sıraya
## dizilen halk) için. Yer bulunamazsa kalır. Döner: artık kimsenin içinde değil mi.
static func spread(who: Node3D, r := 0.6) -> bool:
	if who == null or not who.is_inside_tree():
		return false
	var p := who.global_position
	if not crowded(who, p, r):
		return true
	var a0 := float(who.get_instance_id() % 628) * 0.01
	for ring: float in [0.35, 0.6, 0.9, 1.15, 1.4]:
		for k in 8:
			var a := a0 + k * TAU / 8.0
			var c := p + Vector3(sin(a), 0, cos(a)) * ring
			var fy := floor_y(who, c, 0.6, 0.8)
			if is_nan(fy) or absf(fy - p.y) > 0.5:
				continue
			c.y = fy
			if not crowded(who, c, r) and not in_solid(who, c):
				who.global_position = c
				return true
	return false


## from'dan to'ya atılan adım ayakta birinin içine (r'den yakına) mı giriyor: yalnız yaklaşan adımlar sayılır (iç içe
## kalmış olan uzaklaşabilsin). Yürüten sistemlerin (düellocu, takip eden) son denetimi; ızgara karede bir kurulur.
static func blocks_step(who: Node3D, from: Vector3, to: Vector3, r := 0.5, skip: Array = []) -> bool:
	if who == null or not who.is_inside_tree():
		return false
	var g := _crowd(who.get_tree())
	var c := Vector2i(floori(to.x / PUSH_CELL), floori(to.z / PUSH_CELL))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var cell = g.get(c + Vector2i(dx, dz))
			if cell == null:
				continue
			for o in cell:
				if not is_instance_valid(o) or o == who or o in skip:
					continue
				var on := o as Node3D
				if who.is_ancestor_of(on) or on.is_ancestor_of(who) or not on.is_visible_in_tree():
					continue
				var op := on.global_position
				if absf(op.y - to.y) > 0.9:
					continue
				var dn := Vector2(to.x - op.x, to.z - op.z).length()
				if dn < r and dn < Vector2(from.x - op.x, from.z - op.z).length():
					return true
	return false


## G34b GÖRÜNEN AĞIN ZEMİNİ (AYAKKAYMA ve GDeri ayakları): p'nin altında (p.y + up ile p.y - down arası) GÖRÜNEN bir ağın
## en yüksek yüzeyi; yoksa NAN. Çarpışması olmayan görünen döşemeler (26'da hendeğin üstündeki tahta köprü, sur yolu
## ağları) için: kişi köprüde yürüyor, çarpışma ışını köprüyü görmeyip 0,8–0,9 m aşağıdaki hendek dolgusunu buluyordu.
## Ağ üçgenleri ağ başına bir kez önbelleğe alınır (yerel xz ızgarası, ağın boyuna göre hücre); aday ağ listesi 10 sn'de bir (G34c: artımlı)
## tazelenir (find_children; ilk sürümde her saniye betikle ağaç taranıyor, büyük ağın ızgarası 2. bölümün açılışını 9 sn
## takıyordu: YUKLEMEAUDIT_KESIN).
## Pahalı: yalnız çarpışma ışınının sonucu şüpheliyken (ayak havada görünürken) çağrılır.
static var _mz_t := -1000000
static var _mz_sc: Node = null
static var _mz_list: Array = []      # [AABB küresel, MeshInstance3D, yer, ağın kimliği]; BELLEK44: ağın kendisi tutulmaz (bölüm bitince bütün ağları sonraki bölüm yüklenirken bellekte kalıyordu)
static var _mz_idx := {}             # Vector2i (8 m hücre) → _mz_list sıraları
static var _mz_buyuk: Array = []
static var _mz_idx_b := {}           # G34c: büyük ağlar, 16 m hücre
static var _mz_ids := {}             # G34c: ağın kimliği → _mz_list sırası (artımlı tazeleme)
static var _mz_bos := 0
static var mz_son: Node = null      # son sorguda en yüksek yüzeyi veren ağ (tanı)
static var mz_say := [0, 0, 0, 0, 0]      # G34c ölçüm: sınanan ağ, üçgen, aday (AYAK34PROF)
static var _mz_grid := {}            # mesh RID → {"f": PackedVector3Array, "g": {Vector2i: PackedInt32Array}}
const _MZ_HUCRE := 1.0
## G34c: aday ağ ızgarası 2 m (8 m'de 26'da sorgu başına ~180 aday ağın kutusu betikle sınanıyordu: sorgu 150 µs)
const _MZ_IDX := 2.0
const _MZ_UCGEN_EN := 20000
const _MZ_YOK: Array = []

## Aday ağ listesinin tazelenmesi KARELERE BÖLÜNÜR: 10 sn'de bir bütün sahne tek karede taranıyordu (26'da 30–40 ms'lik takılma).
## Karede _MZ_DILIM düğüm gezilir. Bilinen ağ (kimliği ve dönüşümü aynı) atlanır; yeni ya da yer değiştirmiş ağ sona eklenir (eski
## kaydı boşaltılır); kayıp ağlar tur bitince silinir; boş kayıt çoğalınca (yarıdan çok) baştan kurulur. 30 sn'lik aralık denendi:
## 26'da yükselen dolgunun yeni ağları geç girip hendek dibindeki askerlerin ayakları dolgunun içinde kalıyordu.
const _MZ_DILIM := 260
static var _mz_yigin: Array = []
static var _mz_gorulen := {}
static var _mz_kare := -1

static func _mz_tara(kota: int) -> void:
	var t_l := Time.get_ticks_usec()
	_mz_kare = Engine.get_process_frames()
	while kota > 0 and not _mz_yigin.is_empty():
		kota -= 1
		var n = _mz_yigin.pop_back()
		if not is_instance_valid(n) or not (n as Node).is_inside_tree() or _is_char(n):
			continue
		_mz_yigin.append_array((n as Node).get_children())
		var m := n as MeshInstance3D
		if m == null or m.mesh == null:
			continue
		var id := m.get_instance_id()
		var gt := m.global_transform
		if _mz_ids.has(id):
			var li: int = _mz_ids[id]
			if (_mz_list[li][2] as Transform3D).is_equal_approx(gt) and _mz_list[li][3] == m.mesh.get_instance_id():
				_mz_gorulen[id] = true
				continue
			_mz_list[li] = [AABB(), null, Transform3D(), null]
			_mz_ids.erase(id)
			_mz_bos += 1
		if not m.is_visible_in_tree():
			continue
		_mz_gorulen[id] = true
		_mz_ids[id] = _mz_list.size()
		_mz_list.append([gt * m.get_aabb(), m, gt, m.mesh.get_instance_id()])
		_mz_dizinle(_mz_list.size() - 1)
	if _mz_yigin.is_empty():
		# Tur bitti: ağaçtan çıkmış ağların kayıtları boşalır
		for id in _mz_ids.keys():
			if not _mz_gorulen.has(id):
				_mz_list[_mz_ids[id]] = [AABB(), null, Transform3D(), null]
				_mz_ids.erase(id)
				_mz_bos += 1
		_mz_gorulen = {}
		if _mz_bos > _mz_list.size() / 2 and _mz_bos > 50:
			var eski := _mz_list.duplicate()
			_mz_list.clear()
			_mz_ids.clear()
			_mz_idx.clear()
			_mz_idx_b.clear()
			_mz_buyuk.clear()
			_mz_bos = 0
			for e: Array in eski:
				if e[1] != null and is_instance_valid(e[1]):
					_mz_ids[(e[1] as Object).get_instance_id()] = _mz_list.size()
					_mz_list.append(e)
					_mz_dizinle(_mz_list.size() - 1)
	var us := Time.get_ticks_usec() - t_l
	mz_say[3] += us
	if OS.get_environment("AYAK34PROF") == "1":
		print("MZ_LISTE us=%d liste=%d bos=%d buyuk=%d kalan=%d" % [us, _mz_list.size(), _mz_bos, _mz_buyuk.size(), _mz_yigin.size()])


## Sahnenin ilk listesi: tek seferde
static func _mz_bastan(sc: Node, now: int) -> void:
	_mz_sc = sc
	_mz_grid.clear()
	_mz_list.clear()
	_mz_ids.clear()
	_mz_idx.clear()
	_mz_idx_b.clear()
	_mz_buyuk.clear()
	_mz_bos = 0
	_mz_t = now
	_mz_yigin = [sc]
	_mz_gorulen = {}
	_mz_tara(1 << 30)


## PERDE ALTINDA (28 Aralık): liste ilk soruda kuruluyordu; 30o'da ilk soran kişi (Nihat) oyunun 4. saniyesinde geliyor, 260 ms'lik takılma
## oyuncunun önünde oluyordu. Bölüm açılırken çağrılır (onden_liste.gd): liste kurulur, sahnedeki kişilerin altındaki ağların üçgen
## ızgaraları da hazırlanır (en çok sure ms). İlk gerçek soruda liste hemen, karelere bölünmüş olarak tazelenir: arada konan zemin kaçmaz
static func mz_onden(sahne: Node, sure := 250) -> void:
	if sahne == null or OS.has_environment("MZONDEN0"):
		return
	var t0 := Time.get_ticks_msec()
	_mz_bastan(sahne, t0 - 10001)
	var n := 0
	for k: Node in sahne.get_tree().get_nodes_in_group("persons") + sahne.get_tree().get_nodes_in_group("soldiers"):
		if Time.get_ticks_msec() - t0 > sure:
			break
		if k is Node3D and sahne.is_ancestor_of(k):
			mesh_floor_y(k, (k as Node3D).global_position, 0.7, 1.3)
			n += 1
	_mz_yigin = []
	_mz_gorulen = {}
	_mz_t = t0 - 10001
	if LoadingScreen.olcum_kipi():
		print("MZ_ONDEN ms=%d ag=%d kisi=%d" % [Time.get_ticks_msec() - t0, _mz_list.size(), n])


static func mesh_floor_y(ctx: Node3D, p: Vector3, up := 0.6, down := 1.2) -> float:
	if ctx == null or not ctx.is_inside_tree():
		return NAN
	var tree := ctx.get_tree()
	var sc: Node = tree.current_scene if tree.current_scene else tree.root
	var now := Time.get_ticks_msec()
	if sc != _mz_sc:
		_mz_bastan(sc, now)
	elif _mz_yigin.is_empty() and now - _mz_t > 10000:
		_mz_t = now
		_mz_yigin = [sc]
		_mz_gorulen = {}
	if not _mz_yigin.is_empty() and Engine.get_process_frames() != _mz_kare:
		_mz_tara(_MZ_DILIM)
	var best := NAN
	var lo := p.y - down
	var hi := p.y + up
	# Üç aday listesi sırayla gezilir (tek listede birleştirilince her sorguda kopyalanıyordu)
	for kume: Array in [_mz_idx.get(Vector2i(floori(p.x / _MZ_IDX), floori(p.z / _MZ_IDX)), _MZ_YOK),
			_mz_idx_b.get(Vector2i(floori(p.x / 16.0), floori(p.z / 16.0)), _MZ_YOK), _mz_buyuk]:
		mz_say[2] += kume.size()
		for ei: int in kume:
			var e: Array = _mz_list[ei]
			if e[1] == null or not is_instance_valid(e[1]):
				continue
			var m := e[1] as MeshInstance3D
			if m == null or not m.is_inside_tree():
				continue
			# G34c: liste 30 sn'de bir tazelendiği için yer değiştiren (26'da yükselen hendek dolgusu) ya da ağı değişen
			# kaydın kutusu burada tazelenir (yatay ızgara hücresi eski kalabilir; dolgu dikeyde yükseliyor)
			var gt := m.global_transform
			if m.mesh == null:
				continue
			if not (e[2] as Transform3D).is_equal_approx(gt) or e[3] != m.mesh.get_instance_id():
				e[0] = gt * m.get_aabb()
				e[2] = gt
				e[3] = m.mesh.get_instance_id()
			var ab: AABB = e[0]
			if p.x < ab.position.x or p.x > ab.end.x or p.z < ab.position.z or p.z > ab.end.z or ab.end.y < lo or ab.position.y > hi:
				continue
			if m == null or not m.is_inside_tree() or not m.is_visible_in_tree() or absf(m.global_transform.basis.determinant()) < 1e-6:
				continue
			var gr := _mz_izgara(m.mesh)
			if gr.is_empty():
				continue
			var inv := m.global_transform.affine_inverse()
			var a := inv * Vector3(p.x, hi, p.z)
			var b := inv * Vector3(p.x, lo, p.z)
			var faces: PackedVector3Array = gr["f"]
			var g: Dictionary = gr["g"]
			var hc: float = gr["h"]
			# G34c: hücre listeleri kopyalanmadan (büyük üçgen listesi her sorguda kopyalanıyordu) ve ışının iki ucu aynı
			# hücredeyse bir kez (çoğunlukla aynı: üçgenler iki kez sınanıyordu)
			var h0 := Vector2i(floori(a.x / hc), floori(a.z / hc))
			var h1 := Vector2i(floori(b.x / hc), floori(b.z / hc))
			var listeler: Array = [gr["b"]]
			if g.has(h0):
				listeler.append(g[h0])
			if h1 != h0 and g.has(h1):
				listeler.append(g[h1])
			mz_say[0] += 1
			for liste: Array in listeler:
				mz_say[1] += liste.size()
				for ti: int in liste:
					var hit = Geometry3D.segment_intersects_triangle(a, b, faces[ti * 3], faces[ti * 3 + 1], faces[ti * 3 + 2])
					if hit == null:
						continue
					var y := (m.global_transform * (hit as Vector3)).y
					if y < lo - 0.01 or y > hi + 0.01:
						continue
					if is_nan(best) or y > best:
						best = y
						mz_son = m
	return best


## Liste kaydını yatay ızgaralara ekler: 2 m (küçük ağ), 16 m (büyük ağ), çok büyük olan her sorguda
static func _mz_dizinle(i: int) -> void:
	var ab: AABB = _mz_list[i][0]
	var x0 := floori(ab.position.x / _MZ_IDX)
	var x1 := floori(ab.end.x / _MZ_IDX)
	var z0 := floori(ab.position.z / _MZ_IDX)
	var z1 := floori(ab.end.z / _MZ_IDX)
	if (x1 - x0 + 1) * (z1 - z0 + 1) > 400:
		var bx0 := floori(ab.position.x / 16.0)
		var bx1 := floori(ab.end.x / 16.0)
		var bz0 := floori(ab.position.z / 16.0)
		var bz1 := floori(ab.end.z / 16.0)
		if (bx1 - bx0 + 1) * (bz1 - bz0 + 1) > 1600:
			_mz_buyuk.append(i)
			return
		for x in range(bx0, bx1 + 1):
			for z in range(bz0, bz1 + 1):
				var kb := Vector2i(x, z)
				if not _mz_idx_b.has(kb):
					_mz_idx_b[kb] = []
				(_mz_idx_b[kb] as Array).append(i)
		return
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var k := Vector2i(x, z)
			if not _mz_idx.has(k):
				_mz_idx[k] = []
			(_mz_idx[k] as Array).append(i)


## Ağın üçgen sayısı, köşelerini okumadan (hazır şekillerde bilinmez: 0)
static func ucgen_say(mesh: Mesh) -> int:
	var a := mesh as ArrayMesh
	if a == null:
		return 0
	var n := 0
	for i in a.get_surface_count():
		if a.surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLES:
			n += a.surface_get_array_index_len(i) if a.surface_get_format(i) & Mesh.ARRAY_FORMAT_INDEX else a.surface_get_array_len(i)
	return n / 3


static func _mz_izgara(mesh: Mesh) -> Dictionary:
	var rid := mesh.get_rid()
	if _mz_grid.has(rid):
		return _mz_grid[rid]
	var r := {}
	var t_kur := Time.get_ticks_usec()
	var faces := mesh.get_faces() if ucgen_say(mesh) <= _MZ_UCGEN_EN else PackedVector3Array()      # büyük ağ okunmadan elenir (okuması ~27 ms'di)
	if faces.size() / 3 > _MZ_UCGEN_EN:
		faces = PackedVector3Array()
	if faces.size() > 0:
		# Hücre boyu ağın boyuna göre (en çok ~48×48 hücre); 64'ten çok hücreye yayılan üçgen ayrı listede (her sorguda)
		var ab := mesh.get_aabb()
		var hc := maxf(_MZ_HUCRE, maxf(ab.size.x, ab.size.z) / 48.0)
		var g := {}
		var buyuk: Array = []
		for t in faces.size() / 3:
			var a := faces[t * 3]
			var b := faces[t * 3 + 1]
			var c := faces[t * 3 + 2]
			# Dikey yüzler (duvar) zemin değildir
			var n := (b - a).cross(c - a)
			if n.length() < 1e-9 or absf(n.normalized().y) < 0.35:
				continue
			var x0 := floori(minf(a.x, minf(b.x, c.x)) / hc)
			var x1 := floori(maxf(a.x, maxf(b.x, c.x)) / hc)
			var z0 := floori(minf(a.z, minf(b.z, c.z)) / hc)
			var z1 := floori(maxf(a.z, maxf(b.z, c.z)) / hc)
			if (x1 - x0 + 1) * (z1 - z0 + 1) > 64:
				buyuk.append(t)
				continue
			for x in range(x0, x1 + 1):
				for z in range(z0, z1 + 1):
					var k := Vector2i(x, z)
					if not g.has(k):
						g[k] = []
					(g[k] as Array).append(t)
		r = {"f": faces, "g": g, "h": hc, "b": buyuk}
	_mz_grid[rid] = r
	mz_say[3] += Time.get_ticks_usec() - t_kur
	mz_say[4] += 1
	if OS.get_environment("AYAK34PROF") == "1" and Time.get_ticks_usec() - t_kur > 3000:
		print("MZ_KUR %s ucgen=%d us=%d" % [mesh.resource_name if mesh.resource_name != "" else mesh.resource_path, faces.size() / 3, Time.get_ticks_usec() - t_kur])
	return r

extends Node
## GİRİŞİM DENETİMİ (yalnız bot koşusunda, hud.gd kurar): görünen kişilerin kemik çizgileri görünen bir ağın içinden
## geçiyor mu. Çarpışma gövdesine değil ÇİZİLEN üçgenlere bakar: çarpışması olmayan tepsi, masa, sancak, perde de
## yakalanır; duruşa da (oturan, eğilen) uyar. İki kişinin gövdesi iç içe mi, giyinmemiş eski bebek perde açıkken
## görünüyor mu, ona da bakar. Satırlar: "GIRISIM esya|kisi|bebek …". GIRISIM=0 kapatır. Testi düşürmez.

const GDeri := preload("res://scripts/npc/g_deri.gd")
const ARA := 0.8              # denetim aralığı (sn)
const KISI_BASI := 30         # her denetimde bakılan en çok kişi (sırayla)
const MENZIL := 26.0

var hud: Node
var gozlem := Callable()        # (GDeri, parça, ağ, içeride kalan m, nokta): her isabet (el_denet.gd süreyi ölçer)
var _t := 0.0
var _tarama := 99
var _izgara := {}             # Vector2i (2 m) → [mi…]
var _buyuk: Array = []
var _uc := {}                 # Mesh kimliği → ConcavePolygonShape3D (ya da null)
var _uzay: RID                # yalnız ölçü için ayrı fizik uzayı: ağ kendi yerel uzayında durur, ışın yerele çevrilir
var _govde: RID
var _bos := SphereShape3D.new()      # ilk şekil (kaynağı yaşasın; yoksa gövdenin şekil yeri silinir)
var _sayac := [0, 0, 0, 0]          # denetim, kişi, kutusu değen ağ, isabet (GIRISIMDBG=1)
var _once := {}
var _soylendi := {}
var _sira := 0
var _bebek := {}
var _kare_yeri := OS.get_environment("GIRISIMKARE")      # klasör: her bulgunun yakın karesi (pencereli koşu ister)
var _kare_no := 0
var _kuyruk: Array = []
var _sv: SubViewport
var _yerler := {}             # kişi → [yer, denetim no, durgun]


func _process(dt: float) -> void:
	_bebek_bak()
	if not _kuyruk.is_empty() and (_sv == null or not _sv.has_meta("mesgul")):
		_kare_cek(_kuyruk.pop_front())
	_t += dt
	if _t < ARA:
		return
	_t = 0.0
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if pl == null or not (pl is Node3D) or not (pl as Node3D).is_inside_tree() or not _acik():
		return
	_tarama += 1
	if _tarama >= 4:
		_tarama = 0
		_tara(sc, (pl as Node3D).global_position)
	var goz: Vector3 = (pl as Node3D).global_position
	var ks: Array = []
	for g in GDeri._hepsi:
		if is_instance_valid(g) and g.model != null and is_instance_valid(g.kisi) and g.skel != null and _gorunur(g.kisi) \
				and (g.kisi as Node3D).global_position.distance_to(goz) < MENZIL and not (g.kisi as Node3D).has_meta("corpse"):
			ks.append(g)
	_sayac[0] += 1
	_sayac[1] += ks.size()
	if OS.get_environment("GIRISIMDBG") != "":
		print("GIRISIMDBG denetim=%d kisi=%d ag=%d isabet=%d" % _sayac, " hepsi=", GDeri._hepsi.size(), " izgara=", _izgara.size(), " buyuk=", _buyuk.size())
	if ks.is_empty():
		return
	var simdi := {}
	var cz := []
	for k in mini(KISI_BASI, ks.size()):
		var g = ks[(_sira + k) % ks.size()]
		cz.append([g, _cizgiler(g)])
	_sira = (_sira + (KISI_BASI if ks.size() > KISI_BASI else 0)) % ks.size()
	for e: Array in cz:
		_esya(e[0], e[1], simdi)
	# kişi–kişi: gövde eksenleri
	var gv := []
	for g in ks:
		var a := _k(g, "Pelvis")
		var b := _k(g, "NeckTwist01")
		if a != Vector3.INF and b != Vector3.INF:
			gv.append([g, a, b])
	for i in gv.size():
		for j in range(i + 1, gv.size()):
			if (gv[i][1] as Vector3).distance_squared_to(gv[j][1]) > 1.2:
				continue
			if _bagli(gv[i][0].kisi, gv[j][0].kisi):
				continue
			var r := Geometry3D.get_closest_points_between_segments(gv[i][1], gv[i][2], gv[j][1], gv[j][2])
			var d := r[0].distance_to(r[1])
			if d < 0.23:
				_bildir(simdi, "k%d_%d" % [gv[i][0].get_instance_id(), gv[j][0].get_instance_id()],
					"kisi d=%.2f a=%s b=%s yer=%s src=%s|%s" % [d, _ad(gv[i][0].kisi), _ad(gv[j][0].kisi), _yer(gv[i][1]), hud.audit_src(gv[i][0].kisi), hud.audit_src(gv[j][0].kisi)],
					_durgun(gv[i][0].kisi) and _durgun(gv[j][0].kisi), r[0])
	for id: String in _once:
		if not simdi.has(id) and ks.size() > KISI_BASI and id.begins_with("e"):
			simdi[id] = _once[id]      # bu turda sırası gelmeyen: sayaç korunur
	_once = simdi


## Yerinde duran kişide tek ölçüm yeter; yürüyen bir an değip geçebilir, iki ardışık ölçüm istenir
func _bildir(simdi: Dictionary, id: String, satir: String, durgun: bool, nokta := Vector3.INF) -> void:
	simdi[id] = int(_once.get(id, 0)) + 1
	if (durgun or int(simdi[id]) >= 2) and not _soylendi.has(id):
		_soylendi[id] = true
		var no := ""
		if _kare_yeri != "" and nokta != Vector3.INF and not "{dead}" in satir and _kuyruk.size() + _kare_no < 60:
			_kare_no += 1
			no = "kare=%d " % _kare_no
			_kuyruk.append([_kare_no, nokta])
		print("GIRISIM ", no, satir)


## Bulgunun yakın karesi: noktaya oyuncunun yönünden (kapalıysa en yakın açık yönden) 2,2 m öteden bakar
func _kare_cek(e: Array) -> void:
	var c0 := get_viewport().get_camera_3d()
	if c0 == null:
		return
	if _sv == null:
		_sv = SubViewport.new()
		_sv.size = Vector2i(800, 600)
		_sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_sv)
		_sv.add_child(Camera3D.new())
	_sv.world_3d = get_viewport().find_world_3d()
	_sv.set_meta("mesgul", true)
	var c := _sv.get_child(0) as Camera3D
	var p: Vector3 = e[1]
	var y := c0.global_position - p
	var a0 := atan2(y.x, y.z)
	var uz := _sv.world_3d.direct_space_state
	var yer := p + y.normalized() * 2.2
	for k: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6]:
		var q := p + Vector3(sin(a0 + k) * 2.1, 0.75, cos(a0 + k) * 2.1)
		if uz.intersect_ray(PhysicsRayQueryParameters3D.create(q, p + (q - p) * 0.25)).is_empty() and uz.intersect_ray(PhysicsRayQueryParameters3D.create(p + (q - p) * 0.25, q)).is_empty():
			yer = q
			break
	c.fov = 55.0
	c.global_position = yer
	c.look_at(p)
	c.environment = c0.environment
	_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := _sv.get_texture().get_image()
	if im:
		var bl := str(get_tree().current_scene.name).trim_prefix("Chapter") if get_tree().current_scene else "x"
		im.save_jpg("%s/%s_%02d.jpg" % [_kare_yeri, bl, int(e[0])], 0.88)
	_sv.remove_meta("mesgul")


func _durgun(k: Node3D) -> bool:
	var id := k.get_instance_id()
	var p := k.global_position
	if not _yerler.has(id) or int(_yerler[id][1]) != _sayac[0]:
		var o: Vector3 = _yerler[id][0] if _yerler.has(id) else Vector3.INF
		_yerler[id] = [p, _sayac[0], o != Vector3.INF and o.distance_to(p) < 0.04]
	return bool(_yerler[id][2])


## Duman, ışık huzmesi, su yüzü, cam: içinden geçilir
func _saydam(n: GeometryInstance3D, m: Mesh) -> bool:
	var a: Material = n.material_override
	if a == null and n is MeshInstance3D and m.get_surface_count() > 0:
		a = (n as MeshInstance3D).get_active_material(0)
	if a == null and m.get_surface_count() > 0:
		a = m.surface_get_material(0)
	if a is BaseMaterial3D:
		return (a as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or (a as BaseMaterial3D).billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED
	if a is ShaderMaterial and (a as ShaderMaterial).shader:
		var k := (a as ShaderMaterial).shader.code
		return "blend_add" in k or "ALPHA =" in k and not "ALPHA_SCISSOR" in k
	return false


func _esya(g, cz: Array, simdi: Dictionary) -> void:
	var kisi: Node3D = g.kisi
	var kutu := AABB(cz[0][1], Vector3.ZERO)
	for c: Array in cz:
		kutu = kutu.expand(c[1]).expand(c[2])
	kutu = kutu.grow(0.05)
	var hc := Vector2i(floori(kisi.global_position.x / 2.0), floori(kisi.global_position.z / 2.0))
	var aday: Array = _buyuk.duplicate()
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			aday.append_array(_izgara.get(hc + Vector2i(dx, dz), []))
	var bakildi := {}
	var act := str(kisi.get("activity"))
	var oturan := act.begins_with("sit") or act in ["row", "write_desk", "ride", "read", "type"] or not act in ["", "stand", "dead"] and (cz[0][1] as Vector3).y - kisi.global_position.y < 0.62
	for a: Array in aday:
		var n = a[0]
		if not is_instance_valid(n) or bakildi.has(a) or not (n as Node3D).is_inside_tree() or not (n as Node3D).is_visible_in_tree():
			continue
		var xf: Transform3D = (n as Node3D).global_transform * (a[3] as Transform3D)
		if not (xf * (a[2] as AABB)).intersects(kutu):
			continue
		if kisi.is_ancestor_of(n) or _bagli(kisi, n):
			continue
		var u := _ucgen(a[1])
		if u == null or absf(xf.basis.determinant()) < 1e-9:
			continue
		PhysicsServer3D.body_set_shape(_govde, 0, u.get_rid())
		_sayac[2] += 1
		var olcu := PhysicsServer3D.space_get_direct_state(_uzay)
		var ters := xf.affine_inverse()
		for c: Array in cz:
			var iq := PhysicsRayQueryParameters3D.create(ters * (c[1] as Vector3), ters * (c[2] as Vector3))
			iq.hit_back_faces = true
			iq.hit_from_inside = false
			var h: Dictionary = olcu.intersect_ray(iq)
			if h.is_empty():
				continue
			var p: Vector3 = xf * (h["position"] as Vector3)
			if oturan and c[0] == "govde" and p.distance_to(c[1]) < 0.17:
				continue      # oturağın minderi: kalça kemiği oturma yüzünün hemen altında
			_sayac[3] += 1
			if gozlem.is_valid():
				var iq2 := PhysicsRayQueryParameters3D.create(iq.to, iq.from)
				iq2.hit_back_faces = true
				iq2.hit_from_inside = false
				var h2: Dictionary = olcu.intersect_ray(iq2)
				var c2: Vector3 = xf * (h2["position"] as Vector3) if not h2.is_empty() else p
				var ic := p.distance_to(c2)
				gozlem.call(g, c[0], n, ic if ic > 0.003 else minf(p.distance_to(c[1]), p.distance_to(c[2])), p)
				if (c[0] as String).begins_with("alet"):
					break
			_bildir(simdi, "e%d_%d" % [kisi.get_instance_id(), n.get_instance_id()],
				"esya parca=%s kisi=%s yer=%s nokta=%s ag=%s boy=%s src=%s|%s" % [c[0], _ad(kisi), _yer(kisi.global_position), _yer(p), n.name,
				((xf * (a[2] as AABB)).size).snapped(Vector3.ONE * 0.01), hud.audit_src(kisi), hud.audit_src(n)], _durgun(kisi), p)
			break


## Kişinin kemik çizgileri: gövde (eksen + dört yanı), baş, uyluk, baldır, üst kol, ön kol. El ve ayak ucu bırakılır.
func _cizgiler(g) -> Array:
	var r: Array = []
	var p := _k(g, "Pelvis")
	var b := _k(g, "NeckTwist01")
	var h := _k(g, "Head")
	var tl := _k(g, "L_Thigh")
	var tr := _k(g, "R_Thigh")
	if p == Vector3.INF or b == Vector3.INF or tl == Vector3.INF or tr == Vector3.INF:
		return [["yok", g.kisi.global_position, g.kisi.global_position]]
	var yan := (tl - tr).normalized()
	var on := yan.cross((b - p).normalized()).normalized()
	r.append(["govde", p, b])
	for o: Vector3 in [yan * 0.09, -yan * 0.09, on * 0.07, -on * 0.05]:
		r.append(["govde", p + o, b + o - (b - p) * 0.12])
	if h != Vector3.INF:
		r.append(["bas", b, h + (h - b).normalized() * 0.10])
	for s: String in ["L_", "R_"]:
		for q: Array in [["bacak", "Thigh", "Calf", 0.12, 1.0], ["bacak", "Calf", "Foot", 0.0, 0.8], ["kol", "Upperarm", "Forearm", 0.1, 1.0], ["kol", "Forearm", "Hand", 0.0, 0.7]]:
			var x := _k(g, s + q[1])
			var y := _k(g, s + q[2])
			if x != Vector3.INF and y != Vector3.INF:
				r.append([q[0], x.lerp(y, q[3]), x.lerp(y, q[4])])
	if gozlem.is_valid():
		for u: Array in (g as Object).get_meta("eldenet_uc", []):      # elindeki uzun eşya (el_denet.gd); iki ucundan 4 cm kısa
			var v := ((u[1] as Vector3) - (u[0] as Vector3)).normalized() * 0.04
			r.append(["alet:" + str(u[2]), (u[0] as Vector3) + v, (u[1] as Vector3) - v])
	return r


## p'nin r çevresinde çizilen bir ağ var mı (kişilerin kendi ağları sayılmaz)
func yakin(p: Vector3, r: float) -> bool:
	var aday: Array = _buyuk.duplicate()
	aday.append_array(_izgara.get(Vector2i(floori(p.x / 2.0), floori(p.z / 2.0)), []))
	var kure := SphereShape3D.new()
	for a: Array in aday:
		var n = a[0]
		if not is_instance_valid(n) or not (n as Node3D).is_inside_tree() or not (n as Node3D).is_visible_in_tree():
			continue
		var xf: Transform3D = (n as Node3D).global_transform * (a[3] as Transform3D)
		if not (xf * (a[2] as AABB)).grow(r).has_point(p) or absf(xf.basis.determinant()) < 1e-9:
			continue
		var u := _ucgen(a[1])
		if u == null:
			continue
		PhysicsServer3D.body_set_shape(_govde, 0, u.get_rid())
		kure.radius = r / maxf(absf(xf.basis.get_scale().x), 0.001)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = kure
		q.transform = Transform3D(Basis.IDENTITY, xf.affine_inverse() * p)
		if not PhysicsServer3D.space_get_direct_state(_uzay).intersect_shape(q, 1).is_empty():
			return true
	return false


func _k(g, ad: String) -> Vector3:
	var i: int = (g.skel as Skeleton3D).find_bone(ad)
	return (g.skel as Skeleton3D).global_transform * (g.skel as Skeleton3D).get_bone_global_pose(i).origin if i >= 0 else Vector3.INF


## Binici ile atı, kürekçi ile kayığı değil; yalnız biri öbürünün taşıdığı ise bağlı sayılır
func _bagli(a: Node, b: Node) -> bool:
	if a.is_ancestor_of(b) or b.is_ancestor_of(a):
		return true
	var q := b
	while q != null and q != get_tree().current_scene:
		if (q is Person or q is Soldier) and not (b is Person or b is Soldier):
			return true      # başkasının elindeki eşya ya da gövde parçası: kişi–kişi ölçüsü bakar
		if q is Horse:
			return a.get_parent() == q or q.is_ancestor_of(a) or str(a.get("activity")) == "ride"
		q = q.get_parent()
	return false


func _tara(sc: Node, goz: Vector3) -> void:
	_izgara.clear()
	_buyuk.clear()
	var yigin: Array = [sc]
	while not yigin.is_empty():
		var n: Node = yigin.pop_back()
		if n is Person or n is Soldier or n is Player or n is CanvasLayer or n is GPUParticles3D or n is CPUParticles3D:
			continue
		if n is Node3D and not (n as Node3D).visible:
			continue
		if n is MeshInstance3D and (n as MeshInstance3D).mesh and (n as MeshInstance3D).skin == null:
			_ekle(n, (n as MeshInstance3D).mesh, Transform3D.IDENTITY, goz)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
			var mm := (n as MultiMeshInstance3D).multimesh
			var s := mm.mesh.get_aabb().size
			if maxf(s.x, maxf(s.y, s.z)) > 0.0 and mm.transform_format == MultiMesh.TRANSFORM_3D and mm.instance_count < 4000:
				for i in mm.instance_count:
					_ekle(n, mm.mesh, mm.get_instance_transform(i), goz)
		yigin.append_array(n.get_children())


func _ekle(n: Node3D, m: Mesh, xf: Transform3D, goz: Vector3) -> void:
	if n is GeometryInstance3D and ((n as GeometryInstance3D).transparency > 0.9 or _saydam(n, m)):
		return
	var k := (n.global_transform * xf) * m.get_aabb()
	if k.grow(MENZIL).has_point(goz) == false or k.size.y < 0.02 and k.size.x > 6.0:
		return
	var e := [n, m, m.get_aabb(), xf]
	if k.size.x > 8.0 or k.size.z > 8.0:
		_buyuk.append(e)
		return
	for x in range(floori(k.position.x / 2.0), floori(k.end.x / 2.0) + 1):
		for z in range(floori(k.position.z / 2.0), floori(k.end.z / 2.0) + 1):
			var h := Vector2i(x, z)
			if not _izgara.has(h):
				_izgara[h] = []
			(_izgara[h] as Array).append(e)


func _ucgen(m: Mesh) -> ConcavePolygonShape3D:
	var id := m.get_instance_id()
	if not _uc.has(id):
		var sh := m.create_trimesh_shape()
		if sh and sh.get_faces().is_empty():
			sh = null
		if sh:
			sh.backface_collision = true
		_uc[id] = sh
	return _uc[id]


func _ready() -> void:
	_uzay = PhysicsServer3D.space_create()
	PhysicsServer3D.space_set_active(_uzay, true)
	_govde = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(_govde, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(_govde, _bos.get_rid())
	PhysicsServer3D.body_set_space(_govde, _uzay)


func _exit_tree() -> void:
	PhysicsServer3D.free_rid(_govde)
	PhysicsServer3D.free_rid(_uzay)


## Ağaçta ve görünür (is_visible_in_tree ağaçtan alınmış, silinmeyi bekleyen kişiye de evet der; yerini sormak motor hatası basıyordu)
func _gorunur(k: Node3D) -> bool:
	return k.is_inside_tree() and k.is_visible_in_tree() and k.get_world_3d() == get_viewport().find_world_3d()      # konuşma kartının stüdyosu ayrı dünya


## Perde açık mı (oyuncu sahneyi görüyor)
func _acik() -> bool:
	return is_instance_valid(hud) and hud._fade.color.a < 0.9 and not LoadingScreen.kapsam_acik()


## Eski bebek: modeli gelecek kişi perde açıkken giyinmeden görünüyor (kare sayar; tek kare kurulum gecikmesidir)
func _bebek_bak() -> void:
	if not GDeri.acik() or not _acik() or hud.is_faded():
		return
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	for g in GDeri._kayit:
		if not is_instance_valid(g) or g._hazir or not is_instance_valid(g.kisi) or not _gorunur(g.kisi):
			continue
		var p: Vector3 = (g.kisi as Node3D).global_position + Vector3(0, 1.2, 0)
		if c.global_position.distance_to(p) > 45.0 or not c.is_position_in_frustum(p):
			continue
		var id: int = g.get_instance_id()
		_bebek[id] = int(_bebek.get(id, 0)) + 1
		if int(_bebek[id]) == 2:
			print("GIRISIM bebek kisi=%s yer=%s duraklama=%s src=%s" % [_ad(g.kisi), _yer(p), str(get_tree().paused), hud.audit_src(g.kisi)])


func _ad(p: Node) -> String:
	var a := str(p.get("activity")) if p.get("activity") != null else ""
	return "%s%s%s" % [str(p.get_meta("spk", "kisi")), "[yuruyen]" if p.has_meta("walker") else "", ("{" + a + "}") if a != "" else ""]


func _yer(p: Vector3) -> String:
	return "(%.2f,%.2f,%.2f)" % [p.x, p.y, p.z]

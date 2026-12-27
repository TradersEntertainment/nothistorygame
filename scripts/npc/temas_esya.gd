extends RefCounted
## G36 EŞYANIN TEMAS GÖLGESİ: yere, tezgâha, masaya OTURAN eşyanın (şapka, küp, sıra, dolap, tezgâh) dibinde yumuşak koyuluk.
## Lambalar gölge düşürmüyor (gölgeli lamba her eşyayı yeniden çizdirir), güneş gölgesinin içinde de temas kayboluyordu: eşya
## yüzeyin üstünde yüzüyor gibiydi. Lekeler temas_golge.gd'nin tek çoklu ağında çizilir (çizim çağrısı artmaz, leke başına 2 üçgen).
##
## Leke yalnız eşyanın altı gerçekten bir katıya değiyorsa konur (alttan ışın, 2,5 cm); havada, elde, duvarda asılı, kımıldayan
## eşyada yoktur. Lekenin boyu eşyanın kutusundan değil, ağın en alt diliminin gerçek izinden gelir (dağınık tahta yığını koca bir
## leke bırakmaz; ayaklı mobilya daha hafif gölgeler). Çarpışma kutusu olmayan tezgâh üstü ve raf tahtası da katı sayılır (`_levha`). Yüzeyin kenarında taşan leke önce küçülür, yine taşarsa hiç çizilmez.

const INCE := 0.012      # bundan alçak düz eşyanın (parşömen, kâğıt, kilim) dip gölgesi olmaz: leke üstüne binip onu karartıyordu
const UZAK := 14.0
const GUC := 0.78
const EN := 96

var _red := {}                  # ağ kimliği → eşya olamaz: true (biçimi, malzemesi), elinde/üstünde olduğu kişinin kimliği ya da eğik durduğu yer
var _var := {}                  # ağ kimliği → {n, o (dünya yeri), p, nr, il, b (yarım boy), f (altta kalan pay), a}
var _sec: Array = []            # çizilenler
var _t := 0.0
var _taban := {}                # ağ + dik eksen → [en az, en çok (yatay iki eksen, ağın yerelinde), doluluk, yuvarlak]
var _lv := {}                   # 5 m'lik hücre → çevresine eklenen levha sayısı (yeri bulunamayan eşya ancak o zaman yeniden denenir)
var _levha: Array = []          # ince yatay levhalar (tezgâh üstü, raf tahtası): [ağ, üst yüz y, dünya yeri]; çarpışma kutusu olmaz
var _butce := 1                 # kare başına en çok bir ağın üçgenleri okunur
var dizi := PackedFloat32Array()        # çizilenlerin çoklu ağ satırları
var sayi := 0
var duvar_mi := Callable()      # temas_golge.gd _gorunen_duvar: ışının bulduğu katı görünen düz bir duvar mı (tahtın görünmez katısı değil)
var lambali := false            # temas_golge.gd yazar: içeride/gecede; gündüz duvar gölgesini güneş kendisi düşürür


## isik.gd taraması her ağı sürekli yeniden getirir
func aday(mi: MeshInstance3D, kp: Vector3) -> void:
	var id := mi.get_instance_id()
	if not mi.is_inside_tree() or mi.get_world_3d() == null:
		return
	var o := mi.global_position
	if _red.has(id):
		var rd = _red[id]
		if rd is bool:
			return
		if rd is int:                               # biri tutuyordu: hâlâ onun üstünde mi
			var tu := instance_from_id(rd) as Node
			if tu != null and tu.is_ancestor_of(mi):
				return
		elif (rd as Vector3).distance_squared_to(_egik(mi)) < 1e-6:
			return
		_red.erase(id)
	var v: Dictionary = _var.get(id, {})
	var ls: int = _lv.get(_lv_hucre(o), 0)
	if not v.is_empty():
		if (v["o"] as Vector3).distance_squared_to(o) < 1e-6 and v.get("ls", ls) == ls:
			return
		_var.erase(id)
	if not mi.is_visible_in_tree() or o.distance_squared_to(kp) > UZAK * UZAK * 1.3:
		return
	var yk := _ayak(mi)
	if yk.size() == 1:
		return                                      # taban ölçümü sıraya kaldı: sonraki turda
	if yk.is_empty():
		if not _asili(mi, id):
			_red[id] = _neden(mi)
			_levha_al(mi)
		return
	var uz := mi.get_world_3d().direct_space_state
	var c: Vector3 = yk[0]                          # altın ortası
	var boy: float = yk[4]
	if boy < INCE:
		_red[id] = true
		return
	var h := uz.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(0, minf(boy * 0.4, 0.25), 0), c - Vector3(0, 0.03, 0), 1))
	_var[id] = {"n": mi, "o": o, "a": -1.0, "ls": ls}         # yeri bulunamayan, yeni levha görülünce bir daha denenir
	var le: MeshInstance3D = null
	if h.is_empty() or (h["normal"] as Vector3).y < 0.97 or absf((h["position"] as Vector3).y - c.y) > 0.025 + minf(boy * 0.25, 0.12):
		for l: Array in _levha:
			if absf(float(l[1]) - c.y) < 0.03 and l[0] != mi and is_instance_valid(l[0]) and (l[0] as Node3D).is_inside_tree() and (l[0] as Node3D).is_visible_in_tree() \
				and (l[0] as Node3D).global_position.distance_squared_to(l[2]) < 1e-6 and _ustunde(l[0], c):
				le = l[0]
				c.y = l[1]
				break
		if le == null:
			_asili(mi, id)
			return
	else:
		c.y = (h["position"] as Vector3).y
	var il: Vector3 = yk[1]
	var ay := Vector2(yk[2], yk[3]) * 0.5
	var pay := minf(clampf(boy * 0.35, 0.055, 0.2), minf(ay.x, ay.y) * 0.7 + 0.04 + clampf(boy - 0.5, 0.0, 2.0) * 0.055)        # direk, sırık: dar iz, boyuyla genişleyen yumuşak leke
	for k: float in [1.0, 0.25]:
		var b := ay + Vector2.ONE * pay * k
		if _tasmaz(le, c, il, b * 0.96) if le != null else _duz(uz, c, il, b * 0.96):
			_var[id] = {"n": mi, "o": o, "p": c, "il": il, "b": b, "f": Vector2(ay.x / b.x, ay.y / b.y), "g": yk[5], "y": 0.7 if yk[6] else 0.5, "c": 0.03 / (0.004 if le != null else clampf(boy * 0.25, 0.006, 0.03)), "a": 0.0}
			return


## Duvarın önünde asılı ince levha (askıdaki kumaş, sancak, perde): lambalı yerde arkasındaki duvara yumuşak gölgesi düşer; onsuz
## kumaş duvara yapıştırılmış renk gibi duruyordu. Duvar gerçekten arkasındaysa (6-60 cm, ışınla) ve gölge duvardan taşmıyorsa.
func _asili(mi: MeshInstance3D, id: int) -> bool:
	if mi.mesh == null or mi.has_meta("is_golgesiz") or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return false
	var gt := mi.global_transform
	var kut := mi.get_aabb()
	var dik := -1
	var ince := -1
	var boy := Vector3.ZERO
	for i in 3:
		var u: float = gt.basis[i].length()
		if u < 1e-5:
			return false
		boy[i] = kut.size[i] * u
		if absf(gt.basis[i].y) / u > 0.985:
			dik = i
	if dik < 0 or boy[dik] < 0.35 or boy[dik] > 3.0:
		return false
	var j := (dik + 1) % 3
	var k := (dik + 2) % 3
	ince = j if boy[j] < boy[k] else k
	var gen := k if ince == j else j
	if boy[ince] > 0.16 or boy[gen] < 0.14 or boy[gen] > 2.4 or boy[gen] < boy[ince] * 2.0 or _yasak(mi):
		return false
	var c := gt * kut.get_center()
	var yon: Vector3 = gt.basis[ince].normalized()
	var uz := mi.get_world_3d().direct_space_state
	for s: float in [1.0, -1.0]:
		var h := uz.intersect_ray(PhysicsRayQueryParameters3D.create(c, c + yon * s * 0.65, 1))
		if h.is_empty() or not h["collider"] is StaticBody3D or absf((h["normal"] as Vector3).dot(yon)) < 0.97:
			continue
		var ara := c.distance_to(h["position"]) - boy[ince] * 0.5
		if ara < 0.06:
			continue
		var n: Vector3 = h["normal"]
		var yan := Vector3.UP.cross(n).normalized()
		var pay := clampf(ara * 0.55, 0.05, 0.2)
		var b := Vector2(boy[gen], boy[dik]) * 0.5 + Vector2.ONE * pay
		var p: Vector3 = (h["position"] as Vector3) - Vector3(0, minf(ara * 0.7, 0.2), 0)
		var tam := true
		var kose := PackedVector3Array([p])
		for o: Dictionary in _var.values():                                  # dilimlerden yapılmış kurs, üst üste kumaş: tek gölge
			if o.has("nr") and (o["nr"] as Vector3).dot(n) > 0.97 and (o["p"] as Vector3).distance_to(p) < minf(b.x, b.y) * 0.6:
				tam = false
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var a := p + yan * q.x * b.x * 0.92 + Vector3(0, q.y * b.y * 0.92, 0)
			var g := uz.intersect_ray(PhysicsRayQueryParameters3D.create(a + n * 0.1, a - n * 0.05, 1))
			if g.is_empty() or (g["normal"] as Vector3).dot(n) < 0.97:
				tam = false
			kose.append(p + yan * q.x * b.x * 0.6 + Vector3(0, q.y * b.y * 0.6, 0))
		if tam and duvar_mi.is_valid() and duvar_mi.call(h["collider"], kose, n):
			_var[id] = {"n": mi, "o": mi.global_position, "p": p + n * 0.004, "il": Vector3.UP, "nr": n, "b": b,
				"f": Vector2(maxf(1.0 - pay * 1.15 / b.x, 0.0), maxf(1.0 - pay * 1.15 / b.y, 0.0)), "g": 0.85, "y": 0.5, "c": 0.0, "a": 0.0}
			return true
	return false


## Saydam, ışıksız ya da kişinin/elin parçası
static func _yasak(mi: MeshInstance3D) -> bool:
	var m := mi.get_active_material(0)
	if m is BaseMaterial3D and ((m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or (m as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED):
		return true
	if m is ShaderMaterial and ((m as ShaderMaterial).shader == null or (m as ShaderMaterial).shader.code.contains("unshaded")):
		return true
	return _tasiyan(mi) != null


## Parçası olduğu ya da elinde durduğu kişi, hayvan (yoksa null)
static func _tasiyan(mi: MeshInstance3D) -> Node:
	var a: Node = mi.get_parent()
	while a != null:
		if a is Skeleton3D or a is Camera3D or a is BoneAttachment3D or a is CharacterBody3D or a.has_node("GDeri") or "rig" in a:
			return a
		a = a.get_parent()
	return null


## Eğik duranın yeri ve yönü tek sayıda: değişince (devrilip durunca, düzeltilince) yeniden denenir
static func _egik(mi: MeshInstance3D) -> Vector3:
	return mi.global_position + mi.global_basis.x * 3.0 + mi.global_basis.y * 7.0


## Neden eşya sayılmadı: elde ya da eğik duran sonra yere konabilir, biçimi ya da malzemesi uymayan kalıcıdır
static func _neden(mi: MeshInstance3D) -> Variant:
	var tu := _tasiyan(mi)
	if tu != null:
		return tu.get_instance_id()
	if mi.mesh == null:
		return true
	var b := mi.global_basis
	for i in 3:
		var u: float = b[i].length()
		if u > 1e-5 and absf(b[i].y) / u > 0.985:
			return true
	return _egik(mi)


static func _lv_hucre(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / 5.0), floori(p.z / 5.0))


## Sahne değişti: eski sahnenin kayıtları
func bosalt() -> void:
	_red.clear()
	_var.clear()
	_taban.clear()
	_levha.clear()
	_lv.clear()
	_sec.clear()


## Tezgâhın üst tablası, raf tahtası: görünür ama çarpışma kutusu olmayan ince yatay levha. Üstündeki eşya onun üst yüzüne basar
func _levha_al(mi: MeshInstance3D) -> void:
	if mi.mesh == null or mi.has_meta("is_golgesiz"):
		return
	var a := mi.global_transform * mi.get_aabb()
	if minf(a.size.x, a.size.z) < 0.18 or maxf(a.size.x, a.size.z) < 0.5 or maxf(a.size.x, a.size.z) > 9.0 or a.size.y > 0.1 or a.size.y < 0.008:
		return
	var m := mi.get_active_material(0)
	if m is BaseMaterial3D and (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
		return
	var kut := mi.get_aabb().size
	var u := (mi.global_basis.inverse() * Vector3.UP).normalized().abs()
	if maxf(u.x, maxf(u.y, u.z)) < 0.999 or kut[u.max_axis_index()] * mi.global_basis[u.max_axis_index()].length() > 0.1:
		return
	_levha.append([mi, a.end.y, mi.global_position])
	var h := _lv_hucre(mi.global_position)
	for x in range(-1, 2):
		for z in range(-1, 2):
			var k := h + Vector2i(x, z)
			_lv[k] = int(_lv.get(k, 0)) + 1


static func _ustunde(le: MeshInstance3D, p: Vector3) -> bool:
	var q := le.global_transform.affine_inverse() * p
	var k := le.get_aabb()
	var dik := (le.global_basis.inverse() * Vector3.UP).abs().max_axis_index()
	for i in 3:
		if i != dik and (q[i] < k.position[i] or q[i] > k.end[i]):
			return false
	return true


static func _tasmaz(le: MeshInstance3D, o: Vector3, il: Vector3, b: Vector2) -> bool:
	var yan := Vector3(il.z, 0.0, -il.x)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if not _ustunde(le, o + yan * q.x * b.x + il * q.y * b.y):
			return false
	return true


## [altın ortası, yön, en, boy (yatay), yükseklik, güç]; eşya sayılmazsa [], ölçüm sıraya kaldıysa [0]
func _ayak(mi: MeshInstance3D) -> Array:
	if mi.mesh == null or mi.has_meta("is_golgesiz") or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return []
	var gt := mi.global_transform
	var kut := mi.get_aabb()
	var bs := [gt.basis.x, gt.basis.y, gt.basis.z]
	var dik := -1
	for i in 3:
		var u: float = (bs[i] as Vector3).length()
		if u > 1e-5 and absf((bs[i] as Vector3).y) / u > 0.985:
			dik = i
	if dik < 0:
		return []
	var j := (dik + 1) % 3
	var k := (dik + 2) % 3
	var boy: float = kut.size[dik] * (bs[dik] as Vector3).length()
	var en: float = kut.size[j] * (bs[j] as Vector3).length()
	var der: float = kut.size[k] * (bs[k] as Vector3).length()
	var kisa := minf(en, der)
	var uzun := maxf(en, der)
	var yassi := boy >= 0.015 and kisa > 0.12 and uzun < 0.55              # şapka siperi, tabak, kitap
	if kisa < 0.04 or boy > 3.6 or ((boy < 0.03 or boy < kisa * 0.12) and not yassi):        # çubuk, kâğıt, döşeme taşı, duvar
		return []
	if uzun > 2.6 and not (uzun < 8.0 and boy < 1.3 and kisa < 1.3):       # uzun tezgâh, sıra olur; yapı parçası olmaz
		return []
	if _yasak(mi):
		return []
	var il: Vector3 = bs[k]
	il.y = 0.0
	if il.length_squared() < 1e-8:
		return []
	# Gerçek iz: en alt dilim
	var alt := (bs[dik] as Vector3).y > 0.0                               # yerel eksenin küçük ucu mu altta
	var ka := "%d_%d_%s" % [mi.mesh.get_instance_id(), dik, alt]
	if not _taban.has(ka):
		if _butce <= 0:
			return [0]
		_butce -= 1
		_taban[ka] = _iz(mi.mesh, dik, j, k, alt)
	var iz: Array = _taban[ka]
	var guc := 1.0
	var or_ := kut.get_center()
	if iz[2] >= (0.42 if iz[3] else 0.7):                                  # dağınık kalas yığını 0,53, silindir 0,56, kutu 1
		var b0: Vector2 = iz[0]
		var b1: Vector2 = iz[1]
		or_[j] = (b0.x + b1.x) * 0.5
		or_[k] = (b0.y + b1.y) * 0.5
		en = (b1.x - b0.x) * (bs[j] as Vector3).length()
		der = (b1.y - b0.y) * (bs[k] as Vector3).length()
		if minf(en, der) < 0.035:
			return []
	elif boy >= 0.3 and boy >= kisa * 0.35 and uzun < 2.6:
		guc = 0.6                                                          # ayaklı mobilya: altı loş
	else:
		return []
	var c := gt * or_
	c.y = (gt * kut.get_center()).y - boy * 0.5
	return [c, il.normalized(), en, der, boy, guc, iz[3]]


## Ağın en alt diliminin yatay izi, 8×8 ızgarada doluluğu, yuvarlak mı
static func _iz(me: Mesh, dik: int, j: int, k: int, alt: bool) -> Array:
	if me is ArrayMesh:                          # yoğun ağın üçgenlerini okumak takılma yapar: kutusuyla, hafif gölgeler
		var say := 0
		for i in me.get_surface_count():
			say += maxi((me as ArrayMesh).surface_get_array_index_len(i), 0)
		if say > 9000:
			return [Vector2.ZERO, Vector2.ZERO, 0.0, false]
	var f := me.get_faces()
	if f.is_empty() or f.size() > 9000:
		return [Vector2.ZERO, Vector2.ZERO, 0.0, false]
	var kut := me.get_aabb()
	var pay := maxf(kut.size[dik] * 0.18, 0.004)
	var sinir := kut.position[dik] + pay if alt else kut.end[dik] - pay
	var u := PackedVector2Array()
	var a := Vector2.INF
	var b := -Vector2.INF
	for i in range(0, f.size(), 3):
		var ic := true
		for q in 3:
			var d := f[i + q][dik]
			if (d > sinir) if alt else (d < sinir):
				ic = false
				break
		if ic:
			for q in 3:
				var w := Vector2(f[i + q][j], f[i + q][k])
				u.append(w)
				a = a.min(w)
				b = b.max(w)
	var s := b - a
	if u.is_empty() or s.x < 1e-5 or s.y < 1e-5:
		return [Vector2.ZERO, Vector2.ZERO, 0.0, false]
	var iz := PackedByteArray()
	iz.resize(64)
	for i in range(0, u.size(), 3):
		var p0 := (u[i] - a) / s * 8.0
		var p1 := (u[i + 1] - a) / s * 8.0
		var p2 := (u[i + 2] - a) / s * 8.0
		var en := p0.min(p1).min(p2)
		var co := p0.max(p1).max(p2)
		for x in range(maxi(floori(en.x), 0), mini(floori(co.x), 7) + 1):
			for y in range(maxi(floori(en.y), 0), mini(floori(co.y), 7) + 1):
				if iz[x * 8 + y] == 0 and (co.x - en.x < 1.0 or co.y - en.y < 1.0 or Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, y + 0.5), p0, p1, p2)):
					iz[x * 8 + y] = 1
	# Yuvarlak taban: enle boy yakın ve köşelerin yanına hiçbir nokta düşmüyor
	var yuv := minf(s.x, s.y) > maxf(s.x, s.y) * 0.8
	for w in u:
		var q := ((w - a) / s * 2.0 - Vector2.ONE).abs()
		if q.x + q.y > 1.6:
			yuv = false
			break
	return [a, b, iz.count(1) / 64.0, yuv]


static func _duz(uz: PhysicsDirectSpaceState3D, o: Vector3, il: Vector3, b: Vector2) -> bool:
	var yan := Vector3(il.z, 0.0, -il.x)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var a := o + yan * q.x * b.x + il * q.y * b.y
		if uz.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.03, 0), a - Vector3(0, 0.04, 0), 1)).is_empty():
			return false
	return true


## Çizilecek satırlar; döndürdüğü: dizi değişti mi
func guncelle(kp: Vector3, dt: float) -> bool:
	_t -= dt
	_butce = 1
	var yeni := false
	if _t <= 0.0:
		_t = 0.3
		for i in range(_levha.size() - 1, -1, -1):      # silinen ve uzakta kalan levha listeden düşer; dönülünce yeniden alınır
			var le = _levha[i][0]
			if not is_instance_valid(le):
				_levha.remove_at(i)
			elif (_levha[i][2] as Vector3).distance_squared_to(kp) > 1600.0:
				_red.erase((le as Object).get_instance_id())
				_levha.remove_at(i)
		var l: Array = []
		for id in _var.keys():
			var v: Dictionary = _var[id]
			if not is_instance_valid(v["n"]):
				_var.erase(id)
			elif v["a"] >= 0.0 and (lambali or not v.has("nr")):
				var d := kp.distance_to(v["p"])
				if v.has("nr") and (kp - (v["p"] as Vector3)).dot(v["nr"]) < 0.2:          # duvarın arkasındayız
					d = INF
				if d < UZAK:
					l.append([d, v])
		if l.size() > EN:
			l.sort_custom(func(a, b): return a[0] < b[0])
			l.resize(EN)
		_sec = l
		yeni = true
	var n := 0
	for e: Array in _sec:
		var v: Dictionary = e[1]
		var m = v["n"]
		var ac: float = v["a"]
		if not is_instance_valid(m) or not (m as Node3D).is_inside_tree() or not (m as Node3D).is_visible_in_tree() or (m as Node3D).global_position.distance_squared_to(v["o"]) > 1e-6:
			if v.get("son", 0.0) > 0.0:
				v["son"] = 0.0
				v["a"] = 0.0
				yeni = true
			continue
		if ac < 1.0:
			v["a"] = minf(ac + dt * 2.5, 1.0)
			yeni = true
		v["son"] = v["a"] * (1.0 - smoothstep(UZAK * 0.6, UZAK, e[0]))
		n += 1
	if not yeni:
		return false
	dizi.resize(n * 16)
	sayi = 0
	for e: Array in _sec:
		var v: Dictionary = e[1]
		if sayi < n and v.get("son", 0.0) > 0.0:
			_yaz(v)
	return true


func _yaz(v: Dictionary) -> void:
	var il: Vector3 = v["il"]
	var b: Vector2 = v["b"] * 2.0
	var x := (Vector3(il.z, 0.0, -il.x) if not v.has("nr") else Vector3.UP.cross(v["nr"])) * b.x
	var z := il * b.y
	var p: Vector3 = v["p"]
	var f: Vector2 = v["f"]
	var d: Vector3 = v.get("nr", Vector3(0.0, v["c"], 0.0))
	var s := [x.x, d.x, z.x, p.x, 0.0, d.y, z.y, p.y + 0.003, x.z, d.z, z.z, p.z, v["y"], f.x, f.y, GUC * float(v["g"]) * float(v["son"])]
	var k := sayi * 16
	for i in 16:
		dizi[k + i] = s[i]
	sayi += 1

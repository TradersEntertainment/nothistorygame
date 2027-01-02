class_name Stage
## Sahne hareketleri (animasyon denetimi): bir karakter birine bir şey yapacaksa (yakalamak, bağlamak, vermek)
## önce yürüyerek yanına gelir, sonra eli uzanır. Eskiden pek çok sahnede askerler 3-7 m öteden bağırıp yok oluyordu
## ya da biri tek karede oyuncunun yanına ışınlanıyordu (Bölüm 4 şikâyeti; QA_DERSLER). Person, Soldier ve Hikmet'le
## çalışır (üçünün de rig'i ve face_toward'ı var). Otomatik testte (PACE dışında) hemen biter.


static func fast() -> bool:
	return GameState.autotest and not GameState.pace


## who, target'ın stop metre önüne kadar yürür (yükseklik korunur; ground verilirse varış yüksekliği oradan),
## varınca target'a döner. side: varış noktasına eklenecek yan kayma (iki kişi aynı yere yürümesin).
static func approach(who: Node3D, target: Vector3, stop := 1.3, speed := 1.6, side := Vector3.ZERO, ground := Callable()) -> void:
	if not is_instance_valid(who) or not who.is_inside_tree() or dovuste(who):
		return
	var from := who.global_position
	var flat := Vector3(target.x - from.x, 0.0, target.z - from.z)
	var d := flat.length()
	if d <= stop + 0.05 and side == Vector3.ZERO:
		# Oyuncunun yanına çağrılan kişi zaten burnunun dibindeyse geri çekilir (yüzü ekranı kaplıyordu)
		var oy := who.get_tree().get_first_node_in_group("player") as Player
		if d < stop - 0.2 and oy != null and Vector2(oy.global_position.x - target.x, oy.global_position.z - target.z).length() < 0.1:
			await oy.yuz_ara.cek(who, stop)
			if not is_instance_valid(who):
				return
		face(who, target)
		return
	var to := from + flat.normalized() * maxf(0.0, d - stop) + side
	if side == Vector3.ZERO:
		to = _bos_yer(who, target, to)
	to.y = float(ground.call(to.x, to.z)) if ground.is_valid() else from.y
	face(who, to)
	if fast():
		if not ground.is_valid():
			var pay := _basik(who, _haric(who))
			if not is_nan(pay):
				to.y = _zemin_y(who, to, _haric(who), pay)
		var jump := to - who.global_position
		if who is Person:
			(who as Person).discount_move(jump)      # ışınlama yürüme değil: gövde kayma yönüne dönmesin
		who.global_position = to      # otomatik testte doğrudan: kısa tween'in ara karesinde havada sayılıyordu (CI VISAUDIT float)
		face(who, target)
		return
	await _git(who, to, speed, ground, 6.0)
	if is_instance_valid(who):
		who.remove_meta("stage_walk")
		face(who, target)


## Yürüyenin en yüksek hızı: uzak yol `sinir` saniyeye sıkıştırılırken bundan hızlı gidilmez (60 m'yi 6 sn'de alan koşardı)
const HIZ_EN := 3.4

## approach ve walk_on_ground'un ortak yürüyüşü: katının çevresinden dolaşır, 25 m'den uzun yol 20 m'lik duraklarla yürünür (her
## parçanın yolu varınca aranır: hesap karelere yayılır), her adımda ayak zemine basar. "stage_walk" bitince çağıran kaldırır
static func _git(who: Node3D, to: Vector3, speed: float, ground: Callable, sinir: float) -> void:
	who.set_meta("stage_walk", true)
	_kay_kur(who, to)
	var from := who.global_position
	var uz := Vector2(to.x - from.x, to.z - from.z).length()
	var hiz := clampf(uz / sinir, maxf(speed, 0.1), maxf(speed, HIZ_EN))
	var haric := _haric(who)
	var pay := NAN if ground.is_valid() else _basik(who, haric)
	for q: Vector3 in _duraklar(who, from, to, ground):
		var bas := who.global_position
		var yol := _dolas(who, bas, q, ground)
		var tw := who.create_tween()
		for p: Vector3 in yol:
			tw.tween_callback(face.bind(who, p))
			tw.tween_method(_adim.bind(who, bas, p, ground, haric, pay), 0.0, 1.0, maxf(bas.distance_to(p) / (speed if yol.size() > 1 and uz <= 25.0 else hiz), 0.05 if yol.size() > 1 else 0.25))
			bas = p
		await _bitene(tw, who)
		if not is_instance_valid(who) or not who.is_inside_tree() or dovuste(who):
			return


## OYUNCUNUN İÇİNDEN GEÇİLMEZ: approach ve walk_on_ground ile yürüyen kişinin yolu oyuncuya değiyorsa YOL_PAY kadar açıktan dolanır
## (10z: ocağa geçen Kadri'nin yüzü kameranın içindeydi). Bilerek dibine gelen (donmuş oyuncuyu tutan, eline bir şey veren)
## dolanmaz: varacağı yer zaten oyuncunun dibidir. Kurulum yok, her yürüyüşte kendiliğinden. STAGE_KAY0=1: eski hâl
const YOL_PAY := 0.65
static var _kay_ac := not OS.has_environment("STAGE_KAY0")


static func _yoldaki_oyuncu(who: Node3D) -> Player:
	var pl := who.get_tree().get_first_node_in_group("player") as Player
	if pl == null or pl == who or who.is_ancestor_of(pl) or pl.camera == null or not pl.camera.current \
			or absf(pl.global_position.y - who.global_position.y) > 1.2:
		return null
	return pl


static func _kay_kur(who: Node3D, to: Vector3) -> void:
	who.remove_meta("yol_kay")
	who.remove_meta("yol_dibine")
	var pl := _yoldaki_oyuncu(who) if _kay_ac else null
	if pl and pl.frozen and Vector2(to.x - pl.global_position.x, to.z - pl.global_position.z).length() < YOL_PAY:
		who.set_meta("yol_dibine", true)


static func _kay(who: Node3D, q: Vector3, a: Vector3, b: Vector3) -> Vector3:
	if not _kay_ac or who.has_meta("yol_dibine"):
		return q
	var ofs: Vector3 = who.get_meta("yol_kay", Vector3.ZERO)
	var ist := Vector3.ZERO
	var pl := _yoldaki_oyuncu(who)
	var u := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	if pl and u != Vector3.ZERO:
		var r := Vector3(pl.global_position.x - q.x, 0, pl.global_position.z - q.z)
		var ileri := r.dot(u)
		var kalan := Vector2(b.x - q.x, b.z - q.z).length()
		var yan := Vector3(u.z, 0, -u.x)
		var l := -r.dot(yan)
		# Kalan yolun oyuncuya en yakın yeri; dolanma yarım metre önceden başlar
		if (r - u * clampf(ileri, 0.0, kalan)).length() < YOL_PAY:
			var uzak := maxf(0.0, absf(ileri) - 0.5)
			var ger := sqrt(maxf(0.0, YOL_PAY * YOL_PAY - uzak * uzak))
			if absf(l) < ger:
				ist = yan * ((ger if l >= 0.0 else -ger) - l)
	if ofs == Vector3.ZERO and ist == Vector3.ZERO:
		return q
	ofs = ofs.move_toward(ist, 3.5 * who.get_process_delta_time())
	who.set_meta("yol_kay", ofs)
	return q + ofs


## Asker dövüşe kalktı, gövdesi düellocunun elinde (combat/devir.gd): sahne yürüyüşü onu artık yürütmez ve çevirmez
static func dovuste(who: Node3D) -> bool:
	return who.get_parent() is Duelist


static func _adim(k: float, who: Node3D, a: Vector3, b: Vector3, ground: Callable, haric: Array[RID], pay: float) -> void:
	if not is_instance_valid(who) or dovuste(who):
		return
	var q := _kay(who, a.lerp(b, k), a, b)
	if ground.is_valid():
		q.y = float(ground.call(q.x, q.z))
	elif not is_nan(pay):
		q.y = _zemin_y(who, Vector3(q.x, who.global_position.y, q.z), haric, pay)
	who.global_position = q


## Tween bitene kadar bekler; yürüyen silinirse ya da tween öldürülürse de döner (`await tw.finished` o zaman hiç dönmez,
## bekleyen sahne sonsuza dek takılırdı)
static func _bitene(tw: Tween, who: Node) -> void:
	while tw and tw.is_valid() and tw.is_running() and is_instance_valid(who):
		if who is Node3D and dovuste(who as Node3D):
			tw.kill()
			return
		await (Engine.get_main_loop() as SceneTree).process_frame


static func _haric(who: Node3D) -> Array[RID]:
	var ex: Array[RID] = []
	if who is CollisionObject3D:
		ex.append((who as CollisionObject3D).get_rid())
	for c in who.find_children("*", "CollisionObject3D", true, false):
		ex.append((c as CollisionObject3D).get_rid())
	return ex


## Kişi görünen bir zemine basıyorsa ayağının ondan yüksekliği (birkaç cm); basmıyorsa NAN: yürüyüş boyunca zemin aranmaz
static func _basik(who: Node3D, haric: Array[RID]) -> float:
	var p := who.global_position
	var h := _isin(who, p, haric)
	if h.is_empty() or absf(p.y - (h["position"] as Vector3).y) > 0.12:
		return NAN
	return p.y - (h["position"] as Vector3).y


static func _zemin_y(who: Node3D, p: Vector3, haric: Array[RID], pay: float) -> float:
	var h := _isin(who, p, haric)
	if h.is_empty() or absf((h["position"] as Vector3).y + pay - p.y) > 0.5:
		return p.y      # basamaktan yüksek (tezgâh, sandık) ya da çukur: eski yükseklik
	return (h["position"] as Vector3).y + pay


static func _isin(who: Node3D, p: Vector3, haric: Array[RID]) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.7, 0), p + Vector3(0, -1.2, 0), 1, haric)
	q.hit_from_inside = false
	var h := who.get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty() or not Unclip.standable(h["collider"], int(h["shape"])):
		return {}
	return h


## Uzun yolun ara durakları (20 m arayla; bir evin içine düşen durak yana kayar), sonuncusu hedef
static func _duraklar(who: Node3D, from: Vector3, to: Vector3, ground: Callable) -> Array[Vector3]:
	var son: Array[Vector3] = [to]
	var d := Vector3(to.x - from.x, 0, to.z - from.z)
	if not _dolas43 or d.length() <= 25.0:
		return son
	var n := ceili(d.length() / 20.0)
	var yan := d.normalized().cross(Vector3.UP)
	var out: Array[Vector3] = []
	for i in range(1, n):
		var q := from.lerp(to, float(i) / n)
		for o: float in [0.0, 1.5, -1.5, 3.0, -3.0, 5.0, -5.0, 8.0, -8.0]:
			var p := q + yan * o
			if ground.is_valid():
				p.y = float(ground.call(p.x, p.z))
			if _acik_mi(who, p):
				q = p
				break
		out.append(q)
	out.append(to)
	return out


static func _acik_mi(who: Node3D, p: Vector3) -> bool:
	var sk := PhysicsShapeQueryParameters3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.3
	kap.height = 1.1
	sk.shape = kap
	sk.collision_mask = 1
	sk.collide_with_areas = false
	var uzay := who.get_world_3d().direct_space_state
	var y := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p + Vector3(0, -6.0, 0), 1))
	var q := p if y.is_empty() else Vector3(p.x, (y["position"] as Vector3).y, p.z)
	sk.transform = Transform3D(Basis(), q + Vector3(0, 0.45 + kap.height * 0.5, 0))
	for h: Dictionary in uzay.intersect_shape(sk, 6):
		var k: Object = h["collider"]
		if k is StaticBody3D and not str((k as Node).name).begins_with("Interact") and not who.is_ancestor_of(k as Node) and (_engel(k as Node) or _dunya_kati(k as Node, int(h["shape"]))):
			return false
	return true


## G43 DOLAŞMA: approach düz çizgide yürütüyordu; aradaki katının (35o kalas yığını, tezgâh, sandık) içinden geçiliyordu. Düz yol
## kapalıysa 0,4 m'lik ızgarada (A*) katının çevresinden dolaşılır, köşeler görüş çizgisiyle düzleşir. Yol yoksa (hedef kapalı bir
## yerde) düz gidilir (eskisi). Dönüş: sırayla uğranacak noktalar, sonuncusu hedef. STAGE_DOLAS0=1: hep düz
static var _dolas43 := not OS.has_environment("STAGE_DOLAS0")
const D_HUCRE := 0.4
const D_PAY := 3.2           # ızgaranın iki ucun dışına taşan payı (m)
const D_DUGUM := 900

## Dünyanın evi, suru (WorldWalk'un "WalkSolids"ı: bütün dünya tek gövde, görünür çocuğu yok; İstanbul v2'nin gövdeleri):
## yürüyenler içinden geçiyordu. Arazi yüzleri engel değildir
static func _dunya_kati(k: Node, sekil: int) -> bool:
	if not k is CollisionObject3D:
		return false
	var co := k as CollisionObject3D
	var own := co.shape_find_owner(sekil)
	if k.name == "WalkSolids":
		var ww := k.get_parent().get_node_or_null("WorldWalk") as WorldWalk
		return ww != null and ww._src.has(own)
	if co.shape_owner_get_shape_count(own) == 0 or co.shape_owner_get_shape(own, 0) is HeightMapShape3D:
		return false
	var q := k.get_parent()
	while q != null:
		if q is IstSehir:
			return true
		q = q.get_parent()
	return false


## Çarpışan gövde görünen bir şey mi: kendi görünür ağı olan katı (Unclip.visible_body) ya da ağı yanında duran eşya ("esya":
## Props.make_solid / solid_model, 35o kalas yığını; 0 = her zaman). Yalnız oyuncuyu durduran görünmez sınır engel sayılmaz
static func _engel(k: Node) -> bool:
	if Unclip.visible_body(k):
		return true
	if not k.has_meta("esya"):
		return _gizli_kati(k)
	var i := int(k.get_meta("esya"))
	if i == 0:
		return true
	var o := instance_from_id(i)
	return o is Node3D and (o as Node3D).is_visible_in_tree()


## Kendi kutusu gizli, yerinde gerçek modeli duran katı (Props.solid + `get_child(0).visible = false`: 8'in rafları, masalar,
## varil yığınları): ajan rafların içinden dümdüz geçiyordu. Çok yüksek ya da çok uzun gizli kutu alan sınırıdır, sayılmaz
## Kutunun biçimi bir kez bakılıp saklanır; görünürlüğü her seferinde sorulur (sahne içinde açılıp kapanan eşya)
static func _gizli_kati(k: Node) -> bool:
	if k.has_meta("gizli_kati"):
		return k.get_meta("gizli_kati") and (k as Node3D).is_visible_in_tree()
	var ok := false
	if k is StaticBody3D:
		var gizli := false
		var kutu := Vector3.ZERO
		for c in k.get_children():
			if c is GeometryInstance3D and not (c as GeometryInstance3D).visible:
				gizli = true
			elif c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
				kutu = ((c as CollisionShape3D).shape as BoxShape3D).size
		ok = gizli and kutu.y > 0.45 and kutu.y <= 3.0 and maxf(kutu.x, kutu.z) <= 12.0
	k.set_meta("gizli_kati", ok)
	return ok and (k as Node3D).is_visible_in_tree()


## Durulacak yer bir eşyanın içindeyse (35o: dülger kağnının kasasında duruyordu) hedefin çevresinde, aynı uzaklıkta en
## yakın boş yere kayar; boş yer yoksa eski yer
static func _bos_yer(who: Node3D, target: Vector3, to: Vector3, hepsi := false) -> Vector3:
	var sk := PhysicsShapeQueryParameters3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.28
	kap.height = 1.1
	sk.shape = kap
	sk.collision_mask = 1
	sk.collide_with_areas = false
	var uzay := who.get_world_3d().direct_space_state
	var v := Vector3(to.x - target.x, 0, to.z - target.z)
	for k in 13:
		var a := deg_to_rad(15.0 * ((k + 1) / 2) * (1 if k % 2 else -1))
		var q := Vector3(target.x, to.y, target.z) + v.rotated(Vector3.UP, a)
		sk.transform = Transform3D(Basis(), q + Vector3(0, 0.4 + kap.height * 0.5, 0))
		var bos := true
		for h: Dictionary in uzay.intersect_shape(sk, 6):
			var c := h["collider"] as Node
			if c is StaticBody3D and not str(c.name).begins_with("Interact") and (hepsi or _engel(c) or _dunya_kati(c, int(h["shape"]))) and not who.is_ancestor_of(c):
				bos = false
				break
		if bos:
			return q
	return to


static func _dolas(who: Node3D, from: Vector3, to: Vector3, ground: Callable, hepsi := false) -> Array[Vector3]:
	var duz: Array[Vector3] = [to]
	var uz := Vector2(to.x - from.x, to.z - from.z).length()
	if not _dolas43 or uz < 0.6 or uz > 25.0:
		return duz
	var yol := _dolas_ara(who, from, to, ground, hepsi, D_PAY, D_DUGUM)
	if yol.is_empty():            # 8: raf 8 m uzun, ucu ilk ızgaranın dışında kalıyordu
		yol = _dolas_ara(who, from, to, ground, hepsi, D_PAY * 2.8, D_DUGUM * 2)
	return yol if not yol.is_empty() else duz


## hepsi: oyuncunun yolu (walk_player): görünür görünmez her katı engeldir, çünkü oyuncuyu durdurur. Yol yoksa boş döner
static func _dolas_ara(who: Node3D, from: Vector3, to: Vector3, ground: Callable, hepsi: bool, pay: float, dugum: int) -> Array[Vector3]:
	var duz: Array[Vector3] = [to]
	var uzay := who.get_world_3d().direct_space_state
	var sk := PhysicsShapeQueryParameters3D.new()
	var kap := CapsuleShape3D.new()
	kap.radius = 0.33 if hepsi else 0.24
	kap.height = 1.1
	sk.shape = kap
	sk.collision_mask = 1
	sk.collide_with_areas = false
	var haric: Array[RID] = []
	if who is CollisionObject3D:
		haric.append((who as CollisionObject3D).get_rid())
	var ac := func(x: float, z: float) -> bool:      # bu noktada durulur mu
		var a := Vector2(x - from.x, z - from.z).length()
		var b := Vector2(x - to.x, z - to.z).length()
		if a < 0.45 or b < 0.45:
			return true      # iki uç betiğin seçtiği yer
		var y: float = float(ground.call(x, z)) if ground.is_valid() else lerpf(from.y, to.y, a / maxf(a + b, 0.01))
		if hepsi:        # eğimli yerde zemin engel sanılmasın
			var yr := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y + 0.6, z), Vector3(x, y - 1.4, z), 1, haric))
			if not yr.is_empty():
				y = (yr["position"] as Vector3).y
		for tur in 2:
			sk.transform = Transform3D(Basis(), Vector3(x, y + 0.45 + kap.height * 0.5, z))
			var dunya := false
			for h: Dictionary in uzay.intersect_shape(sk, 6):
				var k: Object = h["collider"]
				if not k is StaticBody3D or str((k as Node).name).begins_with("Interact") or who.is_ancestor_of(k as Node):
					continue
				if hepsi or _engel(k as Node):
					return false
				dunya = dunya or _dunya_kati(k as Node, int(h["shape"]))
			if not dunya:
				return true
			if tur == 1:
				return false
			# Dünyanın yapısına değdi: yükseklik tahminse (eğim, köprü) gerçek zeminden bir daha bakılır
			var yz := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y + 0.9, z), Vector3(x, y - 2.0, z), 1, haric))
			if yz.is_empty() or absf((yz["position"] as Vector3).y - y) < 0.05:
				return false
			y = (yz["position"] as Vector3).y
		return true
	var gor := func(p: Vector3, q: Vector3) -> bool:      # p'den q'ya düz yol açık mı
		var n := maxi(1, ceili(Vector2(q.x - p.x, q.z - p.z).length() / 0.25))
		for i in range(1, n + 1):
			var r := p.lerp(q, float(i) / n)
			if not ac.call(r.x, r.z):
				return false
		return true
	if gor.call(from, to):
		return duz
	var x0 := minf(from.x, to.x) - pay
	var z0 := minf(from.z, to.z) - pay
	var nx := ceili((maxf(from.x, to.x) + pay - x0) / D_HUCRE)
	var nz := ceili((maxf(from.z, to.z) + pay - z0) / D_HUCRE)
	var ilk := Vector2i(roundi((from.x - x0) / D_HUCRE), roundi((from.z - z0) / D_HUCRE))
	var son := Vector2i(roundi((to.x - x0) / D_HUCRE), roundi((to.z - z0) / D_HUCRE))
	var g := {ilk: 0.0}
	var ata := {}
	var bitti := {}
	var acik := {}
	var sira: Array[Vector2i] = [ilk]
	var sira_f := PackedFloat64Array([Vector2(ilk - son).length()])      # HIZ: toplam değer (g + kuş uçuşu) saklı; her adımda bütün liste için yeniden hesaplanmaz
	var say := 0
	while not sira.is_empty() and say < dugum:
		say += 1
		var en := 0
		var en_f := INF
		for i in sira_f.size():
			if sira_f[i] < en_f:
				en_f = sira_f[i]
				en = i
		var u: Vector2i = sira[en]
		sira.remove_at(en)
		sira_f.remove_at(en)
		if u == son:
			break
		bitti[u] = true
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var v := u + Vector2i(dx, dz)
				if v == u or bitti.has(v) or v.x < 0 or v.y < 0 or v.x > nx or v.y > nz:
					continue
				if not acik.has(v):
					acik[v] = ac.call(x0 + v.x * D_HUCRE, z0 + v.y * D_HUCRE)
				if not acik[v]:
					continue
				var c: float = float(g[u]) + Vector2(dx, dz).length()
				if c < float(g.get(v, INF)):
					var top := c + Vector2(v - son).length()
					if not g.has(v):
						sira.append(v)
						sira_f.append(top)
					else:
						sira_f[sira.find(v)] = top      # kapanmamış (bitti'de olmayan) düğüm hep listededir
					g[v] = c
					ata[v] = u
	if not ata.has(son):
		return []
	var iz: Array[Vector3] = [to]
	var k: Vector2i = ata[son]
	while k != ilk:
		var p := Vector3(x0 + k.x * D_HUCRE, 0.0, z0 + k.y * D_HUCRE)
		p.y = float(ground.call(p.x, p.z)) if ground.is_valid() else lerpf(from.y, to.y, float(g[k]) / maxf(float(g[son]), 0.01))
		iz.push_front(p)
		k = ata[k]
	# Görüş çizgisiyle düzleştir
	var yol: Array[Vector3] = []
	var bas := from
	var i := 0
	while i < iz.size():
		var j := iz.size() - 1
		while j > i and not gor.call(bas, iz[j]):
			j -= 1
		yol.append(iz[j])
		bas = iz[j]
		i = j + 1
	return yol


## Beklenmeden başlatılmış bir approach (konuşurken yürür) bitene kadar bekler: aynı kişiye ikinci yürüyüş
## verilmeden ya da "yanına gelince" söylenecek söz başlamadan önce.
static func settle(who: Node3D) -> void:
	while is_instance_valid(who) and who.is_inside_tree() and who.get_meta("stage_walk", false):
		await who.get_tree().process_frame


## Yalnız yatay dönüş (karakter öne/arkaya yatmaz).
static func face(who: Node3D, p: Vector3) -> void:
	if dovuste(who):
		return
	if who.has_method("face_toward"):
		who.call("face_toward", p)
		return
	var to := p - who.global_position
	if Vector2(to.x, to.z).length() > 0.01:
		who.global_rotation = Vector3(0, atan2(to.x, to.z), 0)


## Kol dünyadaki bir noktaya uzanır (yakadan tutmak, kolundan yakalamak, bir şey vermek), hold sn orada kalır,
## geri çekilir. Kol IK'si: Rig.reach (Person.reach_to'nun rig'li herkes için hâli).
static func reach(who: Node3D, target: Vector3, hold := 0.5, left := false) -> void:
	var rg := Handover.rig_of(who)
	if rg == null or not who.is_inside_tree():
		return
	var arm := rg.arm_l if left else rg.arm_r
	var el := rg.elbow_l if left else rg.elbow_r
	if arm == null or el == null:
		rg.emote("point")
		return
	var turned := await work_turn(who, target)
	if not is_instance_valid(who):
		return
	rg.lock += 1
	var r0 := arm.rotation
	var e0 := el.rotation
	Rig.reach(arm, el, target, Vector3.DOWN + who.global_transform.basis.x * (-0.6 if left else 0.6))
	var r1 := arm.rotation
	var e1 := el.rotation
	arm.rotation = r0
	el.rotation = e0
	var f := fast()
	# Çizilen model de noktaya varsın: bebeğin kol açısı modelde eli göğüs hizasında bırakıyordu (Hikmet çekmeceye uzanmıyordu), kalın
	# kaftanlıda yana açıyordu (4'te Hasan leblebiye değil dışarıya uzanıyordu). GDeri _uzan_w > 0 iken eli noktaya götürür
	var ik: bool = who.get("_uzan_w") != null
	if ik:
		who.set("_uzan_hedef", target)
		who.set("_uzan_sol", left)
	var tw := who.create_tween()
	tw.tween_property(arm, "rotation", r1, 0.05 if f else 0.35).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(el, "rotation", e1, 0.05 if f else 0.35)
	if ik:
		tw.parallel().tween_property(who, "_uzan_w", 1.0, 0.05 if f else 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.05 if f else hold)
	tw.tween_callback(func() -> void: rg.uzandi = Time.get_ticks_msec())
	tw.tween_property(arm, "rotation", r0, 0.05 if f else 0.3).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(el, "rotation", e0, 0.05 if f else 0.3)
	if ik:
		tw.parallel().tween_property(who, "_uzan_w", 0.0, 0.05 if f else 0.3).set_trans(Tween.TRANS_SINE)
	await _bitene(tw, who)
	if not is_instance_valid(who):
		return
	if rg:
		rg.lock = maxi(0, rg.lock - 1)
	if turned:
		work_end(who)


## Noktaya yakın kol: Stage.reach'in left'i (kol gövdenin önünden çaprazlanmasın)
static func yakin_kol(who: Node3D, target: Vector3) -> bool:
	return who.to_local(target).x < -0.05


## Oyuncunun kolu/omzu hizası (yakalayan buraya uzanır): kameranın biraz altı ve yanı.
static func player_arm(player: Player, left := false) -> Vector3:
	return player.camera.global_transform * Vector3(-0.3 if left else 0.3, -0.45, -0.15)


## Oyuncu yerinden kıpırdamadan bakışını at'a yumuşakça çevirir (boru sesi, patlama: görülecek şey kadraja girsin). Testte anında
## tut: bu kadar sn replik bakışı konuşana çevirmez ("Barikat yarıldı" denirken barikata bakılsın)
static func oyuncu_don(player: Player, at: Vector3, sn := 1.0, tut := 0.0) -> void:
	if tut > 0.0:
		player.set_meta("bakis_tut", true)
		player.get_tree().create_timer(tut, false).timeout.connect(func() -> void:
			if is_instance_valid(player) and player.has_meta("bakis_tut"):
				player.remove_meta("bakis_tut"))
	if fast() or sn <= 0.0:
		player.face(at)
		return
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	player.face(at)
	var y1 := player.rotation.y
	var x1 := player.camera.rotation.x
	player.rotation.y = y0
	player.camera.rotation.x = x0
	var tw := player.create_tween()
	tw.tween_method(func(u: float) -> void:
		player.rotation.y = lerp_angle(y0, y1, u)
		player.camera.rotation.x = lerpf(x0, x1, u), 0.0, 1.0, sn).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Yerdeki işe çömelir, bakışı işte kalır: önce bakıp sonra çömelince göz alçalıyor, bakış işin önündeki boş toprağa düşüyordu (30o:
## yaralının bacağı sarılırken ekranda yalnız yer vardı). derin, sn: Player.duck · yakin > 0: bu kadar yanına sokulur (m, yatay)
static func egil_bak(player: Player, at: Vector3, derin := 0.75, sn := 0.9, yakin := 0.0) -> void:
	if fast():
		player.face(at)
		return
	var don := 0.3
	var p0 := player.global_position
	var yol := Vector3(at.x - p0.x, 0, at.z - p0.z)
	var git := yol.normalized() * maxf(0.0, yol.length() - yakin) if yakin > 0.0 else Vector3.ZERO
	if git.length() > 0.02:
		var c := player.move_and_collide(git, true)
		if c != null:
			git = git.normalized() * maxf(0.0, c.get_travel().length() - 0.03)
	var to := at - (p0 + git)
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	var y1 := atan2(-to.x, -to.z)
	var x1 := atan2(to.y - (player.eye_rest - derin), maxf(0.05, Vector2(to.x, to.z).length()))
	player.duck(derin, sn)
	var onceki := [0.0]
	var tw := player.create_tween()
	tw.tween_method(func(u: float) -> void:
		player.rotation.y = lerp_angle(y0, y1, u)
		player.camera.rotation.x = lerpf(x0, x1, u)
		player.global_position += git * (u - float(onceki[0]))
		onceki[0] = u, 0.0, 1.0, don).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Oyuncu kendi ayağıyla (fizikle) bir noktaya yürür; aradaki tezgâh, masa, yığın dolaşılır (10Z: tezgâha dayanıp 3 sn
## yerinde yürüyor, kazanı 3 m öteden karıştırıyordu), takılırsa beklemeden durur. Target'ın stop metre önünde durur ve
## look'a döner. Sahne bir şeyi "Tolga yapar" diyorsa (çatlağa bant, namluya barut, fitile çakmak) 5 m öteden
## yapılmasın (Bölüm 4'teki chapter4._walk_to'nun ortak hâli). En çok max_t sn sürer; otomatik testte ışınlanır.
static func walk_player(player: Player, target: Vector3, stop := 0.9, look := Vector3.INF, max_t := 6.0) -> void:
	var pp := player.global_position
	var flat := Vector3(target.x - pp.x, 0.0, target.z - pp.z)
	var to := pp + flat.normalized() * maxf(0.0, flat.length() - stop) if flat.length() > stop else pp
	var lk := look if look != Vector3.INF else Vector3(target.x, target.y if target.y > pp.y + 0.5 else pp.y + 1.4, target.z)
	if flat.length() - stop < 0.25:
		player.face(lk)
		return
	if fast():
		player.global_position = Vector3(to.x, pp.y, to.z)
		player.face(lk)
		return
	if stop > 0.3:
		to = _bos_yer(player, target, to, true)
	var yol := _dolas(player, pp, to, Callable(), true)
	player.face(Vector3(yol[0].x, pp.y + 1.5, yol[0].z))
	if yol.size() > 1:
		var uzun := 0.0
		var bas := pp
		for p: Vector3 in yol:
			uzun += Vector2(p.x - bas.x, p.z - bas.z).length()
			bas = p
		max_t = maxf(max_t, uzun / Player.WALK + 1.2)
	var mode := player.move_mode
	var was_frozen := player.frozen
	player.move_mode = "script"
	player.frozen = false
	var t := 0.0
	var tree := player.get_tree()
	var i := 0
	var takili := 0.0
	while t < max_t and is_instance_valid(player):
		var d := Vector3(yol[i].x - player.global_position.x, 0.0, yol[i].z - player.global_position.z)
		if d.length() < 0.25:
			i += 1
			if i >= yol.size():
				break
			continue
		player.script_velocity = d.normalized() * Player.WALK
		var onceki := player.global_position
		await tree.physics_frame
		if tree.paused or not is_instance_valid(player):
			continue
		var dt := player.get_physics_process_delta_time()
		t += dt
		if i > 0:                 # köşeyi dönerken baş da döner
			player.rotation.y = lerp_angle(player.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-7.0 * dt))
		var gitti := Vector2(player.global_position.x - onceki.x, player.global_position.z - onceki.z).length()
		takili = takili + dt if gitti < Player.WALK * dt * 0.15 else 0.0
		if takili > 0.35:
			break                 # bir şeye dayandı: yerinde yürümesin
	if is_instance_valid(player):
		player.script_velocity = Vector3.ZERO
		player.move_mode = mode
		player.frozen = was_frozen
		player.face(lk)


## Elde tokmak, n kez kalkıp iner (kalas, kazık, direk çakarken): kameranın sağ altında geçici bir tokmak. Her inişte
## on_hit (varsa) çağrılır. Otomatik testte hızlı. Beklenebilir; beklenmeden de çalışır.
static func hammer_swings(player: Player, n := 3, on_hit := Callable()) -> void:
	if player == null or player.camera == null or not player.is_inside_tree():
		return
	var hm := Node3D.new()
	hm.set_meta("transient", true)
	player.camera.add_child(hm)
	hm.position = Vector3(0.22, -0.3, -0.55)
	hm.rotation_degrees = Vector3(-40, 0, -10)
	Props.cyl(hm, 0.014, 0.32, Vector3(0, -0.06, 0), Color("6a4a2c"), Vector3.ZERO, 6)
	Props.cyl(hm, 0.045, 0.14, Vector3(0, 0.1, 0), Color("8a6a44"), Vector3(0, 0, 90), 8)
	Props.strip_outlines(hm)
	# G38: gerçek tokmak, oyuncunun sol elinde (kameranın sağında elsiz, havada iniyordu)
	var elde := EsyaModel.alet(hm, "esya_tokmak", 65.0, 0.0, AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.4, 0.2))) != null and player.free_hold == Vector3.INF
	var tuttu := [Vector3.INF]      # elin son yazdığımız yeri: bölüm araya girip eli başka işe verirse karışılmaz
	var tut := func(_v: float):
		if elde and is_instance_valid(player) and is_instance_valid(hm) and player.free_hold == tuttu[0]:
			player.sol_tut(hm.position, hm.basis.y)
			tuttu[0] = player.free_hold
	var birak := func():
		if elde and is_instance_valid(player) and player.free_hold == tuttu[0]:
			player.free_hold = Vector3.INF
	if elde:
		hm.position = Vector3(-0.2, -0.3, -0.55)
	var f := fast()
	for k in n:
		if not is_instance_valid(hm):
			birak.call()
			return
		var tw := hm.create_tween()
		tw.tween_property(hm, "rotation_degrees", Vector3(55, 0, -10), 0.03 if f else 0.16).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_method(tut, 0.0, 1.0, 0.03 if f else 0.16)
		tw.tween_property(hm, "rotation_degrees", Vector3(-40, 0, -10), 0.03 if f else 0.09).set_ease(Tween.EASE_IN)
		tw.parallel().tween_method(tut, 0.0, 1.0, 0.03 if f else 0.09)
		await _bitene(tw, hm)
		if on_hit.is_valid():
			on_hit.call(k)
		if is_instance_valid(player):
			player.shake(0.03)
	birak.call()
	if is_instance_valid(hm):
		hm.queue_free()


# ---------------------------------------------------------------- ortak parçalar (Bölüm 2, tur 2; bütün oyuna yayılır)
# ---------------------------------------------------------------- bakış / iş ayrımı
# İskelette bel eklemi yok: look_target verilen kişinin BÜTÜN gövdesi hedefe döner. İş yapan (sürgü kaldıran, yük
# taşıyan, aletle çalışan, yürüyen) kişi oyuncuya bakarken işini sırtında bırakıyordu (8y kapı nöbetçisi). gaze_dir,
# Person ve Soldier'ın look_target dönüşünü işe göre yönlendirir: konuşma bakışlarına dokunmaz.

## Bu etkinliklerde (boşta, yük taşıma, oturuş) look_target gövdeyi çevirebilir; öbürlerinde (alet işi, kürek, uyku...) çevirmez.
const GAZE_FREE_ACT := ["", "carry", "sit", "sit_ground", "write", "write_desk", "sit_astride", "read_ground"]
## Bu etkinliklerde gövde konuşurken de dönmez: oturağa ve küreğe bağlıdır (kürekçi oyuncuya dönünce bacakları bordadan dışarı
## çıkıyor, eli kürekten kopuyordu: 44b). Kişiyi çeviren sahnedir.
const GAZE_FIXED_ACT := ["row"]


## İş odağı aç/kapa (grip_hold dışındaki işler için: kapı kanadı çekmek, kol çevirmek): açıkken look_target gövdeyi
## çevirmez, gövde at'a (dünya noktası; verilmezse olduğu yerde) döner. Her work_begin için bir work_end.
static func work_begin(who: Node3D, at := Vector3.INF) -> void:
	if is_instance_valid(who) and "work_focus" in who:
		who.work_focus += 1
		if at != Vector3.INF:
			who.work_at = at


static func work_end(who: Node3D) -> void:
	if is_instance_valid(who) and "work_focus" in who:
		who.work_focus = maxi(0, who.work_focus - 1)
		if who.work_focus == 0:
			who.work_at = Vector3.INF


## Uzanma gibi hedefe kilitli bir işe girerken look_target gövdeyi hedeften başka yöne (oyuncuya) çevirmişse kolun
## uzanış açısı yanlış kalırdı (hedef omuz arkasında, el havaya): önce gövde hedefe döner (work_begin; çağıran işi bitirince
## work_end). Döner: work_begin yapıldı mı. Otomatik testte (PACE dışı) hemen döner.
static func work_turn(who: Node3D, target: Vector3) -> bool:
	if not is_instance_valid(who) or not ("work_focus" in who) or who.get("look_target") == null or not who.is_inside_tree():
		return false
	var to := target - who.global_position
	to.y = 0.0
	var fwd := who.global_transform.basis.z
	fwd.y = 0.0
	if to.length() < 0.4 or fwd.length() < 0.01 or fwd.normalized().angle_to(to.normalized()) < deg_to_rad(50.0):
		return false
	if fast():
		face(who, target)
		work_begin(who, target)
		return true
	work_begin(who, target)
	for i in 40:
		await who.get_tree().process_frame
		if not is_instance_valid(who):
			return true
		var f2 := who.global_transform.basis.z
		f2.y = 0.0
		if f2.normalized().angle_to(to.normalized()) < deg_to_rad(15.0):
			break
	return true


## look_target'in gövdeyi çevireceği yatay yön (kişinin ebeveyn çerçevesinde). Vector3.ZERO: çevirme.
## to: hedefe yön (yerel, yatay); mv: bu karedeki yerel yer değişimi; act: iş hareketi; talking: kişi konuşuyor.
##  1) Yürüyen (>0.35 m/s; yürürken 0.25'e dek) kişi (konuşurken de) gittiği yöne bakar (geri geri yürüyecekse meta "walk_back").
##  2) work_focus > 0 (grip_hold): gövde işin noktasına (work_at) döner; noktası yoksa olduğu yerde kalır.
##  3) Alet işi yapan ve konuşmayan kişi gövdesini çevirmez (konuşurken döner).
##  4) Öbürleri: hedefe döner (konuşma bakışı, değişmedi).
static func gaze_dir(who: Node3D, act: String, talking: bool, to: Vector3, mv: Vector3, delta: float) -> Vector3:
	if delta > 0.0 and not who.has_meta("walk_back"):
		var hv := Vector3(mv.x, 0.0, mv.z)
		# rig.gd yürüme animasyonu 0,35 m/sn'de başlar: eşik aynı (bu hızda gövde "ay yürüyüşü" yapmasın). Histerezis:
		# yürürken 0,25'e düşene dek yürüyüş sayılır (eşikte yön titremez)
		var was_walk := who.has_meta("gaze_walk")
		if hv.length() / delta > (0.25 if was_walk else 0.35) and hv.length() < 2.0:
			if not was_walk:
				who.set_meta("gaze_walk", true)
				who.set_meta("gaze_walk_t", GameState.play_time)      # yürüyüş başı: Person ilk 0,3 sn gövdeyi hızlı döndürür
			return hv
		if was_walk:
			who.remove_meta("gaze_walk")
	if int(who.get("work_focus")) > 0:
		var wa = who.get("work_at")
		if wa is Vector3 and wa != Vector3.INF:
			var d: Vector3 = wa - who.global_position
			var par := who.get_parent() as Node3D
			if par:
				d = par.global_transform.basis.inverse() * d
			d.y = 0.0
			return d if d.length() > 0.25 else Vector3.ZERO
		return Vector3.ZERO
	if act in GAZE_FIXED_ACT:
		return Vector3.ZERO
	if not act in GAZE_FREE_ACT:
		# 3 m içindeki muhatap (Tolga yanındaysa) konuşma sayılır: SAYFACE'e takılmadan dönüp bakar
		talking = talking or to.length() < 3.0
		# Alet işi: yalnız konuşurken Tolga'ya döner, konuşma bitince işinin yönüne (dönmeden önceki yön) geri döner
		if who.has_meta("gaze_seen") and absf(angle_difference(float(who.get_meta("gaze_seen")), who.rotation.y)) > 0.6 * maxf(delta * 60.0, 1.0):
			who.remove_meta("gaze_home")      # sahne betiği kişiyi başka yöne çevirdi: eski yönü geçersiz
		who.set_meta("gaze_seen", who.rotation.y)
		if talking:
			if not who.has_meta("gaze_home"):
				who.set_meta("gaze_home", who.rotation.y)
			who.set_meta("gaze_idle", 0.0)
			return to
		if who.has_meta("gaze_home"):
			# konuşma aralarında (Tolga'nın repliği) dönüp durmasın: 2,5 sn susarsa işine döner
			var idle := float(who.get_meta("gaze_idle", 0.0)) + delta
			who.set_meta("gaze_idle", idle)
			if idle < 2.5:
				return to
			var h := float(who.get_meta("gaze_home"))
			if absf(angle_difference(who.rotation.y, h)) < 0.05:
				who.remove_meta("gaze_home")
				return Vector3.ZERO
			return Vector3(sin(h), 0.0, cos(h))
		return Vector3.ZERO
	return to


# Eller nesneye, ayaklar zemine, halatın iki ucu bir yere bağlı: havada iş yapan, havada duran, havada gerili ip kalmasın.

static var _rope_mat: StandardMaterial3D


## Eli nesneye oturt: who'nun (rig'li Soldier/Person) eli frame'in yerelindeki noktaya uzanır (Rig.reach). Bir nokta: ona
## yakın el; iki nokta: iki el, kollar çaprazlanmadan. Kişinin kendi pozu yazıldıktan SONRA çağrılır (yüksek
## process_priority'li bir _process'te ya da grip_hold ile). Döner: avucun hedefe kalan en büyük uzaklığı (m).
## Örnek: Stage.grip(asker, kirik_kol, [Vector3(0, 1, 1.1), Vector3(0, 1, 1.6)]) — ırgat kolu, kürek, halat, kıç aynası.
## tut (G38, modelin eli; yönler ve kaydırma çerçevenin yerelinde, yarıçap metre): "eksen" tutulan çubuğun yönü ("eksenler":
## nokta başına), "r" yarıçapı, "kay" noktadan çubuğun ortasına, "normal" elden çubuğa yön, "it" (çubuğu itiyor: bilek geriye bükük,
## parmaklar üstten sarar), "top" (iki avucun arasında yuvarlak yük). Verilmezse iki yakın nokta aynı çubuğun üstünde sayılır.
static func grip(who: Node3D, frame: Node3D, pts: Array, tut := {}) -> float:
	var rg := Handover.rig_of(who)
	if rg == null or rg.arm_l == null or rg.arm_r == null or rg.elbow_l == null or rg.elbow_r == null or pts.is_empty():
		return INF
	var w: Array = []
	for p: Vector3 in pts:
		w.append(frame.to_global(p) if frame else p)
	var al := rg.arm_l
	var ar := rg.arm_r
	var pairs: Array = []
	if w.size() == 1:
		var left: bool = al.global_position.distance_to(w[0]) < ar.global_position.distance_to(w[0])
		pairs.append([al if left else ar, rg.elbow_l if left else rg.elbow_r, w[0]])
	else:
		var straight: bool = al.global_position.distance_to(w[0]) + ar.global_position.distance_to(w[1]) <= \
			al.global_position.distance_to(w[1]) + ar.global_position.distance_to(w[0])
		pairs.append([al, rg.elbow_l, w[0] if straight else w[1]])
		pairs.append([ar, rg.elbow_r, w[1] if straight else w[0]])
	var err := 0.0
	for pr: Array in pairs:
		var arm: Node3D = pr[0]
		var out := arm.global_position - who.global_position
		out.y = 0.0
		err = maxf(err, Rig.reach(arm, pr[1], pr[2], Vector3.DOWN + (out.normalized() * 0.6 if out.length() > 0.01 else Vector3.ZERO)))
	_temas_yaz(rg, frame, pts, w, pairs, tut)
	return err


const TEMAS_R := 0.022      # verilmeyen yarıçap: ip, ince sap (m)

## Tutulan noktalar modelin eline de verilir (Rig.temas → GDeri._temas_el)
static func _temas_yaz(rg: Rig, frame: Node3D, pts: Array, w: Array, pairs: Array, tut: Dictionary) -> void:
	var kare := Engine.get_process_frames()
	var cubuk := pts.size() == 2 and (w[0] as Vector3).distance_to(w[1]) < 1.0
	for pr: Array in pairs:
		var i := w.find(pr[2])
		var p: Vector3 = pts[i]
		var ek: Vector3 = tut.get("eksen", Vector3.ZERO)
		var nr: Vector3 = tut.get("normal", Vector3.ZERO)
		var r: float = tut.get("r", TEMAS_R)
		if tut.has("eksenler"):
			ek = tut["eksenler"][i]
		elif bool(tut.get("top", false)) and pts.size() == 2:
			nr = (pts[1 - i] as Vector3) - p
			r = (w[0] as Vector3).distance_to(w[1]) * 0.5
			p += nr * 0.5
		elif ek == Vector3.ZERO and cubuk:
			ek = (pts[1] as Vector3) - (pts[0] as Vector3)
		rg.temas[0 if pr[0] == rg.arm_l else 1] = [frame, p + (tut.get("kay", Vector3.ZERO) as Vector3), ek, r, nr, kare, bool(tut.get("it", false))]


## grip'i her karede, kişinin kendi pozundan sonra uygular (bir Tween'le: Tween'ler düğümlerin _process'inden sonra
## işler). seconds < 0: grip_release(who) çağrılana ya da kişi silinene dek. Yakalayan asker, halatı tutan, kürekçi.
## Örnek: Stage.grip_hold(muhafiz, oyuncu.hand, [Vector3(0, 0.035, 0.07)], 4.0) — oyuncunun görünen bileğinden tutar.
## lean: tutarken gövde öne eğilir (radyan; kol boyu yetmeyen yakına uzanır).
static func grip_hold(who: Node3D, frame: Node3D, pts: Array, seconds := -1.0, lean := 0.0, tut := {}) -> void:
	if not is_instance_valid(who) or not who.is_inside_tree():
		return
	grip_release(who, false)
	var rg := Handover.rig_of(who)
	if rg:
		rg.lock += 1      # rig'in kendi kol jesti (konuşma, işaret) araya girmesin
	if "work_focus" in who:
		who.work_focus += 1      # iş sürerken look_target gövdeyi çevirmez (gaze_dir)
	# Fizik-3: tutuş duruşunda ayaklar yere izdüşer: Rig.update kilitli kişide ayak IK'yı izdüşüm kipinde çalıştırır
	# (Rig.update; öne eğilme orada da uygulanır: IK eğilmiş gövdeyle çözülür, sonradan eğilip ayağı kaydırmaz)
	who.set_meta("grip_lean", lean)
	# Oyuncunun bileğini tutan ona bakar (tut.bak: başka bakılacak kişi)
	var bak: Node3D = tut.get("bak")
	var ust: Node = frame
	while bak == null and ust != null:
		if ust is Player:
			bak = ust
		ust = ust.get_parent()
	var tw := who.create_tween()
	var apply := func(_t: float) -> void:
		if is_instance_valid(who) and (frame == null or is_instance_valid(frame)):
			if lean != 0.0 and rg and rg.body:
				rg.body.rotation.x = lean
			if "work_at" in who and not pts.is_empty():
				var c := Vector3.ZERO
				for q: Vector3 in pts:
					c += frame.to_global(q) if frame else q
				who.work_at = c / float(pts.size())
			grip(who, frame, pts, tut)
			if rg and rg.head and is_instance_valid(bak):
				_tutan_bas(who, rg, bak)
			# Fizik-3: kişinin kendi _process'i bu karede çalışmadıysa (süreci kapalı uzak/iş figürü) ayak izdüşümü burada:
			# önce bir önceki karenin yazdıkları geri alınır (üst üste binmesin), sonra izdüşüm. Çalıştıysa Rig.update yaptı.
			if rg and Rig.Ayak.etkin and who.is_inside_tree():
				if rg.ayak == null:
					rg.ayak = Rig.Ayak.new(rg)
				if rg.ayak._kare != Engine.get_process_frames():
					rg.ayak.geri_al()
					rg.ayak.uygula(who.get_process_delta_time(), false, true)
					if rg.ayak.mod > 0:
						rg.ayak_bilekleri()
	if seconds < 0.0:
		tw.set_loops()
		tw.tween_method(apply, 0.0, 1.0, 1.0)
	else:
		tw.tween_method(apply, 0.0, 1.0, maxf(seconds, 0.05))
		tw.tween_callback(func(): grip_release(who))
	who.set_meta("grip_tw", tw)
	if frame:
		frame.set_meta("tutan", who)      # tutulan şey tutanını bilir (oyuncunun bileği yakalandıysa eli kadrajdan inmez)


## İskeleti kilitli kişinin başını kimse çevirmez: tutanın başı tutmadan önceki yönde kalıyor, yakaladığına değil boşluğa bakıyordu
static func _tutan_bas(who: Node3D, rg: Rig, bak: Node3D) -> void:
	var kam = bak.get("camera")
	var yer: Vector3 = (kam as Node3D).global_position if kam is Node3D else bak.global_position + Vector3(0, 1.55, 0)
	var d: Vector3 = (rg.head.get_parent() as Node3D).global_basis.orthonormalized().inverse() * (yer - rg.head.global_position)
	var duz := Vector2(d.x, d.z).length()
	if duz < 0.2:
		return
	var b: Vector3 = who.get_meta("tutan_bas", rg.head.rotation)
	b = b.lerp(Vector3(clampf(-atan2(d.y, duz), -0.45, 0.4), clampf(atan2(d.x, d.z), -1.05, 1.05), 0.0), 1.0 - exp(-5.0 * who.get_process_delta_time()))
	who.set_meta("tutan_bas", b)
	rg.head.rotation = b


const KOL_IN := 0.4          # tutuşu bırakan kolların dinlenmeye inişi (sn)

## grip_hold'u bırakır (kol kişinin kendi pozuna döner; yumusak: kayarak).
static func grip_release(who: Node3D, yumusak := true) -> void:
	if not is_instance_valid(who) or not who.has_meta("grip_tw"):
		return
	var tw = who.get_meta("grip_tw")
	who.remove_meta("grip_tw")
	if tw is Tween and (tw as Tween).is_valid():
		(tw as Tween).kill()
	var rg := Handover.rig_of(who)
	if rg:
		rg.lock = maxi(0, rg.lock - 1)
	who.remove_meta("grip_lean")
	if who.has_meta("tutan_bas"):
		who.remove_meta("tutan_bas")
	if "work_focus" in who:
		who.work_focus = maxi(0, who.work_focus - 1)
		if who.work_focus == 0:
			who.work_at = Vector3.INF
	# Kollar tuttukları yerden kayarak iner (iki kol tek karede yana düşüyordu)
	if yumusak and who is Person and who.is_inside_tree() and not fast():
		if rg != null and rg.lock == 0:      # hemen ardından başka iş gelse de boş kol havada kalmaz
			rg.arm_r.rotation = Vector3(0, 0, rg.arm_rest_z)
			rg.arm_l.rotation = Vector3(0, 0, -rg.arm_rest_z)
			for e: Node3D in [rg.elbow_l, rg.elbow_r]:
				if e != null:
					e.rotation = Vector3(-0.14, 0, 0)
		(who as Person)._el_karis_bas(KOL_IN)


## Ayağı zemine oturt: kişinin iki tabanından alçak olanı zemine değecek kadar kök dikine kayar (yalnız y). ground:
## (x, z) -> dünya y; verilmezse aşağı ışın (kişinin kendi gövdesi sayılmaz). Pozu (öne yatma, adım) yazıldıktan sonra
## her karede çağrılır; kendini düzeltir (taban zemindeyse kayma 0). İten, çeken, yokuşta ya da güvertede çalışan herkes.
## Örnek: Stage.plant_feet(itici, func(x, z): return yol.y_at(x, z)). Döner: uygulanan kayma (m).
static func plant_feet(who: Node3D, ground := Callable(), max_shift := 0.45) -> float:
	var rg := Handover.rig_of(who)
	if rg == null or rg.knee_l == null or rg.knee_r == null or not who.is_inside_tree():
		return 0.0
	var low := Vector3.INF
	var gy := 0.0
	for kn: Node3D in [rg.knee_l, rg.knee_r]:
		var an := CharKit.ankle_of(kn)
		var sole := an.to_global(Vector3(0, -0.075, 0.05))
		var g := _ground_under(who, sole, ground)
		if low == Vector3.INF or sole.y - g < low.y - gy:
			low = sole
			gy = g
	var d := clampf(gy - low.y, -max_shift, max_shift)
	who.global_position += Vector3(0, d, 0)
	return d


static func _ground_under(who: Node3D, p: Vector3, ground: Callable) -> float:
	if ground.is_valid():
		return float(ground.call(p.x, p.z))
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.9, 0), p + Vector3(0, -1.2, 0))
	var ex: Array[RID] = []
	for c in who.find_children("*", "CollisionObject3D", true, false):
		ex.append((c as CollisionObject3D).get_rid())
	q.exclude = ex
	var hit := who.get_world_3d().direct_space_state.intersect_ray(q)
	return (hit["position"] as Vector3).y if not hit.is_empty() else p.y


## Halat: iki ucu bağlı (a, b parent'ın yerelinde), sag kadar sarkan, burgulu kalın ip: tek ağ, köşe rengi şeritleri
## (bir koyu bir açık, sarmal) ve dış çizgi. Ucu bir şeye bağlı olmayan, havada gerili ip kurmayın.
## Örnek: var r := Stage.rope(gemi, baba, kazik, 0.2, 0.04); hareket edince Stage.rope_to(r, [baba, ..., kazik]).
## Kullanım: fren halatı, çekme halatı, kayık bağı, vinç, çan ipi, zincir (koyu renk).
static func rope(parent: Node3D, a: Vector3, b: Vector3, sag := 0.0, r := 0.03, col := Color("b89a6a"), n := 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.set_meta("rope", [r, col])
	mi.set_meta("no_walk", true)       # WorldWalk: ip zemin değildir
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = rope_material()
	parent.add_child(mi)
	rope_to(mi, sag_points(a, b, sag, n if sag > 0.0 else 1))
	return mi


## Halatı yeni noktalardan geçirir (parent'ın yerelinde). Noktalar 5 mm'den az değiştiyse ağ yeniden kurulmaz.
static func rope_to(mi: MeshInstance3D, pts: Array) -> void:
	if not is_instance_valid(mi) or pts.size() < 2:
		return
	var last: Array = mi.get_meta("rope_pts", [])
	if last.size() == pts.size():
		var same := true
		for i in pts.size():
			if (last[i] as Vector3).distance_squared_to(pts[i]) > 0.000025:
				same = false
				break
		if same:
			return
	mi.set_meta("rope_pts", pts.duplicate())
	var spec: Array = mi.get_meta("rope", [0.03, Color("b89a6a")])
	mi.mesh = rope_mesh(pts, float(spec[0]), spec[1])


## Sarkan ipin noktaları: a'dan b'ye, ortası sag kadar aşağıda (n parça için n+1 nokta; zincir eğrisine yakın parabol).
static func sag_points(a: Vector3, b: Vector3, sag: float, n := 8) -> Array:
	var pts: Array = []
	n = maxi(1, n)
	for i in n + 1:
		var t := float(i) / n
		pts.append(a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	return pts


## Yerde kangal: düz sarmal (dıştan içe turns tur), merkez p (parent'ın yerelinde), r dış yarıçap. Üstte ip ucu.
## Örnek: Stage.rope_coil(iskele, Vector3(1, 0, 2), 0.3) — kazığın dibinde, güvertede, kayıkta.
static func rope_coil(parent: Node3D, p: Vector3, r := 0.3, turns := 3.5, thick := 0.03, col := Color("b89a6a")) -> MeshInstance3D:
	var pts: Array = []
	var steps := int(turns * 14.0)
	for i in steps + 1:
		var t := float(i) / steps
		var a := t * turns * TAU
		var rr := lerpf(r, r * 0.35, t)
		pts.append(p + Vector3(cos(a) * rr, thick + t * thick * 1.6, sin(a) * rr))
	var mi := MeshInstance3D.new()
	mi.set_meta("no_walk", true)
	mi.mesh = rope_mesh(pts, thick, col)
	mi.material_override = rope_material()
	parent.add_child(mi)
	return mi


## Bir direğe/kazığa sarılmış ip turları: center (parent yerelinde) dikey eksen, y0'dan y1'e turns tur. Dönüş: sarımın
## son noktası (ip oradan devam eder).
static func rope_wrap(parent: Node3D, center: Vector3, radius: float, y0: float, y1: float, turns := 3.0, thick := 0.032,
		col := Color("b89a6a"), phase := 0.0) -> MeshInstance3D:
	var pts: Array = []
	var steps := int(turns * 12.0)
	for i in steps + 1:
		var t := float(i) / steps
		var a := phase + t * turns * TAU
		pts.append(center + Vector3(cos(a) * radius, lerpf(y0, y1, t), sin(a) * radius))
	var mi := MeshInstance3D.new()
	mi.set_meta("no_walk", true)
	mi.set_meta("end", pts[-1])
	mi.mesh = rope_mesh(pts, thick, col)
	mi.material_override = rope_material()
	parent.add_child(mi)
	return mi


## Burgulu ip ağı: noktalardan geçen 6 yüzlü boru; ~9 cm'de bir halka.
## G38: üç bükümlü kordon: sırt köşeleri dışta ve açık, aradaki oluklar içeride ve koyu, halkalar ip boyunca döner (aynı üçgen
## sayısı). Eskiden yüzler bir açık bir koyuydu: elde ve yakında dama tahtası boyalı boru gibiydi. GDERI_HALATDOKU0=1: eskisi
static var ROPE_BUKUM := not OS.has_environment("GDERI_HALATDOKU0")

## G38 (28o halatçıları yakından: "matkap ucu gibi köşeli"): sekizgen düz boru; üç kordonun bükümü ve lifleri dokuda (renk + kabartma,
## kodda üretilir). Altı yüzlü yıldız kesitten az üçgen. GDERI_HALATAG0=1: eskisi
static var ROPE_DOKU := ROPE_BUKUM and not OS.has_environment("GDERI_HALATAG0")
const ROPE_ADIM := 2.33      # dokunun bir boyu (bir kordonun yeri) / ip yarıçapı

static var _boru_sira := {}      # HIZ: halka sayısı → üçgen sırası (yalnız halka sayısına bağlı)
static var _boru_cs := PackedFloat64Array()      # yüzlerin cos'u, ardından sin'i

static func _rope_boru(pts: Array, r: float, col: Color) -> ArrayMesh:
	const YUZ := 8
	if _boru_cs.is_empty():
		var cs := PackedFloat64Array()
		for k in YUZ + 1:
			cs.append(cos(TAU * k / YUZ))
		for k in YUZ + 1:
			cs.append(sin(TAU * k / YUZ))
		_boru_cs = cs
	var hp := PackedVector3Array()
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var m := maxi(1, int(ceil(a.distance_to(b) / 0.25)))
		for k in m:
			if k < 2 or k == m - 1:      # HIZ: düz parçanın ortasındaki halkalar aynı doğru üstünde, aynı yönde: ilk ve son ara halka yeter
				hp.append(a.lerp(b, float(k) / m))
	hp.append(pts[-1])
	var n := hp.size()
	var kose := (n + 2) * (YUZ + 1)
	var v := PackedVector3Array()
	v.resize(kose)
	var nr := PackedVector3Array()
	nr.resize(kose)
	var tg := PackedFloat32Array()
	tg.resize(kose * 4)
	var uv := PackedVector2Array()
	uv.resize(kose)
	var cl := PackedColorArray()
	cl.resize(kose)
	cl.fill(col)
	var s := 0
	var onceki := Vector3.ZERO
	var yol := 0.0
	# Uçlar yuvarlatılmış: baştan ve sondan birer dar halka
	for h in n + 2:
		var i := clampi(h - 1, 0, n - 1)
		var p := hp[i]
		if h > 1 and i > 0 and h <= n:
			yol += p.distance_to(hp[i - 1])
		var t := hp[mini(i + 1, n - 1)] - hp[maxi(i - 1, 0)]
		t = t.normalized() if t.length() > 0.0001 else Vector3.UP
		var yan := onceki - t * onceki.dot(t)
		if yan.length() < 0.001:
			yan = t.cross(Vector3.UP if absf(t.y) < 0.95 else Vector3.RIGHT)
		yan = yan.normalized()
		onceki = yan
		var ust := yan.cross(t).normalized()
		var uc := -1.0 if h == 0 else 1.0 if h == n + 1 else 0.0
		var rr := r * (0.35 if uc != 0.0 else 1.0)
		var tas := t * uc * r * 0.4
		var egim := t * uc * 2.0
		var boy := (yol + uc * r * 0.4) / (r * ROPE_ADIM)
		for k in YUZ + 1:
			var co := _boru_cs[k]
			var si := _boru_cs[YUZ + 1 + k]
			var d := yan * co + ust * si
			v[s] = p + d * rr + tas
			nr[s] = (d + egim).normalized()
			var te := ust * co - yan * si
			var q4 := s * 4
			tg[q4] = te.x
			tg[q4 + 1] = te.y
			tg[q4 + 2] = te.z
			tg[q4 + 3] = 1.0
			uv[s] = Vector2(float(k) / YUZ, boy)
			s += 1
	if not _boru_sira.has(n):
		var yeni := PackedInt32Array()
		for h in n + 1:
			for k in YUZ:
				var q := h * (YUZ + 1) + k
				yeni.append_array(PackedInt32Array([q, q + 1, q + YUZ + 2, q, q + YUZ + 2, q + YUZ + 1]))
		for uc in [0, (n + 1) * (YUZ + 1)]:      # uç kapakları
			for k in range(1, YUZ - 1):
				yeni.append_array(PackedInt32Array([uc, uc + k + 1, uc + k] if uc == 0 else [uc, uc + k, uc + k + 1]))
		_boru_sira[n] = yeni
	var ix: PackedInt32Array = _boru_sira[n]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_TANGENT] = tg
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Üç bükümlü ipin renk ve kabartma dokusu: u çevre, v boy (bir boy = bir kordon kayması; iki yönde de kesintisiz)
static func _rope_doku() -> Array:
	const N := 96
	var yuk := PackedFloat32Array()
	yuk.resize(N * N)
	for y in N:
		for x in N:
			var fk := fposmod(3.0 * x / N + float(y) / N, 1.0) * 2.0 - 1.0      # kordonun içinde -1..1
			var lif := sin(TAU * (9.0 * x / N - 5.0 * y / N) + fk * 1.5)      # lifler büküme ters yatar
			yuk[y * N + x] = sqrt(maxf(1.0 - fk * fk * 0.98, 0.0)) + lif * 0.05
	var renk := Image.create(N, N, false, Image.FORMAT_RGB8)
	var kab := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var h := yuk[y * N + x]
			var a := smoothstep(0.1, 0.85, h)
			renk.set_pixel(x, y, Color(0.5, 0.44, 0.38).lerp(Color(1.0, 1.0, 1.0), a) * (0.93 + 0.07 * sin(TAU * (9.0 * x / N - 5.0 * y / N))))
			var gx := (yuk[y * N + (x + 1) % N] - yuk[y * N + (x + N - 1) % N]) * 3.2
			var gy := (yuk[((y + 1) % N) * N + x] - yuk[((y + N - 1) % N) * N + x]) * 3.2
			var q := Vector3(-gx, gy, 1.0).normalized()
			kab.set_pixel(x, y, Color(q.x * 0.5 + 0.5, q.y * 0.5 + 0.5, q.z * 0.5 + 0.5))
	renk.generate_mipmaps()
	kab.generate_mipmaps(true)
	return [ImageTexture.create_from_image(renk), ImageTexture.create_from_image(kab)]


static func rope_mesh(pts: Array, r: float, col: Color) -> ArrayMesh:
	if ROPE_DOKU and pts.size() >= 2:
		return _rope_boru(pts, r, col)
	const SIDES := 6
	# Kalın halat (elde, yakında): adım yarıya iner, büküm sıklaşır (kör tur 28o: 9 cm'lik düz parçalar köşeli duruyordu)
	var adim := 0.045 if ROPE_BUKUM and r >= 0.03 else 0.09
	var ring_pts: Array = []
	var ring_t: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var m := maxi(1, int(ceil(a.distance_to(b) / adim)))
		for k in m:
			ring_pts.append(a.lerp(b, float(k) / m))
	ring_pts.append(pts[-1])
	var n := ring_pts.size()
	var dark := col.darkened(0.3)
	var light := col.lightened(0.08)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var rings: Array = []
	var prev_side := Vector3.ZERO
	var yol := 0.0
	for i in n:
		var p: Vector3 = ring_pts[i]
		if i > 0:
			yol += p.distance_to(ring_pts[i - 1])
		var tan: Vector3 = ((ring_pts[mini(i + 1, n - 1)] as Vector3) - (ring_pts[maxi(i - 1, 0)] as Vector3))
		tan = tan.normalized() if tan.length() > 0.0001 else Vector3.UP
		var side := prev_side - tan * prev_side.dot(tan) if prev_side != Vector3.ZERO else Vector3.ZERO
		if side.length() < 0.001:
			side = tan.cross(Vector3.UP if absf(tan.y) < 0.95 else Vector3.RIGHT)
		side = side.normalized()
		prev_side = side
		var up := side.cross(tan).normalized()
		var ring: Array = []
		for k in SIDES:
			var ang := TAU * k / SIDES + (yol * 1.044 / adim if ROPE_BUKUM else 0.0)
			ring.append((side * cos(ang) + up * sin(ang)) * (0.76 if ROPE_BUKUM and k % 2 == 1 else 1.0))
		rings.append([p, ring])
	for i in n - 1:
		var p0: Vector3 = rings[i][0]
		var p1: Vector3 = rings[i + 1][0]
		var r0: Array = rings[i][1]
		var r1: Array = rings[i + 1][1]
		for k in SIDES:
			var k2 := (k + 1) % SIDES
			var c := light if (k + i) % 2 == 0 else dark      # her halkada bir yüz kayar: sarmal burgu
			var q := [p0 + (r0[k] as Vector3) * r, p0 + (r0[k2] as Vector3) * r, p1 + (r1[k2] as Vector3) * r, p1 + (r1[k] as Vector3) * r]
			var qn := [r0[k], r0[k2], r1[k2], r1[k]]
			for j: int in [0, 1, 2, 0, 2, 3]:      # Godot'da ön yüz saat yönünde
				verts.append(q[j])
				norms.append(qn[j])
				cols.append(c if not ROPE_BUKUM else (light if (k if j == 0 or j == 3 else k2) % 2 == 0 else dark))
	# Uçlar kapalı ve yuvarlatılmış (tur 3: açık uçlu ip yerde sert kenarlı boru gibi görünüyordu)
	if n >= 2:
		for e in 2:
			var ri: int = 0 if e == 0 else n - 1
			var rp: Vector3 = rings[ri][0]
			var rr: Array = rings[ri][1]
			var tdir: Vector3 = ((ring_pts[ri] as Vector3) - (ring_pts[1 if e == 0 else n - 2] as Vector3))
			tdir = tdir.normalized() if tdir.length() > 0.0001 else Vector3.UP
			var tip := rp + tdir * r * 0.7
			for k in SIDES:
				var k2 := (k + 1) % SIDES
				var tri := [rp + (rr[k] as Vector3) * r, tip, rp + (rr[k2] as Vector3) * r]
				for j: int in [0, 1, 2, 2, 1, 0]:      # iki yüzlü: sarım yönünden bağımsız görünür
					verts.append(tri[j])
					norms.append(((tri[j] as Vector3) - rp + tdir * r * 0.3).normalized())
					cols.append(dark)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	var am := ArrayMesh.new()
	if verts.size() > 0:
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## İp malzemesi: köşe rengi, çizgi film gölgesi, dış çizgi (Props malzemesinin köşe renkli kopyası).
static func rope_material() -> StandardMaterial3D:
	if _rope_mat == null:
		_rope_mat = Props.mat(Color.WHITE).duplicate() as StandardMaterial3D
		_rope_mat.vertex_color_use_as_albedo = true
		_rope_mat.vertex_color_is_srgb = true
		if ROPE_DOKU:
			var d := _rope_doku()
			_rope_mat.albedo_texture = d[0]
			_rope_mat.normal_enabled = true
			_rope_mat.normal_texture = d[1]
			_rope_mat.normal_scale = 1.0
			_rope_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _rope_mat


## approach'un zemini izleyen hâli: who target'a (tam o noktaya) yürür, her adımda ayağı ground(x, z)'ye basar (eğimde,
## kumda doğrusal tween karakteri havada ya da gömülü yürütüyordu: VISAUDIT float). Varınca face_at'e döner (verilmezse
## yürüdüğü yöne bakar). Otomatik testte (PACE dışı) hemen varır. settle() ile beklenebilir ("stage_walk").
## Örnek: await Stage.walk_on_ground(asker, oyuncu_onu, _ground_y, 3.2, oyuncu.global_position)
static func walk_on_ground(who: Node3D, target: Vector3, ground: Callable, speed := 1.6, face_at := Vector3.INF) -> void:
	if not is_instance_valid(who) or not who.is_inside_tree() or dovuste(who):
		return
	var from := who.global_position
	var to := Vector3(target.x, float(ground.call(target.x, target.z)), target.z)
	face(who, to)
	if fast() or Vector2(to.x - from.x, to.z - from.z).length() < 0.05:
		who.global_position = to
		if face_at != Vector3.INF:
			face(who, face_at)
		return
	await _git(who, to, speed, ground, 8.0)
	if is_instance_valid(who):
		who.remove_meta("stage_walk")
		if face_at != Vector3.INF:
			face(who, face_at)


# ---------------------------------------------------------------- iş istasyonları (yayma P0)
# Bölüm 2 kızağındaki yol kenarı işlerinin (slipway._job_*) ortak hâli: figür + aleti + işlenen nesne + yerde izi.
# Kimse havaya iş yapmaz: alet elde (Items.attach_tool), nesne aletin vurduğu yerde, ayak zeminde.

const STATION_KINDS := ["hammer_log", "chop_log", "saw_log", "stir_pot", "dig", "sweep", "paint_wall", "grease_log",
	"carry_sack", "carry_crate", "carry_basket", "carry_plank", "carry_earth", "carry_barrel", "log_pair", "drink",
	"report", "coil_rope"]


## İş istasyonu kurar: at (dünya; y ground'dan) noktasında, face yönüne bakan işçi(ler) ve işi. Döner: kök düğüm
## (meta "who": figürler — canlıysa Person/Soldier, donuksa Crowd çoklu ağı). Faz: her figürün Rig saati rastgele
## başlar, yan yana iki istasyon aynı anda vurmaz.
## kind: STATION_KINDS. opts: "ground": Callable(x, z) -> y (nesneler ve ayaklar zemine oturur; canlı figürün tabanı
##   her karede zemine basar), "live" (true: canlı figür; false: Crowd donuk figürü, aleti pişmiş — ucuz, uzak sıralar
##   için; yalnız tek kişilik işler), "coat", "hat" ("bork", "turban"...), "person" (true: Person, false: Soldier;
##   taşıyıcılar hep Person), "fire" (stir_pot: kazanın altında ateş, true), "seed".
## Örnek: Stage.station(self, "hammer_log", Vector3(4, 0, 9), Vector3.LEFT, {"ground": _ground_y})
## Örnek: for i in 6: Stage.station(ordugah, ["dig", "sweep", "stir_pot"][i % 3], noktalar[i], yonler[i], {"live": false})
static func station(parent: Node3D, kind: String, at: Vector3, face_dir: Vector3, opts := {}) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(opts.get("seed", hash(Vector3i(roundi(at.x * 10), 0, roundi(at.z * 10)))))
	var ground: Callable = opts.get("ground", Callable())
	var root := Node3D.new()
	root.name = "Station_" + kind
	parent.add_child(root)
	var y0 := float(ground.call(at.x, at.z)) if ground.is_valid() else at.y
	var f := Vector3(face_dir.x, 0, face_dir.z)
	f = f.normalized() if f.length() > 0.01 else Vector3.BACK
	root.global_transform = Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), Vector3(at.x, y0, at.z))
	var live: bool = opts.get("live", true)
	var coats := [Color("7a5232"), Color("2f5fa8"), Color("b3262d"), Color("3f7a3a"), Color("c98a3a"), Color("6a5040")]
	var coat: Color = opts.get("coat", coats[rng.randi() % coats.size()])
	var hat: String = opts.get("hat", ["bork", "turban", "turban", "azap"][rng.randi() % 4])
	var who: Array = []
	var gy := func(lp: Vector3) -> float:       # yerel noktanın altındaki zemin (kökün yerelinde y)
		if not ground.is_valid():
			return 0.0
		var g := root.to_global(Vector3(lp.x, 0, lp.z))
		return float(ground.call(g.x, g.z)) - y0
	var on_ground := func(lp: Vector3) -> Vector3:
		return Vector3(lp.x, lp.y + gy.call(lp), lp.z)
	var tool := ""
	var act := ""
	var is_p := Vector3.INF     # işin noktası (kökün yerelinde) ve payı: aletin ucu buraya iner (ALETAUDIT, testte)
	var is_r := 0.3
	match kind:
		"hammer_log":
			tool = "mallet"
			act = "hammer"
			# Kütük iki takozun üstünde, tokmağın indiği yükseklikte; üstünde çakılan kama
			var b: Vector3 = on_ground.call(Vector3(0, 0, 0.62))
			for sx: float in [-0.6, 0.6]:
				Props.box(root, Vector3(0.3, 0.32, 0.36), on_ground.call(Vector3(sx, 0.16, 0.62)), Color("6a4a2e"))
			_st_log(root, b + Vector3(0, 0.5, 0), Vector3.RIGHT, 1.8, 0.19)
			Props.prism(root, Vector3(0.12, 0.14, 0.16), b + Vector3(0.05, 0.74, 0), Color("b08a5c"))
			is_p = b + Vector3(0.05, 0.74, 0)
			is_r = 0.25
			_st_chips(root, rng, on_ground, Vector3(0, 0, 0.5), 5, Color("d8c090"))
		"chop_log":
			tool = "axe"
			act = "chop"
			var b: Vector3 = on_ground.call(Vector3(0.05, 0, 0.82))
			Props.cyl(root, 0.26, 0.62, b + Vector3(0, 0.31, 0), Color("6b4a2e"), Vector3.ZERO, 9)
			Props.cyl(root, 0.24, 0.02, b + Vector3(0, 0.625, 0), Color("c8a878"), Vector3.ZERO, 9)
			_st_log(root, b + Vector3(0, 0.74, 0), Vector3.RIGHT, 0.5, 0.11)
			is_p = b + Vector3(0, 0.74, 0)
			_st_chips(root, rng, on_ground, Vector3(0, 0, 0.8), 7, Color("d8c090"))
		"saw_log":
			tool = "saw"
			act = "saw"
			var b: Vector3 = on_ground.call(Vector3(0, 0, 0.75))
			for sx: float in [-0.55, 0.55]:
				for sz: float in [-0.18, 0.18]:
					_st_rod(root, b + Vector3(sx, 0, sz), b + Vector3(sx * 0.95, 0.62, 0), 0.03, Color("5f4329"))
			_st_log(root, b + Vector3(0, 0.74, 0), Vector3.RIGHT, 1.7, 0.15)
			is_p = b + Vector3(0, 0.74, 0)
			is_r = 0.25
			_st_chips(root, rng, on_ground, Vector3(0, 0, 0.75), 8, Color("e8d4a0"), 0.03)
		"stir_pot":
			tool = "ladle"
			act = "stir"
			var b: Vector3 = on_ground.call(Vector3(0, 0, 0.8))
			# bakır kazan, sacayağı, altında odun ve köz (düz gri silindirdi; alev kazanın içinden çıkıyordu)
			var hazir: Node3D = load("res://scripts/level/mutfak.gd").kazan(root, b, 0.74, 20.0, {"ates": opts.get("fire", true)})
			if hazir == null:
				for k in 3:
					var a := k * TAU / 3.0 + 0.3
					_st_rod(root, b + Vector3(cos(a) * 0.42, 0, sin(a) * 0.42), b + Vector3(cos(a) * 0.3, 0.42, sin(a) * 0.3), 0.025, Color("2a2622"))
				Props.cyl(root, 0.36, 0.42, b + Vector3(0, 0.6, 0), Color("3a3634"), Vector3.ZERO, 12, 0.33)
				Props.cyl(root, 0.33, 0.02, b + Vector3(0, 0.79, 0), Color("8a6a3a"), Vector3.ZERO, 12)
			is_p = b + Vector3(0, 0.7, 0)
			is_r = 0.33
			if hazir:
				if opts.get("fire", true):
					Vfx.smoke_wisp(root, b + Vector3(0, 0.95, 0), 2.4)
			elif opts.get("fire", true):
				Vfx.fire(root, b + Vector3(0, 0.08, 0), 0.4)
				for k in 5:
					var a := k * 1.3
					Props.cyl(root, 0.04, 0.5, b + Vector3(cos(a) * 0.15, 0.05, sin(a) * 0.15), Color("4a3422"), Vector3(90, rad_to_deg(a), 0), 5)
		"dig":
			tool = "shovel"
			act = "dig"
			Props.ball(root, 0.45, on_ground.call(Vector3(0.75, 0.0, 0.55)), Color("5a4630"), Vector3(1.2, 0.42, 1.0), 8)
			Props.cyl(root, 0.32, 0.02, on_ground.call(Vector3(0.08, 0.005, 0.95)), Color("3a2c1e"), Vector3.ZERO, 10)
			is_p = on_ground.call(Vector3(0.08, 0.0, 0.95))
			is_r = 0.35
			_st_chips(root, rng, on_ground, Vector3(0.3, 0, 0.8), 6, Color("4a3a28"), 0.06)
		"sweep":
			tool = "broom"
			act = "sweep"
			_st_chips(root, rng, on_ground, Vector3(0.1, 0, 1.1), 9, Color("9a8a5a"), 0.05)
			is_p = on_ground.call(Vector3(0.1, 0.02, 0.85))
			is_r = 0.5
		"paint_wall":
			tool = "brush"
			act = "paint"
			var b: Vector3 = on_ground.call(Vector3(0, 0, 0.72))
			for i in 4:
				Props.box(root, Vector3(0.36, 1.6, 0.05), b + Vector3(-0.54 + i * 0.36, 0.8, 0), Color("a88058").lerp(Color("8a6440"), i % 2))
			Props.box(root, Vector3(0.7, 0.5, 0.01), b + Vector3(-0.1, 1.1, -0.03), Color("c0402a"))
			_st_bucket(root, on_ground.call(Vector3(0.45, 0, 0.25)), Color("c0402a"))
			is_p = b + Vector3(-0.1, 1.1, 0.72)
			is_r = 0.45
		"grease_log":
			tool = "brush"
			act = "paint"
			var b: Vector3 = on_ground.call(Vector3(0, 0, 0.62))
			for sx: float in [-0.7, 0.7]:
				_st_rod(root, b + Vector3(sx, 0, -0.18), b + Vector3(sx, 0.62, 0), 0.035, Color("5f4329"))
				_st_rod(root, b + Vector3(sx, 0, 0.18), b + Vector3(sx, 0.62, 0), 0.035, Color("5f4329"))
			_st_log(root, b + Vector3(0, 0.78, 0), Vector3.RIGHT, 2.0, 0.17)
			Props.box(root, Vector3(0.6, 0.012, 0.2), b + Vector3(-0.3, 0.955, 0), Color("e8cf7a"))
			_st_bucket(root, on_ground.call(Vector3(0.5, 0, 0.2)), Color("e8cf7a"))
			is_p = b + Vector3(0, 0.78, 0)
			is_r = 0.35
		"carry_sack", "carry_crate", "carry_basket", "carry_plank", "carry_earth", "carry_barrel":
			var p := _st_person(root, coat, hat, on_ground.call(Vector3.ZERO))
			p.carry(kind.substr(6))
			who.append(p)
		"log_pair":
			var log := Node3D.new()
			root.add_child(log)
			log.position = Vector3(0, gy.call(Vector3.ZERO) + 1.0, 0.45)
			_st_log(log, Vector3.ZERO, Vector3.RIGHT, 2.6, 0.15)
			for sx: float in [-0.95, 0.95]:
				var p := _st_person(root, coats[(rng.randi() + int(sx > 0)) % coats.size()], hat if sx < 0 else "turban", on_ground.call(Vector3(sx, 0, 0)))
				p.set_activity("carry")
				who.append(p)
				grip_hold(p, log, [Vector3(sx - 0.2, 0.02, 0.05), Vector3(sx + 0.2, 0.02, 0.05)], -1.0, 0.08, {"r": 0.15, "normal": Vector3.UP, "kay": Vector3(0, -0.02, -0.05)})
		"drink":
			var s := Soldier.new(coat, "stand", hat)
			root.add_child(s)
			s.position = on_ground.call(Vector3.ZERO)
			s.set_meta("no_talk", true)
			var el: Node3D = s.rig.elbow_r if s.rig else null
			if el:
				var jug := Node3D.new()
				el.add_child(jug)
				jug.position = el.get_meta("hand", Vector3(0, -0.26, 0.01)) + Vector3(0, -0.05, 0.05)
				Props.cyl(jug, 0.09, 0.22, Vector3.ZERO, Color("b86a3a"), Vector3.ZERO, 8, 0.07)
				Props.cyl(jug, 0.035, 0.08, Vector3(0, 0.14, 0), Color("a85e32"), Vector3.ZERO, 6)
				EsyaModel.testi(jug)
			var tw := s.create_tween().set_loops()
			var k := [0]
			tw.tween_interval(rng.randf_range(2.6, 4.2))
			tw.tween_callback(func():
				if s.rig and s.rig.lock == 0 and s.is_visible_in_tree():
					k[0] += 1
					s.rig.emote("sip" if k[0] % 3 != 0 else "facepalm"))
			who.append(s)
		"report":
			var a := _st_person(root, Color("3f7a3a"), "turban", on_ground.call(Vector3(-0.55, 0, 0)))
			a.rotation.y = PI * 0.5
			a.set_activity("hold_paper")
			var pp := Node3D.new()
			pp.name = "Rapor"
			a._elbow_r.add_child(pp)
			pp.position = a._elbow_r.get_meta("hand", Vector3(0, -0.27, 0.01)) + Vector3(-0.05, 0.1, 0.06)
			pp.basis = Basis(Vector3.RIGHT, deg_to_rad(-20.0)) * Basis(Vector3.BACK, PI)      # üstü okuyandan uzakta (yazı ona baş aşağı kalıyordu)
			Props.box(pp, Vector3(RAPOR_BOY.x, RAPOR_BOY.y, 0.006), Vector3.ZERO, Color("efe6cf"))
			EsyaModel.k38(pp, "esya_tezkire_acik", {"e": [Vector3(0, 0, -1), Vector3(-1, 0, 0)], "k": Vector3(0, 1, 0), "y": "merkez"})
			load("res://scripts/player/el_kagidi.gd").yaz(pp, {"boy": RAPOR_BOY * Vector2(0.78, 0.94), "satir": 9, "tohum": rng.randi() % 9999})
			var b := Soldier.new(Color("b3262d"), "stand", "azap")
			root.add_child(b)
			b.position = on_ground.call(Vector3(0.55, 0, 0))
			b.rotation.y = -PI * 0.5
			b.rig.activity = "arms_folded"
			b.set_meta("no_talk", true)
			who.append_array([a, b])
		"coil_rope":
			var p := _st_person(root, coat, hat, on_ground.call(Vector3.ZERO))
			p.set_activity("crouch")
			who.append(p)
			var c: Vector3 = on_ground.call(Vector3(0.1, 0, 0.55))
			rope_coil(root, c, 0.26, 4.0, 0.026)
			var rp := rope(root, c + Vector3(0.05, 0.08, 0), c + Vector3(0, 0.6, -0.1), 0.05, 0.022)
			var tw := p.create_tween().set_loops()
			tw.tween_method(func(_k: float) -> void:
				if is_instance_valid(p) and is_instance_valid(rp) and p.rig and p.rig.elbow_r:
					var h := root.to_local(p.rig.elbow_r.to_global(p.rig.elbow_r.get_meta("hand", Vector3(0, -0.27, 0.01))))
					rope_to(rp, sag_points(c + Vector3(0.05, 0.08, 0), h, 0.06, 6)), 0.0, 1.0, 1.0)
		_:
			push_warning("Stage.station: bilinmeyen tür " + kind)
	if tool != "":
		if live:
			var w: Node3D
			if opts.get("person", rng.randf() < 0.4):
				w = _st_person(root, coat, hat, on_ground.call(Vector3.ZERO))
				(w as Person).set_activity(act)
			else:
				w = Soldier.new(coat, "stand", hat)
				root.add_child(w)
				w.position = on_ground.call(Vector3.ZERO)
				w.set_meta("no_talk", true)
			var t_opts := {"activity": act}
			if kind == "stir_pot":
				t_opts["aim"] = root.to_global(on_ground.call(Vector3(0, 0.66, 0.8)))
				t_opts["aim_world"] = true
			w.call("give_tool", tool, t_opts)
			who.append(w)
		else:
			var xf := root.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.95, 1.05)), on_ground.call(Vector3.ZERO))
			var nodes := Crowd.place(parent, [[parent.global_transform.affine_inverse() * xf,
				{"side": "O", "coat": coat, "hat": hat if hat in ["bork", "turban"] else "bork", "arm": "tool:" + tool, "pose": act}]], true, false)
			who.append_array(nodes)
	if is_p != Vector3.INF:
		root.set_meta("is_noktasi", is_p)
		root.set_meta("is_yaricap", is_r)
		root.add_to_group("is_istasyonu" if live else "is_istasyonu_donuk")
	# Ayaklar zeminde (canlı figürler; eğimde, kütüğe dayanırken)
	if ground.is_valid():
		for w in who:
			if w is Person or w is Soldier:
				var tw := (w as Node3D).create_tween().set_loops()
				tw.tween_method(func(_k: float) -> void:
					if is_instance_valid(w) and (w as Node3D).is_visible_in_tree():
						plant_feet(w, ground, 0.25), 0.0, 1.0, 0.5)
	root.set_meta("who", who)
	return root


const RAPOR_BOY := Vector2(0.24, 0.32)


static func _st_person(root: Node3D, coat: Color, hat: String, p: Vector3) -> Person:
	var ps := Person.new({"coat": coat, "pants": Color("3a3028"), "hat": hat if hat in ["turban", "none", "kalpak"] else "turban",
		"mustache": true, "beard": randf() < 0.4, "skin": Color("d9a07a")})
	ps.set_meta("gderi_tip", "osm_isci" if ps.hat == "turban" else "")      # G25b: kadro modeli tipi
	ps.set_meta("no_talk", true)
	root.add_child(ps)
	ps.position = p
	return ps


static func _st_rod(parent: Node3D, a: Vector3, b: Vector3, r: float, col: Color, seg := 6) -> MeshInstance3D:
	var d := b - a
	if d.length() < 0.01:
		return null
	var mi := Props.cyl(parent, r, d.length(), (a + b) * 0.5, col, Vector3.ZERO, seg)
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	mi.basis = Basis(x, y, x.cross(y))
	return mi


## Yatık kütük: kabuklu gövde, iki ucunda açık renk kesik yüz.
static func _st_log(parent: Node3D, c: Vector3, along: Vector3, length: float, r: float) -> void:
	var u := along.normalized()
	_st_rod(parent, c - u * length * 0.5, c + u * length * 0.5, r, Color("7e5634"), 8)
	for sgn: float in [-1.0, 1.0]:
		_st_rod(parent, c + u * (length * 0.5 - 0.005) * sgn, c + u * (length * 0.5 + 0.012) * sgn, r * 0.92, Color("d8b888"), 8)


static func _st_bucket(parent: Node3D, p: Vector3, inside: Color) -> void:
	Props.cyl(parent, 0.15, 0.3, p + Vector3(0, 0.15, 0), Color("6b4a2e"), Vector3.ZERO, 9, 0.17)
	Props.cyl(parent, 0.155, 0.02, p + Vector3(0, 0.29, 0), inside, Vector3.ZERO, 9)


## Yere saçılmış talaş/toprak parçacıkları (yassı, zemine oturur).
static func _st_chips(parent: Node3D, rng: RandomNumberGenerator, on_ground: Callable, c: Vector3, n: int, col: Color, s := 0.08) -> void:
	for i in n:
		var p: Vector3 = on_ground.call(c + Vector3(rng.randf_range(-0.6, 0.6), 0.008, rng.randf_range(-0.45, 0.45)))
		Props.box(parent, Vector3(s, 0.012, s * 0.5), p, col, Vector3(0, rng.randf() * 180.0, 0))


# ---------------------------------------------------------------- zincir (yayma P0)
static var _link_mesh: Mesh
static var _link_tel := {}


## Zincir: iki ucu bağlı (a, b parent'ın yerelinde), sag kadar sarkan, halka halka demir zincir (her halka bir
## öncekine dik, oval); tek çoklu ağ (tek çizim). link: bir halkanın genişliği (m). Hareket ederse chain_to.
## Örnek: var z := Stage.chain(gemi, baba, capa_deligi, 0.3, 0.1) — çapa zinciri, Haliç zinciri (yakın çekim),
## makara zinciri (34o), öküz koşum zinciri (35o). Uzak çekimde Stage.rope koyu renk yeter (daha ucuz).
## G30c: tel (isteğe bağlı): halka telinin kalınlığı halka eninin oranı olarak (0: eski halka, tel = 0,2 × link; koşum
## zinciri 0,25 → 5 cm'lik halkada 1,25 cm tel, uzaktan okunur). Varsayılan çıktı değişmez (edirne_yard da kullanır).
static func chain(parent: Node3D, a: Vector3, b: Vector3, sag := 0.1, link := 0.09, col := Color("3a3a40"), tel := 0.0) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if _link_mesh == null:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.3
		tm.outer_radius = 0.5
		tm.rings = 8
		tm.ring_segments = 4
		_link_mesh = tm
	mm.mesh = _link_mesh
	if tel > 0.0:
		var key := snappedf(tel, 0.01)
		if not _link_tel.has(key):
			var tk := TorusMesh.new()
			tk.inner_radius = 0.5 - key
			tk.outer_radius = 0.5
			tk.rings = 8
			tk.ring_segments = 6
			_link_tel[key] = tk
		mm.mesh = _link_tel[key]
	mmi.multimesh = mm
	mmi.material_override = Props.mat(col)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("chain", link)
	mmi.set_meta("no_walk", true)
	parent.add_child(mmi)
	chain_to(mmi, sag_points(a, b, sag, 12 if sag > 0.0 else 1))
	return mmi


## Zinciri yeni noktalardan geçirir (parent'ın yerelinde): halkalar yay boyunca eşit aralıkla yeniden dizilir.
static func chain_to(mmi: MultiMeshInstance3D, pts: Array) -> void:
	if not is_instance_valid(mmi) or pts.size() < 2:
		return
	# HIZ: noktalar değişmediyse (rope_to gibi) bakla bakla yeniden dizilmez: duran zincir her karede baştan diziliyordu
	var last: Array = mmi.get_meta("chain_pts", [])
	if last.size() == pts.size():
		var same := true
		for i in pts.size():
			if (last[i] as Vector3).distance_squared_to(pts[i]) > 0.000004:      # 2 mm
				same = false
				break
		if same:
			return
	mmi.set_meta("chain_pts", pts.duplicate())
	var link: float = mmi.get_meta("chain", 0.09)
	var gap := link * 1.12
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector3).distance_to(pts[i + 1])
	var n := maxi(2, int(total / gap) + 1)
	var mm := mmi.multimesh
	mm.instance_count = n
	var seg := 0
	var seg_start := 0.0
	for k in n:
		var d := minf(k * gap, total)
		while seg < pts.size() - 2 and seg_start + (pts[seg] as Vector3).distance_to(pts[seg + 1]) < d:
			seg_start += (pts[seg] as Vector3).distance_to(pts[seg + 1])
			seg += 1
		var p0: Vector3 = pts[seg]
		var p1: Vector3 = pts[seg + 1]
		var sl := maxf(p0.distance_to(p1), 0.0001)
		var p := p0.lerp(p1, clampf((d - seg_start) / sl, 0.0, 1.0))
		var tan := (p1 - p0).normalized()
		var up := Vector3.UP if absf(tan.y) < 0.95 else Vector3.RIGHT
		var side := up.cross(tan).normalized()
		var ax := side if k % 2 == 0 else tan.cross(side).normalized()      # her halka öncekine dik
		var x := ax.cross(tan).normalized()
		var b := Basis(x, ax, tan) * Basis.from_scale(Vector3(link, link, link * 1.55))
		mm.set_instance_transform(k, Transform3D(b, p))

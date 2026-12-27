class_name ElEsya
## Ne yapar: kişinin elindeki eşya tek karede belirmez, tek karede kaybolmaz. al(): durduğu yerden (ağaçtaysa) ya da kuşağından
##   çıkarır; koy(): eli hedefe uzanır, değdiği karede eşya orada kalır; cebe(): küçük eşyayı kuşağına sokar; bas(): eli indirip basar.
## Nasıl kurulur: await ElEsya.koy(kisi, dunya_donusumu) · await ElEsya.al(kisi, esya, oku) · ElEsya.bas(kisi, nokta, degince).
##   Stage.grip_hold ile tuttuğu şey elinde kalacaksa: await ElEsya.eline_gecir(kisi, esya).
##   Person/Rig hold_item ve release_item bu yoldan kendiliğinden geçer (sahne bir şey yapmaz); yer verilecekse koy/al çağrılır.
##   Yalnız kişinin eli içindir; oyuncunun iki elle götürdüğü eşya: scripts/player/yerine_koy.gd (YerineKoy.gotur).
##   Person olmayan (asker, Hikmet) için kısa yol: eşya el kuşak hizasından geçerken çıkar, el kuşağa inince girer (_basit_al, _basit_cebe).
## Ayarları: aşağıdaki süreler ve kuşak yeri; CEP (kuşağa sığan en büyük eşya); esyada "kaba" imi: kuşağa girmez (dolu bardak, kâse).

const UZAN := 0.42             # elin hedefe varışı (sn)
const KUSAK := 0.34            # elin kuşağa varışı (sn)
const SOK := 0.12              # eşyanın kuşağa girişi, çıkışı (sn)
const CIKAR := 0.4             # kuşaktan gösterme duruşuna (sn)
const OTUR := 0.16             # değen eşyanın yerine oturuşu (sn)
const CEK := 0.45              # boş elin geri dönüşü (sn)
const KUSAK_YER := Vector3(0.05, 1.0, 0.19)      # kişinin önünde, elin geldiği yer (ölçek 1; +x eşyayı tutan elin yanı)
const KUSAK_ON := 0.05         # göbeğin önünden açıklığı (m)
const KALCA_PAY := 0.72        # eğilmenin kalçadan olan payı, kalanı belden (g_deri BEL_KALCA)
const EGIM_EN := 1.25          # en çok bu kadar eğilir (rad)
const EGIM_ADIMSIZ := 0.6      # bu kadar eğilmeyle yetişiyorsa adım atmaz (rad)
const EGIM_MASA := 0.3        # masa boyundaki eşyaya adım atmadan önce sayılan eğilme (rad)
const COK_EN := 0.3            # yere uzanırken kalça en çok bu kadar iner (m): yarım radyandan sonra dizler de bükülür
const ERIM := 0.93             # kolun açık boyunun kullanılan payı
const ADIM_EN := 0.6          # eğilince de yetişmeyen eşyaya en çok bu kadar adım (m)
const ADIM_HIZ := 0.8          # adımın hızı (m/sn)
const ADIM_PAY := 0.24         # adım atanın masayla, duvarla arasında kalan yer (gövdenin ortasından, m)
const EGIK_KOY := 0.35         # bundan çok eğilerek konan eşya elde değil kendi yolunda iner, el onu izler (rad)
const TEK_EL := 0.24           # iki elle okurken sol elin bırakışı (sn)
const UZAK_PAY := 1.0          # eğilmenin ve gövdenin kattığı en çok erim (m)
const DURUL_MS := 1600        # tutuşa oturmayı en çok bu kadar bekler (ms)
const DERIN := 0.17            # eşya kuşağın bu kadar içine girer (m)
const CEP := Vector2(0.36, 0.26)                 # kuşağa sığan eşyanın en uzun ve ikinci kenarı (m)
const FARK_EN := 0.45          # elin eşyanın ortasına en çok uzaklığı (uzun sopa ucundan da tutulur)
const GORUS := 16.0            # oyuncunun kamerası bundan uzaksa hareketsiz yol (m)
const DURUS := ["", "sit", "sit_ground"]         # kolu boşta olan duruşlar (Rig.activity)
const UZANDI_MS := 700         # bu kadar önce bir yere uzanan el (Stage.reach, reach_to) eşyayı oradan almıştır: kuşağa gitmez
const DUZELT := 0.35           # el vardıktan sonra kalan açıklığın bir karede kapanan payı
const GOSTER_KOL := Vector3(-0.9, 0, -0.35)      # Rig.tut_ham'ın gösterme duruşu
const GOSTER_DIRSEK := Vector3(-0.95, 0, 0)
const DUZELT_EN := 0.12        # bu düzeltmenin en çoğu (m)
const DUZLE := 0.2             # elden çıkan yaprağın kavisi bu sürede iner, alınanınki bu sürede oluşur (sn)
const DUZLE_PAY := 0.94        # düz ağa geçmeden önce kavisin inen payı

const KAVRAMA := preload("res://scripts/npc/kavrama.gd")

static var denet := Callable()      # ölçüm (tests/_cevre/koy_olc.gd): denet(ne, kisi, esya, yer), "koy" ve "al" bitince çağrılır


## Hareket görülecek mi: test hızlı yolda, kamera uzakta ya da arkası dönükse eşya eskisi gibi hemen gelir gider
static func canli(rg: Rig) -> bool:
	if rg == null or not rg.owner is Person or not _gorulur(rg.owner):
		return false
	var gd: Node = rg.owner.get_node_or_null("GDeri")
	return gd != null and gd.has_method("giyili") and gd.giyili()


static func _gorulur(p: Node3D) -> bool:
	if p == null or not p.is_inside_tree() or not p.is_visible_in_tree() or Handover.instant():
		return false
	for h in p.get_tree().get_nodes_in_group("hud"):
		if h is Hud and (h as Hud)._fade != null and (h as Hud)._fade.color.a > 0.9:
			return false      # perde kapalı: sahne açılınca eşya zaten elindedir
	var k := p.get_viewport().get_camera_3d()
	var o := p.global_position + Vector3(0, 1.0, 0)
	return k != null and k.global_position.distance_to(o) < GORUS and k.is_position_in_frustum(o)


## Aynı eşya mı (sahneler elde duranı verirken çoğu kez yeni kopyasını kurar): kutuları eşse aynıdır
static func ayni(a: Node3D, b: Node3D) -> bool:
	var u := kutu(a).size * a.scale.abs()
	var v := kutu(b).size * b.scale.abs()
	return u.length() > 0.001 and (u - v).length() < 0.12 * maxf(u.length(), v.length())


## Kuşağa, cebe, koyna sığar mı
static func cebe_sigar(m: Node3D) -> bool:
	if m == null or m.has_meta("kaba") or not m.find_children("*", "Light3D", true, false).is_empty():      # yanan şey cebe girmez
		return false
	var k := kutu(m).size * m.scale.abs()
	var a := [k.x, k.y, k.z]
	a.sort()
	return a[2] > 0.001 and a[2] <= CEP.x and a[1] <= CEP.y


## Eşyanın kendi uzayındaki kutusu (görünen ağlar)
static func kutu(m: Node3D) -> AABB:
	var ab := AABB()
	var ilk := true
	for c in m.find_children("*", "GeometryInstance3D", true, false):
		var v := c as GeometryInstance3D
		if not v.visible:
			continue
		var x := v.transform      # ağaçta olmayan eşyada da ölçülür
		var u := v.get_parent()
		while u != null and u != m and u is Node3D:
			x = (u as Node3D).transform * x
			u = u.get_parent()
		var b := x * ((v.get_meta("fxe_ham") as Mesh).get_aabb() if v.has_meta("fxe_ham") else v.get_aabb())      # kavisli yaprak: düzü
		ab = b if ilk else ab.merge(b)
		ilk = false
	return ab


## YAPRAK KAVSİ. Kâğıt elde enine kavislidir (GDeri._yaprak_kivir), bir yere konunca düzdür. GDeri kavis verdiği yaprağı buraya
## bildirir; yaprak elden çıkıp kişinin ve kameranın dışında bir yere geçince (koy, sahnenin kendi reparent'ı) kavis iner, özgün
## düz ağ döner. Durduğu yerden alınanda ("masadan" imi) kavis yumuşak oluşur
static func kivrilacak(no: int) -> void:
	var y := instance_from_id(no) as Node3D
	if y == null or not y.is_inside_tree():
		return
	if not y.tree_entered.is_connected(_yer_degisti):
		y.tree_entered.connect(_yer_degisti.bind(no), CONNECT_DEFERRED)
	var im := _im_bul(y, "masadan")
	if im != null:
		im.remove_meta("masadan")
		_kavis(y, 1.0, 0.0, DUZLE)


static func _im_bul(y: Node3D, ad: String) -> Node:
	var u: Node = y
	for i in 3:
		if u != null and u.has_meta(ad):
			return u
		u = u.get_parent() if u != null else null
	return null


static func _elde_mi(y: Node) -> bool:
	var u := y.get_parent()
	while u != null:
		if u is Camera3D or u is Player or u.get("rig") is Rig:
			return true
		u = u.get_parent()
	return false


static func _yer_degisti(no: int) -> void:
	var y := instance_from_id(no) as Node3D
	if y == null or not y.is_inside_tree() or y.is_queued_for_deletion() or not y.has_meta("fxe_kivrik") or _elde_mi(y):
		return
	y.remove_meta("fxe_kivrik")      # yeniden ele alınınca kavis baştan verilir
	var im := _im_bul(y, "duz_sure")
	_kavis(y, 0.0, 1.0, 0.0 if Handover.instant() else (float(im.get_meta("duz_sure")) if im != null else DUZLE))


## Kavisin inen payı bas'tan son'a (0 elde, 1 düz). Ağlar yaprağın düzlemine (yerel z) basılır; 1'de özgün ağ takılır
static func _kavis(y: Node3D, bas_: float, son: float, sure: float) -> void:
	if y.has_meta("kavis_tw"):
		var eski = y.get_meta("kavis_tw")
		if eski is Tween and (eski as Tween).is_valid():
			(eski as Tween).custom_step(100.0)
	var ag: Array = []
	var inv := y.global_transform.affine_inverse()
	for mi: MeshInstance3D in y.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("fxe_ham") and mi.mesh != mi.get_meta("fxe_ham"):
			ag.append([mi, mi.transform, inv * mi.get_parent_node_3d().global_transform])
	if ag.is_empty():
		return
	var c := EsyaModel.yaprak(y)
	if c.size == Vector3.ZERO:
		c = kutu(y)
	var cz := c.get_center().z
	var uygula := func(k: float) -> void:
		var s := 1.0 - k * DUZLE_PAY
		var S := Transform3D(Basis.from_scale(Vector3(1, 1, s)), Vector3(0, 0, cz * (1.0 - s)))
		for a: Array in ag:
			if is_instance_valid(a[0]):
				(a[0] as MeshInstance3D).transform = (a[2] as Transform3D).affine_inverse() * S * (a[2] as Transform3D) * (a[1] as Transform3D)
	var bitir := func() -> void:
		for a: Array in ag:
			if is_instance_valid(a[0]):
				var mi := a[0] as MeshInstance3D
				mi.transform = a[1]
				if son >= 1.0:
					mi.mesh = mi.get_meta("fxe_ham")
	if sure <= 0.0:
		bitir.call()
		return
	uygula.call(bas_)
	var tw := y.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	y.set_meta("kavis_tw", tw)
	tw.tween_method(uygula, bas_, son, sure)
	tw.tween_callback(bitir)


## Rig.hold_item kuşaktan mı çıkarsın: küçük, daha hiçbir yerde durmayan eşya; eli başka işte olmayan, ayakta ya da oturan kişi
static func alinir(rg: Rig, m: Node3D) -> bool:
	var w = rg.owner.get("_uzan_w")
	return m != null and not m.is_inside_tree() and rg.activity in DURUS and (w == null or float(w) <= 0.0) and cebe_sigar(m) \
			and Time.get_ticks_msec() - rg.uzandi > UZANDI_MS


static func eldeki(p: Person) -> Node3D:
	return _tutulan(p.rig) if p != null else null


static func _tutulan(rg: Rig) -> Node3D:
	if rg == null or not is_instance_valid(rg._held) or rg._held.get_child_count() == 0:
		return null
	return rg._held.get_child(0) as Node3D


static func _kusak(p: Person) -> Vector3:
	var y := KUSAK_YER
	var gd := p.get_node_or_null("GDeri")
	if gd != null and gd.has_method("gobek_on"):
		y.z = maxf(y.z, gd.gobek_on(y.y) + KUSAK_ON)
	return p.rig.body.global_transform * y


## Kolun yetişmediği alçak ya da uzak yere belden eğilir (Rig.bel_egim); açı omzun hedefe yetiştiği en küçük değer. 0: gerekmez
static func _egim(p: Person, h: Vector3, yan := "r") -> float:
	var o: Array = p.get_node("GDeri").omuz_erim(yan)
	if o[0] == Vector3.INF or p.rig.activity in Rig.SEATED:
		return 0.0
	var a := 0.0
	var en := [0.0, INF]      # yetişemiyorsa en çok yaklaştığı açı (yüksekteki eşyaya eğilinmez)
	while a < EGIM_EN:
		var u := ((o[0] as Vector3) + _kayma(p, a, yan)).distance_to(h)
		if u <= float(o[1]) * ERIM:
			return a
		if u < float(en[1]) - 0.004:
			en = [a, u]
		a += 0.05
	return en[0]


## Eğilse de yetişemez mi: hareket yapılmaz (kol boşa uzanır, eşya havada uçardı)
static func _uzak(p: Person, h: Vector3) -> bool:
	var o: Array = p.get_node("GDeri").omuz_erim("r")
	return o[0] == Vector3.INF or (o[0] as Vector3).distance_to(h) > float(o[1]) + UZAK_PAY


## a rad eğilince omzun dünyadaki kayması. GDeri kolu eğilmeden önce çözer, eğilme omuzu ve kolu birlikte götürür (_bel_egil):
## uzanan elin hedefinden bu kadar çıkılır (el hedefi aşıp arkasına uzanıyordu)
static func _kayma(p: Person, a: float, yan := "r") -> Vector3:
	var o: Array = p.get_node("GDeri").omuz_erim(yan)
	if absf(a) < 0.01 or o[0] == Vector3.INF:
		return Vector3.ZERO
	var ol: Array = p.get_node("GDeri").bel_kaymasi(yan) if absf(a - p.rig.bel_egim) < 0.001 else []
	if not ol.is_empty() and absf(float(ol[0]) - a) < 0.12 and float(ol[0]) > 0.05:
		return (ol[1] as Vector3) * (a / float(ol[0]))      # şu anki eğilme: çizilenden ölçülür
	var b := _bel(p)
	var on := p.global_basis.z.normalized()
	var ek := Vector3.UP.cross(on).normalized()
	var kalca := Vector3(p.global_position.x, b[0], p.global_position.z)
	var bel := Vector3(0, float(b[1]) - float(b[0]), 0)
	var ust := (o[0] as Vector3) - kalca - bel
	return bel.rotated(ek, a * KALCA_PAY) + ust.rotated(ek, a) - bel - ust - on * 0.15 * sin(a) * float(b[2]) - Vector3.UP * (_cok(a) + 0.02 * sin(a)) * float(b[2])


## Giyilen modelin kalçası ve beli (dünya y'si) ile boyunun 1,80'e oranı: çocuğun omzu kalçasına göre erişkininkinden az sarkar
static func _bel(p: Person) -> Array:
	var gd := p.get_node("GDeri")
	var sk: Skeleton3D = gd.skel
	return [(sk.global_transform * sk.get_bone_global_rest(gd._b["Hip"]).origin).y,
		(sk.global_transform * sk.get_bone_global_rest(gd._b["Waist"]).origin).y, float(gd._dunya_olcek()) / 1.8]


## a rad eğilince kalçanın alçalması (Rig.bel_cok)
static func _cok(a: float) -> float:
	return a * 0.1 + (COK_EN - EGIM_EN * 0.1) * smoothstep(0.5, EGIM_EN, a)


## Eğilerek uzanmanın süresi: yere doğru daha uzun sürer
static func _uzan_sn(a: float) -> float:
	return UZAN * (1.0 + 0.8 * smoothstep(0.5, EGIM_EN, a))


## Hedef arkada ya da çok yandaysa önce gövde döner (söz sürerken look_target başka yöne çevirmesin); döner: work_end gerekir mi
static func _don(p: Person, h: Vector3, yan := "r") -> bool:
	var isi := await _don_ham(p, h)
	if is_instance_valid(p) and p.is_inside_tree():
		await _adim(p, h, yan)
	return isi


## Eğilse de eli değmeyecekse eşyaya bir adım atar (el havada kalıyor, eşya on beş santim öteden uçup geliyordu). Masaya, duvara girmez
static func _adim(p: Person, h: Vector3, yan: String) -> void:
	var o: Array = p.get_node("GDeri").omuz_erim(yan)
	if o[0] == Vector3.INF or p.rig.activity in Rig.SEATED or p.has_meta("no_yield"):
		return
	# Masa boyundaki şeye önce yanaşır, sonra biraz eğilir; yerdekine iyice eğilir
	var eg := _egim(p, h, yan)
	if eg < EGIM_ADIMSIZ and (h - (o[0] as Vector3) - _kayma(p, eg, yan)).length() < float(o[1]) * ERIM + 0.02:
		return
	eg = minf(eg, EGIM_MASA if h.y - p.global_position.y > 0.6 * float(_bel(p)[2]) else EGIM_EN)
	var r := h - (o[0] as Vector3) - _kayma(p, eg, yan)
	var en := float(o[1]) * ERIM
	if r.length() < en + 0.02:
		return
	# Önce masaya yanaşır; masa durdurursa kalanı kenarı boyunca yana kayarak kapatır
	var yatay := 0.95 * sqrt(maxf(0.0, en * en - r.y * r.y))
	var ez := _engel_yonu(p, Vector3(r.x, 0, r.z), h.y)
	var ex := ez.cross(Vector3.UP)
	ex *= signf(r.dot(ex))
	var on := _bos_yol(p, ez, clampf(r.dot(ez) - 0.7 * yatay, 0.0, ADIM_EN), h.y)
	var kalan := r.dot(ez) - on
	var yana := _bos_yol(p, ex, clampf(r.dot(ex) - sqrt(maxf(0.0, yatay * yatay - kalan * kalan)), 0.0, ADIM_EN), h.y)
	var adim := ez * on + ex * yana
	if adim.length() < 0.04:
		return
	var eski := p.has_meta("walk_back")
	p.set_meta("walk_back", true)      # gövde kayma yönüne dönmez
	var tw := p.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(p, "global_position", p.global_position + adim, maxf(0.22, adim.length() / ADIM_HIZ))
	await tw.finished
	if is_instance_valid(p) and not eski:
		p.remove_meta("walk_back")


## d boyunca önüne masa, duvar çıkıyorsa ona dik giren yön (kenarı boyunca kayılabilsin), yoksa d'nin kendisi
static func _engel_yonu(p: Person, d: Vector3, y: float) -> Vector3:
	for yk: float in [y - 0.08, p.global_position.y + 0.45]:
		var g := Vector3(p.global_position.x, yk, p.global_position.z)
		var q := PhysicsRayQueryParameters3D.create(g, g + d)
		q.exclude = Stage._haric(p)
		var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and absf((hit["normal"] as Vector3).y) < 0.5:
			var n := (hit["normal"] as Vector3) * Vector3(-1, 0, -1)
			if n.length() > 0.1 and n.dot(d) > 0.0:
				return n.normalized()
	return d.normalized()


## e yönünde boy kadar yolun boş olan payı (m): dizde ve eşyanın durduğu yüzeyin hemen altında bakılır
static func _bos_yol(p: Person, e: Vector3, boy: float, y: float) -> float:
	for yk: float in [p.global_position.y + 0.45, y - 0.08]:
		var g := Vector3(p.global_position.x, yk, p.global_position.z)
		var q := PhysicsRayQueryParameters3D.create(g, g + e * (boy + ADIM_PAY))
		q.exclude = Stage._haric(p)
		var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			boy = minf(boy, g.distance_to(hit["position"]) - ADIM_PAY)
	return maxf(0.0, boy)


static func _don_ham(p: Person, h: Vector3) -> bool:
	if p.get("look_target") != null:
		return await Stage.work_turn(p, h)
	var to := h - p.global_position
	to.y = 0.0
	var on := p.global_basis.z
	on.y = 0.0
	if to.length() > 0.3 and on.angle_to(to) > deg_to_rad(50.0):
		p.face_toward(h)
	return false


static func _egil(p: Person, a: float, sure: float) -> void:
	if a <= 0.0 and p.rig.bel_egim <= 0.0:
		return
	var rg := p.rig
	var tw := p.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(v: float) -> void:
		rg.bel_egim = v
		rg.bel_cok = _cok(v), rg.bel_egim, a, sure)


## Eşya elde kalır, kolu tutan hareket sürer mi (kişi, eşya ve tutuş yerinde mi)
static func _elde(p, hn, m) -> bool:
	return is_instance_valid(p) and p.is_inside_tree() and is_instance_valid(hn) and p.rig._held == hn and is_instance_valid(m) \
			and m.get_parent() == hn and not m.is_queued_for_deletion()


## Eldeki eşyayı (ortası) dünyadaki noktaya götürür ve orada tutar. nokta: Callable() -> Vector3 (kişi kımıldarsa hedef de kayar)
static func _gotur(p: Person, hn, m, nokta: Callable, sure: float) -> void:
	var gd := p.get_node("GDeri")
	var el: Vector3 = gd.el_cizilen("r")
	var orta := Person._esya_orta(m)
	var fark := (el - orta).limit_length(FARK_EN) if el != Vector3.INF else Vector3.ZERO
	p._uzat((nokta.call() as Vector3) + fark, sure)
	var ek := Vector3.ZERO
	var t := 0.0
	while t < sure:
		await p.get_tree().process_frame
		if not _elde(p, hn, m):
			return
		t += p.get_process_delta_time()
		p._devir_veren = true      # önceki hareketin geri dönüşü bitince kapanıyor
		var h: Vector3 = nokta.call()
		# Elin eşyaya göre yeri her karede ölçülür (tutuş eşyadan eşyaya değişir). Kalan açıklık ancak el varınca toplanır:
		# yoldayken toplanınca el hedefi aşıp arkasına uzanıyordu
		orta = Person._esya_orta(m)
		el = gd.el_cizilen("r")
		if el != Vector3.INF:
			fark = fark.lerp((el - orta).limit_length(FARK_EN), 0.5)
		if p._devir_w > 0.97:
			ek = (ek + (h - orta) * DUZELT).limit_length(DUZELT_EN)
		p._devir_hedef = h + fark + ek - _kayma(p, p.rig.bel_egim)


## Yeni alınan eşya tutuşa oturana dek bekler (iki hareket aynı kolu çekiyordu: el yana açık kalıyordu)
static func _durul(p: Person) -> void:
	var son := Time.get_ticks_msec() + DURUL_MS
	while is_instance_valid(p) and p.is_inside_tree() and p._devir_w > 0.02 and not p._devir_veren and Time.get_ticks_msec() < son:
		await p.get_tree().process_frame


## Boşalan el dinlenmeye iner
static func _el_bos(p: Person) -> void:
	# Devir hareketinden uzanmaya geçer: el bulunduğu yerden dinlenmeye düz iner (iki kol pozu karışırken el yana açılıyordu)
	var av: Array = p.get_node("GDeri").avuc("r")
	p.rig.birak_ham()
	p.rig._hold_check = 1
	if av[0] == Vector3.INF:
		p._uzat_birak(CEK, true)
		return
	p._arm_r.rotation = Vector3(0, 0, p.rig.arm_rest_z)
	p._elbow_r.rotation = Vector3(-0.14, 0, 0)
	p._devir_w = 0.0
	p._devir_veren = false
	p._uzan_sol = false
	p._uzan_hedef = (av[0] as Vector3) - _kayma(p, p.rig.bel_egim)
	p._uzan_w = 1.0
	p._el_karis_bas(TEK_EL)
	_uzan_birak(p)


## İki elle okunan eşyayı sağ el kenarından alıp götürür: eşya son'a (Callable() -> Transform3D) gider, el tuttuğu kenarı izler, sol
## el iner. Tutuş baştan bırakılır (Rig'in okuma duruşu eşyayı göğüste tutuyor, el inerken kâğıt omuz hizasında kalıyordu).
## Döner: vardı mı (el orada durur; _uzan_birak indirir)
static func _okunan_gotur(p: Person, m: Node3D, ev: Node3D, son: Callable, sure: float) -> bool:
	var g0 := m.global_transform
	var k := kutu(m)
	var av: Array = p.get_node("GDeri").avuc("r")
	var tut := (g0.affine_inverse() * (av[1] as Vector3)).clamp(k.position, k.end) if av[1] != Vector3.INF else k.get_center()
	m.reparent(ev)
	p.rig.birak_ham()
	p.rig._hold_check = 1
	p.rig.lock += 1
	p._uzan_sol = false
	p._uzan_hedef = g0 * tut
	p._uzan_w = 1.0
	p._el_karis_bas(TEK_EL)
	var ek := [Vector3.ZERO]
	var t := 0.0
	while t < sure:
		await p.get_tree().process_frame
		if not is_instance_valid(p) or not p.is_inside_tree():
			return false
		t += p.get_process_delta_time()
		if not is_instance_valid(m) or not m.is_inside_tree() or m.is_queued_for_deletion():
			_uzan_birak(p)
			return false
		m.global_transform = g0.interpolate_with(son.call(), smoothstep(0.0, 1.0, t / sure))
		_avuc_hedef(p, m.global_transform * tut, ek, t > TEK_EL)
	return true


## Uzanan el (_uzan_w) dinlenmeye döner
static func _uzan_birak(p: Person) -> void:
	var tw := p.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(p, "_uzan_w", 0.0, CEK)
	tw.tween_callback(func() -> void: p.rig.lock = maxi(0, p.rig.lock - 1))


## KOYMA: eldekini yer'e (eşyanın son dünya dönüşümü) bırakır, eşyayı döndürür; düğüm ev'in çocuğu olur (verilmezse sahnenin)
static func koy(p: Person, yer: Transform3D, ev: Node3D = null) -> Node3D:
	var m := eldeki(p)
	if m == null:
		return null
	if ev == null:
		ev = p.get_parent() as Node3D
	if canli(p.rig) and not _uzak(p, yer * kutu(m).get_center()):
		var orta := yer * kutu(m).get_center()
		await _durul(p)
		if not is_instance_valid(p) or not p.is_inside_tree() or not is_instance_valid(m):
			return null
		var isi := await _don(p, orta)
		if not is_instance_valid(p) or not p.is_inside_tree() or not is_instance_valid(m):
			return null
		var hn := p.rig._held
		var eg := _egim(p, orta + Vector3(0, 0.05, 0))
		var sn := _uzan_sn(eg)
		_egil(p, eg, sn)
		if p.rig._held_read or (eg > EGIK_KOY and not _yumrukta(m)):
			m.set_meta("duz_sure", sn + OTUR)      # yaprak giderken düzleşir
			var oldu := await _okunan_gotur(p, m, ev, func() -> Transform3D: return yer, sn + OTUR)
			if is_instance_valid(m):
				m.remove_meta("duz_sure")
			if is_instance_valid(p) and p.is_inside_tree():
				_egil(p, 0.0, CEK + 0.1)
				if oldu:
					_uzan_birak(p)
				if isi:
					Stage.work_end(p)
			_denetle("koy", p, m, yer)
			return m if is_instance_valid(m) else null
		await _gotur(p, hn, m, func() -> Vector3: return orta + Vector3(0, 0.02, 0), sn)
		if is_instance_valid(p) and p.is_inside_tree():
			_egil(p, 0.0, CEK + 0.1)
			if isi:
				p.get_tree().create_timer(OTUR, false).timeout.connect(Stage.work_end.bind(p))
		if not _elde(p, hn, m):
			if is_instance_valid(p) and p.is_inside_tree() and p._devir_veren:
				p._uzat_birak(CEK, p.rig._held == null)
			return m if is_instance_valid(m) else null
		var g0 := m.global_transform
		m.reparent(ev)
		_el_bos(p)
		var tw := m.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(k: float) -> void: m.global_transform = g0.interpolate_with(yer, k), 0.0, 1.0, OTUR)
	else:
		m.reparent(ev)
		m.global_transform = yer
		p.rig.birak_ham()
	_denetle("koy", p, m, yer)
	return m


static func _denetle(ne: String, p: Node3D, m: Node3D, yer: Transform3D) -> void:
	if denet.is_valid() and is_instance_valid(p) and is_instance_valid(m):
		denet.call(ne, p, m, yer)


## Eşyanın bir yüzeye yatık duruşu: en ince yanı yukarı, en uzun kenarı aci yönünde, altı nokta'da (koy'a verilir)
static func yatik(m: Node3D, nokta: Vector3, aci := 0.0) -> Transform3D:
	var k := kutu(m)
	var s := k.size * m.scale.abs()
	var ince := s.min_axis_index()
	var uzun := s.max_axis_index()
	if ince == uzun:
		uzun = (ince + 1) % 3
	var ucuncu := 3 - ince - uzun
	var yon := Vector3(cos(aci), 0, -sin(aci))
	var b := Basis()
	b[uzun] = yon
	b[ince] = Vector3.UP
	b[ucuncu] = b[(ucuncu + 1) % 3].cross(b[(ucuncu + 2) % 3])
	b = b * Basis.from_scale(m.scale.abs())
	return Transform3D(b, nokta + Vector3.UP * s[ince] * 0.5 - b * k.get_center())


## İş aletleri (Person._tools: yontma sopası, çakı) elden silinmez: yerler'e (dünya) bırakılır, iş biter. Döner: bırakılan düğümler
static func alet_birak(p: Person, yerler: Array, ev: Node3D) -> Array[Node3D]:
	var ad: Array[Node3D] = []
	for i in mini(p._tools.size(), yerler.size()):
		var m := p._tools[i] as Node3D
		if is_instance_valid(m) and m.is_inside_tree():
			ad.append(m)
			m.reparent(ev)
			var g0 := m.global_transform
			var g1: Transform3D = yerler[i]
			if canli(p.rig):
				m.create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(k: float) -> void:
					m.global_transform = g0.interpolate_with(g1, k), 0.0, 1.0, UZAN * 0.7)
			else:
				m.global_transform = g1
	for m in ad:
		p._tools.erase(m)
	p.set_activity("")
	return ad


## OYUNCUYA: elini kameraya uzatır, eşya oyuncunun eline geçip kadrajın altına iner (çantaya, öbür eline)
static func oyuncuya(p: Person, pl: Player) -> void:
	var m := eldeki(p)
	if m == null:
		return
	if not canli(p.rig):
		p.rig.birak_ham()
		m.queue_free()
		return
	var hn := p.rig._held
	await _durul(p)
	if not _elde(p, hn, m):
		return
	await _gotur(p, hn, m, func() -> Vector3: return pl.camera.global_transform * Vector3(0.05, -0.25, -0.75), UZAN * 1.3)
	if not _elde(p, hn, m):
		return
	pl.hand_gesture("reach")
	await p.get_tree().create_timer(0.18, false).timeout
	if not _elde(p, hn, m) or not is_instance_valid(pl):
		return
	m.reparent(pl.camera)
	_el_bos(p)
	var tw := m.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(m, "position", Vector3(0.22, -0.95, -0.55), 0.45)
	tw.tween_callback(m.queue_free)
	await p.get_tree().create_timer(0.3, false).timeout


## KALDIRMA (Rig.release_item, hedefsiz): küçük eşya kuşağa iner, orada gövdenin içinde örtülünce silinir. Döner: hareket başladı mı
static func cebe(rg: Rig) -> bool:
	if not rg.owner is Person:
		return _basit_cebe(rg)
	if not canli(rg):
		return false
	var p := rg.owner as Person
	var m := eldeki(p)
	if m == null or not m.is_visible_in_tree() or p._devir_veren or not rg.activity in DURUS or not cebe_sigar(m):
		return rg._held.has_meta("gidiyor")
	# Çağıran aynı karede eşyayı siler, başka yere takar ya da yenisini verirse görülür. Silerse eşi iner: ertelenen iş silmeden
	# sonra koşabilir, eş şimdiden çıkarılır
	_cebe.bind(p.get_instance_id(), m.get_instance_id(), m.duplicate()).call_deferred()
	return true


## Bırakıldığı karede silinen eşyanın yerine eşi geçer: gidişi görünür
static func _kurtar(m: Node3D) -> Node3D:
	if not m.is_queued_for_deletion():
		return m
	var ev := m.get_parent()
	var es := m.duplicate() as Node3D
	ev.remove_child(m)
	ev.add_child(es)
	ev.move_child(es, 0)
	return es


## Eldeki eşya hâlâ yerindeyse kendisi, aynı karede silindiyse eşi (elde yerine geçer); başka yere gittiyse null (el boşalır)
static func _gidecek(rg: Rig, no: int, es: Node3D) -> Node3D:
	var m := instance_from_id(no) as Node3D
	var hn := rg._held if is_instance_valid(rg._held) else null
	if hn != null and m != null and m.get_parent() == hn and not m.is_queued_for_deletion():
		es.free()
		return m
	if hn == null or (m != null and not m.is_queued_for_deletion()) or (m == null and hn.get_child_count() > 0):
		es.free()
		if hn != null and hn.get_child_count() == 0:
			rg.birak_ham()
		return null
	if m != null:
		if m.get_parent() != hn:
			es.free()
			return null
		hn.remove_child(m)
	hn.add_child(es)
	hn.move_child(es, 0)
	for v in es.find_children("*", "VisualInstance3D", true, false):
		(v as Node3D).force_update_transform()
	return es


static func _cebe(kim: int, no: int, es: Node3D) -> void:
	var p := instance_from_id(kim) as Person
	if p == null or not p.is_inside_tree():
		es.free()
		return
	var m := _gidecek(p.rig, no, es)
	if m == null:
		return
	var hn := p.rig._held
	hn.set_meta("gidiyor", true)
	await _durul(p)
	if not _elde(p, hn, m):
		if is_instance_valid(p) and p.is_inside_tree() and p.rig._held == hn:
			p.rig.birak_ham()
		return
	if p.rig._held_read:
		var g0 := (p.rig.body.global_transform.affine_inverse() * m.global_transform).basis
		if await _okunan_gotur(p, m, p.rig.body, func() -> Transform3D:
				var b := p.rig.body.global_transform.basis * g0
				return Transform3D(b, _kusak(p) - b * kutu(m).get_center()), KUSAK + 0.1):
			_uzan_birak(p)
			_sok(m)
		elif is_instance_valid(m):
			m.queue_free()
		return
	await _gotur(p, hn, m, func() -> Vector3: return _kusak(p), KUSAK)
	if _elde(p, hn, m):
		m.reparent(p.rig.body)
		_el_bos(p)
		_sok(m)
	elif is_instance_valid(p) and p.is_inside_tree():
		if p.rig._held != null and p.rig._held != hn:
			p.rig.lock = maxi(0, p.rig.lock - 1)      # kişi bu arada yenisini aldı: kolu o götürür
		else:
			_el_bos(p)                                # eşyayı başkası aldı ya da sahne sildi: el boş döner


## Person olmayan (asker, Hikmet): eşya, kol kalkarken el kuşak hizasındayken görünür (Rig.tut_ham'dan sonra çağrılır)
static func _basit_al(rg: Rig, m: Node3D) -> void:
	if rg.owner is Person or not _gorulur(rg.owner) or _tutulan(rg) != m:
		return
	var kat := _gizle(m, {})
	await rg.owner.get_tree().create_timer(SOK, false).timeout
	if is_instance_valid(m):
		_gizle(m, kat)


## Person olmayan: el eşyaya uzanır, değdiği karede eşya eline geçer, kol tutuşa kalkar
static func _basit_yerden(k: Node3D, m: Node3D, oku: bool, don: bool) -> void:
	var rg := Handover.rig_of(k)
	if rg == null:
		return
	if not _gorulur(k) or not m.is_inside_tree() or rg.arm_r == null or rg.elbow_r == null:
		rg.hold_item(m, oku, don)
		return
	var h := Person._esya_orta(m)
	Stage.reach(k, h, 0.3)
	var el := func() -> bool: return is_instance_valid(k) and k.is_inside_tree() and is_instance_valid(m) and m.is_inside_tree()
	var son := Time.get_ticks_msec() + DURUL_MS
	while el.call() and rg.lock == 0 and Time.get_ticks_msec() < son:      # önce hedefe döner (Stage.work_turn)
		await k.get_tree().process_frame
	if el.call():
		await k.get_tree().create_timer(UZAN, false).timeout
	if not el.call():
		return
	var g0 := m.global_transform
	rg.tut_ham(m, oku, don)
	if not is_instance_valid(rg._held) or m.get_parent() != rg._held:
		return
	var son_x := m.transform
	m.global_transform = g0
	var ilk := m.transform
	m.create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(w: float) -> void:
		m.transform = ilk.interpolate_with(son_x, w), 0.0, 1.0, OTUR * 1.5)
	await k.get_tree().create_timer(CIKAR, false).timeout


static func _basit_cebe(rg: Rig) -> bool:
	var m := _tutulan(rg)
	if m == null or not _gorulur(rg.owner) or not rg.activity in DURUS or not cebe_sigar(m):
		return is_instance_valid(rg._held) and rg._held.has_meta("gidiyor")
	if not rg._held.has_meta("gidiyor"):
		rg._held.set_meta("gidiyor", true)
		_basit_in.bind(rg, m.get_instance_id(), m.duplicate()).call_deferred()
	return true


static func _basit_in(rg: Rig, no: int, es: Node3D) -> void:
	var p := rg.owner
	if not is_instance_valid(p) or not p.is_inside_tree():
		es.free()
		return
	var m := _gidecek(rg, no, es)
	if m == null:
		return
	var hn := rg._held
	var r := [rg.arm_r.rotation, rg.elbow_r.rotation]
	Rig.reach(rg.arm_r, rg.elbow_r, rg.body.global_transform * KUSAK_YER, Vector3.DOWN + p.global_transform.basis.x * 0.6)
	var r1 := [rg.arm_r.rotation, rg.elbow_r.rotation]
	rg.arm_r.rotation = r[0]
	rg.elbow_r.rotation = r[1]
	var tw := p.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(rg.arm_r, "rotation", r1[0], KUSAK)
	tw.tween_property(rg.elbow_r, "rotation", r1[1], KUSAK)
	await tw.finished
	if not is_instance_valid(p) or not p.is_inside_tree() or rg._held != hn:
		return
	if is_instance_valid(m) and m.get_parent() == hn and not m.is_queued_for_deletion():
		m.reparent(rg.body)
		_sok(m)
	rg.birak_ham()


## Kuşağın önündeki eşya gövdenin içine girip silinir
static func _sok(m: Node3D) -> void:
	var tw := m.create_tween()
	tw.tween_property(m, "position", m.position + Vector3(0, -0.03, -DERIN), SOK)
	tw.tween_callback(m.queue_free)


## ALMA. esya ağaçtaysa durduğu yerden alınır (el oraya uzanır); değilse kuşaktan çıkar
static func al(kim: Node3D, m: Node3D, oku := false, don := false) -> void:
	if m.is_inside_tree():
		m.set_meta("masadan", true)
	await _al(kim, m, oku, don)
	_denetle("al", kim, m, Transform3D.IDENTITY)


static func _al(kim: Node3D, m: Node3D, oku: bool, don: bool) -> void:
	if not kim is Person:
		await _basit_yerden(kim, m, oku, don)
		return
	var p := kim as Person
	if not canli(p.rig):
		p.rig.tut_ham(m, oku, don)
		return
	if m.is_inside_tree() and not _uzak(p, _tut_yeri(m)):
		await _yerden(p, m, oku, don)
	elif not m.is_inside_tree() and cebe_sigar(m):
		_kusaktan(p, m, oku, don)
	else:
		p.rig.tut_ham(m, oku, don)


## Stage.grip_hold ile zaten tuttuğu eşyayı eline geçirir: sağ el yerinden ayrılmaz, eşya oradan tutuşa kayar, sol el iner
static func eline_gecir(p: Person, m: Node3D) -> void:
	Stage.grip_release(p)
	if not canli(p.rig) or not m.is_inside_tree():
		p.rig.tut_ham(m, false, false)
		return
	p.rig.lock += 1
	p._uzan_sol = false
	p._uzan_w = 1.0
	_avuc_hedef(p, _tut_yeri(m), [Vector3.ZERO], false)
	await p._devir_tutus(m, false, false, null, null, null, 0.0, p.rig.body.rotation.x)      # lock'u o bırakır


## Yumrukta mı tutulur (kova kulpundan, sopa sapından): eğilirken de elden sarkar, avuçtaki gibi devrilmez
static func _yumrukta(m: Node3D) -> bool:
	return str((KAVRAMA.TABLO.get(str(m.get_meta("kavra", m.get_meta("esya_tur", ""))), {}) as Dictionary).get("tur", "")) == "guc"


## Elin uzandığı yer: kovanın kulpu (kökü), ötekilerin ortası
static func _tut_yeri(m: Node3D) -> Vector3:
	return m.global_position if str(m.get_meta("kavra", "")) == "bucket" else Person._esya_orta(m)


## Durduğu yerden: el eşyanın ortasına uzanır (gerekirse belden eğilerek), kavrar, tutuşa kaldırır (Person._devir_tutus)
static func _yerden(p: Person, m: Node3D, oku: bool, don: bool) -> void:
	var c := _tut_yeri(m)
	var isi := await _don(p, c)
	if not is_instance_valid(p) or not p.is_inside_tree() or not is_instance_valid(m) or not m.is_inside_tree():
		return
	p.rig.lock += 1
	var eg := _egim(p, c + Vector3(0, 0.05, 0))
	var sn := _uzan_sn(eg)
	_egil(p, eg, sn)
	p._uzan_sol = false
	p._uzan_hedef = c
	var ek := [Vector3.ZERO]
	var tw := p.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(k: float) -> void:
		p._uzan_w = k
		if is_instance_valid(m) and m.is_inside_tree():
			_avuc_hedef(p, _tut_yeri(m), ek), 0.0, 1.0, sn)
	await tw.finished
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	if not is_instance_valid(m) or not m.is_inside_tree():
		p._uzan_w = 0.0
		p.rig.lock = maxi(0, p.rig.lock - 1)
		_egil(p, 0.0, CEK)
		if isi:
			Stage.work_end(p)
		return
	if denet.is_valid():
		denet.call("kavra", p, m, Transform3D.IDENTITY)
	p._devir_tutus(m, oku, don, null, null, null, 0.0, p.rig.body.rotation.x)      # lock'u o bırakır
	# Eli eşyayı kavramadan doğrulmaz: eşya yerde dururken kalkıyor, kova sonra ele uçuyordu
	await p.get_tree().create_timer(Person.DEVIR_YAKLAS_SN * (0.6 if eg < EGIK_KOY else 1.0), false).timeout
	if is_instance_valid(p) and p.is_inside_tree():
		_egil(p, 0.0, CIKAR + 0.2)
		if isi:
			Stage.work_end(p)


## Uzanan elin hedefi avuç için: GDeri bileği götürür, avucun ölçülen yerine göre düzeltilir (ek: birikmiş düzeltme)
static func _avuc_hedef(p: Person, h: Vector3, ek: Array, topla := true) -> void:
	var av: Array = p.get_node("GDeri").avuc("l" if p._uzan_sol else "r")
	if av[1] == Vector3.INF:
		p._uzan_hedef = h
		return
	if topla and p._uzan_w > 0.97:
		ek[0] = ((ek[0] as Vector3) + (h - (av[1] as Vector3)) * DUZELT).limit_length(DUZELT_EN)
	p._uzan_hedef = h + ((av[0] as Vector3) - (av[1] as Vector3)) + (ek[0] as Vector3) - _kayma(p, p.rig.bel_egim, "l" if p._uzan_sol else "r")


## Kuşaktan: eşya hemen ele bağlanır (çağıranın gördüğü durum eskisiyle aynı) ama gövdenin içinde başlar, elle birlikte çıkar
static func _kusaktan(p: Person, m: Node3D, oku: bool, don: bool) -> void:
	# Elde hâlâ eskisi varsa aynı gidişte kuşağa girer, yenisi çıkar
	var eski := eldeki(p)
	if eski != null and not cebe_sigar(eski):
		eski = null
	if eski != null:
		eski = _kurtar(eski)
		eski.reparent(p.rig.body)
	p.rig.tut_ham(m, false, false)
	var hn := p.rig._held
	if hn == null:
		return
	var kat := _gizle(m, {})
	var gd := p.get_node("GDeri")
	var fark: Vector3 = eski.global_position - gd.el_cizilen("r") if eski != null else Vector3.ZERO
	await _gotur(p, hn, m, func() -> Vector3:
		if is_instance_valid(eski):
			eski.global_position = gd.el_cizilen("r") + fark      # eskisi elin yanında iner
		return _kusak(p), KUSAK)
	if is_instance_valid(m):
		_gizle(m, kat)
	if is_instance_valid(eski):
		_sok(eski)
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	p._uzat_r0 = GOSTER_KOL
	p._uzat_e0 = GOSTER_DIRSEK
	p._uzat_birak(CIKAR)
	if _elde(p, hn, m) and (oku or don):
		await p.get_tree().create_timer(CIKAR, false).timeout
		if _elde(p, hn, m):
			p.rig.lock += 1      # _devir_tutus bırakır
			p._devir_tutus(m, oku, don, null, null, null, 0.0, p.rig.body.rotation.x)


## Ağların görüntü katmanını kapatır (kat boş) ya da geri verir. visible kapanmaz: tutuş eşyanın ağından ölçülür
static func _gizle(m: Node3D, kat: Dictionary) -> Dictionary:
	var eski := {}
	for c in m.find_children("*", "VisualInstance3D", true, false):
		var v := c as VisualInstance3D
		if kat.is_empty():
			eski[v.get_instance_id()] = v.layers
			v.layers = 0
		else:
			v.layers = kat.get(v.get_instance_id(), 1)
	return eski


## BASMA (mühür, damga, yumruk): el noktanın üstüne gelir, iner, değdiği karede degince() çağrılır, bir an durup döner
static func bas(p: Person, nokta: Vector3, degince := Callable(), kalk := 0.16, sol := false, hiz := 1.0) -> void:
	if p == null or not is_instance_valid(p) or p.rig == null or not canli(p.rig):
		if degince.is_valid():
			degince.call()
		return
	var isi := await _don(p, nokta, "l" if sol else "r")
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	p.rig.lock += 1
	p._uzan_sol = sol
	var ek := [Vector3.ZERO]
	var ilerle := func(h: Vector3) -> void: _avuc_hedef(p, h, ek)
	_egil(p, _egim(p, nokta + Vector3(0, 0.08, 0), "l" if sol else "r"), UZAN / hiz)
	var ust := nokta + Vector3(0, kalk, 0)
	p._uzan_hedef = ust
	var tw := p.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float) -> void:
		p._uzan_w = k
		ilerle.call(ust), 0.0, 1.0, UZAN / hiz)
	tw.tween_method(func(k: float) -> void: ilerle.call(ust.lerp(nokta, k)), 0.0, 1.0, 0.14).set_ease(Tween.EASE_IN)
	if degince.is_valid():
		tw.tween_callback(degince)
	tw.tween_method(func(_k: float) -> void: ilerle.call(nokta), 0.0, 1.0, 0.22)
	tw.tween_callback(func() -> void: _egil(p, 0.0, CEK + 0.1))
	tw.tween_property(p, "_uzan_w", 0.0, CEK)
	await tw.finished
	if is_instance_valid(p):
		p._uzan_w = 0.0
		p.rig.lock = maxi(0, p.rig.lock - 1)
		if isi:
			Stage.work_end(p)

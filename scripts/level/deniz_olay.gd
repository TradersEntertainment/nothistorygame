extends RefCounted
## DENİZ OLAYI: ateş çömleği, kanca ve gülle boşluktan değil, görünen bir kişinin elinden ya da görünen bir toptan çıkar
## (sahibi, 26 Aralık: "kafamıza ok yağarken bize nişan alan yok"; "karşı taraf yok"). LIMAN ekibi: 17o, 29, 29o, 19o.
##   const Olay := preload("res://scripts/level/deniz_olay.gd")
##   await Olay.comlek_at(self, azap, hedef)          # yakar, başının üstüne kaldırır, atar; düşünce döner
##   await Olay.kanca_at(self, azap, kupeste)         # kancayı çevirir, savurur, ip peşinden gider; küpeşteye varınca döner
##   await Olay.gulle_at(self, agiz, hedef, su_y)     # parlama, uçan gülle, su sütunu ya da toprak; düşünce döner

const DON := preload("res://scripts/level/donanma.gd")
const FLAME := preload("res://scripts/level/flame.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const G := 9.8


## Kişinin duruşu (Person ve Soldier)
static func is_ver(kisi: Node3D, a: String) -> void:
	if not is_instance_valid(kisi):
		return
	if kisi is Person:
		(kisi as Person).activity = a
	var r := kisi.get("rig") as Rig
	if r != null:
		r.activity = a


static func _avuc(kisi: Node3D, yan: String) -> Vector3:
	var gd := kisi.find_child("GDeri", true, false)
	if gd == null or not gd.has_method("avuc") or not bool(gd.call("giyili")):
		return Vector3.INF
	var a: Array = gd.call("avuc", yan)
	return Vector3.INF if a[0] == Vector3.INF else ((a[0] as Vector3) + (a[1] as Vector3)) * 0.5


## İki avucun ortası (dünya); model yoksa göğsün önü
static func iki_el(kisi: Node3D) -> Vector3:
	var l := _avuc(kisi, "l")
	var r := _avuc(kisi, "r")
	if l != Vector3.INF and r != Vector3.INF:
		return (l + r) * 0.5
	return kisi.global_transform * Vector3(0, 1.75, 0.25)


static func sag_el(kisi: Node3D) -> Vector3:
	var r := _avuc(kisi, "r")
	return r if r != Vector3.INF else kisi.global_transform * Vector3(-0.3, 1.6, 0.2)


static func _don(kisi: Node3D, yer: Vector3, k: float) -> void:
	var to := yer - kisi.global_position
	if Vector2(to.x, to.z).length() > 0.2:
		kisi.global_rotation.y = lerp_angle(kisi.global_rotation.y, atan2(to.x, to.z), clampf(k, 0.0, 1.0))


## Oyun zamanıyla (menüde duran) bir kare bekler; geçen süreyi verir. Sahne gittiyse -1: çağıran hemen döner
## (statik işlev sahneyle durmaz; "Bölümü yeniden oyna"da silinmiş sahneye dokunuyordu)
static func _kare(host: Variant) -> float:
	if not is_instance_valid(host) or not (host as Node).is_inside_tree():
		return -1.0
	var agac := (host as Node).get_tree()
	await agac.process_frame
	while is_instance_valid(host) and (host as Node).is_inside_tree() and agac.paused:
		await agac.process_frame
	if not is_instance_valid(host) or not (host as Node).is_inside_tree():
		return -1.0
	return (host as Node).get_process_delta_time()


## İpi bıçakla kesmek (29'un kancaları ve halatları, 19'da kıça takılan kanca). bicak_al: bıçak sol yumrukta, ağzı ileri; boş sağ el iner.
## bicak_surt her karede çağrılır: ağız ipin üstünde (ip: dünya) ileri geri gider, yumruk sapla birlikte. t: basılı tutulan süre
static func bicak_al(player: Player, sn: float) -> Node3D:
	player.show_prop("knife", sn)
	player.hand_tuck = true
	var it: Node3D = player._prop_item
	if not is_instance_valid(it):
		return null
	var kok := Node3D.new()
	for c in it.get_children():
		it.remove_child(c)
		kok.add_child(c)
	# Yumruğun kendisine bağlı: el yetişmeden havada beliriyor, bir an sonra ele oturuyordu. Namlu yumruğun eksenine, ağız ileri
	player.free_hand.add_child(kok)
	kok.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), Player.YUMRUK + Vector3(0.045, 0, 0))
	it.tree_exiting.connect(func() -> void:
		if is_instance_valid(kok):
			kok.queue_free())
	return kok


static func bicak_surt(player: Player, kok: Variant, ip: Vector3, t: float) -> void:
	var it: Variant = player._prop_item
	if not is_instance_valid(kok) or not is_instance_valid(it):
		return
	# Ağız ipi enine keser: sap solda sol yumrukta, namlu sağa; ağzın ortası bakışta ipin üstüne gelir (kol boyunda)
	var ag := Vector3(0.93, 0.34, -0.14).normalized()
	var d := player.camera.to_local(ip)
	d = d.normalized() * clampf(d.length() - 0.03, 0.4, 0.66)
	d = Vector3(clampf(d.x, -0.42, 0.24), clampf(d.y, -0.34, 0.12), d.z) - ag * (0.13 - sin(t * 24.0) * 0.055)
	(it as Node3D).set_meta("tutus_sap", [(it as Node3D).transform.affine_inverse() * d, (it as Node3D).basis.orthonormalized().inverse() * ag])


## İp ancak kol boyunda kesilir: uzaktan (bakış ışını 2,4 m) istemi çıkmaz. Kutusu yaklaşınca açılır
static func erim(player: Player, kutu: Variant, ip: Vector3) -> void:
	if is_instance_valid(kutu):
		var b := kutu as CollisionObject3D
		b.collision_layer = 2 if player.camera.global_position.distance_to(ip) < (2.05 if b.collision_layer == 2 else 1.8) else 0


## Gergin bir ip kesilince iki ucu bağlı olduğu yerden düşer, suya sarkar. bas/son: bağlı uçlar (dünya), kes: bıçağın değdiği yer.
## bas_ait/son_ait: ucun bağlı olduğu düğüm (gemi yürürse sarkan parça onunla gider). ip silinir
static func ip_kopar(host: Node3D, ip: Node3D, bas: Vector3, son: Vector3, kes: Vector3, su_y: float, r := 0.024, renk := Color("c8a878"), bas_ait: Node3D = null, son_ait: Node3D = null) -> void:
	if is_instance_valid(ip):
		ip.queue_free()
	for q: Array in [[bas, bas_ait], [son, son_ait]]:
		var ata: Node3D = q[1] if q[1] != null else host
		var a: Vector3 = ata.to_local(q[0])
		var uc: Vector3 = ata.to_local(kes)
		var boy := a.distance_to(uc)
		var dis := ((uc - a) * Vector3(1, 0, 1)).normalized()
		var su := ata.to_local(Vector3((q[0] as Vector3).x, su_y, (q[0] as Vector3).z)).y
		var sark := a.y - su
		var dus := func(k: float) -> Array:      # 0: gergin · 1: uçtan aşağı sarkar, artanı suyun yüzünde yatar
			var l: Array = []
			for i in 8:
				var s := boy * i / 7.0
				var y := maxf(a.y - s, su + 0.01) if s < sark else su + 0.01
				l.append(a.lerp(uc, i / 7.0).lerp(Vector3(a.x, y, a.z) + dis * (0.06 + maxf(0.0, s - sark)), k))
			return l
		var p := Stage.rope(ata, a, uc, 0.0, r, renk)
		var tw := p.create_tween()
		tw.tween_method(func(k: float) -> void: Stage.rope_to(p, dus.call(k)), 0.0, 1.0, 0.05 if Stage.fast() else 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Vfx.water_ring(host, Vector3(kes.x, su_y, kes.z), su_y, 0.1, 0.8, 1.0, 0.45)
	Audio.sfx_at("ip_sur", kes, 1.0, 1.2)


## Alevli çömlek (elde ve havada): ağzında alev, ışığı karanlıkta atanın yüzünü gösterir
static func comlek(host: Node3D) -> Node3D:
	var pot := Node3D.new()
	pot.name = "AtesComlegi"
	host.add_child(pot)
	Props.ball(pot, 0.15, Vector3.ZERO, Color("8a4a2a"), Vector3.ONE, 8)
	EsyaModel.k38(pot, "esya_toprak_comlek", {"e": EsyaModel._DUZ_E, "k": Vector3(0, 1, 0), "y": "merkez"})
	FLAME.tongue(pot, Vector3(0, 0.12, 0), 0.26, 0.5, 2.2)
	var l := OmniLight3D.new()
	l.light_color = Color("ff9a48")
	l.light_energy = 2.2
	l.omni_range = 7.0
	pot.add_child(l)
	return pot


## Kişi yanan çömleği karnının önünde iki yanından tutar (kayıkta yaklaşırken, sırasını beklerken). Döner: çömlek; atmak için
## comlek_at(…, çömlek). Bırakmak: çömleği sil ve Stage.grip_release(kisi)
static func comlek_tut(host: Node3D, kisi: Node3D) -> Node3D:
	var pot := comlek(host)
	var koy := func() -> void:
		pot.global_transform = Transform3D(Basis(kisi.global_basis.get_rotation_quaternion()), kisi.global_transform * Vector3(0, 0.98, 0.4))
	koy.call()
	var tw := pot.create_tween().set_loops()      # tutuştan önce kurulur: el, çömleğin bu karedeki yerini sarar
	tw.tween_method(func(_t: float) -> void:
		if is_instance_valid(kisi) and not pot.has_meta("atiliyor"):
			koy.call(), 0.0, 1.0, 1.0)
	Stage.grip_hold(kisi, pot, [Vector3(-0.15, -0.03, 0), Vector3(0.15, -0.03, 0)])
	return pot


## Kişi çömleği iki eliyle başının üstüne kaldırır (kaldir sn, gözle görülür), hedefe savurur. hedef: Vector3. Düşünce döner.
## eldeki: comlek_tut'un çömleği (verilmezse yenisi yakılır)
static func comlek_at(host: Node3D, kisi: Node3D, hedef: Vector3, kaldir := 1.1, tepe := 4.0, eldeki: Node3D = null) -> void:
	if not is_instance_valid(kisi):
		return
	var hizli := Stage.fast()
	var pot := eldeki if is_instance_valid(eldeki) else comlek(host)
	pot.set_meta("atiliyor", true)
	Stage.grip_release(kisi)
	var bas := pot.global_position if pot == eldeki else iki_el(kisi)
	pot.global_position = bas
	is_ver(kisi, "throw_up")
	var t := 0.0
	while t < (0.05 if hizli else kaldir):
		var d: float = await _kare(host)
		if d < 0.0:
			return
		if not is_instance_valid(kisi) or not is_instance_valid(pot):
			return
		t += maxf(d, 0.0005)
		_don(kisi, hedef, d * 7.0)
		pot.global_position = bas.lerp(iki_el(kisi) + Vector3(0, 0.12, 0), clampf(t / 0.3, 0.0, 1.0))
	var a := pot.global_position
	is_ver(kisi, "throw_down")
	Audio.sfx_at("zorlan", kisi, -1.5, 1.05)
	Audio.sfx_at("whoosh_fly", kisi, -6.0, 0.8)
	var sure := 0.05 if hizli else clampf(a.distance_to(hedef) / 9.0, 0.8, 1.7)
	await _uc(host, pot, a, hedef, sure, tepe)
	if is_instance_valid(pot):
		pot.queue_free()
	if is_instance_valid(kisi) and kisi.get("rig") != null and (kisi.get("rig") as Rig).activity == "throw_down":
		is_ver(kisi, "")


static func _uc(host: Node3D, n: Node3D, a: Vector3, b: Vector3, sure: float, tepe: float) -> void:
	var t := 0.0
	while t < sure:
		var d: float = await _kare(host)
		if d < 0.0:
			return
		if not is_instance_valid(n):
			return
		t += maxf(d, 0.0005)
		var k := minf(t / sure, 1.0)
		n.global_position = a.lerp(b, k) + Vector3(0, sin(k * PI) * tepe, 0)
		n.rotation = Vector3(k * 5.0, n.rotation.y, k * 2.0)


## Kişi kancayı ipinden tutup yanında çevirir (cevir sn), küpeşteye savurur; ip elinden kancaya uzanır. Varınca döner:
## bölüm yerine SeaBattle.hook_line koyar. ust: küpeştedeki nokta (dünya).
static func kanca_at(host: Node3D, kisi: Node3D, ust: Vector3, cevir := 0.9, tepe := 2.2) -> void:
	if not is_instance_valid(kisi):
		return
	var hizli := Stage.fast()
	var kn := Node3D.new()
	kn.name = "UcanKanca"
	host.add_child(kn)
	load("res://scripts/level/sea_battle.gd").demir_kanca(kn).rotation.x = PI      # kollar aşağıda, ip halkada
	var ip := Stage.rope(host, Vector3.ZERO, Vector3(0, -0.4, 0), 0.0, 0.02, Color("c8a878"))
	is_ver(kisi, "throw_up")
	var t := 0.0
	while t < (0.05 if hizli else cevir):
		var d: float = await _kare(host)
		if d < 0.0:
			return
		if not is_instance_valid(kisi) or not is_instance_valid(kn) or not is_instance_valid(ip):
			return
		t += maxf(d, 0.0005)
		_don(kisi, ust, d * 7.0)
		var e := sag_el(kisi)
		var ileri := kisi.global_basis.z.normalized()
		var ac := t * 11.0
		kn.global_position = e + (Vector3.UP * cos(ac) + ileri * sin(ac)) * 0.62
		Stage.rope_to(ip, [ip.to_local(e), ip.to_local(kn.global_position)])
	var a0 := kn.global_position
	is_ver(kisi, "throw_down")
	Audio.sfx_at("whoosh_fly", kisi, -4.0, 1.1)
	var sure := 0.05 if hizli else 0.75
	t = 0.0
	while t < sure:
		var d: float = await _kare(host)
		if d < 0.0:
			return
		if not is_instance_valid(kn) or not is_instance_valid(ip) or not is_instance_valid(kisi):
			break
		t += maxf(d, 0.0005)
		var k := minf(t / sure, 1.0)
		kn.global_position = a0.lerp(ust, k) + Vector3(0, sin(k * PI) * tepe, 0)
		kn.rotation = Vector3(k * 6.0, 0, 0)
		Stage.rope_to(ip, Stage.sag_points(ip.to_local(sag_el(kisi)), ip.to_local(kn.global_position), 0.5 * (1.0 - k) + 0.1, 7))
	if is_instance_valid(kn):
		kn.queue_free()
	if is_instance_valid(ip):
		ip.queue_free()
	is_ver(kisi, "")


## Taş gülle tekneye vurunca: tahta kıymıkları ve toz (taş gülle patlamaz, alev çıkarmaz)
static func kiymik(host: Node, yer: Vector3, guc := 1.0) -> void:
	Vfx.dust(host, yer, 1.3 * guc)
	Vfx._burst(host, yer, int(22 * guc), Vfx._kirik(3), Vfx._grad([Color("8a6a44"), Color("6a4a2c"), Color("4a3422")]),
		1.6, Vector2(4.0, 9.0) * guc, 60.0, Vector3(0, -11.0, 0), Vector2(0.06, 0.18) * guc)


## Görünen toptan (gemi başı, kıyı topu) atış: ağızda parlama ve duman, uçan gülle ve izi, düştüğü yerde su sütunu
## (su_y'nin altında) ya da toprak. Yakındaki askerler siner (DostTepki). Düşünce döner; oyuncuya hasar vermez.
static func gulle_at(host: Node3D, agiz: Vector3, hedef: Vector3, su_y := -INF, guc := 0.55, ses_db := -4.0) -> void:
	# Patlama ve kıymık host'un yerel uzayına kurulur: taşınmış host'ta (ör. Kum Havuzu'na konan top) alev topun uzağında,
	# havada çıkıyordu. Dünya başlangıcında duran atasına geçilir (host zaten oradaysa değişmez)
	while not host.global_transform.is_equal_approx(Transform3D.IDENTITY) and host.get_parent() is Node3D:
		host = host.get_parent()
	var yon := (hedef - agiz).normalized()
	Vfx.explosion(host, agiz + yon * 0.8, guc)
	var kaynak := Node3D.new()
	host.add_child(kaynak)
	kaynak.global_position = agiz
	Audio.sfx_at("top", kaynak, ses_db + 4.0)
	kaynak.get_tree().create_timer(4.0, false).timeout.connect(kaynak.queue_free)
	var b := Node3D.new()
	host.add_child(b)
	EsyaModel.gulle(Props.ball(b, 0.16, Vector3.ZERO, Color("2a2624"), Vector3.ONE, 8))
	var u := agiz.distance_to(hedef)
	var sure := 0.05 if Stage.fast() else clampf(u / 52.0, 0.5, 2.2)
	var tepe := u * 0.07
	var t := 0.0
	var iz := 0.0
	while t < sure:
		var d: float = await _kare(host)
		if d < 0.0:
			return
		if not is_instance_valid(b):
			return
		t += maxf(d, 0.0005)
		var k := minf(t / sure, 1.0)
		b.global_position = agiz.lerp(hedef, k) + Vector3(0, sin(k * PI) * tepe, 0)
		iz -= d
		if iz <= 0.0 and k < 0.95:
			iz = 0.05
			var p := MeshInstance3D.new()
			p.mesh = Vfx.puf(0.34, Color(0.8, 0.78, 0.74, 0.5), false)
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			host.add_child(p)
			p.global_position = b.global_position
			var tw := p.create_tween()
			tw.tween_property(p, "scale", Vector3.ONE * 1.9, 0.8)
			tw.tween_callback(p.queue_free)
	if is_instance_valid(b):
		b.queue_free()
	if hedef.y <= su_y + 0.3:
		DON.su_sutunu(host, Vector3(hedef.x, su_y, hedef.z), 6.0)
		Audio.sfx_at("sutun", hedef, 2.5)
	else:
		kiymik(host, hedef)
		Audio.sfx_at("tahta_kir", hedef, -1.5, 0.90)
	DostTepki.tehdit(host.get_tree(), hedef, "top")

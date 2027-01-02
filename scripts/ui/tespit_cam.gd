class_name TespitCam
extends Control
## Tespit karesi (Perde IV): Büro'nun tespit makinesi (Nihat'ın verdiği Z-0) elde durur. Hedef nişangâhın çevresindeki
## koniye girince makine göze kalkar, vizör açılır; etkileşim tuşuyla deklanşöre basılır: flaş patlar, kare albüme ve
## Hasar Tespit Dosyası'na gider, makinenin yuvasından baskı çıkar. Baskı çıkınca makine iner; `done` ve `taken` ancak
## o zaman gelir (bölüm hemen stop() derse baskı yarıda kesilmesin).
## Hedefin kadrajda olup olmadığını denetler: yanlış yöne çekilen fotoğraf sayılmaz.
## Bir tuş tek iş: E'nin sahibi ekranda yazan istemdir. Bölümün "[E] …" istemi (eşya, kol, basılı tutma) duruyorsa vizör
## kapanır, basış o işindir; vizör açıkken E yalnız deklanşördür, bölüm o basışı görmez (tus_sahibi.gd `kamera`).
##
## Kurulum: `var c := TespitCam.kur(self, hedef, "kapi")` sonra `var yol := await c.bekle()` (sahnede Player ve Hud yeter;
## hedef düğüm ya da nokta olabilir). Çekilmezse yol "" döner.
## Ayar: {max_dist: menzil m, cone_deg: nişan konisi, yakin: 8 m'de yakınlaştırma, hepsi: [başı vizörde olması gerekenler],
## boy: hedefin metre boyu (kişide 1,8 kendiliğinden; uzakta vizörü en az VIZOR_DOLU kadar doldurur), kare_adi: kartın yazısı,
## sure: 0 (süresiz: iş oyuncudaysa hep böyle) ya da saniye} · bekle(sn): sure'yi verip bekler (boşsa çekilene dek)
## Süre varsa GÖRÜNÜR: hedef yazısının sonunda ve vizörün köşesinde geri sayar, son 5 saniye kırmızı. Menüde ve kararmada durur;
## dolunca `doldu` true olur, makine iner, `sure_doldu` gelir. Kendi döngüsünü kuran bölüm: `cam.sure = 30.0` (start'tan önce) ve
## `while not cam.done and not cam.doldu: await get_tree().process_frame`. (28o, 17o, 19o, 33o, 35o'da süre sessizce doluyordu.)

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
signal taken(path: String)
signal shutter
signal sure_doldu

var player: Player
var hud: Hud
var target: Node3D
var who := ""
var kare_adi := ""                   # fotoğraf kartının altyazısı PHOTO_<kim>'den ayrıysa (26.3: komutan ve İmparator)
var hepsi: Array = []                 # kişiler: verilirse hepsinin başı vizörde olmadan kare sayılmaz (ortadaki boş nokta sayılıyordu)
var max_dist := 80.0
var yakin := 0.86                      # 8 m'deki hedefte yakınlaştırma (küçüğü daha yakın); 8-11 m'deki tek kişi karede küçük kalıyorsa düşür
var cone_deg := 9.0
var yakin_r := 0.0            # hedef büyük bir yapıysa yarıçapı (m): dibine gelince koni açılır, "Tespit et" istemi kaybolmaz
var boy := 0.0                        # hedefin metre boyu; 0: kişiyse KISI_BOY, değilse yalnız uzaklığa bakılır
var active := false
var done := false
var sure := 0.0                       # sn; 0: süresiz
var doldu := false                    # süre çekilmeden doldu
var _gecen := 0.0
var _sayac_kok: Array = []            # geri sayımın eklendiği hedef (hud.set_objective'in değerleri)
var _sayac_yazi := ""                 # hedefe yazdığımız son hâl
var _in := false
var _far := false                    # hedef konide ama menzil dışında ya da önü kapalı: vizör kırmızı, deklanşör kapalı
var _kapali := false                 # hedefin önünü burnumuzun dibindeki bir şey örtüyor
var _duman := false                  # önündeki barut dumanı daha dağılmadı
var _kap_t := 0.0                    # sıradaki bakışa kalan süre
var _duman_son := false
var _kap_son := false
var _kap_sure := 0.0                 # toplam kapalı süre: bir yerden sonra yine de çekilir, görev kilitlenmez
var _dist := 0.0
var _t := 0.0
var _busy := false
var _yol := ""                        # çekilen karenin yolu (kur/bekle ile kullanılınca)
var _yazi := ""                       # ekrana yazdığımız istem
var _ham := ""      # istemin ham metni: durum değişince (uzak, kapalı, menzilde) istem yenilenir


func _init(p_player: Player, p_hud: Hud, p_target: Node3D, p_who: String) -> void:
	player = p_player
	hud = p_hud
	target = p_target
	who = p_who


## Tek satırla kurar ve başlatır; ayar adları yukarıdaki değişkenlerdir
static func kur(host: Node, p_hedef: Variant, kim: String, ayar := {}) -> TespitCam:
	var agac := host.get_tree()
	var h := agac.get_first_node_in_group("hud") as Hud
	var d: Node3D = p_hedef if p_hedef is Node3D else null
	if d == null:
		d = Node3D.new()
		host.add_child(d)
		d.global_position = p_hedef
	var c := TespitCam.new(agac.get_first_node_in_group("player") as Player, h, d, kim)
	for ad: String in ayar:
		assert(ad in ["max_dist", "cone_deg", "yakin", "hepsi", "kare_adi", "boy", "sure"], "TespitCam ayarı yok: " + ad)
		c.set(ad, ayar[ad])
	c.taken.connect(func(p: String) -> void: c._yol = p)
	h.add_child(c)
	c.start()
	return c


## Kare çekilene (ya da süre dolana) dek bekler, makineyi kaldırır, karenin yolunu verir. Menü açıkken süre akmaz;
## süre dolarken basılmış deklanşör yarıda kesilmez.
func bekle(en_cok := INF) -> String:
	if en_cok != INF:
		sure = en_cok
	while not done and not doldu:
		await get_tree().process_frame
	stop()
	var y := _yol
	queue_free()
	return y


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Çekmek için kalan süre (sn); süresizse INF
func kalan() -> float:
	return maxf(0.0, sure - _gecen) if sure > 0.0 else INF


func _sure_isle(delta: float) -> void:
	if get_tree().paused or hud.is_faded():
		return
	_gecen += delta
	if _gecen >= sure:
		doldu = true
		stop()
		sure_doldu.emit()
		return
	if hud._hedef_ham == "":
		return      # hedef yazısı yok: sayı ekranın üstünde (_draw)
	if hud._hedef_ham != _sayac_yazi:      # bölüm hedefi (yeniden) yazdı
		_sayac_kok = hud._hedef_cagri.duplicate()
	var yeni := "%s  ·  %s" % [_sayac_kok[0], tr("UI_KALAN_SN") % ceili(kalan())]
	if yeni != hud._hedef_ham:
		_sayac_yazi = yeni
		var h := _sayac_kok.duplicate()
		h[0] = yeni
		hud.callv("set_objective", h)


func _sayac_sil() -> void:
	if _sayac_yazi != "" and hud != null and is_instance_valid(hud) and hud._hedef_ham == _sayac_yazi:
		hud.callv("set_objective", _sayac_kok)
	_sayac_yazi = ""


func start() -> void:
	active = true
	done = false
	doldu = false
	_gecen = 0.0
	if player and is_instance_valid(player):
		player.sheathe_blade(true)       # fotoğraf iki el ister: savaştan elde kalan kılıç kınına
	if GameState.autotest:
		_audit_frame()
		_shoot.call_deferred()
		return
	if _player_ok():
		player.camera_hold(true)


func stop() -> void:
	if _busy:
		done = true      # süre dolmadan deklanşöre basıldı, baskı daha çıkıyor: kare çekildi ("Kaçırdınız" deniyor, sonra kare dosyaya giriyordu)
	active = false
	_in = false
	_far = false
	_birak()
	_sayac_sil()
	if _player_ok():
		player.camera_hold(false)
	queue_redraw()


func _exit_tree() -> void:
	if hud and is_instance_valid(hud):
		hud.tus.kamera = false
		hud.tus.vizor = false
	if active and _player_ok():
		player.camera_hold(false)


## Test: bölümün oyuncuyu koyduğu yerden hedefle göz arasında görünen bir engel var mı (önde duran tayfa, sandık,
## duvar). Kart kamerasının engel denetimi (LivePortrait.blocker) burada oyuncunun gözüyle: kişiler hem oyuncunun hem
## hedefin çevresinden toplanır. Yalnız bilgi verir (TESPITBLOCK); oyuncu yerinden oynayıp kareyi açabilir.
func _audit_frame() -> void:
	if target == null or not is_instance_valid(target) or not _player_ok() or not target.is_inside_tree():
		return
	var subj := target.get_parent() as Node3D
	if subj == null:
		return
	var eye := player.camera.global_position
	var head := target.global_position
	var people: Array = []
	for g: String in ["persons", "soldiers", "persons_hikmet"]:
		for q in get_tree().get_nodes_in_group(g):
			var pn := q as Node3D
			if pn == null or pn == subj or pn.is_ancestor_of(subj) or subj.is_ancestor_of(pn) or not pn.is_visible_in_tree() \
					or pn.is_queued_for_deletion() or pn.has_meta("corpse"):
				continue
			if pn.global_position.distance_to(eye) < 8.0 or pn.global_position.distance_to(head) < 4.0:
				people.append(pn)
	var b := LivePortrait.blocker(subj, eye, head, people, 0.0, 0.0)      # oyuncunun gözü önü kesik çekmez
	if b != null:
		var at := (b as Node3D).global_position if b is Node3D else Vector3.ZERO
		var kind: String = b.get_script().resource_path.get_file().get_basename() if b.get_script() else b.get_class()
		print("TESPITBLOCK who=%s blocker=%s/%s (%s) at=%s eye=%s dist=%.1f" % [who, b.get_parent().name if b.get_parent() else "",
			b.name, kind, at.snapped(Vector3.ONE * 0.1), eye.snapped(Vector3.ONE * 0.1), eye.distance_to(head)])


func _player_ok() -> bool:
	return player != null and is_instance_valid(player) and player.is_inside_tree()


func in_frame() -> bool:
	return _aim() == 2


## 0: hedef kadraj dışında, 1: konide ama çok uzak, 2: kadrajda (çekilebilir).
func _aim() -> int:
	if target == null or not is_instance_valid(target) or player == null:
		return 0
	if not hepsi.is_empty():
		_dist = 0.0
		for k: Variant in hepsi:
			if not is_instance_valid(k):
				return 0
			var y := player.camera.global_transform.affine_inverse() * ((k as Node3D).global_position + Vector3(0, 1.5, 0))
			if y.z > -2.0 or absf(y.x / y.z) > 0.42 or absf(y.y / y.z) > 0.32:
				return 0
			_dist = maxf(_dist, -y.z)
		return 1 if _dist > max_dist else 2
	var cam := player.camera
	var to := target.global_position - cam.global_position
	var fwd := -cam.global_transform.basis.z
	if rad_to_deg(fwd.angle_to(to.normalized())) >= maxf(cone_deg, rad_to_deg(atan2(yakin_r, to.length()))):
		return 0
	_dist = to.length()
	return 1 if _dist > max_dist else 2


## Hedefin önünü yakındaki bir şey tümüyle örtüyor mu (20o: gedik yerine siperin sepetleri çekiliyor, kare yine sayılıyordu).
## Yakın hedefte ilk ON_YAKIN, uzakta en çok ON_UZAK metreye bakılır (28o: 12 m ötedeki topun siperliği sur yerine çekiliyordu);
## hedefin ortasından ve dört yanından geçen beş bakışın en az ACIK_BAKIS'ı açıksa kare geçerlidir.
## Çekilen bir kişiyse yolun tamamına bakılır, yüzü görünmeden kare sayılmaz (_yuzu_kapali).
func _onu_kapali(delta: float) -> bool:
	if _kap_son:
		_kap_sure += delta
	if _kap_sure > (3.0 if player.frozen else 12.0):      # yerinden kıpırdayamayan oyuncu yana çekilemez
		return false
	_kap_t -= delta
	if _kap_t > 0.0:
		return _kap_son
	_kap_t = 0.3
	_duman = _dumanda(player.camera.global_position, target.global_position)
	if _duman:
		_kap_son = true
		return true
	if _yuzu_kapali(player.camera.global_position):
		_kap_son = true
		return true
	_kap_son = _dist > 6.0
	if not _kap_son:
		return false
	var goz := player.camera.global_position
	var yon := (target.global_position - goz).normalized()
	var yan := yon.cross(Vector3.UP).normalized()
	var ust := yan.cross(yon).normalized()
	var r := maxf(0.3, _dist * 0.02)
	var boy := clampf(_dist * 0.25, minf(ON_YAKIN, _dist * 0.5), ON_UZAK)
	var acik := 0
	for o: Vector3 in [Vector3.ZERO, yan * r, -yan * r, ust * r, -ust * r]:
		var uc := goz + (target.global_position + o - goz).normalized() * boy
		if not _bakis_kapali(goz, uc):
			acik += 1
	_kap_son = acik < ACIK_BAKIS
	return _kap_son


## Çekilen kişiler: hepsi verildiyse onlar, yoksa hedefin bağlı olduğu kişi (hedef yer ya da eşyaysa boş)
func _kisiler() -> Array:
	var l: Array = []
	for h: Variant in (hepsi if not hepsi.is_empty() else [target]):
		var q := h as Node if is_instance_valid(h) else null
		while q != null and not (q is Person or q is Soldier or q is Hikmet):
			q = q.get_parent()
		if q != null:
			l.append(q)
	return l


## Çekilen kişinin yüzünü başka biri ya da bir duvar örtüyor mu (30o: İmparator'un tam önünde yeniçeri duruyor, kare yine
## sayılıyordu). Yüzün ortası ve iki yanı: biri açıksa görünür. Başının üstüne bağlanan hedefler için kişinin kendi başı esas.
func _yuzu_kapali(goz: Vector3) -> bool:
	for k: Node3D in _kisiler():
		var rg = k.get("rig")
		var bas: Vector3 = (rg.head as Node3D).global_position + Vector3(0, 0.1, 0) if rg is Rig and is_instance_valid(rg.head) \
			else k.global_position + Vector3(0, 1.6, 0)
		var yol := bas - goz
		if yol.length() < 1.5:
			continue
		var kisi: Array = []
		for g: String in ["persons", "soldiers", "persons_hikmet"]:
			for q in get_tree().get_nodes_in_group(g):
				var p := q as Node3D
				if p == null or p == k or p.is_ancestor_of(k) or k.is_ancestor_of(p) or player.is_ancestor_of(p) or p.has_meta("corpse") \
						or p.is_queued_for_deletion() or not p.is_visible_in_tree():
					continue
				if Geometry3D.get_closest_point_to_segment(p.global_position + Vector3(0, 1.2, 0), goz, bas).distance_to(p.global_position + Vector3(0, 1.2, 0)) < 1.6:
					kisi.append(p)
		var yan := yol.normalized().cross(Vector3.UP).normalized() * 0.13
		var acik := false
		for o: Vector3 in [Vector3.ZERO, yan, -yan]:
			var bir: Array[Vector3] = [bas + o]
			if LivePortrait._person_blocker(bir, goz, bas + o, kisi) == null and not _duvar_var(goz, bas + o - yol.normalized() * 0.5):
				acik = true
				break
		if not acik:
			return true
	return false


func _duvar_var(goz: Vector3, uc: Vector3) -> bool:
	var haric: Array[RID] = [player.get_rid()]
	for i in 5:
		var q := PhysicsRayQueryParameters3D.create(goz, uc)
		q.exclude = haric
		var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return false
		if hit["collider"] is Node and LivePortrait._occludes(hit["collider"]):
			return true
		haric.append(hit["rid"])      # görünmez sınır: ardına bakılır
	return false


const ON_YAKIN := 8.0
const ON_UZAK := 20.0
const ACIK_BAKIS := 3
const DUMAN_HIZ := 2.2                # vizör açıkken rüzgâr dumanı bu hızla dağıtır
const DUMAN_AZ := 0.85                # bulutun ömrünün bu kadarı geçince ardı görünür

## Hedefle göz arasında barut dumanı duruyor mu (28o, 20o: "surdaki ilk toz" yerine ak duman çekiliyordu). Bulut
## "duman_bulutu" grubunda durur, işaretleri: dogum (ms), yaricap (m); Vfx.gun_blast bunları kendi koyar.
func _dumanda(goz: Vector3, uc: Vector3) -> bool:
	var var_mi := false
	for n: Node in get_tree().get_nodes_in_group("duman_bulutu"):
		var d := n as CPUParticles3D
		if d == null or not d.is_visible_in_tree():
			continue
		var m := d.global_position
		if Geometry3D.get_closest_point_to_segment(m, goz, uc).distance_to(m) > float(d.get_meta("yaricap", 5.0)):
			continue
		d.speed_scale = maxf(d.speed_scale, DUMAN_HIZ)
		var gecen := (Time.get_ticks_msec() - int(d.get_meta("dogum", 0))) / 1000.0
		if gecen * d.speed_scale / d.lifetime < DUMAN_AZ:
			var_mi = true
	return var_mi


func _bakis_kapali(goz: Vector3, uc: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(goz, uc)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit["collider"] is Node and LivePortrait._occludes(hit["collider"]):
		return true
	# Çarpışması olmayan büyük levhalar kendini "gorus_orter" grubuyla ve "kutu" işaretiyle (kendi ekseninde AABB) tanıtır
	for n: Node in get_tree().get_nodes_in_group("gorus_orter"):
		var d := n as Node3D
		if d != null and d.is_visible_in_tree() and d.has_meta("kutu"):
			var ters := d.global_transform.affine_inverse()
			if (d.get_meta("kutu") as AABB).intersects_segment(ters * goz, ters * uc) != null:
				return true
	# Çarpışması olmayan yığınlar (siper sepetleri, çuvallar): toplu çizimin tek tek kopyaları
	for id in RenderingServer.instances_cull_ray(goz, uc, player.get_world_3d().scenario):
		var mi := instance_from_id(id) as MultiMeshInstance3D
		if mi == null or not mi.is_visible_in_tree():
			continue
		for k: Array in _kopyalar(mi):
			var ters: Transform3D = k[0]
			if (k[1] as AABB).intersects_segment(ters * goz, ters * uc) != null and not (k[1] as AABB).has_point(ters * goz):
				return true
	return false


var _kop := {}                       # toplu çizimin kimliği -> [[dünyadan kopyaya dönüşüm, kopyanın kutusu]…]

## Bakışı örtebilecek boydaki kopyalar (0,4 - 2,3 m); ot, ağaç, mızraklı asker ve kalabalık çizimler sayılmaz
func _kopyalar(mi: MultiMeshInstance3D) -> Array:
	var id := mi.get_instance_id()
	if _kop.has(id):
		return _kop[id]
	var l: Array = []
	_kop[id] = l
	var mm := mi.multimesh
	if mm == null or mm.mesh == null or mm.transform_format != MultiMesh.TRANSFORM_3D or mm.instance_count > 400:
		return l
	var kutu := mm.mesh.get_aabb()
	if minf(kutu.size.x, minf(kutu.size.y, kutu.size.z)) < 0.2:
		return l
	for i in (mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count):
		var xf := mi.global_transform * mm.get_instance_transform(i)
		var b := (xf.basis.get_scale() * kutu.size).abs()
		if minf(b.x, minf(b.y, b.z)) >= 0.4 and maxf(b.x, maxf(b.y, b.z)) <= 2.3:
			l.append([xf.affine_inverse(), kutu])
	return l


func _yazi_sil() -> void:
	if _yazi != "" and hud.prompt_text() == _yazi:
		hud.set_prompt("")
	_yazi = ""


func _process(delta: float) -> void:
	_t += delta
	if _busy:
		return
	if not active or done:
		if _in or _far:
			_in = false
			_far = false
			_birak()
			if not done and _player_ok():      # bölüm vizörü dışarıdan kapattı: görüş yakınlaşmış kalıyordu
				player.camera_raise(false)
			queue_redraw()
		return
	if sure > 0.0:
		_sure_isle(delta)
		if not active:
			return
	var aim := _aim() if _sira_bende() else 0
	var kapali := aim == 2 and _onu_kapali(delta)
	if kapali:
		aim = 1
	if kapali != _kapali or _duman != _duman_son:
		_kapali = kapali
		_duman_son = _duman
		_yazi_sil()
	var now := aim == 2
	var far := aim == 1
	if now != _in or far != _far:
		_in = now
		_far = far
		if not now and not far:
			_birak()
		if _player_ok():
			player.camera_raise(now or far, _yakinlik())
	if _in or _far:
		var ham := tr("UI_PROMPT_TESPIT") if _in else (tr("UI_PROMPT_TESPIT_DUMAN" if _duman else "UI_PROMPT_TESPIT_KAPALI") if _kapali else tr("UI_PROMPT_TESPIT_FAR") % int(max_dist))
		if _yazi == "" or ham != _ham or hud.prompt_text() != _yazi:      # uzaktan menzile yürüyünce "Çok uzak" yazısı kalıyordu
			_ham = ham
			hud.set_prompt(ham)
			_yazi = hud.prompt_text()
	hud.tus.kamera = _in
	hud.tus.vizor = _in or _far
	queue_redraw()
	if _in and not _busy and hud.tus.deklansor():
		_shoot()


const KISI_BOY := 1.8
const VIZOR_ORAN := 0.488             # vizörün yüksekliği / ekran yüksekliği (_draw)
const KONI_PAY := 7.0                 # koni bundan dar olsa da yakınlık bunu kâğıtta tutar (29: vizör açılınca koni 4,5'ten 7'ye çıkar)
const VIZOR_DOLU := 0.2               # boyu bilinen hedef vizörün en az bu kadarını doldurur

## Makine kalkınca görüşün çarpanı. Uzaklığa göre: 8 m'de `yakin`, 60 m'de 0,5, 140 m'de 0,38. Hedefin boyu biliniyorsa
## karede nokta kalmayacak kadar daha yakın; ama nişan konisinin kenarındaki hedef kâğıdın dışına düşecek kadar değil.
func _yakinlik() -> float:
	var k := lerpf(yakin, minf(yakin, 0.5), clampf((_dist - 8.0) / 52.0, 0.0, 1.0)) - 0.12 * clampf((_dist - 60.0) / 80.0, 0.0, 1.0)
	var b := boy if boy > 0.0 else (KISI_BOY if hepsi.is_empty() and not _kisiler().is_empty() else 0.0)
	if b <= 0.0 or _dist < 1.0:
		return k
	var yari := maxf(b * 0.5 / _dist / (VIZOR_ORAN * VIZOR_DOLU), tan(deg_to_rad(maxf(cone_deg, KONI_PAY))) / _kagit_orani())
	return minf(k, rad_to_deg(2.0 * atan(yari)) / float(GameState.settings.get("fov", 72.0)))


## Kâğıda düşen alan / ekran: uzaktaki hedefte bütün ekran değil vizörün gördüğü (130 m'deki gedik fotoğrafta nokta kalıyordu)
func _kagit_orani() -> float:
	return lerpf(1.0, 0.56, clampf((_dist - 25.0) / 45.0, 0.0, 1.0))


## E şu an deklanşörün mü: dövüşte, merdivende, yerdeyken, ekran kararmışken değil; ekranda başka bir işin "[E] …" istemi
## duruyorsa da değil. Sokaktan geçen birinin (npc:) "E · Konuş" istemi kareyi engellemez.
func _sira_bende() -> bool:
	if player == null or not is_instance_valid(player) or player.combat or player.is_down or player.ladder != null or hud.is_faded():
		return false
	var p: String = hud.prompt_text()
	if p == "" or p == _yazi or player.focus_id.begins_with("npc:") or Ladder.istemi_mi(p, get_tree()):
		return true
	return not hud.tus._e_var(hud._istem_ham)


## Vizör kapandı: tuş bölüme döner, yalnız kendi yazdığımız istem silinir; bakılan şeyin istemi yeniden yazılsın
func _birak() -> void:
	if hud == null or not is_instance_valid(hud):
		return
	hud.tus.kamera = false
	hud.tus.vizor = false
	if _yazi != "" and hud.prompt_text() == _yazi:
		hud.set_prompt("")
		if _player_ok() and player.focus_id != "" and player.has_method("odak_yenile"):
			player.call("odak_yenile")
	_yazi = ""


func _shoot() -> void:
	if _busy or done:
		return
	_busy = true
	hud.tus.kamera = false
	hud.tus.vizor = false
	hud.set_prompt("")
	_yazi = ""
	var real := not GameState.autotest and _player_ok()
	shutter.emit()
	if real:
		player.camera_flash()
		player.camera_visible(false)
	var f0 := player.camera.fov if real else 0.0
	if real and _dist > 25.0:
		player.camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(f0) * 0.5) * _kagit_orani()))
	var path: String = await hud.snap_photo(who, not real)
	if real and _player_ok() and _dist > 25.0:
		player.camera.fov = f0
	_in = false
	_far = false
	queue_redraw()
	if real and _player_ok():
		player.camera_visible(true)
		player.camera_eject(hud.last_snap)
		await get_tree().create_timer(1.8).timeout        # makine dönsün, baskı yuvadan çıksın, kare belirsin
		if _player_ok():
			player.camera_hold(false)
		hud.show_polaroid(who, kare_adi)                            # makine inince köşede baskının kendisi
	done = true
	active = false
	_busy = false
	_sayac_sil()
	taken.emit(path)


## Kalan saniye; sag_ust: kutunun sağ üst köşesi. Son 5 saniyede kırmızı ve nabızlı
func _sayi_ciz(sag_ust: Vector2) -> void:
	var font := ThemeDB.fallback_font
	var az := kalan() <= 5.0
	var yazi := tr("UI_KALAN_SN") % ceili(kalan())
	var en := maxf(48.0, font.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 20.0)
	draw_rect(Rect2(sag_ust - Vector2(en, 0), Vector2(en, 34)), Color(0.45, 0.05, 0.03, 0.75) if az else Color(0, 0, 0, 0.5))
	draw_string(font, sag_ust + Vector2(-en, 26), yazi, HORIZONTAL_ALIGNMENT_CENTER, en, 26, Color(1, 0.9, 0.8, 0.75 + 0.25 * sin(_t * 8.0)) if az else Color.WHITE)


## Vizör: dışı kararır, köşe çizgileri, üçte bir ızgarası, merkez artısı, kayıt noktası ve dosyadaki kare sayısı.
func _draw() -> void:
	if not (_in or _far):
		if sure > 0.0 and active and not _busy and hud != null and hud._hedef_ham == "":
			_sayi_ciz(Vector2(size.x * 0.5 + 24.0, 60.0))
		return
	var vs := size
	var w := minf(vs.y * 0.66, vs.x * 0.7)
	var h := w * 0.74
	var r := Rect2((vs - Vector2(w, h)) * 0.5 - Vector2(0, vs.y * 0.05), Vector2(w, h))
	var dark := Color(0, 0, 0, 0.4)
	draw_rect(Rect2(0, 0, vs.x, r.position.y), dark)
	draw_rect(Rect2(0, r.end.y, vs.x, vs.y - r.end.y), dark)
	draw_rect(Rect2(0, r.position.y, r.position.x, h), dark)
	draw_rect(Rect2(r.end.x, r.position.y, vs.x - r.end.x, h), dark)
	var c := Color(1, 1, 1, 0.78 + 0.22 * sin(_t * 6.0))
	if _far:
		c = Color(1, 0.42, 0.36, 0.85)
	var k := 28.0
	for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var sx := 1.0 if corner.x < vs.x * 0.5 else -1.0
		var sy := 1.0 if corner.y < r.get_center().y else -1.0
		draw_line(corner, corner + Vector2(k * sx, 0), c, 3.0)
		draw_line(corner, corner + Vector2(0, k * sy), c, 3.0)
	var faint := Color(1, 1, 1, 0.16)
	for i: int in [1, 2]:
		var x: float = r.position.x + w * i / 3.0
		var y: float = r.position.y + h * i / 3.0
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), faint, 1.0)
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), faint, 1.0)
	var mid := r.get_center()
	draw_line(mid - Vector2(11, 0), mid + Vector2(11, 0), c, 1.5)
	draw_line(mid - Vector2(0, 11), mid + Vector2(0, 11), c, 1.5)
	var font := ThemeDB.fallback_font
	var back := Color(0, 0, 0, 0.45)                     # yazılar açık gökte, denizde de okunsun
	draw_rect(Rect2(r.position + Vector2(10, 10), Vector2(64, 24)), back)
	draw_circle(r.position + Vector2(22, 22), 6.0, Color(1, 0.25, 0.2, c.a))
	draw_string(font, r.position + Vector2(36, 28), "Z-0", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)
	if sure > 0.0 and not _busy:
		_sayi_ciz(Vector2(r.end.x - 10, r.position.y + 10))
	var label := tr("UI_CAM_TEST")
	if _far:
		label = tr("UI_CAM_DUMAN" if _duman else "UI_CAM_KAPALI") if _kapali else tr("UI_CAM_FAR") % int(_dist)
	elif who != "siege_test":
		label = "%s %d/%d" % [tr("UI_CAM_FRAME"), mini(BolumSirasi.page_count() + 1, BolumSirasi.page_total()), BolumSirasi.page_total()]
	var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var ly := r.position.y + (50.0 if sure > 0.0 and not _busy else 10.0)      # üst köşe: altta "Çok uzak…" isteminin altında kalıyordu
	draw_rect(Rect2(Vector2(r.end.x - lw - 26, ly), Vector2(lw + 16, 24)), back)
	draw_string(font, Vector2(r.end.x - lw - 18, ly + 18), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)

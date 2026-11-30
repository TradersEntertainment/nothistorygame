extends Node3D
## G25 "DERİ" KATMANI: yordamsal bebeğin (Person / Soldier / Hikmet, CharKit parçaları + Rig) üstüne kadro modeli
## (assets/models/g/kadro/<ad>.glb: Tripo biped iskelet, 41 kemik, T-poz dinlenme, +X'e bakar) giydirir.
## Bebeğin ağları GİZLENİR, pivotları kalır: oyun mantığı, eklentiler (alet, kalkan, yük), look_at, Unclip, denetimler
## pivotlara bakmayı sürdürür. Model rig.body pivotunun çocuğudur (yürüyüş inişi, oturma, eğilme gövdeyle gelir).
##
## Hareket iki katman:
##   1. Gövde animasyonu: kişi yalnız yürüyor/koşuyor/duruyorsa (iş, jest, kilit, kalkan, eşya, konuşma yok) modelin kendi
##      walk/run/idle/standing_relax/look_around animasyonu (yürüyüş hızı Rig.speed'den; doğal hız modelden ölçülür).
##   2. Rig aktarımı: geri kalan her şey. Pivot dönüşleri kemiklere aktarılır (T-poz → "kollar aşağı" başvuru pozu başta
##      bir kez); kol ve bacak iki kemikli IK ile bebeğin el/bilek noktasına uzanır (eşya pivotta kalır, el ona gider).
##   Aktarım karenin EN SONUNDA (RenderingServer.frame_pre_draw; başsızda bir sonraki karenin process_frame'i): Rig'den
##   sonra pivot yazan tween'ler, OarGrip, Slipway, Yığılma, Gunner... yazdıktan sonra okunur. Kişinin _process'inden
##   hemen sonra (bu düğüm kişinin çocuğu) pivotlar kaydedilir; kare sonunda farklıysa dış yazar var: katman 2.
##   İki katman arası 0,2 sn karışım.
## Bayrak: GDERI=0 ortam değişkeni ya da --gderi=0 kullanıcı argümanı: bugünkü bebekler (önce/sonra kareleri).
## Modeli olmayan kişi bugünkü bebekle kalır (uyarı satırı "GDERI yok ...").

const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
## Model malzemesi/ölçü sürümü (kalabalık önbelleği bunu okur: Faz C)
const SURUM := 1
## Katmanlar arası karışım süresi (sn)
const KARISIM := 0.2
## Başvuru: kişinin baş kemiği hizası = rig.head pivotu − bu kadar (Person 1,58 → 1,43; Hikmet 1,50 → 1,35)
const BAS_ALT := 0.15
## Yordamsal bebeğin bileği ile tabanı arası (Ayak.TABAN)
const RIG_TABAN := 0.0765
## Yürüme / koşma eşikleri (m/sn, 1,8 m kişi): Rig'in yürüme eşiği 0,35; koşuya geçiş modelin doğal hızlarının ortası
const YURU_ESIK := 0.35
const KOSU_ESIK := 1.55
const BOSTA := ["idle", "standing_relax", "look_around"]

static var _etkin := -1
## >0 iken yeni giydirme yok (kalabalık pişirme, portre ikizi)
static var kapali := 0
static var _hepsi: Array = []
static var _bagli := false
static var _sahne: Dictionary = {}
static var _hiz: Dictionary = {}
static var _malz: Dictionary = {}
static var _uyarildi: Dictionary = {}
## Ölçüm: kurulan model sayısı ve kurulum süresi (asker_olcum)
static var kurulan := 0
static var kurulum_us := 0

var kisi: Node3D
var rig: Rig
var ad := ""
var model: Node3D
var skel: Skeleton3D
var ap: AnimationPlayer
var olcek := 1.0
var _gizli: Array = []
var _hazir := false
var _w2 := 1.0          # katman 2 ağırlığı (1: tam Rig aktarımı)
var _k1 := false
var _dis_t := 0.0       # dış yazar görüldü: bu kadar sn katman 2
var _anim := ""
var _bos_t := 0.0
var _rng := RandomNumberGenerator.new()
var _snap := PackedFloat32Array()
var _pivs: Array = []
var _qbs := Quaternion.IDENTITY     # iskelet uzayı → gövde (rig.body) uzayı (yalnız dönme)
var _b := {}                        # kemik adı → indeks
var _grest: Array = []              # kemik → küresel dinlenme (iskelet uzayı)
var _zincir: Array = []             # kol/bacak zincirleri
var _bas_i := -1
var _boyun_i := -1
var _hip_i := -1
var _root_i := -1
var _ayak_taban := 0.05             # model: bilek kemiği–taban (model birimi)
var _kalca_m := 0.44                # model: kalça yüksekliği (model birimi)
var _kalca_r := 0.66                # bebek: bacak pivotu yüksekliği (gövde uzayı)
var _yazilan: PackedInt32Array      # katman 2'de dinlenmeye çekilen kemikler
var _model_y0 := 0.0
var _v_walk := 0.9
var _v_run := 2.2


static func acik() -> bool:
	if _etkin < 0:
		_etkin = 1
		if OS.get_environment("GDERI") == "0":
			_etkin = 0
		for a in OS.get_cmdline_user_args():
			if a == "--gderi=0":
				_etkin = 0
			elif a == "--gderi=1":
				_etkin = 1
	return _etkin == 1


## Kanca: kişi kurulup Rig yapıldıktan sonra tek çağrı. Model çözümü (spk metası add_child'dan sonra konabildiği için)
## ve kurulum kişinin ilk _process'ine ertelenir; gizlenecek ağların listesi ŞİMDİ alınır (sonradan eklenen eşya görünür).
static func giydir(n: Node3D, r: Rig) -> void:
	if not acik() or kapali > 0 or r == null or r.body == null:
		return
	if n.has_meta("portrait_double") or n.has_meta("gderi_yok"):
		return
	var g = (load("res://scripts/npc/g_deri.gd") as GDScript).new()
	g.name = "GDeri"
	g.kisi = n
	g.rig = r
	g._gizli = n.find_children("*", "MeshInstance3D", true, false)
	n.add_child(g)


func _process(delta: float) -> void:
	if not _hazir:
		_kur()
		return
	if not is_instance_valid(kisi) or model == null:
		return
	_kaydet()
	_dis_t = maxf(0.0, _dis_t - delta)
	var k1 := _k1_mi()
	_k1 = k1
	var hedef := 0.0 if k1 else 1.0
	_w2 = move_toward(_w2, hedef, delta / KARISIM)
	if _w2 >= 1.0:
		if ap.is_playing():
			ap.pause()
		return
	_animasyon(delta)


## Katman 1 koşulu: yalnız yürüyen/koşan/duran, eli boş, dik, işsiz kişi
func _k1_mi() -> bool:
	if not kisi.is_processing() or _dis_t > 0.0:
		return false
	if rig.lock != 0 or rig.activity != "" or rig.shield_up != 0 or rig.beam_arm or not rig._durus.is_empty():
		return false
	if rig._holding[0] or rig._holding[1]:
		return false
	if kisi.get("talking") == true or kisi.get("chatting") == true:
		return false
	for m in ["armed", "shoulder_load", "yigilma", "grip_lean", "geri_yuru"]:
		if kisi.has_meta(m):
			return false
	if kisi is Soldier and (kisi as Soldier).pose != "stand":
		return false
	if kisi.has_method("is_busy") and kisi.is_busy():
		return false
	if kisi.get("work_focus") != null and int(kisi.get("work_focus")) > 0:
		return false
	if absf(kisi.rotation.x) > 0.05 or absf(kisi.rotation.z) > 0.05:
		return false
	if absf(rig.body.rotation.z) > 0.3 or absf(rig.body.rotation.x) > 0.4 or rig.body.position.y < -0.1:
		return false
	return true


func _animasyon(delta: float) -> void:
	var sc := maxf(olcek * kisi.scale.x, 0.01)
	var v := rig.speed
	var ad_ := ""
	var hiz := 1.0
	if v > KOSU_ESIK * sc / 1.8:
		ad_ = "run"
		hiz = clampf(v / (_v_run * sc), 0.5, 2.0)
	elif v > YURU_ESIK:
		ad_ = "walk"
		hiz = clampf(v / (_v_walk * sc), 0.35, 2.2)
	else:
		_bos_t -= delta
		if _anim in BOSTA and _bos_t > 0.0:
			ad_ = _anim
		else:
			ad_ = BOSTA[_rng.randi() % BOSTA.size()] if _anim in BOSTA else "idle"
			var an := ap.get_animation(ad_)
			_bos_t = an.length if an else 8.0
	if not ap.has_animation(ad_):
		ad_ = "idle"
	ap.speed_scale = hiz
	if ad_ != _anim or not ap.is_playing():
		var gecis := _anim != ad_
		ap.play(ad_)
		if gecis and ad_ in BOSTA:
			ap.seek(_rng.randf() * ap.current_animation_length * 0.5, true)
		_anim = ad_


## Kişinin _process'i (Rig.update) bitti: pivotların bu andaki hâli. Kare sonunda farklıysa dış yazar var.
func _kaydet() -> void:
	var k := 0
	for p: Node3D in _pivs:
		var q := p.quaternion
		_snap[k] = q.x
		_snap[k + 1] = q.y
		_snap[k + 2] = q.z
		_snap[k + 3] = q.w
		k += 4
	var bp := rig.body.position
	_snap[k] = bp.y


func _dis_yazar() -> bool:
	var k := 0
	for p: Node3D in _pivs:
		var q := p.quaternion
		if absf(_snap[k] - q.x) + absf(_snap[k + 1] - q.y) + absf(_snap[k + 2] - q.z) + absf(_snap[k + 3] - q.w) > 0.002:
			return true
		k += 4
	return absf(_snap[k] - rig.body.position.y) > 0.002


## ---------------------------------------------------------------------------------------------------------------------
## Kurulum

func _kur() -> void:
	_hazir = true
	if not is_instance_valid(kisi) or not kisi.is_inside_tree():
		queue_free()
		return
	var t0 := Time.get_ticks_usec()
	var c := Esleme.coz(kisi)
	ad = str(c[0])
	if ad == "":
		var anahtar := "%s|%s" % [kisi.get_class(), c[1]]
		if not _uyarildi.has(anahtar):
			_uyarildi[anahtar] = true
			print("GDERI yok %s face=%s hat=%s (%s)" % [kisi.get_class(), str(kisi.get("face_id")), str(kisi.get("hat")), c[1]])
		queue_free()
		return
	var ps: PackedScene = _sahne.get(ad)
	if ps == null:
		ps = load("res://assets/models/g/kadro/%s.glb" % ad)
		_sahne[ad] = ps
	model = ps.instantiate() as Node3D
	model.name = "GDeriModel"
	model.set_meta("birlik_yok", true)
	model.set_meta("gderi", ad)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	for i in skel.get_bone_count():
		_b[skel.get_bone_name(i)] = i
		_grest.append(skel.get_bone_global_rest(i))
	var bas_y: float = (_grest[_b["Head"]] as Transform3D).origin.y
	olcek = maxf(rig.head.position.y - BAS_ALT, 0.3) / bas_y
	model.rotation.y = -PI * 0.5
	model.scale = Vector3.ONE * olcek
	rig.body.add_child(model)
	_model_y0 = model.position.y
	_malzeme()
	for mi in _gizli:
		if is_instance_valid(mi):
			(mi as MeshInstance3D).visible = false
	# Gizli ağda giysi kumaşı boşa çalışmasın
	rig.kumas = null
	rig._kumas_bakti = true
	_hazirla()
	# Baş pivotu modelin başına: portre/kamera/denetim baş noktası rig.head'i okur
	var bas_g := _govde((_grest[_bas_i] as Transform3D).origin)
	rig.head.position = Vector3(rig.head.position.x, bas_g.y + 0.09 * olcek / 1.8, rig.head.position.z)
	for an in ["idle", "walk", "run", "standing_relax", "look_around"]:
		if ap.has_animation(an):
			ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	_rng.seed = hash(Vector3i(roundi(kisi.global_position.x * 10.0), 0, roundi(kisi.global_position.z * 10.0)))
	_dogal_hiz()
	ap.play("idle")
	ap.seek(_rng.randf() * ap.current_animation_length, true)
	ap.pause()
	_w2 = 1.0
	_hepsi.append(self)
	if not _bagli:
		_bagli = true
		if DisplayServer.get_name() == "headless":
			(Engine.get_main_loop() as SceneTree).process_frame.connect(_tum)
		else:
			RenderingServer.frame_pre_draw.connect(_tum)
	kurulan += 1
	kurulum_us += Time.get_ticks_usec() - t0
	_son()


static func _tum() -> void:
	for g in _hepsi:
		if is_instance_valid(g):
			g._son()


## İskelet uzayındaki nokta → gövde (rig.body) uzayı
func _govde(p: Vector3) -> Vector3:
	return rig.body.to_local(skel.to_global(p))


func _malzeme() -> void:
	var sc := olcek * kisi.scale.x
	var anahtar := "%s|%d|%s" % [ad, roundi(sc * 20.0), Props.outlines]
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.set_meta("birlik_yok", true)
		mi.set_meta("gderi", ad)
		for i in mi.mesh.get_surface_count():
			var k := "%s|%s|%d" % [anahtar, mi.name, i]
			var m: Material = _malz.get(k)
			if m == null:
				var src := mi.get_active_material(i) as BaseMaterial3D
				var mm: BaseMaterial3D = src.duplicate() if src else StandardMaterial3D.new()
				mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
				mm.roughness = 0.9
				mm.metallic = 0.0
				mm.cull_mode = BaseMaterial3D.CULL_DISABLED
				# Karakter malzemesi gibi: gölge almaz (şapka gölgesinde yüz kararmasın), hafif kenar ışığı
				mm.disable_receive_shadows = true
				mm.rim_enabled = true
				mm.rim = 0.22
				mm.rim_tint = 0.5
				if Props.outlines and not mm.emission_enabled:
					var o := StandardMaterial3D.new()
					o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					o.albedo_color = Props.OUTLINE_COLOR
					o.cull_mode = BaseMaterial3D.CULL_FRONT
					o.grow = true
					# Kontur nesne uzayında büyür: ölçekli modelde kalınlık ölçeğe bölünür
					o.grow_amount = Props.OUTLINE_WIDTH / maxf(sc, 0.01)
					o.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
					mm.next_pass = o
				m = mm
				_malz[k] = m
			mi.set_surface_override_material(i, m)


## Kemik indeksleri, başvuru ("kollar aşağı") pozu, zincirler, pivot listesi
func _hazirla() -> void:
	_qbs = Quaternion((rig.body.global_basis.inverse() * skel.global_basis).orthonormalized())
	_bas_i = _b["Head"]
	_boyun_i = _b["NeckTwist02"]
	_hip_i = _b["Hip"]
	_root_i = _b["Root"]
	var asagi := (_qbs.inverse() * Vector3.DOWN).normalized()
	# Bebeğin sol (-x) kolu hangi model kolu: iskelet uzayından gövde uzayına çevrilmiş omuz konumunun işaretiyle
	var l_x := _govde((_grest[_b["L_Upperarm"]] as Transform3D).origin).x
	var rig_l := rig.arm_l.position.x
	var es := {"l": "L_" if signf(l_x) == signf(rig_l) else "R_", "r": "R_" if signf(l_x) == signf(rig_l) else "L_"}
	for yan in ["l", "r"]:
		var m: String = es[yan]
		var arm: Node3D = rig.arm_l if yan == "l" else rig.arm_r
		var el: Node3D = rig.elbow_l if yan == "l" else rig.elbow_r
		var leg: Node3D = rig.leg_l if yan == "l" else rig.leg_r
		var kn: Node3D = rig.knee_l if yan == "l" else rig.knee_r
		if arm and el:
			_zincir.append(_zincir_kur("kol", [arm, el, el.get_node_or_null("Wrist")], [m + "Upperarm", m + "Forearm", m + "Hand"], asagi, yan))
		if leg and kn:
			_zincir.append(_zincir_kur("bacak", [leg, kn, kn.get_node_or_null("Ankle")], [m + "Thigh", m + "Calf", m + "Foot"], asagi, yan))
	_pivs = [rig.head]
	for z: Dictionary in _zincir:
		for p in z["piv"]:
			if p != null:
				_pivs.append(p)
	_snap.resize(_pivs.size() * 4 + 1)
	_ayak_taban = (_grest[_b["L_Foot"]] as Transform3D).origin.y
	_kalca_m = (_grest[_hip_i] as Transform3D).origin.y
	_kalca_r = rig.leg_l.position.y if rig.leg_l else 0.66
	# Katman 2'de dinlenmeye çekilecekler: animasyonun dokunduğu, zincirde olmayan kemikler
	var zk := {}
	for z: Dictionary in _zincir:
		for i in z["kem"]:
			zk[i] = true
	zk[_bas_i] = true
	for i in skel.get_bone_count():
		if not zk.has(i):
			_yazilan.append(i)


func _zincir_kur(tur: String, piv: Array, adlar: Array, asagi: Vector3, yan: String) -> Dictionary:
	var kem: Array = []
	for a in adlar:
		kem.append(_b[a])
	var g0: Transform3D = _grest[kem[0]]
	var g1: Transform3D = _grest[kem[1]]
	var g2: Transform3D = _grest[kem[2]]
	var yon := (g1.origin - g0.origin).normalized()
	var q := Quaternion(yon, asagi)
	var d: Array = []
	for i in 3:
		d.append(q * Quaternion((_grest[kem[i]] as Transform3D).basis.orthonormalized()))
	var par := skel.get_bone_parent(kem[0])
	return {"tur": tur, "yan": yan, "piv": piv, "kem": kem, "d": d,
		"par_q": Quaternion((_grest[par] as Transform3D).basis.orthonormalized()),
		"s": g0.origin, "a": g0.origin.distance_to(g1.origin), "b": g1.origin.distance_to(g2.origin),
		"off1": skel.get_bone_rest(kem[1]).origin, "off2": skel.get_bone_rest(kem[2]).origin,
		# El kemiğinin kendi uzayında önkol doğrultusu (avucun yönü)
		"el_yon": g2.basis.orthonormalized().inverse() * (g2.origin - g1.origin).normalized()}


## Modelin doğal yürüme/koşu hızı (model birimi/sn): basan ayağın geriye kayma hızı (animasyon yerinde)
func _dogal_hiz() -> void:
	if _hiz.has(ad):
		_v_walk = _hiz[ad][0]
		_v_run = _hiz[ad][1]
		return
	var vs: Array = [0.9 / 1.8, 2.2 / 1.8]
	var ayaklar := [_b["L_Foot"], _b["R_Foot"]]
	for k in 2:
		var an_ad: String = ["walk", "run"][k]
		if not ap.has_animation(an_ad):
			continue
		var an := ap.get_animation(an_ad)
		ap.play(an_ad)
		var n := 64
		var dt := an.length / n
		var izler: Array = [[], []]
		for s in n + 1:
			ap.seek(s * dt, true)
			for f in 2:
				var p := skel.get_bone_global_pose(ayaklar[f]).origin
				izler[f].append(p)
		var top := 0.0
		var say := 0
		for f in 2:
			var iz: Array = izler[f]
			var miny := 1e9
			for p: Vector3 in iz:
				miny = minf(miny, p.y)
			for s in n:
				var a: Vector3 = iz[s]
				var b: Vector3 = iz[s + 1]
				if a.y < miny + 0.012 and b.y < miny + 0.012:
					top += Vector2(b.x - a.x, b.z - a.z).length() / dt
					say += 1
		if say > 0:
			vs[k] = top / say
	ap.stop()
	_hiz[ad] = vs
	_v_walk = vs[0]
	_v_run = vs[1]


## ---------------------------------------------------------------------------------------------------------------------
## Kare sonu: aktarım ve karışım

func _son() -> void:
	if model == null or not is_instance_valid(kisi):
		return
	if not kisi.is_visible_in_tree():
		return
	if _dis_yazar():
		_dis_t = 0.3
		if _w2 < 1.0 and _k1:
			pass
	var w := _w2
	if _dis_t > 0.0 and _k1:
		# Dış yazar bu karede başladı: karışım buradan başlar (sıçrama yok)
		w = maxf(w, 0.0)
	# Katman 1: Hip yatay ötelemesi dinlenmeye; baş Rig'den (sokak gözü)
	if w <= 0.0:
		_hip_sabitle(1.0)
		if rig.stare_t > 0.0:
			_bas_ekle()
		model.position.y = _model_y0
		_guncelle()
		return
	var hedef := {}
	# Başvuru: gövde uzayındaki pivot dönüşü → iskelet uzayı
	var qi := _qbs.inverse()
	var hq := qi * rig.head.quaternion * _qbs
	var boyun_q := Quaternion((_grest[_boyun_i] as Transform3D).basis.orthonormalized())
	var bas_rest := Quaternion((_grest[_bas_i] as Transform3D).basis.orthonormalized())
	hedef[_bas_i] = boyun_q.inverse() * (hq * bas_rest)
	# Oturan/çömelen: model kalçası bebeğinkinden yüksek; kök aşağı (bacak IK'sı ayağı bebeğin bileğine götürür)
	var cokus := clampf(-rig.body.position.y / 0.22, 0.0, 1.0)
	var y_ek := -(_kalca_m * olcek - _kalca_r) * cokus
	model.position.y = lerpf(_model_y0, _model_y0 + y_ek, w)
	var skel_inv := skel.global_transform.affine_inverse()
	for z: Dictionary in _zincir:
		var piv: Array = z["piv"]
		var d: Array = z["d"]
		var r0: Quaternion = (piv[0] as Node3D).quaternion.normalized()
		var r1: Quaternion = r0 * (piv[1] as Node3D).quaternion.normalized()
		var r2: Quaternion = r1 * ((piv[2] as Node3D).quaternion.normalized() if piv[2] != null else Quaternion.IDENTITY)
		var g0: Quaternion = (qi * r0 * _qbs) * d[0]
		var g1: Quaternion = (qi * r1 * _qbs) * d[1]
		var g2: Quaternion = (qi * r2 * _qbs) * d[2]
		# IK: el bebeğin avucuna (eşya pivotta), ayak bebeğin bileğine
		var hdf := Vector3.INF
		var esya := false
		if z["tur"] == "kol":
			var el: Node3D = piv[1]
			esya = rig._holding[0 if z["yan"] == "l" else 1]
			if el.has_meta("hand") and (esya or rig.activity in IS_KOL or kisi.get("_carried") != null):
				hdf = skel_inv * (el.global_transform * (el.get_meta("hand") as Vector3))
				if esya:
					hdf = _tutus(z, el, hdf, skel_inv)
		elif piv[2] != null:
			var ank: Node3D = piv[2]
			var tw := ank.global_transform * Vector3(0, -RIG_TABAN, 0)
			hdf = skel_inv * tw + Vector3(0, _ayak_taban, 0)
		var kem: Array = z["kem"]
		var uzat := 1.0
		if hdf != Vector3.INF and (esya or z["tur"] == "bacak" or (hdf - (z["s"] as Vector3)).length() <= z["a"] + z["b"]):
			# Eşya kolun eriminin dışında (asılı kova, buhurdan): kol en çok %25 uzar (el eşyadan kopmasın)
			if esya:
				uzat = clampf((hdf - (z["s"] as Vector3)).length() / ((z["a"] + z["b"]) * 0.995), 1.0, UZAT_EN)
			var sonuc := _ik(z, g0, g1, hdf, uzat)
			g0 = sonuc[0]
			g1 = sonuc[1]
		if z["tur"] == "kol" and (uzat != 1.0 or z.get("uzat", 1.0) != 1.0):
			z["uzat"] = uzat
			skel.set_bone_pose_scale(kem[0], Vector3.ONE * uzat)
			skel.set_bone_pose_scale(kem[2], Vector3.ONE / uzat)
		hedef[kem[0]] = (z["par_q"] as Quaternion).inverse() * g0
		hedef[kem[1]] = g0.inverse() * g1
		hedef[kem[2]] = g1.inverse() * g2
	for i in _yazilan:
		hedef[i] = skel.get_bone_rest(i).basis.get_rotation_quaternion()
	for i: int in hedef:
		var q: Quaternion = hedef[i]
		if w < 1.0:
			q = skel.get_bone_pose_rotation(i).slerp(q, w)
		skel.set_bone_pose_rotation(i, q)
	_hip_sabitle(1.0)
	if w >= 1.0:
		skel.set_bone_pose_position(_hip_i, skel.get_bone_rest(_hip_i).origin)
	_guncelle()


func _guncelle() -> void:
	skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)


## Eli eşyaya götüren kol işleri (eşyasız da: iki el yükte/kürekte/kazanda)
const UZAT_EN := 1.25
const IS_KOL := ["carry", "push", "row", "dig", "sweep", "saw", "stir", "hammer", "chop", "paint", "haul"]


## Uzun eşya (mızrak, kürek sapı, sopa): bebeğin avucu modelin kolunun yetmediği yerdeyse el eşyanın ekseni boyunca
## yetişilen en yakın noktayı tutar (eşya yerinde kalır). Kısa eşyada avuç noktası kalır (kol en çok uzanır).
func _tutus(z: Dictionary, el: Node3D, hdf: Vector3, skel_inv: Transform3D) -> Vector3:
	var s: Vector3 = z["s"]
	var erim: float = (z["a"] + z["b"]) * 0.97
	if (hdf - s).length() <= erim:
		return hdf
	var ab := AABB()
	var ilk := true
	var wr := el.get_node_or_null("Wrist")
	for c in el.get_children():
		if c == wr or not c is Node3D or not (c as Node3D).visible or c.has_meta("not_held") or c is MeshInstance3D and _gizli.has(c):
			continue
		for m in ([c] if c is MeshInstance3D else []) + c.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if not mi.visible or _gizli.has(mi) or mi.mesh == null:
				continue
			var bb: AABB = skel_inv * mi.global_transform * mi.get_aabb()
			ab = bb if ilk else ab.merge(bb)
			ilk = false
	if ilk:
		return hdf
	var eks := 0
	if ab.size.y >= ab.size.x and ab.size.y >= ab.size.z:
		eks = 1
	elif ab.size.z >= ab.size.x:
		eks = 2
	var uz := ab.size[eks]
	if uz < 0.25 / maxf(olcek, 0.01):
		return hdf
	# Eksen: avuç noktasından geçen, kutunun en uzun kenarına paralel doğru; erim küresine en yakın noktası
	var d := Vector3.ZERO
	d[eks] = 1.0
	var lo := ab.position[eks] - hdf[eks]
	var hi := ab.position[eks] + uz - hdf[eks]
	var en := hdf
	var en_f := 1e9
	for k in 21:
		var t := lerpf(lo, hi, k / 20.0)
		var p := hdf + d * t
		var f := maxf((p - s).length() - erim, 0.0) + absf(t) * 0.05
		if f < en_f:
			en_f = f
			en = p
	return en


## İki kemikli IK (iskelet uzayı): zincirin kökü dinlenmedeki yerinde, uç hedefe; diz/dirsek aktarılan pozun düzleminde
func _ik(z: Dictionary, g0: Quaternion, g1: Quaternion, hdf: Vector3, k := 1.0) -> Array:
	var s: Vector3 = z["s"]
	var a: float = z["a"] * k
	var b: float = z["b"] * k
	var e0: Vector3 = s + g0 * (z["off1"] as Vector3) * k
	var u0: Vector3 = e0 + g1 * (z["off2"] as Vector3) * k
	var to := hdf - s
	var dist := clampf(to.length(), absf(a - b) + 0.001, a + b - 0.0005)
	if to.length() < 0.0001:
		return [g0, g1]
	var u := to.normalized()
	var cos_a := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
	var sin_a := sqrt(1.0 - cos_a * cos_a)
	var pole := (e0 - s) - u * (e0 - s).dot(u)
	if pole.length() < 0.0001:
		pole = (u0 - s).cross(u).cross(u)
		if pole.length() < 0.0001:
			return [g0, g1]
	pole = pole.normalized()
	var e := s + u * cos_a * a + pole * sin_a * a
	var q1 := Quaternion((e0 - s).normalized(), (e - s).normalized())
	var n0 := q1 * g0
	var n1 := q1 * g1
	var u1 := e + n1 * (z["off2"] as Vector3) * k
	var t := s + u * dist
	var q2 := Quaternion((u1 - e).normalized(), (t - e).normalized())
	return [n0, q2 * n1]


## Hip'in yatay ötelemesi (animasyona göre sabit farklı) dinlenmeye: geçişte sıçrama yok; dikey kalır
func _hip_sabitle(_k: float) -> void:
	var rb := skel.get_bone_pose_rotation(_root_i)
	var cur := skel.get_bone_pose_position(_hip_i)
	var rest := skel.get_bone_rest(_hip_i).origin
	var c := rb * cur
	var r := rb * rest
	c.x = r.x
	c.z = r.z
	skel.set_bone_pose_position(_hip_i, rb.inverse() * c)


func _bas_ekle() -> void:
	var hq := _qbs.inverse() * rig.head.quaternion * _qbs
	var pg := Quaternion(skel.get_bone_global_pose(_boyun_i).basis.orthonormalized())
	var loc := skel.get_bone_pose_rotation(_bas_i)
	skel.set_bone_pose_rotation(_bas_i, pg.inverse() * hq * pg * loc)


## Model giyili mi (denetimler, testler)
func giyili() -> bool:
	return model != null


## Modelin el kemiğinin dünya konumu (yan: "l"/"r" bebeğin kolu)
func el_konumu(yan: String) -> Vector3:
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == yan:
			return skel.global_transform * skel.get_bone_global_pose(z["kem"][2]).origin
	return Vector3.INF


## Modelin avucu (dünya): el kemiği başından kemik doğrultusunda 9 cm'lik parça [baş, uç] (parmak kemiği yok)
func avuc(yan: String) -> Array:
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == yan:
			var h: int = z["kem"][2]
			var g := skel.global_transform * skel.get_bone_global_pose(h)
			var yon: Vector3 = (g.basis * (z["el_yon"] as Vector3)).normalized()
			return [g.origin, g.origin + yon * 0.09]
	return [Vector3.INF, Vector3.INF]


func ayak_konumu(yan: String) -> Vector3:
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak" and z["yan"] == yan:
			return skel.global_transform * skel.get_bone_global_pose(z["kem"][2]).origin
	return Vector3.INF


func katman() -> int:
	return 1 if _w2 <= 0.0 else 2


func _exit_tree() -> void:
	_hepsi.erase(self)


func _enter_tree() -> void:
	if model != null and not self in _hepsi:
		_hepsi.append(self)

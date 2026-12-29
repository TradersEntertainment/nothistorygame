class_name LivePortrait
extends SubViewport
## Konuşma kartının canlı portresi: konuşan karakter sahnedeyse küçük bir kamera onun yüzünü çeker. Kart böylece
## karakterin oyundaki hâliyle aynıdır (miğfer, zırh, is, sarık) ve ağzı sesle birlikte oynar. Karakter sahnede
## yoksa (telsiz, uzak ses) Hud aynı görünüşle stüdyoda kurulan kopyasını gösterir (PortraitStudio).

## Kameranın yüze uzaklığı ve bakılan noktanın baş düğümünden yüksekliği: baş, başlığın tepesi ve omuz çizgisi
## kareye girer (stüdyo portresi de aynı kadrajı kullanır)
const DIST := 1.32
const AIM_UP := Vector3(0, 0.06, 0)
## Kartta başın çevresinde görünmesi gereken yarıçap (DIST uzaklığında karenin yarısından biraz az)
const FRAME := 0.2
## Açı seçerken kişilerden bırakılan pay: kıl payı açık açı, kişiler hafifçe sallanınca (rastgele faz) kapanıyordu; CI'da
## PORTRAITCHECK bu yüzden düştü (yerelde 200 denemede 15). Önce payla açık açı aranır, hiçbiri yoksa paysız.
const PAD := 0.05
## Modelin baş kemiği kafatasının dibindedir: bakılan nokta (AIM_UP eklenmeden) bunun bu kadar üstünde
const BAS_PAY := 0.113
## ÖNÜ KESİK ÇEKİM: kamerayla yüz arasında duran şey (makinenin dönen halkası, duvar, öndeki kişi) çizilmez: yakın düzlem yüzün bu kadar (m)
## önünde. Garajda halka kartı bulanık doldurunca kamera yana, enseye kaçıyordu. Bundan yakındaki engelde kamera eskisi gibi döner (swing)
const KES := 0.5
const EL_PAY := 0.3              # m: kişinin yüzünün önüne uzattığı kendi eli ve elindeki şey kesilmez, kesim onun önüne alınır
const YAKIN := 0.05
const MERCEK := 24.0             # derece
const YUZ_YARI := 0.19           # m: karenin yarısı yüzde en az bu kadarını görür (mercek)
## Kartta çizilmeyen katmanlar: oyuncunun elleri (Player.VM_LAYER) ve aynadaki yansıması (Mirror.REFLECT_LAYER)
const KATMAN := 0xFFFFF & ~(1 << 18) & ~(1 << 19)

var target: Node3D
var box: Control          # altyazı kutusu: kapanınca çekim durur
var _cam: Camera3D
const ONDEN := Vector2(0.0, 1.0)
var _swing := ONDEN     # yüzün önü kapalıysa: başın çevresindeki açı ve uzaklık çarpanı (swing)
var _check_t := 0.0
var _son_id := 0                    # son gösterilen kişi ve kartın kapandığı an: aynı kişinin art arda sözlerinde açı değişmez
var _son_ms := 0
var _sakin := Sakin.new()
var _kapali := 0                    # seçili açı kaç denetimdir kapalı
var _kolda := 0                     # kişinin kendi kolu kaç denetimdir yüzünün önünde
var _ac := true                     # açı bu karede yeniden seçilsin (yeni kişi)
var _gecen := 0.0                   # son yerleşmeden beri (sn)

## Kart kamerası sakin mi (25 Aralık, sahibi: "sol alttaki konuşma baloncuklarında karakterler çok titriyor"). Kamera her
## karede başın düğümüne kilitliydi: konuşurken başın her sallanışı kamerayı da oynatıyor, seyrek güncellenen kişide
## (GDeri._seyrek) model eski yerinde kalırken kamera gidiyordu; kartta hem yüz hem arkası titriyordu. PORTRE_ESKI=1: eski
static var SAKIN := not OS.has_environment("PORTRE_ESKI")
## Kamera kökün değil GÖRÜNEN gövdenin ve yüzün önünde durur, yerini model çizime hazır olunca alır (28o'da yürüyüp dönen Urban'ın
## kartında yarım baş görünüyordu: kök durmuş, model daha yürüyordu). KADRAJ0=1: eskisi
static var KADRAJ := SAKIN and not OS.has_environment("KADRAJ0")
const YUZ_PAY := 0.4             # rad: baş gövdeden bu kadar yana dönünce kamera yerinde kalır (bakışın döndüğü görünsün), fazlasında yüzü izler


## Kameranın bakış noktası gövdenin köküne bağlıdır (yürüyenle, gemiyle birlikte gecikmesiz gider); başın köke göre yeri
## ve gövdenin dönüşü süzülür: küçük sallanış kamerayı hiç oynatmaz, oturma ve dönme yumuşak izlenir.
class Sakin extends RefCounted:
	const PAY := 0.008           # başın köke göre bu kadar (m) oynaması kamerayı oynatmaz
	const PAY_ACI := 0.07        # gövdenin bu kadar (rad) dönmesi de
	const SURE := 0.13           # yerin süzme süresi (sn): kazan karıştıranın gövdesi izlenir, kare kare titreme süzülür
	const SERT := 0.025          # m: fark bunu aştıkça izleme karesiyle hızlanır (yürüyenin yüzü kartta 20 piksel sağa sola gidiyordu)
	const SURE_ACI := 0.4        # dönüşünki
	const KES := 0.7             # bundan büyük sıçrama (m): yeni kare, kesme
	const KUTU := 0.06           # m (DIST uzaklığında): yüz karenin ortasından en çok bu kadar kayar; yürüyüşe başlarken/dururken görünen model kökten 0,6 m ayrılabiliyor
	const DONUK := Vector2(0.25, 0.7)      # rad: fark bu aralıkta büyüdükçe dönüş SURE_ACI'den SURE_DON'a hızlanır
	const SURE_DON := 0.1        # gövdesiyle dönen kişide (sn)
	const ACI_EN := 0.35         # rad: kamera yüzün önünden en çok bu kadar geri kalır
	const ACILIS := 0.5          # sn: kart açılınca kamera bu süre yüze kilitli gibi izler (kişi o an oyuncuya dönüyor, kısa sözde yüzü görünsün)
	const ACILIS_EN := 0.08      # rad
	var acilis := 0.0
	var _rel := Vector3.INF
	var _off := Vector3.ZERO
	var _up := Vector3.UP

	func sifirla() -> void:
		_rel = Vector3.INF

	## Kamera zaten istenen yerde sayılır mı (aynı kişinin art arda sözlerinde boşuna sıçramasın)
	func onde(p: Array) -> bool:
		return _rel.is_finite() and _off.angle_to((p[0] as Vector3) - (p[1] as Vector3)) < ACI_EN * 0.5

	## p: LivePortrait.pose biçiminde [konum, bakılan nokta, yukarı]; kok: kişinin kökü
	## yakin: kameranın uzaklık çarpanı (yüze yaklaşmış kartta kutu da küçülür)
	func poz(p: Array, kok: Vector3, delta: float, yakin := 1.0) -> Array:
		acilis -= delta
		var rel: Vector3 = (p[1] as Vector3) - kok
		var off: Vector3 = (p[0] as Vector3) - (p[1] as Vector3)
		var up: Vector3 = p[2]
		if not _rel.is_finite() or rel.distance_to(_rel) > KES or up.dot(_up) < 0.5:
			_rel = rel
			_off = off
			_up = up
		else:
			var k := 1.0 - exp(-delta / SURE)
			var ka := 1.0 - exp(-delta / SURE_ACI)
			var d := rel - _rel
			var l := d.length()
			if LivePortrait.KADRAJ:
				k = 1.0 - exp(-delta / SURE * (1.0 + (l / SERT) * (l / SERT)))
			if l > PAY:
				_rel += d * ((l - PAY) / l) * k
			if LivePortrait.KADRAJ:
				_rel = rel - (rel - _rel).limit_length(KUTU * yakin)
			var a := _off.angle_to(off)
			if LivePortrait.KADRAJ:
				ka = 1.0 - exp(-delta / lerpf(SURE_ACI, SURE_DON, smoothstep(DONUK.x, DONUK.y, a)))
			if a > 2.4:
				_off = off
			elif a > PAY_ACI:
				_off = _off.slerp(off, maxf((a - PAY_ACI) / a * ka, (a - (ACILIS_EN if acilis > 0.0 else ACI_EN)) / a if LivePortrait.KADRAJ else 0.0))
			_up = _up.slerp(up, k).normalized() if _up.angle_to(up) > 0.001 else up
		return [kok + _rel + _off, kok + _rel, _up]


func _init() -> void:
	size = Vector2i(224, 224)
	own_world_3d = false
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	msaa_3d = Viewport.MSAA_2X
	_cam = Camera3D.new()
	_cam.fov = MERCEK
	_cam.near = YAKIN
	_cam.far = 400.0
	_cam.cull_mask = KATMAN
	add_child(_cam)


func _enter_tree() -> void:
	if KADRAJ and DisplayServer.get_name() != "headless" and not RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.connect(_son)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.disconnect(_son)


## Çizimden hemen önce: GDeri iskeleti bu karede yerleştirdi, kamera bir kare geriden gelmez
func _son() -> void:
	if target == null or not is_instance_valid(target) or not target.is_inside_tree() or get_tree().paused:
		return
	var p := _sakin.poz(pose(target), target.global_position, _gecen, _swing.y)
	_gecen = 0.0
	_cam.global_position = swung(p, _swing)
	_cam.look_at(p[1], p[2])
	_cam.fov = mercek(_cam.global_position.distance_to(p[1]))
	_kes_uygula(p[1])
	_cam.force_update_transform()


## Kişinin baş düğümü (Rig.head) ya da gövdenin 1.6 m yukarısı. Kişi modelini giymişse (GDeri) görünen modelin başı: eski bebek
## altında ayrı sallanıyor, ona bakan kart kamerasında yüz karenin içinde 40 piksel gezip titriyordu.
static func head_of(n: Node3D) -> Vector3:
	var g = n.get_node_or_null("GDeri") if SAKIN else null
	if g and g.get("skel") is Skeleton3D and int(g.get("_bas_i")) >= 0 and (g.skel as Skeleton3D).is_inside_tree():
		var t: Transform3D = (g.skel as Skeleton3D).global_transform * (g.skel as Skeleton3D).get_bone_global_pose(int(g._bas_i))
		return t.origin + n.global_transform.basis.y * BAS_PAY
	var r = n.get("rig")
	if r is Rig and (r as Rig).head and (r as Rig).head.is_inside_tree():
		return (r as Rig).head.global_position + Vector3(0, 0.02, 0)
	return n.global_position + Vector3(0, 1.6, 0)


## Hedefi ayarla; true: portre kullanılabilir.
func show_for(n: Node3D, main: Viewport) -> bool:
	target = n
	if n == null or not is_instance_valid(n) or not n.is_inside_tree():
		stop()
		return false
	world_3d = main.world_3d
	_check_t = 0.0
	if not SAKIN or n.get_instance_id() != _son_id or Time.get_ticks_msec() - _son_ms > 1500:
		_sakin.sifirla()
		_ac = true
	elif _swing != ONDEN:
		# Yeni söz: önünden çekilen biri yüzünden yana dönmüş kart önden bakışa döner (söz ortasında dönmez, orada sıçrama olurdu)
		var on := pose(n)
		if blocker(n, on[0], on[1], null, 0.0) == null:
			_ac = true
	if KADRAJ:      # yeni söz: kamera yumuşatmadan yüzün önünde başlar (yandan açılan kartta kısa söz yüz görünmeden bitiyordu)
		if not _sakin.onde(pose(n)):
			_sakin.sifirla()
		_sakin.acilis = Sakin.ACILIS
	_son_id = n.get_instance_id()
	_son_ms = Time.get_ticks_msec()
	var g = n.get_node_or_null("GDeri")
	if g and "_seyrek_t" in g:
		g._seyrek_t = 0.0        # kişi uzaktaysa seyrek güncelleniyordu: karttayken her karede
		if g.get("_sr") != null:
			g._sr.t = INF
	_place(0.0)
	_cek_t = 0.0
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if CEK0 else SubViewport.UPDATE_ONCE
	return true


func stop() -> void:
	target = null
	render_target_update_mode = SubViewport.UPDATE_DISABLED


## HIZ: kart, dünyayı ikinci kez çizer (26'da işlemci 3-5, ekran kartı 4-7 ms). 224 piksellik yüz saniyede 25-36 kez çekilir (oyun 60 kare:
## iki karede bir; 40 kareden yavaşsa her karede). PORTRECEK0=1: eskisi, her karede
## DENENDİ, KAZANDIRMADI (29 Aralık, 26/0/20/30o): yüzü her çekimde, arkasını saniyede 10 kez ayrı çekip birleştirmek. Fazladan çekimin kendi gideri
## 1,2-1,6 ms; konuşan yürüyünce arka yine her karede yenileniyor. Örtme ayıklaması (use_occlusion_culling) da çizimi azaltmıyor.
const CEK_ARA := 0.0245
static var CEK0 := OS.has_environment("PORTRECEK0")
var _cek_t := 0.0


func _process(delta: float) -> void:
	if target == null:
		_bosta(delta)
		return
	if not is_instance_valid(target) or not target.is_inside_tree() or (box and not box.visible):
		stop()
		return
	_check_t -= delta
	_son_ms = Time.get_ticks_msec()
	_place(delta)
	if not CEK0:
		_cek_t += delta
		if _cek_t >= CEK_ARA:
			_cek_t = 0.0
			render_target_update_mode = SubViewport.UPDATE_ONCE


## Kamera yüzün önünde (DIST), hafif yandan ve göz hizasının biraz üstünden (ortak "görüntülü arama" açısı).
func _place(delta: float) -> void:
	var cizimde := SAKIN and RenderingServer.frame_pre_draw.is_connected(_son)      # süzme _son'da ilerler, burada yalnız okunur
	if cizimde and _check_t > 0.0:      # HIZ: bu karede açı denetimi yok, kamerayı çizimden önce _son koyar
		_gecen += delta
		return
	var p := pose(target)
	if SAKIN:
		_gecen += delta if cizimde else 0.0
		p = _sakin.poz(p, target.global_position, 0.0 if cizimde else delta, _swing.y)
	if _check_t <= 0.0:
		_check_t = 0.25
		# Seçilen açı açık kaldıkça kalır: çeyrek saniyede bir yeniden seçilince önünden biri geçtikçe kamera açıdan açıya
		# sıçrıyordu (tek karede 39 piksel). Kapanan açı iki denetim üst üste kapalıysa değişir.
		if not SAKIN or _ac:
			_swing = swing(target, p)
			_ac = false
			_kapali = 0
			_kolda = 0
		elif blocker(target, swung(p, _swing), p[1]) == null:
			_kapali = 0
			_kolda = _kolda + 1 if kol_ortuyor(target, swung(p, _swing), p[1]) else 0
			if _kolda >= 5:      # gelip geçen el hareketi kamerayı oynatmaz; elini yüzünün önünde tutan 1,25 sn'de yandan görünür
				_swing = swing(target, p)
				_kolda = 0
		else:
			_kapali += 1
			if _kapali >= 2:
				_swing = swing(target, p)
				_kapali = 0
	_cam.global_position = swung(p, _swing)
	_cam.look_at(p[1], p[2])
	_cam.fov = mercek(_cam.global_position.distance_to(p[1]))
	_kes_uygula(p[1])


## Yüze sokulan kamera genişler: yüzün bütünü karede kalır (0,4-0,6 m'den 24 derecede yalnız alın ve gözlük görünüyordu)
static func mercek(uzak: float) -> float:
	return clampf(rad_to_deg(2.0 * atan(YUZ_YARI / maxf(uzak, 0.1))), MERCEK, 60.0)


## Yakın düzlemi yüzün KES kadar önüne koyar
func _kes_uygula(bas: Vector3) -> void:
	var y := maxf(YAKIN, _cam.global_position.distance_to(bas) - maxf(KES, _el_onde(target, _cam.global_position, bas)))
	if absf(y - _cam.near) > 0.004:
		_cam.near = y


## Kişinin kendi eli karede yüzünün ne kadar önünde (m, EL_PAY katılmış); karede değilse 0
static func _el_onde(n: Node3D, cam: Vector3, bas: Vector3) -> float:
	var g = n.get_node_or_null("GDeri")
	if g == null or not (g.get("skel") is Skeleton3D) or not (g.skel as Skeleton3D).is_inside_tree():
		return 0.0
	var sk := g.skel as Skeleton3D
	var yol := cam - bas
	var uz := yol.length()
	yol /= maxf(uz, 0.01)
	var en := 0.0
	for ad: String in ["L_Hand", "R_Hand"]:
		var i := sk.find_bone(ad)
		if i < 0:
			continue
		var v: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin - bas
		var onde := v.dot(yol)
		if onde > KES - EL_PAY and (v - yol * onde).length() < FRAME * 1.4 * (1.0 - onde / uz) + 0.12:
			en = maxf(en, onde + EL_PAY)
	return en


## Kartın kamerası: [konum, bakılan nokta, yukarı yönü]. Hud'un görüş denetimi de aynısını kullanır.
## Yatan konuşan (kirişin altındaki azap, kızaktaki yaralı, vurulup taşınan Giustiniani): kamera yüzün üstünde, başın tepesi
## karenin üstünde (eskiden yerden yatay bakıyor, kartta yan yatmış, yarısı zemine gömülü bir kafa görünüyordu).
static func pose(n: Node3D) -> Array:
	var b := n.global_transform.basis.orthonormalized()
	if b.y.y < 0.5:
		var face := b.z if b.z.y > -0.2 else Vector3.UP      # yüzüstü yatıyorsa tepeden
		# Başını yana çevirmiş yatan (30o'da sur dibindeki yaralı): kartta yalnız sarığı ve kulağı görünüyordu. Yüzü yerden yukarı
		# bakıyorsa kamera gövdenin değil yüzün önünde
		var yy := yuz_yonu(n)
		if yy != Vector3.ZERO and yy.y > -0.1:
			yy = yy - b.y * yy.dot(b.y)
			if yy.length() > 0.3:
				face = yy.normalized()
				face = (face + Vector3.UP * maxf(0.0, 0.25 - face.y)).normalized()      # zemine sürünmesin
				face = (face - b.y * face.dot(b.y)).normalized()
		var hl := head_of(n) + b.y * AIM_UP.y
		return [hl + face.normalized() * DIST + b.y * 0.06, hl, b.y]
	var h := head_of(n) + AIM_UP
	var fwd := on_yonu(n) if KADRAJ else b.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.BACK
	var side := fwd.cross(Vector3.UP).normalized()
	return [h + fwd * DIST + side * 0.18 + Vector3(0, 0.06, 0), h, Vector3.UP]


## Kameranın duracağı yön (dünya, yatay): görünen gövdenin önü; yüz ondan YUZ_PAY'dan çok yana dönmüşse yüze doğru kalanı kadar
static func on_yonu(n: Node3D) -> Vector3:
	var r = n.get("rig")
	var g: Vector3 = (r as Rig).body.global_basis.z if r is Rig and (r as Rig).body and (r as Rig).body.is_inside_tree() else n.global_basis.z
	g.y = 0.0
	if g.length() < 0.01:
		return n.global_basis.z
	g = g.normalized()
	var y := yuz_yonu(n)
	y.y = 0.0
	if y.length() < 0.4:      # başını önüne eğmiş ya da modeli yok
		return g
	var a := g.signed_angle_to(y.normalized(), Vector3.UP)
	return g.rotated(Vector3.UP, signf(a) * maxf(absf(a) - YUZ_PAY, 0.0))


## Görünen modelin yüzünün baktığı yön (dünya); bilinmiyorsa sıfır
static func yuz_yonu(n: Node3D) -> Vector3:
	var g = n.get_node_or_null("GDeri")
	if g == null or not (g.get("skel") is Skeleton3D) or int(g.get("_bas_i")) < 0:
		return Vector3.ZERO
	var sk := g.skel as Skeleton3D
	if not sk.is_inside_tree():
		return Vector3.ZERO
	var i := int(g._bas_i)
	var don := sk.get_bone_global_pose(i).basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
	# Modelin önü: kökün değil görünen gövdenin önü (kök dönünce gövde ardından gelir; kökten ölçülünce kart dönenin ensesine bakıyordu)
	var r = n.get("rig")
	var govde: Node3D = (r as Rig).body if KADRAJ and r is Rig and (r as Rig).body and (r as Rig).body.is_ancestor_of(sk) else n
	var on := (sk.global_basis.orthonormalized().inverse() * govde.global_basis.orthonormalized().z).normalized()
	return (sk.global_basis.orthonormalized() * (don * on)).normalized()


## Kişinin kendi kolu ya da eli yüzünün önünde mi (30o'da ellerini kaldıran tüfekçinin kartında yalnız kolu görünüyordu): ön
## kollar kameradan yüze giden çizgiye bu kadar yakınsa (m) yüz kapalı sayılır.
const KOL_PAY := 0.1
static func kol_ortuyor(n: Node3D, cam: Vector3, head: Vector3) -> bool:
	var g = n.get_node_or_null("GDeri")
	if g == null or not (g.get("skel") is Skeleton3D):
		return false
	var sk := g.skel as Skeleton3D
	if not sk.is_inside_tree():
		return false
	var yol := (cam - head).normalized()
	for ad: String in ["L_Hand", "R_Hand"]:
		var el := sk.find_bone(ad)
		if el < 0 or sk.get_bone_parent(el) < 0:
			continue
		var a: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.get_bone_parent(el)).origin
		var b: Vector3 = sk.global_transform * sk.get_bone_global_pose(el).origin
		var ust := sk.get_bone_parent(sk.get_bone_parent(el))
		if ust >= 0 and a.distance_to(b) < 0.12:      # araya bükülme kemiği girmişse dirsek bir üsttekidir
			a = sk.global_transform * sk.get_bone_global_pose(ust).origin
		if a.distance_to(b) < 0.02 or a.distance_to(b) > 0.7:
			continue
		var uc := b + (b - a).normalized() * 0.14      # parmaklar
		var c := Geometry3D.get_closest_points_between_segments(head, cam, a, uc)
		if c[0].distance_to(c[1]) < KOL_PAY and (c[1] - head).dot(yol) > 0.1:
			return true
	return false


## Yüzün önü görünen bir engelle kapalıysa (tünelde yan duvara dönük lağımcı, duvar dibindeki konuşan) kamera başın
## çevresinde döner ve gerekirse yaklaşır. Önce oyuncunun gözünün tarafı (oyuncu onu görüyorsa arası açıktır; kamera
## oyuncunun gerisine geçmez), sonra yanlar, en son arka. [açı, uzaklık çarpanı]; hiçbiri açık değilse yüze çok yakın.
## Önü açıksa ilk denemede döner (tek ışın).
static func swing(n: Node3D, p: Array) -> Vector2:
	var head: Vector3 = p[1]
	var up: Vector3 = (p[2] as Vector3).normalized()
	var front: Vector3 = (p[0] as Vector3) - head
	var near: Array = [[0.0, 9.0]]           # [açı, en uzak uzaklık]
	var arka: Array = []
	var eye := n.get_viewport().get_camera_3d() if n.is_inside_tree() else null
	if eye:
		var v := eye.global_position - head
		var f := front - up * front.dot(up)
		var vf := v - up * v.dot(up)
		if f.length() > 0.01 and vf.length() > 0.3:
			var ea := f.signed_angle_to(vf, up)
			if absf(ea) < 1.75:
				near.append([ea, vf.length() * 0.8])
			else:
				arka = [ea, vf.length() * 0.8]      # oyuncu arkasında: ense değil yandan yüz (ASCI 44); en son çare
	var faces := near.size()
	near.append_array([[0.6, 9.0], [-0.6, 9.0]])
	# Önce yüze yakın açılar normal ve biraz yakın uzaklıkta; sonra ön ve oyuncu tarafı çok yakından; en son geniş açılar
	var plan: Array = []                     # [açı, uzaklık çarpanı, en uzak uzaklık]
	for k: float in [1.0, 0.7]:
		for t: Array in near:
			plan.append([t[0], k, t[1]])
	for i in faces:
		plan.append([near[i][0], 0.45, near[i][1]])
	for a: float in [0.95, -0.95, 1.2, -1.2, 1.5, -1.5, 1.8, -1.8, PI]:
		if a == PI and not arka.is_empty():
			for k: float in [1.0, 0.7]:
				plan.append([arka[0], k, arka[1]])
		for k: float in [1.0, 0.7, 0.45]:
			plan.append([a, k, 9.0])
	var people := near_people(n, head)
	# Ön açıksa (kişilere payısız bakılınca) dönülmez: payı yalnız yanındakini sıyıran ön bakış dönmeye yetmiyordu ama
	# döndürüyordu (omuz omuza duranın salınımı ara sıra öndeki bakışı pay kadar sıyırıyordu)
	if blocker(n, swung(p, Vector2(0.0, 1.0)), head, people, 0.0) == null and not kol_ortuyor(n, p[0], head):
		return Vector2(0.0, 1.0)
	for pad: float in [PAD, 0.0, -1.0]:      # -1: yalnız kendi kolunun önünden kaçılamıyorsa kola bakılmaz
		for c: Array in plan:
			if front.length() * float(c[1]) > float(c[2]):
				continue
			var yer := swung(p, Vector2(c[0], c[1]))
			if pad >= 0.0 and kol_ortuyor(n, yer, head):
				continue
			if blocker(n, yer, head, people, maxf(pad, 0.0)) == null:
				return Vector2(c[0], c[1])
	return Vector2(0.0, 0.3)


static func swung(p: Array, s: Vector2) -> Vector3:
	var h: Vector3 = p[1]
	return h + ((p[0] as Vector3) - h).rotated((p[2] as Vector3).normalized(), s.x) * s.y


## Başla kamera arasındaki görünen engel (duvar, kaya, sandık, önde duran biri); konuşanın kendisi, oyuncu ve görünmez
## sınırlar sayılmaz. Kare yalnız yüz değil, başın çevresi de: ışınlar başın ortasından ve kareyi dolduran dört yanından
## (21o'da tek ışın açıktı ama lağımcının yanındaki kaya kartın yarısını kapatıyordu). Önce çarpışma, sonra kişiler, sonra
## çarpışması olmayan görünen ağlar (33o'da yapımı süren kulenin silindiri: kamera içinde kalıyor, kart boş görünüyordu).
## kes: başın bu kadar (m) önünden ötesine bakılmaz, kart kamerası orayı çizmez (KES); 0: göze kadar hepsine (tespit kamerası)
static func blocker(n: Node3D, cam: Vector3, head: Vector3, people: Variant = null, pad := 0.0, kes := KES) -> Node:
	var space := n.get_world_3d().direct_space_state
	var d := (cam - head).normalized()
	var a := d.cross(Vector3.UP)
	if a.length() < 0.1:
		a = d.cross(Vector3.RIGHT)
	a = a.normalized()
	var b := a.cross(d).normalized()
	var r := FRAME * clampf(cam.distance_to(head) / DIST, 0.3, 1.0)
	var from: Array[Vector3] = [head, head + a * r, head - a * r, head + b * r, head - b * r]
	var pay := minf(1.0, kes / maxf(cam.distance_to(head), 0.01)) if kes > 0.0 else 1.0
	for o in from:
		var ex: Array[RID] = []
		for i in 6:
			var q := PhysicsRayQueryParameters3D.create(o, o.lerp(cam, pay))
			q.exclude = ex
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				break
			var c = hit["collider"]
			if c is Node and _occludes(c):
				return c
			ex.append(hit["rid"])
	var who := _person_blocker(from, cam, head, people if people != null else near_people(n, head), pad, pay)
	if who:
		return who
	for o in from:
		var m := _mesh_blocker(n, o.lerp(cam, pay), o)
		if m:
			return m
	return null


## Konuşanın çevresindeki kişiler (bölükte ön sıradaki, barikatta yanındaki, sırada önündeki). Kişilerin çarpışması yok
## ve çizim sorgusu onları saymaz (_occludes); kart kamerası onları burada görür.
static func near_people(n: Node3D, head: Vector3) -> Array:
	var out: Array = []
	if not n.is_inside_tree():
		return out
	for g: String in ["persons", "soldiers", "persons_hikmet"]:
		for q in n.get_tree().get_nodes_in_group(g):
			var p := q as Node3D
			if p == null or p == n or p.is_ancestor_of(n) or n.is_ancestor_of(p) or not p.is_visible_in_tree() \
					or p.is_queued_for_deletion() or p.has_meta("corpse"):
				continue
			if p.global_position.distance_to(head) < DIST + 2.5:
				out.append(p)
	return out


## Kişi bir kapsül: ayağından gövdenin yukarı yönünde başlığın tepesine (yatan için yatay), yarıçapı omuz kadar. Başı
## kapsülün içinde kalan (onu taşıyan, iç içe duran) sayılmaz: ondan kaçılamaz.
static func _person_blocker(from: Array[Vector3], cam: Vector3, head: Vector3, people: Array, pad := 0.0, yol_pay := 1.0) -> Node:
	var ileri := (cam - head).normalized()
	for p in people:
		if not is_instance_valid(p):
			continue
		var t: Transform3D = (p as Node3D).global_transform
		var foot := t.origin
		var top := foot + t.basis.y * 2.0
		var r := 0.28 * t.basis.x.length()
		# Oturan, çömelen, yatan: gövde kapsülü başın (ve başlığın) üstünde biter; kapsülün ucu r kadar taşar.
		# Kürekte oturanın başının üstünden geçen bakış engellenmiş sayılmasın (eskiden herkes 2 m boyunda ayaktaydı).
		var rg = p.get("rig")
		if rg is Rig and is_instance_valid(rg.head):
			# Yalnız başın yüksekliği: kapsül ayağın dikinde kalır (boştaki baş/gövde salınımı kapsülü yana kaydırıp
			# omuz omuza duranı ara sıra engel saydırıyordu)
			var up := t.basis.y.normalized()
			var hp: Vector3 = foot + up * (((rg.head as Node3D).global_position - foot).dot(up) + (0.3 - r) * t.basis.y.length())
			if hp.distance_to(foot) < 2.0:
				top = hp
		if Geometry3D.get_closest_point_to_segment(head, foot, top).distance_to(head) < r:
			continue
		for o in from:
			var c := Geometry3D.get_closest_points_between_segments(o, o.lerp(cam, yol_pay), foot, top)
			# Omuz omuza duran (konuşanla aynı derinlikte) yüzü örtemez, karenin kenarında omzu görünür: yalnız ortadaki ışına bakılır
			if o != head and (c[1] - head).dot(ileri) < 0.2:
				continue
			if c[0].distance_to(c[1]) < r + pad:
				return p
	return null


## Çizim motorunun ışın sorgusu kutulara bakar; her aday kendi kutusunda kesin denenir. Dev ağlar (zemin, birleşik şehir:
## kutusu boşlukları da kapsar), ince direkler, saydam ve ışıksız ağlar (ışık, duman), kişiler sayılmaz. Başsız (çizimsiz)
## çalışmada boş döner.
static func _mesh_blocker(n: Node3D, cam: Vector3, head: Vector3) -> Node:
	var w := n.get_world_3d()
	if w == null:
		return null
	var l := RenderingServer.instances_cull_ray(head, cam, w.scenario)
	for id in l:      # önden istenmemiş büyük ağlar birlikte istenir: iş parçacıkları aynı anda çalışır, tek tek beklenmez
		var mi := instance_from_id(id) as MeshInstance3D
		if mi != null and mi.mesh != null and not (_uc_dunya == w.get_instance_id() and _uc.has(mi.mesh.get_instance_id())) and _engel_turu(mi) == 2:
			_uc_iste(mi.mesh, w)
	for id in l:
		var mi := instance_from_id(id) as MeshInstance3D
		var tur := _engel_turu(mi)
		if tur == 2:
			if _buyuk_engel(mi, w, head, cam):
				return mi
			continue
		if tur == 0 or not _occludes(mi):
			continue
		var box := mi.get_aabb()
		var inv := mi.global_transform.affine_inverse()
		var a := inv * head
		if box.has_point(a):
			continue        # baş kutunun içinde (taşıdığı, üstündeki şey): kendisini örtmez
		var b := inv * cam
		if box.has_point(b) or box.intersects_segment(a, b) != null:
			return mi
	return null


## Gölgelendiriciyle çizilen ışık (salonun pencere huzmesi, kandil halesi): görünür ama yüzü örtmez. Saray salonunda huzmenin
## kutusu herkesi "kapalı" saydırıyor, kart yüze yapışıyordu (Theodoros'un yalnız gözleri görünüyordu).
static var _isikli := {}                 # gölgelendiricinin kimliği -> ışık ağı mı


static func _isik_agi(sh: Shader) -> bool:
	if sh == null:
		return false
	var id := sh.get_instance_id()
	if not _isikli.has(id):
		_isikli[id] = sh.code.contains("blend_add")
	return _isikli[id]


## Büyük birleşik ağlar (yeni surların kesimleri, mazgallar: 12b'de İmparator'un kartında yalnız duvar görünüyordu). Kutuları
## boşlukları da kapladığından üçgenleriyle denenir. Üçgen ağacı ağ başına bir kez, iş parçacığında kurulur; konuşabilecek kişinin
## çevresindekiler söz gelmeden istenir (engel_onden, _bosta): ilk sözde 11 duvar tek karede hazırlanıyor, oyun 80 ms takılıyordu.
const UcgenIzgara := preload("res://scripts/level/ucgen_izgara.gd")
static var _uc := {}                     # ağın kimliği -> UcgenIzgara ya da null (çok büyük: denenmez)
static var _uc_dunya := 0
const BUYUK_UCGEN := 60000


static func _uc_iste(me: Mesh, w: World3D) -> void:
	if w.get_instance_id() != _uc_dunya:
		for u: Variant in _uc.values():
			if u != null:
				u.bekle()
		_uc.clear()
		_uc_dunya = w.get_instance_id()
	var id := me.get_instance_id()
	if not _uc.has(id):
		var n := UcgenIzgara.say(me)
		_uc[id] = UcgenIzgara.iste(me) if n > 0 and n <= BUYUK_UCGEN else null


static func _buyuk_engel(mi: MeshInstance3D, w: World3D, a: Vector3, b: Vector3) -> bool:
	_uc_iste(mi.mesh, w)
	var u: Variant = _uc[mi.mesh.get_instance_id()]
	if u == null or absf(mi.global_basis.determinant()) < 1e-9:
		return false
	var inv := mi.global_transform.affine_inverse()
	return u.carpar(inv * a, inv * b)


## Kartın engel saydığı türden bir ağ mı: 0 değil, 1 kutusuyla denenir, 2 büyük (üçgenleriyle)
static func _engel_turu(mi: MeshInstance3D) -> int:
	# Gölgesi kapalı ağlar da sayılır (sur dibindeki kırık merdivenler, kalkan siperleri)
	if mi == null or mi.mesh == null or not mi.is_visible_in_tree():
		return 0
	# Kartta çizilmeyen (oyuncunun elleri, aynadaki gövdesi, yalnız gölgesi) yüzü örtmez
	if mi.layers & KATMAN == 0 or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return 0
	var mal: Material = mi.material_override if mi.material_override else (mi.get_active_material(0) if mi.mesh.get_surface_count() > 0 else null)
	var m := mal as BaseMaterial3D
	if m and (m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED):
		return 0
	if mal is ShaderMaterial and _isik_agi((mal as ShaderMaterial).shader):
		return 0
	var gs := (mi.global_transform.basis.get_scale() * mi.get_aabb().size).abs()
	var en := maxf(gs.x, maxf(gs.y, gs.z))
	# Birleşik mobilya da (salonun taht takımı: 9 m'lik kutuda taht, şamdanlar ve aradaki boş yer) üçgenleriyle denenir; içi boş
	# birleşik ağlar da (zaman makinesinin halkası: kutusu dolu sayılıp yanında duran Hikmet'in kartı enseye dönüyordu)
	# Pişmiş odanın parçaları da ("model"): garajın afişleri tek ağ, kutusu odanın yarısı; önü boş Hikmet'in kartı yüze yapışıyordu
	if en > 25.0 or (en > 5.0 and mi.has_meta("birlik_yok")) or (en > 1.0 and mi.has_meta("birlesik")) or (en > 3.0 and mi.has_meta("model")):
		return 2
	return 0 if minf(gs.x, minf(gs.y, gs.z)) < 0.03 else 1


## n konuşursa kart kamerasının önüne girebilecek büyük ağlar (daha hazırlanmamış olanlar)
static func _cevre_ag(n: Node3D) -> Array[Mesh]:
	var out: Array[Mesh] = []
	var w := n.get_world_3d()
	if w == null:
		return out
	var r := DIST + FRAME
	for id in RenderingServer.instances_cull_aabb(AABB(head_of(n) - Vector3.ONE * r, Vector3.ONE * r * 2.0), w.scenario):
		var mi := instance_from_id(id) as MeshInstance3D
		if mi != null and mi.mesh != null and not (_uc_dunya == w.get_instance_id() and _uc.has(mi.mesh.get_instance_id())) and not mi.mesh in out and _engel_turu(mi) == 2:
			out.append(mi.mesh)
	return out


static func _konusanlar(agac: SceneTree) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for g: String in ["persons", "soldiers", "persons_hikmet"]:
		for q in agac.get_nodes_in_group(g):
			if q is Node3D and (q.has_meta("spk") or q.has_meta("speaker") or q is Hikmet) and (q as Node3D).is_visible_in_tree():
				out.append(q)
	return out


## Bölüm açılırken, perde altında (npc/onden_liste.gd): sahnedeki konuşanların çevresi, yakından uzağa, en çok `sure` ms
static func engel_onden(sahne: Node, sure := 250) -> void:
	if DisplayServer.get_name() == "headless" or not sahne.is_inside_tree():
		return
	var t0 := Time.get_ticks_msec()
	var kam := sahne.get_viewport().get_camera_3d()
	var o := kam.global_position if kam else Vector3.ZERO
	var l := _konusanlar(sahne.get_tree())
	l.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(o) < b.global_position.distance_squared_to(o))
	var say := 0
	for n in l:
		for me in _cevre_ag(n):
			if Time.get_ticks_msec() - t0 > sure:
				break
			_uc_iste(me, n.get_world_3d())
			say += 1
	if LoadingScreen.olcum_kipi():
		print("KART_ENGEL_ONDEN ms=%d kisi=%d ag=%d" % [Time.get_ticks_msec() - t0, l.size(), say])


## Oyun sürerken, kimse konuşmazken: yakındaki konuşanların çevresi yavaş yavaş (saniyede üç kişiye bakılır, karede en çok bir ağ)
const BOSTA_ARA := 0.33
const BOSTA_UZAK := 15.0
var _bos_t := 1.0
var _bos_i := 0
var _bos_sira: Array[Mesh] = []

func _bosta(delta: float) -> void:
	var ana := get_parent().get_viewport() if get_parent() else null
	if ana == null or ana.world_3d == null or DisplayServer.get_name() == "headless":
		return
	if not _bos_sira.is_empty():
		_uc_iste(_bos_sira.pop_back(), ana.world_3d)
		return
	_bos_t -= delta
	if _bos_t > 0.0:
		return
	_bos_t = BOSTA_ARA
	var kam := ana.get_camera_3d()
	if kam == null:
		return
	var l: Array[Node3D] = []
	for n in _konusanlar(get_tree()):
		if n.global_position.distance_to(kam.global_position) < BOSTA_UZAK:
			l.append(n)
	if not l.is_empty():
		_bos_i = (_bos_i + 1) % l.size()
		_bos_sira = _cevre_ag(l[_bos_i])


static func _occludes(c: Node) -> bool:
	if c is Player or c is Area3D or String(c.name).begins_with("Interact_"):
		return false
	var q: Node = c
	while q != null:
		if q is Person or q is Hikmet or q is Soldier or q.is_queued_for_deletion():
			return false
		q = q.get_parent()
	if c.has_meta("facade") or c.has_meta("wall") or c is GeometryInstance3D:
		return true
	for k in c.get_children():
		if k is GeometryInstance3D and (k as GeometryInstance3D).is_visible_in_tree():
			return true
	return false

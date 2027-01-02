extends RefCounted
## DÖNÜŞ: duran kişi bir yere dönerken önce başını çevirir, 0,15–0,25 sn sonra gövdesi başlar; 35°'den az farkta gövde hiç dönmez, baş
## yeter. Kök hızlı döner, GÖRÜNEN dönüşü model yapar (GDeri._don_ilerle: yumuşak kalkış, omuz ve ayak öncülüğü yalnız kök DON_GIR'den
## hızlı dönünce çalışır; kökü burada ağırlaştırmak onları söndürür). Kendi başına çalışır, kurulmaz:
##   Donus.adim(kisi, hedef_aci, delta)          # her karede, kişinin kendi dönüşünün yerine (açı ebeveyn çerçevesinde)
##   Donus.bakisla(kisi, hedef, yon, gercek, delta)   # look_target'lı kişi: baş, bekleme, ölü bölge kuralı burada
##   Donus.cevir(kisi, hedef_aci)                # bir kez: kişi kendi başına oraya kadar döner. DONUS0=1: eskisi (lerp)
## KAPTAKİ (küp, kayık, sepet, sandık, dar yer) gövdesini hiç çevirmez, yalnız başı döner: kisi.set_meta("kapta", true). KapIci ya da
## SeatTwist takılı kişi kendiliğinden kaptadır. OTURAN da oturağında dönmez; hedef iyice yandaysa (80° üstü) döner.

const KOK_HIZ := 6.0                 # rad/sn, kökün dönüşü (GDeri.DON_GIR 2,5'ten hızlı olmalı)
const ESIK := 0.61                   # rad (35°): bundan az farkta yalnız baş döner
const BEKLE := Vector2(0.15, 0.25)   # baştan sonra gövdenin başlaması (sn, kişiye göre)
const UZAK := 25.0                   # m: ötesinde eski ucuz dönüş
const DURDU := 0.015                 # rad
const BAK_TAZE := 0.3                # rig.stare_t'ye yazılan süre
const BAK_ARA := Vector2(5.0, 8.5)   # konuşma yokken bakış bu kadar sürer, sonra BAK_BOS kadar bırakılır (dik dik bakmasın)
const BAK_BOS := 1.2
const BAK_HIZA := 0.2                # rad: gövdesi hedefe bundan yan duran bakışını bırakmaz (ölü bölgede baş gövdenin yerine döner)
const GOZ_ONCE := 0.1                # sn: göz yeni yere sıçrar, baş bu kadar sonra kalkar (gövde BEKLE, ayak gövdeden sonra)
const GOZ_ESIK := 0.14               # rad: bundan yakın yeni yere baş beklemeden döner
const Sira := preload("res://scripts/npc/kisi_sirasi.gd")
const GozBak := preload("res://scripts/npc/goz_bak.gd")
const BAK_IS := ["", "sit", "sit_ground", "bagdas", "sirt_dayali", "otur_kutuk", "otur_sandik", "otur_eyer", "otur_tabure", "arms_folded", "hands_behind"]

const OTURAN := ["sit", "sit_ground", "sit_astride", "bagdas", "sirt_dayali", "otur_kutuk", "otur_sandik", "otur_eyer", "otur_tabure", "write_desk"]
const OTUR_ESIK := 1.4               # rad (80°): baş (60°) ve gözler buraya kadar yeter

static var ACIK := not OS.has_environment("DONUS0")

class Durum:
	var bekle := 0.0
	var donuyor := false
	var kare := -99
	var t := -99.0                   # son istenen adımın oyun saati
	var no := 0                      # Donus.cevir: araya başka dönüş girerse eskisi bırakır
	var goz_t := -1.0                # göz bu saatte yeni yere sıçradı, baş bekliyor
	var bak := Vector3.INF           # bak_yaz'ın son yazdığı nokta: başka biri yazdıysa ona dokunulmaz

static var _d := {}                  # kişi kimliği → Durum
static var _kam_kare := -1
static var _kam_vp := 0
static var _kam := Vector3.INF
static var _saat_kare := -1
static var _saat := 0.0              # oyun saati (sn): duvar saatiyle film çekiminde ve takılmada bakış aralığı bozulur


static func _al(kisi: Node3D) -> Durum:
	var id := kisi.get_instance_id()
	var s: Durum = _d.get(id)
	if s == null:
		if _d.size() > 300:      # sahneyle gidenler
			for k: int in _d.keys():
				if not is_instance_id_valid(k):
					_d.erase(k)
		s = Durum.new()
		_d[id] = s
	return s


static func saat(kisi: Node) -> float:
	var f := Engine.get_process_frames()
	if f != _saat_kare:
		_saat_kare = f
		_saat += kisi.get_process_delta_time()
	return _saat


## Bir şeyin içinde duran ya da oturan: gövdesi dönerse bacağı, eteği kabın dışına çıkar
static func kapta(kisi: Node) -> bool:
	return ACIK and (kisi.get_meta(&"kapta", false) == true or kisi.has_node(^"KapIci") or kisi.has_node(^"SeatTwist"))


## Eski dönüş: kapalı, hızlı bot (ışınlanma anları kısa), modeli yok ya da kamera uzak
static func eski_mi(kisi: Node3D) -> bool:
	if not ACIK or (GameState.autotest and not GameState.pace):
		return true
	var r = kisi.get("rig")
	if not (r is Rig) or not (r as Rig).model_kol:
		return true
	var f := Engine.get_process_frames()
	var vp := kisi.get_viewport() if kisi.is_inside_tree() else null
	saat(kisi)
	var vid := vp.get_instance_id() if vp else 0
	if f != _kam_kare or vid != _kam_vp:      # portre odasındaki kişi önce sorarsa onun kamerası sahnedekilere ölçü olmasın
		_kam_kare = f
		_kam_vp = vid
		var c := vp.get_camera_3d() if vp else null
		_kam = c.global_position if c else Vector3.INF
	return _kam == Vector3.INF or _kam.distance_squared_to(kisi.global_position) > UZAK * UZAK


## esik 0: tam o yöne (iş noktası, işe dönüş); eski: uzakta ve kapalıyken lerp hızı
static func adim(kisi: Node3D, hedef_aci: float, delta: float, esik := 0.0, eski := 4.0) -> void:
	if kapta(kisi):
		return
	if eski_mi(kisi) or kisi.has_meta("geri_yuru"):      # geri_yuru: GDeri bu kişinin dönüşünü yumuşatmaz
		kisi.rotation.y = lerp_angle(kisi.rotation.y, hedef_aci, clampf(delta * eski, 0.0, 1.0))
		return
	var s := _al(kisi)
	s.no += 1
	_don(kisi, s, hedef_aci, delta, esik)


## look_target'lı kişinin bir karesi. yon: gövdenin döneceği yön (Stage.gaze_dir'den, ebeveyn çerçevesinde); gercek: yon hedefin kendisi
## (iş noktası, işe dönüş ya da yürüyüş değil). Ölü bölge yalnız işsiz, duran ve gerçekten hedefe dönen kişide geçerlidir
static func bakisla(kisi: Node3D, hedef: Node3D, yon: Vector3, gercek: bool, delta: float) -> void:
	var a := atan2(yon.x, yon.z)
	var r = kisi.get("rig")
	var bos: bool = gercek and r is Rig and (r as Rig).activity == "" and (r as Rig).speed < 0.35 \
			and kisi.get("work_focus") in [null, 0] and not kisi.has_meta("gaze_home")
	var fark := absf(wrapf(kisi.rotation.y - a, -PI, PI))
	if gercek:
		bak(kisi, hedef, fark > BAK_HIZA)
		if ACIK and r is Rig and (r as Rig).activity in OTURAN and fark < OTUR_ESIK and not donuyor(kisi):
			return
	adim(kisi, a, delta, ESIK if bos else 0.0)


static func donuyor(kisi: Node3D) -> bool:
	var s: Durum = _d.get(kisi.get_instance_id())
	return s != null and s.donuyor and saat(kisi) - s.t < 0.7


static func _don(kisi: Node3D, s: Durum, hedef_aci: float, delta: float, esik: float) -> void:
	var f := Engine.get_process_frames()
	# Ara verilmiş mi: saatle ölçülür. Kalabalıkta kişiye 16-20 karede bir sıra gelince kare sayısı her seferinde "yeni dönüş" diyor,
	# bekleme baştan kuruluyor ve gövde hiç dönmüyordu (0: demeti bekleyen okçular, Giustiniani). delta: son adımından beri geçen süre
	var simdi := saat(kisi)
	if simdi - s.t > delta + 0.25:
		s.donuyor = false
	s.kare = f
	s.t = simdi
	var kalan := wrapf(hedef_aci - kisi.rotation.y, -PI, PI)
	if not s.donuyor:
		if absf(kalan) < maxf(esik, DURDU):
			return
		s.donuyor = true
		s.bekle = lerpf(BEKLE.x, BEKLE.y, float(kisi.get_instance_id() % 97) / 97.0) if absf(kalan) > 0.2 else 0.0
	if s.bekle > 0.0:
		s.bekle -= delta
		if s.bekle > 0.0:
			return
	var ad := move_toward(0.0, kalan, KOK_HIZ * delta)
	kisi.rotation.y += ad
	if absf(kalan - ad) < DURDU:
		s.donuyor = false


## Kendi dönüşü olmayan kişi bir kez döner. Kişiye bu sırada bakış verilir, başka dönüş başlar ya da yürürse bırakır
static func cevir(kisi: Node3D, hedef_aci: float) -> void:
	if kapta(kisi):
		return
	var tw := kisi.create_tween()
	if eski_mi(kisi):
		tw.tween_property(kisi, "rotation:y", kisi.rotation.y + wrapf(hedef_aci - kisi.rotation.y, -PI, PI), 0.45).set_trans(Tween.TRANS_SINE)
		return
	var s := _al(kisi)
	s.no += 1
	var no := s.no
	tw.tween_method(func(_x: float) -> void:
		if s.no == no and kisi.get("look_target") == null and (kisi.get("rig") as Rig).speed < 0.35:
			_don(kisi, s, hedef_aci, kisi.get_process_delta_time(), 0.0), 0.0, 1.0, 1.2)


## Bakılacak nokta: kişinin başı, oyuncunun gözü; kişi olmayan işarette onun yeri (dimdik aşağı bakılmaz)
static func bas_yeri(hedef: Node3D, bakan_y := INF) -> Vector3:
	if hedef is Camera3D:
		return hedef.global_position
	var c = hedef.get("camera")
	if c is Camera3D and (c as Camera3D).is_inside_tree():
		return (c as Camera3D).global_position
	var r = hedef.get("rig")
	if r is Rig and (r as Rig).head != null:
		return (r as Rig).head.global_position + Vector3(0, 0.1, 0)
	var p := hedef.global_position
	if bakan_y != INF:
		p.y = maxf(p.y, bakan_y - 0.5)
	return p


## Başın bakacağı noktayı yazan ortak kapı. Sokak gözü (stare_t > 0,6) ya da az önce başka bir parça (sohbet halkası, bölüm) yazdıysa
## dokunmaz, false döner: iki yazan başı iki hedef arasında gidip getirirdi. Göz hemen, baş GOZ_ONCE sonra döner; goz: göz başka yerdeyse
static func bak_yaz(kisi: Node3D, yer: Vector3, sure: float, goz := Vector3.INF) -> bool:
	var g := kisi.get("rig") as Rig
	var s := _al(kisi)
	if g == null or g.stare_t > 0.6 or (g.stare_t > 0.05 and g.bak_yer != s.bak):
		return false
	GozBak.bak(kisi, yer if goz == Vector3.INF else goz, sure)
	var sa := saat(kisi)
	var bas := g.head.global_position
	var suren: bool = g.stare_t > 0.0 and g.bak_yer == s.bak and s.bak != Vector3.INF
	var simdi: Vector3 = s.bak - bas if suren else kisi.global_transform.basis.z
	if simdi.length_squared() > 0.01 and (yer - bas).length_squared() > 0.01 and simdi.angle_to(yer - bas) > GOZ_ESIK:
		if s.goz_t < 0.0 or sa - s.goz_t > GOZ_ONCE * 6.0:
			s.goz_t = sa
		if sa - s.goz_t < GOZ_ONCE:
			if suren:
				g.stare_t = sure
			return true
	s.goz_t = -1.0
	g.bak_yer = yer
	g.stare_t = sure
	s.bak = yer
	return true


## Boşta duran (ya da oturan) kişinin başı hedefe döner; gövdeden önce başlar. surekli: arada bırakmaz
static func bak(kisi: Node3D, hedef: Node3D, surekli := false) -> void:
	var g := kisi.get("rig") as Rig
	if g == null or not is_instance_valid(hedef) or g.head == null or g.stare_t > BAK_TAZE * 0.5 or g.lock > 0 or g.speed > 0.35 \
			or not g.activity in BAK_IS or eski_mi(kisi):
		return
	# Karşılıklı konuşurken bakış bırakılmaz: bırakınca baş yandaki oyuncuya kayıyor, söz dinlenmiyormuş gibi duruyordu
	var sozde: bool = hedef.get("talking") == true or (kisi.get("talking") == true and "talking" in hedef)
	if not surekli and not sozde and not donuyor(kisi):
		var h := float(kisi.get_instance_id() % 89) / 89.0
		if fposmod(_saat + h * 31.0, lerpf(BAK_ARA.x, BAK_ARA.y, h) + BAK_BOS) < BAK_BOS:
			return
	bak_yaz(kisi, bas_yeri(hedef, g.head.global_position.y), BAK_TAZE)

extends RefCounted
## Orta karar oyuncunun elleri (kurcala.gd --uslu): yalnız ekranda ve dünyada görüneni kullanır, gerçek tuşla oynar, kusursuz değildir.
##   · her yeni şeye 0,35-0,5 sn sonra tepki verir, sekizde birinde geç kalır (0,9-1,3 sn)
##   · düelloda gelen vuruşların beşte birini kaçırır; vuruş yönünü çoğu kez açıktan seçer; bitiriciye istemi görünce basar
##   · tüfekte 0,9-1,7 sn nişan alır, 1 derece dolayında sapar; topta ilk atışı kaçırabilir, sonra düzeltir
## İlerleme yoksa (hedef, istem, uyarı, evre, uzaklık 40 sn aynı) NE_YAPACAGINI_ANLAMADI yazar, sonra çevreyi kurcalar.

const ANLAMADI_SN := 40.0

var b                             # kurcala botu
var _gor := {}                    # görülen şey -> tepki anı
var _top: Array = []              # CannonCrew'lar
var _tuf: Array = []              # Handgun'lar
var _vur_t := 0.0
var _gelen := 0                   # karşılanan vuruşun sahibi
var _kac := false
var _yon := KEY_A
var _at_t := -1.0
var _sapma := Vector2.ZERO
var _nis: Node3D
var _nis_yer := Vector3.INF
var _nis_hiz := Vector3.ZERO
var _coz := Vector2.INF           # topta seçtiği (yön, yükseklik)
var _top_atis := 0
var _dalis := 0                   # 0 yok, 1 karar verildi (atıldı ya da kaçırdı)
var _yan := {}                    # uyarı -> seçilen yan
var _ib_v := 0.0
var _ib_hedef := 0.8
var _ritim_son := 9.0
var _ritim_hedef := 0.5
var _ritim_bas := false
var ritim_var := false
var gosterge_t := -9.0
var _gerili := true
var _npc := {}
# ilerleme
var _iz := ""
var _iz_t := 0.0
var _iz_u := INF
var saskin_t := -1.0
var anlamadi := 0


func _init(bot) -> void:
	b = bot
	b.get_tree().node_added.connect(func(n: Node) -> void:
		if n is CannonCrew:
			_top.append(n)
		elif n is Handgun:
			_tuf.append(n))


## Görülen şeye tepki süresi doldu mu
func tepki(ad: String) -> bool:
	if not _gor.has(ad):
		_gor[ad] = b.t + (b.rng.randf_range(0.9, 1.3) if b.rng.randf() < 0.12 else b.rng.randf_range(0.35, 0.5))
	return b.t >= _gor[ad]


func unut(ad: String) -> void:
	_gor.erase(ad)


static func sade(s: String) -> String:
	var r := ""
	for c in s:
		if not c in "0123456789●▮·%[]":
			r += c
	return r.strip_edges()


## Her kare; doğru dönerse yürümeyi ve elleri bu kare o yönetti
func adim(istem: String, qte: String, dt: float) -> bool:
	if b.pl.is_down:
		b._yurume_birak()
		return true
	if not b.pl.frozen:
		_korun()
	if _duello():
		return true
	if _tufek(dt):
		return true
	if _nisan_top():
		return true
	if _uyari(qte):
		return true
	if _gulle_sec(istem):
		return true
	if _foto_yeri(istem, dt):
		return true
	if _arkana_bak(istem, dt):
		return true
	if _merdiven_bak(dt):
		return true
	if _merdivene_bin(dt):
		return true
	if _tirman(dt):
		return true
	return _olcer()


## Hedef "tırman" ya da "merdiven" diyor ve işaretin dibinde bir merdiven duruyorsa önüne geçer, yüzünü döner, üstüne yürür
## (oyun ancak dönük yürüyeni bindirir). İşaret merdivenin ayağındayken yanında durup beklerdi (39o: 90 sn kiremit yedi)
const BIN_HEDEF := 2.2            # işaret merdivenin ayağına bu kadar yakınsa o merdivendir (m, yatay)
const BIN_UZAK := 5.0
const BIN_ON := 0.7               # merdivenin önünde durulan yer (m)
const BIN_SN := 6.0               # binemezse bırakır, BIN_ARA sn sonra yeniden dener
const BIN_ARA := 5.0
var _bin_t := -1.0
var _bin_son := -99.0
var _bin_onde := false
func _merdivene_bin(dt: float) -> bool:
	var h: Variant = b._hedef()
	var y: String = b.hud._objective.text.to_lower()
	var l: Ladder = null
	if h is Vector3 and b.pl.ladder == null and not b.pl.frozen and b.pl.is_on_floor() and ("tırman" in y or "merdiven" in y) \
			and h.y > b.pl.global_position.y + 1.2 and b.t - _bin_son > BIN_ARA:
		var en := BIN_UZAK
		for n in b.get_tree().get_nodes_in_group("ladder"):
			var m := n as Ladder
			if m == null or not m.is_visible_in_tree():
				continue
			var ayak: Vector3 = m.point_at(0.0)
			var u := Vector2(ayak.x - b.pl.global_position.x, ayak.z - b.pl.global_position.z).length()
			if u < en and absf(ayak.y - b.pl.global_position.y) < 1.0 and Vector2(ayak.x - h.x, ayak.z - h.z).length() < BIN_HEDEF:
				en = u
				l = m
	if l == null:
		_bin_t = -1.0
		return false
	if _bin_t < 0.0:
		_bin_t = b.t
		_bin_onde = false
	if b.t - _bin_t > BIN_SN:
		_bin_t = -1.0
		_bin_son = b.t
		return false
	var git: Vector3 = l.point_at(0.0) + l.front_dir() * BIN_ON - b.pl.global_position
	git.y = 0.0
	_bin_onde = _bin_onde or git.length() < 0.4
	var yon: Vector3 = -l.front_dir() if _bin_onde else git
	b.pl.rotation.y = lerp_angle(b.pl.rotation.y, atan2(-yon.x, -yon.z), clampf(dt * 7.0, 0.03, 0.5))
	b._tut(KEY_SHIFT, false)
	b._tut(KEY_W, absf(angle_difference(b.pl.rotation.y, atan2(-yon.x, -yon.z))) < 0.5)
	return true


## Merdivenin tepesine yaklaşırken bir kez karşıya, bir kez kendi ellerine bakar; çıkmayı bırakmaz. Film iki anı da kaydeder
const MER_TEPE := 2.4             # tepeye bu kadar kala başlar (m)
const MER_BAKIS := [["karşıya", 0.0], ["ellerine", -0.75]]      # ne, kamera eğimi
const MER_SURE := 0.9
var _mer_l: Node3D
var _mer_i := 9
var _mer_t := 0.0
var _mer_kare := false
func _merdiven_bak(dt: float) -> bool:
	var l: Ladder = b.pl.ladder
	if l == null or b.pl.frozen or b.mer_yon <= 0:
		if l == null:
			_mer_l = null
			b.mer_yon = 0      # tepede hemen inişe geçerse yönü yeniden seçsin
		return false
	if l != _mer_l:
		if b.pl._ladder_t < l.height - MER_TEPE:
			return false
		_mer_l = l
		_mer_i = 0
		_mer_t = b.t
		_mer_kare = false
	if _mer_i >= MER_BAKIS.size():
		return false
	b._tut(KEY_W, true)
	var on: Vector3 = l.point_at(l.height) - b.pl.camera.global_position
	var k := clampf(dt * 6.0, 0.02, 0.4)
	b.pl.rotation.y = lerp_angle(b.pl.rotation.y, atan2(l.global_basis.z.x, l.global_basis.z.z) if Vector2(on.x, on.z).length() < 0.6 else atan2(-on.x, -on.z), k)
	b.pl.camera.rotation.x = lerpf(b.pl.camera.rotation.x, MER_BAKIS[_mer_i][1], k)
	if not _mer_kare and b.t - _mer_t > MER_SURE * 0.7:
		_mer_kare = true
		if b.film != null:
			b.film.yaz("BAKIS", "merdivenin tepesinde %s bakıyor" % MER_BAKIS[_mer_i][0])
			b.film._cek()
	if b.t - _mer_t > MER_SURE:
		_mer_i += 1
		_mer_t = b.t
		_mer_kare = false
	return true


## Bir yükü ardından çekerken (hedefte "ipinden çek" yazar) yedi saniye sonra bir kez durup yüke bakar; film o anı kaydeder
var _arka_evre := ""
var _arka_t := 0.0
var _arka_yon := 0.0
var _arka := 2                    # 0 bekliyor, 1 bakıyor, 2 bitti
var _arka_kare := false
func _arkana_bak(istem: String, dt: float) -> bool:
	var ceker: bool = b.hedef_ad.containsn("ipinden çek") and not b.pl.frozen
	var evre := str(b.ilk.get("phase"))
	if ceker and evre != _arka_evre:
		_arka_evre = evre
		_arka = 0
		_arka_t = b.t
	if not ceker or _arka == 2:
		return false
	if _arka == 0:
		if b.t - _arka_t < 7.0 or istem != "":
			return false
		_arka = 1
		_arka_t = b.t
		_arka_kare = false
		_arka_yon = b.pl.rotation.y + PI
	if istem != "" and not _arka_kare:      # ip kaydı: işine döner, üç saniye sonra yine bakar (37o'da kare alınamadan bakış bitiyordu)
		_arka = 0
		_arka_t = b.t - 4.0
		return false
	if istem != "" or b.t - _arka_t > 2.4:
		_arka = 2
		return false
	b._yurume_birak()
	var k := clampf(dt * 6.0, 0.02, 0.4)
	b.pl.rotation.y = lerp_angle(b.pl.rotation.y, _arka_yon, k)
	b.pl.camera.rotation.x = lerpf(b.pl.camera.rotation.x, -0.42, k)
	if not _arka_kare and b.t - _arka_t > 1.3 and b.film != null:
		_arka_kare = true
		b.film._cek()
	return true


## Fotoğraf: "Duman dağılsın" yazınca bekler, "Önün kapalı: yana çekil" yazınca hedefe bakarak yana, sonra ileri çekilir
const FOTO_ADIM := [KEY_D, KEY_D, KEY_A, KEY_A, KEY_A, KEY_W, KEY_W, KEY_D]
var _foto_n := 0
var _foto_t := -1.0
func _foto_yeri(istem: String, dt: float) -> bool:
	var h: Variant = b._hedef()
	if h is Vector3 and istem == b.tr("UI_PROMPT_TESPIT_DUMAN"):
		b._yurume_birak()
		b._bak(h, clampf(dt * 4.0, 0.02, 0.3))
		return true
	if not h is Vector3 or b.pl.frozen or istem != b.tr("UI_PROMPT_TESPIT_KAPALI"):
		if _foto_t >= 0.0:
			_foto_t = -1.0
			_foto_n = 0
			b._yurume_birak()
		return false
	if b.t > _foto_t:
		b._yurume_birak()
		_foto_t = b.t + (0.9 if _foto_t >= 0.0 else 0.5)
		b._tut(FOTO_ADIM[_foto_n % FOTO_ADIM.size()], true)
		_foto_n += 1
	b._bak(h, clampf(dt * 4.0, 0.02, 0.3))
	return true


## Kayık dümeni (A / D): gittiği yönle işaret arasındaki açıya göre kırar
var _dum_t := 0.0
var _dum_yer := Vector3.INF
var _dum_son := Vector3.INF
var _dum_sn := 0.0
var _dum_yan := 0
func _dumen() -> void:
	if b.t < _dum_t:
		return
	_dum_t = b.t + 0.6
	var p: Vector3 = b.pl.global_position
	# Sütuna dayandıysa (4 sn'de yarım metre) bir süre bir yana kırar, sonra yine işarete döner
	if _dum_son == Vector3.INF or p.distance_to(_dum_son) > 0.8:
		_dum_son = p
		_dum_sn = b.t
	elif b.t - _dum_sn > 4.0:
		if _dum_yan == 0:
			_dum_yan = KEY_A if b.rng.randf() < 0.5 else KEY_D
		if b.t - _dum_sn < 7.0:
			b.bas(_dum_yan, 0.55)
			return
		_dum_yan = 0
		_dum_son = Vector3.INF
	var h: Variant = b._hedef()
	if _dum_yer != Vector3.INF and h is Vector3:
		var v := Vector3(p.x - _dum_yer.x, 0, p.z - _dum_yer.z)
		var d := Vector3(h.x - p.x, 0, h.z - p.z)
		if v.length() > 0.1 and v.length() < 6.0:
			var a := v.signed_angle_to(d, Vector3.UP)
			if absf(a) > 0.2:
				b.bas(KEY_A if a > 0.0 else KEY_D, clampf(absf(a) * 0.5, 0.15, 0.5))
	_dum_yer = p


## 34o: gülleyi çembere bakıp ayırır (E kabul · F geri); on gülleden sekizini doğru görür
var _gul_t := -1.0
func _gulle_sec(istem: String) -> bool:
	if not (istem.containsn("kabul") and istem.contains("F:")) or not b.ilk.get("_sonraki") is Dictionary:
		_gul_t = -1.0
		return false
	b._yurume_birak()
	b.e_t = b.t + 1.0
	if _gul_t < 0.0:
		_gul_t = b.t + b.rng.randf_range(2.0, 3.5)
	elif b.t > _gul_t:
		_gul_t = b.t + 3.0
		var s: Dictionary = b.ilk.get("_sonraki")
		var iyi: bool = not (s.get("big", false) or s.get("crack", false))
		if b.rng.randf() < 0.2:
			iyi = not iyi
		b.bas(KEY_E if iyi else KEY_F)
	return true


## Tırmanış: işaret tepedeyse duvarın dibinde Space'e basar, sonra W ile çıkar; yorulmadan önce Space ile sıçrar.
## Oyun tuşu söylemezse (istem yok) geç anlar ve bulgu yazılır.
var _tir_t := -1.0
var _tir_dene := 0
var _tir_bas := -1.0
var _tir_son := -9.0
func _tirman(dt: float) -> bool:
	var tr: Traversal = b.pl.traversal
	if tr == null or b.pl.frozen:
		return false
	if tr.state != "":
		_tir_t = -1.0
		b._tut(KEY_W, true)
		return true
	var h: Variant = b._hedef()
	if not h is Vector3 or b.pl.ladder != null or not b.pl.is_on_floor():
		return false
	var d := Vector3(h.x - b.pl.global_position.x, 0, h.z - b.pl.global_position.z)
	if h.y - b.pl.global_position.y < 2.4 or d.length() > 2.6 or not "tırman" in b.hud._objective.text.to_lower():
		_tir_t = -1.0
		return false
	if _tir_t < 0.0:
		_tir_t = b.t + b.rng.randf_range(1.5, 3.0)
		_tir_dene = 0
	var yazili: bool = "Space" in b.hud._prompt.text or "Boşluk" in b.hud._prompt.text
	if b.t < _tir_t:      # önce duvara yürür (oyunun istemi böyle çıkar)
		return false
	if not yazili and _tir_dene == 0:
		_tir_dene = 1
		_tir_t = b.t + 5.0
		b.yaz("NE_YAPACAGINI_ANLAMADI", "hedef 'tırman' diyor, hangi tuş olduğu ekranda yazmıyor", "tirman")
		return false
	# en yakın tutunulacak duvara yürür, dibine gelince Space (işaret havada, duvar 1-2 m yanda olabilir)
	var en := Vector3.ZERO
	var en_u := 3.2
	var goz: Vector3 = b.pl.global_position + Vector3.UP * 1.1
	for i in 16:
		var y := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		var v: Dictionary = tr._ray(goz, goz + y * 3.2)
		if v.is_empty() or absf((v["normal"] as Vector3).y) > 0.4 or not tr.climbable(v["collider"]):
			continue
		var u: float = goz.distance_to(v["position"])
		if u < en_u:
			en_u = u
			en = y
	if en == Vector3.ZERO:
		return false
	# Bir yerden olmuyorsa insan gibi yer değiştirir: işaretin önünden, duvarın dibinden, biraz yandan (4'er sn)
	if _tir_bas < 0.0 or b.t - _tir_son > 3.0:
		_tir_bas = b.t
	_tir_son = b.t
	var yer := int((b.t - _tir_bas) / 4.0) % 3
	if yer != 1 and fmod(b.t - _tir_bas, 4.0) < 2.0:
		var n := Vector3(h.x, b.pl.global_position.y, h.z) - en * 0.55 + (en.cross(Vector3.UP) * 1.8 if yer == 2 else Vector3.ZERO)
		var g: Vector3 = n - b.pl.global_position
		g.y = 0.0
		if g.length() > 0.35:
			b._bak(b.pl.camera.global_position + g.normalized() * 2.0, clampf(dt * 8.0, 0.05, 0.5))
			b._tut(KEY_W, (-b.pl.global_transform.basis.z).angle_to(g.normalized()) < 0.5)
			return true
	b._bak(b.pl.camera.global_position + en * 2.0, clampf(dt * 8.0, 0.05, 0.5))
	if (-b.pl.global_transform.basis.z).angle_to(en) > 0.35:
		b._yurume_birak()
		return true
	b._tut(KEY_W, true)      # duvarı iter: oyunun tuş ipucu da böyle çıkar
	if (en_u < 0.85 or yer != 1) and b.t > _tir_t:
		_tir_t = b.t + 0.9
		b.bas(KEY_SPACE)
	return true


## Yüklü makinede Dummy ses sürücüsü 2,5-3 kat yavaş çalıyor, sözler olduğundan uzun duruyordu (5,9 sn'lik söz 16 sn).
## Kaydın gerçek uzunluğu oyun saatinde dolunca ses durdurulur: süreler oyuncununkiyle aynı olur.
var _ses_a: AudioStream
var _ses_k := ""
var _ses_t := 0.0
func ses_saati(dt: float) -> void:
	var v: AudioStreamPlayer = b.hud._voice
	if v == null or not v.playing or v.stream == null or v.stream_paused:
		_ses_a = null
		return
	var k: String = b.hud._sub_text.text
	if v.stream != _ses_a or (k != _ses_k and v.get_playback_position() < 0.3):
		_ses_a = v.stream
		_ses_t = 0.0
	_ses_k = k
	_ses_t += dt
	if _ses_t > v.stream.get_length() / maxf(v.pitch_scale, 0.1) + 0.05:
		v.stop()
		_ses_a = null


# ---------------------------------------------------------------- dövüş

func _korun() -> void:
	var k = b.pl.kalkan if "kalkan" in b.pl else null
	if k != null and k.tehdit and k.var_mi() and b.pl.dive_ready <= 0:
		if tepki("kalkan"):
			b.bas(KEY_C, 0.35)
	else:
		unut("kalkan")
	if b.pl.dive_ready > 0:
		if _dalis == 0 and tepki("atil"):
			_dalis = 1
			if b.rng.randf() < 0.75:
				b.birak(KEY_W)
				b.bas(KEY_A if b.rng.randf() < 0.5 else KEY_D, 0.35)
				b.bas(KEY_SPACE)
	else:
		_dalis = 0
		unut("atil")


func _duello() -> bool:
	var d: Duel = null
	for x in b.get_tree().get_nodes_in_group("active_duel"):
		if x is Duel and x.active:
			d = x
	if d == null:
		return false
	if d.killcam or b.pl.frozen:
		b._yurume_birak()
		return true
	var gelen: Duelist = null
	var yakin: Duelist = null
	var en := INF
	for x: Duelist in d.alive_enemies():
		var u: float = x.global_position.distance_to(b.pl.global_position)
		if u < en:
			en = u
			yakin = x
		if x.target == b.pl and x.state in [Duelist.St.WINDUP, Duelist.St.STRIKE] and u < 4.5 and (gelen == null or x == d.target):
			gelen = x
	if yakin == null:
		return false
	if en > 3.6 and gelen == null and b.hud._prompt.visible and b._e_var(b.hud._prompt.text):      # rakip gelmeden ekrandaki işi yapar (26: merdiveni it)
		b._yurume_birak()
		return false
	var kim: Duelist = d.target if d.target != null and is_instance_valid(d.target) and d.target.alive() else yakin
	b._bak(kim.global_position + Vector3(0, 1.4, 0), 0.25)
	if _ders(d, kim):
		return true
	if gelen != null:
		var ad := "vurus%d" % gelen.get_instance_id()
		if _gelen != gelen.get_instance_id():
			_gelen = gelen.get_instance_id()
			_kac = b.rng.randf() < 0.2      # beşte birini görmez
			unut(ad)
		if not _kac and tepki(ad):
			b.birak(-1)
			b.bas(-2, 0.2)
			_vur_t = maxf(_vur_t, b.t + 0.3)
			return true
	else:
		_gelen = 0
	var uz: float = kim.global_position.distance_to(b.pl.global_position)
	b._tut(KEY_W, uz > 2.3)
	b._tut(KEY_SHIFT, uz > 7.0)
	if d._finish_ready():
		if tepki("bitir"):
			b.bas(KEY_E)
			unut("bitir")
			_vur_t = b.t + 0.8
		return true
	unut("bitir")
	if b.t < _vur_t or uz > 3.0 or b.tuslar.has(-2):
		return true
	_vur_t = b.t + b.rng.randf_range(0.6, 1.15)
	if bool(kim.get_meta("with_shield", false)) and d._kick_cd <= 0.0 and b.rng.randf() < 0.4:
		b.bas(KEY_F)
		return true
	var yon: int = b.rng.randi() % 3
	if yon == kim.guard and b.rng.randf() < 0.6:
		yon = (yon + 1) % 3
	if yon == Duelist.DIR_LEFT:
		b.bas(KEY_A, 0.2)
	elif yon == Duelist.DIR_RIGHT:
		b.bas(KEY_D, 0.2)
	b.bas(-1)
	return true


## Talim dersi (drill.gd): hedef kutusunda ne yazıyorsa onu yapar; yazmayanı yapmaz
var _ders_bas := 0.2
func _ders(d: Duel, kim: Duelist) -> bool:
	var y: String = b.hud._objective.text if b.hud._objective_box.visible else ""
	var yon := y.contains("Sopa ")
	var tut := y.contains("Darbeyi tut")
	var karsila := y.contains("DOLDUĞU AN") or y.contains("KESİŞ")
	var ser := y.contains("Kolu kalk") or y.contains("kolu kalk")
	var tekme := y.contains("F ile tekmele") and not ser
	if not (yon or tut or karsila or ser or tekme):
		return false
	var uz: float = kim.global_position.distance_to(b.pl.global_position)
	b._tut(KEY_W, uz > 2.1)
	b._tut(KEY_SHIFT, false)
	if d._finish_ready() and y.contains("Bitirici"):
		if tepki("bitir"):
			if y.contains("KESİŞ"):
				b.bas(KEY_A if b.rng.randf() < 0.5 else KEY_D, 0.3)
			b.bas(KEY_E)
			unut("bitir")
		return true
	unut("bitir")
	var kalkiyor := kim.state == Duelist.St.WINDUP
	if not kalkiyor:
		unut("ders")
		_ders_bas = b.rng.randf_range(0.06, 0.34)      # karşılama anını her seferinde biraz erken ya da geç bulur
	if uz > 3.0:
		return true
	if tut:
		if kalkiyor and tepki("ders"):
			b.bas(-2, 0.9)
	elif karsila:
		if kalkiyor and kim.windup_time - kim._t < _ders_bas and tepki("ders2"):
			b.bas(-2, 0.15)
			_ders_bas = -1.0
	elif ser:
		if kalkiyor and tepki("ders") and b.t > _vur_t:
			b.bas(KEY_F)
			_vur_t = b.t + 1.2
	elif tekme:
		if b.t > _vur_t and d._kick_cd <= 0.0 and kim.state == Duelist.St.IDLE:
			b.bas(KEY_F)
			_vur_t = b.t + b.rng.randf_range(1.0, 1.6)
	elif b.t > _vur_t:
		_vur_t = b.t + b.rng.randf_range(0.8, 1.3)
		var tus := [KEY_A, KEY_D]      # yukarıda: iki yandan biri
		if y.contains("SOLUNDA"):
			tus = [KEY_D, 0]
		elif y.contains("SAĞINDA"):
			tus = [KEY_A, 0]
		var k: int = tus[b.rng.randi() % 2]
		if b.rng.randf() < 0.12:      # bazen yanılır
			k = 0
		if k != 0:
			b.bas(k, 0.25)
		b.bas(-1)
	return true


# ---------------------------------------------------------------- tüfek

func _tufek(dt: float) -> bool:
	var g: Handgun = null
	for x in _tuf:
		if is_instance_valid(x) and x.active:
			g = x
	if g == null or b.pl.frozen or g.player != b.pl:
		return false
	b.birak(KEY_W)
	b.birak(KEY_SHIFT)
	if g.state == "ram":
		if _vakti(g.ram_phase, 0.5, 0.07, 0.12):
			b.bas(KEY_R)
		return true
	if g.state != "idle":
		return true
	if not g.loaded:
		_at_t = -1.0
		if tepki("doldur"):
			b.bas(KEY_R)
			unut("doldur")
		return true
	var cam: Camera3D = b.pl.camera
	var iyi: Node3D = null
	var en := INF
	for n: Node3D in g.alive_targets():
		if not is_instance_valid(n) or not n.is_visible_in_tree() or n.has_meta("ducked"):
			continue
		var a: float = (-cam.global_basis.z).angle_to(n.global_position + Vector3(0, 1.2, 0) - cam.global_position)
		a += n.global_position.distance_to(cam.global_position) * 0.004 - (0.3 if n == _nis else 0.0)
		if a < en:
			en = a
			iyi = n
	if iyi == null:
		var h: Variant = b._hedef()
		if h is Vector3:
			b._bak(h, clampf(dt * 4.0, 0.02, 0.3))
		return true
	if iyi != _nis:
		_nis = iyi
		_nis_yer = Vector3.INF
		_nis_hiz = Vector3.ZERO
		_at_t = b.t + b.rng.randf_range(0.9, 1.7)
		_sapma = Vector2(b.rng.randfn(0.0, 0.9), b.rng.randfn(0.0, 0.7))
	b.bas(-2, 0.3)
	if _nis_yer != Vector3.INF and dt > 0.0:
		_nis_hiz = _nis_hiz.lerp((_nis.global_position - _nis_yer) / dt, 0.15)
	_nis_yer = _nis.global_position
	var c := _nis.global_position + Vector3(0, 1.15, 0) + _nis_hiz * 0.2
	var u := c.distance_to(cam.global_position)
	var sag := cam.global_basis.x
	b._bak(c + sag * u * tan(deg_to_rad(_sapma.x)) + Vector3(0, u * tan(deg_to_rad(_sapma.y)), 0), clampf(dt * 7.0, 0.03, 0.5))
	if _at_t < 0.0:
		_at_t = b.t + b.rng.randf_range(0.9, 1.7)
	elif b.t > _at_t and g._aim > 0.9:
		b.bas(-1)
		_at_t = -1.0
		_nis = null
	return true


# ---------------------------------------------------------------- top

func _nisan_top() -> bool:
	var c: CannonCrew = null
	for x in _top:
		if is_instance_valid(x) and x.is_inside_tree() and x.player == b.pl and not x.state in ["idle", "done"]:
			c = x
	if c == null or (b.pl.frozen and not c._aiming):      # nişan alırken oyuncu yerinde kilitlidir, tuşlar topundur
		return false
	if c.state == "ram" and c.carrying == "rammer" and c._near(c.muzzle.global_position, c.load_radius):
		b._yurume_birak()
		b._bak(c.muzzle.global_position, 0.2)
		if _vakti(c.ram_phase, 0.5, 0.07, 0.12):
			b.bas(KEY_E)
		return true
	if c.state != "aim" or not c._aiming:
		if c.state != "fly":
			_coz = Vector2.INF
		return false
	b._yurume_birak()
	if _coz == Vector2.INF:      # çizilen düşüş noktasına bakıp ayarlar: ilk atışta 1-2 derece, sonrakilerde daha az sapar
		var y0 := c.yaw
		var e0 := c.elev
		c._solve_aim()
		var pay := 1.2 / (1.0 + _top_atis)
		_coz = Vector2(c.yaw + b.rng.randfn(0.0, pay * 0.7), c.elev + b.rng.randfn(0.0, pay))
		c.yaw = y0
		c.elev = e0
		c._apply_aim()
		_at_t = b.t + 1.2
	var dy := _coz.x - c.yaw
	var de := _coz.y - c.elev
	b._tut2(KEY_A, dy > 0.35)
	b._tut2(KEY_D, dy < -0.35)
	b._tut2(KEY_W, de > 0.25)
	b._tut2(KEY_S, de < -0.25)
	if absf(dy) <= 0.35 and absf(de) <= 0.25 and b.t > _at_t:
		b.bas(KEY_E)
		_top_atis += 1
		_coz = Vector2.INF
		_at_t = b.t + 3.0
	return true


# ---------------------------------------------------------------- ekrandaki uyarı ve göstergeler

## Uyarı kutusundaki sözü izler; yürümeyi kestiyse doğru döner
func _uyari(qte: String) -> bool:
	var q := qte.to_lower().replace("i̇", "i")
	if b.hud._objective_box.visible and b._c_re.search(b.hud._objective.text) != null and tepki("hedef C"):      # "Dumanda eğil (C basılı)"
		b.bas(KEY_C, 0.35)
	if q == "":
		_yan.clear()
		for k in _gor.keys():
			if str(k).begins_with("u:"):
				_gor.erase(k)
		return false
	var ad := "u:" + sade(q)
	if not tepki(ad):
		return false
	if q.contains("w'yi bırak") or q.contains("release w") or q.contains("let go of w") or q.contains("dur!"):
		b._yurume_birak()
		return true
	if q.contains("sarkıl"):      # merdivende: tehlike geçene dek bir yana sarkar, çıkmaz
		for k: int in [KEY_W, KEY_S, KEY_D, KEY_SHIFT]:
			b.birak(k)
		b.bas(KEY_A, 0.4)
		return true
	if q.contains("bırak") and q.contains("e"):      # gerilim: E'yi bırak
		b.birak(KEY_E)
		b.e_t = b.t + 0.4
		return false
	if q.contains("(s)"):
		b.bas(KEY_S, 0.3)
		return true
	if q.contains("space") and not q.contains("yeşil"):      # "ÇATAL! Hemen SPACE": uyarı başına bir basış
		if not _yan.has(ad):
			_yan[ad] = [0, b.t]
			b.bas(KEY_SPACE)
		return false
	if q.contains("sola kır"):
		b.bas(KEY_A, 0.3)
	elif q.contains("sağa kır"):
		b.bas(KEY_D, 0.3)
	elif q.contains("a / d") or q.contains("a/d") or q.contains("a ya da d") or q.contains("yana kay"):
		if not _yan.has(ad) or b.t - float(_yan[ad][1]) > 0.7:      # bir yana kaçar; olmadıysa öbür yana
			var y: int = (KEY_D if _yan[ad][0] == KEY_A else KEY_A) if _yan.has(ad) else (KEY_A if b.rng.randf() < 0.5 else KEY_D)
			_yan[ad] = [y, b.t]
			b.bas(y, 0.35)
	elif q.contains("ctrl") or q.contains("çömel") or b._c_re.search(qte) != null:
		b.bas(KEY_C, 0.35)
	return false


## Kürek ritmi, güç çubuğu, denge ibresi: doğru dönerse öbür tuşlara basmaz
func _olcer() -> bool:
	var ham: String = b.hud._objective.text if b.hud._objective_box.visible else ""
	var baska := ham.contains("(E)") and not ham.containsn("space")      # hedef başka iş istiyor (28o: önce kütük): ritme basmaz
	var e_ile := ham.containsn("yeşildeyken E")      # 34o: tokmak ritmi E ile; istem ekrandayken, yeşilde
	ritim_var = false
	for m in b.get_tree().get_nodes_in_group("ritim_olcer"):
		if e_ile:
			if m.enabled and b.hud._prompt.visible and b.hud._prompt.text.containsn("yeşil"):
				ritim_var = true
				if _vakti(m.phase, 0.81, 0.05, 0.09):
					b.bas(KEY_E)
				return true
			continue
		if m.enabled and not m.bekle and not baska:
			ritim_var = true
			if ham.containsn("dümen"):
				_dumen()
			if _vakti(m.phase, 0.81, 0.05, 0.09):
				b.bas(KEY_SPACE)
				b.zipla_t = b.t
			return false
	for m in b.hud.get_children():
		if m is KickMeter and m.is_visible_in_tree():
			if absf(m.value - _ib_v) > 0.3 or not _gor.has("ibre"):
				_ib_hedef = 0.7 + b.rng.randfn(0.0, 0.07)
			if tepki("ibre") and absf(m.value - _ib_hedef) < 0.06 and b.t > b.e_t:
				b.bas(KEY_E)
				b.e_t = b.t + 0.8
			_ib_v = m.value
			return true
		if m is BalanceMeter and m.is_visible_in_tree():
			gosterge_t = b.t
			if m.show_keys:      # iki ucunda A ve D yazan ibre
				if absf(m.value) > 0.22:
					b.bas(KEY_A if m.value > 0.0 else KEY_D, 0.14)
			elif ham.containsn("bırak"):      # fren ipi (35o): E sıkınca ibre sola, bırakınca sağa gider; ortada tutar
				if m.value < -0.12:
					_gerili = false
				elif m.value > 0.12:
					_gerili = true
				if _gerili:
					b.bas(KEY_E, 0.3)
				else:
					b.birak(KEY_E)
				b.e_t = b.t + 0.3
	unut("ibre")
	return false


## Dönüp duran ibre (evre 0..1): her turda bir kez, `orta` dolayında basar. Tuş bir kare sonra işlendiği için o kadar önden
## genis: yeşilin yarısı. Kare hızı düşükken ibre bir karede yeşilin üstünden atlar (26_sv: 2-3 kare/sn'de R'ye 116 kez bastı,
## hiçbiri tutmadı): tuşun işleneceği karede ibre yeşilde olmayacaksa o turda basmaz, sonrakini bekler
var _ritim_adim := 0.0
func _vakti(evre: float, orta: float, pay: float, genis := 0.06) -> bool:
	if evre < _ritim_son - 0.02:
		_ritim_hedef = orta + b.rng.randfn(0.0, pay)
		_ritim_bas = false
	elif evre > _ritim_son:
		_ritim_adim = minf(evre - _ritim_son, 0.6)
	_ritim_son = evre
	var inis := evre + _ritim_adim      # tuş bir kare sonra işlenir
	var kaba := _ritim_adim > genis
	if _ritim_bas:
		return false
	if kaba:
		if absf(inis - orta) > genis * 0.9:
			return false
	elif inis < _ritim_hedef:
		return false
	_ritim_bas = true
	return true


## Yoldan geçenle bir kez konuşur, sonra yanından geçer
func konusur_mu() -> bool:
	var id: String = b.pl.focus_id
	if not id.begins_with("npc:"):
		return true
	if _npc.has(id) and b.t - float(_npc[id]) > 6.0:
		return false
	if not _npc.has(id):
		_npc[id] = b.t if b.rng.randf() < 0.35 else -99.0
	return b.t - float(_npc[id]) < 6.0


# ---------------------------------------------------------------- bakış ve duruş

var geri := false
var _dip_t := -1.0
var _dip_h := Vector3.INF
var _bekle_ad := ""
var _bekle_t := 0.0

## Yanındaki biri konuşuyorsa durup yüzüne bakar (işi beklemiyorsa: hedefe 3 m'den yakınken ya da işaret yokken)
func soze_bak(dt: float) -> bool:
	if not b.hud.line_open or b.hud.prompt_text() != "":
		return false
	var k = b.hud.simdiki.get("kisi")
	if not is_instance_valid(k) or not k is Node3D or not k.is_visible_in_tree():
		return false
	var u: float = k.global_position.distance_to(b.pl.global_position)
	var h: Variant = b._hedef()
	if u > 5.0 or (h is Vector3 and b.pl.global_position.distance_to(h) > 3.5):
		return false
	b._yurume_birak()
	ara_ac()
	b._bak(LivePortrait.head_of(k), clampf(dt * 5.0, 0.02, 0.4))      # oturanın da yüzüne (32o Hasan: başının 60 cm üstüne, göğe bakıyordu)
	return true


## Ritim işi sürüyor (Space): işaret 9 m'den yakınsa yerinden kıpırdamaz, oraya bakar
func ritimde(dt: float) -> bool:
	if not ritim_var:
		return false
	var h: Variant = b._hedef()
	if h is Vector3 and b.pl.global_position.distance_to(h) > 9.0:
		return false
	b._yurume_birak()
	if h is Vector3 and b.pl.global_position.distance_to(h) > 1.5:
		b._bak(h, clampf(dt * 3.0, 0.02, 0.3))
	return true


## Yeni istem görününce en çok 1,2 sn durur (tepki süresi ve basış)
func istem_bekle(istem: String) -> bool:
	if istem != _bekle_ad:
		_bekle_ad = istem
		_bekle_t = b.t
	return b.t - _bekle_t < 1.2 and (not b.pl.focus_id.begins_with("npc:") or konusur_mu())


## Hedefin dibinde: 5 sn istem çıkmazsa bulgu yazar ve geriler. Doğru dönerse gerileme başlar
var _dip_son := -9.0      # en son ne zaman dibindeydi
func dibinde(h: Vector3) -> bool:
	geri = false
	if b.t - _dip_son > 0.6:      # ayrılıp döndü: süre baştan (34o'da istem yeni kapanmışken boş yere bulgu yazdı)
		_dip_t = -1.0
	_dip_son = b.t
	if b.hud.prompt_text() != "" or b.tuslar.has(KEY_E):
		_dip_t = -1.0
		return false
	if _dip_t < 0.0 or _dip_h.distance_to(h) > 1.5:
		_dip_t = b.t
		_dip_h = h
	var d: Vector3 = b._odak(h) - b.pl.global_position
	if Vector2(d.x, d.z).length() < 0.75 and b.t - _dip_t > 1.0:      # tam üstünde duruyor: bir adım geriler (bulgu değil)
		_dip_t = -1.0
		geri = true
		return true
	if b.t - _dip_t < 5.0 or b.hud.line_open:
		return false
	_dip_t = -1.0
	b.yaz("DIBINDE_ISTEM_YOK", "hedefin dibinde 5 sn duruldu, istem çıkmadı, ne yapılacağı yazmıyor", b.hedef_ad)
	geri = true
	return true


# ---------------------------------------------------------------- ne yapacağını anlıyor mu

## Her kare: ekranda ve yerde bir şey değişiyor mu
func ilerleme(istem: String, qte: String) -> void:
	var h: Variant = b._hedef()
	var u: float = b.pl.global_position.distance_to(h) if h is Vector3 else -1.0
	var ham: String = b.hud._objective.text if b.hud._objective_box.visible else ""
	var iz := "%s|%s|%s|%s" % [ham, sade(istem), sade(qte), b.ilk.get("phase")]
	var mesgul: bool = b.pl.frozen or b.pl.is_down or b.hud.is_faded() or b.hud.line_open or b.hud.is_choosing() \
		or not b.get_tree().get_nodes_in_group("active_duel").is_empty() or _tuf.any(func(x): return is_instance_valid(x) and x.active)
	if iz != _iz or mesgul or (u >= 0.0 and u < _iz_u - 1.5):
		if iz != _iz:
			_iz_u = INF
			anlamadi = 0
		_iz = iz
		_iz_t = b.t
		_iz_u = minf(_iz_u, u) if u >= 0.0 else INF
		return
	if b.t - _iz_t > ANLAMADI_SN:
		_iz_t = b.t
		anlamadi += 1
		saskin_t = b.t + 12.0
		b.yaz("NE_YAPACAGINI_ANLAMADI", "%d sn hiçbir şey değişmedi: hedefe %s, istem \"%s\", uyarı \"%s\", bakılan \"%s\"" % [
			int(ANLAMADI_SN) * anlamadi, ("%.0f m" % u) if u >= 0.0 else "İŞARET YOK", istem.left(40), qte.left(40), b.pl.focus_id], ham + str(anlamadi))
		if b.film != null:
			b.film.yaz("ANLAMADI", "hedef \"%s\" · istem \"%s\" · uyarı \"%s\" · hedefe %s" % [ham.replace("\n", " / "), istem, qte, ("%.0f m" % u) if u >= 0.0 else "işaret yok"])


## Ne yapacağını bilmeyen oyuncu: çevrede dolaşır, tuşları dener. Doğru dönerse yürümeyi o yönetti
func saskin(dt: float) -> bool:
	if b.t > saskin_t:
		return false
	var il: Variant = ilginc()
	if il is Vector3:
		b._yuru(il, dt)
		return true
	if b.t > b.dav_son or b.dav_yer.distance_to(b.pl.global_position) < 1.5:
		b.dav_son = b.t + 4.0
		b.dav_yer = b.pl.global_position + Vector3(b.rng.randf_range(-6, 6), 0, b.rng.randf_range(-6, 6))
		b.bas([KEY_E, KEY_F, KEY_SPACE, KEY_G][b.rng.randi() % 4], 0.3)
	b._yuru(b.dav_yer, dt)
	return true


## İşaretsiz, tarifle aranan yer (39o: "kuyunun tam karşısı" …): oyuncu listeyi okur, gözüyle tanır, en yakınına gider
var _ara_no := -1
var _ara_t := 0.0
func aranan() -> Variant:
	var c: Node = b.ilk
	if str(c.get("phase")) != "flags" or not c.get("_flagged") is Dictionary:
		return ilginc() if b.hud._objective_box.visible and b.t - b.hedef_t > 5.0 and not b.hud.is_talking() else null
	var en := -1
	var uz := INF
	for i: int in Petrion.LISTED:
		var d: float = (c.city.door_pos(i) as Vector3).distance_to(b.pl.global_position)
		if not c._flagged.has(i) and d < uz:
			uz = d
			en = i
	if en != _ara_no:
		_ara_no = en
		_ara_t = b.t + b.rng.randf_range(2.5, 5.0)
	if en < 0 or b.t < _ara_t:
		return null
	var k: Vector3 = c.city.door_pos(en)
	return k + Vector3(-signf(k.x) * 0.9, 1.3, 0)


## İşaret yokken: yakındaki E'li kişi ve eşyaya sırayla gidip bakar (istem çıkarsa _isler basar)
var _bakilan := {}
var _bakis_t := 0.0
func ilginc() -> Variant:
	var en: Node3D = null
	var uz := 14.0
	for n: Node in b.get_tree().get_nodes_in_group("interact_govde"):
		var d := n as Node3D
		if d == null or not d.is_visible_in_tree() or b.t < float(_bakilan.get(d.get_instance_id(), -1.0)):
			continue
		var u := d.global_position.distance_to(b.pl.global_position)
		if u < uz:
			uz = u
			en = d
	if en == null:
		return null
	if uz < 2.4:
		_bakis_t += b.get_process_delta_time()
		if _bakis_t > 2.5:      # baktı, denedi: 45 sn sonra yeniden uğrar
			_bakis_t = 0.0
			_bakilan[en.get_instance_id()] = b.t + 45.0
	return en.global_position


## Konuşanı görmüyorsa (telsiz) başı ufka döner; göğe ya da yere bakıp dinlemez
func ufuk(dt: float) -> void:
	var c: Camera3D = b.pl.camera
	if absf(c.rotation.x) > 0.12:
		var y: Vector3 = -b.pl.global_transform.basis.z
		b._bak(c.global_position + y * 5.0 + Vector3(0, -0.2, 0), clampf(dt * 2.0, 0.01, 0.2))


## Söz dinlerken gözünü bir noktaya dikmez: konuşana, sonra çevredekilere birkaç saniyede bir bakar.
## Oyunun izin verdiği yerde (donukken yalnız _dialogue_look açıkken); sahne kamerayı kendi çeviriyorsa karışmaz
var _gz_t := 0.0
var _gz_yaw := 0.0
var _gz_pit := 0.0
var _gz_ana := 0.0
var _gz_hdf := Vector2.ZERO
var _gz_son := -9.0
func goz_gez(dt: float) -> bool:
	var pl = b.pl
	if not b.hud.line_open or b.hud.is_choosing() or b.hud.prompt_text() != "" or (pl.frozen and not pl._dialogue_look()):
		return false
	var y: float = pl.rotation.y
	var p: float = pl.camera.rotation.x
	if b.t - _gz_son > 1.0 or absf(angle_difference(y, _gz_yaw)) > 0.01 or absf(p - _gz_pit) > 0.01:
		_gz_ana = y      # yeni söz ya da sahne çevirdi: önce sahnenin gösterdiğine bakar
		_gz_hdf = Vector2(y, clampf(p, -0.25, 0.3))
		_gz_t = b.t + 3.5
	elif b.t > _gz_t:
		_gz_t = b.t + b.rng.randf_range(2.6, 4.6)
		_gz_hdf = _gz_sec(Vector2(_gz_ana, 0.0))
	_gz_son = b.t
	var k := clampf(dt * 2.6, 0.01, 0.3)
	pl.rotation.y = lerp_angle(y, _gz_hdf.x, k)
	pl.camera.rotation.x = lerpf(p, _gz_hdf.y, k)
	_gz_yaw = pl.rotation.y
	_gz_pit = pl.camera.rotation.x
	return true


func _gz_sec(ana: Vector2) -> Vector2:
	var goz: Vector3 = b.pl.camera.global_position
	var ad: Array[Vector2] = []
	var kon = b.hud.simdiki.get("kisi")
	for g: String in ["persons", "soldiers", "interact_govde"]:
		for n: Node in b.get_tree().get_nodes_in_group(g):
			var d := n as Node3D
			if d == null or not d.is_visible_in_tree():
				continue
			var f := d.global_position + Vector3(0, 0.0 if g == "interact_govde" else 1.5, 0) - goz
			var a := Vector2(atan2(-f.x, -f.z), clampf(atan2(f.y, Vector2(f.x, f.z).length()), -0.5, 0.4))
			if f.length() < 1.6 or f.length() > 22.0 or absf(angle_difference(a.x, ana.x)) > 1.2:
				continue
			if is_instance_valid(kon) and d == kon and b.rng.randf() < 0.6:
				return a
			ad.append(a)
	if ad.is_empty() or b.rng.randf() < 0.25:
		return Vector2(ana.x + b.rng.randf_range(-0.6, 0.6), b.rng.randf_range(-0.12, 0.1))
	return ad[b.rng.randi() % ad.size()]


## Burun buruna durmaz: önünde 1,2 m'den yakın biri varsa bir adım geri çekilir (kareler göğüs düğmeleriyle doluyordu)
var _ara_sn := 0.0
var _ara_var := false
func ara_ac() -> void:
	if b.pl.frozen:
		return
	if b.t > _ara_sn:
		_ara_sn = b.t + 0.2
		_ara_var = onde(1.25) != null
	if _ara_var:
		b._tut(KEY_S, true)


func onde(uzak: float) -> Node3D:
	var y: Vector3 = -b.pl.global_transform.basis.z
	for g: String in ["persons", "soldiers", "garrison"]:
		for n: Node in b.get_tree().get_nodes_in_group(g):
			var k := n as Node3D
			if k == null or not k.is_visible_in_tree():
				continue
			var d: Vector3 = k.global_position - b.pl.global_position
			if b.pl._both_target != null and b.pl._both_target.get_ref() == k:      # taşıdığı kişi
				continue
			if absf(d.y) < 1.5 and Vector2(d.x, d.z).length() < uzak and y.dot(Vector3(d.x, 0, d.z).normalized()) > 0.5:
				return k
	return null


## İşaret bir kişinin başının üstündeyse yüzüne bakar (26: "Padişahı izle"de hep tavana bakıyordu)
var _yuz_t := 0.0
var _yuz_k: Node3D = null
func yuzu(h: Vector3) -> Vector3:
	if b.t > _yuz_t:
		_yuz_t = b.t + 0.3
		_yuz_k = null
		for g: String in ["persons", "soldiers"]:
			for n: Node in b.get_tree().get_nodes_in_group(g):
				var k := n as Node3D
				if k != null and k.is_visible_in_tree() and Vector2(k.global_position.x - h.x, k.global_position.z - h.z).length() < 0.6 and absf(k.global_position.y - h.y) < 3.0:
					_yuz_k = k
	return h if not is_instance_valid(_yuz_k) else _yuz_k.global_position + Vector3(0, 1.5 * _yuz_k.global_transform.basis.y.length(), 0)


## Hedef bir kişiyse iki adım öteden durur; orada 2,5 sn'de iş değişmezse yaklaşır
var _kd_ad := ""
var _kd_t := -1.0
var _kd_ok := false
var _kd_sn := 0.0
var _kd_kisi := false
func dur_uzak(h: Vector3, d: float) -> float:
	if b.hedef_ad != _kd_ad:
		_kd_ad = b.hedef_ad
		_kd_t = -1.0
		_kd_ok = false
	if _kd_ok or d > 4.0:
		return 1.3
	if b.t > _kd_sn:
		_kd_sn = b.t + 0.3
		_kd_kisi = false
		for g: String in ["persons", "soldiers"]:
			for n: Node in b.get_tree().get_nodes_in_group(g):
				var k := n as Node3D
				if k != null and k.is_visible_in_tree() and Vector2(k.global_position.x - h.x, k.global_position.z - h.z).length() < 0.8:
					_kd_kisi = true
	if not _kd_kisi:
		return 1.3
	var izle: bool = b.hedef_ad.containsn("izle") or b.hedef_ad.containsn("peşinde") or b.hedef_ad.containsn("takip")      # ensesine girmez
	if d < 2.1:
		if _kd_t < 0.0:
			_kd_t = b.t
		elif not izle and b.t - _kd_t > 2.5 and b.hud._prompt.text == "" and not b.hud.is_talking():
			_kd_ok = true
	return 2.1

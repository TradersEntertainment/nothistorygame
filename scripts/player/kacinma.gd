extends RefCounted
## KAÇINMA (ortak parça): yana ve geri atılma. Boşluk + A / D / S (kolda A + çubuk); serbest yürüyüşte, nişan altında ve düelloda aynı kod.
##   kacinma = Kacinma.new(self)            (Player kurar; bölümlerde tek satır gerekmez) · kapatmak: player.kacinma.acik = false
## Ayarlar AYAR'da (yol m, süre sn, dikey hız m/sn, bekleme sn, yatış derece, uçarken baş ne kadar iner m, en kısa yol m). Çağ, bölüm, taraf bilmez.
## Dört an: itiş (ayak yeri iter) → uçuş (ayaklar yerden kesik, hız sabit) → iniş (ayak yere DEĞİNCE ses, toz, diz) → yürüyüşe bağlanma.
## Önü kapalıysa ya da yer bitiyorsa oraya kadar kısalır; en kısa yoldan az kalıyorsa atılınmaz (kenardan düşürmez, duvara gömmez).
## Derin kenarın (DERIN) dibinde yana ve geri basış hiçbir şey yapmaz: ayak kenarı yoklar, durur. Aşağı atlamak isteyen ileri (W) basıp zıplar; alçak yerden
## (sandık, basamak) her yöne inilir. Duvara tutunma, merdiven, at, uçuş başlayınca atılma biter (Player._fizik_adim).
## Işınlar yalnız tuşa basılan karede. Sınama: tests/_cevre/kacinma_dene.tscn

const YerSor := preload("res://scripts/level/yer_sor.gd")
const SagTut := preload("res://scripts/player/sag_tut.gd")

const AYAR := {
	"serbest": {"yol": 2.1, "sure": 0.42, "dikey": 1.9, "bekle": 0.55, "yatis": 5.0, "tuck": 0.0, "en_az": 0.6, "inis": 1.0},
	"tehdit": {"yol": 2.1, "sure": 0.42, "dikey": 1.9, "bekle": 0.0, "yatis": 8.0, "tuck": 0.13, "en_az": 0.6, "inis": 1.0},
	"duello": {"yol": 1.4, "sure": 0.30, "dikey": 1.3, "bekle": 0.5, "yatis": 4.0, "tuck": 0.0, "en_az": 0.7, "inis": 0.75},
	"yuk": {"yol": 1.1, "sure": 0.34, "dikey": 1.0, "bekle": 0.55, "yatis": 2.0, "tuck": 0.0, "en_az": 0.6, "inis": 0.5},
}
const ITIS := 0.05            # hızlanma (sn)
const BAG := 0.08             # yürüyüşe bağlanma (sn)
const BIRAKINCA := 0.9        # tuş bırakıldıysa son adımın hızı (m/sn); gerisini yürüyüşün kendi durması siler
const ARALIK := 0.35          # zemin ışınlarının aralığı (m)
const BASAMAK := 0.45         # iki ışın arasında en çok bu kadar inilir ya da çıkılır (m)
const DERIN := 1.6            # kenarın altında bu kadar yakında zemin varsa alçaktır: oradan zıplanıp inilir (m)
const TAMPON := 0.25          # bekleme bitmeden bu kadar önce basılan sayılır (sn)
const KENAR_TUT := 0.6        # kenarda kısalan atılmadan sonra aynı tuş oyuncuyu bu süre kenardan aşağı yürütmez (sn); beklemelerden uzun olmalı, her basış yeniler

var p: Player
var acik := true
var tur := ""                 # süren atılmanın AYAR satırı ("" : yok)
var engel := ""               # son yol_bul neden kısaldı: "bosluk" | "duvar" | "su" | ""
var derin := false            # o boşluğun altında DERIN içinde zemin yok (sur, dam, uçurum)
var yon := Vector3.ZERO
var yol := 0.0                # atılırken aşılması beklenen yol (m)
var yan := 0.0                # +1 sağa, -1 sola, 0 geri
var t := -1.0
var basladi := Vector3.ZERO   # atılmanın başladığı yer ve o andaki yürüyüş hızı (muhafızın hamlesi okur)
var onceki_hiz := Vector3.ZERO
var sayi := 0

var _sure := 0.0
var _v0 := 0.0
var _v1 := 0.0
var _v2 := 0.0
var _baglandi := false
var _havada := false
var _inis_var := false        # iniş henüz işlenmedi
var _inis_tur := ""
var _bekle := 0.0
var _tampon := 0.0
var _kenar := 0.0
var _k := 0.0                 # yatışın ve başın eğrisi 0..1 (doğrusal; okunurken yumuşatılır)
var _kt: Dictionary = AYAR["serbest"]
var _sakin := true


func _init(oyuncu: Player) -> void:
	p = oyuncu


func suruyor() -> bool:
	return t >= 0.0


## Tuşa basılan kare (Player._fizik_adim, zıplamadan önce). true: basış atılmanın, zıplama olmaz
func iste(girdi: Vector2, basildi: bool) -> bool:
	if not basildi and _tampon <= 0.0:
		return false
	if not acik or t >= 0.0 or p.is_down or not p.gravity_on:
		return false
	var duel: Node = _duello()
	if duel != null and duel.get("atilma_acik") == false:      # talimin siper ve karşılama dersi
		return false
	var tehdit := p.dive_ready > 0
	# Sınama botları Boşluk'a kendileri basıyor: onlarda yalnız bugünkü davranış (nişan altında yana)
	if GameState.autotest and (not tehdit or duel != null):
		return false
	var yana := absf(girdi.x) > 0.3 and absf(girdi.x) >= absf(girdi.y)
	var geri := girdi.y > 0.3
	if tehdit and duel == null:
		if not yana and (not geri or GameState.autotest):
			return false
	elif not yonlu(girdi):
		_tampon = 0.0
		return false
	if not p.is_on_floor():
		return false          # havada basılan zıplamanın tamponuna gider
	if _kenar > 0.0:
		_kenar = KENAR_TUT      # kenarda art arda basan, iki atılmanın arasında aşağı yürümesin
	var d := p.global_transform.basis * (Vector3(signf(girdi.x), 0, 0) if yana and tehdit else Vector3(girdi.x, 0, maxf(0.0, girdi.y)))
	d.y = 0.0
	if duel != null:
		if _bekle > 0.0:
			_tampon = TAMPON if basildi else _tampon
			return true
		_tampon = 0.0
		if d.length() < 0.1 or yol_bul(d.normalized(), float(AYAR["duello"]["yol"])) < float(AYAR["duello"]["en_az"]):
			_kenarda(d)
			return true          # yer yok: zıplayıp surdan düşmesin
		if not duel.has_method("kacis_al") or bool(duel.call("kacis_al")):
			basla(d, "duello")
		return true
	if tehdit:
		_tampon = 0.0
		if basla(d, "tehdit"):
			return true
		if engel != "bosluk" or GameState.autotest:
			return false
		_kenarda(d)          # surun kenarı: "yana atıl" yazısına uyan oyuncu aşağı zıplamasın, yürümesin
		return true
	var tr_ := _serbest_tur()
	if tr_ == "":
		_tampon = 0.0
		return false
	if _bekle > 0.0:
		_tampon = TAMPON if basildi else _tampon
		return true
	_tampon = 0.0
	if basla(d, tr_):
		return true
	if engel != "bosluk" or not derin:
		return false          # yanı sandık, alçak basamak: bugünkü zıplama
	_kenarda(d)              # surun, damın kenarı: art arda atılan oyuncu zıplayıp düşüyordu
	return true


## Kenar yüzünden atılamadı: basılı tuş oyuncuyu bir an aşağı yürütmez; ayak kenarı yoklar, gövde hafifçe geri çöker
func _kenarda(d: Vector3) -> void:
	if engel == "bosluk" and d.length() > 0.1:
		yon = d.normalized()
		_kenar = KENAR_TUT
		_sakin = false
		Audio.step(p.step_voice if p.step_voice != "" else p.hand_style, p)
		p.his._cok_v = minf(p.his._cok_v, -0.4)


## Basılı yön atılma yönü mü: yana ya da geri, ileri itilmiyor (çubukta tam sıfır olmaz)
func yonlu(girdi: Vector2) -> bool:
	return acik and girdi.y > -0.3 and (absf(girdi.x) > 0.3 or girdi.y > 0.3)


## Serbest yürüyüşte hangi atılma ("" : hiçbiri, bugünkü zıplama)
func _serbest_tur() -> String:
	if p.eye_height < 1.0 or p.ritim_tusu or p._ritimde() or p.hiz() < 0.6 or p._stagger > 0.2:
		return ""
	if p._both_r != Vector3.INF or p._grab:
		return ""
	var h := p.get_tree().get_first_node_in_group("hud") as Hud
	if h != null and h.line_open:
		return ""
	if p.free_hold != Vector3.INF:
		return "yuk"
	# Parmakların arasındaki küçük eşya (kâğıt, meşale, telefon) engel değil; sol elle ya da kucakta taşınan yüktür
	if is_instance_valid(p._prop_item) and p._prop_item.is_inside_tree() and p._prop_item.is_visible_in_tree() \
			and p._sag_tutar() == "" and not (String(p._prop_item.get_meta("tur", "")) in SagTut.KAVRA):
		return "yuk"
	return "serbest"


func basla(d: Vector3, ad: String) -> bool:
	d.y = 0.0
	if t >= 0.0 or d.length() < 0.1 or not p.is_inside_tree() or not p.is_on_floor():
		return false
	d = d.normalized()
	var a: Dictionary = AYAR[ad]
	var y := yol_bul(d, float(a["yol"]))
	if y < float(a["en_az"]):
		return false
	tur = ad
	_kt = a
	yon = d
	yol = y
	var sag := p.global_transform.basis.x.dot(d)
	yan = signf(sag) if absf(sag) > 0.35 else 0.0
	basladi = p.global_position
	onceki_hiz = Vector3(p.velocity.x, 0, p.velocity.z)
	_sure = float(a["sure"])
	if y < float(a["yol"]) * 0.7:
		_sure *= lerpf(0.8, 1.0, y / (float(a["yol"]) * 0.7))
	_v2 = 0.0 if engel != "" else Player.WALK
	_v0 = maxf(0.0, onceki_hiz.dot(d))
	_v1 = _sabit_hiz()
	_v0 = minf(_v0, _v1)
	_v1 = _sabit_hiz()
	_baglandi = false
	_havada = false
	_inis_var = true
	_inis_tur = ad
	_tampon = 0.0
	_kenar = 0.0
	t = 0.0
	sayi += 1
	_sakin = false
	p.velocity.y = float(a["dikey"]) * (1.0 if y >= float(a["yol"]) * 0.7 else 0.8)
	# İtiş: ayak yeri iter, kumaş hışırdar; baş yayla hafifçe çöker
	Audio.step(p.step_voice if p.step_voice != "" else p.hand_style, p)
	Audio.sfx("bez", -9.0 if ad != "yuk" else -14.0, 1.18)
	p.his._cok_v = minf(p.his._cok_v, -0.7)
	if GameState.autotest or GameState.flags.get("kacinma_iz", false):
		print("KACINMA %s yol=%.2f engel=%s" % [ad, y, engel])
	return true


## Hızın eğrisi: ITIS'te _v0 → _v1, sabit, BAG'da _v1 → _v2. Toplam yol = yol
func _sabit_hiz() -> float:
	return maxf(0.0, (yol - ITIS * _v0 * 0.5 - BAG * _v2 * 0.5) / (_sure - ITIS * 0.5 - BAG * 0.5))


func _konum(u: float) -> float:
	if u <= ITIS:
		return _v0 * u + (_v1 - _v0) * u * u / (2.0 * ITIS)
	var s := ITIS * (_v0 + _v1) * 0.5
	var b := _sure - BAG
	if u <= b:
		return s + _v1 * (u - ITIS)
	var w := minf(u, _sure) - b
	return s + _v1 * (b - ITIS) + _v1 * w + (_v2 - _v1) * w * w / (2.0 * BAG)


## O ana dek gidilmesi gereken yol (düello: takılan kurtulamaz)
func beklenen() -> float:
	return _konum(maxf(t, 0.0))


func gidilen() -> float:
	return (p.global_position - basladi).dot(yon)


## Atılma gerçekten yerinden etti mi (duvara ya da birine takılan yerinde sayar)
func acildi() -> bool:
	return gidilen() >= 0.6 * (beklenen() if t >= 0.0 else yol)


## Atılmanın fizik adımı (yerçekimini Player ekledi)
func adim(delta: float) -> void:
	var eski := t
	t += delta
	if not _baglandi and t > _sure - BAG:
		_baglandi = true
		if engel == "":      # tuş basılıysa yürüyüşe (koşuya) bağlanır, bırakıldıysa son bir adımla durur
			var g := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if not p.frozen else Vector2.ZERO
			var w := p.transform.basis * Vector3(g.x, 0, g.y)
			var hiz := (Player.RUN if Input.is_action_pressed("sprint") else Player.WALK) * p.hiz() * float(p.kalkan.hiz())
			_v2 = clampf(w.dot(yon) * hiz, BIRAKINCA, maxf(BIRAKINCA, _v1))
	var v := (_konum(t) - _konum(eski)) / maxf(delta, 0.0001)
	p.velocity.x = yon.x * v
	p.velocity.z = yon.z * v
	var once := p.global_position
	p.move_and_slide()
	if not p.global_position.is_finite() or not p.velocity.is_finite():      # fragman çekiminde bir kez sayı taşmıştı
		p.global_position = once
		p.velocity = Vector3.ZERO
		birak()
		return
	if not p.frozen and not p.pinned:
		p._separate_from_persons()
	if t >= _sure:
		t = -1.0
		var son := _v2 if engel == "" else 0.0
		p.velocity.x = yon.x * son
		p.velocity.z = yon.z * son
		_bekle = maxf(_bekle, float(_kt["bekle"]))
		if engel == "bosluk":
			_kenar = KENAR_TUT


## Dondurma, merdiven, uçuş: yarıda kesilir (kamera kendiliğinden toparlanır)
func birak() -> void:
	t = -1.0
	_inis_var = false


## Her fizik adımında (Player._after_move): iniş anı, kamera eğrisi, sayaçlar. Boştayken iş yok
func sonra(delta: float) -> void:
	if _sakin:
		return
	var yerde := p.is_on_floor()
	if _inis_var:
		if not yerde:
			_havada = true
		elif _havada or t < 0.0:
			_inis()
	var ucus := t >= 0.0 and _inis_var
	_k = move_toward(_k, 1.0 if ucus else 0.0, delta / (0.13 if ucus else 0.24))
	if t < 0.0:
		_bekle = maxf(0.0, _bekle - delta)
		_tampon = maxf(0.0, _tampon - delta)
		_kenar = maxf(0.0, _kenar - delta)
		_sakin = not _inis_var and _k <= 0.0 and _bekle <= 0.0 and _tampon <= 0.0 and _kenar <= 0.0


## Ayak yere değdi: iki ayağın sesi, gövdenin ağırlığı, diz (kamera yayı), toz
func _inis() -> void:
	_inis_var = false
	var guc := float(_kt["inis"])
	Audio.step(p.step_voice if p.step_voice != "" else p.hand_style, p)
	if _inis_tur == "tehdit":
		Audio.sfx("dus_govde", -13.0, 1.08)
	elif _inis_tur != "yuk":
		Audio.sfx("inis", -15.0 if _inis_tur == "serbest" else -18.0, 1.12)
	if HareketHis.acik():
		p.his._cok_hedef = -0.16 * guc
		p.his._cok_tut = 0.09
		p.his._cok_v = -1.5 * guc
		p.shake(0.12 * guc)
	else:
		p._cam_dy -= 0.03
	if guc >= 0.7:
		p.his._toz(0.5 * guc)


## Kameraya eklenen: x yatış (rad), y başın inişi (m). Ayarlardan sallanma ya da kamera efekti kapalıysa ikisi de yok
func kamera() -> Vector2:
	if _k <= 0.0:
		return Vector2.ZERO
	var s := _k * _k * (3.0 - 2.0 * _k)
	var y := float(_kt["tuck"]) * s
	if not GameState.settings.get("sway", true) or not HareketHis.acik():
		return Vector2(0.0, minf(y, 0.03) if tur != "tehdit" else y)
	return Vector2(-yan * deg_to_rad(float(_kt["yatis"])) * s, y)


## Eldeki eşya gövdenin gerisinde kalır (kameranın yereli, m)
func el() -> Vector3:
	if _k <= 0.0:
		return Vector3.ZERO
	var s := _k * _k * (3.0 - 2.0 * _k)
	return Vector3(-yan * 0.035, -0.012, -0.03 if yan == 0.0 else 0.0) * s


## Kenarda kısalan atılmadan hemen sonra aynı yöne yürünmez (oyuncu tuşu basılı tuttuğu için surdan aşağı yürüyordu)
func yurume(d: Vector3) -> Vector3:
	if _kenar <= 0.0 or d.dot(yon) <= 0.0:
		return d
	return d - yon * d.dot(yon)


## O yöne takılmadan, yerden kesilmeden gidilebilecek yol (m, en çok istenen). Nedeni `engel`e yazar
func yol_bul(d: Vector3, istenen: float) -> float:
	engel = ""
	derin = false
	var space := p.get_world_3d().direct_space_state
	var bas := p.global_position
	var su_sor := YerSor.su
	var suda: bool = su_sor.is_valid() and bool(su_sor.call(bas))
	var son := 0.0
	var son_y := bas.y
	var iz: Array[Vector3] = [bas]          # ayağın izleyeceği noktalar
	var ucu := istenen + 0.2
	var r := 0.0
	while r < ucu:
		r = minf(r + ARALIK, ucu)
		var y := _zemin(space, bas + d * r, son_y)
		if is_nan(y):
			var orta := (son + r) * 0.5
			var oy := _zemin(space, bas + d * orta, son_y)
			if not is_nan(oy):
				son = orta
				iz.append(Vector3(bas.x + d.x * orta, oy, bas.z + d.z * orta))
			engel = "bosluk"
			derin = is_nan(_zemin(space, bas + d * r, son_y, DERIN))
			break
		var n := Vector3(bas.x + d.x * r, y, bas.z + d.z * r)
		if su_sor.is_valid() and not suda and bool(su_sor.call(n)):
			engel = "su"
			break
		son = r
		son_y = y
		iz.append(n)
	var sonuc := istenen if engel == "" else clampf(son - 0.15, 0.0, istenen)
	if sonuc >= istenen - 0.01:
		engel = ""
	if sonuc < 0.05:
		return 0.0
	# Gövde sığıyor mu: yerden biraz kalkık (alçak pürüze takılmasın), zemini izleyerek
	var xf := p.global_transform
	var kalk := Vector3.UP * (0.06 if p.test_move(xf, Vector3.UP * 0.22) else 0.22)
	var col := KinematicCollision3D.new()
	var git := 0.0
	for i in range(1, iz.size()):
		xf.origin = iz[i - 1] + kalk
		if p.test_move(xf, iz[i] - iz[i - 1], col):
			git += maxf(0.0, Vector2(col.get_travel().x, col.get_travel().z).length() - 0.04)
			if git < sonuc:
				engel = "duvar"
				return git
			break
		git += Vector2(iz[i].x - iz[i - 1].x, iz[i].z - iz[i - 1].z).length()
	return sonuc


func _zemin(space: PhysicsDirectSpaceState3D, yer: Vector3, y: float, alt := BASAMAK) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(yer.x, y + 0.95, yer.z), Vector3(yer.x, y - alt, yer.z), p.collision_mask, [p.get_rid()])
	var h := space.intersect_ray(q)
	return NAN if h.is_empty() else (h["position"] as Vector3).y


## Süren düello (botta da bulunur; botta atılma düelloda kapalıdır)
func _duello() -> Node:
	return p.get_tree().get_first_node_in_group("active_duel")

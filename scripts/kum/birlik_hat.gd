extends Node3D
## TÜFEK HATTI: N kişilik saf; hazır ol, nişan, soldan sağa dalga (ya da hepsi birden) ateş, ateş almayana bakım (bosalt), doldur. Bölümden bir şey istemez.
##   const TufekHatti := preload("res://scripts/kum/birlik_hat.gd")
##   var hat := TufekHatti.kur(host, {"sayi": 8, "islak": 1.0, "sonuc": ["cit", …, "ciliz"]});  await hat.yaylim()
## Kökün yerel (0,0,0)'ı safın ortası, erler +Z'ye bakar. Yer ve yön düğümle verilir (kur'dan önce ya da sonra).
## ayar: tur "hat_piyade" · sayi 8 · aralik 0.95 · saf 1 (arka arkaya) · islak 0..1 (ateş almama oranı) · sonuc [her er için "ates" | "ciliz" |
##   "cit"; yoksa islak'tan çekilir] · dalga 0.45 (iki er arası sn; 0: birden) · sira "soldan" | "sagdan" (erlerin KENDİ solu) · tohum ·
##   doldur_sn 7 · ruzgar [x,y,z] · oyuncuya_bak true (boştaki er yakındaki oyuncuya göz atar) · sungu (süngü takılı mı; yoksa tür verisindeki)
##   komutan (Person: süngü tutarken arada ona bakarlar)
## izle = oyuncu: namlular (nişanda ve süngüde) onun her hareketini izler, herkes kendi gecikmesiyle; null: sabit hedef
## ayir(i) → {"kisi", "talim"}: er saftan çıkar (refakat, haberci), katil(q): yerine döner · damla(sn): namlulardan su damlar
## Adımlar: tut() hazir() sungu() nisan() ates() bosalt() doldur(); hepsi beklenebilir (await). Sinyaller: komut(ad), atti(i, sonuc, agiz, yon), bitti(sayim)
## Kuru barutta KURU_CIT kadarı yine ateş almaz (çakmaklı tüfeğin olağan tutukluğu); "sonuc" verilirse zar atılmaz.

const Veri := preload("res://scripts/kum/birlik_veri.gd")
const Talim := preload("res://scripts/kum/birlik_talim.gd")
const Efekt := preload("res://scripts/kum/birlik_efekt.gd")
const KURU_CIT := 0.06
const GOZ_UZAK := 14.0

signal komut(ad: String)
signal atti(i: int, sonuc: String, agiz: Vector3, yon: Vector3)
signal bitti(sayim: Dictionary)

var ayar := {}
var tur := {}
var erler: Array[Person] = []
var talimler: Array = []
var durum := "tut"
var hedef := Vector3.INF            # nişan noktası (dünya); INF: dümdüz ileri, 60 m
var sayim := {"ates": 0, "ciliz": 0, "cit": 0}
var _rng := RandomNumberGenerator.new()
var _sonuc: Array[String] = []
var _goz_t := 0.0
var izle: Node3D                    # namluların izlediği kişi
var _izle_h: Array[Vector3] = []    # her erin o anki nişan noktası
var _izle_a: Array[float] = []      # her erin duruş yönü (izleme bitince buraya döner)
var _sus := 0                       # süren adımın numarası: yeni komut eskisini bırakır


static func kur(host: Node3D, p_ayar := {}) -> Node3D:
	var h := new()
	h.name = "TufekHatti"
	h.ayar = p_ayar
	h.transform = p_ayar.get("yer", Transform3D.IDENTITY) if p_ayar.get("yer") is Transform3D else Transform3D.IDENTITY
	host.add_child(h)
	return h


func _ready() -> void:
	tur = Veri.tur(str(ayar.get("tur", "hat_piyade")))
	_rng.seed = int(ayar.get("tohum", 1815))
	var n := maxi(1, int(ayar.get("sayi", 8)))
	var saf := clampi(int(ayar.get("saf", 1)), 1, 3)
	var ara := float(ayar.get("aralik", 0.95))
	var ml := Veri.modeller(tur)
	var g: Dictionary = tur.get("gorunus", {})
	var kol := ceili(float(n) / saf)
	for i in n:
		var r := i / kol
		var p := Person.new({"n": _rng.randi() % 1000})
		if not ml.is_empty():
			p.set_meta("gderi_model", str(ml[i % ml.size()]))
		for m in ["no_talk", "no_chat", "no_yield"]:
			p.set_meta(m, true)
		p.name = "Er%d" % i
		add_child(p)
		# i = 0 erlerin kendi solunda (+X)
		p.position = Vector3((float(kol - 1) * 0.5 - float(i % kol)) * ara + _rng.randf_range(-0.04, 0.04), 0, -float(r) * 1.1 + _rng.randf_range(-0.06, 0.06))
		p.rotation.y = _rng.randf_range(-0.05, 0.05)
		erler.append(p)
		var t := Talim.tak(p, str(g.get("tufek", "fitilli_tufek")), {"tohum": _rng.randi(), "sungu": bool(ayar.get("sungu", g.get("sungu", false))), "doldur_sn": float(ayar.get("doldur_sn", 7.0)) * _rng.randf_range(0.85, 1.15)})
		talimler.append(t)
	yere_otur()


## Erleri zemine oturtur (düğüm taşınınca yeniden çağrılır). Zemin katman 1 ışınıyla bulunur
func yere_otur() -> void:
	if not is_inside_tree():
		return
	var uzay := get_world_3d().direct_space_state
	for p in erler:
		var q := p.global_position
		var s := PhysicsRayQueryParameters3D.create(Vector3(q.x, global_position.y + 1.6, q.z), Vector3(q.x, global_position.y - 3.0, q.z), 1)
		var v := uzay.intersect_ray(s)
		if not v.is_empty():
			p.global_position.y = (v["position"] as Vector3).y


func agiz(i: int) -> Vector3:
	return talimler[i].agiz()


func _sn(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _komut(ad: String) -> int:
	_sus += 1
	durum = ad
	komut.emit(ad)
	return _sus


## Herkes kendi gecikmesiyle aynı duruşa geçer. Döner: herkes yerleşince
func _hepsi(ad: String, sn: float, yayil: float) -> void:
	var no := _komut(ad)
	var en := 0.0
	for t in talimler:
		var g := _rng.randf_range(0.0, yayil)
		en = maxf(en, g)
		_gec(t, ad, sn * _rng.randf_range(0.85, 1.2), g, no)
	await _sn(en + sn * 1.2)


func _gec(t: Node, ad: String, sn: float, bekle: float, no: int) -> void:
	if bekle > 0.0:
		await _sn(bekle)
	if is_instance_valid(t) and no == _sus:
		if ad in ["sungu", "nisan"]:
			t.kisi.look_target = null      # başka yere bakan er silahını da oraya çevirmesin
		t.yap(ad, sn)


func tut() -> void:
	await _hepsi("tut", 0.7, 0.8)


func hazir() -> void:
	for t in talimler:
		t.bakis = Vector3.INF
	await _hepsi("hazir", 0.42, 0.2)


func nisan() -> void:
	var h := hedef if hedef != Vector3.INF else global_transform * Vector3(0, 1.3, 60)
	var bx := global_basis.x.normalized()
	for i in talimler.size():
		talimler[i].hedef = h + bx * (erler[i].position.x * 0.9)      # hat paralel nişan alır, tek noktaya toplanmaz
	await _hepsi("nisan", 0.5, 0.6)


## Tüfekler kalçada, süngüler karşıdakinde: "dur" ihtarı
func sungu() -> void:
	await _hepsi("sungu", 0.38, 0.3)


const IZLE_YAY := 0.22             # hat tek noktaya toplanmaz: yan aralığın bu kadarı nişana eklenir
const IZLE_HIZ := Vector2(2.6, 5.5)      # erden ere: izlemenin çabukluğu
const IZLE_DON := 0.6              # rad: gövde bundan çok dönmez


## Namlular izle'yi izler: nişan noktası ve gövde, herkeste ayrı gecikmeyle
func _izle_tik(delta: float) -> void:
	var on := is_instance_valid(izle) and izle.is_inside_tree() and durum in ["sungu", "nisan", "ates"]
	if not on and _izle_h.is_empty():
		return
	if _izle_h.size() != erler.size():
		_izle_h.clear()
		_izle_a.clear()
		for i in erler.size():
			_izle_h.append(global_transform * Vector3(erler[i].position.x, 1.2, 12.0))
			_izle_a.append(erler[i].rotation.y)
	var h := Vector3.ZERO
	if on:
		h = izle.global_position + Vector3(0, maxf(0.2, float(izle.get("eye_height")) - 0.42) if "eye_height" in izle else 1.15, 0)
	var bitti_ := not on
	for i in erler.size():
		var hiz := lerpf(IZLE_HIZ.x, IZLE_HIZ.y, float((i * 37) % 10) / 9.0)
		var a := _izle_a[i]
		if on:
			_izle_h[i] = _izle_h[i].lerp(h + global_basis.x.normalized() * (erler[i].position.x * IZLE_YAY), 1.0 - exp(-hiz * delta))
			talimler[i].hedef = _izle_h[i]
			talimler[i].izle = move_toward(talimler[i].izle, 0.9, delta * 2.5)
			var y := to_local(_izle_h[i]) - erler[i].position
			a += clampf(angle_difference(a, atan2(y.x, y.z)), -IZLE_DON, IZLE_DON)
		erler[i].rotation.y = lerp_angle(erler[i].rotation.y, a, 1.0 - exp(-hiz * delta))
		if absf(angle_difference(erler[i].rotation.y, a)) > 0.02:
			bitti_ = false
		if not on:
			talimler[i].izle = move_toward(talimler[i].izle, 0.0, delta * 2.5)
	if bitti_:
		for t in talimler:
			t.izle = 0.0
		_izle_h.clear()
		_izle_a.clear()


## Bir er saftan çıkar: kişi ve talimi çağıranındır (yeri dünyada aynı kalır, ebeveyni safınki olur)
func ayir(i: int) -> Dictionary:
	var q := {"kisi": erler[i], "talim": talimler[i], "yer": erler[i].transform, "sira": i}
	if i < _izle_a.size():
		_izle_a.remove_at(i)
		_izle_h.remove_at(i)
	erler.remove_at(i)
	talimler.remove_at(i)
	if i < _sonuc.size():
		_sonuc.remove_at(i)
	erlerden_cik(q["kisi"])
	return q


func erlerden_cik(p: Person) -> void:
	p.reparent(get_parent(), true)


## ayir'ın verdiği er safa döner. yurut false: hemen yerindedir; true: yürüyüp girer (beklenebilir)
func katil(q: Dictionary, yurut := false) -> void:
	var p: Person = q["kisi"]
	if yurut and is_instance_valid(p):
		q["talim"].yuru(true)
		var w := Walker.go(p, global_transform * (q["yer"] as Transform3D).origin, 1.5)
		w.ground = true
		await w.arrived
	if not is_instance_valid(p) or not is_inside_tree():
		return
	q["talim"].yuru(false)
	p.reparent(self, true)
	p.transform = q["yer"]
	var i := mini(int(q["sira"]), erler.size())
	erler.insert(i, p)
	talimler.insert(i, q["talim"])
	_izle_h.clear()
	_izle_a.clear()
	yere_otur()
	q["talim"].yap(durum if durum in ["tut", "hazir", "nisan", "sungu"] else "tut", 0.6)


## Islak saf: ara ara her namludan su damlar
func damla(sn: float) -> void:
	for i in talimler.size():
		if _rng.randf() < 0.7:
			_damlat(talimler[i], _rng.randf_range(0.0, sn * 0.5), sn * 0.5)


func _damlat(t: Node, bekle: float, sn: float) -> void:
	await _sn(bekle)
	if is_instance_valid(t):
		Efekt.su(self, t.agiz, t.yon, sn)


## Dalga (ya da birden) ateş. Beklenirse son er de atınca döner
func ates() -> void:
	var no := _komut("ates")
	sayim = {"ates": 0, "ciliz": 0, "cit": 0}
	_sonuc = _zar()
	var dalga := float(ayar.get("dalga", 0.45))
	var ters := str(ayar.get("sira", "soldan")) == "sagdan"
	var n := talimler.size()
	for k in n:
		if no != _sus:
			return
		var i := n - 1 - k if ters else k
		if dalga <= 0.0:
			_tek(i, _rng.randf_range(0.0, 0.22), no)
		else:
			_tek(i, 0.0, no)
			await _sn(dalga * _rng.randf_range(0.85, 1.15))
	await _sn(0.9 if dalga > 0.0 else 1.1)
	if no == _sus:
		bitti.emit(sayim.duplicate())


func _zar() -> Array[String]:
	var v: Array = ayar.get("sonuc", [])
	var islak := clampf(float(ayar.get("islak", 0.0)), 0.0, 1.0)
	var out: Array[String] = []
	for i in talimler.size():
		if i < v.size() and str(v[i]) in sayim:
			out.append(str(v[i]))
		elif _rng.randf() < lerpf(KURU_CIT, 0.9, islak):
			out.append("cit")
		else:
			out.append("ciliz" if _rng.randf() < smoothstep(0.25, 0.7, islak) else "ates")
	return out


func _tek(i: int, bekle: float, no: int) -> void:
	if bekle > 0.0:
		await _sn(bekle)
	if no != _sus or not is_instance_valid(erler[i]):
		return
	var t = talimler[i]
	var s := _sonuc[i]
	sayim[s] += 1
	var rz: Array = ayar.get("ruzgar", [0.35, 0.12, 0.1])
	match s:
		"ates":
			Efekt.tava(self, t.tava(), 1.0)
			await _sn(0.07)                       # tavadan namluya
			if not is_instance_valid(t):
				return
			Efekt.namlu(self, t.agiz(), t.yon(), {"ruzgar": Talim._v3(rz)})
		"ciliz":
			Efekt.ciliz(self, t.agiz(), t.yon(), t.tava(), erler[i].global_position.y, float(ayar.get("islak", 1.0)))
		_:
			Efekt.cit(self, t.tava())
	t.ates(s)
	atti.emit(i, s, t.agiz(), t.yon())
	if s == "ates":
		return
	# Atmayan er bir an bekler, tüfeğini indirip çakmağa bakar; yanındakiler ona göz atar
	await _sn(_rng.randf_range(0.45, 0.8) if s == "cit" else 1.1)
	if no != _sus or not is_instance_valid(t):
		return
	t.yap("bak", _rng.randf_range(0.5, 0.75))
	for j in [i - 1, i + 1]:
		if j >= 0 and j < talimler.size() and talimler[j].faz == "bak" and _rng.randf() < 0.6:
			goz(talimler[j], erler[i], _rng.randf_range(0.7, 1.4))


func _goz_birak(t: Node, sn: float) -> void:
	await _sn(sn)
	if is_instance_valid(t):
		t.bakis = Vector3.INF


## Saftaki er başını birine çevirir, gövdesi ve tüfeği yerinde kalır
func goz(t: Node, kime: Node3D, sn: float) -> void:
	t.bakis = kime.global_position + Vector3(0, 1.45, 0)
	await _sn(sn)
	if is_instance_valid(t):
		t.bakis = Vector3.INF


const BAKIM := ["bak", "bosalt", "bak", "ufle", "bak", "bak", "bosalt", "ufle"]      # ateş almayan erlerin işi, sırayla: çakmağa bakar, silkeler, tavaya üfler

## Ateş almayan tüfek: göğüs hizasında çapraz, göz çakmakta; biri silkeler, biri tavaya üfler. Sonra dipçik yerde
func bosalt() -> void:
	var no := _komut("bosalt")
	var en := 0.0
	var sira := 0
	for i in talimler.size():
		if i < _sonuc.size() and _sonuc[i] == "ates":
			continue
		var g := _rng.randf_range(0.0, 0.9)
		en = maxf(en, g)
		_bakim(talimler[i], BAKIM[sira % BAKIM.size()], g, no)
		sira += 1
	await _sn(en + 5.2)


func _bakim(t: Node, ad: String, bekle: float, no: int) -> void:
	await _sn(bekle)
	if no != _sus or not is_instance_valid(t):
		return
	t.bakis = Vector3.INF
	t.yap(ad, _rng.randf_range(0.5, 0.75))
	await _sn(0.8)
	if no != _sus or not is_instance_valid(t):
		return
	match ad:
		"bosalt":
			for k in 2:
				t.sallan(0.75)
				Efekt.su(self, t.tava, func() -> Vector3: return Vector3.DOWN, 0.6)
				await _sn(_rng.randf_range(1.2, 1.5))
				if no != _sus or not is_instance_valid(t):
					return
		"ufle":
			for k in 2:
				Efekt.ufle(self, t.tava(), t.kisi.global_basis.z)
				await _sn(_rng.randf_range(1.1, 1.4))
				if no != _sus or not is_instance_valid(t):
					return
			t.yap("bak", 0.5)
			await _sn(0.6)
		_:
			await _sn(_rng.randf_range(1.8, 3.2))
	if no == _sus and is_instance_valid(t):
		t.yap("dayali", _rng.randf_range(0.6, 0.85))


func doldur() -> void:
	_komut("doldur")
	var en := 0.0
	for t in talimler:
		var g := _rng.randf_range(0.0, 0.5)
		_gec(t, "doldur", 0.6, g, _sus)
		en = maxf(en, g + 0.75 + float(t.sure_doldur))
	await _sn(en)


## Bütün iş: hazır ol, nişan, ateş, sonra ıslaksa suyu boşalt, kuruysa doldur, yerine dön
func yaylim() -> Dictionary:
	await hazir()
	await _sn(0.5)
	await nisan()
	await _sn(0.6)
	await ates()
	await _sn(0.5)
	if sayim["ates"] * 2 < talimler.size():
		await bosalt()
	else:
		await doldur()
	await tut()
	return sayim


func _process(delta: float) -> void:
	_izle_tik(delta)
	# Boşta: yakındaki oyuncuya ya da yanındakine göz atar. Süngüsü karşıdakindeyken bir an tüfeğinin çakmağına ya da komutana bakar
	_goz_t -= delta
	if _goz_t > 0.0 or not durum in ["tut", "sungu"] or talimler.is_empty():
		return
	if durum == "sungu":
		_goz_t = _rng.randf_range(0.9, 2.0)
		var s := _rng.randi() % talimler.size()
		if talimler[s].bakis == Vector3.INF:
			var kom: Variant = ayar.get("komutan")
			if _rng.randf() < 0.5 and is_instance_valid(kom):
				goz(talimler[s], kom, _rng.randf_range(0.6, 1.2))
			else:
				talimler[s].bakis = talimler[s].tava()
				_goz_birak(talimler[s], _rng.randf_range(0.6, 1.1))
		return
	_goz_t = _rng.randf_range(0.6, 1.8)
	var i := _rng.randi() % talimler.size()
	if talimler[i].bakis != Vector3.INF:
		return
	var o := get_tree().get_first_node_in_group("player") as Node3D
	if o != null and bool(ayar.get("oyuncuya_bak", true)) and o.global_position.distance_to(erler[i].global_position) < GOZ_UZAK and _rng.randf() < 0.6:
		goz(talimler[i], o, _rng.randf_range(1.2, 2.6))
	elif talimler.size() > 1:
		goz(talimler[i], erler[i - 1 if i > 0 else 1], _rng.randf_range(0.9, 2.2))

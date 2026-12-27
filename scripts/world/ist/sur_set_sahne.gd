class_name SurSetSahne
extends LandWalls
## YENİ SUR SAHNESİ — LandWalls'ın yerine bölümün kurduğu set (bölüm bağdaştırıcısı SurSet ile; docs/SUR_SOZLESME.md).
##
## LandWalls'tan türer: bölümün kullandığı örnek işlevleri (fire_flash, impact, make_dawn/dawn_to, make_day, lights, env,
## moon, field, far_gun, gun_present, gun_screen, build_great_gun) aynen çalışır. Kurduğu:
##   · gece ortamı ve ay (LandWalls ile aynı)
##   · SurOyun.kur(kesim): oyun dilimi + yan dilimler + uzak katman + parçalar (poterna, kalas, dolgu, gedik onarımı)
##     bölüm çerçevesine (SurSet.cerceve: gedik x 0, peribolos y 0, dış surun iç yüzü z 14) konur
##   · ova: SiegeField (ordugâh, siper, bataryalar, büyük top) SurSet.ova_ofs kaydırmasıyla; sur uzantısı ve şehir KURULMAZ
##     (yeni kesimin kendi yan dilimleri ve şehir önü var)
##   · set dekoru: depo (yük yığınları + etkileşim), gedik teslim alanı, tekerlekli siperler, meşaleler
##   · onarım: oyunun 10'luk sayacı → GedikOnarim'ın 4 aşaması (SurSet.asama_of; karar 5-B)
## Sur görünüşüne (taş, renk, kule, hendek) dokunmaz.

const SurOyun := preload("res://scripts/world/ist/sur_oyun.gd")
const KULE := preload("res://scripts/world/ist/sur_kule.gd")
const Moloz := preload("res://scripts/level/moloz.gd")

var sur: SurSet
var kesim_id := "mesoteikhion"
## Kurulum seçenekleri (SurOyun.kur'a): dolgu 0..1, kalas, poterna_acik
var dolgu := 1.0
var kalas := false      # 9 Nisan huruçunun köprüsü içeri alındı: hendeğin üstünde düşmana açık durmaz (36b ve 37o kendisi takar)
var hendek_bolme := true      # false: hendeği iki uçta kesen taş bölmeler kurulmaz (SurOyun.kur)
var poterna_acik := false
## TAŞIMA-8 (Bölüm 26): iç surda poterna (SurOyun.ic_poterna) ve Romanos yan diliminde açılır kanatlar (karar 11-A).
## add_child'dan önce verilir; varsayılan false (öteki bölümlerin kurulumu aynı).
var ic_poterna := false
## AÇIK DÜNYA (42b→36b): iç poternanın ardı karanlık oyuk değil, surun içinden ŞEHRE AÇILAN gerçek geçit (ic_poterna'yı da açar;
## yeri SurSet.ic_gecit_yol, kanat ic_poterna_ac). Varsayılan false: kurulum bugünkü. `--icgecit` denemede her bölümde açar.
var ic_gecit := false
var romanos_kanat := false
var romanos_kopru := false
## TAŞIMA-8: kesimin çarpışma gövdeleri "görünür duvar" sayılsın (meta "wall"). Gövdelerin görünen ağı pişirmede kardeş
## düğüme taşındığı için Unclip.visible_body onları görünmez sınır sayıyordu: geri savrulan düellocu sur yolunun
## korkuluğunu/dişini yokmuş gibi aşıp düşüyordu (Duelist._edge_fall; 26o'da sur yolu dövüşü 2–3 sn'de "atılarak" bitti,
## eskide 22 sn). Varsayılan false: öteki bölümlerin davranışı aynı.
var govde_gorunur := false
var kesim: Dictionary = {}            # SurOyun.kur dönüşü
var gedik_onarim: Node3D              # GedikOnarim
var ova: Node3D                       # ova düğümü (SurSet.ova_ofs)
var ms := {}                          # kurulum ölçümü (karar 12)
var onarim := 0
## Depo yığınlarının bölüme göre kaydırması (ortak dekor 20/20o/21; yalnız 21 verir). Bölüm 21'de lağım (MINE −9; 7)
## deponun dibine düşüyordu: kap konan yer fıçı ve kalas yığınlarıyla kalabalıktı (docs/_kanit_ist2_tasima2 an_03).
var depo_kaydir := Vector3.ZERO


func _enter_tree() -> void:
	if sur == null:
		sur = SurSet.yeni(kesim_id, intact)      # intact (eski setin 28o/36b seçeneği) → sağlam sur kipi (TAŞIMA-7)
	if OS.get_cmdline_user_args().has("--icgecit"):
		ic_gecit = true
	if ic_gecit:
		ic_poterna = true
		sur.a.gecit = true
	SurSet.etkin = sur
	if _harita_v2:      # ağaca ikinci giriş (emanet)
		MapView.v2 = true
	# Bu setin zemin ve duvar gövdelerinin görünen ağı pişirilmiş kardeş düğümde (gövdenin çocuğu değil): Duelist'in düşüşü
	# (_fall_tick) onları görünmez sayıp içinden geçiyordu (atılan düellocu y −128'e; tasima4 §3). Bölüm düğümü bu metayı
	# taşıyınca düşen gövdeyi her StaticBody3D durdurur (Duelist._fall_solid; varsayılan davranış başka sahnede aynı).
	if get_parent() != null:
		get_parent().set_meta("dusus_her_kati", true)


func _exit_tree() -> void:
	if Emanet.tasinir(self):
		return            # set sıradaki bölüme taşınıyor: genel ayarlar kalır
	_genel_birak()


func _genel_birak() -> void:
	super._exit_tree()
	if SurSet.etkin == sur:
		SurSet.etkin = null
	if _harita_v2:
		MapView.v2 = false


## Harita alanı (MiniMap, WorldMap; MapView.GROUP): eski sette SiegeField'in `world` kurulumu gruba girerdi, yeni sette ova
## `world = false` kurulduğu için mini harita hiç görünmüyordu. Kesimin gerçek dünya yeri (SurOyun a.xf: yerel → İstanbul v2)
## bilindiğinden IstBaglama'nın yaptığı gibi: dönüşümü (çerçeve → v2)⁻¹ olan bir düğüm + MapView.v2.
class HaritaAlani extends Node3D:
	var night_build: bool:
		get:
			return not bool(get_parent().get("is_day"))
	var kip: String:      # bölüm içinde değişen saat (SiegeField.set_mode)
		get:
			var f = get_parent().get("field")
			return str(f.get("kip")) if f is Node and is_instance_valid(f) else ""

var _harita_v2 := false

func _harita() -> void:
	var h := HaritaAlani.new()
	h.name = "HaritaAlani"
	h.transform = (sur.a.xf * Transform3D(Basis.IDENTITY, -sur.ofs)).affine_inverse()
	add_child(h)
	h.add_to_group(MapView.GROUP)
	MapView.v2 = true
	_harita_v2 = true


func _ready() -> void:
	var t0 := Time.get_ticks_usec()
	Audio.voice_space("outdoor")
	_gok_kur()
	var cer := Node3D.new()
	cer.name = "SurCerceve"
	cer.transform = sur.cerceve()
	add_child(cer)
	kesim = SurOyun.kur(kesim_id, {"ebeveyn": cer, "dunya": false, "asama": 1, "dolgu": dolgu, "kalas": kalas,
		"poterna_acik": poterna_acik, "merdiven": [], "saglam": sur.saglam,
		"hendek_bolme": hendek_bolme, "ic_poterna": ic_poterna, "ic_gecit": ic_gecit, "romanos_kanat": romanos_kanat, "romanos_kopru": romanos_kopru})
	ms = (kesim["ms"] as Dictionary).duplicate()
	gedik_onarim = kesim["parca"].get("gedik")
	_kalas_bagla()
	if govde_gorunur:
		_govde_isaretle()
	# Kesimin düz ova levhası görünmez (çarpışması kalır): ova görüntüsü SiegeField'in arazisidir (aynı düzlemde iki yüzey
	# titreşirdi)
	var ovl := (kesim["kok"] as Node).find_child("Toprak_ZeminOva", true, false)
	if ovl and ovl.get_child_count() > 0 and ovl.get_child(0) is Node3D:
		(ovl.get_child(0) as Node3D).visible = false
	_orticuler()
	var t1 := Time.get_ticks_usec()
	_build_depot()
	if not sur.saglam:
		_build_breach_set()      # sağlam surda gedik yok (eski set intact: _build_breach kurulmaz)
	_build_field()
	_harita()
	ms["set_ms"] = (Time.get_ticks_usec() - t1) / 1000.0
	ms["sahne_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	print("SURSET kesim=%s kurulum_ms=%.0f sur_ms=%.0f set_ms=%.0f" % [kesim_id, float(ms["sahne_ms"]), float(ms["toplam_ms"]), float(ms["set_ms"])])
	add_to_group(Emanet.KUME)
	set_meta("emanet", EMANET_AD)
	_kendi_kaydet()


## Zemin sorusu (SurSet.zemin_y) kalas köprünün o anki hâline baksın: sökükse orası hendeğin dibi
func _kalas_bagla() -> void:
	var kp: Node3D = kesim["parca"].get("kalas")
	if kp != null:
		sur.kalas_takili = func() -> bool: return is_instance_valid(kp) and kp.visible


func _govde_isaretle() -> void:
	# yalnız sur yolu düzeyine (ve üstüne) çıkan kutu gövdeler: sur gövdeleri (yolun kendisi), korkuluk, diş, kuleler.
	# Etek (üçgen ağ), hendek duvarları, gedik molozu, teras gibi alçak gövdeler eskisi gibi kalır.
	var yy := sur.dis_yol_y() - 0.3
	for b in (kesim["kok"] as Node).find_children("*", "StaticBody3D", true, false):
		if Unclip.visible_body(b) or b.has_meta("wall") or b.has_meta("ground"):
			continue
		var ust := true
		var var_kutu := false
		for c in b.get_children():
			var cs := c as CollisionShape3D
			if cs == null:
				continue
			var bx := cs.shape as BoxShape3D
			if bx == null:
				ust = false
				break
			var_kutu = true
			if (cs.global_transform.origin.y + bx.size.y * 0.5) < yy:
				ust = false
		if ust and var_kutu:
			b.set_meta("wall", true)
			_govdeler.append(b)
	if GameState.autotest:
		print("SURSET govde_gorunur=%d" % _govdeler.size())


# ================================================================ AÇIK DÜNYA: set sıradaki bölüme KURULMADAN geçer
## Bölüm seti bununla isterse (SurSetSahne.new() + ayarlar + add_child yerine) emanetteki set verilir; ayarları uymuyorsa ya da
## emanet boşsa bugünkü gibi kurulur. ayar: bu sınıfın kuruluş değişkenleri ("dolgu", "kalas", "poterna_acik", "intact", …).
##   walls = SurSetSahne.al(self, sur, {"dolgu": 0.0, "kalas": false})      # sonra bugünkü gibi set_repair, make_day, …
## Set her zaman kurulduğu hâliyle verilir: gece, top mevzide, kapılar ayarın dediği gibi, önceki bölümün eklediği her şey silinmiş.
const Emanet := preload("res://scripts/acikdunya/emanet.gd")
const EMANET_AD := "sur"
## Kuruluşta işlenip sonradan değişmeyenler: sıradaki bölüm başkasını isterse set yeniden kurulur (saglam: SurSet'te)
const KURULUS := ["near_works", "assault_mode", "lite", "gun_gate", "gun_gate_ayrinti", "hendek_bolme", "depo_kaydir"]
## Kuruluşta eklenen kapalı kapılar: sette fazlası varsa istemeyen bölüme de uyar, eksiği uymaz
const EK_PARCA := ["romanos_kanat", "romanos_kopru", "ic_poterna", "ic_gecit"]

var _govdeler: Array = []
var _kendi := {}                      # setin kendi çocukları: örnek kimliği → [görünür, işleme kipi]
var _lamba := {}                      # setin kendi lambaları: örnek kimliği → titreme tabanı


static func al(bolum: Node, p_sur: SurSet, ayar := {}) -> SurSetSahne:
	var istek := ayar.duplicate()
	istek["sur"] = p_sur
	var ss := Emanet.iste(EMANET_AD, bolum, istek) as SurSetSahne
	if ss != null:
		ss._devral(p_sur, ayar)
		return ss
	ss = SurSetSahne.new()
	ss.sur = p_sur
	for k: String in ayar:
		ss.set(k, ayar[k])
	bolum.add_child(ss)
	return ss


## Emanet sorar: kapı ve eşik kuruluştan birkaç kare sonra ışınla oturur, o bitmeden taşınmaz
func emanet_olur() -> bool:
	return _t > 0.5 and not sur.eski_mi


func emanet_uyar(ayar: Dictionary) -> bool:
	return uymayan(ayar) == ""


## Sıradaki bölümün istediği set bu setten neyle ayrılıyor ("" = kurulmadan verilebilir)
func uymayan(ayar: Dictionary) -> String:
	var s: SurSet = ayar.get("sur")
	if s != null and (s.eski_mi or s.ad != kesim_id or s.saglam != sur.saglam):
		return "saglam"
	var ilk := _varsayilan()
	for k: String in KURULUS:
		if get(k) != ayar.get(k, ilk[k]):
			return k
	for k: String in EK_PARCA:
		if bool(ayar.get(k, false)) and not bool(get(k)):
			return k
	for r: Rect2 in ayar.get("field_keep", []):
		if not (field.keep as Array).any(func(v: Rect2) -> bool: return v.encloses(r)):
			return "field_keep"
	return ""


static var _ilk_ayar := {}

static func _varsayilan() -> Dictionary:
	if _ilk_ayar.is_empty():
		var g := SurSetSahne.new()
		for k: String in KURULUS:
			_ilk_ayar[k] = g.get(k)
		g.free()
	return _ilk_ayar


## Kimse istemedi (Emanet.birak): çıkışta yapılacak genel temizlik. Yerine yenisi kurulmuşsa genel ayarlar onundur
func emanet_temizle() -> void:
	for n in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(Emanet.KUME):
		if n is SurSetSahne and n != self and not n.is_queued_for_deletion():
			return
	_genel_birak()
	SiegeField.genel_sifirla()
	load("res://scripts/level/zemin.gd").yore("trakya")


## Bölümün eklediklerini ayırmak için: setin, ova düğümünün, ovanın ve büyük topun kendi çocukları
func _kendi_kaydet() -> void:
	for k: Node in [self, ova, field, far_gun]:
		for c in k.get_children():
			_kendi[c.get_instance_id()] = [c.get("visible"), c.process_mode]
	for l in lights:
		_lamba[l.get_instance_id()] = l.get_meta("base", 1.5)


func _devral(p_sur: SurSet, ayar: Dictionary) -> void:
	sur = p_sur
	sur.a.gecit = ic_gecit
	intact = bool(ayar.get("intact", false))
	SurSet.etkin = sur
	Audio.voice_space("outdoor")
	sifirla()
	dolgu = float(ayar.get("dolgu", 1.0))
	kalas = bool(ayar.get("kalas", false))
	poterna_acik = bool(ayar.get("poterna_acik", false))
	var p: Dictionary = kesim["parca"]
	if p.has("dolgu") and floorf(float(p["dolgu"].f) * 12.0 + 0.001) != floorf(dolgu * 12.0 + 0.001):
		p["dolgu"].doluluk(dolgu)
	if p.has("kalas"):
		if kalas:
			p["kalas"].tak()
		else:
			p["kalas"].sok()
		_kalas_bagla()
	if p.has("poterna"):
		p["poterna"].ac(poterna_acik, false)
	for ad: String in ["ic_poterna", "yan_kapi_kanat"]:
		if p.has(ad):
			p[ad].ac(false, false)
	govde_gorunur = bool(ayar.get("govde_gorunur", false))
	if not govde_gorunur:
		for b in _govdeler:
			b.remove_meta("wall")
		_govdeler.clear()
	elif _govdeler.is_empty():
		_govde_isaretle()


## Önceki bölümün izi silinir: eklediği düğümler, söndürdüğü ya da eklediği lambalar, gizlediği parçalar, vakit, onarım, top
func sifirla() -> void:
	for k: Node in [self, ova, field, far_gun]:
		for c in k.get_children():
			var ilk: Array = _kendi.get(c.get_instance_id(), [])
			if ilk.is_empty():
				# setin kendi geçicileri (gök make_night'ta yenilenir; uçan gülle, duman) da burada biter
				if not (c is WorldEnvironment or c is SkyBody or c == moon or c.get_script() == Yildiz):
					k.remove_child(c)
					c.queue_free()
				continue
			if ilk[0] != null and c.get("visible") != ilk[0]:
				c.set("visible", ilk[0])
			c.process_mode = ilk[1]
	lights = lights.filter(func(l) -> bool: return is_instance_valid(l) and _lamba.has(l.get_instance_id()))
	for l in lights:
		l.set_meta("base", _lamba[l.get_instance_id()])
	field.bombard = false
	field._flying.clear()      # havadaki gülleler yukarıda silindi
	far_gun.remove_meta("yakin_top")
	gulle_yani(1)
	_flash.light_energy = 0.0
	auto_cover = true
	gun_present(true)
	var perde := far_gun.get_node_or_null("Screen") as Node3D
	if perde:
		perde.rotation.x = 0.0
	if gedik_onarim:
		onarim = 0
		gedik_onarim.set("cit_gecit", Vector2.ZERO)
		gedik_onarim.call("asama", 1)      # kuruluş aşaması
	make_night()


## Görünmez örtücüler (eski setin `_wall` örtücüsünün karşılığı): iç ve dış surun gövdesi. İçeriden bakınca ovadaki ordugâh,
## dışarıdan bakınca şehir yakası çizilmez (eski LandWalls gövdeleri örtücüydü; yeni kesimin gövdeleri değil: peribolosta
## 4600 çizim çağrısı ölçüldü). Görünüş değişmez. Gedik, dekor gedik ve yan dilimdeki Romanos kapısı açık bırakılır.
func _orticuler() -> void:
	var d: Dictionary = sur.d
	var a = sur.a
	var x0 := -float(a.L) * 0.5
	var x1 := float(a.L) * 0.5
	for yn in a.kesim["yan"]:
		x0 = minf(x0, float(yn["x"]) - float(yn["L"]) * 0.5)
		x1 = maxf(x1, float(yn["x"]) + float(yn["L"]) * 0.5)
	var acik: Array = []      # yerel x aralıkları (örtücü yok)
	for g in a.kesim["gedik"]["x"]:
		acik.append([float(g) - IstSurlar.GEDIK_W * 0.5 - 1.0, float(g) + IstSurlar.GEDIK_W * 0.5 + 1.0])
	for yn in a.kesim["yan"]:
		if String(yn["secenek"]) != "SurDilimi":
			acik.append([float(yn["x"]) - 4.5, float(yn["x"]) + 4.5])      # kapı koşusunun kapısı (orta)
	if ic_gecit:
		var gx := float((a.ic_poterna() as Dictionary)["x"])
		acik.append([gx - 1.0, gx + 1.0])      # geçidin içinden öbür yan görünür
	var kok: Node3D = get_node("SurCerceve")
	var o := Node3D.new()
	o.name = "Orticuler"
	kok.add_child(o)
	var yi := float(d["HW"])
	var yo := float(d["OH"])
	var yt: float = a.y_teras()
	for seg in IstSurlar._segs(x0, x1, acik):
		var sa := float(seg[0])
		var sb := float(seg[1])
		if sb - sa >= 2.0:
			Props.occluder(o, Vector3(sb - sa, yi, float(d["T"])), Vector3((sa + sb) * 0.5, yi * 0.5, 0.0))
	# Dış surda poterna boşluğu da kesilir: kapı kanadı ve ardı içeriden çizilmiyor, kapalı kapı açık görünüyordu (36b).
	# Üstündeki duvar (kemerin üstü) örtmeye devam eder.
	var pot := float((a.poterna() as Dictionary)["x"])
	var zo := (float(d["zo0"]) + float(d["zo1"])) * 0.5
	for seg in IstSurlar._segs(x0, x1, acik + [[pot - 1.2, pot + 1.2]]):
		var sa := float(seg[0])
		var sb := float(seg[1])
		if sb - sa >= 2.0:
			Props.occluder(o, Vector3(sb - sa, yo - yt, float(d["OT"])), Vector3((sa + sb) * 0.5, (yo + yt) * 0.5, zo))


## Depo: LandWalls._build_depot'un aynısı, yeni yerinde (SurSet.depo)
func _build_depot() -> void:
	var d := sur.depo() + depo_kaydir
	_depo_fici(d)
	var pile := Props.ball(self, 1.3, d + Vector3(0.4, 0.2, 0.2), Color("5a4630"), Vector3(1.2, 0.6, 1.0), 8)
	pile.create_convex_collision()
	for c in pile.get_children():
		if c is StaticBody3D:
			c.set_meta("ground", true)
			c.set_meta("adim", "soft")      # toprak yığını
	_depo_yigin(d, pile)
	var eski := get_node_or_null("DepoToprak") as MeshInstance3D
	if eski != null:      # (kenarı yere bıçak gibi kesilen düz kubbeydi)
		eski.visible = false
		_toprak_tumsegi(d + Vector3(0.4, 0.0, 0.2))
	_kalas_yigini(d + Vector3(3.8, 0.0, -0.4))
	for b: Array in [[Vector3(2.0, 1.9, 0.76), Vector3(-1.8, 0.95, -0.6)], [Vector3(1.16, 0.45, 1.16), Vector3(2.1, 0.23, 1.2)],
			[Vector3(3.2, 0.82, 0.36), Vector3(3.8, 0.41, -0.38)]]:
		var body := Props.solid(self, b[0], d + b[1], Color.WHITE)
		body.get_child(0).visible = false
	Props.interactable(self, "pile_barrel", Vector3(2.4, 2.0, 1.6), d + Vector3(-1.8, 1.0, -0.4))
	Props.interactable(self, "pile_earth", Vector3(2.4, 1.6, 2.4), d + Vector3(0.9, 0.8, 0.5))
	Props.interactable(self, "pile_plank", Vector3(3.4, 1.2, 1.4), d + Vector3(3.8, 0.6, -0.3))


## Kazıdan çıkan toprak: kürekle atılmış iki tepeli yığın; eteği içbükey ve düzensiz, yere incelerek karışır (zeminin kendi
## malzemesi, köşe renginde taze nemli toprak), üstünde ve dibinde kesekler.
func _toprak_tumsegi(o: Vector3) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = 21
	nz.frequency = 1.0
	var bic := func(x: float, z: float) -> float:
		var a := atan2(z, x)
		var r := Vector2(x / 1.95, z / 1.6).length() / (1.0 + 0.13 * sin(a * 3.0 + 0.7) + 0.08 * sin(a * 5.0 + 2.1))
		var t := clampf(1.0 - r, 0.0, 1.0)
		var h := 0.86 * pow(t, 1.35) * (1.0 + 0.25 * t)
		h += 0.2 * exp(-(pow(x + 0.75, 2.0) + pow(z - 0.35, 2.0)) / 0.16) * smoothstep(0.0, 0.3, t)
		var k := smoothstep(0.0, 0.25, t)
		return h + (nz.get_noise_2d(x * 2.6, z * 2.6) * 0.09 + nz.get_noise_2d(x * 9.0, z * 9.0) * 0.035) * k - 0.05 * (1.0 - smoothstep(0.0, 0.12, t))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var H := 18
	var S := 44
	for h in H + 1:
		var u := float(h) / H * 1.24
		for k in S + 1:
			var a := TAU * k / S
			var x := cos(a) * u * 1.95
			var z := sin(a) * u * 1.6
			var y: float = bic.call(x, z)
			var e := 0.05
			st.set_normal(Vector3(bic.call(x - e, z) - bic.call(x + e, z), 2.0 * e, bic.call(x, z - e) - bic.call(x, z + e)).normalized())
			var c := Color("5e4a35").lerp(Color("7c664a"), clampf(0.45 + 0.9 * nz.get_noise_2d(x * 1.9 + 7.0, z * 1.9), 0.0, 1.0))
			c = c.lerp(Color("85735a"), smoothstep(0.72, 1.1, u)).darkened(0.12 * maxf(0.0, nz.get_noise_2d(x * 7.0, z * 7.0)))
			c.a = 0.02
			st.set_color(c)
			st.add_vertex(Vector3(x, y, z))
	for h in H:
		for k in S:
			var a := h * (S + 1) + k
			var c := a + S + 1
			for q: int in [a, c, c + 1, a, c + 1, a + 1]:
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.name = "Toprak_Depo"
	mi.mesh = st.commit()
	mi.material_override = preload("res://scripts/world/ist/sur_oturtma_ag.gd").etek_malzeme()
	mi.position = o
	mi.set_meta("no_walk", true)
	add_child(mi)
	var rn := RandomNumberGenerator.new()
	rn.seed = 9
	var xf: Array = [[], []]
	var rk: Array = [[], []]
	for i in 54:
		var a := rn.randf() * TAU
		var u := rn.randf_range(0.25, 1.22)
		var x := cos(a) * u * 1.95
		var z := sin(a) * u * 1.6
		var b := rn.randf_range(0.03, 0.1) * (1.25 if u < 0.9 else 0.8)
		(xf[i % 2] as Array).append(Transform3D(Basis.from_euler(Vector3(rn.randf() * TAU, rn.randf() * TAU, 0)) * Basis.from_scale(Vector3(b, b * 0.7, b * 0.85)),
			Vector3(x, maxf(0.0, bic.call(x, z)) + b * 0.1, z)))
		(rk[i % 2] as Array).append(Color("6a543c").lightened(rn.randf() * 0.12).darkened(rn.randf() * 0.2))
	for i in 2:
		Scenery.scatter(mi, Moloz.taslar()[i + 1], xf[i], rk[i], Moloz.tas_mat()).set_meta("no_walk", true)


## Kalas yığını (deponun sağı): tek tek kalaslar, boyları/genişlikleri/renkleri farklı, kenarları pahlı (kesit sekizgen),
## sıralar arasında enine takozlar, üstte yamuk duran ve yığına yaslanmış birkaç kalas. Eskiden altı eşit Props.box üst üste:
## karede tek bir kutu gibi duruyordu (tasima3 c0 an_06). Çarpışma ve etkileşim kutusu aynı (pile_plank; görünmez katı).
func _kalas_yigini(o: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2904
	var ag = KULE.Ag.new()
	var y := 0.0
	for sira in 6:
		if sira % 2 == 0:
			# takozlar (enine, iki sırada bir; en alttakiler zemine)
			for tx: float in [-1.25, 0.0, 1.2]:
				_kalas(ag, o + Vector3(tx + rng.randf_range(-0.1, 0.1), y + 0.03, 0.0), Vector3(0, PI * 0.5 + rng.randf_range(-0.18, 0.18), 0),
					Vector3(0.42, 0.06, 0.08), Color(0.74, 0.66, 0.56))
			y += 0.06
		var kal := rng.randf_range(0.055, 0.07)
		var boy := rng.randf_range(2.7, 3.35)
		if sira == 5:
			boy = 2.2                                     # üstte kısa (kırık) kalas
		_kalas(ag, o + Vector3(rng.randf_range(-0.22, 0.22), y + kal * 0.5, rng.randf_range(-0.03, 0.03)),
			Vector3(rng.randf_range(-0.012, 0.012), rng.randf_range(-0.05, 0.05), rng.randf_range(-0.01, 0.01)),
			Vector3(boy, kal, rng.randf_range(0.25, 0.3)), Color(1, 1, 1).darkened(rng.randf_range(0.0, 0.28)))
		y += kal + 0.004
	# üstte yamuk duran bir kalas; yığının ucunda yere bırakılmış bir kalas (ikisi de oturuyor)
	_kalas(ag, o + Vector3(0.35, y + 0.03, 0.02), Vector3(0.0, 0.22, 0.0), Vector3(2.6, 0.055, 0.22), Color(0.92, 0.88, 0.82))
	_kalas(ag, o + Vector3(2.6, 0.03, 0.15), Vector3(0.0, 0.5, 0.0), Vector3(2.1, 0.06, 0.24), Color(0.8, 0.74, 0.66))
	ag.mesh_ekle(self, Props.mat(Color("8a6440"), 0.0, false, "wood"), "Ahsap_KalasYigini")


## Tek kalas: merkez c, dönüş rot (Euler), boyut (boy x, kalınlık y, en z); kesit sekizgen (kenarlar pahlı), uçlar kapalı.
static func _kalas(ag, c: Vector3, rot: Vector3, b: Vector3, col: Color) -> void:
	var bas := Basis.from_euler(rot)
	var hy := b.y * 0.5
	var hz := b.z * 0.5
	var p := minf(hy, hz) * 0.45            # pah
	var kesit := [Vector2(-hz + p, -hy), Vector2(hz - p, -hy), Vector2(hz, -hy + p), Vector2(hz, hy - p),
		Vector2(hz - p, hy), Vector2(-hz + p, hy), Vector2(-hz, hy - p), Vector2(-hz, -hy + p)]
	var hx := b.x * 0.5
	var uc0: Array = []
	var uc1: Array = []
	for v: Vector2 in kesit:
		uc0.append(c + bas * Vector3(-hx, v.y, v.x))
		uc1.append(c + bas * Vector3(hx + (v.y * 0.0), v.y, v.x))
	for i in 8:
		var j := (i + 1) % 8
		var m: Vector2 = ((kesit[i] as Vector2) + (kesit[j] as Vector2)) * 0.5
		var nrm := bas * Vector3(0, m.y, m.x).normalized()
		ag.quad(uc0[i], uc0[j], uc1[j], uc1[i], nrm, col)
	for i in range(1, 7):
		ag.tri(uc0[0], uc0[i], uc0[i + 1], bas * Vector3.LEFT, col.darkened(0.15))
		ag.tri(uc1[0], uc1[i], uc1[i + 1], bas * Vector3.RIGHT, col.darkened(0.15))


## Siper modeli (seri/siper, genişlik 2,4 m'ye ölçek 2,45): panel orta yüksekliği katı kutunun ortasında (z 1,0); boy kutunun
## 2,2 m'sine (model 1,94 m → ×1,16). Panel geriye 12° yatık (model köşelerinden: alt ön kenar x +0,21, tepe +0,03 / 0,79 boy).
const SIPER_YATIK := 12.0
const SIPER_MODEL_Z := 0.72
const SIPER_BOY_K := 1.16


## Gedikte: teslim alanı, tekerlekli siperler (LandWalls._build_breach'teki modelin aynısı), gediğin iki yanında meşale.
## Gediğin kendisi (moloz, kırık kenar, 4 aşama) kesimin GedikOnarim parçasıdır.
func _build_breach_set() -> void:
	var b := sur.gedik()
	var on := sur.gedik_onu()
	Props.interactable(self, "breach", Vector3(sur.gedik_en(), 3.0, 3.0), Vector3(0, 1.5, on.z + 1.4))
	for m: Vector3 in sur.siperler():
		var mn := Node3D.new()
		mn.position = m
		mn.add_to_group("mantlet")
		add_child(mn)
		# W19 #31: dokusuz kalas kutuları ve 10 yüzlü tekerlekler (26 şeritlerinde "turuncu düz prizma kümesi", KUTU) yerine onaylı
		# Bizans siperi modeli (üç haçlı panel + arka destekler; ön yüz modelin +x'i, panel geriye ~12° yatık). Katı kutu aynı ölçüde
		# kalır, görünmez ve panele yaslanır (ok/taş panelin yüzüne saplansın, havada kalmasın); destekler kutunun arkasında.
		if GModel.acik() and GModel.var_mi("siper"):
			var sk := Props.solid(mn, Vector3(2.4, 2.2, 0.2), Vector3(0, 1.3, 1.0), C_WOOD.darkened(0.35), Vector3(-SIPER_YATIK, 0, 0))
			sk.set_meta("no_climb", true)
			# Görünmez katı kutu panelin görüş vekili: görüş denetimi (VISAUDIT hidden, canlı portre) paneli bununla sınar
			sk.set_meta("facade", true)
			for c in sk.get_children():
				if c is MeshInstance3D:
					(c as MeshInstance3D).visible = false
			var sm := GModel.koy(mn, "siper", Vector3(0, 0, SIPER_MODEL_Z), 0.0, {"on": "+x", "yaw": 180.0, "uyum": "ayak", "ayak": Vector2(2.4, 2.0),
				"ton": Color(0.6, 0.6, 0.58), "doygunluk": 0.42})      # meşale yanında parlak kırmızı-turuncu plastik gibiydi: havada bozarmış meşe
			if sm != null:
				sm.scale = Vector3(1.0, SIPER_BOY_K, 1.0)
				# Model tek ağ: kutusu panelden öne (şehre) 1 m uzanan ince desteklerin boşluğunu da kapsar; kutu testi (meshhidden)
				# siperin yanında, desteklerin hizasında duran Giustiniani'yi (26 D0_G_ARROWS) "panelin arkasında" sayıyordu, karede
				# tamamen görünüyor. Birleşik eşya ağı gibi kutu testinden çıkar; panelin kendisi yukarıdaki vekil katıyla (fizik ışını)
				# sınanır, ince destekler denetimin kendi kuralıyla (ince direk bir yüzü örtemez) zaten sayılmaz.
				for mi in sm.find_children("*", "MeshInstance3D", true, false):
					(mi as Node).get_parent().set_meta("dressing", true)
					for si in ((mi as MeshInstance3D).mesh.get_surface_count() if (mi as MeshInstance3D).mesh else 0):
						var bm := (mi as MeshInstance3D).get_active_material(si) as BaseMaterial3D      # GModel'in bu tona özel kopyası
						if bm:
							bm.roughness = 1.0
							bm.metallic = 0.0
							bm.metallic_specular = 0.12
				continue
			sk.free()
		var sh := Props.solid(mn, Vector3(2.4, 2.2, 0.2), Vector3(0, 1.3, 1.0), C_WOOD.darkened(0.35))
		sh.set_meta("no_climb", true)
		for k in 8:
			Props.box(mn, Vector3(0.27, 2.3 + (k % 3) * 0.08, 0.08), Vector3(-1.05 + k * 0.3, 1.3 + (k % 3) * 0.04, 1.12), C_WOOD.darkened(0.1 + (k % 2) * 0.12))
		for y: float in [0.6, 2.0]:
			Props.box(mn, Vector3(2.5, 0.14, 0.1), Vector3(0, y, 1.2), Color("4a3422"))
		for sx: float in [-0.8, 0.8]:
			Props.box(mn, Vector3(0.1, 2.0, 0.1), Vector3(sx, 1.0, 0.45), Color("4a3422"), Vector3(-28, 0, 0))
			Props.cyl(mn, 0.32, 0.12, Vector3(sx * 1.25, 0.32, 1.0), Color("3a2a1c"), Vector3(0, 0, 90), 10)
	for sx: float in [-1.0, 1.0]:
		lights.append(Night.torch(self, Vector3(sx * 6.6, 0, on.z - 1.2), 2.4))
	# Dış surun iç yüzü boyunca peribolosu aydınlatan meşaleler (eski setin kule dibindekileri gibi; sur dibi eteğinin önünde)
	for x: float in [-26.0, 20.0]:
		lights.append(Night.torch(self, Vector3(x, 0, sur.peribolos().end.y - 0.2), 2.2))


## Ova: SiegeField, eski ova koordinatında kurulur, ova düğümüyle yeni ovaya iner. Sur uzantısı/şehir kurulmaz.
func _build_field() -> void:
	ova = Node3D.new()
	ova.name = "Ova"
	ova.position = sur.ova_ofs()
	add_child(ova)
	field = SiegeField.new()
	field.near_works = near_works and not assault_mode
	field.assault = assault_mode
	field.lite = lite
	field.gun_gate = gun_gate
	field.world = false
	field.sur_yeni = true
	field.keep = [Rect2(-8.0, 104.0, 34.0, 30.0)] + field_keep
	field.open = [Rect2(-36.0, 17.0, 72.0, 66.0)]
	ova.add_child(field)
	field.build()
	far_gun = _great_gun_model()
	_flash = OmniLight3D.new()
	_flash.position = CANNON + Vector3(0, 1.0, -6.0)
	_flash.light_color = Color("ffb060")
	_flash.light_energy = 0.0
	_flash.omni_range = 60.0
	add_child(_flash)
	# büyük top ve parlaması: CANNON eski ova koordinatıdır, ova kaydırmasıyla yeni ovaya (sette doğrudan: bölümler
	# gun.position'ı bölüm çerçevesinde kullanır, 20o)
	far_gun.position += sur.ova_ofs()
	_flash.position += sur.ova_ofs()


## LandWalls.fire_flash'in aynısı; namlu ağzı ova düğümünde (yeni ovada)
func fire_flash() -> void:
	if auto_cover and is_inside_tree() and get_tree().get_nodes_in_group("battle_extras").any(func(b): return b.get("side") == "byz"):
		preload("res://scripts/level/battle_extras.gd").cover_briefly(get_tree().current_scene, 3.5)
	_flash.light_energy = 16.0
	create_tween().tween_property(_flash, "light_energy", 0.0, 0.6)
	Fx.edge(Color("fff4dc"), 0.55, 0.4)
	Audio.duck(-10.0, 1.2)
	Vfx.gun_blast(self, sur.top() + Vector3(0, 1.5, -6.0), 1.6, sur.gedik() + Vector3(0, 14.0, 30.0), is_day)
	var screen := far_gun.get_node_or_null("Screen") as Node3D if far_gun else null
	if screen:
		if screen.rotation.x < deg_to_rad(60.0):
			screen.rotation.x = deg_to_rad(78.0)
		var tw := screen.create_tween()
		tw.tween_interval(2.5)
		tw.tween_property(screen, "rotation:x", 0.0, 1.6).set_trans(Tween.TRANS_SINE)


## Kazık çitte geçit (gediğin ortasına göre x aralığı): yük taşıyan oyuncunun yolu çitin ortasından geçer. set_repair'den önce
## verilir; verilmezse çit boydan boya kapalı (öteki bölümler). Yeni bölüme devredilince sıfırlanır (sifirla).
func cit_gecidi(ara: Vector2) -> void:
	if gedik_onarim:
		gedik_onarim.set("cit_gecit", ara)
		if int(gedik_onarim.get("asama_n")) >= 4:
			gedik_onarim.call("asama", int(gedik_onarim.get("asama_n")))


## Oyunun 10'luk onarım sayacı → 4 görsel aşama. Sıçrama, sayacın değiştiği anda (oyuncu yükü bıraktığında) olur.
func set_repair(n: int) -> void:
	onarim = n
	if gedik_onarim and gedik_onarim.has_method("asama"):
		var k := SurSet.asama_of(n)
		var once := int(gedik_onarim.get("asama_n"))
		if once != k:
			gedik_onarim.call("asama", k)
			if k > once:
				_kutudan_cikar()


## Aşama yükselince kurulan toprak setin / kazık çitin kutusunun içinde kalan düellocu (dövüşten sonra gedikte nefeslenen
## dost, yerde yatan ceset) kutunun şehir yanına alınır. Bölüm 20 =late: dost düellocu aşama 2'nin açık molozunda duruyordu,
## şafakta sayaç 5 → 10 sıçrayınca aşama 4'ün toprak seti onun üstüne kuruluyordu (VISAUDIT insolid … Toprak_GedikSet_Carp;
## docs/_kanit_ist2_tasima3/rapor.md §1). Oyunda da aynı: hücumdan sonra getirilen yük seti, gedikte duran dostun üstüne kurar.
func _kutudan_cikar() -> void:
	if not is_inside_tree() or not gedik_onarim.has_method("kati_kutular"):
		return
	var kutular: Array = gedik_onarim.call("kati_kutular")
	if kutular.is_empty():
		return
	var icinde := func(p: Vector3, pay: float) -> bool:
		for k: AABB in kutular:
			if p.x > k.position.x - pay and p.x < k.end.x + pay and p.z > k.position.z - pay and p.z < k.end.z + pay \
					and p.y > k.position.y - 1.9 and p.y < k.end.y:
				return true
		return false
	var n_tas := 0
	# HIZ 44: bütün sahne ağacı taranmaz (iki tarama, yük bırakılan karede 130-175 ms): gruplar da ağaç sırasındadır
	var sahne := get_tree().current_scene
	for n in get_tree().get_nodes_in_group("duellolar"):
		var d: Duelist = n as Duelist if is_instance_valid(n) else null
		if d == null or not is_instance_valid(d) or d.is_queued_for_deletion() or not d.is_visible_in_tree() or not sahne.is_ancestor_of(d):
			continue
		var p := d.global_position
		if not icinde.call(p, 0.3):
			continue
		var kz := INF
		for k: AABB in kutular:
			if p.x > k.position.x - 0.3 and p.x < k.end.x + 0.3:
				kz = minf(kz, k.position.z)
		var yer := Vector3.INF
		for dz: float in [0.45, 1.05, 1.65, 2.25, 2.85]:
			for dx: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
				var to := Vector3(p.x + dx, p.y, kz - dz)
				var gy := Unclip.floor_y(d, to, 1.6, 2.5)
				if is_nan(gy):
					continue
				to.y = gy
				if icinde.call(to, 0.3) or Unclip.in_solid(d, to, 0.18) or Unclip.crowded(d, to, 0.35):
					continue
				yer = to
				break
			if yer != Vector3.INF:
				break
		if yer == Vector3.INF:
			continue
		d.global_position = yer
		d.set("_dodge_to", Vector3.INF)
		n_tas += 1
	# Onarım taşıyıcıları (WallFight ekibi, Person) da: teslim yerinde duranın üstüne kazık çiti kuruluyordu (20 =late,
	# VISAUDIT insolid Ahsap_GedikCit_Carp). Şeritlerini WallFight yönettiği için yer değiştirme orada (katidan_cikar).
	var n_ekip := 0
	for wf in get_tree().get_nodes_in_group("garrison"):
		if wf is WallFight and sahne.is_ancestor_of(wf) and wf.has_method("katidan_cikar"):
			n_ekip += int(wf.call("katidan_cikar", kutular))
	if GameState.autotest and n_tas + n_ekip > 0:
		print("GEDIKBOSALT asama=%d tasindi=%d ekip=%d" % [int(gedik_onarim.get("asama_n")), n_tas, n_ekip])


## Eski setin "sağlam" (28o) ve dolgu (26o) seçenekleri bu sahnede yok: bölüm taşınırken ayrıca bağlanır.
## TAŞIMA-8 (karar 11-A): iç kapı Romanos'ta. romanos_kanat ile kurulduysa yan dilimin kanatları açılır (1,6 sn).
func open_inner_gate() -> void:
	var kn: Node = kesim.get("parca", {}).get("yan_kapi_kanat")
	if kn == null:
		push_warning("SurSetSahne: iç kapı Mesoteikhion kesiminde yok (karar 11: Romanos; romanos_kanat verilmedi)")
		return
	kn.call("ac", true, true)


## TAŞIMA-8: iç poternanın kanadı (Bölüm 26, 3. dalga). Kurulmadıysa bir şey yapmaz.
func ic_poterna_ac(acik := true, anim := true) -> void:
	var ip: Node = kesim.get("parca", {}).get("ic_poterna")
	if ip:
		ip.call("ac", acik, anim)


## Test ölçümü (yalnız autotest): sahnenin doğrudan çocuğu olan bütün düellocuların (yaşayan, ölü, gizlenmiş) zemine göre en
## derin yeri; bölüm sonunda `ozet()` → "CESET4 …" satırı. Zemin: SurSet.zemin_y (peribolos, moloz, teras, hendek, ova).
## Eşik 2 m (görev: "ceset y'si zeminin 2 m altına inmesin").
class CesetSayac extends Node:
	var sur: SurSet
	var _t := 0.0
	var _derin := {}         # instance_id → en derin (y − zemin)
	var _yer := {}

	var sonda := OS.get_cmdline_user_args().has("--sonda4")    # düellocuların yeri saniyede bir (SONDA4 satırı)
	var _st := 0.0
	var _saat := 0.0

	func _process(delta: float) -> void:
		_saat += delta
		if sonda:
			_st -= delta
			if _st <= 0.0:
				_st = 1.0
				var pl = get_parent().get("player")
				var sat := "SONDA4 t=%.1f oyuncu=%s" % [_saat, (pl as Node3D).global_position if pl is Node3D else Vector3.INF]
				for c in get_parent().get_children():
					if c is Duelist and (c as Node3D).visible:
						var dd := c as Duelist
						sat += " | tk=%d st=%d yol=%d p=%s" % [dd.team, dd.state, dd.path.size(), dd.global_position.snapped(Vector3.ONE * 0.1)]
				print(sat)
		_t -= delta
		if _t > 0.0:
			return
		_t = 0.2
		for c in get_parent().get_children():
			if not (c is Duelist):
				continue
			var p := (c as Node3D).global_position
			var dy := p.y - sur.zemin_y(p.x, p.z)
			var id := c.get_instance_id()
			if not _derin.has(id) or dy < float(_derin[id]):
				_derin[id] = dy
				_yer[id] = p

	func ozet(etiket: String) -> String:
		var dusen := 0
		var en := 0.0
		var en_yer := Vector3.ZERO
		for id in _derin:
			if float(_derin[id]) < -2.0:
				dusen += 1
			if float(_derin[id]) < en:
				en = _derin[id]
				en_yer = _yer[id]
		return "CESET4 %s n=%d dusen=%d en_derin=%.1f yer=%s" % [etiket, _derin.size(), dusen, en, en_yer]


static func ceset_sayac(sahne: Node, s: SurSet) -> CesetSayac:
	var cs := CesetSayac.new()
	cs.sur = s
	cs.name = "CesetSayac"
	sahne.add_child(cs)
	return cs

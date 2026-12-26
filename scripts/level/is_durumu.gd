extends Node
## İŞ = DÜNYA = SONUÇ (sahibi, 26 Aralık: "aslında açıldı ama hala fıçı çekiyoruz çok saçma", "mantıklar hiç yok").
## Bölümün bir işini (kazık çak, yolu aç, dalgayı karşıla) dünyaya bağlar. Dört soruyu tek yerde tutar:
##   1. İş başlarken dünya nasıl?  "kur": kapalı yolu, boş kazığı, yanan yeri kurar (gözle görülür)
##   2. Bitti mi?                  sayaca değil dünyaya sorulur, her karede: dünya bitmiş gösterince iş O AN biter (kim yaptıysa)
##   3. Kaç tane oldu?             gerçek nesneler sayılır ("nesneler" + "oldu" ya da "say")
##   4. Oyuncu boş durursa?        "kademeler": sırayla, gözle görülen sonuç (dost seslenir → hat geriler → dost düşer)
##
##   const IsDurumu := preload("res://scripts/level/is_durumu.gd")
##   var isi := IsDurumu.tak(self, {"ad": "kazik", "nesneler": _holes, "oldu": func(h): return h.has_meta("dolu"),
##       "yaz": func(n, k): hud.set_objective(tr("UI_OBJ28O_STAKES") % [n, k], yer()),
##       "iz": func(): return [carrying], "yer": func(): return hedef_noktasi(),
##       "kademeler": [[14.0, func(): IsDurumu.seslen([urban], player)], [30.0, func(): _azap_caksin()]], "tekrar": 16.0})
##   await isi.bekle()
##
## opts (hepsi isteğe bağlı):
##   "ad"        günlükte görünen ad
##   "kur"       Callable(): başlangıç hâli, hemen çağrılır
##   "nesneler"  Array: işin gerçek nesneleri; "oldu": Callable(nesne) -> bool (yoksa nesnede "oldu" metası)
##   "say"       Callable() -> int: nesne listesi yerine doğrudan dünyadan sayı
##   "gerek"     kaç tanesi yeter (yoksa hepsi)
##   "bitti"     Callable() -> bool: dünya bitti mi (yoksa sayı >= gerek)
##   "yaz"       Callable(sayi, gerek): hedef yazısı; yalnız sayı değişince ve başta çağrılır
##   "iz"        Callable() -> değer: oyuncunun emeği (elindeki yük, vurduğu darbe). Değişince boş süresi sıfırlanır.
##               Verilmezse sayının artması emektir
##   "yer"       Callable() -> Vector3 (ya da null): işin yeri. Oyuncu ona yaklaşıyorsa boş durmuyordur
##   "kademeler" [[sn, Callable], ...]: oyuncu o kadar sn emek vermeyince sırayla, birer kez; "tekrar": son kademe kaç
##               sn'de bir yinelenir (0: yinelenmez)
##   "yuklu"     Callable() -> bool: elinde yükle yürüyen iş yapıyordur, boş süresi yarı hızla akar (26'daki kural)
##   "toparlan"  Callable(): kademe görüldükten sonra oyuncu işe dönünce (hat toparlanır)
##   "canli"     Callable() -> bool: süre şimdi aksın mı (yoksa: oyuncu serbest, ayakta, ekran açık)
##   "erken"     Callable(): dünyayı oyuncusuz bitirir; yalnız deneme botu çağırır (kurcala --kip=erken)
## Sonuç eşiğini, canı, hasarı bu düğüm DEĞİŞTİRMEZ: yalnız boş durmanın dünyada görünmesini sağlar.

const PATH := "res://scripts/level/is_durumu.gd"
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")

signal degisti(sayi: int, gerek: int)
signal kademe(i: int)
signal tamam

var ad := "is"
var nesneler: Array = []
var gerek := -1
var tekrar := 0.0
var kademeler: Array = []
var oyuncu: Player
var hud: Hud
## Okunur: bölüm ve deneme botu bakar
var bitti := false
var bos_t := 0.0               # son emekten bu yana (sn)
var bos_top := 0.0             # işin tamamında emeksiz geçen (sn)
var emek := 0                  # oyuncu kaç kez emek verdi (0: hiç katılmadı)
var son_kademe := -1           # şu an görülen en ileri kademe

var _oldu := Callable()
var _say := Callable()
var _bitti := Callable()
var _yaz := Callable()
var _iz := Callable()
var _yer := Callable()
var _canli := Callable()
var _yuklu := Callable()
var _toparlan := Callable()
var _erken := Callable()
var _sayi := -1
var _son_iz: Variant = null
var _iz_var := false
var _yakin := INF              # işin yerine bu boşlukta en çok ne kadar yaklaşıldı
var _k := 0
var _sonraki := INF


static func tak(bolum: Node, opts := {}) -> Node:
	var n: Node = load(PATH).new()
	n.name = "IsDurumu_%s" % str(opts.get("ad", "is"))
	n.call("_oku", bolum, opts)
	bolum.add_child(n)
	return n


func _oku(bolum: Node, o: Dictionary) -> void:
	ad = str(o.get("ad", "is"))
	nesneler = o.get("nesneler", [])
	gerek = int(o.get("gerek", nesneler.size() if not nesneler.is_empty() else -1))
	tekrar = float(o.get("tekrar", 0.0))
	kademeler = o.get("kademeler", [])
	oyuncu = o.get("oyuncu", bolum.get("player"))
	hud = o.get("hud", bolum.get("hud"))
	_oldu = o.get("oldu", Callable())
	_say = o.get("say", Callable())
	_bitti = o.get("bitti", Callable())
	_yaz = o.get("yaz", Callable())
	_iz = o.get("iz", Callable())
	_yer = o.get("yer", Callable())
	_canli = o.get("canli", Callable())
	_yuklu = o.get("yuklu", Callable())
	_toparlan = o.get("toparlan", Callable())
	_erken = o.get("erken", Callable())
	var kur: Callable = o.get("kur", Callable())
	if kur.is_valid():
		kur.call()


func _ready() -> void:
	add_to_group("is_durumu")
	_adim(0.0)


func _process(delta: float) -> void:
	_adim(delta)


## Şu an dünyada kaç tanesi olmuş
func sayi() -> int:
	if _say.is_valid():
		return int(_say.call())
	var n := 0
	for x in nesneler:
		if is_instance_valid(x) and (bool(_oldu.call(x)) if _oldu.is_valid() else (x as Object).has_meta("oldu")):
			n += 1
	return n


func _dunya_bitti() -> bool:
	if _bitti.is_valid():
		return bool(_bitti.call())
	return gerek >= 0 and _sayi >= gerek


## İş bitene dek bekler (zaten bittiyse hemen döner)
func bekle() -> void:
	if not bitti:
		await tamam


## Bölüm işi kendisi kapatır (süre doldu, sahne değişti): sonuç söylenmez, kademeler susar
func dur() -> void:
	bitti = true
	set_process(false)
	queue_free()


## Oyuncu dünyayı değiştirdi ama "iz" bunu göremiyor (ör. bir ses, bir seçim): boş süresini elle sıfırlar
func emek_ver() -> void:
	emek += 1
	bos_t = 0.0
	_yakin = INF
	_k = 0
	_sonraki = INF
	if son_kademe >= 0:
		son_kademe = -1
		if _toparlan.is_valid():
			_toparlan.call()


## Deneme botu: işi oyuncu olmadan bitirir. Döner: bölüm bunu tanımlamış mı
func erken_bitir() -> bool:
	if not _erken.is_valid():
		return false
	_erken.call()
	return true


func _adim(delta: float) -> void:
	if bitti:
		return
	var s := sayi()
	if s != _sayi:
		var ilk := _sayi < 0
		var artti := s > _sayi
		_sayi = s
		if _yaz.is_valid():
			_yaz.call(s, gerek)
		degisti.emit(s, gerek)
		if artti and not ilk and not _iz.is_valid():
			emek_ver()
	if _dunya_bitti():
		bitti = true
		set_process(false)
		tamam.emit()
		queue_free.call_deferred()
		return
	if _iz.is_valid():
		var z: Variant = _iz.call()
		if _iz_var and z != _son_iz:
			emek_ver()
		_son_iz = z
		_iz_var = true
	if delta <= 0.0 or not _sure_aksin():
		return
	if _yaklasiyor() and _k == 0:
		bos_t = 0.0
		return
	bos_t += delta * (0.5 if _yuklu.is_valid() and bool(_yuklu.call()) else 1.0)
	bos_top += delta
	if _k < kademeler.size() and bos_t >= float(kademeler[_k][0]):
		_kademe(_k)
		_k += 1
		_sonraki = bos_t + tekrar if tekrar > 0.0 else INF
	elif _k >= kademeler.size() and not kademeler.is_empty() and bos_t >= _sonraki:
		_sonraki = bos_t + tekrar
		_kademe(kademeler.size() - 1)


func _kademe(i: int) -> void:
	son_kademe = i
	print("ISDURUMU %s kademe=%d bos=%.0f sayi=%d/%d" % [ad, i, bos_t, _sayi, gerek])
	(kademeler[i][1] as Callable).call()
	kademe.emit(i)


func _sure_aksin() -> bool:
	if _canli.is_valid():
		return bool(_canli.call())
	if not is_instance_valid(oyuncu):
		return true
	return not oyuncu.frozen and not oyuncu.is_down and not (is_instance_valid(hud) and (hud.is_faded() or hud.is_choosing()))


## Oyuncu işin yerine gidiyor mu: bu boşluktaki en yakın hâlinden yarım metre daha yaklaştı mı
func _yaklasiyor() -> bool:
	if not _yer.is_valid() or not is_instance_valid(oyuncu):
		return false
	var y: Variant = _yer.call()
	if not y is Vector3 or y == Vector3.INF:
		return false
	var d := oyuncu.global_position.distance_to(y)
	if d < _yakin - 0.5:
		var ilk := _yakin == INF
		_yakin = d
		return not ilk
	return false


# ------------------------------------------------------------------ hazır sonuçlar (kademelerde kullanılır)

## Şu an seslenebilecek, görünen kişiler; oyuncuya yakından uzağa
static func yakindan(kisiler: Array, p: Player) -> Array:
	var iyi := kisiler.filter(func(k: Variant) -> bool:
		return is_instance_valid(k) and k is Node3D and (k as Node3D).is_inside_tree() and (k as Node3D).is_visible_in_tree() \
			and not k.has_meta("corpse") and not k.has_meta("yarali") and not k.has_meta("gun_down"))
	iyi.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(p.global_position) < b.global_position.distance_squared_to(p.global_position))
	return iyi


## Dost seslenir: en yakındaki oyuncuya döner, eliyle gel eder, bağırır (var olan nida sesi; yeni söz yok)
static func seslen(kisiler: Array, p: Player, ses := "heave_shout", db := -3.0) -> Node3D:
	var y := yakindan(kisiler, p)
	if y.is_empty():
		return null
	var k: Node3D = y[0]
	Audio.sfx_at(ses, k, db, randf_range(0.95, 1.08))
	var r := k.get("rig") as Rig
	if r != null and r.lock == 0 and k.has_method("emote"):
		if "look_target" in k:
			var once: Variant = k.get("look_target")
			k.set("look_target", p)
			k.get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
				if is_instance_valid(k) and k.get("look_target") == p:
					k.set("look_target", once if once == null or is_instance_valid(once) else null))
		k.call("emote", "wave")
	return k


## Bir dost vurulup düşer, yanındaki onu geriye çeker (DostTepki). En çok "kalan" kişi ayakta kalana dek
static func dusur(kisiler: Array, p: Player, geri := Vector3(0, 0, 1), kalan := 1) -> Node3D:
	var y := yakindan(kisiler, p).filter(func(k: Node3D) -> bool: return k.get("rig") != null and (k.get("rig") as Rig).lock == 0)
	if y.size() <= kalan:
		return null
	# Oyuncunun gördüğü biri (yoksa en yakını)
	var k: Node3D = y[0]
	for a: Node3D in y:
		if p.camera != null and p.camera.is_position_in_frustum(a.global_position + Vector3(0, 1.2, 0)):
			k = a
			break
	var d := k.get_node_or_null("DostTepki")
	if d == null:
		d = DostTepki.tak(k, p, {"vurulabilir": true, "geri": geri})
	d.call("vurul")
	return k


## Hat geriler: herkes "yon" yönünde m metre geri yürür, yüzü yine "bak" noktasında. zemin: Callable(x, z) -> y
static func geri_cek(kisiler: Array, yon: Vector3, m: float, zemin: Callable, bak: Vector3) -> void:
	for i in kisiler.size():
		var k: Variant = kisiler[i]
		if not is_instance_valid(k) or not (k as Node3D).is_visible_in_tree() or k.has_meta("yarali"):
			continue
		var h := (k as Node3D).global_position + yon.normalized() * m
		Stage.walk_on_ground(k, h, zemin, 1.7 + 0.15 * (i % 3), bak)

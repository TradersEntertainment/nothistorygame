extends Node3D
## İKİ KİŞİLİK TAŞIMA: yük, önden arkaya uzanan iki sırıklı bir çerçeveye bağlı (tahtırevan); biri önde, biri arkada, ikisi de iki eliyle
## iki sırığı tutar. Üstünde biri ayakta durabilir: dört tutuş yeri var, yük ne öne ne yana devrilir. (Eskiden yanlardaki iki kişi
## yükün altından geçen TEK sırığı birer elle tutuyordu; üstündeki gerçekte öne arkaya devrilirdi.)
## Kurulum: var t := IkiKisiTasi.kur(yuk, [kisi1, kisi2]); await t.kaldir(); … yük düğümü yürütülür … ; t.indir()      (yükün +Z'si gidilen yön)
##   Yükü yürüten, yüksekliğine "yuksek"i ekler (kaldırınca 0'dan çıkar; ne kadar kalkacağı taşıyanların kol boyundan ölçülür) ve bas() çağırır. Kişiler yüke bağlanmaz, yanında kendi ayaklarıyla yürür (bağlanınca oyun yürüdüklerini görmüyor, ayakları yükle havaya kalkıyordu). tut(true): yerindeyken yalnız asılır (sökmeye uğraşma), tut(false): bırakır.
## Ayarlar: AYAR tablosu.

const Ik := preload("res://scripts/level/el_ik.gd")
const AYAR := {
	"boy": 2.44, "kalin": 0.024,      # sırık (m): ucu elden biraz taşar
	"alt": 0.40, "z": 0.0,            # çerçevenin yükü tuttuğu yükseklik ve ortası (yükün yereli)
	"kisi": 1.02, "el": 0.28,         # kişinin ortadan uzaklığı (ön ve arka); sırıkların yarı arası: eller kalçanın iki yanında
	"kusak": 0.245, "ayak": 0.19,     # iki sırığı bağlayan ara çubukların ortadan uzaklığı; yükün bacakları (ip oradan bağlı)
	"yetis": 2.2, "kalkis": 0.45, "kalk_sn": 0.8,   # yük yerden bu kadar kalkar (ayakta duranın kolu dümdüz inince sırığa varsın): kişiler o kadar aşağıda basar
	"binen": Vector3(0, 0.0, 0.02),    # oturan kişinin yeri (yükün yereli)
	"egil": "crouch", "egil_sn": 0.6, # sırığı tutarken ve bırakırken kişinin duruşu (Person.set_activity; "": ayakta)
	"adim": 0.62,                     # yük altında adım boyu çarpanı: ağır yükte kısa, sık basılır (uzun hamleyle koşar gibiydiler)
	"hiz": 1.9, "yer_sn": 4.0,        # yerlerine yürüyüşleri: varınca başlar, en çok bu kadar beklenir
	"renk": Color("6a4d32"), "demir": Color("3a3b3e"), "ip": Color("b39a6a"),
}

var a := {}
var yuk: Node3D
var kisiler: Array = []
var _bagli := false                  # yükün iki ucunda, onunla yürüyorlar
var _zemin := Callable()
var _s: Node3D                        # çerçeve (iki sırık, iki ara çubuk)
var _w := 0.0
var _tut := false
var _yanda := [1.0, -1.0]             # 1: önde (+Z), -1: arkada
var yuksek := 0.0                     # yükün o anki kalkışı (m)
var binen: Node3D                     # yükün üstündeki kişi: kalkmadan önce oturur, yer değişince doğrulur (ayakta taşınan devrilir)
var _binen_y := Vector3.ZERO
const AVUC := Vector2(0.085, 0.03)    # bilekten sırığa: aşağı, avucun baktığı yana (m)
const PARMAK := [1.15, 1.25, 0.8]     # sırığı saran parmağın bükümü (radyan)


static func kur(p_yuk: Node3D, p_kisiler: Array, ayar := {}) -> Node3D:
	var n := (load("res://scripts/level/iki_kisi_tasi.gd") as GDScript).new() as Node3D
	n.name = "IkiKisiTasi"
	n.a = AYAR.merged(ayar, true)
	n.yuk = p_yuk
	n.kisiler = p_kisiler
	p_yuk.add_child(n)
	n._sirik()
	return n


## Boştayken yükün ayaklarının çevresinde, yerde yatar
func _sirik() -> void:
	_s = Node3D.new()
	add_child(_s)
	var b := float(a["boy"])
	var r := float(a["kalin"])
	var x := float(a["el"])
	for yan: float in [-1.0, 1.0]:
		Props.cyl(_s, r, b, Vector3(x * yan, 0, 0), a["renk"], Vector3(90, 0, 0), 10, r * 0.9)
		for uc: float in [-1.0, 1.0]:
			Props.cyl(_s, r * 1.12, 0.05, Vector3(x * yan, 0, (b * 0.5 - 0.04) * uc), a["demir"], Vector3(90, 0, 0), 10)
			Props.cyl(_s, r * 1.5, 0.07, Vector3(x * yan, 0, float(a["kusak"]) * uc), a["ip"], Vector3(90, 0, 0), 10)      # sırık ile ara çubuğun bağı
			Props.cyl(_s, r * 1.35, 0.08, Vector3(float(a["ayak"]) * yan, 0, float(a["kusak"]) * uc), a["ip"], Vector3(0, 0, 90), 10)      # ara çubuk ile yükün bacağının bağı
	for uc: float in [-1.0, 1.0]:
		Props.cyl(_s, r * 0.85, x * 2.0 + 0.08, Vector3(0, 0, float(a["kusak"]) * uc), a["renk"], Vector3(0, 0, 90), 10, r * 0.8)
	Props.strip_outlines(_s)
	_s.position = Vector3(0, r + 0.01, float(a["z"]))


func _exit_tree() -> void:
	for k in kisiler:
		if is_instance_valid(k):
			k._uzan_w = 0.0


## Hangi kişi önde: öne yakın olan (yürürken birbirlerinin içinden geçmesinler)
func _yanlar() -> void:
	var x0: float = yuk.to_local(kisiler[0].global_position).z
	var x1: float = yuk.to_local(kisiler[1].global_position).z
	_yanda = [1.0, -1.0] if x0 >= x1 else [-1.0, 1.0]


func yeri(i: int) -> Vector3:
	return yuk.to_global(_yerel(i))


func _yerel(i: int) -> Vector3:
	return Vector3(0, 0, float(a["z"]) + float(a["kisi"]) * float(_yanda[i]))


## Yerlerine yürür, eğilip sırığı tutar, kaldırırlar. zemin: (dünya noktası) -> dünya noktası
func kaldir(zemin := Callable()) -> void:
	_yanlar()
	var yuruyen: Array = []
	for i in 2:
		var p := yeri(i)
		var w := Walker.go(kisiler[i], zemin.call(p) if zemin.is_valid() else p, float(a["hiz"]))
		w.ground = true
		yuruyen.append(w)
	var t := 0.0
	while t < float(a["yer_sn"]) and yuruyen.any(func(w: Variant) -> bool: return is_instance_valid(w)):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
	for w: Variant in yuruyen:      # yolda kalan yürüyüş taşırken de kişiyi eski yerine, yere çekiyordu
		if is_instance_valid(w):
			w.set_physics_process(false)
			w.queue_free()
	_zemin = zemin
	_bagli = true      # buradan sonra yükün iki ucunda, kendi ayaklarıyla yerde yürürler (_process)
	t = 0.0
	while t < 1.5 and [0, 1].any(func(i: int) -> bool: return is_instance_valid(kisiler[i]) and kisiler[i].global_position.distance_to(_basi(i)) > 0.03):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
	await get_tree().create_timer(0.3, false).timeout      # durulsunlar: boyları ayaktayken ölçülür
	if not is_inside_tree():
		return
	var kalkis := _kalkis_olc()
	await _otur(true)
	if not is_inside_tree():
		return
	_dur(String(a["egil"]))
	_tut = true
	_sohbetsiz(true)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_s, "position:y", float(a["alt"]) - float(a["kalin"]), float(a["egil_sn"]))
	tw.tween_callback(_dur.bind(""))
	tw.tween_method(_kalk.bind(yuk.position.y), 0.0, kalkis, float(a["kalk_sn"]))
	await tw.finished


## Yükün üstündeki kişi (binen) taşınırken oturur, inince yeniden ayağa kalkar
func _otur(ac: bool) -> void:
	if not is_instance_valid(binen):
		return
	if ac:
		_binen_y = binen.position
	binen.set_activity("sit" if ac else "")
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(binen, "position", (a["binen"] as Vector3) if ac else _binen_y, float(a["egil_sn"]))
	await tw.finished


func _dur(ad: String) -> void:
	for k in kisiler:
		if is_instance_valid(k):
			k.set_activity(ad)


func _kalk(v: float, y0: float) -> void:
	yuksek = v
	yuk.position.y = y0 + v
	bas(v)


## Yük yürütülürken o anki kalkışı (m)
func bas(kalkis: float) -> void:
	yuksek = kalkis


## O kişinin ayağının yeri (dünya): sırığın ucunun altı, yerde
func _basi(i: int) -> Vector3:
	var p := yeri(i)
	return _zemin.call(p) if _zemin.is_valid() else Vector3(p.x, yuk.global_position.y - yuksek, p.z)


## Yük ne kadar kalkar: ayakta duranın kolu dümdüz inince avucu sırığa varsın (kısa kollu er asılı kalmasın diye yükseği)
func _kalkis_olc() -> float:
	var en := 0.0
	for i in 2:
		if not is_instance_valid(kisiler[i]):
			continue
		for yan: String in ["l", "r"]:
			var k := Ik.kol(kisiler[i].get_node_or_null("GDeri"), yan)
			if k.is_empty():
				continue
			var s: Skeleton3D = k["skel"]
			var kem: Array = k["kem"]
			var b := s.get_bone_global_pose(kem[1]).origin
			var boy := (s.get_bone_global_pose(kem[0]).origin.distance_to(b) + b.distance_to(s.get_bone_global_pose(kem[2]).origin)) * s.global_basis.get_scale().y
			en = maxf(en, Ik.omuz(k).y - _basi(i).y - boy * 0.92 - AVUC.x)
	return float(a["kalkis"]) if en <= 0.0 else clampf(en - float(a["alt"]) + float(a["kalin"]), 0.25, 0.75)


func _sohbetsiz(ac: bool) -> void:      # boşta duran iki kişi birbirine dönüp sohbet ediyor: öndeki geri geri yürüyordu
	for k: Variant in kisiler:
		if not is_instance_valid(k):
			continue
		if ac:
			k.set_meta("yuk_adim", float(a["adim"]))
		else:
			k.remove_meta("yuk_adim")
		if ac and not k.has_meta("no_chat"):
			k.set_meta("no_chat", "tasi")
		elif not ac and str(k.get_meta("no_chat", "")) == "tasi":
			k.remove_meta("no_chat")


## Yerindeyken sırığa asılır (kaldırmadan), false: bırakır
func tut(ac: bool) -> void:
	_tut = ac
	_sohbetsiz(ac)
	_dur(String(a["egil"]) if ac else "")
	if ac:
		_yanlar()
	_s.position.y = float(a["alt"]) - float(a["kalin"]) if ac else float(a["kalin"]) + 0.01


## Yükü yere indirir, sırığı bırakır
func indir() -> void:
	if yuksek > 0.0:
		_dur(String(a["egil"]))
		var iner := create_tween().set_trans(Tween.TRANS_SINE)
		iner.tween_method(_kalk.bind(yuk.position.y - yuksek), yuksek, 0.0, float(a["egil_sn"]))
		await iner.finished
		if not is_inside_tree():
			return
	_dur("")
	_tut = false
	create_tween().tween_property(_s, "position:y", float(a["kalin"]) + 0.01, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_bagli = false
	_sohbetsiz(false)
	await _otur(false)


## Eller sırıkta (biri Person._uzan_* ile, ikisi de _kollar ile)
func _process(delta: float) -> void:
	if _bagli:
		for i in 2:
			var k: Variant = kisiler[i]
			if is_instance_valid(k):
				k.global_position = k.global_position.move_toward(_basi(i), float(a["yetis"]) * delta)
				k.global_rotation.y = lerp_angle(k.global_rotation.y, yuk.global_rotation.y, minf(1.0, delta * 8.0))
	_w = move_toward(_w, 1.0 if _tut else 0.0, delta * 4.0)
	for i in 2:
		var k: Variant = kisiler[i]
		if not is_instance_valid(k):
			continue
		if _w <= 0.0:
			if k._uzan_w > 0.0 and k.has_meta("iki_kisi"):
				k._uzan_w = 0.0
				k.remove_meta("iki_kisi")
			continue
		k.set_meta("iki_kisi", true)
		k._uzan_sol = false
		k._uzan_hedef = _tutus(i, "r")
		k._uzan_w = _w
	if _w > 0.0 and not RenderingServer.frame_pre_draw.is_connected(_kollar):
		RenderingServer.frame_pre_draw.connect(_kollar, CONNECT_ONE_SHOT)


## O elin sırıktaki yeri (dünya): +Z'ye bakan kişinin sağı yükün -X yanı
func _tutus(i: int, yan: String) -> Vector3:
	var sagda := Ik.taraf(kisiler[i], "sag") == yan
	return _s.global_transform * Vector3(float(a["el"]) * (-1.0 if sagda else 1.0), 0, float(a["kisi"]) * float(_yanda[i]) + 0.03)


## Modelin iki eli iki sırığı bavul sapı gibi kavrar: kol düz iner, avuç gövdeye bakar, baş parmak önde (derinin son yazımından sonra,
## çizimden hemen önce)
func _kollar() -> void:
	if not is_inside_tree() or _w <= 0.0:
		return
	var w := smoothstep(0.0, 1.0, _w)
	for i in 2:
		if not is_instance_valid(kisiler[i]) or not kisiler[i].is_visible_in_tree():
			continue
		for yan: String in ["l", "r"]:
			var k := Ik.kol(kisiler[i].get_node_or_null("GDeri"), yan)
			if k.is_empty():
				continue
			var ic: Vector3 = yuk.global_basis.x.normalized() * (1.0 if Ik.taraf(kisiler[i], "sag") == yan else -1.0)      # sırıktan kişinin gövdesine
			var on: Vector3 = kisiler[i].global_basis.z.normalized()
			var alt := (Vector3.DOWN + on * 0.06).normalized()
			var aya := (ic - alt * ic.dot(alt)).normalized()
			Ik.uygula(k, _tutus(i, yan) - alt * AVUC.x - aya * AVUC.y, -on - ic * 0.3, alt, on, w)
			for ad: String in ["Index", "Middle", "Ring", "Pinky"]:
				Ik.buk(k, ad, PARMAK, aya, w)
			Ik.bitir(k)

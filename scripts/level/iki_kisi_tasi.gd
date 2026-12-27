extends Node3D
## İKİ KİŞİLİK TAŞIMA: iki kişi yanlardan, altından geçirilen kalın sırığın (manivela) iki ucundan tutup bir yükü kaldırır; üstünde biri durabilir.
## Kurulum: var t := IkiKisiTasi.kur(yuk, [kisi1, kisi2]); await t.kaldir(); … yük düğümü yürütülür … ; t.indir()      (yükün +Z'si gidilen yön)
##   Yükü yürüten, yüksekliğine "yuksek"i ekler (kaldırınca 0'dan "kalkis"a çıkar) ve bas() çağırır. Taşırken kişiler yükün çocuğudur, indir() eski ebeveynine verir. tut(true): yerindeyken yalnız asılır (sökmeye uğraşma), tut(false): bırakır.
## Ayarlar: AYAR tablosu.

const Ik := preload("res://scripts/level/el_ik.gd")
const AYAR := {
	"boy": 1.30, "kalin": 0.024,      # sırık (m): ucu kişinin elinden biraz taşar, kaputuna girmez
	"alt": 0.40, "z": 0.02,           # yükün sırığa oturduğu yer (yükün yereli)
	"kisi": 0.86, "el": 0.59,         # kişinin ve elinin ortadan uzaklığı: üstte duranın dirseği içlerine girmesin
	"kalkis": 0.40, "kalk_sn": 0.8,   # yük yerden bu kadar kalkar (ayakta duranın kolu dümdüz inince sırığa varsın): kişiler o kadar aşağıda basar
	"egil": "crouch", "egil_sn": 0.6, # sırığı tutarken ve bırakırken kişinin duruşu (Person.set_activity; "": ayakta)
	"hiz": 1.9, "yer_sn": 4.0,        # yerlerine yürüyüşleri: varınca başlar, en çok bu kadar beklenir
	"renk": Color("6a4d32"), "demir": Color("3a3b3e"),
}

var a := {}
var yuk: Node3D
var kisiler: Array = []
var _ata: Array = []
var _s: Node3D                        # sırık
var _w := 0.0
var _tut := false
var _yanda := [1.0, -1.0]
var yuksek := 0.0                     # yükün o anki kalkışı (m)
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


## Boştayken yükün altında, yerde yatar
func _sirik() -> void:
	_s = Node3D.new()
	add_child(_s)
	var b := float(a["boy"])
	Props.cyl(_s, float(a["kalin"]), b, Vector3.ZERO, a["renk"], Vector3(0, 0, 90), 10, float(a["kalin"]) * 0.84)
	for i in 2:
		Props.cyl(_s, float(a["kalin"]) * 1.12, 0.05, Vector3((b * 0.5 - 0.05) * (1.0 - 2.0 * i), 0, 0), a["demir"], Vector3(0, 0, 90), 10)
	Props.strip_outlines(_s)
	_s.position = Vector3(0, float(a["kalin"]) + 0.01, float(a["z"]))


func _exit_tree() -> void:
	for k in kisiler:
		if is_instance_valid(k):
			k._uzan_w = 0.0


## Hangi kişi hangi yanda: yakın olduğu yan (yürürken birbirlerinin içinden geçmesinler)
func _yanlar() -> void:
	var x0: float = yuk.to_local(kisiler[0].global_position).x
	var x1: float = yuk.to_local(kisiler[1].global_position).x
	_yanda = [1.0, -1.0] if x0 >= x1 else [-1.0, 1.0]


func yeri(i: int) -> Vector3:
	return yuk.to_global(Vector3(float(a["kisi"]) * float(_yanda[i]), 0, float(a["z"])))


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
	_ata.clear()
	var en := 0.0
	for i in 2:
		var k: Node3D = kisiler[i]
		_ata.append(k.get_parent())
		k.reparent(yuk)
		var h := Vector3(float(a["kisi"]) * float(_yanda[i]), 0, float(a["z"]))
		var sn := clampf((k.position - h).length() / 1.6, 0.05, 1.2)      # son adımı da yürür, ışınlanmaz
		var ty := create_tween().set_parallel()
		ty.tween_property(k, "position", h, sn)
		ty.tween_property(k, "rotation", Vector3(0, k.rotation.y - wrapf(k.rotation.y, -PI, PI), 0), maxf(sn, 0.25))
		en = maxf(en, maxf(sn, 0.25))
	await get_tree().create_timer(en + 0.05, false).timeout
	if not is_inside_tree():
		return
	for i in 2:
		kisiler[i].position = Vector3(float(a["kisi"]) * float(_yanda[i]), 0, float(a["z"]))
		kisiler[i].rotation = Vector3.ZERO
	_dur(String(a["egil"]))
	_tut = true
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_s, "position:y", float(a["alt"]) - float(a["kalin"]), float(a["egil_sn"]))
	tw.tween_callback(_dur.bind(""))
	tw.tween_method(_kalk.bind(yuk.position.y), 0.0, float(a["kalkis"]), float(a["kalk_sn"]))
	await tw.finished


func _dur(ad: String) -> void:
	for k in kisiler:
		if is_instance_valid(k):
			k.set_activity(ad)


func _kalk(v: float, y0: float) -> void:
	yuksek = v
	yuk.position.y = y0 + v
	bas(v)


## Yük yürütülürken kişilerin ayağı yerde: yükün o anki kalkışı (m)
func bas(kalkis: float) -> void:
	for k in kisiler:
		if is_instance_valid(k) and k.get_parent() == yuk:
			k.position.y = -kalkis


## Yerindeyken sırığa asılır (kaldırmadan), false: bırakır
func tut(ac: bool) -> void:
	_tut = ac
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
	for i in _ata.size():
		if is_instance_valid(kisiler[i]) and is_instance_valid(_ata[i]):
			kisiler[i].reparent(_ata[i])
	_ata.clear()


## Yakın el sırıkta (Person._uzan_*: modelin eli tam oraya gider)
func _process(delta: float) -> void:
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
		k._uzan_sol = Ik.taraf(k, "sag" if float(_yanda[i]) > 0.0 else "sol") == "l"      # yüke yakın eli: +Z'ye bakan kişi yükün +X yanındaysa yük sağındadır
		k._uzan_hedef = _s.global_transform * Vector3(float(a["el"]) * float(_yanda[i]), 0, 0)
		k._uzan_w = _w
	if _w > 0.0 and not RenderingServer.frame_pre_draw.is_connected(_kollar):
		RenderingServer.frame_pre_draw.connect(_kollar, CONNECT_ONE_SHOT)


## Modelin yakın eli sırığı üstten kavrar, kolu düz iner (derinin son yazımından sonra, çizimden hemen önce)
func _kollar() -> void:
	if not is_inside_tree() or _w <= 0.0:
		return
	for i in 2:
		if not is_instance_valid(kisiler[i]) or not kisiler[i].is_visible_in_tree():
			continue
		var k := Ik.kol(kisiler[i].get_node_or_null("GDeri"), "l" if kisiler[i]._uzan_sol else "r")
		if k.is_empty():
			continue
		var ic: Vector3 = yuk.global_basis.x.normalized() * float(_yanda[i])      # sırıktan kişinin gövdesine
		var on: Vector3 = kisiler[i].global_basis.z.normalized()
		var alt := (Vector3.DOWN + on * 0.12).normalized()
		var aya := (-on - alt * (-on).dot(alt)).normalized()
		var w := smoothstep(0.0, 1.0, _w)
		Ik.uygula(k, kisiler[i]._uzan_hedef - alt * AVUC.x - aya * AVUC.y, -on - ic * 0.4, alt, ic, w)
		for ad: String in ["Index", "Middle", "Ring", "Pinky"]:
			Ik.buk(k, ad, PARMAK, aya, w)
		Ik.bitir(k)

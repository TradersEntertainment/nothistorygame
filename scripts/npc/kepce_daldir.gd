extends RefCounted
## KEPÇE: kazanın ağzına dayalı uzun kepçe. Biri alır, daldırır, karıştırıp içindekini çıkarır, yine ağza dayar; havada kalmaz.
## Kurulum:  var k := KepceDaldir.kur(host, kazan_yeri, yon, ayar)  ·  kişi KepceDaldir.durak(…) noktasında durur
##           await KepceDaldir.cikar(k, kisi, yuk)  ·  await KepceDaldir.birak(k, kisi)      (yer ve yön host'un yerelinde)
##           KepceDaldir.karistir(k, kisi)      arka plandaki aşçı: ara ara soluklanarak durmadan karıştırır (beklenmez)
## Ayarlar:  "cap" ve "ayak": Mutfak.kazan'a verilenlerin aynısı · "olcek" kepçenin boyu · "ara" kişinin kazandan uzaklığı · "sure"

const VARSAYILAN := {"cap": 1.42, "ayak": 0.4, "olcek": 1.35, "ara": 0.58, "sure": 2.0}
const BAS_Z := 0.58          # Items'in kepçesinde başın sap ucuna uzaklığı (ölçeksiz)
const SAP_Z := 0.44          # el sapta en çok bu kadar başa yaklaşır
const KOL := 0.42            # omuzdan rahat yetişilen uzaklık (m)
const EGIL := 0.20           # kazanın üstüne eğilir (rad)
const KARISTIR_SN := 2.6     # karıştırırken bir tam dönüş (sn)
const KARISTIR_TUR := 40     # bu kadar adımda bir (sekizi bir dönüş) soluklanır
const KAYMA := 2.6           # el sapta en çok bu hızla kayar (sap boyu/sn)


static func _tam(ayar: Dictionary) -> Dictionary:
	return ayar.merged(VARSAYILAN)


## Kişinin duracağı yer: karnı kazana değmez, kolu ağzın üstünden yetişir
static func durak(yer: Vector3, yon: Vector3, ayar := {}) -> Vector3:
	var a := _tam(ayar)
	return yer + Vector3(yon.x, 0, yon.z).normalized() * (float(a["cap"]) * 0.5 + float(a["ara"]))


static func kur(host: Node3D, yer: Vector3, yon: Vector3, ayar := {}) -> Node3D:
	var a := _tam(ayar)
	var k := Items.tool_model("ladle")
	k.name = "Kepce"
	host.add_child(k)
	a["c"] = host.to_global(yer)
	a["d"] = (host.global_basis * Vector3(yon.x, 0, yon.z)).normalized()
	a["sol"] = Vector3.UP.cross(a["d"])      # kazana dönük kişinin solu: kepçe hep sol elde, çıkanı sağ el alır
	a["r"] = float(a["cap"]) * 0.5
	a["agiz"] = float(a["ayak"]) + float(a["cap"]) * 0.74      # Mutfak.kazan ölçüleri
	a["yuzey"] = float(a["ayak"]) + float(a["cap"]) * 0.636
	k.set_meta("kepce", a)
	var y := _dayali(a)
	_koy(k, y[0], y[1])
	return k


## [başın yeri, sapın baştan ele yönü] ağza dayalı dururken
static func _dayali(a: Dictionary) -> Array:
	var s := _n(a, 0.26, float(a["yuzey"]) - 0.015)
	return [s, _n(a, float(a["r"]) - 0.01, float(a["agiz"]) + 0.03, (a["sol"] as Vector3) * 0.09) - s]


static func _n(a: Dictionary, disa: float, y: float, yan := Vector3.ZERO) -> Vector3:
	return (a["c"] as Vector3) + (a["d"] as Vector3) * disa + Vector3(0, y, 0) + yan


static func _koy(k: Node3D, bas: Vector3, ele: Vector3) -> void:
	var o: float = k.get_meta("kepce")["olcek"]
	var z := -ele.normalized()
	var x := Vector3.UP.cross(z).normalized()
	k.global_transform = Transform3D(Basis(x, z.cross(x).normalized(), z).scaled(Vector3.ONE * o), bas - z * BAS_Z * o)


## Baş ve yön bir duraktan öbürüne yumuşak geçer; yuk başla birlikte gider
static func _git(k: Node3D, b1: Vector3, e1: Vector3, sn: float) -> void:
	var o: float = k.get_meta("kepce")["olcek"]
	var e0 := -k.global_basis.z.normalized()
	var b0 := k.global_position - e0 * BAS_Z * o
	var tw := k.create_tween()
	tw.tween_method(func(u: float) -> void:
		_koy(k, b0.lerp(b1, u), e0.lerp(e1.normalized(), u))
		_kaydir(k), 0.0, 1.0, maxf(sn, 0.02)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


## Sol el sapı tutar (sağ el çıkanı alsın); tuttuğu yer kepçe gidip geldikçe sapta kayar, el saptan kopmaz
static func _tut(k: Node3D, kisi: Node3D) -> void:
	var el: Array = [Vector3.ZERO]
	k.set_meta("el", el)
	k.set_meta("kisi", kisi)
	el[0].z = _yetis(k)
	Stage.grip_hold(kisi, k, el, -1.0, EGIL, {"eksen": Vector3(0, 0, 1), "r": 0.018})


## Sapta omuzdan yetişilen, köke en yakın nokta (yoksa omza en yakını)
static func _yetis(k: Node3D) -> float:
	var kisi = k.get_meta("kisi") if k.has_meta("kisi") else null
	var rg: Rig = Handover.rig_of(kisi) if is_instance_valid(kisi) else null
	if rg == null or rg.arm_l == null:
		return 0.0
	var en := 0.0
	var ua := INF
	for i in 23:
		var z := SAP_Z * i / 22.0
		var u := rg.arm_l.global_position.distance_to(k.to_global(Vector3(0, 0, z)))
		if u <= KOL:
			return z
		if u < ua:
			ua = u
			en = z
	return en


static func _kaydir(k: Node3D) -> void:
	if k.has_meta("el"):
		var el: Array = k.get_meta("el")
		el[0] = Vector3(0, 0, move_toward((el[0] as Vector3).z, _yetis(k), KAYMA * k.get_process_delta_time()))


## Kepçeyi alır, karıştırır, yuk'u (Node3D; verilmeyebilir) içinden çıkarıp kişinin önüne getirir
static func cikar(k: Node3D, kisi: Node3D, yuk: Node3D = null) -> void:
	var a: Dictionary = k.get_meta("kepce")
	var hizli := Stage.fast()
	var t := 0.05 if hizli else float(a["sure"]) / 5.0
	var sol: Vector3 = a["sol"]
	var r: float = a["r"]
	var ag: float = a["agiz"]
	var yz: float = a["yuzey"]
	var ust := _n(a, r + 0.02, ag + 0.055, sol * 0.10)      # sap bu noktanın üstünden geçer, ağza sürtmez
	_tut(k, kisi)
	for i in 5:
		var b := _halka(a, TAU * i / 4.0)
		await _git(k, b, ust - b, t * 0.4)
		if not is_instance_valid(k) or not is_instance_valid(kisi):
			return
	if yuk:
		k.add_child(yuk)
		yuk.scale = Vector3.ONE / float(a["olcek"])
		yuk.position = Vector3(0, 0.03, BAS_Z)
	var b1 := _n(a, 0.34, ag + 0.17)
	await _git(k, b1, _n(a, r + 0.35, ag + 0.20, sol * 0.16) - b1, t * 1.4)
	if not is_instance_valid(k) or not is_instance_valid(kisi):
		return
	await _git(k, _n(a, r + 0.12, ag + 0.12, -sol * 0.05), (a["d"] as Vector3) * 0.55 + sol * 0.83, t * 1.6)


## Karıştırırken başın yeri: çorbanın içinde küçük bir halka
static func _halka(a: Dictionary, ac: float) -> Vector3:
	return _n(a, 0.24 + 0.13 * cos(ac), float(a["yuzey"]) - 0.03, (a["sol"] as Vector3) * 0.15 * sin(ac))


## Kişi kepçeyi alıp durmadan karıştırır; kişi ya da kepçe gizliyken bekler, biri silinince biter
static func karistir(k: Node3D, kisi: Node3D) -> void:
	var a: Dictionary = k.get_meta("kepce")
	var ust := _n(a, float(a["r"]) + 0.02, float(a["agiz"]) + 0.055, (a["sol"] as Vector3) * 0.10)
	_tut(k, kisi)
	var i := 0
	while is_instance_valid(k) and k.is_inside_tree() and is_instance_valid(kisi):
		if not kisi.is_visible_in_tree() or not k.is_visible_in_tree():
			await k.get_tree().create_timer(0.5, false).timeout
			continue
		var b := _halka(a, TAU * i / 8.0)
		await _git(k, b, ust - b, KARISTIR_SN / 8.0)
		i += 1
		if i % KARISTIR_TUR == 0 and is_instance_valid(k) and k.is_inside_tree():
			await k.get_tree().create_timer(randf_range(0.8, 2.2), false).timeout


## Kepçeyi ağza dayayıp bırakır
static func birak(k: Node3D, kisi: Node3D) -> void:
	var a: Dictionary = k.get_meta("kepce")
	var t := 0.05 if Stage.fast() else float(a["sure"]) / 5.0
	var y := _dayali(a)
	await _git(k, (y[0] as Vector3) + Vector3(0, 0.10, 0), y[1], t)
	if not is_instance_valid(k):
		return
	await _git(k, y[0], y[1], t * 0.7)
	k.remove_meta("el")
	k.remove_meta("kisi")
	if is_instance_valid(kisi):
		Stage.grip_release(kisi)

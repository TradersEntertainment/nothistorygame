extends Node
## ÇEKİCİ TAKIM: koşumlu hayvanlar (öküz, at) ağır bir yükün önüne yanaşır, zincirle bağlanır, sürücüsüyle birlikte onu çeker.
## Kurulur: `var t := CekiciTakim.kur(self, takim, surucu, kizak, {"zemin": _gyf})`, sonra `if await t.yanas([p0, p1, son]):` (köşeleri yuvarlanır);
## yük varınca `t.coz()`. Ayarlar AYAR tablosunda (hız, zincirin iki ucu, sürücünün yeri, yol kapalıysa beklenen uzaklık).
##
## takim: yereli +Z ileri bakan kök düğüm, hayvanlar çocuğu · surucu: yanında yürüyen kişi (yoksa null) · yuk: KizakCekme gibi `yerde(ileri)`,
## `yol`, `bitti`, `sled` ve `cekici_tak(m/sn)` veren düğüm. Yolunda duran oyuncuyu bekler, seslenir; oyuncu çekilmezse kenara iter.

const PATH := "res://scripts/level/cekici_takim.gd"
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const YerSor := preload("res://scripts/level/yer_sor.gd")

signal kosuldu

const AYAR := {
	"hiz_gel": 1.3,                            # yanaşırken m/sn
	"hiz_cek": 0.35,                           # yükü çekerken m/sn
	"ileri": 22.0,                             # koşulunca yükün kaç metre önünde yürür
	"donus": 4.0,                              # yolun köşeleri bu kadar metre önceden yuvarlanır
	"zemin": Callable(),                       # (x, z) -> y
	"zincir_yuk": Vector3(4.45, 0.45, 0.0),    # zincirin yükteki ucu (yuk.sled yerelinde)
	"zincir_takim": Vector3(0, 1.1, 0.6),      # takımdaki ucu; takımda "zincir_nokta" metası varsa o
	"sark": 0.35,
	"surucu_gel": Vector3(0.6, 0, 2.6),        # yanaşırken sürücü önde yol gösterir (takımın yerelinde)
	"surucu_cek": Vector3(1.7, 0, 0.2),        # çekerken yanında
	"surucu_hiz": 2.0,
	"govde": Vector2(1.25, 1.9),               # takımın yarı eni ve yarı boyu
	"dur_m": 2.2,                              # oyuncu burnun bu kadar önündeyse durur
	"it_sn": 5.0,                              # bu kadar bekledikten sonra oyuncu yavaşça kenara itilir
	"coz_m": 0.6,                              # çözülünce kaç adım ileri çekilir
}
const ADIM := 0.2              # yolun örnek aralığı (m)

var a := {}
var takim: Node3D
var surucu: Node3D
var yuk: Node
var player: Player
var kosulu := false
var geliyor := false
var bekleme := 0.0             # oyuncu yüzünden kaç sn'dir duruyor (okunur)
var _zincir: MultiMeshInstance3D
var _surucu_yer := Vector3.ZERO
var _ses_t := 0.0
var _gez := INF                # çözülünce gidilecek kalan yol


static func kur(host: Node, p_takim: Node3D, p_surucu: Node3D, p_yuk: Node, ayar := {}) -> Node:
	var n: Node = load(PATH).new()
	n.name = "CekiciTakim"
	n.set("a", AYAR.merged(ayar, true))
	n.set("takim", p_takim)
	n.set("surucu", p_surucu)
	n.set("yuk", p_yuk)
	host.add_child(n)
	return n


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Player
	_surucu_yer = takim.to_local(surucu.global_position) if surucu else Vector3.ZERO
	if surucu:
		surucu.set_meta("no_yield", true)


func _exit_tree() -> void:
	if is_instance_valid(_zincir):
		_zincir.queue_free()


func _y(p: Vector3) -> Vector3:
	return Vector3(p.x, YerSor.y(takim, a["zemin"], p), p.z)


# ---------------------------------------------------------------- yanaşma

## Takım noktalardan geçerek yükün önüne gelir ve koşulur. Yük bu arada yerine vardıysa durur, false döner
func yanas(noktalar: Array) -> bool:
	geliyor = true
	var yol := _yuvarla([takim.global_position] + noktalar, float(a["donus"]))
	if Stage.fast():
		_yerlestir(yol, yol.size() - 1)
	else:
		var s := 0.0                          # gidilen yol (örnek adımı cinsinden)
		var hiz := 0.0
		while s < yol.size() - 1:
			await get_tree().process_frame
			if not is_instance_valid(takim) or not is_instance_valid(yuk) or yuk.get("bitti"):
				geliyor = false
				return false
			if get_tree().paused:
				continue
			var dt := minf(get_process_delta_time(), 0.1)
			var kapali := _oyuncu_onde(dt)
			hiz = move_toward(hiz, 0.0 if kapali else float(a["hiz_gel"]), dt * (3.0 if kapali else 0.8))
			s = minf(s + hiz * dt / ADIM, yol.size() - 1)
			_yerlestir(yol, s)
			_surucu_yurut(a["surucu_gel"], dt)
	if not is_instance_valid(yuk) or yuk.get("bitti"):
		geliyor = false
		return false
	_zincirle()
	await yuk.call("cekici_tak", float(a["hiz_cek"]))
	geliyor = false
	if yuk.get("bitti"):
		return false
	kosulu = true
	kosuldu.emit()
	return true


## Köşeleri yuvarlanmış, eşit aralıklı yol (yatay düzlemde)
static func _yuvarla(p: Array, r: float) -> PackedVector3Array:
	var kaba: Array[Vector3] = [p[0]]
	var son := p.size() - 1
	for i in range(1, son):
		var u: Vector3 = p[i - 1] - p[i]
		var v: Vector3 = p[i + 1] - p[i]
		u.y = 0.0
		v.y = 0.0
		if u.length() < 0.05 or v.length() < 0.05:
			continue
		var d := minf(r, minf(u.length() * (1.0 if i == 1 else 0.5), v.length() * (1.0 if i == son - 1 else 0.5)))
		var bas: Vector3 = p[i] + u.normalized() * d
		var bit: Vector3 = p[i] + v.normalized() * d
		for k in 13:
			var t := k / 12.0
			kaba.append(bas.lerp(p[i], t).lerp((p[i] as Vector3).lerp(bit, t), t))
	kaba.append(p[son])
	var cikis := PackedVector3Array()
	var artan := 0.0
	for i in kaba.size() - 1:
		var L := kaba[i].distance_to(kaba[i + 1])
		while artan < L:
			cikis.append(kaba[i].lerp(kaba[i + 1], artan / L))
			artan += ADIM
		artan -= L
	cikis.append(kaba[-1])
	return cikis


## Takım yolun s'inci örneğinde; başı iki yanındaki yolun yönünde (hayvanın boyunca): dönüş yumuşak
func _yerlestir(yol: PackedVector3Array, s: float) -> void:
	var i := clampi(int(s), 0, yol.size() - 2)
	var c := yol[i].lerp(yol[i + 1], clampf(s - i, 0.0, 1.0))
	var pay := int(0.9 / ADIM)
	var on := yol[mini(i + pay, yol.size() - 1)]
	var ar := yol[maxi(i - pay, 0)]
	var y := Vector2(on.x - ar.x, on.z - ar.z)
	takim.global_position = _y(c)
	if y.length() > 0.05:
		takim.rotation.y = lerp_angle(takim.rotation.y, atan2(y.x, y.y), 1.0 if Stage.fast() else 0.18)


## Oyuncu burnun önünde mi: durulur, sürücü seslenir; yolu açmazsa kenara itilir. Gövdenin içinden de geçilmez
func _oyuncu_onde(dt: float) -> bool:
	if player == null:
		return false
	var g: Vector2 = a["govde"]
	var p := takim.to_local(player.global_position)
	var kapali := absf(p.x) < g.x + 0.35 and p.z > 0.0 and p.z < g.y + float(a["dur_m"])
	if absf(p.x) < g.x and absf(p.z) < g.y:
		_kenara(dt, 2.5)
	if not kapali:
		bekleme = 0.0
		_ses_t = 0.0
		return false
	bekleme += dt
	_ses_t -= dt
	if _ses_t <= 0.0 and surucu:
		_ses_t = 3.0
		IsDurumu.seslen([surucu], player)
	if bekleme > float(a["it_sn"]):
		_kenara(dt, 1.4)
	return true


func _kenara(dt: float, hiz: float) -> void:
	if player.frozen:
		return
	var x := takim.to_local(player.global_position).x
	player.global_position += takim.global_basis.x.normalized() * (1.0 if x >= 0.0 else -1.0) * hiz * dt


func _surucu_yurut(yer: Vector3, dt: float) -> void:
	if not is_instance_valid(surucu):
		return
	_surucu_yer = _surucu_yer.move_toward(yer, float(a["surucu_hiz"]) * dt)
	surucu.global_position = _y(takim.to_global(_surucu_yer))
	surucu.rotation.y = lerp_angle(surucu.rotation.y, takim.global_rotation.y, clampf(dt * 5.0, 0.0, 1.0))


# ---------------------------------------------------------------- çekiş

func _uc() -> Vector3:
	return takim.to_global(takim.get_meta("zincir_nokta", a["zincir_takim"]))


func _zincirle() -> void:
	var sled: Node3D = yuk.get("sled")
	_zincir = Stage.chain(sled, a["zincir_yuk"], sled.to_local(_uc()), float(a["sark"]), 0.09, Color("3a3a40"), 0.25)
	Audio.sfx_at("zincir", takim, -4.0)


## Yükün burnu eğilince de zincirin ucu boyunduruktan ayrılmaz (noktalar değişmediyse Stage.chain_to iş yapmaz)
func _zincir_ser() -> void:
	if is_instance_valid(_zincir):
		var sled: Node3D = yuk.get("sled")
		Stage.chain_to(_zincir, Stage.sag_points(a["zincir_yuk"], sled.to_local(_uc()), float(a["sark"]), 12))


func _process(delta: float) -> void:
	if not is_instance_valid(takim) or not is_instance_valid(yuk):
		return
	var dt := minf(delta, 0.1)
	if kosulu and _gez == INF:
		var h: Vector3 = yuk.call("yerde", float(yuk.get("yol")) + float(a["ileri"]))
		var one := (h - takim.global_position)
		takim.global_position = h if Vector2(one.x, one.z).length() < 0.02 or Stage.fast() else takim.global_position.move_toward(h, dt * 0.9)
		var yon: Vector3 = (yuk.get("sled") as Node3D).global_basis.x
		takim.rotation.y = lerp_angle(takim.rotation.y, atan2(yon.x, yon.z), clampf(dt * 3.0, 0.0, 1.0))
		_surucu_yurut(a["surucu_cek"], dt)
		_zincir_ser()
	elif _gez > 0.0 and _gez != INF:
		var m := minf(_gez, dt * 0.5)
		_gez -= m
		takim.global_position = _y(takim.global_position + takim.global_basis.z.normalized() * m)
		_surucu_yurut(a["surucu_cek"], dt)


## Yük yerinde: zincir çözülür, takım birkaç adım ileri çekilir
func coz() -> void:
	if not kosulu or _gez != INF:
		return
	_gez = float(a["coz_m"])
	if is_instance_valid(_zincir):
		_zincir.queue_free()

extends Node
## YAMAK YÜKLE: bir adam oyuncunun topuna malzeme taşır. Malzeme iki elinde gelir, ağzın yanına kendi zeminine (set, toprak,
## güverte) basarak varır, ağız alçaktaysa çömelir, namluya sürer, sıradakini belinden alır, bitince yerine döner.
##   const YamakYukle := preload("res://scripts/combat/yamak_yukle.gd")
##   YamakYukle.kur(self, top, adam, {"zemin": func(x, z): return y, "surer": func(): return talim.active, "bak": func(): return gemi_yeri})
## top: CannonCrew · adimlar: hangi malzemeler (oyuncu önce davranırsa o adım atlanır) · zemin: (x, z) -> y ·
## yan: +1 topun sağı, -1 solu, 0 adama yakın olan · geri / acik: ağızdan geriye ve yana kaç metre · hiz: m/sn ·
## surer: () -> bool, iş sürüyor mu · bak: () -> Vector3, dönünce baktığı yer

const PATH := "res://scripts/combat/yamak_yukle.gd"
const Olay := preload("res://scripts/level/deniz_olay.gd")
const KUCAK := Vector3(0, 1.02, 0.36)      # taşırken malzemenin yeri (adamın önünde)
const BEL := Vector3(-0.24, 0.92, 0.08)    # ikinci malzeme buradan ele gelir
const EL := 0.15                           # avucun malzemenin ortasına uzaklığı
const ALCAK := 0.75                        # ağız ayağından bu kadar yüksekte değilse çömelir (m)

signal bitti

var top: Node
var kisi: Node3D
var adimlar: Array = ["powder", "wad"]
var zemin := func(_x: float, _z: float) -> float: return 0.0
var yan := 0.0
var geri := 0.4
var acik := 0.95
var hiz := 3.4
var surer := Callable()
var bak := Callable()

var _kap: Node3D


static func kur(host: Node, p_top: Node, p_kisi: Node3D, opts := {}) -> Node:
	var n: Node = load(PATH).new()
	n.name = "YamakYukle"
	n.set("top", p_top)
	n.set("kisi", p_kisi)
	for k: String in ["adimlar", "zemin", "yan", "geri", "acik", "hiz", "surer", "bak"]:
		if opts.has(k):
			n.set(k, opts[k])
	host.add_child(n)
	return n


func _ready() -> void:
	_calis()


func _exit_tree() -> void:
	_birak()


func _var() -> bool:
	return is_inside_tree() and is_instance_valid(kisi) and is_instance_valid(top) and is_instance_valid(top.get("muzzle"))


## Bu adım hâlâ yamağın mı (oyuncu o malzemeyi eline almadıysa ve sıra ondaysa)
func _gerek(ad: String) -> bool:
	return _var() and (not surer.is_valid() or bool(surer.call())) and String(top.get("state")) == ad and String(top.get("carrying")) == ""


func _sn(s: float) -> void:
	await get_tree().create_timer(0.02 if Stage.fast() else s, false).timeout


## Ağzın yanındaki yer: namlunun yönüne göre, ayağı zeminde
func _yer() -> Vector3:
	var agiz: Node3D = top.get("muzzle")
	var f := -agiz.global_basis.z
	f.y = 0.0
	f = f.normalized()
	var s := f.cross(Vector3.UP)
	var y := yan
	if y == 0.0:
		y = 1.0 if (kisi.global_position - agiz.global_position).dot(s) >= 0.0 else -1.0
	var p := agiz.global_position - f * geri + s * acik * y
	return Vector3(p.x, float(zemin.call(p.x, p.z)), p.z)


func _calis() -> void:
	var ev := kisi.global_position
	for ad: String in adimlar:
		if _gerek(ad):
			_al(ad, KUCAK)
			break
	if _kap == null:
		_bitir()
		return
	var agiz: Node3D = top.get("muzzle")
	await Stage.walk_on_ground(kisi, _yer(), zemin, hiz, agiz.global_position)
	var once: Variant = top.get("help_from")
	for ad: String in adimlar:
		if not _gerek(ad):
			continue
		if _kap == null:
			_al(ad, BEL)
			await _sn(0.1)
		_egil(true)
		await _sn(0.5)
		if not _gerek(ad):
			break
		top.set("help_from", _kap.global_position)
		_birak()
		top.call("_help_step")      # malzeme elinin olduğu yerden ağza gider, içeri sürülür
		await _sn(0.5)
	if not _var():
		return
	top.set("help_from", once)
	_egil(false)
	await Stage.walk_on_ground(kisi, Vector3(ev.x, float(zemin.call(ev.x, ev.z)), ev.z), zemin, hiz * 0.7, bak.call() if bak.is_valid() else agiz.global_position)
	_bitir()


func _bitir() -> void:
	_birak()
	bitti.emit()
	queue_free()


## Malzeme iki avucun arasında
func _al(ad: String, nereden: Vector3) -> void:
	_birak()
	_kap = Node3D.new()
	_kap.name = "YamakYuk"
	kisi.add_child(_kap)
	_kap.position = nereden
	var esya: Node3D = top.call("_item_mesh", ad)
	_kap.add_child(esya)
	if ad == "powder":      # torbanın ağzı +Z'de (namluya öyle girer): kucakta ağız yukarı, barut dökülmez
		esya.rotation.x = -PI * 0.5
	Stage.grip_hold(kisi, _kap, [Vector3(-EL, 0, 0), Vector3(EL, 0, 0)], -1.0, 0.05, {"top": true})
	if nereden != KUCAK:
		create_tween().tween_property(_kap, "position", KUCAK, 0.02 if Stage.fast() else 0.3).set_trans(Tween.TRANS_SINE)


func _birak() -> void:
	if is_instance_valid(_kap):
		if is_instance_valid(kisi):
			Stage.grip_release(kisi)
		_kap.queue_free()
	_kap = null


func _egil(e: bool) -> void:
	var h := (top.get("muzzle") as Node3D).global_position.y - kisi.global_position.y
	Olay.is_ver(kisi, "crouch" if e and h < ALCAK else "")
	if e and is_instance_valid(_kap):
		if _kap.get_child_count() > 0:      # namluya sürülecek: torba ağzın önünde yatırılır
			create_tween().tween_property(_kap.get_child(0), "rotation:x", 0.0, 0.02 if Stage.fast() else 0.35).set_trans(Tween.TRANS_SINE)
		var y := clampf(h + 0.22, 0.45, 1.2)
		create_tween().tween_property(_kap, "position", Vector3(0, y, 0.5), 0.02 if Stage.fast() else 0.4).set_trans(Tween.TRANS_SINE)

extends RefCounted
## UZAK / KADRAJ DIŞI KİŞİNİN ADIMI (Person ve Soldier'ın ortak parçası). Modeli (GDeri) o karede yeniden çizilmeyecek kişinin görünmeyen
## bebeği de yürütülmez: birikmiş süre, modelin güncelleneceği karede tek adımda verilir; bebek ve model hep aynı karede kıpırdar.
## Yer değiştiren, dönen, alet sallayan ve yakındaki (GDeri seyrek < SEYREK_EN_AZ) kişi eskisi gibi her karede. KISI_SEYREK0=1: eskisi

const SEYREK_EN_AZ := 3        # GDeri en az bu kadar karede bir güncelliyorsa
const GIZLI_KARE := 10         # görünmeyen kişinin adımı bu kadar karede bir
const DONME := 0.0015          # rad: son adımda gövdesi bundan çok dönen kişi dönüşünü bitirene dek her karede
const Sira := preload("res://scripts/npc/kisi_sirasi.gd")
static var acik := not OS.has_environment("KISI_SEYREK0")
static var say := PackedInt64Array([0, 0])      # ölçüm: atılan ve atlanan adımlar

var atlanan := 0.0              # sure()'nin verdiği adımdan önce sayılmamış süre (yalnız saat için; yürüyüşe başlayanda)
var _gd: Node = null
var _bak := 0
var _acc := 0.0
var _yer := Vector3.INF
var _aci := Vector3.INF
var _i := 0


## Bebeği her karede oynayan (halat çeken, iten, elinde yük taşıyan, yontan): modeli de her karede hesaplanır, yoksa alet elden ayrılır
func her_kare(k: Node3D) -> void:
	if not Sira.acik:
		return
	if not is_instance_valid(_gd):
		_gd = k.get_node_or_null("GDeri")
	var s = _gd.get("_sr") if is_instance_valid(_gd) else null
	if s != null:
		_gd.ara_geri()
		if s.d < 30.0:
			s.ik_kare = Engine.get_process_frames()


## Bu karenin adım süresi; -1: bu kare atlanır
func sure(k: Node3D, delta: float) -> float:
	atlanan = 0.0
	if not acik:
		return delta
	if not is_instance_valid(_gd):
		_bak -= 1
		if _bak > 0:
			return delta
		_bak = 30
		_gd = k.get_node_or_null("GDeri")
		if _gd == null:
			return delta
	_acc += delta
	if Sira.acik:
		var s = _gd.get("_sr")
		if s != null:      # kişi sırası: bebeğin adımı modelin hesaplandığı karede (kisi_sirasi.gd)
			Sira.plan(delta)
			if s.sira != Engine.get_process_frames():
				say[1] += 1
				return -1.0
			say[0] += 1
			_gd.ara_geri()      # bebek adımından önce eşya son tam hesaptaki yerine
			var ds := minf(_acc, 0.7)
			atlanan = _acc - ds
			_acc = 0.0
			return ds
	var yer := k.position
	var aci := k.rotation
	var oynadi := yer != _yer or (aci - _aci).length_squared() > DONME * DONME
	_yer = yer
	_aci = aci
	if oynadi:
		atlanan = _acc - delta      # duran kişi yürütülmeye başladı: hız yalnız bu karenin süresiyle ölçülür
		_acc = 0.0
		say[0] += 1
		return delta
	var s: int = _gd.get("_seyrek")
	if s == 0:
		_i += 1
		if _i < GIZLI_KARE and not k.is_visible_in_tree():
			say[1] += 1
			return -1.0
	elif s >= SEYREK_EN_AZ and (int(_gd.get("_kare")) + 1 + int(_gd.get("_faz"))) % s != 0:
		say[1] += 1
		return -1.0
	_i = 0
	var d := _acc
	_acc = 0.0
	say[0] += 1
	return d

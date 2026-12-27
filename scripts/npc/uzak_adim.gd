extends RefCounted
## UZAK / KADRAJ DIŞI KİŞİNİN ADIMI (Person ve Soldier'ın ortak parçası). Modeli (GDeri) o karede yeniden çizilmeyecek kişinin görünmeyen
## bebeği de yürütülmez: birikmiş süre, modelin güncelleneceği karede tek adımda verilir; bebek ve model hep aynı karede kıpırdar.
## Yer değiştiren, dönen, alet sallayan ve yakındaki (GDeri seyrek < SEYREK_EN_AZ) kişi eskisi gibi her karede. KISI_SEYREK0=1: eskisi

const SEYREK_EN_AZ := 3        # GDeri en az bu kadar karede bir güncelliyorsa
const GIZLI_KARE := 10         # görünmeyen kişinin adımı bu kadar karede bir
const DONME := 0.0015          # rad: son adımda gövdesi bundan çok dönen kişi dönüşünü bitirene dek her karede
static var acik := not OS.has_environment("KISI_SEYREK0")
static var say := PackedInt64Array([0, 0])      # ölçüm: atılan ve atlanan adımlar

var atlanan := 0.0              # sure()'nin verdiği adımdan önce sayılmamış süre (yalnız saat için; yürüyüşe başlayanda)
var _gd: Node = null
var _bak := 0
var _acc := 0.0
var _yer := Vector3.INF
var _aci := Vector3.INF
var _i := 0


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

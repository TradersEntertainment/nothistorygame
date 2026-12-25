extends Node
## Kıyı bölümünün (2, 18, 18b, 31o Eyüp) KENDİ arazisinin zemini: dünyanın paleti + kıyı bandı (ıslak koyu şerit, kum-çakıl
## geçişi, köpük). Bölüm ortak malzemeye su yüksekliği yazıyordu, ardından kurulan dünya (SiegeField) onu siliyordu: bant hiç
## çizilmiyordu. Ortak malzemeye yazmak da olmaz (bütün ova kumsala döner). Aşınma maskesi ortak malzemeye bağlanır ve bölüm
## kurulduktan sonra da büyür: bu düğüm onu kopyaya taşır. Sahibiyle birlikte ölür.

const MASKE := ["asinma", "asinma_alan", "asinma_acik"]

var mat: ShaderMaterial
var _t := 0.0


static func kur(sahip: Node, ek: Dictionary) -> ShaderMaterial:
	var n = load("res://scripts/level/kiyi_zemin.gd").new()
	n.name = "KiyiZemin"
	n.mat = load("res://scripts/level/zemin.gd").kopya("kusatma")
	for k: String in ek:
		n.mat.set_shader_parameter(k, ek[k])
	sahip.add_child(n)
	return n.mat


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.4
	var o: ShaderMaterial = load("res://scripts/level/zemin.gd").malzeme()
	for k: String in MASKE:
		var v: Variant = o.get_shader_parameter(k)
		if v != null and v != mat.get_shader_parameter(k):
			mat.set_shader_parameter(k, v)

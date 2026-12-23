extends Node
## Nöbet yerinde ayaküstü konuşan (18B, yeni set): yanındakine dönük durur, ara ara el kol hareketi yapar. Ses ve replik yok, yalnız hareket.

const JEST := ["point", "shrug", "nod", "point", "nod", "shrug"]
var _t := 1.0
var _i := 0


func _process(delta: float) -> void:
	var p := get_parent() as Person
	if p == null or p.rig == null or not p.is_visible_in_tree():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = randf_range(1.6, 3.2)
	p.emote(JEST[_i % JEST.size()])
	_i += 1

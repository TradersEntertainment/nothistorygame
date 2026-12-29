class_name Cevre
extends Node
## ÇEVRE SAVAŞI: uzaktaki toplar ara ara ateş eder, gülleleri surun başka yerine vurur. Tanımdan ("cevre"); yeni malzeme ya da ışık istemez
## (Efekt puf havuzu). Ağır çekimde ve havuz doluyken bekler ki asıl atışın dumanı eksilmesin.

var _d: Demo
var _a: Dictionary
var _t := 3.0
var _r := RandomNumberGenerator.new()


func kur(d: Demo, a: Dictionary) -> void:
	_d = d
	_a = a
	_r.seed = 7
	set_process(not a.is_empty())


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or Engine.time_scale < 0.9 or _d.efekt.dinle() > 40:
		return
	_t = _r.randf_range(_a["ara"][0], _a["ara"][1])
	var q: Array = _a["toplar"][_r.randi() % (_a["toplar"] as Array).size()]
	var yer := _d.saha.yer(Vector3(q[0], 0.0, q[1]))
	yer.y = _d.saha.zemin_y(yer.x, yer.z) + 1.3
	_d.efekt.uzak_top(yer, Vector3.FORWARD)
	_d.ses.cal("top_uzak", -13.0, _r.randf_range(0.9, 1.1), yer)
	await _d.bekle(float(_a["gecikme"]))
	if Engine.time_scale > 0.9:
		var v: Array = _a["vuruslar"][_r.randi() % (_a["vuruslar"] as Array).size()]
		_d.efekt.uzak_vurus(Vector3(v[0], v[1], float(_d.saha.sur["dis_z"][1])))

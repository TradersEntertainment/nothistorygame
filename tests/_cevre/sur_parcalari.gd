extends Node3D
## Ortak sur parçaları bölümsüz, boş bir sahnede kendi başına çalışıyor mu (merdiven_itme, sur_tamiri, yag_dokme, elde_yuk).
##   SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/sur_parcalari.tscn
const Itme := preload("res://scripts/level/merdiven_itme.gd")
const Tamir := preload("res://scripts/level/sur_tamiri.gd")
const Yag := preload("res://scripts/level/yag_dokme.gd")
const YOL := 6.0
var p: Player
var h: Hud
var hata := 0


func _say(ad: String, tamam: bool, ek := "") -> void:
	print("PARCA %s %s %s" % ["TAMAM" if tamam else "HATA", ad, ek])
	if not tamam:
		hata += 1


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func _ready() -> void:
	h = Hud.new()
	add_child(h)
	p = Player.new()
	add_child(p)
	Props.solid(self, Vector3(60, 1, 60), Vector3(0, -0.5, 0), Color.GRAY)
	Props.solid(self, Vector3(20, 1, 3), Vector3(0, YOL - 0.5, 0), Color.GRAY)      # yürüyüş yolu
	await _bekle(0.5)
	# 1) merdiven
	var m := Ladder.new(YOL + 0.6, 15.0)
	m.position = Vector3(0, 0, 1.5 + (YOL + 0.6) * sin(deg_to_rad(15.0)) + 0.1)
	add_child(m)
	var oldu := [0]
	var it := Itme.kur(self, m, {"yeniden": 1.5, "itildi": func(_m: Ladder) -> void: oldu[0] += 1})
	var ust := m.point_at(m.height)
	p.global_position = Vector3(ust.x, YOL + 0.05, ust.z - 1.6)
	p.face(ust + Itme.disari(m) * 2.0)
	await _bekle(0.4)
	Input.action_press("interact")
	await _bekle(0.5)
	_say("merdiven_el", p.has_meta("merdiven_it"), "uzaklik %.2f goz %.2f" % [Vector2(p.global_position.x - ust.x, p.global_position.z - ust.z).length(), p.eye_height])
	await _bekle(0.9)
	Input.action_release("interact")
	_say("merdiven_itildi", oldu[0] == 1 and it.itilen == 1, "egim %.0f" % rad_to_deg(m.rotation.x))
	await _bekle(1.6)
	_say("merdiven_birakti", not p.has_meta("merdiven_it") and absf(p.eye_height - p.eye_rest) < 0.1, "goz %.2f" % p.eye_height)
	await _bekle(2.0)
	_say("merdiven_yeniden", absf(m.rotation.x) < 0.02)
	# 2) tamir
	p.global_position = Vector3(0, 0.05, -8)
	var bitti := [false]
	var t := Tamir.kur(self, Vector3(0, 0, -14), {"adet": 4, "bitti": func() -> void: bitti[0] = true})
	await _bekle(0.3)
	_say("tamir_yanlis", not t.koy())
	for i in 4:
		var tur: String = t.siradaki()
		p.interacted.emit(t._kimlik("al", tur))
		_say("tamir_al_" + tur, t.elde == tur and p.hiz() < 1.0 and p.free_hold != Vector3.INF)
		await _bekle(0.1)
		p.interacted.emit(t._kimlik("koy", ""))
		await _bekle(0.7)
	_say("tamir_bitti", bitti[0] and t.konan == 4 and t.elde == "" and p.hiz() == 1.0, "sutun %s" % [t._sutun])
	_say("tamir_fazlasi", not t.al("barrel"))
	# 3) yağ
	var y := Yag.kur(self, Vector3(6, YOL, 0.2), {"ara": 1.0})
	await _bekle(2.4)
	var d: Vector3 = y.dip()
	_say("yag_dip", absf(d.y) < 0.1 and d.z > 2.0, str(d.snapped(Vector3.ONE * 0.1)))
	_say("yag_bos_dokmez", y.dokum == 0)
	p.interacted.emit(y._kimlik())
	_say("yag_dokuldu", y.dokum == 1)
	await _bekle(4.5)
	var a := Duelist.new({"coat": Color("6a4a3a"), "hat": "azap"}, "kilij", 0.4, false)
	a.team = 1
	a.position = d
	add_child(a)
	await _bekle(1.5)
	_say("yag_dusman_gelince", y.dokum == 2, "can %.0f/%.0f" % [a.hp, a.max_hp])
	print("PARCA BITTI hata=%d" % hata)
	get_tree().quit(0 if hata == 0 else 1)

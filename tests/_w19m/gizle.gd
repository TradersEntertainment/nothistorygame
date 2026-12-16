extends Node3D
## W19M (mv2 sınamasının kopyası): Tripo tepki klibi sürerken kişi gizlenirse await emote() ne zaman döner? (gizle=0: gizlenmez, karşılaştırma)
var s: Person
var t := 0.0
var gizle := true
var cagrildi := false
var gizlendi := false
var acildi := false

func _ready() -> void:
	GameState.autotest = true
	for a in OS.get_cmdline_user_args():
		if a == "gizle=0":
			gizle = false
	KumOva.kur(self)
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(0, 1.5, 4.0)
	kam.look_at(Vector3(0, 1.1, 0))
	kam.current = true
	s = Person.new({"coat": Color("6a5a4a"), "pants": Color("3a3a3a"), "hat": "none"})
	s.set_meta("gderi_model", "nihat2")
	s.set_meta("no_chat", true)
	s.set_meta("no_talk", true)
	add_child(s)

func _cagir() -> void:
	print("GIZLE emote bas t=%.2f" % t)
	await s.emote("nod")
	print("GIZLE emote dondu t=%.2f" % t)

func _process(d: float) -> void:
	t += d
	if t > 1.5 and not cagrildi:
		cagrildi = true
		_cagir()
	if gizle and t > 2.3 and not gizlendi:
		gizlendi = true
		s.visible = false
		print("GIZLE gizlendi t=%.2f anim=%s" % [t, str(s.get_node("GDeri").get("_anim"))])
	if gizle and t > 7.0 and not acildi:
		acildi = true
		s.visible = true
		print("GIZLE acildi t=%.2f" % t)
	if t > 9.0:
		get_tree().quit()

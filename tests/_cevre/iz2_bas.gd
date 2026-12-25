extends Node
## Geçici mantık denemesi: masaya konan eşyanın akıbeti ve küpün üç hâli.
func _ready() -> void:
	var hata := 0
	GameState.bag.assign(["cologne", "cube", "tape"])
	GameState.flags["start_bag"] = ["cologne", "cube", "tape", "lighter"]
	GameState.spend("tape", "urban_cannon_6a")
	GameState.bag.append("lighter")
	GameState.give("lighter", "giustiniani", "lighter_giust_6b")
	GameState.gain("lighter", "giust_back_26")
	GameState.pocket_add("tezkire", "tezkire_12")
	GameState.pocket_add("guest_pass", "permit_6b")
	GameState.pocket_use("guest_pass", "pass_25")
	var kart := func(id: String) -> String: return tr("UI_CH15_HATIRA_KART") % tr(Items.name_key(id))
	for d: Array in [["lighter", "lighter", kart.call("lighter")], ["lighter", "", tr("FATE26_LIGHTER_GIUST_BACK_26")], ["lighter", "?", tr("FATE26_LIGHTER_GIUST_BACK_26")],
			["cologne", "cologne", kart.call("cologne")], ["cube", "cube", tr("FATE26_CUBE_KEPT")], ["cube", "?", tr("FATE26_CUBE_KEPT")], ["cube", "", ""], ["cube", "tape", ""],
			["tape", "tape", tr("FATE26_TAPE_URBAN_CANNON_6A")], ["tezkire", "tezkire", kart.call("tezkire")], ["tezkire", "", tr("FATE26_TEZKIRE_KEPT")],
			["guest_pass", "guest_pass", kart.call("guest_pass")], ["guest_pass", "", tr("FATE26_GUEST_PASS_PASS_25")]]:
		var t := ItemFates.trace(d[0], true, true, d[1])
		if t != d[2]:
			hata += 1
			print("IZ2 YANLIS ", d, " -> ", t)
	print("IZ2 satir: ", ItemFates.line("guest_pass", "guest_pass"), " / ", ItemFates.line("guest_pass"))
	for hal: int in 3:
		for yuz: int in [EsyaModel.KUP_ON, EsyaModel.KUP_UST]:
			var n := EsyaModel.kup(hal)
			EsyaModel.kup_boya(n, hal, yuz)
			var y := {}
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				if m.has_meta("kup"):
					var f: int = int(m.get_meta("kup")) / 9
					if not y.has(f):
						y[f] = {}
					y[f][(m.material_override as StandardMaterial3D).albedo_color.to_html(false)] = true
			var tek: Array = []
			for f: int in y:
				if y[f].size() == 1:
					tek.append(f)
			var kopya := n.duplicate()
			var km := 0
			for m: Node in kopya.find_children("*", "MeshInstance3D", true, false):
				km += int(m.has_meta("kup"))
			print("IZ2 kup hal=%d yuz=%d tek_renk=%s kopyada_isaret=%d" % [hal, yuz, tek, km])
			if tek.size() != [0, 1, 6][hal] or (hal == 1 and tek != [yuz]) or km != 54:
				hata += 1
			n.free()
			kopya.free()
	print("IZ2 hata=", hata)
	get_tree().quit()

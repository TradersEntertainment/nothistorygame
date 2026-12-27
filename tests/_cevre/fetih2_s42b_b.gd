extends RefCounted
# 42b kısa: halkaya girince yazı kalkıyor mu, Leon kılıcı çağrılınca getiriyor mu, merdivenden sonra Leon'un önünde durunca adım bitiyor mu
var o
var ch
var pl

func basla_bekle(f: Callable, d: Dictionary) -> void:
	await f.call()
	d["bitti"] = true

func e(ad := "interact") -> void:      # gerçek tuş gibi: karenin başında işlenir
	var ev := InputEventAction.new()
	ev.action = ad
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 4:
		await o.get_tree().process_frame
	ev = InputEventAction.new()
	ev.action = ad
	ev.pressed = false
	Input.parse_input_event(ev)
	await o.get_tree().process_frame

func k(oo, c, p):
	o = oo
	ch = c
	pl = p
	o.film = 0.0
	o.gec = false
	o.ek = func(): return "ders=%s itilen=%d leon=%s" % [ch.drill.phase, ch.pushed, str(ch.yard.to_local(ch.leon.global_position).snapped(Vector3.ONE * 0.1))]
	await o.kadar(func(): return not pl.frozen, 90.0)
	pl.global_position = ch.giust.global_position + Vector3(-3.0, 0.1, 9.0)
	await o.git(func(): return ch.giust.global_position, 20.0, false, 3.4)
	o.gec = true
	await o.evre("walk", 60.0)
	o.gec = false
	await o.kare("yuru")
	await o.git(ch.yard.at(Vector3(0.6, 0, 8.2)), 14.0, true, 0.8)
	await o.git(ch.yard.at(Vector3(-0.8, 0, 4.4)), 14.0, true, 0.8)
	for n in 12:
		await o.bak(ch.leon.global_position + Vector3(0, 1.2, 0), 0.25)
		if ch.drill._kilic_kutu != null and pl.focus_id == "talim_kilic":
			break
		await o.bekle(1.2)
	await o.kadar(func(): return pl.focus_id == "talim_kilic", 15.0)
	await e()
	await o.bekle(1.0)
	await o.kare("alindi")
	var ku: Vector3 = ch.yard.at(TrainingYard.DRILL_AT)
	await o.git(ku + (ku - ch.yard.at(Vector3(-0.8, 0, 4.4))).normalized() * -0.6, 10.0, false, 0.6)
	await o.bak(ku + Vector3(0, 1.2, -1.6), 0.3)
	await o.bekle(0.6)
	await o.kare("kukla")
	o.gec = true
	await o.kadar(func(): return ch.phase == "drill", 60.0)
	await o.bekle(1.0)
	var it := {}
	basla_bekle(ch._push_drill, it)
	for tur in 7:
		if ch.pushed >= 2:
			break
		await o.bekle(0.5)
		pl.global_position = ch._head() + Vector3(0, 0.05, 0)
		await o.bak(ch.yard.ladder.point_at(2.0), 0.3)
		var once: int = ch.pushed
		await o.kadar(func(): return ch._climb_t > 2.0 and not ch._kuruldu, 60.0)
		Input.action_press("interact")
		await o.kadar(func(): return ch.pushed > once or ch._climb_t < 1.0, 6.0)
		Input.action_release("interact")
	print("FO ITILEN %d" % ch.pushed)
	await o.kadar(func(): return ch.hud._objective_text() == ch.tr("UI_OBJ_TALIM_DON") if ch.hud.has_method("_objective_text") else true, 5.0)
	await o.bekle(3.0)
	# Leon'un tam önüne inilir: işaret onun üstünde, adım burada bitmeli
	var on: Vector3 = ch.leon.global_basis.z
	pl.global_position = ch.leon.global_position + Vector3(on.x, 0, on.z).normalized() * 2.2 + Vector3(0, 0.1, 0)
	await o.bak(ch.leon.global_position + Vector3(0, 1.4, 0), 0.3)
	await o.kare("onunde")
	var bitti: bool = await o.kadar(func(): return it.has("bitti"), 25.0)
	print("FO DON bitti=%s" % bitti)
	await o.kare("don")

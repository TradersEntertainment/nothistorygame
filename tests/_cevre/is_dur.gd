extends RefCounted
# IS (kus.sh senaryosu; boş duran oyuncunun gözünden kareler):
#   bash C:/oyun/arac/kus.sh <ad> <bölüm> --senaryo=C:/oyun/ot/tests/_cevre/is_dur.gd --sira=dur:120,oyna:60,erken:8,cek:20 ; "dur": oyuncu hiçbir iş yapmaz, yalnız başını --bak= ile verilen kişiye (ch'nin değişkeni) çevirir
# "erken": sahnedeki IsDurumu işlerini dünyada oyuncusuz bitirir, sonra durur; "cek": davulda Space'e basar (28o), kütük çıkınca bırakır
const IsDurumu = preload("res://scripts/level/is_durumu.gd")
var ch; var pl; var bak := ""; var mod := ""; var cekti := 0.0
func kos(t, c, p, h):
	ch = c; pl = p; bak = t.a.get("bak", "")
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string("C:/oyun/kare/oyn/s/kus_oyna.gd")
	g.reload()
	ch.get_tree().process_frame.connect(_kare.bind(h))
	# --dek=dalga (ve --autotest): bölümün botu o IsDurumu işi başlayana dek oynar, sonra yönetim gerçek oyuncuya geçer
	if t.a.has("dek"):
		var bek := 0.0
		while bek < 400.0:
			await t.bekle(0.05); bek += 0.05
			if ch.get_tree().get_nodes_in_group("is_durumu").any(func(n): return str(n.get("ad")).begins_with(t.a["dek"])): break
		GameState.autotest = false; Engine.time_scale = 1.0
		for cc in h.get_children():
			if cc is Duel: cc.god = false
		print("OYN DEVIR %s %.0f sn" % [t.a["dek"], bek])
	var ad: String = t.a["ad"]
	var i := 0
	for x: String in str(t.a["sira"]).split(","):
		i += 1
		mod = x.get_slice(":", 0)
		t.a["mod"] = "dur" if mod in ["erken", "cek"] else mod
		t.a["sure"] = x.get_slice(":", 1); t.a["ad"] = "%s_%d" % [ad, i]
		print("OYN SIRA %s" % x)
		if mod == "erken":
			while pl.frozen or h.chain_busy(): 
				if h.line_open: await t.bas("advance", 0.04)
				await t.bekle(0.2)
			for n in ch.get_tree().get_nodes_in_group("is_durumu"):
				print("OYN ERKEN %s tanimli=%s" % [n.get("ad"), n.call("erken_bitir")])
		await g.new().kos(t, ch, pl, h)
func _kare(h):
	if not is_instance_valid(ch) or pl.frozen: return
	if mod == "cek" and ch.get("meter") and ch.meter.enabled and not ch.need_roller and Time.get_ticks_msec() / 1000.0 - cekti > 0.6 \
			and ch.meter.phase > RowMeter.WIN_A + 0.02 and ch.meter.phase < RowMeter.WIN_B - 0.02:
		cekti = Time.get_ticks_msec() / 1000.0
		ch.meter.press()
	if mod == "oyna" or bak == "": return
	var k = null
	if bak == "melee":      # yanındaki dosta bakar
		var m = ch.get_node_or_null("Melee")
		if m and is_instance_valid(m):
			var y = IsDurumu.yakindan(m.allies.filter(func(a): return is_instance_valid(a) and a.alive()), pl)
			if y.is_empty(): y = IsDurumu.yakindan(m.foes.filter(func(a): return is_instance_valid(a) and a.alive()), pl)
			if not y.is_empty(): k = y[0]
	elif bak == "dost":
		var y = IsDurumu.yakindan(ch.get_tree().get_nodes_in_group("dost_tepki").map(func(n): return n.get("kisi")), pl)
		if not y.is_empty(): k = y[0]
	else: k = ch.get(bak)
	if k is Node3D and is_instance_valid(k) and k.visible: pl.face(k.global_position + Vector3(0, 1.0, 0))

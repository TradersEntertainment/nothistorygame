extends RefCounted
## Tempo denetimi: botun koşusunda OYUNCUNUN etkileşimsiz geçirdiği en uzun yerler (saniye ve metre).
## Koşturan: arac/tempo.sh <bolum…> (tests/_cevre/oyn_kare senaryosu; bot hızlı oynar, süre sanal saatle hesaplanır):
##   replik = harf sayısı / 14 + 0,6 sn;  botun ışınlandığı yol = metre / yürüme hızı;  gerisi oyunun kendi saniyesi
## TEMPO bos   : arada hiçbir şey olmayan süre (replik, hedef, istem, seçim, ani uyarı, dövüş, gösterge yok)
## TEMPO izle  : oyuncunun hiçbir şey yapmadığı süre (replikler sürse de): yürümedi, seçmedi, basmadı

class Olcer extends Node:
	const HARF_SN := 14.0
	const YURU := 3.2
	var t := 0.0
	var bos0 := 0.0
	var bos_m := 0.0
	var bos_ad := "baslangic"
	var izle0 := 0.0
	var izle_n := 0
	var izle_ad := "baslangic"
	var L := {"bos": [], "izle": []}
	var son := {}
	var yer := Vector3.INF
	var serbest_m := 0.0
	var kara_ms := -9999
	var hud: Node
	var pl: Node3D

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _bos(ad: String) -> void:
		if t - bos0 > 4.0:
			L["bos"].append([t - bos0, bos_m, "%s -> %s" % [bos_ad, ad]])
		bos0 = t
		bos_m = 0.0
		bos_ad = ad

	func _yap(ad: String) -> void:
		if t - izle0 > 8.0:
			L["izle"].append([t - izle0, float(izle_n), "%s -> %s" % [izle_ad, ad]])
		izle0 = t
		izle_n = 0
		izle_ad = ad

	func _satir(key: String) -> void:
		_bos("replik " + key)
		t += tr(key).length() / HARF_SN + 0.6
		bos0 = t
		izle_n += 1

	func _process(delta: float) -> void:
		if get_tree().paused:
			return
		t += minf(delta, 0.2)
		var h := get_tree().get_first_node_in_group("hud")
		if h != hud:
			hud = h
			if h and h.has_signal("line_shown"):
				h.connect("line_shown", _satir)
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p != pl:
			pl = p
			yer = Vector3.INF
			if p and p.has_signal("interacted"):
				p.connect("interacted", func(id): _bos("etkilesim " + str(id)); _yap("etkilesim " + str(id)))
		if hud == null or pl == null:
			return
		var fade = hud.get("_fade")
		if fade is ColorRect and fade.visible and fade.color.a > 0.3:
			kara_ms = Time.get_ticks_msec()
		for w: Array in [["_objective", "hedef", false], ["_prompt", "istem", false], ["_qte", "ani", true]]:
			var l = hud.get(w[0])
			var tx: String = l.text if l is Label and l.is_visible_in_tree() else ""
			if son.get(w[0], "") != tx:
				son[w[0]] = tx
				if tx != "":
					_bos("%s '%s'" % [w[1], tx.replace("\n", " ").left(48)])
					if w[2]:
						_yap("ani uyari")
		var cb = hud.get("_choice_box")
		var secim: bool = cb is Control and cb.visible and cb.get_child_count() > 0
		if secim != son.get("secim", false):
			son["secim"] = secim
			_bos("secim")
			_yap("secim")
		var olcer := false
		for c in hud.get_children():
			if (c is KickMeter or c is RowMeter or c is BalanceMeter or c is RadioTuner or c is MiniGame) and c.visible or c is GunDrill and c.active:
				olcer = true
		if olcer or bool(pl.get("combat")):
			bos0 = t
			bos_m = 0.0
			bos_ad = "gosterge/dovus"
			izle0 = t
			izle_n = 0
			izle_ad = "gosterge/dovus"
		var y := pl.global_position
		if yer != Vector3.INF and not pl.get("frozen") and Time.get_ticks_msec() - kara_ms > 400:
			var m := Vector2(y.x - yer.x, y.z - yer.z).length()
			if m > 0.001:
				bos_m += m
				serbest_m += m
				if m > 0.6:
					t += m / YURU
				if serbest_m > 2.0:
					serbest_m = 0.0
					_yap("yurudu %d,%d" % [int(y.x), int(y.z)])
		yer = y

	func _exit_tree() -> void:
		_bos("son")
		_yap("son")
		for k in ["bos", "izle"]:
			var a: Array = L[k]
			a.sort_custom(func(x, z): return x[0] > z[0])
			for r: Array in a.slice(0, 4):
				print("TEMPO %s %5.1f sn %3d %s | %s" % [k, r[0], int(r[1]), "m" if k == "bos" else "replik", r[2]])
		print("TEMPO toplam %.0f sn" % t)


## Süre sınırı (--sinir, gerçek sn): ağır bölüm bitmeden kesilirse de o ana kadarki ölçüm yazılsın
func kos(t: Node, _ch, _pl, _hud) -> void:
	var o := Olcer.new()
	t.get_tree().root.add_child(o)
	var sinir := 380000
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--sinir="):
			sinir = int(s.trim_prefix("--sinir=")) * 1000
	while Time.get_ticks_msec() < sinir:
		await t.get_tree().process_frame
	print("TEMPO yarim: süre doldu, bölüm bitmedi")
	o.free()

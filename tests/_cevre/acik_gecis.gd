extends Node3D
## Örtülü geçişin görüntüsüz mantık denemesi: bash arac/bassiz.sh res://tests/_cevre/acik_gecis.tscn bolum=12  (sonra 35, 4, 67, 8)
## Bu sahne "dünya", acik_gecis_ic.tscn "bölüm". Sürücü (Surucu) kökte durur, sahne değişimlerinden sağ çıkar.
const GECIS := preload("res://scripts/acikdunya/ortulu_gecis.gd")
const KAPI := preload("res://scripts/acikdunya/gecis_kapisi.gd")
const IC := "res://tests/_cevre/acik_gecis_ic.tscn"
const BEN := "res://tests/_cevre/acik_gecis.tscn"
static var surucu: Node
var player: Player
var hud: Hud
var uyudu := 0
var uyandi := 0


func _ready() -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(120, 1, 120)
	c.shape = s
	b.add_child(c)
	b.position.y = -0.5
	add_child(b)
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.global_position = Vector3(0, 0.05, 0)
	if surucu == null:
		hud.set_fade(0.0)
		surucu = Surucu.new()
		get_tree().root.add_child.call_deferred(surucu)


func gecis_uyu() -> void:
	uyudu += 1


func gecis_uyan() -> void:
	uyandi += 1


class Surucu extends Node:
	var n_iyi := 0
	var n_kotu := 0

	func bak(ad: String, k: bool, ek := "") -> void:
		if k:
			n_iyi += 1
		else:
			n_kotu += 1
		print("GECISDENE %s %s %s" % ["TAMAM" if k else "KALDI", ad, ek])

	func bekle(k: Callable, sn := 14.0) -> bool:
		var t := Time.get_ticks_msec()
		while not bool(k.call()):
			if Time.get_ticks_msec() - t > sn * 1000.0:
				return false
			await get_tree().process_frame
		return true

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		print("GECISDENE acilis_ms=%d" % Time.get_ticks_msec())
		await get_tree().create_timer(0.3).timeout
		# Yavaş makinede hepsi tek koşuya sığmaz: "-- bolum=12" yalnız 1. ve 2. parçayı dener
		var b := "1235"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("bolum="):
				b = a.trim_prefix("bolum=")
		for i in b:
			if i in "34" and get_tree().current_scene.scene_file_path != BEN:      # önceki parça "bölümde" bitmiş olabilir
				GameState.flags.erase("acik_donus")
				get_tree().change_scene_to_file(BEN)
				await get_tree().create_timer(0.3).timeout
				get_tree().current_scene.hud.set_fade(0.0)
			await [_bir, _iki, _uc, _dort, _bes, _alti, _yedi, _sekiz][int(i) - 1].call()
		print("GECISDENE SONUC iyi=%d kotu=%d" % [n_iyi, n_kotu])
		get_tree().quit(0 if n_kotu == 0 else 1)

	## 1: dünyadan bölüme
	func _bir() -> void:
		var d: Node = get_tree().current_scene
		var pl: Player = d.player
		pl.rotation.y = 0.5 + 0.3                       # kapı yönü 0,5; oyuncu 0,3 sola bakıyor
		pl.camera.rotation.x = -0.2
		GameState.bag.assign(["chickpeas", "cube"])
		pl.held = 1
		var z0 := pl.global_position
		GECIS.hazirla(IC, {})
		bak("hazir", GECIS.hazir_mi(IC))
		var g: Node = GECIS.gec(IC, {"tur": "cadir", "yon": 0.5, "esik": Vector3(0, 0, -1)})
		bak("basladi", g != null and GECIS.suren() == g)
		bak("ikinci_gec_yok", GECIS.gec(IC, {}) == null)
		bak("menu_kilitli", GameState.changing)
		var iz: Array = []
		g.kapandi.connect(func() -> void: iz.append("kapandi"))
		g.sahne_hazir.connect(func(_s: Node) -> void: iz.append("hazir"))
		g.acildi.connect(func() -> void: iz.append("acildi"))
		g.bitti.connect(func() -> void: iz.append("bitti"))
		var yurudu := [0.0]
		var goz := [9.0]
		var us := [0]
		while iz.is_empty():
			if is_instance_valid(pl):
				yurudu[0] = Vector2(pl.global_position.x - z0.x, pl.global_position.z - z0.z).length()
				goz[0] = minf(goz[0], pl.eye_height)
			await get_tree().process_frame
		bak("yurudu", yurudu[0] > 0.8 and yurudu[0] < 2.4, "%.2f m" % yurudu[0])
		bak("egildi", goz[0] < 1.52, "%.2f" % goz[0])
		bak("ortu_kapali", g._c != null and is_equal_approx(float(g._c._mat.get_shader_parameter("p")), 1.0))
		await bekle(func() -> bool: return "hazir" in iz)
		var yeni: Node = get_tree().current_scene
		bak("sahne_degisti", yeni.scene_file_path == IC)
		var h: Hud = yeni.hud
		bak("karartma_gorunmez", not h._fade.visible and h._fade.color.a > 0.9)
		bak("ortu_hudda", is_instance_valid(g._c.kok) and g._c.kok.get_parent() == h and g._c.kok.get_index() == h._fade.get_index() + 1)
		var once := "acildi" in iz
		await get_tree().create_timer(0.3).timeout
		bak("kart_surerken_kapali", not once and not ("acildi" in iz) and h._card.get_child_count() > 0)
		await bekle(func() -> bool: return "acildi" in iz)
		bak("bakis_tasindi", absf(wrapf(yeni.player.rotation.y - (yeni.YAW + 0.3), -PI, PI)) < 0.02, "%.3f" % yeni.player.rotation.y)
		bak("egim_tasindi", yeni.player.camera.rotation.x < -0.05, "%.3f" % yeni.player.camera.rotation.x)
		var kok: Node = g._c.kok
		await bekle(func() -> bool: return "bitti" in iz)
		await get_tree().process_frame
		await get_tree().process_frame
		bak("sira", iz == ["kapandi", "hazir", "acildi", "bitti"], str(iz))
		bak("temiz", GECIS.suren() == null and not is_instance_valid(kok) and h._fade.visible and not GameState.changing)
		bak("eldeki", String(GameState.flags.get("held_item_scene", "")) == IC.get_file().get_basename())
		us[0] = 0
		var dn: Dictionary = GECIS.donus()
		bak("donus_yazildi", String(dn.get("yol", "")) == BEN)
		bak("donus_jsona_uygun", JSON.parse_string(JSON.stringify(GameState.flags["acik_donus"])) is Dictionary)

	## 2: bölümden dünyaya (yeniden kurulan dünya): kapının önü, sırt kapıya
	func _iki() -> void:
		var g: Node = GECIS.cik({"tur": "sis"})
		bak("cik_basladi", g != null)
		await g.bitti
		await get_tree().process_frame
		var d: Node = get_tree().current_scene
		var pl: Player = d.player
		bak("dunyada", d.scene_file_path == BEN)
		# kapı (0,0,-1), içeri bakış 0,5: önü 1,4 m dışarıda
		var bk := Vector3(0, 0, -1) + Vector3(sin(0.5), 0, cos(0.5)) * 1.4
		bak("kapinin_onunde", Vector2(pl.global_position.x - bk.x, pl.global_position.z - bk.z).length() < 0.15, str(pl.global_position))
		bak("sirti_kapiya", absf(wrapf(pl.rotation.y - (0.5 + PI), -PI, PI)) < 0.75, "%.2f" % pl.rotation.y)
		bak("dunya_karanlik_degil", d.hud._fade.color.a < 0.05 and d.hud._fade.visible)
		bak("yururluk", not pl.frozen and pl.move_mode == "walk")

	## 3: uyutulan dünya: aynı düğüm geri gelir, kurulum yok
	func _uc() -> void:
		var d: Node = get_tree().current_scene
		var no := d.get_instance_id()
		var d_kip: int = d.hud.process_mode
		GameState.current_chapter = 9
		var is_n := [0]                                  # bölümün süren işi: her karede bekler (bölümlerin hepsi böyle)
		d.set_meta("sur", true)
		var surec := func() -> void:
			while d.has_meta("sur"):
				await d.get_tree().process_frame
				is_n[0] += 1
		surec.call()
		var kisi := Node3D.new()                         # oyuncuyu kişi kümesine koymak olmaz: Player kişilerden itilir, kendi kendini iter
		d.add_child(kisi)
		kisi.position = Vector3(8, 0, 8)
		kisi.add_to_group("persons")
		d.player.camera.rotation.x = -0.1
		var g: Node = GECIS.gec(IC, {"tur": "kapi", "yon": 0.0, "esik": Vector3(0, 0, -5), "sakla": true})
		await g.bitti
		bak("uyudu", is_instance_valid(d) and GECIS._uyuyan(BEN) == d and d.uyudu == 1 and get_tree().current_scene.scene_file_path == IC)
		bak("uyuyan_canta_dinlemez", GameState.bag_changed.get_connections().all(func(c: Dictionary) -> bool:
			var o: Object = (c["callable"] as Callable).get_object()
			return not (o is Node) or not d.is_ancestor_of(o)))
		GameState.current_chapter = 5
		var n0: int = is_n[0]
		await get_tree().create_timer(0.2).timeout
		bak("bekleyen_is_olmez", is_n[0] > n0, "%d" % (is_n[0] - n0))
		bak("uyuyan_kumede_yok", get_tree().get_nodes_in_group("player").size() == 1 and get_tree().get_nodes_in_group("hud").size() == 1 and get_tree().get_nodes_in_group("persons").is_empty())
		bak("uyuyan_durur", not d.can_process() and not d.hud.can_process() and d.get_viewport() != get_viewport() and d.player.get_world_3d() != get_tree().current_scene.player.get_world_3d())
		var t := Time.get_ticks_msec()
		g = GECIS.cik({"tur": "kapi"})
		await g.sahne_hazir
		var kap: int = g.bekledi_ms
		await g.bitti
		await get_tree().process_frame
		var s: Node = get_tree().current_scene
		bak("ayni_dunya", s != null and s.get_instance_id() == no and s.uyandi == 1)
		bak("donus_beklemesiz", kap < 700, "%d ms" % kap)
		bak("yeri", s.player.global_position.distance_to(Vector3(0, 0.05, -3.6)) < 0.3, str(s.player.global_position))
		print("GECISDENE donus_ms=%d" % (Time.get_ticks_msec() - t))
		var p3: Player = s.player
		bak("uyanan_yurur", not p3.frozen and p3.move_mode == "walk" and is_equal_approx(p3.eye_height, Player.EYE), "goz=%.2f" % p3.eye_height)
		bak("uyanan_basi_dik", absf(p3.camera.rotation.x) < 0.1, "%.3f" % p3.camera.rotation.x)
		bak("uyanan_kumesinde", get_tree().get_nodes_in_group("player") == [p3] and kisi.is_in_group("persons") and s.can_process() and s.hud.process_mode == d_kip and s.get_parent() == get_tree().root)
		n0 = is_n[0]
		await get_tree().create_timer(0.2).timeout
		bak("uyanan_isi_surer", is_n[0] > n0 and p3.camera.is_current())
		d.remove_meta("sur")
		kisi.free()
		bak("uyanan_bolum_no", GameState.current_chapter == 9 and not GameState.flags.has("acik_sakli"))

	## 4: dünyadaki kapı: dışarı yürüyen geçmez, içeri yürüyen geçer; nöbetçi oyalar
	func _dort() -> void:
		var d: Node3D = get_tree().current_scene
		var pl: Player = d.player
		var g_: Array = [null]
		var k: Node3D = KAPI.kur(d, Transform3D(Basis.IDENTITY, Vector3(10, 0, 10)), IC, {"tur": "kapi", "yakin": 8.0})
		var yk := [0]
		k.yaklasti.connect(func() -> void: yk[0] += 1)
		k.gecti.connect(func(x: Node) -> void: g_[0] = x)
		pl.global_position = Vector3(10, 0.05, 8.8)          # içeriden dışarı (+Z)
		pl.move_mode = "script"
		pl.script_velocity = Vector3(0, 0, 2.5)
		await get_tree().create_timer(1.2).timeout
		bak("disari_yuruyen_gecmez", g_[0] == null and pl.global_position.z > 10.8, "z=%.1f" % pl.global_position.z)
		bak("yaklasti", yk[0] >= 1)
		k.acik = false
		pl.script_velocity = Vector3(0, 0, -2.5)
		await get_tree().create_timer(1.3).timeout
		bak("kapali_kapi", g_[0] == null)
		# nöbetçi "geç" deyince oyuncu eşiğin içindeyse dışarı çıkıp yeniden girmesi gerekmez
		pl.global_position = Vector3(10, 0.05, 10.6)
		var kp := [0]
		k.kapali_denendi.connect(func() -> void: kp[0] += 1)
		pl.script_velocity = Vector3(0, 0, -0.6)
		await bekle(func() -> bool: return pl.global_position.z < 10.35, 4.0)
		await get_tree().create_timer(0.15).timeout
		bak("kapali_bir_kez_soylenir", kp[0] == 1 and g_[0] == null, "%d" % kp[0])
		k.acik = true
		var oldu: bool = await bekle(func() -> bool: return g_[0] != null, 4.0)
		bak("iceri_yuruyen_gecer", oldu)
		if oldu:
			await g_[0].bitti
			await get_tree().process_frame
		var g: Node = GECIS.cik({"tur": "egil"})
		await g.acildi
		# dönen oyuncu örtü açılırken geri dönüp kapıdan girer: kapı ölmez, geçiş bitince başlar
		d = get_tree().current_scene
		pl = d.player
		k = KAPI.kur(d, Transform3D(Basis.IDENTITY, Vector3(-10, 0, -10)), IC, {"tur": "kapi", "yakin": 8.0})
		g_[0] = null
		k.gecti.connect(func(x: Node) -> void: g_[0] = x)
		pl.global_position = Vector3(-10, 0.05, -9.4)
		pl.move_mode = "script"
		pl.script_velocity = Vector3(0, 0, -1.6)
		await g.bitti
		await get_tree().create_timer(0.3).timeout
		bak("geri_donen_girer", g_[0] != null and pl.global_position.z < -10.0, "z=%.2f" % pl.global_position.z)
		if g_[0] != null:
			await g_[0].bitti
			await get_tree().process_frame
			g = GECIS.cik({"tur": "egil"})
			await g.bitti
			await get_tree().process_frame
		# nöbetçi: üst arama en az bir tur sürer, sonra geçilir
		d = get_tree().current_scene
		pl = d.player
		var a := Person.new({"coat": Color("7a2a24"), "hat": "bork", "mustache": true})
		a.position = Vector3(1.4, 0, -2.0)
		d.add_child(a)
		pl.global_position = Vector3(0, 0.05, 0)
		pl.rotation.y = 0.0
		await get_tree().create_timer(0.2).timeout
		g = GECIS.gec(IC, {"tur": "cadir", "yon": 0.0, "oyala": "hep", "nobetci": a})
		var en := 99.0
		var t := Time.get_ticks_msec()
		while g.evre == 0 and Time.get_ticks_msec() - t < 20000:
			if is_instance_valid(a):
				en = minf(en, a.global_position.distance_to(pl.global_position))
			await get_tree().process_frame
		bak("nobetci_yaklasti", en < 1.1, "%.2f m" % en)
		bak("nobetci_yokladi", g._oy != null and g._oy.tur_n >= 1, "tur=%d sn=%.1f" % [g._oy.tur_n, (Time.get_ticks_msec() - t) / 1000.0])
		await g.bitti
		g = GECIS.cik({"tur": "tekne", "oyala": "hep"})      # nöbetçisiz: ayağını silker
		await g.kapandi
		bak("silkeledi", g._oy != null and g._oy.tur_n >= 1)
		await g.bitti
		await get_tree().process_frame

	## 5: yükleme perdesinin yolu (oyundaki): GameState örtüyü perde gibi sürer, kurulumun nabzında örtü canlı kalır
	func _bes() -> void:
		var g: Node = (load("res://scripts/acikdunya/ortulu_gecis.gd") as GDScript).new()
		g.yol = IC
		get_tree().root.add_child(g)
		g.tur = "cadir"
		g._kapan()
		g.evre = 2
		g._kapali_t = Time.get_ticks_msec()
		g._son_ciz = g._kapali_t
		g._eski = get_tree().current_scene.get_instance_id()
		var p: LoadingScreen = g.PERDE.new()
		p.gecis = g
		GameState.add_child(p)
		GameState._loader = p
		GameState.changing = true
		LoadingScreen._last_pump = Time.get_ticks_msec()
		var cn := [0]
		GameState._change_with_loader(IC)
		await g.sahne_hazir
		cn[0] = g.cizim_n
		bak("perde_yerine_gecti", GameState._loader == null and LoadingScreen.current == null)
		bak("kurulumda_canli", g.cizim_n >= 8 and g.nabiz_en_ms < 700, "cizim=%d en_uzun=%d ms kapali=%d ms" % [g.cizim_n, g.nabiz_en_ms, g.bekledi_ms])
		await g.bitti
		await get_tree().create_timer(0.6).timeout
		bak("perde_silindi", not is_instance_valid(p) and not GameState.changing)
		# Süren geçiş yokken sıfır iş: kapı ve yükleyici uyur
		bak("bosta_is_yok", GECIS.suren() == null and (not is_instance_valid(GECIS._yuk) or not GECIS._yuk.is_processing()))

	## 6: sahneyi çağıran değiştirir: eski kök ağaçta kalır, yeni bölüm yanına eklenir; yeni bölümün oyuncusu bulunur
	func _alti() -> void:
		var d: Node = get_tree().current_scene
		var g: Node = GECIS.gec(IC, {"tur": "sis", "yon": 0.0, "degistir": func() -> void:
			var y: Node = (load(IC) as PackedScene).instantiate()
			get_tree().root.add_child(y)
			get_tree().current_scene = y})
		await g.sahne_hazir
		bak("eski_kok_duruyor", is_instance_valid(d) and d.is_inside_tree() and get_tree().current_scene.scene_file_path == IC)
		bak("yeni_oyuncu", g._pl == get_tree().current_scene.player and g._hud == get_tree().current_scene.hud)
		await g.bitti
		bak("kendin_degistir_bitti", not GameState.changing and GECIS.suren() == null)

	func _stub() -> bool:
		return GameState.has_signal("anket_bitti")

	## 7: sahnede kalan oyuncu, ön yükleme sırası, eldeki eşya, uyuyan dünyanın kayıtla silinmesi
	func _yedi() -> void:
		var pl: Player = get_tree().current_scene.player
		pl.frozen = false
		pl.rotation.y = 0.25
		pl.camera.rotation.x = -0.15
		var g: Node = GECIS.gec(IC, {"tur": "egil", "yon": 0.0, "degistir": func() -> void: await get_tree().process_frame})
		await g.bitti
		bak("yerinde_kalan_yurur", not pl.frozen and pl.move_mode == "walk" and is_equal_approx(pl.eye_height, Player.EYE))
		bak("yerinde_kalan_bakisi", absf(pl.rotation.y - 0.25) < 0.01 and absf(pl.camera.rotation.x + 0.15) < 0.01, "%.3f %.3f" % [pl.rotation.y, pl.camera.rotation.x])
		g = GECIS.gec(IC, {"tur": "sis", "yon": 0.0, "degistir": func() -> void: pl.frozen = true})
		await g.bitti
		bak("cagiranin_dondurdugu_kalir", pl.frozen)
		pl.frozen = false
		# Varılan sahnenin kapısı örtü daha açılmadan ön yükleme ister: geçiş bitince başlar, silinmez
		g = GECIS.gec(IC, {"tur": "sis", "yon": 0.0})
		g.sahne_hazir.connect(func(_s: Node) -> void: GECIS.hazirla(BEN, {}))
		await g.sahne_hazir
		bak("sirada_bekler", String(GECIS._yuk.yol) == IC)
		await g.bitti
		bak("sirada_baslar", String(GECIS._yuk.yol) == BEN, String(GECIS._yuk.yol))
		GECIS.vazgec(BEN)
		bak("vazgecti", String(GECIS._yuk.yol) == "")
		# eldeki
		await bekle(func() -> bool: return get_tree().current_scene.player.is_inside_tree())
		pl = get_tree().current_scene.player
		var e: Node = (load("res://scripts/acikdunya/ortulu_gecis.gd") as GDScript).new()
		get_tree().root.add_child(e)
		e.set_process(false)
		e._pl = pl
		for a: String in ["held_item", "held_item_scene", "acik_elde"]:
			GameState.flags.erase(a)
		GameState.bag.assign(["chickpeas", "cube"])
		pl.held = 1
		e.yol = "res://scenes/chapter20.tscn"
		e._eldeki_tasi()
		bak("savasta_el_bos", not GameState.flags.has("held_item_scene"))
		e.yol = "res://scenes/chapter12.tscn"
		e._eldeki_tasi()
		bak("eldeki_tasinir", GameState.flags.get("held_item", "") == "chickpeas" and GameState.flags.get("held_item_scene", "") == "chapter12")
		GameState.flags["acik_elde"] = "%s:chickpeas" % IC.get_file().get_basename()
		e.yol = "res://scenes/chapter13.tscn"
		e._eldeki_tasi()
		bak("tasinan_yeniden_tasinmaz", GameState.flags.get("held_item_scene", "") == "chapter12")
		pl.held = 0
		pl._remote_taken = false
		e._eldeki_tasi()
		bak("bos_elde_kumanda_cikmaz", GameState.flags.get("held_item", "") == "chickpeas" and not e._bos_el)
		pl.hands_free = true
		e._eldeki_tasi()
		bak("bilerek_bos_el", e._bos_el)
		e.queue_free()
		# bölüm sahnesi baştan açılmaz
		GameState.flags["acik_donus"] = {"yol": "res://scenes/chapter12.tscn", "k": [0, 0, 0], "yon": 0.0, "tur": "kapi"}
		bak("bolum_bastan_acilmaz", GECIS.donus().is_empty() and GECIS.cik() == null)
		# uyuyan dünya: kayıt yüklenince (bayraklar değişince) silinir, eski yola gidilince uyanmaz
		var d: Node = get_tree().current_scene
		d.player.frozen = false
		g = GECIS.gec(IC, {"tur": "kapi", "yon": 0.0, "sakla": true})
		await g.bitti
		bak("uyuyor", GECIS._uyuyan(IC) == d)
		GameState.flags = {"yeni": true}
		var t := Time.get_ticks_msec()
		await bekle(func() -> bool: return not is_instance_valid(d), 5.0)
		bak("kayit_yuklenince_silinir", not is_instance_valid(d) and GECIS._uyuyan() == null, "%d ms" % (Time.get_ticks_msec() - t))
		await get_tree().process_frame
		bak("bekci_kalmaz", get_tree().root.find_children("GecisUyuyan*", "SubViewport", false, false).is_empty())

	## 8: change_scene sahneyi hemen değiştirmez: oyun testi anketi, yola çıkış (yol.gd); küçük projede şemadan çıkış da
	func _sekiz() -> void:
		var perdeler := [false, true] if _stub() else [false]
		for pz: bool in perdeler:
			if _stub():
				GameState.set("perde_zorla", pz)
			var ad := " (perdeli)" if pz else ""
			var pl: Player = get_tree().current_scene.player
			pl.frozen = false
			_anket_ac()
			var g: Node = GECIS.gec(IC, {"tur": "cadir", "yon": 0.0})
			await g.kapandi
			await get_tree().create_timer(1.0).timeout
			bak("anket_onde" + ad, GameState._pt_survey_busy and not g._c.visible and g.evre == 2)
			_anket_bitir()
			await get_tree().process_frame
			await get_tree().process_frame
			bak("anketten_sonra_ortulu" + ad, g._c.visible)
			await g.bitti
			bak("anketten_sonra_gecti" + ad, not g.vazgecildi and GameState._loader == null and get_tree().current_scene.scene_file_path == IC)
			_anket_kapat()
			# yola çıkış
			await get_tree().create_timer(0.6).timeout
			var d: Node = get_tree().current_scene
			pl = d.player
			pl.frozen = false
			pl.camera.rotation.x = -0.1
			var eski: Variant = null
			if _stub():
				GameState.set("yol_tut", true)
			else:
				eski = GameState._yol_betik
				var gd := GDScript.new()
				gd.source_code = "extends Node\nstatic func basla(_a: Node, _b: String) -> bool:\n\treturn true\nstatic func degisiyor(_a: String) -> void:\n\tpass\n"
				gd.reload()
				GameState._yol_betik = gd
			GameState.sema_ac(true)
			g = GECIS.gec(IC, {"tur": "cadir", "yon": 0.0, "varis": {"konum": Vector3(30, 0, 30), "yon": 2.0}})
			await g.acildi
			bak("yola_birakti" + ad, g.vazgecildi and get_tree().current_scene == d and not pl.frozen and pl.global_position.length() < 25.0)
			await g.bitti
			await get_tree().process_frame
			bak("yola_birakti_temiz" + ad, GECIS.suren() == null and GameState._loader == null and LoadingScreen.current == null and not GameState.changing \
				and absf(pl.camera.rotation.x + 0.1) < 0.02, "%.3f" % pl.camera.rotation.x)
			if _stub():
				GameState.set("yol_tut", false)
			else:
				GameState._yol_betik = eski
			if not _stub():
				continue
			# şemada "Ana menü": başka sahne açılır, varış ona uygulanmaz
			GameState.sema_ac(true)
			GameState.cikista_kaydet = "menu"
			GameState.set("menu_yol", BEN)
			g = GECIS.gec(IC, {"tur": "sis", "yon": 0.0, "varis": {"konum": Vector3(30, 0, 30), "yon": 2.0}})
			await g.bitti
			await get_tree().process_frame
			var m: Node = get_tree().current_scene
			bak("ana_menu" + ad, m.scene_file_path == BEN and m.player.global_position.length() < 5.0 and GameState._loader == null)
			# uyuyan dünya varken "Çık": dünyaya dönülmez, kaydedip çıkılır
			m.player.frozen = false
			g = GECIS.gec(IC, {"tur": "kapi", "yon": 0.0, "sakla": true})
			await g.bitti
			(GameState.get("iz") as Array).clear()
			GameState.sema_ac(true)
			GameState.cikista_kaydet = "cik"
			g = GECIS.cik()
			await g.kapandi
			await get_tree().process_frame
			bak("cik_yutulmaz" + ad, (GameState.get("iz") as Array) == [BEN, "cikti"] and get_tree().current_scene.scene_file_path == IC and GECIS._uyuyan() == m, str(GameState.get("iz")))
			await g.bitti
			await get_tree().create_timer(0.5).timeout
			# normal dönüş: sonuç kayda yazılır
			(GameState.get("iz") as Array).clear()
			GameState.sema_ac(true)
			g = GECIS.cik()
			await g.bitti
			await get_tree().process_frame
			bak("donuste_kayit" + ad, (GameState.get("iz") as Array) == [BEN] and get_tree().current_scene == m and not m.player.frozen, str(GameState.get("iz")))
		if _stub():
			GameState.set("perde_zorla", false)

	func _anket_ac() -> void:
		if _stub():
			GameState.set("pt_acik", true)
		else:
			GameState.playtest_dir = "user://pt_deneme"
			GameState.settings["playtest"] = true
		GameState._pt_seg = {"outcome": "x"}

	func _anket_bitir() -> void:
		if _stub():
			GameState.emit_signal("anket_bitti")
			return
		for n in get_tree().current_scene.hud.get_children():
			if n.has_signal("done"):
				n.emit_signal("done", {})
				n.queue_free()

	func _anket_kapat() -> void:
		GameState._pt_seg = {}
		if _stub():
			GameState.set("pt_acik", false)
		else:
			GameState.settings["playtest"] = false

extends Node3D
## Örtülü geçişin görüntüsüz mantık denemesi: bash arac/bassiz.sh res://tests/_cevre/acik_gecis.tscn bolum=12  (sonra 35, 4, 6)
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
			await [_bir, _iki, _uc, _dort, _bes, _alti][int(i) - 1].call()
		print("GECISDENE SONUC iyi=%d kotu=%d" % [n_iyi, n_kotu])
		get_tree().quit(0 if n_kotu == 0 else 1)

	## 1: dünyadan bölüme
	func _bir() -> void:
		var d: Node = get_tree().current_scene
		var pl: Player = d.player
		pl.rotation.y = 0.5 + 0.3                       # kapı yönü 0,5; oyuncu 0,3 sola bakıyor
		pl.camera.rotation.x = -0.2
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
		var g: Node = GECIS.gec(IC, {"tur": "kapi", "yon": 0.0, "esik": Vector3(0, 0, -5), "sakla": true})
		await g.bitti
		bak("uyudu", is_instance_valid(d) and not d.is_inside_tree() and d.uyudu == 1 and get_tree().current_scene.scene_file_path == IC)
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
		k.acik = true
		pl.global_position = Vector3(10, 0.05, 11.5)
		pl.script_velocity = Vector3(0, 0, -2.5)
		var oldu: bool = await bekle(func() -> bool: return g_[0] != null, 4.0)
		bak("iceri_yuruyen_gecer", oldu)
		if oldu:
			await g_[0].bitti
			await get_tree().process_frame
		var g: Node = GECIS.cik({"tur": "egil"})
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

extends Node3D
## Yoldas (scripts/npc/yoldas.gd) ve hud.soz_akisi mantık denemesi, görüntüsüz:
##   N=200 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yoldas_dene.tscn
const Yoldas := preload("res://scripts/npc/yoldas.gd")
var hud: Hud
var player: Player
var kisi: Person
var soz: Array = []
var hata := 0
var _git := Vector3.INF          # oyuncu buraya yürür
var _hiz := 3.2


func bak(ad: String, ok: bool, ek := "") -> void:
	if not ok:
		hata += 1
	print("YD %s %s %s" % ["TAMAM" if ok else "HATA ", ad, ek])


func _ready() -> void:
	GameState.autotest = false
	Props.solid(self, Vector3(120, 1, 120), Vector3(0, -0.5, 0), Color.GRAY)
	Props.solid(self, Vector3(1.2, 2, 1.2), Vector3(0.0, 1, -9.0), Color.GRAY)      # yolun ortasında bir engel
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.global_position = Vector3(0, 0.05, 2)
	kisi = Person.new({"coat": Color("3a6b3a"), "pants": Color("2a3a2a"), "hat": "turban"})
	kisi.set_meta("spk", "SPK_LUTFI")
	add_child(kisi)
	kisi.global_position = Vector3(0.6, 0, 0)
	hud.line_shown.connect(func(k): soz.append(k))
	_kos()


func _physics_process(d: float) -> void:
	if _git != Vector3.INF and is_instance_valid(player):
		var v := _git - player.global_position
		v.y = 0
		if v.length() > 0.1:
			player.global_position += v.normalized() * minf(v.length(), _hiz * d)


func sn(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func uz() -> float:
	return Vector2(player.global_position.x - kisi.global_position.x, player.global_position.z - kisi.global_position.z).length()


func onu() -> float:      # kişinin önü oyuncuya ne kadar dönük (1 = tam)
	var v := player.global_position - kisi.global_position
	v.y = 0
	return kisi.global_transform.basis.z.normalized().dot(v.normalized())


func _kos() -> void:
	await sn(0.5)
	# 1) Oyuncu yerinden kıpırdamaz: kişi yürür, 6-7 m'de durur, döner, bekler
	var y = Yoldas.onden(kisi, player, [Vector3(0.6, 0, -9.0), Vector3(-1.0, 0, -18.0), Vector3(6.0, 0, -24.0)], {"hiz": 1.9})
	var vardi := [false]
	y.vardi.connect(func(): vardi[0] = true)
	await sn(6.0)
	bak("geride kalan beklenir", y.bekliyor and uz() > 5.5 and uz() < 7.6, "uzaklik=%.1f" % uz())
	bak("beklerken yuzu oyuncuda", onu() > 0.85, "%.2f" % onu())
	var p0 := kisi.global_position
	await sn(1.5)
	bak("beklerken yerinde", p0.distance_to(kisi.global_position) < 0.05)
	# 2) Söz: kişiden uzakken sıradaki satır bekler; dönünce sürer. Sıra aynı, Callable satır başında
	var sira: Array = []
	hud.soz_akisi([["SPK_LUTFI", "D10H_T_03", func(): sira.append("a")], ["SPK_LUTFI", "D14_N_SEEN", func(): sira.append("b")],
		["SPK_LUTFI", "D10H_L_FIXED_1", func(): sira.append("c")]], {"bekle": func(): return y.bekliyor, "is": true})
	await sn(2.0)
	bak("yoldas beklerken soz bekler", soz.is_empty() and hud.chain_busy() and hud.konusurken_is, str(soz))
	_git = Vector3(0.2, 0, -5.0)
	await sn(1.2)
	bak("oyuncu gelince yurur", not y.bekliyor)
	# 3) Oyuncu izler: kişi yolu bitirir
	var en := 0.0
	var yuk := 0.0
	var t := 0.0
	while not vardi[0] and t < 40.0:
		_git = kisi.global_position + (player.global_position - kisi.global_position).normalized() * 2.4
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		en = maxf(en, uz())
		yuk = maxf(yuk, absf(kisi.global_position.y))
	bak("vardi", vardi[0] and y.bitti, "t=%.1f son=%s en uzak=%.1f" % [t, kisi.global_position.snappedf(0.1), en])
	bak("ayagi yerde", yuk < 0.06, "%.3f" % yuk)
	bak("hedefte", kisi.global_position.distance_to(Vector3(6, 0, -24)) < 1.1)
	await sn(0.8)
	bak("varinca oyuncuya bakar", onu() > 0.8, "%.2f" % onu())
	await hud.soz_bitsin()
	bak("sira ve sayi", soz == ["D10H_T_03", "D14_N_SEEN", "D10H_L_FIXED_1"] and sira == ["a", "b", "c"], str(soz))
	bak("is bayragi geri", not hud.konusurken_is)
	# 4) Menzil: oyuncu uzaktayken bekler; ana sahnenin repliği sıraya girerse artık beklenmez (kilitlenmez)
	soz.clear()
	_git = Vector3.INF
	player.global_position = kisi.global_position + Vector3(20, 0.05, 0)
	hud.soz_akisi([["SPK_LUTFI", "D14_N_SEEN"]], {"konusan": kisi, "menzil": 9.0})
	await sn(2.0)
	bak("menzil disinda bekler", soz.is_empty() and hud.chain_busy())
	var ana := [false]
	_ana(ana)
	t = 0.0
	while not ana[0] and t < 12.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	bak("ana replik kilitlemez", ana[0] and soz == ["D14_N_SEEN", "D10H_T_03"], str(soz))
	# 5) Duraklatma: söz ve yürüyüş durur
	soz.clear()
	player.global_position = kisi.global_position + Vector3(2, 0.05, 0)
	y = Yoldas.onden(kisi, player, [kisi.global_position + Vector3(0, 0, 9)], {})
	hud.soz_akisi([["SPK_LUTFI", "D14_N_SEEN"], ["SPK_LUTFI", "D10H_T_03"]])
	await sn(0.7)
	get_tree().paused = true
	await get_tree().process_frame
	p0 = kisi.global_position
	var n0 := soz.size()
	await get_tree().create_timer(4.0, true).timeout
	bak("duraklatmada durur", p0.is_equal_approx(kisi.global_position) and soz.size() == n0, "%d %d" % [n0, soz.size()])
	get_tree().paused = false
	await hud.soz_bitsin()
	bak("duraklatmadan sonra surer", soz.size() == 2, str(soz))
	# 6) dur(): kişi bölüme geri verilir
	y = Yoldas.onden(kisi, player, [kisi.global_position + Vector3(0, 0, 12)], {})
	await sn(1.0)
	y.dur()
	await sn(0.3)
	p0 = kisi.global_position
	await sn(1.0)
	bak("dur", p0.distance_to(kisi.global_position) < 0.05 and not is_instance_valid(y))
	# 7) yanında: oyuncu yürür, kişi yanında gelir
	player.global_position = kisi.global_position + Vector3(-1.2, 0.05, 0)
	y = Yoldas.yaninda(kisi, player)
	_git = player.global_position + Vector3(14, 0, 0)
	await sn(5.0)
	bak("yaninda", uz() < 2.6, "%.1f" % uz())
	print("YD SON hata=%d" % hata)
	get_tree().quit()


func _ana(ana: Array) -> void:
	await hud.say("SPK_TOLGA", "D10H_T_03")
	ana[0] = true
